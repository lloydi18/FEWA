"""SQLite3 relational database connection and ACID transaction manager."""

from __future__ import annotations

import json
import sqlite3
from contextlib import contextmanager
from datetime import datetime, timezone
from pathlib import Path
from typing import Any, Iterator

from app.config import (
    DB_PATH,
    FEATURE_COLUMNS_18,
    MODEL_PATH,
    MODEL_VERSION_ID,
    OPTIMAL_THRESHOLD,
)


def _utc_now_iso() -> str:
    return datetime.now(timezone.utc).isoformat()


class DatabaseManager:
    """Manages SQLite3 connections with WAL mode, foreign keys, and ACID transactions."""

    def __init__(self, db_path: Path = DB_PATH) -> None:
        self.db_path = db_path
        self.db_path.parent.mkdir(parents=True, exist_ok=True)

    @contextmanager
    def transaction(self) -> Iterator[sqlite3.Connection]:
        """Yield a SQLite connection wrapped in an explicit ACID transaction."""
        conn = sqlite3.connect(str(self.db_path), timeout=15.0)
        conn.row_factory = sqlite3.Row
        conn.execute("PRAGMA foreign_keys = ON;")
        conn.execute("PRAGMA journal_mode = WAL;")
        try:
            conn.execute("BEGIN;")
            yield conn
            conn.commit()
        except Exception:
            conn.rollback()
            raise
        finally:
            conn.close()

    def init_db(self) -> None:
        """Create schema tables and seed active feature_metadata if absent."""
        with self.transaction() as conn:
            conn.execute(
                """
                CREATE TABLE IF NOT EXISTS weather_cache (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    record_date TEXT UNIQUE NOT NULL,
                    raw_payload TEXT NOT NULL,
                    fetched_at TEXT NOT NULL
                );
                """
            )
            conn.execute(
                """
                CREATE TABLE IF NOT EXISTS feature_metadata (
                    version_id TEXT PRIMARY KEY,
                    artifact_file TEXT NOT NULL,
                    optimal_threshold REAL NOT NULL,
                    feature_list TEXT NOT NULL,
                    is_active INTEGER NOT NULL
                );
                """
            )
            conn.execute(
                """
                CREATE TABLE IF NOT EXISTS prediction_logs (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    weather_cache_id INTEGER NULL,
                    model_version_id TEXT NOT NULL,
                    created_at TEXT NOT NULL,
                    mode TEXT NOT NULL CHECK(mode IN ('live', 'simulation')),
                    flood_prob REAL NOT NULL CHECK(flood_prob >= 0.0 AND flood_prob <= 1.0),
                    risk_advisory TEXT NOT NULL,
                    FOREIGN KEY (weather_cache_id) REFERENCES weather_cache(id) ON DELETE SET NULL,
                    FOREIGN KEY (model_version_id) REFERENCES feature_metadata(version_id)
                );
                """
            )
            conn.execute(
                """
                INSERT OR IGNORE INTO feature_metadata (
                    version_id, artifact_file, optimal_threshold, feature_list, is_active
                ) VALUES (?, ?, ?, ?, 1);
                """,
                (
                    MODEL_VERSION_ID,
                    MODEL_PATH.name,
                    OPTIMAL_THRESHOLD,
                    json.dumps(FEATURE_COLUMNS_18),
                ),
            )

    def get_active_metadata(self) -> dict[str, Any]:
        """Return the active model metadata row."""
        with self.transaction() as conn:
            row = conn.execute(
                "SELECT * FROM feature_metadata WHERE is_active = 1 LIMIT 1;"
            ).fetchone()
            if row is None:
                return {
                    "version_id": MODEL_VERSION_ID,
                    "artifact_file": MODEL_PATH.name,
                    "optimal_threshold": OPTIMAL_THRESHOLD,
                    "feature_list": FEATURE_COLUMNS_18,
                    "is_active": 1,
                }
            return {
                "version_id": row["version_id"],
                "artifact_file": row["artifact_file"],
                "optimal_threshold": float(row["optimal_threshold"]),
                "feature_list": json.loads(row["feature_list"]),
                "is_active": int(row["is_active"]),
            }

    def upsert_weather_cache(self, record_date: str, raw_payload: dict[str, Any]) -> int:
        """Insert or update a weather_cache row and return its row id."""
        now_iso = _utc_now_iso()
        payload_str = json.dumps(raw_payload)
        with self.transaction() as conn:
            conn.execute(
                """
                INSERT INTO weather_cache (record_date, raw_payload, fetched_at)
                VALUES (?, ?, ?)
                ON CONFLICT(record_date) DO UPDATE SET
                    raw_payload = excluded.raw_payload,
                    fetched_at = excluded.fetched_at;
                """,
                (record_date, payload_str, now_iso),
            )
            row = conn.execute(
                "SELECT id FROM weather_cache WHERE record_date = ?;",
                (record_date,),
            ).fetchone()
            return int(row["id"])

    def get_latest_weather_cache(self) -> dict[str, Any] | None:
        """Retrieve the most recently fetched Open-Meteo payload for offline fallback."""
        with self.transaction() as conn:
            row = conn.execute(
                """
                SELECT id, record_date, raw_payload, fetched_at
                FROM weather_cache
                ORDER BY fetched_at DESC
                LIMIT 1;
                """
            ).fetchone()
            if row is None:
                return None
            return {
                "id": int(row["id"]),
                "record_date": row["record_date"],
                "raw_payload": json.loads(row["raw_payload"]),
                "fetched_at": row["fetched_at"],
            }

    def log_predictions(
        self,
        entries: list[dict[str, Any]],
    ) -> None:
        """Atomically persist one or more prediction_logs entries."""
        if not entries:
            return
        now_iso = _utc_now_iso()
        with self.transaction() as conn:
            conn.executemany(
                """
                INSERT INTO prediction_logs (
                    weather_cache_id, model_version_id, created_at, mode, flood_prob, risk_advisory
                ) VALUES (?, ?, ?, ?, ?, ?);
                """,
                [
                    (
                        e.get("weather_cache_id"),
                        e.get("model_version_id", MODEL_VERSION_ID),
                        e.get("created_at", now_iso),
                        e["mode"],
                        float(e["flood_prob"]),
                        e["risk_advisory"],
                    )
                    for e in entries
                ],
            )

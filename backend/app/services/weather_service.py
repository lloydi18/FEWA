"""Open-Meteo weather ingestion service with retry logic and SQLite3 cache fallback."""

from __future__ import annotations

import asyncio
import json
import logging
from datetime import datetime, timedelta, timezone
from pathlib import Path
from typing import Any

import httpx

from app.config import (
    ARTIFACTS_DIR,
    LAT,
    LON,
    OPEN_METEO_DAILY_PARAMS,
    OPEN_METEO_HOURLY_PARAMS,
    OPEN_METEO_URL,
    TIMEZONE,
    WIND_SPEED_UNIT,
)
from app.database import DatabaseManager

logger = logging.getLogger(__name__)

SEED_CACHE_PATH = ARTIFACTS_DIR / "seed_weather_cache.json"


class WeatherServiceError(RuntimeError):
    """Raised when both live Open-Meteo fetch and all cache fallbacks fail."""


class WeatherService:
    """Polls Open-Meteo for Poblacion, Lianga and falls back to SQLite3 cache offline."""

    def __init__(
        self,
        db: DatabaseManager,
        timeout_seconds: float = 15.0,
        max_attempts: int = 3,
        seed_path: Path = SEED_CACHE_PATH,
    ) -> None:
        self.db = db
        self.timeout_seconds = timeout_seconds
        self.max_attempts = max_attempts
        self.seed_path = seed_path

    async def fetch_weather(self, force_refresh: bool = False) -> tuple[dict[str, Any], str, str, int | None]:
        """Return (raw_payload, data_source, fetched_at, weather_cache_id).

        When `force_refresh` is False and a recent (< 3h) SQLite3 cache entry exists,
        serves the cached payload directly to avoid Open-Meteo rate limits.
        """
        if not force_refresh:
            cached = self.db.get_latest_weather_cache()
            if cached is not None:
                try:
                    fetched_dt = datetime.fromisoformat(cached["fetched_at"])
                    if datetime.now(timezone.utc) - fetched_dt < timedelta(hours=3):
                        return (
                            cached["raw_payload"],
                            "cached",
                            cached["fetched_at"],
                            cached["id"],
                        )
                except ValueError:
                    pass

        params = {
            "latitude": LAT,
            "longitude": LON,
            "daily": OPEN_METEO_DAILY_PARAMS,
            "hourly": OPEN_METEO_HOURLY_PARAMS,
            "past_days": 7,
            "forecast_days": 8,
            "wind_speed_unit": WIND_SPEED_UNIT,
            "timezone": TIMEZONE,
        }

        last_exc: Exception | None = None
        async with httpx.AsyncClient(timeout=self.timeout_seconds) as client:
            for attempt in range(1, self.max_attempts + 1):
                try:
                    response = await client.get(OPEN_METEO_URL, params=params)
                    response.raise_for_status()
                    payload = response.json()
                    if "daily" not in payload or "hourly" not in payload:
                        raise ValueError("Open-Meteo response missing 'daily' or 'hourly' keys.")

                    today_key = datetime.now(timezone.utc).strftime("%Y-%m-%d")
                    cache_id = self.db.upsert_weather_cache(today_key, payload)
                    fetched_at = datetime.now(timezone.utc).isoformat()
                    return payload, "live", fetched_at, cache_id
                except (httpx.HTTPError, ValueError) as exc:
                    last_exc = exc
                    logger.warning(
                        "Open-Meteo fetch attempt %d/%d failed: %s",
                        attempt,
                        self.max_attempts,
                        exc,
                    )
                    if attempt < self.max_attempts:
                        await asyncio.sleep(1.5 * attempt)

        cached = self.db.get_latest_weather_cache()
        if cached is not None:
            logger.info("Using SQLite3 offline weather_cache fallback (id=%s).", cached["id"])
            return (
                cached["raw_payload"],
                "cached",
                cached["fetched_at"],
                cached["id"],
            )

        if self.seed_path.exists():
            logger.warning(
                "Open-Meteo unreachable and DB cache empty; loading seed snapshot from %s.",
                self.seed_path,
            )
            seed_payload = json.loads(self.seed_path.read_text(encoding="utf-8"))
            today_key = datetime.now(timezone.utc).strftime("%Y-%m-%d")
            cache_id = self.db.upsert_weather_cache(today_key, seed_payload)
            fetched_at = datetime.now(timezone.utc).isoformat()
            return seed_payload, "cached", fetched_at, cache_id

        raise WeatherServiceError(
            f"Unable to reach Open-Meteo after {self.max_attempts} attempts and no cached weather data exists: {last_exc}"
        )

"""Open-Meteo weather ingestion service with retry logic and SQLite3 cache fallback."""

from __future__ import annotations

import logging
from datetime import datetime, timezone
from typing import Any

import httpx

from app.config import (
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


class WeatherServiceError(RuntimeError):
    """Raised when both live Open-Meteo fetch and SQLite3 cache fallback fail."""


class WeatherService:
    """Polls Open-Meteo for Poblacion, Lianga and falls back to SQLite3 cache offline."""

    def __init__(self, db: DatabaseManager, timeout_seconds: float = 15.0, max_attempts: int = 3) -> None:
        self.db = db
        self.timeout_seconds = timeout_seconds
        self.max_attempts = max_attempts

    async def fetch_weather(self, force_refresh: bool = False) -> tuple[dict[str, Any], str, str, int | None]:
        """Return (raw_payload, data_source, fetched_at, weather_cache_id).

        If `force_refresh` is False and today's cache is already stored, we still
        prefer live polling when online, and gracefully fall back to SQLite3 cache
        if Open-Meteo is unreachable.
        """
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

        cached = self.db.get_latest_weather_cache()
        if cached is not None:
            logger.info("Using SQLite3 offline weather_cache fallback (id=%s).", cached["id"])
            return (
                cached["raw_payload"],
                "cached",
                cached["fetched_at"],
                cached["id"],
            )

        raise WeatherServiceError(
            f"Unable to reach Open-Meteo after {self.max_attempts} attempts and no cached weather data exists: {last_exc}"
        )

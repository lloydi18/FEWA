"""Unit and integration tests for Poblacion, Lianga Flood EWS backend."""

from __future__ import annotations

from datetime import datetime, timedelta
from pathlib import Path
from typing import Any

import pytest
from fastapi.testclient import TestClient

from app.config import FEATURE_COLUMNS_18
from app.database import DatabaseManager
from app.main import app, state
from app.services.feature_service import FeatureService
from app.services.weather_service import WeatherServiceError


def _make_mock_open_meteo_payload(days: int = 15) -> dict[str, Any]:
    start = datetime(2026, 11, 15)
    daily_dates = [(start + timedelta(days=i)).strftime("%Y-%m-%d") for i in range(days)]

    hourly_times: list[str] = []
    rh: list[float] = []
    sm_top: list[float] = []
    sm_mid: list[float] = []
    sm_deep: list[float] = []
    for d in daily_dates:
        for h in range(24):
            hourly_times.append(f"{d}T{h:02d}:00")
            rh.append(85.0)
            sm_top.append(0.35)
            sm_mid.append(0.36)
            sm_deep.append(0.38)

    return {
        "daily": {
            "time": daily_dates,
            "precipitation_sum": [12.0 + i for i in range(days)],
            "rain_sum": [12.0 + i for i in range(days)],
            "precipitation_hours": [4.0] * days,
            "wind_speed_10m_max": [18.0] * days,
            "wind_direction_10m_dominant": [90.0] * days,
            "et0_fao_evapotranspiration": [3.2] * days,
        },
        "hourly": {
            "time": hourly_times,
            "relative_humidity_2m": rh,
            "soil_moisture_0_to_1cm": sm_top,
            "soil_moisture_9_to_27cm": sm_mid,
            "soil_moisture_27_to_81cm": sm_deep,
        },
    }


def test_feature_pipeline_exact_18_columns() -> None:
    payload = _make_mock_open_meteo_payload(days=15)
    dates, matrix, row_dicts = FeatureService.build_live_features(payload)
    assert len(dates) == 8
    assert matrix.shape == (8, 18)
    assert len(row_dicts) == 8
    assert list(row_dicts[0].keys()) == FEATURE_COLUMNS_18


def test_database_acid_cache_and_logs(tmp_path: Path) -> None:
    db = DatabaseManager(db_path=tmp_path / "test_ews.db")
    db.init_db()
    cache_id = db.upsert_weather_cache("2026-11-30", {"sample": True})
    assert cache_id > 0

    latest = db.get_latest_weather_cache()
    assert latest is not None
    assert latest["raw_payload"] == {"sample": True}

    db.log_predictions(
        [
            {
                "weather_cache_id": cache_id,
                "mode": "live",
                "flood_prob": 0.72,
                "risk_advisory": "Flood Warning",
            }
        ]
    )


def test_api_health_simulate_and_metrics() -> None:
    with TestClient(app) as client:
        health = client.get("/api/v1/health")
        assert health.status_code == 200
        body = health.json()
        assert body["status"] == "ok"
        assert body["coordinates"] == {"latitude": 8.6336, "longitude": 126.0947}

        sim = client.post(
            "/api/v1/forecast/simulate",
            json={
                "precipitation_sum": 75.0,
                "precip_3d_sum": 165.0,
                "precip_7d_sum": 250.0,
                "precipitation_hours": 18.0,
                "soil_moisture_0_to_7cm": 0.44,
                "soil_moisture_28_to_100cm": 0.43,
                "et0_fao_evapotranspiration": 1.8,
                "month": 12,
            },
        )
        assert sim.status_code == 200
        sim_body = sim.json()
        assert 0.0 <= sim_body["flood_prob"] <= 1.0
        assert sim_body["risk_advisory"] in {"Normal", "Flood Warning"}
        assert len(sim_body["top_drivers"]) == 3

        # Domain validation: precipitation_sum > 1000 must return HTTP 422
        invalid_sim = client.post(
            "/api/v1/forecast/simulate",
            json={"precipitation_sum": 1500.0},
        )
        assert invalid_sim.status_code == 422

        metrics = client.get("/api/v1/model/metrics")
        assert metrics.status_code == 200
        assert len(metrics.json()["features"]) == 18


def test_api_live_forecast_with_mocked_weather(monkeypatch: pytest.MonkeyPatch) -> None:
    mock_payload = _make_mock_open_meteo_payload(days=15)

    async def fake_fetch(force_refresh: bool = False):  # noqa: ARG001
        cache_id = state.db.upsert_weather_cache("2026-11-30", mock_payload)
        return mock_payload, "live", "2026-11-30T14:00:00+00:00", cache_id

    with TestClient(app) as client:
        monkeypatch.setattr(state.weather, "fetch_weather", fake_fetch)
        resp = client.get("/api/v1/forecast/live?refresh=true")
        assert resp.status_code == 200
        data = resp.json()
        assert data["data_source"] == "live"
        assert len(data["days"]) == 8


def test_api_live_forecast_503_when_offline_and_no_cache(monkeypatch: pytest.MonkeyPatch) -> None:
    async def fail_fetch(force_refresh: bool = False):  # noqa: ARG001
        raise WeatherServiceError("offline")

    with TestClient(app) as client:
        monkeypatch.setattr(state.weather, "fetch_weather", fail_fetch)
        resp = client.get("/api/v1/forecast/live")
        assert resp.status_code == 503

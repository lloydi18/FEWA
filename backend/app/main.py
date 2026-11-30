"""FastAPI application entrypoint for Poblacion, Lianga Flood Early Warning System."""

from __future__ import annotations

from contextlib import asynccontextmanager
from typing import AsyncIterator

from fastapi import FastAPI, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware

from app.config import FEATURE_COLUMNS_18, LAT, LOCATION_NAME, LON, TIMEZONE
from app.database import DatabaseManager
from app.schemas import (
    ForecastDay,
    HealthResponse,
    LiveForecastResponse,
    ModelMetricsResponse,
    SimulationRequest,
    SimulationResponse,
)
from app.services.feature_service import FeatureService
from app.services.inference_service import InferenceService
from app.services.weather_service import WeatherService, WeatherServiceError


class AppState:
    db: DatabaseManager
    weather: WeatherService
    inference: InferenceService
    metadata: dict


state = AppState()


@asynccontextmanager
async def lifespan(_: FastAPI) -> AsyncIterator[None]:
    """Initialize SQLite3 database and load XGBoost model on startup."""
    state.db = DatabaseManager()
    state.db.init_db()
    state.metadata = state.db.get_active_metadata()
    state.weather = WeatherService(db=state.db)
    state.inference = InferenceService(optimal_threshold=state.metadata["optimal_threshold"])
    yield


app = FastAPI(
    title="Poblacion, Lianga Flood Early Warning API",
    description=(
        "Hydro-Meteorological Flood Early Warning System for Barangay Poblacion, "
        "Lianga, Surigao del Sur using XGBoost."
    ),
    version="1.0.0",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get("/api/v1/health", response_model=HealthResponse)
async def get_health() -> HealthResponse:
    """Return service health, active model artifact, and decision threshold."""
    return HealthResponse(
        status="ok",
        location=LOCATION_NAME,
        coordinates={"latitude": LAT, "longitude": LON},
        active_model_version=state.metadata["version_id"],
        artifact_file=state.metadata["artifact_file"],
        model_loaded_from=state.inference.model_loaded_from,  # type: ignore[arg-type]
        optimal_threshold=state.inference.optimal_threshold,
    )


@app.get("/api/v1/forecast/live", response_model=LiveForecastResponse)
async def get_live_forecast(
    refresh: bool = Query(default=False, description="Force fresh Open-Meteo poll"),
) -> LiveForecastResponse:
    """Fetch 7-day forecast + today (8 days) for Poblacion, Lianga and run XGBoost inference."""
    try:
        raw_payload, data_source, fetched_at, cache_id = await state.weather.fetch_weather(
            force_refresh=refresh
        )
    except WeatherServiceError as exc:
        raise HTTPException(status_code=503, detail=str(exc)) from exc

    dates, matrix, row_dicts = FeatureService.build_live_features(raw_payload)
    predictions = state.inference.predict_batch(matrix)

    days: list[ForecastDay] = []
    log_entries: list[dict] = []
    for idx, pred in enumerate(predictions):
        row = row_dicts[idx]
        days.append(
            ForecastDay(
                date=dates[idx],
                precipitation_sum=round(float(row["precipitation_sum"]), 2),
                precip_3d_sum=round(float(row["precip_3d_sum"]), 2),
                soil_moisture_0_to_7cm=round(float(row["soil_moisture_0_to_7cm"]), 4),
                flood_prob=pred["flood_prob"],
                flood_prob_pct=pred["flood_prob_pct"],
                risk_advisory=pred["risk_advisory"],
                top_drivers=pred["top_drivers"],
            )
        )
        log_entries.append(
            {
                "weather_cache_id": cache_id,
                "model_version_id": state.metadata["version_id"],
                "mode": "live",
                "flood_prob": pred["flood_prob"],
                "risk_advisory": pred["risk_advisory"],
            }
        )

    state.db.log_predictions(log_entries)

    return LiveForecastResponse(
        location=LOCATION_NAME,
        latitude=LAT,
        longitude=LON,
        timezone=TIMEZONE,
        data_source=data_source,  # type: ignore[arg-type]
        fetched_at=fetched_at,
        optimal_threshold=state.inference.optimal_threshold,
        days=days,
    )


@app.post("/api/v1/forecast/simulate", response_model=SimulationResponse)
async def simulate_forecast(payload: SimulationRequest) -> SimulationResponse:
    """Run what-if scenario simulation using slider overrides + training medians."""
    matrix, ordered = FeatureService.build_simulation_features(payload)
    pred = state.inference.predict_batch(matrix)[0]

    state.db.log_predictions(
        [
            {
                "weather_cache_id": None,
                "model_version_id": state.metadata["version_id"],
                "mode": "simulation",
                "flood_prob": pred["flood_prob"],
                "risk_advisory": pred["risk_advisory"],
            }
        ]
    )

    engineered = {col: round(float(ordered[col]), 4) for col in FEATURE_COLUMNS_18}
    return SimulationResponse(
        flood_prob=pred["flood_prob"],
        flood_prob_pct=pred["flood_prob_pct"],
        risk_advisory=pred["risk_advisory"],
        optimal_threshold=state.inference.optimal_threshold,
        top_drivers=pred["top_drivers"],
        engineered_features=engineered,
    )


@app.get("/api/v1/model/metrics", response_model=ModelMetricsResponse)
async def get_model_metrics() -> ModelMetricsResponse:
    """Return Baseline vs. Tuned XGBoost metrics and 18-feature importances."""
    payload = state.inference.get_model_metrics_payload(state.metadata["version_id"])
    return ModelMetricsResponse(**payload)

"""Pydantic v2 request/response schemas and domain validation rules."""

from __future__ import annotations

from typing import Literal
from pydantic import BaseModel, Field, model_validator


class FeatureDriver(BaseModel):
    feature: str
    value: float
    contribution: float
    impact_direction: Literal["increases_risk", "decreases_risk"]


class HealthResponse(BaseModel):
    status: Literal["ok"]
    location: str
    coordinates: dict[str, float]
    active_model_version: str
    artifact_file: str
    model_loaded_from: Literal["trained_artifact", "fallback_trainer"]
    optimal_threshold: float = Field(ge=0.0, le=1.0)


class ForecastDay(BaseModel):
    date: str
    precipitation_sum: float = Field(ge=0.0, le=1000.0)
    precip_3d_sum: float = Field(ge=0.0, le=3000.0)
    soil_moisture_0_to_7cm: float = Field(ge=0.0, le=1.0)
    flood_prob: float = Field(ge=0.0, le=1.0)
    flood_prob_pct: float = Field(ge=0.0, le=100.0)
    risk_advisory: Literal["Normal", "Flood Warning"]
    top_drivers: list[FeatureDriver]


class LiveForecastResponse(BaseModel):
    location: str
    latitude: float
    longitude: float
    timezone: str
    data_source: Literal["live", "cached"]
    fetched_at: str
    optimal_threshold: float = Field(ge=0.0, le=1.0)
    days: list[ForecastDay]


class SimulationRequest(BaseModel):
    precipitation_sum: float = Field(default=4.5, ge=0.0, le=1000.0)
    precip_3d_sum: float = Field(default=16.0, ge=0.0, le=3000.0)
    precip_7d_sum: float = Field(default=38.0, ge=0.0, le=7000.0)
    precipitation_hours: float = Field(default=4.0, ge=0.0, le=24.0)
    soil_moisture_0_to_7cm: float = Field(default=0.34, ge=0.0, le=1.0)
    soil_moisture_28_to_100cm: float = Field(default=0.36, ge=0.0, le=1.0)
    et0_fao_evapotranspiration: float = Field(default=3.5, ge=0.0, le=30.0)
    month: int = Field(default=12, ge=1, le=12)
    relative_humidity_2m_mean: float | None = Field(default=None, ge=0.0, le=100.0)
    wind_speed_10m_max: float | None = Field(default=None, ge=0.0, le=400.0)
    wind_direction_10m_dominant: float | None = Field(default=None, ge=0.0, le=360.0)

    @model_validator(mode="after")
    def validate_cumulative_consistency(self) -> "SimulationRequest":
        """Ensure cumulative rain sums are physically coherent when overridden."""
        if self.precip_3d_sum < self.precipitation_sum:
            self.precip_3d_sum = self.precipitation_sum
        if self.precip_7d_sum < self.precip_3d_sum:
            self.precip_7d_sum = self.precip_3d_sum
        return self


class SimulationResponse(BaseModel):
    flood_prob: float = Field(ge=0.0, le=1.0)
    flood_prob_pct: float = Field(ge=0.0, le=100.0)
    risk_advisory: Literal["Normal", "Flood Warning"]
    optimal_threshold: float = Field(ge=0.0, le=1.0)
    top_drivers: list[FeatureDriver]
    engineered_features: dict[str, float]


class FeatureInfoItem(BaseModel):
    name: str
    unit: str
    description: str
    importance: float


class ModelMetricsResponse(BaseModel):
    model_version_id: str
    artifact_file: str
    model_loaded_from: Literal["trained_artifact", "fallback_trainer"]
    optimal_threshold: float
    baseline_metrics: dict[str, float]
    tuned_metrics: dict[str, float]
    features: list[FeatureInfoItem]

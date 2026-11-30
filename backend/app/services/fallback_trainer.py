"""Fallback synthetic XGBoost trainer used only when poblacion_lianga_tuned_xgb.json is absent."""

from __future__ import annotations

import numpy as np
import xgboost as xgb

from app.config import FEATURE_COLUMNS_18


def train_fallback_xgboost(random_state: int = 42) -> xgb.Booster:
    """Train a physically grounded 18-feature XGBoost Booster for development/testing."""
    rng = np.random.default_rng(random_state)
    n_samples = 1500

    precip = rng.gamma(shape=1.5, scale=12.0, size=n_samples)
    rain = precip * rng.uniform(0.95, 1.0, size=n_samples)
    hours = np.clip(precip / 4.0 + rng.normal(1.5, 1.5, size=n_samples), 0.0, 24.0)
    precip_2d = precip + rng.gamma(shape=1.4, scale=10.0, size=n_samples)
    precip_3d = precip_2d + rng.gamma(shape=1.4, scale=10.0, size=n_samples)
    precip_7d = precip_3d + rng.gamma(shape=2.0, scale=18.0, size=n_samples)

    et0 = np.clip(rng.normal(3.6, 0.9, size=n_samples), 0.5, 7.5)
    net_water_3d = precip_3d - (3.0 * et0)

    soil_top = np.clip(0.24 + 0.0018 * precip_3d + rng.normal(0.0, 0.03, size=n_samples), 0.12, 0.48)
    soil_mid = np.clip(soil_top + rng.normal(0.01, 0.02, size=n_samples), 0.15, 0.48)
    soil_deep = np.clip(0.26 + 0.0011 * precip_7d + rng.normal(0.0, 0.025, size=n_samples), 0.18, 0.48)
    soil_top_lag1 = np.clip(soil_top - rng.normal(0.01, 0.02, size=n_samples), 0.12, 0.48)
    soil_deep_lag1 = np.clip(soil_deep - rng.normal(0.005, 0.015, size=n_samples), 0.18, 0.48)

    humidity = np.clip(76.0 + 0.15 * precip + rng.normal(0.0, 5.0, size=n_samples), 50.0, 100.0)
    wind_speed = np.clip(rng.gamma(shape=2.5, scale=6.0, size=n_samples), 2.0, 95.0)
    wind_dir = rng.uniform(0.0, 360.0, size=n_samples)
    months = rng.integers(1, 13, size=n_samples)
    month_sin = np.sin(2.0 * np.pi * months / 12.0)
    month_cos = np.cos(2.0 * np.pi * months / 12.0)

    X = np.column_stack(
        [
            precip,
            rain,
            hours,
            precip_2d,
            precip_3d,
            precip_7d,
            net_water_3d,
            soil_top,
            soil_mid,
            soil_deep,
            soil_top_lag1,
            soil_deep_lag1,
            et0,
            humidity,
            wind_speed,
            wind_dir,
            month_sin,
            month_cos,
        ]
    ).astype(np.float32)

    risk_score = (
        0.055 * precip
        + 0.025 * precip_3d
        + 12.0 * (soil_top - 0.36)
        + 6.0 * (soil_deep - 0.38)
        - 4.2
    )
    prob = 1.0 / (1.0 + np.exp(-risk_score))
    y = rng.binomial(1, prob).astype(np.float32)

    dtrain = xgb.DMatrix(X, label=y, feature_names=FEATURE_COLUMNS_18)
    params = {
        "objective": "binary:logistic",
        "eval_metric": "logloss",
        "max_depth": 4,
        "eta": 0.08,
        "subsample": 0.85,
        "colsample_bytree": 0.85,
        "seed": random_state,
    }
    return xgb.train(params=params, dtrain=dtrain, num_boost_round=120)

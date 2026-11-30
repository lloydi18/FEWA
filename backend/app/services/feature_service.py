"""Exact 18-feature engineering pipeline for Poblacion, Lianga XGBoost model."""

from __future__ import annotations

import math
from collections import defaultdict
from datetime import datetime
from typing import Any

import numpy as np

from app.config import FEATURE_COLUMNS_18, TRAINING_MEDIANS
from app.schemas import SimulationRequest


def _safe_float(val: Any, fallback: float) -> float:
    if val is None:
        return fallback
    try:
        f = float(val)
        return fallback if math.isnan(f) else f
    except (TypeError, ValueError):
        return fallback


class FeatureService:
    """Transforms Open-Meteo 15-day payloads or simulation inputs into FEATURE_COLUMNS_18."""

    @staticmethod
    def build_live_features(raw_payload: dict[str, Any]) -> tuple[list[str], np.ndarray, list[dict[str, float]]]:
        """Compute rolling/lag features across 15-day window and return today + next 7 days (8 rows).

        Returns:
            (dates, X_matrix_shape_N_x_18, row_dicts)
        """
        daily = raw_payload["daily"]
        hourly = raw_payload["hourly"]

        # Aggregate hourly humidity and soil moisture to daily means
        hourly_buckets: dict[str, dict[str, list[float]]] = defaultdict(
            lambda: {"rh": [], "sm0": [], "sm1": [], "sm2": []}
        )
        h_times = hourly["time"]
        h_rh = hourly["relative_humidity_2m"]
        h_sm0 = hourly["soil_moisture_0_to_1cm"]
        h_sm1 = hourly["soil_moisture_9_to_27cm"]
        h_sm2 = hourly["soil_moisture_27_to_81cm"]

        for i, ts in enumerate(h_times):
            day_key = str(ts)[:10]
            if h_rh[i] is not None:
                hourly_buckets[day_key]["rh"].append(float(h_rh[i]))
            if h_sm0[i] is not None:
                hourly_buckets[day_key]["sm0"].append(float(h_sm0[i]))
            if h_sm1[i] is not None:
                hourly_buckets[day_key]["sm1"].append(float(h_sm1[i]))
            if h_sm2[i] is not None:
                hourly_buckets[day_key]["sm2"].append(float(h_sm2[i]))

        daily_dates = [str(d)[:10] for d in daily["time"]]
        n = len(daily_dates)

        precip_list: list[float] = []
        rain_list: list[float] = []
        hours_list: list[float] = []
        wind_spd_list: list[float] = []
        wind_dir_list: list[float] = []
        et0_list: list[float] = []
        rh_list: list[float] = []
        sm_top_list: list[float] = []
        sm_mid_list: list[float] = []
        sm_deep_list: list[float] = []

        for idx, d in enumerate(daily_dates):
            precip_list.append(_safe_float(daily["precipitation_sum"][idx], 0.0))
            rain_list.append(_safe_float(daily["rain_sum"][idx], 0.0))
            hours_list.append(_safe_float(daily["precipitation_hours"][idx], 0.0))
            wind_spd_list.append(
                _safe_float(daily["wind_speed_10m_max"][idx], TRAINING_MEDIANS["wind_speed_10m_max"])
            )
            wind_dir_list.append(
                _safe_float(
                    daily["wind_direction_10m_dominant"][idx],
                    TRAINING_MEDIANS["wind_direction_10m_dominant"],
                )
            )
            et0_list.append(
                _safe_float(
                    daily["et0_fao_evapotranspiration"][idx],
                    TRAINING_MEDIANS["et0_fao_evapotranspiration"],
                )
            )

            bucket = hourly_buckets.get(d)
            rh_list.append(
                sum(bucket["rh"]) / len(bucket["rh"])
                if bucket and bucket["rh"]
                else TRAINING_MEDIANS["relative_humidity_2m_mean"]
            )
            sm_top_list.append(
                sum(bucket["sm0"]) / len(bucket["sm0"])
                if bucket and bucket["sm0"]
                else TRAINING_MEDIANS["soil_moisture_0_to_7cm"]
            )
            sm_mid_list.append(
                sum(bucket["sm1"]) / len(bucket["sm1"])
                if bucket and bucket["sm1"]
                else TRAINING_MEDIANS["soil_moisture_7_to_28cm"]
            )
            sm_deep_list.append(
                sum(bucket["sm2"]) / len(bucket["sm2"])
                if bucket and bucket["sm2"]
                else TRAINING_MEDIANS["soil_moisture_28_to_100cm"]
            )

        all_rows: list[dict[str, float]] = []
        for idx in range(n):
            p2 = sum(precip_list[max(0, idx - 1) : idx + 1])
            p3 = sum(precip_list[max(0, idx - 2) : idx + 1])
            p7 = sum(precip_list[max(0, idx - 6) : idx + 1])
            et0_3d = sum(et0_list[max(0, idx - 2) : idx + 1])
            net_w3d = p3 - et0_3d

            soil_top_lag1 = sm_top_list[idx - 1] if idx > 0 else sm_top_list[0]
            soil_deep_lag1 = sm_deep_list[idx - 1] if idx > 0 else sm_deep_list[0]

            month = datetime.strptime(daily_dates[idx], "%Y-%m-%d").month
            month_sin = math.sin(2.0 * math.pi * month / 12.0)
            month_cos = math.cos(2.0 * math.pi * month / 12.0)

            all_rows.append(
                {
                    "precipitation_sum": precip_list[idx],
                    "rain_sum": rain_list[idx],
                    "precipitation_hours": hours_list[idx],
                    "precip_2d_sum": p2,
                    "precip_3d_sum": p3,
                    "precip_7d_sum": p7,
                    "net_water_3d": net_w3d,
                    "soil_moisture_0_to_7cm": sm_top_list[idx],
                    "soil_moisture_7_to_28cm": sm_mid_list[idx],
                    "soil_moisture_28_to_100cm": sm_deep_list[idx],
                    "soil_top_lag1": soil_top_lag1,
                    "soil_deep_lag1": soil_deep_lag1,
                    "et0_fao_evapotranspiration": et0_list[idx],
                    "relative_humidity_2m_mean": rh_list[idx],
                    "wind_speed_10m_max": wind_spd_list[idx],
                    "wind_direction_10m_dominant": wind_dir_list[idx],
                    "month_sin": month_sin,
                    "month_cos": month_cos,
                }
            )

        # Drop warmup rows (past 7 days) and return today + next 7 days (last 8 rows)
        start_idx = max(0, n - 8)
        out_dates = daily_dates[start_idx:]
        out_rows = all_rows[start_idx:]
        matrix = np.array(
            [[row[col] for col in FEATURE_COLUMNS_18] for row in out_rows],
            dtype=np.float32,
        )
        return out_dates, matrix, out_rows

    @staticmethod
    def build_simulation_features(req: SimulationRequest) -> tuple[np.ndarray, dict[str, float]]:
        """Construct a (1, 18) numpy matrix from slider overrides + training medians."""
        row = dict(TRAINING_MEDIANS)

        row["precipitation_sum"] = req.precipitation_sum
        row["rain_sum"] = req.precipitation_sum
        row["precipitation_hours"] = req.precipitation_hours
        row["precip_2d_sum"] = min(req.precip_3d_sum, max(req.precipitation_sum, req.precip_3d_sum * 0.65))
        row["precip_3d_sum"] = req.precip_3d_sum
        row["precip_7d_sum"] = req.precip_7d_sum
        row["et0_fao_evapotranspiration"] = req.et0_fao_evapotranspiration
        row["net_water_3d"] = req.precip_3d_sum - (3.0 * req.et0_fao_evapotranspiration)

        row["soil_moisture_0_to_7cm"] = req.soil_moisture_0_to_7cm
        row["soil_moisture_7_to_28cm"] = (req.soil_moisture_0_to_7cm + req.soil_moisture_28_to_100cm) / 2.0
        row["soil_moisture_28_to_100cm"] = req.soil_moisture_28_to_100cm
        row["soil_top_lag1"] = max(0.0, req.soil_moisture_0_to_7cm - 0.01)
        row["soil_deep_lag1"] = max(0.0, req.soil_moisture_28_to_100cm - 0.005)

        if req.relative_humidity_2m_mean is not None:
            row["relative_humidity_2m_mean"] = req.relative_humidity_2m_mean
        if req.wind_speed_10m_max is not None:
            row["wind_speed_10m_max"] = req.wind_speed_10m_max
        if req.wind_direction_10m_dominant is not None:
            row["wind_direction_10m_dominant"] = req.wind_direction_10m_dominant

        row["month_sin"] = math.sin(2.0 * math.pi * req.month / 12.0)
        row["month_cos"] = math.cos(2.0 * math.pi * req.month / 12.0)

        ordered = {col: float(row[col]) for col in FEATURE_COLUMNS_18}
        matrix = np.array([[ordered[col] for col in FEATURE_COLUMNS_18]], dtype=np.float32)
        return matrix, ordered

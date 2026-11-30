"""Configuration and domain constants for Poblacion, Lianga Flood EWS."""

from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent
ARTIFACTS_DIR = BASE_DIR / "artifacts"
DATA_DIR = BASE_DIR / "data"
DB_PATH = DATA_DIR / "poblacion_flood_ews.db"
MODEL_PATH = ARTIFACTS_DIR / "poblacion_lianga_tuned_xgb.json"

# Target Location: Barangay Poblacion, Lianga, Surigao del Sur
LOCATION_NAME = "Barangay Poblacion, Lianga, Surigao del Sur"
LAT = 8.6336
LON = 126.0947
TIMEZONE = "Asia/Manila"
WIND_SPEED_UNIT = "kmh"

# Open-Meteo Forecast API
OPEN_METEO_URL = "https://api.open-meteo.com/v1/forecast"
OPEN_METEO_DAILY_PARAMS = (
    "precipitation_sum,rain_sum,precipitation_hours,"
    "wind_speed_10m_max,wind_direction_10m_dominant,et0_fao_evapotranspiration"
)
OPEN_METEO_HOURLY_PARAMS = (
    "relative_humidity_2m,soil_moisture_0_to_1cm,"
    "soil_moisture_9_to_27cm,soil_moisture_27_to_81cm"
)

# Model & Threshold Configuration (aligned with Colab notebook v1.0_2015_2025)
MODEL_VERSION_ID = "v1.0_2015_2025"
OPTIMAL_THRESHOLD = 0.992
FALLBACK_THRESHOLD = 0.50

# Exact 18-Feature Schema (MUST match trained XGBoost model column order)
FEATURE_COLUMNS_18: list[str] = [
    "precipitation_sum",
    "rain_sum",
    "precipitation_hours",
    "precip_2d_sum",
    "precip_3d_sum",
    "precip_7d_sum",
    "net_water_3d",
    "soil_moisture_0_to_7cm",
    "soil_moisture_7_to_28cm",
    "soil_moisture_28_to_100cm",
    "soil_top_lag1",
    "soil_deep_lag1",
    "et0_fao_evapotranspiration",
    "relative_humidity_2m_mean",
    "wind_speed_10m_max",
    "wind_direction_10m_dominant",
    "month_sin",
    "month_cos",
]

# Training medians used to fill un-overridden features during /forecast/simulate
TRAINING_MEDIANS: dict[str, float] = {
    "precipitation_sum": 4.5,
    "rain_sum": 4.5,
    "precipitation_hours": 4.0,
    "precip_2d_sum": 10.0,
    "precip_3d_sum": 16.0,
    "precip_7d_sum": 38.0,
    "net_water_3d": 5.5,
    "soil_moisture_0_to_7cm": 0.34,
    "soil_moisture_7_to_28cm": 0.35,
    "soil_moisture_28_to_100cm": 0.36,
    "soil_top_lag1": 0.34,
    "soil_deep_lag1": 0.36,
    "et0_fao_evapotranspiration": 3.5,
    "relative_humidity_2m_mean": 84.0,
    "wind_speed_10m_max": 12.0,
    "wind_direction_10m_dominant": 75.0,
    "month_sin": 0.0,
    "month_cos": 1.0,
}

FEATURE_DESCRIPTIONS: list[dict[str, str]] = [
    {"name": "precipitation_sum", "unit": "mm", "description": "Daily total precipitation"},
    {"name": "rain_sum", "unit": "mm", "description": "Daily liquid rainfall"},
    {"name": "precipitation_hours", "unit": "hours", "description": "Hours with measurable precipitation"},
    {"name": "precip_2d_sum", "unit": "mm", "description": "Rolling 2-day cumulative precipitation"},
    {"name": "precip_3d_sum", "unit": "mm", "description": "Rolling 3-day cumulative precipitation"},
    {"name": "precip_7d_sum", "unit": "mm", "description": "Rolling 7-day cumulative precipitation"},
    {"name": "net_water_3d", "unit": "mm", "description": "3-day precipitation minus 3-day ET0"},
    {"name": "soil_moisture_0_to_7cm", "unit": "m³/m³", "description": "Topsoil volumetric water content (0–7 cm)"},
    {"name": "soil_moisture_7_to_28cm", "unit": "m³/m³", "description": "Subsurface soil moisture (7–28 cm)"},
    {"name": "soil_moisture_28_to_100cm", "unit": "m³/m³", "description": "Deep root-zone soil moisture (28–100 cm)"},
    {"name": "soil_top_lag1", "unit": "m³/m³", "description": "Previous day topsoil moisture"},
    {"name": "soil_deep_lag1", "unit": "m³/m³", "description": "Previous day deep soil moisture"},
    {"name": "et0_fao_evapotranspiration", "unit": "mm/day", "description": "FAO reference evapotranspiration"},
    {"name": "relative_humidity_2m_mean", "unit": "%", "description": "Daily mean 2m relative humidity"},
    {"name": "wind_speed_10m_max", "unit": "km/h", "description": "Daily maximum 10m wind speed"},
    {"name": "wind_direction_10m_dominant", "unit": "deg", "description": "Dominant 10m wind direction (0–360°)"},
    {"name": "month_sin", "unit": "cyclical", "description": "Sine encoding of calendar month"},
    {"name": "month_cos", "unit": "cyclical", "description": "Cosine encoding of calendar month"},
]

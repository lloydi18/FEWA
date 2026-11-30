# Model Artifacts

Place your trained and tuned XGBoost classifier JSON file here as:

`poblacion_lianga_tuned_xgb.json`

When this file is absent, the backend automatically uses `app/services/fallback_trainer.py` to train an 18-feature synthetic XGBoost model so the API and mobile app remain runnable during development.

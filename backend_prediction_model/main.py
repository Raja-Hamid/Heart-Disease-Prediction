import json
from pathlib import Path

import joblib
import pandas as pd
from fastapi import FastAPI, Request
from fastapi.encoders import jsonable_encoder
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from pydantic import BaseModel, Field

MODELS_DIR = Path(__file__).resolve().parent / "models"

log_model = joblib.load(MODELS_DIR / "logistic_model.pkl")
tree_model = joblib.load(MODELS_DIR / "decision_tree.pkl")
metrics = json.loads((MODELS_DIR / "metrics.json").read_text())

app = FastAPI(title="Heart Disease Prediction API")

# Lets the Flutter web build call the API during local development.
app.add_middleware(
    CORSMiddleware,
    allow_origin_regex=r"http://(localhost|127\.0\.0\.1)(:\d+)?",
    allow_methods=["POST"],
    allow_headers=["content-type"],
)


@app.exception_handler(RequestValidationError)
async def reject_invalid_input(_: Request, error: RequestValidationError):
    # The default handler repeats the bad value in its reply, which crashes for
    # values such as NaN that JSON cannot represent.
    details = [
        {key: e[key] for key in ("type", "loc", "msg")} for e in error.errors()
    ]
    return JSONResponse({"detail": jsonable_encoder(details)}, status_code=422)


class HeartData(BaseModel):
    """The 13 inputs, using the 0-based codes in heart.csv.

    The original UCI files use other codes (for example thal 3/6/7).
    The limits here are mirrored in the app's lib/models/heart_field.dart.
    """

    age: int = Field(ge=18, le=100, description="Years")
    sex: int = Field(ge=0, le=1, description="0 = female, 1 = male")
    cp: int = Field(
        ge=0,
        le=3,
        description="Chest pain: 0 = typical angina, 1 = atypical angina, "
        "2 = non-anginal pain, 3 = no chest pain (asymptomatic)",
    )
    trestbps: int = Field(ge=70, le=250, description="Resting blood pressure, mm Hg")
    chol: int = Field(ge=100, le=600, description="Serum cholesterol, mg/dl")
    fbs: int = Field(ge=0, le=1, description="Fasting blood sugar > 120 mg/dl")
    restecg: int = Field(
        ge=0,
        le=2,
        description="Resting ECG: 0 = normal, 1 = ST-T wave abnormality, "
        "2 = left ventricular hypertrophy",
    )
    thalach: int = Field(ge=60, le=220, description="Maximum heart rate, bpm")
    exang: int = Field(ge=0, le=1, description="Exercise-induced angina")
    oldpeak: float = Field(
        ge=0, le=10, allow_inf_nan=False, description="ST depression, mm"
    )
    slope: int = Field(
        ge=0, le=2, description="ST slope: 0 = upsloping, 1 = flat, 2 = downsloping"
    )
    ca: int = Field(ge=0, le=3, description="Major vessels seen on fluoroscopy")
    thal: int = Field(
        ge=0,
        le=2,
        description="Thallium test: 0 = normal, 1 = fixed defect, "
        "2 = reversible defect",
    )


class PredictionResponse(BaseModel):
    """Predictions are 1 for heart disease. Probabilities are of heart disease."""

    logistic_prediction: int
    logistic_probability: float
    logistic_accuracy: float
    decision_tree_prediction: int
    decision_tree_probability: float
    decision_tree_accuracy: float


def _accuracy(name: str) -> float:
    return metrics[name]["cross_validation"]["accuracy"]["mean"]


def _tree_probability(row: pd.DataFrame) -> float:
    """Share of diseased patients in the matching leaf, slightly smoothed.

    A leaf where every training patient was diseased would otherwise claim to
    be 100% certain. Smoothing never changes which side of 50% it falls on.
    """
    share = tree_model.predict_proba(row)[0][1]
    count = tree_model.tree_.n_node_samples[tree_model.apply(row)[0]]
    return float((share * count + 1) / (count + 2))


@app.post("/predict", response_model=PredictionResponse)
def predict(data: HeartData):
    # Selecting by name keeps the columns in the order used for training.
    row = pd.DataFrame([data.model_dump()])[list(log_model.feature_names_in_)]
    return PredictionResponse(
        logistic_prediction=int(log_model.predict(row)[0]),
        logistic_probability=round(float(log_model.predict_proba(row)[0][1]), 2),
        logistic_accuracy=_accuracy("logistic_model"),
        decision_tree_prediction=int(tree_model.predict(row)[0]),
        decision_tree_probability=round(_tree_probability(row), 2),
        decision_tree_accuracy=_accuracy("decision_tree"),
    )

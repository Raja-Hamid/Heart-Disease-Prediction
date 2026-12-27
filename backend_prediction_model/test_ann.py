import json

import joblib
import numpy as np
import pandas as pd
import pytest

pytest.importorskip("tensorflow", reason="needs requirements-ann.txt")

import keras
from sklearn.metrics import accuracy_score

from ann_model import AnnModel
from ann_training import AnnClassifier
from model_training import MODELS_DIR, load_data, split_data
from test_main import HIGH_RISK, LOW_RISK


def saved_model_probability(rows):
    network = keras.models.load_model(MODELS_DIR / "ann_model.h5")
    preprocessor = joblib.load(MODELS_DIR / "ann_preprocessor.pkl")
    return network.predict(preprocessor.transform(rows), verbose=0)[:, 0]


def test_saved_network_matches_the_proposal():
    network = keras.models.load_model(MODELS_DIR / "ann_model.h5")
    assert [type(layer).__name__ for layer in network.layers] == [
        "Dense", "Dropout", "Dense", "Dense",
    ]
    assert [layer.units for layer in network.layers if hasattr(layer, "units")] == [
        16, 8, 1,
    ]


def test_saved_model_separates_the_app_samples():
    low, high = saved_model_probability(pd.DataFrame([LOW_RISK, HIGH_RISK]))
    assert low < 0.5 < high


def test_saved_model_gives_the_recorded_test_accuracy():
    _, X_test, _, y_test = split_data(*load_data())
    recorded = json.loads((MODELS_DIR / "ann_metrics.json").read_text())
    accuracy = accuracy_score(y_test, saved_model_probability(X_test) >= 0.5)
    assert round(accuracy, 3) == recorded["ann_model"]["test_split"]["accuracy"]


def test_api_version_gives_the_same_answers_as_keras():
    X, _ = load_data()
    np.testing.assert_allclose(
        AnnModel(MODELS_DIR).probability(X), saved_model_probability(X), atol=1e-5
    )


def test_training_is_repeatable():
    X, y = load_data()
    first, second = (
        AnnClassifier(epochs=2).fit(X, y).predict_proba(X) for _ in range(2)
    )
    np.testing.assert_allclose(first, second, atol=1e-5)

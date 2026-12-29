import json

import pytest
from fastapi.testclient import TestClient

from main import ann_model, app, metrics
from model_training import load_data, split_data

client = TestClient(app)

# Same values as the sample buttons in the app.
LOW_RISK = dict(
    age=45, sex=0, cp=0, trestbps=120, chol=200, fbs=0, restecg=0,
    thalach=170, exang=0, oldpeak=0.5, slope=0, ca=0, thal=0,
)
HIGH_RISK = dict(
    age=68, sex=1, cp=3, trestbps=160, chol=280, fbs=1, restecg=2,
    thalach=110, exang=1, oldpeak=3.5, slope=1, ca=2, thal=2,
)


@pytest.mark.parametrize("sample, expected", [(LOW_RISK, 0), (HIGH_RISK, 1)])
def test_samples_give_the_result_they_promise(sample, expected):
    response = client.post("/predict", json=sample)
    assert response.status_code == 200
    body = response.json()
    assert body["logistic_prediction"] == expected
    assert body["ann_prediction"] == expected
    assert (body["ann_probability"] >= 0.5) == bool(expected)
    assert 0.5 < body["logistic_accuracy"] < 1
    assert 0.5 < body["ann_accuracy"] < 1


def test_served_network_gives_the_recorded_test_accuracy():
    _, X_test, _, y_test = split_data(*load_data())
    accuracy = ((ann_model.probability(X_test) >= 0.5) == y_test).mean()
    assert round(accuracy, 3) == metrics["ann_model"]["test_split"]["accuracy"]


@pytest.mark.parametrize(
    "field, value",
    [("age", 0), ("age", 450), ("cp", 4), ("thal", 3), ("thal", 7),
     ("sex", 2), ("oldpeak", -1), ("oldpeak", "NaN"), ("oldpeak", 1e39)],
)
def test_out_of_range_values_are_rejected(field, value):
    response = client.post("/predict", json={**LOW_RISK, field: value})
    assert response.status_code == 422
    assert response.json()["detail"][0]["loc"] == ["body", field]


@pytest.mark.parametrize("raw", ["NaN", "Infinity", "1e400", '"\\ud800"'])
def test_values_json_cannot_repeat_are_rejected(raw):
    body = json.dumps(LOW_RISK).replace('"oldpeak": 0.5', f'"oldpeak": {raw}')
    assert raw in body
    response = client.post(
        "/predict", content=body, headers={"Content-Type": "application/json"}
    )
    assert response.status_code == 422
    assert response.json()["detail"][0]["loc"] == ["body", "oldpeak"]


def test_missing_field_is_rejected():
    body = {k: v for k, v in LOW_RISK.items() if k != "age"}
    assert client.post("/predict", json=body).status_code == 422


def test_flutter_web_preflight_is_allowed():
    response = client.options(
        "/predict",
        headers={
            "Origin": "http://localhost:5000",
            "Access-Control-Request-Method": "POST",
            "Access-Control-Request-Headers": "content-type",
        },
    )
    assert response.status_code == 200

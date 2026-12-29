import json

import joblib
import numpy as np
import pandas as pd
import pytest
from sklearn.metrics import accuracy_score

from anfis_model import CENTRE_MAX, CENTRE_MIN, MIN_WIDTH, TERMS, AnfisClassifier
from anfis_training import CODE_NAMES, describe_codes, describe_rules
from model_training import MODELS_DIR, load_data, split_data
from test_main import HIGH_RISK, LOW_RISK


@pytest.fixture(scope="module")
def saved():
    return joblib.load(MODELS_DIR / "anfis_model.pkl")


def test_gradients_match_numerical_ones():
    X, y = load_data()
    model = AnfisClassifier(epochs=3).fit(X, y)
    inputs, target = model._scale(X), y.to_numpy(float)

    def loss():
        return np.mean((model._output(inputs) - target) ** 2)

    expected = model._gradients(inputs, target)
    for parameters, gradient in zip((model.centres_, model.widths_), expected):
        for index in np.ndindex(parameters.shape):
            original = parameters[index]
            parameters[index] = original + 1e-6
            above = loss()
            parameters[index] = original - 1e-6
            below = loss()
            parameters[index] = original
            assert gradient[index] == pytest.approx((above - below) / 2e-6, abs=1e-7)


def test_saved_model_separates_the_app_samples(saved):
    low, high = saved.predict_proba(pd.DataFrame([LOW_RISK, HIGH_RISK]))[:, 1]
    assert low < 0.5 < high


def test_saved_model_gives_the_recorded_test_accuracy(saved):
    _, X_test, _, y_test = split_data(*load_data())
    recorded = json.loads((MODELS_DIR / "anfis_metrics.json").read_text())
    accuracy = accuracy_score(y_test, saved.predict(X_test))
    assert round(accuracy, 3) == recorded["anfis_model"]["test_split"]["accuracy"]


def test_rules_explain_the_answer(saved):
    X, _ = load_data()
    strengths = saved.rule_strengths(X)
    np.testing.assert_allclose(strengths.sum(axis=1), 1)
    combined = (strengths * saved.rule_outputs(X)).sum(axis=1).clip(0, 1)
    np.testing.assert_allclose(combined, saved.predict_proba(X)[:, 1])


def test_rules_without_patients_fall_back_to_the_average_risk(saved):
    X, y = load_data()
    unused = saved.rule_strengths(X).sum(axis=0).argmin()
    risk = saved.rule_outputs(X)[:, unused]
    assert np.abs(risk - y.mean()).max() < 0.1


def test_training_moves_the_terms_and_lowers_the_loss(saved):
    assert np.abs(saved.centres_ - [0, 0.5, 1]).max() > 0.01
    assert saved.history_["loss"][-1] < saved.history_["loss"][0]


def test_terms_keep_their_order_under_large_steps():
    X, y = load_data()
    model = AnfisClassifier(features=2, epochs=30, step=0.5).fit(X, y)
    assert (model.centres_ >= CENTRE_MIN).all() and (model.centres_ <= CENTRE_MAX).all()
    assert (model.widths_ >= MIN_WIDTH).all()


def test_rule_file_belongs_to_the_saved_model(saved):
    X_train = split_data(*load_data())[0]
    assert (MODELS_DIR / "anfis_rules.txt").read_text() == describe_rules(saved, X_train)


def test_rule_text_uses_the_right_terms(saved):
    X_train = split_data(*load_data())[0]
    first_rule = describe_rules(saved, X_train).split("\n 1. IF ")[1].split("\n")[0]
    strongest = saved.rules_[saved.rule_strengths(X_train).mean(axis=0).argmax()]
    centres = saved.centres_[np.arange(len(strongest)), strongest]
    for condition, centre in zip(first_rule.split(" AND "), centres):
        expected = "Low" if centre <= 1 / 3 else "High" if centre >= 2 / 3 else "Medium"
        assert condition.endswith(f"is {expected}")


def test_code_legend_matches_the_rules_that_fire(saved):
    X, _ = load_data()
    strongest = saved.rules_[saved.rule_strengths(X).argmax(axis=1)]
    for i, name in enumerate(saved.selected_):
        if name in CODE_NAMES:
            for code in X[name].unique():
                term = TERMS[strongest[(X[name] == code).to_numpy(), i][0]]
                assert f"{code} ({CODE_NAMES[name][code]}) = {term}" in describe_codes(
                    saved, name
                )


def test_probabilities_stay_valid_outside_the_training_range(saved):
    X, _ = load_data()
    probability = saved.predict_proba(X * 100)
    assert np.isfinite(probability).all()
    assert (probability >= 0).all() and (probability <= 1).all()

"""Train the logistic regression and decision tree on heart.csv, report how good they are, and save them.

Run: python model_training.py   (overwrites the files in models/)
"""
import json
from pathlib import Path

import joblib
import pandas as pd
from sklearn.compose import ColumnTransformer
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import (
    accuracy_score,
    confusion_matrix,
    f1_score,
    precision_score,
    recall_score,
    roc_auc_score,
)
from sklearn.model_selection import (
    StratifiedKFold,
    cross_validate,
    train_test_split,
)
from sklearn.pipeline import make_pipeline
from sklearn.preprocessing import OneHotEncoder, StandardScaler
from sklearn.tree import DecisionTreeClassifier

BASE_DIR = Path(__file__).resolve().parent
MODELS_DIR = BASE_DIR / "models"
SEED = 42

# Codes with no natural order, so they are one-hot encoded.
CATEGORICAL = ["cp", "restecg", "slope", "thal"]
SCORING = ["accuracy", "precision", "recall", "f1", "roc_auc"]


def build_models(columns):
    numeric = [c for c in columns if c not in CATEGORICAL]
    preprocess = ColumnTransformer(
        [
            ("numeric", StandardScaler(), numeric),
            ("categorical", OneHotEncoder(handle_unknown="ignore"), CATEGORICAL),
        ]
    )
    return {
        "logistic_model": make_pipeline(preprocess, LogisticRegression(max_iter=1000)),
        # An unlimited tree memorises the training rows and only ever answers
        # 0% or 100%. These limits keep most of its leaves mixed.
        "decision_tree": DecisionTreeClassifier(
            max_depth=3, min_samples_leaf=10, random_state=SEED
        ),
    }


def load_data():
    df = pd.read_csv(BASE_DIR / "heart.csv")
    if df.isna().any(axis=None):
        raise ValueError("heart.csv has missing values")
    return df.drop("condition", axis=1), df["condition"]  # 1 = heart disease


def split_data(X, y):
    return train_test_split(X, y, test_size=0.2, random_state=SEED, stratify=y)


def folds():
    """The cross-validation folds that every model is scored on."""
    # With only 297 rows a single split is mostly luck, so the
    # cross-validated numbers are the ones to quote.
    return StratifiedKFold(n_splits=10, shuffle=True, random_state=SEED)


def evaluate(name, model, X, y, n_jobs=None):
    """Fit the model on the training split and return its metrics.

    Every model goes through here so that all of them see the same folds.
    """
    scores = cross_validate(
        model, X, y, cv=folds(), scoring=SCORING, n_jobs=n_jobs, error_score="raise"
    )

    X_train, X_test, y_train, y_test = split_data(X, y)
    model.fit(X_train, y_train)
    predicted = model.predict(X_test)
    probability = model.predict_proba(X_test)[:, 1]

    metrics = {
        "cross_validation": {
            s: {
                "mean": round(float(scores[f"test_{s}"].mean()), 3),
                "std": round(float(scores[f"test_{s}"].std()), 3),
                # Same fold order for every model, for paired comparisons.
                "folds": scores[f"test_{s}"].round(4).tolist(),
            }
            for s in SCORING
        },
        "test_split": {
            "accuracy": round(accuracy_score(y_test, predicted), 3),
            "precision": round(precision_score(y_test, predicted), 3),
            "recall": round(recall_score(y_test, predicted), 3),
            "f1": round(f1_score(y_test, predicted), 3),
            "roc_auc": round(roc_auc_score(y_test, probability), 3),
            "confusion_matrix": confusion_matrix(y_test, predicted).tolist(),
        },
    }

    print(f"\n{name}")
    for s, value in metrics["cross_validation"].items():
        print(
            f"  {s:<10} CV {value['mean']:.3f} +/- {value['std']:.3f}"
            f"   test split {metrics['test_split'][s]:.3f}"
        )
    print(f"  confusion matrix {metrics['test_split']['confusion_matrix']}")
    return metrics


def main():
    X, y = load_data()
    MODELS_DIR.mkdir(exist_ok=True)
    metrics = {}
    for name, model in build_models(X.columns).items():
        metrics[name] = evaluate(name, model, X, y)
        joblib.dump(model, MODELS_DIR / f"{name}.pkl")

    (MODELS_DIR / "metrics.json").write_text(json.dumps(metrics, indent=2) + "\n")
    print("\nModels and metrics saved in", MODELS_DIR)


if __name__ == "__main__":
    main()

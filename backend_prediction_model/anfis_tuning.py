"""Compare ANFIS settings on the 80% training split only.

Run: python anfis_tuning.py   (takes a minute or two, changes no files)
A step of 0 means the membership functions are not trained at all.
The 60 test rows play no part. The 10-fold scores in the README use all rows,
so for the ANFIS they may be slightly optimistic.
"""
import joblib
import numpy as np
import pandas as pd
from sklearn.model_selection import RepeatedStratifiedKFold, cross_validate

from anfis_model import AnfisClassifier
from model_training import load_data, split_data

SETTINGS = [
    dict(features=4, ridge=3.0, step=0.0, epochs=1),
    *(
        dict(features=4, ridge=ridge, step=step, epochs=epochs)
        for ridge in (1.0, 3.0)
        for step in (0.01, 0.03)
        for epochs in (20, 50)
    ),
    dict(features=3, ridge=3.0, step=0.03, epochs=20),
    dict(features=5, ridge=3.0, step=0.03, epochs=20),
]


def score(settings, X, y):
    # Other folds than the ones used for the final evaluation.
    cv = RepeatedStratifiedKFold(n_splits=10, n_repeats=3, random_state=7)
    scores = cross_validate(
        AnfisClassifier(**settings), X, y, cv=cv,
        scoring={"accuracy": "accuracy", "roc_auc": "roc_auc", "brier": "neg_brier_score"},
    )
    return {
        **settings,
        "accuracy": np.mean(scores["test_accuracy"]),
        "roc_auc": np.mean(scores["test_roc_auc"]),
        "brier": -np.mean(scores["test_brier"]),
    }


if __name__ == "__main__":
    X, _, y, _ = split_data(*load_data())
    rows = joblib.Parallel(n_jobs=4)(joblib.delayed(score)(s, X, y) for s in SETTINGS)
    table = pd.DataFrame(rows).sort_values("brier")  # lower is better
    print(table.round(4).to_string(index=False))

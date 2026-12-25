"""Explain the saved ANN with SHAP values.

Run: python explain_ann.py   (needs requirements-ann.txt, takes about a minute)
Writes shap.md and two figures to reports/.

A SHAP value is how far one input moves one patient's predicted probability away
from the average prediction. The 13 original fields are explained, not the 22
network inputs, so each category field counts as one feature.
"""
from ann_training import AnnClassifier, keras  # first, so its thread settings apply
from chart_style import BLUE, plt, save

import joblib
import numpy as np
import pandas as pd
import shap

from model_training import BASE_DIR, MODELS_DIR, SEED, load_data, split_data

REPORTS_DIR = BASE_DIR / "reports"
BACKGROUND_ROWS = 100


def load_ann():
    model = AnnClassifier()
    model.network_ = keras.models.load_model(MODELS_DIR / "ann_model.h5", compile=False)
    model.preprocessor_ = joblib.load(MODELS_DIR / "ann_preprocessor.pkl")
    return model


def explain(model, background, rows):
    def probability(values):
        return model.predict_proba(pd.DataFrame(values, columns=rows.columns))[:, 1]

    explainer = shap.PermutationExplainer(
        probability, shap.maskers.Independent(background, max_samples=len(background)),
        seed=SEED,
    )
    return explainer(rows)


def main():
    X, y = load_data()
    X_train = split_data(X, y)[0]
    model = load_ann()
    # float: the explainer mixes values from different columns in one array
    background = X_train.sample(BACKGROUND_ROWS, random_state=SEED).astype(float)
    values = explain(model, background, X.astype(float))

    importance = pd.Series(np.abs(values.values).mean(axis=0), index=X.columns)
    importance = importance.sort_values(ascending=False)
    REPORTS_DIR.mkdir(exist_ok=True)

    figure, axes = plt.subplots(figsize=(6.4, 4.4))
    bars = axes.barh(importance.index, importance * 100, color=BLUE, height=0.6)
    axes.bar_label(bars, fmt="%.1f", padding=3)
    axes.invert_yaxis()
    axes.set(
        title="What drives the ANN's predictions",
        xlabel="Mean absolute SHAP value (percentage points of predicted risk)",
    )
    axes.tick_params(axis="y", length=0)
    axes.spines["left"].set_visible(False)
    axes.set_xticks([])
    axes.spines["bottom"].set_visible(False)
    save(figure, REPORTS_DIR / "shap_importance.png")

    shap.plots.beeswarm(values, max_display=len(X.columns), show=False, plot_size=(7.5, 5.5))
    plt.xlabel("SHAP value (change in predicted probability of disease)")
    save(plt.gcf(), REPORTS_DIR / "shap_beeswarm.png")

    fuzzy = joblib.load(MODELS_DIR / "anfis_model.pkl").selected_
    lines = [
        "# What drives the ANN",
        "",
        "Written by `explain_ann.py`. Do not edit by hand.",
        "",
        f"SHAP values for all {len(X)} patients, measured against {BACKGROUND_ROWS} training",
        "patients. They describe how the network behaves, not what causes heart disease.",
        "",
        "| Rank | Field | Mean effect on predicted risk (percentage points) | Used by the ANFIS |",
        "|---|---|---|---|",
    ]
    for rank, (name, value) in enumerate(importance.items(), start=1):
        used = "yes" if name in fuzzy else ""
        lines.append(f"| {rank} | `{name}` | {value * 100:.1f} | {used} |")
    lines += [
        "",
        "![Importance](shap_importance.png)",
        "",
        "Each dot below is one patient. For `cp`, `thal`, `slope` and `restecg` the colour",
        "is a category code, not an amount.",
        "",
        "![Direction of each effect](shap_beeswarm.png)",
        "",
    ]
    (REPORTS_DIR / "shap.md").write_text("\n".join(lines))
    print(importance.round(4).to_string())
    print("Report saved in", REPORTS_DIR)


if __name__ == "__main__":
    main()

"""Compare all models on the same folds and write the figures and tables.

Run: python compare_models.py   (needs requirements-ann.txt, takes a minute or two)
Train the models first. Writes comparison.md and three figures to reports/.
"""
import json

from ann_training import AnnClassifier  # first, so its thread settings apply
from anfis_model import AnfisClassifier
from chart_style import AQUA, BLUE, MUTED, ORANGE, YELLOW, plt, save

import numpy as np
from matplotlib.colors import LinearSegmentedColormap
from scipy import stats
from sklearn.metrics import accuracy_score, confusion_matrix, roc_curve
from sklearn.model_selection import cross_val_predict

from model_training import BASE_DIR, MODELS_DIR, SCORING, build_models, folds, load_data

REPORTS_DIR = BASE_DIR / "reports"
# The two models under study are solid lines, the simple baselines dashed.
STYLE = {
    "ann_model": ("ANN", BLUE, "-"),
    "anfis_model": ("ANFIS", ORANGE, "-"),
    "logistic_model": ("Logistic regression", AQUA, "--"),
    "decision_tree": ("Decision tree", YELLOW, "--"),
}
HEADINGS = dict(zip(SCORING, ["Accuracy", "Precision", "Recall", "F1", "ROC-AUC"]))


def load_scores():
    scores = {}
    for file in ("metrics", "ann_metrics", "anfis_metrics"):
        scores |= json.loads((MODELS_DIR / f"{file}.json").read_text())
    return {name: scores[name]["cross_validation"] for name in STYLE}


def out_of_fold_probabilities(X, y, scores):
    """Each patient's probability from the model that did not train on them."""
    models = {
        "ann_model": AnnClassifier(),
        "anfis_model": AnfisClassifier(),
        **build_models(X.columns),
    }
    probabilities = {}
    for name in STYLE:
        jobs = 4 if name == "ann_model" else None
        probabilities[name] = cross_val_predict(
            models[name], X, y, cv=folds(), method="predict_proba", n_jobs=jobs
        )[:, 1]
        for (_, test), recorded in zip(folds().split(X, y), scores[name]["accuracy"]["folds"]):
            found = accuracy_score(y.iloc[test], probabilities[name][test] >= 0.5)
            if abs(found - recorded) > 1e-3:
                raise SystemExit(f"{name} differs from its saved metrics; retrain it first")
    return probabilities


def paired_difference(first, second):
    """Mean difference between two lists of fold scores, 95% interval, p-value."""
    difference = np.array(first) - np.array(second)
    count = len(difference)
    # Folds share most of their training rows, so a plain t-test is overconfident.
    # Nadeau and Bengio's correction adds the test/train size ratio.
    error = np.sqrt(difference.var(ddof=1) * (1 / count + 1 / (count - 1)))
    p_value = 2 * stats.t.sf(abs(difference.mean() / error), count - 1)
    margin = stats.t.ppf(0.975, count - 1) * error
    return difference.mean(), margin, p_value


def plot_roc(y, probabilities, scores):
    figure, axes = plt.subplots(figsize=(5.6, 5.2))
    axes.plot([0, 1], [0, 1], color=MUTED, linewidth=1, linestyle=":", label="Guessing (0.50)")
    for name, (label, color, line) in STYLE.items():
        x, height, _ = roc_curve(y, probabilities[name])
        auc = scores[name]["roc_auc"]["mean"]
        axes.plot(x, height, color=color, linestyle=line, label=f"{label} ({auc:.2f})")
    axes.set(
        xlabel="False positive rate (healthy patients flagged)",
        ylabel="True positive rate (sick patients found)",
        title="ROC curves from 10-fold cross-validation",
        xlim=(-0.01, 1.01), ylim=(-0.01, 1.01), aspect="equal",
    )
    axes.grid(True)
    handles, labels = axes.get_legend_handles_labels()
    axes.legend(
        handles[1:] + handles[:1], labels[1:] + labels[:1],
        loc="lower right", title="Model (mean AUC of the folds)", alignment="left",
    )
    save(figure, REPORTS_DIR / "roc_curves.png")


def plot_confusion(matrices):
    blues = LinearSegmentedColormap.from_list("blues", ["#eef5fe", "#257de0", "#0e3d7e"])
    figure, grid = plt.subplots(1, 4, figsize=(12, 3.4), sharey=True)
    for axes, (name, matrix) in zip(grid, matrices.items()):
        share = matrix / matrix.sum(axis=1, keepdims=True)
        axes.imshow(share, cmap=blues, vmin=0, vmax=1)
        for (row, column), count in np.ndenumerate(matrix):
            axes.text(
                column, row, f"{count}\n{share[row, column]:.0%}", ha="center", va="center",
                fontsize=12, color="white" if share[row, column] > 0.45 else "#191919",
            )
        axes.set_xticks([0, 1], ["Healthy", "Disease"])
        axes.set_yticks([0, 1], ["Healthy", "Disease"])
        axes.set(title=STYLE[name][0], xlabel="Predicted")
        axes.tick_params(length=0)
        axes.spines[:].set_visible(False)
        axes.axhline(0.5, color="white", linewidth=2)
        axes.axvline(0.5, color="white", linewidth=2)
    grid[0].set_ylabel("Actual")
    save(figure, REPORTS_DIR / "confusion_matrices.png")


def plot_training():
    ann = json.loads((MODELS_DIR / "ann_history.json").read_text())
    anfis = json.loads((MODELS_DIR / "anfis_history.json").read_text())
    figure, (loss, accuracy, fuzzy) = plt.subplots(1, 3, figsize=(12, 3.4), layout="constrained")
    for axes, key, title in (
        (loss, "loss", "ANN: loss (binary cross-entropy)"),
        (accuracy, "accuracy", "ANN: accuracy"),
    ):
        epochs = range(1, len(ann[key]) + 1)
        axes.plot(epochs, ann[key], color=BLUE, label="Training")
        axes.plot(epochs, ann[f"val_{key}"], color=ORANGE, label="Validation")
        axes.set_title(title)
        axes.legend()
    fuzzy.plot(range(len(anfis["loss"])), anfis["loss"], color=BLUE)
    fuzzy.set_title("ANFIS: training loss (mean squared error)")
    for axes in (loss, accuracy, fuzzy):
        axes.set_xlabel("Epoch")
        axes.set_ylim(bottom=0)
        axes.grid(True, axis="y")
    accuracy.set_ylim(0, 1)
    save(figure, REPORTS_DIR / "training_curves.png")


def write_tables(scores, matrices, patients):
    lines = [
        "# Model comparison",
        "",
        "Written by `compare_models.py`. Do not edit by hand.",
        "",
        f"All models are scored on the same stratified 10-fold cross-validation of {patients}",
        "patients. Values are the mean and standard deviation over the folds.",
        "",
        "| Model | " + " | ".join(HEADINGS.values()) + " |",
        "|---|" + "---|" * len(HEADINGS),
    ]
    for name, (label, *_) in STYLE.items():
        cells = [f"{scores[name][s]['mean']:.3f} ± {scores[name][s]['std']:.3f}" for s in HEADINGS]
        lines.append(f"| {label} | " + " | ".join(cells) + " |")

    lines += [
        "",
        "## Are the differences real?",
        "",
        "Paired t-test over the folds with the Nadeau-Bengio correction. A positive",
        "difference favours the first model. The p-values are not adjusted for the number",
        "of comparisons.",
        "",
        "| Comparison | Metric | Difference | 95% interval | p |",
        "|---|---|---|---|---|",
    ]
    for first, second in (
        ("ann_model", "anfis_model"),
        ("logistic_model", "ann_model"),
        ("logistic_model", "anfis_model"),
    ):
        for metric, heading in HEADINGS.items():
            mean, margin, p_value = paired_difference(
                scores[first][metric]["folds"], scores[second][metric]["folds"]
            )
            lines.append(
                f"| {STYLE[first][0]} vs {STYLE[second][0]} | {heading} | {mean:+.3f} "
                f"| {mean - margin:+.3f} to {mean + margin:+.3f} | {p_value:.2f} |"
            )

    lines += [
        "",
        "## Mistakes",
        "",
        "Every patient is predicted once, by a model that was not trained on them.",
        "",
        "| Model | Sick patients missed | Healthy patients flagged |",
        "|---|---|---|",
    ]
    for name, matrix in matrices.items():
        (healthy, flagged), (missed, found) = matrix
        lines.append(
            f"| {STYLE[name][0]} | {missed} of {missed + found} | {flagged} of {healthy + flagged} |"
        )
    lines += [
        "",
        "![Confusion matrices](confusion_matrices.png)",
        "",
        "The ROC curves pool the predictions of all folds. The numbers in the legend are",
        "the mean over the folds, as in the table above, so they can differ by about 0.01",
        "from the area under the drawn curve.",
        "",
        "![ROC curves](roc_curves.png)",
        "",
        "## Training",
        "",
        "Both curves are for the saved models, trained on the 80% training split. The ANFIS",
        "has no validation curve because it trains for a fixed number of epochs. The ANN's",
        "validation loss is below its training loss partly because dropout is only active",
        "during training, and the validation set is just 36 patients.",
        "",
        "![Training curves](training_curves.png)",
        "",
    ]
    (REPORTS_DIR / "comparison.md").write_text("\n".join(lines))


def main():
    X, y = load_data()
    REPORTS_DIR.mkdir(exist_ok=True)
    scores = load_scores()
    probabilities = out_of_fold_probabilities(X, y, scores)
    matrices = {name: confusion_matrix(y, p >= 0.5) for name, p in probabilities.items()}
    plot_roc(y, probabilities, scores)
    plot_confusion(matrices)
    plot_training()
    write_tables(scores, matrices, len(y))
    print("Report saved in", REPORTS_DIR)


if __name__ == "__main__":
    main()

"""Train the ANFIS from the project proposal and write out its fuzzy rules.

Run: python anfis_training.py   (needs only requirements.txt)
Overwrites the anfis_* files in models/.
"""
import json

import joblib
import numpy as np

from anfis_model import TERMS, AnfisClassifier
from model_training import MODELS_DIR, evaluate, load_data, split_data


CODE_NAMES = {
    "cp": ["typical angina", "atypical angina", "non-anginal pain", "no chest pain"],
    "thal": ["normal", "fixed defect", "reversible defect"],
    "ca": ["0 vessels", "1 vessel", "2 vessels", "3 vessels"],
}


def describe_codes(model, name):
    """The term that fits each code of a field best, read from the trained model."""
    i = model.selected_.index(name)
    codes = np.arange(len(CODE_NAMES[name]))
    scaled = np.clip(codes * model.scaler_.scale_[i] + model.scaler_.min_[i], 0, 1)
    distance = np.abs(scaled[:, None] - model.centres_[i]) / model.widths_[i]
    terms = distance.argmin(axis=1)
    return f"  {name}: " + ", ".join(
        f"{code} ({CODE_NAMES[name][code]}) = {TERMS[terms[code]]}" for code in codes
    )


def describe_rules(model, X):
    """The rule base as text, with the most used rules first."""
    strengths = model.rule_strengths(X)
    outputs = model.rule_outputs(X)
    share = strengths.mean(axis=0)
    average = (strengths * outputs).sum(axis=0) / strengths.sum(axis=0)
    patients = np.bincount(strengths.argmax(axis=1), minlength=len(model.rules_))
    centres = model.scaler_.inverse_transform(model.centres_.T).T

    lines = ["Where each term is centred, in the units of heart.csv:"]
    for name, values in zip(model.selected_, centres):
        terms = ", ".join(f"{t} = {v:.2f}" for t, v in zip(TERMS, values))
        lines.append(f"  {name}: {terms}")
    lines += ["", "The best fitting term for each code (neighbouring terms overlap):"]
    lines += [describe_codes(model, name) for name in model.selected_ if name in CODE_NAMES]
    lines += [
        "",
        "Each rule's risk is a linear formula of the inputs scaled to 0-1. 'risk' is",
        "its average over the training patients, weighted by how strongly the rule",
        "applies to each. One rule can go outside 0-1; the final answer is limited to",
        "0-1. 'share' is how much the rule contributes to all answers, and 'patients'",
        "is how many training patients it is the strongest rule for.",
        "Rules with few patients are guesses rather than findings. The "
        f"{(patients == 0).sum()} of {len(patients)} rules",
        "that are never the strongest for anyone are left out of this list.",
        "",
    ]
    listed = [r for r in np.argsort(-share) if patients[r]]
    for number, r in enumerate(listed, start=1):
        conditions = " AND ".join(
            f"{name} is {TERMS[t]}" for name, t in zip(model.selected_, model.rules_[r])
        )
        *weights, constant = model.consequents_[r]
        formula = "".join(
            f" {w:+.2f}*{name}" for name, w in zip(model.selected_, weights)
        )
        lines.append(
            f"{number:>2}. IF {conditions}\n"
            f"      THEN risk = {constant:.2f}{formula}\n"
            f"      (risk {average[r]:.2f}, share {share[r]:.1%}, patients {patients[r]})"
        )
    return "\n".join(lines) + "\n"


def main():
    X, y = load_data()
    model = AnfisClassifier()
    metrics = {"anfis_model": evaluate("anfis_model", model, X, y)}
    X_train = split_data(X, y)[0]

    MODELS_DIR.mkdir(exist_ok=True)
    joblib.dump(model, MODELS_DIR / "anfis_model.pkl")
    (MODELS_DIR / "anfis_rules.txt").write_text(describe_rules(model, X_train))
    (MODELS_DIR / "anfis_history.json").write_text(json.dumps(model.history_) + "\n")
    (MODELS_DIR / "anfis_metrics.json").write_text(json.dumps(metrics, indent=2) + "\n")
    print(f"  features {model.selected_}, training loss "
          f"{model.history_['loss'][0]:.4f} -> {model.history_['loss'][-1]:.4f}")
    print("\nModel, rules and metrics saved in", MODELS_DIR)


if __name__ == "__main__":
    main()

# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Layout

Two independent halves joined by a single HTTP call:

- `backend_prediction_model/`: FastAPI service and scikit-learn training script
- `heart_disease_predicion_app/`: Flutter client ("HeartGuard AI"). "predicion" is misspelled in the directory, the Dart package name and the imports, so don't "correct" it in one place only.

## Commands

Backend (Python 3.10 to 3.14, from `backend_prediction_model/`):

```bash
pip install -r requirements-dev.txt     # requirements.txt plus test tools
python -m uvicorn main:app --reload     # POST http://127.0.0.1:8000/predict, docs at /docs
python model_training.py                # overwrites models/*.pkl and metrics.json
pip install -r requirements-ann.txt     # adds TensorFlow, Matplotlib and SHAP, not needed by the API
python ann_training.py                  # overwrites models/ann_*; takes a few minutes
python anfis_training.py                # overwrites models/anfis_*; a few seconds, no TensorFlow
python compare_models.py                # rewrites reports/ (comparison); run after any retraining
python explain_ann.py                   # rewrites reports/ (SHAP)
python -m pytest                        # one test: python -m pytest -k "missing_field"
```

App (Flutter 3.50+, from `heart_disease_predicion_app/`):

```bash
flutter pub get    # without this, analyze reports hundreds of false errors
flutter analyze
flutter test       # one test: flutter test --plain-name "an empty choice is blocked"
flutter run        # start the backend first
flutter run --dart-define=API_URL=http://<computer-ip>:8000   # physical phone; run uvicorn with --host 0.0.0.0
```

## Architecture

Request flow: `InputScreen` → `ApiService.predict` → `POST /predict` → both models run → `PredictionResult` → `ResultScreen`.

**The input definition lives in three places that must agree:** `heartSections` in `lib/models/heart_field.dart` (keys, ranges, option codes), `HeartData` in `main.py` (same keys and ranges) and the columns of `heart.csv`. The response keys are matched in `PredictionResponse` (`main.py`) and `PredictionResult.fromJson`.

**Category codes are 0-based** as in `heart.csv` (e.g. `thal` 0/1/2). The original UCI codes (`thal` 3/6/7) that many sources describe are wrong here.

**Models:** `logistic_model.pkl` is a pipeline that includes its own scaling and one-hot encoding; `decision_tree.pkl` takes the raw columns and is only a baseline for the comparison; the API does not load it. Both need a DataFrame with named columns. The tree is deliberately depth-limited, because an unlimited one memorises the data and only outputs 0 or 1. The accuracy shown in the app comes from `models/metrics.json` and `models/ann_metrics.json`, so commit them together with the `.pkl` files, `ann_model.h5` and `ann_weights.npz`. The files are tied to the scikit-learn version pinned in `requirements.txt`; retrain after changing it.

**ANN:** `AnnClassifier` in `ann_training.py` wraps the Keras network as a scikit-learn model so that `evaluate()` in `model_training.py` scores every model on the same folds. Send any new model through `evaluate()` too, or the comparison is not paired. The API serves the ANN through `ann_model.py`, a NumPy forward pass over `ann_weights.npz`, so `requirements.txt` stays free of TensorFlow. If the architecture or an activation changes in `ann_training.py`, change `ann_model.py` too; `test_ann.py` checks that the two agree. `test_ann.py` is skipped when TensorFlow is missing.

**ANFIS:** `anfis_model.py` is a NumPy implementation (the PyPI `anfis` package is Python 2 only); `AnfisClassifier` stays in its own module so that the pickle can be loaded elsewhere. `anfis_tuning.py` compares settings on the 80% training split only; training the membership functions scored slightly worse there than leaving them fixed, but the proposal requires hybrid learning. Consequents are solved around the average risk, so rules without patients fall back to it rather than to 0 ("healthy").

**Flutter:** GetX is used only for routing (`AppRoutes`); state is plain `StatefulWidget`. `ResultScreen` is opened with `Get.to` because it takes the result as a constructor argument. Colours and text styles are in `lib/theme.dart`; the form and the result use `PageScaffold`, which scrolls when content does not fit.

**Design:** the look comes from ECG print-outs (`lib/widgets/ecg.dart`): dark ink on a rose grid, with one heartbeat per answered question as the form's progress bar. Red, green and amber are only for results and errors. The font (Atkinson Hyperlegible Next, OFL) is bundled in `assets/fonts/`.

**Keep the form fields in a `Column`, not a `ListView`.** A lazy list unmounts fields that are scrolled away, and `Form` then skips validating them.

## Project direction

`Project_Proposal.tex` is the proposal for a university course project (Neural Networks & Fuzzy Logic): compare a Keras ANN with an ANFIS model on this dataset, add SHAP explanations, and serve the better model through this FastAPI and Flutter stack. The ANN and ANFIS are trained and evaluated; the comparison and SHAP results are in `backend_prediction_model/reports/`. The ANN, the better of the two on average, is served next to logistic regression. The project is marked as completed in `README.markdown`; its screenshots are in `docs/screenshots/`, so retake them when a screen changes. `Reference Format.tex` is a report on an unrelated topic, kept as the LaTeX formatting template.

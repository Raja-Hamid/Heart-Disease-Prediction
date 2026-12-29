# Heart Disease Prediction App

![Status: completed](https://img.shields.io/badge/status-completed-brightgreen)
![Python 3.10 to 3.14](https://img.shields.io/badge/python-3.10%20to%203.14-blue)
![Flutter 3.50+](https://img.shields.io/badge/flutter-3.50%2B-blue)

Estimates the likelihood of heart disease from 13 health measurements. A FastAPI backend runs two models, a logistic regression and a neural network, and a Flutter app ("HeartGuard AI") collects the inputs and shows both results.

It was built as a university project that compares a neural network (ANN) with a neuro-fuzzy model (ANFIS). **The project is completed.**

This is a student project for education only. It is not a medical diagnosis.

**Contents:** [Screenshots](#screenshots) · [Results](#results) · [How it works](#how-it-works) · [Backend](#backend) · [Mobile app](#mobile-app) · [Input values](#input-values)

## Screenshots

| Welcome | A question | Your answers |
|:---:|:---:|:---:|
| <img src="docs/screenshots/welcome.png" alt="Welcome screen" width="250"> | <img src="docs/screenshots/question.png" alt="A question screen" width="250"> | <img src="docs/screenshots/answers.png" alt="Your answers screen" width="250"> |

| Lower risk | Higher risk | Models disagree |
|:---:|:---:|:---:|
| <img src="docs/screenshots/low.png" alt="Lower risk screen" width="250"> | <img src="docs/screenshots/high.png" alt="Higher risk screen" width="250"> | <img src="docs/screenshots/inconclusive.png" alt="Models disagree screen" width="250"> |

## Results

Mean of a stratified 10-fold cross-validation on the 297 patients in `heart.csv`. Every model is scored on the same folds.

| Model | Accuracy | Precision | Recall | F1 | ROC-AUC |
|---|---|---|---|---|---|
| Logistic regression | 0.852 | 0.879 | 0.796 | 0.833 | 0.906 |
| Neural network (ANN) | 0.839 | 0.848 | 0.797 | 0.818 | 0.874 |
| Decision tree (depth 3) | 0.786 | 0.797 | 0.733 | 0.759 | 0.843 |
| Neuro-fuzzy (ANFIS) | 0.779 | 0.804 | 0.697 | 0.740 | 0.852 |

- **ANN or ANFIS:** the ANN scores higher on all five measures, so the app uses it. With only 297 patients the difference is not statistically significant (accuracy p = 0.19).
- **Logistic regression** does at least as well as the ANN on almost every measure, so the app shows the two side by side. The difference between them is not significant either (accuracy p = 0.66).
- **Project targets:** neither the ANN nor the ANFIS reached the targets set at the start (85% accuracy, 0.85 precision, recall and F1, 0.88 ROC-AUC). The ANN came close on accuracy, precision and ROC-AUC.
- **Missed patients:** logistic regression and the ANN each miss 28 of the 137 patients with heart disease.

### Model comparison

Full report: [comparison.md](backend_prediction_model/reports/comparison.md), with the significance tests.

![Confusion matrices of the four models](backend_prediction_model/reports/confusion_matrices.png)

![ROC curves of the four models](backend_prediction_model/reports/roc_curves.png)

![Training curves of the ANN and the ANFIS](backend_prediction_model/reports/training_curves.png)

### What drives the neural network

Full report: [shap.md](backend_prediction_model/reports/shap.md). The thallium test (`thal`), the number of major vessels seen (`ca`), chest pain type (`cp`) and ST slope (`slope`) matter most. This describes how the network behaves, not what causes heart disease.

![SHAP importance of each field](backend_prediction_model/reports/shap_importance.png)

![SHAP value of each patient](backend_prediction_model/reports/shap_beeswarm.png)

### Fuzzy rules

The ANFIS can be read as IF-THEN rules over four fields: [anfis_rules.txt](backend_prediction_model/models/anfis_rules.txt).

## How it works

```mermaid
flowchart LR
    A[Flutter app<br>13 inputs] -->|POST /predict| B[FastAPI<br>checks the ranges]
    B --> C[Logistic regression]
    B --> D[Neural network<br>in NumPy]
    C --> E[Result screen]
    D --> E
```

If the two models disagree, the app says the result is inconclusive.

The app asks one question at a time. A heart made of points of light fills up with every answer, and takes the colour of the result: green for lower risk, red for higher risk and amber when the models disagree.

| Folder | Contents |
|---|---|
| `backend_prediction_model/` | API, training scripts, saved models, reports and tests |
| `heart_disease_predicion_app/` | Flutter app and its tests |

## Backend

Requires Python 3.10 to 3.14 (the pinned scikit-learn has no ready-made package for 3.15). If `python3 --version` shows another version, use for example `python3.13` in the `venv` command below.

```bash
git clone https://github.com/Raja-Hamid/Heart-Disease-Prediction.git
cd Heart-Disease-Prediction/backend_prediction_model
python3 -m venv .venv
source .venv/bin/activate        # Windows: .venv\Scripts\activate
pip install -r requirements.txt
python -m uvicorn main:app --reload
```

Open http://127.0.0.1:8000/docs to try the API in a browser. Predictions are sent as `POST /predict`:

```json
{
    "age": 63,
    "sex": 1,
    "cp": 0,
    "trestbps": 145,
    "chol": 233,
    "fbs": 1,
    "restecg": 2,
    "thalach": 150,
    "exang": 0,
    "oldpeak": 2.3,
    "slope": 2,
    "ca": 0,
    "thal": 1
}
```

`POST /predict` answers with a prediction (1 = heart disease), a probability of heart disease and the cross-validated accuracy for each model, as `logistic_*` and `ann_*`.

To retrain the logistic regression and the decision tree: `python model_training.py`. The decision tree is only used in the comparison.

To run the tests: `pip install -r requirements-dev.txt`, then `python -m pytest`

The training scripts (`model_training.py`, `ann_training.py`, `anfis_training.py`) print the scores and save them to the metrics files in `models/`.

The neural network's accuracy also depends on its random seed: in a separate check (5-fold, repeated twice), changing only the seed moved it between 0.820 and 0.845, against 0.838 for logistic regression.

### Neural network

`ann_training.py` trains the neural network from the project proposal in Keras (16 and 8 ReLU units, 20% dropout, early stopping) and scores it on the same cross-validation folds as the other models. The API runs the saved network with NumPy (`ann_model.py`), so TensorFlow, a large install, is only needed for training:

```bash
pip install -r requirements-ann.txt
python ann_training.py            # takes a few minutes
```

It has 22 inputs rather than 13, because one-hot encoding splits the four category fields into 13 columns.

### Neuro-fuzzy model

```bash
python anfis_training.py          # needs only requirements.txt
python anfis_tuning.py            # optional: compares the settings, changes no files
```

This trains a first-order Sugeno ANFIS with three Gaussian terms (Low, Medium, High) for each of the four most informative fields: `ca`, `thal`, `cp` and `thalach`. Its IF-THEN rules are written to `models/anfis_rules.txt`. It is implemented in `anfis_model.py` because the `anfis` package only runs on Python 2. The API does not use it, because the neural network scored better on average.

Training the membership functions does not help on this little data. The same model with fixed, evenly spaced terms (`epochs=1, step=0, ridge=3`) scores 0.809 accuracy and 0.867 ROC-AUC in the 10-fold cross-validation, against 0.779 and 0.852 when they are trained.

### Comparison and explanation

The written results are in [`reports/comparison.md`](backend_prediction_model/reports/comparison.md) (scores, significance tests, confusion matrices, ROC and training curves) and [`reports/shap.md`](backend_prediction_model/reports/shap.md) (which fields drive the neural network). To write them again after retraining:

```bash
pip install -r requirements-ann.txt
python compare_models.py
python explain_ann.py
```

## Mobile app

Requires Flutter 3.50 or later. Start the backend first.

```bash
cd heart_disease_predicion_app
flutter pub get
flutter run
```

The Android emulator, iOS simulator, desktop and Chrome find a backend on the same computer automatically. A physical phone needs the computer's address on the local network:

```bash
# in backend_prediction_model
python -m uvicorn main:app --host 0.0.0.0

# in heart_disease_predicion_app
flutter run --dart-define=API_URL=http://<computer-ip>:8000
```

To run the tests: `flutter test`

## Input values

`heart.csv` is a cleaned copy of the UCI Cleveland heart disease data. Its category codes start at 0 and differ from the original UCI files, which for example use 3, 6 and 7 for `thal`. The API rejects values outside the ranges below.

| Field | Meaning | Values |
|---|---|---|
| `age` | Age in years | 18 to 100 |
| `sex` | Sex | 0 = female, 1 = male |
| `cp` | Chest pain | 0 = typical angina, 1 = atypical angina, 2 = non-anginal pain, 3 = no chest pain (asymptomatic) |
| `trestbps` | Resting blood pressure (mm Hg) | 70 to 250 |
| `chol` | Serum cholesterol (mg/dl) | 100 to 600 |
| `fbs` | Fasting blood sugar over 120 mg/dl | 0 = no, 1 = yes |
| `restecg` | Resting ECG | 0 = normal, 1 = ST-T wave abnormality, 2 = left ventricular hypertrophy |
| `thalach` | Maximum heart rate (bpm) | 60 to 220 |
| `exang` | Exercise-induced angina | 0 = no, 1 = yes |
| `oldpeak` | ST depression (mm) | 0 to 10 |
| `slope` | Slope of the peak exercise ST segment | 0 = upsloping, 1 = flat, 2 = downsloping |
| `ca` | Major vessels seen on fluoroscopy | 0 to 3 |
| `thal` | Thallium stress test | 0 = normal, 1 = fixed defect, 2 = reversible defect |

The training target is `condition` (0 = no heart disease, 1 = heart disease).

## Credits

The app uses the typeface [Bricolage Grotesque](https://github.com/ateliertriay/bricolage) under the SIL Open Font License ([licence text](heart_disease_predicion_app/assets/fonts/OFL.txt)).

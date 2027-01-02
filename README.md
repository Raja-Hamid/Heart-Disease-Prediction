<div align="center">

<img src="docs/media/icon.webp" width="112" alt="HeartGuard AI app icon">

# HeartGuard AI

**Heart disease risk estimates from two machine learning models.**

A student project: a Flutter app for iOS and Android asks 13 questions about heart test results, and a Python API estimates the chance of heart disease with a logistic regression and a neural network. It also compares that network with a neuro-fuzzy model.

![Flutter 3.50+](https://img.shields.io/badge/Flutter-3.50%2B-02569B?style=flat&logo=flutter&logoColor=white)
![Platforms: iOS and Android](https://img.shields.io/badge/Platforms-iOS%20%7C%20Android-444?style=flat)
![Backend: FastAPI](https://img.shields.io/badge/Backend-FastAPI-009688?style=flat&logo=fastapi&logoColor=white)
![Models: scikit-learn and Keras](https://img.shields.io/badge/Models-scikit--learn%20%7C%20Keras-444?style=flat)

<img src="docs/media/demo.webp" width="300" alt="Answering the 13 questions while a heart made of points of light fills up, then a lower-risk result in green and a higher-risk result in red">

[Watch the full-quality video](docs/media/demo.mp4)

</div>

> [!IMPORTANT]
> This is a student project for education only. It is not a medical diagnosis. If you have symptoms or concerns, talk to a doctor.

## Screenshots

| Welcome | A question | Your answers |
| :---: | :---: | :---: |
| <img src="docs/media/welcome.webp" width="200" alt="Welcome screen with a glowing heart made of points of light, a Begin button and the medical disclaimer"> | <img src="docs/media/question.webp" width="200" alt="Question 8 of 13, the highest heart rate, set to 150 bpm on a scale below a partly filled heart"> | <img src="docs/media/your-answers.webp" width="200" alt="List of all the answers to check before asking for the estimate"> |

| Lower risk | Higher risk | Models disagree |
| :---: | :---: | :---: |
| <img src="docs/media/lower-risk.webp" width="200" alt="Lower-risk result in green: 1% from the logistic regression and 4% from the neural network"> | <img src="docs/media/higher-risk.webp" width="200" alt="Higher-risk result in red: over 99% from both models"> | <img src="docs/media/models-disagree.webp" width="200" alt="Inconclusive result in amber: 69% from the logistic regression and 30% from the neural network"> |

The screenshots and video show made-up answers on an iPhone 17e simulator, with the real backend running.

## Features

- **One question at a time.** Each of the 13 questions has its own screen, most with a short explanation in plain words.
- **Numbers by scale or keyboard.** Drag the scale or type the number. Values outside the accepted range are blocked.
- **A heart that fills up.** A turning 3D heart made of points of light fills with every answer and takes the colour of the result.
- **Two models side by side.** The result shows each model's probability and how often it was right in testing.
- **Inconclusive when they disagree.** If the two models give different answers, the app says so instead of choosing one.
- **Check and change.** All the answers are listed before they are sent, and any of them can be changed.
- **Examples.** A low-risk and a high-risk example fill in every answer.
- **Accessibility.** Screen readers, large text and reduced motion are supported.

## How it works

```mermaid
flowchart LR
    A[Flutter app<br>13 inputs] -->|POST /predict| B[FastAPI<br>checks the ranges]
    B --> C[Logistic regression]
    B --> D[Neural network<br>in NumPy]
    C --> E[Result screen]
    D --> E
```

The result is green for lower risk, red for higher risk and amber when the models disagree. The fields, their ranges and the category codes are listed in [Input values](docs/input-values.md).

## Results

Mean of a stratified 10-fold cross-validation on the 297 patients in `heart.csv`. Every model is scored on the same folds.

| Model | Accuracy | Precision | Recall | F1 | ROC-AUC |
| --- | --- | --- | --- | --- | --- |
| Logistic regression | 0.852 | 0.879 | 0.796 | 0.833 | 0.906 |
| Neural network (ANN) | 0.839 | 0.848 | 0.797 | 0.818 | 0.874 |
| Decision tree (depth 3) | 0.786 | 0.797 | 0.733 | 0.759 | 0.843 |
| Neuro-fuzzy (ANFIS) | 0.779 | 0.804 | 0.697 | 0.740 | 0.852 |

- **ANN or ANFIS:** the ANN scores higher on all five measures, so the app uses it. With only 297 patients the difference is not statistically significant (accuracy p = 0.19).
- **Logistic regression** does at least as well as the ANN on almost every measure, so the app shows the two side by side. The difference between them is not significant either (accuracy p = 0.66).
- **Project targets:** neither the ANN nor the ANFIS reached the targets set at the start (85% accuracy, 0.85 precision, recall and F1, 0.88 ROC-AUC). The ANN came close on accuracy, precision and ROC-AUC.
- **Missed patients:** logistic regression and the ANN each miss 28 of the 137 patients with heart disease.
- **What drives the neural network:** the thallium test (`thal`), the number of major vessels seen (`ca`), chest pain type (`cp`) and ST slope (`slope`) matter most. This describes how the network behaves, not what causes heart disease.

![Confusion matrices of the four models](backend_prediction_model/reports/confusion_matrices.png)

More detail:

- [Charts](docs/charts.md): ROC curves, training curves and SHAP charts
- [Model comparison](backend_prediction_model/reports/comparison.md), with the significance tests
- [SHAP report](backend_prediction_model/reports/shap.md): the effect of each field on the neural network
- [Fuzzy rules](backend_prediction_model/models/anfis_rules.txt): the ANFIS as IF-THEN rules over four fields

## Tech stack

| Part | What it uses |
| --- | --- |
| App | Flutter, with `StatefulWidget` state and [`get`](https://pub.dev/packages/get) for routing |
| Heart, scale and result bars | `CustomPainter`; drawn in code |
| Networking | [`http`](https://pub.dev/packages/http) |
| API | FastAPI and Uvicorn, with Pydantic range checks |
| Logistic regression, decision tree | scikit-learn |
| Neural network | Keras for training, NumPy for predictions |
| Neuro-fuzzy model (ANFIS) | Written in NumPy |
| Explanation | SHAP |
| Testing | `flutter_test` and pytest |

## Getting started

### Requirements

- Flutter 3.50 or later
- Python 3.10 to 3.14 (the pinned scikit-learn has no ready-made package for 3.15). If `python3 --version` shows another version, use for example `python3.13` in the `venv` command below.
- For iOS: a Mac with Xcode
- For Android: the Android SDK and JDK 17 or later

### Run it

Start the backend first:

```sh
git clone https://github.com/Raja-Hamid/Heart-Disease-Prediction.git
cd Heart-Disease-Prediction/backend_prediction_model
python3 -m venv .venv
source .venv/bin/activate        # Windows: .venv\Scripts\activate
pip install -r requirements.txt
python -m uvicorn main:app --reload
```

Then, in a second terminal, from the `Heart-Disease-Prediction` folder:

```sh
cd heart_disease_predicion_app
flutter pub get
flutter run
```

### Configuration

The Android emulator, iOS simulator, desktop and Chrome find a backend on the same computer automatically. A physical phone needs the computer's address on the local network:

```sh
# in backend_prediction_model
python -m uvicorn main:app --host 0.0.0.0

# in heart_disease_predicion_app
flutter run --dart-define=API_URL=http://<computer-ip>:8000
```

### Backend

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

The answer has a prediction (1 = heart disease), a probability of heart disease and the cross-validated accuracy for each model, as `logistic_*` and `ann_*`.

The trained models are in the repository. To train them again, see [Training the models](docs/training.md).

## Project structure

| Folder | Contents |
| --- | --- |
| `heart_disease_predicion_app/lib/` | The app: screens, widgets, the 13 fields, the API client and the theme |
| `heart_disease_predicion_app/test/` | App tests |
| `backend_prediction_model/` | API, training scripts, data set and backend tests |
| `backend_prediction_model/models/` | Saved models and their scores |
| `backend_prediction_model/reports/` | Model comparison and SHAP reports, with charts |
| `docs/` | Input values, training, charts, and the images and video on this page |

## Tests

```sh
# in heart_disease_predicion_app
flutter test

# in backend_prediction_model
pip install -r requirements-dev.txt
python -m pytest
```

The app tests use a stand-in for the server, so they run without the backend. The neural network's training tests are skipped unless TensorFlow is installed (`requirements-ann.txt`).

## Notes

- This was a university project to compare a neural network with a neuro-fuzzy model. It is completed.
- The models were trained on 297 patients from one data set, so their scores say little about other groups of people.
- `heart.csv` is a cleaned copy of the UCI Cleveland data with category codes that start at 0. Codes from the original UCI files do not work here; see [Input values](docs/input-values.md).

## Credits

- Data: the [UCI heart disease data set](https://archive.ics.uci.edu/dataset/45/heart+disease) (Cleveland).
- Typeface: [Bricolage Grotesque](https://github.com/ateliertriay/bricolage) under the SIL Open Font License ([licence text](heart_disease_predicion_app/assets/fonts/OFL.txt)).

# Training the models

How each model is trained, compared and explained. [Back to the README](../README.md)

The trained models are in the repository, so none of this is needed to run the app. Run the commands from `backend_prediction_model/` with the virtual environment active.

The training scripts (`model_training.py`, `ann_training.py`, `anfis_training.py`) print the scores and save them to the metrics files in `models/`. Every model is scored on the same cross-validation folds.

## Logistic regression and decision tree

```sh
python model_training.py
```

The decision tree is only used in the comparison.

## Neural network

`ann_training.py` trains the neural network from the project proposal in Keras (16 and 8 ReLU units, 20% dropout, early stopping). The API runs the saved network with NumPy (`ann_model.py`), so TensorFlow, a large install, is only needed for training:

```sh
pip install -r requirements-ann.txt
python ann_training.py            # takes a few minutes
```

It has 22 inputs rather than 13, because one-hot encoding splits the four category fields into 13 columns.

The network's accuracy also depends on its random seed: in a separate check (5-fold, repeated twice), changing only the seed moved it between 0.820 and 0.845, against 0.838 for logistic regression.

## Neuro-fuzzy model

```sh
python anfis_training.py          # needs only requirements.txt
python anfis_tuning.py            # optional: compares the settings, changes no files
```

This trains a first-order Sugeno ANFIS with three Gaussian terms (Low, Medium, High) for each of the four most informative fields: `ca`, `thal`, `cp` and `thalach`. Its IF-THEN rules are written to [`models/anfis_rules.txt`](../backend_prediction_model/models/anfis_rules.txt). It is implemented in `anfis_model.py` because the `anfis` package only runs on Python 2. The API does not use it, because the neural network scored better on average.

Training the membership functions does not help on this little data. The same model with fixed, evenly spaced terms (`epochs=1, step=0, ridge=3`) scores 0.809 accuracy and 0.867 ROC-AUC in the 10-fold cross-validation, against 0.779 and 0.852 when they are trained.

## Comparison and explanation

The written results are in [comparison.md](../backend_prediction_model/reports/comparison.md) (scores, significance tests, confusion matrices, ROC and training curves) and [shap.md](../backend_prediction_model/reports/shap.md) (which fields drive the neural network). To write them again after retraining:

```sh
pip install -r requirements-ann.txt
python compare_models.py
python explain_ann.py
```

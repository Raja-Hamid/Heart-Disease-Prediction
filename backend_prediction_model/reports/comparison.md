# Model comparison

Written by `compare_models.py`. Do not edit by hand.

All models are scored on the same stratified 10-fold cross-validation of 297
patients. Values are the mean and standard deviation over the folds.

| Model | Accuracy | Precision | Recall | F1 | ROC-AUC |
|---|---|---|---|---|---|
| ANN | 0.839 ± 0.075 | 0.848 ± 0.078 | 0.797 ± 0.115 | 0.818 ± 0.087 | 0.874 ± 0.095 |
| ANFIS | 0.779 ± 0.110 | 0.804 ± 0.141 | 0.697 ± 0.159 | 0.740 ± 0.134 | 0.852 ± 0.089 |
| Logistic regression | 0.852 ± 0.076 | 0.879 ± 0.095 | 0.796 ± 0.096 | 0.833 ± 0.083 | 0.906 ± 0.068 |
| Decision tree | 0.786 ± 0.108 | 0.797 ± 0.127 | 0.733 ± 0.137 | 0.759 ± 0.121 | 0.843 ± 0.094 |

## Are the differences real?

Paired t-test over the folds with the Nadeau-Bengio correction. A positive
difference favours the first model. The p-values are not adjusted for the number
of comparisons.

| Comparison | Metric | Difference | 95% interval | p |
|---|---|---|---|---|
| ANN vs ANFIS | Accuracy | +0.060 | -0.035 to +0.155 | 0.19 |
| ANN vs ANFIS | Precision | +0.044 | -0.075 to +0.162 | 0.42 |
| ANN vs ANFIS | Recall | +0.099 | -0.075 to +0.273 | 0.23 |
| ANN vs ANFIS | F1 | +0.078 | -0.049 to +0.205 | 0.20 |
| ANN vs ANFIS | ROC-AUC | +0.023 | -0.049 to +0.094 | 0.50 |
| Logistic regression vs ANN | Accuracy | +0.013 | -0.052 to +0.079 | 0.66 |
| Logistic regression vs ANN | Precision | +0.031 | -0.058 to +0.120 | 0.45 |
| Logistic regression vs ANN | Recall | -0.001 | -0.079 to +0.078 | 0.99 |
| Logistic regression vs ANN | F1 | +0.015 | -0.060 to +0.089 | 0.67 |
| Logistic regression vs ANN | ROC-AUC | +0.032 | -0.014 to +0.077 | 0.15 |
| Logistic regression vs ANFIS | Accuracy | +0.073 | -0.020 to +0.167 | 0.11 |
| Logistic regression vs ANFIS | Precision | +0.075 | -0.030 to +0.180 | 0.14 |
| Logistic regression vs ANFIS | Recall | +0.099 | -0.068 to +0.266 | 0.21 |
| Logistic regression vs ANFIS | F1 | +0.093 | -0.032 to +0.217 | 0.13 |
| Logistic regression vs ANFIS | ROC-AUC | +0.054 | -0.013 to +0.121 | 0.10 |

## Mistakes

Every patient is predicted once, by a model that was not trained on them.

| Model | Sick patients missed | Healthy patients flagged |
|---|---|---|
| ANN | 28 of 137 | 20 of 160 |
| ANFIS | 42 of 137 | 24 of 160 |
| Logistic regression | 28 of 137 | 16 of 160 |
| Decision tree | 37 of 137 | 27 of 160 |

![Confusion matrices](confusion_matrices.png)

The ROC curves pool the predictions of all folds. The numbers in the legend are
the mean over the folds, as in the table above, so they can differ by about 0.01
from the area under the drawn curve.

![ROC curves](roc_curves.png)

## Training

Both curves are for the saved models, trained on the 80% training split. The ANFIS
has no validation curve because it trains for a fixed number of epochs. The ANN's
validation loss is below its training loss partly because dropout is only active
during training, and the validation set is just 36 patients.

![Training curves](training_curves.png)

# What drives the ANN

Written by `explain_ann.py`. Do not edit by hand.

SHAP values for all 297 patients, measured against 100 training
patients. They describe how the network behaves, not what causes heart disease.

| Rank | Field | Mean effect on predicted risk (percentage points) | Used by the ANFIS |
|---|---|---|---|
| 1 | `thal` | 11.4 | yes |
| 2 | `ca` | 10.1 | yes |
| 3 | `cp` | 10.1 | yes |
| 4 | `slope` | 9.7 |  |
| 5 | `sex` | 4.9 |  |
| 6 | `exang` | 3.4 |  |
| 7 | `oldpeak` | 2.9 |  |
| 8 | `restecg` | 2.6 |  |
| 9 | `thalach` | 2.1 | yes |
| 10 | `fbs` | 1.1 |  |
| 11 | `age` | 0.9 |  |
| 12 | `trestbps` | 0.5 |  |
| 13 | `chol` | 0.1 |  |

![Importance](shap_importance.png)

Each dot below is one patient. For `cp`, `thal`, `slope` and `restecg` the colour
is a category code, not an amount.

![Direction of each effect](shap_beeswarm.png)

# Input values

The 13 values the app asks for and the API accepts. [Back to the README](../README.md)

`heart.csv` is a cleaned copy of the UCI Cleveland heart disease data. Its category codes start at 0 and differ from the original UCI files, which for example use 3, 6 and 7 for `thal`. The API rejects values outside the ranges below.

| Field | Meaning | Values |
| --- | --- | --- |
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

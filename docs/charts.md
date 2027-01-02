# Charts

All the charts from the model comparison and the explanation of the neural network. [Back to the README](../README.md)

## Model comparison

The numbers and significance tests behind these charts are in [comparison.md](../backend_prediction_model/reports/comparison.md).

![Confusion matrices of the four models](../backend_prediction_model/reports/confusion_matrices.png)

![ROC curves of the four models](../backend_prediction_model/reports/roc_curves.png)

![Training curves of the ANN and the ANFIS](../backend_prediction_model/reports/training_curves.png)

## What drives the neural network

The values behind these charts are in [shap.md](../backend_prediction_model/reports/shap.md). They describe how the network behaves, not what causes heart disease.

![SHAP importance of each field](../backend_prediction_model/reports/shap_importance.png)

![SHAP value of each patient](../backend_prediction_model/reports/shap_beeswarm.png)

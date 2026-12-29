"""Runs the trained neural network with NumPy, so the API needs no TensorFlow.

ann_training.py writes the files this reads.
"""
import joblib
import numpy as np


class AnnModel:
    """The network from ann_training.py, for predictions only."""

    def __init__(self, models_dir):
        self.preprocessor = joblib.load(models_dir / "ann_preprocessor.pkl")
        with np.load(models_dir / "ann_weights.npz") as saved:
            # Saved in layer order: weights, biases, weights, biases, ...
            arrays = [saved[name] for name in saved.files]
        self.layers = list(zip(arrays[::2], arrays[1::2]))

    def probability(self, rows):
        """Probability of heart disease for each row of a DataFrame."""
        values = self.preprocessor.transform(rows)
        for weights, biases in self.layers[:-1]:
            values = np.maximum(values @ weights + biases, 0)  # ReLU
        weights, biases = self.layers[-1]
        return 1 / (1 + np.exp(-(values @ weights + biases)[:, 0]))  # sigmoid

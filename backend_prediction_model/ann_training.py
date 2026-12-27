"""Train the neural network from the project proposal and compare it.

Run: python ann_training.py   (needs requirements-ann.txt)
Overwrites the ann_* files in models/. ann_history.json holds the loss and
accuracy of each epoch, for plotting the training curves.
"""
import json
import os

# Set before TensorFlow loads. One thread per process is fastest for a network
# this small, and lets the cross-validation workers share the processor.
os.environ.setdefault("TF_CPP_MIN_LOG_LEVEL", "2")
os.environ.setdefault("TF_NUM_INTRAOP_THREADS", "1")
os.environ.setdefault("TF_NUM_INTEROP_THREADS", "1")

import joblib
import keras
import numpy as np
from sklearn.base import BaseEstimator, ClassifierMixin
from sklearn.compose import ColumnTransformer
from sklearn.model_selection import train_test_split
from sklearn.preprocessing import MinMaxScaler, OneHotEncoder

from model_training import CATEGORICAL, MODELS_DIR, SEED, evaluate, load_data


def build_network(inputs):
    network = keras.Sequential(
        [
            keras.Input((inputs,)),
            keras.layers.Dense(16, activation="relu"),
            keras.layers.Dropout(0.2),
            keras.layers.Dense(8, activation="relu"),
            keras.layers.Dense(1, activation="sigmoid"),
        ]
    )
    network.compile(
        optimizer=keras.optimizers.Adam(learning_rate=1e-3),
        loss="binary_crossentropy",
        metrics=["accuracy"],
        jit_compile=False,  # compiling takes longer than it saves here
    )
    return network


class AnnClassifier(ClassifierMixin, BaseEstimator):
    """The Keras network and its preprocessing as one scikit-learn model."""

    def __init__(self, epochs=100, batch_size=16, patience=10, seed=SEED):
        self.epochs = epochs
        self.batch_size = batch_size
        self.patience = patience
        self.seed = seed

    def fit(self, X, y):
        keras.utils.set_random_seed(self.seed)
        self.classes_ = np.array([0, 1])
        # Early stopping needs rows of its own. They come out of the training
        # rows, so the rows used for scoring never influence training.
        X_fit, X_stop, y_fit, y_stop = train_test_split(
            X, y, test_size=0.15, random_state=self.seed, stratify=y
        )
        numeric = [c for c in X.columns if c not in CATEGORICAL]
        self.preprocessor_ = ColumnTransformer(
            [
                ("numeric", MinMaxScaler(), numeric),
                (
                    "categorical",
                    OneHotEncoder(handle_unknown="ignore", sparse_output=False),
                    CATEGORICAL,
                ),
            ]
        )
        inputs = self.preprocessor_.fit_transform(X_fit)
        self.network_ = build_network(inputs.shape[1])
        self.history_ = self.network_.fit(
            inputs,
            np.asarray(y_fit),
            validation_data=(self.preprocessor_.transform(X_stop), np.asarray(y_stop)),
            epochs=self.epochs,
            batch_size=self.batch_size,
            callbacks=[
                keras.callbacks.EarlyStopping(
                    monitor="val_loss",
                    patience=self.patience,
                    restore_best_weights=True,
                )
            ],
            verbose=0,
        ).history
        return self

    def predict_proba(self, X):
        inputs = self.preprocessor_.transform(X)
        sick = keras.ops.convert_to_numpy(self.network_(inputs, training=False))[:, 0]
        return np.column_stack([1 - sick, sick])

    def predict(self, X):
        return (self.predict_proba(X)[:, 1] >= 0.5).astype(int)


def save_weights(network):
    """Write the weights in the form that ann_model.py runs without TensorFlow."""
    np.savez(MODELS_DIR / "ann_weights.npz", *network.get_weights())


def main():
    X, y = load_data()
    model = AnnClassifier()
    metrics = {"ann_model": evaluate("ann_model", model, X, y, n_jobs=4)}

    MODELS_DIR.mkdir(exist_ok=True)
    model.network_.save(MODELS_DIR / "ann_model.h5")
    save_weights(model.network_)
    joblib.dump(model.preprocessor_, MODELS_DIR / "ann_preprocessor.pkl")
    (MODELS_DIR / "ann_metrics.json").write_text(json.dumps(metrics, indent=2) + "\n")
    (MODELS_DIR / "ann_history.json").write_text(json.dumps(model.history_) + "\n")
    print(f"  trained for {len(model.history_['loss'])} epochs")
    print("\nModel and metrics saved in", MODELS_DIR)


if __name__ == "__main__":
    main()

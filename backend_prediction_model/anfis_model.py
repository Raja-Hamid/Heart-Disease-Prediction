"""First-order Sugeno ANFIS with hybrid learning (Jang, 1993), in NumPy.

The `anfis` package on PyPI only runs on Python 2, so it is written out here.
"""
from itertools import product

import numpy as np
import pandas as pd
from sklearn.base import BaseEstimator, ClassifierMixin
from sklearn.feature_selection import mutual_info_classif
from sklearn.preprocessing import MinMaxScaler

TERMS = ["Low", "Medium", "High"]
# Each term's centre stays in its own third of the range, so that "Low" cannot
# drift past "Medium" and make the rules misleading.
CENTRE_MIN = np.array([0, 1 / 3, 2 / 3])
CENTRE_MAX = np.array([1 / 3, 2 / 3, 1])
MIN_WIDTH = 0.05


def select_features(X, y, count, seed):
    """Names of the best features by correlation and mutual information."""
    correlation = X.corrwith(pd.Series(y, index=X.index)).abs()
    information = mutual_info_classif(
        X, y, discrete_features=X.nunique() <= 5, random_state=seed
    )
    # The two scores have different scales, so their ranks are averaged.
    score = correlation.rank() + pd.Series(information, index=X.columns).rank()
    return score.sort_values(ascending=False, kind="stable").index[:count].tolist()


class AnfisClassifier(ClassifierMixin, BaseEstimator):
    # Of the settings in anfis_tuning.py that train the membership functions, these
    # have the lowest Brier score. Not training them at all scored slightly better.
    def __init__(self, features=4, epochs=50, step=0.01, ridge=1.0, seed=42):
        self.features = features
        self.epochs = epochs
        self.step = step
        self.ridge = ridge
        self.seed = seed

    def fit(self, X, y):
        self.classes_ = np.array([0, 1])
        self.selected_ = select_features(X, y, self.features, self.seed)
        self.scaler_ = MinMaxScaler(clip=True).fit(X[self.selected_])
        inputs, target = self._scale(X), np.asarray(y, float)

        # One rule for every combination of terms.
        self.rules_ = np.array(list(product(range(len(TERMS)), repeat=self.features)))
        self.centres_ = np.tile([0.0, 0.5, 1.0], (self.features, 1))
        # This width makes neighbouring terms cross at a membership of 0.5.
        self.widths_ = np.full_like(self.centres_, 0.25 / np.sqrt(2 * np.log(2)))

        # The epochs are fixed rather than stopped early: the rows that could be
        # held out for that are too few to give a reliable signal.
        self.history_ = {"loss": []}
        for _ in range(self.epochs):
            # Forward pass: least squares gives the consequents.
            self.consequents_ = self._solve_consequents(inputs, target)
            loss = np.mean((self._output(inputs) - target) ** 2)
            self.history_["loss"].append(float(loss))
            # Backward pass: gradient descent moves the membership functions.
            # As in Jang's paper, `step` is the length of the whole move.
            centre_step, width_step = self._gradients(inputs, target)
            length = np.sqrt((centre_step**2).sum() + (width_step**2).sum())
            rate = self.step / max(length, 1e-12)
            self.centres_ = np.clip(
                self.centres_ - rate * centre_step, CENTRE_MIN, CENTRE_MAX
            )
            self.widths_ = np.maximum(self.widths_ - rate * width_step, MIN_WIDTH)
        self.consequents_ = self._solve_consequents(inputs, target)
        loss = np.mean((self._output(inputs) - target) ** 2)
        self.history_["loss"].append(float(loss))
        return self

    def predict_proba(self, X):
        sick = np.clip(self._output(self._scale(X)), 0, 1)
        return np.column_stack([1 - sick, sick])

    def predict(self, X):
        return (self.predict_proba(X)[:, 1] >= 0.5).astype(int)

    def rule_strengths(self, X):
        """Share of each rule (column) in the answer for each row."""
        return self._strengths(self._scale(X))

    def rule_outputs(self, X):
        """What each rule (column) alone would answer for each row."""
        return self._with_constant(self._scale(X)) @ self.consequents_.T

    def _scale(self, X):
        return self.scaler_.transform(X[self.selected_])

    @staticmethod
    def _with_constant(inputs):
        return np.column_stack([inputs, np.ones(len(inputs))])

    def _strengths(self, inputs):
        distance = (inputs[:, :, None] - self.centres_) / self.widths_
        # Multiplying memberships is adding exponents; subtracting the largest
        # one avoids 0/0 for rows that are far from every rule.
        exponent = -0.5 * distance**2
        total = exponent[:, np.arange(self.features), self.rules_].sum(axis=2)
        strength = np.exp(total - total.max(axis=1, keepdims=True))
        return strength / strength.sum(axis=1, keepdims=True)

    def _output(self, inputs):
        rule_output = self._with_constant(inputs) @ self.consequents_.T
        return (self._strengths(inputs) * rule_output).sum(axis=1)

    def _solve_consequents(self, inputs, target):
        strengths = self._strengths(inputs)
        design = strengths[:, :, None] * self._with_constant(inputs)[:, None, :]
        design = design.reshape(len(inputs), -1)
        # Some rules match few patients. The ridge term keeps those stable, and
        # solving around the average makes them fall back to the average risk
        # instead of 0, which would read as "healthy".
        average = target.mean()
        solution = np.linalg.solve(
            design.T @ design + self.ridge * np.eye(design.shape[1]),
            design.T @ (target - average),
        )
        consequents = solution.reshape(len(self.rules_), -1)
        consequents[:, -1] += average
        return consequents

    def _gradients(self, inputs, target):
        """Gradient of the mean squared error for the centres and widths."""
        strengths = self._strengths(inputs)
        rule_output = self._with_constant(inputs) @ self.consequents_.T
        output = (strengths * rule_output).sum(axis=1, keepdims=True)
        # d(loss) / d(log firing strength) for each row and rule
        signal = (
            2 * (output - target[:, None]) * strengths * (rule_output - output)
        ) / len(inputs)
        uses_term = self.rules_[:, :, None] == np.arange(len(TERMS))
        signal = np.einsum("nr,rft->nft", signal, uses_term.astype(float))
        difference = inputs[:, :, None] - self.centres_
        centre = (signal * difference / self.widths_**2).sum(axis=0)
        width = (signal * difference**2 / self.widths_**3).sum(axis=0)
        return centre, width

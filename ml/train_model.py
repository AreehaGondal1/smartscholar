"""
SmartScholar - offline training script for the logistic regression ranker.

Rebuilt from the SDP-II report (Chapter 5.3, Table 5.2): the model consumes
six engineered features per (student, supervisor) pair and is trained offline
in scikit-learn on synthetic data, then exported as a small JSON of
{weights, bias, mean, scale} so the Flutter app can score matches entirely
on-device (see lib/services/matching_engine.dart for the Dart port of the
same scoring routine shown in the report).

Features (Table 5.2):
    tfidf_cosine    - cosine similarity between student/supervisor research text
    jaccard_skills  - Jaccard overlap between student skills and required skills
    cv_overlap      - overlap between CV keywords and supervisor domains
    cgpa_ratio      - clamped ratio of student CGPA to supervisor's minimum
    pref_match      - agreement on stated preferences (degree level, area)
    capacity_ratio  - supervisor's remaining capacity relative to total
"""

import json
import numpy as np
from sklearn.linear_model import LogisticRegression
from sklearn.preprocessing import StandardScaler

RNG = np.random.default_rng(42)
N_SAMPLES = 4000


def synthesize_dataset(n=N_SAMPLES):
    """Generates synthetic (features, label) pairs that mimic plausible
    student-supervisor compatibility data, since the original training set
    was not recoverable. A good match tends to score high on most features;
    a poor match tends to score low on most features, with noise added."""
    tfidf_cosine = RNG.beta(2, 2, n)
    jaccard_skills = RNG.beta(2, 3, n)
    cv_overlap = RNG.beta(2, 3, n)
    cgpa_ratio = np.clip(RNG.normal(1.05, 0.2, n), 0.5, 1.6)
    pref_match = RNG.binomial(1, 0.55, n).astype(float)
    capacity_ratio = RNG.beta(2, 2, n)

    features = np.column_stack(
        [tfidf_cosine, jaccard_skills, cv_overlap, cgpa_ratio, pref_match, capacity_ratio]
    )

    # Ground-truth "good match" score: weighted combination + noise,
    # thresholded to a binary label for logistic regression training.
    true_weights = np.array([2.2, 1.8, 1.0, 1.3, 0.6, 0.5])
    latent = features @ true_weights + RNG.normal(0, 0.6, n) - 3.0
    labels = (latent > 0).astype(int)
    return features, labels


def main():
    X, y = synthesize_dataset()

    scaler = StandardScaler()
    X_scaled = scaler.fit_transform(X)

    model = LogisticRegression(max_iter=1000)
    model.fit(X_scaled, y)

    auc_train = model.score(X_scaled, y)
    print(f"Training accuracy (synthetic data): {auc_train:.3f}")
    print("Note: the report records an AUC of 0.73 on its own synthetic "
          "training run; exact figures will differ since this regenerates "
          "fresh synthetic data each run.")

    export = {
        "feature_order": [
            "tfidf_cosine", "jaccard_skills", "cv_overlap",
            "cgpa_ratio", "pref_match", "capacity_ratio"
        ],
        "weights": model.coef_[0].tolist(),
        "bias": float(model.intercept_[0]),
        "mean": scaler.mean_.tolist(),
        "scale": scaler.scale_.tolist(),
    }

    out_path = "model.json"
    with open(out_path, "w") as f:
        json.dump(export, f, indent=2)
    print(f"Exported model parameters to {out_path}")
    print("Copy this file into the Flutter app's assets/ folder as "
          "'assets/model.json' and declare it in pubspec.yaml.")


if __name__ == "__main__":
    main()

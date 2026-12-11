# SmartScholar — AI-Enabled Academic Recruitment Platform

Flutter + Supabase + on-device ML platform that matches students to research
supervisors, built around a role-gated workflow for Students, Supervisors,
and Administrators.

## ⚠️ Important: what this repository is

The original SmartScholar source code and its Git history were lost when the
laptop they lived on stopped working, with no GitHub remote or other backup.
**This repository is a reconstruction**, rebuilt from scratch by reading the
surviving SDP-II project report (architecture chapter, data dictionary, ER
diagram, use cases, and the printed matching-algorithm code) and re-writing
working Dart/SQL/Python code to match it as closely as the documentation
allows.

It is **not** the recovered original codebase. Some parts are faithful
reproductions of what the report specifies exactly (the database schema, the
scoring algorithm's code, the use-case flows); other parts had to be
reconstructed or re-assumed because the original artifact was not in the
report. Those are flagged below so you know what to double-check before
relying on this as "the" SmartScholar.

### Faithfully reproduced from the report
- Full PostgreSQL schema (`sql/schema.sql`) — all 9 tables, constraints,
  generated columns, and RLS policies, matching the report's data dictionary
  and ER diagram.
- The matching engine's three-stage pipeline and scoring function
  (`lib/services/matching_engine.dart`) — eligibility filter, six-feature
  computation (TF-IDF cosine, Jaccard skill overlap, CV/CGPA/preference/
  capacity features), and the logistic-regression scoring code, transcribed
  from the report almost verbatim.
- Use-case-driven module structure: screens and services are named and
  commented against the report's UC-ST-xx (student), UC-SV-xx (supervisor),
  UC-AD-xx (admin), and UC-CM-xx (common) use cases.
- Overall architecture (presentation / application / data layers), the
  dark Material 3 theme, and `FutureBuilder`/`StreamBuilder`-only state
  management (no external state package), per the report's tech stack.

### Reconstructed / had to be assumed
- **ML training data**: the original training dataset was not recoverable.
  `ml/train_model.py` generates a synthetic dataset (4,000 samples, seeded)
  that mimics the report's six features and trains a fresh logistic
  regression model on it. The resulting model is plausible but **not** the
  original trained model — expect different coefficients and a different
  accuracy than the report's stated AUC of 0.73 (a model retrained on
  synthetic data trains to ~0.90 on its own synthetic test split, which is
  not a meaningful comparison).
- **Supabase project credentials**: `lib/services/supabase_service.dart`
  has placeholder URL/anon key. You must create your own Supabase project
  and fill these in — no real credentials are included.
- **TF-IDF implementation**: simplified to a single-document cosine
  comparison with a small hardcoded synonym map (ml ↔ machine learning,
  ai ↔ artificial intelligence, etc.) rather than whatever exact
  vectorizer/vocabulary the original used, since that detail wasn't in the
  report.
- **Admin "deactivate user"**: stubbed as `UnimplementedError` with an
  explanation, because actually disabling a Supabase Auth user requires a
  service-role key in a server-side Edge Function — not something that
  should run with a client-side anon key. You'll need to add an Edge
  Function for this if you want it working.
- No Flutter SDK was available in the environment this was rebuilt in, so
  the Dart code has been carefully hand-reviewed but **not compiled**.
  Run `flutter analyze` after setup and expect to fix small issues.

## Project structure

```
smartscholar/
├── sql/schema.sql              Full Supabase/Postgres schema + RLS policies
├── ml/train_model.py           Trains the logistic-regression match model
├── ml/model.json               Exported model (weights/bias/mean/scale)
├── assets/model.json           Same file, placed for the Flutter bundle
├── lib/
│   ├── main.dart                App entry point, routes, theme
│   ├── models/                  Student, Supervisor, Opportunity, Application
│   ├── services/                Supabase, auth, student/supervisor/
│   │                             application/chat/admin services,
│   │                             and the matching engine
│   └── screens/                 Role select, login/register, student &
│                                 supervisor & admin dashboards, matching,
│                                 applications, chat
└── pubspec.yaml
```

## Setup

1. **Create a Supabase project** at supabase.com.
2. **Run the schema**: open the SQL editor in your Supabase project and run
   the contents of `sql/schema.sql`. This creates all tables, the generated
   `available_slots` column, indexes, and RLS policies.
3. **Create a `cvs` storage bucket** (Storage → New bucket) for student
   document uploads (CV, transcript, student ID), matching
   `student_service.dart`'s `uploadDocument()`.
4. **(Re)train the match model** (optional — a trained `model.json` is
   already included):
   ```
   cd ml
   pip install numpy scikit-learn
   python3 train_model.py
   cp model.json ../assets/model.json
   ```
5. **Install Flutter dependencies**:
   ```
   flutter pub get
   ```
6. **Fill in your Supabase credentials** in
   `lib/services/supabase_service.dart` (project URL + anon key, from
   Supabase → Project Settings → API).
7. **Run the app**:
   ```
   flutter run
   ```

## Suggested next step

Once you've confirmed this compiles and runs against your own Supabase
project, initialize git and push it to GitHub right away:

```
git init
git add .
git commit -m "Reconstructed SmartScholar from SDP-II report"
git remote add origin <your-new-repo-url>
git push -u origin main
```

That gives you a real backup this time, so a dead laptop can never take the
only copy of this project away again.

# PesaPap: Growth KPI Scorecard, SQL Analysis and Onboarding A/B Test

## Project summary
PesaPap is a Kenyan digital-payments start-up. This project gives the Head of Growth (1) a KPI scorecard, (2) SQL answers to eight business questions plus a data-validation query, (3) RFM segmentation and cohort retention, and (4) an analysis of an onboarding experiment in which group B saw a simplified sign-up screen.

## Headline recommendation
**Roll out the simplified onboarding screen in stages, keeping a 10% control holdout for 4 weeks.** Group B converted at 13.81% vs 10.46% (+3.34 pp, +32% relative; chi-square p = 0.005; 95% CI for the difference +1.0 to +5.7 pp). That is about +334 conversions per 10,000 sign-ups. Caveats (wide interval, mild sample-ratio imbalance, conversion not tied to value) are in `reports/growth_memo.md`.

**Data-quality finding:** 31.1% of transactions (3,737 of 12,000; 1,749 users) are dated before the user's signup date. They are excluded from all KPIs through the `txn_clean` view; raw-vs-clean totals are shown in the notebook.

## Tables
| Table | Rows | Primary key | Foreign key | Columns |
|---|---|---|---|---|
| `users` | 3,000 | `user_id` | none | `signup_date` (ISO text), `county`, `acquisition_channel` |
| `transactions` | 12,000 | `txn_id` | `user_id` → `users.user_id` | `txn_date` (ISO text), `product`, `amount` (KES) |
| `experiment` | 3,000 | `user_id` | `user_id` → `users.user_id` | `group` (A/B), `converted` (0/1) |

Relationships: one user has many transactions (1:N) and exactly one experiment assignment (1:1). Derived view: `txn_clean` = transactions dated on or after the user's signup date, joined to user attributes.

## Repository layout
```
README.md
generate_data.py          # dataset generator (seed 77), unchanged
sql/queries.sql           # validation query + questions a–h, each with its business question
pesapap_analysis.ipynb    # builds pesapap.db, runs every query, scorecard, RFM, cohorts, experiment
reports/growth_memo.md    # one-page memo: Result, Impact, Recommendation, Caveats
requirements.txt
.gitignore                # excludes *.db and the generated CSVs
```

## How to run
```bash
pip install -r requirements.txt
python generate_data.py                      # creates users.csv, transactions.csv, experiment.csv
jupyter nbconvert --to notebook --execute --inplace pesapap_analysis.ipynb
# or open the notebook, Kernel > Restart & Run All
```
The notebook creates `pesapap.db` (SQLite) from the CSVs and loads each query from `sql/queries.sql` (blocks are tagged `-- name: <id>`). If the CSVs are missing it runs `generate_data.py` itself.

## Key assumptions
- `converted` in the experiment is the onboarding-conversion event; its exact definition was not provided.
- Reference date is 13 Jun 2026 (last transaction); May 2026 is the last full month. January (data starts 15 Jan) and June are partial.
- GMV = sum of transaction amounts (KES), not revenue.

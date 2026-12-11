# plp-da-a7-pesapap-growth-analytics
# PesaPap Growth Analytics

Analytics on 3,000 users and 12,000 transactions for a Kenyan fintech, plus an
A/B test of a simplified onboarding screen (Group B vs Group A).

## Project summary

PesaPap wants a clear view of growth performance and a decision on whether to
roll out a simplified sign-up screen. This repo:

1. Generates the dataset (`users`, `transactions`, `experiment`) with seed 77.
2. Builds `pesapap.db` (SQLite) from the CSVs.
3. Validates the data (finds transactions dated **before** the user signed up).
4. Answers 9 business questions in SQL (`sql/queries.sql`).
5. Produces a KPI scorecard, RFM segmentation and cohort retention.
6. Runs the A/B test analysis (chi-square, lift, 95% CI).
7. Summarises the decision in `reports/growth_memo.md`.

## Tables and keys

| Table | Primary key | Foreign key | Rows | Notes |
|---|---|---|---|---|
| `users` | `user_id` | — | 3,000 | Signup dates 2026-01-01 → 2026-04-30; county and acquisition channel |
| `transactions` | `txn_id` | `user_id → users.user_id` | 12,000 | Txn dates 2026-01-15 → 2026-06-13; product and amount |
| `experiment` | `user_id` | `user_id → users.user_id` | 3,000 | Group A / B and `converted` (0/1) |


## Data validation
The generator draws user_id in transactions.csv independently of
signup_date, so a large share of transactions are dated before the user's
signup date  a logical impossibility. This is quantified in sql/queries.sql
(statement 0) and excluded from every KPI query via the filter
txn_date >= signup_date. The experiment table is unaffected because conversion
comes from experiment.csv, not transactions.csv.

## Headline recommendation
The simplified sign-up screen (Group B) converts at ~13.8 % vs ~10.9 %
for Group A — a relative lift of ~+26 % (+2.9 pp absolute), with a
chi-square p ≈ 0.012 and a 95 % CI on the difference of roughly
[+0.6 pp, +5.6 pp] (excludes zero).

Recommendation: staged full rollout of the simplified screen, with caveats on
data integrity, single-period testing and unproven long-run retention. 

## How to run

```bash
# 1. install dependencies
pip install -r requirements.txt

# 2. generate the CSVs (seed 77 — deterministic)
python generate_data.py

# 3. open the notebook and Run All (top → bottom)
#    pesapap_analysis.ipynb

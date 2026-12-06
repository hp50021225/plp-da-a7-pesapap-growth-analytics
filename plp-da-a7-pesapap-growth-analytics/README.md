# PesaPap Fintech Growth Analytics

**Repository:** `plp-da-a7-pesapap-growth-analytics`  
**Course:** PLP Data Analytics — Week 5 Assignment

## Project Summary
An end-to-end growth analytics deliverable for **PesaPap**, a Kenyan digital-payments start-up. Using SQLite (`pesapap.db`), SQL (`sql/queries.sql`), Python (`pesapap_analysis.ipynb`), and executive storytelling (`reports/growth_memo.md`), this repository:
1. Validates raw ledger records and isolates pre-signup timestamp anomalies (`txn_date < signup_date`).
2. Answers eight business questions (`a`–`h`) in SQL using joins, window rankings (`RANK()`), `CASE WHEN` tiering, CTEs, and `LAG()` month-over-month comparisons.
3. Delivers an Executive KPI Scorecard with a formal Metric Dictionary, RFM customer segmentation, and a cohort retention heatmap flagging incomplete June 2026 periods.
4. Evaluates the simplified onboarding A/B experiment using a chi-square test and 95% confidence interval.

## Headline Recommendation
**Roll out the simplified onboarding screen (Group B) to 100% of new users.** Group B increased onboarding conversion from ~11% to ~14% (~+3.0 percentage points, ~27% relative lift, $p < 0.05$), generating substantial incremental Total Payment Volume at zero additional acquisition cost—subject to monitoring 30-day cohort retention and support/fraud metrics post-launch.

## Database Schema (Primary & Foreign Keys)
* **`users` (3,000 rows):**
  * `user_id` *(INTEGER, Primary Key)* — Unique customer identifier.
  * `signup_date` *(TEXT)* — Account registration date (`YYYY-MM-DD`).
  * `county` *(TEXT)* — Kenyan county (`Nairobi`, `Mombasa`, `Kisumu`, `Nakuru`, `Eldoret`).
  * `acquisition_channel` *(TEXT)* — Signup source (`Referral`, `Social`, `Agent`, `Search`).
* **`transactions` (12,000 raw rows):**
  * `txn_id` *(INTEGER, Primary Key)* — Unique transaction identifier.
  * `user_id` *(INTEGER, Foreign Key $\rightarrow$ `users.user_id`)* — Transacting customer.
  * `txn_date` *(TEXT)* — Transaction date (`YYYY-MM-DD`).
  * `product` *(TEXT)* — Payment service (`Airtime`, `Bill Pay`, `Send Money`, `Merchant Pay`).
  * `amount` *(REAL)* — Transaction value in KES.
* **`experiment` (3,000 rows):**
  * `user_id` *(INTEGER, Primary Key & Foreign Key $\rightarrow$ `users.user_id`)* — Experiment participant.
  * `group` *(TEXT)* — Experiment arm (`A` = Control, `B` = Simplified Onboarding).
  * `converted` *(INTEGER)* — Binary conversion outcome (`1` = converted, `0` = not converted).

## How to Run
1. Install dependencies:
   ```bash
   pip install -r requirements.txt
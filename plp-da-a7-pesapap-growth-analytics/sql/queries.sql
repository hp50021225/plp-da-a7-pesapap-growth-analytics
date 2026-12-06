-- ============================================================================
-- PesaPap Growth Analytics — SQL Query Suite (SQLite)
-- Tables: users, transactions, experiment
-- Note: Valid transactions require t.txn_date >= u.signup_date
-- ============================================================================

-- VALIDATION: Identify and quantify transactions occurring before a user's signup_date
SELECT
    COUNT(*) AS total_raw_txns,
    SUM(CASE WHEN t.txn_date < u.signup_date THEN 1 ELSE 0 END) AS pre_signup_txns,
    ROUND(100.0 * SUM(CASE WHEN t.txn_date < u.signup_date THEN 1 ELSE 0 END) / COUNT(*), 2) AS pre_signup_pct,
    SUM(CASE WHEN t.txn_date < u.signup_date THEN t.amount ELSE 0 END) AS excluded_amount_kes
FROM transactions t
JOIN users u ON t.user_id = u.user_id;

-- QUESTION (a): Total valid transaction volume (TPV), transaction count, active transacting users, and average transaction value
SELECT
    COUNT(t.txn_id) AS valid_transactions,
    COUNT(DISTINCT t.user_id) AS active_users,
    ROUND(SUM(t.amount), 2) AS total_tpv_kes,
    ROUND(AVG(t.amount), 2) AS avg_txn_value_kes
FROM transactions t
JOIN users u ON t.user_id = u.user_id
WHERE t.txn_date >= u.signup_date;

-- QUESTION (b): Transaction count, unique users, total TPV (KES), and revenue share (%) by product
WITH valid_txns AS (
    SELECT t.txn_id, t.user_id, t.product, t.amount
    FROM transactions t
    JOIN users u ON t.user_id = u.user_id
    WHERE t.txn_date >= u.signup_date
)
SELECT
    product,
    COUNT(txn_id) AS txn_count,
    COUNT(DISTINCT user_id) AS unique_users,
    ROUND(SUM(amount), 2) AS total_tpv_kes,
    ROUND(100.0 * SUM(amount) / (SELECT SUM(amount) FROM valid_txns), 1) AS tpv_share_pct
FROM valid_txns
GROUP BY product
ORDER BY total_tpv_kes DESC;

-- QUESTION (c): Registered users, active transacting users, activation rate (%), and total TPV by county
SELECT
    u.county,
    COUNT(DISTINCT u.user_id) AS registered_users,
    COUNT(DISTINCT CASE WHEN t.txn_date >= u.signup_date THEN t.user_id END) AS active_users,
    ROUND(
        100.0 * COUNT(DISTINCT CASE WHEN t.txn_date >= u.signup_date THEN t.user_id END)
        / COUNT(DISTINCT u.user_id),
        1
    ) AS activation_rate_pct,
    ROUND(COALESCE(SUM(CASE WHEN t.txn_date >= u.signup_date THEN t.amount END), 0), 2) AS total_tpv_kes
FROM users u
LEFT JOIN transactions t ON u.user_id = t.user_id
GROUP BY u.county
ORDER BY total_tpv_kes DESC;

-- QUESTION (d): User count, active users, total TPV, and average TPV per active user by acquisition channel
SELECT
    u.acquisition_channel,
    COUNT(DISTINCT u.user_id) AS registered_users,
    COUNT(DISTINCT CASE WHEN t.txn_date >= u.signup_date THEN t.user_id END) AS active_users,
    ROUND(COALESCE(SUM(CASE WHEN t.txn_date >= u.signup_date THEN t.amount END), 0), 2) AS total_tpv_kes,
    ROUND(
        COALESCE(SUM(CASE WHEN t.txn_date >= u.signup_date THEN t.amount END), 0)
        / NULLIF(COUNT(DISTINCT CASE WHEN t.txn_date >= u.signup_date THEN t.user_id END), 0),
        2
    ) AS avg_tpv_per_active_user
FROM users u
LEFT JOIN transactions t ON u.user_id = t.user_id
GROUP BY u.acquisition_channel
ORDER BY total_tpv_kes DESC;

-- QUESTION (e): Registered users who have zero valid transactions (inactive / non-activated users)
SELECT
    u.user_id,
    u.signup_date,
    u.county,
    u.acquisition_channel
FROM users u
LEFT JOIN transactions t
    ON u.user_id = t.user_id
    AND t.txn_date >= u.signup_date
WHERE t.txn_id IS NULL
ORDER BY u.user_id;

-- QUESTION (f): Top 10 users ranked by total valid transaction amount (TPV) using a window function
SELECT
    u.user_id,
    u.county,
    u.acquisition_channel,
    COUNT(t.txn_id) AS txn_count,
    ROUND(SUM(t.amount), 2) AS total_tpv_kes,
    RANK() OVER (ORDER BY SUM(t.amount) DESC) AS tpv_rank
FROM users u
JOIN transactions t ON u.user_id = t.user_id
WHERE t.txn_date >= u.signup_date
GROUP BY u.user_id, u.county, u.acquisition_channel
ORDER BY total_tpv_kes DESC
LIMIT 10;

-- QUESTION (g): Transaction size tier breakdown using a CTE and CASE WHEN
WITH tiered_txns AS (
    SELECT
        t.txn_id,
        t.amount,
        CASE
            WHEN t.amount >= 2000 THEN 'High Value (>= KES 2,000)'
            WHEN t.amount >= 500  THEN 'Mid Value (KES 500–1,999)'
            ELSE 'Micro (< KES 500)'
        END AS txn_tier
    FROM transactions t
    JOIN users u ON t.user_id = u.user_id
    WHERE t.txn_date >= u.signup_date
)
SELECT
    txn_tier,
    COUNT(txn_id) AS txn_count,
    ROUND(100.0 * COUNT(txn_id) / (SELECT COUNT(*) FROM tiered_txns), 1) AS txn_share_pct,
    ROUND(SUM(amount), 2) AS total_tpv_kes,
    ROUND(100.0 * SUM(amount) / (SELECT SUM(amount) FROM tiered_txns), 1) AS tpv_share_pct
FROM tiered_txns
GROUP BY txn_tier
ORDER BY total_tpv_kes DESC;

-- QUESTION (h): Monthly active users, transaction volume, TPV, and month-over-month (MoM) TPV growth using CTEs and LAG
WITH monthly_metrics AS (
    SELECT
        strftime('%Y-%m', t.txn_date) AS txn_month,
        COUNT(DISTINCT t.user_id) AS mau,
        COUNT(t.txn_id) AS txn_count,
        ROUND(SUM(t.amount), 2) AS monthly_tpv_kes
    FROM transactions t
    JOIN users u ON t.user_id = u.user_id
    WHERE t.txn_date >= u.signup_date
    GROUP BY txn_month
),
monthly_with_lag AS (
    SELECT
        txn_month,
        mau,
        txn_count,
        monthly_tpv_kes,
        LAG(monthly_tpv_kes) OVER (ORDER BY txn_month) AS prev_month_tpv
    FROM monthly_metrics
)
SELECT
    txn_month,
    mau,
    txn_count,
    monthly_tpv_kes,
    prev_month_tpv,
    ROUND(100.0 * (monthly_tpv_kes - prev_month_tpv) / prev_month_tpv, 1) AS mom_tpv_growth_pct
FROM monthly_with_lag
ORDER BY txn_month;
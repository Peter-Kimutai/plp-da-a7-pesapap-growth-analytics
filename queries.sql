
-- =====================================================================
-- 0. VALIDATION: transactions dated BEFORE the user's signup date
-- =====================================================================
SELECT
    COUNT(*) AS total_txns,
    SUM(CASE WHEN t.txn_date < u.signup_date THEN 1 ELSE 0 END) AS txns_before_signup,
    ROUND(100.0 * SUM(CASE WHEN t.txn_date < u.signup_date THEN 1 ELSE 0 END) / COUNT(*), 2) AS pct_before_signup
FROM transactions t
JOIN users u ON u.user_id = t.user_id;
-- @@

-- a. Total users and signup window
SELECT COUNT(*) AS total_users,
       MIN(signup_date) AS first_signup,
       MAX(signup_date) AS last_signup
FROM users;
-- @@

-- a. Monthly signups
SELECT substr(signup_date, 1, 7) AS signup_month,
       COUNT(*) AS new_users
FROM users
GROUP BY signup_month
ORDER BY signup_month;
-- @@

-- b. Acquisition channel: users vs activated vs activation rate
WITH acquired AS (
    SELECT acquisition_channel, COUNT(*) AS users
    FROM users
    GROUP BY acquisition_channel
),
activated AS (
    SELECT
        u.acquisition_channel,
        COUNT(DISTINCT t.user_id) AS activated_users
    FROM users u
    JOIN transactions t
        ON t.user_id = u.user_id
       AND t.txn_date >= u.signup_date
    GROUP BY u.acquisition_channel
)
SELECT
    a.acquisition_channel,
    a.users,
    COALESCE(ac.activated_users, 0) AS activated_users,
    ROUND(100.0 * COALESCE(ac.activated_users, 0) / a.users, 2) AS activation_rate_pct
FROM acquired a
LEFT JOIN activated ac ON a.acquisition_channel = ac.acquisition_channel
ORDER BY activated_users DESC;
-- @@

-- c. Revenue, transactions, AOV by product
SELECT
    t.product,
    COUNT(*) AS txns,
    ROUND(SUM(t.amount), 2) AS revenue,
    ROUND(AVG(t.amount), 2) AS avg_order_value
FROM transactions t
JOIN users u ON u.user_id = t.user_id
WHERE t.txn_date >= u.signup_date
GROUP BY t.product
ORDER BY revenue DESC;
-- @@

-- d. Monthly active users and revenue trend
SELECT
    substr(t.txn_date, 1, 7) AS txn_month,
    COUNT(DISTINCT t.user_id) AS mau,
    COUNT(*) AS txns,
    ROUND(SUM(t.amount), 2) AS revenue
FROM transactions t
JOIN users u ON u.user_id = t.user_id
WHERE t.txn_date >= u.signup_date
GROUP BY txn_month
ORDER BY txn_month;
-- @@

-- e. County performance
SELECT
    u.county,
    COUNT(DISTINCT u.user_id) AS users,
    COUNT(t.txn_id) AS txns,
    ROUND(SUM(t.amount), 2) AS revenue
FROM users u
LEFT JOIN transactions t
    ON t.user_id = u.user_id
   AND t.txn_date >= u.signup_date
GROUP BY u.county
ORDER BY revenue DESC
LIMIT 10;
-- @@

-- f. 30-day retention for Jan 2026 signups
SELECT
    COUNT(*) AS jan_signups,
    SUM(CASE WHEN t.user_id IS NOT NULL THEN 1 ELSE 0 END) AS retained_30d,
    ROUND(100.0 * SUM(CASE WHEN t.user_id IS NOT NULL THEN 1 ELSE 0 END) / COUNT(*), 2) AS retention_30d_pct
FROM users u
LEFT JOIN (
    SELECT DISTINCT t.user_id
    FROM transactions t
    JOIN users u2 ON u2.user_id = t.user_id
    WHERE t.txn_date >= u2.signup_date
      AND julianday(t.txn_date) - julianday(u2.signup_date) <= 30
) t ON t.user_id = u.user_id
WHERE substr(u.signup_date, 1, 7) = '2026-01';
-- @@

-- g. RFM segmentation (CTE + CASE WHEN + LAG)
WITH valid_txns AS (
    SELECT t.user_id, t.txn_date, t.amount
    FROM transactions t
    JOIN users u ON u.user_id = t.user_id
    WHERE t.txn_date >= u.signup_date
),
rfm_raw AS (
    SELECT user_id,
           MAX(txn_date) AS last_txn_date,
           COUNT(*) AS frequency,
           SUM(amount) AS monetary
    FROM valid_txns
    GROUP BY user_id
),
rfm_scored AS (
    SELECT r.*,
           CAST(julianday('2026-06-30') - julianday(last_txn_date) AS INTEGER) AS recency_days,
           NTILE(5) OVER (ORDER BY last_txn_date DESC) AS r_score,
           NTILE(5) OVER (ORDER BY frequency DESC) AS f_score,
           NTILE(5) OVER (ORDER BY monetary DESC) AS m_score
    FROM rfm_raw r
),
rfm_lagged AS (
    SELECT *,
           LAG(monetary) OVER (ORDER BY monetary DESC) AS prev_monetary
    FROM rfm_scored
)
SELECT
    CASE
        WHEN r_score <= 2 AND f_score <= 2 AND m_score <= 2 THEN 'Champions'
        WHEN r_score <= 3 AND f_score <= 3 THEN 'Loyal'
        WHEN r_score >= 4 AND f_score <= 3 THEN 'At-Risk'
        ELSE 'Lost'
    END AS segment,
    COUNT(*) AS users,
    ROUND(AVG(monetary), 2) AS avg_monetary
FROM rfm_lagged
GROUP BY segment
ORDER BY users DESC;
-- @@

-- h. Cohort retention (CTE + CASE WHEN + LAG)  [FIXED]
WITH user_month AS (
    SELECT
        u.user_id,
        substr(u.signup_date, 1, 7) AS cohort_month,
        substr(t.txn_date, 1, 7) AS txn_month,
        (CAST(substr(t.txn_date, 1, 4) AS INTEGER) * 12 + CAST(substr(t.txn_date, 6, 2) AS INTEGER))
        - (CAST(substr(u.signup_date, 1, 4) AS INTEGER) * 12 + CAST(substr(u.signup_date, 6, 2) AS INTEGER)) AS month_index
    FROM users u
    JOIN transactions t
        ON t.user_id = u.user_id
       AND t.txn_date >= u.signup_date
),
cohort_sizes AS (
    SELECT substr(signup_date, 1, 7) AS cohort_month,
           COUNT(*) AS cohort_users
    FROM users
    GROUP BY substr(signup_date, 1, 7)
),
retention AS (
    SELECT
        um.cohort_month,
        um.month_index,
        COUNT(DISTINCT um.user_id) AS active_users
    FROM user_month um
    GROUP BY um.cohort_month, um.month_index
)
SELECT
    r.cohort_month,
    cs.cohort_users,
    r.month_index,
    r.active_users,
    ROUND(100.0 * r.active_users / cs.cohort_users, 2) AS retention_pct,
    LAG(ROUND(100.0 * r.active_users / cs.cohort_users, 2))
        OVER (PARTITION BY r.cohort_month ORDER BY r.month_index) AS prev_retention_pct
FROM retention r
JOIN cohort_sizes cs ON r.cohort_month = cs.cohort_month
ORDER BY r.cohort_month, r.month_index;
-- @@

-- =====================================================================
-- PesaPap growth analytics: SQLite queries
-- Tables: users(user_id PK, signup_date, county, acquisition_channel)
--         transactions(txn_id PK, user_id FK->users, txn_date, product, amount)
--         experiment(user_id PK/FK->users, "group", converted)
-- Dates are stored as ISO text (YYYY-MM-DD), so string comparison is date comparison.
-- =====================================================================

-- ---------------------------------------------------------------------
-- VALIDATION: Business question: are there transactions dated BEFORE the
-- user's signup date (impossible for a real customer), how many, and how much value?
-- ---------------------------------------------------------------------
-- name: validation
SELECT
    COUNT(*)                                                        AS total_txns,
    SUM(CASE WHEN t.txn_date < u.signup_date THEN 1 ELSE 0 END)     AS txns_before_signup,
    ROUND(100.0 * SUM(CASE WHEN t.txn_date < u.signup_date THEN 1 ELSE 0 END)
          / COUNT(*), 2)                                            AS pct_txns_before_signup,
    COUNT(DISTINCT CASE WHEN t.txn_date < u.signup_date THEN t.user_id END) AS users_affected,
    ROUND(100.0 * SUM(CASE WHEN t.txn_date < u.signup_date THEN t.amount ELSE 0 END)
          / SUM(t.amount), 2)                                       AS pct_value_before_signup,
    SUM(CASE WHEN u.user_id IS NULL THEN 1 ELSE 0 END)              AS orphan_txns
FROM transactions AS t
LEFT JOIN users AS u ON u.user_id = t.user_id;

-- Handling: a view that keeps only logically valid transactions.
-- All KPI queries below read from txn_clean (never from the raw table).
-- name: create_view
CREATE VIEW IF NOT EXISTS txn_clean AS
SELECT t.txn_id, t.user_id, t.txn_date, t.product, t.amount,
       u.signup_date, u.county, u.acquisition_channel
FROM transactions AS t
JOIN users AS u ON u.user_id = t.user_id
WHERE t.txn_date >= u.signup_date;

-- ---------------------------------------------------------------------
-- a) Business question: What are total GMV, transaction count, average
--    ticket and active users, by product? (which products drive value)
-- ---------------------------------------------------------------------
-- name: q_a
SELECT
    product,
    COUNT(*)                          AS txn_count,
    COUNT(DISTINCT user_id)           AS active_users,
    ROUND(SUM(amount), 0)             AS gmv_kes,
    ROUND(AVG(amount), 0)             AS avg_ticket_kes,
    ROUND(100.0 * SUM(amount) / (SELECT SUM(amount) FROM txn_clean), 1) AS gmv_share_pct
FROM txn_clean
GROUP BY product
ORDER BY gmv_kes DESC;

-- ---------------------------------------------------------------------
-- b) Business question: How do monthly active users (MAU) and GMV trend
--    month by month? (June is a partial month: data ends 13 Jun)
-- ---------------------------------------------------------------------
-- name: q_b
SELECT
    SUBSTR(txn_date, 1, 7)            AS txn_month,
    COUNT(DISTINCT user_id)           AS mau,
    COUNT(*)                          AS txn_count,
    ROUND(SUM(amount), 0)             AS gmv_kes,
    ROUND(1.0 * COUNT(*) / COUNT(DISTINCT user_id), 2) AS txns_per_active_user
FROM txn_clean
GROUP BY SUBSTR(txn_date, 1, 7)
ORDER BY txn_month;

-- ---------------------------------------------------------------------
-- c) Business question: Which counties perform best on activation
--    (share of signups with at least one valid transaction) and GMV per signup?
-- ---------------------------------------------------------------------
-- name: q_c
SELECT
    u.county,
    COUNT(DISTINCT u.user_id)                                   AS signups,
    COUNT(DISTINCT c.user_id)                                   AS activated_users,
    ROUND(100.0 * COUNT(DISTINCT c.user_id) / COUNT(DISTINCT u.user_id), 1) AS activation_rate_pct,
    ROUND(COALESCE(SUM(c.amount), 0) / COUNT(DISTINCT u.user_id), 0)        AS gmv_per_signup_kes
FROM users AS u
LEFT JOIN txn_clean AS c ON c.user_id = u.user_id
GROUP BY u.county
ORDER BY activation_rate_pct DESC;

-- ---------------------------------------------------------------------
-- d) Business question: Which acquisition channels bring the most valuable
--    users (activation, transactions per signup, GMV per signup)?
-- ---------------------------------------------------------------------
-- name: q_d
SELECT
    u.acquisition_channel,
    COUNT(DISTINCT u.user_id)                                   AS signups,
    ROUND(100.0 * COUNT(DISTINCT c.user_id) / COUNT(DISTINCT u.user_id), 1) AS activation_rate_pct,
    ROUND(1.0 * COUNT(c.txn_id) / COUNT(DISTINCT u.user_id), 2) AS txns_per_signup,
    ROUND(COALESCE(SUM(c.amount), 0) / COUNT(DISTINCT u.user_id), 0)        AS gmv_per_signup_kes
FROM users AS u
LEFT JOIN txn_clean AS c ON c.user_id = u.user_id
GROUP BY u.acquisition_channel
ORDER BY gmv_per_signup_kes DESC;

-- ---------------------------------------------------------------------
-- e) Business question: Who are the top 10 users by GMV, and what share of
--    total GMV do they represent? (concentration risk)
-- ---------------------------------------------------------------------
-- name: q_e
SELECT
    c.user_id,
    u.county,
    u.acquisition_channel,
    COUNT(*)                                                    AS txn_count,
    ROUND(SUM(c.amount), 0)                                     AS gmv_kes,
    ROUND(100.0 * SUM(c.amount) / (SELECT SUM(amount) FROM txn_clean), 2) AS pct_of_total_gmv
FROM txn_clean AS c
JOIN users AS u ON u.user_id = c.user_id
GROUP BY c.user_id, u.county, u.acquisition_channel
ORDER BY gmv_kes DESC
LIMIT 10;

-- ---------------------------------------------------------------------
-- f) Business question: How fast do users activate? Share of signups whose
--    first valid transaction falls within 7 / 30 days of signup.
--    (Only users with a full 30-day window before the data end, 13 Jun, are eligible.)
-- ---------------------------------------------------------------------
-- name: q_f
WITH first_txn AS (
    SELECT user_id, MIN(txn_date) AS first_txn_date
    FROM txn_clean
    GROUP BY user_id
)
SELECT
    COUNT(*)                                                                AS eligible_signups,
    ROUND(100.0 * SUM(CASE WHEN f.first_txn_date IS NOT NULL
        AND JULIANDAY(f.first_txn_date) - JULIANDAY(u.signup_date) <= 7  THEN 1 ELSE 0 END) / COUNT(*), 1) AS activated_7d_pct,
    ROUND(100.0 * SUM(CASE WHEN f.first_txn_date IS NOT NULL
        AND JULIANDAY(f.first_txn_date) - JULIANDAY(u.signup_date) <= 30 THEN 1 ELSE 0 END) / COUNT(*), 1) AS activated_30d_pct
FROM users AS u
LEFT JOIN first_txn AS f ON f.user_id = u.user_id
WHERE JULIANDAY('2026-06-13') - JULIANDAY(u.signup_date) >= 30;

-- ---------------------------------------------------------------------
-- g) Business question: How is monthly GMV growing month over month, and which
--    months are growth vs decline? (CTE + LAG + CASE WHEN)
--    June is partial (to 13 Jun) so it is flagged, not compared like-for-like.
-- ---------------------------------------------------------------------
-- name: q_g
WITH monthly AS (
    SELECT SUBSTR(txn_date, 1, 7) AS txn_month,
           SUM(amount)            AS gmv_kes
    FROM txn_clean
    GROUP BY SUBSTR(txn_date, 1, 7)
),
with_prev AS (
    SELECT txn_month, gmv_kes,
           LAG(gmv_kes) OVER (ORDER BY txn_month) AS prev_gmv_kes
    FROM monthly
)
SELECT
    txn_month,
    ROUND(gmv_kes, 0)                                        AS gmv_kes,
    ROUND(prev_gmv_kes, 0)                                   AS prev_month_gmv_kes,
    ROUND(100.0 * (gmv_kes - prev_gmv_kes) / prev_gmv_kes, 1) AS mom_growth_pct,
    CASE
        WHEN prev_gmv_kes IS NULL                THEN 'First month'
        WHEN txn_month = '2026-06'               THEN 'Partial month (n/a)'
        WHEN gmv_kes > prev_gmv_kes * 1.05       THEN 'Growth'
        WHEN gmv_kes < prev_gmv_kes * 0.95       THEN 'Decline'
        ELSE 'Flat (within +/-5%)'
    END                                                      AS trend_label
FROM with_prev
ORDER BY txn_month;

-- ---------------------------------------------------------------------
-- h) Business question: How often do users come back? For each user, the gap
--    in days between consecutive transactions, then the share of repeat
--    transactions that are 'Weekly' (<=7d), 'Monthly' (8-30d) or 'Lapsing' (>30d).
--    (CTE + LAG + CASE WHEN)
-- ---------------------------------------------------------------------
-- name: q_h
WITH gaps AS (
    SELECT
        user_id,
        txn_date,
        LAG(txn_date) OVER (PARTITION BY user_id ORDER BY txn_date, txn_id) AS prev_txn_date,
        JULIANDAY(txn_date)
          - JULIANDAY(LAG(txn_date) OVER (PARTITION BY user_id ORDER BY txn_date, txn_id)) AS gap_days
    FROM txn_clean
),
labelled AS (
    SELECT
        user_id, gap_days,
        CASE
            WHEN gap_days <= 7  THEN 'Weekly (<=7d)'
            WHEN gap_days <= 30 THEN 'Monthly (8-30d)'
            ELSE 'Lapsing (>30d)'
        END AS cadence
    FROM gaps
    WHERE prev_txn_date IS NOT NULL
)
SELECT
    cadence,
    COUNT(*)                                                     AS repeat_txns,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)           AS pct_of_repeat_txns,
    ROUND(AVG(gap_days), 1)                                      AS avg_gap_days
FROM labelled
GROUP BY cadence
ORDER BY avg_gap_days;

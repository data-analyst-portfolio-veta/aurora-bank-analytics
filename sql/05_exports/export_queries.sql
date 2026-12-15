
-- AURORA BANK | ANALYTICS EXPORT QUERIES
-- Purpose: prepare analytical datasets for Excel and Yandex DataLens.
-- All financial transaction metrics use successful transactions only,
-- unless the query explicitly states otherwise.

-- =====================================================
-- 1. GENERAL BANKING KPIs
-- =====================================================

SELECT
    COUNT(*) AS total_transactions,
    COUNT(*) FILTER (
        WHERE transaction_status = 'Success'
    ) AS successful_transactions,
    COUNT(*) FILTER (
        WHERE transaction_status = 'Failed'
    ) AS failed_transactions,
    ROUND(
        COUNT(*) FILTER (
            WHERE transaction_status = 'Success'
        ) * 100.0 / NULLIF(COUNT(*), 0), 2
    ) AS success_rate_pct,
    ROUND(
        SUM(amount) FILTER (
            WHERE transaction_status = 'Success'
        ), 2
    ) AS successful_turnover,
    ROUND(
        SUM(commission) FILTER (
            WHERE transaction_status = 'Success'
        ), 2
    ) AS commission_revenue
FROM transactions;


-- =====================================================
-- 2. TRANSACTIONS BY TYPE
-- =====================================================

SELECT
    transaction_type,
    COUNT(*) AS transactions_count,
    COUNT(*) FILTER (
        WHERE transaction_status = 'Success'
    ) AS successful_transactions,
    ROUND(
        SUM(amount) FILTER (
            WHERE transaction_status = 'Success'
        ), 2
    ) AS successful_turnover,
    ROUND(
        SUM(commission) FILTER (
            WHERE transaction_status = 'Success'
        ), 2
    ) AS commission_revenue,
    ROUND(
        AVG(amount) FILTER (
            WHERE transaction_status = 'Success'
        ), 2
    ) AS avg_transaction_amount
FROM transactions
GROUP BY transaction_type
ORDER BY successful_turnover DESC;


-- =====================================================
-- 3. TRANSACTIONS BY CHANNEL
-- =====================================================

SELECT
    ch.channel_name,
    COUNT(*) AS transactions_count,
    COUNT(*) FILTER (
        WHERE t.transaction_status = 'Success'
    ) AS successful_transactions,
    COUNT(*) FILTER (
        WHERE t.transaction_status = 'Failed'
    ) AS failed_transactions,
    ROUND(
        COUNT(*) FILTER (
            WHERE t.transaction_status = 'Success'
        ) * 100.0 / NULLIF(COUNT(*), 0), 2
    ) AS success_rate_pct,
    ROUND(
        SUM(t.amount) FILTER (
            WHERE t.transaction_status = 'Success'
        ), 2
    ) AS successful_turnover,
    ROUND(
        SUM(t.commission) FILTER (
            WHERE t.transaction_status = 'Success'
        ), 2
    ) AS commission_revenue
FROM transactions t
JOIN channels ch
    ON t.channel_id = ch.channel_id
GROUP BY ch.channel_name
ORDER BY successful_turnover DESC;


-- =====================================================
-- 4. TRANSACTIONS BY MONTH
-- =====================================================

SELECT
    DATE_TRUNC('month', transaction_date)::date AS month,
    COUNT(*) AS transactions_count,
    COUNT(*) FILTER (
        WHERE transaction_status = 'Success'
    ) AS successful_transactions,
    ROUND(
        SUM(amount) FILTER (
            WHERE transaction_status = 'Success'
        ), 2
    ) AS successful_turnover,
    ROUND(
        SUM(commission) FILTER (
            WHERE transaction_status = 'Success'
        ), 2
    ) AS commission_revenue
FROM transactions
GROUP BY DATE_TRUNC('month', transaction_date)
ORDER BY month;


-- =====================================================
-- 5. TRANSACTIONS BY YEAR
-- =====================================================

SELECT
    EXTRACT(YEAR FROM transaction_date)::integer AS year,
    COUNT(*) AS transactions_count,
    COUNT(*) FILTER (
        WHERE transaction_status = 'Success'
    ) AS successful_transactions,
    ROUND(
        SUM(amount) FILTER (
            WHERE transaction_status = 'Success'
        ), 2
    ) AS successful_turnover,
    ROUND(
        SUM(commission) FILTER (
            WHERE transaction_status = 'Success'
        ), 2
    ) AS commission_revenue
FROM transactions
GROUP BY EXTRACT(YEAR FROM transaction_date)
ORDER BY year;


-- =====================================================
-- 6. TRANSACTION FAILURE RATE BY CHANNEL
-- =====================================================

SELECT
    ch.channel_name,
    COUNT(*) AS total_transactions,
    COUNT(*) FILTER (
        WHERE t.transaction_status = 'Failed'
    ) AS failed_transactions,
    ROUND(
        COUNT(*) FILTER (
            WHERE t.transaction_status = 'Failed'
        ) * 100.0 / NULLIF(COUNT(*), 0), 2
    ) AS failure_rate_pct
FROM transactions t
JOIN channels ch
    ON t.channel_id = ch.channel_id
GROUP BY ch.channel_name
ORDER BY failure_rate_pct DESC;


-- =====================================================
-- 7. CUSTOMER SEGMENTS
-- =====================================================

SELECT
    customer_segment,
    COUNT(*) AS customers_count,
    ROUND(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2
    ) AS customer_share_pct,
    ROUND(AVG(monthly_income), 2) AS avg_monthly_income,
    ROUND(AVG(
        EXTRACT(YEAR FROM AGE(DATE '2026-12-31', birth_date))
    ), 1) AS avg_age
FROM customers
GROUP BY customer_segment
ORDER BY customers_count DESC;


-- =====================================================
-- 8. CUSTOMER ACTIVITY
-- =====================================================

WITH customer_accounts AS (
    SELECT
        c.customer_id,
        c.customer_segment,
        COUNT(a.account_id) FILTER (
            WHERE a.account_status = 'Active'
        ) AS active_accounts
    FROM customers c
    LEFT JOIN accounts a
        ON c.customer_id = a.customer_id
    GROUP BY c.customer_id, c.customer_segment
)
SELECT
    customer_segment,
    COUNT(*) AS total_customers,
    COUNT(*) FILTER (
        WHERE active_accounts > 0
    ) AS active_customers,
    ROUND(
        COUNT(*) FILTER (
            WHERE active_accounts > 0
        ) * 100.0 / NULLIF(COUNT(*), 0), 2
    ) AS active_customer_share_pct,
    ROUND(AVG(active_accounts), 2) AS avg_active_accounts
FROM customer_accounts
GROUP BY customer_segment
ORDER BY total_customers DESC;


-- =====================================================
-- 9. ACCOUNTS BY PRODUCT
-- =====================================================

SELECT
    p.product_name,
    p.product_category,
    COUNT(a.account_id) AS accounts_count,
    ROUND(
        COUNT(a.account_id) * 100.0 /
        SUM(COUNT(a.account_id)) OVER (), 2
    ) AS account_share_pct,
    ROUND(AVG(a.balance), 2) AS avg_balance
FROM accounts a
JOIN products p
    ON a.product_id = p.product_id
GROUP BY p.product_name, p.product_category
ORDER BY accounts_count DESC;


-- =====================================================
-- 10. COMMISSION REVENUE BY PRODUCT
-- =====================================================

SELECT
    p.product_name,
    p.product_category,
    COUNT(t.transaction_id) AS successful_transactions,
    ROUND(SUM(t.commission), 2) AS commission_revenue,
    ROUND(AVG(t.commission), 2) AS avg_commission
FROM transactions t
JOIN accounts a
    ON t.account_id = a.account_id
JOIN products p
    ON a.product_id = p.product_id
WHERE t.transaction_status = 'Success'
GROUP BY p.product_name, p.product_category
ORDER BY commission_revenue DESC;


-- =====================================================
-- 11. COMMISSION REVENUE BY BRANCH
-- =====================================================

SELECT
    b.branch_name,
    b.city,
    COUNT(t.transaction_id) AS successful_transactions,
    ROUND(SUM(t.amount), 2) AS successful_turnover,
    ROUND(SUM(t.commission), 2) AS commission_revenue,
    ROUND(AVG(t.commission), 2) AS avg_commission
FROM transactions t
JOIN accounts a
    ON t.account_id = a.account_id
JOIN branches b
    ON a.branch_id = b.branch_id
WHERE t.transaction_status = 'Success'
GROUP BY b.branch_name, b.city
ORDER BY commission_revenue DESC;


-- =====================================================
-- 12. COMMISSION REVENUE BY TRANSACTION TYPE
-- =====================================================

SELECT
    transaction_type,
    COUNT(*) AS successful_transactions,
    ROUND(SUM(amount), 2) AS successful_turnover,
    ROUND(SUM(commission), 2) AS commission_revenue,
    ROUND(AVG(commission), 2) AS avg_commission
FROM transactions
WHERE transaction_status = 'Success'
GROUP BY transaction_type
ORDER BY commission_revenue DESC;


-- =====================================================
-- 13. COMMISSION REVENUE BY CHANNEL
-- =====================================================

SELECT
    ch.channel_name,
    COUNT(t.transaction_id) AS successful_transactions,
    ROUND(SUM(t.commission), 2) AS commission_revenue,
    ROUND(AVG(t.commission), 2) AS avg_commission
FROM transactions t
JOIN channels ch
    ON t.channel_id = ch.channel_id
WHERE t.transaction_status = 'Success'
GROUP BY ch.channel_name
ORDER BY commission_revenue DESC;


-- =====================================================
-- 14. FINAL DATASET SUMMARY
-- =====================================================

SELECT
    (SELECT COUNT(*) FROM customers) AS total_customers,
    (SELECT COUNT(*) FROM accounts) AS total_accounts,
    (SELECT COUNT(*) FROM transactions) AS total_transactions,
    (
        SELECT COUNT(*)
        FROM transactions
        WHERE transaction_status = 'Success'
    ) AS successful_transactions,
    (
        SELECT ROUND(SUM(commission), 2)
        FROM transactions
        WHERE transaction_status = 'Success'
    ) AS total_commission_revenue;

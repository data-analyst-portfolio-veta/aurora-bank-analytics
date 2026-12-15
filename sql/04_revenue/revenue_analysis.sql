
-- =====================================================
-- AURORA BANK | BANKING ANALYTICS
-- REVENUE ANALYSIS
-- Анализ комиссионных доходов банка
-- =====================================================


-- =====================================================
-- 1. ОБЩИЕ ПОКАЗАТЕЛИ ДОХОДОВ
-- =====================================================

-- 1.1. Общий комиссионный доход

SELECT
    COUNT(*) AS total_transactions,
    COUNT(*) FILTER (
        WHERE transaction_status = 'Success'
    ) AS successful_transactions,
    ROUND(SUM(commission), 2) AS total_commission,
    ROUND(AVG(commission), 2) AS avg_commission
FROM transactions;


-- 1.2. Комиссионный доход только по успешным операциям

SELECT
    COUNT(*) AS successful_transactions,
    ROUND(SUM(commission), 2) AS total_revenue,
    ROUND(AVG(commission), 2) AS avg_commission
FROM transactions
WHERE transaction_status = 'Success';


-- =====================================================
-- 2. ДОХОДЫ ПО ТИПАМ ОПЕРАЦИЙ
-- =====================================================

-- 2.1. Комиссионный доход по типам операций

SELECT
    transaction_type,
    COUNT(*) AS transactions_count,
    ROUND(SUM(commission), 2) AS total_revenue,
    ROUND(AVG(commission), 2) AS avg_commission,
    ROUND(
        SUM(commission) * 100.0
        / SUM(SUM(commission)) OVER (), 2
    ) AS revenue_share
FROM transactions
WHERE transaction_status = 'Success'
GROUP BY transaction_type
ORDER BY total_revenue DESC;


-- =====================================================
-- 3. ДОХОДЫ ПО КАНАЛАМ ОБСЛУЖИВАНИЯ
-- =====================================================

-- 3.1. Комиссионный доход по каналам

SELECT
    ch.channel_name,
    COUNT(*) AS transactions_count,
    ROUND(SUM(t.commission), 2) AS total_revenue,
    ROUND(AVG(t.commission), 2) AS avg_commission,
    ROUND(
        SUM(t.commission) * 100.0
        / SUM(SUM(t.commission)) OVER (), 2
    ) AS revenue_share
FROM transactions t
JOIN channels ch
    ON t.channel_id = ch.channel_id
WHERE t.transaction_status = 'Success'
GROUP BY ch.channel_name
ORDER BY total_revenue DESC;


-- =====================================================
-- 4. ДОХОДЫ ПО БАНКОВСКИМ ПРОДУКТАМ
-- =====================================================

-- 4.1. Комиссионный доход по продуктам

SELECT
    p.product_name,
    p.product_category,
    COUNT(t.transaction_id) AS transactions_count,
    ROUND(SUM(t.commission), 2) AS total_revenue,
    ROUND(AVG(t.commission), 2) AS avg_commission
FROM transactions t
JOIN accounts a
    ON t.account_id = a.account_id
JOIN products p
    ON a.product_id = p.product_id
WHERE t.transaction_status = 'Success'
GROUP BY p.product_name, p.product_category
ORDER BY total_revenue DESC;


-- =====================================================
-- 5. ДОХОДЫ ПО ФИЛИАЛАМ
-- =====================================================

-- 5.1. Комиссионный доход по филиалам

SELECT
    b.branch_name,
    b.city,
    COUNT(t.transaction_id) AS transactions_count,
    ROUND(SUM(t.commission), 2) AS total_revenue,
    ROUND(AVG(t.commission), 2) AS avg_commission
FROM transactions t
JOIN accounts a
    ON t.account_id = a.account_id
JOIN branches b
    ON a.branch_id = b.branch_id
WHERE t.transaction_status = 'Success'
GROUP BY b.branch_name, b.city
ORDER BY total_revenue DESC;


-- =====================================================
-- 6. ДИНАМИКА КОМИССИОННЫХ ДОХОДОВ
-- =====================================================

-- 6.1. Доходы по годам

SELECT
    EXTRACT(YEAR FROM transaction_date)::integer AS year,
    COUNT(*) AS transactions_count,
    ROUND(SUM(commission), 2) AS total_revenue,
    ROUND(AVG(commission), 2) AS avg_commission
FROM transactions
WHERE transaction_status = 'Success'
GROUP BY EXTRACT(YEAR FROM transaction_date)
ORDER BY year;


-- 6.2. Доходы по месяцам

SELECT
    DATE_TRUNC('month', transaction_date)::date AS month,
    COUNT(*) AS transactions_count,
    ROUND(SUM(commission), 2) AS total_revenue,
    ROUND(AVG(commission), 2) AS avg_commission
FROM transactions
WHERE transaction_status = 'Success'
GROUP BY DATE_TRUNC('month', transaction_date)
ORDER BY month;


-- =====================================================
-- 7. АНАЛИЗ ДОЛИ КОМИССИЙ В ОБОРОТЕ
-- =====================================================

-- 7.1. Соотношение комиссионного дохода и оборота

SELECT
    ROUND(SUM(amount), 2) AS total_turnover,
    ROUND(SUM(commission), 2) AS total_commission,
    ROUND(
        SUM(commission) * 100.0
        / NULLIF(SUM(amount), 0), 4
    ) AS commission_to_turnover_pct
FROM transactions
WHERE transaction_status = 'Success';


-- =====================================================
-- 8. ИТОГОВЫЕ ПОКАЗАТЕЛИ ДОХОДНОСТИ
-- =====================================================

SELECT
    COUNT(*) FILTER (
        WHERE transaction_status = 'Success'
    ) AS successful_transactions,

    ROUND(
        SUM(commission) FILTER (
            WHERE transaction_status = 'Success'
        ), 2
    ) AS total_commission_revenue,

    ROUND(
        AVG(commission) FILTER (
            WHERE transaction_status = 'Success'
        ), 2
    ) AS avg_commission,

    ROUND(
        SUM(amount) FILTER (
            WHERE transaction_status = 'Success'
        ), 2
    ) AS successful_turnover
FROM transactions;

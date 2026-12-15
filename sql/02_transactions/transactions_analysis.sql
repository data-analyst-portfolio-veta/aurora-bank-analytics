
-- =====================================================
-- AURORA BANK | BANKING ANALYTICS
-- TRANSACTIONS ANALYSIS
-- Анализ банковских операций
-- =====================================================


-- =====================================================
-- 1. ОБЩИЕ ПОКАЗАТЕЛИ ТРАНЗАКЦИЙ
-- =====================================================

-- 1.1. Количество операций, оборот и средний чек

SELECT
    COUNT(*) AS total_transactions,
    COUNT(*) FILTER (
        WHERE transaction_status = 'Success'
    ) AS successful_transactions,
    COUNT(*) FILTER (
        WHERE transaction_status = 'Failed'
    ) AS failed_transactions,
    ROUND(SUM(amount), 2) AS total_turnover,
    ROUND(AVG(amount), 2) AS avg_transaction_amount
FROM transactions;


-- 1.2. Доля успешных и неуспешных операций

SELECT
    transaction_status,
    COUNT(*) AS transactions_count,
    ROUND(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2
    ) AS percentage
FROM transactions
GROUP BY transaction_status
ORDER BY transactions_count DESC;


-- =====================================================
-- 2. АНАЛИЗ ТИПОВ ОПЕРАЦИЙ
-- =====================================================

-- 2.1. Количество и доля каждого типа операций

SELECT
    transaction_type,
    COUNT(*) AS transactions_count,
    ROUND(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2
    ) AS percentage,
    ROUND(SUM(amount), 2) AS total_turnover,
    ROUND(AVG(amount), 2) AS avg_amount
FROM transactions
GROUP BY transaction_type
ORDER BY transactions_count DESC;


-- 2.2. Анализ только успешных операций по типам

SELECT
    transaction_type,
    COUNT(*) AS successful_transactions,
    ROUND(SUM(amount), 2) AS total_turnover,
    ROUND(AVG(amount), 2) AS avg_amount
FROM transactions
WHERE transaction_status = 'Success'
GROUP BY transaction_type
ORDER BY total_turnover DESC;


-- =====================================================
-- 3. АНАЛИЗ КАНАЛОВ ОБСЛУЖИВАНИЯ
-- =====================================================

-- 3.1. Количество операций и оборот по каналам

SELECT
    ch.channel_name,
    COUNT(*) AS transactions_count,
    ROUND(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2
    ) AS percentage,
    ROUND(SUM(t.amount), 2) AS total_turnover,
    ROUND(AVG(t.amount), 2) AS avg_amount
FROM transactions t
JOIN channels ch
    ON t.channel_id = ch.channel_id
GROUP BY ch.channel_name
ORDER BY transactions_count DESC;


-- 3.2. Доля неуспешных операций по каналам

SELECT
    ch.channel_name,
    COUNT(*) AS total_transactions,
    COUNT(*) FILTER (
        WHERE t.transaction_status = 'Failed'
    ) AS failed_transactions,
    ROUND(
        COUNT(*) FILTER (
            WHERE t.transaction_status = 'Failed'
        ) * 100.0 / COUNT(*), 2
    ) AS failure_rate
FROM transactions t
JOIN channels ch
    ON t.channel_id = ch.channel_id
GROUP BY ch.channel_name
ORDER BY failure_rate DESC;


-- =====================================================
-- 4. ДИНАМИКА ТРАНЗАКЦИЙ
-- =====================================================

-- 4.1. Количество операций и оборот по месяцам

SELECT
    DATE_TRUNC('month', transaction_date)::date AS month,
    COUNT(*) AS transactions_count,
    ROUND(SUM(amount), 2) AS total_turnover,
    ROUND(AVG(amount), 2) AS avg_amount
FROM transactions
GROUP BY DATE_TRUNC('month', transaction_date)
ORDER BY month;


-- 4.2. Годовая динамика операций

SELECT
    EXTRACT(YEAR FROM transaction_date)::integer AS year,
    COUNT(*) AS transactions_count,
    ROUND(SUM(amount), 2) AS total_turnover,
    ROUND(AVG(amount), 2) AS avg_amount
FROM transactions
GROUP BY EXTRACT(YEAR FROM transaction_date)
ORDER BY year;


-- 4.3. Распределение операций по дням недели

SELECT
    TO_CHAR(transaction_date, 'Day') AS weekday,
    EXTRACT(ISODOW FROM transaction_date) AS weekday_number,
    COUNT(*) AS transactions_count,
    ROUND(AVG(amount), 2) AS avg_amount
FROM transactions
GROUP BY
    TO_CHAR(transaction_date, 'Day'),
    EXTRACT(ISODOW FROM transaction_date)
ORDER BY weekday_number;


-- =====================================================
-- 5. АНАЛИЗ СРЕДНЕГО ЧЕКА
-- =====================================================

-- 5.1. Средняя, минимальная и максимальная сумма операции

SELECT
    transaction_type,
    COUNT(*) AS transactions_count,
    ROUND(AVG(amount), 2) AS avg_amount,
    ROUND(MIN(amount), 2) AS min_amount,
    ROUND(MAX(amount), 2) AS max_amount,
    ROUND(SUM(amount), 2) AS total_turnover
FROM transactions
WHERE transaction_status = 'Success'
GROUP BY transaction_type
ORDER BY avg_amount DESC;


-- =====================================================
-- 6. АНАЛИЗ ТРАНЗАКЦИЙ ПО БАНКОВСКИМ ПРОДУКТАМ
-- =====================================================

-- 6.1. Количество операций и оборот по продуктам

SELECT
    p.product_name,
    COUNT(*) AS transactions_count,
    ROUND(SUM(t.amount), 2) AS total_turnover,
    ROUND(AVG(t.amount), 2) AS avg_amount
FROM transactions t
JOIN accounts a
    ON t.account_id = a.account_id
JOIN products p
    ON a.product_id = p.product_id
GROUP BY p.product_name
ORDER BY total_turnover DESC;


-- =====================================================
-- 7. АНАЛИЗ ТРАНЗАКЦИЙ ПО ФИЛИАЛАМ
-- =====================================================

-- 7.1. Количество операций и оборот по филиалам

SELECT
    b.branch_name,
    b.city,
    COUNT(*) AS transactions_count,
    ROUND(SUM(t.amount), 2) AS total_turnover,
    ROUND(AVG(t.amount), 2) AS avg_amount
FROM transactions t
JOIN accounts a
    ON t.account_id = a.account_id
JOIN branches b
    ON a.branch_id = b.branch_id
GROUP BY b.branch_name, b.city
ORDER BY total_turnover DESC;


-- =====================================================
-- 8. ПРОВЕРКА РЕЗУЛЬТАТОВ
-- =====================================================

SELECT
    COUNT(*) AS total_transactions,
    COUNT(DISTINCT account_id) AS accounts_with_transactions,
    MIN(transaction_date) AS first_transaction_date,
    MAX(transaction_date) AS last_transaction_date,
    ROUND(SUM(amount), 2) AS total_turnover
FROM transactions;

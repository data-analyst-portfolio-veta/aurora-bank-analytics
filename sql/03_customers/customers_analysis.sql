
-- =====================================================
-- AURORA BANK | BANKING ANALYTICS
-- CUSTOMERS ANALYSIS
-- Анализ клиентской базы
-- =====================================================


-- =====================================================
-- 1. ОБЩАЯ ХАРАКТЕРИСТИКА КЛИЕНТСКОЙ БАЗЫ
-- =====================================================

-- 1.1. Общее количество клиентов

SELECT
    COUNT(*) AS total_customers,
    COUNT(DISTINCT customer_id) AS unique_customers
FROM customers;


-- 1.2. Распределение клиентов по полу

SELECT
    gender,
    COUNT(*) AS customers_count,
    ROUND(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2
    ) AS percentage
FROM customers
GROUP BY gender
ORDER BY customers_count DESC;


-- 1.3. Распределение клиентов по городам

SELECT
    city,
    COUNT(*) AS customers_count,
    ROUND(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2
    ) AS percentage
FROM customers
GROUP BY city
ORDER BY customers_count DESC;


-- =====================================================
-- 2. СЕГМЕНТАЦИЯ КЛИЕНТОВ
-- =====================================================

-- 2.1. Количество и доля клиентов по сегментам

SELECT
    customer_segment,
    COUNT(*) AS customers_count,
    ROUND(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2
    ) AS percentage
FROM customers
GROUP BY customer_segment
ORDER BY customers_count DESC;


-- 2.2. Анализ доходов по сегментам

SELECT
    customer_segment,
    COUNT(*) AS customers_count,
    ROUND(AVG(monthly_income), 2) AS avg_income,
    ROUND(MIN(monthly_income), 2) AS min_income,
    ROUND(MAX(monthly_income), 2) AS max_income
FROM customers
GROUP BY customer_segment
ORDER BY avg_income DESC;


-- 2.3. Средний возраст клиентов по сегментам

SELECT
    customer_segment,
    ROUND(
        AVG(EXTRACT(YEAR FROM AGE(CURRENT_DATE, birth_date))),
        1
    ) AS avg_age
FROM customers
GROUP BY customer_segment
ORDER BY avg_age DESC;


-- =====================================================
-- 3. АКТИВНОСТЬ КЛИЕНТОВ
-- =====================================================

-- 3.1. Количество клиентов с активными счетами

SELECT
    COUNT(DISTINCT c.customer_id) AS active_customers,
    ROUND(
        COUNT(DISTINCT c.customer_id) * 100.0
        / (SELECT COUNT(*) FROM customers), 2
    ) AS active_customers_share
FROM customers c
JOIN accounts a
    ON c.customer_id = a.customer_id
WHERE a.account_status = 'Active';


-- 3.2. Количество клиентов без активных счетов

SELECT
    COUNT(*) AS customers_without_active_accounts
FROM customers c
WHERE NOT EXISTS (
    SELECT 1
    FROM accounts a
    WHERE a.customer_id = c.customer_id
      AND a.account_status = 'Active'
);


-- 3.3. Активность клиентов по сегментам

SELECT
    c.customer_segment,
    COUNT(DISTINCT c.customer_id) AS total_customers,
    COUNT(DISTINCT c.customer_id) FILTER (
        WHERE a.account_status = 'Active'
    ) AS active_customers,
    ROUND(
        COUNT(DISTINCT c.customer_id) FILTER (
            WHERE a.account_status = 'Active'
        ) * 100.0 / COUNT(DISTINCT c.customer_id), 2
    ) AS active_share
FROM customers c
LEFT JOIN accounts a
    ON c.customer_id = a.customer_id
GROUP BY c.customer_segment
ORDER BY active_share DESC;


-- =====================================================
-- 4. АНАЛИЗ СЧЕТОВ КЛИЕНТОВ
-- =====================================================

-- 4.1. Среднее количество счетов на одного клиента

SELECT
    COUNT(*) AS total_accounts,
    COUNT(DISTINCT customer_id) AS customers_with_accounts,
    ROUND(
        COUNT(*)::numeric / COUNT(DISTINCT customer_id), 2
    ) AS avg_accounts_per_customer
FROM accounts;


-- 4.2. Распределение клиентов по количеству счетов

WITH customer_accounts AS (
    SELECT
        c.customer_id,
        COUNT(a.account_id) AS accounts_count
    FROM customers c
    LEFT JOIN accounts a
        ON c.customer_id = a.customer_id
    GROUP BY c.customer_id
)
SELECT
    accounts_count,
    COUNT(*) AS customers_count,
    ROUND(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2
    ) AS percentage
FROM customer_accounts
GROUP BY accounts_count
ORDER BY accounts_count;


-- 4.3. Среднее количество счетов по сегментам

WITH customer_accounts AS (
    SELECT
        c.customer_id,
        c.customer_segment,
        COUNT(a.account_id) AS accounts_count
    FROM customers c
    LEFT JOIN accounts a
        ON c.customer_id = a.customer_id
    GROUP BY c.customer_id, c.customer_segment
)
SELECT
    customer_segment,
    COUNT(*) AS customers_count,
    SUM(accounts_count) AS total_accounts,
    ROUND(AVG(accounts_count), 2) AS avg_accounts_per_customer
FROM customer_accounts
GROUP BY customer_segment
ORDER BY avg_accounts_per_customer DESC;


-- =====================================================
-- 5. АНАЛИЗ БАНКОВСКИХ ПРОДУКТОВ
-- =====================================================

-- 5.1. Распределение счетов по продуктам

SELECT
    p.product_name,
    p.product_category,
    COUNT(a.account_id) AS accounts_count,
    ROUND(
        COUNT(a.account_id) * 100.0
        / SUM(COUNT(a.account_id)) OVER (), 2
    ) AS percentage
FROM products p
LEFT JOIN accounts a
    ON p.product_id = a.product_id
GROUP BY p.product_name, p.product_category
ORDER BY accounts_count DESC;


-- 5.2. Продуктовая структура по клиентским сегментам

SELECT
    c.customer_segment,
    p.product_name,
    COUNT(a.account_id) AS accounts_count,
    ROUND(
        COUNT(a.account_id) * 100.0
        / SUM(COUNT(a.account_id)) OVER (
            PARTITION BY c.customer_segment
        ), 2
    ) AS percentage_within_segment
FROM customers c
JOIN accounts a
    ON c.customer_id = a.customer_id
JOIN products p
    ON a.product_id = p.product_id
GROUP BY
    c.customer_segment,
    p.product_name
ORDER BY
    c.customer_segment,
    accounts_count DESC;


-- 5.3. Средний остаток по продуктам

SELECT
    p.product_name,
    COUNT(a.account_id) AS accounts_count,
    ROUND(AVG(a.balance), 2) AS avg_balance,
    ROUND(MIN(a.balance), 2) AS min_balance,
    ROUND(MAX(a.balance), 2) AS max_balance
FROM accounts a
JOIN products p
    ON a.product_id = p.product_id
GROUP BY p.product_name
ORDER BY avg_balance DESC;


-- =====================================================
-- 6. ИТОГОВЫЕ ПОКАЗАТЕЛИ КЛИЕНТСКОЙ БАЗЫ
-- =====================================================

SELECT
    (SELECT COUNT(*) FROM customers) AS total_customers,

    (SELECT COUNT(DISTINCT customer_id)
     FROM accounts
     WHERE account_status = 'Active') AS active_customers,

    (SELECT COUNT(*) FROM accounts) AS total_accounts,

    (SELECT COUNT(DISTINCT customer_id)
     FROM accounts) AS customers_with_accounts,

    (SELECT ROUND(AVG(monthly_income), 2)
     FROM customers) AS avg_monthly_income;

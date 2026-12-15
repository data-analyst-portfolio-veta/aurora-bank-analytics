
-- =====================================================
-- AURORA BANK | BANKING ANALYTICS
-- DATA QUALITY CHECKS
-- Проверка качества и целостности данных
-- =====================================================


-- =====================================================
-- 1. TRANSACTIONS — ПРОВЕРКА ТРАНЗАКЦИЙ
-- =====================================================

-- 1.1. Количество записей и уникальность ID

SELECT
    COUNT(*) AS total_transactions,
    COUNT(DISTINCT transaction_id) AS unique_transactions
FROM transactions;


-- 1.2. Пропущенные значения

SELECT
    COUNT(*) FILTER (WHERE account_id IS NULL) AS missing_account_id,
    COUNT(*) FILTER (WHERE channel_id IS NULL) AS missing_channel_id,
    COUNT(*) FILTER (WHERE transaction_date IS NULL) AS missing_date,
    COUNT(*) FILTER (WHERE transaction_type IS NULL) AS missing_type,
    COUNT(*) FILTER (WHERE amount IS NULL) AS missing_amount,
    COUNT(*) FILTER (WHERE transaction_status IS NULL) AS missing_status,
    COUNT(*) FILTER (WHERE commission IS NULL) AS missing_commission
FROM transactions;


-- 1.3. Корректность сумм и комиссий

SELECT
    COUNT(*) FILTER (WHERE amount <= 0) AS invalid_amounts,
    COUNT(*) FILTER (WHERE commission < 0) AS negative_commissions,
    MIN(amount) AS min_amount,
    MAX(amount) AS max_amount,
    MIN(commission) AS min_commission,
    MAX(commission) AS max_commission
FROM transactions;


-- 1.4. Проверка статусов операций

SELECT
    transaction_status,
    COUNT(*) AS transactions_count,
    ROUND(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2
    ) AS percentage
FROM transactions
GROUP BY transaction_status
ORDER BY transactions_count DESC;


-- 1.5. Проверка типов операций

SELECT DISTINCT transaction_type
FROM transactions
ORDER BY transaction_type;


-- 1.6. Проверка комиссий по статусам

SELECT
    transaction_status,
    COUNT(*) AS transactions_count,
    ROUND(SUM(commission), 2) AS total_commission,
    ROUND(AVG(commission), 2) AS avg_commission
FROM transactions
GROUP BY transaction_status;


-- 1.7. Проверка связей с таблицами accounts и channels

SELECT
    COUNT(*) AS total_transactions,
    COUNT(*) FILTER (
        WHERE a.account_id IS NULL
    ) AS transactions_without_account,
    COUNT(*) FILTER (
        WHERE ch.channel_id IS NULL
    ) AS transactions_without_channel
FROM transactions t
LEFT JOIN accounts a
    ON t.account_id = a.account_id
LEFT JOIN channels ch
    ON t.channel_id = ch.channel_id;


-- 1.8. Проверка дат транзакций

SELECT
    COUNT(*) FILTER (
        WHERE t.transaction_date < a.open_date
    ) AS transactions_before_account_opening,
    COUNT(*) FILTER (
        WHERE t.transaction_date > TIMESTAMP '2026-12-31 23:59:59'
    ) AS future_transactions,
    MIN(t.transaction_date) AS first_transaction,
    MAX(t.transaction_date) AS last_transaction
FROM transactions t
JOIN accounts a
    ON t.account_id = a.account_id;


-- =====================================================
-- 2. CUSTOMERS — ПРОВЕРКА КЛИЕНТОВ
-- =====================================================

-- 2.1. Количество записей и уникальность ID

SELECT
    COUNT(*) AS total_customers,
    COUNT(DISTINCT customer_id) AS unique_customers
FROM customers;


-- 2.2. Пропущенные значения

SELECT
    COUNT(*) FILTER (WHERE first_name IS NULL) AS missing_first_name,
    COUNT(*) FILTER (WHERE last_name IS NULL) AS missing_last_name,
    COUNT(*) FILTER (WHERE birth_date IS NULL) AS missing_birth_date,
    COUNT(*) FILTER (WHERE registration_date IS NULL) AS missing_registration_date,
    COUNT(*) FILTER (WHERE monthly_income IS NULL) AS missing_income,
    COUNT(*) FILTER (WHERE customer_segment IS NULL) AS missing_segment
FROM customers;


-- 2.3. Проверка доходов и дат

SELECT
    COUNT(*) FILTER (
        WHERE monthly_income <= 0
    ) AS invalid_income,
    COUNT(*) FILTER (
        WHERE birth_date >= registration_date
    ) AS invalid_dates,
    COUNT(*) FILTER (
        WHERE EXTRACT(
            YEAR FROM AGE(registration_date, birth_date)
        ) < 18
    ) AS underage_customers
FROM customers;


-- 2.4. Проверка доходов по клиентским сегментам

SELECT
    customer_segment,
    COUNT(*) AS customers_count,
    MIN(monthly_income) AS min_income,
    ROUND(AVG(monthly_income), 2) AS avg_income,
    MAX(monthly_income) AS max_income,
    COUNT(*) FILTER (
        WHERE
            (customer_segment = 'Mass'
                AND (monthly_income < 30000 OR monthly_income >= 70000))
            OR
            (customer_segment = 'Middle'
                AND (monthly_income < 70000 OR monthly_income >= 150000))
            OR
            (customer_segment = 'Premium'
                AND (monthly_income < 150000 OR monthly_income > 300000))
    ) AS income_mismatches
FROM customers
GROUP BY customer_segment
ORDER BY customers_count DESC;


-- =====================================================
-- 3. ACCOUNTS — ПРОВЕРКА СЧЕТОВ
-- =====================================================

-- 3.1. Количество счетов и уникальность ID

SELECT
    COUNT(*) AS total_accounts,
    COUNT(DISTINCT account_id) AS unique_accounts
FROM accounts;


-- 3.2. Пропущенные значения

SELECT
    COUNT(*) FILTER (WHERE customer_id IS NULL) AS missing_customer_id,
    COUNT(*) FILTER (WHERE product_id IS NULL) AS missing_product_id,
    COUNT(*) FILTER (WHERE open_date IS NULL) AS missing_open_date,
    COUNT(*) FILTER (WHERE account_status IS NULL) AS missing_status,
    COUNT(*) FILTER (WHERE balance IS NULL) AS missing_balance
FROM accounts;


-- 3.3. Проверка связей с клиентами и продуктами

SELECT
    COUNT(*) AS total_accounts,
    COUNT(*) FILTER (
        WHERE c.customer_id IS NULL
    ) AS accounts_without_customer,
    COUNT(*) FILTER (
        WHERE p.product_id IS NULL
    ) AS accounts_without_product
FROM accounts a
LEFT JOIN customers c
    ON a.customer_id = c.customer_id
LEFT JOIN products p
    ON a.product_id = p.product_id;


-- 3.4. Проверка даты открытия счета

SELECT
    COUNT(*) FILTER (
        WHERE a.open_date < c.registration_date
    ) AS accounts_before_customer_registration,
    COUNT(*) FILTER (
        WHERE a.open_date > DATE '2026-12-31'
    ) AS future_accounts
FROM accounts a
JOIN customers c
    ON a.customer_id = c.customer_id;


-- 3.5. Проверка отрицательных остатков

SELECT
    COUNT(*) FILTER (
        WHERE balance < 0
    ) AS negative_balances,
    MIN(balance) AS min_balance,
    ROUND(AVG(balance), 2) AS avg_balance,
    MAX(balance) AS max_balance
FROM accounts;


-- 3.6. Проверка соответствия типа счета банковскому продукту

SELECT
    p.product_name,
    a.account_type,
    COUNT(*) AS accounts_count
FROM accounts a
JOIN products p
    ON a.product_id = p.product_id
GROUP BY
    p.product_name,
    a.account_type
ORDER BY
    p.product_name,
    a.account_type;


-- 3.7. Проверка статусов счетов

SELECT
    account_status,
    COUNT(*) AS accounts_count,
    ROUND(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2
    ) AS percentage
FROM accounts
GROUP BY account_status
ORDER BY accounts_count DESC;


-- =====================================================
-- 4. ИТОГОВАЯ ПРОВЕРКА ОБЪЕМА ДАННЫХ
-- =====================================================

SELECT
    (SELECT COUNT(*) FROM customers) AS total_customers,
    (SELECT COUNT(*) FROM accounts) AS total_accounts,
    (SELECT COUNT(*) FROM transactions) AS total_transactions;

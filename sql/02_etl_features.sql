-- 02_etl_features.sql: Data Cleaning, Deduplication & Behavioral Feature Engineering

-- 1. Clean and deduplicate customers into dim_customers
WITH ranked_customers AS (
    SELECT 
        customer_id,
        signup_date,
        -- Standardize inconsistent text casing and handle NULLs
        CASE 
            WHEN LOWER(TRIM(plan_type)) = 'basic' THEN 'Basic'
            WHEN LOWER(TRIM(plan_type)) = 'standard' THEN 'Standard'
            WHEN LOWER(TRIM(plan_type)) = 'premium' THEN 'Premium'
            ELSE 'Basic'
        END AS clean_plan_type,
        -- Replace negative or NULL fees with plan defaults
        CASE 
            WHEN monthly_fee IS NULL OR monthly_fee < 0 THEN 10.0
            ELSE monthly_fee
        END AS clean_monthly_fee,
        COALESCE(region, 'Unknown') AS clean_region,
        churned,
        -- Window function to keep only the earliest signup record per customer
        ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY signup_date ASC) AS rn
    FROM raw_customers
)
INSERT INTO dim_customers (customer_id, signup_date, plan_type, monthly_fee, region, churned)
SELECT 
    customer_id,
    signup_date,
    clean_plan_type,
    clean_monthly_fee,
    clean_region,
    churned
FROM ranked_customers
WHERE rn = 1;

-- 2. Load valid transactions linked to clean customers
INSERT INTO fact_transactions (tx_id, customer_id, tx_date, amount, status)
SELECT 
    t.tx_id,
    t.customer_id,
    t.tx_date,
    t.amount,
    t.status
FROM raw_transactions t
INNER JOIN dim_customers c ON t.customer_id = c.customer_id
WHERE t.amount >= 0;

-- 3. Create final ML feature table using Window Functions & Aggregations
DROP TABLE IF EXISTS ml_customer_features;

CREATE TABLE ml_customer_features AS
WITH tx_intervals AS (
    SELECT 
        customer_id,
        tx_date,
        amount,
        status,
        -- Window function: calculate days since previous transaction
        JULIANDAY(tx_date) - JULIANDAY(LAG(tx_date) OVER (PARTITION BY customer_id ORDER BY tx_date)) AS days_between_tx
    FROM fact_transactions
),
customer_tx_summary AS (
    SELECT 
        customer_id,
        COUNT(*) AS total_transactions,
        SUM(CASE WHEN status = 'SUCCESS' THEN 1 ELSE 0 END) AS successful_tx_count,
        SUM(CASE WHEN status = 'FAILED' THEN 1 ELSE 0 END) AS failed_tx_count,
        ROUND(SUM(CASE WHEN status = 'SUCCESS' THEN amount ELSE 0 END), 2) AS total_spend,
        ROUND(AVG(CASE WHEN status = 'SUCCESS' THEN amount ELSE NULL END), 2) AS avg_tx_amount,
        ROUND(AVG(days_between_tx), 1) AS avg_days_between_tx,
        ROUND(JULIANDAY('2025-01-01') - JULIANDAY(MAX(tx_date)), 0) AS days_since_last_tx
    FROM tx_intervals
    GROUP BY customer_id
)
SELECT 
    c.customer_id,
    c.plan_type,
    c.monthly_fee,
    c.region,
    ROUND(JULIANDAY('2025-01-01') - JULIANDAY(c.signup_date), 0) AS tenure_days,
    COALESCE(s.total_transactions, 0) AS total_transactions,
    COALESCE(s.successful_tx_count, 0) AS successful_tx_count,
    COALESCE(s.failed_tx_count, 0) AS failed_tx_count,
    COALESCE(s.total_spend, 0.0) AS total_spend,
    COALESCE(s.avg_tx_amount, 0.0) AS avg_tx_amount,
    COALESCE(s.avg_days_between_tx, -1) AS avg_days_between_tx,
    COALESCE(s.days_since_last_tx, 999) AS days_since_last_tx,
    -- Window function: rank customer spend within their region
    RANK() OVER (PARTITION BY c.region ORDER BY COALESCE(s.total_spend, 0.0) DESC) AS regional_spend_rank,
    c.churned
FROM dim_customers c
LEFT JOIN customer_tx_summary s ON c.customer_id = s.customer_id;

-- 01_schema.sql: Normalized Relational Data Warehouse Schema

DROP TABLE IF EXISTS fact_transactions;
DROP TABLE IF EXISTS dim_customers;

CREATE TABLE dim_customers (
    customer_id TEXT PRIMARY KEY,
    signup_date DATE NOT NULL,
    plan_type TEXT NOT NULL,
    monthly_fee REAL NOT NULL CHECK (monthly_fee >= 0),
    region TEXT NOT NULL,
    churned INTEGER NOT NULL CHECK (churned IN (0, 1))
);

CREATE TABLE fact_transactions (
    tx_id TEXT PRIMARY KEY,
    customer_id TEXT NOT NULL,
    tx_date DATE NOT NULL,
    amount REAL NOT NULL CHECK (amount >= 0),
    status TEXT NOT NULL,
    FOREIGN KEY (customer_id) REFERENCES dim_customers(customer_id)
);

CREATE INDEX idx_tx_customer ON fact_transactions(customer_id);
CREATE INDEX idx_tx_date ON fact_transactions(tx_date);

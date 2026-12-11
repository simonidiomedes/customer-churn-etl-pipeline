import os
import sqlite3
import numpy as np
import pandas as pd

os.makedirs("data", exist_ok=True)
np.random.seed(42)

n_customers = 52000  # Includes extra rows to simulate duplicates

# 1. Generate Raw Customers Table
customer_ids = [f"CUST_{i:06d}" for i in range(1, 50001)]
raw_ids = np.random.choice(customer_ids, size=n_customers, replace=True)

customers = pd.DataFrame({
    "customer_id": raw_ids,
    "signup_date": (pd.to_datetime("2022-01-01") + pd.to_timedelta(np.random.randint(0, 1000, n_customers), unit="D")).astype(str),
    "plan_type": np.random.choice(["Basic", "Standard", "Premium", "basic", None], size=n_customers, p=[0.4, 0.35, 0.15, 0.05, 0.05]),
    "monthly_fee": np.random.choice([10.0, 25.0, 50.0, -5.0, np.nan], size=n_customers, p=[0.4, 0.35, 0.2, 0.02, 0.03]),
    "region": np.random.choice(["North", "South", "Central", "East", "West"], size=n_customers),
    "churned": np.random.choice([0, 1], size=n_customers, p=[0.78, 0.22])
})

# 2. Generate Raw Transactions Table (~150,000 records)
n_tx = 150000
transactions = pd.DataFrame({
    "tx_id": [f"TX_{i:07d}" for i in range(1, n_tx + 1)],
    "customer_id": np.random.choice(customer_ids, size=n_tx),
    "tx_date": (pd.to_datetime("2024-01-01") + pd.to_timedelta(np.random.randint(0, 365, n_tx), unit="D")).astype(str),
    "amount": np.round(np.random.exponential(scale=30.0, size=n_tx), 2),
    "status": np.random.choice(["SUCCESS", "FAILED", "PENDING"], size=n_tx, p=[0.85, 0.10, 0.05])
})

# Save raw CSVs and load into raw staging tables in SQLite
customers.to_csv("data/raw_customers.csv", index=False)
transactions.to_csv("data/raw_transactions.csv", index=False)

conn = sqlite3.connect("data/churn_warehouse.db")
customers.to_sql("raw_customers", conn, if_exists="replace", index=False)
transactions.to_sql("raw_transactions", conn, if_exists="replace", index=False)
conn.close()

print("Success: Generated CSVs and loaded raw tables into data/churn_warehouse.db")

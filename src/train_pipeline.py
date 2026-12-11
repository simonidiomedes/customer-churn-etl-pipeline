import pandas as pd
import numpy as np
from sqlalchemy import create_engine, text
from sklearn.model_selection import train_test_split
from sklearn.ensemble import RandomForestClassifier
from sklearn.metrics import classification_report, roc_auc_score, accuracy_score

# 1. Connect to SQLite Data Warehouse via SQLAlchemy
DB_PATH = "sqlite:///data/churn_warehouse.db"
engine = create_engine(DB_PATH)

def run_sql_file(filepath):
    """Executes multi-statement SQL scripts cleanly."""
    with open(filepath, "r") as file:
        sql_script = file.read()
    
    # Split statements by semicolon and execute each
    statements = [stmt.strip() for stmt in sql_script.split(";") if stmt.strip()]
    with engine.begin() as conn:
        for stmt in statements:
            conn.execute(text(stmt))
    print(f"Executed {filepath} successfully.")

print("--- Step 1: Running SQL ETL Pipeline ---")
run_sql_file("sql/01_schema.sql")
run_sql_file("sql/02_etl_features.sql")

print("\n--- Step 2: Extracting Clean Features into Pandas ---")
df = pd.read_sql("SELECT * FROM ml_customer_features", con=engine)
print(f"Loaded {len(df):,} clean customer records.")

print("\n--- Step 3: Python Behavioral Feature Engineering ---")
# Create failure rate and spend-per-day velocity features
df["tx_failure_rate"] = np.where(
    df["total_transactions"] > 0,
    df["failed_tx_count"] / df["total_transactions"],
    0.0
)
df["spend_per_tenure_day"] = df["total_spend"] / (df["tenure_days"] + 1)

# One-hot encode categorical variables (plan_type, region)
df_encoded = pd.get_dummies(df, columns=["plan_type", "region"], drop_first=True)

# Prepare features (X) and target (y)
X = df_encoded.drop(columns=["customer_id", "churned"])
y = df_encoded["churned"]

X_train, X_test, y_train, y_test = train_test_split(
    X, y, test_size=0.2, random_state=42, stratify=y
)

print("\n--- Step 4: Training Random Forest Churn Model ---")
model = RandomForestClassifier(
    n_estimators=100,
    max_depth=10,
    class_weight="balanced",
    random_state=42,
    n_jobs=-1
)
model.fit(X_train, y_train)

# Evaluate performance
y_pred = model.predict(X_test)
y_prob = model.predict_proba(X_test)[:, 1]

print(f"\nModel Accuracy: {accuracy_score(y_test, y_pred):.2%}")
print(f"ROC-AUC Score:  {roc_auc_score(y_test, y_prob):.4f}")
print("\nClassification Report:")
print(classification_report(y_test, y_pred))

# Extract Top 5 Churn Drivers for Business Stakeholders
feature_importances = pd.Series(model.feature_importances_, index=X.columns)
print("Top 5 Behavioral Drivers of Customer Churn:")
for feat, score in feature_importances.nlargest(5).items():
    print(f"  - {feat}: {score:.4f}")

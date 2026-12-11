\# End-to-End Customer Churn \& ETL Pipeline



An end-to-end Data Engineering and Machine Learning pipeline that ingests 200,000+ raw customer and transactional records, cleans and normalizes them in a relational database using SQL, extracts analytical features via SQLAlchemy, and trains a classification model to identify high-risk churn customers.



\## Architecture \& Workflow

1\. \*\*Data Ingestion (`src/generate\_data.py`):\*\* Simulates raw, messy customer subscriptions (52,000+ rows with duplicates, NULLs, and inconsistent formatting) and 150,000+ payment transactions into staging tables.

2\. \*\*Database Normalization (`sql/01\_schema.sql`):\*\* Enforces data integrity using primary keys, foreign keys, `CHECK` constraints, and indexes across `dim\_customers` and `fact\_transactions`.

3\. \*\*SQL ETL \& Feature Engineering (`sql/02\_etl\_features.sql`):\*\* Uses Common Table Expressions (CTEs) and Window Functions (`ROW\_NUMBER()`, `LAG()`, `RANK()`) to deduplicate records, standardize categories, calculate inter-transaction intervals, and rank regional customer spend.

4\. \*\*ML Pipeline (`src/train\_pipeline.py`):\*\* Connects to SQLite via SQLAlchemy, engineers behavioral ratios (`tx\_failure\_rate`, `spend\_per\_tenure\_day`) in Pandas, and trains a balanced Random Forest Classifier using Scikit-Learn.



\## Tech Stack

\* \*\*Database \& Querying:\*\* SQL (SQLite, CTEs, Window Functions, Relational Modeling)

\* \*\*Programming \& Data Manipulation:\*\* Python, Pandas, NumPy, SQLAlchemy

\* \*\*Machine Learning:\*\* Scikit-Learn (Random Forest Classifier)



\## How to Run Locally

```bash

\# 1. Clone the repository

git clone https://github.com

cd customer-churn-etl-pipeline



\# 2. Install dependencies

pip install -r requirements.txt



\# 3. Generate raw staging data

python src/generate\_data.py



\# 4. Run SQL ETL transformations and train the churn model

python src/train\_pipeline.py

```



\## Key Business Takeaways

\* \*\*Transaction Failure Monitoring:\*\* Customers experiencing elevated payment failure rates show significantly higher churn risk, highlighting an opportunity for automated billing retry workflows.

\* \*\*Recency \& Engagement:\*\* Days since last transaction (`days\_since\_last\_tx`) and average transaction frequency serve as early warning indicators for retention teams before subscription cancellation occurs.



\## Done by Diomedes I Simoni(BSc in AI, ML \& DS)




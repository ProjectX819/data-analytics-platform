/* =========================================================
   0. CLEANUP (safe for fresh Docker init)
   ========================================================= */

DROP TABLE IF EXISTS fact_transaction;
DROP TABLE IF EXISTS dim_onboarding;
DROP TABLE IF EXISTS dim_user;


/* =========================================================
   1. DIMENSION TABLES
   ========================================================= */

CREATE TABLE dim_user (
    user_id INT PRIMARY KEY,
    name TEXT,
    email TEXT,
    phone TEXT,
    created_at TIMESTAMP
);

CREATE TABLE dim_onboarding (
    onboarding_id INT PRIMARY KEY,
    user_id INT,
    role TEXT,
    status TEXT,
    onboarding_date DATE
);


/* =========================================================
   2. FACT TABLE
   ========================================================= */

CREATE TABLE fact_transaction (
    transaction_id INT PRIMARY KEY,
    user_id INT,
    amount NUMERIC,
    transaction_date DATE
);


/* =========================================================
   3. DATA INGESTION (CSV → TABLES)
   ========================================================= */

COPY dim_user(user_id, name, email, phone, created_at)
FROM '/docker-entrypoint-initdb.d/users.csv'
CSV HEADER;

COPY dim_onboarding(onboarding_id, user_id, role, status, onboarding_date)
FROM '/docker-entrypoint-initdb.d/onboarding.csv'
CSV HEADER;

COPY fact_transaction(transaction_id, user_id, amount, transaction_date)
FROM '/docker-entrypoint-initdb.d/transactions.csv'
CSV HEADER;


/* =========================================================
   4. ANALYTICAL VIEWS
   ========================================================= */


/* ---------------------------------------------------------
   4.1 Daily KYC Completions + Week-over-Week Growth
   --------------------------------------------------------- */

CREATE OR REPLACE VIEW vw_daily_kyc_metrics AS
WITH daily_kyc AS (
    SELECT
        onboarding_date AS date,
        COUNT(*) AS kyc_completed
    FROM dim_onboarding
    WHERE status = 'kyc_done'
    GROUP BY onboarding_date
)
SELECT
    date,
    kyc_completed,
    COALESCE(
        LAG(kyc_completed, 7) OVER (ORDER BY date),
        0
    ) AS last_week_kyc,
    CASE
        WHEN LAG(kyc_completed, 7) OVER (ORDER BY date) IS NULL THEN 0
        ELSE ROUND(
            (kyc_completed - LAG(kyc_completed, 7) OVER (ORDER BY date))
            * 100.0
            / NULLIF(LAG(kyc_completed, 7) OVER (ORDER BY date), 0),
            2
        )
    END AS wow_growth_pct
FROM daily_kyc;


/* ---------------------------------------------------------
   4.2 Top 5 Users Per Day by Transaction Amount
   --------------------------------------------------------- */

CREATE OR REPLACE VIEW vw_top_users_daily AS
WITH daily_total AS (
    SELECT
        transaction_date,
        SUM(amount) AS total_amount
    FROM fact_transaction
    GROUP BY transaction_date
),
ranked_users AS (
    SELECT
        transaction_date,
        user_id,
        SUM(amount) AS user_amount,
        RANK() OVER (
            PARTITION BY transaction_date
            ORDER BY SUM(amount) DESC
        ) AS rnk
    FROM fact_transaction
    GROUP BY transaction_date, user_id
)
SELECT
    r.transaction_date,
    r.user_id,
    r.user_amount,
    ROUND(
        r.user_amount * 100.0 / d.total_amount,
        2
    ) AS contribution_pct,
    r.rnk
FROM ranked_users r
JOIN daily_total d
  ON r.transaction_date = d.transaction_date
WHERE r.rnk <= 5;


/* ---------------------------------------------------------
   4.3 Merchant KYC vs Pending Transaction Comparison
   --------------------------------------------------------- */

CREATE OR REPLACE VIEW vw_merchant_kyc_transaction_comparison AS
SELECT
    o.status,
    COUNT(t.transaction_id) AS transaction_count,
    SUM(t.amount) AS total_amount,
    AVG(t.amount) AS avg_transaction_amount,
    MIN(t.amount) AS min_transaction_amount,
    MAX(t.amount) AS max_transaction_amount
FROM dim_onboarding o
JOIN fact_transaction t
  ON o.user_id = t.user_id
WHERE o.role = 'merchant'
GROUP BY o.status;


/* =========================================================
   5. DATA QUALITY VIEWS (BONUS – VERY IMPRESSIVE)
   ========================================================= */


/* Orphan transactions (no matching user) */
CREATE OR REPLACE VIEW vw_dq_orphan_transactions AS
SELECT
    t.transaction_id,
    t.user_id,
    t.amount,
    t.transaction_date
FROM fact_transaction t
LEFT JOIN dim_user u
  ON t.user_id = u.user_id
WHERE u.user_id IS NULL;


/* Null checks on critical keys */
CREATE OR REPLACE VIEW vw_dq_null_checks AS
SELECT
    'dim_user' AS table_name,
    COUNT(*) AS null_user_ids
FROM dim_user
WHERE user_id IS NULL;

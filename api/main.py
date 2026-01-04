from fastapi import FastAPI
import psycopg2
from psycopg2.extras import RealDictCursor
import os
from dotenv import load_dotenv

load_dotenv()
FastAPI(title="Analytics API")
app = FastAPI()

def get_db_connection():
    return psycopg2.connect(
        host=os.getenv("DB_HOST"),
        port=os.getenv("DB_PORT"),
        database=os.getenv("DB_NAME"),
        user=os.getenv("DB_USER"),
        password=os.getenv("DB_PASSWORD")
    )



@app.get("/health")
def health():
    return {"status": "ok"}

@app.get("/metrics/kyc/daily")
def daily_kyc_metrics():
    with get_db_connection() as conn:
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("SELECT * FROM vw_daily_kyc_metrics ORDER BY date;")
            return cur.fetchall()
@app.get("/metrics/transactions/top-users")
def top_users_daily():
    with get_db_connection() as conn:
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("""
                SELECT *
                FROM vw_top_users_daily
                ORDER BY transaction_date, rnk;
            """)
            return cur.fetchall()
@app.get("/metrics/merchants/kyc-comparison")
def merchant_kyc_comparison():
    with get_db_connection() as conn:
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("""
                SELECT *
                FROM vw_merchant_kyc_transaction_comparison;
            """)
            return cur.fetchall()




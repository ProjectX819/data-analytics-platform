from fastapi.testclient import TestClient
from api.main import app

client = TestClient(app)


def test_health_endpoint():
    response = client.get("/health")
    assert response.status_code == 200
    assert response.json() == {"status": "ok"}



def test_daily_kyc_metrics():
    response = client.get("/metrics/kyc/daily")

    assert response.status_code == 200
    assert isinstance(response.json(), list)

    # If data exists, validate schema of first row
    if len(response.json()) > 0:
        row = response.json()[0]
        assert "date" in row
        assert "kyc_completed" in row
        assert "last_week_kyc" in row
        assert "wow_growth_pct" in row


# --------------------
# Top Users Per Day
# --------------------
def test_top_users_daily():
    response = client.get("/metrics/transactions/top-users")

    assert response.status_code == 200
    assert isinstance(response.json(), list)

    if len(response.json()) > 0:
        row = response.json()[0]
        assert "transaction_date" in row
        assert "user_id" in row
        assert "user_amount" in row
        assert "contribution_pct" in row
        assert "rnk" in row


# --------------------
# Merchant KYC Comparison
# --------------------
def test_merchant_kyc_comparison():
    response = client.get("/metrics/merchants/kyc-comparison")

    assert response.status_code == 200
    assert isinstance(response.json(), list)

    if len(response.json()) > 0:
        row = response.json()[0]
        assert "status" in row
        assert "transaction_count" in row
        assert "total_amount" in row
        assert "avg_transaction_amount" in row

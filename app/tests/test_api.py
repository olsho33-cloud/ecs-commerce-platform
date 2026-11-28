import pytest

from app import app, orders


# 각 테스트마다 독립적인 테스트 환경 제공
@pytest.fixture
def client():
    app.config["TESTING"] = True

    orders.clear()

    with app.test_client() as client:
        yield client

    orders.clear()


def test_index(client):
    response = client.get("/")

    assert response.status_code == 200
    assert "service" in response.get_json()


def test_health(client):
    response = client.get("/health")

    assert response.status_code == 200
    assert response.get_json()["status"] == "healthy"


def test_ready(client):
    response = client.get("/ready")

    assert response.status_code == 200
    assert response.get_json()["status"] == "ready"


def test_create_order(client):
    response = client.post(
        "/api/v1/orders",
        json={"item": "keyboard", "quantity": 2}
    )

    assert response.status_code == 201
    assert response.get_json()["item"] == "keyboard"
    assert response.get_json()["quantity"] == 2
    assert "id" in response.get_json()


def test_get_orders(client):
    client.post(
        "/api/v1/orders",
        json={"item": "monitor", "quantity": 1}
    )

    response = client.get("/api/v1/orders")

    assert response.status_code == 200
    assert response.get_json()["count"] == 1


@pytest.mark.parametrize(
    "payload",
    [
        {},
        {"item": "", "quantity": 1},
        {"item": "keyboard", "quantity": 0},
        {"item": "keyboard", "quantity": -1},
        {"item": "keyboard", "quantity": "2"},
        {"item": "keyboard", "quantity": True},
    ]
)
def test_invalid_order(client, payload):
    response = client.post(
        "/api/v1/orders",
        json=payload
    )

    assert response.status_code == 400


def test_invalid_json(client):
    response = client.post(
        "/api/v1/orders",
        data="invalid-json",
        content_type="application/json"
    )

    assert response.status_code == 400

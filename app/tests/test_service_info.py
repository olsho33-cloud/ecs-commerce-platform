from app import app


def test_service_info():
    """신규 서비스 정보 API의 응답을 검증한다."""

    with app.test_client() as client:
        response = client.get("/api/v1/info")

        assert response.status_code == 200

        data = response.get_json()

        assert data["service"] == "ecs-commerce-api"
        assert data["platform"] == "AWS ECS Fargate"
        assert data["deployment"] == "GitHub Actions CI/CD"
        assert "version" in data

        # 민감한 정보가 응답에 포함되지 않는지 확인한다.
        assert "password" not in data
        assert "db_password" not in data
        assert "secret" not in data

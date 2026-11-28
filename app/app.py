import os
import logging
import uuid

import psycopg

from psycopg.rows import dict_row
from flask import Flask, jsonify, request

app = Flask(__name__)


# ==========================================
# 1. 애플리케이션 환경 설정
# ==========================================

# [수정 가능] ECS Task Definition에서 전달할 환경변수
APP_NAME = os.getenv("APP_NAME", "ecs-commerce-api")
APP_VERSION = os.getenv("APP_VERSION", "2.0.0")
APP_ENV = os.getenv("APP_ENV", "local")
LOG_LEVEL = os.getenv("LOG_LEVEL", "INFO")

# 요청 본문 크기 제한
app.config["MAX_CONTENT_LENGTH"] = 16 * 1024

logging.basicConfig(
    level=LOG_LEVEL,
    format="%(asctime)s %(levelname)s %(message)s"
)

logger = logging.getLogger(__name__)


# ==========================================
# 2. 데이터베이스 환경 설정
# ==========================================

# false: 메모리 기반 로컬 테스트
# true: PostgreSQL 사용
DATABASE_ENABLED = (
    os.getenv("DATABASE_ENABLED", "false").lower() == "true"
)

# [수정 가능] 로컬 PostgreSQL 또는 AWS RDS 연결 정보
DB_HOST = os.getenv("DB_HOST", "localhost")
DB_PORT = int(os.getenv("DB_PORT", "5432"))
DB_NAME = os.getenv("DB_NAME", "commerce")
DB_USER = os.getenv("DB_USER", "commerceadmin")

# AWS에서는 Secrets Manager를 통해 ECS에 전달
# 실제 비밀번호를 소스코드에 작성하지 않음
DB_PASSWORD = os.getenv("DB_PASSWORD", "")

# AWS RDS에서는 require 사용
# 로컬 PostgreSQL 테스트에서는 disable 사용 가능
DB_SSLMODE = os.getenv("DB_SSLMODE", "require")

# 기존 단위 테스트 및 메모리 모드용 저장소
orders = []


# ==========================================
# 3. PostgreSQL 연결 함수
# ==========================================

def get_db_connection():
    return psycopg.connect(
        host=DB_HOST,
        port=DB_PORT,
        dbname=DB_NAME,
        user=DB_USER,
        password=DB_PASSWORD,
        sslmode=DB_SSLMODE,
        connect_timeout=5,
        options="-c statement_timeout=5000",
        row_factory=dict_row
    )


# ==========================================
# 4. 데이터베이스 초기화
# ==========================================

def init_db():
    if not DATABASE_ENABLED:
        return

    with get_db_connection() as conn:
        with conn.cursor() as cursor:
            cursor.execute("""
                CREATE TABLE IF NOT EXISTS orders (
                    id UUID PRIMARY KEY,
                    item VARCHAR(200) NOT NULL,
                    quantity INTEGER NOT NULL
                        CHECK (quantity > 0),
                    created_at TIMESTAMPTZ
                        NOT NULL DEFAULT NOW()
                )
            """)

    logger.info("Database schema initialized")


# ==========================================
# 5. 서비스 정보
# ==========================================

@app.get("/")
def index():
    return jsonify({
        "service": APP_NAME,
        "version": APP_VERSION,
        "environment": APP_ENV,
        "database_enabled": DATABASE_ENABLED
    }), 200


# ==========================================
# 6. Liveness Check
# ==========================================

@app.get("/health")
def health():
    # 프로세스가 정상적으로 실행되는지만 확인
    # DB 장애가 발생하더라도 프로세스 자체는 살아있음
    return jsonify({
        "status": "healthy"
    }), 200


# ==========================================
# 7. Readiness Check
# ==========================================

@app.get("/ready")
def ready():
    if not DATABASE_ENABLED:
        return jsonify({
            "status": "ready",
            "database": "disabled"
        }), 200

    try:
        with get_db_connection() as conn:
            with conn.cursor() as cursor:
                cursor.execute("SELECT 1")
                cursor.fetchone()

        return jsonify({
            "status": "ready",
            "database": "connected"
        }), 200

    except psycopg.Error as exc:
        # 보안: DB 접속 정보 및 비밀번호 노출 방지
        logger.error(
            "Database readiness failed: %s",
            type(exc).__name__
        )

        return jsonify({
            "status": "not_ready",
            "database": "unavailable"
        }), 503


# ==========================================
# 8. 주문 조회
# ==========================================

@app.get("/api/v1/orders")
def get_orders():
    if not DATABASE_ENABLED:
        return jsonify({
            "count": len(orders),
            "orders": orders
        }), 200

    try:
        with get_db_connection() as conn:
            with conn.cursor() as cursor:
                cursor.execute("""
                    SELECT id, item, quantity, created_at
                    FROM orders
                    ORDER BY created_at DESC
                    LIMIT 100
                """)

                results = cursor.fetchall()

        return jsonify({
            "count": len(results),
            "orders": results
        }), 200

    except psycopg.Error as exc:
        logger.error(
            "Order query failed: %s",
            type(exc).__name__
        )

        return jsonify({
            "error": "Database unavailable"
        }), 503


# ==========================================
# 9. 주문 생성
# ==========================================

@app.post("/api/v1/orders")
def create_order():
    data = request.get_json(silent=True)

    if not isinstance(data, dict):
        return jsonify({
            "error": "Invalid JSON body"
        }), 400

    item = data.get("item")
    quantity = data.get("quantity")

    # 입력값 검증
    if (
        not isinstance(item, str)
        or not item.strip()
        or len(item.strip()) > 200
        or type(quantity) is not int
        or not 1 <= quantity <= 100000
    ):
        return jsonify({
            "error": "Valid item and quantity are required"
        }), 400

    order = {
        "id": str(uuid.uuid4()),
        "item": item.strip(),
        "quantity": quantity
    }

    if not DATABASE_ENABLED:
        orders.append(order)

        logger.info("Order created: %s", order["id"])

        return jsonify(order), 201

    try:
        with get_db_connection() as conn:
            with conn.cursor() as cursor:

                # 보안: Parameterized Query 사용
                # SQL Injection 방지
                cursor.execute("""
                    INSERT INTO orders (
                        id,
                        item,
                        quantity
                    )
                    VALUES (%s, %s, %s)
                    RETURNING id, item, quantity, created_at
                """, (
                    order["id"],
                    order["item"],
                    order["quantity"]
                ))

                result = cursor.fetchone()

        logger.info("Order created: %s", order["id"])

        return jsonify(result), 201

    except psycopg.Error as exc:
        logger.error(
            "Order creation failed: %s",
            type(exc).__name__
        )

        return jsonify({
            "error": "Database unavailable"
        }), 503


# ==========================================
# 10. 데이터베이스 초기화
# ==========================================

# Gunicorn에서 app.py를 import할 때도 실행됨
# 초기 DB 연결에 실패하면 컨테이너 시작 실패로 처리
if DATABASE_ENABLED:
    try:
        init_db()
    except psycopg.Error as exc:
        logger.error(
            "Database initialization failed: %s",
            type(exc).__name__
        )
        raise RuntimeError(
            "Database initialization failed"
        ) from None




@app.get("/api/v1/info")
def service_info():
    """서비스의 공개 가능한 배포 정보를 반환한다."""
    return {
        "service": "ecs-commerce-api",
        "version": os.getenv("APP_VERSION", "local"),
        "platform": "AWS ECS Fargate",
        "deployment": "GitHub Actions CI/CD"
    }, 200

if __name__ == "__main__":
    app.run(
        host="0.0.0.0",
        port=5000,
        debug=False
    )

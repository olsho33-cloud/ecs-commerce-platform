# ==========================================
# Stage 1: Python 패키지 설치
# ==========================================

# [수정 가능] 프로젝트에서 사용하는 Python 버전
FROM python:3.12-slim AS builder

# Debian security updates
# 베이스 이미지에 포함된 취약한 OS 패키지를 업데이트한다.
# 업데이트 후 APT 목록을 삭제하여 이미지 크기를 줄인다.
RUN apt-get update \
    && apt-get upgrade -y \
    && rm -rf /var/lib/apt/lists/*


WORKDIR /build

# Python 가상환경 생성
RUN python -m venv /opt/venv

# 가상환경의 Python과 pip를 우선 사용
ENV PATH="/opt/venv/bin:$PATH"

COPY requirements.txt .

RUN pip install --no-cache-dir -r requirements.txt


# ==========================================
# Stage 2: 실제 운영 이미지
# ==========================================

FROM python:3.12-slim AS runtime

# Debian security updates
# 베이스 이미지에 포함된 취약한 OS 패키지를 업데이트한다.
# 업데이트 후 APT 목록을 삭제하여 이미지 크기를 줄인다.
RUN apt-get update \
    && apt-get upgrade -y \
    && rm -rf /var/lib/apt/lists/*


# Python 캐시 파일 생성 방지
ENV PYTHONDONTWRITEBYTECODE=1

# 로그를 버퍼링하지 않고 즉시 출력
# ECS CloudWatch Logs에서 실시간 로그 확인 가능
ENV PYTHONUNBUFFERED=1

ENV PATH="/opt/venv/bin:$PATH"

# [수정 가능] 애플리케이션 환경 설정
ENV APP_NAME=ecs-commerce-api \
    APP_VERSION=1.0.0 \
    APP_ENV=production \
    LOG_LEVEL=INFO

WORKDIR /app

# 보안: root가 아닌 전용 사용자 및 그룹 생성
RUN groupadd --gid 10001 appgroup \
    && useradd --uid 10001 \
       --gid appgroup \
       --no-create-home \
       --shell /usr/sbin/nologin appuser

# builder 단계에서 설치한 Python 패키지만 복사
COPY --from=builder /opt/venv /opt/venv

# 애플리케이션 파일 복사 및 소유권 지정
COPY --chown=appuser:appgroup app.py .

# 이후 모든 프로세스를 일반 사용자로 실행
USER appuser

# [수정 가능] 애플리케이션 포트
# ECS Task Definition 및 ALB Target Group과 일치해야 함
EXPOSE 5000

# curl을 추가 설치하지 않고 Python으로 상태 확인
HEALTHCHECK --interval=30s \
    --timeout=5s \
    --start-period=15s \
    --retries=3 \
    CMD ["python", "-c", "import urllib.request; urllib.request.urlopen('http://127.0.0.1:5000/health', timeout=3)"]

# [수정 가능] workers, threads, timeout
# 현재는 메모리 기반 주문 저장소이므로 worker 1개 사용
# RDS 연결 이후 worker 수를 늘릴 수 있음
CMD ["gunicorn", \
     "--bind", "0.0.0.0:5000", \
     "--workers", "1", \
     "--threads", "4", \
     "--timeout", "30", \
     "--access-logfile", "-", \
     "--error-logfile", "-", \
     "app:app"]

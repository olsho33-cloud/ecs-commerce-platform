#!/usr/bin/env bash

set -euo pipefail

: "${APP_URL:?APP_URL is required}"
: "${IMAGE_TAG:?IMAGE_TAG is required}"

APP_URL="${APP_URL%/}"

echo "Checking application health..."

for attempt in $(seq 1 12); do

  echo "Attempt: ${attempt}/12"

  if curl -fsS --max-time 10 "$APP_URL/health" \
    && curl -fsS --max-time 10 "$APP_URL/ready" \
    && RESPONSE=$(curl -fsS --max-time 10 "$APP_URL/"); then

    ACTUAL_VERSION=$(jq -r '.version' <<< "$RESPONSE")

    echo
    echo "Expected version: $IMAGE_TAG"
    echo "Actual version:   $ACTUAL_VERSION"

    if [ "$ACTUAL_VERSION" = "$IMAGE_TAG" ]; then

      # 데이터베이스 조회 API도 확인
      curl -fsS --max-time 10 \
        "$APP_URL/api/v1/orders" > /dev/null

      echo "Deployment verification successful."
      exit 0
    fi
  fi

  sleep 10

done

echo "Deployment verification failed."
exit 1

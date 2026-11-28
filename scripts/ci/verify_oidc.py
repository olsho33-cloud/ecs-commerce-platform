import os
import json
import base64
import urllib.request
import urllib.parse


def main():
    # GitHub Actions가 제공하는 OIDC Token 요청 URL
    request_url = os.environ["ACTIONS_ID_TOKEN_REQUEST_URL"]

    separator = "&" if "?" in request_url else "?"

    request_url += separator + urllib.parse.urlencode({
        "audience": "sts.amazonaws.com"
    })

    request = urllib.request.Request(
        request_url,
        headers={
            "Authorization": (
                "Bearer "
                + os.environ["ACTIONS_ID_TOKEN_REQUEST_TOKEN"]
            )
        }
    )

    with urllib.request.urlopen(request, timeout=15) as response:
        token = json.load(response)["value"]

    # JWT Payload 디코딩
    # 실제 서명 검증은 AWS STS에서 수행
    payload = token.split(".")[1]
    payload += "=" * (-len(payload) % 4)

    claims = json.loads(
        base64.urlsafe_b64decode(payload)
    )

    expected = {
        "iss": "https://token.actions.githubusercontent.com",
        "aud": "sts.amazonaws.com",

        # GitHub Repository Variable에서 실제 Subject 참조
        # 기존 Subject와 Immutable Subject 모두 지원
        "sub": os.environ["EXPECTED_OIDC_SUBJECT"],

        "repository": os.environ["GITHUB_REPOSITORY"],
        "ref": "refs/heads/main",
    }

    # 토큰 전체를 로그에 출력하지 않는다.
    for key, expected_value in expected.items():
        actual = claims.get(key)

        print(f"{key}: {actual}")

        if actual != expected_value:
            raise SystemExit(
                f"OIDC claim mismatch: {key}"
            )

    print("All OIDC claims verified successfully.")


if __name__ == "__main__":
    main()

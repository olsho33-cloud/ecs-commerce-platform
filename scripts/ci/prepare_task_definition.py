import os
import json
from pathlib import Path


# AWS RegisterTaskDefinition API에서 허용하는 필드
ALLOWED_FIELDS = {
    "family",
    "taskRoleArn",
    "executionRoleArn",
    "networkMode",
    "containerDefinitions",
    "volumes",
    "placementConstraints",
    "requiresCompatibilities",
    "cpu",
    "memory",
    "pidMode",
    "ipcMode",
    "proxyConfiguration",
    "inferenceAccelerators",
    "ephemeralStorage",
    "runtimePlatform",
    "enableFaultInjection",
}


def main():
    image_uri = os.environ["IMAGE_URI"]
    image_tag = os.environ["IMAGE_TAG"]

    # CUSTOMIZE:
    # 다른 프로젝트에서는 GitHub Variable 변경
    container_name = os.environ["ECS_CONTAINER_NAME"]

    source = json.loads(
        Path("current-task-definition.json").read_text()
    )

    current = source["taskDefinition"]

    # revision, status, registeredAt 등
    # AWS에서 자동 생성하는 읽기 전용 필드 제거
    task_definition = {
        key: value
        for key, value in current.items()
        if key in ALLOWED_FIELDS
    }

    matched = 0

    for container in task_definition["containerDefinitions"]:
        if container["name"] != container_name:
            continue

        matched += 1

        # 신규 ECR Image URI 적용
        container["image"] = image_uri

        # 애플리케이션 버전 갱신
        environment = container.setdefault("environment", [])

        environment[:] = [
            entry
            for entry in environment
            if entry["name"] != "APP_VERSION"
        ]

        environment.append({
            "name": "APP_VERSION",
            "value": image_tag,
        })

    if matched != 1:
        raise SystemExit(
            "Expected exactly one matching ECS container."
        )

    Path("new-task-definition.json").write_text(
        json.dumps(task_definition, indent=2)
    )

    print(f"Container: {container_name}")
    print(f"New image: {image_uri}")
    print(f"Version: {image_tag}")
    print("Task definition prepared successfully.")


if __name__ == "__main__":
    main()

import re
import json
import subprocess
from pathlib import Path


path = Path(".github/workflows/ci-cd.yml")
content = path.read_text()

pattern = re.compile(
    r"(?m)^(\s*uses:\s*)([\w.-]+/[\w.-]+)@([^\s#]+)"
)

cache = {}


def replace_action(match):
    prefix, repository, version = match.groups()

    # 이미 Commit SHA가 고정된 경우 유지
    if re.fullmatch(r"[0-9a-f]{40}", version):
        return match.group(0)

    key = (repository, version)

    if key not in cache:
        result = subprocess.check_output(
            [
                "gh",
                "api",
                f"repos/{repository}/commits/{version}",
            ],
            text=True,
        )

        sha = json.loads(result)["sha"]

        if not re.fullmatch(r"[0-9a-f]{40}", sha):
            raise RuntimeError(
                f"Invalid commit SHA: {repository}"
            )

        cache[key] = sha

        print(f"{repository}@{version} -> {sha}")

    return (
        f"{prefix}{repository}@{cache[key]}"
        f" # {version}"
    )


updated = pattern.sub(replace_action, content)

path.write_text(updated)

print("All external actions pinned successfully.")

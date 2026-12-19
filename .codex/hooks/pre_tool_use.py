"""Read fresh AeroWorks instructions for each PreToolUse event."""

import json
import os
from pathlib import Path
import sys


def instructions():
    project = Path(__file__).resolve().parents[2] / "AGENTS.md"
    try:
        rules = project.read_text(encoding="utf-8-sig")
    except FileNotFoundError:
        return {"permissionDecision": "deny",
                "permissionDecisionReason": f"Restore the required project file: {project}"}

    user = Path(os.environ["USERPROFILE"]) / ".codex" / "AGENTS.md"
    sections = []
    try:
        sections.append(f"User instructions ({user}):\n{user.read_text(encoding='utf-8-sig')}")
    except FileNotFoundError:
        pass
    sections.append(f"Project instructions ({project}):\n{rules}")
    return {"additionalContext": "\n\n".join(sections)}


if __name__ == "__main__":
    sys.stdin.buffer.read()  # Consume the event; its cwd and tool arguments are irrelevant.
    try:
        result = instructions()
    except (OSError, UnicodeError, KeyError) as error:
        result = {"permissionDecision": "deny",
                  "permissionDecisionReason": f"Cannot load AGENTS.md: {error}"}
    print(json.dumps({"hookSpecificOutput": {"hookEventName": "PreToolUse", **result}}))

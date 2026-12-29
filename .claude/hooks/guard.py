"""Claude Code 훅 (PreToolUse · Bash / PowerShell).

1. 전체 테스트 (run_tests.py all)는 돌리기 전에 사용자에게 물어봄
2. git commit 앞에서 기획과 구현이 따로 바뀌었으면 알림 (막지는 않음)
규칙: .claude/rules/testing.md · plan-vs-code.md
"""
import json
import os
import re
import subprocess
import sys

CODE = ("scripts/", "scenes/", "autoload/", "data/")
PLAN = ("docs/plan/", "docs/systems/", "docs/story/", "docs/data/", "docs/game-plan.md")
FULL_TEST = re.compile(r"run_tests\.py[\"']?(?![^|;&\n]*--list)(?:[ \t]+[^\s|;&]+)*?[ \t]+[\"']?all\b")  # --list는 이름만 보는 것
COMMIT = re.compile(r"\bgit\b[^|;&\n]*\scommit\b")


def changed(root: str) -> list:
    out = subprocess.run(["git", "status", "--porcelain", "-z", "--untracked-files=all"], cwd=root, capture_output=True, timeout=20).stdout
    parts = out.decode("utf8", "replace").split("\0")
    paths, i = [], 0
    while i < len(parts):
        entry = parts[i]
        if len(entry) > 3:
            paths.append(entry[3:])
            if entry[0] in "RC":  # 이름 바꾸기는 옛 이름이 다음 칸에 옴
                i += 1
        i += 1
    return paths


def note(paths: list) -> str:
    code = [p for p in paths if p.startswith(CODE) and not p.endswith((".uid", ".import"))]
    plan = [p for p in paths if p.startswith(PLAN)]
    show = lambda items: " · ".join(items[:5]) + (f" 외 {len(items) - 5}개" if len(items) > 5 else "")
    if code and not plan:
        return f"⚠ 코드 · 데이터만 바뀌고 기획 문서는 그대로예요 ({show(code)}). 규칙이 바뀌었으면 같은 커밋에서 문서도 고치세요."
    if plan and not code:
        return f"⚠ 기준 기획만 바뀌고 구현은 그대로예요 ({show(plan)}). 이미 구현된 기획이 바뀐 것인지 확인하세요."
    return ""


def main() -> None:
    sys.stdout.reconfigure(encoding="utf8")
    data = json.loads(sys.stdin.buffer.read().decode("utf8"))
    command = str(data.get("tool_input", {}).get("command", ""))
    if FULL_TEST.search(command):
        print(json.dumps({"hookSpecificOutput": {"hookEventName": "PreToolUse", "permissionDecision": "ask",
              "permissionDecisionReason": "전체 테스트는 오래 걸려요. 관련된 것만 돌리려면 `python tests/run_tests.py`, 푸시 전이면 `fast`."}}, ensure_ascii=False))
        return
    if COMMIT.search(command):
        text = note(changed(os.environ.get("CLAUDE_PROJECT_DIR") or data.get("cwd") or "."))
        if text:
            print(json.dumps({"systemMessage": text, "hookSpecificOutput": {"hookEventName": "PreToolUse",
                  "additionalContext": text + " (.claude/rules/plan-vs-code.md)"}}, ensure_ascii=False))


if __name__ == "__main__":
    try:
        main()
    except Exception as error:  # 훅이 고장 나도 작업은 막지 않음
        print(f"guard.py: {error}", file=sys.stderr)

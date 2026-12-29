"""Claude Code 훅 (PreToolUse · Edit / Write / NotebookEdit / Bash / PowerShell).

Godot · Aseprite MCP가 둘 다 연결돼 있지 않으면 게임 구현 (아래 GAME의 파일을 바꾸는 일)을 막음.
기획 문서 · 규칙 · 읽기 · 테스트는 막지 않음. 연결 확인은 `claude mcp get`이고 (2~3초), 둘 다 됐을 때만 10분 동안 기억함.
셸 명령은 흔한 쓰기만 알아봄 (sed -i · 파일로 보내기 · tee · git apply · 변환기). 규칙: .claude/rules/mcp-first.md
"""
import concurrent.futures
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time

SERVERS = ("godot", "aseprite")
GAME = ("scripts/", "scenes/", "autoload/", "data/", "assets/", "project.godot")
REMEMBER = 600
# 셸에서 게임 파일을 가리키는 경로 (docs/data/ 같은 것은 빼고)
PATH = r"[\"']?(?:\./|[^\s\"'|;&>]*lord-of-the-night[\\/])?(?:scripts|scenes|autoload|data|assets)[\\/]"
SHELL_WRITES = [
    re.compile(r"\bsed\b[^|;&\n]*\s-i[^|;&\n]*\s" + PATH),
    re.compile(r">>?\s*" + PATH),
    re.compile(r"\btee\b(?:\s+-a)?\s+" + PATH),
    re.compile(r"\b(?:Set-Content|Add-Content|Out-File)\b[^|;&\n]*\s" + PATH, re.I),
    re.compile(r"\bgit\s+apply\b(?![^|;&\n]*--(?:check|stat))"),
    re.compile(r"csv_to_tres\.gd(?![^|;&\n]*--check)(?=[^|;&\n]*(?:$|[|;&\n]))"),
]


def is_game_work(tool: str, given: dict, root: str) -> bool:
    if tool in ("Bash", "PowerShell"):
        command = str(given.get("command", ""))
        if "csv_to_tres.gd" in command and "--script" not in command:  # 변환기를 읽기만 하는 것
            return any(rule.search(command) for rule in SHELL_WRITES[:-1])
        return any(rule.search(command) for rule in SHELL_WRITES)
    path = str(given.get("file_path") or given.get("notebook_path") or "")
    if not path:
        return False
    try:
        inside = os.path.relpath(os.path.join(root, path), root).replace("\\", "/")
    except ValueError:  # 다른 드라이브
        return False
    return inside.lower().startswith(GAME)


def connected(name: str, root: str) -> bool:
    claude = shutil.which("claude")
    if not claude:
        return False
    try:
        done = subprocess.run([claude, "mcp", "get", name], cwd=root, capture_output=True, stdin=subprocess.DEVNULL, timeout=25)
    except subprocess.TimeoutExpired:
        return False
    return re.search(r"Status:.*\bConnected\b", done.stdout.decode("utf8", "replace")) is not None


def missing(root: str) -> list:
    memo = os.path.join(tempfile.gettempdir(), "lotn_mcp_" + hashlib.md5(os.path.normcase(root).encode()).hexdigest()[:10])
    if os.path.isfile(memo) and time.time() - os.path.getmtime(memo) < REMEMBER:
        return []
    with concurrent.futures.ThreadPoolExecutor() as pool:
        states = list(pool.map(lambda name: connected(name, root), SERVERS))
    lost = [name for name, ok in zip(SERVERS, states) if not ok]
    if not lost:
        with open(memo, "w") as file:
            file.write("ok")
    return lost


def main() -> None:
    sys.stdout.reconfigure(encoding="utf8")
    data = json.loads(sys.stdin.buffer.read().decode("utf8"))
    root = os.path.abspath(os.environ.get("CLAUDE_PROJECT_DIR") or data.get("cwd") or ".")
    if not is_game_work(str(data.get("tool_name", "")), data.get("tool_input", {}), root):
        return
    lost = missing(root)
    if lost:
        reason = (f"⛔ MCP가 연결되지 않아 구현을 멈췄어요: {' · '.join(lost)}. /mcp에서 다시 연결하세요 (설정 예: .mcp.json.example). "
                  "다른 방법으로 돌아가서 파일을 고치지 말고 사용자에게 알릴 것. 기획 문서 작업은 계속할 수 있음.")
        print(json.dumps({"systemMessage": reason, "hookSpecificOutput": {"hookEventName": "PreToolUse",
              "permissionDecision": "deny", "permissionDecisionReason": reason}}, ensure_ascii=False))


if __name__ == "__main__":
    main()

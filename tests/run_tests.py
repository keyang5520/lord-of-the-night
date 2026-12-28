"""테스트 실행기: 여러 테스트를 한꺼번에 돌리고 실패만 짧게 보여 준다.

  python tests/run_tests.py              빠른 묶음 (화면 없는 로직 테스트, 1~2분)
  python tests/run_tests.py all          전체 (오래 걸리는 로직 · 화면 클릭까지)
  python tests/run_tests.py save dark    이름에 이 글자가 든 테스트만
  옵션: -j 6 (한꺼번에 몇 개) · --godot 경로 (또는 환경 변수 GODOT) · --slow (느린 순서도 보여 줌)

저장: 테스트마다 user://test/<이름>/ 을 쓰고 (GameState.user_file), 여기서는 APPDATA까지 따로 두어 플레이 저장과 완전히 떨어진다.
출력 전문은 .godot/test_run/<실행 번호>/<이름>.log. 실패가 하나라도 있으면 끝 코드 1.
"""
import argparse
import concurrent.futures
import glob
import os
import re
import shutil
import subprocess
import sys
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RUNS = os.path.join(ROOT, ".godot", "test_run")
WORK = os.path.join(RUNS, str(os.getpid()))  # 동시에 두 번 돌려도 서로 안 지우게
# 검사가 아니라 숫자를 보여 주는 것 · 그림 찍기 (test_ · ui_로 시작하지 않는 파일)는 묶음에 안 들어감. 아래는 예외
EXTRA_ALL = ["smoke_run_ui", "walk_act1", "play_act1"]
# 1분 넘게 걸려 빠른 묶음에서 빠지는 로직 테스트
SLOW = {"test_territory_logic", "test_night_map_logic", "test_dark_lord_ai", "test_day_scenes"}
LIMIT = {"play_act1": 1200, "test_territory_logic": 900, "ui_guide_click": 900}
DEFAULT_LIMIT = 420
# 통과로 끝나도 이게 찍히면 실패 (중간에 함수가 멈춘 채 나머지 검사를 건너뛴 것)
BROKEN = re.compile(r"SCRIPT ERROR|Parse Error|Failed to load script")


def find_godot(given: str) -> str:
    for path in [given, os.environ.get("GODOT", "")] + sorted(glob.glob("G:/Godot/**/Godot_v*_console.exe", recursive=True), reverse=True):
        if path and os.path.isfile(path):
            return path
    for name in ("godot", "godot4"):
        if shutil.which(name):
            return shutil.which(name)
    sys.exit("Godot을 못 찾음: --godot 경로 또는 환경 변수 GODOT")


def pick(words: list) -> list:
    names = sorted(os.path.basename(p)[:-3] for p in glob.glob(os.path.join(ROOT, "tests", "*.gd")))
    checks = [n for n in names if n.startswith(("test_", "ui_")) or n in EXTRA_ALL]
    if words == ["all"]:
        return checks
    if not words or words == ["fast"]:
        return [n for n in checks if n.startswith("test_") and n not in SLOW]
    return [n for n in names if any(w in n for w in words)]


def refresh_classes(godot: str) -> None:
    """새 class_name이 Godot 목록에 없으면 (에디터를 안 켠 채 파일이 늘었으면) 먼저 한 번 가져오기"""
    cache = os.path.join(ROOT, ".godot", "global_script_class_cache.cfg")
    known = open(cache, encoding="utf8").read() if os.path.isfile(cache) else ""
    for path in glob.glob(os.path.join(ROOT, "scripts", "**", "*.gd"), recursive=True):
        with open(path, encoding="utf8") as file:
            found = re.search(r"^class_name (\w+)", file.read(), re.M)
        if found and f'&"{found[1]}"' not in known:
            print(f"새 클래스 {found[1]}: 가져오기부터")
            env = dict(os.environ, APPDATA=os.path.join(WORK, "user", "import"))
            os.makedirs(env["APPDATA"], exist_ok=True)
            subprocess.run([godot, "--headless", "--path", ROOT, "--import"], env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=600)
            return


def run(godot: str, name: str) -> dict:
    user = os.path.join(WORK, "user", name)
    os.makedirs(user, exist_ok=True)
    env = dict(os.environ, APPDATA=user, XDG_DATA_HOME=user)
    start = time.time()
    try:
        done = subprocess.run([godot, "--headless", "--path", ROOT, "--script", f"res://tests/{name}.gd"], env=env,
                              stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=LIMIT.get(name, DEFAULT_LIMIT))
        text, code = done.stdout.decode("utf8", "replace"), done.returncode
    except subprocess.TimeoutExpired as late:
        text, code = (late.stdout or b"").decode("utf8", "replace"), "시간 초과"
    with open(os.path.join(WORK, name + ".log"), "w", encoding="utf8") as log:
        log.write(text)
    lines = text.splitlines()
    bad = [line.strip() for line in lines if line.strip().startswith(("FAIL", "✘")) or BROKEN.search(line)]
    return {"name": name, "code": code, "bad": bad, "ok": code == 0 and not bad, "sec": time.time() - start,
            "checks": sum(1 for line in lines if line.strip().startswith(("ok ", "✔")))}


def main() -> int:
    sys.stdout.reconfigure(encoding="utf8", line_buffering=True)
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("what", nargs="*")
    parser.add_argument("-j", type=int, default=max(2, min(8, (os.cpu_count() or 4) // 2)))
    parser.add_argument("--godot", default="")
    parser.add_argument("--slow", action="store_true")
    args = parser.parse_args()
    names = pick(args.what)
    if not names:
        sys.exit("맞는 테스트가 없음")
    for old in glob.glob(os.path.join(RUNS, "*")):  # 하루 지난 기록은 비움
        if time.time() - os.path.getmtime(old) > 86400:
            shutil.rmtree(old, ignore_errors=True)
    os.makedirs(WORK, exist_ok=True)
    godot = find_godot(args.godot)
    refresh_classes(godot)
    # 오래 걸리는 것부터 시작해야 끝에 하나만 남아 기다리지 않음
    names.sort(key=lambda n: (-LIMIT.get(n, 0), -os.path.getsize(os.path.join(ROOT, "tests", n + ".gd"))))
    start = time.time()
    results = []
    with concurrent.futures.ThreadPoolExecutor(args.j) as pool:
        for job in concurrent.futures.as_completed([pool.submit(run, godot, n) for n in names]):
            r = job.result()
            results.append(r)
            if not r["ok"]:
                print(f"실패 {r['name']} (끝 코드 {r['code']}, {r['sec']:.0f}초)")
                for line in r["bad"][:8]:
                    print("   ", line[:200])
                if len(r["bad"]) > 8:
                    print(f"    … {len(r['bad']) - 8}줄 더 ({os.path.relpath(WORK, ROOT)}/{r['name']}.log)")
    if args.slow:
        for r in sorted(results, key=lambda r: -r["sec"])[:15]:
            print(f"{r['sec']:6.1f}초 {r['name']}")
    failed = [r["name"] for r in results if not r["ok"]]
    print(f"{len(results) - len(failed)}/{len(results)} 통과 · 검사 {sum(r['checks'] for r in results)}개 · {time.time() - start:.0f}초"
          + (f" · 실패: {' '.join(sorted(failed))}" if failed else ""))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())

"""테스트 실행기: 여러 테스트를 한꺼번에 돌리고 실패만 짧게 보여 준다.

  python tests/run_tests.py              바뀐 파일과 관련된 것만 (tests/test_map.json이 고름) ← 평소에는 이것
  python tests/run_tests.py fast         빠른 묶음 (화면 없는 로직 테스트, 5분쯤) ← 푸시 전
  python tests/run_tests.py all          전체 (오래 걸리는 로직 · 화면 클릭까지)
  python tests/run_tests.py save dark    이름에 이 글자가 든 테스트만
  옵션: -j 6 (한꺼번에 몇 개) · --godot 경로 (또는 환경 변수 GODOT) · --slow (느린 순서도 보여 줌) · --list (돌리지 않고 이름만)

저장: 테스트마다 user://test/<이름>/ 을 쓰고 (GameState.user_file), 여기서는 APPDATA까지 따로 두어 플레이 저장과 완전히 떨어진다.
출력 전문은 .godot/test_run/<실행 번호>/<이름>.log. 실패가 하나라도 있으면 끝 코드 1.
"""
import argparse
import concurrent.futures
import glob
import json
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
EXTRA_ALL = ["walk_act1", "play_act1"]
# 1분 넘게 걸려 빠른 묶음에서 빠지는 로직 테스트
SLOW = {"test_dark_lord_ai", "test_day_scenes"}
LIMIT = {"play_act1": 1200, "ui_guide_click": 900, "test_nightmap_pins": 900}
DEFAULT_LIMIT = 120  # 초. 넘으면 무조건 끄고 다음 테스트로 (통과로 세지 않음)
LATE = "시간 초과로 끔"
# 통과로 끝나도 이게 찍히면 실패 (중간에 함수가 멈춘 채 나머지 검사를 건너뛴 것)
BROKEN = re.compile(r"SCRIPT ERROR|Parse Error|Failed to load script")


# Godot을 찾는 곳 (컴퓨터마다 다름). 가장 높은 버전을 씀
GODOT_HOMES = ["G:/Godot/**/Godot_v*_console.exe", "C:/Godat/Godot_v*_console.exe", "C:/game/Godot_v*/Godot_v*_console.exe"]


def find_godot(given: str) -> str:
    found = [path for home in GODOT_HOMES for path in glob.glob(home, recursive=True)]
    found.sort(key=lambda path: [int(n) for n in re.findall(r"\d+", os.path.basename(path).split("-")[0])], reverse=True)
    for path in [given, os.environ.get("GODOT", "")] + found:
        if path and os.path.isfile(path):
            return path
    for name in ("godot", "godot4"):
        if shutil.which(name):
            return shutil.which(name)
    sys.exit("Godot을 못 찾음: --godot 경로 또는 환경 변수 GODOT")


def changed_files() -> list:
    """아직 커밋하지 않은 파일 + 아직 푸시하지 않은 커밋의 파일"""
    paths = set()
    for args in (["diff", "--name-only", "HEAD"], ["ls-files", "--others", "--exclude-standard"], ["diff", "--name-only", "@{upstream}...HEAD"]):
        done = subprocess.run(["git", "-c", "core.quotepath=false"] + args, cwd=ROOT, capture_output=True)
        if done.returncode == 0:
            paths.update(done.stdout.decode("utf8", "replace").splitlines())
    return sorted(paths)


def related(paths: list) -> list:
    with open(os.path.join(ROOT, "tests", "test_map.json"), encoding="utf8") as file:
        table = json.load(file)
    names, unknown = set(), []
    for path in paths:
        test = re.fullmatch(r"tests/((?:test|ui)_\w+)\.gd", path)
        if test and os.path.isfile(os.path.join(ROOT, path)):
            names.add(test[1])
        if not path.startswith(("scripts/", "autoload/", "data/")) or path.endswith((".uid", ".import")):
            continue
        if path.endswith(".gd"):
            names.add("test_typed_access")
        keys = [key for key in table if path.startswith(key)]
        if keys:
            names.update(table[max(keys, key=len)])
        elif path.startswith("scripts/") or path.startswith("data/"):
            unknown.append(path)
    linked = {name for tests in table.values() if isinstance(tests, list) for name in tests}
    lonely = [name for name in pick(["all"]) if name not in linked and name not in ("test_typed_access", "play_act1")]
    if lonely:  # 평소에 안 돌아 규칙이 바뀌어도 낡은 줄 모르게 됨
        print("어느 파일에도 안 이어진 테스트 (tests/test_map.json에 넣을 것): " + " · ".join(lonely[:8]))
    if unknown:
        print("관련 테스트를 모르는 파일 (tests/test_map.json에 줄을 넣을 것): " + " · ".join(unknown[:8]))
    return sorted(names)


def pick(words: list) -> list:
    names = sorted(os.path.basename(p)[:-3] for p in glob.glob(os.path.join(ROOT, "tests", "*.gd")))
    checks = [n for n in names if n.startswith(("test_", "ui_")) or n in EXTRA_ALL]
    if words == ["all"]:
        return checks
    if not words:
        return related(changed_files())
    if words == ["fast"]:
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


def kill_tree(pid: int) -> None:
    """프로그램과 그 아래까지 끔. 콘솔 exe만 끄면 안쪽 Godot이 살아남아 영영 기다림"""
    if os.name == "nt":
        subprocess.run(["taskkill", "/PID", str(pid), "/T", "/F"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    else:
        os.killpg(pid, 9)


def run(godot: str, name: str) -> dict:
    user = os.path.join(WORK, "user", name)
    os.makedirs(user, exist_ok=True)
    env = dict(os.environ, APPDATA=user, XDG_DATA_HOME=user)
    start = time.time()
    try:
        job = subprocess.Popen([godot, "--headless", "--path", ROOT, "--script", f"res://tests/{name}.gd"], env=env,
                               stdout=subprocess.PIPE, stderr=subprocess.STDOUT, start_new_session=os.name != "nt")
        out, _ = job.communicate(timeout=LIMIT.get(name, DEFAULT_LIMIT))
        text, code = out.decode("utf8", "replace"), job.returncode
    except subprocess.TimeoutExpired:
        kill_tree(job.pid)
        text, code = job.communicate()[0].decode("utf8", "replace"), LATE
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
    parser.add_argument("--list", action="store_true")
    args = parser.parse_args()
    names = pick(args.what)
    if not names and not args.what:
        print("바뀐 코드와 관련된 테스트가 없음 (로직 전체는 fast)")
        return 0
    if args.list:
        print("\n".join(names))
        return 0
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

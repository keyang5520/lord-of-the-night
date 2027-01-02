"""테스트 실행기: 바뀐 것과 관련된 테스트만, 아직 통과하지 않은 것만 돌리고 짧게 보여 준다.

  python tests/run_tests.py              바뀐 파일과 관련된 것만, 90초쯤까지 ← 평소에는 이것
  python tests/run_tests.py rest         시간에 걸려 미룬 것까지
  python tests/run_tests.py failed       지난번에 실패했거나 끊은 것만
  python tests/run_tests.py save dark    이름에 이 글자가 든 테스트만
  python tests/run_tests.py fast         빠른 묶음 (화면 없는 로직 테스트) ← 푸시 전
  python tests/run_tests.py all          전체 (오래 걸리는 로직 · 화면 클릭까지)
  python tests/run_tests.py check        돌리지 않고 tests/test_map.json에 빠진 것만 점검
  python tests/run_tests.py cuts         끊긴 것의 까닭 · 로그 · 볼 곳 (.godot/test_cuts/)
  옵션: --again (통과한 것도 다시) · --budget 90 (평소 실행의 시간, 0이면 끝없이) · --list (돌리지 않고 이름만)
        -j 6 (한꺼번에 몇 개) · --slow (느린 순서도) · --godot 경로 (또는 환경 변수 GODOT)

「바뀐 파일」 = 커밋 안 한 것 + 갈라진 곳(main에서는 마지막 푸시) 뒤의 커밋. 그 내용으로 이미 통과한 테스트는 빠진다.
건너뜀: 게임 파일 · 그 테스트의 파일 · 실행기 · Godot이 모두 지난 통과 때와 같으면 (다른 워크트리에서 통과한 것도).
끝 코드: 0 고른 것이 다 통과 · 1 실패 있음 · 2 돌리지 못함 · 3 실패는 없지만 아직 모르는 것(미룬 것 · 끊음)이 남음.
끊음: 평소의 3배를 넘거나(기록이 없으면 90초) 30초 동안 출력도 CPU도 없으면 그 테스트만 끊고 까닭을 한 줄로 알림.
저장: 테스트마다 user://test/<이름>/ 을 쓰고 (GameState.user_file), 여기서는 APPDATA까지 따로 두어 플레이 저장과 완전히 떨어진다.
출력 전문은 .godot/test_run/<실행 번호>/<이름>.log. 기억은 .godot/test_memory/ (지우면 처음부터). 자체 시험은 tests/runner_selftest.py.
"""
import argparse
import concurrent.futures
import glob
import heapq
import json
import os
import re
import shutil
import statistics
import subprocess
import sys
import threading
import time

from runner_memory import GONE, OUTSIDE, RUNNER, Files, Leash, Lock, Memory, Slots, digest, read_json, write_json

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RUNS = os.path.join(ROOT, ".godot", "test_run")
CUTS = os.path.join(ROOT, ".godot", "test_cuts")  # 끊은 것의 기록 (하나에 .json과 .log)
CUTS_MAX = 60
WORK = os.path.join(RUNS, str(os.getpid()))  # 동시에 두 번 돌려도 서로 안 지우게
# 검사가 아니라 숫자를 보여 주는 것 · 그림 찍기 (test_ · ui_로 시작하지 않는 파일)는 묶음에 안 들어감. 아래는 예외
EXTRA_ALL = ["walk_act1", "play_act1"]
# 1분 넘게 걸려 빠른 묶음에서 빠지는 로직 테스트
SLOW = {"test_dark_lord_ai", "test_day_scenes"}
# 소리 · 연출 시점을 재서 컴퓨터가 바쁘면 어긋나는 것: 맨 뒤에 혼자 돌림. 같이 돌다 흔들린 것은 저절로 여기에 더해짐
QUIET = {"ui_skill_fx", "ui_cutscene_sound_click"}
# 제한 시간의 위쪽 끝. 걸린 시간을 알면 그 몇 배로 줄임
LIMIT = {"play_act1": 1200, "ui_guide_click": 900, "test_nightmap_pins": 900}
DEFAULT_LIMIT = 120  # 초. 아무리 길어도 여기서 끊음 (통과로 세지 않음)
BUDGET = 90
STILL = float(os.environ.get("LOTN_TEST_STILL", 30))  # 이만큼 새 출력도 없고 CPU도 안 쓰면 멈춘 것
MACHINE = max(2, min(8, (os.cpu_count() or 4) // 2))  # 컴퓨터 전체에서 동시에 도는 Godot
RETRY_MAX = 5  # 이보다 많이 실패하면 흔들림이 아니라 진짜로 봄
# 통과로 끝나도 이게 찍히면 실패 (중간에 함수가 멈춘 채 나머지 검사를 건너뛴 것)
BROKEN = re.compile(r"SCRIPT ERROR|Parse Error|Failed to load script")
# 관련 테스트를 모르면 알려 줄 곳
CODE = ("scripts/", "autoload/", "data/", "scenes/", "project.godot")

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
    print("Godot을 못 찾음: --godot 경로 또는 환경 변수 GODOT")
    sys.exit(2)


def some(names, most: int = 12) -> str:
    names = list(names)
    return " · ".join(names[:most]) + (f" 외 {len(names) - most}개" if len(names) > most else "")


# ── 무엇이 바뀌었고 무엇을 돌릴까 ─────────────────────────────

def git(*args) -> str:
    done = subprocess.run(["git"] + list(args), cwd=ROOT, capture_output=True)
    return done.stdout.decode("utf8", "replace").strip("\n") if done.returncode == 0 else ""


def base_commit() -> tuple:
    """(커밋, 이름): 여기부터의 커밋을 「바뀐 것」으로 봄. main에서는 마지막 푸시, 다른 브랜치에서는 가장 가까이 갈라진 곳"""
    places = ["@{upstream}"]
    if git("rev-parse", "--abbrev-ref", "HEAD") != "main":
        places += ["main", "origin/main"]
    near = []
    for place in places:
        commit = git("merge-base", place, "HEAD")
        if commit:
            near.append((int(git("rev-list", "--count", commit + "..HEAD") or 0), commit, place))
    if not near:
        return "", ""
    _far, commit, place = min(near, key=lambda one: one[0])
    return commit, git("rev-parse", "--abbrev-ref", place) or place


def changed_files() -> tuple:
    """(커밋하지 않은 파일, 갈라진 뒤 커밋의 파일, 견준 곳)"""
    names = lambda *args: {path for path in git("-c", "core.quotepath=false", *args, "-z").split("\0") if path}
    loose = names("diff", "--name-only", "--no-renames", "HEAD") | names("ls-files", "--others", "--exclude-standard")
    commit, place = base_commit()
    return loose, names("diff", "--name-only", "--no-renames", commit, "HEAD") if commit else set(), place


class TestMap:
    """tests/test_map.json: 바뀐 파일 → 돌릴 테스트. 가장 길게 맞는 앞부분 하나만 씀"""

    def __init__(self, files: Files):
        with open(os.path.join(ROOT, "tests", "test_map.json"), encoding="utf8") as file:
            self.table = {key: tests for key, tests in json.load(file).items() if isinstance(tests, list)}
        self.keys = sorted(self.table, key=len, reverse=True)
        self.files = files
        self.scripts = [path[6:-3] for path in files.names if re.fullmatch(r"tests/\w+\.gd", path)]
        self.checks = [name for name in self.scripts if name.startswith(("test_", "ui_")) or name in EXTRA_ALL]
        self.helpers = {}  # tests/support · docs/data처럼 테스트가 직접 쓰는 게임 밖 파일 → 테스트
        for name in self.checks:
            for path in files.test_files(name):
                if path.startswith(OUTSIDE):  # 게임 파일은 표가 정함
                    self.helpers.setdefault(path, set()).add(name)

    def key(self, path: str) -> str:
        return next((key for key in self.keys if path.startswith(key)), "")

    def tests(self, path: str) -> set:
        """이 파일이 바뀌면 돌릴 테스트 (있는 것만)"""
        path = re.sub(r"\.import$", "", path)
        if path.endswith(".uid"):
            return set()
        names = set(self.helpers.get(path, ())) | set(self.table.get(self.key(path), ()))
        if path.startswith(("scripts/", "autoload/")) and path.endswith(".gd"):
            names.add("test_typed_access")
        return names & set(self.checks)

    def all_files(self) -> dict:
        """테스트 → 이 테스트와 이어진 파일 모두"""
        found = {name: set() for name in self.checks}
        for path in self.files.names:
            if path.endswith((".uid", ".import")):
                continue
            for name in self.tests(path):
                found[name].add(path)
        return found

    def unknown(self, paths) -> list:
        """표에 줄이 없거나 빈 줄뿐인 코드 · 데이터"""
        return [path for path in sorted(paths) if path.startswith(CODE) and not path.endswith((".uid", ".import"))
                and not (self.tests(path) - {"test_typed_access"})]

    def problems(self) -> list:
        gone = sorted({name for tests in self.table.values() for name in tests} - set(self.scripts))
        empty = [key for key in self.table if not self.files.under(key)]
        linked = {name for tests in self.table.values() for name in tests}
        lonely = [name for name in self.checks if name not in linked and name not in ("test_typed_access", "play_act1")]
        lines = []
        if gone:
            lines.append("표에 있지만 사라진 테스트: " + some(gone))
        if empty:
            lines.append("맞는 파일이 없는 줄: " + some(empty))
        if lonely:  # 평소에 안 돌아 규칙이 바뀌어도 낡은 줄 모르게 됨
            lines.append("어느 파일에도 안 이어진 테스트: " + some(lonely))
        return lines


def check(table: TestMap) -> int:
    lines = table.problems()
    missing = [path for path in table.unknown(table.files.names) if not table.key(path)]
    empty = [path for path in table.unknown(table.files.names) if table.key(path)]
    if missing:
        lines.append("표에 줄이 없는 파일: " + some(missing))
    print("\n".join(lines) or "표 점검: 고칠 것 없음")
    if empty:
        print(f"참고 · 이어진 테스트가 없는 파일 {len(empty)}개 (표에 빈 줄 []): {some(empty, 6)}")
    return 1 if lines else 0


# ── 시간 어림 ────────────────────────────────────────────

class Clock:
    def __init__(self, memory: Memory, names: list):
        self.memory = memory
        known = {name: memory.seconds(name) for name in names}
        self.usual = {kind: statistics.median([sec for name, sec in known.items() if sec and name.startswith(kind)] or [guess])
                      for kind, guess in (("ui_", 25), ("", 15))}

    def guess(self, name: str) -> float:
        sec = self.memory.seconds(name)
        if sec is not None:
            return sec
        return LIMIT[name] / 3 if name in LIMIT else self.usual["ui_" if name.startswith("ui_") else ""]

    def limit(self, name: str) -> float:
        """이만큼 지나면 끊음: 평소의 3배 (게임을 읽는 데만 15초쯤 들어 적어도 60초). 기록이 없으면 90초.
        늦어서 끊은 것은 정말 길어졌을 수 있어 끊을 때마다 다음에는 두 배까지 기다림"""
        most, sec = LIMIT.get(name, DEFAULT_LIMIT), self.memory.seconds(name)
        if sec is None and (name in LIMIT or name in SLOW or not name.startswith(("test_", "ui_"))):
            return most  # 리포트는 원래 김
        base = 90 if sec is None else max(60, sec * 3)
        return min(most, base * 2 ** int(self.memory.mine(name).get("late") or 0))

    def total(self, together: list, quiet: list, lanes: int) -> float:
        """여럿이 같이 돌고, 끝나면 혼자 돌 것을 차례로"""
        ends = [0.0] * max(1, lanes)
        for sec in sorted(together, reverse=True):
            heapq.heappush(ends, heapq.heappop(ends) + sec)
        return max(ends) + sum(quiet)


# ── 돌리기 ──────────────────────────────────────────────

def godot_count() -> str:
    """컴퓨터에서 도는 Godot 수 (세기만 함). 하나가 콘솔 껍데기와 본체 둘로 보임"""
    try:
        text = subprocess.run(["tasklist"] if os.name == "nt" else ["ps", "-A"], capture_output=True, timeout=10).stdout.lower()
    except (OSError, subprocess.TimeoutExpired):
        return "몇"
    return str(sum(1 for line in text.splitlines() if b"godot" in line and b"_cons" not in line))


class Runner:
    def __init__(self, godot: str, slots: Slots, clock: Clock):
        self.godot, self.slots, self.clock = godot, slots, clock
        self.running = {}  # 이름 → (시작 시각, 줄)
        self.stop = threading.Event()

    def launch(self, name: str, args: list, env: dict, log_path: str, limit: float):
        """(끝 코드, 걸린 시간). 출력은 바로 파일로 (도는 중에도 볼 수 있게)"""
        with open(log_path, "wb") as log:
            process = subprocess.Popen([self.godot, "--headless", "--path", ROOT] + args, env=env, stdin=subprocess.DEVNULL, stdout=log,
                                       stderr=subprocess.STDOUT, creationflags=Leash.PAUSED)
            leash = Leash(process)
            start = time.time()
            self.running[name] = (start, leash)
            last, size, used = start, 0, 0.0  # 마지막으로 무언가 한 때 · 그때의 출력 크기와 CPU
            try:
                while True:
                    try:
                        return process.wait(0.5), time.time() - start
                    except subprocess.TimeoutExpired:
                        pass
                    now, grown, cpu = time.time(), os.path.getsize(log_path), leash.cpu()
                    if grown != size or cpu is None or cpu > used + 0.3:  # CPU를 모르면 시간으로만 끊음
                        last, size, used = now, grown, cpu or 0.0
                    if now - last > STILL:
                        return "조용함", now - start
                    if now - start > limit:
                        return "늦음", now - start
            finally:
                self.running.pop(name, None)
                leash.close()  # 우리가 띄운 것과 그 자식만

    def why_cut(self, name: str, code: str, sec: float, lines: list) -> str:
        """끊은 까닭 한 줄"""
        said = [line for line in lines if line]
        tail = f"마지막 출력 「{said[-1][:80]}」" if said else "출력 없음"
        error = next((line for line in said if BROKEN.search(line)), "")
        if error:
            return f"스크립트 오류 뒤 안 끝남 · {error[:120]} · {tail}"
        if code == "조용함":
            return f"멈춤 · {tail} 뒤 {STILL:.0f}초 넘게 조용하고 CPU도 안 씀"
        usual = self.clock.memory.seconds(name)
        return (f"평소 {usual:.0f}초인데" if usual else "지난 기록이 없고") + f" {sec:.0f}초째: 지금 Godot {godot_count()}개가 같이 돎 · {tail}"

    def test(self, name: str, alone: bool, turn: int = 1) -> dict:
        held = self.slots.alone(60, self.stop.is_set) if alone else self.slots.one(self.stop.is_set)
        try:
            if self.stop.is_set():
                return {"name": name, "ok": False, "code": "멈춤", "bad": [], "cut": "", "sec": 0, "checks": 0, "log": "", "quiet": False}
            user = os.path.join(WORK, f"user{turn}", name)
            os.makedirs(user, exist_ok=True)
            log = os.path.join(WORK, name + (".log" if turn == 1 else f".{turn}.log"))
            limit = self.clock.limit(name)
            code, sec = self.launch(name, ["--script", f"res://tests/{name}.gd"], dict(os.environ, APPDATA=user, XDG_DATA_HOME=user), log, limit)
        finally:
            for lock in held:
                lock.drop()
        with open(log, encoding="utf8", errors="replace") as file:
            lines = [line.strip() for line in file]
        bad = [line for line in lines if line.startswith(("FAIL", "✘")) or BROKEN.search(line)]
        ok = code == 0 and not bad
        cut = self.why_cut(name, code, sec, lines) if isinstance(code, str) and not self.stop.is_set() else ""
        if not ok and not bad:  # 아무 말 없이 죽음: 마지막 줄이라도
            bad = [line for line in lines if line][-3:]
        return {"name": name, "code": code, "bad": bad, "ok": ok, "cut": cut, "sec": sec, "log": os.path.relpath(log, ROOT).replace("\\", "/"),
                "checks": sum(1 for line in lines if line.startswith(("ok ", "✔"))), "quiet": len(held) == self.slots.count,
                "script_error": any(BROKEN.search(line) for line in bad)}

    def halt(self) -> None:
        self.stop.set()
        for _start, leash in list(self.running.values()):
            leash.close()


def ready_import(files: Files, memory: Memory, runner: Runner) -> tuple:
    """가져오기가 덜 된 폴더면 먼저 한 번. (새로 읽은 파일, 남은 문제)"""
    kept_path = os.path.join(memory.folder, "_imports.json")
    needs = files.import_needs(read_json(kept_path, {}))
    if needs:
        lock = Lock(os.path.join(memory.folder, "_import.lock"))
        if not lock.take():
            print("다른 실행이 가져오기를 하는 중 · 기다림")
            while not lock.take():
                time.sleep(0.5)
        try:
            files = Files(ROOT)  # 기다리는 동안 끝났을 수 있음
            needs = files.import_needs(read_json(kept_path, {}))
            if needs:
                print(f"가져오기부터 (Godot --import, 길면 2분): {some(needs, 3)}")
                user = os.path.join(WORK, "user", "import")
                os.makedirs(user, exist_ok=True)
                held = runner.slots.one()
                try:
                    code, sec = runner.launch("import", ["--import"], dict(os.environ, APPDATA=user, XDG_DATA_HOME=user), os.path.join(WORK, "import.log"), 600)
                finally:
                    for slot in held:
                        slot.drop()
                print(f"가져오기 끝 {sec:.0f}초" + ("" if code == 0 else f" (끝 코드 {code})"))
                files = Files(ROOT)
                needs = files.import_needs({})
        finally:
            lock.drop()
    if not needs:
        now = files.import_prints()
        if now != read_json(kept_path, {}):
            write_json(kept_path, now)
    return files, needs


def run_all(names: list, runner: Runner, memory: Memory, lanes: int, learn) -> list:
    """같이 돌릴 것을 긴 것부터, 그다음 시점에 민감한 것을 하나씩. learn(결과)은 끝날 때마다 불림"""
    clock = runner.clock
    quiet = [name for name in names if name in QUIET or memory.shaky(name)] if len(names) > 1 else []
    together = sorted((name for name in names if name not in quiet), key=clock.guess, reverse=True)
    guess = {name: clock.guess(name) for name in names}
    results, again, waiting = [], [], set(names)

    def left() -> str:
        now = time.time()
        rest = {name: max(1, guess[name] - (now - runner.running[name][0]) if name in runner.running else guess[name]) for name in list(waiting)}
        return f"남은 예상 {clock.total([rest[n] for n in rest if n not in quiet], [rest[n] for n in rest if n in quiet], lanes):.0f}초"

    def report(result: dict) -> None:
        waiting.discard(result["name"])
        results.append(result)
        learn(result)
        word = "ok" if result["ok"] else "끊음" if result["cut"] else "실패"
        print(f"[{len(results)}/{len(names)}] {result['name']} {word} {result['sec']:.0f}초" + (f" · {left()}" if waiting else ""))
        if result["cut"]:
            print(f"        {result['cut']} · {result['log']}")

    def follow(jobs: set) -> None:
        """끝나는 대로 알리고, 30초 동안 끝난 것이 없으면 무엇이 도는지 알림"""
        while jobs:
            done, jobs = concurrent.futures.wait(jobs, timeout=30, return_when=concurrent.futures.FIRST_COMPLETED)
            for job in done:
                result = job.result()
                maybe = result["name"].startswith("ui_") and not result["cut"]
                if not result["ok"] and maybe and not result["script_error"] and len(names) > 1 and not result["quiet"]:
                    again.append(result)
                    print(f"        {result['name']} 실패 {result['sec']:.0f}초 · 끝에 혼자 한 번 더")
                else:
                    report(result)
            if not done:
                now = time.time()
                busy = [f"{name} {now - start:.0f}초째" for name, (start, _leash) in list(runner.running.items())]
                print("        도는 중: " + some(busy, 4) if busy else "        다른 실행이 컴퓨터를 쓰는 중 · 자리를 기다림")

    with concurrent.futures.ThreadPoolExecutor(lanes) as pool:
        try:
            follow({pool.submit(runner.test, name, False) for name in together})
            for name in quiet:
                follow({pool.submit(runner.test, name, True)})
            for first in again:
                name = first["name"]
                if len(again) > RETRY_MAX:
                    report(first)
                    continue
                second = pool.submit(runner.test, name, True, 2)
                while not concurrent.futures.wait([second], timeout=30).done:
                    print(f"        도는 중: {name} (혼자 다시)")
                result = second.result()
                if result["ok"]:
                    result["shaky"] = first
                report(result)
        except KeyboardInterrupt:
            runner.halt()
            pool.shutdown(wait=True, cancel_futures=True)
            print("멈춤. 끝난 것은 기억해 둠")
            sys.exit(130)
    return results


# ── 끊은 기록 ─────────────────────────────────────────────

def keep_cut(result: dict, usual) -> None:
    """끊은 것을 로그째 따로 남김 (test_run은 하루 뒤 비워지니)"""
    os.makedirs(CUTS, exist_ok=True)
    spot = os.path.join(CUTS, f"{time.strftime('%Y%m%d_%H%M%S')}_{result['name']}")
    shutil.copyfile(os.path.join(ROOT, result["log"]), spot + ".log")
    write_json(spot + ".json", {"name": result["name"], "when": time.strftime("%Y-%m-%d %H:%M"), "sec": round(result["sec"]), "usual": usual,
                                "kind": result["code"], "why": result["cut"], "commit": git("rev-parse", "--short", "HEAD").strip(), "end": ""})
    for old in sorted(glob.glob(os.path.join(CUTS, "*.json")))[:-CUTS_MAX]:
        for path in (old, old[:-5] + ".log"):
            if os.path.exists(path):
                os.remove(path)


def close_cuts(result: dict) -> None:
    """끊겼던 것이 끝까지 돌면 그 결과를 적음"""
    for path in glob.glob(os.path.join(CUTS, f"*_{result['name']}.json")):
        kept = read_json(path, {})
        if kept.get("name") == result["name"] and not kept["end"]:
            write_json(path, dict(kept, end=f"{time.strftime('%m-%d %H:%M')} {'통과' if result['ok'] else '실패'} {result['sec']:.0f}초"))


def show_cuts() -> int:
    """아직 끝까지 못 돈 것을 까닭과 함께. 여러 번 끊긴 것은 컴퓨터가 아니라 그 테스트나 코드 탓일 때가 많음"""
    kept = {}
    for path in sorted(glob.glob(os.path.join(CUTS, "*.json"))):
        one = read_json(path, {})
        if one:
            kept.setdefault(one["name"], []).append(dict(one, log=os.path.relpath(path[:-5] + ".log", ROOT).replace("\\", "/")))
    still = {name: ones for name, ones in kept.items() if not ones[-1]["end"]}
    for name, ones in still.items():
        last = ones[-1]
        print(f"{name} · 끊김 {len(ones)}번 · 마지막 {last['when']} ({last['commit']}) {last['sec']}초\n    {last['why']}\n    {last['log']}")
        if last["kind"] == "조용함" or "스크립트 오류" in last["why"]:
            print("    볼 곳: 마지막 출력 바로 다음 코드 (오지 않는 신호를 기다림 · quit을 안 부름 · 오류로 멈춤)")
        elif len(ones) > 1:
            print("    볼 곳: 여러 번 늦음. 테스트나 게임 코드가 정말 느려졌는지 혼자 돌려서 봄")
        else:
            print("    볼 곳: 한 번 늦음. 컴퓨터가 바빴는지 먼저 봄. failed로 혼자 다시")
    print(f"원인을 볼 것 {len(still)}개 · 나중에 끝까지 돈 것 {len(kept) - len(still)}개")
    return 3 if still else 0


# ── 명령 ───────────────────────────────────────────────

def choose(words: list, changed: tuple, table: TestMap, memory: Memory, clock: Clock, engine: str, budget: float, lanes: int, again: bool) -> tuple:
    """(돌릴 이름, 미룬 이름, 알릴 줄들)"""
    if words == ["failed"]:
        names = [name for name in memory.failed() if name in table.scripts]
        return names, [], [] if names else ["지난번에 실패한 채로 남은 것이 없음"]
    if words and words != ["rest"]:
        if words == ["all"]:
            names = table.checks
        elif words == ["fast"]:
            names = [name for name in table.checks if name.startswith("test_") and name not in SLOW]
        else:
            names = [name for name in table.scripts if any(word in name for word in words)]
        return names, [], [] if names else ["맞는 테스트가 없음"]

    loose, committed, place = changed
    notes, why = [], {}
    for path in sorted(loose | committed):
        for name in table.tests(path):
            why.setdefault(name, []).append(path)
    unknown = table.unknown(path for path in loose | committed if path in table.files.stat)
    if unknown:
        notes.append("⚠ 관련 테스트를 모르는 파일 (tests/test_map.json에 줄을 넣을 것): " + some(unknown, 6))
    if table.problems():
        notes.append("⚠ test_map.json에 고칠 것이 있음: python tests/run_tests.py check")
    content = lambda name: {path: table.files.md5(path) if path in table.files.stat else GONE for path in why[name] if not path.endswith(".import")}
    names = [name for name in why if again or not memory.covered(name, engine, content(name))]
    notes.append(f"바뀐 파일 {len(loose | committed)}개 (커밋 안 함 {len(loose)}" + (f" · {place} 뒤 커밋 {len(committed)}" if place else "")
                 + f") → 관련 테스트 {len(why)}개" + (f", 그중 {len(why) - len(names)}개는 이 내용으로 이미 통과" if len(why) > len(names) else ""))
    failed = set(memory.failed())

    def order(name: str) -> tuple:
        exact = any(table.key(path) == path or path == f"tests/{name}.gd" for path in why[name])
        return (name not in failed, not any(path in loose for path in why[name]), not exact, clock.guess(name))

    names.sort(key=order)
    if words == ["rest"] or budget <= 0:
        return names, [], notes
    now, later = [], []
    for name in names:
        trial = now + [name]
        solo = [clock.guess(n) for n in trial if n in QUIET or memory.shaky(n)]
        mixed = [clock.guess(n) for n in trial if not (n in QUIET or memory.shaky(n))]
        (now if not now or clock.total(mixed, solo, lanes) <= budget else later).append(name)
    return now, later, notes


def main() -> int:
    sys.stdout.reconfigure(encoding="utf8", errors="replace", line_buffering=True)
    sys.stderr.reconfigure(encoding="utf8", errors="replace")
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("what", nargs="*")
    parser.add_argument("-j", type=int, default=MACHINE)
    parser.add_argument("--godot", default="")
    parser.add_argument("--slow", action="store_true")
    parser.add_argument("--list", action="store_true")
    parser.add_argument("--again", action="store_true")
    parser.add_argument("--budget", type=float, default=BUDGET)
    args = parser.parse_args()
    lanes = max(1, min(args.j, MACHINE))
    files, memory = Files(ROOT), Memory(ROOT)
    table = TestMap(files)
    if args.what == ["cuts"]:
        return show_cuts()
    if args.what == ["check"]:
        files.save()
        return check(table)

    godot = find_godot(args.godot)
    clock = Clock(memory, table.checks)
    runner = Runner(godot, Slots(MACHINE), clock)
    left = []
    if not args.list:
        for old in glob.glob(os.path.join(RUNS, "*")):  # 하루 지난 기록은 비움
            if time.time() - os.path.getmtime(old) > 86400:
                shutil.rmtree(old, ignore_errors=True)
        shutil.rmtree(WORK, ignore_errors=True)  # 번호가 같은 옛 실행의 저장이 섞이지 않게
    info = os.stat(godot)
    engine = digest([os.path.basename(godot), str(info.st_size), str(info.st_mtime_ns), files.md5("project.godot")] + [files.md5(path) for path in RUNNER])
    changed = changed_files()
    names, later, notes = choose(args.what, changed, table, memory, clock, engine, args.budget, lanes, args.again)
    if notes and not args.list:
        print("\n".join(notes))
    if names and not args.list:
        os.makedirs(WORK, exist_ok=True)
        files, left = ready_import(files, memory, runner)
        if any(need.startswith("클래스") or need.startswith("가져온 적") for need in left):
            print(f"가져오기가 안 됨 (테스트 실패가 아님): {some(left, 5)}\n기록: {os.path.relpath(WORK, ROOT)}/import.log")
            return 2
        if left:
            print(f"⚠ 가져오지 못한 파일 {len(left)}개, 이번 통과는 기억하지 않음: {some(left, 4)}")
        table = TestMap(files)
    # 숫자를 보려고 돌리는 것(*_report 등)은 늘 돌림
    prints = {name: files.test_print(name, engine) for name in names + later if name in table.checks}
    skipped = [] if args.again else [name for name in names if name in prints and memory.passed(name, prints[name])]
    names = [name for name in names if name not in skipped]
    later = [name for name in later if args.again or not memory.passed(name, prints[name])]
    linked = {name: {path: files.md5(path) for path in paths} for name, paths in table.all_files().items() if name in names}
    if names:
        for path in (changed[0] | changed[1]) - files.stat.keys():  # 지운 파일도 「이 상태로 통과」에 적음
            for name in table.tests(path) & linked.keys():
                linked[name][path] = GONE
    files.save()
    if args.list:
        print("\n".join(names))
        if later:
            print("· 미룬 것: " + some(later, 99))
        if skipped:
            print(f"· 같은 코드로 이미 통과해 건너뛸 것 {len(skipped)}개 (--again이면 돌림)")
        return 0
    if not names:
        print(f"돌릴 것 없음 · 같은 코드로 이미 통과 {len(skipped)}개 (다시 돌리려면 --again)" if skipped else "돌릴 것 없음")
        return 2 if args.what and not skipped and args.what not in (["rest"], ["failed"]) else 0

    solo = [clock.guess(n) for n in names if n in QUIET or memory.shaky(n)]
    mixed = [clock.guess(n) for n in names if not (n in QUIET or memory.shaky(n))]
    print(f"{len(names)}개 돌림 · 예상 {clock.total(mixed, solo, lanes):.0f}초" + (f" · 건너뜀 {len(skipped)} (같은 코드로 이미 통과)" if skipped else "")
          + (f" · 미룸 {len(later)}" if later else ""))
    edited = []

    def learn(result: dict) -> None:
        """하나 끝날 때마다 바로 적음 (중간에 꺼져도 남게)"""
        name = result["name"]
        before = memory.mine(name)
        if result["ok"] and result["checks"] * 2 < before.get("checks", 0):
            result["fewer"] = f"{name} 검사 {before['checks']} → {result['checks']}개"
        if result["cut"]:
            keep_cut(result, memory.seconds(name))
            memory.write(name, late=int(before.get("late") or 0) + 1 if result["code"] == "늦음" else 0)
        elif result["code"] != "멈춤":
            close_cuts(result)
            sec = result["sec"]
            memory.write(name, sec=round((before["sec"] + sec) / 2 if "sec" in before else sec, 1), late=0)
        if name not in prints or result["code"] == "멈춤":
            return
        if not result["ok"]:
            memory.write(name, failed=prints[name])
        elif "shaky" in result:  # 한 번은 실패했으니 통과로 기억하지 않음. 다음부터 혼자 돎
            memory.write(name, shaky=True, failed="")
        elif files.touches(name, files.moved()):
            edited.append(name)
            memory.write(name, failed="")
        elif left:
            memory.write(name, failed="")
        else:
            memory.add_pass(name, prints[name], engine, linked[name])
            memory.write(name, checks=result["checks"])

    start = time.time()
    results = run_all(names, runner, memory, lanes, learn)
    return summary(results, skipped, later, edited, clock, lanes, time.time() - start, args.slow, table)


def summary(results: list, skipped: list, later: list, edited: list, clock: Clock, lanes: int, took: float, slow: bool, table: TestMap) -> int:
    if slow:
        for r in sorted(results, key=lambda r: -r["sec"])[:15]:
            print(f"{r['sec']:6.1f}초 {r['name']}")
    failed = sorted((r for r in results if not r["ok"] and not r["cut"]), key=lambda r: r["name"])
    shaky = [r for r in results if "shaky" in r]
    cut = sorted((r for r in results if r["cut"]), key=lambda r: r["name"])
    for r in failed:
        print(f"실패 {r['name']} (끝 코드 {r['code']}, {r['sec']:.0f}초) {r['log']}")
        for line in r["bad"][:5]:
            print("   ", line[:200])
        if len(r["bad"]) > 5:
            print(f"    … {len(r['bad']) - 5}줄 더")
    for r in shaky:
        print(f"흔들림 {r['name']}: 같이 돌 때 실패, 혼자서는 통과. 다음부터 혼자 돎 · {r['shaky']['log']}")
        for line in r["shaky"]["bad"][:2]:
            print("   ", line[:200])
    fewer = [r["fewer"] for r in results if "fewer" in r]
    if fewer:
        print("⚠ 통과했지만 검사가 크게 줄었음 (중간에 끝났을 수 있음): " + some(fewer, 5))
    if edited:
        print(f"⚠ 도는 동안 파일이 바뀜. 통과를 기억하지 않음: {some(edited, 6)}")
    for r in results:
        if r["name"] not in table.checks:
            print(f"출력 {r['log']}")
    if cut:
        print("끊은 것은 로그째 따로 남김. 원인 보기: python tests/run_tests.py cuts")
    if later:
        secs = clock.total([clock.guess(name) for name in later], [], lanes)
        print(f"미룬 것 {len(later)}개 (아직 모름, {secs:.0f}초쯤): {some(later)}\n  이어서: python tests/run_tests.py rest")
    good = len(results) - len(failed) - len(shaky) - len(cut)
    print(f"{good}/{len(results)} 통과 · 검사 {sum(r['checks'] for r in results)}개 · {took:.0f}초"
          + (f" · 건너뜀 {len(skipped)}" if skipped else "") + (f" · 흔들림 {len(shaky)}" if shaky else "")
          + (f" · 끊음 {len(cut)} (아직 모름): {' '.join(r['name'] for r in cut)}" if cut else "")
          + (f" · 미룬 것 {len(later)}개 남음" if later else "")
          + (f" · 실패: {' '.join(r['name'] for r in failed)} (고친 뒤 failed)" if failed else ""))
    return 1 if failed else 3 if later or cut else 0


if __name__ == "__main__":
    sys.exit(main())

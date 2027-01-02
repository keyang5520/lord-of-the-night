"""테스트 실행기의 자체 시험: 임시 저장소와 가짜 Godot으로 진짜 실행기를 돌려 봄 (Godot 없이).  python tests/runner_selftest.py"""
import json
import os
import shutil
import subprocess
import sys
import tempfile
import time

HERE = os.path.dirname(os.path.abspath(__file__))
FAKE = '''import os, re, sys, time
a = sys.argv
root = a[a.index("--path") + 1]
if "--import" in a:
    os.makedirs(root + "/.godot", exist_ok=True)
    open(root + "/.godot/global_script_class_cache.cfg", "w").close()
    open(root + "/.godot/uid_cache.bin", "w").close()
    sys.exit()
text = open(root + "/" + a[a.index("--script") + 1][6:], encoding="utf8").read()
sys.stdout.reconfigure(encoding="utf8")
print("  ok 시작", flush=True)
mine = open(root + "/../busy_" + str(os.getpid()), "w")  # 몇이 같이 도는지 세려고
time.sleep(float((re.findall(r"# sleep ([\\d.]+)", text) or [0])[0]))
crowd = len([f for f in os.listdir(root + "/..") if f.startswith("busy_")])
open(root + "/../crowd", "a").write(str(crowd) + "\\n")
mine.close()
os.remove(mine.name)
if "# hate_crowd" in text and crowd > 1:
    print("  FAIL 시점이 어긋남")
    sys.exit(1)
print("  ok 검사")
if "# fail" in text:
    print("  FAIL 일부러")
    sys.exit(1)
'''
bad = 0


def check(ok: bool, what: str, out: str = "") -> None:
    global bad
    print(("ok   " if ok else "FAIL ") + what)
    if not ok:
        bad += 1
        print(out)


def main() -> int:
    sys.stdout.reconfigure(encoding="utf8", errors="replace")
    top = tempfile.mkdtemp(prefix="실행기 시험 ")
    root = os.path.join(top, "repo")
    os.makedirs(root)

    def write(path: str, text: str) -> None:
        full = os.path.join(root, path)
        os.makedirs(os.path.dirname(full), exist_ok=True)
        with open(full, "w", encoding="utf8") as file:
            file.write(text)

    fake = os.path.join(top, "fake.py")
    with open(fake, "w", encoding="utf8") as file:
        file.write(FAKE)
    godot = os.path.join(top, "godot.cmd" if os.name == "nt" else "godot.sh")
    with open(godot, "w", encoding="utf8") as file:
        file.write(f'@chcp 65001 >nul\n@"{sys.executable}" "%~dp0fake.py" %*\n' if os.name == "nt" else f'#!/bin/sh\nexec "{sys.executable}" "{fake}" "$@"\n')
    os.chmod(godot, 0o755)
    env = dict(os.environ, LOTN_TEST_SLOTS=os.path.join(top, "slots"), LOTN_TEST_STILL="5")

    def run(*args) -> tuple:
        done = subprocess.run([sys.executable, os.path.join(root, "tests", "run_tests.py"), "--godot", godot, *args], cwd=root, env=env, capture_output=True)
        return done.returncode, (done.stdout + done.stderr).decode("utf8", "replace")

    def git(*args) -> None:
        subprocess.run(["git", "-c", "user.name=t", "-c", "user.email=t@t", *args], cwd=root, capture_output=True, check=True)

    try:
        for name in ("run_tests.py", "runner_memory.py"):
            os.makedirs(os.path.join(root, "tests"), exist_ok=True)
            shutil.copy(os.path.join(HERE, name), os.path.join(root, "tests", name))
        write(".gitignore", ".godot/\n__pycache__/\n")
        write("project.godot", "")
        write("scripts/a.gd", "var a")
        write("scripts/b.gd", "var b")
        write("tests/test_map.json", json.dumps({"scripts/a.gd": ["test_a", "test_slow"], "data/": [], "scripts/b.gd": ["test_b"]}))
        for name in ("a", "b", "slow"):
            write(f"tests/test_{name}.gd", "# sleep 2")
        git("init", "-b", "main")
        git("add", ".")
        git("commit", "-m", "처음")

        code, out = run()
        check(code == 0 and "돌릴 것 없음" in out, "바뀐 것이 없으면 안 돎", out)
        code, out = run("test_a")
        check(code == 0 and "가져오기 끝" in out and "1/1 통과" in out, "가져오기가 안 된 폴더는 먼저 가져옴", out)
        code, out = run("test_a")
        check(code == 0 and "이미 통과 1개" in out, "같은 코드면 건너뜀", out)
        code, out = run("test_a", "--again")
        check("1/1 통과" in out, "--again은 다시 돎", out)
        write("data/x.tres", "1")
        code, out = run("test_a")
        check("1/1 통과" in out, "데이터가 늘면 다시 돎", out)
        write("scripts/a.gd", "var a2")
        code, out = run("--budget", "1", "-j", "1")
        check(code == 3 and "미룬 것 1개" in out and "1/1 통과" in out, "시간을 넘으면 미루고 끝 코드 3", out)
        code, out = run("rest")
        check(code == 0 and "1/1 통과" in out, "rest는 미룬 것만 돎", out)
        write("scripts/b.gd", "# b2")
        write("tests/test_b.gd", "# fail")
        code, out = run()
        check(code == 1 and "FAIL 일부러" in out and "실패: test_b" in out and "[1/1]" in out, "실패를 알리고, 관련 없는 것은 안 돎", out)
        code, out = run("failed")
        check(code == 1 and "0/1 통과" in out, "실패는 기억되지 않고 failed로 다시 돎", out)
        write("tests/test_b.gd", "# 고침")
        code, out = run("failed")
        check(code == 0 and "1/1 통과" in out, "고치면 통과", out)
        git("add", ".")
        git("commit", "-m", "고침")
        git("checkout", "-b", "곁가지")
        write("scripts/b.gd", "# b3")
        git("commit", "-am", "곁가지 일")
        code, out = run()
        check(code == 0 and "main 뒤 커밋 1" in out and "1/1 통과" in out, "upstream이 없는 브랜치도 커밋한 변경을 봄", out)
        code, out = run()
        check(code == 0 and "돌릴 것 없음" in out, "통과한 커밋은 다시 안 돎", out)
        os.remove(os.path.join(root, "scripts", "b.gd"))
        code, out = run()
        check("1/1 통과" in out, "파일을 지워도 관련 테스트가 돎", out)
        code, out = run()
        check("돌릴 것 없음" in out, "지운 상태로 통과한 것도 기억", out)

        write("tests/test_b.gd", "# sleep 60")
        code, out = run("test_b", "test_a")
        check(code == 3 and "끊음 1" in out and "멈춤 · 마지막 출력 「ok 시작」" in out and "1/2 통과" in out, "멈춘 것만 까닭을 알리고 끊음, 나머지는 계속", out)
        code, out = run("test_b", "--list")
        check("test_b" in out.split(), "끊은 것은 통과로 기억하지 않음", out)
        code, out = run("cuts")
        check(code == 3 and "test_b · 끊김 1번" in out and "멈춤 · 마지막 출력" in out and "볼 것 1개" in out, "끊은 것은 까닭과 로그를 따로 남김", out)
        write("tests/test_b.gd", "# ok")
        code, out = run("test_b")
        check(code == 0, "고친 것은 통과", out)
        code, out = run("cuts")
        check(code == 0 and "볼 것 0개" in out, "끝까지 돌면 끊은 기록이 닫힘", out)
        for left in os.listdir(top):  # 끊긴 것이 못 지운 표시
            if left.startswith("busy_"):
                os.remove(os.path.join(top, left))

        write("tests/ui_moody.gd", "# sleep 0.5\n# hate_crowd")
        code, out = run("ui_moody", "test_a", "--again")
        check("흔들림 1" in out and "1/2 통과" in out, "같이 돌 때만 실패하면 흔들림으로 보여 줌", out)
        code, out = run("ui_moody", "test_a", "--again")
        check(code == 0 and "2/2 통과" in out, "다음부터는 혼자 돎", out)

        for i in range(20):
            write(f"tests/test_many_{i}.gd", "# sleep 1")
        open(os.path.join(top, "crowd"), "w").close()
        command = [sys.executable, os.path.join(root, "tests", "run_tests.py"), "--godot", godot]
        both = [subprocess.Popen(command + [f"many_{k}"], cwd=root, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT) for k in (1, "")]
        outs = [one.communicate()[0].decode("utf8", "replace") for one in both]
        with open(os.path.join(top, "crowd")) as file:
            most = max(int(line) for line in file if line.strip())
        cap = max(2, min(8, (os.cpu_count() or 4) // 2))
        check(all(one.returncode == 0 for one in both) and most <= cap, f"두 실행이 겹쳐도 동시에 {cap}개까지 (가장 많을 때 {most})", "\n".join(outs))

        write("tests/test_a.gd", "# sleep 4\n# 도는 동안 게임 파일이 바뀜")
        one = subprocess.Popen(command + ["test_a"], cwd=root, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        for line in one.stdout:
            if "돌림" in line.decode("utf8", "replace"):
                break
        time.sleep(1)
        write("scripts/a.gd", "var a3")
        out = one.communicate()[0].decode("utf8", "replace")
        check("도는 동안 파일이 바뀜" in out, "도는 동안 고치면 통과를 기억하지 않음", out)
        code, out = run("fast", "--list")
        check(code == 0 and "test_slow" in out, "--list는 이름만", out)
        code, out = run("test_none")
        check(code == 2, "없는 이름은 끝 코드 2", out)
    finally:
        shutil.rmtree(top, ignore_errors=True)
    print("모두 통과" if not bad else f"실패 {bad}")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())

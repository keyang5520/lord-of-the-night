"""테스트 실행기의 기억과 자물쇠 (run_tests.py가 씀). 표준 라이브러리만.

Files   작업 폴더의 파일과 내용 지문. 한 번 읽은 파일은 시각 · 크기가 그대로면 다시 안 읽음
Memory  테스트마다 지난 통과 · 실패 · 걸린 시간. .godot/test_memory/<이름>.json (커밋 안 됨)
Slots   컴퓨터 전체에서 동시에 도는 Godot 수. 잠금은 운영체제가 쥐고 있어 실행이 죽으면 저절로 풀림
Leash   실행기가 죽거나 시간이 넘으면 Godot도 같이 끝냄

통과를 건너뛰는 지문은 일부러 넓게 잡는다: 게임 파일 전부 + 그 테스트가 쓰는 tests/ 파일.
GameState가 게임 코드를 거의 다 물고 있어 (338개 중 325개) 테스트마다 좁혀 봐야 얻는 것이 없고 놓칠 위험만 생긴다.
"""
import bisect
import hashlib
import json
import os
import random
import re
import subprocess
import time

# 게임이 읽지 않는 폴더. 여기 없는 새 폴더는 저절로 지문에 들어감. 테스트나 게임이 경로를 적어 두면 그 파일도 들어감
OUTSIDE = ("docs/", "art/", "tools/", "tests/", "Claude outputs/")
RUNNER = ("tests/run_tests.py", "tests/runner_memory.py")
TEXT = (".gd", ".tscn", ".tres", ".json", ".csv", ".gdshader")
IMPORTED = (".png", ".jpg", ".jpeg", ".webp", ".svg", ".wav", ".ogg", ".mp3", ".ttf", ".otf", ".glb")
GONE = "없음"


def read_json(path: str, default):
    try:
        with open(path, encoding="utf8") as file:
            return json.load(file)
    except (OSError, ValueError):
        return default


def write_json(path: str, data) -> None:
    """다른 실행이 반쯤 쓴 것을 읽지 않게 옆에 쓰고 바꿔 끼움"""
    os.makedirs(os.path.dirname(path), exist_ok=True)
    temp = f"{path}.{os.getpid()}.{random.randrange(10**6)}"
    with open(temp, "w", encoding="utf8") as file:
        json.dump(data, file, ensure_ascii=False)
    for _ in range(20):
        try:
            os.replace(temp, path)
            return
        except PermissionError:  # 다른 실행이 읽는 중
            time.sleep(0.05)
    os.remove(temp)  # 못 적으면 다음에 한 번 더 돌 뿐


def digest(parts) -> str:
    return hashlib.md5("\n".join(parts).encode("utf8")).hexdigest()


class Files:
    def __init__(self, root: str):
        self.root = root
        self.cache_path = os.path.join(root, ".godot", "test_memory", "_files.json")
        self.cache = read_json(self.cache_path, {})
        self.fresh = {}
        self.scan()

    def scan(self) -> None:
        """지금 있는 파일과 (고친 시각, 크기)"""
        self.stat = {}
        self.ignored = []  # .gdignore가 있어 Godot이 안 보는 폴더
        self._walk(self.root, "")
        self.names = sorted(self.stat)
        self._game_print = ""
        self._classes = None

    def _walk(self, folder: str, rel: str) -> None:
        for entry in os.scandir(folder):
            path = rel + entry.name
            if entry.is_dir():
                if not entry.name.startswith(".") and entry.name != "__pycache__":
                    self._walk(entry.path, path + "/")
            elif entry.name == ".gdignore":
                self.ignored.append(rel)
            elif not entry.name.startswith("."):
                info = entry.stat()
                self.stat[path] = [info.st_mtime_ns, info.st_size]

    def under(self, prefix: str) -> list:
        found, i = [], bisect.bisect_left(self.names, prefix)
        while i < len(self.names) and self.names[i].startswith(prefix):
            found.append(self.names[i])
            i += 1
        return found

    def look(self, path: str) -> dict:
        """파일 하나에서 알아낸 것: md5 · class_name · 적힌 res:// 경로 · 가져온 결과 파일"""
        if path in self.fresh:
            return self.fresh[path]
        full = os.path.join(self.root, path)
        try:
            info = os.stat(full)
            stamp = [info.st_mtime_ns, info.st_size]
            kept = self.cache.get(path)
            if kept and kept["stamp"] == stamp:
                self.fresh[path] = kept
                return kept
            with open(full, "rb") as file:
                raw = file.read()
        except OSError:
            return {"md5": GONE}
        seen = {"stamp": stamp, "md5": hashlib.md5(raw).hexdigest()}
        if path.endswith(TEXT):
            text = raw.decode("utf8", "replace")
            if path.endswith(".gd"):
                name = re.search(r"^(?:@\w+\s+)*class_name\s+(\w+)", text, re.M)
                if name:
                    seen["class"] = name[1]
                text = re.sub(r'(begins_with|trim_prefix)\("res://"\)', "", text)  # 경로인지 묻기만 하는 것
            refs = sorted({re.split(r"[%{]", ref)[0] for ref in re.findall(r"res://([^\"'\n\\)]*)", text)})
            if path.startswith("tests/") and path.endswith(".gd"):
                seen["refs"], seen["words"] = refs, sorted(set(re.findall(r"\b[A-Z]\w*", text)))
            else:  # 게임 파일은 어차피 다 지문에 들어가니 바깥을 가리키는 것만
                seen["refs"] = [ref for ref in refs if ref.startswith(OUTSIDE)]
        elif path.endswith(".import"):
            dest = re.search(r'^path(?:\.\w+)?="res://\.godot/imported/([^"]+-[0-9a-f]{32})', raw.decode("utf8", "replace"), re.M)
            seen["dest"] = dest[1] if dest else ""
        elif path.endswith(".md5"):
            source = re.search(rb'source_md5="(\w+)"', raw)
            seen["source"] = source[1].decode() if source else ""
        self.fresh[path] = seen
        # 방금 고친 파일은 같은 시각에 또 고칠 수 있어 적어 두지 않음
        if time.time() - stamp[0] / 1e9 > 2:
            self.cache[path] = seen
            self.dirty = True
        return seen

    dirty = False

    def md5(self, path: str) -> str:
        return self.look(path)["md5"]

    def save(self) -> None:
        if self.dirty:
            write_json(self.cache_path, {path: seen for path, seen in self.cache.items() if path in self.stat or path.startswith(".godot/")})
            self.dirty = False

    def game(self) -> list:
        return [path for path in self.names if self.is_game(path)]

    def game_print(self) -> str:
        if not self._game_print:
            paths = set(self.game())
            for path in list(paths):  # 게임이 바깥 폴더를 읽으면 그것도
                for ref in self.look(path).get("refs", ()):
                    paths.update(self.under(ref))
            self._game_print = digest(f"{path} {self.md5(path)}" for path in sorted(paths))
        return self._game_print

    def test_files(self, name: str) -> set:
        """테스트 파일에서 이어지는 게임 밖 파일 (tests/support · tests/fixtures · docs/data …). 이름만 적힌 class_name도 따라감"""
        if self._classes is None:
            self._classes = {self.look(path)["class"]: path for path in self.names
                             if path.endswith(".gd") and path.startswith(OUTSIDE) and "class" in self.look(path)}
        found, wait = set(), [f"tests/{name}.gd"]
        while wait:
            path = wait.pop()
            if path in found:
                continue
            found.add(path)
            seen = self.look(path)
            for ref in seen.get("refs", ()):
                if ref in self.stat:
                    wait.append(ref)
                elif ref:
                    wait.extend(self.under(ref))
                    found.add(ref + " 아래 " + digest(self.under(ref)))
                else:  # "res://" + 모르는 것
                    wait.extend(self.names)
            wait.extend(self._classes[word] for word in seen.get("words", ()) if word in self._classes)
        return found

    def test_print(self, name: str, engine: str) -> str:
        return digest([engine, self.game_print()] + [f"{path} {self.md5(path)}" for path in sorted(self.test_files(name))])

    def moved(self) -> set:
        """읽어 둔 뒤로 바뀐 파일. 도는 동안 고치면 무엇으로 통과했는지 알 수 없음"""
        now = Files.__new__(Files)
        now.root = self.root
        now.scan()
        return {path for path in now.stat.keys() | self.stat.keys() if now.stat.get(path) != self.stat.get(path)}

    def touches(self, name: str, moved: set) -> bool:
        mine = self.test_files(name) if moved else set()
        return any(path in mine or self.is_game(path) for path in moved)

    @staticmethod
    def is_game(path: str) -> bool:
        return not path.startswith(OUTSIDE) and not ("/" not in path and path.endswith(".md"))

    def import_needs(self, kept_imports: dict) -> list:
        """Godot이 가져온 것(.godot)이 지금 파일보다 낡은 까닭들. 비었으면 괜찮음"""
        cache = os.path.join(self.root, ".godot", "global_script_class_cache.cfg")
        if not os.path.isfile(cache) or not os.path.isfile(os.path.join(self.root, ".godot", "uid_cache.bin")):
            return ["가져온 적 없는 폴더"]
        needs = []
        seen_by_godot = lambda path: not path.startswith(tuple(self.ignored))  # 빈 tuple이면 늘 참
        with open(cache, encoding="utf8") as file:
            known = set(re.findall(r'"class": &"(\w+)".*?"path": "res://([^"]+)"', file.read(), re.S))
        here = {(self.look(path)["class"], path) for path in self.names if path.endswith(".gd") and seen_by_godot(path) and "class" in self.look(path)}
        needs += [f"클래스 {name}" for name, _path in sorted(here ^ known)]
        folder = os.path.join(self.root, ".godot", "imported")
        made = set(os.listdir(folder)) if os.path.isdir(folder) else set()
        have = {name[:re.search(r"-[0-9a-f]{32}", name).end()] for name in made if not name.endswith(".md5") and re.search(r"-[0-9a-f]{32}", name)}
        for path in self.game():
            if not path.endswith(IMPORTED) or not seen_by_godot(path):
                continue
            if path + ".import" not in self.stat:
                needs.append(path)
                continue
            dest = self.look(path + ".import").get("dest", "")
            if not dest:  # 가져오지 않기로 한 것
                continue
            if dest not in have or self.look(f".godot/imported/{dest}.md5").get("source", "") != self.md5(path):
                needs.append(path)
            elif kept_imports.get(path, self.md5(path + ".import")) != self.md5(path + ".import"):
                needs.append(path + ".import")
        return needs

    def import_prints(self) -> dict:
        return {path[:-7]: self.md5(path) for path in self.game() if path.endswith(".import")}


class Memory:
    KEEP = 3  # 통과 기록을 몇 개까지 (고쳤다 되돌려도 알아보게)

    def __init__(self, root: str):
        self.folder = os.path.join(root, ".godot", "test_memory")
        self.others = []  # 같은 저장소의 다른 워크트리. 지문이 내용만 보니 거기서 통과한 것도 통과 (읽기만)
        done = subprocess.run(["git", "worktree", "list", "--porcelain"], cwd=root, capture_output=True)
        for line in done.stdout.decode("utf8", "replace").splitlines():
            if line.startswith("worktree "):
                folder = os.path.join(os.path.normpath(line[9:]), ".godot", "test_memory")
                if os.path.isdir(folder) and os.path.normcase(folder) != os.path.normcase(os.path.normpath(self.folder)):
                    self.others.append(folder)
        self._all = {}

    def mine(self, name: str) -> dict:
        return read_json(os.path.join(self.folder, name + ".json"), {})

    def all(self, name: str) -> list:
        """내 기록이 맨 앞"""
        if name not in self._all:
            self._all[name] = [self.mine(name)] + [read_json(os.path.join(folder, name + ".json"), {}) for folder in self.others]
        return self._all[name]

    def passed(self, name: str, print_: str) -> bool:
        return any(one["print"] == print_ for kept in self.all(name) for one in kept.get("passes", ()))

    def covered(self, name: str, engine: str, files: dict) -> bool:
        """관련된 파일이 지금 내용 그대로일 때 통과한 적이 있나. 한 번의 통과가 모두를 담고 있어야 함 (따로따로 통과한 둘을 합친 것은 모름)"""
        return any(one["engine"] == engine and all(one["seen"].get(path) == md5[:12] for path, md5 in files.items())
                   for kept in self.all(name) for one in kept.get("passes", ()))

    def seconds(self, name: str):
        return next((kept["sec"] for kept in self.all(name) if "sec" in kept), None)

    def shaky(self, name: str) -> bool:
        return any(kept.get("shaky") for kept in self.all(name))

    def write(self, name: str, **change) -> None:
        kept = dict(self.mine(name), **change)
        write_json(os.path.join(self.folder, name + ".json"), kept)
        self._all.pop(name, None)

    def add_pass(self, name: str, print_: str, engine: str, files: dict) -> None:
        old = [one for one in self.mine(name).get("passes", ()) if one["print"] != print_]
        one = {"print": print_, "engine": engine, "seen": {path: md5[:12] for path, md5 in files.items()}}
        self.write(name, passes=([one] + old)[:self.KEEP], failed="")

    def failed(self) -> list:
        if not os.path.isdir(self.folder):
            return []
        names = [name[:-5] for name in sorted(os.listdir(self.folder)) if name.endswith(".json") and not name.startswith("_")]
        return [name for name in names if self.mine(name).get("failed")]


class Lock:
    """파일 첫 글자를 운영체제 잠금으로 쥠. 프로세스가 어떻게 죽어도 풀림"""

    def __init__(self, path: str):
        os.makedirs(os.path.dirname(path), exist_ok=True)
        self.path, self.file = path, None

    def take(self) -> bool:
        file = open(self.path, "a+b")
        try:
            if os.name == "nt":
                import msvcrt
                file.seek(0)
                msvcrt.locking(file.fileno(), msvcrt.LK_NBLCK, 1)
            else:
                import fcntl
                fcntl.flock(file, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except OSError:
            file.close()
            return False
        self.file = file
        return True

    def drop(self) -> None:
        if self.file:
            self.file.close()  # 닫으면 풀림
            self.file = None


class Slots:
    def __init__(self, count: int, folder: str = ""):
        home = os.environ.get("LOCALAPPDATA") or os.path.expanduser("~")
        self.folder = folder or os.environ.get("LOTN_TEST_SLOTS") or os.path.join(home, "LordOfTheNightTests")
        self.count = count

    def _locks(self) -> list:
        return [Lock(os.path.join(self.folder, f"slot_{i}.lock")) for i in range(self.count)]

    def one(self, stop=lambda: False) -> list:
        """빈 자리가 날 때까지 기다려 하나"""
        while not stop():
            for lock in self._locks():
                if lock.take():
                    return [lock]
            time.sleep(0.2 + random.random() * 0.3)
        return []

    def alone(self, patience: float, stop=lambda: False) -> list:
        """자리를 모두 (컴퓨터가 한산할 때까지). 오래 못 잡으면 잡은 만큼만. 늘 같은 차례로 잡아 둘이 서로 기다리지 않음"""
        held, until = [], time.time() + patience
        for lock in self._locks():
            while not lock.take():
                if time.time() > until or stop():
                    return held or self.one(stop)
                time.sleep(0.2)
            held.append(lock)
        return held


class Leash:
    """Windows 작업 개체: 닫히면 (실행기가 강제로 꺼져도) 안의 프로세스가 모두 끝남. 다른 운영체제에서는 그 프로세스만 끝냄.
    프로세스는 PAUSED로 멈춘 채 띄워야 함. 안 그러면 콘솔 exe가 묶이기 전에 안쪽 Godot을 켜서, CPU가 0으로 보이고 끊어도 살아남음"""
    PAUSED = 4 if os.name == "nt" else 0  # CREATE_SUSPENDED

    def __init__(self, process: subprocess.Popen):
        self.process, self.job = process, None
        if os.name != "nt":
            return
        import ctypes
        from ctypes import wintypes

        class Basic(ctypes.Structure):
            _fields_ = [("a", ctypes.c_int64), ("b", ctypes.c_int64), ("flags", wintypes.DWORD), ("c", ctypes.c_size_t), ("d", ctypes.c_size_t),
                        ("e", wintypes.DWORD), ("f", ctypes.c_size_t), ("g", wintypes.DWORD), ("h", wintypes.DWORD)]

        class Extended(ctypes.Structure):
            _fields_ = [("basic", Basic), ("io", ctypes.c_uint64 * 6), ("memory", ctypes.c_size_t * 4)]

        self.api = ctypes.WinDLL("kernel32", use_last_error=True)
        self.api.CreateJobObjectW.restype = wintypes.HANDLE
        self.api.SetInformationJobObject.argtypes = [wintypes.HANDLE, ctypes.c_int, ctypes.c_void_p, wintypes.DWORD]
        self.api.AssignProcessToJobObject.argtypes = [wintypes.HANDLE, wintypes.HANDLE]
        self.api.CloseHandle.argtypes = [wintypes.HANDLE]
        self.job = self.api.CreateJobObjectW(None, None)
        rule = Extended()
        rule.basic.flags = 0x2000  # 닫히면 모두 끝내기
        self.api.SetInformationJobObject(self.job, 9, ctypes.byref(rule), ctypes.sizeof(rule))
        held = self.api.AssignProcessToJobObject(self.job, int(process._handle))
        system = ctypes.WinDLL("ntdll")
        system.NtResumeProcess.argtypes = [wintypes.HANDLE]
        system.NtResumeProcess(int(process._handle))
        if not held:  # 못 묶으면 CPU를 모르는 것으로 (시간으로만 끊음)
            self.api.CloseHandle(self.job)
            self.job = None

    def cpu(self):
        """우리가 띄운 것과 그 자식이 쓴 CPU 초. 모르면 None"""
        if not self.job:
            return None
        import ctypes
        info = (ctypes.c_int64 * 6)()  # JOBOBJECT_BASIC_ACCOUNTING_INFORMATION: 앞의 둘이 사용자 · 커널 시간 (100나노초)
        self.api.QueryInformationJobObject.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_void_p, ctypes.c_uint32, ctypes.c_void_p]
        if not self.api.QueryInformationJobObject(self.job, 1, ctypes.byref(info), ctypes.sizeof(info), None):
            return None
        return (info[0] + info[1]) / 1e7

    def close(self) -> None:
        if self.job:
            self.api.CloseHandle(self.job)
            self.job = None
        if self.process.poll() is None:
            self.process.kill()
        self.process.wait()

"""받은 무료 소리 팩 둘에서 게임이 쓰는 22개만 골라 assets/audio/pack/에 넣음 (GitHub에 올리지 않는 폴더).

  python tools/import_pack_sounds.py [팩 폴더 둘이 들어 있는 폴더 ...]   기본 = 바탕화면. 그 아래 세 겹까지 찾음
  python tools/import_pack_sounds.py --check                             22개가 다 있는지만 봄 (배포판을 만들기 전에)

팩은 itch.io에서 직접 받음 (둘 다 0원, 파일을 서로 보내 주지 않음):
  RPG Essentials SFX · Leohpaz    https://leohpaz.itch.io/rpg-essentials-sfx-free       → 폴더 RPG_Essentials_Free
  Fantasy 200 SFX · TomMusic      https://tommusic.itch.io/free-fantasy-200-sfx-pack    → 폴더 Free Fantasy SFX Pack By TomMusic
짧은 소리는 앞뒤의 빈 곳을 자르고 가장 큰 곳을 맞춰 wav (16비트)로, 배경 소리 둘은 ogg를 그대로 복사. 파이썬 표준 라이브러리만 씀."""
import array
import os
import shutil
import sys
import wave

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "audio", "pack")
RPG, FANTASY = "RPG_Essentials_Free", "Free Fantasy SFX Pack By TomMusic"
# 이름: (팩, 원본 파일)
SOUNDS = {
    "p_melee": (FANTASY, "Sword Impact Hit 1.wav"),
    "p_bite": (RPG, "08_Bite_04.wav"),
    "p_bow": (FANTASY, "Bow Attack 1.wav"),
    "p_arrow": (FANTASY, "Bow Impact Hit 1.wav"),
    "p_hurt": (RPG, "61_Hit_03.wav"),
    "p_enemy_down": (FANTASY, "Dirt Land.wav"),
    "p_ally_down": (RPG, "21_Debuff_01.wav"),
    "p_shield": (RPG, "39_Block_03.wav"),
    "p_trap": (FANTASY, "Lock Unlock.wav"),
    "p_douse": (FANTASY, "Waterspray 1.wav"),
    "p_start": (RPG, "25_Wind_01.wav"),
    "p_step_1": (FANTASY, "Dirt Walk 1.wav"),
    "p_step_2": (FANTASY, "Dirt Walk 2.wav"),
    "p_step_3": (FANTASY, "Dirt Walk 3.wav"),
    "p_loot": (FANTASY, "Chest Open 1.wav"),
    "p_enter": (FANTASY, "Door Open 1.wav"),
    "p_portal": (RPG, "88_Teleport_02.wav"),
    "p_denied": (RPG, "033_Denied_03.wav"),
    "p_equip": (RPG, "070_Equip_10.wav"),
    "p_trade": (RPG, "079_Buy_sell_01.wav"),
    "p_night_loop": (FANTASY, "Forest Night.ogg"),
    "p_day_loop": (FANTASY, "Forest Day.ogg"),
}
PEAK_DB, STEP_DB = -6.0, -10.0
QUIET_DB = -45.0  # 가장 큰 곳보다 이만큼 작으면 빈 곳
TAIL = 0.01  # 자른 끝이 튀지 않게 잦아드는 초


def file_name(name: str) -> str:
    return name + os.path.splitext(SOUNDS[name][1])[1]


def find_packs(homes: list) -> dict:
    """팩 이름 → 폴더. 주어진 폴더 자신이거나 그 아래 세 겹 안"""
    found = {}
    for home in homes:
        home = os.path.abspath(home)
        for here, folders, _files in os.walk(home):
            if here != home and os.path.relpath(here, home).count(os.sep) >= 2:
                folders[:] = []  # 더 깊이는 안 봄
            for pack in (RPG, FANTASY):
                if os.path.basename(here) == pack:
                    found.setdefault(pack, here)
    return found


def read_wav(path: str) -> tuple:
    """(채널 수, 초당 수, 채널이 번갈아 든 -1 ~ 1)"""
    with wave.open(path, "rb") as file:
        channels, width, rate, count = file.getparams()[:4]
        raw = file.readframes(count)
    top = float(1 << (8 * width - 1))
    return channels, rate, [int.from_bytes(raw[i:i + width], "little", signed=True) / top for i in range(0, len(raw) - width + 1, width)]


def trim_and_level(channels: int, rate: int, x: list, peak_db: float) -> list:
    peak = max(map(abs, x))
    floor = peak * 10 ** (QUIET_DB / 20)
    loud = [i for i, v in enumerate(x) if abs(v) > floor]
    first, last = loud[0] // channels, loud[-1] // channels
    x = x[first * channels:(last + 1) * channels]
    gain = 10 ** (peak_db / 20) / peak
    frames, fade = len(x) // channels, max(int(TAIL * rate), 1)
    return [v * gain * min(1.0, (frames - 1 - i // channels) / fade) for i, v in enumerate(x)]


def make(name: str, source: str) -> float:
    """만든 소리의 길이 (초). 그대로 복사한 배경 소리는 0"""
    target = os.path.join(OUT, file_name(name))
    if target.endswith(".ogg"):
        shutil.copyfile(source, target)
        return 0.0
    channels, rate, x = read_wav(source)
    x = trim_and_level(channels, rate, x, STEP_DB if name.startswith("p_step") else PEAK_DB)
    data = array.array("h", (round(v * 32767) for v in x))
    if sys.byteorder == "big":
        data.byteswap()
    with wave.open(target, "wb") as file:
        file.setnchannels(channels)
        file.setsampwidth(2)
        file.setframerate(rate)
        file.writeframes(data.tobytes())
    return len(x) / channels / rate


def check() -> int:
    missing = [file_name(name) for name in SOUNDS if not os.path.isfile(os.path.join(OUT, file_name(name)))]
    print("팩 소리 %d / %d개" % (len(SOUNDS) - len(missing), len(SOUNDS)) + (" · 없음: " + " · ".join(missing) if missing else " · 모두 있음"))
    return 1 if missing else 0


def main(args: list) -> int:
    if "--check" in args:
        return check()
    packs = find_packs(args or [os.path.join(os.path.expanduser("~"), "Desktop")])
    for pack in (RPG, FANTASY):
        if pack not in packs:
            print("팩 폴더를 못 찾음: " + pack)
    files = {}
    for pack, folder in packs.items():
        for here, _folders, names in os.walk(folder):
            for one in names:
                files.setdefault((pack, one), os.path.join(here, one))
    os.makedirs(OUT, exist_ok=True)
    for name, source in SOUNDS.items():
        if source not in files:
            print("  원본이 없음: %s ← %s / %s" % (name, source[0], source[1]))
            continue
        seconds = make(name, files[source])
        print("  %s%s" % (file_name(name), " %.2f초" % seconds if seconds else " (그대로 복사)"))
    return check()


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main(sys.argv[1:]))

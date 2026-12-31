"""1막 컷신의 소리 25개를 코드로 합성 (numpy만, 외부 소리 없음). 부품은 make_building_sounds.py의 것을 같이 씀.
실행: python tools/make_cutscene_sounds.py [나갈 폴더 = assets/audio/sfx]   →  c_<이름>.wav (22050Hz · 16비트 · 모노)
소리마다 씨앗이 고정이라 매번 같은 소리가 나옴. 언제 나는지는 단계표 (SceneCue)가 정함."""
import os, sys, wave, zlib
import numpy as np
import make_building_sounds as B
from make_building_sounds import SR, T, env, hump, band, modes, sweep, mix, room, wood, thud, creak, rustle, coin, pluck, stone, hz

U = lambda a, b, n=None: B.R.uniform(a, b, n)
line = lambda d, *pts: np.interp(T(d), [p[0] for p in pts], [p[1] for p in pts])   # (초, 값)을 잇는 크기 곡선


# ---------- 부품 ----------
def pad(d, notes, wob=.004, rate=.7, bright=.35):
    """낮고 부드러운 화음: 조금씩 어긋난 사인 셋씩"""
    t = T(d); x = np.zeros(len(t))
    for f, v in notes:
        for k in (-1, 0, 1):
            ph = 2 * np.pi * f * (1 + .0025 * k) * t + wob * f / rate * np.sin(2 * np.pi * rate * t + k)
            x += v * (np.sin(ph + k) + bright * np.sin(2 * ph) + bright ** 2 * np.sin(3 * ph)) / 3
    return x

def howl(d, pts, wide=60, low=.25):
    """바람: 음높이가 휘는 좁은 잡음"""
    f = line(d, *pts); n = band(d, 15, wide)
    ph = 2 * np.pi * np.cumsum(f) / SR
    return n * np.sin(ph) + low * band(d, 150, 900)

def puff(v=1.0):
    """불꽃이 훅 꺼짐"""
    return v * mix((band(.16, 120, 1400) * env(.16, .006, 6), 0, 1), (band(.5, 2500, 7500) * env(.5, .02, 6), .06, .13))

def flap(d=.24, v=1.0, lo=90, hi=1100):
    """가죽 날개 한 번 펄럭"""
    return v * mix((band(d, lo, hi) * hump(d, 1.4), 0, 1), (sweep(d, 95, 55) * hump(d), 0, .5), (band(.05, 600, 3000) * hump(.05), d * .45, .3))

def groan(d, f0, f1, body, v=1.0):
    """커다란 경첩이 우는 소리"""
    return v * mix((creak(d, f0, f1, body), 0, .8), (creak(d, f0 * 1.31, f1 * 1.2, body * 1.7), .04, .3))

def boom(d=1.8, f0=120, f1=36):
    """배로 듣는 쿵. 배음을 더해 작은 스피커에서도 들림"""
    x = mix((sweep(d, f0, f1, .35) * env(d, .003, 5), 0, 1), (sweep(d * .5, f0 * 2.1, f1 * 2.4, .35) * env(d * .5, .003, 6), 0, .45))
    return np.tanh(2.6 * x / np.abs(x).max()) / np.tanh(2.6)

def crash(d, lo, hi, k): return band(d, lo, hi) * env(d, .002, k)

def loop(x, sec=1.0):
    """끝을 처음에 겹쳐 이음새 없이 도는 소리"""
    n = int(sec * SR); k = np.linspace(0, 1, n)
    y = x[:-n].copy(); y[:n] = y[:n] * np.sqrt(k) + x[-n:] * np.sqrt(1 - k)
    return y

def fade(x, a=.4, b=.6):
    n, m = int(a * SR), int(b * SR); x = x.copy()
    x[:n] *= np.linspace(0, 1, n); x[-m:] *= np.linspace(1, 0, m)
    return x

def ting():
    return mix((coin(2350), 0, .8), (coin(2350) * np.sin(2 * np.pi * 26 * T(.3)[:len(coin(2350))]) ** 2, .06, .3))


# ---------- 소리 ----------
def night():          # 바람과 부엉이 (도는 소리)
    d = 9.0; t = T(d); x = [(band(d, 150, 700) * (.6 + .4 * np.sin(2 * np.pi * t / 4.0)), 0, .6)]
    o = lambda v: v * mix((sweep(.28, 400, 370) * hump(.28), 0, .8), (sweep(.6, 385, 345, .6, .01, 7) * hump(.6, .8), .42, 1))
    x += [(room(o(1), 1.0, .6, 1500), 2.6, .4)]
    return loop(mix(*x)[:int(d * SR)])
def hide():           # 얼른 등을 가리고 숨음
    return mix((rustle(.28, 700, 4500, 10), 0, .8), (modes(.1, [(1350, 1, .018), (2050, .5, .012)]), .16, .3), (thud(130, .1), .22, .4))
def coffin():         # 관을 내려놓고 뚜껑을 덮음: 0.1초 쿵, 0.6~1.7초 밀림, 1.75초 덮임
    s = band(1.1, 250, 1500) * (.55 + .45 * np.abs(np.sin(np.pi * np.cumsum(np.linspace(26, 48, int(1.1 * SR))) / SR))) * hump(1.1, .5)
    return room(mix((thud(80, .4), .1, 1), (wood(190, .22), .1, .6), (s, .6, .42), (thud(80 * 1.15, .25), 1.75, .7), (wood(190 * 1.2, .15), 1.75, .5)), .7, .35, 2000)
def door():           # 문이 삐걱 열림
    return room(mix((modes(.08, [(1250, 1, .02), (1880, .5, .014)]), 0, .3), (creak(.3, 85, 130, 1050), .06, .5), (B.whoosh(.3, 150, 900), .1, .3)), .2, .12)
def doorshut():       # 문이 닫힘
    return room(mix((wood(175, .2), 0, .9), (thud(88, .25), 0, 1), (modes(.09, [(1100, 1, .02), (1700, .5, .014)]), .11, .28)), .35, .2, 2200)
def gust():           # 바람이 불고 1.2초에 루카의 등이 꺼짐
    w = howl(2.2, [(0, 330), (.6, 520), (.9, 430), (1.25, 610), (2.2, 300)]) * line(2.2, (0, 0), (.6, .8), (1.2, 1), (2.2, 0)) * 1.2
    return room(mix((w, 0, 1), (puff(), 1.2, 1.1)), .3, .1)
def oathlamp():       # 안 꺼지는 등: 가까이 오면 들리는 낮은 울림
    x = pad(4.6, [(98, 1), (147, .55), (196, .3)], rate=.5) * (.8 + .2 * np.sin(2 * np.pi * .9 * T(4.6)))
    return room(fade(x, .9, 1.3), .8, .3, 2000)
def shadow():         # 그림자가 날개를 폄
    s = band(.75, 100, 1800) * np.linspace(0, 1, int(.75 * SR)) ** 3
    return room(mix((s, 0, .9), (flap(.42, 1, 70, 800), .70, 1.3), (sweep(1.4, 70, 46) * env(1.4, .02, 3), .74, .7)), 1.0, .4, 1500)
def hoofs(away=False):   # 말이 걸어옴 (다가오며 커지고 느려짐) · 떠남
    items = []; t = .05; d = 2.7
    while t < d:
        q = t / d
        for i, off in enumerate((0, .085)):
            v = (q if not away else 1 - q) * .85 + .12
            h = mix((thud(150 * U(.94, 1.06), .09), 0, 1), (stone(150 * 5.5, .04), 0, .14), (band(.06, 250, 1800) * env(.06), 0, .5))
            items.append((h, t + off, v * (1, .75)[i]))
        t += .27 * (1 + (.55 * q ** 3 if not away else .35 * (1 - q) ** 3))
    return room(mix(*items), .2, .1)
def flip():           # 금화를 튕기고 손바닥에 탁
    return mix((ting(), 0, .8), (band(.05, 300, 1900) * env(.05, .002, 6), .62, .35))
def toss(land):       # 높이 던져 land초에 상대가 받음
    spin = [(ting(), .13 * i, .32 / (i + 1)) for i in range(1, int(land / .15))]
    return mix((ting(), 0, .9), *spin, (band(.07, 250, 1700) * env(.07, .002, 6), land, .6), (thud(170, .07), land, .35), (ting(), land, .2))
def recall():         # 하얗게 번지며 옛날로
    r = band(.35, 200, 2500) * np.linspace(0, 1, int(.35 * SR)) ** 2.5
    return room(mix((r, 0, .7), (pad(2.6, [(110, .8), (164.8, .6), (246.9, .35)], .003, .6) * line(2.6, (0, 0), (.25, 1), (2.6, 0)), .30, .9)), 1.2, .5, 2200)
def campfire():       # 모닥불 (도는 소리)
    d = 9.0; x = [(band(d, 60, 420) * (.8 + .2 * band(d, .2, 2)), 0, .30)]
    for _ in range(60):
        g = U(.005, .018)
        x.append((band(g, 900, 7000) * env(g, .0005, 6), U(0, d - .05), U(.12, 1) ** 1.6))
    return loop(mix(*x)[:int(d * SR)])
def paper():          # 종이 한 장
    return mix((band(.42, 450, 3000) * hump(.42, 1.2), 0, .8), (rustle(.35, 900, 4200, 9), .06, .5), (thud(180, .07), .44, .25))
def fall():           # 사람이 털썩 주저앉음
    return room(mix((rustle(.2, 500, 3000, 6), 0, .35), (thud(92, .22), .08, 1), (band(.12, 120, 900) * env(.12), .08, .6)), .3, .18, 1800)
def smile():          # 남작의 웃음이 드러남: 1.7초에 입, 3.8초에 손. 조금씩 어긋나는 오르골
    d = 6.4
    tune = [(0, 72), (.55, 76), (1.1, 79), (1.7, 76), (2.35, 74), (3.05, 77), (3.8, 71), (4.7, 72.4)]
    bent = lambda n: pluck(hz(n - 12) * U(.985, 1.012), 1.4)
    return fade(room(mix((pad(d, [(65.4, 1), (69.3, .5)], bright=.5) * line(d, (0, 0), (1.8, 1), (d, .2)), 0, .5), *[(bent(n), at, .55 + .05 * i) for i, (at, n) in enumerate(tune)]), 1.0, .45, 2400), .02, .6)
def gate():           # 성문이 안에서 열림, 이어서 발소리
    march = [(thud(70 + 8 * (i % 2), .12), 1.3 + i * .36, .10 + .035 * i) for i in range(6)]
    return room(mix((groan(1.7, 20, 34, 330), .05, .9), (thud(48, .7), 1.65, 1.1), (band(1.8, 60, 400) * hump(1.8), 0, .3), *march), 1.2, .5, 1600)
def lampdie():        # 맹세의 불이 깜빡이다 0.95초에 꺼짐
    on = line(.95, (0, 0), (.02, .1), (.10, 1), (.31, 1), (.33, .15), (.38, .15), (.42, 1), (.93, 1), (.95, 0))
    return room(mix((band(.95, 150, 1200) * on, 0, .3), (puff(.9), .93, 1), (modes(2.2, [(82.4, 1, .8), (164.6, .5, .5), (247, .25, .3), (331, .12, .2)], .004), .95, .8)), 1.0, .4, 1500)
def redlamp():        # 붉은 등이 켜짐: 0.6초에 환해짐
    catch = mix((band(.12, 800, 5000) * env(.12, .01, 4), .05, .5), (band(.7, 80, 900) * line(.7, (0, 0), (.15, 1), (.7, 0)), .50, .9))
    return room(mix((catch, 0, 1), (pad(2.8, [(146.8, .8), (220, .7), (293.7, .4)], .003) * line(2.8, (0, 0), (.5, 1), (2.8, 0)), .55, .7)), 1.0, .4, 2600)
def windows():        # 창문 12개가 0.32초마다 하나씩 켜짐 (EndingCutscene.WINDOW_GAP)
    up = (62, 57, 66, 69, 62, 74, 69, 66, 74, 78, 81, 86)
    return room(mix(*[(pluck(hz(n - 12), 1.3), .06 + .32 * i, .5 + .02 * i) for i, n in enumerate(up)]), 1.0, .4, 2800)
def window_one():     # 창문 하나만. windows에 이어서 뽑음 (씨앗을 새로 안 정함)
    return room(mix((pluck(hz(50), 1.3), .06, .5)), 1.0, .4, 2800)
def twist():          # 반전의 콰쾅: 0.12초에 벼락이 터지고 콰르릉 (SceneCue.TWIST_LEAD)
    roll = band(3.2, 60, 480) * line(3.2, (0, 0), (.1, 1), (.45, .45), (.7, .8), (1.2, .35), (1.6, .5), (3.2, 0))
    crack = mix(*[(crash(.12, 500, 7500, 6), at, v) for at, v in ((0, .5), (.05, .3), (.12, 1), (.17, .7), (.26, .45), (.36, .25))])
    return room(mix((crack, 0, .8), (boom(1.4, 110, 42), .12, .38), (roll, .12, 1.0), (crash(1.1, 200, 2600, 6), .12, 1.1)), 1.4, .4, 2600)

JOBS = {  # 이름: (함수, 크기, 도는 소리인가, 씨앗: 후보에서 고른 것, 들은 소리 그대로)
    "night": (night, .022, 1, "night2"), "hide": (hide, .07, 0, "hide1"), "coffin": (coffin, .09, 0, "coffin1"), "door": (door, .085, 0, "door3"), "doorshut": (doorshut, .09, 0, "doorshut1"),
    "gust": (gust, .08, 0, "gust2"), "oathlamp": (oathlamp, .068, 0, "oathlamp1"), "shadow": (shadow, .095, 0, "shadow2"),
    "hoofs": (hoofs, .085, 0, "hoofs1"), "hoofsgo": (lambda: hoofs(True), .075, 0, "hoofs1"), "coin": (flip, .065, 0, "coin1"),
    "toss9": (lambda: toss(.9), .075, 0, "toss1"), "toss8": (lambda: toss(.8), .075, 0, "toss1"), "toss6": (lambda: toss(.6), .07, 0, "toss1"),
    "recall": (recall, .08, 0, "recall1"), "campfire": (campfire, .032, 1, "campfire1"), "paper": (paper, .07, 0, "paper3"), "fall": (fall, .1, 0, "fall1"),
    "smile": (smile, .1, 0, "smile3"), "gate": (gate, .1, 0, "gate1"), "lampdie": (lampdie, .085, 0, "lampdie3"), "redlamp": (redlamp, .085, 0, "redlamp1"),
    "windows": (windows, .075, 0, "windows1"), "window_one": (window_one, .06, 0, ""), "twist": (twist, .17, 0, "twist2")}

def finish(x, loud, looped):
    x = x - x.mean(); x = x * (loud / B.loudness(x))
    x = np.where(np.abs(x) > .6, np.sign(x) * (.6 + .3 * np.tanh((np.abs(x) - .6) / .3)), x)
    if looped: return x
    keep = np.nonzero(np.abs(x) > .003)[0]; x = x[:keep[-1] + 1]
    n = min(len(x), int(.06 * SR)); x[-n:] *= np.linspace(1, 0, n)
    return x


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "assets", "audio", "sfx")
    os.makedirs(out, exist_ok=True)
    for name, (fn, loud, looped, seed) in JOBS.items():
        if seed:
            B.R = np.random.default_rng(zlib.crc32(seed.encode()))
        x = finish(fn(), loud, looped)
        with wave.open(os.path.join(out, f"c_{name}.wav"), "wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
            w.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())
        print(f"{name:10s} {len(x) / SR:.2f}s  peak {np.abs(x).max():.2f}  loud {B.loudness(x):.3f}")

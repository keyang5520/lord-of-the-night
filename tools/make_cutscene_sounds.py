"""1막 컷신의 소리 39개를 코드로 합성 (numpy만, 외부 소리 없음). 부품은 make_building_sounds.py의 것을 같이 씀.
실행: python tools/make_cutscene_sounds.py [나갈 폴더 = assets/audio/sfx]   →  c_<이름>.wav (22050Hz · 16비트 · 모노)
소리마다 씨앗이 고정이라 매번 같은 소리가 나옴. 언제 나는지는 단계표 (SceneCue)가 정함."""
import os, sys, wave, zlib
import numpy as np
import make_building_sounds as B
from make_building_sounds import SR, T, env, hump, band, modes, sweep, mix, room, wood, thud, creak, rustle, whoosh, coin, pluck, stone, hz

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

rev = lambda x: x[::-1].copy()
leaf = lambda d, lo, hi, n: rustle(d, lo, hi, n)   # 종잇장
def brass(d, notes, k=4, a=.02, v=1.0, shake=0):
    """낮은 금관과 현이 한꺼번에"""
    t = T(d); x = np.zeros(len(t))
    for n in notes:
        for cents in (-6, 0, 7):
            f = hz(n) * 2 ** (cents / 1200)
            x += sum(np.sin(2 * np.pi * f * h * t + h * cents) / h ** 1.1 * np.exp(-t * h * .35) for h in range(1, 12) if f * h < 5000)
    x *= 1 - shake * (.5 + .5 * np.sin(2 * np.pi * 11 * t))
    return v * x / np.abs(x).max() * env(d, a, k)
def big_bell(f, d=3.2, sour=1.0):
    """금 간 큰 종"""
    return modes(d, [(f * .5, .7, d * .34), (f, 1, d * .26), (f * 1.19 * sour, .6, d * .2), (f * 1.5, .35, d * .16), (f * 2.02, .5, d * .12), (f * 2.74, .35, d * .07), (f * 4.1, .2, d * .03)], .002)
def steel(d=.9, f=2600):
    """칼이 미끄러져 나옴"""
    return mix((band(d * .5, 2200, 8500) * line(d * .5, (0, .1), (d * .42, 1), (d * .5, 0)), 0, .7), (modes(d, [(f, 1, .28), (f * 1.47, .6, .2), (f * 2.13, .4, .13), (f * .53, .4, .22)], .01), d * .38, .5))
def choir(d, notes, v=1.0):
    """아아 하는 낮은 목소리들"""
    t = T(d); x = np.zeros(len(t))
    for n in notes:
        for c in (-9, -3, 4, 10):
            f0 = hz(n) * 2 ** (c / 1200); ph = 2 * np.pi * f0 * t + .5 * np.sin(2 * np.pi * (4.6 + c * .05) * t + c)
            for h in range(1, 14):
                fh = f0 * h; g = np.exp(-((fh - 620) / 220) ** 2) + .7 * np.exp(-((fh - 1080) / 260) ** 2) + .25 / h
                x += g * np.sin(ph * h + c * h)
    return v * x / np.abs(x).max()
def tilt(x):
    """낮은 울림이 다 먹지 않게: 150Hz 아래를 줄이고 300~3500Hz를 올림"""
    f = np.fft.rfftfreq(len(x), 1 / SR); g = np.interp(f, [0, 40, 110, 200, 320, 3500, 6000, SR], [.2, .35, .42, .8, 1.7, 1.7, 1, 1]); return np.fft.irfft(np.fft.rfft(x) * g, len(x))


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
def twist_baron():    # 반전 · 남작의 이름: 금 간 종이 울리며 0.30초에 쾅 (터지는 때는 SceneCue.TWIST_LEAD)
    return room(mix((thud(70, .2), 0, .25), (boom(1.5, 120, 44), .30, .40), (crash(.8, 180, 3000, 8), .30, .7), (big_bell(138, 3.4, 1.06), .30, 1.1), (brass(2.2, (38, 39, 50), 4, .02), .30, .6)), 1.6, .45, 2400)
def twist_sign():     # 반전 · 카시안의 서명: 칼을 뽑아 0.46초에 꽂음
    return room(mix((steel(.95, 2500), 0, .75), (thud(120, .25), .46, .9), (crash(.45, 250, 4500, 8), .46, .9), (boom(1.5, 115, 40), .46, .4), (modes(1.8, [(890, 1, .5), (1330, .6, .4), (2410, .4, .25)], .002), .46, .35), (brass(2.6, (38, 45, 51, 57), 4, .08, 1, .3), .50, .7)), 1.4, .4, 3000)
def twist_gate():     # 반전 · 안에서 열렸으니까: 빗장이 떨어지고 0.55초에 문짝이 쾅
    return room(mix((wood(190, .22), .02, .6), (groan(.5, 30, 60, 420), .05, .35), (stone(700, .12), .50, .4), (boom(1.3, 130, 42), .55, .45), (crash(.7, 140, 2400, 7), .55, 1.0), (wood(120, .4), .55, 1.2), (wood(95, .45), .80, 1.0), (boom(1.5, 105, 38), .80, .38), (crash(1.2, 90, 1500, 5), .80, .8)), 2.0, .6, 1900)
def twist_diary():    # 반전 · 카시안에게 문을 맡긴다: 0.50초에 낮은 합창이 쾅
    return room(mix((rev(choir(.5, (50, 57)) * env(.5, .01, 3)), 0, .5), (boom(1.6, 110, 40), .50, .38), (crash(.7, 140, 1800, 8), .50, .4), (choir(3.2, (38, 50, 53, 57, 62)) * line(3.2, (0, 0), (.04, 1), (1.0, .7), (3.2, 0)), .50, 1.2)), 2.2, .6, 2800)
def recall_spy():     # 8일: 누가 나를 봤다. 불안한 음이 하나씩
    return room(mix(*[(pluck(hz(n), 1.4, v), at, 1) for n, at, v in ((50, .1, .8), (51, .75, .7), (50, 1.4, .8), (56, 2.05, .9))], (pad(3.4, [(hz(38), 1), (hz(44), .6)], .01) * hump(3.4, .8), 0, .4)), 1.3, .45, 2300)
def paper_book():     # 바르그의 장부: 두꺼운 책
    return room(mix((creak(.22, 50, 85, 600), 0, .25), (thud(125, .2), .24, .9), (wood(260, .12), .24, .35), (leaf(.35, 900, 5000, 12), .32, .7)), .3, .15)
def paper_again():    # 영수증을 다시 폄: 떨리는 손
    return mix(*[(leaf(.10, 1700, 6500, 4), .09 * i + U(0, .03), U(.4, .9)) for i in range(6)])
def paper_diary():    # 말라붙은 일기 장을 천천히 떼어 냄
    return room(mix((band(.75, 500, 2800) * line(.75, (0, 0), (.6, .8), (.75, 0)) * (.6 + .4 * np.sin(2 * np.pi * 27 * T(.75))), 0, .7), (leaf(.35, 800, 3500, 6), .68, .6)), .5, .25, 2600)
def paper_roll():     # 기록청의 변경 장부: 무거운 책, 넓은 방
    return room(mix((thud(85, .3), .02, .9), (leaf(.55, 500, 3600, 12), .25, .9)), 1.2, .5, 2200)
def paper_order():    # 정화 명령서: 펼치고 0.58초에 도장
    return room(mix((band(.5, 800, 4200) * line(.5, (0, .2), (.45, 1), (.5, 0)), 0, .6), (thud(80, .35), .58, 1.0), (crash(.2, 150, 1400, 7), .58, .5)), 1.2, .5, 2100)
def door_rush():      # 7일: 벌컥 열려 벽에 쿵
    return room(mix((wood(520, .08), 0, .5), (whoosh(.32, 200, 1600), .05, .6), (creak(.22, 90, 170, 850), .06, .4), (thud(115, .2), .36, .8)), .35, .18)
def door_peek():      # 8일: 아주 천천히 삐이익
    return creak(.75, 22, 34, 1050) * line(.8, (0, 0), (.2, 1), (.8, .2))
def door_push():      # 8일: 거침없이 확
    return room(mix((wood(330, .12), 0, .8), (whoosh(.4, 150, 1100), .05, .7), (wood(130, .3), .42, 1.0)), .5, .25, 2400)
def shut_bolt():      # 8일: 삐걱이다 쿵, 걸쇠
    return room(mix((creak(.2, 70, 50, 760), 0, .4), (thud(100, .28), .22, 1.0), (modes(.15, [(1250, 1, .02), (1900, .6, .015)]), .30, .4)), .35, .2)
def lamp_near():      # 7일: 등을 코앞에 들이밂. 점점 커짐
    d = 2.6; g = line(d, (0, .1), (1.5, 1), (d, 0))
    t = T(d); return room((pad(d, [(hz(45), .9), (hz(51), .8), (hz(57), .4)], .01) * (.7 + .3 * np.sin(2 * np.pi * np.cumsum(line(d, (0, 3), (1.5, 9), (d, 9))) / SR)) + .5 * band(d, 120, 900)) * g, .9, .35, 2200)

JOBS = {  # 이름: (함수, 크기, 도는 소리인가, 씨앗: 후보에서 고른 것, 들은 소리 그대로)
    "night": (night, .022, 1, "night2"), "hide": (hide, .07, 0, "hide1"), "coffin": (coffin, .09, 0, "coffin1"), "door": (door, .085, 0, "door3"), "doorshut": (doorshut, .09, 0, "doorshut1"),
    "gust": (gust, .08, 0, "gust2"), "oathlamp": (oathlamp, .068, 0, "oathlamp1"), "shadow": (shadow, .095, 0, "shadow2"),
    "hoofs": (hoofs, .085, 0, "hoofs1"), "hoofsgo": (lambda: hoofs(True), .075, 0, "hoofs1"), "coin": (flip, .065, 0, "coin1"),
    "toss9": (lambda: toss(.9), .075, 0, "toss1"), "toss8": (lambda: toss(.8), .075, 0, "toss1"), "toss6": (lambda: toss(.6), .07, 0, "toss1"),
    "recall": (recall, .08, 0, "recall1"), "campfire": (campfire, .032, 1, "campfire1"), "paper": (paper, .07, 0, "paper3"), "fall": (fall, .1, 0, "fall1"),
    "smile": (smile, .1, 0, "smile3"), "gate": (gate, .1, 0, "gate1"), "lampdie": (lampdie, .085, 0, "lampdie3"), "redlamp": (redlamp, .085, 0, "redlamp1"),
    "windows": (windows, .075, 0, "windows1"), "window_one": (window_one, .06, 0, ""),
    "twist_baron": (lambda: tilt(twist_baron()), .165, 0, "twist_baron1"),
    "twist_sign": (twist_sign, .165, 0, "twist_sign1"),
    "twist_gate": (lambda: tilt(twist_gate()), .165, 0, "twist_gate1"),
    "twist_diary": (twist_diary, .16, 0, "twist_diary2"),
    "recall_spy": (recall_spy, .085, 0, "recall_spy2"),
    "paper_book": (paper_book, .085, 0, "paper_book1"),
    "paper_again": (paper_again, .06, 0, "paper_again1"),
    "paper_diary": (paper_diary, .075, 0, "paper_diary2"),
    "paper_roll": (paper_roll, .08, 0, "paper_roll1"),
    "paper_order": (paper_order, .09, 0, "paper_order2"),
    "door_rush": (door_rush, .09, 0, "door_rush1"),
    "door_peek": (door_peek, .06, 0, "door_peek1"),
    "door_push": (door_push, .1, 0, "door_push2"),
    "shut_bolt": (shut_bolt, .1, 0, "shut_bolt2"),
    "lamp_near": (lamp_near, .085, 0, "lamp_near1")}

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

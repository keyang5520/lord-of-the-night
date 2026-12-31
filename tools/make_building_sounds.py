"""건물을 누르면 나는 소리 21개를 코드로 합성 (numpy만, 외부 소리 없음).
실행: python tools/make_building_sounds.py [나갈 폴더 = assets/audio/sfx]   →  b_<건물 id>.wav (22050Hz · 16비트 · 모노)
소리마다 씨앗이 고정이라 매번 같은 파일이 나옴."""
import os, sys, wave, zlib
import numpy as np

SR = 22050
R = np.random.default_rng(1)
hz = lambda n: 440.0 * 2 ** ((n - 69) / 12)


# ---------- 부품 ----------
def T(d): return np.arange(int(d * SR)) / SR

def env(d, a=.002, k=6.0):
    """a초 만에 올라와 지수로 잦아듦 (k가 클수록 빨리)"""
    t = T(d)
    return np.minimum(t / max(a, 1e-4), 1) * np.exp(-k * t / d) * np.minimum((d - t) / .008, 1)

def hump(d, p=1.0): return np.sin(np.pi * np.linspace(0, 1, int(d * SR))) ** p

def band(d, lo, hi):
    """lo~hi Hz만 남긴 잡음"""
    n = int(d * SR)
    f = np.fft.rfftfreq(n, 1 / SR)
    m = 1 / (1 + (lo / np.maximum(f, 1)) ** 6) / (1 + (f / hi) ** 6)
    x = np.fft.irfft(np.fft.rfft(R.normal(size=n)) * m, n)
    return x / (np.abs(x).max() + 1e-9)

def modes(d, parts, a=.001):
    """두드린 물체: (주파수, 크기, 잦아드는 시간)의 합"""
    t = T(d)
    x = sum(v * np.sin(2 * np.pi * f * t + R.uniform(0, .6)) * np.exp(-t / tau) for f, v, tau in parts if f < SR * .48)
    return x * np.minimum(t / a, 1) * np.minimum((d - t) / .01, 1)

def sweep(d, f0, f1, curve=1.0, vib=0.0, rate=6.0):
    k = np.linspace(0, 1, int(d * SR)) ** curve
    f = f0 * (f1 / f0) ** k * (1 + vib * np.sin(2 * np.pi * rate * T(d)))
    return np.sin(2 * np.pi * np.cumsum(f) / SR)

def mix(*items):
    """(소리, 시작 초, 크기) 를 겹침"""
    n = max(int(at * SR) + len(x) for x, at, _ in items)
    out = np.zeros(n)
    for x, at, v in items:
        i = int(at * SR)
        out[i:i + len(x)] += x * v
    return out

def room(x, sec=.35, wet=.18, dark=3500):
    """짧은 방 울림"""
    ir = band(sec, 150, dark) * np.exp(-5 * T(sec) / sec)
    ir /= np.sqrt((ir ** 2).sum())
    n = len(x) + len(ir)
    y = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(ir, n), n)
    return np.concatenate([x, np.zeros(len(ir))]) + wet * y


# ---------- 재료 소리 ----------
def wood(f=420, d=.16, v=1.0):
    """나무 토막 톡"""
    return v * mix((modes(d, [(f, 1, .030), (f * 2.42, .5, .018), (f * 4.1, .25, .010)]), 0, 1), (band(.02, 800, 5000) * env(.02), 0, .5))

def thud(f=95, d=.3, v=1.0):
    """묵직한 쿵"""
    return v * mix((sweep(d, f * 1.6, f, .4) * env(d, .002, 6), 0, 1), (band(.08, 80, 900) * env(.08), 0, .6))

def anvil(f=1150, d=.7, v=1.0):
    """모루에 망치: 땅"""
    p = [(f, 1, .16), (f * 1.52, .7, .22), (f * 2.31, .6, .15), (f * 3.07, .45, .10), (f * 4.4, .3, .06), (f * 6.1, .2, .04), (f * .5, .35, .05)]
    return v * mix((modes(d, p), 0, .6), (band(.03, 1500, 9000) * env(.03), 0, .8), (thud(170, .12), 0, .5))

def stone(f=1500, d=.14, v=1.0):
    """돌에 정: 깡"""
    return v * mix((modes(d, [(f, 1, .020), (f * 1.73, .7, .016), (f * 2.9, .5, .010)]), 0, .7), (band(.05, 1500, 8000) * env(.05, .0005, 7), 0, .8), (thud(210, .07), 0, .4))

def rubble(n=9, span=.35, lo=700, hi=2600):
    """돌 부스러기 또르르"""
    return mix(*[(stone(R.uniform(lo, hi), .05), span * (i / n) ** .8 + R.uniform(0, .02), R.uniform(.25, .7) * (1 - .7 * i / n)) for i in range(n)])

def bell(f, d=1.0, v=1.0):
    """맑은 종"""
    return v * modes(d, [(f * .5, .25, d * .35), (f, 1, d * .28), (f * 1.19, .25, d * .2), (f * 2.0, .5, d * .16), (f * 2.76, .35, d * .10), (f * 5.4, .15, d * .05)], .002)

def glass(f=2300, d=.4, v=1.0):
    return v * modes(d, [(f, 1, .10), (f * 1.58, .5, .07), (f * 2.63, .35, .04)])

def coin(f=3100, v=1.0):
    return v * mix((modes(.3, [(f, 1, .06), (f * 1.34, .8, .05), (f * 1.93, .5, .03)]), 0, .8), (band(.01, 3000, 9000) * env(.01), 0, .5))

def drop(f=700, d=.12, v=1.0):
    """물방울 퐁: 음이 위로 휨"""
    return v * sweep(d, f, f * 2.1, 1.6) * env(d, .004, 5)

def splash(d=.5, v=1.0, f=500):
    """첨벙"""
    x = [(band(d, 500, 5000) * env(d, .015, 6), 0, .8), (thud(130, .15), 0, .5)]
    x += [(drop(R.uniform(f, f * 2.6), R.uniform(.05, .1)), .06 + d * .75 * R.random(), R.uniform(.15, .45)) for _ in range(10)]
    return v * mix(*x)

def bubbles(n=9, span=.7, lo=250, hi=600):
    """보글보글"""
    return mix(*[(drop(R.uniform(lo, hi), R.uniform(.05, .09)), span * i / n + R.uniform(0, .04), R.uniform(.4, 1)) for i in range(n)])

def creak(d=.4, f0=60, f1=110, body=900):
    """나무 · 경첩 삐걱: 걸렸다 풀리는 짧은 튕김의 연속"""
    out = np.zeros(int((d + .05) * SR))
    grain = modes(.03, [(body, 1, .006), (body * 1.62, .7, .005), (body * 2.7, .4, .003)])
    t = 0.0
    while t < d:
        k = t / d
        i = int(t * SR)
        out[i:i + len(grain)] += grain * np.sin(np.pi * min(k + .08, 1)) * R.uniform(.7, 1)
        t += 1 / (f0 * (f1 / f0) ** k * R.uniform(.93, 1.07))
    return out / (np.abs(out).max() + 1e-9)

def crackle(d=.7, n=16):
    """장작 타닥타닥"""
    x = [(band(d, 60, 500) * hump(d, .6), 0, .22)]
    for _ in range(n):
        g = R.uniform(.006, .02)
        x.append((band(g, 900, 7000) * env(g, .0005, 6), R.uniform(0, d - .03), R.uniform(.2, 1)))
    return mix(*x)

def rustle(d=.4, lo=1800, hi=8000, bits=14):
    """풀 · 짚 바스락"""
    return mix((band(d, lo, hi) * hump(d) , 0, .3), *[(band(g, lo, hi) * hump(g), R.uniform(0, d - .06), R.uniform(.3, 1)) for g in R.uniform(.015, .055, bits)])

def whoosh(d=.3, lo=300, hi=2500, p=1.5): return band(d, lo, hi) * hump(d, p)

def board_ring(x, amt):  # 켜는 판자가 함께 울림
    ir = modes(.06, [(310, 1, .012), (540, .8, .010), (880, .6, .008), (1350, .4, .006)])
    y = np.convolve(x, ir)[:len(x)]
    return x + amt * y * np.sqrt((x ** 2).mean() / ((y ** 2).mean() + 1e-12))

def stroke(d, push, teeth, rough, ring):
    """톱질 한 번. 가운데서 가장 빠르고, 빠를수록 톱니가 촘촘하고 밝게 긁음"""
    n = int(d * SR); k = np.linspace(0, 1, n); speed = np.sin(np.pi * k ** (.85 if push else 1.1))
    dark = band(d, 500 if push else 800, 2600 if push else 3400)
    bright = band(d, 2400 if push else 3200, 7500 if push else 9000)
    hiss = dark * speed ** .8 + .75 * bright * speed ** 1.8
    g = np.zeros(n); i = 0  # 톱니 하나하나: 간격과 세기가 고르지 않은 짧은 긁힘
    while i < n - 80:
        L = int(R.uniform(30, 75)); L = min(L, n - i)
        g[i:i + L] += R.uniform(.35, 1) * np.exp(-np.arange(L) / (L * .3))
        i += max(20, int(SR / (teeth * (.35 + .65 * speed[i]) * R.uniform(.8, 1.25))))
    return board_ring(hiss * (1 - rough + rough * 1.6 * g), ring) * (1 if push else .72)

def saw(ts, rough, teeth, ring, tail=None):
    items = [(stroke(d, i % 2 == 0, teeth * (1 if i % 2 == 0 else 1.15), rough, ring), at, 1) for i, (at, d) in enumerate(ts)]
    return room(mix(*items, *(tail or [])), .14, .1)

def pluck(f, d=.8, v=1.0):
    """류트 줄"""
    return v * modes(d, [(f * k * (1 + .0004 * k * k), 1 / k ** 1.25, .42 / k ** .7) for k in range(1, 12)], .002)

def drum(f=80, d=.4, v=1.0): return v * mix((sweep(d, f * 1.5, f, .5) * env(d, .002, 5), 0, 1), (band(.03, 200, 2500) * env(.03), 0, .3))


def cork(v=1.0):    # 코르크 뽕
    return v * mix((sweep(.09, 420, 900, .7) * env(.09, .002, 5), 0, 1), (band(.03, 500, 4000) * env(.03), 0, .7))
def grit(d, lo, hi, r0, r1, depth=.7, p=.5):  # 긁히고 구르는 떨림
    n = int(d * SR); r = np.linspace(r0, r1, n)
    return band(d, lo, hi) * (1 - depth + depth * np.abs(np.sin(np.pi * np.cumsum(r) / SR)) ** 2) * hump(d, p)
def nail(f):  # 못대가리에 망치: 짧은 쇳소리 + 판자 울림
    return mix((modes(.14, [(f, 1, .022), (f * 1.48, .7, .018), (f * 2.2, .4, .010)]), 0, .7), (band(.015, 2000, 9000) * env(.015), 0, .7), (thud(190, .1), 0, .7))
def rock(f, v=1.0, d=.16):  # 돌덩이가 부딪힘: 음이 없는 둔한 소리
    return v * mix((band(d, 180, 1500) * env(d, .001, 8), 0, 1), (thud(f, d), 0, .8), (band(.02, 1500, 6000) * env(.02), 0, .4))


# ---------- 건물마다 (모두 여관 종소리 길이 = 1초 안쪽) ----------
# 만드는 곳
def smithy():         # 모루에 망치: 땅, 따앙
    return room(mix((anvil(1120, .3), 0, .8), (anvil(1140, .6), .26, 1)), .15, .12, 5000)
def carpenter():  # 못을 탕, 탕, 탕 (박힐수록 음이 높아짐)
    return room(mix((nail(1500), 0, .8), (nail(1680), .17, .9), (nail(1900), .34, 1)), .15, .12)
def lumber_yard():  # 나무가 우지끈 넘어감
    x = [(band(g, 500, 6000) * env(g, .0005, 6), .32 * (i / 13) ** .7, .3 + .7 * R.random()) for i, g in enumerate(R.uniform(.012, .035, 14))]
    return room(mix((creak(.32, 60, 200, 700), 0, .35), *x, (thud(85, .28), .38, 1), (rustle(.24, 1500, 7000, 8), .38, .45)), .25, .18, 3000)
def sawmill():  # 가볍고 빠르게 쓱싹쓱싹
    return saw([(0, .20), (.215, .17), (.41, .20), (.625, .17)], .6, 230, .5)
def quarry():  # 바위가 와르르
    r = R; x = [(rock(r.uniform(90, 200), 1, r.uniform(.05, .13)), .42 * (i / 13) ** 1.1 + r.uniform(0, .02), r.uniform(.4, 1) * (1 - .6 * i / 13)) for i in range(14)]
    return room(mix(*x, (band(.5, 150, 1200) * env(.5, .02, 4), 0, .4)), .3, .2, 2500)
def mine():           # 굴에 울리는 곡괭이 챙
    p = mix((modes(.35, [(1700, 1, .07), (2500, .7, .06), (4420, .4, .03)]), 0, .6), (stone(1020, .1), 0, .8))
    return room(mix((p, 0, 1), (rubble(4, .15, 500, 1500), .10, .35)), .55, .5, 2600)
def brick_kiln():     # 불이 훅, 벽돌 달각
    b = lambda f: mix((stone(f, .07), 0, .5), (wood(f * .6, .07), 0, .7))
    return room(mix((whoosh(.34, 60, 700, .8), 0, 1), (crackle(.28, 4), .04, .4), (b(900), .33, .8), (b(1020), .45, .9)), .18, .15)
def smelter():        # 쇳물 치이익
    return room(mix((whoosh(.24, 90, 900, .9), 0, 1), (band(.45, 2200, 8500) * env(.45, .02, 4.5), .22, .6), (bubbles(4, .28, 120, 260), .25, .6)), .15, .12)
def storehouse():  # 큰 문을 드르륵 밀고 텅
    return room(mix((grit(.36, 180, 1900, 32, 46, .8), 0, .9), (band(.18, 120, 1000) * env(.18, .001, 7), .39, 1), (thud(100, .2), .39, .8)), .35, .2, 2200)
# 돌봄 · 가게
def herb_hut():  # 약병 마개 뽕, 약이 보글
    return room(mix((cork(), 0, 1), *[(drop(f, .08), .16 + i * .085, .8) for i, f in enumerate((380, 520, 440, 610))]), .2, .15)
def bathhouse():      # 첨벙
    return room(mix((splash(.38, 1, 350), 0, 1), (bubbles(3, .22, 300, 700), .28, .5)), .4, .35, 3000)
def tavern():    # 술통 마개 뽕, 꼴꼴꼴
    return room(mix((cork(), 0, 1), *[(drop(230 + 24 * i, .085), .16 + i * .095, .9) for i in range(5)]), .25, .18, 2500)
def shop():           # 문 방울 딸랑
    return room(mix((bell(hz(91), .55), 0, .8), (bell(hz(95), .55), .11, .7), (bell(hz(91), .5), .24, .5), (wood(300, .1), .02, .3)), .2, .15, 5000)
def tax_office():     # 깃펜 사각, 동전 짤랑
    q = lambda d: band(d, 3000, 8500) * hump(d, .7) * (.6 + .4 * np.sin(2 * np.pi * 45 * T(d)))
    return mix((q(.11), 0, .42), (q(.13), .13, .45), (coin(3000), .33, .6), (coin(3400), .41, .5))
def graveyard():      # 낮은 종 한 번
    return room(mix((bell(hz(55), .75), .0, .8), (band(.8, 250, 750) * hump(.8, 1.2), 0, .25)), .3, .25, 2200)
def well():           # 도르래 삐걱, 퐁당
    return room(mix((creak(.18, 90, 150, 1500), 0, .4), (drop(280, .16), .26, 1), (splash(.22), .27, .4), (drop(520, .09), .42, .35)), .4, .4, 2200)
# 모험 · 밤
def hunters_guild():  # 칼집에서 스릉
    d = .28; k = np.linspace(0, 1, int(d * SR)); e = np.minimum((1 - k) * 12, 1)
    s = band(d, 2200, 9000) * k ** 1.2 * e
    r = modes(.6, [(2050, 1, .15), (3130, .7, .12), (4480, .5, .09), (6200, .3, .06)], .015)
    return room(mix((s, 0, .7), (sweep(d, 1500, 2050) * k ** 2 * e, 0, .15), (r, .24, .45)), .15, .15, 5000)
def training_yard():  # 목검 딱, 따닥
    c = lambda f, v: v * mix((wood(f, .12), 0, 1), (wood(f * 1.23, .12), .004, .7))
    return room(mix((c(620, .8), 0, 1), (c(700, .9), .22, 1), (c(760, 1), .32, 1)), .25, .16)
def portal():         # 마력이 우웅, 반짝
    d = .5; k = np.linspace(0, 1, int(d * SR)); e = np.minimum(k / .6, 1) ** 1.5 * np.minimum((1 - k) / .25, 1)
    h = sum(v * sweep(d, f, f * 1.5, 1.4, .01, 7) for f, v in ((130, 1), (196, .6), (262, .5), (393, .25)))
    return room(mix((h * e, 0, .5), *[(bell(hz(n), .45), .30 + i * .06, .3) for i, n in enumerate((81, 86, 93))]), .3, .3, 4500)
def gallows():        # 밧줄 끼익, 발판 덜컹
    return room(mix((creak(.28, 36, 50, 700), 0, .6), (wood(170, .2), .32, .9), (thud(80, .28), .32, 1)), .3, .25, 1800)
def donor_fountain(): # 심장이 쿵쿵
    return room(mix((drum(98, .24), 0, .8), (drum(86, .28), .19, .65), (drop(190, .16), .48, .6)), .35, .3, 1500)

SOUNDS = [smithy, carpenter, lumber_yard, sawmill, quarry, mine, brick_kiln, smelter, storehouse,
          herb_hut, bathhouse, tavern, shop, tax_office, graveyard, well,
          hunters_guild, training_yard, portal, gallows, donor_fountain]
SEED = {"sawmill": "sawmill_4", "herb_hut": "herb_hut_2", "tavern": "tavern_2", "carpenter": "carpenter_2", "lumber_yard": "lumber_yard_1", "quarry": "quarry_2", "storehouse": "storehouse_2"}  # 후보에서 고른 것: 고를 때 들은 소리 그대로
QUIETER = {"graveyard": -1}  # 원래 작은 소리는 조금 더 작게 (dB)


def loudness(x):
    """귀에 들리는 크기: 낮은 소리를 덜 셈 + 가장 큰 0.1초들의 평균"""
    f = np.fft.rfftfreq(len(x), 1 / SR)
    y = np.fft.irfft(np.fft.rfft(x) * (f ** 2 / (f ** 2 + 250 ** 2)), len(x))
    w = int(.1 * SR)
    p = np.convolve(y ** 2, np.ones(w) / w, "same")
    return np.sqrt(np.sort(p)[-len(p) // 3:].mean())

def finish(name, x):
    """크기 맞추기 → 튀는 곳만 눌러 담기 → 꼬리 자르기"""
    x = x - x.mean()
    x = x * (.105 * 10 ** (QUIETER.get(name, 0) / 20) / loudness(x))
    x = np.where(np.abs(x) > .6, np.sign(x) * (.6 + .3 * np.tanh((np.abs(x) - .6) / .3)), x)
    keep = np.nonzero(np.abs(x) > .004)[0]
    x = x[:keep[-1] + 1]
    x = x[:int(.95 * SR)]  # 아무리 길어도 0.95초 (여관 종소리 길이)
    n = min(len(x), int(.12 * SR))
    x[-n:] *= np.linspace(1, 0, n)
    return x


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "assets", "audio", "sfx")
    os.makedirs(out, exist_ok=True)
    for fn in SOUNDS:
        R = np.random.default_rng(zlib.crc32(SEED.get(fn.__name__, fn.__name__).encode()))
        x = finish(fn.__name__, fn())
        with wave.open(os.path.join(out, f"b_{fn.__name__}.wav"), "wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
            w.writeframes((x * 32767).astype("<i2").tobytes())
        print(f"{fn.__name__:15s} {len(x) / SR:.2f}s  peak {np.abs(x).max():.2f}  loud {loudness(x):.3f}")

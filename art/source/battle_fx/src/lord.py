"""영주 스킬 이펙트 그림 (C-227): 송곳니 · 군림 + 내보내기 (앞쪽은 lord_a.py, 본모습은 vamp.py).
실행: python lord.py [이름 ...]  → ../lord/이름.png (가로 한 줄) + frames.txt (이름 너비 높이 장수 가로기준 세로기준 장마다 ms)
그다음 pack.lua가 .aseprite로 묶고 게임 폴더로 내보냄."""
import os, sys
from lord_a import *
import vamp  # 본모습 (그림 함수가 FX에 저절로 들어감)


# ── 송곳니 ───────────────────────────────────
@fx(384, 72, 9, [35, 35, 45, 60, 60, 60, 70, 80, 90], 22, 36)
def stroke(f, i, n):
    """한 획: (0, 0) → (340, 0). 길이에 맞춰 가로로 줄여 씀"""
    a = [0, 0, 0, 0, .06, .2, .4, .6, .78][i]; b = [.4, .8, 1, 1, 1, 1, 1, 1, 1][i]; th = [5, 6.5, 7, 6.2, 5, 4, 3.2, 2.6, 2][i]
    path = lambda t: (-14 + 368 * t, -math.sin(math.pi * t) * 9 + 3)
    r = rnd(6); t = i / 8
    for k in range(70):
        u, vy, vx = r.random(), r.uniform(-20, 6), r.uniform(4, 22)
        if u > b or i == 0 or r.random() < t - .1: continue
        x, y = path(u); f.px(x + vx * t, y + vy * ease(t) + 34 * t * t, BLOOD[2 + k % 3 // 2], size=2 if k % 3 == 0 and t < .7 else 1)
    lay = [(1.4, BLOOD[1]), (1, BLOOD[3]), (.6, BLOOD[4])] + ([(.32, BLOOD[5])] if i < 6 else [])
    f.ribbon(path, th, a, b, lay, taper=.75, keep=[1, 1, 1, 1, 1, 1, .8, .55, .3][i], steps=420)
    if 1 <= i <= 6:
        for dy, s in ((-11, .1), (9, .3), (15, .5), (-17, .45)):
            f.ribbon(lambda t: (path(t)[0], path(t)[1] + dy * (1 - .3 * t)), 1.8, s + i * .05, clamp(s + .22 + i * .06), [(1.2, BLOOD[2]), (.6, BLOOD[4])])


def _bite(f, z, run):
    """송곳니 자국 둘. run = 흘러내린 길이"""
    for s in (-1, 1):
        x, y = s * 5.5 * z, s * 4.5 * z  # 목을 문 자리처럼 비스듬히 (나란하면 눈처럼 보임)
        l = y + run * (1 if s < 0 else .62)
        f.line(x, y, x, l, BLOOD[2], 3); f.line(x, y, x, l, BLOOD[3], 2); f.disc(x + .8, l, 2.2, BLOOD[3]); f.px(x, l - 1, BLOOD[5])
        f.disc(x, y, 3.1 * z, BLOOD[2]); f.disc(x, y, 2.3 * z, BLOOD[4]); f.disc(x + .3, y + .3, 1.3 * z, INK)


@fx(80, 72, 11, [50, 40, 60, 50, 50, 50, 60, 70, 70, 70, 80])
def mark(f, i, n):
    """피의 표식: 송곳니가 박히고, 흐른 피가 박쥐 날개 문장을 그림. 가운데 = 가슴"""
    k = [1, 1, 1, 1, 1, 1, 1, 1, .8, .5, .22][i]; g = Frame(80, 72)
    if i >= 3:  # 붓자국 날개: 가운데에서 바깥으로 그려짐
        t = clamp((i - 2) / 4)
        for s in (-1, 1):
            lay = [(1.35, BLOOD[0]), (1, BLOOD[2]), (.62, BLOOD[3])]
            g.ribbon(lambda u: (s * (4 + 30 * u), -8 - 13 * math.sin(math.pi * u * .8)), 3.6, 0, t, lay, taper=.55)
            for x0, y0, x1, y1, w in ((34, -14, 27, 8, 2.6), (24, -20, 18, 12, 2.6)):
                g.ribbon(lambda u: (s * (x0 + (x1 - x0) * u + 3 * math.sin(math.pi * u)), y0 + (y1 - y0) * u), w, 0, clamp(t * 1.6 - x0 / 60), lay, taper=.5)
    if i == 2: g.ring(0, 0, 13, 2.4, BLOOD[5]); g.ring(0, 0, 17, 1.2, BLOOD[4])
    if i >= 1: _bite(g, 1.15, clamp((i - 1) / 6) * 19)
    if i <= 1:  # 내리꽂히는 송곳니
        for s in (-1, 1):
            x, y = s * 6.3, s * 5 + (-18 if i == 0 else -4); g.poly([(x - 4, y - 18), (x + 4, y - 18), (x, y + 5)], BONE[2]); g.poly([(x - 4, y - 18), (x, y - 18), (x, y + 5)], BONE[3])
        g.outline(BLOOD[1])
    if k < 1: g.fade(k)
    f.over(g)


@fx(40, 32, 8, 110)
def mark_on(f, i, n):
    """표식이 붙은 동안 머리 위: 작은 날개 문장 + 송곳니 자국에서 떨어지는 피"""
    w = math.sin(math.tau * i / n)
    for s in (-1, 1):
        f.poly([(s * 4, -4), (s * 8, -10 - w), (s * 17, -9 - w * 2), (s * 15, -2 - w), (s * 11, -4), (s * 8, 1), (s * 6, -2)], BLOOD[2])
        f.line(s * 4, -5, s * 8, -10 - w, BLOOD[4]); f.line(s * 8, -10 - w, s * 17, -9 - w * 2, BLOOD[4])
    f.outline(BLOOD[0])
    for s in (-1, 1): f.disc(s * 3.4, 0, 2.6, BLOOD[4], sy=1.2); f.disc(s * 3.4 + .2, .3, 1.5, INK, sy=1.2)
    for s, ph in ((-1, 0), (1, .5)):
        u = (i / n + ph) % 1; x = s * 3.4; f.line(x, 3, x, 3 + min(u * 9, 5), BLOOD[3])
        if u > .4: f.px(x - .5, 4 + (u - .4) * 18, BLOOD[3 if u < .8 else 2], size=2)


@fx(88, 88, 10, 55)
def trail(f, i, n):
    """붉은 자국 켜짐: 손끝의 피가 휘돌아 고임"""
    t = i / 9; s = clamp(t * 1.5 - .5)
    for k in range(3):
        a0 = k * math.tau / 3 + t * 4.2
        f.ribbon(lambda u: pol(a0 - u * 2.6, 38 * (1 - .75 * ease(t)) * (1 - .35 * u) + 5, .8), 5.5 - 2 * t, 0, 1 - s * .6, [(1.35, BLOOD[1]), (1, BLOOD[2]), (.7, BLOOD[3]), (.35, BLOOD[4])], keep=1 if i < 7 else [.8, .5, .25][i - 7])
    if i >= 4:
        k = (i - 4) / 5; f.ring(0, 0, 8 + 30 * ease(k), 3 - 2 * k, BLOOD[4], keep=1 - k * .75, sy=.7)
    r = rnd(7)
    for k in range(14):
        a, d = r.uniform(0, math.tau), r.uniform(20, 40); u = clamp(t * 1.6 - r.random() * .5)
        x, y = pol(a + t, d * (1 - u) + 4, .8)
        if 0 < u < 1: drop(f, x, y)


@fx(72, 48, 8, 120)
def stain(f, i, n):
    """붉은 자국이 남은 바닥 (반복)"""
    r = rnd(8); w = math.tau * i / n
    blobs = [(r.uniform(-20, 20), r.uniform(-7, 9), r.uniform(6, 11)) for _ in range(9)]
    for x, y, q in blobs: f.disc(x, y, q + 1.2 + .5 * math.sin(w + x), BLOOD[2], sy=.55)
    for x, y, q in blobs: f.disc(x, y, q, BLOOD[1], sy=.55)
    for x, y, q in blobs: f.disc(x, y + .5, q - 2.5, BLOOD[0], sy=.55)
    f.a[f.a[..., 3] > 0, 3] = 215
    for k in range(5):
        u = (i / n + k * .2) % 1; x = -22 + k * 11 + math.sin(u * 5 + k) * 2
        if u < .85: f.px(x, 2 - u * 22, BLOOD[4 if u < .4 else 3], size=2 if u < .45 else 1)


FANG_U = [(-34, 9), (-26, 13), (-17, 27), (-7, 12), (0, 11), (7, 12), (17, 27), (26, 13), (34, 9)]


def _jaw(f, y, up, k):
    g = Frame(f.w, f.h, f.cx, f.cy); s = 1 if up else -1
    root = lambda x: y + s * abs(x / 42) ** 2.2 * 13   # 가장자리가 안쪽으로 굽음
    for x, l in FANG_U:
        if not up: x, l = x * .9, l * .72
        w = 5.4 if l > 15 else 4.2; b = root(x)
        g.poly([(x - w, b), (x, b + s * l), (x + w, b)], BONE[2])
        g.poly([(x - w, b), (x - .5, b + s * l), (x + w * .1, b)], BONE[3])
        g.poly([(x + w * .5, b), (x + .5, b + s * l * .8), (x + w, b)], BONE[1])
    for x in range(-42, 43):  # 잇몸
        b = root(x); h = 7 * (1 - abs(x / 43) ** 3) + 2
        for j in range(int(h)):
            g.px(x, b - s * j + s * (2 if x % 9 < 5 else 1), BLOOD[3 if j < 2 else (2 if j < 5 else 1)])
    g.outline(BLOOD[0])
    if k < 1: g.fade(k)
    f.over(g)


@fx(112, 128, 13, [50, 50, 60, 70, 35, 90, 80, 70, 60, 60, 60, 70, 80])
def fang(f, i, n):
    """남김없이: 커다란 송곳니가 물고 빨아들임. 가운데 = 가슴"""
    gap = [40, 44, 47, 48, 14, 6, 7, 8, 10, 14, 0, 0, 0][i]; k = [.3, .6, .9, 1, 1, 1, 1, 1, .7, .35, 0, 0, 0][i]
    if i in (4, 5):
        for q in range(12):
            a = q / 12 * math.tau + .13; x, y = pol(a, 46 + (q % 2) * 7); s = pol(a + math.pi / 2, 5)
            f.poly([(-s[0], -s[1]), (x, y), s], BLOOD[4 if i == 4 else 3])
        f.disc(0, 0, 26 if i == 4 else 20, BLOOD[5] if i == 4 else BLOOD[4])
    if k:
        _jaw(f, -gap - 6, True, k); _jaw(f, gap + 6, False, k)
    if i >= 5:
        r = rnd(9); t = (i - 5) / 7
        for q in range(34):
            a, d = r.uniform(0, math.tau), r.uniform(20, 52); x, y = pol(a, d * ease(t * 1.3), .9); y += 20 * t * t
            if r.random() > t - .15:
                if q % 4 == 0: drop(f, x, y)
                else: f.px(x, y, BLOOD[2 + q % 2], size=2 if q % 3 == 0 else 1)
        for s in (-1, 1):  # 빨려 올라가는 피
            f.ribbon(lambda u: (s * 20 * math.sin(u * 5.5 + t * 5) * (1 - u * .8), 14 - u * 72), 4 - 2 * t, t * .7, clamp(.25 + t * 1.1), [(1.3, BLOOD[1]), (1, BLOOD[3]), (.45, BLOOD[4])], keep=1.1 - t * .7)


# ── 군림 (발 = (0, 0)) ─────────────────────────
@fx(80, 120, 14, [50, 50, 50, 50, 60, 70, 70, 70, 70, 70, 70, 70, 80, 90], 40, 108)
def bless(f, i, n):
    """피의 가호: 핏방울이 떨어져 고리가 되고 방패 문장이 떠오름"""
    if i < 4:
        y = [-92, -72, -42, -10][i]
        f.ribbon(lambda u: (0, y - 14 * (1 - u)), 2.6, 0, 1, [(1, BLOOD[2]), (.5, BLOOD[4])]); drop(f, 0, y, True)
    if i >= 3:
        t = (i - 3) / 10; r = 8 + 26 * ease(t * 1.6); k = clamp(1.5 - t * 1.4)
        f.ring(0, 0, r + 1, 5, BLOOD[2], sy=.36, keep=k); f.ring(0, 0, r, 2.6, GOLD[3], sy=.36, keep=k)
        rd = rnd(10)
        for q in range(20):  # 솟는 빛줄기
            a = rd.uniform(0, math.tau); x, y = pol(a, r, .36); h = rd.uniform(20, 78) * clamp(t * 2.4); l = rd.uniform(4, 13)
            if t < .95 and rd.random() > t - .3:
                f.line(x, y - h, x, y - h - l, GOLD[3] if q % 2 else BLOOD[3]); f.px(x, y - h - l, GOLD[5])
    if 5 <= i <= 12:
        g = Frame(f.w, f.h, f.cx, f.cy); t = (i - 5) / 7; y = -52 - 10 * ease(t); q = [.55, 1.12, 1, 1, 1, 1, 1, 1][i - 5]
        sh = lambda s: [(px * s * q, py * s * q + y) for px, py in ((-13, -14), (0, -17), (13, -14), (13, 1), (8, 9), (0, 16), (-8, 9), (-13, 1))]
        g.poly(sh(1), GOLD[2]); g.poly([(px - 1, py - 1) for px, py in sh(.95)], GOLD[4]); g.poly(sh(.8), BLOOD[1]); g.poly([p for p in sh(.8) if p[0] <= .1], BLOOD[2])
        if q >= 1:
            g.stamp(["....x....", "....x....", "...xxx...", "..xhxxx..", ".xhxxxxx.", ".xhxxxxd.", ".xxxxxdd.", "..xxddd..", "...ddd..."], 0, y - 1, {"x": BLOOD[4], "h": BLOOD[5], "d": BLOOD[3]})
        if i == 6: g.poly(sh(1), GOLD[4])
        g.outline()
        if i >= 10: g.fade([.75, .5, .25][i - 10])
        f.over(g)
        if i == 7: star(f, 12, y - 15, 6, GOLD[4], GOLD[5])


@fx(56, 96, 8, 90, 28, 84)
def bless_on(f, i, n):
    """가호가 이어지는 동안 (반복): 오르는 금빛 · 핏빛 알갱이"""
    f.ring(0, 0, 19, 2, BLOOD[3], sy=.36, keep=.7, gap=lambda a: np.mod(a + math.tau / 6 * i / n, math.tau / 6) > .4)
    for k in range(9):
        u = (i / n + k * .37) % 1; a = k * 2.4; x, y = pol(a, 19, .36); y -= u * 66; c = GOLD if k % 3 else BLOOD
        if u < .9:
            f.px(x, y, c[4]); f.px(x, y + 1, c[3]); f.px(x, y + 2, c[2] if u < .6 else c[3])
        if u < .3:
            f.px(x + 1, y, c[4]); f.px(x + 1, y + 1, c[3])


@fx(208, 104, 15, [50, 50, 50, 50, 60, 90, 90, 60, 90, 90, 80, 60, 60, 60, 70])
def dread(f, i, n):
    """돌아보지 마: 밤하늘에 거대한 눈이 뜸"""
    o = [.04, .12, .35, .75, 1.08, 1, 1, .96, 1, 1, .9, .55, .25, .1, .03][i]; g = Frame(208, 104)
    W, H = 84, 34 * o
    up = [(-W + 2 * W * t, -H * math.sin(math.pi * t) ** .8) for t in np.linspace(0, .9999, 60)]
    dn = [(W - 2 * W * t, H * .8 * math.sin(math.pi * t) ** .9) for t in np.linspace(0, .9999, 60)]
    if 4 <= i <= 9:  # 뒤의 붉은 살
        for q in range(22):
            a = q / 22 * math.tau; l = 1.18 + .14 * ((q + i) % 2); s = pol(a + math.pi / 2, 3)
            x, y = math.cos(a) * W * .8, math.sin(a) * 30
            f.poly([(x - s[0], y - s[1]), (math.cos(a) * W * l, math.sin(a) * 41 * l), (x + s[0], y + s[1])], BLOOD[1 + q % 2])
    lid = lambda d: [(x, y - d) for x, y in up] + [(x, y + d) for x, y in dn]
    g.poly(lid(5), INK); g.poly(lid(3), BLOOD[1]); g.poly(lid(1.2), BLOOD[2])
    im = Image.new("1", (208, 104)); ImageDraw.Draw(im).polygon([(x + 104, y + 52) for x, y in up + dn], fill=1); m = np.array(im)
    e = Frame(208, 104); e.put(np.ones((104, 208), bool), BLOOD[0]); e.disc(0, 4, 66, rgb("33060e"), sy=.5); e.disc(0, 4, 50, BLOOD[1], sy=.55)
    r = rnd(11)
    for q in range(6):  # 핏줄
        s = -1 if q % 2 else 1; y0 = r.uniform(-14, 14)
        e.ribbon(lambda t: (s * (80 - 46 * t), y0 * (1 - .4 * t) + math.sin(t * 7 + q * 2) * 2.4), .8, 0, r.uniform(.5, .95), [(1, BLOOD[2])], steps=70)
    e.disc(0, 0, 31, BLOOD[2]); e.disc(0, 0, 29, INK); e.disc(0, 0, 27, BLOOD[2]); e.disc(0, 0, 23, BLOOD[3])
    for q in range(28):
        a = q / 28 * math.tau; e.line(*pol(a, 11), *pol(a, 22 if q % 2 else 26), BLOOD[4 if q % 2 else 2])
    e.ring(0, 0, 11, 2, BLOOD[5]); w = 7.5 if i < 5 else 3.6
    e.poly([(-w, 0), (0, -26), (w, 0), (0, 26)], INK); e.disc(-9, -11, 2.6, BLOOD[5]); e.disc(9, 9, 1.4, BLOOD[4])
    g.a[m] = e.a[m]
    sh = np.zeros_like(m); sh[4:] = ~m[:-4]; g.a[m & sh] = (*BLOOD[1], 255)  # 눈꺼풀 그늘
    for q in range(9):  # 속눈썹
        t = .1 + q * .1; x, y = -W + 2 * W * t, -H * math.sin(math.pi * t) ** .8 - 3
        g.poly([(x - 3, y + 1), (x + (t - .5) * 26, y - 12 * clamp(o)), (x + 3, y + 1)], BLOOD[0]); g.line(x, y, x + (t - .5) * 22, y - 9 * clamp(o), BLOOD[2])
    f.over(g)
    if i == 5: star(f, -9, -11, 12, BLOOD[4], BLOOD[5])
    if i >= 12: f.fade([.8, .55, .3][i - 12])


def _hands(f, i, up, w):
    """그림자 손 넷이 발밑에서 솟아 붙듦"""
    q0 = 27 * clamp(up * 1.4)
    f.disc(0, 3, q0, BLOOD[0], sy=.26); f.ring(0, 3, q0, 1.5, BLOOD[3], sy=.26, keep=.7)
    g = Frame(f.w, f.h, f.cx, f.cy)
    for k, (x0, h, s) in enumerate(((-25, 27, 1), (-13, 42, 1), (14, 38, -1), (26, 24, -1))):
        h *= up; sway = math.sin(w + k * 1.6) * 1.6
        if h < 3: continue
        path = lambda t: (x0 + sway * t - s * 3 * math.sin(math.pi * t), 4 - h * t)
        for j in range(40):
            t = j / 39; x, y = path(t); g.disc(x, y, 3.2 - 1.7 * math.sin(math.pi * t * .9) , INK)
        x, y = path(1); g.disc(x, y - 1, 3.4, INK)
        for a0, l in ((-2.5, 7), (-1.75, 11), (-1.05, 12), (-.35, 10), (.45, 7)):  # 안쪽으로 굽은 손톱 다섯
            a = a0 if s > 0 else math.pi - a0
            for j in range(14):
                u = j / 13; b = a + s * u * u * .9
                g.disc(x + math.cos(b) * l * u, y - 1 + math.sin(b) * l * u, 1.5 * (1 - u) + .55, INK)
    g.outline(BLOOD[3]); f.over(g)


@fx(72, 72, 6, 50, 36, 60)
def grip(f, i, n): _hands(f, i, [.2, .5, .85, 1.12, 1.05, 1][i], 0)


@fx(72, 72, 8, 110, 36, 60)
def grip_on(f, i, n): _hands(f, i, 1, math.tau * i / n)


@fx(72, 72, 5, 60, 36, 60)
def grip_off(f, i, n): _hands(f, i, [.85, .6, .4, .2, .08][i], 0)


def _red_moon(f, i, k, n=8):
    R = 38
    g = Frame(f.w, f.h, f.cx, f.cy); g.disc(0, 0, R + 1, BLOOD[0]); g.disc(0, 0, R, BLOOD[2]); g.disc(-3, -3, R - 5, BLOOD[3]); g.put((g.X + 9) ** 2 + (g.Y + 10) ** 2 <= 20 ** 2, BLOOD[4])
    for x, y, q in ((12, 9, 8), (-14, 14, 6), (4, -20, 5), (22, -10, 4), (-5, 0, 4), (-22, -4, 3), (0, 26, 4)):
        g.disc(x, y, q, BLOOD[2]); g.disc(x + 1, y + 1, q - 1.5, BLOOD[1])
    m = g.X ** 2 + g.Y ** 2 <= R * R; g.a[m & ((g.X + 5) ** 2 + (g.Y + 5) ** 2 > (R + 1) ** 2)] = (*BLOOD[1], 255)
    for q, x in enumerate((-20, -7, 6, 19)):  # 흘러내리는 피
        y0 = math.sqrt(R * R - x * x) - 1; l = max((6 + 9 * ((q * 37) % 5) / 4) * k + 3 * math.sin(math.tau * i / n + q * 1.7) * k, 0)
        g.line(x, y0, x, y0 + l, BLOOD[3], 2); g.disc(x + .5, y0 + l, 2, BLOOD[3]); g.px(x, y0 + l - 1, BLOOD[5])
    f.over(g)
    for q, (d, a) in enumerate(((4, 120), (8, 80), (13, 48))): f.disc(0, 0, R + d + math.sin(math.tau * i / n + q) * 1.2, BLOOD[3 if q == 0 else 2], a)


@fx(128, 144, 10, 70, 64, 64)
def frenzy(f, i, n):
    """붉은 달이 뜸: 검은 원에 피가 아래에서부터 차오름"""
    _red_moon(f, i, clamp((i - 4) / 5))
    if i < 7:
        y = 40 - 82 * ease((i + 1) / 7); wave = y + np.sin(f.X * .18 + i * 1.3) * 3; m = (f.X ** 2 + f.Y ** 2 <= 39 ** 2)
        f.a[(f.Y < wave) & ~m] = 0; f.a[(f.Y < wave) & m] = (*BLOOD[0], 255); f.a[(np.abs(f.Y - wave) < 1.2) & m] = (*BLOOD[5], 255)
        f.ring(0, 0, 38.5, 1.6, BLOOD[2])
    if i in (7, 8): f.ring(0, 0, 50 + (i - 7) * 7, 3 - (i - 7), BLOOD[4], keep=1 if i == 7 else .6)


@fx(160, 200, 13, 65, 80, 72)
def frenzy_off(f, i, n):
    """붉은 달이 짐: 조각이 박쥐로 날아가고 나머지는 핏방울로 쏟아짐"""
    g = Frame(160, 200, 80, 72); _red_moon(g, i, 1); t = (i + 1) / 13
    scatter(f, g, t, rnd(41), 15, BLOOD, fall=90)


@fx(128, 144, 8, 130, 64, 64)
def frenzy_on(f, i, n): _red_moon(f, i, 1)


@fx(72, 112, 8, 80, 36, 98)
def rage_on(f, i, n):
    """붉은 밤 동안 동료 뒤의 핏빛 불길 (반복)"""
    for c, q in ((BLOOD[1], 1), (BLOOD[2], .74), (BLOOD[3], .45)):
        for k in range(11):
            u = k / 10 * 2 - 1; x = u * 25; s = math.sin(math.tau * (i + k * 5 % 8) / n)
            h = 80 * (1 - u * u * .55) * (.78 + .2 * s) * q; w = 7.5 * (q + .2)
            f.poly([(x - w, 6), (x - w * .9, -h * .5), (x + 3 * s, -h), (x + w * .9, -h * .5), (x + w, 6)], c)
    f.a[f.Y > 5 * np.sqrt(np.clip(1 - (f.X / 32) ** 2, 0, 1))] = 0
    m = f.a[..., 3] > 0; f.a[m, 3] = 150; f.a[m & (f.B > .82)] = 0
    for k in range(7):
        t = (i / n + k * .29) % 1; f.px(-24 + k * 8 + math.sin(t * 6 + k) * 3, -30 - t * 60, BLOOD[4], size=2 if t < .5 else 1)


def _cup(f, y, fill, k=1.0):
    g = Frame(f.w, f.h, f.cx, f.cy)
    g.poly([(-14, y - 15), (13, y - 15), (11, y - 4), (5, y + 2), (-6, y + 2), (-12, y - 4)], GOLD[2]); g.poly([(-13, y - 14), (0, y - 14), (-1, y + 1), (-5, y + 1), (-11, y - 4)], GOLD[3])
    g.line(-11, y - 12, -8, y - 4, GOLD[5], 2)
    g.poly([(-2, y + 2), (1, y + 2), (1, y + 11), (-2, y + 11)], GOLD[2]); g.line(-2, y + 2, -2, y + 11, GOLD[4]); g.disc(-.5, y + 6, 3, GOLD[3], sy=.7)
    g.poly([(-9, y + 14), (-6, y + 11), (5, y + 11), (8, y + 14)], GOLD[2]); g.line(-8, y + 13, 1, y + 13, GOLD[4])
    g.disc(-.5, y - 15, 14, GOLD[1], sy=.27); g.ring(-.5, y - 15, 13.4, 1.6, GOLD[4], sy=.27)
    if fill > 0:
        g.disc(-.5, y - 14.5, 11.5 * fill, BLOOD[3], sy=.26); g.disc(-3, y - 15, 5 * fill, BLOOD[4], sy=.24)
    g.disc(4.5, y - 6, 2.5, BLOOD[3]); g.px(4, y - 8, BLOOD[5])
    g.outline()
    if k < 1: g.fade(k)
    f.over(g)


@fx(80, 136, 16, [50, 50, 50, 60, 60, 60, 60, 60, 60, 60, 60, 80, 80, 60, 60, 70], 40, 124)
def oath(f, i, n):
    """서약의 잔: 동료의 가슴에서 피가 올라 잔을 채움"""
    y = -98 + 6 * (1 - ease(i / 4)); fill = clamp((i - 4) / 6)
    if 2 <= i <= 11:
        t = (i - 2) / 9
        for q, s in enumerate((-1, 1, .3)):
            def path(u): return (s * 24 * math.sin(math.pi * u) * (1 - .2 * u), -34 - (62 + 14 * math.sin(math.pi * u)) * u)
            f.ribbon(path, 4 - q * .7, clamp(t * 1.7 - .75 - q * .06), clamp(t * 2 - q * .12), [(1.35, BLOOD[1]), (1, BLOOD[3]), (.5, BLOOD[4])], taper=.5)
        f.ring(0, -36, 7 + (i % 3) * 3, 1.6, BLOOD[4], keep=.75)
    if i < 14: _cup(f, y, fill, [.35, .7, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, .8, .4][i])
    if i in (10, 11): star(f, -10, y - 14, 9 - (i - 10) * 4, GOLD[4], GOLD[5])
    if i >= 11:
        r = rnd(13); t = (i - 11) / 4
        for q in range(16):
            a, d = r.uniform(0, math.tau), r.uniform(12, 32); x, yy = pol(a, 6 + d * ease(t), .8)
            if r.random() > t - .2: f.px(x, yy + y - 8, GOLD[4 if q % 2 else 3], size=1 + (t < .5))


@fx(16, 20, 4, 70)
def blood_fly(f, i, n):
    """영주에게 날아가는 핏방울"""
    for k in range(3): f.px(-1 + (i + k) % 2, 5 + k * 2 - i % 2, BLOOD[2 if k else 3], size=2 if k == 0 else 1)
    g = Frame(16, 20); drop(g, 0, 0, True); g.outline(BLOOD[0]); f.over(g)


if __name__ == "__main__":
    export(FX, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lord"), sys.argv[1:])

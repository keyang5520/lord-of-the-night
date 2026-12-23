"""동료 재주 이펙트 그림 (C-227 ②): 브람 · 브란 · 세라 · 카스 · 엘린 + 화살. 실행: python party.py [이름 ...] → ../party/*.png + frames.txt. 그다음 pack.lua"""
import os, sys
from kit import *
import lord_a

FX = {}
IRON = ramp("0f0e14", "2e2e3a", "5c5f70", "989daf", "d4d9e6", "ffffff")
EARTH = ramp("1a110a", "3f2c1a", "6d4f2e", "a37c4a", "d3b27c", "f3e2bc")
FUR = ramp("06140f", "123a2c", "237a58", "4cc08a", "a6f2cc", "f0fff8")
STEEL = ramp("0a1022", "1c2e5a", "3558a4", "6b95dc", "b2d0fa", "f2f9ff")
TEAL = ramp("04181a", "0d3f44", "1b7f7a", "4cc4b0", "a2f2de", "f0fffb")
NIGHT = ramp("0c0a16", "241d3c", "473a70", "7d68b4", "b8a6e6", "f0eaff")
IVORY = ramp("2a2014", "6c5836", "b39b66", "e6d49e", "fbf2d0", "ffffff")
FIRE = ramp("2a0a06", "7a1c0c", "d0481a", "f79a30", "ffdc70", "fffbe0")
rnd = lambda k=0: random.Random(327 + k)


def fx(w, h, n, ms, cx=None, cy=None):
    def deco(fn): FX[fn.__name__] = (fn, w, h, n, ms if isinstance(ms, list) else [ms] * n, cx, cy); return fn
    return deco


# ── 화살 · 맞는 순간 ────────────────────────────
def _arrow(f, i, wood, tip, tail):
    """오른쪽으로 나는 화살. (0, 0) = 촉"""
    for q, l in enumerate((30, 22, 38)): f.ribbon(lambda u: (-22 - l * u, (q - 1) * 1.6 + math.sin(u * 6 + i * 2 + q)), 1.1, 0, 1, [(1, tail[2 + (q == 0)])], taper=.8, steps=30)
    f.line(-24, 0, -4, 0, wood[0], 3); f.line(-24, 0, -4, 0, wood[3]); f.poly([(-6, -2), (0, 0), (-6, 3)], tip[4]); f.px(-2, 0, tip[5])
    for d in (-1, 1): f.poly([(-25, 0), (-29, d * 3), (-24, d * 3), (-20, 0)], tail[4])


@fx(72, 13, 3, 40, 66, 6)
def arrow(f, i, n): _arrow(f, i, EARTH, IRON, IRON)
@fx(72, 13, 3, 40, 66, 6)
def arrow_teal(f, i, n): _arrow(f, i, EARTH, TEAL, TEAL)
@fx(72, 13, 3, 40, 66, 6)
def arrow_foe(f, i, n): _arrow(f, i, EARTH, IRON, FIRE)


@fx(24, 24, 4, 60)
def ember(f, i, n):
    """엘린의 향로에서 튀는 금빛 불티"""
    a = i * .8; f.disc(0, 0, 4.4, IVORY[1]); f.disc(0, 0, 3.2, IVORY[3]); f.disc(-.5, -.5, 1.8, IVORY[5])
    for q in range(3): x, y = pol(a + q * 2.1, 7); f.px(x, y, IVORY[4])


@fx(44, 44, 5, [35, 40, 50, 60, 70])
def pierce(f, i, n):
    """화살 · 칼이 닿은 불꽃"""
    t = i / 4
    if i < 3:
        for q in range(7):
            a = q / 7 * math.tau + .4; s = pol(a + math.pi / 2, 1.8 - i * .5); l = (17 if q % 2 else 11) * (1 - i * .15); x, y = pol(a, 3); f.poly([(x - s[0], y - s[1]), pol(a, l), (x + s[0], y + s[1])], IRON[5 - i])
        f.disc(0, 0, 4 - i, IRON[5])
    r = rnd(1)
    for k in range(12):
        a, d = r.uniform(-1.6, 1.6), r.uniform(8, 20); x, y = math.cos(a) * d * ease(t), math.sin(a) * d * ease(t) + 14 * t * t
        if i and r.random() > t - .3: f.px(x, y, BLOOD[3 if k % 2 else 2], size=2 if k % 3 == 0 and i < 3 else 1)


# ── 브람: 덫 ─────────────────────────────────
def _trap(f, open_, y=0, glint=-1):
    """톱니 덫. open_ = 벌어진 정도 (1 누움 · 0 다물림)"""
    up = (1 - open_) * 15
    f.disc(0, y + 1, 17, IRON[0], sy=.38); f.ring(0, y + 1, 15.5, 2.6, IRON[1], sy=.38); f.disc(0, y + 1, 5, IRON[1], sy=.45); f.disc(0, y, 3.6, EARTH[3], sy=.45)
    g = Frame(f.w, f.h, f.cx, f.cy)
    for s in (-1, 1):  # 뒤 턱 · 앞 턱
        arc = lambda u: (math.cos(math.pi * u) * 15.5, y + s * math.sin(math.pi * u) * 6 * open_ - math.sin(math.pi * u) * up * .8 + (1 - open_) * s * 1.6)
        for q in range(9):
            u = (q + .5 + (.5 if s > 0 and open_ < .5 else 0)) / 9.5; x, yy = arc(u); l = 6.5 if open_ < .5 else 5
            tx, ty = (x * .72, yy - s * 1.6 * open_ - l) if open_ > .5 else (x * .92, yy + (-s) * l)  # 다물리면 위아래 톱니가 엇갈려 맞물림
            g.poly([(x - 1.9, yy), (tx, ty), (x + 1.9, yy)], IRON[5 if s < 0 else 4])
        for q in range(40): x, yy = arc(q / 39); g.disc(x, yy, 1.5, IRON[2 if s < 0 else 3]); g.px(x, yy - 1, IRON[4])
    g.outline(IRON[0]); f.over(g)
    if glint >= 0: x, yy = pol(-2.6 + glint * .9, 15, .38); star(f, x, y + yy - 3, 4, IRON[4], IRON[5])


def _dust(f, t, w=22, cols=EARTH, seed=2, y=2):
    r = rnd(seed)
    for k in range(9):
        s = -1 if k % 2 else 1; d = r.uniform(.4, 1) * w; q = r.uniform(2, 4.4) * (1 - t) + .4; x = s * (6 + d * ease(t)); yy = y - r.uniform(1, 9) * ease(t)
        if q > .9: f.disc(x, yy, q, cols[2]); f.disc(x - .5, yy - .6, q - 1, cols[3])


@fx(20, 20, 4, 45)
def trap_fly(f, i, n):
    a = i * math.pi / 4; f.ring(0, 0, 6, 2.2, IRON[3])
    for q in range(6): x, y = pol(a + q * math.pi / 3, 8); f.disc(x, y, 1.2, IRON[4])
    f.outline(IRON[0])


@fx(64, 40, 8, [40, 45, 50, 60, 50, 60, 70, 80], 32, 26)
def trap_set(f, i, n):
    if i == 0: f.poly([(-5, -20), (5, -20), (4, -6), (-4, -6)], IRON[2]); return
    _dust(f, i / 7); _trap(f, [0, 0, .25, .7, 1.15, 1, 1, 1][i], glint=1 if i in (4, 5) else -1)


@fx(48, 32, 8, 150, 24, 20)
def trap_on(f, i, n): _trap(f, 1, glint=i if i < 3 else -1)


@fx(80, 64, 9, [30, 40, 60, 60, 60, 60, 70, 80, 90], 40, 46)
def trap_snap(f, i, n):
    """밟음: 톱니가 위로 다물림"""
    if i < 7: _trap(f, [.7, .2, -.15, .05, 0, 0, 0][i])
    if 1 <= i <= 3:
        for q in range(9):
            a = -math.pi * (q + .5) / 9; l = (30 if q % 2 else 20) * (1.1 - .15 * i); s = pol(a + math.pi / 2, 2); x, y = pol(a, 9); f.poly([(x - s[0], y - 8 - s[1]), (math.cos(a) * l, -8 + math.sin(a) * l), (x + s[0], y - 8 + s[1])], IRON[5 if i == 1 else 4])
    _dust(f, i / 8, 26); r = rnd(3); t = i / 8
    for k in range(14):
        a, d = r.uniform(-2.8, -.3), r.uniform(12, 30); x, y = math.cos(a) * d * ease(t), -8 + math.sin(a) * d * ease(t) + 34 * t * t
        if i and t < .85: f.px(x, y, BLOOD[3 if k % 2 else 2], size=2 if k % 3 == 0 and t < .6 else 1)


@fx(48, 36, 6, 130, 24, 24)
def trap_hold(f, i, n):
    """발 묶인 동안: 다물린 톱니가 덜컹거림"""
    _trap(f, .05 if i % 3 else -.05, y=0 if i % 3 else -1)
    for q in range(4): f.disc(15 + q * 3.4, 3 + math.sin(q + i) * .8, 1.6, IRON[1]); f.disc(15 + q * 3.4, 3 + math.sin(q + i) * .8, .8, IRON[3])


_WOLF = None
@fx(192, 104, 11, [50, 50, 55, 60, 60, 70, 70, 70, 70, 80, 90], 124, 92)
def trap_wolf(f, i, n):
    """길들인 이빨: 숲빛 늑대 혼이 튀어나와 물고 늘어짐. (0, 0) = 적의 발"""
    global _WOLF
    if _WOLF is None: _WOLF = np.asarray(Image.open(os.path.join(HERE, "..", "..", "battle_dot", "enemy_night", "wolf_sheet.png")).convert("RGBA"))
    k = [8, 9, 11, 12, 12, 13, 13, 14, 14, 15, 15][i]; dx = [-26, -20, -10, 0, 1, 0, -2, -4, -6, -8, -10][i]
    a = _WOLF[:116, k * 144:k * 144 + 144]; ys, xs = np.nonzero(a[..., 3] > 127); lum = a[ys, xs, :3] @ np.array([.3, .59, .11])
    g = Frame(f.w, f.h, f.cx, f.cy)
    for y, x, l in zip(ys, xs, lum):
        X, Y = x - 104 + dx, y - 108; j, q = math.floor(Y + f.cy), math.floor(X + f.cx)
        if 0 <= j < f.h and 0 <= q < f.w: g.a[j, q] = (*FUR[1 + min(int(l / 38), 4)], 255)
    keep = [.45, .8, 1, 1, 1, 1, 1, 1, .8, .5, .22][i]
    if keep < 1: g.fade(keep)
    g.outline(FUR[0]); f.over(g)
    if i in (3, 4): star(f, 2, -28, 12 - (i - 3) * 5, FUR[4], FUR[5])
    for q in range(6): u = (i / 11 + q * .17) % 1; f.px(-60 + q * 13 + dx, -6 - u * 40, FUR[4 if u < .5 else 3], size=2 if u < .4 else 1)


@fx(144, 128, 12, [35, 40, 50, 60, 60, 60, 70, 70, 80, 80, 90, 100], 72, 84)
def trap_blast(f, i, n):
    """터지는 덫: 불덩이 → 검은 연기 + 쇳조각"""
    t = i / 11; r = rnd(4)
    if i == 0: f.disc(0, -8, 18, FIRE[5]); star(f, 0, -8, 40, FIRE[4], FIRE[5]); return
    balls = [(r.uniform(-1, 1) * 30, r.uniform(-1, .5) * 24, r.uniform(9, 17)) for _ in range(12)]; g = Frame(f.w, f.h, f.cx, f.cy)
    grow = ease(t * 2.2); cool = clamp((i - 3) / 6)
    cols = [FIRE[1], FIRE[2], FIRE[3], FIRE[4]] if i < 4 else ([FIRE[0], FIRE[1], FIRE[2], FIRE[3]] if i < 6 else [IRON[0], IRON[1], IRON[1], IRON[2]])
    for lay, c in enumerate(cols):
        for x, y, q in balls:
            z = q * (1 + .4 * grow) - lay * 3.6 - cool * 2
            if z > .8: g.disc(x * grow - lay * .6, -12 + y * grow - 34 * cool * (.5 + q / 20) - lay * 1.2, z, c)
    if i > 6: g.fade([.85, .65, .42, .24, .1][i - 7])
    f.over(g)
    if i < 4: f.ring(0, 0, 20 + 34 * grow, 4 - i, FIRE[5 - i], sy=.34)
    for k in range(16):
        a, sp = r.uniform(-3.0, -.1), r.uniform(34, 70); x, y = math.cos(a) * sp * ease(t * 1.4), -8 + math.sin(a) * sp * ease(t * 1.4) + 80 * t * t
        if t < .8: f.px(x, y, (IRON if k % 3 == 0 else FIRE)[4 - int(t * 3)], size=3 if k % 4 == 0 and t < .5 else 2 if t < .6 else 1)


# ── 브란: 끌어내기 ────────────────────────────────
def _shield(f, x, y, z, cols=STEEL, alpha=255):
    sh = lambda s: [(x + a * z * s, y + b * z * s) for a, b in ((-10, -11), (0, -14), (10, -11), (10, 2), (6, 9), (0, 14), (-6, 9), (-10, 2))]
    f.poly(sh(1.12), cols[0], alpha); f.poly(sh(1), cols[3], alpha); f.poly([p for p in sh(1) if p[0] >= x - .1], cols[2], alpha); f.poly(sh(.74), cols[1], alpha)
    f.poly([(x - 1.6 * z, y - 9 * z), (x + 1.6 * z, y - 9 * z), (x + 1.6 * z, y + 9 * z), (x - 1.6 * z, y + 9 * z)], cols[4], alpha); f.poly([(x - 6 * z, y - 4 * z), (x + 6 * z, y - 4 * z), (x + 6 * z, y - z), (x - 6 * z, y - z)], cols[4], alpha)


@fx(176, 160, 12, [50, 50, 60, 60, 60, 60, 60, 60, 60, 70, 80, 90], 56, 116)
def roar(f, i, n):
    """브란의 도발: 방패 문장이 번쩍이고 앞으로 외침이 퍼짐. 발 = (0, 0), 오른쪽"""
    for q in range(4):
        t = (i - 1 - q * 1.3) / 6
        if 0 <= t <= 1:
            r = 18 + 86 * ease(t); f.ribbon(lambda u: (8 + math.cos(-.75 + 1.5 * u) * r, -42 + math.sin(-.75 + 1.5 * u) * r * .8), 4.6 * (1 - t) + 1, 0, 1, [(1.4, STEEL[1]), (1, STEEL[3]), (.5, STEEL[5] if t < .5 else STEEL[4])], taper=.6, keep=1.15 - t * .7)
    if i < 9:
        g = Frame(f.w, f.h, f.cx, f.cy); z = [.6, 1.7, 1.45, 1.35, 1.3, 1.3, 1.3, 1.3, 1.3][i]; _shield(g, 0, -46, z)
        if i == 1: g.a[g.a[..., 3] > 0] = (*STEEL[5], 255)
        if i > 6: g.fade([.6, .28][i - 7])
        f.over(g)
    f.ring(0, 0, 14 + 40 * ease(i / 8), 3 - 2 * i / 11, STEEL[3], sy=.3, keep=1.1 - i / 11)
    if i in (1, 2): star(f, 10, -62, 13 - i * 3, STEEL[4], STEEL[5])


@fx(84, 112, 8, 100, 42, 98)
def guard_on(f, i, n):
    """끌고 물러나는 동안: 몸을 도는 방패 셋 + 옅은 막"""
    f.ring(0, 0, 25, 2, STEEL[3], sy=.32, gap=lambda a: np.mod(a + math.tau / 6 * i / n, math.tau / 6) > .35)
    m = (np.abs(np.hypot(f.X / 29, (f.Y + 42) / 50) - 1) < .035) & (np.sin(f.Y * .25 - math.tau * i / n) > -.2); f.a[m] = (*STEEL[4], 130)
    for q in sorted(range(3), key=lambda q: math.sin(math.tau * (i / n / 3 + q / 3))):
        a = math.tau * (i / n / 3 + q / 3); g = Frame(f.w, f.h, f.cx, f.cy); _shield(g, math.cos(a) * 30, -40 + math.sin(a) * 8, .5 + .08 * math.sin(a)); f.over(g)


@fx(36, 32, 8, 90)
def taunt_on(f, i, n):
    """도발당한 적 머리 위: 욱하는 표시"""
    z = 1 + .16 * math.sin(math.tau * i / n * 2)
    for sx in (-1, 1):
        for sy in (-1, 1): f.ribbon(lambda u: (sx * z * ((1 - u) ** 2 * 11 + 2 * u * (1 - u) * 2.5 + u * u * 3), sy * z * ((1 - u) ** 2 * 3 + 2 * u * (1 - u) * 2.5 + u * u * 11)), 2.6, 0, 1, [(1.5, STEEL[0]), (1, BLOOD[3]), (.45, BLOOD[4])], taper=.3, steps=40)


# ── 세라: 횃불 쏘기 ───────────────────────────────
@fx(88, 96, 11, [35, 45, 55, 60, 60, 60, 60, 70, 70, 80, 90], 44, 40)
def torch_hit(f, i, n):
    """횃불이 맞아 튀어 떨어짐. (0, 0) = 불꽃"""
    t = i / 10; r = rnd(5)
    if i < 3: f.disc(0, 0, 11 - i * 3, FIRE[4 - i]); star(f, 0, 0, 20 - i * 5, TEAL[4], TEAL[5])
    g = Frame(f.w, f.h, f.cx, f.cy); a = i * .85 - .4; x, y = 20 * t, -14 * math.sin(math.pi * min(t * 1.2, 1)) + 44 * t * t; c, s = math.cos(a), math.sin(a)  # 빙글 도는 횃불
    for j in range(17): g.disc(x + c * (j - 8), y + s * (j - 8), 1.6, EARTH[2 if j < 12 else 1])
    if i < 7: g.disc(x + c * 9, y + s * 9, 4 - i * .5, FIRE[3]); g.disc(x + c * 9, y + s * 9, 2.2 - i * .3, FIRE[4])
    g.outline(EARTH[0])
    if i > 8: g.fade([.6, .3][i - 9])
    f.over(g)
    for k in range(26):
        b, sp = r.uniform(-3.4, .4), r.uniform(14, 40); X, Y = math.cos(b) * sp * ease(t * 1.3), math.sin(b) * sp * ease(t * 1.3) + 46 * t * t
        if r.random() > t - .1: f.px(X, Y, FIRE[4 - int(t * 3.4)], size=2 if k % 3 == 0 and t < .6 else 1)
    if i > 2: smoke(f, 0, 2, (i - 2) / 8, IRON, 5, rise=34)


@fx(88, 80, 11, [40, 45, 55, 60, 60, 60, 60, 70, 70, 80, 90], 44, 50)
def splash(f, i, n):
    """젖은 화살: 물보라가 불을 덮음"""
    t = i / 10; r = rnd(6)
    for q in range(13):  # 사방으로 솟았다 떨어지는 물줄기 (포물선의 한 토막씩)
        vx, vy = (q - 6) * 5.6 + r.uniform(-2, 2), r.uniform(44, 74) * (1 - abs(q - 6) / 11); at = lambda u: (vx * u, 2 - vy * u + 62 * u * u)
        a, b = clamp(t * 1.25 - .3), clamp(t * 1.25 + .06)
        if a < 1: f.ribbon(lambda u: at(a + (b - a) * u), 2.6 * (1 - t * .6), 0, 1, [(1.5, TEAL[1]), (1, TEAL[3]), (.5, TEAL[5])], taper=.8, steps=26); x, yy = at(b); f.disc(x, yy, 1.9 - t, TEAL[4])
    f.a[f.Y > 9] = 0
    f.ring(0, 4, 8 + 28 * ease(t * 1.2), 3 - 2 * t, TEAL[4], sy=.34, keep=1.1 - t)
    for k in range(20):
        a, sp = r.uniform(-2.9, -.2), r.uniform(18, 40); x, y = math.cos(a) * sp * ease(t * 1.3), math.sin(a) * sp * ease(t * 1.3) + 52 * t * t
        if y < 8 and r.random() > t - .2: f.px(x, y, TEAL[4 if k % 2 else 5], size=2 if k % 3 == 0 else 1)
    if i > 2: smoke(f, 0, -2, (i - 2) / 8, ramp("20282c", "3c484e", "6e7e86", "aebcc2"), 2, rise=34)


@fx(64, 64, 10, [45, 45, 50, 60, 60, 60, 60, 70, 80, 90])
def expose(f, i, n):
    """정확한 셈: 청록 겨눔이 약점에서 금으로 깨짐"""
    k = [1, 1, 1, 1, 1, 1, .8, .55, .32, .14][i]; z = [26, 20, 15, 13, 13, 13, 13, 13, 13, 13][i]
    f.poly([(0, -z), (z * .8, 0), (0, z), (-z * .8, 0)], TEAL[1], 120)
    for a, b in (((0, -z), (z * .8, 0)), ((z * .8, 0), (0, z)), ((0, z), (-z * .8, 0)), ((-z * .8, 0), (0, -z))): f.line(*a, *b, TEAL[4], 2)
    if i >= 3:
        r = rnd(7)
        for q in range(6):
            x, y, a = 0, 0, q / 6 * math.tau + .3
            for _ in range(3): x1, y1 = x + math.cos(a) * 6, y + math.sin(a) * 7; f.line(x, y, x1, y1, TEAL[5], 2 if i == 3 else 1); x, y = x1, y1; a += r.uniform(-.7, .7)
    if i == 3: star(f, 0, 0, 22, TEAL[4], TEAL[5])
    if k < 1: f.fade(k)


# ── 카스: 붙잡기 ─────────────────────────────────
def _link(f, x, y, a, z=1.0):
    c, s = math.cos(a), math.sin(a); f.disc(x, y, 2.6 * z, IRON[0]); f.line(x - c * 2 * z, y - s * 2 * z, x + c * 2 * z, y + s * 2 * z, IRON[3], 2); f.px(x, y - 1, IRON[5])


@fx(104, 88, 12, [40, 40, 50, 60, 60, 60, 70, 70, 70, 80, 80, 90])
def grab(f, i, n):
    """뒤에서 덮침: 보랏빛 칼금 X → 사슬이 몸을 감아 조임. 가운데 = 가슴"""
    for s in (-1, 1):
        a, b = clamp((i - 2) * .22), clamp(i * .5 + .4 - (0 if s < 0 else .3))
        if a < b: f.ribbon(lambda u: (s * (-34 + 68 * u), -28 + 56 * u), 4.6 - i * .4, a, b, [(1.4, NIGHT[0]), (1, NIGHT[2]), (.66, NIGHT[4]), (.32, NIGHT[5])])
    if i >= 2:
        k = clamp((i - 1) / 3); r = 40 - 23 * ease(k); g = Frame(f.w, f.h, f.cx, f.cy)
        for row, dy in enumerate((-11, 0, 11)):
            for q in range(int(20 * k) + 1): a = q / 20 * math.tau + row * .9 + (1 - k) * 3; _link(g, math.cos(a) * r, dy + math.sin(a) * r * .32, a + 1.57)
        if i > 8: g.fade([.7, .42, .18][i - 9])
        f.over(g)
    if i in (4, 5): f.ring(0, 0, 24 + (i - 4) * 8, 2, NIGHT[4], keep=1 if i == 4 else .6)


@fx(56, 52, 8, 110)
def bound_on(f, i, n):
    """기절해 묶인 동안"""
    w = math.sin(math.tau * i / n) * .8
    for row, dy in enumerate((-6, 6)):
        for q in range(16): a = q / 16 * math.tau + row * .8; _link(f, math.cos(a) * (17 + w), dy + math.sin(a) * 5.4, a + 1.57)


@fx(80, 80, 12, 60, 40, 48)
def coins(f, i, n):
    """빚 독촉: 금화가 튐"""
    r = rnd(8); t = i / 11
    for k in range(11):
        a, sp = r.uniform(-2.6, -.5), r.uniform(26, 46); x, y = math.cos(a) * sp * ease(t * 1.2), math.sin(a) * sp * ease(t * 1.2) + 74 * t * t; w = abs(math.cos(i * .9 + k)) * 3 + .8
        if t < .9: f.put(((f.X - x) / (w + 1.2)) ** 2 + ((f.Y - y) / 4.6) ** 2 <= 1, GOLD[0]); f.put(((f.X - x) / w) ** 2 + ((f.Y - y) / 3.5) ** 2 <= 1, GOLD[3]); f.line(x - w + 1, y - 2, x - w + 1, y + 2, GOLD[5])
    if i < 3: star(f, 0, -8, 14 - i * 4, GOLD[4], GOLD[5])


# ── 엘린: 응급 처치 · 향 ──────────────────────────────
def _band(f, i, n, turns, top, k=1.0):
    """몸을 감아 오르는 붕대 (뒤로 도는 쪽은 어둡게)"""
    g = Frame(f.w, f.h, f.cx, f.cy); a, b = clamp(i / n * 1.7 - .7), clamp(i / n * 1.8)
    for j in range(460):
        u = j / 459
        if not a <= u <= b: continue
        q = u * math.tau * turns; x, y = math.cos(q) * (20 - 4 * u), -6 - top * u + math.sin(q) * 5; front = math.sin(q) > 0
        for d in range(-2, 3): g.px(x, y + d, IVORY[(5 if d < 0 else 4) if front else 2])
        if j % 18 == 0 and front: g.px(x, y + 1, IVORY[2])
    f.over(g)


def _petal(f, x, y, a, z, c):
    p, q = pol(a, z), pol(a + 1.57, z * .45); f.poly([(x - p[0], y - p[1]), (x + q[0], y + q[1]), (x + p[0], y + p[1]), (x - q[0], y - q[1])], c)


@fx(80, 120, 13, [50, 50, 55, 60, 60, 60, 60, 60, 70, 70, 80, 80, 90], 40, 106)
def heal(f, i, n):
    """응급 처치: 따스한 빛이 내리고 붕대가 감겨 오름. 발 = (0, 0)"""
    t = i / 12; k = math.sin(math.pi * min(t * 1.1 + .08, 1))
    for w, c, al in ((24, IVORY[2], 60), (15, IVORY[3], 90), (7, IVORY[4], 120)):
        if k > .1: f.poly([(-w * k * .6, -106), (w * k * .6, -106), (w * k, 2), (-w * k, 2)], c, al)
    f.ring(0, 0, 10 + 18 * ease(t * 1.6), 2.6 - 1.4 * t, IVORY[4], sy=.34, keep=1.15 - t * .8)
    _band(f, i, 13, 3.2, 62)
    if 3 <= i <= 10:
        y = -84 - (i - 3) * 1.6; z = [.7, 1.25, 1, 1, 1, 1, .9, .6][i - 3]; g = Frame(f.w, f.h, f.cx, f.cy)
        g.poly([(-2.6 * z, y - 8 * z), (2.6 * z, y - 8 * z), (2.6 * z, y + 8 * z), (-2.6 * z, y + 8 * z)], IVORY[5]); g.poly([(-8 * z, y - 2.6 * z), (8 * z, y - 2.6 * z), (8 * z, y + 2.6 * z), (-8 * z, y + 2.6 * z)], IVORY[5]); g.outline(IVORY[1]); f.over(g)
    r = rnd(9)
    for q in range(11):
        u = clamp(t * 1.5 - r.random() * .5); x = r.uniform(-26, 26) + math.sin(u * 6 + q) * 4
        if 0 < u < .95: _petal(f, x, -4 - u * 88, u * 5 + q, 2.6 * (1 - u * .5), IVORY[4 if q % 2 else 5])


@fx(144, 152, 16, [60, 60, 60, 60, 70, 70, 80, 80, 80, 80, 80, 80, 80, 90, 90, 100], 72, 136)
def revive(f, i, n):
    """살아 계시죠?: 빛기둥 속에서 흰 날개가 쓰러진 이를 일으킴. 발 = (0, 0)"""
    t = i / 15; k = clamp(i / 3) * clamp((16 - i) / 5)
    for w, c, al in ((34, IVORY[2], 70), (22, IVORY[3], 110), (11, IVORY[4], 150)): f.poly([(-w * k, -136), (w * k, -136), (w * k, 3), (-w * k, 3)], c, al)
    if 2 <= i <= 13:
        o = [.2, .55, .95, 1.1, 1, 1, 1, 1, 1, .95, .9, .8][i - 2]; g = Frame(f.w, f.h, f.cx, f.cy)
        for s in (-1, 1):
            for q in range(8):  # 깃털: 위는 길게, 아래로 갈수록 짧게
                a = math.radians(-62 + q * 17 * o + (1 - o) * 40); l = (58 - q * 4.6) * (.5 + .5 * o)
                for z, c in ((5.0, IVORY[2]), (3.8, IVORY[4]), (1.8, IVORY[5])): g.ribbon(lambda u: (s * (5 + math.cos(a) * l * u), -50 + math.sin(a) * l * u + 9 * u * u), z, 0, 1, [(1, c)], taper=.55, steps=40)
        g.outline(IVORY[1])
        if i > 10: g.fade([.75, .45, .2][i - 11])
        f.over(g)
    for q in range(2): f.ring(0, 0, 12 + 46 * ease(t * 1.4 - q * .15), 3.4 - 2.4 * t, IVORY[5 - q], sy=.3, keep=1.15 - t)
    r = rnd(10)
    for q in range(16):
        u = clamp(t * 1.4 - r.random() * .4); x = r.uniform(-46, 46) + math.sin(u * 5 + q) * 6
        if 0 < u < .95: _petal(f, x, -110 + u * 108, u * 4 + q, 3.2, IVORY[4 if q % 3 else 5])


@fx(96, 104, 12, [60, 60, 60, 60, 60, 60, 60, 70, 70, 80, 80, 90], 40, 84)
def censer(f, i, n):
    """향로를 크게 휘두름: 상아빛 향이 호를 그리며 퍼짐. 발 = (0, 0), 오른쪽"""
    t = i / 11; a0, b0 = clamp(t * 1.8 - .7), clamp(t * 2.2)
    for q in range(3): f.ribbon(lambda u: (6 + math.cos(2.5 - 3.3 * u) * (30 - q * 7), -44 + math.sin(2.5 - 3.3 * u) * (30 - q * 7) * .8 - t * 10 + math.sin(u * 14 + q * 2 + i) * 2.2), 4 - q * .9, a0, b0, [(1.3, IVORY[2]), (.8, IVORY[3]), (.35, IVORY[4])], taper=.9, keep=1.15 - t * .7)
    m = f.a[..., 3] > 0; f.a[m, 3] = 165  # 연기라 비침
    if i < 7: a = 2.5 - 3.3 * clamp(t * 2.2); x, y = 6 + math.cos(a) * 30, -44 + math.sin(a) * 24; f.disc(x, y, 5, GOLD[1]); f.disc(x, y, 4, GOLD[3]); f.disc(x - 1, y - 1, 1.6, GOLD[5])
    for q in range(7): u = clamp(t * 1.3 - q * .08); (f.px(10 + q * 6 + math.sin(u * 8 + q) * 3, -30 - u * 34, IVORY[4], size=2 if u < .5 else 1) if 0 < u < .9 else None)


@fx(28, 28, 6, 80)
def puff_fly(f, i, n):
    w = math.tau * i / n
    for q, (x, y, r) in enumerate(((0, 0, 7), (-6, 3, 5), (5, 4, 5), (2, -5, 4.6))): f.disc(x + math.cos(w + q), y + math.sin(w + q), r + 1, IVORY[2], 70)
    for q, (x, y, r) in enumerate(((0, 0, 7), (-6, 3, 5), (5, 4, 5), (2, -5, 4.6))): f.disc(x + math.cos(w + q) - .8, y + math.sin(w + q) - 1, r - 1.4, IVORY[3 + q % 2], 120)


@fx(112, 64, 8, 130)
def incense(f, i, n):
    """향 연기 한 덩이 (반복): 밤안개와 같은 모양, 상아빛"""
    keep = list(lord_a.VEIL); lord_a.VEIL[:] = [IVORY[0], ramp("584a34")[0], ramp("93815e")[0], ramp("c6b48c")[0], ramp("ecdfba")[0], IVORY[4]]
    try: lord_a.mist(f, i, n)
    finally: lord_a.VEIL[:] = keep


@fx(36, 36, 8, 140)
def drowse_on(f, i, n):
    """잠드는 향에 취한 적: 떠오르는 잠 글자"""
    for q in range(2):
        u = (i / n + q * .5) % 1; z = 2 + 2.4 * u; x, y = -6 + 13 * u + math.sin(u * 6) * 2, 10 - 24 * u
        if u < .92:
            g = Frame(36, 36); g.line(x - z, y - z, x + z, y - z, IVORY[4]); g.line(x + z, y - z, x - z, y + z, IVORY[4]); g.line(x - z, y + z, x + z, y + z, IVORY[4]); g.outline(IVORY[0]); f.over(g)


# ══ 대표 스킬 (크게) ══ 사용자 확인 전에는 게임에 내보내지 않음 (pack.lua를 돌리지 말 것)

@fx(176, 144, 15, [60, 60, 60, 60, 70, 40, 90, 70, 70, 80, 80, 70, 80, 90, 100], 88, 122)
def maw(f, i, n):
    """브람: 땅이 갈라지고 거대한 쇠 턱이 솟아 물어 버림. 발 = (0, 0)"""
    r = rnd(20); t = i / 14
    if i < 13:  # 갈라진 땅과 그 속의 빛
        k = clamp((i + 1) / 3) * clamp((14 - i) / 4)
        for q in range(9):
            a = q / 9 * math.tau + .2; x, y = 0, 2; l = r.uniform(34, 62) * k
            for j in range(4):
                x1, y1 = x + math.cos(a) * l / 4, y + math.sin(a) * l / 4 * .3; f.line(x, y, x1, y1, EARTH[0], 4 - j); f.line(x, y, x1, y1, FIRE[3 if j < 2 else 2], max(2 - j, 1)); x, y = x1, y1; a += r.uniform(-.5, .5)
    if 1 <= i <= 12:
        shut = [0, .02, .08, .16, .3, 1.06, .97, 1.02, 1, 1, 1, 1, 1][i]; up = [0, .5, 1, 1.12, 1.05, 1, 1, 1, 1, 1, 1, 1, 1][i]; jig = [0, 0, 0, 0, 0, 0, 2, -2, 1, -1, 0, 0, 0][i]
        g = Frame(f.w, f.h, f.cx, f.cy)
        for s in (1, -1):
            def J(u, l):  # u = 경첩 (0) → 끝 (1), l = 안쪽으로 나온 길이. 벌어지면 땅에 눕고, 닫히면 적을 양쪽에서 감쌈
                a = (6 + 72 * u, (6 - 26 * math.sin(u * 1.75)) * up - l); b = (4 + 34 * math.sin(math.pi * min(u * .93 + .05, 1)) ** .75 - l, 6 - 108 * u)
                k = shut; return (s * (a[0] + (b[0] - a[0]) * k) + jig, a[1] + (b[1] - a[1]) * k)
            back = [J(u / 24, -8 + 3 * u / 24) for u in range(25)]; rim = [J(u / 24, 0) for u in range(25)]
            g.poly(back + rim[::-1], IRON[2 if s > 0 else 3]); g.poly([J(u / 24, -8 + 3 * u / 24) for u in range(25)] + [J(u / 24, -4) for u in range(24, -1, -1)], IRON[4])
            for q in range(8):  # 이빨: 닫히면 양쪽이 엇갈려 맞물림
                u = .14 + q * .108 + (.05 if s > 0 else 0); l = 22 if q % 2 else 16; b0, b1, tip = J(u - .045, 0), J(u + .045, 0), J(u, l); g.poly([b0, tip, b1], IRON[3]); g.poly([b0, tip, J(u, 0)], IRON[5])
            for q in range(5): x, y = J(.12 + q * .2, -4); g.disc(x, y, 1.6, EARTH[3])  # 못
        g.disc(jig, 4, 8, IRON[2]); g.disc(jig, 4, 5, IRON[4]); g.disc(jig, 4, 2, IRON[1]); g.outline(IRON[0])
        if i == 5: g.a[g.a[..., 3] > 0] = (*IRON[5], 255)
        if i > 9: g.fade([.8, .5, .22][i - 10])
        f.over(g)
    if i in (5, 6):
        for q in range(16):
            a = q / 16 * math.tau + .1; l = (84 if q % 2 else 58) * (1 if i == 5 else .75); z = pol(a + 1.57, 4.5 if i == 5 else 2.5); x, y = pol(a, 24); f.poly([(x - z[0], -42 + y - z[1]), (math.cos(a) * l, -42 + math.sin(a) * l), (x + z[0], -42 + y + z[1])], (FIRE if q % 2 else IRON)[5 if i == 5 else 4])
    if i >= 2: _dust(f, clamp((i - 2) / 11), 70, seed=21, y=4)
    for k in range(34):  # 솟는 흙덩이 · 불티 · 피
        go = 2 if k % 2 else 5; u = (i - go) / 9
        if 0 < u < 1:
            a, sp = r.uniform(-2.9, -.25), r.uniform(40, 86); x, y = math.cos(a) * sp * ease(u * 1.3), math.sin(a) * sp * ease(u * 1.3) + 100 * u * u; z = r.uniform(1.4, 4) * (1 - u * .6)
            if y < 6: f.poly([(x - z, y), (x, y - z), (x + z, y + z * .4), (x, y + z)], (EARTH if k % 3 else (BLOOD if go == 5 else FIRE))[2 + k % 2])


@fx(272, 184, 16, [60, 60, 60, 40, 80, 60, 60, 60, 60, 60, 60, 60, 70, 80, 90, 100], 84, 160)
def aegis_back(f, i, n):
    """브란 뒤 층: 거대한 방패의 혼이 내리꽂힘. 발 = (0, 0), 오른쪽"""
    y = [-150, -118, -86, -58, -56, -58, -58, -58, -58, -58, -60, -62, -64, -66, -68, -70][i]; g = Frame(f.w, f.h, f.cx, f.cy)
    if i < 14:
        _shield(g, -4, y, 3.9); m = g.a[..., 3] > 0
        for q in range(3): g.ribbon(lambda u: (-34 + 60 * u, y - 34 + 8 * q + ((i * 9) % 60)), 1.6, 0, 1, [(1, STEEL[5])], taper=.8, steps=40) if 4 < i < 11 and q == 0 else None
        g.a[~m] = 0
        if i == 3: g.a[m] = (*STEEL[5], 255)
        else: g.a[m, 3] = 170
        if i < 2: g.fade([.5, .8][i])
        if i > 10: g.fade([.75, .45, .2][i - 11])
        f.over(g)
    if i in (3, 4):
        for q in range(14):
            a = q / 14 * math.tau; l = (92 if q % 2 else 60) * (1 if i == 3 else .7); z = pol(a + 1.57, 4); x, yy = pol(a, 30); f.poly([(x - z[0] - 4, yy - z[1] - 56), (math.cos(a) * l - 4, math.sin(a) * l - 56), (x + z[0] - 4, yy + z[1] - 56)], STEEL[5 if i == 3 else 4])


@fx(272, 184, 16, [60, 60, 60, 40, 80, 60, 60, 60, 60, 60, 60, 60, 70, 80, 90, 100], 84, 160)
def aegis(f, i, n):
    """브란 앞 층: 땅을 달리는 빛 가시 · 되돌아오는 물결 (방패는 aegis_back)"""
    for q in range(2):
        u = clamp((i - 3 - q) / 6)
        if 0 < u < 1: f.ring(0, 0, 16 + 70 * ease(u), 5 - 4 * u, STEEL[4 - q], sy=.24, keep=1.15 - u)
    for q in range(11):  # 땅을 달리는 빛 가시
        u = (i - 4 - q * .42) / 4.2; x = 24 + q * 14.5
        if 0 < u < 1:
            h = (30 + 22 * math.sin(q * 1.9) ** 2 + q * 1.4) * math.sin(math.pi * u) ** .6; w = 6.5; lean = 6
            for z, c in ((1, STEEL[2]), (.68, STEEL[4]), (.3, STEEL[5])): f.poly([(x - w * z, 3), (x + lean, 3 - h * (.55 + .45 * z)), (x + w * z, 3)], c)
            f.line(x - 9, 4, x + 9, 4, STEEL[4], 2)
    for q in range(4):  # 되돌아오는 물결: 끌어당김
        u = (i - 8 - q * 1.1) / 4.5
        if 0 < u < 1: R = 168 - 128 * ease(u); f.ribbon(lambda v: (-6 + math.cos(-.42 + .84 * v) * R, -40 + math.sin(-.42 + .84 * v) * R * .9), 4 * math.sin(math.pi * u) + .8, 0, 1, [(1.4, STEEL[1]), (1, STEEL[3]), (.45, STEEL[5])], taper=.6)
    r = rnd(22)
    for k in range(24):
        u = (i - 3) / 9
        if 0 < u < 1: a, sp = r.uniform(-3.0, -.1), r.uniform(30, 84); f.px(math.cos(a) * sp * ease(u * 1.3), math.sin(a) * sp * ease(u * 1.3) + 60 * u * u, STEEL[4 if k % 2 else 5], size=3 if k % 5 == 0 and u < .5 else 2 if u < .7 else 1)


@fx(120, 112, 9, [70, 70, 60, 60, 60, 60, 50, 50, 60], 60, 56)
def gather(f, i, n):
    """세라: 활에 바람을 모음. (0, 0) = 화살촉"""
    t = i / 8; r = rnd(23)
    for q in range(5):
        a0 = q * math.tau / 5 + t * 3.5; R = 50 * (1 - ease(t) * .8)
        f.ribbon(lambda u: (math.cos(a0 + u * 2.2) * R * (1 - .5 * u), math.sin(a0 + u * 2.2) * R * (1 - .5 * u) * .85), 3 + t, 0, clamp(t * 2.4), [(1.4, TEAL[1]), (1, TEAL[2]), (.6, TEAL[3]), (.25, TEAL[5])], taper=.8, steps=60)
    for q in range(16): a, u = r.uniform(0, math.tau), (t * 1.5 + r.random()) % 1; x, y = pol(a + u, 52 * (1 - u)); f.px(x, y, TEAL[4], size=2 if u > .4 else 1)
    if i > 3: f.disc(0, 0, 2 + (i - 3) * 1.1, TEAL[4]); f.disc(0, 0, 1 + (i - 3) * .7, TEAL[5])
    if i >= 7: star(f, 0, 0, 30 if i == 7 else 18, TEAL[4], TEAL[5]); f.ring(0, 0, 20 + (i - 7) * 16, 3, TEAL[4], sy=1)


@fx(176, 48, 4, 45, 158, 24)
def comet(f, i, n):
    """혜성 같은 화살. (0, 0) = 촉"""
    for q in range(5): f.ribbon(lambda u: (-22 - (118 - 14 * abs(q - 2)) * u, (q - 2) * 2.4 * (1 + u) + math.sin(u * 9 - i * 1.6 + q * 1.3) * 5 * u), 4.6 - abs(q - 2), 0, 1, [(1.35, TEAL[1]), (1, TEAL[2]), (.62, TEAL[3]), (.25, TEAL[5])], taper=.5, steps=70)
    f.poly([(6, 0), (-12, -8), (-6, 0), (-12, 8)], TEAL[5]); f.ring(-26 - i * 6, 0, 13, 2, TEAL[4], sy=1.2, gap=lambda a: np.abs(np.cos(a)) < .75)
    _arrow(f, i, EARTH, TEAL, TEAL)


@fx(192, 176, 15, [40, 45, 55, 60, 60, 60, 60, 60, 60, 70, 70, 80, 80, 90, 100], 96, 104)
def gale(f, i, n):
    """횃불에 맞음: 불꽃이 회오리에 휘말려 풀려 꺼짐. (0, 0) = 불꽃"""
    t = i / 14; r = rnd(24)
    if i < 3:
        f.disc(0, 0, 26 - i * 7, FIRE[5 - i])
        for q in range(16): a = q / 16 * math.tau; l = (78 if q % 2 else 50) * (1 - i * .22); z = pol(a + 1.57, 4.5 - i); x, y = pol(a, 12); f.poly([(x - z[0], y - z[1]), pol(a, l), (x + z[0], y + z[1])], (TEAL if q % 2 else FIRE)[5 - i])
    for q in range(7):  # 솟는 회오리: 불빛 → 청록 → 재
        u0 = clamp(t * 1.7 - .55 - q * .03); u1 = clamp(t * 2.3 - q * .04); pal = (FIRE, TEAL, TEAL, FIRE, TEAL, IRON, TEAL)[q] if t < .6 else (TEAL if q % 3 else IRON)
        f.ribbon(lambda u: (math.cos(u * 8 + q * .9 + i * .55) * (8 + 44 * u), 34 - 112 * u + math.sin(u * 8 + q * .9 + i * .55) * (3 + 9 * u)), 5.4 * (1 - t * .55), u0, u1, [(1.35, pal[1]), (1, pal[2]), (.62, pal[3]), (.25, pal[5])], taper=.6, steps=110, keep=1.2 - t * .75)
    for q in range(2):
        u = clamp((i - 1 - q * 2) / 8)
        if 0 < u < 1: f.ring(0, 36, 12 + 66 * ease(u), 4 - 3 * u, TEAL[4 - q], sy=.26, keep=1.15 - u)
    for k in range(40):
        a, sp = r.uniform(0, math.tau), r.uniform(24, 76); x, y = math.cos(a + t * 2) * sp * ease(t * 1.5), math.sin(a + t * 2) * sp * ease(t * 1.5) * .8 - 26 * t
        if r.random() > t - .12: f.px(x, y, (FIRE if k % 3 == 0 and t < .6 else TEAL)[4 if k % 2 else 3], size=3 if k % 6 == 0 and t < .4 else 2 if t < .65 else 1)


@fx(192, 152, 19, [40, 40, 40, 40, 40, 40, 40, 50, 60, 60, 40, 90, 80, 80, 80, 80, 70, 80, 90], 96, 84)
def execute(f, i, n):
    """카스: 다섯 번의 베기 → 사슬이 사방에서 날아와 조이고 자물쇠가 채워짐. 가운데 = 가슴"""
    for q, (a, l, oy) in enumerate(((-.5, 74, 4), (.62, 78, -6), (-1.25, 60, 0), (.12, 84, 8), (-.85, 80, -2))):
        u = i - q * 1.35
        if 0 <= u < 5:
            p0, p1 = clamp((u - 1.6) * .32), clamp(.55 + u * .45); s = 1 if q % 2 else -1; bow = 10 * s
            path = lambda v: ((v - .5) * 2 * l * math.cos(a) * s - math.sin(a) * bow * math.sin(math.pi * v), oy + (v - .5) * 2 * l * math.sin(a) * s + math.cos(a) * bow * math.sin(math.pi * v))
            f.ribbon(path, 6.4 - u * .8, p0, p1, [(1.45, NIGHT[0]), (1.05, NIGHT[2]), (.72, NIGHT[3]), (.42, NIGHT[4])] + ([(.24, NIGHT[5])] if u < 3 else []), taper=.75)
            if u < 1.2: x, y = path(.5); star(f, x, y, 16, NIGHT[4], NIGHT[5])
    if 6 <= i <= 17:  # 사슬: 여섯 갈래가 날아와 꽂힘
        k = ease((i - 6) / 4); g = Frame(f.w, f.h, f.cx, f.cy)
        for q in range(6):
            a = q / 6 * math.tau + .35; R = 92
            for j in range(17):
                d = R - (R - 14) * j / 16
                if d > R - (R - 14) * k and i < 17: sag = math.sin(j / 16 * math.pi) * (6 if i < 10 else 1.5); _link(g, math.cos(a) * d, math.sin(a) * d * .8 + sag, a + (1.57 if j % 2 else 0), 1.15)
        if i >= 9:
            for row, dy in enumerate((-16, -5, 6, 17)):
                for q in range(24): a = q / 24 * math.tau + row * .7; _link(g, math.cos(a) * 18, dy + math.sin(a) * 5.4, a + 1.57, 1.1)
        if i > 14: g.fade([.7, .42, .18][i - 15])
        f.over(g)
    if 9 <= i <= 17:  # 자물쇠
        y = [-60, -6, 0, 0, 0, 0, 0, 0, 0][i - 9]; z = [1.7, 1.45, 1.2, 1.2, 1.2, 1.2, 1.2, 1.2, 1.2][i - 9]; g = Frame(f.w, f.h, f.cx, f.cy)
        g.ring(0, y - 9 * z, 6.5 * z, 3 * z, IRON[4], sy=1.15, gap=lambda a: np.sin(a) < .25); g.poly([(-10 * z, y - 7 * z), (10 * z, y - 7 * z), (10 * z, y + 9 * z), (-10 * z, y + 9 * z)], IRON[2]); g.poly([(-9 * z, y - 6 * z), (0, y - 6 * z), (0, y + 8 * z), (-9 * z, y + 8 * z)], IRON[3])
        g.disc(0, y, 3 * z, NIGHT[0]); g.poly([(-1.4 * z, y), (1.4 * z, y), (2.2 * z, y + 6 * z), (-2.2 * z, y + 6 * z)], NIGHT[0]); g.disc(0, y, 1.4 * z, NIGHT[4]); g.outline(IRON[0])
        if i > 14: g.fade([.7, .42, .18][i - 15])
        f.over(g)
    if i in (10, 11):
        for q in range(12): a = q / 12 * math.tau + .13; l = (80 if q % 2 else 54) * (1 if i == 10 else .7); w = pol(a + 1.57, 4); x, y = pol(a, 20); f.poly([(x - w[0], y - w[1]), pol(a, l), (x + w[0], y + w[1])], NIGHT[5 if i == 10 else 4])
        f.ring(0, 0, 30 + (i - 10) * 18, 4 - (i - 10) * 2, NIGHT[4])
    r = rnd(25)
    for k in range(30):
        go = r.uniform(0, 11); u = (i - go) / 6
        if 0 < u < 1: a, sp = r.uniform(0, math.tau), r.uniform(20, 64); f.px(math.cos(a) * sp * ease(u), math.sin(a) * sp * ease(u) * .8 + 34 * u * u, (BLOOD[3] if k % 3 == 0 else NIGHT[4]), size=2 if u < .6 else 1)


@fx(176, 192, 20, [60, 60, 60, 60, 60, 70, 70, 70, 70, 70, 70, 70, 70, 70, 70, 70, 80, 80, 90, 100], 88, 164)
def rose_back(f, i, n):
    """엘린 뒤 층: 빛기둥 속에 장미창 후광이 떠오름. 발 = (0, 0)"""
    t = i / 19; k = clamp(i / 4) * clamp((20 - i) / 5); cy = -66
    for w, c, al in ((44, IVORY[2], 46), (28, IVORY[3], 70), (13, IVORY[4], 96)): f.poly([(-w * .55 * k, -164), (w * .55 * k, -164), (w * k, 4), (-w * k, 4)], c, al)
    if 1 <= i <= 18:  # 장미창
        z = [.3, .75, 1.1, 1.04, 1][min(i - 1, 4)]; g = Frame(f.w, f.h, f.cx, f.cy); R = 58 * z; turn = i * .055; d = np.hypot(g.X, g.Y - cy); a = np.arctan2(g.Y - cy, g.X) + turn
        for r0, r1, m, c0, c1 in ((R * .60, R * .90, 12, GOLD[3], rgb("c0506a")), (R * .30, R * .56, 8, rgb("6f8fd0"), IVORY[4]), (0, R * .24, 6, GOLD[4], IVORY[5])):
            s = np.mod(a * m / math.tau, 1); u = (d - r0) / max(r1 - r0, .1); petal = (u > .04) & (u < .96) & (np.abs(s - .5) < .43 * np.sin(np.clip(u, 0, 1) * math.pi) ** .5); odd = np.floor(np.mod(a * m / math.tau, 2)) > 0
            g.a[petal & odd] = (*c0, 185); g.a[petal & ~odd] = (*c1, 185)
        for q, w in ((R * .95, 3), (R * .58, 2), (R * .27, 2)): g.ring(0, cy, q, w, IVORY[4]); g.ring(0, cy, q + w * .6, 1.2, GOLD[2])
        for q in range(12): x, y = pol(q / 12 * math.tau - turn, R * 1.06); g.disc(x, cy + y, 2.6, GOLD[4]); g.disc(x, cy + y, 1.2, IVORY[5])
        if i == 3: m = g.a[..., 3] > 0; g.a[m] = (*IVORY[5], 255)
        if i > 14: g.fade([.8, .58, .34, .15][i - 15])
        f.over(g)
    if i in (3, 4):
        for q in range(16): a = q / 16 * math.tau; l = (96 if q % 2 else 74); w = pol(a + 1.57, 3); x, y = pol(a, 60); f.poly([(x - w[0], cy + y - w[1]), (math.cos(a) * l, cy + math.sin(a) * l), (x + w[0], cy + y + w[1])], IVORY[5 if i == 3 else 4])


@fx(176, 192, 20, [60, 60, 60, 60, 60, 70, 70, 70, 70, 70, 70, 70, 70, 70, 70, 70, 80, 80, 90, 100], 88, 164)
def rose(f, i, n):
    """엘린 앞 층: 붕대 · 물결 · 꽃잎 · 십자 (장미창은 rose_back)"""
    t = i / 19
    _band(f, max(i - 4, 0), 14, 3.6, 66)
    for q in range(3):
        u = clamp((i - 3 - q * 2.5) / 9)
        if 0 < u < 1: f.ring(0, 0, 12 + 58 * ease(u), 4 - 3 * u, IVORY[5 - q], sy=.27, keep=1.15 - u)
    r = rnd(26)
    for q in range(38):  # 흩날리는 꽃잎
        u = clamp(t * 1.6 - r.random() * .7); x = r.uniform(-70, 70) + math.sin(u * 6 + q) * 9; y = -150 + 150 * u if q % 2 else -4 - 120 * u
        if 0 < u < .97: _petal(f, x, y, u * 6 + q, r.uniform(2.4, 4), (rgb("e88a9c"), IVORY[4], IVORY[5])[q % 3])
    if 6 <= i <= 15:
        y = -120 - (i - 6) * .8; z = [1.9, 1.45, 1.3, 1.3, 1.3, 1.3, 1.3, 1.2, 1, .6][i - 6]; g = Frame(f.w, f.h, f.cx, f.cy)
        g.poly([(-3 * z, y - 9 * z), (3 * z, y - 9 * z), (3 * z, y + 9 * z), (-3 * z, y + 9 * z)], IVORY[5]); g.poly([(-9 * z, y - 3 * z), (9 * z, y - 3 * z), (9 * z, y + 3 * z), (-9 * z, y + 3 * z)], IVORY[5]); g.outline(GOLD[2]); f.over(g)


HERE = os.path.dirname(os.path.abspath(__file__))
if __name__ == "__main__":
    for old in ("maw", "aegis_back", "aegis", "gather", "comet", "gale", "execute", "rose_back", "rose", "roar", "grab", "heal"): FX.pop(old, None)  # 대표 스킬은 party_big.py의 큰 그림을 씀
    export(FX, os.path.join(HERE, "..", "party"), sys.argv[1:])

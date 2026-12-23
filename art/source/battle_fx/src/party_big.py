"""동료 대표 스킬, 크게 (C-227 ② 2판): 시간 t (0 ~ 1)로 이어 그림. 실행: python party_big.py [이름 ...] → ../party_big/*.png + frames.txt
pack.lua가 게임으로 내보냄. 미리보기 = show_party.py"""
import os, sys
from silk import *
from party import IRON, EARTH, STEEL, TEAL, NIGHT, IVORY, FIRE

FX = {}
RUST = ramp("1c0f0c", "3e2018", "6a3a26", "9a5c38", "c98a56", "efc48e")
METAL = ramp("14131a", "2a2a36", "464858", "6a6e82", "9399ae", "c2c8d8", "eef1f8")
GILD = ramp("2a1606", "5c3510", "94601e", "cf9632", "f3cb62", "fff3c0")
ENAMEL = ramp("0a1430", "142a5e", "1f4596", "3a6ccc", "6f9cea", "b8d4fc")


def fx(w, h, n, ms, cx, cy):
    def deco(fn): FX[fn.__name__] = (lambda f, i, k: fn(f, i / (k - 1)), w, h, n, [ms] * n, cx, cy); return fn
    return deco


# ══ 브람 ══
@fx(224, 176, 30, 50, 112, 146)
def maw(f, t):
    """발 = (0, 0). 0 ~ .24 땅이 갈라짐 · .24 ~ .36 턱이 솟음 · .38 물림 · ~ .8 버팀 · 부서짐"""
    BITE = .38; r = random.Random(3); k = key(t, (0, 0), (.22, 1), (.82, 1), (1, 0))
    heat = key(t, (0, .2), (.3, 1), (BITE, 1.3), (.6, .7), (1, 0))
    for q in range(11):  # 갈라진 틈: 가장자리는 들리고 속은 달아오름
        a = q / 11 * math.tau + .15; x, y = 0, 2; l = r.uniform(46, 86) * k; pts = [(x, y)]
        for j in range(5): x, y = x + math.cos(a) * l / 5, y + math.sin(a) * l / 5 * .3; pts.append((x, y)); a += r.uniform(-.55, .55)
        if l > 6: f.poly(lock(pts, lambda u: 3.4 * (1 - u) + .4, 5), EARTH[0]); (f.poly(lock(pts, lambda u: (1.8 * (1 - u) + .2) * min(heat, 1), 5), FIRE[2]), f.poly(lock(pts[:4], lambda u: .9 * (1 - u) * min(heat, 1) + .1, 5), FIRE[4])) if heat > .2 else None
    rise = key(t, (.16, 0), (.27, 1.14), (.31, 1), (.8, 1), (.95, .9)); shut = key(t, (0, 0), (.30, .06), (.345, -.05), (BITE, 1.05), (.42, .95), (.46, 1.01), (1, 1)); jig = math.sin(t * 160) * key(t, (BITE, 2.6), (.62, 0))
    if rise > .03 and t < .97:
        g = Frame(f.w, f.h, f.cx, f.cy)
        for s in (1, -1):
            def J(u, l):
                a = (8 + 84 * u, (7 - 32 * math.sin(u * 1.75)) * rise - l + (1 - rise) * 12); b = (5 + 39 * math.sin(math.pi * min(u * .92 + .06, 1)) ** .72 - l, 7 - 120 * u); return (s * (a[0] + (b[0] - a[0]) * shut) + jig, a[1] + (b[1] - a[1]) * shut)
            for q in range(8):  # 이빨: 휜 송곳니
                u = .13 + q * .108 + (.05 if s > 0 else 0); l = (27, 19, 24, 17)[q % 4]; p0, p1 = J(u - .042, 1), J(u + .042, 1); m1, m2, tip = J(u - .02, l * .55), J(u + .05, l * .55), J(u + .045, l); paint(g, curve([p0 + (1,), m1, tip + (1,), m2, p1 + (1,)], True, 5), [METAL[2], METAL[4], METAL[5], METAL[6], METAL[6]], 2.2, 1.3, .55)
            back = [J(u / 20, -11 + 5 * u / 20) for u in range(21)]; rim = [J(u / 20, 1.5) for u in range(21)]
            paint(g, back + rim[::-1], METAL, 3.6, 1.5, .44, [([J(u / 6, -7 + 3 * u / 6) for u in range(7)], 1.6, .30), ([J(u / 6, -1.2) for u in range(7)], 1.6, -.34)])
            for q in range(6): x, y = J(.08 + q * .17, -4.4 + 2 * q / 6); g.disc(x, y, 2.4, INK); g.disc(x, y, 1.7, RUST[3]); g.px(x - 1, y - 1, RUST[5])
            for q in range(5): x, y = J(r.uniform(.05, .95), r.uniform(-8, 0)); g.disc(x, y, 1.3, RUST[2 + q % 2])  # 녹
        for z, c in ((11, INK), (10, METAL[2]), (8.4, METAL[4]), (6, METAL[2]), (4.6, RUST[3]), (2.4, METAL[0])): g.disc(jig, 6, z, c)
        g.disc(jig - 3, 3, 2, METAL[6])
        for s in (-1, 1):
            for j in range(9): x, y = s * (14 + j * 7.5) + jig, 9 + math.sin(j * .9 + t * 20) * 1.6 + j * .5; g.disc(x, y, 3.4, INK, sy=.75); g.ring(x, y, 2.4, 1.6, METAL[4 if j % 2 else 3], sy=.7)
        if 0 <= t - BITE < .036: g.a[g.a[..., 3] > 0] = (*METAL[6], 255)
        if t > .8: scatter_iron(f, g, (t - .8) / .17)
        else: f.over(g)
    plume(f, 0, 6, (t - .15) / .5, 22, 84, 30, EARTH, 5, 12); plume(f, 0, 6, (t - BITE) / .5, 18, 100, 46, EARTH, 6, 13)
    shards(f, 0, 4, (t - .17) / .5, 26, 100, EARTH, 7, -2.9, -.25, 7, 110); shards(f, 0, -50, (t - BITE) / .42, 24, 92, METAL, 8, size=4.5, fall=80); shards(f, 0, -44, (t - BITE) / .36, 20, 74, BLOOD, 9, size=3.4, fall=74)
    if t > BITE: streaks(f, 0, -50, (t - BITE) / .16, 22, 30, 112, 3.4, FIRE, 10); f.ring(0, 4, 24 + 84 * ease((t - BITE) / .2), max(6 - 34 * (t - BITE), .1), EARTH[4], sy=.26, keep=1.1 - (t - BITE) / .24)
    glow(f, FIRE[3], 7, key(t, (0, .3), (.3, 1), (BITE, 1.7), (.5, .8), (1, 0)), 140)


def scatter_iron(f, g, u):
    g.a[(g.N * .6 + (g.Y + 130) / 150 * .4) < u * 1.15] = 0; f.over(g)


# ══ 브란 ══
def _crest(f, x, y, z, sweep, alpha):
    """금테 두른 법랑 방패: 십자 + 사자 갈기 같은 새김"""
    sh = lambda k: curve([(x + a * z * k, y + b * z * k) + ((1,) if c else ()) for a, b, c in ((-29, -34, 1), (-14, -36, 0), (0, -43, 1), (14, -36, 0), (29, -34, 1), (30, -4, 0), (22, 22, 0), (0, 44, 1), (-22, 22, 0), (-30, -4, 0))])
    paint(f, sh(1.10), GILD, 4 * z, 1.5, .45, alpha=alpha); paint(f, sh(.97), METAL, 3.4 * z, 1.5, .42, line=GILD[0], alpha=alpha)
    paint(f, sh(.84), ENAMEL, 9 * z, 1.25, .42, [([(x - 21 * z, y + (-30 + sweep) * z), (x + 23 * z, y + (-46 + sweep) * z)], 7 * z, .42)] if sweep < 90 else (), line=GILD[1], alpha=alpha)
    for s in (-1, 1):  # 새김: 날개깃 다섯
        for q in range(5): a = math.radians(-58 + q * 27); paint(f, lock([(x + s * 8 * z, y - 2 * z), (x + s * (8 + 9 * math.cos(a)) * z, y + (-2 + 10 * math.sin(a)) * z), (x + s * (7 + 17 * math.cos(a)) * z, y + (-3 + 18 * math.sin(a)) * z)], lambda u: (2.5 * (1 - u * .8)) * z, 5), GILD[1:], 1.8 * z, 1.2, .5, line=ENAMEL[0], alpha=alpha)
    cross = [(-3.4, -29), (3.4, -29), (2.6, -12), (17, -13.5), (17, -5), (2.6, -6), (3.6, 29), (0, 34), (-3.6, 29), (-2.6, -6), (-17, -5), (-17, -13.5), (-2.6, -12)]; paint(f, [(x + a * z, y + b * z) for a, b in cross], [METAL[3], METAL[4], METAL[5], METAL[6], METAL[6]], 2.6 * z, 1.5, .5, line=ENAMEL[0], alpha=alpha)
    for z0, c in ((6.4, GILD[0]), (5.6, GILD[3]), (4.2, GILD[1]), (3.4, BLOOD[3])): f.disc(x, y - 9 * z, z0 * z, c, alpha)
    f.disc(x - 1.2 * z, y - 10.4 * z, 1.2 * z, BLOOD[5], alpha)


@fx(176, 208, 32, 50, 88, 180)
def aegis_back(f, t):
    """발 = (0, 0). 방패의 혼: .2에 내리꽂힘"""
    HIT = .2; y = key(t, (0, -176), (.12, -120), (HIT, -56), (.24, -62), (.28, -58), (.7, -60), (1, -72)); g = Frame(f.w, f.h, f.cx, f.cy)
    if t < HIT:  # 떨어지는 빛 꼬리
        for q in range(7): X = (q - 3) * 9; g.ribbon(lambda u: (X + math.sin(u * 5 + q) * 1.5, y - 30 - (30 + 26 * (q % 3)) * u), 3.6, 0, 1, [(1.3, STEEL[1]), (1, STEEL[2]), (.5, STEEL[4])], taper=.5, steps=40)
    if t < .93: _crest(g, 0, y, 1.0 + key(t, (HIT, .10), (.28, 0)), key(t, (.28, -20), (.55, 95)), 232)
    if 0 <= t - HIT < .035: g.a[g.a[..., 3] > 0] = (*STEEL[5], 255)
    if t < .1: g.fade(.35 + t * 6)
    if t > .66: g.a[(g.N * .7 + (g.Y + 110) / 120 * .3) < (t - .66) / .27] = 0
    f.over(g)
    if t > .7: shards(f, 0, -58, (t - .68) / .32, 30, 62, ENAMEL, 12, size=3.6, fall=-46)
    if HIT < t < .9:  # 뒤에서 도는 문양 고리
        k = key(t, (HIT, .3), (.32, 1), (.7, 1), (.9, 0)); d = np.hypot(f.X, f.Y - y); a = np.arctan2(f.Y - y, f.X) + t * 2.4
        for R, w, m, c in ((66, 1.6, 0, STEEL[4]), (60, 1.2, 0, STEEL[3]), (63, 5, 24, STEEL[4])):
            q = (np.abs(d - R * k) < w / 2 if not m else (np.abs(d - R * k) < 2.6) & (np.mod(a * m / math.tau, 1) < .28)) & (f.a[..., 3] == 0) & (f.N < k * 1.05); f.a[q] = (*c, 190)
    if t > HIT: streaks(f, 0, y, (t - HIT) / .2, 20, 44, 112, 3, STEEL, 13)
    glow(f, STEEL[3], 8, key(t, (0, .6), (HIT, 1.5), (.35, .75), (.7, .6), (1, 0)), 165)


def _blade(f, x, h, lean, k):
    """땅에서 솟는 빛의 검: 밝은 면 · 어두운 면이 갈린 긴 날 + 금 날밑"""
    if h < 5: return
    w = 5.2; P = lambda a, u: (x + a + lean * u, 5 - h * u); L, R, T = [P(-w, 0), P(-w * .8, .58)], [P(w, 0), P(w * .8, .58)], P(0, 1)
    f.poly([P(-w - 1.4, 0), P(-w * .8 - 1.4, .58), (T[0], T[1] - 3), P(w * .8 + 1.4, .58), P(w + 1.4, 0)], STEEL[0])
    f.poly([*L, T, P(0, 0)], STEEL[4]); f.poly([*R, T, P(0, 0)], STEEL[2]); f.poly([P(-w * .45, 0), P(-w * .4, .6), T, P(0, 0)], STEEL[5]); f.poly([P(0, .06), P(1.7, .1), P(.9, .74)], STEEL[1])
    if h > 24: paint(f, curve([P(-12, .20) + (1,), P(-6, .15), P(0, .17), P(6, .15), P(12, .20) + (1,), P(6, .08), P(0, .06), P(-6, .08)], True, 4), GILD, 2, 1.4, .55); f.disc(*P(0, .12), 1.8, BLOOD[4])


@fx(296, 192, 32, 50, 84, 164)
def aegis(f, t):
    """발 = (0, 0), 오른쪽. 충격파 → 빛의 검이 줄지어 솟음 → 바람이 되감기며 끌어옴"""
    HIT = .2; r = random.Random(14)
    for q in range(3):
        u = (t - HIT - q * .03) / .3
        if 0 < u < 1: f.ring(0, 2, 14 + (96 - q * 18) * ease(u), 6 * (1 - u) + .5, STEEL[5 - q], sy=.24, keep=1.15 - u)
    for q in range(10):
        s0 = .235 + q * .030; u = (t - s0) / .34; x = 28 + q * 18.5; H = 50 + 34 * abs(math.sin(q * 2.3)) + q * 1.6
        if 0 < u < 1: _blade(f, x, H * key(u, (0, 0), (.14, 1.12), (.22, 1), (.72, 1), (1, 0)), 9 + 9 * math.sin(q * 1.9), 1); shards(f, x, 2, u * 1.2, 5, 34, STEEL, 20 + q, -2.8, -.3, 3.6, 46)
    plume(f, 40, 6, (t - .25) / .5, 12, 60, 16, STEEL, 15, 8); plume(f, 130, 6, (t - .4) / .45, 14, 70, 18, STEEL, 16, 8)
    for q in range(9):  # 되감기는 바람: 적 쪽에서 브란에게
        u = (t - .50 - q * .026) / .32
        if 0 < u < 1: y0 = -14 - q * 9.5; a = 206 - 40 * (q % 3); path = lambda v: (key(v, (0, a), (1, 6)), y0 + math.sin(v * 7 + q) * 7 * (1 - v) + (-34 - y0) * v * v * .85); f.ribbon(path, 4.4 * (1 - u ** 3), ease(u) * .95, clamp(ease(u) * .95 + .62 * math.sin(math.pi * u) + .03), [(1.45, STEEL[1]), (1, STEEL[3]), (.6, STEEL[4]), (.28, STEEL[5])], taper=1.0, steps=80)
    for k in range(34):
        s0 = r.uniform(.5, .74); u = (t - s0) / .24; x0, y0 = r.uniform(90, 206), r.uniform(-100, 0)
        if 0 < u < 1: e = u * u; f.px(x0 + (4 - x0) * e, y0 + (-46 - y0) * e, STEEL[4 + k % 2], size=2 if u < .7 else 1)
    glow(f, STEEL[3], 6, key(t, (HIT, 1.2), (.6, .9), (1, 0)), 170)


# ══ 세라 ══
def _hawk(f, x, y, flap, z=1.0, alpha=255):
    """바람의 매: 오른쪽으로 낢, 날개를 활짝. (x, y) = 부리"""
    P = lambda a, b: (x + a * z, y + b * z); beat = .80 + .26 * math.sin(flap)
    for q in range(5): a = math.pi + (q - 2) * .17; paint(f, lock([P(-34, 1), P(-34 + 15 * math.cos(a), 1 + 15 * math.sin(a)), P(-34 + 27 * math.cos(a), 1 + 27 * math.sin(a))], lambda u: (2 + 1.2 * math.sin(u * 3.1)) * z, 5), TEAL[1:], 2.4 * z, 1.3, .5, line=TEAL[0], alpha=alpha)
    for s, cols, b in ((1, TEAL[:5], beat * .74), (-1, TEAL[1:], beat)):  # 먼 날개 · 가까운 날개
        S, J = (-20, s * 3), (-9 - 5 * (1 - b), s * 27 * b)
        for n, l0, l1, wd in ((9, 45, 22, 3.6), (7, 25, 14, 3.2)):  # 긴 깃 · 덮깃
            for q in range(n):
                k = q / (n - 1); bx, by = J[0] + (S[0] - J[0]) * k, J[1] + (S[1] - J[1]) * k; a = math.pi + s * (-1.02 * b * (1 - k) ** .8 - .04); l = l0 + (l1 - l0) * k; c, d = math.cos(a), math.sin(a)
                paint(f, lock([P(bx, by), P(bx + c * l * .55 - s * d * 1.5, by + d * l * .55), P(bx + c * l, by + d * l + s * -2)], lambda u: wd * z * (1 - u) ** .45 + .3, 6), cols if n == 9 else cols[1:] + cols[-1:], 2.4 * z, 1.3, .48, line=TEAL[0], alpha=alpha)
        paint(f, lock([P(*S), P((S[0] + J[0]) / 2 + 4, (S[1] + J[1]) / 2), P(*J), P(J[0] - 12, J[1] + s * 5 * b)], lambda u: 3.8 * z * (1 - u * .65), 6), cols[2:] + cols[-1:], 2.8 * z, 1.4, .55, line=TEAL[0], alpha=alpha)
    paint(f, curve([P(-2, -1), P(-8, -5.6), P(-15, -5), P(-24, -6), P(-36, -1), P(-38, 2), P(-26, 6), P(-14, 5), P(-7, 3.6)]), TEAL[1:], 4 * z, 1.4, .55, line=TEAL[0], alpha=alpha)
    paint(f, curve([P(-4, -2.4), P(2, -1.4), P(3, 3) + (1,), P(-1, 1.6), P(-5, 1.6)], True, 5), GILD[2:], 1.6 * z, 1.3, .55, alpha=alpha); f.poly([P(-11, -3.4), P(-5.6, -1.6), P(-9, -.6)], INK); f.px(*P(-8, -2), GILD[5], size=2)


@fx(144, 136, 16, 50, 72, 68)
def gather(f, t):
    """활에 바람을 모음. (0, 0) = 화살촉"""
    r = random.Random(30)
    for q in range(8):
        a0 = q * math.tau / 8 + t * 4.4; R = 62 * (1 - ease(t) * .82); f.ribbon(lambda u: (math.cos(a0 + u * 2) * R * (1 - .55 * u), math.sin(a0 + u * 2) * R * (1 - .55 * u) * .85), 3.4 - (q % 2) * 1.2, 0, clamp(t * 2.6), [(1.4, TEAL[1]), (1, TEAL[2]), (.62, TEAL[3]), (.28, TEAL[5])], taper=.8, steps=70)
    for q in range(26):  # 빨려 드는 깃털
        u = (t * 1.6 + r.random()) % 1; a = r.uniform(0, math.tau) + u * 1.6; x, y = pol(a, 66 * (1 - u) + 4)
        if q % 4 == 0 and u < .8: p, w = pol(a + 1.9, 4.5 * (1 - u * .5)), pol(a + 3.4, 1.6); f.poly([(x - p[0], y - p[1]), (x + w[0], y + w[1]), (x + p[0], y + p[1]), (x - w[0], y - w[1])], TEAL[4])
        else: f.px(x, y, TEAL[4 + q % 2], size=2 if u > .5 else 1)
    k = key(t, (.3, 0), (.85, 1), (1, 1.3))
    if k > 0: f.disc(0, 0, 7 * k, TEAL[3]); f.disc(0, 0, 5 * k, TEAL[4]); f.disc(-.6, -.6, 3 * k, TEAL[5])
    if t > .82: u = (t - .82) / .18; f.ring(0, 0, 10 + 46 * ease(u), 5 * (1 - u) + .8, TEAL[5]); streaks(f, 0, 0, u * .7, 12, 8, 62, 2.4, TEAL, 31)
    glow(f, TEAL[3], 6, .6 + t, 150)


@fx(224, 160, 8, 45, 200, 80)
def hawk(f, t):
    """화살이 매가 되어 낢. (0, 0) = 부리"""
    w = t * 7 / 8 * math.tau
    for q in range(7): f.ribbon(lambda u: (-52 - (142 - 16 * abs(q - 3)) * u, (q - 3) * 3.4 * (1 + 1.4 * u) + math.sin(u * 8 - w + q * 1.3) * 8 * u), 4.4 - abs(q - 3) * .6, 0, 1, [(1.4, TEAL[1]), (1, TEAL[2]), (.62, TEAL[3]), (.24, TEAL[5])], taper=.5, steps=90)
    _hawk(f, 0, 0, w + .6, 1.18)
    r = random.Random(32)
    for q in range(16): u = (t + r.random()) % 1; f.px(-20 - 170 * u, r.uniform(-22, 22) * (1 + u * .6), TEAL[4 + q % 2], size=2 if u < .5 else 1)
    glow(f, TEAL[3], 6, 1, 150)


@fx(232, 208, 32, 50, 116, 124)
def gale(f, t):
    """횃불에 맞음: 불이 회오리에 풀려 빨려 올라감. (0, 0) = 불꽃"""
    if t < .12:
        k = 1 - t / .12; f.disc(0, 0, 26 * k + 4, FIRE[4]); f.disc(0, 0, 18 * k + 2, FIRE[5])
    streaks(f, 0, 0, t / .26, 26, 10, 104, 4, TEAL, 33); streaks(f, 0, 0, t / .2, 14, 8, 66, 3.4, FIRE, 34)
    r = random.Random(35)
    for q in range(12):  # 회오리: 뒤쪽 줄은 어둡게, 앞쪽 줄은 밝게
        s0 = q * .018; a, b = clamp((t - .34 - s0) / .5), clamp((t - .05 - s0) / .34); hot = q % 4 == 0; ph = q * .83; tilt = q * .4
        if a >= b: continue
        for front in (0, 1):
            pal = FIRE if hot and t < .55 else (IRON if hot else TEAL); lay = [(1.4, pal[0]), (1, pal[1]), (.6, pal[2])] if not front else [(1.4, pal[1]), (1, pal[2]), (.66, pal[3]), (.3, pal[5])]
            def P(u): w = u * 9 + ph + t * 13; return math.cos(w) * (7 + 52 * u ** 1.15) + math.sin(t * 5 + u * 3) * 7 * u, 44 - 140 * u + math.sin(w) * (2 + 11 * u), math.sin(w)
            seg = [];
            for j in range(121):
                u = a + (b - a) * j / 120; X, Y, d = P(u); ok = (d > 0) == bool(front)
                if ok: seg.append((X, Y))
                if (not ok or j == 120) and seg:
                    if len(seg) > 5: S = seg; f.ribbon(lambda v: S[min(int(v * (len(S) - 1)), len(S) - 1)], ((4.6 if q % 3 else 3.2) if front else 3) * (1 - t * .35), 0, 1, lay, taper=.45, steps=len(S) * 2, keep=1.25 - max(t - .6, 0) * 2.4)
                    seg = []
    for q in range(3):
        u = (t - .08 - q * .06) / .4
        if 0 < u < 1: f.ring(0, 48, 12 + (86 - q * 14) * ease(u), 5 * (1 - u) + .5, TEAL[4 - q % 2], sy=.25, keep=1.15 - u)
    for q in range(44):  # 휩쓸리는 불티 · 깃털 · 잎
        s0 = r.uniform(.05, .4); u = (t - s0) / r.uniform(.35, .55); w = r.uniform(0, 7) + u * 11; R = r.uniform(12, 72) * clamp(u * 2); x, y = math.cos(w) * R, 40 - 130 * u * r.uniform(.5, 1) + math.sin(w) * R * .22
        if 0 < u < 1:
            c = (FIRE if q % 3 == 0 and u < .6 else TEAL); z = 3.4 * (1 - u * .5)
            if q % 3: p, v = pol(w * 1.7, z), pol(w * 1.7 + 1.6, z * .4); f.poly([(x - p[0], y - p[1]), (x + v[0], y + v[1]), (x + p[0], y + p[1]), (x - v[0], y - v[1])], c[4 if q % 2 else 3])
            else: f.px(x, y, c[4], size=2)
    plume(f, 0, 46, (t - .1) / .5, 16, 78, 20, TEAL[0:1] + IRON[1:], 36, 9); plume(f, 0, -60, (t - .55) / .45, 12, 34, 40, IRON, 37, 9, 1)
    glow(f, FIRE[3] if t < .2 else TEAL[3], 7, key(t, (0, 1.8), (.2, 1), (.7, .8), (1, 0)), 150)


# ══ 카스 ══
def _chain(f, p0, p1, k0, k1, sag, z=1.0):
    """굵은 사슬: 앞고리와 옆고리가 번갈아"""
    L = math.hypot(p1[0] - p0[0], p1[1] - p0[1]); n = max(int(L / (6.6 * z)), 2); a = math.atan2(p1[1] - p0[1], p1[0] - p0[0]); c, s = math.cos(a), math.sin(a)
    for j in range(n + 1):
        u = j / n
        if not k0 <= u <= k1: continue
        x, y = p0[0] + (p1[0] - p0[0]) * u, p0[1] + (p1[1] - p0[1]) * u + math.sin(u * math.pi) * sag
        O = lambda q, w, h: (x + math.cos(q) * w * c - math.sin(q) * h * s, y + math.cos(q) * w * s + math.sin(q) * h * c)
        if j % 2 == 0:
            for w, h, col in ((5.4, 4.1, INK), (4.6, 3.3, METAL[3])): f.poly([O(q / 14 * math.tau, w * z, h * z) for q in range(14)], col)
            f.poly([O(q / 12 * math.tau, 2.6 * z, 1.4 * z) for q in range(12)], NIGHT[0]); hx, hy = O(3.9, 3.6 * z, 2.5 * z); f.px(hx, hy, METAL[6]); hx, hy = O(4.6, 3.6 * z, 2.5 * z); f.px(hx, hy, METAL[5])
        else:
            for w, h, col in ((4.8, 1.9, INK), (4.0, 1.1, METAL[4])): f.poly([O(q / 12 * math.tau, w * z, h * z) for q in range(12)], col)


def _lock(f, x, y, z, glowk):
    ring = lambda u: (x + math.cos(math.pi * (1 + u)) * 9.5 * z, y - 10 * z + math.sin(math.pi * (1 + u)) * 12 * z)
    paint(f, lock([(x - 9.5 * z, y - 4 * z)] + [ring(q / 8) for q in range(9)] + [(x + 9.5 * z, y - 4 * z)], lambda u: 2.9 * z, 4), METAL, 2.4 * z, 1.6, .5)
    paint(f, curve([(x - 15 * z, y - 9 * z, 1), (x, y - 11 * z), (x + 15 * z, y - 9 * z, 1), (x + 15.5 * z, y + 5 * z), (x + 9 * z, y + 15 * z), (x, y + 19 * z, 1), (x - 9 * z, y + 15 * z), (x - 15.5 * z, y + 5 * z)]), METAL, 4.4 * z, 1.7, .42)
    paint(f, curve([(x - 11.5 * z, y - 6 * z, 1), (x, y - 7.4 * z), (x + 11.5 * z, y - 6 * z, 1), (x + 11.6 * z, y + 4 * z), (x + 6.6 * z, y + 11.6 * z), (x, y + 14.6 * z, 1), (x - 6.6 * z, y + 11.6 * z), (x - 11.6 * z, y + 4 * z)]), NIGHT[1:], 5 * z, 1.2, .4, line=METAL[1])
    for s in (-1, 1): paint(f, lock([(x + s * 3 * z, y + 1 * z), (x + s * 9 * z, y - 4 * z), (x + s * 9.5 * z, y + 3 * z), (x + s * 5.5 * z, y + 7 * z)], lambda u: 1.3 * z * (1 - u * .6), 6), METAL[3:], 1.2 * z, 1, .6, line=None)
    f.disc(x, y + .5 * z, 4.4 * z, METAL[5]); f.disc(x, y + .5 * z, 3.2 * z, INK); f.poly([(x - 1.6 * z, y + 1 * z), (x + 1.6 * z, y + 1 * z), (x + 2.8 * z, y + 9 * z), (x - 2.8 * z, y + 9 * z)], INK)
    if glowk > .05: f.disc(x, y + .5 * z, 2.2 * z * glowk, NIGHT[4]); f.disc(x, y + .5 * z, 1.1 * z * glowk, NIGHT[5]); f.poly([(x - .7 * z, y + 2 * z), (x + .7 * z, y + 2 * z), (x + 1.4 * z, y + 7.4 * z), (x - 1.4 * z, y + 7.4 * z)], NIGHT[4])
    for a, b in ((-12.4, -6.6), (12.4, -6.6), (0, 16)): f.disc(x + a * z, y + b * z, 1.4 * z, METAL[6])


@fx(248, 200, 36, 45, 124, 112)
def execute(f, t):
    """가운데 = 가슴. 0 ~ .36 다섯 번 벰 · .34 ~ .5 사슬 · .52 자물쇠 · 조임 · 부서짐"""
    LOCK = .52
    if .3 < t < .96:  # 바닥의 봉인 원
        k = key(t, (.3, .2), (.46, 1), (.84, 1), (.96, 0)); d = np.hypot(f.X, (f.Y - 58) / .27); a = np.arctan2((f.Y - 58) / .27, f.X) - t * 3
        for R, w in ((80, 2.4), (72, 1.5), (46, 1.8)): f.a[(np.abs(d - R * k) < w) & (f.N < k + .05)] = (*NIGHT[3], 230)
        q = (np.abs(d - 76 * k) < 4.5) & (np.mod(a * 20 / math.tau, 1) < .3); f.a[q] = (*NIGHT[4], 230)
        for j in range(6): x0, y0 = pol(j * math.tau / 6 + t * 3, 72 * k, .27); x1, y1 = pol((j + 2) * math.tau / 6 + t * 3, 72 * k, .27); f.line(x0, 58 + y0, x1, 58 + y1, NIGHT[3])
    for q, (a, l, oy, s) in enumerate(((-.55, 92, 2, 1), (.68, 96, -6, -1), (-1.28, 74, 0, 1), (.10, 108, 10, -1), (-.86, 104, -2, 1))):
        u = (t - q * .062) / .17
        if not 0 < u < 1: continue
        c0, s0 = math.cos(a), math.sin(a); bow = 38 * s; path = lambda v, o=0: ((v - .5) * 2 * l * c0 * s - s0 * (bow * (math.sin(math.pi * v) - .62) + o), oy + (v - .5) * 2 * l * s0 * s + c0 * (bow * (math.sin(math.pi * v) - .62) + o))
        p0, p1 = clamp(u * 1.7 - .72), clamp(u * 4.2)
        for o, th, pal in ((-7 * s, 2.2, NIGHT[:4]), (5 * s, 1.6, NIGHT[1:5])): f.ribbon(lambda v: path(v, o), th, clamp(p0 + .05), clamp(p1 - .08), [(1, pal[-2]), (.5, pal[-1])], taper=.8, steps=90)
        f.ribbon(path, 8.4 * (1 - u * .8), p0, p1, [(1.35, NIGHT[0]), (1.05, NIGHT[1]), (.86, NIGHT[2]), (.62, NIGHT[3]), (.40, NIGHT[4]), (.22, NIGHT[5])], taper=1.0, steps=170)
        mx, my = path(.5); streaks(f, mx * .3, my * .4, u * 1.1, 9, 6, 58, 2.2, NIGHT, 40 + q, a - .5, a + .5) if u < .8 else None; shards(f, 0, 0, u, 7, 62, BLOOD, 50 + q, a - .8, a + .8, 3.4, 40)
    if .34 < t < .97:
        g = Frame(f.w, f.h, f.cx, f.cy); tight = key(t, (LOCK, 0), (LOCK + .03, 1.2), (LOCK + .07, .9), (.6, 1)); jig = math.sin(t * 190) * key(t, (LOCK, 2.4), (.7, 0))
        for q, a in enumerate((-2.72, -1.98, -1.16, -.42, .34, 2.8)): s0 = .34 + q * .018; k = ease((t - s0) / .1); p = pol(a, 122, .86); b = pol(a, 15, .9); _chain(g, p, (b[0] + jig, b[1]), 0, k, 13 * (1 - tight), 1.0) if t > s0 else None
        if t > .45:
            for row, dy in enumerate((-19, -7, 5, 17)): w = key(t, (.45 + row * .012, 34), (.5 + row * .012, 19)); _chain(g, (-w + jig, dy - 2), (w + jig, dy + 3), 0, 1, 6, .92)
        if t > .46: y = key(t, (.46, -120), (LOCK, 2), (LOCK + .03, -3), (LOCK + .06, 0)); _lock(g, jig, y, key(t, (.46, 1.5), (LOCK, 1.18), (.6, 1.0)), key(t, (LOCK, 0), (LOCK + .02, 1.6), (.62, .8), (.84, 1)))
        if 0 <= t - LOCK < .03: g.a[g.a[..., 3] > 0] = (*NIGHT[5], 255)
        if t > .84: g.a[g.N < (t - .84) / .12] = 0
        f.over(g)
    if t > LOCK: u = t - LOCK; streaks(f, 0, 0, u / .2, 26, 22, 122, 3.6, NIGHT, 60); shards(f, 0, 0, u / .34, 22, 92, METAL, 61, size=4, fall=70); f.ring(0, 58, 20 + 98 * ease(u / .2), max(6 - 30 * u, .1), NIGHT[5], sy=.27, keep=1.1 - u / .22); plume(f, 0, 60, u / .4, 16, 92, 24, NIGHT, 62, 10)
    if t > .84: shards(f, 0, 0, (t - .84) / .16, 26, 80, METAL, 63, size=3.4, fall=40)
    glow(f, NIGHT[3], 7, key(t, (0, 1), (LOCK, 1.7), (.62, .8), (1, 0)), 165)


# ══ 엘린 ══
GLASS = [ramp("4a1020", "8c1e38", "c8405c", "ee8496", "ffd0d4"), ramp("5a3208", "a0641a", "dc9c34", "f8d070", "fff4c4"), ramp("14285a", "2a529c", "5488d2", "94bcf0", "dcecff"), ramp("3a3426", "7a704e", "b8ae84", "e8e0ba", "fffcea")]


@fx(208, 216, 40, 50, 104, 188)
def rose_back(f, t):
    """발 = (0, 0). 스테인드글라스 장미창이 피어남"""
    k = key(t, (0, 0), (.12, 1), (.82, 1), (1, 0)); cy = -74; R = 68 * key(t, (.06, .1), (.17, 1.1), (.22, .97), (.27, 1), (1, 1.02))
    for q in range(5):  # 창에서 쏟아지는 빛살 (비스듬히)
        x = (q - 2) * 17 + 5 * math.sin(t * 5 + q); w = 7 + 3 * math.sin(q * 2 + t * 6); f.poly([(x * .5 - w * .35 * k, -188), (x * .5 + w * .35 * k, -188), (x * 1.35 + w * k, 4), (x * 1.35 - w * k, 4)], IVORY[3], 50 if q % 2 else 74)
    if t > .06:
        g = Frame(f.w, f.h, f.cx, f.cy); turn = t * .5; X, Y = g.X, g.Y - cy; d = np.hypot(X, Y); a = np.arctan2(Y, X) + turn
        g.a[d < R] = (*rgb("1a1420"), 225)
        def ring(r0, r1, m, off, glass, point):
            s = np.mod(a * m / math.tau + off, 1); n = np.floor(np.mod(a * m / math.tau + off, len(glass))).astype(int); u = (d / R - r0) / (r1 - r0); half = .44 * np.clip(np.sin(np.clip(u, 0, 1) * math.pi * (.5 + .5 * point)) if point < 1 else np.minimum(np.clip(u * 4, 0, 1), np.sqrt(np.clip((1 - u) * 1.9, 0, 1))), 0, 1)
            on = (u > 0) & (u < 1) & (np.abs(s - .5) < half - .035); shine = .5 + .30 * (1 - np.abs(s - .5) * 3) + .22 * np.cos(u * 3.1) - .16 * (X * .55 + Y * .8) / R + (g.N - .5) * .16 + key(t, (.13, .5), (.3, 0))
            for q, pal in enumerate(glass): z = on & (n == q); g.a[z] = np.concatenate([np.array(pal, np.uint8)[np.clip((shine[z] * 5).astype(int), 0, 4)], np.full((z.sum(), 1), 240, np.uint8)], 1)
        ring(.64, .94, 16, 0, (GLASS[0], GLASS[1]), 1); ring(.64, .80, 16, .5, (GLASS[3], GLASS[3]), 1); ring(.32, .62, 8, 0, (GLASS[2], GLASS[1]), 1); ring(.32, .47, 8, .5, (GLASS[0], GLASS[3]), 1); ring(0, .29, 8, 0, (GLASS[3], GLASS[1]), .3)
        for q, w in ((.97, 5), (.63, 2.6), (.305, 2.6)):  # 돌테 · 금테
            m = np.abs(d - R * q) < w / 2 + .9; g.a[m] = (*GILD[0], 255); z = np.abs(d - R * q) < w / 2; s = .55 - (X * .55 + Y * .83) / R * .5; g.a[z] = np.concatenate([np.array(GILD, np.uint8)[np.clip((s[z] * 6).astype(int), 1, 5)], np.full((z.sum(), 1), 255, np.uint8)], 1)
        for q in range(16): x, y = pol(q / 16 * math.tau - turn, R * 1.05); paint(g, curve([(x * .97, cy + y * .97), (x + y * .05, cy + y - x * .05), (x * 1.10, cy + y * 1.10, 1), (x - y * .05, cy + y + x * .05)], True, 4), GILD, 1.8, 1.2, .55)
        for z, c in ((8, GILD[0]), (7, GILD[3]), (5, GILD[5]), (3, IVORY[5])): g.disc(0, cy, z * R / 68, c)
        if t < .15: g.fade((t - .06) / .09)
        if t > .78: g.a[(g.N * .75 + .25 * d / 70) < (t - .78) / .2] = 0
        f.over(g)
    if t > .17: streaks(f, 0, cy, (t - .16) / .18, 26, 66, 112, 3, IVORY, 70)
    if t > .78: shards(f, 0, cy, (t - .78) / .22, 34, 74, GLASS[1] + [IVORY[5]], 71, size=3.6, fall=60); shards(f, 0, cy, (t - .78) / .22, 20, 70, GLASS[0] + [IVORY[5]], 72, size=3.4, fall=60)
    glow(f, IVORY[3], 8, key(t, (.05, .3), (.17, 1.7), (.3, .75), (.8, .7), (1, 0)), 175)


@fx(208, 216, 40, 50, 104, 188)
def rose(f, t):
    """발 = (0, 0). 앞 층: 붕대가 감겨 오르고 꽃잎 · 물결 · 떠오르는 빛"""
    a, b = clamp((t - .52) / .36), clamp((t - .2) / .42); T = 3.4
    if a < b:
        for front in (0, 1):
            seg = []
            for j in range(241):
                u = a + (b - a) * j / 240; w = u * math.tau * T + .6; x, y, d = math.cos(w) * (25 - 5 * u), -8 - 74 * u, math.sin(w); ok = (d > -.02) == bool(front)
                if ok: seg.append((x, y + d * 6.5))
                if (not ok or j == 240) and seg:
                    if len(seg) > 6:
                        S = seg; pts = S[::max(len(S) // 8, 1)] + [S[-1]]; paint(f, lock(pts, lambda v: 3.5, 4), IVORY[2:] if front else [IVORY[0], IVORY[1], IVORY[1], IVORY[2]], 2.6, 1.1, .62 if front else .45, [([(p[0], p[1] + 1.4) for p in pts], .8, -.34), ([(p[0], p[1] - 1.6) for p in pts], .7, .2)], line=IVORY[0])
                    seg = []
    for q in range(4):
        u = (t - .16 - q * .11) / .34
        if 0 < u < 1: f.ring(0, 0, 14 + 72 * ease(u), 4.6 * (1 - u) + .5, IVORY[5 - q % 2], sy=.27, keep=1.15 - u)
    r = random.Random(73)
    for q in range(46):  # 꽃잎: 두 톤, 하늘거리며 떨어짐
        s0 = r.uniform(.1, .6); u = (t - s0) / r.uniform(.34, .5); x0 = r.uniform(-88, 88); z = r.uniform(3, 5)
        if 0 < u < 1:
            x, y, w = x0 + math.sin(u * 6 + q) * 12, -176 + 172 * u if q % 3 else -8 - 130 * u, u * 7 + q; pal = GLASS[0] if q % 3 else GLASS[3]; p, v = pol(w, z), pol(w + 1.57, z * (.25 + .3 * abs(math.sin(u * 9 + q))))
            f.poly([(x - p[0], y - p[1]), (x + v[0], y + v[1]), (x + p[0], y + p[1]), (x - v[0], y - v[1])], pal[2]); f.poly([(x - p[0], y - p[1]), (x + v[0], y + v[1]), (x + p[0], y + p[1])], pal[4])
    for q in range(26):
        s0 = r.uniform(.2, .7); u = (t - s0) / .3
        if 0 < u < 1: x = r.uniform(-34, 34) + math.sin(u * 8 + q) * 3; y = -6 - 104 * u; f.line(x, y, x, y + 5 * (1 - u), IVORY[4]); f.px(x, y, IVORY[5], size=2 if u < .5 else 1)
    z = key(t, (.30, 0), (.36, 1.5), (.42, 1), (.76, 1), (.84, 0))
    if z > .1: y = -160 - 6 * t; paint(f, [(a * z, y + b * z) for a, b in ((-3.6, -14), (3.6, -14), (3, -4), (12, -5), (12, 2.4), (3, 1.4), (3.8, 15), (-3.8, 15), (-3, 1.4), (-12, 2.4), (-12, -5), (-3, -4))], [IVORY[3], IVORY[4], IVORY[5], IVORY[5]], 2.6, 1.4, .6, line=GILD[2])
    glow(f, IVORY[3], 5, key(t, (.1, .5), (.4, 1), (.8, .7), (1, 0)), 200)


if __name__ == "__main__":
    export(FX, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "party_big"), sys.argv[1:])

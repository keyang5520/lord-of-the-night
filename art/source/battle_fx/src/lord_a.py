"""영주 이펙트 앞쪽: 낚아채기 · 장막 · 유혹 (C-227). lord.py가 불러 씀."""
from kit import *

FX = {}


def fx(w, h, n, ms, cx=None, cy=None):
    def deco(fn):
        FX[fn.__name__] = (fn, w, h, n, ms if isinstance(ms, list) else [ms] * n, cx, cy)
        return fn
    return deco


def rnd(k=0): return random.Random(218 + k)


# ── 낚아채기 ─────────────────────────────────
def _claw(f, i, z, lines):
    """손톱자국. z = 크기, lines = 줄 수. 셀수록 크고, 살점처럼 튀는 피가 많음"""
    a = [0, 0, 0, 0, .3, .55, .75, .88][i]; b = [.55, .9, 1, 1, 1, 1, 1, 1][i]; wide = 12 * z ** .7
    r = rnd(1); t = i / 7
    if i >= 1:  # 손톱이 지나간 쪽 (오른쪽 아래)으로 뿜는 피: 줄기 + 방울
        for k in range(int(5 * z * z)):
            an, sp = r.uniform(-.5, 1.1), r.uniform(34, 58) * z; go = ease(t * 1.5)
            u0, u1 = max(go - .5, 0) + t * .3, go
            if t < .8: f.ribbon(lambda u: (math.cos(an) * sp * u + 4, math.sin(an) * sp * u + 20 * t * u * u), 1.5 * z ** .6, u0, u1, [(1, BLOOD[2 + k % 2])], taper=1.4, steps=60)
        for k in range(int(18 * z * z)):
            an, sp = r.uniform(-.9, 1.3), r.uniform(12, 52) * z
            x, y = math.cos(an) * sp * ease(t) + 6, math.sin(an) * sp * ease(t) + 34 * t * t - 4
            if r.random() > t * .8 - .1: f.px(x, y, BLOOD[3 if k % 3 else 2], size=(3 if k % 7 == 0 and z > 1.3 else 2) if k % 3 == 0 and t < .75 else 1)
    for k in range(lines):
        ox, bow = (k - (lines - 1) / 2) * wide - 4, (13 - k * 1.5) * z
        jag = .1 * (k % 2)  # 줄마다 길이가 다르게
        def path(q, ox=ox, bow=bow): return (ox + (17 - 26 * q) * z + bow * math.sin(math.pi * q), (-31 + 62 * q) * z)
        lay = [(1.45, BLOOD[0]), (1.1, BLOOD[2]), (.85, BLOOD[3]), (.5, BLOOD[4])] + ([(.3, BLOOD[5])] if i < 4 else [])
        f.ribbon(path, (3.4 if i < 5 else 2.6) * z ** .75, max(a, jag * .6), clamp(b - .05 * k - jag * .4), lay, keep=[1, 1, 1, 1, 1, .85, .6, .3][i])
    if i in (1, 2) and z > 1.2:  # 센 한 대: 터지는 빛살
        for q in range(8):
            an = q / 8 * math.tau + .3; l = (34 + 12 * (q % 2)) * z * (1 if i == 1 else .8); sx, sy = pol(an + math.pi / 2, 2.4 * z)
            x, y = pol(an, 16 * z); f.poly([(x - sx, y - sy), pol(an, l), (x + sx, y + sy)], BLOOD[5 if i == 1 else 4])


CLAW_MS = [30, 40, 60, 50, 50, 60, 70, 80]


@fx(104, 88, 8, CLAW_MS)
def claw(f, i, n): _claw(f, i, 1, 4)


@fx(136, 112, 8, CLAW_MS)
def claw_2(f, i, n): _claw(f, i, 1.3, 4)


@fx(168, 136, 8, CLAW_MS)
def claw_3(f, i, n): _claw(f, i, 1.6, 5)


@fx(208, 168, 8, CLAW_MS)
def claw_4(f, i, n): _claw(f, i, 2, 5)


@fx(56, 56, 6, [40, 50, 60, 60, 70, 80])
def gash(f, i, n):
    """한 획에 베인 적"""
    a, b = [0, 0, 0, .2, .5, .75][i], [.6, 1, 1, 1, 1, 1][i]
    f.ribbon(lambda t: (-25 + 50 * t, 9 - 18 * t), 5 - i * .5, a, b, [(1.3, BLOOD[1]), (1, BLOOD[3]), (.6, BLOOD[4]), (.35, BLOOD[5])], keep=[1, 1, 1, 1, .7, .4][i])
    r = rnd(2); t = i / 5
    for k in range(20):
        an, sp = r.uniform(-2.4, .3), r.uniform(8, 27)
        x, y = math.cos(an) * sp * ease(t), math.sin(an) * sp * ease(t) + 24 * t * t
        if i and r.random() > t - .25: f.px(x, y, BLOOD[2 + k % 2], size=2 if k % 3 == 0 and t < .7 else 1)


# ── 장막 ────────────────────────────────────
@fx(120, 112, 14, 55)
def veil(f, i, n):
    """박쥐 떼가 불을 덮고 흩어짐"""
    r = rnd(3)
    core = [0, 8, 15, 21, 24, 23, 18, 10, 0, 0, 0, 0, 0, 0][i]
    if core:
        q0 = rnd(20 + i // 2); balls = [(math.cos(k * 2.4) * core * q0.uniform(.3, .85), math.sin(k * 2.4) * core * q0.uniform(.25, .7), core * q0.uniform(.3, .55)) for k in range(12)]
        for x, y, q in balls: f.disc(x, y, q + 1.5, VEIL[2])
        for x, y, q in balls: f.disc(x, y, q, VEIL[1])
        for x, y, q in balls: f.disc(x, y + 1.5, q - 3, VEIL[0])
    if i >= 6:  # 꺼진 불의 연기 두 줄기
        k = (i - 6) / 7
        smoke(f, 0, 6, k, VEIL)
    for k in range(17):
        a0 = r.uniform(0, math.tau); far = r.uniform(34, 52); big = k % 3 != 0
        if i <= 5:
            d, a = far * (1 - ease(i / 5)) + 13, a0 + i * .38
        else:
            u = (i - 5) / 8; d, a = 13 + far * ease(u) * .95, a0 + 1.9 + u * .9
        x, y = math.cos(a) * d, math.sin(a) * d * .82 - (max(i - 6, 0)) * 1.6
        if i >= 11 and k % (15 - i) == 0: continue
        bat(f, x, y, i + k, big)


@fx(24, 16, 4, 60)
def bat_fly(f, i, n):
    bat(f, 0, 0, i)


@fx(112, 64, 8, 130)
def mist(f, i, n):
    """밤안개 한 덩이 (반복). 여러 개를 겹쳐 놓음"""
    r = rnd(4); w = math.tau * i / n
    layers = []
    for y0, spread, size, m, base in ((-2, 38, 13, 11, 1), (7, 34, 10, 10, 2), (13, 26, 7, 8, 3)):
        balls = []
        for k in range(m):
            u = r.uniform(-1, 1); q = size * (1 - .5 * u * u) * r.uniform(.6, 1.1)
            balls.append((u * spread + math.cos(w + k) * 2.5, y0 + r.uniform(-5, 4) + math.sin(w + k * 2) * 1.2, q))
        layers.append((balls, base))
    for balls, base in layers:
        for x, y, q in balls: f.disc(x, y, q, VEIL[base], sy=.62)
        for x, y, q in balls: f.disc(x - 1, y - 2, q * .62, VEIL[base + 1], sy=.5)
    on = f.a[..., 3] > 0
    f.a[on, 3] = 130
    d = (f.X / 52) ** 2 + ((f.Y - 4) / 26) ** 2  # 가장자리는 점점이
    f.a[d + (f.B - .5) * .55 > .92] = 0
    for k in range(3):  # 흐르는 결
        y = -4 + k * 8; u0 = -30 + k * 14 + math.sin(w + k) * 5
        for x in range(int(24 - k * 3)): f.px(u0 + x, y + math.sin(x * .28 + w + k) * 1.5, VEIL[4], 170 if x % 5 else 90)


def _dark_moon(f, R):
    f.disc(0, 0, R, VEIL[0])
    for x, y, q in ((9, 6, 5), (-9, 10, 4), (3, -13, 4), (15, -8, 3)): f.disc(x, y, q, VEIL[1])
    inside = f.X ** 2 + f.Y ** 2 <= R * R
    f.put(inside & ((f.X + 2.4) ** 2 + (f.Y - 2.4) ** 2 > R * R), GOLD[4])  # 오른쪽 위 가는 빛
    f.put(inside & ((f.X - 1.6) ** 2 + (f.Y + 1.6) ** 2 > R * R), VEIL[3])


def _corona(f, R, i, k):
    r = rnd(5)
    for q in range(26):
        a = q / 26 * math.tau; l = (6 + 11 * r.random() + 4 * math.sin(i * math.tau / 6 + q * 2.4)) * k
        x, y = pol(a, R - 1); tx, ty = pol(a + .10, R + l); s = pol(a + math.pi / 2, 2.6)
        f.poly([(x - s[0], y - s[1]), (tx, ty), (x + s[0], y + s[1])], VEIL[2 + (q % 2)])
    f.ring(0, 0, R + 2.5, 3, VEIL[4]); f.ring(0, 0, R + 1.5, 1.4, GOLD[5])


@fx(112, 112, 10, [60, 60, 60, 60, 60, 60, 70, 60, 70, 80])
def eclipse(f, i, n):
    """달이 가려짐: 검은 원이 금빛 달을 덮음"""
    R = 27; s = ease(i / 7); show = clamp((i + 1) / 3)
    if i >= 6: _corona(f, R, i, [0, 0, 0, 0, 0, 0, .6, 1.5, 1.2, 1][i])
    f.disc(0, 0, R + 1, INK if show >= 1 else VEIL[1])
    f.disc(0, 0, R, GOLD[4]); f.disc(-3, -3, R - 5, GOLD[5])
    for x, y, q in ((9, 6, 5), (-9, 10, 4), (3, -13, 4), (15, -8, 3), (-4, 1, 3)): f.disc(x, y, q, GOLD[3])
    f.put(((f.X - (1 - s) * 58) ** 2 + (f.Y + (1 - s) * 14) ** 2 <= (R + .6) ** 2) & (f.X ** 2 + f.Y ** 2 <= R * R + 1), VEIL[0])
    if i >= 7: _dark_moon(f, R)
    if show < 1: f.fade(show)
    if i == 7: star(f, 19, -19, 12, GOLD[4], GOLD[5])


@fx(112, 112, 6, 110)
def eclipse_on(f, i, n):
    _corona(f, 27, i, 1); _dark_moon(f, 27)


@fx(12, 12, 6, 90)
def mote(f, i, n):
    """떠도는 어둠 조각 (달 가리기 둘레)"""
    r = [1, 2, 3, 3, 2, 1][i]
    f.disc(0, 0, r + 1, VEIL[1]); f.disc(0, 0, r, VEIL[3])
    if r > 1: f.px(-1, -1, VEIL[5])


def _hand(f, g, lift, k=1.0):
    """아래에서 올라온 그림자 손. g = 쥔 정도 (0 폄 ~ 1 주먹), (0, 0) = 불씨"""
    h = Frame(f.w, f.h, f.cx, f.cy); oy = lift
    dark, mid, hi = VEIL[0], VEIL[1], VEIL[3]
    def bone(x0, y0, x1, y1, w0, w1):
        for c, d, o in ((mid, 0, 0), (VEIL[2], -1.3, -.7)):
            for j in range(13):
                t = j / 12; h.disc(x0 + (x1 - x0) * t + o, y0 + (y1 - y0) * t + o, max(w0 + (w1 - w0) * t + d, .6), c)
    def finger(bx, by, lean, l, w):
        """세 마디: 쥐면 둘째 · 셋째 마디가 앞으로 접혀 내려옴"""
        p = [(bx, by)]; bend = 0
        for q, (seg, fold) in enumerate(((l, .12), (l * .8, .72), (l * .62, 1.0))):
            bend += fold * g * math.pi * .56
            x, y = p[-1]; p.append((x + lean * seg * (1 - .5 * g) * (1 if q == 0 else math.cos(bend) * .8), y - seg * math.cos(min(bend, math.pi)) * (1 - .12 * g)))
        s = Frame(f.w, f.h, f.cx, f.cy); nonlocal h; keep = h; h = s
        for q in range(3): bone(*p[q], *p[q + 1], w - q * .7, w - .5 - q * .8)
        for x, y in p[1:3]: s.disc(x - .6, y - .6, 1.5, hi)            # 마디
        (x, y), (px, py) = p[3], p[2]; d = math.hypot(x - px, y - py) or 1; ux, uy = (x - px) / d, (y - py) / d
        s.poly([(x - uy * 2, y + ux * 2), (x + ux * 7, y + uy * 7), (x + uy * 2, y - ux * 2)], VEIL[4]); s.line(x, y, x + ux * 6, y + uy * 6, VEIL[5])  # 손톱
        s.outline(dark); h = keep; h.over(s)
    h.poly([(-9, 34 + oy), (-13, 15 + oy), (12, 14 + oy), (10, 34 + oy), (7, 60 + oy), (-6, 60 + oy)], mid)
    h.poly([(-8, 33 + oy), (-12, 16 + oy), (-1, 15 + oy), (-4, 60 + oy), (-6, 60 + oy)], VEIL[2])
    for x in (-8, -2, 4): h.line(x, 19 + oy, x + 1, 29 + oy, dark)       # 손등 힘줄
    h.outline(dark)
    for bx, lean, l, w in ((9, .34, 11, 3.4), (3.5, .1, 13.5, 3.8), (-3, -.12, 13, 3.8), (-9.5, -.36, 10.5, 3.4)): finger(bx, 15 + oy, lean, l, w)
    # 엄지: 오른쪽에서 가로질러 덮음
    t = Frame(f.w, f.h, f.cx, f.cy); keep, h = h, t
    a = (11, 27 + oy); b = (19 - 3 * g, 16 + oy + 2 * g); c = (20 - 17 * g, 6 + oy + 9 * g)
    bone(*a, *b, 4, 3.4); bone(*b, *c, 3.3, 2.2); t.disc(b[0] - .6, b[1] - .6, 1.5, hi)
    d = math.hypot(c[0] - b[0], c[1] - b[1]); ux, uy = (c[0] - b[0]) / d, (c[1] - b[1]) / d
    t.poly([(c[0] - uy * 2, c[1] + ux * 2), (c[0] + ux * 6, c[1] + uy * 6), (c[0] + uy * 2, c[1] - ux * 2)], VEIL[4]); t.outline(dark); h = keep; h.over(t)
    if k < 1: h.fade(k)
    f.over(h)


@fx(80, 120, 13, [45, 45, 45, 45, 45, 40, 90, 70, 60, 60, 60, 70, 80], 40, 56)
def snuff(f, i, n):
    """그림자 손이 솟아 불씨를 움켜쥠. (0, 0) = 횃불 끝"""
    g = [0, 0, .05, .25, .6, .9, 1, 1, .97, .95, .9, .9, .9][i]; lift = [44, 24, 8, 0, 0, 1, 3, 3, 6, 12, 20, 30, 40][i]
    if i < 6:
        q = [7, 7, 7, 6, 5, 4][i]; f.disc(0, 0, q, GOLD[2]); f.disc(0, 1, q - 2, GOLD[3]); f.disc(0, 2, max(q - 4, 1), GOLD[5]); f.poly([(-q + 2, -2), (i % 2, -q - 5), (q - 2, -2)], GOLD[3])
    if i < 12: _hand(f, g, lift, [1, 1, 1, 1, 1, 1, 1, 1, 1, .85, .55, .25][i])
    if i in (5, 6):  # 손가락 사이로 새는 마지막 빛
        for a in (-2.5, -1.9, -1.2, -.6):
            x, y = pol(a, 15); f.line(x, y, *pol(a, 24 if i == 6 else 19), GOLD[4 if i == 5 else 3])
    if i >= 6: smoke(f, 0, -4, (i - 6) / 6, VEIL, 1, rise=44)


# ── 유혹 ────────────────────────────────────
def _heart(f, x, y, big=1):
    rows = [".xx.xx.", "xhhxxxx", "xhxxxxx", ".xxxxx.", "..xxx..", "...x..."] if big else ["x.x", "xxx", ".x."]
    f.stamp(rows, x, y, {"x": LURE[4], "h": LURE[5]})


@fx(112, 88, 13, [50, 50, 50, 50, 50, 60, 60, 60, 60, 60, 60, 70, 80])
def whisper(f, i, n):
    """속삭임: 왼쪽에서 온 분홍 숨결이 머리를 한 바퀴 반 감고 귓속으로 스며듦. (0, 0) = 머리"""
    t = i / 12
    def path(u, off=0.0):  # 앞 40%는 다가옴, 뒤는 감김
        if u < .4:
            q = u / .4; return (-54 + 32 * q, 20 - 26 * q + math.sin(q * 5 + off) * (6 - 4 * q) + off * 3)
        q = (u - .4) / .6; a = math.pi + .25 + q * math.tau * 1.45; r = 23 - 17 * q; return (math.cos(a) * r, math.sin(a) * r * .5 - 1 + off * (1 - q) * 3)
    for off, th, d in ((1.0, 3.2, .05), (-1.0, 3.2, .1), (0, 5.2, 0)):
        a, b = clamp(t * 1.55 - .55 - d), clamp(t * 1.75 - d)
        f.ribbon(lambda u: path(u, off), th, a, b, [(1.3, LURE[1]), (1, LURE[2]), (.72, LURE[3]), (.4, LURE[4])] + ([(.18, LURE[5])] if off == 0 else []), taper=.7, steps=240)
    r = rnd(31)
    for k in range(12):  # 숨결에서 떨어지는 꽃잎 같은 조각
        u = r.random(); b = t * 1.75 - u
        if 0 < b < .5:
            x, y = path(u); x += r.uniform(-4, 4); y += r.uniform(-7, 1) - b * 16; f.px(x, y, LURE[4 if b < .25 else 3], size=2 if b < .25 else 1)
    if 9 <= i <= 11:  # 홀리는 순간: 가슴이 한 번 뜀
        _heart(f, 0, -16 - (i - 9) * 4, 1)


@fx(48, 28, 8, 90)
def lure_on(f, i, n):
    """홀린 동안 머리 위: 도는 분홍 소용돌이"""
    w = -math.tau * i / n
    f.ribbon(lambda t: pol(w + t * 11, 1 + 12 * t, .42), 1.8, 0, 1, [(1.5, LURE[1]), (.9, LURE[3]), (.45, LURE[4])], taper=.35, steps=260)
    for k in range(3):
        x, y = pol(w + k * math.tau / 3, 19, .42)
        if k == 0: _heart(f, x, y - 2, 0)
        else: f.px(x, y - 1, LURE[5], size=2)


@fx(20, 20, 6, 60)
def wisp(f, i, n):
    """영주에게서 날아가는 속삭임 조각"""
    a = i / 6 * math.tau
    for k in range(3):
        x, y = pol(a + k * math.tau / 3, 6); f.disc(x, y, 1.4, LURE[3])
    f.disc(0, 0, 4, LURE[2]); f.disc(0, 0, 3, LURE[4]); f.disc(-.5, -.5, 1.3, LURE[5])


def _puppet(f, i, show, sway, cut=0.0):
    """발 = (0, 0) 기준. 조종대는 위"""
    by = -112 + (1 - show) * -14
    tilt = 3.2 * math.sin(sway); ends = [(-17, -26), (-6, -44), (6, -44), (17, -26)]; tops = [-21, -8, 8, 21]
    for k, ((ex, ey), tx) in enumerate(zip(ends, tops)):
        sx, sy = tx, by + 3 + tilt * tx / 21; ey += tilt * tx / 14
        reach = clamp(show * 1.5 - .4); m = 90
        for j in range(int(m * reach) + 1):
            t = j / m; x = sx + (ex - sx) * t + math.sin(math.pi * t) * math.sin(sway + k) * 2; y = sy + (ey - sy) * t
            if cut:
                y += (cut * cut * 30 if t > .5 else -cut * 14); x += (k - 1.5) * cut * 5 * t
                if (j * 7 + k) % 10 < cut * 9: continue
            glint = not cut and (t * 3 - i / 8 * 3 - k * .25) % 1 < .16
            f.px(x - 1, y, LURE[0]); f.px(x + 2, y, LURE[0]); f.px(x + 1, y, LURE[2]); f.px(x, y, LURE[5] if glint else LURE[4])
            if glint: f.px(x - 1, y, LURE[4])
        if reach >= 1 and not cut:
            f.disc(ex, ey, 2.6, LURE[2]); f.disc(ex, ey, 1.5, LURE[5])
    if cut: by -= cut * 8
    g = Frame(f.w, f.h, f.cx, f.cy)
    g.poly([(-25, by - 2 - tilt), (25, by - 2 + tilt), (25, by + 2 + tilt), (-25, by + 2 - tilt)], GOLD[1])
    g.line(-25, by - 2 - tilt, 25, by - 2 + tilt, GOLD[2]); g.line(-25, by - 1 - tilt, 25, by - 1 + tilt, GOLD[2])
    g.poly([(-3, by - 9), (2, by - 9), (2, by + 7), (-3, by + 7)], GOLD[1]); g.line(-3, by - 9, -3, by + 7, GOLD[2])
    for x in tops: g.px(x, by + 1 + tilt * x / 21, LURE[4], size=2)
    g.outline()
    if cut: g.fade(1 - cut * .8)
    if show < 1: g.fade(show + .2)
    f.over(g)


@fx(72, 136, 7, 55, 36, 130)
def puppet(f, i, n): _puppet(f, i, (i + 1) / 7, i * .5)


@fx(72, 136, 8, 95, 36, 130)
def puppet_on(f, i, n): _puppet(f, i, 1, math.tau * i / 8)


@fx(72, 136, 7, 60, 36, 130)
def puppet_off(f, i, n): _puppet(f, i, 1, 0, (i + 1) / 7)


@fx(88, 64, 10, [45, 45, 45, 50, 60, 70, 70, 70, 70, 80])
def tether(f, i, n):
    """올가미가 몸을 조임. 가운데 = 가슴"""
    r = [38, 31, 24, 18, 15, 16, 15, 16, 17, 18][i]; k = [.5, .8, 1, 1, 1, 1, 1, .8, .5, .25][i]
    for q, dy in enumerate((0, 7, -6) if i >= 3 else (0,)):
        def path(t):
            x, y = pol(i * .9 + q + t * math.tau * 1.04, r - q * 1.5, .36)
            return (x, y + dy + math.sin(t * 25 + i) * .8)
        f.ribbon(path, 2.1, 0, 1, [(1.6, LURE[0]), (1, LURE[2]), (.5, LURE[4])], taper=.25, keep=k, steps=260)
    if 3 <= i <= 6:
        for q in range(8):
            a = q / 8 * math.tau + .2; x, y = pol(a, 24 + (i - 3) * 5, .7); tx, ty = pol(a, 30 + (i - 3) * 6, .7)
            f.line(x, y, tx, ty, LURE[4 if i < 5 else 3])

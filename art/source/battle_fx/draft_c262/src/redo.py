"""C-262 시안: 속삭임 · 피의 표식 · 불씨 삼키기 다시 그림. 붓은 battle_fx/src/kit.py 그대로.
실행: python redo.py <battle_fx/src 폴더> <내보낼 폴더>"""
import os, sys
sys.path.insert(0, sys.argv[1])
from lord_a import *
from lord_a import _hand

NEW = {}


def new(name, w, h, ms, cx=None, cy=None):
    def deco(fn):
        NEW[name] = (fn, w, h, len(ms), ms, cx, cy)
        return fn
    return deco


# ── 속삭임: 귀 옆에 떠오른 입술이 속삭이고, 숨결 세 가닥이 귀로 들어감 ──────────
EAR = (-3, 30)  # 기준점은 머리 위 20칸 (dark_skill_fx의 head 자리)이라 귀는 그만큼 아래


def _lips(f, x, y, gap, k):
    """살짝 벌어지는 입술 (정면에서 조금 돌아봄). gap = 벌어진 칸, k = 남은 정도"""
    g = Frame(f.w, f.h, f.cx, f.cy)
    g.disc(x, y, 13, LURE[0], sy=.62); g.disc(x - 1, y, 10.5, LURE[1], sy=.6)
    g.poly([(x - 9, y), (x + 9, y), (x + 6, y + gap + 1), (x - 6, y + gap + 1)], INK)
    g.poly([(x - 10, y), (x - 5, y - 4), (x - 2, y - 5), (x, y - 3.4), (x + 2, y - 5), (x + 5, y - 4), (x + 10, y), (x + 4, y - .6), (x - 4, y - .6)], LURE[3])
    g.poly([(x - 9, y + gap), (x - 4, y + gap + .6), (x + 4, y + gap + .6), (x + 9, y + gap), (x + 5, y + gap + 4.4), (x, y + gap + 5.4), (x - 5, y + gap + 4.4)], LURE[3])
    g.line(x - 6, y - 3, x - 3, y - 4, LURE[4]); g.line(x + 2, y - 4, x + 5, y - 3, LURE[4])
    g.line(x - 4, y + gap + 2, x + 1, y + gap + 2, LURE[5])
    if gap >= 3:
        for s in (-1, 1): g.poly([(x + s * 4 - 1.4, y), (x + s * 4 + 1.4, y), (x + s * 4, y + 3.4)], BONE[3])  # 송곳니
    if k < 1: g.fade(k)
    f.over(g)


@new("whisper", 112, 96, [50, 50, 60, 70, 60, 60, 60, 60, 60, 60, 60, 60, 70, 80], 60, 34)
def whisper(f, i, n):
    ex, ey = EAR; mx, my = ex - 32, ey + 1
    k = [.35, .75, 1, 1, 1, 1, 1, 1, 1, .8, .5, .2, 0, 0][i]
    t = (i - 2) / 8
    if 0 < t <= 1.3:  # 숨결 세 가닥: 입술에서 부풀어 나와 귀 한 점으로 모임
        for q, amp in enumerate((-7, 6, 0)):
            def path(u, amp=amp): return (mx + 11 + (ex - mx - 11) * u, my + 1 + (ey - my - 1) * u + amp * math.sin(math.pi * u) + 2.4 * math.sin(u * 9 - i * .9) * (1 - u))
            f.ribbon(path, 2.2 if amp == 0 else 1.3, clamp(t * 1.5 - .62 - q * .07), clamp(t * 1.9 - q * .08), [(1.5, LURE[1]), (1, LURE[3]), (.6, LURE[4])] + ([(.4, LURE[5])] if amp == 0 else []), taper=.6)
    if k: _lips(f, mx, my, [0, 0, 1, 3, 4, 2, 4, 3, 1, 0, 0, 0, 0, 0][i], k)
    if i >= 8:  # 홀리는 순간: 고리가 머리를 조이고 눈에 분홍빛이 듦
        u = (i - 8) / 5; r = 19 - 13 * ease(u)
        f.ring(ex + 3, ey, r, 2.6, LURE[2], sy=.55, keep=1.1 - u * .6); f.ring(ex + 3, ey, r, 1.2, LURE[5 if i < 10 else 4], sy=.55, keep=1.1 - u * .6)
        if i < 13: star(f, ex + 1, ey, [5, 7, 5, 3, 2][i - 8], LURE[4], LURE[5])
        z = rnd(5)
        for q in range(9):
            a = z.random() * math.tau; x, y = pol(a, r + 5 + 9 * u, .6)
            if z.random() > u: f.px(ex + 3 + x, ey + y - 8 * u, LURE[4 if q % 2 else 3], size=1 + q % 2)


def _bite(f, z, run):
    """송곳니 자국 둘 (lord.py와 같음). run = 흘러내린 길이"""
    for s in (-1, 1):
        x, y = s * 5.5 * z, s * 4.5 * z
        l = y + run * (1 if s < 0 else .62)
        f.line(x, y, x, l, BLOOD[2], 3); f.line(x, y, x, l, BLOOD[3], 2); f.disc(x + .8, l, 2.2, BLOOD[3]); f.px(x, l - 1, BLOOD[5])
        f.disc(x, y, 3.1 * z, BLOOD[2]); f.disc(x, y, 2.3 * z, BLOOD[4]); f.disc(x + .3, y + .3, 1.3 * z, INK)


# ── 피의 표식: 물고 → 피가 날개를 채우고 → 두근 → 문장이 줄어들며 머리 위로 ─────────
WING = [(2, -3), (8, -7), (13, -15), (14, -23), (17, -17), (27, -13), (35, -5), (39, 3), (33, 2), (29, 11), (24, 3), (17, 13), (13, 4), (7, 9), (4, 3), (0, 7)]  # 어깨 · 손목 가시 · 날개 끝 · 톱니 막


def _crest(f, x, y, z, fill=1.0, hot=0.0):
    """속이 찬 박쥐 날개 문장. fill = 가운데부터 채워진 정도"""
    g = Frame(f.w, f.h, f.cx, f.cy)
    P = lambda s, pts: [(x + s * a * z, y + b * z) for a, b in pts]
    for s in (-1, 1):
        g.poly(P(s, WING), BLOOD[2])
        g.poly(P(s, [(2, -3), (8, -7), (15, -17), (27, -13), (39, 3), (27, -8), (16, -11), (9, -2), (3, 1)]), BLOOD[3])
    if fill < 1: g.a[np.abs(g.X - x) > 39 * z * fill + (g.N - .5) * 8] = 0
    if z > .45:
        for s in (-1, 1):  # 날개뼈
            for a, b in ((29, 11), (17, 13), (7, 9)):
                if a * z < 37 * z * fill: g.line(x + s * 15 * z, y - 15 * z, x + s * a * z, y + b * z, BLOOD[1], 1)
    for s in (-1, 1):
        pts = P(s, [(3, -3), (8, -7), (15, -17), (27, -13), (39, 3)])
        for (a, b), (c, d) in zip(pts, pts[1:]):
            if max(abs(a - x), abs(c - x)) <= 38 * z * fill: g.line(a, b, c, d, BLOOD[5 if hot > .5 else 4], 2 if z > .6 else 1)
    if hot: g.a[(g.a[..., :3] == BLOOD[2]).all(-1) & (g.a[..., 3] > 0)] = (*BLOOD[3 if hot < .8 else 4], 255)
    g.outline(BLOOD[0]); f.over(g)


@new("mark", 96, 144, [50, 40, 60, 50, 50, 60, 60, 90, 50, 50, 50, 60], 48, 104)
def mark(f, i, n):
    if i in (2, 3): f.ring(0, 0, 12 + (i - 2) * 9, 3 - (i - 2), BLOOD[5 if i == 2 else 4], keep=1 if i == 2 else .7)
    if 3 <= i <= 6: _crest(f, 0, -2, [.94, 1, 1, 1.12][i - 3], [.35, .7, 1, 1][i - 3], 1 if i == 6 else 0)
    if i == 7: _crest(f, 0, -2, 1)
    if i >= 8:  # 문장이 줄어들며 머리 위 자리로 (77칸 위)
        u = [.2, .55, .85, 1][i - 8]; _crest(f, 0, -2 - 75 * u, 1 - .56 * u)
        z = rnd(8)
        for q in range(12):
            v = u - z.random() * .5
            if v > 0: f.px(z.uniform(-12, 12) * (1 - v), -2 - 75 * v + 10, BLOOD[3 if q % 2 else 4], size=2 if q % 3 == 0 else 1)
    if 1 <= i <= 9:
        g = Frame(f.w, f.h, f.cx, f.cy); _bite(g, 1.25, clamp((i - 1) / 6) * 22)
        if i >= 8: g.fade([.6, .25][i - 8])
        f.over(g)
    if i <= 1:
        g = Frame(f.w, f.h, f.cx, f.cy)
        for s in (-1, 1):
            x, y = s * 6.9, s * 5.6 + (-20 if i == 0 else -3)
            g.poly([(x - 5, y - 22), (x + 5, y - 22), (x, y + 6)], BONE[2]); g.poly([(x - 5, y - 22), (x, y - 22), (x, y + 6)], BONE[3])
        g.outline(BLOOD[1]); f.over(g)


# ── 불씨 삼키기: 불꽃이 손안으로 빨려 들고, 쥔 손에서 붉게 달아올라, 핏방울이 되어 나옴 ────
SN_G = [0, 0, .05, .3, .7, 1, 1, 1, 1, .8, .45, .25, .2, .2]
SN_L = [44, 26, 10, 2, 1, 2, 4, 4, 4, 5, 8, 14, 24, 36]


@new("snuff", 96, 128, [45, 45, 45, 50, 50, 45, 70, 60, 60, 60, 70, 70, 70, 80], 48, 62)
def snuff(f, i, n):
    lift = SN_L[i]; k = [1] * 11 + [.8, .5, .22]
    if 3 <= i <= 6:  # 둘레의 빛이 손안으로 빨려 듦: 줄어드는 고리와 끌려오는 불티
        r = [40, 31, 21, 12][i - 3]
        f.ring(0, 2, r, 3, VEIL[1], keep=.8); f.ring(0, 2, r, 1.4, GOLD[3 if i < 5 else 2], keep=.6)
        for q in range(10):
            a = q / 10 * math.tau + i * .35; f.line(*pol(a, r + 2), *pol(a + .12, r + 9), GOLD[4 if q % 2 else 3], 1 + (q % 3 == 0))
    if i < 5:
        q = [8, 8, 8, 7, 5][i]; dy = [0, 0, 1, 4, 8][i]
        f.poly([(-q + 1, dy - 2), ((i % 2) * 2 - 1, dy - q - [9, 10, 12, 16, 18][i]), (q - 1, dy - 2)], GOLD[3]); f.disc(0, dy, q, GOLD[2]); f.disc(0, dy + 1, q - 2, GOLD[3]); f.disc(0, dy + 2, max(q - 4, 1), GOLD[5])
    _hand(f, SN_G[i], lift, k[i])
    if 5 <= i <= 8:  # 삼킨 불이 손가락 사이에서 금빛 → 핏빛
        c = [(GOLD[5], GOLD[4]), (GOLD[4], BLOOD[4]), (BLOOD[4], BLOOD[3]), (BLOOD[3], BLOOD[2])][i - 5]
        for x in (-7, -1, 5): f.line(x, 7 + lift, x + 1, 14 + lift, c[0], 2)
        if i < 8:
            for q in range(7):
                a = -math.pi * (.1 + q * .133); f.line(*pol(a, 16), *pol(a, [28, 25, 20][i - 5]), c[1], 2 if i == 5 else 1)
    if i >= 9:  # 펼친 손 위로 떠오르는 핏방울
        u = (i - 9) / 4; y = -2 - 20 * ease(u)
        g = Frame(f.w, f.h, f.cx, f.cy); z = 1.15
        g.poly([(-4.4 * z, y), (0, y - 10 * z), (4.4 * z, y)], BLOOD[3]); g.disc(0, y + 1.6, 5 * z, BLOOD[3]); g.disc(1.4, y + 3, 3, BLOOD[2]); g.disc(-1.8, y + .6, 1.5, BLOOD[5])
        g.outline(BLOOD[0])
        if i < 13: f.over(g)
        if i == 9: f.ring(0, y, 14, 2, BLOOD[4], keep=.8)
    if i >= 6: smoke(f, -13, 0, (i - 6) / 7, VEIL, 1, n=9, rise=46); smoke(f, 13, 2, (i - 6) / 7, VEIL, 3, n=6, rise=36)


# ── 낚아채기: 바닥에 잠깐 남는 핏자국 ──────────────────────
@new("spatter", 88, 36, [40, 60, 900, 120, 120, 140], 36, 18)
def spatter(f, i, n):
    r = rnd(44); go = [.45, .85, 1, 1, 1, 1][i]
    for q in range(26):
        d = r.random() ** .7 * 46 * go; a = r.uniform(-.55, .55); s = r.uniform(1, 4.4) * (1 - d / 70)
        x, y = -8 + math.cos(a) * d, math.sin(a) * d * .5
        f.disc(x, y, max(s, .8), BLOOD[1 if q % 3 else 2], sy=.5)
        if q % 4 == 0 and d > 14: f.line(x, y, x + 6 * go, y + math.sin(a) * 3, BLOOD[2])
    f.fade([1, 1, 1, .7, .4, .15][i])


if __name__ == "__main__":
    export(NEW, sys.argv[2])

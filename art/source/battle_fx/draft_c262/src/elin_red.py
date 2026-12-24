"""C-262 시안: 엘린의 치료를 붉은빛으로 (사용자 결정 2026-12-24, 까닭은 C-259 5장).
금빛 장미창 → 붉은 장미창 · 십자가 → 붉은 초승달 · 하늘의 빛기둥 없음. 붕대와 꽃잎은 그대로.
실행: python elin_red.py <battle_fx/src 폴더> <내보낼 폴더>"""
import os, sys
sys.path.insert(0, sys.argv[1])
from party_big import *
from party import _petal, IVORY

NEW = {}
# 맞는 이펙트의 선홍과 헷갈리지 않게: 장밋빛과 포도주빛을 섞고, 밝은 곳은 살구빛
ROSE = ramp("2a0610", "6a1226", "a81f38", "e04a5c", "ff9a98", "ffe6dc")
RIM = ramp("1e050d", "4a0c1c", "7c162a", "b52a3e", "e8606a", "ffc4b8")
PANES = [ramp("4a0c1a", "861a30", "c42e48", "ee6a74", "ffc0b8"), ramp("300818", "5c1030", "8e1f48", "bc4468", "ee90a0"),
         ramp("1e0a24", "3c1644", "642a66", "94508e", "d098c0"), ramp("5a2a30", "965058", "cc8484", "eebcb0", "fff0e4")]


def new(name, w, h, ms, cx, cy, by_time=False):
    def deco(fn):
        n = len(ms)
        NEW[name] = ((lambda f, i, k: fn(f, i / (k - 1))) if by_time else fn, w, h, n, ms, cx, cy)
        return fn
    return deco


def crescent(f, x, y, r, line=RIM[0]):
    """붉은 초승달"""
    out = [(x + math.cos(a) * r, y + math.sin(a) * r) for a in np.linspace(-.95, -math.tau + .95, 40)]
    b = math.sin(.95) * r; c = math.cos(.95) * r; q = r * .86; d = math.sqrt(max(q * q - b * b, 0))
    a1 = math.atan2(b, -d); inn = [(x + c + d + math.cos(a) * q, y + math.sin(a) * q) for a in np.linspace(a1, math.tau - a1, 30)]
    paint(f, out + inn, ROSE[2:], r * .3, 1.4, .58, line=line)


@new("rose_back", 208, 216, [50] * 40, 104, 188, True)
def rose_back(f, t):
    """발 = (0, 0). 붉은 스테인드글라스 장미창"""
    cy = -74; R = 68 * key(t, (.06, .1), (.17, 1.1), (.22, .97), (.27, 1), (1, 1.02))
    if t > .06:
        g = Frame(f.w, f.h, f.cx, f.cy); turn = t * .5; X, Y = g.X, g.Y - cy; d = np.hypot(X, Y); a = np.arctan2(Y, X) + turn
        g.a[d < R] = (*rgb("180810"), 225)
        def ring(r0, r1, m, off, glass, point):
            s = np.mod(a * m / math.tau + off, 1); n = np.floor(np.mod(a * m / math.tau + off, len(glass))).astype(int); u = (d / R - r0) / (r1 - r0)
            half = .44 * np.clip(np.sin(np.clip(u, 0, 1) * math.pi * (.5 + .5 * point)) if point < 1 else np.minimum(np.clip(u * 4, 0, 1), np.sqrt(np.clip((1 - u) * 1.9, 0, 1))), 0, 1)
            on = (u > 0) & (u < 1) & (np.abs(s - .5) < half - .035)
            shine = .46 + .30 * (1 - np.abs(s - .5) * 3) + .22 * np.cos(u * 3.1) - .16 * (X * .55 + Y * .8) / R + (g.N - .5) * .16 + key(t, (.13, .5), (.3, 0))
            for q, pal in enumerate(glass): z = on & (n == q); g.a[z] = np.concatenate([np.array(pal, np.uint8)[np.clip((shine[z] * 5).astype(int), 0, 4)], np.full((z.sum(), 1), 240, np.uint8)], 1)
        ring(.64, .94, 16, 0, (PANES[0], PANES[1]), 1); ring(.64, .80, 16, .5, (PANES[3], PANES[3]), 1)
        ring(.32, .62, 8, 0, (PANES[2], PANES[0]), 1); ring(.32, .47, 8, .5, (PANES[0], PANES[3]), 1); ring(0, .29, 8, 0, (PANES[3], PANES[0]), .3)
        for q, w in ((.97, 5), (.63, 2.6), (.305, 2.6)):
            m = np.abs(d - R * q) < w / 2 + .9; g.a[m] = (*RIM[0], 255); z = np.abs(d - R * q) < w / 2; s = .5 - (X * .55 + Y * .83) / R * .5
            g.a[z] = np.concatenate([np.array(RIM, np.uint8)[np.clip((s[z] * 6).astype(int), 1, 5)], np.full((z.sum(), 1), 255, np.uint8)], 1)
        for q in range(16):  # 테 둘레의 가시
            x, y = pol(q / 16 * math.tau - turn, R * 1.05); paint(g, curve([(x * .97, cy + y * .97), (x + y * .05, cy + y - x * .05), (x * 1.12, cy + y * 1.12, 1), (x - y * .05, cy + y + x * .05)], True, 4), RIM, 1.8, 1.2, .5)
        for z, c in ((8, RIM[0]), (7, ROSE[2]), (5, ROSE[3]), (3, ROSE[5])): g.disc(0, cy, z * R / 68, c)
        if t < .15: g.fade((t - .06) / .09)
        if t > .78: g.a[(g.N * .75 + .25 * d / 70) < (t - .78) / .2] = 0
        f.over(g)
    if t > .17: streaks(f, 0, cy, (t - .16) / .18, 26, 66, 112, 3, ROSE, 70)
    if t > .78:
        u = (t - .78) / .22; shards(f, 0, cy, u, 34, 74, PANES[0] + [ROSE[5]], 71, size=3.6, fall=60); shards(f, 0, cy, u, 20, 70, PANES[1] + [ROSE[5]], 72, size=3.4, fall=60)
    glow(f, ROSE[2], 8, key(t, (.05, .3), (.17, 1.7), (.3, .75), (.8, .7), (1, 0)), 120)


@new("rose", 208, 216, [50] * 40, 104, 188, True)
def rose(f, t):
    """발 = (0, 0). 앞 층: 흰 붕대가 감겨 오르고 꽃잎 · 붉은 물결 · 초승달"""
    a, b = clamp((t - .52) / .36), clamp((t - .2) / .42); T = 3.4
    if a < b:
        for front in (0, 1):
            seg = []
            for j in range(241):
                u = a + (b - a) * j / 240; w = u * math.tau * T + .6; x, y, d = math.cos(w) * (25 - 5 * u), -8 - 74 * u, math.sin(w); ok = (d > -.02) == bool(front)
                if ok: seg.append((x, y + d * 6.5))
                if (not ok or j == 240) and seg:
                    if len(seg) > 6:
                        pts = seg[::max(len(seg) // 8, 1)] + [seg[-1]]
                        paint(f, lock(pts, lambda v: 3.5, 4), BONE[1:] + [rgb("fffaf4")] if front else [BONE[0], BONE[0], BONE[1], BONE[1]], 2.6, 1.1, .62 if front else .45,
                              [([(p[0], p[1] + 1.4) for p in pts], .8, -.34), ([(p[0], p[1] - 1.6) for p in pts], .7, .2)], line=BONE[0])
                    seg = []
    for q in range(4):
        u = (t - .16 - q * .11) / .34
        if 0 < u < 1: f.ring(0, 0, 14 + 72 * ease(u), 4.6 * (1 - u) + .5, ROSE[4 - q % 2], sy=.27, keep=1.15 - u)
    r = random.Random(73)
    for q in range(46):
        s0 = r.uniform(.1, .6); u = (t - s0) / r.uniform(.34, .5); x0 = r.uniform(-88, 88); z = r.uniform(3, 5)
        if 0 < u < 1:
            x, y, w = x0 + math.sin(u * 6 + q) * 12, -176 + 172 * u if q % 3 else -8 - 130 * u, u * 7 + q; pal = GLASS[0] if q % 3 else PANES[3]; p, v = pol(w, z), pol(w + 1.57, z * (.25 + .3 * abs(math.sin(u * 9 + q))))
            f.poly([(x - p[0], y - p[1]), (x + v[0], y + v[1]), (x + p[0], y + p[1]), (x - v[0], y - v[1])], pal[2]); f.poly([(x - p[0], y - p[1]), (x + v[0], y + v[1]), (x + p[0], y + p[1])], pal[4])
    for q in range(26):
        s0 = r.uniform(.2, .7); u = (t - s0) / .3
        if 0 < u < 1: x = r.uniform(-34, 34) + math.sin(u * 8 + q) * 3; y = -6 - 104 * u; f.line(x, y, x, y + 5 * (1 - u), ROSE[3]); f.px(x, y, ROSE[4], size=2 if u < .5 else 1)
    z = key(t, (.30, 0), (.36, 1.35), (.42, 1), (.76, 1), (.84, 0))
    if z > .15: crescent(f, 0, -161 - 6 * t, 14 * z)
    glow(f, ROSE[2], 5, key(t, (.1, .5), (.4, 1), (.8, .7), (1, 0)), 130)


@new("revive_back", 144, 152, [60, 60, 60, 60, 70, 70, 80, 80, 80, 80, 80, 80, 80, 90, 90, 100], 72, 136)
def revive_back(f, i, n):
    """일으킬 때 인물 뒤에 뜨는 붉은 달 (앞에 그리면 사람을 가림)"""
    z = [.3, .7, 1.08, 1, 1, 1, 1, 1, 1, 1, 1, 1, .9, .7, .4, 0][i]
    if z:
        g = Frame(f.w, f.h, f.cx, f.cy); y = -62; g.disc(0, y, 41 * z, RIM[0]); g.disc(0, y, 39.5 * z, ROSE[1]); g.disc(-3 * z, y - 3 * z, 34 * z, ROSE[2])
        for a, b, q in ((-15, -13, 7), (13, -20, 5), (17, 9, 8), (-9, 17, 5), (-24, 6, 4)): g.disc(a * z, y + b * z, q * z, ROSE[1])
        if i > 11: g.fade([.75, .5, .25][i - 12] if i < 15 else 0)
        f.over(g)


@new("revive", 144, 152, [60, 60, 60, 60, 70, 70, 80, 80, 80, 80, 80, 80, 80, 90, 90, 100], 72, 136)
def revive(f, i, n):
    """살아 계시죠?: 핏빛 깃 날개가 땅에서 쓰러진 이를 안아 일으킴. 발 = (0, 0)"""
    t = i / 15
    if 2 <= i <= 13:
        o = [.2, .55, .95, 1.1, 1, 1, 1, 1, 1, .95, .9, .8][i - 2]; g = Frame(f.w, f.h, f.cx, f.cy)
        for s in (-1, 1):
            for q in range(8):
                a = math.radians(-62 + q * 17 * o + (1 - o) * 40); l = (58 - q * 4.6) * (.5 + .5 * o)
                for w, c in ((5.2, RIM[0]), (4.4, ROSE[2]), (3.2, ROSE[3]), (1.4, ROSE[4 if q % 2 else 5])): g.ribbon(lambda u: (s * (5 + math.cos(a) * l * u), -50 + math.sin(a) * l * u + 9 * u * u), w, 0, 1, [(1, c)], taper=.55, steps=40)
        g.outline(RIM[0])
        if i > 10: g.fade([.75, .45, .2][i - 11])
        f.over(g)
    for q in range(2): f.ring(0, 0, 12 + 46 * ease(t * 1.4 - q * .15), 3.4 - 2.4 * t, ROSE[4 - q], sy=.3, keep=1.15 - t)
    r = random.Random(228)
    for q in range(20):  # 땅에서 솟는 핏방울과 꽃잎 (하늘에서 내리지 않음)
        u = clamp(t * 1.4 - r.random() * .4); x = r.uniform(-46, 46) + math.sin(u * 5 + q) * 6
        if 0 < u < .95:
            if q % 3: _petal(f, x, -4 - u * 104, u * 4 + q, 3.2, ROSE[4 if q % 2 else 3])
            else: drop(f, x, -4 - u * 90, u < .5)


@new("ember", 24, 24, [60] * 4, 12, 12)
def ember(f, i, n):
    """엘린의 향로에서 튀는 붉은 불티"""
    a = i * .8; f.disc(0, 0, 4.6, ROSE[1]); f.disc(0, 0, 3.4, ROSE[3]); f.disc(-.5, -.5, 1.8, ROSE[5])
    for q in range(3): x, y = pol(a + q * 2.1, 7); f.px(x, y, ROSE[4], size=1 + (q == i % 3))


if __name__ == "__main__":
    export(NEW, sys.argv[2])

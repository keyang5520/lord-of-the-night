"""새 모습 (look_이름.png) + 자세표 (poses.json) → ../이름_sheet.png (35장) · ../이름.png. 실행: python heroes.py [이름 ...] 뒤에 sheet_ase.lua
대기 1~8 · 공격 9~20 · 걷기 21~28 · 맞음 29~31 · 쓰러짐 32~35. 자세표 좌표 1칸 = 도트 1.5개."""
import json, sys
from rig import *

POSE = json.load(open(os.path.join(HERE, "poses.json"))); PX = lambda q: (q[0] * 1.5 + 6, q[1] * 1.5 + 18)
R = lambda x0, y0, x1, y1: [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
load = lambda n, d=HERE: np.asarray(Image.open(os.path.join(d, n + ".png")).convert("RGBA")).copy()


class Hero:
    """cuts: [(이름, 다각형, 색 거르개)] 먼저 적힌 부위가 도트를 가져감. 나머지 = body"""
    def __init__(s, name, cuts, hip, neck, fill=()):
        s.name, s.hip, s.neck = name, hip, neck; a = load("look_" + name); left = a[..., 3] > 0; s.p = {}; c = a[..., :3].astype(int); L = lum(a); masks = {}
        for n, pts, flt in cuts:
            m = poly(pts) & left
            if flt: m &= flt(c[..., 0], c[..., 1], c[..., 2], L)
            left &= ~m; masks[n] = biggest(m) if n not in ("smoke", "bit", "string", "bow", "bow2", "tail", "cloak", "cloak2") else m
        for n, m in masks.items():
            q = a.copy(); q[~m] = 0; s.p[n] = Part(q)
        left = biggest(left, 14); body = a.copy(); body[~left] = 0; solid = left & (L > 24)
        for pts, src in fill:  # 팔 · 무기에 가려졌던 옷
            want = poly(pts) & ~left; body = spread(body, solid & poly(src), want) if isinstance(src, list) else np.where(want[..., None], np.array((*src, 255), np.uint8), body); left = left | want
        body[left, 3] = 255; s.p["body"] = Part(body); s.rest = POSE[name][0]; s.fx = load("fx_" + name)

    def frame(s, i):
        q = dict(POSE[s.name][i]); s.i, s.q, s.idle = i, q, i < 8; b, u = q.get("b", 0) - s.rest.get("b", 0), q.get("u", 0); s.b, s.u, s.w, s.sk, s.ph = b * 1.5, u * 1.5, q.get("w", 0) * 1.5, q.get("sk", 0) * 1.5, q.get("ph", 0)
        top = s.neck[1]; s.lean = lambda y: s.u * min(max((s.hip - y) / (s.hip - top), 0), 1.0); s.T = lambda p: (p[0] + round(s.lean(p[1])), p[1] + round(s.b)); s.L = []; s.draw()
        im = stack(s.L, not s.idle)
        if 12 <= i < 20 or 28 <= i < 31: f = s.fx[:, i * 144:i * 144 + 144]; m = f[..., 3] > 0; im[m] = f[m]
        return im

    def add(s, a, edge=True): s.L.append((a, edge))
    def upper(s, n, squash=False, edge=False, sway=0.0):
        """몸통 · 옷: 기울면 줄마다 밀고, 낮추면 허리 아래를 눌러 담음 (긴 치마) 또는 그대로 내림"""
        d = round(s.b); hip = s.hip; k = (109 - hip - d) / (109 - hip) if squash else 1
        src = (lambda y: y - d if y < hip + d else hip + (y - hip - d) / k) if squash else (lambda y: y - d)
        s.add(s.p[n].rows(src, lambda y: s.lean(y) + (s.sk * ((y - hip) / (109 - hip)) ** 1.2 if y > hip else 0) - sway * max(y - s.neck[1], 0) / 50), edge)
    def flow(s, n, y0, y1, power=1.3, amp=1.0, wide=1.0):
        """머리카락 · 망토: 위는 몸에 붙고 아래로 갈수록 늦게 따라옴"""
        d = round(s.b); f = lambda y: min(max((y - y0) / (y1 - y0), 0), 1.2)
        s.add(s.p[n].rows(lambda y: y - d if y < 104 else None, lambda y: s.lean(y) * (1 - f(y) * .5) - s.w * 1.7 * wide * f(y) ** power + amp * math.sin(s.ph + f(y) * 2.6) * f(y)), False)
    def head(s, n="head", edge=True):
        q = s.q; dx, dy = round(s.u + q.get("hd", 0) * 1.5), round(s.b + q.get("hy", 0) * 1.5); a = q.get("ha", 0) * .8; part = s.p[n]
        if q.get("blink"): part = s.closed(n)
        s.add(part.move(dx, dy) if abs(a) < 4 else part.turn(s.neck, (s.neck[0] + dx, s.neck[1] + dy), a), edge)
    def closed(s, n):
        if n + "_shut" not in s.p:
            a = s.p[n].img.copy()
            for x0, x1, y0, y1, (sx, sy), lid in s.EYES: a[y0:y1 + 1, x0:x1 + 1] = a[sy, sx]; a[y1, x0:x1 + 1] = (*lid, 255)
            s.p[n + "_shut"] = Part(a)
        return s.p[n + "_shut"]
    def hand(s, k, H0): a, b = s.q[k], s.rest[k]; return H0[0] + (a[0] - b[0]) * 1.5, H0[1] + (a[1] - b[1]) * 1.5
    def limb(s, A0, E0, B0, B, sign=None, A=None):
        A = A or s.T(A0); z = (E0[0] - A0[0]) * (B0[1] - A0[1]) - (E0[1] - A0[1]) * (B0[0] - A0[0]); E, B = reach(A, B, math.dist(A0, E0), math.dist(E0, B0), sign or (-1 if z > 0 else 1)); return A, E, B
    def leg(s, up, low, A0, K0, F0, f, k=None):
        a, b = s.q[f], s.rest[f]; F = (F0[0] + (a[0] - b[0]) * 1.5, F0[1] + (a[1] - b[1]) * 1.5); A = (A0[0] + s.lean(A0[1]) * .3, A0[1] + round(s.b))
        if s.idle: K = (K0[0], K0[1] + s.b * .5); F = F0
        elif k and k in s.q: K = PX(s.q[k])
        else: A, K, F = s.limb(A0, K0, F0, F, -1, A)
        s.add(s.p[up].bone(A0, K0, A, K), False); s.add(s.p[low].bone(K0, F0, K, F), False)


red = lambda r, g, b, l: (r > g * 1.7) & (r > b * 1.35) & (r < 172)
SLEEVE = [(24, 18, 28), (36, 30, 41), (47, 40, 54), (66, 58, 74)]


class Mirabel(Hero):
    EYES = [(51, 55, 40, 43, (55, 46), (120, 52, 66)), (60, 62, 40, 43, (58, 46), (120, 52, 66))]
    def __init__(s):
        super().__init__("mirabel", [("head", [(42, 22), (72, 22), (72, 44), (66, 50), (71, 60), (69, 65), (66, 60), (65, 58), (63, 60), (60, 52), (54, 51), (53, 58), (52, 60), (50, 59), (49, 52), (42, 52)], None),
            ("hair", [(20, 44), (41, 38), (43, 52), (40, 58), (37, 67), (35, 78), (20, 80)], lambda r, g, b, l: ~((r > b * 1.4) & (r > 60))),
            ("hand_f", [(73, 55), (88, 55), (88, 73), (73, 73)], None), ("fore_f", [(69, 60), (74, 60), (74, 73), (69, 73)], None),
            ("hand_n", [(35, 75), (47, 75), (47, 90), (35, 90)], lambda r, g, b, l: (r > 165) | (l > 85)), ("fore_n", [(34, 71), (46, 71), (46, 76), (35, 76)], None), ("up_n", [(41, 57), (49, 57), (48, 71), (41, 71)], lambda r, g, b, l: ~red(r, g, b, l))],
            73, (55, 51), [([(41, 54), (41, 78), (34, 84), (36, 66)], (74, 14, 28)), (R(35, 57, 50, 90), R(42, 56, 56, 95)), ([(48, 48), (63, 48), (69, 58), (68, 64), (44, 58)], R(41, 52, 70, 68))])
    def draw(s):
        q = s.q; s.flow("hair", 40, 80, 1.2, 1.2); f = s.hand("fh", (75, 65)); n = s.hand("nh", (41, 76))
        if s.idle: d = round(f[1] - 65); s.add(s.p["fore_f"].move(0, d)); s.add(s.p["hand_f"].move(0, d))
        else: A, E, B = s.limb((63, 57), (66, 69), (73, 66), f); s.add(tube(A, E, 4, 3.4, SLEEVE)); s.add(tube(E, B, 3.4, 2.8, SLEEVE)); s.add(s.p["hand_f"].turn((74, 66), B, (q["fa"] - s.rest["fa"]) * .8))
        s.upper("body", True)
        if s.idle: d = round(n[1] - 76); [s.add(s.p[k].move(0, d)) for k in ("up_n", "fore_n", "hand_n")]; s.head(); return
        A, E, B = s.limb((45, 58), (45, 70), (41, 76), n, None if q.get("ns", -1) == -1 else -1); near_arm = [tube(A, E, 4.6, 3.8, SLEEVE), tube(E, B, 3.8, 2.8, SLEEVE), s.p["hand_n"].turn((41, 77), B, q["na"] - s.rest["na"])]
        if s.i in (9, 10, 11): s.head(); [s.add(a) for a in near_arm]
        else: [s.add(a) for a in near_arm]; s.head()


def bowline(s, tips, B, grip, deg, nock, arrow):
    """활: 몸체 + 시위 (당기면 꺾임) + 화살"""
    s.add(s.p["bow"].turn(grip, B, deg) if abs(deg) > 1.5 else s.p["bow"].move(B[0] - grip[0], B[1] - grip[1])); t = math.radians(deg if abs(deg) > 1.5 else 0); o = np.zeros((H, W, 4), np.uint8)
    at = lambda p: (B[0] + (p[0] - grip[0]) * math.cos(t) + (p[1] - grip[1]) * math.sin(t), B[1] - (p[0] - grip[0]) * math.sin(t) + (p[1] - grip[1]) * math.cos(t)); a, b = at(tips[0]), at(tips[1])
    if nock: line(o, a, nock, (196, 190, 176)); line(o, nock, b, (150, 144, 134))
    else: line(o, a, b, (186, 180, 166))
    s.add(o, False)
    if arrow:
        o = np.zeros((H, W, 4), np.uint8); y = nock[1]; x1 = B[0] + 9; line(o, (nock[0], y), (x1, y), (150, 108, 70)); line(o, (nock[0], y - 1), (nock[0] + 4, y - 1), (232, 224, 204)); line(o, (nock[0], y + 1), (nock[0] + 4, y + 1), (176, 166, 148)); line(o, (x1, y), (x1 + 4, y), (236, 242, 250)); line(o, (x1, y - 1), (x1 + 1, y - 1), (190, 200, 216)); line(o, (x1, y + 1), (x1 + 1, y + 1), (120, 130, 150)); s.add(o)


GREEN = [(26, 33, 24), (38, 50, 34), (52, 68, 46), (74, 92, 62)]


class Bram(Hero):
    EYES = [(54, 57, 40, 41, (57, 43), (70, 44, 34)), (62, 64, 40, 41, (60, 43), (70, 44, 34))]
    def __init__(s):
        cloth = lambda r, g, b, l: ~((g > r + 6) & (g > b + 6))
        super().__init__("bram", [("bow", [(71, 40), (76, 41), (80, 52), (80, 62), (77, 63), (70, 63), (74, 56), (74, 50), (71, 47)], lambda r, g, b, l: ~((l > 95) & (r < g + 26))), ("hand_f", R(70, 62, 77, 70), None), ("bow2", [(70, 71), (77, 71), (76, 77), (70, 84), (64, 88), (62, 86), (67, 80)], cloth),
            ("string", [(71, 43), (74, 43), (73, 53), (71, 62), (69, 71), (67, 79), (66, 87), (63, 87), (64, 78), (67, 66), (69, 58), (71, 52)], lambda r, g, b, l: ~((g > r + 6) & (g > b + 6)) & (l < 215)), ("fore_f", R(64, 62, 70, 71), None),
            ("head", [(44, 22), (70, 22), (70, 47), (65, 49), (61, 53), (57, 53), (51, 49), (47, 46), (44, 46)], lambda r, g, b, l: ~((l > 100) & (abs(r - g) < 14) & (abs(g - b) < 16))),
            ("quiver", [(28, 30), (43, 30), (45, 46), (41, 49), (36, 51), (33, 46)], None), ("fur", [(34, 45), (72, 45), (72, 61), (56, 59), (46, 58), (35, 57)], lambda r, g, b, l: (abs(r - g) < 16) & (abs(g - b) < 18) & (l > 52)),
            ("fore_n", [(32, 64), (43, 64), (47, 70), (47, 78), (39, 78), (32, 70)], None), ("up_n", [(32, 55), (46, 55), (45, 61), (42, 65), (32, 65)], None),
            ("boot_n", R(37, 97, 53, 111), cloth), ("boot_f", R(60, 97, 76, 111), cloth)], 73, (57, 50), [([(39, 52), (68, 50), (67, 72), (64, 96), (60, 97), (56, 80), (40, 96), (42, 74)], R(38, 58, 70, 97)), (R(62, 72, 71, 97), R(60, 76, 72, 98))])
        m = s.p["bow2"].img[..., 3] > 0; q = s.p["bow"].img; q[m] = s.p["bow2"].img[m]; q[~biggest(q[..., 3] > 0, 12)] = 0
    ARM, TIPS, GRIP = ((42, 57), (36, 65), (43, 74)), ((72, 43), (65, 85)), (74, 66); FAR = ((64, 57), (65, 68), (72, 66)); COL = GREEN; FCOL = [(40, 24, 18), (62, 38, 28), (86, 54, 38), (110, 72, 48)]
    def legs(s): s.leg2("boot_f", (64, 82), (68, 108), "ff", (56, 34, 25)); s.leg2("boot_n", (47, 82), (45, 108), "nf", (56, 34, 25))
    def leg2(s, n, A0, F0, f, c):
        a, b = s.q[f], s.rest[f]; F = F0 if s.idle else (F0[0] + (a[0] - b[0]) * 1.5, F0[1] + (a[1] - b[1]) * 1.5)
        if s.b < 9 and not s.idle: A = (A0[0], A0[1] + s.b); s.add(tube(A, (F[0], F[1] - 10), 4.5, 4.5, [(18, 14, 13), (28, 22, 20), (38, 30, 27)]), False)
        s.add(s.p[n].move(F[0] - F0[0], F[1] - F0[1]), False)
    def back(s): s.upper("quiver")
    def front(s): s.upper("fur", edge=not s.idle)
    def cloth(s): s.upper("body")
    def draw(s):
        q = s.q; s.back(); s.legs(); s.cloth(); f, n = s.hand("fh", s.GRIP), s.hand("nh", s.ARM[2]); deg = s.TILT * (1 - q.get("ba", 0) / s.rest["ba"]) if q.get("ba", 0) >= s.rest["ba"] else (q["ba"] - s.rest["ba"]); A0, E0, B0 = s.ARM
        if s.idle:
            d = round(f[1] - s.GRIP[1]); s.add(s.p["fore_f"].move(0, d)); bowline(s, s.TIPS, (s.GRIP[0], s.GRIP[1] + d), s.GRIP, 0, None, False); s.add(s.p["hand_f"].move(0, d)); s.front()
            d = round(n[1] - B0[1]); s.add(s.p["up_n"].move(0, d)); s.add(s.p["fore_n"].move(0, d)); s.cape(); s.head(); return
        A, E, B = s.limb(*s.FAR, (f[0] - 2, f[1])); G = (B[0] + 2, B[1]); s.add(tube(A, E, 3.6, 3.2, s.COL)); s.add(tube(E, B, 3.2, 2.6, s.FCOL)); A1, E1, B1 = s.limb(A0, E0, B0, n); pull = q.get("pull"); nock = (B1[0] + 3, G[1]) if pull else None
        if pull: A1, E1, B1 = s.limb(A0, E0, B0, (n[0], G[1] + 1)); nock = (B1[0] + 3, G[1])
        if pull: s.head()
        bowline(s, s.TIPS, G, s.GRIP, deg, nock, q.get("arrow")); s.add(s.p["hand_f"].move(G[0] - s.GRIP[0], G[1] - s.GRIP[1])); s.front(); s.head() if not pull else None
        s.add(s.p["up_n"].bone(A0, E0, A1, E1)); s.add(s.p["fore_n"].bone(E0, B0, E1, B1)); s.cape()
    TILT = -8
    def cape(s): pass


teal = lambda r, g, b, l: (g > r + 14) & (b > r + 10)
class Sera(Bram):
    EYES = [(54, 57, 40, 42, (56, 45), (96, 62, 48)), (62, 64, 40, 42, (60, 45), (96, 62, 48))]
    def __init__(s):
        brown = lambda r, g, b, l: ~teal(r, g, b, l)
        Hero.__init__(s, "sera", [("bow", [(71, 36), (75, 36), (79, 48), (80, 62), (72, 62), (75, 56), (75, 48), (73, 42), (71, 40)], lambda r, g, b, l: ~((l > 100) & (r < g + 20))), ("hand_f", R(71, 62, 79, 70), None), ("bow2", [(72, 70), (78, 70), (76, 77), (71, 86), (68, 92), (64, 93), (65, 90), (69, 82)], None),
            ("string", [(71, 41), (74, 41), (72, 56), (71, 70), (69, 82), (67, 92), (64, 92), (65, 80), (67, 71), (68, 62), (69, 50)], None), ("fore_f", R(65, 61, 71, 71), None), ("head", [(44, 22), (70, 22), (70, 47), (60, 50), (56, 50), (56, 72), (49, 72), (49, 49), (45, 47)], lambda r, g, b, l: ~teal(r, g, b, l)),
            ("fore_n", [(33, 63), (44, 63), (45, 77), (38, 77), (33, 70)], brown), ("up_n", [(32, 52), (47, 53), (47, 61), (42, 64), (32, 64)], brown), ("cloak", [(20, 60), (46, 60), (46, 100), (20, 102)], teal), ("cloak2", [(20, 82), (32, 82), (34, 92), (47, 86), (47, 97), (20, 101)], lambda r, g, b, l: brown(r, g, b, l) & (l < 24)),
            ("shin_n", [(37, 93), (46, 92), (54, 95), (54, 100), (49, 104), (49, 111), (36, 111)], None), ("thigh_n", [(45, 85), (57, 85), (56, 92), (54, 97), (44, 94)], None), ("shin_f", R(60, 93, 76, 111), None), ("thigh_f", R(58, 85, 70, 93), None)],
            82, (57, 50), [([(46, 50), (66, 50), (66, 84), (45, 84), (44, 64)], R(44, 55, 66, 85)), (R(40, 66, 47, 80), R(38, 74, 54, 84))])
        for a, b in (("bow", "bow2"), ("cloak", "cloak2")): m = s.p[b].img[..., 3] > 0; s.p[a].img[m] = s.p[b].img[m]; q = s.p[a].img; q[~biggest(q[..., 3] > 0, 12)] = 0
        m = poly([(33, 72), (46, 66), (46, 94), (30, 94)]) & (s.p["cloak"].img[..., 3] == 0); s.p["cloak"].img = spread(s.p["cloak"].img, (s.p["cloak"].img[..., 3] > 0) & (lum(s.p["cloak"].img) > 30), m)
    ARM, TIPS, GRIP = ((44, 56), (36, 65), (41, 74)), ((73, 40), (66, 91)), (75, 66); FAR = ((62, 58), (64, 67), (72, 66)); COL = [(84, 78, 70), (120, 112, 100), (158, 150, 134), (196, 188, 170)]; TILT = -7
    def back(s): s.flow("cloak", 60, 98, 1.2, 1.2, 1.2)
    def legs(s): s.leg("thigh_f", "shin_f", (64, 83), (65, 94), (67, 107), "ff", "kf"); s.leg("thigh_n", "shin_n", (51, 83), (49, 95), (43, 107), "nf", "kn")
    def front(s): pass


LEATHER = [(44, 25, 18), (68, 40, 28), (96, 58, 40), (124, 78, 54)]
def blade(G, deg, n=46):
    """브란의 칼 (어깨에 멘 것과 같은 색): 손에서 deg 방향"""
    o = np.zeros((H, W, 4), np.uint8); t = math.radians(deg); c, s = math.cos(t), -math.sin(t); Y, X = np.mgrid[0:H, 0:W].astype(float); u, v = (X - G[0]) * c + (Y - G[1]) * s, -(X - G[0]) * s + (Y - G[1]) * c
    side = 1 if c >= 0 else -1; v = v * side; w = np.where(u > n - 9, 3 * (n - u) / 9, 3.0)
    def put(m, col): o[m] = (*col, 255)
    b = (u > 6) & (u < n) & (np.abs(v) < w); put(b, (150, 166, 190)); put(b & (v < -.4), (222, 230, 242)); put(b & (v < -1.5), (246, 250, 255)); put(b & (v > 1.4), (104, 118, 146)); put((np.abs(v) < .6) & (u > 8) & (u < n - 14), (124, 140, 168))
    put((np.abs(u) < 5.5) & (np.abs(v) < 1.6), (96, 58, 40)); put((np.abs(u) < 5.5) & (np.abs(v) < 1.6) & (np.floor(u).astype(int) % 3 == 0), (62, 36, 26)); g = (np.abs(u - 6) < 1.4) & (np.abs(v) < 6.5); put(g, (142, 156, 182)); put(g & (v < 0), (214, 224, 238)); p = (u + 7) ** 2 + v ** 2 < 4.4; put(p, (170, 182, 204)); put(p & (v < -.4), (232, 238, 248)); return o


class Bran(Hero):
    EYES = [(54, 57, 41, 42, (55, 44), (92, 56, 42)), (62, 64, 41, 42, (60, 44), (92, 56, 42))]
    def __init__(s):
        blue = lambda r, g, b, l: ~((b > r + 18) & (b > 48))
        super().__init__("bran", [("tip", [(24, 34), (36, 34), (44, 39), (44, 46), (38, 44), (30, 42), (24, 38)], None), ("head", [(43, 22), (69, 22), (69, 48), (62, 49), (60, 53), (53, 53), (50, 49), (43, 49)], None), ("hilt", [(71, 43), (75, 43), (76, 51), (73, 58), (70, 58)], lambda r, g, b, l: b > r), ("pommel", R(80, 55, 89, 61), None), ("mid", [(63, 47), (72, 48), (72, 54), (68, 55)], lambda r, g, b, l: l > 100),
            ("fore_f", [(70, 50), (81, 50), (82, 60), (77, 69), (70, 67)], None), ("up_f", [(65, 53), (72, 53), (72, 62), (76, 70), (64, 71)], None), ("fore_n", [(33, 68), (43, 68), (44, 85), (33, 85)], None), ("up_n", [(35, 48), (49, 48), (49, 60), (45, 68), (35, 68)], None),
            ("shin_n", R(37, 95, 53, 111), blue), ("shin_f", R(60, 95, 76, 111), blue)], 75, (56, 50), [(R(44, 50, 66, 76), R(45, 52, 66, 72)), ([(46, 74), (47, 94), (38, 93), (42, 80)], (36, 54, 104))])
    def draw(s):
        q = s.q; i = s.i; Bram.leg2(s, "shin_f", (64, 86), (68, 108), "ff", 0); Bram.leg2(s, "shin_n", (47, 86), (43, 108), "nf", 0); atk = 8 <= i < 20 or i >= 31
        if not atk: s.upper("tip")
        s.upper("body")
        if not atk:
            dx, dy = round(s.u), round(s.b)
            for k in ("mid", "up_f", "fore_f", "hilt", "pommel"): s.upper(k)
            if s.idle: n = round(s.b * .6); s.add(s.p["up_n"].move(0, dy)); s.add(s.p["fore_n"].move(0, max(dy, n)))
            else: A, E, B = s.limb((43, 54), (39, 68), (39, 80), s.hand("nh", (39, 80)), 1); s.add(s.p["fore_n"].bone((39, 68), (39, 80), E, B)); s.add(s.p["up_n"].bone((43, 54), (39, 68), A, E))
            s.head(); return
        P = {8: (76, 48, 148), 9: (73, 41, 140), 10: (69, 37, 134), 11: (66, 36, 139), 12: (77, 66, -4), 13: (75, 79, -38), 14: (75, 79, -38), 15: (74, 79, -36), 16: (73, 78, -30), 17: (73, 72, 10), 18: (74, 66, 50), 19: (76, 58, 100), 31: (74, 66, 80), 32: (73, 80, -30), 33: (72, 88, -80), 34: (72, 87, -80)}[i]; G = P[:2]
        A, E, B = s.limb((66, 56), (70, 67), (77, 57), G, 1); G = B; sw = blade(G, P[2], 46 if i < 31 else min(46, 24)); far = [tube(A, E, 4.4, 3.8, [(20, 26, 48), (30, 40, 74), (44, 60, 106), (66, 88, 146)]), tube(E, B, 3.8, 3.2, LEATHER)]
        both = i >= 12; N = (G[0] - 5 * math.cos(math.radians(P[2])), G[1] + 5 * math.sin(math.radians(P[2]))) if both and i < 31 else (s.hand("nh", (39, 80)) if i >= 31 else (39 + s.u * .5 - 1, 78 + s.b)); 
        if i >= 32: N = (57, 92 + s.b * 0)
        A1, E1, B1 = s.limb((43, 54), (39, 68), (39, 80), N, 1); glove = tube((B[0] - .5, B[1]), (B[0] + .5, B[1]), 3.4, 3.4, LEATHER)
        if both: s.head(); [s.add(a) for a in far]
        else: [s.add(a) for a in far]; s.add(sw); s.add(glove); s.head()
        if both: s.add(sw); s.add(glove)
        s.add(s.p["fore_n"].bone((39, 68), (39, 80), E1, B1)); s.add(s.p["up_n"].bone((43, 54), (39, 68), A1, E1))


class Kas(Hero):
    EYES = [(53, 56, 42, 43, (58, 42), (70, 44, 34)), (61, 64, 42, 43, (58, 42), (70, 44, 34))]
    def __init__(s):
        steel = lambda r, g, b, l: (l > 70) & (b > r - 6)
        super().__init__("kas", [("head", [(44, 22), (72, 22), (72, 48), (67, 52), (61, 55), (53, 53), (48, 50), (44, 49)], None), ("dag_n", [(41, 73), (45, 73), (62, 86), (55, 88), (43, 80)], steel), ("dag_f", [(74, 48), (96, 48), (96, 56), (82, 66), (79, 69), (74, 66)], lambda r, g, b, l: ~((r > b + 14) & (l < 120))),
            ("fore_n", [(31, 65), (42, 65), (45, 75), (41, 80), (35, 78), (31, 70)], None), ("up_n", [(30, 55), (45, 55), (46, 64), (42, 67), (41, 65), (30, 66)], None), ("fore_f", [(65, 62), (79, 62), (79, 72), (70, 76), (65, 76)], None), ("tail", [(20, 79), (37, 79), (38, 86), (45, 86), (43, 100), (20, 104)], lambda r, g, b, l: ~((r > b + 14) & (l > 40))),
            ("shin_n", [(32, 94), (43, 92), (53, 96), (52, 101), (46, 105), (46, 111), (32, 111)], None), ("thigh_n", [(44, 85), (58, 87), (56, 92), (53, 98), (43, 93)], None), ("shin_f", R(63, 92, 78, 111), None), ("thigh_f", [(58, 80), (68, 78), (76, 90), (76, 93), (63, 93), (57, 87)], None)],
            80, (57, 52), [(R(43, 50, 66, 80), R(43, 56, 66, 78)), ([(43, 76), (60, 78), (60, 88), (44, 88)], R(46, 84, 62, 92))])
    def draw(s):
        q = s.q; s.flow("tail", 78, 100, 1.1, 1.3, 1.0); f, n = s.hand("fh", (75, 67)), s.hand("nh", (40, 77)); fd, nd = q["fa"] - s.rest["fa"], q["na"] - s.rest["na"]
        def far():
            if s.idle: d = round(s.b); s.add(s.p["dag_f"].move(0, d)); s.add(s.p["fore_f"].move(0, d)); return
            A, E, B = s.limb((63, 58), (66, 71), (75, 67), f); s.add(tube(A, E, 4.4, 3.8, [(18, 15, 25), (30, 26, 40), (44, 40, 58), (62, 57, 78)])); s.add(s.p["dag_f"].turn((76, 66), B, fd)); s.add(s.p["fore_f"].bone((66, 71), (75, 67), E, B))
        far(); s.leg("thigh_f", "shin_f", (61, 82), (69, 91), (70, 107), "ff", "kf"); s.leg("thigh_n", "shin_n", (52, 83), (48, 95), (41, 107), "nf", "kn"); s.upper("body"); s.head()
        if s.idle: d = round(s.b); [s.add(s.p[k].move(0, d)) for k in ("up_n", "fore_n", "dag_n")]; return
        A, E, B = s.limb((43, 58), (36, 66), (40, 77), n); s.add(s.p["dag_n"].turn((41, 76), B, nd)); s.add(s.p["up_n"].bone((43, 58), (36, 66), A, E)); s.add(s.p["fore_n"].bone((36, 66), (40, 77), E, B))


class Elin(Hero):
    EYES = [(53, 57, 41, 43, (58, 45), (84, 56, 66)), (61, 64, 41, 43, (59, 45), (84, 56, 66))]
    def __init__(s):
        super().__init__("elin", [("smoke", [(79, 54), (92, 54), (92, 84), (78, 84)], None), ("bit", R(66, 70, 73, 84), lambda r, g, b, l: ~((r > b + 20))), ("hand_f", [(64, 59), (78, 59), (78, 64), (73, 65), (70, 71), (64, 71)], None), ("censer", [(71, 63), (78, 63), (78, 80), (82, 83), (82, 94), (68, 94), (68, 83), (72, 80)], None),
            ("head", [(44, 22), (72, 22), (72, 55), (65, 56), (60, 51), (52, 51), (47, 53), (44, 52)], None), ("veil", [(28, 40), (45, 36), (46, 52), (41, 62), (40, 82), (28, 86)], None)], 75, (57, 51), [([(50, 48), (62, 48), (66, 60), (41, 60)], R(41, 53, 66, 66)), ([(38, 52), (48, 50), (46, 82), (40, 82)], R(40, 56, 48, 90))])
    def draw(s):
        q = s.q; s.flow("veil", 48, 84, 1.2, 1.0); s.upper("body", True); f = s.hand("fh", (72, 63)); sw = (q["ca"] - s.rest["ca"])
        if s.idle: B = (72, 63 + round(f[1] - 63)); s.add(s.p["hand_f"].move(0, B[1] - 63))
        else: A, E, B = s.limb((60, 57), (63, 66), (72, 63), f, 1); s.add(tube(A, E, 4.2, 4.2, [(20, 19, 36), (32, 31, 54), (44, 43, 72), (62, 61, 96)]))
        s.add(s.p["censer"].turn((74, 63), (B[0] + 2, B[1]), sw) if abs(sw) > 2 else s.p["censer"].move(B[0] - 72, B[1] - 63))
        if not s.idle: s.add(s.p["hand_f"].turn((66, 66), (B[0] - 6, B[1] + 3), max(min(-(B[1] - E[1]) * 2.4, 60), -30)))
        s.head()
        if s.idle or 20 <= s.i < 28: k = s.i % 8; o = s.p["smoke"].rows(lambda y: y - round(s.b) + (0, 0, 1, 1, 2, 2, 1, 1)[k], lambda y: math.sin(s.ph + (84 - y) * .28) * (84 - y) / 14 + sw * -.25); s.smoke = o; s.add(o, False)


OUT = os.environ.get("HERO_OUT") or os.path.join(HERE, "..")
ALL = {"mirabel": Mirabel, "bram": Bram, "bran": Bran, "sera": Sera, "kas": Kas, "elin": Elin}
if __name__ == "__main__":
    for n in sys.argv[1:] or ALL:
        h = ALL[n](); sheet = np.concatenate([h.frame(i) for i in range(35)], 1); Image.fromarray(sheet).save(os.path.join(OUT, n + "_sheet.png")); Image.fromarray(sheet[:, :144]).save(os.path.join(OUT, n + ".png")); print(n)

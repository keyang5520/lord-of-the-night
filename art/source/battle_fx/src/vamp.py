"""본모습: 진정한 뱀파이어가 된 미라벨 (C-227). 사용자의 art/source/chat/미라벨_디자인_개선안2.png 「변신 후」를 도트 한 칸까지 그대로 씀.
queen_*.png = 날개 둘 · 몸 · 팔 둘 (queen_cut.py가 떼어낸 것). 여기서는 자세 값 (Pose)대로 층을 돌리고 휘어 모든 장을 만들고, 핏줄기만 새로 그림.
발 = (0, 0). lord.py가 불러 씀."""
import os
from lord_a import *

W, H, CX, CY = 224, 184, 112, 164
_DIR = os.path.dirname(os.path.abspath(__file__))
LAYER = {k: np.asarray(Image.open(os.path.join(_DIR, "queen_%s.png" % k)).convert("RGBA")) for k in ("wing_l", "wing_r", "body", "arm_l", "arm_r")}
FOOT = (76, 109)                                              # 그림에서 두 발 사이
PIVOT = {"wing_l": (54, 32), "wing_r": (88, 32), "arm_l": (64, 37), "arm_r": (87, 43)}
HAND = {"arm_l": (49, 58), "arm_r": (101, 56)}
EYES = ((74, 18), (81, 18))


class Pose:
    """단위 = 도트. lean 앞으로 쏠림 · step 앞으로 나감 · hover 떠오름 · sink 몸을 낮춤 · left / right 팔의 각도 (도, + 시계 방향)
    wing 날개 편 정도 (1 = 원본) · flap 날개 각도 (도, + 위로) · wind 바람 위상 · blow 머리 · 망토가 날리는 세기 · lift 위로 솟구침 · blood 손의 핏줄기 · eye 눈빛 꼬리"""
    def __init__(s, lean=0, step=0, hover=0, sink=0, left=0, right=0, wing=1.0, flap=0, wind=0.0, blow=1.0, lift=0.0, blood=1.0, eye=0):
        s.__dict__.update(locals()); del s.__dict__["s"]


def _smooth(v, a, b):
    t = np.clip((v - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def _move(p, x, y):
    """그림의 (x, y)가 자세 때문에 옮겨 가는 칸 수. 발은 붙어 있고 위로 갈수록 크게"""
    up = _smooth(FOOT[1] - y, 10, 46); dx = p.lean * np.clip((FOOT[1] - y) / 100, 0, 1.1) ** 1.3; dy = p.sink * up
    hair = _smooth(66 - x, 0, 18) * _smooth(y, 9, 20) * _smooth(54 - y, 0, 5) + _smooth(x - 85, 0, 6) * _smooth(y, 10, 28) * _smooth(40 - y, 0, 4)
    cape = (_smooth(54 - x, 0, 16) + _smooth(x - 95, 0, 11)) * _smooth(y, 63, 78) * _smooth(99 - y, 0, 3) + .6 * _smooth(y, 78, 96) * (np.abs(x - 72) < 9)
    far = np.hypot(x - 76, y - 18) * .11
    dx = dx + hair * p.blow * 1.7 * np.sin(p.wind - far) + cape * p.blow * 1.6 * np.sin(p.wind - far * .7 + 1) - (hair * 5 + cape * 4) * (p.blow - 1) * (1 if p.lean >= 0 else -1)
    dy = dy + hair * p.blow * 1.5 * np.cos(p.wind - far) + cape * p.blow * 1.2 * np.cos(p.wind - far * .7 + .5) - (hair * 10 + cape * 8) * p.lift
    return dx, dy


def spot(p, x, y):
    dx, dy = _move(p, np.float64(x), np.float64(y)); return x - FOOT[0] + round(float(dx)) + p.step, y - FOOT[1] + round(float(dy)) - p.hover


def _put(f, name, inv):
    """층 하나: 화면 칸 → 그림 칸 (inv)으로 거꾸로 읽음. 가장 가까운 칸이라 색이 섞이지 않음"""
    img = LAYER[name]; x, y = inv(np.floor(f.X) , np.floor(f.Y)); i, j = np.rint(x).astype(int), np.rint(y).astype(int)
    ok = (i >= 0) & (j >= 0) & (i < img.shape[1]) & (j < img.shape[0]); a = np.zeros_like(f.a); a[ok] = img[j[ok], i[ok]]; m = a[..., 3] > 127; f.a[m] = a[m]


def _turned(f, p, name, deg, sx=1.0, sy=1.0):
    px, py = PIVOT[name]; qx, qy = spot(p, px, py); a = math.radians(deg); c, s = math.cos(a), math.sin(a)
    def inv(X, Y): u, v = X - qx, Y - qy; return px + (u * c + v * s) / sx, py + (-u * s + v * c) / sy
    _put(f, name, inv)


def hand_at(p, name):
    px, py = PIVOT[name]; hx, hy = HAND[name]; qx, qy = spot(p, px, py); a = math.radians(p.left if name == "arm_l" else p.right); u, v = hx - px, hy - py
    return qx + u * math.cos(a) - v * math.sin(a), qy + u * math.sin(a) + v * math.cos(a)


def _swirl(f, p, front):
    """두 손을 휘감아 도는 핏줄기 + 튀는 조각 (개선안의 손 둘레 피)"""
    if p.blood <= 0: return
    lay = [(1.5, BLOOD[1]), (1, BLOOD[3]), (.5, BLOOD[4])]
    for name, way in (("arm_l", -1), ("arm_r", 1)):
        x, y = hand_at(p, name)
        for q in range(3):  # 나선으로 말리는 줄기: 안에서 밖으로 풀려 나가며 끊김
            a0 = way * (p.wind + q * math.tau / 3) + (0 if front else 1.0); r = (10 + 2 * ((q * 2) % 3)) * p.blood; l = 1.15 + .35 * math.sin(p.wind + q * 2)
            f.ribbon(lambda u: (x + way * 2 + math.cos(a0 + way * u * l) * r * (.78 + .5 * u), y - 1 + math.sin(a0 + way * u * l) * r * (.70 + .42 * u)), (1.2 if front else 1.8) - .2 * q, 0, 1, lay, taper=1.1, steps=60)
        rr = rnd(70 + front)
        for q in range(9):  # 튀는 조각
            a, k = rr.uniform(0, math.tau), rr.random(); u = (p.wind / math.tau + k) % 1; r = (11 + 12 * u) * p.blood; z = 2.0 * (1 - u)
            sx, sy = x + way * 2 + math.cos(a + way * u) * r, y + math.sin(a + way * u) * r * .9 - 6 * u; b = a + way * 1.4
            if z > 1: f.poly([(sx - math.cos(b) * z * 1.5, sy - math.sin(b) * z * 1.5), (sx + z * .5, sy - z * .5), (sx + math.cos(b) * z * 1.5, sy + math.sin(b) * z * 1.5)], BLOOD[2 + q % 3])
            else: f.px(sx, sy, BLOOD[3])


def _edge(g):
    """원본에 짙은 테가 없는 밝은 가장자리 (머리칼 · 살)에만 테를 두름"""
    on = g.a[..., 3] > 0; light = on & (g.a[..., :3] @ np.array([.3, .59, .11]) > 62); n = np.zeros_like(on)
    for q, a in ((1, 0), (-1, 0), (1, 1), (-1, 1)): n |= np.roll(light, q, a)
    g.a[n & ~on] = (*INK, 255)


def _wings(f, p):
    g = Frame(f.w, f.h, f.cx, f.cy); sy = .8 + .2 * min(p.wing, 1.1)
    _turned(g, p, "wing_l", p.flap, p.wing, sy); _turned(g, p, "wing_r", -p.flap, p.wing, sy); _edge(g); return g


def _body(f, p):
    g = Frame(f.w, f.h, f.cx, f.cy)
    def inv(X, Y):
        x0, y0 = X + FOOT[0] - p.step, Y + FOOT[1] + p.hover; x, y = x0.copy(), y0.copy()
        for _ in range(5): dx, dy = _move(p, x, y); x, y = x0 - np.rint(dx), y0 - np.rint(dy)
        return x, y
    _put(g, "body", inv); _turned(g, p, "arm_l", p.left); _turned(g, p, "arm_r", p.right); _edge(g); return g


def vampire(f, p):
    f.over(_wings(f, p)); _swirl(f, p, False); f.over(_body(f, p))
    if p.eye > .3:
        for ex, ey in EYES: x, y = spot(p, ex, ey); f.ribbon(lambda u: (x - 11 * p.eye * u, y - 4 * u), .9, 0, 1, [(1, BLOOD[4])], taper=.5, steps=40)
    _swirl(f, p, True)


def _pool(f, i, n):
    """발밑에 튀는 피 (개선안의 두 발 둘레) · 거꾸로 솟는 핏방울 (반복)"""
    w = math.tau * i / n; lay = [(1.5, BLOOD[0]), (1, BLOOD[2]), (.55, BLOOD[3])]
    f.disc(0, 1, 40, BLOOD[0], sy=.13); f.disc(0, 1, 33, BLOOD[1], sy=.12)
    for s in (-1, 1):
        for q in range(3):
            u0 = (i / n + q / 3) % 1; x0 = s * (24 + q * 6); h = 9 * math.sin(math.pi * u0)
            f.ribbon(lambda u: (x0 + s * 12 * u, 1 - h * math.sin(math.pi * (.15 + u * .7)) - (3 * u if q % 2 else 0)), 1.2, 0, 1, lay, taper=.7, steps=50)
    for k in range(12):
        u = (i / n + k * .283) % 1; x = -44 + k * 8 + math.sin(k * 7) * 4
        if u < .9: f.line(x, 1 - u * 66, x, 4 - u * 66 + (1 - u) * 5, BLOOD[3 if k % 2 else 4]); f.px(x, 1 - u * 66, BLOOD[5 if u < .5 else 4])


IDLE = lambda w: Pose(wing=1 + .02 * math.sin(w), flap=2.5 * math.sin(w), sink=round(.5 + .6 * math.sin(w)), left=3 * math.sin(w + .8), right=-3 * math.sin(w + .5), wind=w)


@fx(W, H, 8, 115, CX, CY)
def vamp_on(f, i, n):
    w = math.tau * i / n; _pool(f, i, n); vampire(f, IDLE(w))


@fx(W, H, 9, [60, 70, 40, 60, 60, 70, 80, 80, 90], CX, CY)
def vamp_hit(f, i, n):
    """갈고리 손으로 크게 할큄. 닿는 장 = 2 (0부터)"""
    p = Pose(lean=[-4, -7, 10, 11, 9, 6, 4, 2, 1][i], step=[-3, -5, 11, 12, 10, 7, 4, 2, 0][i], sink=[1, 2, 3, 3, 3, 2, 1, 1, 0][i], right=[-60, -88, 6, 26, 30, 22, 12, 5, 0][i], left=[28, 44, -14, -24, -20, -14, -8, -3, 0][i],
             wing=[1, 1.03, 1.1, 1.1, 1.06, 1.03, 1, 1, 1][i], flap=[7, 12, -9, -7, -4, -2, 0, 0, 0][i], wind=i * .7, blow=[1.1, 1, 1.8, 1.9, 1.7, 1.4, 1.2, 1.1, 1][i], lift=[0, 0, .3, .35, .3, .2, .1, 0, 0][i], blood=[1, 1.15, 0, 0, 0, .5, .8, 1, 1][i], eye=[0, .6, 1.6, 1.4, 1, .4, 0, 0, 0][i])
    _pool(f, i, n); vampire(f, p)
    if 2 <= i <= 6:
        a, b = [0, 0, 0, .1, .35, .6, .8][i], [0, 0, .85, 1, 1, 1, 1][i]
        for k in range(5):
            r = 50 + k * 8
            f.ribbon(lambda u: (20 + math.cos(-1.75 + 2.7 * u) * r, -54 + math.sin(-1.75 + 2.7 * u) * r * .92), 4.2 - k * .3, a + k * .02, b - k * .03, [(1.4, BLOOD[0]), (1.05, BLOOD[2]), (.8, BLOOD[3]), (.5, BLOOD[4])] + ([(.28, BLOOD[5])] if i < 4 else []), keep=[1, 1, 1, 1, 1, .75, .4][i])


@fx(W, H, 19, [60, 60, 60, 60, 60, 60, 60, 60, 110, 45, 45, 70, 70, 80, 80, 80, 80, 90, 90], CX, CY)
def vamp_in(f, i, n):
    """변신: 피가 소녀를 감싸 고치가 됨 → 금이 감 → 터지며 여왕가 나옴"""
    r = rnd(51); w = i * .55
    if i <= 8:
        t = (i + 1) / 7; k = clamp(t)
        f.disc(0, 2, 12 + 34 * k, BLOOD[0], sy=.2); f.disc(0, 2, 8 + 30 * k, BLOOD[2], sy=.19)
        for q in range(8):  # 휘감아 오르는 피
            a0 = q * math.tau / 8 + i * .75; far = 92 * (1 - ease(t)) + 22
            f.ribbon(lambda u: (math.cos(a0 + u * 3.4) * far * (1 - .45 * u), 4 - 112 * u * (.6 + .4 * k) + math.sin(a0 + u * 3.4) * (7 + far * .16)), 2.6 + 4 * k, 0, 1, [(1.3, BLOOD[0]), (1, BLOOD[2]), (.65, BLOOD[3]), (.3, BLOOD[4])], taper=.7, steps=110)
        if i >= 3:  # 고치
            o = clamp((i - 2) / 4); s = 1 + (.05 * math.sin(i * 2.4) if i > 5 else 0); hw, hh = 27 * o * s, 58 * o * s; cy = -4 - hh
            g = Frame(f.w, f.h, f.cx, f.cy)
            for c, d in ((BLOOD[1], 0), (BLOOD[2], 5), (BLOOD[3], 13)): g.put(((g.X + d * .35) / max(hw - d, 1)) ** 2 + ((g.Y - cy + d * .5) / max(hh - d, 1)) ** 2 <= 1, c)
            for q in range(6):  # 감긴 날개막의 결
                g.ribbon(lambda u: (math.sin(u * 2.6 + q) * hw * .8, cy - hh + 2 * hh * u), 2, .05, .95, [(1, BLOOD[1]), (.4, BLOOD[4])], steps=70)
            g.a[((g.X / max(hw, 1)) ** 2 + ((g.Y - cy) / max(hh, 1)) ** 2) > 1] = 0; g.outline(INK); f.over(g)
            if i >= 6:  # 금이 가며 빛이 샘
                for q in range(3 + (i - 6) * 3):
                    x, y = r.uniform(-8, 8), cy + r.uniform(-hh, hh) * .6; a = r.uniform(0, math.tau)
                    for _ in range(4): x1, y1 = x + math.cos(a) * 9, y + math.sin(a) * 11; f.line(x, y, x1, y1, BLOOD[5], 2 if i == 8 else 1); x, y = x1, y1; a += r.uniform(-1, 1)
        return
    body = Frame(f.w, f.h, f.cx, f.cy); o = [.45, .9, 1.12, 1.12, 1.08, 1.05, 1.03, 1.01, 1, 1][i - 9]
    q = i - 9
    vampire(body, Pose(wing=o, flap=[-20, 4, 13, 11, 7, 4, 2, 1, 0, 0][q], hover=[2, 7, 12, 12, 9, 5, 2, 0, 0, 0][q], sink=[2, -1, -2, -2, -1, 0, 2, 2, 1, 0][q], left=[-20, 40, 58, 56, 46, 34, 20, 10, 4, 0][q], right=[20, -40, -58, -56, -46, -34, -20, -10, -4, 0][q],
                       wind=w, blow=[1, 1.5, 1.9, 1.8, 1.6, 1.4, 1.25, 1.15, 1.05, 1][q], lift=[0, .5, 1, .95, .75, .5, .3, .15, .05, 0][q], blood=[0, 0, 1.4, 1.4, 1.3, 1.25, 1.2, 1.1, 1, 1][q], eye=[0, 1.6, 1.6, 1.4, 1, .6, .3, 0, 0, 0][q]))
    u = (i - 9) / 9
    if i <= 12:  # 뒤로 뻗는 빛살
        for q in range(18):
            a = q / 18 * math.tau + .1; l = (130 if q % 2 else 96) * [.7, 1, .95, .6][i - 9]; s = pol(a + math.pi / 2, 7 * [1, 1, .7, .4][i - 9]); f.poly([(-s[0], -60 - s[1]), (math.cos(a) * l, -60 + math.sin(a) * l), (s[0], -60 + s[1])], BLOOD[[4, 3, 2, 1][i - 9]])
    _pool(f, i, 8)
    for q in range(2): f.ring(0, 2, 16 + 88 * ease(u * 1.4 - q * .16), 5 - 4 * u, BLOOD[4 - q], sy=.17, keep=1.1 - u * 1.2)
    if i == 9: body.a[body.a[..., 3] > 0] = (*BLOOD[5], 255)            # 하얗게 타오른 실루엣
    if i == 10: m = body.a[..., 3] > 0; lum = body.a[..., :3].sum(-1); body.a[m] = (*BLOOD[1], 255); body.a[m & (lum > 260)] = (*BLOOD[4], 255)
    f.over(body)
    for k in range(38):  # 터져 나간 고치 조각 · 피
        a, sp = r.uniform(0, math.tau), r.uniform(40, 105); d = 12 + sp * ease(u * 1.5); x, y = math.cos(a) * d, -64 + math.sin(a) * d * .8 + 95 * u * u; z = r.uniform(3, 7) * (1 - u)
        if u < .85 and z > .8: b = a + u * 9; f.poly([(x + math.cos(b) * z * 1.6, y + math.sin(b) * z * 1.6), (x + math.cos(b + 2) * z, y + math.sin(b + 2) * z), (x + math.cos(b + 4) * z, y + math.sin(b + 4) * z)], BLOOD[2 + k % 3])
    for k in range(16):
        a = r.uniform(math.pi * .9, math.tau * 1.05); d = 16 + 92 * ease(u * 1.15) * r.uniform(.6, 1.1)
        if 10 <= i <= 17: bat(f, math.cos(a) * d, -70 + math.sin(a) * d * .85, i + k, k % 3 != 0, BLOOD)


OFF_MS = [90, 70, 70, 60, 60, 60, 60, 60, 60, 80, 50, 60, 70, 70, 80, 80, 90, 100, 110]


@fx(W, H, 19, OFF_MS, CX, CY)
def vamp_off(f, i, n):
    """풀림: 몸에 금이 감 → 날개가 박쥐로 부서짐 → 발끝부터 피로 변함 → 소녀 크기로 줄어듦 → 깨짐 (10번째 장부터 게임이 그 자리에 소녀를 그림)"""
    P = lambda t: clamp(t); w = i * .5; lay = [(1.4, BLOOD[0]), (1, BLOOD[2]), (.6, BLOOD[3]), (.28, BLOOD[4])]
    shrink = [1, 1, 1, 1, 1, 1, 1, .96, .88, .78][min(i, 9)]
    pose = Pose(lean=[-3, -5, -4, 0, 3, 5, 6, 6, 5, 4][min(i, 9)], sink=[-1, -2, -1, 1, 3, 4, 5, 5, 4, 3][min(i, 9)], left=[14, 34, 26, 8, -8, -16, -20, -22, -22, -22][min(i, 9)], right=[-14, -34, -26, -8, 8, 16, 20, 22, 22, 22][min(i, 9)],
                wing=[1.04, 1.1, 1.08, 1, .92, .86, .8, .76, .72, .7][min(i, 9)], flap=[6, 12, 9, 2, -5, -10, -14, -17, -19, -20][min(i, 9)], wind=w, blow=1.3, lift=[.1, .3, .2, 0, 0, 0, 0, 0, 0, 0][min(i, 9)], blood=0, eye=[.8, 1.4, .9, .4, 0, 0, 0, 0, 0, 0][min(i, 9)])
    wide = 40 * (1 - .75 * P((i - 9) / 9)); 
    if i < 17: f.disc(0, 1, wide, BLOOD[0], sy=.13); f.disc(0, 1, wide * .82, BLOOD[1], sy=.12)
    if i < 12:  # 날개: 바깥부터 박쥐가 되어 떨어져 나감
        g = _wings(f, pose)
        if i < 3: f.over(g)
        else: scatter(f, g, (i - 2) / 8, rnd(61), 20, BLOOD, fall=34, top=False)
    b = _body(f, pose); on = b.a[..., 3] > 0; lum = b.a[..., :3] @ np.array([.3, .59, .11])
    if i >= 3:  # 피가 발끝에서 머리로 차오르며 몸을 삼킴
        y = 6 - 124 * P([0, 0, 0, .14, .32, .52, .72, .9, 1.1, 1.1][min(i, 9)]) + np.sin(f.X * .3 + i * 1.7) * 2.4; m = on & (f.Y > y)
        for lo, c in ((-1, 0), (22, 1), (46, 2), (90, 3), (170, 4)): b.a[m & (lum > lo)] = (*BLOOD[c], 255)
        b.a[on & (np.abs(f.Y - y) < 1.3)] = (*BLOOD[5], 255)
    if shrink < 1:  # 발을 기준으로 줄어듦
        yy, xx = np.nonzero(np.ones_like(on)); j = np.floor(f.cy + (yy + .5 - f.cy) / shrink).astype(int); k = np.floor(f.cx + (xx + .5 - f.cx) / (shrink * .94)).astype(int)
        ok = (j >= 0) & (k >= 0) & (j < f.h) & (k < f.w); a = np.zeros_like(b.a); a[yy[ok], xx[ok]] = b.a[j[ok], k[ok]]; b.a = a; on = a[..., 3] > 0
    r = rnd(62)
    if i <= 2 or i == 9:  # 금: 처음엔 가슴에서 뻗고, 마지막엔 껍질 전체에
        c = Frame(f.w, f.h, f.cx, f.cy); top = -66 if i <= 2 else -46
        for q in range((3, 6, 10)[i] if i <= 2 else 12):
            x, y = r.uniform(-5, 5), top + r.uniform(-6, 6) * (1 if i <= 2 else 5); a = r.uniform(0, math.tau)
            for _ in range(2 + min(i, 3)): x1, y1 = x + math.cos(a) * 7, y + math.sin(a) * 8; c.line(x, y, x1, y1, BLOOD[5], 2 if i == 9 and q % 3 == 0 else 1); x, y = x1, y1; a += r.uniform(-.9, .9)
        m = (c.a[..., 3] > 0) & on; b.a[m] = c.a[m]
    if i <= 9: f.over(b)
    if 4 <= i <= 9:  # 몸을 감고 오르는 핏줄기: 갈수록 조여 듦
        t = (i - 4) / 5
        for q in range(3):
            a0 = q * math.tau / 3 - i * .9; far = 38 - 18 * t; v = .55 * t
            f.ribbon(lambda u: (math.cos(a0 - u * 5) * far * (1 - .35 * u), 2 - (104 - 24 * t) * u + math.sin(a0 - u * 5) * 5), 1.7, v, v + .42, lay, taper=1, steps=90)
    if i >= 10:  # 껍질이 깨짐: 조각 · 핏방울 · 박쥐
        u = (i - 9) / 9
        if i == 10:
            for q in range(14):
                a = q / 14 * math.tau + .1; l = 74 if q % 2 else 54; z = pol(a + math.pi / 2, 3.4); x, y = pol(a, 26); f.poly([(x - z[0], -42 + y - z[1]), (math.cos(a) * l, -42 + math.sin(a) * l), (x + z[0], -42 + y + z[1])], BLOOD[4])
        scatter(f, b, .34 + 1.25 * u, rnd(63), 14, BLOOD, fall=56)
        for q in range(2): f.ring(0, 1, 14 + 62 * ease(u * 1.5 - q * .2), 3.4 - 2.6 * P(u * 1.3), BLOOD[4 - q], sy=.17, keep=1.1 - u * 1.4)
        for k in range(26):
            a, sp = r.uniform(0, math.tau), r.uniform(26, 78); d = 12 + sp * ease(u * 1.7); x, y = math.cos(a) * d, -42 + math.sin(a) * d * .8 + 74 * u * u; z = r.uniform(2, 5) * (1 - u); t = a + u * 8
            if u < .8 and z > .8 and y < 3: f.poly([(x + math.cos(t) * z * 1.5, y + math.sin(t) * z * 1.5), (x + math.cos(t + 2) * z, y + math.sin(t + 2) * z), (x + math.cos(t + 4) * z, y + math.sin(t + 4) * z)], BLOOD[2 + k % 3])
        f.a[f.Y > 6] = 0  # 바닥 아래로는 안 떨어짐

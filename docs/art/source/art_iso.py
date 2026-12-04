"""Lord of the Night - 2.5D quarter-view pixel art (C-007).

마름모 타일 32x16 (2:1, 필드·영지 공용) + 비스듬히 본 건물·나무·바위·벽. 색·윤곽은 art.py 그대로.
- 땅 타일: art.py의 16x16 네모 타일 무늬를 마름모로 비춰서 (같은 색·같은 무늬)
- 건물: 바닥이 마름모(칸 수 그대로)인 상자 + 지붕. 그림 아래 꼭짓점 = 바닥 아래 꼭짓점
- 나무·바위·벽: 한 칸 위로 솟는 그림 (그림 아래 가운데 = 칸 아래 꼭짓점)

실행: python docs/art/source/art_iso.py assets/pixel/iso   (프로젝트 폴더에서)
→ assets/pixel/iso/tiles/*.png · objects/*.png · buildings/*.png + docs/art/preview/preview_iso.png
"""
import csv
import math
import os
import random
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from art import P, Canvas, EMBLEM, tile, buildings as flat_buildings  # noqa: E402

TW, TH = 32, 16  # 마름모 한 칸 (반 너비 16 · 반 높이 8)
HW, HH = TW // 2, TH // 2


# ── 그리기 부품 ──────────────────────────────────────────

def fill_poly(c, pts, ch):
    """다각형 안 픽셀 채우기 (픽셀 가운데 기준)."""
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    for y in range(int(math.floor(min(ys))), int(math.ceil(max(ys))) + 1):
        for x in range(int(math.floor(min(xs))), int(math.ceil(max(xs))) + 1):
            if inside(pts, x + 0.5, y + 0.5):
                c.set(x, y, ch)


def inside(pts, x, y):
    n = len(pts)
    hit = False
    j = n - 1
    for i in range(n):
        xi, yi = pts[i]
        xj, yj = pts[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi + 1e-9) + xi:
            hit = not hit
        j = i
    return hit


def iso(u, v, ox, oy):
    """칸 좌표 (u, v) → 그림 좌표. (0, 0) = 바닥 위 꼭짓점이 (ox, oy)."""
    return (ox + (u - v) * HW, oy + (u + v) * HH)


def project_flat(img16, w, h, ox, oy, c, skip_alpha=True):
    """네모 그림(칸 w×h, 칸당 16px)을 마름모 바닥에 비춰 그리기."""
    src = img16.load() if hasattr(img16, 'load') else None
    W, H = img16.size
    for y in range(c.h):
        for x in range(c.w):
            a = (x + 0.5 - ox) / HW
            b = (y + 0.5 - oy) / HH
            u = (a + b) / 2.0
            v = (b - a) / 2.0
            if 0 <= u < w and 0 <= v < h:
                sx = min(int(u / w * W), W - 1)
                sy = min(int(v / h * H), H - 1)
                px = src[sx, sy]
                if px[3] == 0 and skip_alpha:
                    continue
                c.set(x, y, nearest_key(px[:3]))


_KEY_CACHE = {}


def nearest_key(rgb):
    if rgb in _KEY_CACHE:
        return _KEY_CACHE[rgb]
    best = min(P, key=lambda k: sum((a - b) ** 2 for a, b in zip(P[k], rgb)))
    _KEY_CACHE[rgb] = best
    return best


# ── 땅 타일 (마름모 32×16) ──────────────────────────────

# 땅 타일의 바닥색 (솟는 것은 objects로 따로): 숲 바닥 · 바위 바닥
GROUND_ONLY = {
    'forest': ('v', 'g', 'G'),
    'rock': ('u', 'U', 'S'),
}


def iso_tile(kind, seed=0):
    c = Canvas(TW, TH)
    if kind in GROUND_ONLY:
        base, a, b = GROUND_ONLY[kind]
        flat = Canvas(16, 16)
        flat.rect(0, 0, 15, 15, base)
        rnd = random.Random(seed)
        for _ in range(14):
            flat.set(rnd.randrange(16), rnd.randrange(16), a if rnd.random() < 0.6 else b)
        img = flat.image(outline=False)
    else:
        img = tile(kind, seed).image(outline=False)
    project_flat(img, 1, 1, HW, 0, c)
    return c


# ── 솟는 것: 나무 · 바위 · 벽 ───────────────────────────

def tree(seed=0):
    rnd = random.Random(seed)
    c = Canvas(32, 44)
    # 줄기 (아래 가운데 = 칸 아래 꼭짓점 근처)
    c.rect(14, 30, 17, 40, 'n')
    c.rect(15, 30, 15, 40, 'w')
    # 잎 덩어리 세 겹
    for cx, cy, r, col in ((16, 22, 11, 'v'), (16, 18, 10, 'g'), (13, 13, 7, 'G'), (19, 11, 5, 'G'), (12, 9, 3, 'L')):
        for y in range(cy - r, cy + r + 1):
            for x in range(cx - r, cx + r + 1):
                if (x - cx) ** 2 + ((y - cy) * 1.15) ** 2 <= r * r:
                    c.set(x, y, col)
    for _ in range(18):
        x, y = rnd.randrange(6, 26), rnd.randrange(6, 30)
        if c.px[y][x] in ('g', 'G'):
            c.set(x, y, 'L' if rnd.random() < 0.4 else 'v')
    return c


def rock(seed=0):
    rnd = random.Random(seed)
    c = Canvas(32, 24)
    pts = [(5, 20), (4, 14), (9, 7), (17, 4), (25, 8), (28, 15), (26, 21), (15, 23)]
    fill_poly(c, pts, 'S')
    fill_poly(c, [(15, 23), (26, 21), (28, 15), (20, 16)], 's')
    fill_poly(c, [(9, 7), (17, 4), (20, 9), (12, 11)], 'T')
    for _ in range(10):
        x, y = rnd.randrange(6, 26), rnd.randrange(8, 21)
        if c.px[y][x] == 'S':
            c.set(x, y, 's')
    return c


def block(height, top='S', left='s', right='d', mortar='d', seed=0):
    """한 칸 상자 (벽): 바닥 32×16 + 높이."""
    c = Canvas(TW, TH + height)
    oy = height
    t, r, b, l = iso(0, 0, HW, oy), iso(1, 0, HW, oy), iso(1, 1, HW, oy), iso(0, 1, HW, oy)
    up = lambda p: (p[0], p[1] - height)
    fill_poly(c, [l, b, up(b), up(l)], left)
    fill_poly(c, [b, r, up(r), up(b)], right)
    fill_poly(c, [up(t), up(r), up(b), up(l)], top)
    for y in range(4, height + TH, 4):  # 돌 줄눈
        for x in range(0, TW):
            if c.px[y][x] in (left, right) and (x + y // 4 * 3) % 7 == 0:
                c.set(x, y, mortar)
    return c


# ── 건물 (바닥 마름모 w×h 칸 + 벽 + 지붕) ─────────────────

def box_building(w, h, wall_h, wall='W', wall_d='w', roof='R', roof_d='r', roof_h=None, flat_roof=False,
                 door='n', emblem=None, windows=True, stone=False, chimney=False):
    roof_h = roof_h if roof_h is not None else (w + h) * 3
    top_pad = (0 if flat_roof else roof_h) + wall_h + 2
    W = (w + h) * HW
    H = (w + h) * HH + top_pad
    c = Canvas(W, H)
    ox, oy = h * HW, top_pad  # 바닥 위 꼭짓점
    T, R, B, L = iso(0, 0, ox, oy), iso(w, 0, ox, oy), iso(w, h, ox, oy), iso(0, h, ox, oy)
    up = lambda p, d=wall_h: (p[0], p[1] - d)
    # 벽 두 면: 왼쪽 앞(L→B) 밝게, 오른쪽 앞(B→R) 어둡게
    fill_poly(c, [L, B, up(B), up(L)], wall)
    fill_poly(c, [B, R, up(R), up(B)], wall_d)
    # 벽 무늬: 나무 판자 세로줄 / 돌 줄눈
    for x in range(int(L[0]), int(R[0])):
        for y in range(int(up(T)[1]), H):
            ch = c.px[y][x] if 0 <= y < H and 0 <= x < W else None
            if ch == wall:
                if stone and (x * 3 + y * 5) % 11 == 0:
                    c.set(x, y, wall_d)
                elif not stone and x % 5 == 0:
                    c.set(x, y, wall_d)
            elif ch == wall_d and stone and (x * 5 + y * 3) % 13 == 0:
                c.set(x, y, 'K' if wall_d == 'd' else wall)

    def face_pt(a, b, t, s):  # 면 위 점: 아래 모서리 a→b를 t, 높이 s
        return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t - s * wall_h)

    def face_rect(a, b, t0, t1, s0, s1, ch):
        fill_poly(c, [face_pt(a, b, t0, s0), face_pt(a, b, t1, s0), face_pt(a, b, t1, s1), face_pt(a, b, t0, s1)], ch)

    # 문 (왼쪽 앞면 가운데), 창문 (양쪽)
    dw = 0.5 / max(w, 1)
    face_rect(L, B, 0.5 - dw / 2, 0.5 + dw / 2, 0.0, min(0.62, 9.0 / wall_h), door)
    if windows and wall_h >= 12:
        for t in (0.18, 0.82):
            face_rect(L, B, t - 0.06, t + 0.06, 0.45, 0.72, 'K')
            face_rect(L, B, t - 0.035, t + 0.035, 0.5, 0.67, 'z')
        for t in (0.3, 0.7):
            face_rect(B, R, t - 0.06, t + 0.06, 0.45, 0.72, 'K')
            face_rect(B, R, t - 0.035, t + 0.035, 0.5, 0.67, 'O')
    # 지붕
    uT, uR, uB, uL = up(T), up(R), up(B), up(L)
    if flat_roof:
        fill_poly(c, [uT, uR, uB, uL], roof)
        fill_poly(c, [uT, uR, (uR[0], uR[1] + 2), (uT[0], uT[1] + 2)], roof_d)  # 뒤쪽 테두리
    else:
        # 용마루: 긴 쪽 방향 (w ≥ h면 u 방향)
        if w >= h:
            a = iso(0, h / 2, ox, oy - wall_h - roof_h)
            b = iso(w, h / 2, ox, oy - wall_h - roof_h)
        else:
            a = iso(w / 2, 0, ox, oy - wall_h - roof_h)
            b = iso(w / 2, h, ox, oy - wall_h - roof_h)
        if w >= h:
            fill_poly(c, [uT, uR, b, a], roof)        # 뒤쪽 면
            fill_poly(c, [uL, uB, b, a], roof)        # 앞 왼쪽 면 (밝게)
            fill_poly(c, [uB, uR, b], roof_d)         # 오른쪽 박공
            fill_poly(c, [uT, uL, a], roof_d)
        else:
            fill_poly(c, [uT, uL, b, a], roof)
            fill_poly(c, [uR, uB, b, a], roof_d)
            fill_poly(c, [uL, uB, b], roof)
            fill_poly(c, [uT, uR, a], roof_d)
        # 기와 줄
        for y in range(0, H):
            for x in range(0, W):
                if c.px[y][x] == roof and (y % 3 == 0) and (x + y) % 2 == 0:
                    c.set(x, y, roof_d)
        # 용마루 선
        n = int(max(abs(b[0] - a[0]), abs(b[1] - a[1]))) + 1
        for k in range(n + 1):
            c.set(int(a[0] + (b[0] - a[0]) * k / n), int(a[1] + (b[1] - a[1]) * k / n), roof_d)
    if chimney:
        cx = int(uR[0] - (w + h) * 3)
        cy = int((uR[1] + (a[1] if not flat_roof else uR[1])) / 2) - 2
        c.rect(cx, cy - 6, cx + 3, cy + 2, 's')
        c.set(cx + 1, cy - 7, 'S')
    if emblem:  # 오른쪽 앞면 가운데 간판
        m = face_pt(B, R, 0.5, 0.42)
        ex, ey = int(m[0]) - 3, int(m[1]) - 3
        c.rect(ex - 1, ey - 1, ex + 5, ey + 5, 'b')
        c.art(ex, ey, EMBLEM[emblem])
    return c


def flat_building(img, w, h, extra=None):
    """땅에 붙은 건물 (광장·농장·묘지·소환진): 네모 그림을 마름모로 비춤 + 솟는 것 몇 개."""
    pad = 18
    c = Canvas((w + h) * HW, (w + h) * HH + pad)
    project_flat(img, w, h, h * HW, pad, c)
    if extra:
        extra(c, h * HW, pad)
    return c


def stamp(c, src, x, y):
    for yy in range(src.h):
        for xx in range(src.w):
            if src.px[yy][xx]:
                c.set(x + xx, y + yy, src.px[yy][xx])


def castle():
    w = h = 4
    pad = 72
    c = Canvas((w + h) * HW, (w + h) * HH + pad)
    ox, oy = h * HW, pad

    def place(img, wu, hv, u, v, lift=0):
        """img(바닥 wu×hv)의 아래 꼭짓점을 칸 (u + wu, v + hv)에 맞춰 찍기. lift = 그만큼 위(성벽 위)."""
        tx, ty = iso(u + wu, v + hv, ox, oy - lift)
        stamp(c, img, int(tx - wu * HW), int(ty - img.h))

    wall_h = 22
    place(box_building(4, 4, wall_h, wall='S', wall_d='s', roof='s', roof_d='d', flat_roof=True, door='K', windows=False, stone=True), 4, 4, 0, 0)
    # 가운데 본채 (2×2, 높고 뾰족한 보라 지붕) — 성벽 위에 섬
    place(box_building(2, 2, 18, wall='S', wall_d='s', roof='Q', roof_d='q', roof_h=16, door='K', windows=True, stone=True), 2, 2, 1, 1, wall_h)
    # 망루 둘 (왼쪽·오른쪽 모서리)
    for (u, v) in ((0, 3), (3, 0)):
        place(box_building(1, 1, wall_h + 18, wall='S', wall_d='s', roof='q', roof_d='a', roof_h=12, door='K', windows=False, stone=True), 1, 1, u, v)
    # 성문 (앞 왼쪽 면 가운데) · 깃발
    L, B = iso(0, h, ox, oy), iso(w, h, ox, oy)
    gx, gy = int((L[0] + B[0]) / 2), int((L[1] + B[1]) / 2)
    c.rect(gx - 4, gy - 14, gx + 3, gy - 1, 'K')
    c.rect(gx - 3, gy - 12, gx + 2, gy - 1, 'n')
    for k in range(-2, 2, 2):
        c.rect(gx + k, gy - 12, gx + k, gy - 1, 'w')
    for (u, v) in ((1.2, 4), (2.8, 4)):
        x, y = iso(u, v, ox, oy)
        c.rect(int(x), int(y) - 20, int(x) + 2, int(y) - 12, 'r')
        c.set(int(x) + 1, int(y) - 17, 'O')
    return c


def pad_top(c, n):
    out = Canvas(c.w, c.h + n)
    stamp(out, c, 0, n)
    return out


def portal(lit):
    w = h = 2
    pad = 34
    c = Canvas((w + h) * HW, (w + h) * HH + pad)
    ox, oy = h * HW, pad
    fill_poly(c, [iso(0, 0, ox, oy), iso(2, 0, ox, oy), iso(2, 2, ox, oy), iso(0, 2, ox, oy)], 'S')
    fill_poly(c, [iso(0.3, 0.3, ox, oy), iso(1.7, 0.3, ox, oy), iso(1.7, 1.7, ox, oy), iso(0.3, 1.7, ox, oy)], 'T')
    # 돌기둥 둘 + 아치: 바닥 앞쪽 가운데 줄에 넓게 (왼쪽 기둥 · 오른쪽 기둥이 같은 깊이)
    a, b = iso(0.2, 1.5, ox, oy), iso(1.5, 0.2, ox, oy)
    cx = (a[0] + b[0]) / 2
    foot = int(a[1])
    top = foot - 28
    rx = (b[0] - a[0]) / 2
    # 안쪽 먼저: 켜지면 보라 소용돌이, 꺼지면 어두운 돌
    inner = 'p' if lit else 'A'
    for y in range(int(top - 10), foot):
        for x in range(int(a[0]) + 3, int(b[0]) - 2):
            ry = (y - top) / 10 if y < top else 0
            if y >= top or (x - cx) ** 2 / (rx - 3) ** 2 + ry * ry <= 1:
                c.set(x, y, inner)
    if lit:
        mid = (top + foot) / 2
        for k in range(0, 720, 9):
            t = math.radians(k)
            r = 2 + k / 720 * (rx - 6)
            c.set(int(cx + r * math.cos(t)), int(mid + r * 0.9 * math.sin(t)), 'X' if k % 2 else 'P')
    # 그 위에 기둥과 아치
    for p in (a, b):
        c.rect(int(p[0]) - 2, top, int(p[0]) + 2, foot, 's')
        c.rect(int(p[0]) - 1, top, int(p[0]), foot, 'S')
    for k in range(0, 181, 2):
        t = math.radians(k)
        x, y = cx - rx * math.cos(t), top - 10 * math.sin(t)
        c.rect(int(x) - 2, int(y) - 1, int(x) + 2, int(y) + 2, 's')
        c.set(int(x), int(y) - 1, 'S')
    return c


def ruin(w, h):
    rnd = random.Random(w * 7 + h)
    c = box_building(w, h, 10, wall='S', wall_d='s', roof='h', roof_d='n', flat_roof=True, door='K', windows=False, stone=True)
    # 무너짐: 위쪽을 듬성듬성 지움 + 바닥 잔해
    for y in range(0, c.h):
        for x in range(c.w):
            if c.px[y][x] and y < c.h - (w + h) * HH + 2 and rnd.random() < 0.35:
                c.px[y][x] = None
    for _ in range(10 * w):
        x, y = rnd.randrange(4, c.w - 4), rnd.randrange(c.h - (w + h) * HH, c.h - 2)
        c.rect(x, y, x + 1, y, 'T')
    return c


def gallows():
    c = Canvas(32, 40)
    ox, oy = HW, 24
    fill_poly(c, [iso(0.1, 0.1, ox, oy), iso(0.9, 0.1, ox, oy), iso(0.9, 0.9, ox, oy), iso(0.1, 0.9, ox, oy)], 'n')
    c.rect(9, 4, 11, 30, 'w')      # 기둥
    c.rect(9, 4, 24, 6, 'w')       # 들보
    c.set(10, 3, 'W')
    c.rect(22, 7, 22, 13, 'B')     # 밧줄
    c.rect(21, 14, 23, 16, 'B')
    return c


def well():
    c = box_building(1, 1, 7, wall='S', wall_d='s', roof='c', roof_d='C', flat_roof=True, door='s', windows=False, stone=True)
    c = pad_top(c, 14)
    c.rect(6, 4, 7, 20, 'w')
    c.rect(24, 4, 25, 20, 'w')
    c.rect(4, 2, 27, 4, 'r')
    c.rect(4, 4, 27, 4, 'R')
    c.rect(15, 5, 16, 10, 'B')
    return c


# 건물별 색 (art.py의 정면 그림과 같은 색)
STYLE = {
    'house': dict(roof='R', roof_d='r', chimney=True),
    'canteen': dict(roof='h', roof_d='o', emblem='meat', chimney=True),
    'tax_office': dict(roof='q', roof_d='a', wall='b', wall_d='B', emblem='coin'),
    'smithy': dict(roof='d', roof_d='a', wall='S', wall_d='s', emblem='anvil', chimney=True, stone=True),
    'blood_vault': dict(roof='r', roof_d='a', wall='S', wall_d='s', emblem='drop', stone=True, windows=False),
    'barracks_rest': dict(roof='u', roof_d='g', emblem='bed'),
    'hunting_lodge': dict(roof='w', roof_d='n', wall='W', wall_d='n', emblem='antler'),
    'lumber_yard': dict(roof='g', roof_d='v', emblem='axe', windows=False),
    'quarry': dict(roof='s', roof_d='d', emblem='pick', windows=False),
    'hospital': dict(roof='u', roof_d='g', wall='b', wall_d='B', emblem='cross'),
    'mana_plant': dict(roof='p', roof_d='a', wall='S', wall_d='s', emblem='bolt', stone=True),
    'school': dict(roof='Q', roof_d='q', wall='b', wall_d='B', emblem='book', chimney=True),
    'military': dict(roof='r', roof_d='n', wall='w', wall_d='n', emblem='sword'),
    'lab': dict(roof='a', roof_d='A', wall='s', wall_d='d', emblem='flask', stone=True),
}
FLAT = ('plaza', 'farm', 'graveyard', 'summon_circle')


def sizes():
    path = os.path.join(os.path.dirname(__file__), '..', '..', 'data', 'buildings.csv')
    out = {}
    with open(path, encoding='utf-8-sig') as f:
        for row in csv.DictReader(f):
            w, h = row['size'].split('x')
            out[row['id']] = (int(w), int(h))
    return out


def iso_buildings():
    S = sizes()
    flat = {k: v.image(outline=False) for k, v in flat_buildings().items()}
    B = {}
    for bid, st in STYLE.items():
        w, h = S[bid]
        B[bid] = box_building(w, h, 12 + 4 * (w - 1), **st)
    for bid in FLAT:
        w, h = S[bid]
        extra = None
        if bid == 'graveyard':
            def extra(c, ox, oy):
                for (u, v) in ((0.6, 0.6), (1.5, 0.6), (2.4, 0.6), (0.6, 1.6), (1.5, 1.6), (2.4, 1.6), (1.0, 2.5), (2.0, 2.5)):
                    x, y = iso(u, v, ox, oy)
                    c.rect(int(x) - 2, int(y) - 7, int(x) + 2, int(y), 'S')
                    c.rect(int(x) - 1, int(y) - 8, int(x) + 1, int(y) - 8, 'S')
                    c.set(int(x), int(y) - 5, 's')
        elif bid == 'farm':
            def extra(c, ox, oy):
                hut = box_building(1, 1, 8, roof='h', roof_d='o', windows=False)
                x, y = iso(2, 3, ox, oy)
                stamp(c, hut, int(x) - 0, int(y) - hut.h)
        B[bid] = flat_building(flat[bid], w, h, extra)
    B['gallows'] = gallows()
    B['well'] = well()
    B['castle'] = castle()
    B['portal'] = portal(False)
    B['portal_lit'] = portal(True)
    B['ruin'] = ruin(2, 2)
    return B


TILES = ['grass', 'grass2', 'dirt', 'path', 'herb', 'mushroom', 'forest', 'rock', 'water', 'bridge', 'brush', 'ruin', 'castle_ground']


def main(out, preview=None):
    for d in ('tiles', 'objects', 'buildings'):
        os.makedirs(f'{out}/{d}', exist_ok=True)
    imgs = {}
    for i, k in enumerate(TILES):
        im = iso_tile(k, seed=i + 3).image(outline=False)
        im.save(f'{out}/tiles/{k}.png')
        imgs['t_' + k] = im
    objs = {'tree': tree(1), 'tree2': tree(7), 'rock': rock(2), 'wall': block(20), 'field_tree': tree(4)}
    for k, cv in objs.items():
        im = cv.image()
        im.save(f'{out}/objects/{k}.png')
        imgs['o_' + k] = im
    for k, cv in iso_buildings().items():
        im = cv.image()
        im.save(f'{out}/buildings/{k}.png')
        imgs['b_' + k] = im
    if preview:
        cols = 8
        cell = 110
        rows = (len(imgs) + cols - 1) // cols
        sheet = Image.new('RGBA', (cols * cell, rows * cell), (40, 34, 30, 255))
        for i, im in enumerate(imgs.values()):
            x, y = (i % cols) * cell, (i // cols) * cell
            sheet.alpha_composite(im, (x + (cell - im.width) // 2, y + cell - im.height - 4) if im.height < cell else (x, y))
        sheet.resize((sheet.width * 2, sheet.height * 2), Image.NEAREST).save(preview)
    return imgs


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else None)

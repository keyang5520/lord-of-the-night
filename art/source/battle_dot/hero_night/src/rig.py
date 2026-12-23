"""종이 인형 (preview2의 도트 그대로): 부위를 떼어 자세대로 놓음. 작은 움직임은 줄 단위로 밀고 (도트가 안 뭉개짐), 큰 회전만 8배로 키워 돌림."""
import math, os
import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__)); W, H, INK = 144, 116, (10, 8, 13)
lum = lambda a: a[..., :3] @ np.array([.3, .59, .11])


def poly(p):
    im = Image.new("1", (W, H)); ImageDraw.Draw(im).polygon(p, fill=1); return np.array(im)


def spread(img, known, want):
    """want 칸을 가까운 known 칸의 색으로 (가려진 옷 메우기): 같은 줄을 먼저 봄"""
    ys, xs = np.nonzero(known); out = img.copy()
    if len(ys):
        for y, x in zip(*np.nonzero(want)): k = ((ys - y) ** 2 * 3 + (xs - x) ** 2).argmin(); out[y, x] = img[ys[k], xs[k]]
    return out


def biggest(m, least=None):
    """이어진 덩어리 중 가장 큰 것 (least = 이 크기부터 다 남김)"""
    seen, best = np.zeros_like(m), np.zeros_like(m); top = 0
    for y0, x0 in zip(*np.nonzero(m)):
        if seen[y0, x0]: continue
        c = [(y0, x0)]; seen[y0, x0] = True
        for y, x in c:
            for v in range(max(y - 1, 0), min(y + 2, H)):
                for w in range(max(x - 1, 0), min(x + 2, W)):
                    if m[v, w] and not seen[v, w]: seen[v, w] = True; c.append((v, w))
        if least: best[tuple(zip(*c))] = len(c) >= least
        elif len(c) > top: top = len(c); best[:] = False; best[tuple(zip(*c))] = True
    return best


def epx(a):
    p = np.pad(a, 1, mode="edge"); c, u, d, l, r = p[1:-1, 1:-1], p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]; o = np.repeat(np.repeat(c, 2, 0), 2, 1)
    for (j, i), s, t, v, w in (((0, 0), l, u, d, r), ((0, 1), u, r, l, d), ((1, 0), d, l, r, u), ((1, 1), r, d, u, l)): m = (s == t) & (s != v) & (t != w); o[j::2, i::2][m] = s[m]
    return o


class Part:
    def __init__(s, img): s.img = img; s._big = None
    def big(s):
        if s._big is None:
            a = s.img.astype(np.uint32); v = a[..., 0] | a[..., 1] << 8 | a[..., 2] << 16 | a[..., 3] << 24
            for _ in range(3): v = epx(v)
            s._big = v
        return s._big
    def move(s, dx, dy):
        dx, dy = round(dx), round(dy); o = np.zeros_like(s.img); y0, y1, x0, x1 = max(dy, 0), min(H + dy, H), max(dx, 0), min(W + dx, W); o[y0:y1, x0:x1] = s.img[y0 - dy:y1 - dy, x0 - dx:x1 - dx]; return o
    def rows(s, src, dx):
        """줄 단위: 놓일 줄 y마다 원래 줄 src(y) · 옆으로 dx(원래 줄)"""
        o = np.zeros_like(s.img)
        for y in range(H):
            q = src(y)
            if q is None: continue
            q = int(round(q))
            if not 0 <= q < H: continue
            d = int(round(dx(q))); a, b = max(d, 0), min(W + d, W); o[y, a:b] = s.img[q, a - d:b - d]
        return o
    def turn(s, p0, p, deg, stretch=1.0, axis=0.0):
        """p0을 p에 놓고 deg (반시계 +)만큼 돌림. axis = 늘일 방향 (원래 그림에서의 각도)"""
        t = math.radians(deg); g = (np.arange(3) + .5) / 3; Y, X = np.mgrid[0:H, 0:W]; hit = np.zeros((H, W), int); mid = None
        for j in range(3):
            for i in range(3):
                x, y = X + g[i] - p[0] - .5, Y + g[j] - p[1] - .5; u, v = x * math.cos(t) - y * math.sin(t), x * math.sin(t) + y * math.cos(t)
                if stretch != 1: c, d = math.cos(axis), -math.sin(axis); k = u * c + v * d; u, v = u + c * k * (1 / stretch - 1), v + d * k * (1 / stretch - 1)
                a, b = ((u + p0[0] + .5) * 8).astype(int), ((v + p0[1] + .5) * 8).astype(int); ok = (a >= 0) & (b >= 0) & (a < W * 8) & (b < H * 8); z = np.where(ok, s.big()[np.clip(b, 0, H * 8 - 1), np.clip(a, 0, W * 8 - 1)], 0); hit += (z >> 24) > 0; mid = z if (i, j) == (1, 1) else (z if mid is None else mid); last = z if (j, i) == (0, 0) else np.where((last >> 24) > 0, last, z)
        v = np.where((mid >> 24) > 0, mid, last); o = np.dstack([v & 255, v >> 8 & 255, v >> 16 & 255, v >> 24]).astype(np.uint8); o[hit < 5] = 0; return o
    def bone(s, A0, B0, A, B):
        a0, a1 = math.atan2(A0[1] - B0[1], B0[0] - A0[0]), math.atan2(A[1] - B[1], B[0] - A[0]); d = (math.degrees(a1 - a0) + 180) % 360 - 180; l0, l1 = math.dist(A0, B0), math.dist(A, B)
        if abs(d) < 6 and abs(l1 - l0) < 2.5: return s.move((A[0] + B[0] - A0[0] - B0[0]) / 2, (A[1] + B[1] - A0[1] - B0[1]) / 2)
        if abs(d) < 24 and B0[1] - A0[1] > 5 and B[1] - A[1] > 5 and abs(B0[0] - A0[0]) < (B0[1] - A0[1]) * 1.1:
            k = (B[1] - A[1]) / (B0[1] - A0[1]); f = lambda y: (y - A0[1]) / (B0[1] - A0[1]); back = lambda y: A0[1] + (y - A[1]) / k if A[1] <= y <= B[1] else (y - A[1] + A0[1] if y < A[1] else y - B[1] + B0[1])
            return s.rows(back, lambda q: (A[0] - A0[0]) + (B[0] - A[0] - B0[0] + A0[0]) * min(max(f(q), -.2), 1))
        return s.turn(A0, A, d, min(max(l1 / max(l0, 1), .8), 1.5), a0)


def tube(A, B, r0, r1, cols):
    """가려져 있던 소매: 둥근 막대 (어두움 → 밝음 cols)"""
    o = np.zeros((H, W, 4), np.uint8); Y, X = np.mgrid[0:H, 0:W].astype(float); dx, dy = B[0] - A[0], B[1] - A[1]; q = dx * dx + dy * dy or 1; u = np.clip(((X - A[0]) * dx + (Y - A[1]) * dy) / q, 0, 1); ex, ey = X - A[0] - dx * u, Y - A[1] - dy * u; r = r0 + (r1 - r0) * u; m = ex * ex + ey * ey <= r * r
    s = np.clip(.5 - (ex * .55 + ey * .83) / r * .5, 0, .999); o[m] = np.concatenate([np.array(cols, np.uint8)[(s[m] * len(cols)).astype(int)], np.full((m.sum(), 1), 255, np.uint8)], 1); return o


def line(o, a, b, c):
    a, b = [(round(p[0]), round(p[1])) for p in (a, b)]; n = max(abs(b[0] - a[0]), abs(b[1] - a[1])) or 1
    for i in range(n + 1):
        x, y = round(a[0] + (b[0] - a[0]) * i / n), round(a[1] + (b[1] - a[1]) * i / n)
        if 0 <= x < W and 0 <= y < H: o[y, x] = (*c, 255)


def near(m): n = np.zeros_like(m); n[1:] |= m[:-1]; n[:-1] |= m[1:]; n[:, 1:] |= m[:, :-1]; n[:, :-1] |= m[:, 1:]; return n


def stack(layers, contact):
    """아래부터 쌓기. contact: 위 부위 둘레의 아래 칸을 어둡게. 끝에 바깥 윤곽선"""
    im = np.zeros((H, W, 4), np.uint8)
    for a, edge in layers:
        on = a[..., 3] > 0
        if contact and edge: m = near(on & (lum(a) > 44)) & ~on & (im[..., 3] > 0); im[m, :3] = (im[m, :3] * .22 + np.array(INK) * .78).astype(np.uint8)
        im[on] = a[on]
    im[111:] = 0; on = im[..., 3] > 0; m = near(on & (lum(im) > 44)) & ~on; m[111:] = False; im[m] = (*INK, 255); return im


def reach(S, T, a, b, sign):
    """어깨 S에서 손 T까지: 팔꿈치 · 손 자리 (조금은 늘어남)"""
    d = math.dist(S, T) or .1; far = (a + b) * 1.28
    if d > far: T = (S[0] + (T[0] - S[0]) * far / d, S[1] + (T[1] - S[1]) * far / d); d = far
    if d > a + b - .2: k = d / (a + b); a, b = a * k + .05, b * k + .05
    d = max(d, abs(a - b) + .2); k = (a * a - b * b + d * d) / (2 * d); h = math.sqrt(max(a * a - k * k, 0)); ux, uy = (T[0] - S[0]) / d, (T[1] - S[1]) / d
    return (S[0] + ux * k - uy * h * sign, S[1] + uy * k + ux * h * sign), T

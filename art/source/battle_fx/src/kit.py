"""스킬 이펙트 도트 붓 (C-227). 모든 그림은 부드럽게 하기 없이 색 몇 개로만. 좌표는 칸 가운데가 (0, 0), 아래가 +y."""
import math, random
import numpy as np
from PIL import Image, ImageDraw

def rgb(h): return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
def ramp(*hs): return [rgb(h) for h in hs]
# 갈래색: 어두움 → 밝음 (스킬 아이콘 바탕색과 같은 계열)
VEIL = ramp("0d0a1e", "221c4a", "3f3a8c", "6a66d0", "a5a6ff", "e4e8ff")
LURE = ramp("1c0a24", "4a1c5c", "8a349c", "d05cc8", "ff9ad8", "ffe4f4")
BLOOD = ramp("1a0409", "4e0a16", "94142a", "d8283c", "ff5a6c", "ffe0d8")
GOLD = ramp("2a1606", "6a3c10", "b8762a", "f0b040", "ffdc78", "fff6cc")
BONE = ramp("3a2a34", "8a7480", "c8b8b8", "f4ece0")
INK = rgb("0a080d")
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0


_NOISE = {}


def noise(w, h, cell=6):
    """뭉텅이 무늬 (0 ~ 1 고르게). 사라질 때 모기장 구멍 대신 조각조각 부서지게"""
    if (w, h) not in _NOISE:
        r = np.random.RandomState(227); gw, gh = w // cell + 3, h // cell + 3; g = r.rand(gh, gw)
        y, x = np.mgrid[0:h, 0:w] / cell; i, j = y.astype(int), x.astype(int); v, u = y - i, x - j
        n = (g[i, j] * (1 - u) + g[i, j + 1] * u) * (1 - v) + (g[i + 1, j] * (1 - u) + g[i + 1, j + 1] * u) * v
        _NOISE[w, h] = np.argsort(np.argsort((n + r.rand(h, w) * .06).ravel())).reshape(h, w) / (w * h)
    return _NOISE[w, h]


def ease(t): return 1 - (1 - min(max(t, 0), 1)) ** 3
def clamp(t, a=0.0, b=1.0): return min(max(t, a), b)
def pol(a, r, sy=1.0): return (math.cos(a) * r, math.sin(a) * r * sy)


class Frame:
    def __init__(s, w, h, cx=None, cy=None):
        s.w, s.h = w, h
        s.cx = w / 2 if cx is None else cx
        s.cy = h / 2 if cy is None else cy
        s.a = np.zeros((h, w, 4), np.uint8)
        y, x = np.mgrid[0:h, 0:w]
        s.X, s.Y = x + 0.5 - s.cx, y + 0.5 - s.cy
        s.B = BAYER[y % 4, x % 4]
        s.N = noise(w, h)

    def put(s, mask, c, alpha=255):
        """alpha < 255면 아래 색과 섞지 않고 그 투명도로 (이미 칠한 진한 칸은 남김)"""
        if alpha < 255:
            mask = mask & (s.a[..., 3] < alpha)
        s.a[mask] = (*c, alpha)

    def disc(s, x, y, r, c, alpha=255, sy=1.0):
        s.put((s.X - x) ** 2 + ((s.Y - y) / sy) ** 2 <= r * r, c, alpha)

    def ring(s, x, y, r, w, c, alpha=255, sy=1.0, keep=1.0, gap=None):
        """gap(각도) → True인 곳만. keep < 1이면 점점이 사라짐"""
        d = np.sqrt((s.X - x) ** 2 + ((s.Y - y) / sy) ** 2)
        m = (np.abs(d - r) <= w / 2) & (s.N < keep)
        if gap is not None:
            m &= gap(np.arctan2((s.Y - y) / sy, s.X - x))
        s.put(m, c, alpha)

    def poly(s, pts, c, alpha=255):
        im = Image.new("1", (s.w, s.h))
        ImageDraw.Draw(im).polygon([(math.floor(x + s.cx), math.floor(y + s.cy)) for x, y in pts], fill=1)
        s.put(np.array(im), c, alpha)

    def px(s, x, y, c, alpha=255, size=1):
        i, j = math.floor(x + s.cx), math.floor(y + s.cy)
        for b in range(size):
            for a in range(size):
                if 0 <= i + a < s.w and 0 <= j + b < s.h:
                    s.a[j + b, i + a] = (*c, alpha)

    def line(s, x0, y0, x1, y1, c, w=1, alpha=255):
        n = max(int(max(abs(x1 - x0), abs(y1 - y0))), 1)
        for i in range(n + 1):
            s.px(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, c, alpha, w)

    def ribbon(s, path, thick, a, b, layers, taper=0.9, keep=1.0, steps=160):
        """곡선 path(0~1)의 a~b 구간을 끝이 가는 띠로. layers = [(두께 비율, 색)] 바깥부터"""
        if b - a <= 0.001:
            return
        pts = []
        for i in range(steps + 1):
            u = i / steps
            x, y = path(a + (b - a) * u)
            pts.append((x, y, thick * max(math.sin(math.pi * u), 0.0) ** taper))
        for k, c in layers:
            m = np.zeros((s.h, s.w), bool)
            for x, y, t in pts:
                r = t * k
                if r < 0.35:
                    if k < 0.6: continue
                    r = 0.5
                x0, x1 = int(max(x + s.cx - r - 1, 0)), int(min(x + s.cx + r + 2, s.w))
                y0, y1 = int(max(y + s.cy - r - 1, 0)), int(min(y + s.cy + r + 2, s.h))
                if x1 > x0 and y1 > y0:
                    m[y0:y1, x0:x1] |= (s.X[y0:y1, x0:x1] - x) ** 2 + (s.Y[y0:y1, x0:x1] - y) ** 2 <= max(r * r, 0.5)
            s.put(m & (s.N < keep), c)

    def stamp(s, rows, x, y, cols, flip=False):
        """글자 그림: 가운데가 (x, y)"""
        h, w = len(rows), len(rows[0])
        for j, row in enumerate(rows):
            for i, ch in enumerate(row[::-1] if flip else row):
                if ch in cols:
                    s.px(math.floor(x) - w // 2 + i, math.floor(y) - h // 2 + j, cols[ch])

    def outline(s, c=INK, alpha=255):
        on = s.a[..., 3] > 200
        n = np.zeros_like(on)
        n[1:] |= on[:-1]; n[:-1] |= on[1:]; n[:, 1:] |= on[:, :-1]; n[:, :-1] |= on[:, 1:]
        s.a[n & (s.a[..., 3] == 0)] = (*c, alpha)

    def fade(s, keep):
        """조각조각 부서져 사라짐 (투명도 대신)"""
        s.a[s.N >= keep] = 0

    def over(s, o):
        m = o.a[..., 3] > 0
        s.a[m] = o.a[m]


# ── 자주 쓰는 모양 ─────────────────────────────
BAT = [["x.............x", "xx...........xx", "xxx..x...x..xxx", "xxxx.xxxxx.xxxx", ".xxxxxrxrxxxxx.", "..x.xxxxxxx.x..", ".....xxxxx.....", "......x.x......"],
       [".....x...x.....", ".xxx.xxxxx.xxx.", "xxxxxxrxrxxxxxx", "xx.xxxxxxxxx.xx", "x...xxxxxxx...x", ".....xxxxx.....", "......x.x......"],
       [".....x...x.....", "....xxxxxxx....", "..xxxxrxrxxxx..", ".xxxxxxxxxxxxx.", "xxxx.xxxxx.xxxx", "xxx...xxx...xxx", "x......x......x"]]
BAT_S = [["x.......x", "xx.x.x.xx", ".xxxxxxx.", "..xxxxx..", "....x...."],
         [".xx.x.xx.", "xxxxxxxxx", "x..xxx..x", "....x...."],
         ["...x.x...", "..xxxxx..", ".xxxxxxx.", "xx..x..xx", "x.......x"]]


def bat(f, x, y, pose, big=True, pal=VEIL, lit=True):
    rows = (BAT if big else BAT_S)[[0, 1, 2, 1][pose % 4]]
    out = []
    for j, row in enumerate(rows):  # 위가 뚫린 칸 = 달빛 받는 테두리
        line = ""
        for i, ch in enumerate(row):
            line += "h" if ch == "x" and lit and (j == 0 or rows[j - 1][i] == ".") else ch
        out.append(line)
    f.stamp(out, x, y, {"x": pal[2], "h": pal[4], "r": rgb("ff3b52")})


def drop(f, x, y, big=False, pal=BLOOD):
    rows = ["..x..", "..x..", ".xhx.", "xhxxx", "xxxxd", ".xdd."] if big else [".x.", "xhx", "xxd"]
    f.stamp(rows, x, y, {"x": pal[3], "h": pal[5], "d": pal[2]})


def star(f, x, y, r, c, core):
    for i in range(1, r + 1):
        for dx, dy in ((i, 0), (-i, 0), (0, i), (0, -i)):
            f.px(x + dx, y + dy, c)
    f.px(x, y, core)
    if r > 2:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)): f.px(x + dx, y + dy, core)


def smoke(f, x, y, t, cols, seed=0, n=7, rise=52):
    """꺼진 불의 연기 (t = 0 ~ 1): 작은 뭉치가 흔들리며 올라가 커지고 점점이 사라짐"""
    g = Frame(f.w, f.h, f.cx, f.cy)
    for k in range(n):
        u = t * 1.35 - k * .09
        if 0 < u < 1:
            q = (2.2 + 4.2 * u) * (.75 + .5 * ((k * 3 + seed) % 4) / 3); a = x + math.sin(u * 5 + seed) * 5 * u + math.sin(k * 2.4 + seed) * (1.5 + 8 * u); b = y - rise * u * (.8 + .4 * ((k * 5) % 7) / 6)
            g.disc(a, b, q + 1, cols[1]); g.disc(a - .6, b - .8, q - .6, cols[2])
            if q > 3.4: g.disc(a - 1.2, b - 1.8, q - 2.8, cols[3])
    g.fade(clamp(1.25 - t * 1.1)); f.over(g)


def burst(f, rnd, n, r, cols, size=2, sy=1.0, fall=0.0):
    for i in range(n):
        a, k = rnd.random() * math.tau, 0.55 + rnd.random() * 0.6
        x, y = pol(a, r * k, sy)
        f.px(x, y + fall * k, cols[i % len(cols)], size=1 + (rnd.random() < 0.4) * (size - 1))


def scatter(f, g, t, r, bats, pal=BLOOD, fall=60, top=True):
    """그림 g가 t (0 ~ 1) 동안 박쥐와 핏방울로 흩어짐: 위쪽부터 큰 조각이 떨어져 나감"""
    on = g.a[..., 3] > 200
    if not on.any(): return
    ys, xs = np.nonzero(on); y0, y1 = ys.min(), ys.max() + 1
    order = noise(g.w, g.h) * .55 + ((np.mgrid[0:g.h, 0:g.w][0] - y0) / (y1 - y0) if top else 0) * .45
    gone = order < t * 1.12
    edge = ~gone & (order < t * 1.12 + .05)
    g.a[gone] = 0; g.a[edge & on] = (*pal[4], 255)   # 떨어져 나가는 자리는 달아오름
    f.over(g)
    pick = [(xs[k], ys[k]) for k in (r.randrange(len(xs)) for _ in range(bats * 5))]
    for k, (x, y) in enumerate(pick):
        u = t * 1.12 - order[y, x]
        if not 0 < u < .7: continue
        x, y = x + .5 - g.cx, y + .5 - g.cy
        if k < bats:
            a = math.atan2(y - (y1 + y0) / 2 + g.cy, x) if abs(x) > 3 else -1.5
            bat(f, x + math.cos(a) * 95 * u + math.sin(u * 9 + k) * 5, y - 85 * u + math.sin(a) * 30 * u, int(u * 16) + k, k % 3 != 0, pal)
        else:
            s = r.uniform(-14, 14); drop(f, x + s * u, y - 12 * u + fall * u * u * 2, k % 3 == 0, pal)


def export(FX, out, only=()):
    """그림마다 가로 한 줄 PNG + frames.txt (이름 너비 높이 장수 기준x 기준y 장마다 ms)"""
    import os
    os.makedirs(out, exist_ok=True); lines = []
    for name, (fn, w, h, n, ms, cx, cy) in FX.items():
        lines.append(f"{name} {w} {h} {n} {w // 2 if cx is None else cx} {h // 2 if cy is None else cy} {' '.join(map(str, ms))}")
        if only and name not in only: continue
        sheet = Image.new("RGBA", (w * n, h))
        for i in range(n): f = Frame(w, h, cx, cy); fn(f, i, n); sheet.paste(Image.fromarray(f.a), (i * w, 0))
        sheet.save(os.path.join(out, name + ".png"))
    open(os.path.join(out, "frames.txt"), "w", newline="\n").write("\n".join(lines) + "\n"); print(len(lines), "ok")

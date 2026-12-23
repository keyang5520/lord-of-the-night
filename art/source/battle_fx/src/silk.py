"""곡선 붓 (C-227): 6배 크기에서 부드러운 곡선으로 칠하고, 둥근 면의 빛을 계산한 뒤, 도트 크기로 줄이며 색 몇 개로 끊음 + 빛무리 · 파편.
좌표는 kit.Frame과 같음 (가운데 (0, 0))."""
from PIL import ImageFilter
from kit import *

SS, LIGHT = 6, (-.55, -.83)


def key(t, *ks):
    """시간표: (시각, 값) 사이를 이음"""
    if t <= ks[0][0]: return ks[0][1]
    for (a, p), (b, q) in zip(ks, ks[1:]):
        if t <= b: return p + (q - p) * (t - a) / (b - a)
    return ks[-1][1]


def curve(pts, closed=True, n=10):
    """점들을 지나는 곡선. (x, y, 1)이면 그 점은 뾰족하게"""
    m = len(pts); out = []; get = lambda i: pts[i % m] if closed else pts[min(max(i, 0), m - 1)]
    def tan(i):
        if len(get(i)) > 2: return (0, 0)
        a, b = get(i - 1), get(i + 1); return ((b[0] - a[0]) / 2, (b[1] - a[1]) / 2)
    for i in range(m if closed else m - 1):
        p, q, s, e = get(i), get(i + 1), tan(i), tan(i + 1)
        for j in range(n):
            t = j / n; a, b, c, d = 2 * t ** 3 - 3 * t * t + 1, t ** 3 - 2 * t * t + t, -2 * t ** 3 + 3 * t * t, t ** 3 - t * t
            out.append((a * p[0] + b * s[0] + c * q[0] + d * e[0], a * p[1] + b * s[1] + c * q[1] + d * e[1]))
    if not closed: out.append(tuple(pts[-1][:2]))
    return out


def lock(pts, w, n=12):
    """가운데 선 + 굵기 w(0 ~ 1) → 갈래 모양"""
    c = curve(pts, False, n); left, right = [], []
    for i, (x, y) in enumerate(c):
        a, b = c[max(i - 1, 0)], c[min(i + 1, len(c) - 1)]; dx, dy = b[0] - a[0], b[1] - a[1]; d = math.hypot(dx, dy) or 1; r = w(i / (len(c) - 1))
        left.append((x - dy / d * r, y + dx / d * r)); right.append((x + dy / d * r, y - dx / d * r))
    return left + right[::-1]


def paint(f, shape, cols, soft=3.0, power=1.0, base=.5, folds=(), line=INK, alpha=255):
    """shape 점 목록 (또는 목록의 목록), soft 둥근 정도, folds [(점들, 굵기, 세기)] (+ 밝게 − 어둡게)"""
    many = shape if isinstance(shape[0], list) else [shape]; xs = [q[0] for s in many for q in s]; ys = [q[1] for s in many for q in s]; pad = int(soft * 3) + 3
    x0, x1 = max(int(min(xs) + f.cx) - pad, 0), min(int(max(xs) + f.cx) + pad, f.w); y0, y1 = max(int(min(ys) + f.cy) - pad, 0), min(int(max(ys) + f.cy) + pad, f.h)
    if x1 <= x0 or y1 <= y0: return
    w, h = x1 - x0, y1 - y0; at = lambda s: [((q[0] + f.cx - x0) * SS, (q[1] + f.cy - y0) * SS) for q in s]
    im = Image.new("L", (w * SS, h * SS)); d = ImageDraw.Draw(im)
    for s in many: d.polygon(at(s), fill=255)
    down = lambda a: a.reshape(h, SS, w, SS).mean((1, 3)); cover = down(np.asarray(im, float) / 255) >= .5
    b = np.asarray(im.filter(ImageFilter.GaussianBlur(soft * SS / 2)), float) / 255; gy, gx = np.gradient(b); s = base - (gx * LIGHT[0] + gy * LIGHT[1]) * soft * SS * .85 * power
    for pts, width, amount in folds:
        g = Image.new("L", im.size); ImageDraw.Draw(g).line(at(curve(pts, False) if len(pts) > 2 else pts), fill=255, width=max(int(width * SS), 1), joint="curve"); s = s + np.asarray(g.filter(ImageFilter.GaussianBlur(width * SS * .35)), float) / 255 * amount
    k = np.clip((down(s) * len(cols)).astype(int), 0, len(cols) - 1); rgbs = np.array(cols, np.uint8)[k]; full = np.zeros((f.h, f.w), bool); full[y0:y1, x0:x1] = cover
    if line is not None:
        n = np.zeros_like(full); n[1:] |= full[:-1]; n[:-1] |= full[1:]; n[:, 1:] |= full[:, :-1]; n[:, :-1] |= full[:, 1:]; f.a[n & ~full] = (*line, alpha)
    a = f.a[y0:y1, x0:x1]; a[cover] = np.concatenate([rgbs[cover], np.full((cover.sum(), 1), alpha, np.uint8)], 1)


def glow(f, color, r=6, strength=1.0, floor=150, only=None):
    """밝은 칸 둘레의 빛무리: 세 단으로 끊긴 반투명 (빈 칸에만)"""
    lum = f.a[..., :3] @ np.array([.3, .59, .11]); m = (f.a[..., 3] > 200) & (lum > floor)
    if only is not None: m &= only
    b = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r)), float) / 255 * 2.6 * strength + (f.B - .5) * .05
    for lo, al in ((.10, 34), (.26, 64), (.5, 104)):
        q = (b > lo) & (f.a[..., 3] < al); f.a[q] = (*color, al)


def shards(f, x, y, t, n, reach, cols, seed, a0=0, a1=math.tau, size=4.5, fall=60, spin=7, sy=1.0):
    """명암 있는 파편: 밝은 면 · 어두운 면 둘로 나뉜 조각이 돌며 날아감"""
    r = random.Random(seed)
    for k in range(n):
        a, sp, z, w, lag = r.uniform(a0, a1), r.uniform(.35, 1) * reach, r.uniform(.4, 1) * size, r.uniform(-spin, spin), r.random() * .12; u = (t - lag) / (1 - lag)
        if not 0 < u < .98: continue
        d = sp * ease(u * 1.35); X, Y = x + math.cos(a) * d, y + math.sin(a) * d * sy + fall * u * u; z *= 1 - u * .65; b = a + w * u
        if z < 1: f.px(X, Y, cols[3]); continue
        p = [(X + math.cos(b + q) * z * l, Y + math.sin(b + q) * z * l) for q, l in ((0, 1.5), (1.5, .8), (3.0, 1.1), (4.4, .75))]
        f.poly(p, cols[1]); f.poly([p[0], p[1], (X, Y)], cols[4]); f.poly([p[0], p[3], (X, Y)], cols[2])


def streaks(f, x, y, t, n, r0, r1, w, cols, seed, a0=0, a1=math.tau, sy=1.0):
    """터지는 빛줄기: 길이 · 굵기 · 때가 제각각이고 뿌리부터 떨어져 나감"""
    r = random.Random(seed)
    for k in range(n):
        a = a0 + (a1 - a0) * (k + r.uniform(-.35, .35)) / n; l, z, lag = r.uniform(.45, 1), r.uniform(.5, 1) * w, r.random() * .18; u = clamp((t - lag) / (1 - lag))
        if not 0 < u < 1: continue
        p0, p1 = r0 + (r1 * l - r0) * ease(u * 1.6 - .5), r0 + (r1 * l - r0) * ease(u * 2.4); path = lambda v: (x + math.cos(a) * (p0 + (p1 - p0) * v), y + math.sin(a) * (p0 + (p1 - p0) * v) * sy)
        if p1 - p0 > 2: f.ribbon(path, z * (1 - u * .6), 0, 1, [(1.4, cols[2]), (1, cols[4]), (.5, cols[5])], taper=.7, steps=40)


def plume(f, x, y, t, n, spread, rise, cols, seed, size=9, flat=.7):
    """덩어리진 연기 · 먼지: 위 왼쪽이 밝고 아래가 어두움, 커지며 부서져 사라짐"""
    if not 0 < t < 1: return
    r = random.Random(seed); g = Frame(f.w, f.h, f.cx, f.cy); balls = []
    for k in range(n):
        a = r.uniform(-1, 1); u = ease(t * r.uniform(.8, 1.3)); balls.append((x + a * spread * u, y - rise * u * r.uniform(.2, 1) + abs(a) * 4, size * r.uniform(.5, 1) * (.5 + .7 * u)))
    for lay, (dx, dy, k) in enumerate(((0, 0, 1), (-.9, -1.3, .8), (-1.9, -2.8, .52), (-2.6, -4, .26))):
        for X, Y, q in balls: g.disc(X + dx, Y + dy, q * k, cols[1 + lay], sy=flat)
    g.fade(clamp(1.25 - t * 1.25)); f.over(g)

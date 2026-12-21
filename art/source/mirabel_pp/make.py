# 일러스트 → perfectPixel(격자 표본) → 색 줄이기 + 외곽선 → 키 48 · 64 · 96px 도트
# 실행: <sprite-gen venv python> make.py [원본 그림] [이름]  (기본: 미라벨)   (perfectPixel: C:\tools\perfectPixel, MIT)
import sys, os
sys.path.insert(0, r"C:\tools\perfectPixel\src")
import numpy as np
from PIL import Image
from perfect_pixel.perfect_pixel_noCV2 import get_perfect_pixel

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "..", "mirabel_reference.jpg")
NAME = sys.argv[2] if len(sys.argv) > 2 else "mirabel"
im = np.array(Image.open(SRC).convert("RGB")).astype(np.int16)
# 흰 바탕 → 투명 (바탕은 가장자리에서 이어진 흰색만)
white = (im.min(axis=2) > 232)
from collections import deque
H, W = white.shape; bg = np.zeros_like(white); q = deque()
for x in range(W):
    for y in (0, H - 1):
        if white[y, x]: bg[y, x] = True; q.append((y, x))
for y in range(H):
    for x in (0, W - 1):
        if white[y, x] and not bg[y, x]: bg[y, x] = True; q.append((y, x))
while q:
    y, x = q.popleft()
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ny, nx = y + dy, x + dx
        if 0 <= ny < H and 0 <= nx < W and white[ny, nx] and not bg[ny, nx]:
            bg[ny, nx] = True; q.append((ny, nx))
ys, xs = np.where(~bg); y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
rgb = im[y0:y1, x0:x1].astype(np.uint8); mask = (~bg[y0:y1, x0:x1]).astype(np.uint8) * 255
# 바탕 자리를 표시색(마젠타)으로 → 표본 뒤 그 색이면 투명
key = np.array([255, 0, 255], np.uint8)
rgb[mask == 0] = key

def palette(px, n, seed=1):
    rng = np.random.default_rng(seed); c = px[rng.choice(len(px), min(n, len(px)), replace=False)].astype(np.float32)
    for _ in range(16):
        lab = ((px[:, None, :] - c[None]) ** 2).sum(2).argmin(1)
        for k in range(len(c)):
            s = px[lab == k]
            if len(s): c[k] = s.mean(0)
    return c, lab

sheets = []
for target_h, colors in ((48, 16), (64, 20), (96, 28)):
    cell = rgb.shape[0] / target_h
    w, h, out = get_perfect_pixel(rgb, sample_method="majority", grid_size=(round(rgb.shape[1] / cell), target_h), refine_intensity=0.0, fix_square=False)
    out = np.asarray(out, np.uint8)
    oi = out.astype(int)
    alpha = ~(((oi[..., 0] - oi[..., 1] > 35) & (oi[..., 2] - oi[..., 1] > 35)))
    px = out[alpha].astype(np.float32)
    c, lab = palette(px, colors)
    res = np.zeros((h, w, 4), np.uint8); q = out.astype(np.float32).copy()
    q[alpha] = c[lab]; res[..., :3] = np.clip(q, 0, 255); res[..., 3] = alpha * 255
    # 바깥 외곽선 1px (짙은 자주)
    a = alpha; edge = np.zeros_like(a)
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        r_ = np.roll(a, (dy, dx), (0, 1))
        if dy == 1: r_[0, :] = False
        if dy == -1: r_[-1, :] = False
        if dx == 1: r_[:, 0] = False
        if dx == -1: r_[:, -1] = False
        edge |= r_
    edge &= ~a
    res[edge] = (26, 14, 30, 255)
    Image.fromarray(res, "RGBA").save(os.path.join(HERE, f"{NAME}_h{target_h}.png"))
    up = max(1, round(288 / h))
    sheets.append(Image.fromarray(res, "RGBA").resize((w * up, h * up), Image.NEAREST))
    print(target_h, "->", w, "x", h, "colors", colors)
# 비교 그림: 원본 축소 + 세 크기 (어두운 바탕)
orig = Image.open(SRC).convert("RGB").crop((x0, y0, x1, y1)); orig = orig.resize((int(orig.width * 288 / orig.height), 288))
parts = [orig] + sheets
Wt = sum(p.width for p in parts) + 20 * len(parts); sheet = Image.new("RGBA", (Wt, 318), (40, 34, 46, 255)); x = 10
for p in parts:
    sheet.alpha_composite(p.convert("RGBA"), (x, 10)); x += p.width + 20
sheet.convert("RGB").save(os.path.join(HERE, f"compare_{NAME}.png"))

#!/usr/bin/env python3
"""밤 지도 마감: art/source/night_map/bg_base.png (3D로 구운 원본 2560×2560) → art/source/night_map/bg_2560.png

게임이 쓰는 assets/pixel/night_map/bg.png (3840×3840)는 이 그림을 도트 경계를 살려 1.5배로 키우고 성 둘레만 원래 크기로 다시 얹은 임시 그림.
여기서 다시 뽑은 뒤에는 그 작업을 새로 해야 함 (그냥 덮어쓰면 성 자리가 안 맞음)

실행: 저장소 맨 위에서 python tools/finish_night_map.py   (Pillow · numpy, 씨앗 고정)
- 네 땅의 빛깔을 가름: 서 = 짙푸른 숲 · 북 = 눈밭 · 동 = 마른 금빛 들 · 남 = 보랏빛 안개 묘지
- 강: 단색 띠 → 강가 흙 · 얕은 물 · 깊은 물 · 물결. 네모로 잘린 끝은 샘 (못)과 바다로
- 남쪽의 파란 네모 묶음 → 작은 묘지 (비석 · 울타리 · 마른 나무). 소품은 map_props.aseprite
- 섬 둘레: 물거품 띠와 잔물결. 갈림길의 까만 얼룩을 길 색으로
"""
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
BASE = ROOT / "art/source/night_map/bg_base.png"
PROPS = ROOT / "art/source/night_map/map_props.png"
OUT = ROOT / "art/source/night_map/bg_2560.png"
RIVER = (22, 91, 168)
SEA = np.array([10, 18, 38])
N = 2560
rng = np.random.default_rng(7)


def grow(m: np.ndarray, n: int) -> np.ndarray:
    for _ in range(n):
        o = m.copy()
        o[1:] |= m[:-1]
        o[:-1] |= m[1:]
        o[:, 1:] |= m[:, :-1]
        o[:, :-1] |= m[:, 1:]
        m = o
    return m


def blur(a: np.ndarray, r: int) -> np.ndarray:
    for axis in (0, 1):
        pad = [(r + 1, r) if k == axis else (0, 0) for k in range(a.ndim)]
        c = np.cumsum(np.pad(a, pad, mode="edge"), axis=axis)
        take = lambda s: c[s] if axis == 0 else c[:, s]
        a = (take(slice(2 * r + 1, None)) - take(slice(0, -2 * r - 1))) / (2 * r + 1)
    return a


def noise(cell: int, seed: int) -> np.ndarray:
    g = np.random.default_rng(seed).random((N // cell + 3, N // cell + 3))
    im = Image.fromarray((g * 255).astype(np.uint8)).resize(((N // cell + 3) * cell,) * 2, Image.Resampling.BICUBIC)
    return np.asarray(im)[:N, :N] / 255.0


def depth(m: np.ndarray, most: int) -> np.ndarray:
    """안쪽으로 몇 칸인가 (가장자리 1)"""
    d = np.zeros(m.shape, int)
    k = m
    for i in range(1, most + 1):
        d[k] = i
        k = ~grow(~k, 1)
    return d


def main() -> None:
    src = np.asarray(Image.open(BASE).convert("RGB")).astype(float)
    river = (src == RIVER).all(-1)
    flat = Image.fromarray(((np.abs(src - src[4, 4]).sum(-1) < 26) * 128).astype(np.uint8)).copy()
    for corner in ((2, 2), (N - 3, 2), (2, N - 3), (N - 3, N - 3)):  # 바깥에서 이어진 것만 바다 (숲 그늘은 땅)
        ImageDraw.floodfill(flat, corner, 255)
    land = blur((np.asarray(flat) != 255).astype(float), 5) > 0.5
    a = src.copy()

    # ── 네 땅 가르기: 넓게 흐린 색이 어느 땅에 가까운가 → 부드러운 섞임
    refs = {"west": (11, 34, 40), "north": (38, 63, 110), "east": (62, 53, 53), "south": (31, 42, 87)}
    wide = np.where((river | ~land)[..., None], np.nan, src)
    small = np.nanmean(wide.reshape(N // 20, 20, N // 20, 20, 3), axis=(1, 3))
    yy, xx = np.mgrid[0:N // 20, 0:N // 20]
    ang = np.degrees(np.arctan2(yy - 62, xx - 64))
    pick = np.zeros((N // 20, N // 20), int)
    names = list(refs)
    best = np.full(pick.shape, 1e9)
    for i, n in enumerate(names):
        d = np.abs(small - np.array(refs[n])).sum(-1)
        d = np.where(np.isnan(d), 400, d)
        mid = {"west": 175, "north": -95, "east": 0, "south": 90}[n]  # 색이 헷갈리면 방향으로
        d = d + np.abs((ang - mid + 180) % 360 - 180) * 0.9
        pick = np.where(d < best, i, pick)
        best = np.minimum(best, d)
    weight = {}
    for i, n in enumerate(names):
        w = Image.fromarray(((pick == i) * 255).astype(np.uint8)).resize((N, N), Image.Resampling.BICUBIC)
        weight[n] = blur(np.asarray(w) / 255.0, 14)
    total = sum(weight.values())
    # ── 남쪽의 파란 네모 → 묘지
    blocks = (src[..., 2] > 120) & (src[..., 2] - src[..., 0] > 40) & (weight["south"] / total > 0.6) & land & ~river
    near = Image.fromarray(grow(blocks, 1)).resize((N // 8, N // 8), Image.Resampling.BOX)
    grid = grow(np.asarray(near) > 0, 2)
    spots = []
    seen = np.zeros_like(grid)
    for sy, sx in zip(*np.nonzero(grid)):
        if seen[sy, sx]:
            continue
        stack, cells = [(sy, sx)], []
        seen[sy, sx] = True
        while stack:
            y, x = stack.pop()
            cells.append((y, x))
            for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                p, q = y + dy, x + dx
                if 0 <= p < grid.shape[0] and 0 <= q < grid.shape[1] and grid[p, q] and not seen[p, q]:
                    seen[p, q] = True
                    stack.append((p, q))
        ys, xs = [c[0] for c in cells], [c[1] for c in cells]
        box = (min(xs) * 8, min(ys) * 8, max(xs) * 8 + 8, max(ys) * 8 + 8)
        part = src[box[1]:box[3], box[0]:box[2]]
        lit = (part[..., 0] > 150).sum()  # 창에 불이 켜진 집 · 성은 그대로
        if 20 < box[2] - box[0] < 100 and 18 < box[3] - box[1] < 100 and lit < 12:
            spots.append(box)
    wipe = grow(blocks | ((src[..., 2] > 96) & (src[..., 2] - src[..., 0] > 30) & grow(blocks, 5)), 4)
    for x0, y0, x1, y1 in spots:  # 옆 땅을 옮겨 덮음
        w, h = x1 - x0, y1 - y0
        for k in range(40):  # 길 · 나무가 없는 빈 땅을 둘레에서 찾음
            dx, dy = int(math.cos(k * 2.4) * (w + 8 + k * 6)), int(math.sin(k * 2.4) * (h + 8 + k * 6))
            p, q = y0 + dy, x0 + dx
            if p < 0 or q < 0 or p + h > N or q + w > N:
                continue
            if not blocks[p:p + h, q:q + w].any() and np.abs(src[p:p + h, q:q + w] - [31, 42, 87]).sum(-1).max() < 70 and land[p:p + h, q:q + w].all() and not river[p:p + h, q:q + w].any():
                hide = wipe[y0:y1, x0:x1]
                src[y0:y1, x0:x1][hide] = src[p:p + h, q:q + w][hide]
                break

    lum = (src @ np.array([0.3, 0.5, 0.2]))[..., None]
    n1, n2 = noise(90, 1)[..., None], noise(26, 2)[..., None]
    hot = np.clip((src[..., 0] - src[..., 2] - 14) / 40, 0, 1)[..., None]  # 불빛 · 길은 덜 건드림
    snow = np.clip((lum - 22) / 88, 0, 1)
    look = {
        "west": src * [0.86, 1.16, 0.98] + [0, 3, 1],
        "north": np.array([34, 50, 86]) + snow ** 0.9 * np.array([128, 126, 108]) + (n1 - 0.5) * 20,
        "east": src * [1.2, 1.04, 0.66] + [4, 1, -2] + (n1 - 0.45) * np.array([34, 24, 6]),
        "south": src * [1.12, 0.76, 0.74] + [6, 3, 3] + np.clip(n1 - 0.52, 0, 1) * np.array([56, 50, 70]),
    }
    mixed = sum(look[n] * (weight[n] / total)[..., None] for n in names)
    keep = hot * np.where(((weight["north"] / total) > 0.5)[..., None], 0.75, 0.55)
    a = mixed * (1 - keep) + src * 1.06 * keep
    cy, cx = np.mgrid[0:N, 0:N]
    castle = (cx > 1200) & (cx < 1362) & (cy > 1238) & (cy < 1348) | (cx > 1225) & (cx < 1338) & (cy > 1130) & (cy < 1239)
    build = castle & ~((src[..., 2] - src[..., 0] > 26) & (src[..., 2] < 150) & (src[..., 0] < 70))  # 성 · 집만 원래 색 (둘레 땅은 그 땅의 빛깔)
    a[build] = src[build]

    # ── 갈림길의 까만 얼룩
    road = (np.abs(src - [97, 84, 88]).sum(-1) < 40) | (np.abs(src - [66, 60, 70]).sum(-1) < 22)
    black = (src.sum(-1) < 62) & grow(road, 5) & ~castle & ~(weight["west"] / total > 0.75) | (src.sum(-1) < 40) & grow(road, 5) & ~castle
    a[black] = np.array([84, 72, 78])

    # ── 강: 끝을 샘 · 바다로 잇고 층을 나눔
    pen = Image.fromarray((river * 255).astype(np.uint8))
    d = ImageDraw.Draw(pen)
    ponds = [((1130, 1328), 52, 28), ((2446, 902), 34, 24)]
    for (x, y), rx, ry in ponds:
        for k in range(60):
            t = k / 60 * math.tau
            r = 0.78 + 0.22 * math.sin(t * 3 + x) + 0.08 * math.sin(t * 7)
            d.ellipse((x + math.cos(t) * rx * r - 13, y + math.sin(t) * ry * r - 9, x + math.cos(t) * rx * r + 13, y + math.sin(t) * ry * r + 9), fill=255)
        d.ellipse((x - rx * .8, y - ry * .8, x + rx * .8, y + ry * .8), fill=255)
    d.line((132, 1770, 92, 1794, 40, 1806), fill=255, width=26)
    d.line((1872, 2356, 1884, 2392, 1890, 2470), fill=255, width=26)
    d.line((2446, 900, 2500, 884), fill=255, width=18)
    wet = np.asarray(pen) > 127
    wob = noise(9, 5) - 0.5
    soft = blur(wet.astype(float), 3) + wob * 0.42
    wet = soft > 0.47  # 강가가 구불구불
    bank = grow(wet, 6) & ~wet & land
    ragged = bank & (noise(5, 6) > 0.28)
    tint = {"west": (58, 52, 44), "north": (170, 186, 214), "east": (92, 74, 48), "south": (62, 46, 76)}
    earth = sum(np.array(tint[n]) * (weight[n] / total)[..., None] for n in names)
    a[ragged] = (earth * (0.82 + n2 * 0.4))[ragged]
    dark_edge = grow(wet, 1) & ~wet
    a[dark_edge & land] *= 0.5
    dep = depth(wet, 9)
    steps = [(1, (70, 118, 138)), (2, (52, 96, 126)), (4, (36, 74, 112)), (7, (26, 56, 96))]
    water = np.zeros_like(a)
    for lim, col in steps:
        water[dep >= lim] = col
    water *= (0.92 + n2 * 0.18)
    a[wet] = water[wet]
    # 물결: 물길을 따라 짧은 밝은 줄 + 달빛 반짝임
    r2 = random.Random(3)
    ys, xs = np.nonzero(dep >= 4)
    img = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(img)
    pts = np.stack([xs, ys], 1)
    for _ in range(620):
        x, y = pts[r2.randrange(len(pts))]
        win = wet[max(0, y - 16):y + 17, max(0, x - 16):x + 17]
        wy, wx = np.nonzero(win)
        c = np.cov(np.stack([wx, wy]))
        t = 0.5 * math.atan2(2 * c[0, 1], c[0, 0] - c[1, 1])
        n = r2.randint(2, 6)
        col = r2.choice(((86, 140, 164), (60, 106, 142), (60, 106, 142), (118, 168, 186)))
        d.line((x - math.cos(t) * n, y - math.sin(t) * n, x + math.cos(t) * n, y + math.sin(t) * n), fill=col)

    # ── 소품
    props = Image.open(PROPS).convert("RGBA")
    cut = {"cross": (0, 0, 9, 12), "slab": (12, 1, 21, 11), "tree": (24, 0, 38, 15), "fence": (42, 0, 58, 9), "reed": (62, 0, 73, 6), "stone": (76, 0, 86, 6)}
    art = {k: props.crop(v) for k, v in cut.items()}

    def put(name: str, x: float, y: float) -> None:
        img.paste(art[name], (int(x - art[name].width / 2), int(y - art[name].height)), art[name])

    for x0, y0, x1, y1 in spots:
        mx, my = (x0 + x1) / 2, (y0 + y1) / 2
        put("fence", mx - 14, my - 10)
        put("fence", mx + 4, my - 10)
        kinds = ["cross", "slab", "slab", "cross", "slab"]
        r2.shuffle(kinds)
        put("tree", mx + 24, my + 2)
        for i, k in enumerate(kinds):
            put(k, mx - 20 + (i % 3) * 14 + r2.randint(-2, 2), my + 6 + (i // 3) * 15 + r2.randint(-2, 2))
        put("fence", mx - 14, my + 34)
    edge = np.nonzero(grow(wet, 5) & ~grow(wet, 3) & land & ~castle & ~road)
    order = list(range(len(edge[0])))
    r2.shuffle(order)
    for i in sorted(order[:230], key=lambda k: edge[0][k]):
        put("reed" if r2.random() < 0.7 else "stone", edge[1][i], edge[0][i] + 3)

    # ── 바다: 물거품 두 겹 · 잔물결, 섬 가장자리는 어둡게
    a = np.asarray(img).astype(float)
    sea = ~land & ~wet
    a[sea] = SEA
    rim = blur(land.astype(float), 14)
    ripple = noise(12, 9)
    a[sea & (rim > 0.33)] = (22, 44, 72)
    a[sea & (rim > 0.42) & (ripple > 0.35)] = (58, 96, 124)
    a[sea & (np.abs(rim - 0.2) < 0.018) & (ripple > 0.5)] = (30, 56, 86)
    a[sea & (np.abs(rim - 0.08) < 0.012) & (ripple > 0.62)] = (22, 42, 70)
    shore = land & (rim < 0.62) & ~wet
    a[shore] *= 0.72
    img = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(img)
    for _ in range(420):
        x, y = r2.randrange(N), r2.randrange(N)
        if sea[y, x] and rim[y, x] < 0.05:
            n = r2.randint(4, 12)
            d.line((x, y, x + n, y), fill=(18, 32, 58))
            d.line((x + 3, y + 2, x + n - 2, y + 2), fill=(14, 25, 48))
    img.save(OUT, optimize=True)
    print("graves", len(spots))


if __name__ == "__main__":
    main()

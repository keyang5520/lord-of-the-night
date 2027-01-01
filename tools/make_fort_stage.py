#!/usr/bin/env python3
"""백야 요새 (2막)의 전투 배경 셋 × 불빛 · 밤: assets/pixel/battle/bg/fort_{gate,mirror,lamp}_{lit,night}.png
1막의 뜰 (keep)과 방 (hall) 그림은 읽기만 하고 그대로 둠. 여기에 은빛을 입히고 빈 등틀 · 흰 깃발 · 대리석 바닥을 얹음.
실행: 저장소 맨 위에서 python tools/make_fort_stage.py   (Pillow · numpy 필요, 씨앗 고정)"""
from pathlib import Path
import colorsys
import math
import random
import numpy as np
from PIL import Image, ImageDraw

BG = Path(__file__).resolve().parent.parent / "assets/pixel/battle/bg"
INK = (14, 10, 20, 255)
TORCHES = ((140, 44), (270, 44))


def hexa(h: str) -> tuple:
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


def read(name: str) -> np.ndarray:
    return np.array(Image.open(BG / f"{name}.png").convert("RGBA")).astype(float)


def silver(lit: np.ndarray, fires: tuple) -> np.ndarray:
    """붉은 천 · 금빛 → 은빛, 나무 · 돌 → 차가운 은회색. fires = 불꽃이 있는 자리 (원래 색 그대로)"""
    out = lit.copy()
    for y in range(lit.shape[0]):
        for x in range(lit.shape[1]):
            r, g, b = lit[y, x, :3] / 255
            h, s, v = colorsys.rgb_to_hsv(r, g, b)
            red = (h > 0.9 or h < 0.035) and s > 0.5
            gold = 0.06 < h < 0.17 and s > 0.5 and v > 0.45
            if v > 0.72 and s > 0.35 and any(abs(x - fx) <= 8 and abs(y - fy) <= 14 for fx, fy in fires):
                continue
            if red:
                v = min(1.0, 0.34 + v * 0.95); h, s = 0.61, 0.13
            elif gold:
                h, s, v = 0.6, 0.14, min(1.0, v * 1.08) if (v > 0.6 and b < 0.45) else v * 0.9
            else:
                h, s, v = (0.62, 0.10 + s * 0.12, min(1.0, v * 1.06))
            out[y, x, :3] = np.array(colorsys.hsv_to_rgb(h, s, v)) * 255
    return out


def night_of(new_lit: np.ndarray, old_lit: np.ndarray, old_night: np.ndarray) -> np.ndarray:
    """1막 그림의 불빛 → 밤 바뀜을 그대로 배워 새 그림에 씀. 횃불 둘레의 빛은 그대로 더함"""
    a = np.c_[old_lit[..., :3].reshape(-1, 3), np.ones(old_lit.shape[0] * old_lit.shape[1])]
    m, *_ = np.linalg.lstsq(a, old_night[..., :3].reshape(-1, 3), rcond=None)
    guess = (a @ m).reshape(old_lit.shape[0], old_lit.shape[1], 3)
    glow = old_night[..., :3] - guess
    glow[glow.max(axis=2) < 34] = 0
    b = np.c_[new_lit[..., :3].reshape(-1, 3), np.ones(new_lit.shape[0] * new_lit.shape[1])]
    out = new_lit.copy()
    out[..., :3] = np.clip((b @ m).reshape(guess.shape) + np.clip(glow, 0, 255), 0, 255)
    return out


def lantern(d: ImageDraw.ImageDraw, x: int, y: int, lit: bool = False) -> None:
    """빈 등틀 하나 (11×17): 지붕 · 창살 · 바닥. 안은 비었음"""
    d.rectangle((x - 1, y - 3, x + 1, y), outline=hexa("c4cedc"))
    d.polygon([(x - 6, y + 5), (x, y), (x + 6, y + 5)], fill=INK)
    d.polygon([(x - 4, y + 4), (x, y + 1), (x + 4, y + 4)], fill=hexa("dfe6f2"))
    d.rectangle((x - 6, y + 5, x + 6, y + 17), fill=INK)
    d.rectangle((x - 4, y + 6, x + 4, y + 14), fill=hexa("fff4d0" if lit else "2a3048"))
    for k in (-4, 0, 4):
        d.line((x + k, y + 6, x + k, y + 14), fill=hexa("e6ecf6" if k < 4 else "8a94aa"))
    d.rectangle((x - 5, y + 15, x + 5, y + 16), fill=hexa("b4bccc"))


def rack(d: ImageDraw.ImageDraw, x: int, foot: int, many: int) -> None:
    """빈 등을 줄줄이 건 쇠 걸이대"""
    w = many * 16 + 6
    d.ellipse((x - 4, foot - 4, x + w + 10, foot + 5), fill=(20, 22, 40, 120))
    for px in (x, x + w):
        d.rectangle((px - 2, foot - 46, px + 2, foot), fill=INK)
        d.line((px - 1, foot - 45, px - 1, foot - 1), fill=hexa("aab4cc"))
        d.rectangle((px - 5, foot - 3, px + 5, foot), fill=INK)
        d.line((px - 4, foot - 2, px + 4, foot - 2), fill=hexa("8a94aa"))
    d.rectangle((x - 4, foot - 48, x + w + 4, foot - 43), fill=INK)
    d.rectangle((x - 3, foot - 47, x + w + 3, foot - 45), fill=hexa("aab4cc"))
    for i in range(many):
        lantern(d, x + 11 + i * 16, foot - 40)


def banner(d: ImageDraw.ImageDraw, x: int, y: int, w: int, h: int) -> None:
    """흰 깃발 + 빈 등 문장"""
    d.rectangle((x - 3, y - 3, x + w + 3, y), fill=INK)
    d.rectangle((x - 2, y - 2, x + w + 2, y - 1), fill=hexa("aab4cc"))
    d.polygon([(x - 1, y), (x + w + 1, y), (x + w + 1, y + h), (x + w // 2, y + h + 9), (x - 1, y + h)], fill=INK)
    d.polygon([(x, y), (x + w, y), (x + w, y + h - 1), (x + w // 2, y + h + 7), (x, y + h - 1)], fill=hexa("f2f6fc"))
    d.rectangle((x + w - 5, y, x + w, y + h - 1), fill=hexa("b4c2dc"))
    d.line((x + 2, y + 2, x + 2, y + h - 2), fill=hexa("ffffff"))
    cx, cy = x + w // 2, y + h // 2
    d.ellipse((cx - 6, cy - 6, cx + 6, cy + 6), outline=hexa("5a6890"), width=2)
    for i in range(8):
        a = i * math.tau / 8
        d.line((cx + math.cos(a) * 8, cy + math.sin(a) * 8, cx + math.cos(a) * 10, cy + math.sin(a) * 10), fill=hexa("5a6890"))


def image(a: np.ndarray) -> Image.Image:
    return Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA")


def save(name: str, lit: Image.Image, old: str) -> None:
    arr = np.array(lit.convert("RGBA")).astype(float)
    arr[..., 3] = 255
    image(arr).save(BG / f"{name}_lit.png", optimize=True)
    image(night_of(arr, read(old + "_lit"), read(old + "_night"))).save(BG / f"{name}_night.png", optimize=True)


def gate() -> None:
    """성문 앞뜰: 은빛 돌 · 흰 깃발 · 우물 자리의 빈 등틀 걸이대"""
    img = image(silver(read("keep_lit"), TORCHES))
    d = ImageDraw.Draw(img, "RGBA")
    for x in (61, 191, 319, 489):
        banner(d, x, 22, 29, 38)
    rack(d, 64, 142, 2)
    rack(d, 470, 142, 2)
    rack(d, 84, 272, 4)
    save("fort_gate", img, "keep")


def mirror() -> None:
    """거울의 방: 흰 대리석 마름모 바닥에 은빛 해 · 벽에는 긴 흰 휘장"""
    img = image(silver(read("keep_lit"), TORCHES))
    d = ImageDraw.Draw(img, "RGBA")
    rng = random.Random(6)
    floor = Image.new("RGBA", img.size, hexa("8f9ab4"))
    f = ImageDraw.Draw(floor)
    for row in range(-1, 20):
        for col in range(-1, 24):
            cx, cy = col * 28 + (14 if row % 2 else 0), 78 + row * 12
            tone = rng.choice(("d8e0ee", "ccd6e8", "e4eaf4")) if (row // 1) % 2 else rng.choice(("a4b0ca", "9aa6c2", "aebad2"))
            f.polygon([(cx - 14, cy), (cx, cy - 12), (cx + 14, cy), (cx, cy + 12)], fill=tuple(int(v * .9) for v in hexa(tone)[:3]) + (255,), outline=hexa("7c88a6"))
            f.line((cx - 12, cy - 1, cx - 1, cy - 10), fill=hexa("f6f9ff"))
            if rng.random() < .3:
                f.line((cx - 6, cy + 2, cx + 2, cy - 3, cx + 5, cy + 1), fill=hexa("b6c0d6"))
    sun = Image.new("RGBA", img.size, (0, 0, 0, 0))
    s = ImageDraw.Draw(sun)
    cx, cy = 300, 186
    for i in range(16):
        a, w = i * math.tau / 16, .11
        far = 1.0 if i % 2 == 0 else .84
        s.polygon([(cx + math.cos(a) * 122 * far, cy + math.sin(a) * 60 * far), (cx + math.cos(a + w) * 66, cy + math.sin(a + w) * 33), (cx + math.cos(a - w) * 66, cy + math.sin(a - w) * 33)], fill=hexa("f8fbff" if i % 2 == 0 else "6c7ca4"))
    for r, col in ((1.0, "5a6890"), (.94, "eef3fb"), (.9, "6c7ca4")):
        s.ellipse((cx - 134 * r, cy - 66 * r, cx + 134 * r, cy + 66 * r), outline=hexa(col), width=2)
    s.ellipse((cx - 62, cy - 31, cx + 62, cy + 31), fill=hexa("5a6890"))
    s.ellipse((cx - 59, cy - 29, cx + 59, cy + 29), fill=hexa("dfe8f6"))
    s.ellipse((cx - 42, cy - 20, cx + 42, cy + 20), fill=hexa("f8fbff"))
    floor.alpha_composite(sun)
    img.paste(floor.crop((32, 80, 544, 279)), (32, 80))
    d = ImageDraw.Draw(img, "RGBA")
    d.rectangle((32, 76, 544, 82), fill=INK)
    d.rectangle((32, 77, 544, 79), fill=hexa("dfe6f2"))
    for y in range(83, 96):  # 벽 아래 그늘
        d.line((32, y, 544, y), fill=(40, 46, 78, 120 - (y - 83) * 9))
    for x in (40, 88, 162, 200, 284, 316, 346, 470, 512):  # 긴 휘장
        d.polygon([(x - 1, 14), (x + 23, 14), (x + 20, 78), (x + 2, 78)], fill=INK)
        d.polygon([(x, 15), (x + 22, 15), (x + 19, 77), (x + 3, 77)], fill=hexa("e8eef8"))
        for k, col in ((5, "b4c2dc"), (11, "ffffff"), (16, "a0aeca")):
            d.line((x + k, 16, x + k * .8 + 2, 76), fill=hexa(col), width=2)
    save("fort_mirror", img, "keep")


def lamp() -> None:
    """백야등의 방: 흰 융단 · 옥좌 대신 텅 빈 큰 등틀 · 책장 대신 빈 등 걸이대"""
    img = image(silver(read("hall_lit"), ((192, 28), (408, 28), (107, 178))))
    d = ImageDraw.Draw(img, "RGBA")
    d.rectangle((258, 0, 342, 102), fill=hexa("7c86a2"))
    for y in range(0, 62, 10):
        for x in range(258 - (y // 10 % 2) * 11, 342, 22):
            d.rectangle((max(x, 258), y, min(x + 20, 342), y + 8), fill=hexa("8a94b0" if (x + y) % 3 else "74809e"))
    banner(d, 264, 2, 20, 62)
    banner(d, 316, 2, 20, 62)
    d.polygon([(266, 98), (334, 98), (342, 106), (258, 106)], fill=INK)  # 받침
    d.rectangle((262, 96, 338, 104), fill=hexa("c4cedc"))
    d.rectangle((262, 96, 338, 98), fill=hexa("f6f9ff"))
    # 큰 등틀: 문이 열린 채 비어 있음 (백야등은 이졸데가 들고 나옴)
    d.polygon([(276, 34), (300, 14), (324, 34)], fill=INK)
    d.polygon([(280, 33), (300, 17), (320, 33)], fill=hexa("dfe6f2"))
    d.polygon([(300, 17), (320, 33), (306, 33)], fill=hexa("8a94aa"))
    d.rectangle((294, 6, 306, 15), outline=hexa("c4cedc"), width=2)
    d.rectangle((276, 34, 324, 96), fill=INK)
    d.rectangle((280, 38, 320, 90), fill=hexa("1e2440"))
    d.ellipse((288, 52, 312, 82), fill=hexa("2c3458"))
    for x in (279, 289, 300, 311, 321):
        d.rectangle((x - 1, 36, x + 1, 92), fill=hexa("e6ecf6" if x < 305 else "98a4c0"))
    for y in (36, 62, 90):
        d.rectangle((277, y, 323, y + 2), fill=hexa("c4cedc"))
    for x in (12, 516):  # 책장 자리
        d.rectangle((x - 2, 36, x + 50, 110), fill=INK)
        d.rectangle((x, 38, x + 48, 106), fill=hexa("4a5474"))
        for y in (40, 74):
            for k in range(3):
                lantern(d, x + 9 + k * 15, y + 6)
            d.rectangle((x, y + 26, x + 48, y + 29), fill=hexa("c4cedc"))
    save("fort_lamp", img, "hall")


if __name__ == "__main__":
    gate()
    mirror()
    lamp()

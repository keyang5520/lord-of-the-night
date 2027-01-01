#!/usr/bin/env python3
"""이야기 장면 도트 그림: assets/pixel/story/*.png (모두 576×324 칸, 기본 창 1152×648에서 한 칸 = 2픽셀)

실행: 저장소 맨 위에서 python tools/make_story_art.py   (Pillow 필요, 씨앗 고정이라 매번 같은 그림)
식당 · 등 · 그림자 · 초상은 Aseprite로 그림 (art/source/story_art/src의 supper · shadow · gate_lamp · mask .lua).
여기서는 1막 끝 배경: gate_stone 남작의 성문 · hall 남작의 방 · gate_home 잿불 마을 문 · gate_arrive 7년 뒤 처음 닿은 같은 문 · march 은빛 행렬 · archive 수도 기록청
2막 배경: gate_day 낮의 마을 문 · gate_dawn 새벽의 마을 문 (gate_home과 같은 그림, 빛만 다름) · cloister 수도원 회랑 · ward 수도원 병동 · fort_hall 백야등의 방 · kale_day · kale_dawn 케일 성읍의 문 앞
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
PIXEL = ROOT / "assets/pixel"
OUT = PIXEL / "story"
W, H = 576, 324
CLEAR = (0, 0, 0, 0)
INK = (14, 10, 20, 255)


def save(img: Image.Image, name: str) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    img.save(OUT / f"{name}.png", optimize=True)


def hexa(h: str, a: int = 255) -> tuple:
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (a,)


# ── 1막 끝 배경 ───────────────────────────────────────

def bricks(d: ImageDraw.ImageDraw, box: tuple, bw: int, bh: int, cols: list, line: tuple, seed: int = 1) -> None:
    rng = random.Random(seed)
    x0, y0, x1, y1 = box
    row = 0
    y = y0
    while y < y1:
        x = x0 - (bw // 2 if row % 2 else 0)
        while x < x1:
            wide = bw + rng.choice((-4, 0, 0, 5))
            col = rng.choice(cols)
            a, b = max(x, x0), min(x + wide - 2, x1)
            if b > a:
                d.rectangle((a, y, b, min(y + bh - 2, y1)), fill=col)
                d.line((a, y, b, y), fill=tuple(min(255, int(v * 1.22)) for v in col[:3]) + (255,))
            x += wide
        y += bh
        row += 1


def sky(img: Image.Image, top: str, low: str, until: int, steps: int = 14) -> None:
    d = ImageDraw.Draw(img)
    a, b = hexa(top), hexa(low)
    for i in range(steps):
        k = i / (steps - 1)
        d.rectangle((0, until * i // steps, W, until * (i + 1) // steps), fill=tuple(round(a[j] + (b[j] - a[j]) * k) for j in range(3)) + (255,))


def stars(img: Image.Image, n: int, until: int, seed: int) -> None:
    rng = random.Random(seed)
    for _ in range(n):
        img.putpixel((rng.randrange(W), rng.randrange(until)), rng.choice((hexa("cfd6e6"), hexa("8a86aa"), hexa("6a6690"))))


def pines(d: ImageDraw.ImageDraw, y: int, tall: tuple, col: str, seed: int, step: int = 13) -> None:
    rng = random.Random(seed)
    for x in range(-10, W + 10, step):
        h = rng.randint(*tall)
        x += rng.randint(-4, 4)
        for k in range(h):
            half = int((k % (h // 4 + 1)) * .5 + k * .16)
            d.line((x - half, y - h + k, x + half, y - h + k), fill=hexa(col))
        d.rectangle((x - 40, y, x + 40, y + 3), fill=hexa(col))


def gate_stone() -> None:
    """남작의 성문: 돌벽 · 내려진 쇠창살 · 등을 떼어 낸 빈 쇠고리"""
    img = Image.new("RGBA", (W, H), hexa("0c0912"))
    d = ImageDraw.Draw(img)
    bricks(d, (0, 0, W, 262), 40, 18, [hexa(c) for c in ("221c2e", "1e1828", "261f33", "1b1624")], INK, 5)
    # 아치
    for grow, col in ((26, "0e0a15"), (22, "383048"), (8, "0e0a15"), (4, "07050c")):
        d.pieslice((168 - grow, 20 - grow, 408 + grow, 260 + grow), 180, 360, fill=hexa(col))
        d.rectangle((168 - grow, 139, 408 + grow, 262), fill=hexa(col))
    for i in range(13):  # 아치 돌 사이 금
        a = math.pi * (1 + i / 12)
        d.line((288 + math.cos(a) * 128, 140 + math.sin(a) * 128, 288 + math.cos(a) * 144, 140 + math.sin(a) * 144), fill=hexa("191322"), width=2)
    for x in range(176, 404, 22):  # 쇠창살
        d.rectangle((x, 20, x + 4, 262), fill=hexa("15101d"))
        d.line((x, 20, x, 262), fill=hexa("2c2539"))
    for y in range(50, 262, 34):
        d.rectangle((164, y, 412, y + 3), fill=hexa("15101d"))
        d.line((164, y, 412, y), fill=hexa("2c2539"))
    for x in (60, 516):  # 찢긴 금빛 태양 깃발
        d.polygon([(x - 26, 30), (x + 26, 30), (x + 24, 150), (x + 12, 136), (x + 4, 172), (x - 8, 146), (x - 20, 166)], fill=INK)
        d.polygon([(x - 23, 32), (x + 23, 32), (x + 21, 146), (x + 12, 130), (x + 4, 164), (x - 8, 140), (x - 18, 158)], fill=hexa("4a3a1c"))
        d.ellipse((x - 13, 62, x + 13, 88), fill=hexa("8a6a2a"))
        d.ellipse((x - 8, 67, x + 8, 83), fill=hexa("5c4720"))
    d.rectangle((0, 250, W, H), fill=hexa("0a0710"))
    rng = random.Random(8)
    for _ in range(150):
        x, y = rng.randrange(W), rng.randrange(250, 268)
        d.line((x, y, x + rng.randint(4, 20), y), fill=hexa(rng.choice(("16111e", "1b1524", "120d19"))))
    save(img, "gate_stone")


def night(img: Image.Image, k: tuple = (.36, .34, .62)) -> Image.Image:
    r, g, b, a = img.split()
    return Image.merge("RGBA", (r.point(lambda v: int(v * k[0])), g.point(lambda v: int(v * k[1])), b.point(lambda v: int(v * k[2])), a))


# 마을 문의 빛: 하늘 위 · 아래 · 먼 숲 · 가까운 숲 · 풀밭 · 풀 결 · 길 · 길 결 · 집의 밝기 · 나무 네 단계
GATE_LOOKS = {
    "gate_home": ("100c22", "33244c", "171230", "0f0c20", "171a2a", ("1e2434", "12141f", "232a3c"), "2a2230", ("352b39", "211a27"), (.36, .34, .62), ("6b4636", "4c3029", "33201f", "1d1218")),
    "gate_day": ("6fa9d8", "dcecee", "5f8a86", "3f6e5c", "6d9a56", ("7fae60", "5d8a4e", "92bb6a"), "c9a877", ("dabb8a", "b08f64"), (1.0, 1.0, 1.0), ("b88258", "93603f", "6b4231", "3a2420")),
    "gate_dawn": ("3a3f74", "f0b49a", "5c5480", "3c3a62", "46506a", ("525e76", "3a425c", "5e6a7c"), "7c6a74", ("8c7880", "685a68"), (.72, .64, .82), ("8f6250", "6c463e", "4a2f31", "281a22")),
}


def clouds(img: Image.Image, seed: int, cols: tuple) -> None:
    """계단으로 끊은 뭉게구름 · 구름 띠"""
    rng = random.Random(seed)
    d = ImageDraw.Draw(img)
    for x, y in ((66, 74), (238, 44), (372, 78), (524, 58), (452, 120), (196, 112)):
        wide = rng.randint(34, 58)
        for shift, col in ((3, cols[1]), (0, cols[0])):
            for k in range(5):
                r = (7, 12, 15, 11, 6)[k]
                cx = x - wide + k * wide // 2
                d.rectangle((cx - r, y - r // 2 + shift, cx + r, y + 5 + shift), fill=hexa(col))
                d.rectangle((cx - r + 3, y - r + shift, cx + r - 3, y + shift), fill=hexa(col))


def gate_home(look: str = "gate_home") -> None:
    """잿불 마을 문: 나무 문틀 너머로 우리 집과 지붕들. 등은 게임에서 가운데 들보에 걸림 (288, 58). look = 밤 · 낮 · 새벽"""
    top, low, far_wood, near_wood, grass, blades, road, ruts, tone, planks = GATE_LOOKS[look]
    dark = look == "gate_home"
    img = Image.new("RGBA", (W, H), CLEAR)
    sky(img, top, low, 214, 14 if dark else 22)
    if look == "gate_day":
        clouds(img, 3, ("ffffff", "cfe0ea"))
    elif look == "gate_dawn":
        stars(img, 26, 60, 4)
    else:
        stars(img, 90, 150, 4)
    d = ImageDraw.Draw(img)
    if look == "gate_day":  # 해
        for r_, col in ((34, "f4f0cc"), (27, "fdf0a8"), (21, "fffbe0")):
            d.ellipse((67 - r_, 73 - r_, 67 + r_, 73 + r_), fill=hexa(col))
    elif look == "gate_dawn":  # 숲 위로 막 오르는 해
        for r_, col in ((30, "f6c4a0"), (22, "ffdcae"), (15, "fff4d0")):
            d.ellipse((440 - r_, 168 - r_, 440 + r_, 168 + r_), fill=hexa(col))
    else:
        d.ellipse((42, 48, 92, 98), fill=hexa("c43a4e"))
        d.ellipse((52, 58, 64, 68), fill=hexa("9c2a42"))
        d.ellipse((68, 74, 82, 87), fill=hexa("9c2a42"))
    pines(d, 214, (40, 74), far_wood, 3)
    pines(d, 226, (24, 46), near_wood, 9, 11)
    d.rectangle((0, 214, W, H), fill=hexa(grass))
    rng = random.Random(2)
    for _ in range(260):
        x, y = rng.randrange(W), rng.randrange(216, 300)
        d.line((x, y, x + rng.randint(1, 5), y), fill=hexa(rng.choice(blades)))
    d.polygon([(262, 214), (314, 214), (420, H), (156, H)], fill=hexa(road))
    for _ in range(120):
        y = rng.randrange(216, 300)
        half = 26 + (y - 214) * 1.0
        x = 288 + rng.uniform(-half, half)
        d.line((x, y, x + rng.randint(3, 9), y), fill=hexa(rng.choice(ruts)))

    def put(name: str, x: int, foot: int) -> None:
        b = Image.open(PIXEL / f"td/buildings/{name}.png").convert("RGBA")
        if not dark:  # 낮과 새벽에는 집 그늘이 짐
            shade = Image.new("RGBA", (W, H), CLEAR)
            ImageDraw.Draw(shade).ellipse((x - b.width // 2 - 2, foot - 8, x + b.width // 2 + 14, foot + 5), fill=(20, 24, 40, 90))
            img.alpha_composite(shade)
        img.alpha_composite(night(b, tone), (x - b.width // 2, foot - b.height))
        light = PIXEL / f"td/lights/{name}.png"
        if light.exists() and look != "gate_day":
            img.alpha_composite(Image.open(light).convert("RGBA").resize(b.size, 0), (x - b.width // 2, foot - b.height))
    for name, x, foot in HOUSES:
        if (PIXEL / f"td/buildings/{name}.png").exists():
            put(name, x, foot)
    d = ImageDraw.Draw(img)
    wood = [hexa(c) for c in planks]
    for x in (150, 402):  # 기둥
        d.rectangle((x - 3, 40, x + 27, H), fill=INK)
        d.rectangle((x, 40, x + 24, H), fill=wood[1])
        d.rectangle((x, 40, x + 5, H), fill=wood[0])
        d.rectangle((x + 18, 40, x + 24, H), fill=wood[2])
        for y in range(56, H, 23):
            d.line((x + 7, y, x + 8, y + 15), fill=wood[2])
            d.line((x + 14, y + 9, x + 14, y + 20), fill=wood[2])
    for y0, y1, x0, x1 in ((20, 44, 112, 464), (8, 16, 100, 476)):  # 들보 · 지붕
        d.rectangle((x0 - 3, y0 - 3, x1 + 3, y1 + 3), fill=INK)
        d.rectangle((x0, y0, x1, y1), fill=wood[1])
        d.line((x0, y0, x1, y0), fill=wood[0], width=2)
        d.rectangle((x0, y1 - 4, x1, y1), fill=wood[2])
    for x in range(120, 460, 17):
        d.line((x, 29, x + 9, 29), fill=wood[2])
    for s in (1, -1):  # 버팀대
        a = 288 - s * 111
        d.line((a, 92, a + s * 44, 46), fill=INK, width=13)
        d.line((a, 92, a + s * 44, 46), fill=wood[1], width=8)
    d.rectangle((284, 46, 292, 56), fill=INK)
    d.rectangle((286, 46, 290, 58), fill=IRON)
    save(img, look)


IRON = hexa("5a546e")
HOOK = "b0a8c4"
HOUSES = [("house", 36, 226), ("hovel", 104, 246), ("castle", 288, 238), ("manor", 520, 238)]


def gate_arrive() -> None:
    """7년 뒤, 잿불 마을에 닿은 새벽: 끝 장면 (gate_home)과 같은 문. 들보는 기울고, 등 걸 고리는 비었고, 집은 다 헐었음.
    오프닝 자막은 위쪽 60줄쯤을 자르므로 문은 y 66 아래"""
    img = Image.new("RGBA", (W, H), CLEAR)
    sky(img, "2c2a52", "f0a07a", 214, 26)
    d = ImageDraw.Draw(img)
    rng = random.Random(8)
    for y, col in ((92, "6a4a70"), (112, "a0607a"), (134, "cf7e7c")):  # 새벽 구름 띠
        for _ in range(7):
            x, w = rng.randrange(-40, W), rng.randrange(60, 170)
            for k in range(4):
                d.rectangle((x + k * 7, y + k * 2 - 4, x + w - k * 11, y + k * 2 - 3), fill=hexa(col))
    for r, col in ((30, "f6b886"), (22, "ffd29a"), (15, "fff0c4")):
        d.ellipse((452 - r, 168 - r, 452 + r, 168 + r), fill=hexa(col))
    pts = [(0, 214)] + [(x, 176 + int(16 * math.sin(x / 61) + 9 * math.sin(x / 23))) for x in range(0, W + 8, 8)] + [(W, 214)]
    d.polygon(pts, fill=hexa("8a5a78"))
    pines(d, 212, (34, 58), "5c4068", 3)
    pines(d, 222, (22, 40), "43305a", 9, 11)
    d.rectangle((0, 214, W, H), fill=hexa("4a4252"))
    for _ in range(900):  # 마른 풀밭: 왼쪽 위 빛
        x, y = rng.randrange(W), rng.randrange(216, H)
        d.line((x, y, x + rng.randint(2, 7), y), fill=hexa(rng.choice(("564a52", "5e5448", "3e3848", "6e6250", "443c4c"))))
    d.polygon([(268, 214), (308, 214), (430, H), (146, H)], fill=hexa("6a5250"))
    for _ in range(260):
        y = rng.randrange(216, H)
        half = 20 + (y - 214) * 1.1
        x = 288 + rng.uniform(-half, half)
        d.line((x, y, x + rng.randint(3, 10), y), fill=hexa(rng.choice(("7c605a", "5a4648", "8a6c60"))))

    def put(path: str, x: int, foot: int, k: tuple = (.62, .5, .6), flip: bool = False) -> None:
        b = night(Image.open(PIXEL / path).convert("RGBA"), k)
        if flip:
            b = b.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        shade = Image.new("RGBA", (W, H), CLEAR)
        ImageDraw.Draw(shade).ellipse((x - b.width // 2 - 10, foot - 7, x + b.width // 2 - 2, foot + 5), fill=(20, 14, 30, 110))
        img.alpha_composite(shade)
        img.alpha_composite(b, (x - b.width // 2, foot - b.height))
    for path, x, foot in (("td/buildings/ruin_hall.png", 92, 240), ("td/buildings/ruin.png", 196, 226), ("td/buildings/ruin_arch.png", 500, 236), ("td/buildings/ruin.png", 402, 224)):
        put(path, x, foot)
    put("title/manor.png", 290, 246, (.66, .54, .66))
    for x, foot in ((52, 262), (536, 268)):
        put("td/objects/ruin_wall2.png", x, foot)
    put("td/objects/ruin_pillar.png", 470, 272)
    put("cellar/cart.png", 478, 306, (.6, .5, .62), True)
    d = ImageDraw.Draw(img)
    wood = [hexa(c) for c in ("8a5c4c", "5c3c38", "3c2830", "1e1420")]
    for x, top, lean in ((134, 84, -4), (418, 76, 3)):  # 문기둥: 하나는 부러지고 기욺
        d.polygon([(x - 3 + lean, top - 3), (x + 27 + lean, top - 9), (x + 27, H), (x - 3, H)], fill=INK)
        d.polygon([(x + lean, top), (x + 24 + lean, top - 5), (x + 24, H), (x, H)], fill=wood[1])
        d.polygon([(x + 18 + lean, top - 4), (x + 24 + lean, top - 5), (x + 24, H), (x + 18, H)], fill=wood[0])
        d.polygon([(x + lean, top), (x + 5 + lean, top - 1), (x + 5, H), (x, H)], fill=wood[2])
        for y in range(top + 12, H, 21):
            d.line((x + 9, y, x + 10, y + 13), fill=wood[2])
            d.line((x + 15, y + 8, x + 15, y + 18), fill=wood[2])
    beam = [(104, 92), (300, 76), (300, 98), (104, 114)]
    d.polygon([(x + (3 if x > 200 else -3), y + (3 if y > 94 else -3)) for x, y in beam], fill=INK)
    d.polygon(beam, fill=wood[1])
    d.line((104, 93, 300, 77), fill=wood[0], width=2)
    d.polygon([(104, 109), (300, 93), (300, 98), (104, 114)], fill=wood[2])
    for x in (300, 306, 311):  # 부러진 끝
        d.polygon([(x - 6, 77), (x + 6, 80 + x % 5), (x - 2, 86), (x + 4, 91), (x - 6, 98)], fill=wood[0])
    for x in range(114, 290, 19):
        d.line((x, 101 - (x - 104) * 16 // 196, x + 10, 100 - (x - 104) * 16 // 196), fill=wood[2])
    d.line((262, 100, 262, 112), fill=INK, width=5)  # 빈 등 고리 (끝 장면에서 등이 걸리는 자리)
    d.line((262, 100, 262, 112), fill=hexa(HOOK), width=2)
    d.arc((255, 108, 269, 124), 300, 200, fill=INK, width=5)
    d.arc((255, 108, 269, 124), 300, 200, fill=hexa(HOOK), width=2)
    for x, y, n in ((120, 116, 5), (430, 112, 4), (182, 108, 3)):  # 거미줄 · 덩굴
        for k in range(n):
            for j in range(rng.randint(8, 26)):
                d.point((x + k * 5 + int(2 * math.sin(j / 3 + k)), y + j), fill=hexa(rng.choice(("4a5a44", "5e6e4c", "38463c"))))
    for _ in range(46):  # 앞쪽 키 큰 잡초
        x, h = rng.randrange(W), rng.randint(10, 26)
        for j in range(h):
            d.point((x + int(math.sin(j / 9 + x) * j / 7), H - 1 - j), fill=hexa("241c30" if j < h - 4 else "5e4a50"))
    save(img, "gate_arrive")


def march() -> None:
    """은빛 행렬: 눈 덮인 고개를 넘는 기사들, 창과 등불. 멀리 수도"""
    img = Image.new("RGBA", (W, H), CLEAR)
    sky(img, "171c34", "8a7f9e", 190)
    stars(img, 50, 70, 6)
    d = ImageDraw.Draw(img)
    rng = random.Random(5)
    x = 0
    pts = [(0, 200)]
    while x < W:
        pts.append((x, rng.randint(96, 128) if (x // 40) % 2 else rng.randint(140, 160)))
        x += 40
    d.rectangle((0, 190, W, H), fill=hexa("8a7f9e"))
    d.polygon(pts + [(W, 150), (W, 260), (0, 260)], fill=hexa("5a5878"))
    for (ax, ay), (bx, by) in zip(pts, pts[1:]):
        if ay < 130:
            d.polygon([(ax, ay), (ax - 9, ay + 13), (ax - 2, ay + 10), (ax + 5, ay + 15), (ax + 11, ay + 13)], fill=hexa("c8cce0"))
    for x, h in ((410, 60), (428, 84), (446, 70), (464, 96), (484, 66), (500, 50)):  # 수도의 첨탑
        d.rectangle((x, 178 - h, x + 12, 190), fill=hexa("34304e"))
        d.polygon([(x - 2, 178 - h), (x + 14, 178 - h), (x + 6, 158 - h)], fill=hexa("292540"))
        d.rectangle((x + 5, 186 - h, x + 6, 190 - h), fill=hexa("ffd27a"))
    hill = [(-4, 238), (90, 222), (200, 208), (320, 196), (430, 186), (W, 180), (W, H), (0, H)]
    d.polygon(hill, fill=hexa("c3cbe0"))
    d.line(hill[:6], fill=hexa("f0f3fb"), width=3)
    for _ in range(170):
        x, y = rng.randrange(W), rng.randrange(212, 320)
        if y > 236 - x * .1 + 6:
            d.line((x, y, x + rng.randint(4, 18), y), fill=hexa(rng.choice(("aab4d0", "d9dfee", "97a1c2"))))
    # 은빛 기사 (시작 전투의 심판관, op_judge) 여럿이 걸어 감: 뒷줄은 어둡고 멀리, 맨 앞에 하나
    for i, (x, y) in enumerate(((470, 214), (424, 219), (378, 223), (330, 228), (282, 233), (232, 239))):
        far(d, x, y)
    for x, y, f, dim in ((22, 262, 22, .62), (112, 256, 25, .7), (204, 254, 20, .8), (300, 256, 24, .9), (430, 262, 21, 1.0)):
        k = silver(f, dim)
        ImageDraw.Draw(img).ellipse((x - 26, y - 4, x + 30, y + 3), fill=hexa("8f9abc"))
        img.alpha_composite(k, (x - 78, y - FOOT_Y))
    d = ImageDraw.Draw(img)
    pines(d, 334, (60, 104), "141627", 12, 30)
    save(img, "march")


FOOT_Y = 151


def silver(frame: int, dim: float) -> Image.Image:
    sheet = Image.open(PIXEL / "battle/foe/op_judge.png").convert("RGBA")
    w, h = sheet.width // 7, sheet.height // 14
    k = sheet.crop((frame % 7 * w, frame // 7 * h, frame % 7 * w + w, frame // 7 * h + h))
    return night(k, (dim * .86, dim * .9, dim))


def far(d: ImageDraw.ImageDraw, x: int, y: int) -> None:
    """멀리 선 창병 하나 (한 색에 달빛 한 줄)"""
    d.rectangle((x - 3, y - 20, x + 3, y), fill=hexa("4a5070"))
    d.rectangle((x - 3, y - 20, x - 2, y - 2), fill=hexa("c6cee2"))
    d.rectangle((x - 2, y - 26, x + 2, y - 21), fill=hexa("8a93b4"))
    d.line((x + 6, y - 42, x + 6, y - 2), fill=hexa("6d769a"))
    d.rectangle((x + 5, y - 45, x + 7, y - 41), fill=hexa("eef2fb"))


def archive() -> None:
    """수도 기록청: 천장까지 닿은 장부 책장, 촛불 하나 켠 책상, 은빛 어깨"""
    img = Image.new("RGBA", (W, H), hexa("0f0c18"))
    d = ImageDraw.Draw(img)
    rng = random.Random(11)
    for x0 in range(-6, W, 98):
        d.rectangle((x0, 0, x0 + 92, 262), fill=hexa("2a1c22"))
        d.rectangle((x0 + 4, 0, x0 + 88, 262), fill=hexa("120c14"))
        for y in range(6, 262, 34):
            x = x0 + 6
            while x < x0 + 82:
                w = rng.randint(3, 8)
                h = rng.randint(18, 27)
                if rng.random() < .9:
                    c = hexa(rng.choice(("4a3a5c", "5c3440", "3c4460", "5a4a38", "6a5a4a", "34304c")))
                    d.rectangle((x, y + 28 - h, x + w - 2, y + 28), fill=c)
                    d.line((x, y + 31 - h, x + w - 2, y + 31 - h), fill=tuple(min(255, v + 34) for v in c[:3]) + (255,))
                x += w
            d.rectangle((x0 + 2, y + 29, x0 + 90, y + 32), fill=hexa("3c2830"))
            d.line((x0 + 2, y + 29, x0 + 90, y + 29), fill=hexa("5a3c3c"))
    # 창 하나: 겨울 새벽
    d.rectangle((250, 20, 326, 158), fill=hexa("1a1422"))
    d.pieslice((254, 24, 322, 92), 180, 360, fill=hexa("5a6a96"))
    d.rectangle((254, 58, 322, 154), fill=hexa("7686b0"))
    d.rectangle((254, 116, 322, 154), fill=hexa("a9aec8"))
    for x in (276, 299):
        d.rectangle((x, 24, x + 2, 154), fill=hexa("1a1422"))
    for y in (62, 92, 122):
        d.rectangle((254, y, 322, y + 2), fill=hexa("1a1422"))
    # 촛불 빛 (계단으로)
    glow = Image.new("RGBA", (W, H), CLEAR)
    gd = ImageDraw.Draw(glow)
    for i in range(7):
        r = 190 - i * 24
        gd.ellipse((392 - r, 178 - r * .8, 392 + r, 178 + r * .8), fill=(255, 176, 84, 12 + i * 5))
        img.alpha_composite(glow)
        glow = Image.new("RGBA", (W, H), CLEAR)
        gd = ImageDraw.Draw(glow)
    d = ImageDraw.Draw(img)
    # 책상 뒤에 선 은빛 기사단장
    img.alpha_composite(silver(0, .8), (288 - 96, 262 - FOOT_Y - 8))
    d = ImageDraw.Draw(img)
    # 책상 · 장부 더미
    d.rectangle((110, 212, 476, 226), fill=INK)
    d.rectangle((112, 213, 474, 218), fill=hexa("7a4c36"))
    d.rectangle((112, 218, 474, 225), fill=hexa("54332a"))
    d.rectangle((124, 226, 462, 268), fill=hexa("2c1a1a"))
    for x, n in ((150, 5), (428, 4), (356, 2)):
        for i in range(n):
            w = 24 + (i * 7) % 9
            d.rectangle((x - w - 1, 206 - i * 8, x + w + 1, 213 - i * 8), fill=INK)
            d.rectangle((x - w, 207 - i * 8, x + w, 211 - i * 8), fill=hexa(("5c3440", "3c4460", "6a5a4a")[i % 3]))
            d.rectangle((x - w + 2, 211 - i * 8, x + w - 2, 212 - i * 8), fill=hexa("d8c8a4"))
    d.polygon([(248, 210), (288, 206), (328, 210), (330, 214), (246, 214)], fill=hexa("e8dcc0"))
    d.line((288, 206, 288, 213), fill=hexa("9a866a"))
    d.rectangle((388, 184, 395, 199), fill=hexa("e8d8b0"))
    d.rectangle((0, 262, W, H), fill=hexa("0a0710"))
    save(img, "archive")


def hall() -> None:
    """남작의 안뜰 방: 부서진 등자리 · 금빛 태양 깃발 · 꺼져 가는 화로"""
    img = Image.new("RGBA", (W, H), hexa("0c0912"))
    d = ImageDraw.Draw(img)
    bricks(d, (0, 0, W, 210), 36, 16, [hexa(c) for c in ("30242e", "2a1f29", "352832", "251b24")], INK, 9)
    for x in (70, 214, 362, 506):
        d.rectangle((x - 15, 0, x + 15, 214), fill=INK)
        d.rectangle((x - 12, 0, x + 12, 212), fill=hexa("463440"))
        d.rectangle((x - 12, 0, x - 7, 212), fill=hexa("6a4c4c"))
        d.rectangle((x + 7, 0, x + 12, 212), fill=hexa("2c202a"))
        d.rectangle((x - 18, 196, x + 18, 214), fill=hexa("54404a"))
        d.rectangle((x - 18, 196, x + 18, 199), fill=hexa("7c5c58"))
    d.polygon([(238, 0), (338, 0), (338, 128), (288, 164), (238, 128)], fill=INK)
    d.polygon([(242, 0), (334, 0), (334, 126), (288, 159), (242, 126)], fill=hexa("6a1c2c"))
    d.polygon([(242, 0), (252, 0), (252, 131), (242, 126)], fill=hexa("8c2c38"))
    for i in range(12):
        a = i / 12 * math.tau
        d.polygon([(288 + math.cos(a) * 34, 74 + math.sin(a) * 34), (288 + math.cos(a + .2) * 21, 74 + math.sin(a + .2) * 21), (288 + math.cos(a - .2) * 21, 74 + math.sin(a - .2) * 21)], fill=hexa("d6a13c"))
    d.ellipse((268, 54, 308, 94), fill=hexa("f0c45c"))
    d.ellipse((274, 60, 302, 88), fill=hexa("b47c2a"))
    for k in range(3):  # 찢긴 자국
        d.line((250 + k * 30, 112, 266 + k * 30, 150), fill=INK, width=3)
    d.rectangle((0, 210, W, H), fill=hexa("1a121a"))
    rng = random.Random(4)
    for y in range(212, 270, 9):
        for x in range(-20, W, 58):
            x += (y % 2) * 26
            d.rectangle((x, y, x + 55, y + 7), fill=hexa(rng.choice(("241923", "1e141d", "291c26"))))
    d.polygon([(236, 210), (340, 210), (420, 324), (156, 324)], fill=hexa("5a1826"))
    d.polygon([(242, 210), (334, 210), (408, 324), (168, 324)], fill=hexa("741f30"))
    for x in (142, 434):  # 화로
        d.polygon([(x - 18, 176), (x + 18, 176), (x + 11, 192), (x - 11, 192)], fill=INK)
        d.polygon([(x - 15, 178), (x + 15, 178), (x + 9, 190), (x - 9, 190)], fill=hexa("5a4c58"))
        d.rectangle((x - 2, 190, x + 2, 224), fill=hexa("3a303c"))
        d.line((x - 13, 226, x, 210, x + 13, 226), fill=hexa("3a303c"), width=3)
        for i in range(6):
            r = 92 - i * 14
            g = Image.new("RGBA", (W, H), CLEAR)
            ImageDraw.Draw(g).ellipse((x - r, 160 - r, x + r, 160 + r), fill=(255, 120, 50, 9 + i * 3))
            img.alpha_composite(g)
    save(img, "hall")


def cloister(name: str = "cloister") -> None:
    """수도원 회랑의 낮: 아치 너머 햇빛 드는 묘지, 가운데에 성촛대 받침 (cloister = 비었음 · cloister_candle = 성촛대가 있음). 돌바닥에 아치 모양 빛"""
    img = Image.new("RGBA", (W, H), hexa("8d93a4"))
    sky(img, "9cc4dc", "e8efe4", 190, 18)
    clouds(img, 11, ("ffffff", "d2dfe6"))
    d = ImageDraw.Draw(img)
    pines(d, 186, (26, 46), "7f9f96", 5)
    d.rectangle((0, 186, W, 232), fill=hexa("7d9d6a"))
    rng = random.Random(12)
    for _ in range(260):
        x, y = rng.randrange(W), rng.randrange(188, 230)
        d.line((x, y, x + rng.randint(2, 5), y), fill=hexa(rng.choice(("8fb076", "6b8a5e", "9dbb80"))))
    for x, y, tall in ((66, 208, 20), (96, 222, 24), (206, 206, 18), (238, 222, 24), (350, 208, 20), (384, 224, 24), (496, 206, 18), (528, 222, 24)):  # 묘비 · 십자가
        d.ellipse((x - 9, y - 2, x + 15, y + 3), fill=hexa("5f7d55"))
        if x % 4 == 0:
            d.rectangle((x - 2, y - tall, x + 2, y), fill=hexa("aeb2bc"))
            d.rectangle((x - 8, y - tall + 6, x + 8, y - tall + 10), fill=hexa("aeb2bc"))
            d.line((x - 2, y - tall, x - 2, y), fill=hexa("dfe2e6"))
        else:
            d.rectangle((x - 7, y - tall + 5, x + 7, y), fill=hexa("9a9fac"))
            d.pieslice((x - 7, y - tall - 2, x + 7, y - tall + 12), 180, 360, fill=hexa("9a9fac"))
            d.line((x - 7, y - tall + 5, x - 7, y), fill=hexa("d2d6de"))
    # 아치 벽: 벽을 따로 그리고 아치 구멍을 뚫음
    wall = Image.new("RGBA", (W, H), CLEAR)
    wd = ImageDraw.Draw(wall)
    wd.rectangle((0, 0, W, 232), fill=hexa("4a475c"))
    bricks(wd, (0, 0, W, 232), 34, 15, [hexa(c) for c in ("6d6b80", "66647a", "747287", "5f5d73")], hexa("4a475c"), 21)
    hole = Image.new("L", (W, H), 0)
    hd = ImageDraw.Draw(hole)
    for cx in (80, 222, 364, 506):
        for grow, col in ((12, "3e3b50"), (9, "a29fb2"), (3, "3e3b50")):
            wd.pieslice((cx - 54 - grow, 44 - grow, cx + 54 + grow, 152 + grow), 180, 360, fill=hexa(col))
            wd.rectangle((cx - 54 - grow, 98, cx + 54 + grow, 214), fill=hexa(col))
        hd.pieslice((cx - 54, 44, cx + 54, 152), 180, 360, fill=255)
        hd.rectangle((cx - 54, 98, cx + 54, 212), fill=255)
    for cx in (9, 151, 293, 435, 577):  # 둥근 기둥
        wd.rectangle((cx - 13, 96, cx + 13, 226), fill=hexa("2e2b3e"))
        for a, b, col in ((-11, -5, "b9b6c8"), (-4, 4, "928fa4"), (5, 11, "686579")):
            wd.rectangle((cx + a, 98, cx + b, 224), fill=hexa(col))
        for y0, y1, half in ((88, 97, 18), (222, 233, 18)):
            wd.rectangle((cx - half - 2, y0 - 2, cx + half + 2, y1 + 2), fill=hexa("2e2b3e"))
            wd.rectangle((cx - half, y0, cx + half, y1), fill=hexa("a29fb2"))
            wd.line((cx - half, y0, cx + half, y0), fill=hexa("d6d4e0"))
    wall.paste(CLEAR, (0, 0), hole)
    img.alpha_composite(wall)
    d = ImageDraw.Draw(img)
    d.rectangle((0, 212, W, 220), fill=hexa("8d8a9e"))
    d.line((0, 212, W, 212), fill=hexa("d6d4e0"))
    d.rectangle((0, 221, W, H), fill=hexa("6f6c80"))
    rows = [221, 232, 246, 264, 288, H]
    for i in range(5):  # 돌바닥
        d.line((0, rows[i], W, rows[i]), fill=hexa("4a475c"), width=2)
        for x in range(-20 + i * 13, W, 62 + i * 8):
            d.line((x, rows[i], x - 6, rows[i + 1]), fill=hexa("4a475c"))
    light = Image.new("RGBA", (W, H), CLEAR)
    ld = ImageDraw.Draw(light)
    for cx in (80, 222, 364, 506):  # 아치로 든 빛
        ld.polygon([(cx - 46, 223), (cx + 46, 223), (cx + 76, 312), (cx - 16, 312)], fill=(255, 244, 200, 70))
    img.alpha_composite(light)
    d = ImageDraw.Draw(img)
    # 빈 성촛대 받침: 붉은 천을 덮은 돌대, 먼지 위에 남은 둥근 자국
    d.ellipse((246, 268, 340, 284), fill=hexa("4a475c"))
    d.rectangle((262, 214, 314, 278), fill=INK)
    d.rectangle((264, 216, 312, 276), fill=hexa("928fa4"))
    d.rectangle((264, 216, 272, 276), fill=hexa("c4c2d0"))
    d.rectangle((302, 216, 312, 276), fill=hexa("686579"))
    d.polygon([(256, 206), (320, 206), (320, 240), (304, 246), (288, 238), (272, 246), (256, 240)], fill=INK)
    d.polygon([(258, 208), (318, 208), (318, 238), (304, 243), (288, 235), (272, 243), (258, 238)], fill=hexa("9c3040"))
    d.line((258, 237, 272, 242, 288, 234, 304, 242, 318, 237), fill=hexa("e8b848"), width=2)
    d.rectangle((258, 204, 318, 209), fill=hexa("c04a54"))
    d.ellipse((276, 203, 300, 209), fill=hexa("7a2434"))
    if name == "cloister_candle":  # 세 갈래 금촛대와 안 꺼지는 불
        for r_ in range(6):
            g = Image.new("RGBA", (W, H), CLEAR)
            ImageDraw.Draw(g).ellipse((288 - 70 + r_ * 11, 160 - 62 + r_ * 10, 288 + 70 - r_ * 11, 160 + 62 - r_ * 10), fill=(255, 214, 110, 22))
            img.alpha_composite(g)
        d = ImageDraw.Draw(img)
        for grow, col in ((2, "3a2410"), (0, "e0a83c")):
            d.rectangle((286 - grow, 168 - grow, 290 + grow, 204), fill=hexa(col))
            d.rectangle((276 - grow, 200 - grow, 300 + grow, 205), fill=hexa(col))
            d.rectangle((268 - grow, 184 - grow, 308 + grow, 187 + grow), fill=hexa(col))
            for x in (268, 305):
                d.rectangle((x - grow, 172 - grow, x + 3 + grow, 187), fill=hexa(col))
        d.line((286, 168, 286, 203), fill=hexa("ffe89a"))
        for x, y in ((269, 172), (288, 168), (306, 172)):
            d.rectangle((x - 4, y - 16, x + 4, y), fill=INK)
            d.rectangle((x - 2, y - 14, x + 2, y), fill=hexa("fff4dc"))
            d.polygon([(x - 4, y - 18), (x, y - 30), (x + 4, y - 18), (x, y - 14)], fill=hexa("ffb43c"))
            d.polygon([(x - 2, y - 18), (x, y - 25), (x + 2, y - 18), (x, y - 15)], fill=hexa("fff6c8"))
    save(img, name)


def ward() -> None:
    """수도원 병동의 낮: 흰 벽 · 높은 창 셋 · 줄지은 침대. 가운데 하나만 이불이 구겨져 있음"""
    img = Image.new("RGBA", (W, H), hexa("b8b2b4"))
    d = ImageDraw.Draw(img)
    rng = random.Random(7)
    d.rectangle((0, 0, W, 214), fill=hexa("c4bcb8"))
    for _ in range(220):  # 회벽 얼룩
        x, y = rng.randrange(W), rng.randrange(20, 200)
        d.line((x, y, x + rng.randint(4, 18), y), fill=hexa(rng.choice(("cec6c0", "bab1b0", "d4ccc4"))))
    for x in range(-10, W, 96):  # 들보
        d.rectangle((x, 0, x + 18, 24), fill=hexa("4c342c"))
        d.rectangle((x + 2, 0, x + 7, 22), fill=hexa("7a5642"))
    d.rectangle((0, 20, W, 30), fill=hexa("5c4034"))
    d.line((0, 20, W, 20), fill=hexa("8a6450"))
    d.rectangle((0, 178, W, 214), fill=hexa("7a5c4c"))  # 나무 굽도리
    d.rectangle((0, 176, W, 180), fill=hexa("a0785e"))
    for x in range(0, W, 24):
        d.line((x, 182, x, 214), fill=hexa("5c4034"))
    for cx in (112, 288, 464):  # 둥근머리 창
        d.pieslice((cx - 36, 40, cx + 36, 112), 180, 360, fill=hexa("5a4c50"))
        d.rectangle((cx - 36, 76, cx + 36, 152), fill=hexa("5a4c50"))
        d.pieslice((cx - 30, 46, cx + 30, 106), 180, 360, fill=hexa("dff0f2"))
        d.rectangle((cx - 30, 76, cx + 30, 148), fill=hexa("dff0f2"))
        d.rectangle((cx - 30, 118, cx + 30, 148), fill=hexa("b4d4b0"))
        d.rectangle((cx - 30, 134, cx + 30, 148), fill=hexa("8cb488"))
        for k in (-1, 0, 1):
            d.line((cx + k * 15, 48 if k == 0 else 54, cx + k * 15, 148), fill=hexa("5a4c50"), width=2)
        for y in (76, 100, 124):
            d.line((cx - 30, y, cx + 30, y), fill=hexa("5a4c50"), width=2)
        d.rectangle((cx - 42, 150, cx + 42, 157), fill=hexa("e6ded6"))
        d.rectangle((cx - 42, 156, cx + 42, 159), fill=hexa("8c7f80"))
    d.rectangle((196, 58, 204, 108), fill=hexa("6a4a3a"))  # 벽의 십자가
    d.rectangle((184, 70, 216, 78), fill=hexa("6a4a3a"))
    d.rectangle((0, 214, W, H), fill=hexa("8a6c58"))
    for i, y in enumerate((214, 226, 242, 262, 288)):  # 마루
        d.line((0, y, W, y), fill=hexa("664c40"), width=2)
        for x in range(-30 + i * 37, W, 118):
            d.line((x, y, x - 4, y + 14 + i * 4), fill=hexa("664c40"))
    beam = Image.new("RGBA", (W, H), CLEAR)
    bd = ImageDraw.Draw(beam)
    for cx in (112, 288, 464):  # 창빛
        bd.polygon([(cx - 30, 216), (cx + 30, 216), (cx + 88, 312), (cx + 6, 312)], fill=(255, 246, 206, 72))
        bd.polygon([(cx - 30, 60), (cx + 30, 60), (cx + 60, 214), (cx - 8, 214)], fill=(255, 250, 220, 30))
    img.alpha_composite(beam)
    d = ImageDraw.Draw(img)
    for cx in (40, 288, 536):  # 침대: 머리판 · 베개 · 이불. 양옆은 반듯하고 비었음
        used = cx == 288
        d.ellipse((cx - 62, 252, cx + 66, 268), fill=hexa("5c443a"))
        d.rectangle((cx - 52, 156, cx + 52, 256), fill=INK)
        d.rectangle((cx - 50, 158, cx + 50, 254), fill=hexa("7a5642"))
        d.rectangle((cx - 50, 158, cx + 50, 163), fill=hexa("a8805e"))
        d.rectangle((cx - 44, 182, cx + 44, 248), fill=hexa("f2ece2"))
        d.rectangle((cx - 28, 176, cx + 28, 192), fill=hexa("ffffff"))
        d.line((cx - 28, 192, cx + 28, 192), fill=hexa("c4b8c4"), width=2)
        col, lit, dim = ("9a80b0", "c9b2d6", "66507e") if used else ("8a94aa", "b4bccc", "5e6880")
        if used:
            d.polygon([(cx - 46, 212), (cx - 20, 200), (cx + 8, 208), (cx + 46, 198), (cx + 48, 262), (cx - 48, 262)], fill=hexa(col))
            d.line((cx - 46, 212, cx - 20, 200, cx + 8, 208, cx + 46, 198), fill=hexa(lit), width=3)
            for x0, x1 in ((-30, -36), (-6, -2), (22, 30)):
                d.line((cx + x0, 214, cx + x1, 258), fill=hexa(dim), width=2)
        else:
            d.rectangle((cx - 48, 200, cx + 48, 260), fill=hexa(col))
            d.rectangle((cx - 48, 200, cx + 48, 205), fill=hexa(lit))
            d.line((cx - 48, 230, cx + 48, 230), fill=hexa(dim))
        d.rectangle((cx - 52, 256, cx + 52, 264), fill=hexa("5c4034"))
    d.rectangle((356, 214, 392, 258), fill=INK)  # 곁탁자: 약병과 꽃
    d.rectangle((358, 216, 390, 256), fill=hexa("7a5642"))
    d.rectangle((354, 212, 394, 218), fill=hexa("a8805e"))
    d.rectangle((360, 198, 368, 212), fill=hexa("5a8a78"))
    d.rectangle((362, 194, 366, 198), fill=hexa("d8b890"))
    d.rectangle((376, 200, 386, 212), fill=hexa("dfe6ee"))
    for x, y, col in ((374, 190, "e87a8a"), (381, 185, "ffd75e"), (388, 191, "e87a8a")):
        d.line((x, y, 381, 202), fill=hexa("5a8a58"))
        d.ellipse((x - 3, y - 3, x + 3, y + 3), fill=hexa(col))
    save(img, "ward")


def fort_hall() -> None:
    """백야 요새, 백야등이 깨진 뒤: 은빛 방 · 흰 깃발 · 문이 떨어져 나간 큰 등틀 · 바닥에 튄 유리 · 지붕창으로 드는 차가운 빛. 불은 하나도 안 남음"""
    img = Image.new("RGBA", (W, H), hexa("2a3048"))
    d = ImageDraw.Draw(img)
    bricks(d, (0, 0, W, 214), 42, 17, [hexa(c) for c in ("4a5474", "445070", "525d7e", "3e4868")], hexa("262c44"), 9)
    for x in (70, 176, 400, 506):  # 기둥
        d.rectangle((x - 15, 0, x + 15, 214), fill=INK)
        for a, b, col in ((-13, -6, "c4cedc"), (-5, 6, "8a94b0"), (7, 13, "5a6488")):
            d.rectangle((x + a, 0, x + b, 210), fill=hexa(col))
        d.rectangle((x - 20, 196, x + 20, 214), fill=INK)
        d.rectangle((x - 18, 198, x + 18, 212), fill=hexa("aab4cc"))
        d.line((x - 18, 198, x + 18, 198), fill=hexa("eef3fb"))
    for x in (123, 453):  # 흰 깃발 (빈 등 문장)
        d.polygon([(x - 24, 0), (x + 24, 0), (x + 24, 128), (x, 150), (x - 24, 128)], fill=INK)
        d.polygon([(x - 22, 0), (x + 22, 0), (x + 22, 126), (x, 147), (x - 22, 126)], fill=hexa("e8eef8"))
        d.rectangle((x + 12, 0, x + 22, 126), fill=hexa("b4c2dc"))
        d.ellipse((x - 13, 50, x + 13, 76), outline=hexa("5a6890"), width=3)
        for i in range(8):
            a = i * math.tau / 8
            d.line((x + math.cos(a) * 16, 63 + math.sin(a) * 16, x + math.cos(a) * 21, 63 + math.sin(a) * 21), fill=hexa("5a6890"), width=2)
    d.rectangle((0, 214, W, H), fill=hexa("3a4260"))
    for i, y in enumerate((214, 224, 238, 256, 280, H)):  # 대리석 바닥
        d.line((0, y, W, y), fill=hexa("262c44"), width=2)
        for x in range(-40 + i * 23, W, 70 + i * 10):
            d.line((x, y, x + (x - 288) // 9, y + 14 + i * 5), fill=hexa("262c44"))
    d.polygon([(222, 214), (354, 214), (450, H), (126, H)], fill=hexa("aeb8d2"))  # 흰 융단
    d.polygon([(230, 214), (346, 214), (436, H), (140, H)], fill=hexa("d8e0ee"))
    # 큰 등틀: 창살이 휘고 문이 떨어짐. 안에는 작은 불씨 하나 남지 않음
    d.polygon([(226, 206), (350, 206), (362, 222), (214, 222)], fill=INK)
    d.rectangle((220, 204, 356, 218), fill=hexa("c4cedc"))
    d.rectangle((220, 204, 356, 207), fill=hexa("f6f9ff"))
    d.polygon([(238, 64), (288, 26), (338, 64)], fill=INK)
    d.polygon([(246, 62), (288, 31), (330, 62)], fill=hexa("dfe6f2"))
    d.polygon([(288, 31), (330, 62), (300, 62)], fill=hexa("8a94aa"))
    d.ellipse((279, 8, 297, 28), outline=hexa("c4cedc"), width=3)
    d.rectangle((238, 64, 338, 206), fill=INK)
    d.rectangle((246, 72, 330, 198), fill=hexa("141a30"))
    for x0, x1 in ((242, 242), (258, 250), (274, 284), (318, 326), (334, 334)):  # 휜 창살
        d.line((x0, 68, x1, 132, x0, 202), fill=hexa("e6ecf6" if x0 < 290 else "98a4c0"), width=4)
    for y in (66, 200):
        d.rectangle((238, y, 338, y + 5), fill=hexa("c4cedc"))
    rng = random.Random(13)
    for _ in range(46):  # 깨진 유리
        x, y, s = rng.randrange(206, 372), rng.randrange(216, 256), rng.randint(2, 6)
        d.polygon([(x, y), (x + s, y - s // 2), (x + s + 2, y + 2)], fill=hexa(rng.choice(("ffffff", "d0f0ff", "9cc4e8"))))
    shade = Image.new("RGBA", (W, H), CLEAR)  # 깊이: 벽 위와 양옆은 어둡게, 기둥과 등틀 뒤로 그림자
    sd = ImageDraw.Draw(shade)
    for k in range(9):
        sd.rectangle((0, k * 9, W, k * 9 + 8), fill=(8, 10, 26, 150 - k * 17))
        sd.rectangle((k * 11, 0, k * 11 + 10, H), fill=(8, 10, 26, 128 - k * 14))
        sd.rectangle((W - k * 11 - 10, 0, W - k * 11, H), fill=(8, 10, 26, 128 - k * 14))
    for x in (70, 176, 400, 506):
        sd.polygon([(x + 16, 0), (x + 34, 0), (x + 34, 214), (x + 16, 214)], fill=(8, 10, 26, 110))
        sd.polygon([(x - 18, 214), (x + 20, 214), (x + 62 + (x - 288) // 6, 262), (x + 18 + (x - 288) // 6, 262)], fill=(8, 10, 26, 120))
    sd.rectangle((340, 40, 364, 206), fill=(8, 10, 26, 120))
    sd.polygon([(214, 222), (362, 222), (420, 262), (262, 262)], fill=(20, 24, 54, 110))
    sd.rectangle((0, 214, W, 221), fill=(8, 10, 26, 120))
    img.alpha_composite(shade)
    moon = Image.new("RGBA", (W, H), CLEAR)  # 깨진 지붕창으로 드는 차가운 빛 한 줄기
    ImageDraw.Draw(moon).polygon([(330, 0), (388, 0), (300, 300), (176, 300)], fill=(196, 220, 255, 34))
    ImageDraw.Draw(moon).polygon([(346, 0), (372, 0), (262, 292), (206, 292)], fill=(220, 236, 255, 34))
    img.alpha_composite(moon)
    d = ImageDraw.Draw(img)
    d.polygon([(356, 210), (404, 236), (398, 250), (344, 226)], fill=INK)  # 떨어져 나간 등틀의 문
    d.line((352, 214, 400, 240), fill=hexa("c4cedc"), width=3)
    d.line((350, 222, 394, 246), fill=hexa("8a94aa"), width=2)
    for k in range(4):
        d.line((360 + k * 11, 216 + k * 6, 354 + k * 11, 226 + k * 6), fill=hexa("aab4cc"), width=2)
    for _ in range(70):  # 융단 앞까지 튄 유리: 멀수록 작게, 앞쪽은 크게
        y = rng.randrange(222, 318)
        s = 2 + (y - 214) // 14 + rng.randint(0, 3)
        x = 288 + rng.randint(-(y - 130), y - 130)
        d.polygon([(x + 1, y + 2), (x + s + 2, y - s // 3 + 2), (x + s + 3, y + 4)], fill=(14, 16, 34, 255))
        d.polygon([(x, y), (x + s, y - s // 2), (x + s + 2, y + 2)], fill=hexa(rng.choice(("f6fbff", "c8e6fa", "8fb4d8", "6f90bc"))))
        d.line((x, y, x + s, y - s // 2), fill=hexa("ffffff"))
    for x0, y0, pts in ((150, 92, ((0, 0), (12, 16), (6, 30), (20, 48))), (432, 150, ((0, 0), (-10, 14), (-4, 28), (-16, 40)))):  # 벽의 금
        for a, b in zip(pts, pts[1:]):
            d.line((x0 + a[0], y0 + a[1], x0 + b[0], y0 + b[1]), fill=hexa("1c2138"), width=2)
    save(img, "fort_hall")


def dusk(h: str) -> str:
    """낮 색 → 새벽 색"""
    return "%02x%02x%02x" % tuple(int(int(h[i:i + 2], 16) * k) for i, k in ((0, .5), (2, .48), (4, .72)))


def kale(name: str) -> None:
    """케일 성읍의 골목: 나란한 문 셋. kale_day = 낮 · kale_dawn = 해 뜨기 전, 문 앞마다 작은 등"""
    day = name == "kale_day"
    img = Image.new("RGBA", (W, H), CLEAR)
    sky(img, "7fb2da" if day else "3a3f74", "e4eeea" if day else "e0a49a", 120, 16)
    d = ImageDraw.Draw(img)
    far = ("9aa4b4", "8a94a6", "7c8698") if day else ("545a84", "4a5078", "42486e")
    d.rectangle((0, 58, W, 130), fill=hexa(far[1]))  # 성읍의 바깥 성벽과 남작의 성
    for x in range(0, W, 22):
        d.rectangle((x, 50, x + 12, 60), fill=hexa(far[1]))
    for x, y, w in ((386, 8, 44), (446, 24, 34), (350, 30, 30)):
        d.rectangle((x, y, x + w, 130), fill=hexa(far[2]))
        for k in range(x, x + w, 11):
            d.rectangle((k, y - 6, k + 6, y), fill=hexa(far[2]))
    d.rectangle((0, 128, W, H), fill=hexa("5a5868" if day else "26243c"))  # 집 사이의 골목
    for i, x in enumerate((-22, 184, 390)):  # 집 셋
        wall, dim, lit = (("e4d4b4", "c4ac88", "f6ecd4"), ("d0c4c8", "aa9ea8", "e8e0e2"), ("d8c49c", "b49c74", "f0e2c0"))[i]
        if not day:
            wall, dim, lit = (dusk(c) for c in (wall, dim, lit))
        roof = (("a8503e", "7c3430", "c87052"), ("5a7a8c", "3e5868", "7c9cac"), ("8c5a78", "643e58", "ac7a98"))[i]
        if not day:
            roof = tuple(dusk(c) for c in roof)
        d.rectangle((x - 2, 86, x + 196, 252), fill=INK)
        d.rectangle((x, 88, x + 194, 250), fill=hexa(wall))
        d.rectangle((x + 176, 88, x + 194, 250), fill=hexa(dim))
        d.line((x + 1, 88, x + 1, 250), fill=hexa(lit), width=2)
        d.polygon([(x - 14, 92), (x + 18, 34), (x + 178, 34), (x + 210, 92)], fill=INK)
        d.polygon([(x - 9, 89), (x + 20, 37), (x + 176, 37), (x + 205, 89)], fill=hexa(roof[0]))
        for r in range(4):
            yy = 42 + r * 12
            for k in range(x + 12 - r * 6, x + 184 + r * 6, 16):
                d.arc((k, yy - 6, k + 16, yy + 8), 20, 160, fill=hexa(roof[1]), width=2)
        d.line((x + 20, 38, x + 176, 38), fill=hexa(roof[2]), width=2)
        beam = "5c3c30" if day else "2e2034"
        for a, b in (((x, 96), (x + 194, 96)), ((x + 62, 96), (x + 62, 250)), ((x + 132, 96), (x + 132, 250)), ((x, 150), (x + 62, 150)), ((x + 132, 150), (x + 194, 150))):
            d.line((*a, *b), fill=hexa(beam), width=6)
        for k in (x + 14, x + 146):  # 닫힌 창
            d.rectangle((k, 106, k + 34, 138), fill=INK)
            d.rectangle((k + 2, 108, k + 32, 136), fill=hexa("7ca0b0" if day else "343a5c"))
            d.line((k + 17, 108, k + 17, 136), fill=INK, width=2)
            d.line((k + 2, 122, k + 32, 122), fill=INK, width=2)
        d.rectangle((x + 70, 150, x + 126, 252), fill=INK)  # 문
        d.pieslice((x + 70, 124, x + 126, 178), 180, 360, fill=INK)
        door = ("8a5236", "3f6a5c", "6a4a7a")[i] if day else ("46293a", "22364a", "36284e")[i]
        d.pieslice((x + 74, 128, x + 122, 176), 180, 360, fill=hexa(door))
        d.rectangle((x + 74, 152, x + 122, 250), fill=hexa(door))
        for k in range(x + 84, x + 122, 10):
            d.line((k, 134, k, 250), fill=hexa(beam), width=1)
        d.ellipse((x + 112, 200, x + 117, 205), fill=hexa("ffd76b"))
        d.rectangle((x + 62, 248, x + 134, 258), fill=INK)
        d.rectangle((x + 64, 250, x + 132, 256), fill=hexa("b8b4bc" if day else "5c5a78"))
    d = ImageDraw.Draw(img)
    d.rectangle((0, 256, W, H), fill=hexa("a89c8c" if day else "4a4866"))
    rng = random.Random(17)
    for y in range(258, H, 11):  # 돌길
        for x in range(-20 + (y * 7) % 23, W, 27):
            w = 22 + rng.randint(-3, 3)
            col = rng.choice(("b8ac9a", "988c7e", "c4b8a6", "a09484") if day else ("545274", "42405e", "5e5c80", "4c4a6a"))
            d.rounded_rectangle((x, y, x + w, y + 8), 3, fill=hexa(col))
            d.line((x + 3, y, x + w - 4, y), fill=hexa("d8ccba" if day else "6e6c92"))
    if not day:  # 문 앞의 작은 등
        for x in (106, 312, 518):
            for k in range(6):
                g = Image.new("RGBA", (W, H), CLEAR)
                r = 54 - k * 8
                ImageDraw.Draw(g).ellipse((x - r, 240 - r, x + r, 240 + r), fill=(255, 196, 96, 15))
                img.alpha_composite(g)
            d = ImageDraw.Draw(img)
            d.polygon([(x - 8, 234), (x, 226), (x + 8, 234)], fill=INK)
            d.rectangle((x - 8, 234, x + 8, 254), fill=INK)
            d.rectangle((x - 6, 236, x + 6, 251), fill=hexa("ffc24a"))
            d.rectangle((x - 2, 239, x + 2, 249), fill=hexa("fffbe0"))
            d.arc((x - 5, 218, x + 5, 230), 180, 360, fill=hexa("c08a3e"), width=2)
    else:
        for x in (60, 260, 470):  # 화분
            d.rectangle((x, 238, x + 16, 256), fill=INK)
            d.rectangle((x + 2, 240, x + 14, 254), fill=hexa("b8683e"))
            d.ellipse((x - 4, 224, x + 20, 242), fill=hexa("5a8a50"))
            d.ellipse((x + 2, 226, x + 8, 232), fill=hexa("e87a8a"))
    save(img, name)


def main() -> None:
    gate_stone()
    gate_home()
    gate_home("gate_day")
    gate_home("gate_dawn")
    cloister()
    cloister("cloister_candle")
    ward()
    fort_hall()
    kale("kale_day")
    kale("kale_dawn")
    gate_arrive()
    march()
    archive()
    hall()


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""이야기 장면 도트 그림: assets/pixel/story/*.png (모두 576×324 칸, 기본 창 1152×648에서 한 칸 = 2픽셀)

실행: 저장소 맨 위에서 python tools/make_story_art.py   (Pillow 필요, 씨앗 고정이라 매번 같은 그림)
식당 · 등 · 그림자 · 초상은 Aseprite로 그림 (art/source/story_art/src의 supper · shadow · gate_lamp · mask .lua).
여기서는 1막 끝 배경 다섯 장만: gate_stone 남작의 성문 · hall 남작의 방 · gate_home 잿불 마을 문 · gate_arrive 7년 뒤 처음 닿은 같은 문 · march 은빛 행렬 · archive 수도 기록청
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


def gate_home() -> None:
    """잿불 마을 문: 나무 문틀 너머로 우리 집과 지붕들. 등은 게임에서 가운데 들보에 걸림 (288, 58)"""
    img = Image.new("RGBA", (W, H), CLEAR)
    sky(img, "100c22", "33244c", 214)
    stars(img, 90, 150, 4)
    d = ImageDraw.Draw(img)
    d.ellipse((42, 48, 92, 98), fill=hexa("c43a4e"))
    d.ellipse((52, 58, 64, 68), fill=hexa("9c2a42"))
    d.ellipse((68, 74, 82, 87), fill=hexa("9c2a42"))
    pines(d, 214, (40, 74), "171230", 3)
    pines(d, 226, (24, 46), "0f0c20", 9, 11)
    d.rectangle((0, 214, W, H), fill=hexa("171a2a"))
    rng = random.Random(2)
    for _ in range(260):
        x, y = rng.randrange(W), rng.randrange(216, 300)
        d.line((x, y, x + rng.randint(1, 5), y), fill=hexa(rng.choice(("1e2434", "12141f", "232a3c"))))
    d.polygon([(262, 214), (314, 214), (420, H), (156, H)], fill=hexa("2a2230"))
    for _ in range(120):
        y = rng.randrange(216, 300)
        half = 26 + (y - 214) * 1.0
        x = 288 + rng.uniform(-half, half)
        d.line((x, y, x + rng.randint(3, 9), y), fill=hexa(rng.choice(("352b39", "211a27"))))
    def put(name: str, x: int, foot: int) -> None:
        b = Image.open(PIXEL / f"td/buildings/{name}.png").convert("RGBA")
        img.alpha_composite(night(b), (x - b.width // 2, foot - b.height))
        light = PIXEL / f"td/lights/{name}.png"
        if light.exists():
            img.alpha_composite(Image.open(light).convert("RGBA").resize(b.size, 0), (x - b.width // 2, foot - b.height))
    for name, x, foot in HOUSES:
        if (PIXEL / f"td/buildings/{name}.png").exists():
            put(name, x, foot)
    d = ImageDraw.Draw(img)
    wood = [hexa(c) for c in ("6b4636", "4c3029", "33201f", "1d1218")]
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
    save(img, "gate_home")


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


def main() -> None:
    gate_stone()
    gate_home()
    gate_arrive()
    march()
    archive()
    hall()


if __name__ == "__main__":
    main()

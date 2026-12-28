#!/usr/bin/env python3
"""이야기 장면 도트 그림: assets/pixel/story/*.png (모두 576×324 칸, 기본 창 1152×648에서 한 칸 = 2픽셀)

실행: 저장소 맨 위에서 python tools/make_story_art.py   (Pillow 필요, 씨앗 고정이라 매번 같은 그림)
- supper.png        식당 (7일 식탁 · 12일 저녁). art/source/story_art 의 dinner_* 시안을 좌우로 뒤집고 창을 가운데로 옮김 → 화덕이 왼쪽, 미라벨의 그림자가 오른쪽 벽에 짐
- supper_fire · supper_candle  불 (가로 한 줄 8장)      - shadow.png  벽에 진 본모습 그림자 (날개, 4장)
- lamp_<부품>.png   성문 등 작은 것 (96×112) · lampbig_<부품>.png  큰 것 (208×244)
- cellar.png · oath_lamp.png  지하 · 서약의 등          - gate_stone · gate_home · march · archive · hall  1막 끝 배경
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "art/source/story_art"
PIXEL = ROOT / "assets/pixel"
OUT = PIXEL / "story"
W, H = 576, 324
CLEAR = (0, 0, 0, 0)
INK = (14, 10, 20, 255)


def src(name: str) -> Image.Image:
    return Image.open(SRC / f"{name}.png").convert("RGBA")


def frame(sheet: Image.Image, width: int, i: int) -> Image.Image:
    return sheet.crop((width * i, 0, width * (i + 1), sheet.height))


def flip(img: Image.Image) -> Image.Image:
    return img.transpose(Image.Transpose.FLIP_LEFT_RIGHT)


def save(img: Image.Image, name: str) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    img.save(OUT / f"{name}.png", optimize=True)


def hexa(h: str, a: int = 255) -> tuple:
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (a,)


# ── 식당 ──────────────────────────────────────────────

def supper() -> None:
    room = src("dinner_room")
    room.alpha_composite(frame(src("dinner_dusk_sheet"), 94, 5), (124, 52))
    window = room.crop((124, 50, 218, 150))
    wall = room.crop((14, 50, 84, 150))
    for x in range(124, 218, 70):  # 창이 있던 자리 = 옆 벽
        part = wall if (x - 124) % 140 == 0 else flip(wall)
        room.paste(part.crop((0, 0, min(70, 218 - x), 100)), (x, 50))
    room = flip(room)
    room.paste(flip(window), (241, 50))
    chandelier(room)
    room.alpha_composite(flip(src("dinner_table")))
    dishes = flip(src("dinner_dishes"))
    room.alpha_composite(dishes)
    save(room, "supper")
    save(src("dinner_candle_sheet"), "supper_candle")
    fire = src("dinner_fire_sheet")
    out = Image.new("RGBA", fire.size, CLEAR)
    for i in range(8):
        out.paste(flip(frame(fire, 64, i)), (64 * i, 0))
    save(out, "supper_fire")


def chandelier(img: Image.Image) -> None:
    """들보에 매단 쇠 등걸이 + 초 여섯 (불은 게임에서 supper_candle로)"""
    d = ImageDraw.Draw(img)
    iron, lit, dark = hexa("2c2433"), hexa("6d5a5c"), hexa("120d18")
    for x in (288,):
        for y in range(0, 26, 4):
            d.rectangle((x - 1, y, x + 1, y + 2), fill=lit if y % 8 else iron)
    d.line((288, 24, 236, 40), fill=dark, width=3)
    d.line((288, 24, 340, 40), fill=dark, width=3)
    d.line((288, 24, 236, 40), fill=iron)
    d.line((288, 24, 340, 40), fill=lit)
    d.ellipse((228, 36, 348, 50), outline=dark, width=4)
    d.ellipse((229, 37, 347, 49), outline=iron, width=2)
    d.arc((229, 37, 347, 49), 20, 160, fill=lit)
    for x, y in CHANDELIER:
        d.rectangle((x - 3, y + 8, x + 3, y + 10), fill=dark)
        d.rectangle((x - 2, y + 1, x + 1, y + 8), fill=hexa("d9c39a"))
        d.line((x + 1, y + 1, x + 1, y + 8), fill=hexa("9a7a5c"))
        d.point((x, y), fill=INK)


CHANDELIER = [(236, 32), (262, 38), (288, 40), (314, 38), (340, 32)]


# ── 벽에 진 그림자 ────────────────────────────────────

def shadow() -> None:
    """초상과 같은 머리 모양 (뾰족 귀 · 삐친 머리)에 날개만 더 달림. 4장 = 날개가 천천히 접혔다 펴짐"""
    w, h = 248, 236
    sheet = Image.new("RGBA", (w * 4, h), CLEAR)
    for n in range(4):
        up = math.sin(n / 4 * math.tau) * 6
        im = Image.new("L", (w, h), 0)
        d = ImageDraw.Draw(im)
        cx = w // 2
        # 몸 · 머리칼 · 귀 · 삐친 머리
        d.polygon([(cx - 26, 92), (cx + 26, 92), (cx + 40, 150), (cx + 52, h), (cx - 52, h), (cx - 40, 150)], fill=255)
        d.ellipse((cx - 31, 50, cx + 31, 116), fill=255)
        for s in (-1, 1):
            d.polygon([(cx + s * 26, 78), (cx + s * 44, 66), (cx + s * 29, 94)], fill=255)
            d.polygon([(cx + s * 8, 56), (cx + s * 20, 30 + int(up / 3)), (cx + s * 23, 62)], fill=255)  # 뿔
            # 날개: 어깨 → 팔목 → 끝, 아래는 박쥐처럼 패임
            sh, wrist = (cx + s * 20, 128), (cx + s * 74, int(26 - up))
            tips = [(cx + s * 122, int(64 - up * 1.6)), (cx + s * 112, int(120 - up)), (cx + s * 84, int(160 - up * .6)), (cx + s * 46, 182)]
            d.polygon([sh, (cx + s * 46, 76), wrist, tips[0], tips[1], tips[2], tips[3]], fill=255)
            for a, b in zip(tips, tips[1:]):  # 끝과 끝 사이를 파냄
                mx, my = (a[0] + b[0]) / 2 + s * 7, (a[1] + b[1]) / 2 + 7
                r = math.dist(a, b) / 2 * .92
                d.ellipse((mx - r, my - r, mx + r, my + r), fill=0)
            d.polygon([wrist, (wrist[0] - s * 7, wrist[1] - 14), (wrist[0] + s * 6, wrist[1] + 8)], fill=255)
            for t in tips[:3]:  # 날개 뼈
                d.line([wrist, t], fill=255, width=4)
            d.polygon([sh, (cx + s * 46, 76), wrist, (wrist[0] + s * 3, wrist[1] + 12), (cx + s * 40, 150)], fill=255)
        d.polygon([(cx - 26, 92), (cx + 26, 92), (cx + 40, 150), (cx + 52, h), (cx - 52, h), (cx - 40, 150)], fill=255)
        im = im.resize((w // 2, h // 2), Image.Resampling.NEAREST).resize((w, h), Image.Resampling.NEAREST)
        out = Image.new("RGBA", (w, h), CLEAR)
        px, mp = out.load(), im.load()
        for y in range(h):
            for x in range(w):
                if mp[x, y] > 127:
                    edge = any(not (0 <= x + a < w and 0 <= y + b < h) or mp[x + a, y + b] <= 127 for a, b in ((2, 0), (-2, 0), (0, 2), (0, -2)))
                    px[x, y] = (16, 6, 20, 130 if edge else 205)
        sheet.paste(out, (w * n, 0))
    save(sheet, "shadow")


# ── 성문 등 ───────────────────────────────────────────

IRON = [hexa(c) for c in ("a49bb8", "6f6786", "453f58", "2a2538")]


def lamp(prefix: str, s: float) -> None:
    """등 하나를 부품으로: body · scratch · moon · glass_gold · glass_red · flame_gold · flame_red (불은 6장)"""
    w, h = (96, 112) if s == 1 else (208, 244)
    cx = w // 2

    def p(*pts) -> list:
        return [(cx + round(x * s), round(y * s)) for x, y in pts]

    def new() -> tuple:
        im = Image.new("RGBA", (w, h), CLEAR)
        return im, ImageDraw.Draw(im)

    glass = [(-19, 34), (19, 34), (23, 82), (-23, 82)]
    # 몸통
    im, d = new()
    t = max(1, round(s))
    x0, y0 = p((-9, 1))[0]
    x1, y1 = p((9, 19))[0]
    for grow, col in ((t, INK), (0, IRON[2])):  # 고리
        d.ellipse((x0 - grow, y0 - grow + t, x1 + grow, y1 + grow), outline=col, width=round(3 * s) + grow * 2)
    d.arc((x0, y0 + t, x1, y1), 180, 270, fill=IRON[0], width=t)
    hood = [(-7, 16), (7, 16), (13, 23), (28, 32), (30, 37), (-30, 37), (-28, 32), (-13, 23)]
    d.polygon(p(*[(x * 1.05, y + (1 if y > 20 else -1)) for x, y in hood]), fill=INK)
    d.polygon(p(*hood), fill=IRON[1])
    d.polygon(p((3, 16), (7, 16), (13, 23), (28, 32), (30, 37), (10, 37)), fill=IRON[2])
    d.polygon(p((-7, 16), (-3, 16), (-12, 30), (-24, 32), (-13, 23)), fill=IRON[0])
    d.line(p((-29, 36), (29, 36)), fill=IRON[3], width=t)
    d.polygon(p(*[(x * 1.06, y) for x, y in glass]), fill=INK)
    d.polygon(p(*glass), fill=hexa("1d1a2a"))
    d.polygon(p((-17, 36), (-9, 36), (-13, 80), (-21, 80)), fill=hexa("2c2a40"))
    d.line(p((-14, 38), (-17, 70)), fill=hexa("55527a"), width=t)
    # 심지 받침
    d.rectangle((*p((-6, 76))[0], *p((6, 82))[0]), fill=IRON[3])
    d.rectangle((*p((-1, 70))[0], *p((1, 77))[0]), fill=hexa("c9b48c"))
    base = [(-27, 82), (27, 82), (32, 89), (32, 98), (24, 106), (-24, 106), (-32, 98), (-32, 89)]
    d.polygon(p(*[(x * 1.05, y + (1 if y > 90 else -1)) for x, y in base]), fill=INK)
    d.polygon(p(*base), fill=IRON[1])
    d.polygon(p((-27, 82), (27, 82), (31, 88), (-31, 88)), fill=IRON[0])
    d.polygon(p((18, 88), (32, 89), (32, 98), (24, 106), (14, 106)), fill=IRON[2])
    d.line(p((-30, 98), (24, 105)), fill=IRON[2], width=t)
    save(im, f"{prefix}_body")
    # 앞 살 (유리 위에 다시 그림)
    im, d = new()
    for a, b in (((-20, 34), (-24, 82)), ((20, 34), (24, 82)), ((-7, 34), (-8, 82)), ((7, 34), (8, 82))):
        d.line(p(a, b), fill=INK, width=round(4 * s))
        d.line(p(a, b), fill=IRON[2], width=round(2 * s))
        d.line([(x - t, y) for x, y in p(a, b)], fill=IRON[0] if a[0] < 0 else IRON[1], width=t)
    d.line(p((-22, 58), (22, 58)), fill=INK, width=round(3 * s))
    d.line(p((-22, 58), (22, 58)), fill=IRON[1], width=t)
    save(im, f"{prefix}_bars")
    # 문장 자리: 둥근 판
    cxy = (0, 95)

    def disk(d, r, col) -> None:
        x, y = p(cxy)[0]
        q = round(r * s)
        d.ellipse((x - q, y - q, x + q, y + q), fill=col)

    im, d = new()
    disk(d, 13, INK)
    disk(d, 12, IRON[0])
    disk(d, 10.5, hexa("17121f"))
    disk(d, 8.6, hexa("d8243c"))
    x, y = p((-2.6, 92.6))[0]
    q = round(6.8 * s)
    d.ellipse((x - q + round(6 * s), y - q, x + q + round(6 * s), y + q), fill=hexa("17121f"))
    x, y = p(cxy)[0]
    d.arc((x - round(8.6 * s), y - round(8.6 * s), x + round(8.6 * s), y + round(8.6 * s)), 130, 250, fill=hexa("ff8a7a"), width=t)
    save(im, f"{prefix}_moon")
    im, d = new()
    disk(d, 13, INK)
    disk(d, 12, IRON[0])
    disk(d, 10.5, IRON[2])
    rng = random.Random(3)
    for i in range(9 if s == 1 else 17):  # 칼로 긁은 자국
        n = i / (8 if s == 1 else 16)
        ax, ay = -10 + n * 15 + rng.uniform(-1, 1), 85.5 + rng.uniform(0, 3)
        d.line(p((ax, ay + 1), (ax + 7, ay + 17)), fill=IRON[3], width=t)
        d.line(p((ax, ay), (ax + 7, ay + 16)), fill=hexa("d9d3e6") if i % 2 else IRON[0], width=t)
    save(im, f"{prefix}_scratch")
    # 켜진 유리
    for name, cols in (("gold", ("7a4a22", "c98a34", "ffd98a")), ("red", ("5c1226", "c42a42", "ff9a86"))):
        im, d = new()
        d.polygon(p(*glass), fill=hexa(cols[0]))
        for r, col in ((20, cols[1]), (13, cols[2])):
            m = Image.new("L", (w, h), 0)
            md = ImageDraw.Draw(m)
            md.polygon(p(*glass), fill=255)
            e = Image.new("L", (w, h), 0)
            ImageDraw.Draw(e).ellipse((*p((-r, 62 - r * 1.2))[0], *p((r, 62 + r * 1.2))[0]), fill=255)
            both = Image.composite(e, Image.new("L", (w, h), 0), m)
            im.paste(Image.new("RGBA", (w, h), hexa(col)), (0, 0), both)
        save(im, f"{prefix}_glass_{name}")
        sheet = Image.new("RGBA", (w * 6, h), CLEAR)
        for n in range(6):
            im, d = new()
            sway = 0 if name == "gold" else (0, 2, 3, 1, -2, -3)[n]
            tall = 0 if name == "gold" else (0, 2, -1, 3, 0, -2)[n]
            outer = {"gold": "ffb43c", "red": "ff4a4e"}[name]
            for k, col in ((1.0, outer), (.66, "ffd9a0"), (.36, "fffbe8")):
                top = 76 - (30 + tall) * k
                d.polygon(p((-9 * k, 76), (-10 * k, 76 - 12 * k), (sway * k * .6 - 3 * k, 76 - 20 * k), (sway * k, top), (6 * k + sway * k * .3, 76 - 19 * k), (10 * k, 76 - 10 * k), (8 * k, 76)), fill=hexa(col))
            sheet.paste(im, (w * n, 0))
        save(sheet, f"{prefix}_flame_{name}")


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
    d.ellipse((96, 34, 140, 78), fill=hexa("c43a4e"))
    d.ellipse((104, 42, 114, 50), fill=hexa("9c2a42"))
    d.ellipse((118, 56, 130, 67), fill=hexa("9c2a42"))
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
    d.rectangle((286, 46, 290, 58), fill=IRON[1])
    save(img, "gate_home")


HOUSES = [("house2", 60, 236), ("house", 60, 236), ("canteen", 520, 240), ("castle", 288, 238)]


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
    d.polygon(pts + [(W, 150), (W, 200)], fill=hexa("5a5878"))
    for (ax, ay), (bx, by) in zip(pts, pts[1:]):
        if ay < 130:
            d.polygon([(ax, ay), (ax - 9, ay + 13), (ax - 2, ay + 10), (ax + 5, ay + 15), (ax + 11, ay + 13)], fill=hexa("c8cce0"))
    for x, h in ((410, 60), (428, 84), (446, 70), (464, 96), (484, 66), (500, 50)):  # 수도의 첨탑
        d.rectangle((x, 178 - h, x + 12, 190), fill=hexa("34304e"))
        d.polygon([(x - 2, 178 - h), (x + 14, 178 - h), (x + 6, 158 - h)], fill=hexa("292540"))
        d.rectangle((x + 5, 186 - h, x + 6, 190 - h), fill=hexa("ffd27a"))
    hill = [(0, 236), (90, 222), (200, 208), (320, 196), (430, 186), (W, 180), (W, H), (0, H)]
    d.polygon(hill, fill=hexa("c3cbe0"))
    d.line(hill[:6], fill=hexa("f0f3fb"), width=3)
    for _ in range(170):
        x, y = rng.randrange(W), rng.randrange(212, 320)
        if y > 236 - x * .1 + 6:
            d.line((x, y, x + rng.randint(4, 18), y), fill=hexa(rng.choice(("aab4d0", "d9dfee", "97a1c2"))))
    n = 17
    for i in range(n):  # 뒤에서 앞으로 커지며 다가오는 줄
        k = i / (n - 1)
        x = 520 - k * 440
        y = 190 + k * 58
        s = .55 + k * 1.05
        knight(d, x, y, s, lantern=i % 4 == 2, banner=i in (5, 11), lead=i == n - 1)
    pines(d, 334, (60, 104), "141627", 12, 30)
    save(img, "march")


def knight(d: ImageDraw.ImageDraw, x: float, y: float, s: float, lantern: bool, banner: bool, lead: bool) -> None:
    def r(a, b, c, e, col):
        d.rectangle((round(x + a * s), round(y + b * s), round(x + c * s), round(y + e * s)), fill=hexa(col))
    r(-13, 0, 15, 2, "8f9abc")
    r(-9, -10, -6, 0, "1d2036"); r(5, -10, 8, 0, "1d2036")          # 말 다리
    r(-12, -20, 9, -9, "2b2f4a"); r(-17, -30, -10, -16, "2b2f4a"); r(-21, -29, -15, -24, "2b2f4a")
    r(-11, -20, 8, -13, "8a93b4"); r(-11, -20, 8, -19, "d5dcee")
    r(-4, -38, 5, -19, "aab4d0"); r(-4, -38, -2, -19, "eef2fb"); r(3, -36, 5, -19, "6d769a")
    r(-3, -47, 4, -38, "c6cee2"); r(-3, -47, -1, -39, "f6f8fd"); r(-3, -43, 1, -42, "23263c")
    if lead:
        r(-1, -53, 2, -47, "d8243c"); r(4, -36, 9, -14, "7a1c30")
    r(-8, -66 if banner or lead else -58, -7, -18, "e4e8f4")
    if banner:
        r(-7, -66, 8, -48, "e9edf8"); r(-2, -62, 3, -52, "8a93b4")
    if lantern:
        r(-14, -40, -11, -35, "ffd27a"); r(-15, -41, -10, -41, "4a4664")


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
    # 기사단장: 등을 보인 은빛 갑옷
    d.polygon([(222, 262), (232, 186), (262, 166), (314, 166), (344, 186), (354, 262)], fill=INK)
    d.polygon([(226, 262), (236, 188), (264, 169), (312, 169), (340, 188), (350, 262)], fill=hexa("7a7f9e"))
    d.polygon([(312, 169), (340, 188), (350, 262), (318, 262)], fill=hexa("c8b49a"))
    d.polygon([(262, 170), (314, 170), (326, 262), (250, 262)], fill=hexa("3a4270"))
    d.polygon([(300, 170), (314, 170), (326, 262), (308, 262)], fill=hexa("56609a"))
    for x0, x1, c in ((226, 262, "a9aec8"), (314, 350, "ecd8b4")):
        d.ellipse((x0, 172, x1, 206), fill=INK)
        d.ellipse((x0 + 2, 174, x1 - 2, 204), fill=hexa(c))
        d.arc((x0 + 5, 178, x1 - 5, 210), 180, 360, fill=hexa("5a5f80"), width=2)
    d.ellipse((264, 122, 312, 174), fill=INK)
    d.ellipse((266, 124, 310, 172), fill=hexa("b9a377"))
    d.pieslice((266, 124, 310, 172), 300, 80, fill=hexa("f0d79a"))
    for x in (274, 282, 290, 298):
        d.line((x, 128, x - 3, 168), fill=hexa("8a7450"))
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
    supper()
    shadow()
    lamp("lamp", 1)
    lamp("lampbig", 2.2)
    save(src("cellar_bg"), "cellar")
    save(src("oath_lamp_sheet"), "oath_lamp")
    gate_stone()
    gate_home()
    march()
    archive()
    hall()


if __name__ == "__main__":
    main()

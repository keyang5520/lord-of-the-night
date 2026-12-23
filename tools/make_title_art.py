#!/usr/bin/env python3
"""타이틀 화면 도트 그림 (C-212): assets/pixel/title/*.png

실행: python tools/make_title_art.py [Galmuri11-Bold.ttf 경로]
- manor.png        폐허 저택. 게임의 castle.png를 헐어서 만듦 (오른쪽 탑 무너짐 · 지붕 구멍 · 덩굴 · 꺼진 창)
- manor_light.png  밤에만 켜지는 창 불빛 (남아 있는 창만)
- parasol.png      낮에 세바스가 받쳐 드는 양산 · bgm_on / bgm_off.png 소리 표시
- logo.png         제목 글자. 글꼴 경로를 줄 때만 다시 만듦 (Galmuri, OFL: 글꼴 파일은 저장소에 안 넣고 그림만)
Pillow 필요. 무작위 씨앗 고정이라 매번 같은 그림.
"""
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

PIXEL = Path(__file__).resolve().parent.parent / "assets" / "pixel"
OUT = PIXEL / "title"
CLEAR = (0, 0, 0, 0)
LINE = (27, 16, 32, 255)
STONE = [(185, 178, 200, 255), (156, 149, 174, 255), (129, 122, 148, 255), (93, 86, 112, 255)]
DARK = (42, 34, 54, 255)
IVY = [(28, 85, 70, 255), (47, 138, 76, 255), (92, 190, 84, 255)]
GLASS = [(58, 56, 82, 255), (74, 74, 104, 255)]


def manor() -> None:
    rng = random.Random(7)
    img = Image.open(PIXEL / "td/buildings/castle.png").convert("RGBA")
    light = Image.open(PIXEL / "td/lights/castle.png").convert("RGBA")
    px, lit = img.load(), light.load()
    w, h = img.size

    # 창 끄기: 불빛 자리를 어두운 유리로
    for y in range(h):
        for x in range(w):
            if lit[x, y][3] > 0:
                px[x, y] = GLASS[1] if (x + y) % 7 < 2 else GLASS[0]
    # 오른쪽 탑: 고깔 지붕이 없고 위가 들쭉날쭉
    top = {}
    level = 58
    for x in range(88, w):
        if (x - 88) % 5 == 0:
            level = 50 + (x - 88) // 3 + rng.choice([-5, -2, 0, 3, 6])
        top[x] = level
    for x in range(88, w):
        for y in range(0, top[x]):
            if x < 92 and y >= 44:  # 가운데 지붕 끝은 남김
                continue
            px[x, y] = CLEAR
        for y in range(44, 62):
            if x >= 125:
                px[x, y] = CLEAR
        if 92 <= x < 125:
            y = top[x]
            px[x, y] = LINE
            px[x, y + 1] = STONE[0]
            px[x, y + 2] = STONE[1]
        for y in range(h):
            if y < top[x] + 3:
                lit[x, y] = CLEAR
    # 탑 윗창은 깨져서 안쪽이 보임 (불도 안 켜짐)
    for y in range(61, 80):
        for x in range(101, 115):
            lit[x, y] = CLEAR
            if px[x, y] in GLASS or px[x, y][:3] in [(107, 57, 45), (90, 44, 40), (113, 61, 47)]:
                px[x, y] = DARK
    # 가운데 지붕 구멍: 서까래가 보임
    hole = [(60, 53, 70), (57, 55, 74), (55, 58, 79), (56, 62, 80), (58, 66, 78), (62, 70, 75)]
    for n, (x0, y0, x1) in enumerate(hole):
        for y in range(y0, y0 + 4):
            for x in range(x0 + rng.randint(-1, 1), x1 + rng.randint(-1, 1)):
                px[x, y] = (90, 44, 40, 255) if (x - 54) % 8 in (0, 1) else DARK
    # 빠진 기와
    for _ in range(9):
        x, y = rng.randint(38, 86), rng.randint(50, 76)
        for dx in range(rng.randint(3, 6)):
            for dy in range(3):
                px[x + dx, y + dy] = (74, 26, 74, 255)
    # 벽 금: 위에서 아래로 갈라짐
    for x, y, n in [(10, 88, 26), (30, 116, 18), (116, 86, 30), (98, 122, 22), (70, 96, 14)]:
        for _ in range(n):
            if px[x, y] in STONE or px[x, y][:3] in [(141, 134, 160), (171, 164, 188)]:
                px[x, y] = (61, 54, 74, 255)
            y += 1
            x += rng.choice([-1, 0, 0, 1])
    # 화분은 치우고 마른 덤불 · 돌무더기
    for x0, x1 in ((25, 39), (91, 105)):
        for y in range(166, h):
            for x in range(x0, x1):
                if y >= 173 or px[x, y][:3] in [(192, 101, 63), (208, 64, 74), (47, 138, 76), (28, 85, 70), (186, 99, 60)]:
                    px[x, y] = CLEAR if y >= 173 else STONE[3]
    # 덩굴: 벽을 타고 올라감
    for x, y, n in [(6, 168, 62), (12, 170, 40), (34, 168, 30), (92, 168, 34), (108, 168, 56), (118, 168, 74), (122, 150, 50), (22, 60, 14)]:
        for step in range(n):
            y -= 1
            x = max(5, min(122, x + rng.choice([-1, 0, 0, 1])))
            if px[x, y][3] == 0:
                break
            for dx, dy in ((0, 0), (1, 0), (rng.choice([-1, 2]), rng.choice([0, 1]))):
                if 0 <= x + dx < w and px[x + dx, y + dy][3] and lit[x + dx, y + dy][3] == 0:
                    px[x + dx, y + dy] = rng.choice([IVY[0], IVY[0], IVY[1], IVY[1], IVY[2]])
    OUT.mkdir(parents=True, exist_ok=True)
    img.save(OUT / "manor.png")
    light.save(OUT / "manor_light.png")


def parasol() -> None:
    """검은 양산 + 붉은 레이스 (34×40). 손잡이는 왼쪽 아래로"""
    img = Image.new("RGBA", (34, 40), CLEAR)
    d = ImageDraw.Draw(img)
    for y in range(12, 38):  # 대
        d.point((17 - (y - 12) // 9, y), (90, 44, 40, 255))
        d.point((18 - (y - 12) // 9, y), LINE)
    d.ellipse((1, 2, 32, 24), fill=LINE)
    d.ellipse((2, 3, 31, 23), fill=(58, 40, 70, 255))
    for x0, x1 in ((9, 16), (18, 25)):  # 살 사이 밝은 면
        d.ellipse((x0, 3, x1, 23), fill=(82, 56, 94, 255))
    d.line((17, 3, 17, 13), fill=LINE)
    d.rectangle((0, 14, 33, 25), fill=CLEAR)
    for y in range(14, 38):
        d.point((17 - (y - 12) // 9, y), (120, 66, 52, 255))
        d.point((18 - (y - 12) // 9, y), LINE)
    for x in range(1, 33):  # 레이스
        d.point((x, 13), (176, 42, 62, 255))
        if x % 4 != 0:
            d.point((x, 14), (208, 64, 74, 255))
        if x % 4 == 2:
            d.point((x, 15), (208, 64, 74, 255))
    d.line((17, 0, 17, 2), fill=(255, 226, 122, 255))
    img.save(OUT / "parasol.png")


def speaker() -> None:
    base = ["....#......", "...##......", ".####......", ".####......", ".####......", ".####......", ".####......", "...##......", "....#......"]
    waves = [(6, 3), (7, 4), (6, 5), (8, 1), (9, 2), (10, 3), (10, 4), (10, 5), (9, 6), (8, 7)]
    cross = [(6, 2), (7, 3), (8, 4), (9, 5), (10, 6), (10, 2), (9, 3), (7, 5), (6, 6)]
    for name, extra, color in (("bgm_on", waves, (233, 238, 248, 255)), ("bgm_off", cross, (224, 86, 106, 255))):
        img = Image.new("RGBA", (11, 9), CLEAR)
        for y, row in enumerate(base):
            for x, c in enumerate(row):
                if c == "#":
                    img.putpixel((x, y), (233, 238, 248, 255))
        for p in extra:
            img.putpixel(p, color)
        img.save(OUT / f"{name}.png")


def logo(font_path: str) -> None:
    """초승달 + 「Lord of the Night : 밤의 영애」 한 줄. 위 밝고 아래 어두운 두 색 + 어두운 테두리"""
    font = ImageFont.truetype(font_path, 12)
    parts = [("Lord of the Night", (244, 247, 255), (168, 180, 212)), (" : ", (138, 127, 160), (138, 127, 160)), ("밤의 영애", (255, 138, 150), (206, 44, 74))]
    x = 24
    glyphs = Image.new("RGBA", (260, 24), CLEAR)
    for text, hi, lo in parts:
        mask = Image.new("1", glyphs.size, 0)
        ImageDraw.Draw(mask).text((x, 5), text, font=font, fill=1)
        for yy in range(glyphs.height):
            for xx in range(glyphs.width):
                if mask.getpixel((xx, yy)):
                    glyphs.putpixel((xx, yy), (*(hi if yy < 12 else lo), 255))
        x += int(font.getlength(text))
    for yy in range(20):  # 초승달
        for xx in range(20):
            if (xx - 10) ** 2 + (yy - 11) ** 2 <= 70 and (xx - 14) ** 2 + (yy - 8) ** 2 > 52:
                glyphs.putpixel((xx, yy), (255, 116, 122, 255) if xx < 6 or yy > 15 else (214, 48, 72, 255))
    out = Image.new("RGBA", glyphs.size, CLEAR)
    for yy in range(glyphs.height):
        for xx in range(glyphs.width):
            if glyphs.getpixel((xx, yy))[3]:
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1), (1, 1), (-1, 1), (0, 2), (1, 2)):
                    if 0 <= xx + dx < out.width and 0 <= yy + dy < out.height:
                        out.putpixel((xx + dx, yy + dy), (22, 12, 28, 255))
    out.alpha_composite(glyphs)
    out.crop(out.getbbox()).save(OUT / "logo.png")


if __name__ == "__main__":
    manor()
    parasol()
    speaker()
    if len(sys.argv) > 1:
        logo(sys.argv[1])

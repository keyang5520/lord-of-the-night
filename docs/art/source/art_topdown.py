"""Lord of the Night - 네모 칸 3/4 시점 도트 (C-008).

바닥은 정사각형 16×16 칸 (땅 타일은 art.py 그대로), 건물·나무·바위·벽은 앞면이 위로 솟아요.
- 건물: 너비 = 바닥 칸 × 16, 높이 = 바닥 칸 × 16 + 솟는 만큼. 그림 아래 끝 = 바닥 아래 끝 (지붕이 바닥을 덮고, 앞벽이 아래에)
- 나무·바위: 그림 아래 가운데 = 칸 아래 가운데 쯤
- 벽(필드): 한 칸 상자 (윗면 16×16 + 앞면)

실행: python docs/art/source/art_topdown.py assets/pixel/td docs/art/preview/preview_td.png   (프로젝트 폴더에서)
→ assets/pixel/td/tiles/*.png · objects/*.png · buildings/*.png
"""
import csv
import os
import random
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from art import Canvas, house, add_logs, add_stones, buildings as flat_buildings  # noqa: E402

T = 16  # 칸 한 변 (픽셀)


def sizes():
    path = os.path.join(os.path.dirname(__file__), '..', '..', 'data', 'buildings.csv')
    out = {}
    with open(path, encoding='utf-8-sig') as f:
        for row in csv.DictReader(f):
            w, h = row['size'].split('x')
            out[row['id']] = (int(w), int(h))
    return out


def stamp(c, src, x, y):
    for yy in range(src.h):
        for xx in range(src.w):
            if src.px[yy][xx]:
                c.set(x + xx, y + yy, src.px[yy][xx])


# ── 땅: 숲 바닥 · 바위 바닥 (나무·바위는 objects로 따로 솟음) ──

def floor(base, a, b, seed):
    rnd = random.Random(seed)
    c = Canvas(T, T)
    c.rect(0, 0, T - 1, T - 1, base)
    for _ in range(16):
        c.set(rnd.randrange(T), rnd.randrange(T), a if rnd.random() < 0.6 else b)
    return c


# ── 솟는 것 ────────────────────────────────────────────

def tree(seed=0):
    rnd = random.Random(seed)
    c = Canvas(22, 32)
    c.rect(10, 22, 12, 30, 'n')
    c.rect(11, 22, 11, 30, 'w')
    for cx, cy, r, col in ((11, 16, 9, 'v'), (11, 13, 8, 'g'), (9, 10, 5, 'G'), (14, 9, 4, 'G'), (8, 7, 2, 'L')):
        for y in range(cy - r, cy + r + 1):
            for x in range(cx - r, cx + r + 1):
                if (x - cx) ** 2 + (y - cy) ** 2 <= r * r:
                    c.set(x, y, col)
    for _ in range(14):
        x, y = rnd.randrange(3, 19), rnd.randrange(4, 24)
        if c.px[y][x] in ('g', 'G'):
            c.set(x, y, 'L' if rnd.random() < 0.4 else 'v')
    return c


def rock():
    c = Canvas(16, 14)
    c.art(1, 1, """
....SSSSS.....
..SSTTTSSSs...
.STTTSSSSSss..
SSTSSSSSSSsss.
SSSSSSSSSssss.
.SSSSSSSsssss.
..ssssssssss..
""")
    c.art(9, 9, ".SSs\nSTss\n.sss")
    return c


def wall_block(front=10):
    """필드 벽: 윗면 16×16 + 앞면 front."""
    c = Canvas(T, T + front)
    c.rect(0, 0, T - 1, T - 1, 'S')
    for y in range(2, T, 4):
        for x in range((y // 4) % 2 * 4, T, 8):
            c.rect(x, y, x + 5, y, 'T')
    c.rect(0, T, T - 1, T + front - 1, 's')
    for y in range(T + 3, T + front, 4):
        c.rect(0, y, T - 1, y, 'd')
        for x in range(((y - T) // 4) % 2 * 4, T, 8):
            c.rect(x, y - 3, x, y, 'd')
    return c


# ── 건물: art.py house()를 바닥보다 높게 (지붕이 바닥 깊이의 70%, 나머지는 앞벽) ──

STYLE = {
    'house': dict(roof='R', roof_d='r', chimney=True),
    'canteen': dict(roof='h', roof_d='o', emblem='meat', chimney=True),
    'tax_office': dict(roof='q', roof_d='a', wall='b', wall_d='B', emblem='coin'),
    'smithy': dict(roof='d', roof_d='a', wall='S', wall_d='s', emblem='anvil', chimney=True, stone=True),
    'blood_vault': dict(roof='r', roof_d='a', wall='S', wall_d='s', emblem='drop', stone=True, windows=False),
    'barracks_rest': dict(roof='u', roof_d='g', emblem='bed'),
    'hunting_lodge': dict(roof='w', roof_d='n', wall='W', wall_d='n', emblem='antler'),
    'lumber_yard': dict(roof='g', roof_d='v', emblem='axe', windows=False),
    'quarry': dict(roof='s', roof_d='d', wall='W', wall_d='w', emblem='pick', windows=False),
    'hospital': dict(roof='u', roof_d='g', wall='b', wall_d='B', emblem='cross'),
    'mana_plant': dict(roof='p', roof_d='a', wall='S', wall_d='s', emblem='bolt', stone=True),
    'school': dict(roof='Q', roof_d='q', wall='b', wall_d='B', emblem='book', chimney=True),
    'military': dict(roof='r', roof_d='n', wall='w', wall_d='n', emblem='sword'),
    'lab': dict(roof='a', roof_d='A', wall='s', wall_d='d', emblem='flask', stone=True),
}
FLAT = ('plaza', 'farm', 'graveyard', 'summon_circle')  # 땅에 붙은 것: 원래 그림 그대로


def rise_of(w, h):
    return 10 + 4 * (max(w, h) - 1)


def front_building(w, h, **style):
    W, depth = w * T, h * T
    H = depth + rise_of(w, h)
    roof_frac = (depth * 0.7) / H
    return house(W, H, roof_frac=roof_frac, **style)


def castle():
    W, depth, rise = 64, 64, 30
    H = depth + rise
    c = Canvas(W, H)
    # 성벽 (윗면: 성 안뜰 돌바닥, 앞벽)
    c.rect(4, 14, 59, H - 1, 's')
    c.rect(6, 16, 57, H - 36, 'A')                     # 안뜰 (위에서 보임)
    for y in range(18, H - 36, 4):
        for x in range(7 + (y % 8), 56, 8):
            c.rect(x, y, x + 4, y, 'p')
    for y in range(H - 34, H - 1, 3):                  # 앞벽 돌 줄눈
        for x in range(5 + (y % 6), 59, 6):
            c.rect(x, y, x + 3, y, 'S')
    for x in range(4, 60, 4):                          # 성가퀴
        c.rect(x, H - 37, x + 1, H - 35, 'S')
    # 망루 둘 (양 끝, 높이 전부)
    for tx in (0, 48):
        c.rect(tx, 6, tx + 15, H - 1, 'S')
        for y in range(8, H - 1, 3):
            for x in range(tx + 1 + (y % 6), tx + 15, 6):
                c.rect(x, y, x + 2, y, 's')
        for x in range(tx, tx + 16, 4):
            c.rect(x, 2, x + 1, 6, 'S')
        c.rect(tx + 5, H - 30, tx + 9, H - 22, 'K')
        c.rect(tx + 6, H - 28, tx + 8, H - 23, 'R')
    # 가운데 본채 (보라 지붕)
    for i in range(16):
        c.rect(20 + i // 2, 4 + i, 43 - i // 2, 4 + i, 'Q' if i % 3 else 'q')
    c.rect(22, 20, 41, H - 36, 'S')
    c.rect(29, 24, 34, 31, 'K')
    c.rect(30, 25, 33, 30, 'R')
    # 성문 · 깃발
    c.rect(26, H - 22, 37, H - 1, 'K')
    c.rect(27, H - 20, 36, H - 1, 'n')
    for x in range(28, 36, 2):
        c.rect(x, H - 20, x, H - 1, 'w')
    for bx in (19, 42):
        c.rect(bx, H - 30, bx + 2, H - 20, 'r')
        c.set(bx + 1, H - 26, 'O')
    return c


def portal(lit):
    W, depth, rise = 32, 32, 18
    H = depth + rise
    c = Canvas(W, H)
    c.rect(1, rise + 2, W - 2, H - 1, 'S')             # 돌 바닥 (윗면)
    c.rect(4, rise + 5, W - 5, H - 4, 'T')
    # 아치 (바닥 뒤쪽에서 위로)
    top, foot = 2, rise + 16
    inner = 'p' if lit else 'A'
    c.rect(8, top + 6, 23, foot, inner)
    for x in range(8, 24):
        dy = int(5 * (1 - ((x - 15.5) / 8.0) ** 2))
        for y in range(top + 6 - dy, top + 6):
            c.set(x, y, inner)
    if lit:
        import math
        for k in range(0, 720, 12):
            t = math.radians(k)
            r = 1 + k / 720 * 6
            c.set(int(15.5 + r * math.cos(t)), int(top + 13 + r * math.sin(t)), 'X' if k % 2 else 'P')
    for x0 in (5, 24):
        c.rect(x0, top + 4, x0 + 2, foot, 's')
        c.rect(x0 + 1, top + 4, x0 + 1, foot, 'S')
    for x in range(5, 27):
        dy = int(6 * (1 - ((x - 15.5) / 10.5) ** 2))
        c.rect(x, top + 4 - dy, x, top + 6 - dy, 's')
    return c


def gallows():
    c = Canvas(16, 28)
    c.rect(1, 22, 14, 27, 'n')                          # 단
    c.rect(2, 23, 13, 23, 'w')
    c.rect(3, 2, 4, 24, 'w')                            # 기둥
    c.rect(3, 2, 13, 3, 'w')                            # 들보
    c.set(5, 4, 'n'); c.set(6, 3, 'n')
    c.rect(11, 4, 11, 10, 'B')                          # 밧줄
    c.rect(10, 11, 12, 12, 'B')
    return c


def well():
    c = Canvas(16, 24)
    c.rect(2, 13, 13, 23, 'S')                          # 돌 둘레 (앞)
    for x in range(3, 13, 3):
        c.set(x, 18, 's'); c.set(x + 1, 21, 's')
    c.rect(3, 10, 12, 14, 's')                          # 윗면 둘레
    c.rect(5, 11, 10, 13, 'c')                          # 물
    c.rect(2, 3, 2, 14, 'w'); c.rect(13, 3, 13, 14, 'w')
    c.rect(1, 1, 14, 3, 'r'); c.rect(1, 3, 14, 3, 'R')
    c.rect(7, 4, 8, 8, 'B')
    return c


def ruin():
    rnd = random.Random(5)
    W, depth, rise = 32, 32, 8
    c = Canvas(W, depth + rise)
    for (x0, x1, top) in ((2, 11, 6), (20, 29, 14), (12, 19, 24)):
        c.rect(x0, top, x1, depth + rise - 2, 'S')
        for y in range(top + 1, depth + rise - 2, 3):
            c.rect(x0 + 1, y, x1 - 1, y, 's')
        for x in range(x0, x1 + 1):                     # 무너진 윗선
            for y in range(top, top + rnd.randrange(0, 4)):
                c.px[y][x] = None
    for (x, y) in ((14, 30), (16, 33), (6, 34), (24, 32), (10, 36)):
        c.rect(x, y, x + 2, y + 1, 'T')
    return c


def buildings():
    S = sizes()
    flat = flat_buildings()
    B = {}
    for bid, st in STYLE.items():
        w, h = S[bid]
        B[bid] = front_building(w, h, **st)
    ly = B['lumber_yard']
    add_logs(ly, ly.w - 11, ly.h - 11)
    q = B['quarry']
    add_stones(q, q.w - 13, q.h - 8)
    mp = B['mana_plant']
    mp.rect(4, 0, 7, 10, 'P'); mp.rect(5, 1, 6, 8, 'X')
    mil = B['military']
    for x in range(0, mil.w, 3):
        mil.rect(x, mil.h - 7, x + 1, mil.h - 1, 'w'); mil.set(x, mil.h - 8, 'W')
    for bid in FLAT:
        B[bid] = flat[bid]
    B['gallows'] = gallows()
    B['well'] = well()
    B['castle'] = castle()
    B['portal'] = portal(False)
    B['portal_lit'] = portal(True)
    B['ruin'] = ruin()
    return B


def main(out, preview=None):
    for d in ('tiles', 'objects', 'buildings'):
        os.makedirs(f'{out}/{d}', exist_ok=True)
    imgs = {}
    for k, cv in {'forest_floor': floor('v', 'g', 'G', 3), 'rock_floor': floor('u', 'U', 'S', 4)}.items():
        im = cv.image(outline=False)
        im.save(f'{out}/tiles/{k}.png')
        imgs['t_' + k] = im
    for k, cv in {'tree': tree(1), 'tree2': tree(7), 'rock': rock(), 'wall': wall_block()}.items():
        im = cv.image()
        im.save(f'{out}/objects/{k}.png')
        imgs['o_' + k] = im
    for k, cv in buildings().items():
        im = cv.image()
        im.save(f'{out}/buildings/{k}.png')
        imgs['b_' + k] = im
    if preview:
        cols, cell = 8, 100
        rows = (len(imgs) + cols - 1) // cols
        sheet = Image.new('RGBA', (cols * cell, rows * cell), (40, 34, 30, 255))
        for i, im in enumerate(imgs.values()):
            x, y = (i % cols) * cell, (i // cols) * cell
            sheet.alpha_composite(im, (x + (cell - im.width) // 2, y + cell - im.height - 4))
        sheet.resize((sheet.width * 2, sheet.height * 2), Image.NEAREST).save(preview)
    return imgs


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else None)

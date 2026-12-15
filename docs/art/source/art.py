"""Lord of the Night - pixel art set (16px per tile). Original art, warm palette, dark outline."""
from PIL import Image
import os, sys, random

P = {
    'K': (43, 29, 20), 'n': (90, 58, 34), 'w': (139, 90, 43), 'W': (192, 138, 75), 'y': (240, 208, 138),
    'd': (78, 86, 96), 'm': (154, 163, 173), 'M': (214, 221, 226),
    'r': (128, 38, 40), 'R': (190, 62, 58), 'k': (232, 128, 108),
    'g': (52, 92, 46), 'G': (98, 150, 66), 'L': (160, 206, 110), 'v': (36, 64, 38),
    'o': (184, 124, 34), 'O': (240, 204, 96),
    's': (96, 92, 88), 'S': (146, 140, 130), 'T': (186, 180, 168),
    'p': (92, 58, 140), 'P': (170, 128, 214), 'X': (220, 190, 250),
    'b': (236, 226, 204), 'B': (196, 180, 152),
    'q': (52, 60, 92), 'Q': (84, 98, 140),
    'h': (170, 128, 60), 'H': (214, 172, 92),
    'c': (40, 80, 110), 'C': (70, 120, 150), 'e': (130, 180, 200),
    'f': (236, 190, 150), 'F': (200, 150, 120),
    'a': (30, 24, 34), 'A': (58, 46, 66),
    'u': (112, 140, 96), 'U': (150, 176, 128),
    'z': (255, 236, 150),
    # 영주 미라벨 (C-111): 검보라 머리 · 창백한 피부 · 검보라 드레스
    'N': (92, 76, 118), 'V': (60, 49, 80), 'Y': (41, 33, 55),
    'i': (214, 205, 230), 'j': (176, 164, 200),
    'I': (74, 69, 102), 'D': (52, 48, 73), 'E': (37, 32, 51),
}


class Canvas:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.px = [[None] * w for _ in range(h)]

    def set(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h and c is not None:
            self.px[y][x] = c

    def rect(self, x0, y0, x1, y1, c):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.set(x, y, c)

    def art(self, x0, y0, s):
        rows = s.strip('\n').split('\n')
        for y, r in enumerate(rows):
            for x, ch in enumerate(r):
                if ch in P:
                    self.set(x0 + x, y0 + y, ch)

    def image(self, outline=True):
        img = Image.new('RGBA', (self.w, self.h), (0, 0, 0, 0))
        for y in range(self.h):
            for x in range(self.w):
                c = self.px[y][x]
                if c:
                    img.putpixel((x, y), P[c] + (255,))
                elif outline:
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        nx, ny = x + dx, y + dy
                        if 0 <= nx < self.w and 0 <= ny < self.h and self.px[ny][nx] and self.px[ny][nx] != 'K':
                            img.putpixel((x, y), P['K'] + (255,))
                            break
        return img


EMBLEM = {
    'drop': "..R..\n.RRR.\nRRkRR\nRRRRr\n.Rrr.",
    'coin': ".ooo.\noOOOo\noOoOo\noOOOo\n.ooo.",
    'cross': "..R..\n..R..\nRRRRR\n..R..\n..R..",
    'anvil': "ddddd\n.mmm.\n..m..\n.ddd.\n.....",
    'meat': ".RR..\nRkRR.\nRRRr.\n..bb.\n...bb",
    'antler': "w.w.w\nwwwww\n.www.\n..w..\n.....",
    'bed': "b....\nbBBBB\nbwwww\nw...w\n.....",
    'axe': ".mm.w\nmMm.w\n.mww.\n..w..\n.w...",
    'pick': "mmmm.\nm.w.m\n..w..\n.w...\nw....",
    'book': "rrrrr\nrbbbr\nrbbbr\nrbbbr\nrrrrr",
    'bolt': "..PP.\n.PP..\nPPPP.\n..PP.\n.PP..",
    'sword': "....M\n...M.\n.oM..\n..o..\n.o...",
    'flask': ".nnn.\n..b..\n.bGb.\nbGGGb\n.GGG.",
    'skull': ".bbb.\nbabab\nbbbbb\n.bab.\n.....",
}


def house(w, h, roof='R', roof_d='r', wall='W', wall_d='w', door='n', emblem=None, chimney=False, windows=True, roof_frac=0.55, stone=False):
    """Front-facing 3/4 top-down building filling a w*h pixel footprint."""
    c = Canvas(w, h)
    rh = int(h * roof_frac)
    # roof (trapezoid-ish with ridge highlight)
    for y in range(1, rh + 1):
        inset = max(0, (rh - y) // 3) if False else 0
        c.rect(1 + inset, y, w - 2 - inset, y, roof)
    for x in range(1, w - 1):
        c.set(x, 1, roof_d)
    for y in range(2, rh + 1, 3):
        for x in range(2 + (y % 2) * 2, w - 2, 4):
            c.set(x, y, roof_d)
    c.rect(1, rh, w - 2, rh, roof_d)
    if chimney:
        c.rect(w - 8, 0, w - 6, 3, 's')
        c.set(w - 7, 0, 'S')
    # wall
    c.rect(2, rh + 1, w - 3, h - 2, wall)
    if stone:
        for y in range(rh + 2, h - 1, 2):
            for x in range(3 + (y % 4), w - 3, 4):
                c.set(x, y, wall_d)
    else:
        for x in range(4, w - 3, 4):
            c.rect(x, rh + 1, x, h - 2, wall_d)
    c.rect(2, h - 2, w - 3, h - 2, wall_d)
    # door
    dx = w // 2 - 2
    c.rect(dx, h - 7, dx + 3, h - 2, door)
    c.set(dx + 3, h - 4, 'O')
    if windows and w >= 32:
        for wx in (4, w - 9):
            c.rect(wx, rh + 3, wx + 4, rh + 6, 'K')
            c.rect(wx + 1, rh + 4, wx + 3, rh + 5, 'z')
    if emblem:
        ex = w // 2 - 2
        c.rect(ex - 1, rh - 7, ex + 5, rh - 1, 'b')
        c.art(ex, rh - 6, EMBLEM[emblem])
    return c


def castle():
    c = Canvas(64, 64)
    c.rect(6, 18, 57, 62, 's')
    for y in range(19, 62, 3):
        for x in range(7 + (y % 6), 57, 6):
            c.rect(x, y, x + 3, y, 'S')
    for tx in (2, 46):
        c.rect(tx, 8, tx + 15, 62, 'S')
        for y in range(9, 62, 3):
            for x in range(tx + 1 + (y % 6), tx + 15, 6):
                c.rect(x, y, x + 2, y, 's')
        for x in range(tx, tx + 16, 4):
            c.rect(x, 4, x + 1, 8, 'S')
        c.rect(tx + 5, 22, tx + 9, 30, 'K')
        c.rect(tx + 6, 24, tx + 8, 29, 'R')
        c.rect(tx + 3, 0, tx + 12, 3, 'q')
    # roof keep
    for i in range(14):
        c.rect(20 + i // 2, 4 + i, 43 - i // 2, 4 + i, 'Q' if i % 3 else 'q')
    c.rect(24, 18, 39, 40, 'S')
    c.rect(29, 22, 34, 30, 'K')
    c.rect(30, 23, 33, 29, 'R')
    # gate
    c.rect(26, 46, 37, 62, 'K')
    c.rect(27, 48, 36, 62, 'n')
    for x in range(28, 36, 2):
        c.rect(x, 48, x, 62, 'w')
    # banners
    for bx in (20, 41):
        c.rect(bx, 34, bx + 2, 44, 'r')
        c.set(bx + 1, 38, 'O')
    return c


def gallows():
    c = Canvas(16, 16)
    c.rect(3, 2, 4, 14, 'w')
    c.rect(3, 2, 12, 3, 'w')
    c.rect(11, 4, 11, 7, 'B')
    c.rect(10, 8, 12, 9, 'B')
    c.rect(2, 13, 13, 14, 'n')
    c.set(5, 4, 'n'); c.set(6, 3, 'n')
    return c


def well():
    c = Canvas(16, 16)
    c.rect(2, 9, 13, 14, 'S')
    for x in range(3, 13, 3):
        c.set(x, 11, 's'); c.set(x + 1, 13, 's')
    c.rect(4, 9, 11, 10, 'c')
    c.rect(2, 3, 2, 9, 'w'); c.rect(13, 3, 13, 9, 'w')
    c.rect(1, 1, 14, 3, 'r'); c.rect(1, 3, 14, 3, 'R')
    c.rect(7, 4, 8, 7, 'B')
    return c


def plaza():
    c = Canvas(48, 48)
    c.rect(1, 1, 46, 46, 'T')
    for y in range(2, 46, 4):
        for x in range(2 + (y % 8) // 2, 46, 6):
            c.rect(x, y, x + 3, y, 'S')
    c.rect(18, 16, 29, 29, 'S')
    c.rect(20, 18, 27, 27, 'C')
    c.rect(22, 20, 25, 25, 'e')
    c.rect(23, 12, 24, 21, 'T')
    c.rect(22, 10, 25, 12, 'e')
    for (x, y) in ((6, 6), (38, 6), (6, 38), (38, 38)):
        c.rect(x, y, x + 3, y + 3, 'G'); c.set(x + 1, y + 1, 'L')
    return c


def graveyard():
    c = Canvas(48, 48)
    c.rect(1, 1, 46, 46, 'u')
    for y in range(3, 46, 5):
        for x in range(3 + (y % 3), 46, 7):
            c.set(x, y, 'U')
    for x in range(1, 47, 3):
        c.rect(x, 1, x, 4, 'd'); c.rect(x, 43, x, 46, 'd')
    c.rect(1, 2, 46, 2, 'd'); c.rect(1, 44, 46, 44, 'd')
    for gy in (9, 22, 33):
        for gx in (6, 18, 30):
            c.rect(gx, gy, gx + 5, gy + 7, 'S')
            c.rect(gx + 1, gy - 1, gx + 4, gy - 1, 'S')
            c.rect(gx + 2, gy + 1, gx + 3, gy + 4, 's')
            c.rect(gx + 1, gy + 2, gx + 4, gy + 2, 's')
    c.rect(40, 10, 42, 30, 'n'); c.rect(37, 12, 45, 13, 'n')
    return c


def farm():
    c = Canvas(48, 48)
    c.rect(1, 1, 46, 46, 'n')
    for y in range(3, 46, 4):
        c.rect(2, y, 45, y + 1, 'w')
        for x in range(3, 45, 3):
            c.set(x, y, 'G'); c.set(x, y - 1, 'L')
    c.rect(1, 1, 46, 1, 'h'); c.rect(1, 46, 46, 46, 'h')
    c.rect(1, 1, 1, 46, 'h'); c.rect(46, 1, 46, 46, 'h')
    sc = house(16, 16, roof='h', roof_d='o', wall='W', wall_d='w', windows=False)
    for y in range(16):
        for x in range(16):
            if sc.px[y][x]:
                c.set(30 + x, 30 + y, sc.px[y][x])
    return c


def summon_circle():
    c = Canvas(32, 32)
    c.rect(1, 1, 30, 30, 'A')
    import math
    for r, col in ((13, 'P'), (9, 'p')):
        for a in range(0, 360, 3):
            x = int(16 + r * math.cos(math.radians(a))); y = int(16 + r * math.sin(math.radians(a)))
            c.set(x, y, col)
    pts = [(16 + int(11 * math.cos(math.radians(-90 + i * 144))), 16 + int(11 * math.sin(math.radians(-90 + i * 144)))) for i in range(6)]
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        n = max(abs(x1 - x0), abs(y1 - y0))
        for t in range(n + 1):
            c.set(x0 + (x1 - x0) * t // n, y0 + (y1 - y0) * t // n, 'X')
    for (x, y) in ((4, 4), (27, 4), (4, 27), (27, 27)):
        c.rect(x - 1, y - 2, x + 1, y + 1, 'b'); c.set(x, y - 3, 'O')
    return c


def add_logs(c, x0, y0):
    for i, y in enumerate(range(y0, y0 + 9, 3)):
        c.rect(x0 + i, y, x0 + 9 - i, y + 2, 'w')
        c.set(x0 + i, y + 1, 'H'); c.set(x0 + 9 - i, y + 1, 'H')


def add_stones(c, x0, y0):
    for (x, y) in ((0, 4), (4, 4), (8, 4), (2, 1), (6, 1), (4, -2)):
        c.rect(x0 + x, y0 + y, x0 + x + 3, y0 + y + 2, 'S'); c.set(x0 + x, y0 + y, 'T')


def buildings():
    B = {}
    B['castle'] = castle()
    B['house'] = house(32, 32, roof='R', roof_d='r', emblem=None, chimney=True)
    B['canteen'] = house(48, 48, roof='h', roof_d='o', emblem='meat', chimney=True)
    B['tax_office'] = house(32, 32, roof='q', roof_d='a', wall='b', wall_d='B', emblem='coin')
    sm = house(48, 48, roof='d', roof_d='a', wall='S', wall_d='s', emblem='anvil', chimney=True, stone=True)
    sm.rect(36, 2, 40, 6, 'R'); sm.set(38, 1, 'O')
    B['smithy'] = sm
    B['blood_vault'] = house(32, 32, roof='r', roof_d='a', wall='S', wall_d='s', emblem='drop', stone=True, windows=False)
    B['barracks_rest'] = house(32, 32, roof='u', roof_d='g', emblem='bed')
    B['hunting_lodge'] = house(32, 32, roof='w', roof_d='n', wall='W', wall_d='n', emblem='antler')
    B['gallows'] = gallows()
    B['farm'] = farm()
    ly = house(32, 32, roof='g', roof_d='v', emblem='axe', windows=False)
    add_logs(ly, 21, 21)
    B['lumber_yard'] = ly
    q = house(32, 32, roof='s', roof_d='d', wall='W', wall_d='w', emblem='pick', windows=False)
    add_stones(q, 20, 24)
    B['quarry'] = q
    B['hospital'] = house(48, 48, roof='u', roof_d='g', wall='b', wall_d='B', emblem='cross')
    mp = house(48, 48, roof='p', roof_d='a', wall='S', wall_d='s', emblem='bolt', stone=True)
    mp.rect(4, 0, 7, 8, 'P'); mp.rect(5, 1, 6, 6, 'X')
    B['mana_plant'] = mp
    B['school'] = house(48, 48, roof='Q', roof_d='q', wall='b', wall_d='B', emblem='book', chimney=True)
    B['plaza'] = plaza()
    mil = house(48, 48, roof='r', roof_d='n', wall='w', wall_d='n', emblem='sword')
    for x in range(0, 48, 3):
        mil.rect(x, 40, x + 1, 47, 'w'); mil.set(x, 39, 'W')
    B['military'] = mil
    lab = house(48, 48, roof='a', roof_d='A', wall='s', wall_d='d', emblem='flask', stone=True)
    lab.rect(8, 32, 11, 35, 'L'); lab.rect(36, 32, 39, 35, 'L')
    B['lab'] = lab
    B['summon_circle'] = summon_circle()
    B['graveyard'] = graveyard()
    B['well'] = well()
    ruin = Canvas(32, 32)
    ruin.rect(3, 14, 12, 29, 'S'); ruin.rect(3, 10, 8, 13, 'S'); ruin.rect(20, 18, 28, 29, 'S')
    for y in range(15, 29, 3):
        ruin.rect(4, y, 11, y, 's'); ruin.rect(21, y, 27, y, 's')
    for (x, y) in ((14, 26), (16, 28), (17, 24), (13, 22)):
        ruin.rect(x, y, x + 2, y + 1, 'T')
    ruin.rect(14, 20, 18, 21, 'n')
    B['ruin'] = ruin
    return B


def tile(kind, seed=0):
    rnd = random.Random(seed)
    c = Canvas(16, 16)
    base = {'grass': 'G', 'grass2': 'G', 'dirt': 'h', 'path': 'H', 'herb': 'G', 'mushroom': 'A', 'castle_ground': 'A',
            'water': 'C', 'bridge': 'w', 'brush': 'g', 'forest': 'v', 'rock': 'u', 'ruin': 'h', 'wall': 's'}[kind]
    c.rect(0, 0, 15, 15, base)
    if kind in ('grass', 'grass2', 'herb'):
        for _ in range(10 if kind == 'grass' else 16):
            x, y = rnd.randrange(16), rnd.randrange(16)
            c.set(x, y, 'L' if rnd.random() < 0.5 else 'g')
        if kind == 'herb':
            for (x, y) in ((3, 4), (10, 9), (6, 12)):
                c.art(x, y, ".G.\nGLG\n.g.")
                c.set(x + 1, y - 1, 'P')
    elif kind in ('dirt', 'path', 'ruin'):
        for _ in range(12):
            c.set(rnd.randrange(16), rnd.randrange(16), 'o' if kind != 'ruin' else 'S')
        if kind == 'ruin':
            for (x, y) in ((2, 3), (9, 8), (4, 11)):
                c.rect(x, y, x + 2, y + 1, 'S'); c.set(x, y, 'T')
    elif kind == 'water':
        for y in range(2, 16, 4):
            for x in range((y * 3) % 6, 16, 6):
                c.rect(x, y, x + 2, y, 'e')
    elif kind == 'bridge':
        for y in range(0, 16, 3):
            c.rect(0, y, 15, y, 'n')
        c.rect(0, 0, 0, 15, 'n'); c.rect(15, 0, 15, 15, 'n')
    elif kind == 'brush':
        for x in range(0, 16, 2):
            h = rnd.randrange(4, 9)
            for y in range(16 - h, 16):
                c.set(x, y, 'G' if y > 16 - h + 1 else 'L')
            c.set(x + 1, 15 - rnd.randrange(3), 'v')
        for x in range(1, 16, 4):
            c.rect(x, 2, x, 6, 'G'); c.set(x, 1, 'L')
    elif kind == 'forest':
        for (x, y) in ((0, 0), (8, 6)):
            c.art(x, y, "..ggg...\n.gGGGg..\ngGLGGGg.\ngGGGGgg.\n.gGGgg..\n..ggn...\n...nn...")
    elif kind == 'rock':
        c.art(2, 3, "...SSSS.....\n..STTTSSs...\n.STTSSSSSs..\nSSSSSSSSss..\nSSSSSSsss...\n.ssssss.....")
        c.art(8, 10, ".SSS..\nSTSSs.\nsssss.")
    elif kind == 'mushroom':
        for (x, y) in ((3, 4), (9, 9), (11, 2)):
            c.art(x, y, ".RRR.\nRkRkR\n..b..\n..b..")
    elif kind == 'castle_ground':
        for y in range(0, 16, 4):
            for x in range((y // 4) % 2 * 4, 16, 8):
                c.rect(x, y, x + 6, y + 2, 'p' if (x + y) % 3 else 'A')
    elif kind == 'wall':
        for y in range(0, 16, 4):
            c.rect(0, y, 15, y, 'd')
            for x in range((y // 4) % 2 * 4, 16, 8):
                c.rect(x, y, x, y + 3, 'd')
    return c


def character(kind):
    c = Canvas(16, 24)
    if kind == 'lord':  # C-111: 미라벨 — 허리까지 긴 검보라 머리 · 붉은 눈 · 검보라 드레스 · 붉은 안감 망토 · 금 깃
        c.art(0, 0, """
................
................
................
......NNNN......
.....NNNNNN.....
....NNiiiiNV....
....NiRiiRiV....
....NiiiiijV....
....NViijjVV....
...rNVViiVVVr...
..rrNVOIDOVVrr..
..rRNIDRDDEVRr..
..rRNIDDDEEVRr..
..rRVIDDDEEYRr..
..rR.iOOOOi.Rr..
..rR.IDDDEE.Rr..
..rRIIDDDEEERr..
..rRIDDDDEEERr..
..rIIDDDDDEEEr..
..rIDDDDDDEEEr..
...IDDDDDDDEE...
...RRRRRRRRRR...
.....aa..aa.....
................""")
    elif kind in ('servant', 'servant2'):
        hair, cloth = ('n', 'W') if kind == 'servant' else ('O', 'u')
        cloth_d = 'w' if kind == 'servant' else 'g'
        c.art(0, 2, f"""
................
.....{hair*6}.....
....{hair*8}....
....{hair}ffffff{hair}....
....ffKffKff....
....ffffffff....
.....ffFFff.....
....{cloth*8}....
...{cloth*10}...
...f{cloth*8}f...
...f{cloth*3}{cloth_d*2}{cloth*3}f...
....{cloth*8}....
....{cloth*8}....
....{cloth_d*8}....
.....nn..nn.....
.....nn..nn.....
....nnn..nnn....
................""")
    elif kind == 'ghoul':
        c.art(0, 2, """
................
.....ssssss.....
....sUUUUUUs....
....UUUUUUUU....
....UURUURUU....
....UUUUUUUU....
.....UsssUU.....
....dddddddd....
...dddddddddd...
...UddddddddU...
...UdddsddddU...
....dddddddd....
....dd.dd.dd....
....dddddddd....
.....dd..dd.....
.....dd..dd.....
....ddd..ddd....
................""")
    elif kind == 'sebas':
        c.art(0, 2, """
................
.....TTTTTT.....
....TTTTTTTT....
....TffffffT....
....ffKffKff....
....ffffffff....
.....fTTTTf.....
....aaabbaaa....
...aaaabbaaaa...
...faaabRaaaf...
...faaabbaaaf...
....aaaaaaaa....
....aaa..aaa....
....aaa..aaa....
.....aa..aa.....
.....aa..aa.....
....aaa..aaa....
................""")
    return c


def main(out):
    for d in ('tiles', 'buildings', 'characters'):
        os.makedirs(f'{out}/{d}', exist_ok=True)
    tiles = {}
    for i, k in enumerate(['grass', 'grass2', 'dirt', 'path', 'herb', 'mushroom', 'forest', 'rock', 'water', 'bridge', 'brush', 'ruin', 'wall', 'castle_ground']):
        img = tile(k, seed=i + 3).image(outline=False)
        if k in ('forest', 'rock', 'mushroom'):
            img = tile(k, seed=i + 3).image(outline=False)
        img.save(f'{out}/tiles/{k}.png'); tiles[k] = img
    B = buildings()
    bimgs = {}
    for k, cv in B.items():
        im = cv.image(); im.save(f'{out}/buildings/{k}.png'); bimgs[k] = im
    cimgs = {}
    for k in ('lord', 'servant', 'servant2', 'ghoul', 'sebas'):
        im = character(k).image(); im.save(f'{out}/characters/{k}.png'); cimgs[k] = im
    return tiles, bimgs, cimgs


if __name__ == '__main__':
    main(sys.argv[1])

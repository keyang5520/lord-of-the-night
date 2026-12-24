"""칙령 제단 그림 (C-295, scripts/ui/edict_panel.gd가 3배로 그림). 색 · 외곽선은 지하실 도트 (cellar.gd)와 같은 것:
background.png (성당 · 돌 제단 · 나무 서랍장, 300×130) · slot_on / slot_empty / slot_empty_glow / slot_locked.png (제단 칸 틀, 42×45)
· drawer_locked.png (닫힌 서랍문, 36×39) · card_0~4.png + card_N_on.png (카드 바탕, 36×39, 0 = 포고) · sigil_*.png (문양, 32×15) · mini_*.png (작은 그림 9×9) · tiny_*.png (카드 구석용 7×7) · flame_0 · 1.png (촛불, 3×5)
python tools/building_art/altar_art.py assets/ui/altar"""
import os
import random
import sys
from PIL import Image, ImageDraw

K = '1b1020'                                             # 외곽선
S0, S1, S2, S3, S4 = '2c2440', '3a3148', '5d5670', '79728c', '8d86a0'  # 돌 (어두움 → 밝음)
SH = 'b9b2c8'
B0, B1, B2, B3 = '5a2c28', '95583b', 'ccac4b', 'ffd75e'  # 청동 · 금
R0, R1, R2, R3, R4 = '541430', '8a2040', 'b81e38', 'f0505a', 'ffc0a0'  # 핏빛
W0, W1, W2, W3 = '44222a', '5a2c28', '95583b', 'c07a48'  # 나무
GRADES = [('5a2c28', '95583b', 'ccac4b', '3a2a30'), ('1f4a34', '3f9a5a', '8fdc8a', '1e3034'), ('22356a', '4a78d0', '9cc8ff', '1f2848'),
          ('46246e', '9058d0', 'd8a8ff', '30204a'), ('7a3418', 'e08030', 'ffd070', '40242a')]
# 자리 (edict_panel.gd SLOT_POS · DRAWER_POS와 같은 값 ÷ 3)
SLOT = [(23, 29), (66, 29), (109, 29), (23, 77), (66, 77), (109, 77)]
DRAWER = [(177, 29), (216, 29), (255, 29), (177, 77), (216, 77), (255, 77)]
CW, CH = 36, 39
FLAMES = [(166, 92), (2, 97), (240, 4), (244, 7)]


def c(h, a=255):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (a,)


class Art:
    def __init__(self, w, h, bg=None):
        self.im = Image.new('RGBA', (w, h), c(bg) if bg else (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)

    def box(self, x, y, w, h, col):
        self.d.rectangle((x, y, x + w - 1, y + h - 1), fill=c(col))

    def dot(self, x, y, col):
        if 0 <= x < self.im.width and 0 <= y < self.im.height:
            self.im.putpixel((x, y), c(col))

    def rows(self, x, y, rows, /, line=None, **col):
        """글자 그림: '.' 비침. line = 바깥 외곽선 색"""
        pts = {(x + i, y + j): ch for j, r in enumerate(rows.strip('\n').split('\n')) for i, ch in enumerate(r) if ch != '.'}
        if line:
            for a, b in pts:
                for q in ((a + 1, b), (a - 1, b), (a, b + 1), (a, b - 1)):
                    if q not in pts:
                        self.dot(*q, line)
        for q, ch in pts.items():
            self.dot(*q, K if ch == 'K' else col[ch])

    def glow(self, x, y, r, col, power=0.45):
        """둥근 빛 (세 겹 계단, 도트 느낌 그대로)"""
        px = self.im.load()
        t = c(col)
        for j in range(max(0, y - r), min(self.im.height, y + r + 1)):
            for i in range(max(0, x - r), min(self.im.width, x + r + 1)):
                f = 1.0 - ((i - x) ** 2 + (j - y) ** 2) ** 0.5 / r
                if f > 0:
                    k = power * (int(f * 3) + 1) / 3
                    p = px[i, j]
                    px[i, j] = tuple(int(p[n] + (t[n] - p[n]) * k) for n in range(3)) + (p[3],)

    def save(self, folder, name):
        self.im.save(os.path.join(folder, name + '.png'))


def stone(a, x, y, w, h, base=S2, hi=S4, lo=S1, line=True):
    """돌 덩이: 외곽선 · 위 밝은 줄 · 아래 어두운 줄"""
    if line:
        a.box(x - 1, y - 1, w + 2, h + 2, K)
    a.box(x, y, w, h, base)
    a.box(x, y, w, 1, hi)
    a.box(x, y + 1, 1, h - 1, S3 if base == S2 else hi)
    a.box(x, y + h - 1, w, 1, lo)
    a.box(x + w - 1, y + 1, 1, h - 1, lo)


def crack(a, x, y, steps, col=S0):
    for dx, dy in steps:
        x += dx
        y += dy
        a.dot(x, y, col)


RUNES = ["r.r\nrr.\nr.r\nr..", ".r.\nrrr\n.r.\nr.r", "rr.\n..r\nrr.\nr..", "r.r\n.r.\n.r.\nrrr", ".rr\nr..\n.rr\n..r", "rrr\nr.r\n.r.\n.r."]


def rune(a, i, x, y, hot=True):
    a.rows(x, y, RUNES[i % len(RUNES)], r=R3 if hot else R1)


SKULL = ".wwwww.\nwwwwwww\nwKKwKKw\nwKrwrKw\nvwwKwwv\n.vwwwv.\n.vKvKv."
SKULL_C = dict(w='efe6d8', v='b9a8a8', r=R2)
CANDLE = "www\nwwv\nwwv\nwwv\nwwv"
BOOK_COLORS = [('a82a3e', '6e1030'), ('7e2f6a', '4a1c44'), ('2f68a6', '1f3a68'), ('25857f', '17504e'), ('cb8a34', '7a4a20')]


def window(a, x, y, w, h, light, mid, dark):
    """고딕 창 (뾰족한 아치)"""
    for j in range(h):
        inset = max(0, int((w / 2) * (1 - (min(1.0, (j + 1) / (w * 0.9))) ** 0.55)))
        a.box(x + inset - 1, y + j, w - 2 * inset + 2, 1, S1)
        a.box(x + inset, y + j, w - 2 * inset, 1, mid if j % 7 < 5 else dark)
        if j % 3 == 0:
            a.box(x + inset, y + j, max(1, (w - 2 * inset) // 4), 1, light)
    a.box(x + w // 2, y + 1, 1, h, K)
    for j in range(8, h, 8):
        a.box(x, y + j, w, 1, K)


def wall(a, w, h):
    rnd = random.Random(7)
    a.box(0, 0, w, h, '231b34')
    for j in range(0, h, 6):
        off = 0 if (j // 6) % 2 else 6
        a.box(0, j, w, 1, '1b1429')
        for i in range(-off, w, 12):
            a.box(i, j, 1, 6, '1b1429')
            if rnd.random() < 0.3:
                a.box(i + 1, j + 1, 11, 5, '2a2140')
            if rnd.random() < 0.3:
                a.box(i + 2, j + 1, 5, 1, S1)


def bat_wing(a, x, y, side):
    """박쥐 날개: (x, y) = 아치 옆 뿌리, side -1 왼쪽 · 1 오른쪽"""
    tips = [(24, -11), (22, 2), (14, 4), (6, 5)]
    top = [(0, -2), (9, -9), (24, -11)]
    pts = top + [(21, -4), (22, 2), (17, -1), (14, 4), (10, 0), (6, 5), (0, 5)]
    at = [(x + side * i, y + j) for i, j in pts]
    a.d.polygon(at, fill=c(R0), outline=c(K))
    for i, j in tips[1:]:  # 날개 뼈
        a.d.line([(x + side * 9, y - 8), (x + side * i, y + j - 1)], fill=c(R1))
    a.d.line([(x + side * i, y + j + 1) for i, j in top], fill=c(R2))
    a.box(x + side * 24, y - 12, 1, 2, SH)


def gem(a, x, y, hot=True):
    a.rows(x, y, ".r.\nrRr\n.r.", line=K, r=R3 if hot else R1, R=R4 if hot else R2)


def altar(a):
    """돌 제단 (x 6 ~ 162)"""
    # 가운데 판
    a.box(18, 24, 132, 96, K)
    a.box(19, 25, 130, 94, '2a2036')
    for j in range(27, 118, 8):
        a.box(19, j, 130, 1, '241a30')
    a.glow(84, 72, 60, R1, 0.35)
    bat_wing(a, 53, 11, -1)
    bat_wing(a, 115, 11, 1)
    # 뾰족 아치 (문양 자리)
    for j in range(0, 18):
        half = int(9 + 31 * (j / 17) ** 0.8)
        a.box(84 - half - 1, j, 2 * half + 2, 1, K)
        a.box(84 - half, j, 2 * half, 1, S2)
        a.box(84 - half, j, 2, 1, S4)
        a.box(84 + half - 2, j, 2, 1, S1)
        if j >= 4:
            q = int(3 + 27 * ((j - 4) / 13) ** 0.8)
            a.box(84 - q - 1, j, 2 * q + 2, 1, K)
            a.box(84 - q, j, 2 * q, 1, R0)
    a.box(75, 0, 18, 1, K)
    a.rows(82, 0, ".g.\ngyg\n.g.", line=K, g=B2, y=B3)
    for i, (x, y) in enumerate([(69, 4), (63, 8), (57, 12), (97, 4), (103, 8), (109, 12)]):
        rune(a, i, x, y)
    # 박쥐 심장
    a.rows(73, 6, "\n".join(["ww....rrr.rrr....ww...",
                              "www..rRRrrrrrr..www...",
                              ".wwwwrRrrrrrrrwwww....",
                              ".wwwwrrrrrrrddwwww....",
                              "..w.w.rrrrrdd.w.w.....",
                              ".......rrrdd..........",
                              "........rdd...........",
                              ".........d............"]), line=K, w=R1, r=R3, R=R4, d=R2)
    # 처마 (상인방)
    stone(a, 5, 15, 158, 10, S2)
    a.box(5, 16, 158, 1, S3)
    for i, x in enumerate([24, 29, 34, 39, 44, 122, 127, 132, 137, 142]):
        rune(a, i, x, 18)
    a.box(4, 25, 160, 2, K)
    a.box(6, 25, 156, 1, S1)
    # 가운데 글자 판
    a.box(50, 13, 69, 13, K)
    a.box(51, 14, 67, 11, B1)
    a.box(51, 14, 67, 1, B2)
    a.box(52, 15, 65, 9, '2a1424')
    gem(a, 50, 18)
    gem(a, 115, 18)
    # 기둥
    for x in (7, 150):
        stone(a, x, 27, 11, 91)
        a.box(x + 3, 42, 5, 60, K)
        a.box(x + 4, 43, 3, 58, R0)
        for j in range(44, 100, 6):
            a.dot(x + 5, j, R1)
        a.dot(x + 5, 50, R3)
        a.dot(x + 5, 74, R3)
        stone(a, x - 1, 105, 13, 13, S2)
        gem(a, x + 4, 110, False)
        # 가고일 얼굴
        a.rows(x + 1, 29, "h.......h\nhh.sss.hh\n.hsssssh.\n.srrsrrs.\n.ssKKKss.\n..sssss..\n..wKKKw..\n...sss...", line=K, h=S4, s=S3, r=R3, w='efe6d8')
        # 첨탑
        stone(a, x + 1, 9, 9, 6)
        a.rows(x + 1, 1, "....h....\n....h....\n...hsd...\n...hsd...\n..hssdd..\n..hssdd..\n.hsssddd.\n.hsssddd.", line=K, h=S4, s=S2, d=S1)
        a.box(x + 5, 10, 1, 4, R3)
    crack(a, 20, 66, [(1, 1), (1, 0), (1, 1), (0, 1)], S0)
    crack(a, 10, 16, [(0, 1), (1, 1), (0, 1), (1, 1), (0, 1)], S0)
    crack(a, 155, 92, [(0, 1), (1, 1), (0, 1), (-1, 1), (0, 1)], S0)


def cabinet(a):
    """서랍장 (x 171 ~ 297): 어두운 나무 + 금장식"""
    a.box(170, 14, 128, 106, K)
    a.box(171, 26, 126, 93, W1)
    a.box(171, 26, 1, 93, W2)
    a.box(296, 26, 1, 93, W0)
    a.box(169, 14, 130, 12, K)
    a.box(170, 15, 128, 9, W1)
    a.box(170, 15, 128, 1, W3)
    a.box(170, 23, 128, 1, W0)
    a.box(171, 25, 126, 1, B2)
    for x, y in DRAWER:
        a.box(x - 1, y - 1, CW + 2, CH + 2, K)
        a.box(x, y, CW, CH, '2a1a28')
        a.box(x, y, CW, 3, '1e1220')
        a.box(x, y, 2, CH, '1e1220')
        a.box(x, y + CH - 2, CW, 2, '3a2430')
    a.box(172, 69, 124, 7, W2)
    a.box(172, 69, 124, 1, W3)
    a.box(172, 75, 124, 1, W0)
    for x in (194, 233, 272):
        a.rows(x, 71, "ggg\n.y.", line=K, g=B2, y=B3)
    # 위에 놓인 것: 책 · 해골 · 초
    x = 178
    for i, h in enumerate([9, 11, 8, 10, 9, 11]):
        col = BOOK_COLORS[i % 5]
        a.box(x - 1, 13 - h, 6, h + 1, K)
        a.box(x, 14 - h, 4, h, col[0])
        a.box(x + 3, 14 - h, 1, h, col[1])
        a.box(x, 16 - h, 4, 1, B2)
        x += 5
    a.rows(222, 7, SKULL, line=K, **SKULL_C)
    a.rows(240, 9, CANDLE, line=K, w='fff4dc', v='d8c0a4')
    a.rows(244, 12, "www\nwwv", line=K, w='fff4dc', v='d8c0a4')
    a.rows(262, 6, "..kkk..\n..bbb..\n.brrrb.\nbrrRrrb\nbrRrrrb\nbrrrrrb\n.bbbbb.", line=K, k=B1, b=S4, r=R2, R=R3)
    a.rows(275, 8, "wwwwwwwwwwww\nrwwwwwwwwwwr\n.wwwwwwwwww.\nvvvvvRRvvvvv\nwwwwwRRwwwww".replace('r', 'v'), line=K, w='efdcb8', v='c09a68', R=R2)


def background(folder):
    a = Art(300, 130)
    wall(a, 300, 130)
    window(a, 164, 1, 7, 60, '9cc8ff', '3a5a90', '22355e')
    for x in (199, 249, 285):
        window(a, x + 1, 0, 14, 16, R3, R1, R0)
    altar(a)
    cabinet(a)
    # 바닥 계단 (태그 네 칸이 얹히는 자리)
    a.box(0, 118, 300, 12, K)
    a.box(0, 119, 300, 11, S2)
    a.box(0, 119, 300, 1, S4)
    a.box(0, 129, 300, 1, S1)
    for x in range(0, 300, 25):
        a.box(x, 120, 1, 9, S1)
    # 초
    a.rows(166, 97, "www\nwwv\nwwv\nwwv\nwwv\nwwv\nwwv\nwwv\nwwv\nwwv\nwwv\nwwv\nwwv\nwwv\nwwv\nwwv\nwwv\nwwv\nwwv\nwwv\nwwv", line=K, w='fff4dc', v='d8c0a4')
    a.rows(2, 102, "www\nwwv\nwwv\nwwv\nwwv\nwwv\nwwv\nwwv\nwwv\nwwv\nwwv\nwwv\nwwv\nwwv\nwwv\nwwv", line=K, w='fff4dc', v='d8c0a4')
    for x, y in [(167, 94), (3, 99), (241, 6)]:
        a.glow(x, y, 13, 'ffb13b', 0.4)
    a.save(folder, 'background')


def slot(folder):
    """칸 틀 42×45 (칸 36×39 + 둘레 3)"""
    def frame(kind):
        a = Art(CW + 6, CH + 6)
        w, h = a.im.size
        a.box(0, 0, w, h, K)
        a.box(1, 1, w - 2, h - 2, B1 if kind != 'locked' else S2)
        a.box(1, 1, w - 2, 1, B2 if kind != 'locked' else S3)
        a.box(1, 1, 1, h - 2, B2 if kind != 'locked' else S3)
        a.box(2, 2, w - 4, h - 4, K)
        a.box(3, 3, CW, CH, {'on': '1e1220', 'empty': '3a2838', 'locked': '2a2234'}[kind])
        lit = kind != 'locked'
        for x, y in ((0, 0), (w - 3, 0), (0, h - 3), (w - 3, h - 3), (w // 2 - 1, 0), (w // 2 - 1, h - 3), (0, h // 2 - 1), (w - 3, h // 2 - 1)):
            a.box(x, y, 3, 3, K)
            a.dot(x + 1, y + 1, R4 if lit else R1)
            for q in ((x + 1, y), (x, y + 1), (x + 2, y + 1), (x + 1, y + 2)):
                a.dot(*q, R3 if lit else R0)
        return a
    frame('on').save(folder, 'slot_on')
    a = frame('empty')
    for x, y in ((8, 9), (30, 14), (12, 34), (27, 36)):  # 돌 얼룩
        a.box(x, y, 4, 1, '4a3444')
    a.save(folder, 'slot_empty')
    g = Art(CW + 6, CH + 6)  # 빈 칸의 붉은 빛 (깜빡이는 겹)
    for n, col in ((3, R2), (4, R4), (5, R3), (6, R1), (7, R0)):
        g.d.rectangle((n, n, CW + 5 - n, CH + 5 - n), outline=c(col, 255 if n < 6 else (170 if n == 6 else 90)))
    g.save(folder, 'slot_empty_glow')
    a = frame('locked')
    cx, cy = 21, 22  # 꺼진 마법진
    for r in (13, 9):
        a.d.ellipse((cx - r, cy - r, cx + r, cy + r), outline=c('45384f'))
    a.d.polygon([(cx, cy - 12), (cx + 10, cy + 6), (cx - 10, cy + 6)], outline=c('45384f'))
    a.d.polygon([(cx, cy + 12), (cx + 10, cy - 6), (cx - 10, cy - 6)], outline=c('45384f'))
    padlock(a, 16, 16)
    a.save(folder, 'slot_locked')


def padlock(a, x, y):
    a.rows(x, y, "..hhhhh..\n.hs...sh.\n.hs...sh.\n.hs...sh.\ngyyyyyyyg\ngyyyKyyyg\ngyyKKKyyg\ngyyyKyyyg\ngyyyKyyyg\n.ggggggg.", line=K, h=S4, s=S2, g=B1, y=B2)


def drawer_locked(folder):
    a = Art(CW, CH, W1)
    a.box(0, 0, CW, 1, W3)
    a.box(0, 0, 1, CH, W2)
    for x in range(6, CW, 6):
        a.box(x, 1, 1, CH - 1, W0)
    a.box(0, CH - 1, CW, 1, W0)
    for y in (6, 30):
        a.box(0, y - 1, CW, 5, K)
        a.box(0, y, CW, 3, S2)
        a.box(0, y, CW, 1, S4)
        for x in (3, 18, 32):
            a.dot(x, y + 1, SH)
    padlock(a, 14, 14)
    a.save(folder, 'drawer_locked')


def cards(folder):
    for i, (dark, mid, hi, bg) in enumerate(GRADES):
        for on in (False, True):
            a = Art(CW, CH)
            edge = B3 if on else mid
            a.d.rectangle((1, 0, CW - 2, CH - 1), fill=c(K))
            a.d.rectangle((0, 1, CW - 1, CH - 2), fill=c(K))
            a.box(1, 1, CW - 2, CH - 2, edge)
            a.box(1, 1, CW - 2, 1, 'fff4dc' if on else hi)
            a.box(1, CH - 2, CW - 2, 1, B1 if on else dark)
            a.box(2, 2, CW - 4, CH - 4, K)
            a.box(3, 3, CW - 6, CH - 6, bg)
            a.box(3, 3, CW - 6, 16, '1a1022')  # 문양 칸
            a.box(3, 19, CW - 6, 1, edge)
            for x, y in ((1, 1), (CW - 2, 1), (1, CH - 2), (CW - 2, CH - 2)):
                a.dot(x, y, K)
            for x in (3, CW - 4):
                a.dot(x, 3, hi)
                a.dot(x, CH - 4, mid)
            a.save(folder, 'card_%d%s' % (i, '_on' if on else ''))


SIGILS = {
    'blood': ("....aa....\n....aa....\n...abbc...\n...abbc...\n..abbbbc..\n.abbbbbbc.\n.awbbbbbc.\n.awbbbbbc.\n.abwbbbcc.\n..abbbcc..\n...cccc...", dict(a='ff8a80', b='e8304a', c='a01838', w='ffe0d0')),
    'prosperity': ("..aaaaaaa..\n.awwwwwwbc.\n.abbbbbbbc.\n.abbbbbbbc.\n..ccchhcc..\n.....hd....\n.....hd....\n.....hd....\n.....hd....\n.....hd....\n.....dd....", dict(a='ffe89a', w='fff6c8', b='e8b040', c='a8682c', h='c07a48', d='7a4634')),
    'shadow': ("...aaaa....\n..abbb.....\n.abbc......\n.abb.......\nabbc....w..\nabbc.......\nabbc.......\n.abbc....a.\n.abbbccab..\n..abbbbb...\n....ccc....", dict(a='d8b8ff', b='9a68e0', c='5e3aa0', w='ffffff')),
    'dominion': ("a....w....a\nab...a...ba\nabb.aba.bba\nabbbabbbbba\nabbbbbbbbbc\nabrbbRbbrbc\nabbbbbbbbbc\n.ccccccccc.\n.abbbbbbbc.\n.ccccccccc.", dict(a='ffe89a', b='ffb13b', c='b8661c', w='fff6c8', r='e8304a', R='ff8a80')),
    'decree': (".aaaaaaaaa.\nawwwwwwwwwb\n.awwwwwwwb.\n.awkkkkkwb.\n.awwwwwwwb.\n.awkkkkkwb.\n.awwwwwwwb.\n.awwwwrrwb.\nawwwwrRRrwb\n.bbbbbrrbb.", dict(a='fff4dc', w='efdcb8', b='b08858', k='8a6a58', r='b81e38', R='f0505a')),
}
RING = {'blood': '8a2040', 'prosperity': '7a5424', 'shadow': '4a3480', 'dominion': '8a4a1c', 'decree': '5d5670'}
MINI = {
    'blood': ("...a...\n...a...\n..abc..\n.abbbc.\n.wbbbc.\n.abbbc.\n..ccc..", SIGILS['blood'][1]),
    'prosperity': (".aaaaa.\nabbbbbc\n.cchcc.\n...h...\n...h...\n...h...\n...d...", SIGILS['prosperity'][1]),
    'shadow': ("..aaa..\n.abb...\nabb....\nabb....\nabb...a\n.abbab.\n..ccc..", SIGILS['shadow'][1]),
    'dominion': ("a..a..a\nab.b.bc\nabbbbbc\nabrbrbc\nabbbbbc\n.ccccc.", SIGILS['dominion'][1]),
    'battle': (".....aa\n....abb\n...abb.\nc.abb..\n.cbb...\n.dcc...\nd..c...", dict(a='f4f0ff', b='a8b0cc', c='e8b040', d='95583b')),
    'home': ("...a...\n..aba..\n.abbba.\nabbbbba\n.wwwww.\n.wdwfw.\n.wdwww.", dict(a='ff8a80', b='b81e38', w='efdcb8', d='7a4634', f='7aa0e0')),
}


def sigils(folder):
    for name, (rows, col) in SIGILS.items():
        a = Art(30, 16)
        ring = c(RING[name])
        a.d.ellipse((6, -1, 23, 16), outline=ring)
        for x in (1, 26):  # 양옆 룬
            a.rows(x, 6, RUNES[len(name) % 6 if x == 1 else (len(name) + 2) % 6], r=RING[name])
        rs = rows.split('\n')
        a.rows(15 - len(rs[0]) // 2 - len(rs[0]) % 2 + (len(rs[0]) % 2), (17 - len(rs)) // 2, rows, line=K, **col)
        a.save(folder, 'sigil_' + name)
    for name, (rows, col) in MINI.items():
        a = Art(9, 9)
        a.rows(1, 1, rows, line=K, **col)
        a.save(folder, 'mini_' + name)
        a.im.crop((1, 1, 8, 8)).save(os.path.join(folder, 'tiny_' + name + '.png'))  # 카드 아래 구석: 외곽선 없이
    for i, rows in enumerate((".y.\n.y.\nyfy\nyfy\n.o.", "..y\n.yy\nyfy\nofy\n.o.")):
        a = Art(3, 5)
        a.rows(0, 0, rows, y='ffb13b', f='fff6c8', o='f0802e')
        a.save(folder, 'flame_%d' % i)


if __name__ == '__main__':
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    background(out)
    slot(out)
    drawer_locked(out)
    cards(out)
    sigils(out)

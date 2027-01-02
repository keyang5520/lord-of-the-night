"""대화창 초상 (영지민 도트 느낌, 56×60칸 → 336×360): 미라벨 8 · 세바스 6 표정 + 오토 · 루카 · 하겐 · 상점 상인 3 · 어둠의 상인 2.
표정 id → 파일 표는 data/ui/portraits.json.
python tools/building_art/talk_people.py assets/portraits"""
import sys, os
from PIL import Image, ImageDraw
W, H = 56, 60
K = '1b1020'
SKIN = ('ffcfa0', 'd98f74', 'f59a86')
PALE = ('fbe4e0', 'd0a6ba', 'f0a0a8')
def c(h): return tuple(int(h[i:i+2], 16) for i in (0, 2, 4)) + (255,)
def poly(*pts):
    m = Image.new('1', (W, H)); ImageDraw.Draw(m).polygon(pts, fill=1, outline=1); return cells(m)
def ell(x0, y0, x1, y1):
    m = Image.new('1', (W, H)); ImageDraw.Draw(m).ellipse((x0, y0, x1, y1), fill=1); return cells(m)
def box(x0, y0, x1, y1): return {(x, y) for x in range(x0, x1 + 1) for y in range(y0, y1 + 1)}
def cells(m): return {(x, y) for y in range(H) for x in range(W) if m.getpixel((x, y))}
def mir(s): return {(W - 1 - x, y) for x, y in s}
class Pic:
    def __init__(s): s.im = Image.new('RGBA', (W, H))
    def px(s, pts, col):
        for x, y in pts:
            if 0 <= x < W and 0 <= y < H: s.im.putpixel((x, y), c(col))
    def part(s, m, t, right=2, low=1, line=True, hi=None):
        """덩어리 하나: 바깥에 검은 보라 외곽선, 오른쪽 · 아래 끝은 어둡게, hi 자리는 밝게. t = 밝음 · 중간 · 어두움"""
        if line: s.px({(x + a, y + b) for x, y in m for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))} - m, K)
        s.px(m, t[1])
        s.px({(x, y) for x, y in m if ((x + right, y) not in m and x + right < W) or ((x, y + low) not in m and y + low < H)}, t[2])
        if hi: s.px(hi & m, t[0])
    def art(s, ox, oy, rows, **col):
        for y, r in enumerate(rows.strip('\n').split('\n')):
            for x, ch in enumerate(r):
                if ch != '.': s.px([(ox + x, oy + y)], K if ch == 'K' else col[ch])

def head(p, sk, dx, chin=41):
    f = poly((15, 20), (40, 20), (42, 26), (42, 34), (39, 38), (35, chin), (20, chin), (16, 38), (13, 34), (13, 26))
    p.part(f, (sk[0], sk[0], sk[1]), right=1, low=2)
def neck(p, sk):
    p.part(box(24, 40, 31, 46), (sk[0], sk[1], sk[1]))
def cheeks(p, sk, dx, big=0):
    p.px(box(15 + dx, 35 - big, 18 + dx, 36), sk[2]); p.px(box(37 + dx, 35 - big, 40 + dx, 36), sk[2])

# 눈: 왼쪽 눈 자리 (18+dx, 28), 오른쪽 (34+dx, 28), 4칸 × 6칸
def eyes(p, kind, dx, col=K, white='ffffff', dark=None):
    lx, rx, y = 18 + dx, 34 + dx, 28
    dark = dark or col
    for x, side in ((lx, 0), (rx, 1)):
        out = x if side == 0 else x + 3
        if kind in ('open', 'half', 'wide', 'angry', 'sad'):
            top = {'half': 30, 'angry': 29}.get(kind, 28); bot = 33
            if kind == 'wide':
                p.px(box(x - 1, 27, x + 4, 34), white); p.px(box(x, 26, x + 3, 26), K); p.px({(x - 1, 27), (x + 4, 27)}, K)
                p.px(box(x + 1, 29, x + 2, 32), col); p.px([(x + 1, 29)], white if col != K else 'ffffff')
                continue
            p.px(box(x, top, x + 3, bot), col); p.px(box(x, top, x + 3, top), K)
            if col != K: p.px(box(x + 1, top + 1, x + 2, bot - 1), dark)
            p.px(box(x, top + 1, x + 1, top + 1 + (kind != 'half')), white)
            if col != K: p.px([(x + 2, bot)], 'ff9aa0')
            if kind == 'half': p.px(box(x - (side == 0), top, x + 3 + (side == 1), top), K)
            if kind == 'sad': p.px([(out, top)], None or white) if False else None
        elif kind == 'shut': p.px(box(x, 32, x + 3, 32), K); p.px([(x - 1, 31), (x + 4, 31)], K)   # 아래로 휜 감은 눈
        elif kind == 'happy': p.px(box(x, 30, x + 3, 30), K); p.px([(x - 1, 31), (x + 4, 31), (x - 1, 32), (x + 4, 32)], K)
        elif kind == 'line': p.px(box(x - 1, 31, x + 4, 31), K)
def brows(p, kind, dx, col, y=25):
    l, r = 17 + dx, 33 + dx
    if kind == 'flat': p.px(box(l, y, l + 4, y), col); p.px(box(r + 1, y, r + 5, y), col)
    if kind == 'angry': p.px([(l, y - 1), (l + 1, y - 1), (l + 2, y), (l + 3, y), (l + 4, y + 1), (l + 5, y + 1)], col); p.px([(r + 5, y - 1), (r + 4, y - 1), (r + 3, y), (r + 2, y), (r + 1, y + 1), (r, y + 1)], col)
    if kind == 'sad': p.px([(l, y + 1), (l + 1, y + 1), (l + 2, y), (l + 3, y), (l + 4, y - 1)], col); p.px([(r + 5, y + 1), (r + 4, y + 1), (r + 3, y), (r + 2, y), (r + 1, y - 1)], col)
    if kind == 'up': p.px(box(l + 1, y - 2, l + 4, y - 2) | {(l, y - 1)}, col); p.px(box(r + 1, y - 2, r + 4, y - 2) | {(r + 5, y - 1)}, col)
MOUTH = {
 'flat': '.KKKK.', 'small': '..KK..', 'frown': '.KKKK.\nK....K', 'wavy': '.K..K.\nK.KK.K', 'pout': '..KK..\n.K..K.',
 'smile': 'K....K\n.KKKK.', 'smirk': '.....K\n.KKKK.\nK.V...', 'open': '.KKKK.\nKrrrrK\nKrttrK\n.KKKK.',
 'laugh': 'KKKKKKKK\nKVrrrrVK\n.KrttrK.\n..KKKK..', 'yawn': '.KKKK.\nKrrrrK\nKrrrrK\nKrttrK\n.KKKK.', 'shout': 'KKKKKKKK\nKrrrrrrK\nKrrttrrK\nKKKKKKKK'}
def mouth(p, kind, dx, y=36):
    rows = MOUTH[kind]; w = len(rows.split('\n')[0]); p.art(28 + dx - w // 2, y, rows, r='8e2238', t='f07a80', V='ffffff')
SWEAT = '..K..\n.KbK.\n.KwK.\nKwbbK\nKbbBK\n.KKK.'
ANGER = '.r..r.\nrr..rr\n......\nrr..rr\n.r..r.'
STAR = '..K..\n.KyK.\nKywyK\n.KyK.\n..K..'

# ── 미라벨 ──
SIL = ('ffffff', 'd2cfe6', '9088b4')
BLK = ('5a4a72', '35294a', '1f1730')
RED = ('ff5a5e', 'c0303c', '781c34')
def fist(p, x, y, sk, w=6, h=5):
    p.part(box(x, y + 1, x + w - 1, y + h - 1) | box(x + 1, y, x + w - 2, y + h), (sk[0], sk[0], sk[1]), right=1)
    p.px([(x + 2, y + 2), (x + 4, y + 2)] if w > 5 else [(x + 2, y + 2)], sk[1])
def frill(p, x, y, n, step=2, t=BLK):
    for i in range(n): p.px([(x + i * step, y), (x + i * step, y + 1), (x + i * step + 1, y + 1)], t[0])

def mirabel(face):
    p = Pic(); dx = -1; sk = PALE
    F = dict(pout=('open', 'angry', 'pout', 'cross'), angry=('angry', 'angry', 'frown', 'cross'), laugh=('happy', None, 'laugh', 'cross'),
             troubled=('open', 'sad', 'wavy', 'hold'), flustered=('wide', 'up', 'shout', 'palms'), smug=('half', 'flat', 'smirk', 'point'),
             cough=('shut', 'sad', None, 'cough'), yawn=('shut', None, 'yawn', 'rub'))[face]
    # 뒷머리: 어깨 아래로 퍼지는 긴 머리
    back = poly((14, 10), (41, 10), (46, 22), (47, 34), (50, 42), (51, 50), (54, 59), (1, 59), (4, 50), (5, 42), (8, 34), (9, 22)) | ell(9, 5, 46, 38)
    hi = {(x, y) for x, y in back if (x in (5, 6) and 40 < y < 52) or (x in (3,) and y > 51) or (x == 48 and 42 < y < 54)}
    p.part(back, SIL, right=3, hi=hi)
    for xs, y0, y1 in (((8,), 44, 59), ((12,), 40, 59), ((46,), 44, 59), ((50,), 54, 59), ((43,), 40, 59)):
        p.px({(x + (y > 52) * (1 if x > 28 else -1), y) for x in xs for y in range(y0, y1 + 1)}, SIL[2])
    neck(p, sk)
    # 드레스 (프릴 목둘레) · 숄
    dress = poly((20, 44), (35, 44), (40, 48), (41, 59), (14, 59), (15, 48))
    p.part(dress, BLK, right=3)
    p.px(poly((22, 44), (33, 44), (30, 48), (25, 48)), sk[0]); p.px(box(24, 44, 31, 44), sk[1]); p.px([(24, 46), (25, 46), (30, 46), (31, 46)], sk[1])
    p.px([(20, 45), (21, 46), (22, 47), (23, 48), (24, 49), (26, 49), (28, 49), (30, 49), (31, 49), (32, 48), (33, 47), (34, 46), (35, 45)], BLK[0])
    p.art(25, 50, 'rr.rr\n.rRr.\nr...r', r=RED[1], R=RED[0])
    p.px({(x, y) for x in (22, 27, 32) for y in range(54, 60)}, BLK[2])
    def shawl(s, long=True):
        m = poly((14, 47), (17, 46), (18, 50), (17, 59), (7, 59), (9, 52))
        m = mir(m) if s else m
        p.part(m, RED, hi={(x, y) for x, y in m if (x * 3 + y * 2) % 9 == 0} | {(x, y) for x, y in m if (x - 1, y) not in m and y < 54})
        for x in range(8, 17, 3): p.px([((W - 1 - x) if s else x, 58), ((W - 1 - x) if s else x, 59)], 'ffd75e')
    shawl(0); shawl(1)
    # 얼굴
    head(p, sk, dx)
    cheeks(p, sk, dx, 1 if face in ('laugh', 'angry', 'flustered') else 0)
    eyes(p, F[0], dx, 'd8243c', dark='8e1230')
    if F[2]: mouth(p, F[2], dx, 35 if F[2] in ('yawn', 'laugh') else 36)
    # 앞머리
    fr = poly((10, 36), (9, 22), (12, 12), (19, 6), (28, 4), (37, 6), (43, 12), (46, 22), (45, 36), (43, 40), (41, 34), (41, 26), (39, 21), (37, 26), (34, 20), (31, 27), (28, 28), (25, 20), (21, 27), (18, 21), (15, 27), (14, 34), (12, 40))
    hi = {(x, y) for x, y in fr if 9 <= y - abs(x - 24) // 5 <= 12 and 14 <= x <= 33 and x not in (20, 27)} | {(x, y) for x, y in fr if x == 11 and 20 < y < 34}
    p.part(fr, SIL, right=1, hi=hi)
    for a in (((20, 14), (20, 15), (19, 16), (19, 17), (18, 18), (18, 19)), ((27, 12), (27, 13), (27, 14), (27, 15), (28, 16), (28, 17), (28, 18)), ((36, 13), (37, 14), (37, 15), (38, 16), (38, 17), (39, 18))): p.px(a, SIL[2])
    # 삐친 머리 두 가닥
    p.part({(28, 5), (29, 4), (29, 3), (30, 3), (30, 2), (31, 2), (32, 1), (33, 1), (34, 1), (35, 2), (36, 2), (36, 3), (31, 3), (28, 4)}, SIL, right=1)
    p.px({(27, 5), (28, 5), (29, 5), (28, 4), (27, 6), (28, 6), (29, 6)}, SIL[1])
    for s in (0, 1):   # 뾰족 귀 (머리칼 밖으로)
        ear = poly((12, 28), (9, 27), (6, 25), (7, 28), (9, 31), (12, 32)); inn = {(9, 28), (10, 29), (10, 30)}
        p.part(mir(ear) if s else ear, (sk[0], sk[0], sk[1]), right=1); p.px(mir(inn) if s else inn, sk[2])
    # 옆머리 한 가닥 · 땋은 머리 + 붉은 리본
    lock = poly((11, 34), (14, 34), (15, 42), (14, 50), (12, 54), (11, 46), (9, 40)); p.part(lock, SIL, right=1, hi={(11, y) for y in range(36, 48)})
    for i in range(4): p.part(ell(40 + (i % 2), 34 + i * 4, 44 + (i % 2), 37 + i * 4), SIL, right=1, hi={(41 + i % 2, 35 + i * 4), (42 + i % 2, 35 + i * 4)})
    p.art(39, 50, 'KKKKKKK\nKrrRrrK\nKrKRKrK\n.K.K.K.', r=RED[1], R=RED[0]); p.part(poly((41, 53), (44, 53), (43, 57)), SIL, right=1)
    if F[1]: brows(p, F[1], dx, SIL[2] if False else '7a6a9a', 25 if F[1] != 'up' else 26)
    # 팔
    def sleeve(*pts): 
        m = poly(*pts); p.part(m, BLK, hi={(x, y) for x, y in m if (x, y - 1) not in m}); return m
    def cuff(x, y, w): p.part(box(x, y, x + w - 1, y + 1), (BLK[0],) * 3)
    a = F[3]
    if a == 'cross':
        sleeve((15, 52), (20, 50), (35, 53), (34, 57), (18, 58), (14, 56)); sleeve((40, 51), (36, 50), (22, 53), (21, 57), (38, 58), (42, 56))
        p.part(box(17, 51, 21, 54), (sk[0], sk[0], sk[1]), right=1); p.px([(18, 53), (20, 53)], sk[1])
    if a == 'hold':
        sleeve((40, 51), (36, 50), (24, 55), (24, 59), (42, 59)); fist(p, 19, 53, sk); cuff(24, 54, 3)
        fist(p, 36, 48, sk, 5, 4)
    if a == 'palms':
        for s in (0, 1):
            m = poly((12, 59), (10, 52), (15, 51), (20, 59)); m = mir(m) if s else m; p.part(m, BLK, hi={(x, y) for x, y in m if (x - 1, y) not in m})
            h = box(9, 45, 15, 50) | box(9, 42, 9, 45) | box(11, 41, 11, 45) | box(13, 41, 13, 45) | box(15, 43, 15, 45) | {(16, 47), (17, 46)}
            h = mir(h) if s else h; p.part(h, (sk[0], sk[0], sk[1]), right=1); cu = box(9, 51, 16, 52); p.part(mir(cu) if s else cu, (BLK[0],) * 3)
    if a == 'point':
        sleeve((10, 50), (15, 50), (19, 59), (10, 59)); p.part(box(9, 43, 14, 48) | box(10, 35, 11, 43), (sk[0], sk[0], sk[1]), right=1); p.px([(12, 45), (12, 47), (14, 45)], sk[1]); cuff(8, 49, 8)
    if a == 'cough':
        sleeve((12, 59), (13, 52), (20, 44), (26, 46), (22, 59)); cuff(20, 43, 7); fist(p, 22, 36, sk, 8, 6)
        p.px([(18, 38), (16, 37), (17, 40), (15, 40)], 'eceaf4')
    if a == 'rub':
        sleeve((8, 59), (9, 48), (13, 40), (19, 41), (17, 59)); cuff(13, 38, 7); fist(p, 15, 31, sk, 7, 6)
    if face in ('troubled', 'flustered'): p.art(44, 16, SWEAT, b='7ac0f0', w='ffffff', B='4390cc')
    if face == 'angry': p.art(35, 9, ANGER, r='d8243c')
    if face == 'smug': p.art(2, 30, STAR, y='ffd75e', w='ffffff')
    if face == 'yawn': p.art(38, 30, '.w\nbw\nbb', b='7ac0f0', w='ffffff')
    return p.im

# ── 남자들: 어깨 ──
def coat(p, t, wide=0):
    m = poly((19, 44), (36, 44), (44 + wide, 48), (47 + wide, 53), (48 + wide, 59), (7 - wide, 59), (8 - wide, 53), (11 - wide, 48))
    p.part(m, t, right=3, hi={(x, y) for x, y in m if (x, y - 1) not in m and x < 30} | {(9 - wide, y) for y in range(52, 58)})
    p.px({(14, y) for y in range(54, 60)} | {(41, y) for y in range(54, 60)}, K)
GREY = ('f4f2fa', 'b8b2c8', '7d7692')
def sebas(face):
    p = Pic(); dx = 1; sk = SKIN
    F = {'': ('open', 'flat', 'flat'), 'smile': ('happy', 'up', 'smile'), 'stern': ('angry', 'angry', 'flat'), 'surprised': ('wide', 'up', 'open'), 'sigh': ('shut', 'sad', 'open'), 'worried': ('open', 'sad', 'wavy')}[face]
    neck(p, sk); coat(p, ('55466a', '2c2338', '1b1426'))
    shirt = poly((22, 44), (33, 44), (33, 49), (28, 57), (27, 57), (22, 49)); p.part(shirt, ('fff4dc', 'fff4dc', 'cdb7b8'))
    vest = poly((21, 50), (27, 58), (28, 58), (34, 50), (36, 59), (19, 59)); p.part(vest, RED); p.px([(27, 59), (28, 59)], 'ffd75e')
    for s in (0, 1):
        l = poly((20, 44), (17, 48), (18, 52), (24, 59), (15, 59), (13, 48)); p.part(mir(l) if s else l, ('55466a', '3d3150', '2c2338'), right=1)
    p.px(box(26, 45, 29, 47), K); p.px(box(27, 48, 28, 48), K); p.part(poly((26, 49), (29, 49), (30, 53), (28, 56), (27, 56), (25, 53)), BLK, right=1); p.px([(27, 46)], BLK[0])
    p.px([(23, 45), (24, 46), (32, 45), (31, 46)], 'cdb7b8')
    p.art(38, 50, '.w.w.\nwwwww\nKKKKK', w='ffffff')
    for s in (0, 1):
        ear = poly((13, 28), (9, 26), (9, 30), (11, 33), (13, 33)); p.part(mir(ear) if s else ear, (sk[0], sk[0], sk[1]), right=1)
    head(p, sk, dx); cheeks(p, sk, dx)
    eyes(p, F[0], dx)
    # 뒤로 넘긴 은빛 머리
    hr = poly((11, 29), (9, 20), (11, 13), (16, 8), (24, 5), (33, 5), (41, 9), (46, 16), (46, 23), (44, 29), (43, 31), (41, 25), (39, 20), (34, 17), (27, 18), (21, 16), (16, 19), (14, 24), (13, 31))
    def strand(x0, y0, x1, y1):   # 이마에서 뒤로 넘어가는 결 (위로 굽음)
        return {(round(x0 + (x1 - x0) * t / 20), round(y0 + (y1 - y0) * (1 - (1 - t / 20) ** 2))) for t in range(21)}
    p.part(hr, GREY, right=2, hi=strand(17, 15, 27, 7) | strand(18, 15, 28, 7) | strand(19, 15, 29, 7) | strand(28, 15, 35, 8) | strand(29, 15, 36, 8) | strand(12, 20, 16, 11))
    for a in ((22, 15, 32, 7), (33, 15, 40, 10), (15, 17, 20, 9), (39, 19, 44, 15)): p.px(strand(*a) & hr, GREY[2])
    if face == 'stern' : p.px([(27 + dx, 24), (27 + dx, 25)], sk[1])
    brows(p, F[1], dx, GREY[2], 24 + (F[1] == 'up'))
    if F[1] != 'up': brows(p, F[1], dx, GREY[1], 23)
    # 콧수염 · 입
    my = 39 if F[2] != 'open' else 38
    mouth(p, F[2], dx, my)
    p.art(20 + dx, 35, '...KKK..KKK...\n..KhhhKKhhhK..\n.KhHHHHHHHHHK.\nKHHHKKKKKKHHHK\n.KKK......KKK.', h=GREY[0], H=GREY[1])
    # 외알 안경 + 금줄
    x = 33 + dx
    p.px(box(x - 1, 26, x + 6, 26) | box(x - 1, 35, x + 6, 35) | {(x - 2, y) for y in range(27, 35)} | {(x + 7, y) for y in range(27, 35)}, 'ffd75e')
    p.px([(x + 7, 33), (x + 7, 34), (x + 6, 35)], 'c08a30'); p.px([(x + 5, 28), (x + 5, 27)], 'ffffff')
    p.px([(42, 36), (43, 38), (43, 40), (42, 42), (41, 44), (40, 46), (39, 48)], 'ffd75e')
    # 흰 장갑 (가슴에)
    sl = poly((8, 59), (9, 54), (16, 52), (21, 54), (20, 59)); p.part(sl, ('55466a', '2c2338', '1b1426'), hi={(q, r) for q, r in sl if (q, r - 1) not in sl})
    p.part(box(20, 53, 21, 58), ('ffffff',) * 3); p.part(box(23, 53, 28, 58) | box(29, 54, 30, 57), ('ffffff', 'ffffff', 'cdc4dc'), right=1); p.px([(26, 55), (27, 55), (28, 55), (26, 57), (27, 57), (28, 57)], 'cdc4dc')
    if face in ('surprised', 'worried'): p.art(45, 14, SWEAT, b='7ac0f0', w='ffffff', B='4390cc')
    if face == 'sigh': p.art(43, 38, '.www.\nwwwww\n.ww..', w='eceaf4')
    return p.im

NAVY = ('5f86d0', '2f4a86', '1e2a5c')
def otto():
    p = Pic(); dx = 1; sk = SKIN
    neck(p, sk); coat(p, NAVY, 2)
    p.part(poly((21, 44), (34, 44), (31, 49), (24, 49)), ('fff4dc', 'fff4dc', 'cdb7b8'))
    p.px({(27, y) for y in range(50, 60)}, K)
    for y in (52, 57): p.part(box(29, y, 30, y + 1), ('ffd75e', 'ffd75e', 'c08a30'), right=1)
    for s in (0, 1):
        e = poly((9, 48), (15, 46), (18, 49), (8, 52)); p.part(mir(e) if s else e, ('ffe89a', 'ffd75e', 'c08a30'))
    for s in (0, 1):
        ear = ell(10, 27, 14, 33); p.part(mir(ear) if s else ear, (sk[0], sk[0], sk[1]), right=1)
    head(p, sk, dx, 42); cheeks(p, sk, dx)
    for s in (0, 1):
        sb = poly((12, 20), (16, 20), (15, 28), (13, 31)); p.part(mir(sb) if s else sb, GREY, line=False)
    eyes(p, 'open', dx); brows(p, 'angry', dx, GREY[2], 25)
    p.part(poly((18, 37), (24, 35), (28, 36), (33, 35), (39, 37), (40, 41), (34, 40), (29, 39), (23, 40), (17, 41)), GREY, hi=box(21, 36, 26, 37))
    crown = poly((14, 17), (14, 9), (19, 4), (36, 4), (41, 9), (41, 17)); p.part(crown, NAVY, hi=box(17, 6, 22, 8) | box(16, 9, 18, 10))
    p.part(box(14, 14, 41, 17), ('ff5a5e', 'd0404a', '8e2238')); p.part(box(26, 13, 30, 17), ('ffe89a', 'ffd75e', 'c08a30'))
    p.part(poly((8, 19), (47, 19), (49, 21), (46, 23), (9, 23), (6, 21)), NAVY, hi=box(9, 19, 26, 19))
    return p.im

def luka():
    p = Pic(); dx = 1; sk = SKIN; T = ('5fd0b0', '26907c', '175a5c'); BR = ('b0744c', '7a4634', '482634')
    neck(p, sk); coat(p, T, -1)
    p.part(poly((20, 44), (27, 44), (24, 50)), ('fff4dc', 'fff4dc', 'cdb7b8')); p.part(poly((28, 44), (35, 44), (31, 50)), ('fff4dc', 'fff4dc', 'cdb7b8'))
    for s in (0, 1):
        ear = ell(10, 27, 14, 33); p.part(mir(ear) if s else ear, (sk[0], sk[0], sk[1]), right=1)
    head(p, sk, dx); cheeks(p, sk, dx); eyes(p, 'open', dx); mouth(p, 'small', dx, 37)
    hr = poly((12, 28), (9, 25), (10, 20), (7, 17), (11, 14), (10, 8), (16, 9), (18, 4), (24, 7), (29, 2), (33, 7), (40, 4), (40, 10), (46, 11), (44, 16), (48, 20), (45, 24), (43, 29), (41, 23), (39, 19), (36, 22), (32, 18), (28, 23), (24, 18), (20, 22), (17, 19), (14, 24))
    p.part(hr, BR, hi={(x, y) for x, y in hr if 10 <= y - abs(x - 24) // 5 <= 12 and 14 <= x <= 32 and x % 7 != 0})
    for a in (((21, 14), (20, 15), (20, 16), (19, 17)), ((29, 13), (29, 14), (28, 15), (28, 16), (28, 17)), ((37, 13), (37, 14), (38, 15), (38, 16))): p.px(a, BR[2])
    brows(p, 'sad', dx, BR[1], 25)
    # 공책 + 깃펜
    p.part(box(18, 51, 37, 59), ('d89a60', 'b0744c', '7a4634'), hi=box(18, 51, 37, 51)); p.part(box(25, 54, 30, 57), ('ffe89a', 'ffd75e', 'c08a30'), right=1)
    fist(p, 14, 53, sk, 6, 5); fist(p, 36, 53, sk, 6, 5)
    f = poly((41, 52), (43, 44), (47, 38), (48, 44), (45, 50), (42, 53)); p.part(f, ('ffffff', 'eceaf4', 'b8b2c8'), hi={(44, y) for y in range(44, 50)})
    return p.im

# 하겐 대화창 초상은 카드 초상과 같은 그림 (C-232): art/source/town_companions/draw_portraits.py의 h_bram → assets/portraits/bram.png

WINE = ('d0608a', '94305c', '5e1c44')
MUST = ('ffd98a', 'd6943a', '96582c')
PACK = ('c08a5c', '8a5838', '5a3428')
GOLD = ('ffe89a', 'ffd75e', 'c08a30')
def pack(p, t):
    """등에 진 큰 짐 보따리 (어깨 양옆으로 보임) + 둘둘 만 담요"""
    p.part(poly((3, 59), (1, 50), (3, 40), (9, 34), (46, 34), (52, 40), (54, 50), (52, 59)), t, right=3, hi={(5, y) for y in range(41, 50)} | {(6, 39), (7, 38)})
    p.px({(9, y) for y in range(38, 60)} | {(48, y) for y in range(38, 60)}, t[2])
def merchant(face):
    """상점 상인 (떠돌이): 챙 넓은 자줏빛 모자 + 깃털 · 말아 올린 콧수염 · 줄무늬 목도리 · 등짐 · 금화 한 닢"""
    p = Pic(); dx = 1; sk = SKIN; BR = ('9a6448', '64382c', '3e2024')
    F = {'': ('open', 'up', 'smile'), 'happy': ('happy', 'up', 'laugh'), 'sorry': ('shut', 'sad', 'flat')}[face]
    pack(p, PACK); neck(p, sk); coat(p, MUST, -1)
    p.part(poly((24, 48), (31, 48), (33, 59), (22, 59)), ('fff4dc', 'f6e2bc', 'cdb08a'))
    for y in (53, 57): p.px([(27, y), (28, y)], WINE[1])
    for s in (0, 1):   # 등짐 끈
        b = poly((15, 48), (18, 47), (19, 59), (15, 59)); p.part(mir(b) if s else b, PACK, right=1)
    for s in (0, 1):   # 곱슬 옆머리 · 귀
        cu = ell(9, 22, 15, 28) | ell(9, 27, 14, 33); p.part(mir(cu) if s else cu, BR, right=1)
        ear = ell(10, 28, 14, 34); p.part(mir(ear) if s else ear, (sk[0], sk[0], sk[1]), right=1)
    head(p, sk, dx, 43); cheeks(p, sk, dx, 1)
    sc = poly((17, 43), (38, 43), (41, 47), (35, 50), (20, 50), (14, 47)); p.part(sc, ('fff4dc', 'fff4dc', 'd8c0a4'))   # 목도리
    p.px({(x, y) for x, y in sc if (x + y // 2) % 6 < 3}, 'd0404a'); p.px({(x, y) for x, y in sc if (x + y // 2) % 6 < 3 and (x, y + 1) not in sc}, '8e2238')
    tail = poly((33, 48), (38, 47), (40, 57), (35, 58)); p.part(tail, ('fff4dc', 'fff4dc', 'd8c0a4'), right=1); p.px({(x, y) for x, y in tail if y % 5 < 2}, 'd0404a')
    eyes(p, F[0], dx); brows(p, F[1], dx, BR[1], 26 if F[1] == 'up' else 25)
    p.part(box(27, 34, 30, 35) | {(28, 33), (29, 33)}, (sk[2], sk[2], sk[1]), line=False, right=1)
    # 입 · 말아 올린 콧수염
    if F[2] == 'laugh': p.art(25, 40, 'KKKKKKKK\nKrrrrrrK\n.KrttrK.\n..KKKK..', r='8e2238', t='f07a80')
    elif F[2] == 'smile': p.px(box(26, 41, 31, 41), 'a03a3c')
    else: p.px(box(27, 41, 30, 41), K)
    p.art(18, 35, """
.KK..............KK.
KhHK............KHhK
KHHK...KK..KK...KHHK
.KHHKKKHHKKHHKKKHHK.
..KHHhHHHHHHHHhHHK..
...KKKKKKKKKKKKKK...""", h=BR[0], H=BR[1])
    # 모자 (가운데가 살짝 꺼진 챙 넓은 모자) + 금띠 + 깃털
    f = poly((39, 13), (42, 5), (47, 1), (50, 1), (50, 6), (47, 12), (42, 16)); p.part(f, ('ffffff', 'd8f0e4', '6fb8a4'), hi={(48, 3), (47, 4), (46, 5), (45, 7)})
    p.px([(47, 5), (46, 6), (45, 8), (44, 10), (43, 12), (42, 14)], '6fb8a4')
    crown = poly((13, 18), (14, 10), (18, 5), (24, 4), (28, 6), (33, 4), (38, 5), (41, 10), (42, 18)); p.part(crown, WINE, hi=box(17, 8, 21, 10) | box(16, 11, 17, 12))
    p.px([(28, 7), (28, 8), (27, 9), (28, 10)], WINE[2])
    p.part(box(13, 15, 42, 18), GOLD, hi=box(14, 15, 26, 15))
    p.part(poly((5, 19), (13, 18), (42, 18), (50, 19), (53, 22), (49, 24), (40, 22), (15, 22), (6, 24), (2, 22)), WINE, hi=box(8, 19, 26, 19))
    # 손: 금화 / 두 손 벌림
    if face == 'sorry':
        for s in (0, 1):
            a = poly((5, 59), (5, 54), (10, 52), (14, 59)); p.part(mir(a) if s else a, MUST)
            h = box(3, 47, 9, 51) | box(2, 44, 3, 48) | box(5, 44, 5, 47) | box(7, 44, 7, 47) | {(9, 46), (10, 47)}; p.part(mir(h) if s else h, (sk[0], sk[0], sk[1]), right=1)
        p.art(44, 26, SWEAT, b='7ac0f0', w='ffffff', B='4390cc')
    else:
        a = poly((4, 59), (5, 53), (12, 52), (15, 59)); p.part(a, MUST, hi={(x, y) for x, y in a if (x - 1, y) not in a})
        fist(p, 5, 47, sk, 7, 5); p.part(ell(4, 39, 11, 46), GOLD, right=1); p.px(box(7, 41, 8, 44), 'c08a30'); p.px([(5, 41), (6, 40)], 'ffffff')
        if face == 'happy': p.art(0, 33, STAR, y='ffd75e', w='ffffff')
    return p.im

def cart(face):
    """어둠의 상인 「검은 마차」: 깊은 두건 · 그늘진 얼굴에 노란 눈 · 가는 웃음 · 보랏빛 등불"""
    p = Pic(); dx = 1; HD = ('6a4f8e', '3a2a56', '20163a'); SH = ('8c7aa8', '5c4a7a', '3c2e58')
    pack(p, ('54406e', '33264a', '1f1732')); coat(p, HD, 1)
    hood = poly((28, 2), (35, 4), (43, 11), (47, 22), (47, 35), (43, 44), (37, 50), (18, 50), (12, 44), (8, 35), (8, 22), (12, 11), (20, 4))
    p.part(hood, HD, right=3, hi={(x, y) for x, y in hood if (x - 1, y) not in hood and 12 < y < 40} | {(x, y) for x, y in hood if (x, y - 1) not in hood and 12 < x < 30})
    hole = poly((28, 10), (35, 13), (41, 21), (42, 32), (38, 40), (32, 44), (23, 44), (17, 40), (13, 32), (14, 21), (20, 13)); p.part(hole, ('140c24',) * 3)
    fc = poly((18, 27), (38, 27), (40, 32), (37, 38), (31, 42), (24, 42), (18, 38), (15, 32)); p.part(fc, SH, line=False)
    p.px({(x, y) for x, y in fc if y < 30}, SH[2])
    for x in (18 + dx, 32 + dx):
        if face == 'happy': p.px(box(x, 32, x + 4, 32) | {(x - 1, 33), (x + 5, 33)}, 'ffd75e')
        else: p.px(box(x, 31, x + 4, 33), 'ffd75e'); p.px(box(x + 1, 31, x + 3, 31), 'fff4b0'); p.px(box(x + 2, 31, x + 2, 33), K); p.px(box(x, 30, x + 4, 30), K)
    p.px(box(23, 38, 33, 38) | {(22, 37), (34, 37), (35, 36)}, K)
    p.part(poly((25, 48), (28, 46), (31, 48), (28, 52)), ('ff9ab0', 'c0303c', '781c34'), right=1)   # 붉은 여밈
    # 앙상한 손에 든 등불
    a = poly((3, 59), (4, 52), (11, 51), (15, 59)); p.part(a, HD); p.part(box(5, 46, 10, 50), (SH[0], SH[0], SH[1]), right=1); p.px([(7, 48), (9, 48)], SH[2])
    p.px([(7, 44), (8, 44), (6, 45), (9, 45)], K); p.part(box(4, 33, 11, 43), ('f0dcff', 'b48cf0', '6a4fb0'), hi=box(6, 36, 9, 41)); p.px(box(7, 37, 8, 40), 'ffffff')
    p.px({(4, y) for y in range(33, 44)} | {(11, y) for y in range(33, 44)}, K); p.part(box(3, 31, 12, 32), HD); p.part(box(3, 44, 12, 44), HD)
    return p.im

BROWN = ('b0744c', '7a4634', '482634')
def ears(p, sk):
    for s in (0, 1):
        ear = ell(10, 27, 14, 33); p.part(mir(ear) if s else ear, (sk[0], sk[0], sk[1]), right=1)
def tobin():
    """폐가를 고치던 토빈 (40대): 헝클어진 갈색 머리 · 짧은 수염 · 가죽 앞치마 · 허리춤의 망치"""
    p = Pic(); dx = 1; sk = SKIN
    neck(p, sk); coat(p, ('8fb07a', '55764e', '304a38'))
    ap = poly((18, 48), (37, 48), (39, 59), (16, 59)); p.part(ap, ('c08a5c', '8a5838', '5a3428'), hi=box(19, 49, 30, 49))
    p.px({(x, 54) for x in range(22, 34, 2)}, '5a3428')
    ears(p, sk); head(p, sk, dx, 42); cheeks(p, sk, dx)
    beard = poly((14, 33), (17, 36), (23, 35), (28, 37), (33, 35), (39, 36), (42, 33), (40, 40), (35, 45), (21, 45), (16, 40)); p.part(beard, BROWN, hi=box(18, 38, 24, 38))
    eyes(p, 'open', dx); brows(p, 'sad', dx, BROWN[2], 25); p.art(26, 39, '.KKKK.\nK....K', r=K)
    hr = poly((11, 28), (9, 20), (12, 12), (9, 9), (17, 8), (20, 3), (27, 7), (34, 3), (37, 8), (45, 9), (43, 14), (47, 21), (44, 28), (41, 22), (37, 18), (33, 22), (29, 17), (24, 22), (20, 18), (15, 23))
    p.part(hr, BROWN, hi={(x, y) for x, y in hr if 11 <= y - abs(x - 25) // 5 <= 13 and 15 <= x <= 32 and x % 6})
    p.part(box(41, 44, 43, 59), ('d89a60', 'b0744c', '7a4634'), right=1); p.part(box(37, 39, 48, 44), ('b8b2c8', '7d7692', '4a4460'), hi=box(37, 39, 46, 39)); fist(p, 39, 51, sk, 7, 5)
    return p.im
def finch():
    """세금 징수관 핀치: 둥근 안경 · 가르마 · 남색 조끼 · 장부"""
    p = Pic(); dx = 1; sk = SKIN; H = ('e8c078', 'b5833d', '7a5228')
    neck(p, sk); coat(p, ('6f7aa8', '3c4670', '262c4c'), -1)
    p.part(poly((22, 44), (33, 44), (30, 54), (25, 54)), ('fff4dc', 'fff4dc', 'cdb7b8')); p.part(poly((26, 47), (29, 47), (30, 53), (27, 57), (25, 53)), WINE, right=1)
    ears(p, sk); head(p, sk, dx); cheeks(p, sk, dx); eyes(p, 'open', dx); mouth(p, 'small', dx, 38)
    hr = poly((11, 29), (9, 20), (12, 11), (20, 6), (32, 5), (41, 9), (46, 17), (45, 28), (42, 25), (40, 18), (30, 17), (20, 12), (17, 19), (14, 24))
    p.part(hr, H, hi={(x, y) for x, y in hr if y in (10, 11) and 23 < x < 36}); brows(p, 'up', dx, H[2], 25)
    for x in (17 + dx, 33 + dx):
        p.px(box(x - 1, 26, x + 6, 26) | box(x - 1, 35, x + 6, 35) | {(x - 2, y) for y in range(27, 35)} | {(x + 7, y) for y in range(27, 35)}, 'ffd75e'); p.px([(x + 5, 28), (x + 4, 27)], 'ffffff')
    p.px(box(26, 29, 30, 29), 'ffd75e')
    p.part(box(15, 51, 34, 59), ('d0608a', '94305c', '5e1c44'), hi=box(15, 51, 34, 51)); p.part(box(20, 54, 29, 56), ('fff4dc', 'fff4dc', 'cdb7b8')); fist(p, 11, 53, sk, 6, 5); fist(p, 33, 53, sk, 6, 5)
    p.part(poly((44, 28), (49, 20), (51, 22), (46, 31)), ('ffffff', 'eceaf4', 'b8b2c8'), right=1)
    return p.im
def martha():
    """요리사 마르타: 높은 흰 모자 · 붉은 머리 · 앞치마 · 국자"""
    p = Pic(); dx = 1; sk = SKIN; H = ('e87a4a', 'b04a32', '702a2a'); WH = ('ffffff', 'f2ece2', 'c4b8c4')
    for s in (0, 1): m = ell(5, 24, 16, 42); p.part(mir(m) if s else m, H, hi={(8, y) for y in range(28, 36)})
    neck(p, sk); coat(p, ('d0606a', '9c3a48', '5e2034'), 1)
    p.part(poly((19, 47), (36, 47), (39, 59), (16, 59)), WH); p.part(poly((21, 44), (34, 44), (28, 50)), WH)
    head(p, sk, dx, 43); cheeks(p, sk, dx, 1); eyes(p, 'happy', dx); brows(p, 'up', dx, H[2], 26); mouth(p, 'laugh', dx, 36)
    p.part(poly((12, 27), (11, 20), (28, 16), (44, 20), (43, 27), (39, 21), (29, 19), (17, 22)), H, hi=box(16, 19, 24, 20))
    p.part(ell(9, 1, 26, 15) | ell(18, 0, 37, 15) | ell(29, 1, 46, 15) | box(14, 9, 41, 18), WH, hi=ell(13, 3, 22, 9)); p.part(box(13, 16, 42, 20), WH, line=False)
    p.px({(20, y) for y in range(8, 15)} | {(28, y) for y in range(7, 15)} | {(36, y) for y in range(8, 15)}, WH[2])
    p.part(box(8, 34, 9, 55), ('d8d2e4', '8a84a0', '5a546e'), right=1); p.part(ell(4, 27, 13, 35), ('d8d2e4', '8a84a0', '5a546e'), hi=box(6, 29, 8, 30)); fist(p, 6, 49, sk, 7, 5)
    return p.im
def baron(face=''):
    """케일 남작: 이마를 드러내고 뒤로 넘긴 잿빛 머리 · 금 머리띠 · 야윈 볼 · 다듬은 콧수염과 뾰족한 턱수염 · 털 깃 · 금줄 군복.
    face: '' 얕보는 눈 / 'sly' 한쪽 눈썹을 올리고 한쪽 입꼬리로 비웃음 (금니 하나)"""
    p = Pic(); dx = 1; sk = ('f0bc92', 'c98a6c', 'd88a78'); H = ('dcd9e2', 'a09cab', '625d72'); ST = ('5f6b9c', '3a4270', '232848'); FUR = ('e6d8ba', 'b09c7c', '6e5c4e')
    # 뒤로 넘겨 어깨까지 내려온 머리
    p.part(poly((12, 16), (43, 16), (47, 30), (48, 47), (43, 50), (12, 50), (7, 47), (8, 30)), H, right=3, low=2)
    for x in (10, 13, 42, 45): p.px(box(x, 32, x, 46), H[2])
    neck(p, sk); coat(p, ST, 3)
    for s in (0, 1):   # 어깨 · 금줄
        q = ell(1, 47, 17, 66); q = {(x, y) for x, y in q if y < 60}; p.part(mir(q) if s else q, ST, hi={(x, y) for x, y in q if y in (48, 49) and 5 < x < 12} if not s else None)
        b = {(x, y) for x, y in q if y == 54}; p.px(mir(b) if s else b, GOLD[0]); b = {(x, y + 1) for x, y in b}; p.px(mir(b) if s else b, GOLD[2])
    p.px(box(28, 54, 28, 59), ST[2]); p.px([(25, 57), (31, 57)], GOLD[0])
    # 털 깃: 둥글게 부푼 덩이
    fur = ell(8, 44, 20, 53) | ell(15, 46, 26, 55) | ell(35, 44, 47, 53) | ell(29, 46, 40, 55) | ell(23, 49, 32, 56)
    p.part(fur, FUR, right=1, low=2, hi={(x, y) for x, y in fur if (x + 2 * y) % 5 == 0 and y < 51}); p.part(ell(25, 51, 30, 56), GOLD, right=1); p.px(box(27, 53, 28, 54), '3f9c98')
    ears(p, sk); head(p, sk, dx, 43)
    # 야윈 볼 · 눈가 주름
    p.px([(16, 35), (17, 36), (17, 37), (18, 38), (40, 35), (39, 36), (39, 37), (38, 38)], sk[1]); p.px([(15, 32), (41, 32)], sk[1])
    for x, out in ((18 + dx, -1), (34 + dx, 1)):   # 가늘게 뜬 눈: 윗눈꺼풀 · 흰자 · 옆을 보는 눈동자 · 눈밑
        p.px(box(x - 1, 29, x + 4, 29), K); p.px(box(x - 1, 30, x + 4, 31), 'ffffff'); e = x + (2 if face else 1); p.px(box(e, 30, e + 1, 31), '33506e'); p.px([(e, 30)], '7fb0d8'); p.px(box(x, 32, x + 3, 32), sk[1]); p.px([(x + (4 if out > 0 else -1), 30)], K)
    if face:   # 왼쪽은 눌리고 오른쪽은 솟은 눈썹
        p.px(box(17, 27, 20, 27) | box(20, 28, 24, 28) | {(17, 26), (18, 26)}, H[2]); p.px(box(34, 25, 36, 25) | box(35, 24, 39, 24) | {(33, 26), (39, 25), (40, 25)}, H[2])
    else:
        p.px(box(17, 26, 20, 26) | box(19, 27, 24, 27), H[2]); p.px(box(37, 26, 40, 26) | box(33, 27, 38, 27), H[2])
    p.px([(29, 31), (29, 32), (30, 33), (30, 34), (29, 35), (28, 35), (27, 35)], sk[1])   # 매부리코
    # 뾰족한 턱수염 (턱 안쪽은 외곽선 없이) · 가르마 진 콧수염 · 입
    bd = poly((24, 43), (32, 43), (31, 47), (28, 51), (25, 47)); edge = {(x + a, y + b) for x, y in bd for a, b in ((1, 0), (-1, 0), (0, 1))} - bd
    p.px({q for q in edge if q[1] > 44}, K); p.px({q for q in edge if q[1] <= 44}, sk[1]); p.part(bd, H, right=1, line=False, hi={(26, y) for y in range(44, 48)}); p.px(box(25, 43, 31, 43), H[2])
    if face: p.art(18, 35, """
....................m.
............hh....hmm.
......hhhh.hhhhhhhmm..
....hmmmmm.mmmmmmmm...
..mmmmmmmm.mmmmddd.KK.
mmm.dddddd.ddddKKKKKn.
......KKKKKKKKKtgtK...
.......KtttttttKK.....
........KKKKKKK.......""", h=H[0], m=H[1], d=H[2], t='fff4dc', g=GOLD[0], n=sk[1])
    else: p.art(18, 37, """
......hhhh.hhhh.......
....hmmmmm.mmmmmm.....
..mmmmmmmm.mmmmmmmm...
mmm.dddddd.dddddd.mmm.
.......KKKKKKK........""", h=H[0], m=H[1], d=H[2])
    # 앞머리: 이마 가운데로 뾰족하게 내려온 머리선, 결이 뒤로 넘어감
    hr = poly((10, 31), (8, 20), (11, 11), (18, 5), (28, 3), (37, 5), (44, 11), (47, 20), (45, 31), (43, 32), (42, 24), (39, 19), (33, 16), (28, 20), (22, 16), (16, 19), (13, 24), (12, 32))
    p.part(hr, H, right=2, hi={(x, y) for x, y in hr if 7 <= y - abs(x - 26) // 4 <= 8 and 14 <= x <= 35})
    for pts in (((28, 19), (28, 16), (27, 10), (27, 5)), ((23, 16), (21, 11), (22, 6)), ((33, 16), (35, 11), (33, 6)), ((16, 19), (14, 15), (15, 10)), ((39, 19), (42, 15), (40, 10)), ((11, 29), (10, 22))):
        m = Image.new('1', (W, 60)); ImageDraw.Draw(m).line(pts, fill=1); p.px(cells(m) & hr, H[2])
    band = {(x, y + (x - 28) ** 2 // 90) for x in range(11, 46) for y in (12, 13)}; p.part(band, GOLD, right=0, hi={(x, 12 + (x - 28) ** 2 // 90) for x in range(13, 34)}); p.part(poly((28, 9), (31, 13), (28, 17), (25, 13)), ('9fe0d8', '3f9c98', '1f5a60'), right=1, hi={(27, 12), (28, 11)})
    return p.im

CLAY = ('cf9680', 'a86a5a', '6a3a40')
WOOL = ('e07a5a', 'c0503c', '7c2c30')
def hanna():
    """요나스를 찾아온 아내 한나: 흙색 머릿수건 · 앞가르마 · 웃으려다 만 입 · 두 손에 털장갑 한 짝"""
    p = Pic(); dx = 1; sk = SKIN
    p.part(poly((9, 24), (46, 24), (49, 44), (43, 52), (12, 52), (6, 44)), CLAY, right=3)
    neck(p, sk); coat(p, ('8794a6', '5a6478', '38405a'), -1)
    head(p, sk, dx, 42); cheeks(p, sk, dx)
    p.part(poly((13, 30), (14, 19), (28, 14), (42, 19), (43, 30), (39, 23), (28, 17), (17, 23)), BROWN, right=1, hi=box(18, 18, 24, 19))
    eyes(p, 'open', dx, '6a4a3a', dark='3c2420'); brows(p, 'sad', dx, BROWN[2], 25); mouth(p, 'small', dx, 38)
    p.px(box(18 + dx, 34, 21 + dx, 34) | box(34 + dx, 34, 37 + dx, 34), sk[1])
    hood = poly((10, 34), (7, 22), (12, 10), (21, 4), (34, 4), (43, 10), (48, 22), (45, 34), (43, 24), (37, 16), (28, 13), (18, 16), (12, 24)); p.part(hood, CLAY, right=3, hi={(x, y) for x, y in hood if 9 <= y + abs(x - 24) // 5 <= 11 and 14 <= x <= 30})
    p.part(poly((17, 43), (38, 43), (34, 49), (28, 52), (22, 49)), CLAY, right=2, hi=box(20, 44, 28, 44)); p.px([(27, 46), (28, 47), (29, 46)], CLAY[2])
    p.part(poly((21, 50), (35, 50), (36, 59), (20, 59)), WOOL, right=2, hi={(x, y) for x, y in box(21, 51, 34, 58) if (x + y) % 4 == 0}); p.part(poly((36, 54), (39, 53), (40, 58), (36, 59)), WOOL, right=1)
    fist(p, 15, 53, sk, 7, 6); fist(p, 38, 53, sk, 6, 6)
    return p.im
def liese():
    """딸 리제 (일곱 살): 양 갈래 머리 · 붉은 끈 · 숯 글씨 판자를 안고 있음"""
    p = Pic(); dx = 1; sk = SKIN; H = ('e8a86a', 'b0744c', '7a4634')
    for s in (0, 1):
        m = poly((8, 30), (3, 34), (1, 44), (6, 50), (11, 44), (12, 33)); p.part(mir(m) if s else m, H, hi={(5, y) for y in range(36, 44)})
        t = box(8, 30, 12, 32); p.part(mir(t) if s else t, RED, right=1)
    neck(p, sk); coat(p, ('ffda4b', 'e8a83e', '8b5c2b'), -4)
    head(p, sk, dx, 43); cheeks(p, sk, dx, 1); eyes(p, 'open', dx, '4a6a9c', dark='2a3a60'); brows(p, 'up', dx, H[2], 26); mouth(p, 'small', dx, 39)
    hr = poly((11, 32), (9, 22), (13, 13), (21, 8), (34, 8), (42, 13), (47, 22), (45, 32), (42, 25), (37, 24), (33, 19), (28, 24), (22, 24), (18, 20), (14, 26)); p.part(hr, H, hi={(x, y) for x, y in hr if 13 <= y - abs(x - 25) // 5 <= 15 and 15 <= x <= 32 and x % 6})
    p.part(box(13, 49, 42, 59), ('d8b890', 'b89878', '7a5a48'), hi=box(13, 49, 42, 49)); p.px({(x, 54) for x in range(15, 41)}, '9a7a60')
    p.art(17, 51, 'K..K.KKK.K.K.KK..KK\n.KK..K...K.K.K...K.\n.K...KK..KKK.KK..K.')
    p.art(18, 56, 'KK.K.K.KK.KKK.K\nK..KKK.K..K.K.K')
    fist(p, 9, 52, sk, 6, 5); fist(p, 41, 52, sk, 6, 5)
    return p.im
def jonas():
    """모닥불 옆의 남자 요나스 (30대): 덥수룩한 갈색 머리와 수염 · 졸린 눈 · 목도리 · 짝이 다른 털장갑"""
    p = Pic(); dx = 1; sk = ('f0bc92', 'b87a68', 'e08a78'); G = ('7a9a7c', '4a6a52', '2c4438'); H = ('a8704c', '7a4a32', '4a2a26')
    neck(p, sk); coat(p, G, 2)
    ears(p, sk); head(p, sk, dx, 43); cheeks(p, sk, dx, 1); eyes(p, 'half', dx); brows(p, 'up', dx, H[2], 26)
    p.px([(28, 34), (28, 35), (29, 35)], sk[1])
    p.part(poly((13, 32), (16, 37), (22, 36), (28, 38), (34, 36), (40, 37), (43, 32), (42, 41), (36, 48), (28, 50), (20, 48), (14, 41)), H, hi=box(17, 40, 24, 40)); mouth(p, 'smile', dx, 41)
    hr = poly((11, 30), (8, 20), (11, 11), (17, 9), (22, 5), (29, 6), (35, 3), (38, 8), (45, 11), (48, 21), (45, 30), (42, 22), (38, 24), (34, 18), (29, 23), (23, 18), (19, 24), (14, 22)); p.part(hr, H, hi={(x, y) for x, y in hr if 11 <= y - abs(x - 25) // 5 <= 13 and 15 <= x <= 32 and x % 6})
    p.part(poly((14, 47), (41, 47), (43, 53), (13, 53)), WOOL, right=2, hi={(x, 48) for x in range(16, 34, 2)})
    p.part(ell(4, 50, 17, 62), WOOL, right=2, hi=box(7, 52, 11, 53)); p.part(ell(39, 50, 52, 62), ('f0a078', 'd8785a', '94463e'), right=2, hi=box(42, 52, 45, 53))
    return p.im

def varg():
    """금니 바르그: 한쪽으로 묶은 검은 머리 · 금 머리 고리 · 수염 사이 금니 · 한쪽만 뜬 눈 · 늑대 털 어깨 · 손가락 사이 금화"""
    p = Pic(); dx = 1; sk = ('d89a72', 'a86850', 'c0806a'); H = ('5c5666', '35303c', '201c28'); FUR = ('d8caa8', '9a8a70', '5a4c40')
    p.part(poly((10, 14), (6, 26), (4, 42), (9, 50), (14, 44), (16, 26)), H, hi={(8, y) for y in range(26, 42)}); p.part(box(5, 38, 13, 40), GOLD, right=1)
    neck(p, sk); coat(p, ('9a5a48', '7a4a38', '4a2a26'), 4); ears(p, sk); head(p, sk, dx, 43)
    eyes(p, 'half', dx); p.px(box(16, 26, 23, 27), H[1]); p.px(box(34, 24, 41, 25), H[1]); p.px([(38, y) for y in range(22, 34)], sk[1])
    p.px([(28, 32), (28, 33), (29, 34), (30, 34)], sk[1])
    p.part(poly((12, 30), (16, 36), (23, 35), (28, 37), (33, 35), (40, 36), (44, 30), (43, 42), (36, 49), (28, 52), (20, 49), (13, 42)), H, hi=box(17, 39, 21, 40))
    p.px(box(23, 39, 34, 42), K); p.px(box(24, 39, 33, 41), 'fff4dc'); p.px(box(28, 39, 30, 41), 'ffd75e'); p.px([(28, 39)], 'ffffff'); p.px({(26, 40), (32, 40)}, 'c4b098')
    hr = poly((10, 28), (9, 16), (16, 6), (28, 3), (40, 7), (46, 17), (45, 28), (42, 21), (36, 23), (28, 20), (20, 23), (14, 25)); p.part(hr, H, hi={(x, y) for x, y in hr if 8 <= y - abs(x - 25) // 5 <= 9 and 17 <= x <= 32 and x % 5})
    for s in (0, 1):
        q = poly((1, 60), (3, 50), (9, 45), (17, 47), (21, 53), (17, 60)); p.part(mir(q) if s else q, FUR, hi={(x, y) for x, y in q if (x + y) % 5 == 0})
    p.part(ell(38, 47, 46, 55), GOLD, right=1, hi={(40, 50), (41, 49)}); p.px(box(41, 50, 43, 52), GOLD[2]); fist(p, 36, 54, sk, 8, 5)
    return p.im
def niko():
    """선발대에서 제일 어린 병사 니코 (열다섯): 어깨까지 내려오는 큰 투구 · 겁먹은 큰 눈 · 주근깨"""
    p = Pic(); dx = 1; sk = SKIN; ST = ('c4cedc', '8a94aa', '565e78')
    neck(p, sk); coat(p, ('b85a5e', '8a3a44', '582434'), -4); head(p, sk, dx, 42); cheeks(p, sk, dx, 1)
    eyes(p, 'open', dx, '7a5a3a', dark='4a3020'); brows(p, 'sad', dx, 'b07a3e', 26); mouth(p, 'wavy', dx, 38)
    p.px([(17, 33), (19, 34), (38, 34), (40, 33), (25, 34), (31, 34)], sk[1])
    p.part(poly((14, 27), (15, 21), (42, 21), (43, 27), (38, 24), (33, 27), (28, 23), (23, 27), (19, 24)), ('d8a45c', 'b07a3e', '7a4e2a'), right=1)
    h = poly((4, 42), (6, 20), (12, 9), (22, 3), (34, 3), (44, 9), (50, 20), (52, 42), (45, 40), (45, 22), (11, 22), (11, 40)); p.part(h, ST, right=3, hi={(x, y) for x, y in h if x in (13, 14) and 10 < y < 20 or x == 8 and 24 < y < 38})
    p.part(box(8, 19, 48, 22), GOLD, right=1); p.px({(x, 21) for x in range(11, 47, 5)}, GOLD[2]); p.part(box(26, 3, 30, 18), ST, right=1)
    return p.im

def doctor():
    """남작이 보낸 의사: 높은 검은 모자 · 흰 옆머리 · 눈이 안 보이는 둥근 안경 · 가는 콧수염 · 들고 있는 은 바늘"""
    p = Pic(); dx = 1; sk = ('fbe0c8', 'd0a08c', 'e8b8a4'); G = ('5c5666', '35303c', '201c28'); H = ('ece8f0', 'b0aab8', '7a7484')
    neck(p, sk); coat(p, ('5c5670', '3a3448', '221e2e'), -2); p.part(poly((21, 44), (34, 44), (30, 56), (25, 56)), ('ffffff', 'fff4dc', 'cdb7b8')); p.part(box(25, 46, 30, 49), ('94305c', '5e1c44', '3a1030'), right=1)
    ears(p, sk); head(p, sk, dx, 43)
    for s in (0, 1): m = box(11, 21, 15, 33); p.part(mir(m) if s else m, H, right=1)
    for x in (16, 32): p.part(ell(x, 25, x + 9, 34), ('ffffff', 'dce4f0', 'a8b4c8'), right=2, hi={(x + 2, 28), (x + 3, 27), (x + 4, 26), (x + 5, 30), (x + 4, 31)})
    p.px(box(26, 29, 31, 29), K); p.px([(28, 33), (28, 34), (29, 35)], sk[1])
    p.px(box(20, 37, 27, 37) | box(30, 37, 37, 37) | {(19, 36), (38, 36)}, H[2]); mouth(p, 'flat', dx, 40)
    p.part(box(14, 0, 41, 18), G, right=4, hi=box(17, 2, 19, 13)); p.part(box(14, 14, 41, 17), GOLD, right=1); p.part(box(6, 18, 49, 21), G, right=2, hi=box(8, 18, 34, 18))
    p.part(box(46, 38, 47, 54), ('ffffff', 'c4cedc', '8a94aa'), right=1); fist(p, 42, 52, sk, 8, 6)
    return p.im

ALL = {**{'mirabel_' + f: (lambda f=f: mirabel(f)) for f in ('pout', 'angry', 'laugh', 'troubled', 'flustered', 'smug', 'cough', 'yawn')},
       **{('sebas_' + f).rstrip('_'): (lambda f=f: sebas(f)) for f in ('', 'smile', 'stern', 'surprised', 'sigh', 'worried')}, 'otto': otto, 'luka': luka,
       'merchant': lambda: merchant(''), 'merchant_happy': lambda: merchant('happy'), 'merchant_sorry': lambda: merchant('sorry'), 'cart': lambda: cart(''), 'cart_happy': lambda: cart('happy'),
       'tobin': tobin, 'finch': finch, 'martha': martha, 'baron_dot': baron, 'baron_sly': lambda: baron('sly'),
       'hanna': hanna, 'liese': liese, 'varg': varg, 'niko': niko, 'doctor': doctor, 'jonas': jonas}
if __name__ == '__main__':
    out = sys.argv[1]; os.makedirs(out, exist_ok=True)
    only = sys.argv[2:]   # 이름을 주면 그것만
    for n, f in ALL.items():
        if not only or n in only: f().resize((W * 6, H * 6), Image.NEAREST).save(f'{out}/{n}.png')   # 한 칸 = 6픽셀 (화면 높이 360)

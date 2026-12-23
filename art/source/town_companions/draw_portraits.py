"""동료 카드 초상 (56×60칸 → 336×360): 브람 · 브란 · 세라 · 카스 · 엘린. 대화창 초상 (tools/building_art/talk_people.py)과 같은 붓 · 얼굴 틀, 차림은 draw_companions.py의 영지 도트와 같게.
python draw_portraits.py <저장소> <저장할 폴더>"""
import sys, os
sys.path.insert(0, sys.argv[1] + '/tools/building_art')
from PIL import Image
from talk_people import *

TAN = ('e8ac7c', 'b0705a', 'd98468')
SHAG = ('7a5a4c', '4c3630', '2e2024'); FUR = ('fff4dc', 'd8c09c', '9a7c68'); GREEN = ('6cba52', '3c8444', '22543c')
LEATH = ('c07a48', '8a4e34', '562c2a'); STEEL = ('eceaf4', 'a8aec8', '666c92'); BLUE = ('5f9cf0', '3566c4', '24347e')
BLOND = ('ffe08a', 'e8a83e', 'a8623a'); TEAL = ('4cc8b0', '22897f', '145452'); NIGHT = ('66608a', '443e60', '2a253f')
NAV = ('5c62a8', '3b3d78', '24244e'); CREAM = ('fffaf0', 'f4e6d0', 'c8b0ae'); BRASS = ('fff0a8', 'ffc94a', 'b8762c')

def both(p, m, t, **k):
    for s in (0, 1): p.part(mir(m) if s else m, t, **k)
def ears(p, sk): both(p, ell(10, 27, 14, 33), (sk[0], sk[0], sk[1]), right=1)
def bow(p):
    """등 뒤로 비스듬히 멘 활: 화면 오른쪽 어깨 너머"""
    arc = {(int(53 - ((y - 36) / 24.0) ** 2 * 9) + d, y) for y in range(13, 60) for d in (0, 1, 2)}
    p.part(arc, LEATH, right=1)
def arrows(p):
    for i, x in enumerate((4, 8)):
        p.part(box(x, 36 + i * 3, x + 1, 56), CREAM, right=1); p.part(box(x - 1, 32 + i * 3, x + 2, 38 + i * 3), RED, right=1)

def h_bram():
    p = Pic(); dx = 1; sk = TAN
    bow(p); arrows(p); neck(p, sk); coat(p, GREEN)
    p.part(poly((24, 48), (31, 48), (34, 59), (21, 59)), LEATH)                       # 가죽 조끼
    p.px({(27, y) for y in range(51, 60)}, LEATH[2]); p.px([(26, 53), (28, 53), (26, 56), (28, 56)], FUR[0])
    tuft = poly((8, 53), (6, 50), (9, 48), (10, 45), (14, 46), (17, 43), (38, 43), (41, 46), (45, 45), (46, 48), (49, 50), (47, 53), (43, 52), (41, 55), (37, 51), (33, 53), (30, 50), (25, 50), (22, 53), (18, 51), (14, 55), (12, 52))
    p.part(tuft, FUR, right=2, hi={(x, y) for x, y in tuft if (x, y - 1) not in tuft})   # 털 어깨
    p.px({(x, y) for x, y in tuft if (x * 5 + y * 3) % 11 == 0 and (x, y + 1) in tuft and (x, y - 1) in tuft}, FUR[2])
    ears(p, sk); head(p, sk, dx, 42); cheeks(p, sk, dx)
    bd = poly((13, 27), (14, 33), (17, 37), (22, 38), (25, 36), (28, 37), (31, 36), (34, 38), (39, 37), (42, 33), (43, 27), (44, 37), (41, 41), (38, 43), (36, 46), (32, 45), (28, 48), (24, 45), (20, 46), (18, 43), (15, 41), (12, 37))
    p.px({(x + a, y + b) for x, y in bd for a, b in ((-1, 0), (1, 0), (0, 1)) if y > 40 or x < 14 or x > 42} - bd, K)
    p.part(bd, SHAG, line=False, right=1, hi=box(17, 39, 20, 41) | box(24, 38, 26, 38))
    p.px(box(26, 40, 31, 40), 'b8564a'); p.px(box(26, 39, 31, 39), K)
    eyes(p, 'open', dx); p.px([(39, 27), (39, 28), (38, 29), (39, 31), (38, 32)], sk[1])
    hr = poly((12, 31), (9, 27), (10, 22), (7, 19), (10, 15), (10, 9), (15, 9), (17, 4), (23, 6), (28, 2), (32, 5), (38, 3), (40, 8), (45, 9), (45, 15), (48, 19), (45, 23), (46, 28), (43, 31), (41, 25), (38, 21), (35, 25), (31, 20), (28, 26), (24, 20), (20, 25), (17, 21), (14, 26))
    p.part(hr, SHAG, hi={(x, y) for x, y in hr if 9 <= y - abs(x - 24) // 5 <= 11 and 14 <= x <= 33 and x % 7})
    for a in (((22, 14), (21, 15), (21, 16), (20, 17)), ((30, 13), (30, 14), (29, 15), (29, 16), (29, 17)), ((38, 13), (38, 14), (39, 15), (39, 16))): p.px(a, SHAG[2])
    brows(p, 'flat', dx, SHAG[2], 25); brows(p, 'flat', dx, SHAG[2], 26)
    return p.im

def h_brann():
    p = Pic(); dx = 1; sk = SKIN; RB = ('a85a3c', '74382c', '46222a')
    m = poly((41, 47), (50, 12), (53, 9), (54, 12), (48, 49)); p.part(m, STEEL, right=2, hi={(x, y) for x, y in m if (x - 1, y) not in m}); p.px({(int(46 + (48 - y) * .16), y) for y in range(15, 48)}, STEEL[2])   # 어깨에 멘 큰 칼
    neck(p, sk); coat(p, BLUE, 1)
    p.part(poly((21, 45), (34, 45), (37, 50), (38, 59), (17, 59), (18, 50)), LEATH, right=2); p.px({(x, y) for x in (22, 33) for y in (50, 55)}, BRASS[1])
    p.px({(27, y) for y in range(49, 60)}, LEATH[2])
    pad = poly((5, 57), (5, 50), (9, 46), (15, 46), (18, 50), (18, 57)); both(p, pad, STEEL, right=2)   # 쇠 어깨
    p.px({(x, 53) for x in range(6, 18)} | {(W - 1 - x, 53) for x in range(6, 18)}, STEEL[2]); p.px(box(8, 48, 11, 49), 'ffffff'); p.px([(8, 55), (15, 55), (40, 55), (47, 55)], BRASS[1])
    p.part(poly((18, 43), (37, 43), (38, 47), (30, 49), (25, 49), (17, 47)), BLUE, hi=box(19, 44, 26, 44))
    both(p, poly((11, 24), (15, 24), (15, 36), (13, 41), (10, 38), (9, 30)), RB, right=1)
    head(p, sk, dx); cheeks(p, sk, dx)
    eyes(p, 'open', dx); brows(p, 'angry', dx, RB[2], 25)
    p.px([(27, 34), (28, 34)], sk[1]); mouth(p, 'smirk', dx, 37)
    p.px([(18, 37), (19, 38), (20, 39)], 'b0584c')                                      # 뺨의 흉터
    dome = poly((12, 20), (12, 13), (15, 7), (21, 3), (34, 3), (40, 7), (43, 13), (43, 20)); p.part(dome, STEEL, right=3, hi=box(16, 9, 20, 14) | box(18, 7, 24, 9))
    p.part(box(26, 1, 29, 19), STEEL, right=1, hi=box(26, 2, 26, 18)); p.px([(36, 9), (37, 10), (38, 10), (37, 12), (36, 11)], 'd07a3c')   # 가운데 띠 · 녹
    p.part(poly((9, 20), (46, 20), (49, 23), (47, 26), (8, 26), (6, 23)), STEEL, right=2, hi=box(9, 21, 34, 21))
    for x in range(11, 46, 6): p.px([(x, 23)], STEEL[2])
    return p.im

def h_sera():
    p = Pic(); dx = 0; sk = ('ffdcc0', 'dca088', 'f59a96')
    bow(p); arrows(p)
    back = poly((13, 14), (42, 14), (45, 26), (44, 38), (45, 47), (39, 50), (16, 50), (10, 47), (11, 38), (10, 26)); p.part(back, BLOND, right=3); p.px({(x, y) for x in (13, 41) for y in range(38, 48)}, BLOND[2])
    neck(p, sk); coat(p, TEAL, -1)
    p.part(poly((23, 48), (32, 48), (36, 59), (19, 59)), LEATH); p.px([(26, 52), (27, 53), (28, 53), (29, 52), (26, 56), (27, 57), (28, 57), (29, 56)], FUR[0])
    p.part(poly((17, 44), (38, 44), (42, 49), (35, 52), (28, 48), (20, 52), (13, 49)), TEAL, hi=box(17, 45, 24, 45)); p.part(ell(25, 46, 30, 51), BRASS, right=1); p.px([(27, 48), (28, 48)], 'd8243c')
    head(p, sk, dx); p.px(poly((28, 11), (17, 23), (39, 23)), sk[0]); cheeks(p, sk, dx, 1); eyes(p, 'open', dx, '2f9a4c', dark='14603a')
    for x in (17, 38): p.px([(x + dx, 28), (x + dx, 27)], K)
    mouth(p, 'smile', dx, 37); brows(p, 'flat', dx, BLOND[2], 25)
    hr = poly((12, 42), (9, 34), (9, 20), (12, 11), (19, 5), (28, 3), (37, 5), (43, 11), (46, 20), (46, 34), (43, 42), (41, 34), (41, 26), (36, 22), (31, 16), (28, 11), (24, 17), (19, 22), (14, 26), (14, 34))   # 가운데 가르마
    p.part(hr, BLOND, right=1, hi={(x, y) for x, y in hr if 9 <= y - abs(x - 26) // 3 <= 12 and 13 <= x <= 40 and x not in (18, 34)} | {(11, y) for y in range(24, 36)})
    for a in (((27, 4), (27, 5), (27, 6), (28, 7), (28, 8), (28, 9)), ((21, 9), (19, 12), (18, 14), (17, 17), (20, 10), (18, 15)), ((35, 9), (37, 12), (38, 14), (39, 17), (36, 10), (38, 15))): p.px(a, BLOND[2])
    return p.im

def h_kas():
    p = Pic(); dx = 1; sk = TAN
    for s in (0, 1):   # 등 뒤 두 칼 손잡이
        h = poly((4, 44), (1, 34), (4, 33), (8, 44)); h = mir(h) if s else h; p.part(h, LEATH, right=1); g = box(3, 43, 9, 44); p.part(mir(g) if s else g, BRASS, right=1)
    coat(p, NIGHT)
    p.part(poly((12, 50), (16, 48), (42, 59), (33, 59)), LEATH); p.part(box(27, 53, 31, 57), STEEL, right=1); p.px(box(28, 54, 30, 56), LEATH[2])
    hood = poly((27, 2), (35, 4), (42, 10), (46, 20), (46, 34), (43, 42), (38, 48), (17, 48), (12, 42), (9, 34), (9, 20), (13, 10), (20, 4))
    p.part(hood, NIGHT, right=3, hi={(x, y) for x, y in hood if ((x - 1, y) not in hood or (x - 2, y) not in hood) and 11 < y < 36} | {(x, y) for x, y in hood if (x, y - 1) not in hood and 13 < x < 30})
    p.px([(27, 4), (28, 5), (28, 6), (28, 7), (28, 8), (28, 9)], NIGHT[2])
    hole = poly((20, 14), (35, 14), (41, 21), (42, 32), (39, 40), (16, 40), (13, 32), (14, 21)); p.part(hole, ('140c1c',) * 3)
    f = poly((17, 25), (38, 25), (40, 28), (40, 36), (15, 36), (15, 28)); p.part(f, (sk[0], sk[0], sk[1]), line=False, right=1); p.px({(x, y) for x, y in f if y < 28}, sk[1])
    for x in (18 + dx, 33 + dx):   # 가늘게 뜬 호박색 눈
        p.px(box(x - 1, 28, x + 4, 29), K); p.px(box(x, 30, x + 3, 32), 'ffc02e'); p.px(box(x + 1, 30, x + 2, 32), K); p.px([(x + 1, 30)], 'ffffff'); p.px(box(x, 33, x + 3, 33), sk[1])
    brows(p, 'angry', dx, '2e2024', 25)
    mask = poly((14, 35), (24, 34), (28, 33), (32, 34), (41, 35), (40, 41), (35, 46), (20, 46), (15, 41)); p.part(mask, ('57496e', '35294a', '221934'), hi=box(18, 36, 25, 36))
    p.px([(20, 40), (21, 41), (22, 41), (23, 42), (35, 40), (34, 41), (33, 41), (32, 42)], '221934')
    p.part(poly((13, 46), (42, 46), (46, 50), (36, 54), (19, 54), (9, 50)), NIGHT, hi=box(14, 47, 24, 47)); p.px([(18, 51), (21, 52), (24, 52), (33, 52), (37, 51)], NIGHT[2])   # 목두리
    return p.im

def h_elin():
    p = Pic(); dx = 0; sk = PALE
    veil = poly((13, 10), (42, 10), (47, 22), (48, 36), (51, 48), (52, 59), (3, 59), (4, 48), (7, 36), (8, 22)); p.part(veil, NAV, right=3, hi={(x, y) for x, y in veil if (x - 1, y) not in veil and y > 18})
    p.px({(x, y) for x in (8, 47) for y in range(42, 60)} , NAV[2])
    p.part(poly((14, 50), (41, 50), (44, 59), (11, 59)), NAV)
    p.part(poly((15, 42), (40, 42), (42, 48), (37, 54), (28, 56), (18, 54), (13, 48)), CREAM, hi=set()); p.px({(x, y) for x, y in ((19, 48), (20, 50), (21, 51), (36, 48), (35, 50), (34, 51))}, CREAM[2])   # 흰 깃
    p.part(box(27, 49, 28, 58) | box(24, 52, 31, 53), BRASS, right=1)                       # 금빛 십자
    head(p, sk, dx); cheeks(p, sk, dx, 1)
    eyes(p, 'open', dx, '4a78d8', dark='26408e')
    for x in (17, 38): p.px([(x, 28), (x, 27)], K)
    p.px({(23, 36), (32, 36), (24, 37), (31, 37)} | box(25, 38, 30, 38), 'c03a4c')
    brows(p, 'up', dx, '8a7a9a', 26)
    both(p, poly((11, 22), (14, 22), (14, 34), (16, 40), (19, 43), (14, 43), (11, 36)), CREAM, right=1)
    p.part(poly((12, 24), (13, 17), (20, 13), (35, 13), (42, 17), (43, 24), (36, 21), (19, 21)), CREAM, hi=box(17, 16, 30, 17))   # 이마 띠
    top = poly((10, 28), (8, 22), (12, 11), (19, 5), (27, 3), (36, 5), (43, 11), (47, 22), (45, 28), (43, 20), (38, 15), (28, 13), (17, 15), (12, 20))
    p.part(top, NAV, right=2, hi={(x, y) for x, y in top if 7 <= y - abs(x - 24) // 4 <= 9 and 14 <= x <= 32})
    # 손에 든 향로: 금빛 · 가는 연기
    p.px({(6, y) for y in range(38, 45) if y % 2}, BRASS[2]); p.part(ell(2, 45, 10, 52), BRASS, right=2, hi=box(4, 46, 5, 48)); p.px([(4, 50), (6, 50), (8, 50)], '8a3a2a'); p.px(box(2, 48, 10, 48), BRASS[2])
    for x, y in ((3, 34), (4, 33), (4, 32), (3, 31), (2, 30), (2, 29), (3, 28), (4, 27)): p.px([(x, y), (x + 1, y)], 'eceaf4')
    p.part(box(4, 54, 9, 58), (sk[0], sk[0], sk[1]), right=1)
    return p.im

HERO = dict(h_bram=h_bram, h_brann=h_brann, h_sera=h_sera, h_kas=h_kas, h_elin=h_elin)
if __name__ == '__main__':
    os.makedirs(sys.argv[2], exist_ok=True)
    for n, f in HERO.items(): f().resize((W * 6, H * 6), Image.NEAREST).save(f'{sys.argv[2]}/{n}.png')

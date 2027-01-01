"""2막 사람들의 대화창 초상 (56×60칸 → 336×360, 1막 초상과 같은 그리기 도구 talk_people.py를 씀).
진짜 미라벨 에버른 2 · 이졸데 · 아스트라 · 그레이 · 오도 · 로완 · 브론 · 그림발트 · 카시안.
python tools/building_art/talk_act2.py assets/portraits [이름 …]   (Aseprite 원본은 art/source/talk_<이름>.aseprite)"""
import os
import sys
from PIL import Image
from talk_people import (Pic, W, H, K, SKIN, GOLD, GREY, RED, poly, ell, box, mir, head, neck, cheeks, eyes, brows, mouth, coat, ears, fist)

CREAM = ('ffffff', 'fbeedd', 'cdb7b8')
STEEL = ('e6ecf6', 'a3adc4', '626b88')
DARKSTEEL = ('8d92b4', '4a4d6c', '282a42')


def both(p, m, t, **kw):
    """왼쪽 덩어리와 그 거울 모양"""
    p.part(m, t, **kw)
    kw.pop('hi', None)
    p.part(mir(m), t, **kw)


def lashes(p, dx, col=K):
    """어른의 긴 속눈썹: 눈 바깥 위로 한 칸"""
    p.px([(17 + dx, 28), (16 + dx, 27), (38 + dx, 28), (39 + dx, 27)], col)


# ── 진짜 미라벨 에버른: 밤색 머리를 낮게 묶은 어른. 나들이옷 (하늘색 띠를 두른 흰 모자) · 병동 (숄)
HAZEL = ('e0a268', 'a8693e', '6b3f2c')
SKY = ('a9cbe4', '6f95bd', '466388')


def evern(bed=False):
    p = Pic(); dx = 1; sk = ('ffe0c8', 'dca08a', 'f5998c')
    # 어깨 뒤로 모아 한쪽으로 내린 머리
    back = poly((13, 14), (42, 14), (46, 26), (45, 40), (40, 47), (15, 47), (10, 40), (9, 26))
    p.part(back, HAZEL, right=3)
    neck(p, sk)
    if bed:
        coat(p, CREAM, -3)
        both(p, poly((18, 45), (13, 48), (8, 54), (7, 59), (19, 59), (21, 52)), ('c9b2d6', '9a80b0', '66507e'), hi={(x, 54) for x in range(9, 19, 2)})
        p.px({(28, y) for y in (51, 55)}, 'cdb7b8')
    else:
        coat(p, SKY, -2)
        p.part(poly((21, 44), (35, 44), (33, 54), (28, 58), (23, 54)), CREAM, right=1)
        p.px([(25, 52), (31, 52), (28, 55)], 'cdb7b8')
        both(p, poly((20, 44), (16, 47), (18, 53), (24, 59), (27, 59), (22, 51)), ('c7e0f0', '86aacd', '466388'), right=1)
    # 높은 깃 + 브로치
    p.part(box(22, 43, 34, 46), CREAM, right=1)
    p.part(box(26, 45, 30, 48), GOLD, right=1); p.px(box(27, 46, 29, 47), '3f9c98'); p.px([(27, 46)], 'd8fff4')
    # 앞으로 내려 묶은 머리
    tail = poly((40, 38), (45, 38), (47, 45), (46, 53), (43, 58), (41, 52), (40, 45))
    p.part(tail, HAZEL, right=2, hi={(42, y) for y in range(41, 52)})
    p.part(box(40, 49, 46, 51), SKY, right=1)
    head(p, sk, dx, 42); cheeks(p, sk, dx, 1)
    eyes(p, 'open', dx, '4f8a5c', dark='2c5a44'); lashes(p, dx)
    mouth(p, 'smile', dx, 37)
    p.px([(28, 34), (29, 34)], sk[1])
    # 가르마를 탄 앞머리
    fr = poly((11, 34), (10, 22), (14, 13), (22, 8), (34, 8), (42, 13), (46, 22), (45, 34), (43, 36), (42, 28), (38, 22), (32, 17), (25, 20), (18, 25), (14, 30), (13, 36))
    p.part(fr, HAZEL, right=1, hi={(x, y) for x, y in fr if 12 <= y - abs(x - 25) // 4 <= 14 and 15 <= x <= 36 and x % 6})
    for a in (((31, 9), (31, 10), (31, 11), (30, 12), (30, 13), (30, 14)), ((37, 14), (38, 15), (39, 16), (40, 17), (41, 18), (42, 19)), ((22, 15), (21, 16), (20, 17), (19, 18), (18, 19), (17, 20))): p.px(a, HAZEL[2])
    p.px(box(18, 26, 22, 26) | {(17, 27)} | box(35, 26, 39, 26) | {(40, 27)}, HAZEL[2])
    if not bed:
        crown = poly((15, 15), (15, 8), (19, 3), (25, 1), (32, 1), (37, 3), (41, 8), (41, 15))
        p.part(crown, CREAM, right=3, hi=box(18, 5, 23, 8))
        p.part(box(15, 12, 41, 15), SKY, right=2, hi=box(16, 12, 28, 12))
        brim = poly((4, 18), (14, 15), (42, 15), (52, 18), (54, 21), (47, 21), (38, 18), (18, 18), (9, 21), (2, 21))
        p.part(brim, CREAM, right=2, hi=box(8, 17, 26, 17))
        p.part(poly((38, 10), (44, 7), (46, 11), (42, 13), (46, 17), (40, 17)), SKY, right=1)   # 리본
    # 두 손에 쥔 손수건 (기침은 배에서부터)
    if bed:
        p.part(poly((20, 51), (34, 50), (36, 59), (19, 59)), ('ffffff', 'ffffff', 'cdc4dc'), right=2)
        p.px([(23, 54), (24, 55), (31, 54), (30, 56)], 'cdc4dc')
        fist(p, 15, 53, sk, 7, 5); fist(p, 34, 53, sk, 7, 5)
    else:
        fist(p, 21, 54, sk, 7, 5); fist(p, 28, 54, sk, 7, 5)
    return p.im


# ── 이졸데: 투구를 벗어 옆구리에 낀 기사단 부단장. 바짝 빗어 넘긴 잿빛 금발 · 눈썹을 가른 흉터 · 얼음빛 눈
ASH = ('f2e6c8', 'c8b48c', '85704f')


def isolde():
    p = Pic(); dx = 1; sk = ('f6d2b4', 'c08a74', 'dd9a86')
    p.part(poly((13, 12), (42, 12), (45, 24), (44, 38), (41, 43), (14, 43), (11, 38), (10, 24)), ASH, right=3)
    neck(p, sk); coat(p, STEEL, 2)
    tab = poly((20, 48), (36, 48), (38, 59), (18, 59)); p.part(tab, ('ffffff', 'f2ece2', 'c4b8c4'), right=2)
    # 태양 문장
    p.px(box(26, 53, 30, 57), 'd6943a'); p.px(box(27, 54, 29, 56), 'ffd75e')
    p.px([(28, 50), (28, 51), (28, 59), (23, 55), (24, 55), (32, 55), (33, 55), (24, 51), (32, 51), (24, 59), (32, 59)], 'd6943a')
    # 목 갑옷 · 금테 어깨
    p.part(poly((20, 43), (36, 43), (39, 47), (36, 50), (20, 50), (17, 47)), STEEL, right=2, hi=box(20, 44, 29, 44)); p.px(box(20, 49, 36, 49), GOLD[1])
    for s in (0, 1):
        q = ell(2, 45, 18, 61); q = mir(q) if s else q
        p.part(q, STEEL, hi={(x, y) for x, y in q if (x, y - 2) not in q and 4 < x < 15})
        p.px({(x, y) for x, y in q if y in (52, 57)}, GOLD[1])
    ears(p, sk); head(p, sk, dx, 42)
    p.px({(16 + dx, 35), (17 + dx, 36), (39 + dx, 35), (38 + dx, 36)}, sk[1])
    eyes(p, 'angry', dx, '6fa8cc', dark='2f5a80'); lashes(p, dx - 0)
    brows(p, 'angry', dx, ASH[2], 25); mouth(p, 'flat', dx, 38)
    p.px([(28, 33), (28, 34), (29, 34)], sk[1])
    p.px([(36, 22), (36, 23), (37, 24), (37, 25), (37, 26), (38, 35), (38, 36)], 'b0605c')
    # 뒤로 넘긴 머리 (이마가 드러남)
    hr = poly((11, 34), (9, 22), (12, 12), (19, 6), (26, 4), (32, 4), (39, 7), (45, 14), (47, 24), (45, 34), (43, 33), (42, 25), (39, 20), (33, 18), (25, 20), (18, 21), (15, 25), (13, 33))
    p.part(hr, ASH, right=2, hi={(x, y) for x, y in hr if 7 <= y - abs(x - 27) // 4 <= 9 and 15 <= x <= 36 and x % 5})
    for x0, y0, x1, y1 in ((33, 17, 41, 9), (26, 19, 30, 8), (18, 20, 20, 10)): p.px({(round(x0 + (x1 - x0) * t / 20), round(y0 + (y1 - y0) * t / 20)) for t in range(21)}, ASH[2])
    # 옆구리의 투구
    hm = poly((38, 44), (41, 40), (50, 40), (54, 44), (54, 58), (50, 60), (40, 60), (38, 56)); p.part(hm, STEEL, right=3, hi={(41, y) for y in range(44, 55)})
    p.px(box(39, 47, 53, 48), K); p.px(box(38, 45, 54, 45) | {(46, y) for y in range(41, 59)}, GOLD[1])
    p.px([(42, 52), (42, 55), (44, 53), (50, 52), (50, 55), (48, 53)], K)
    p.part(box(45, 33, 47, 39) | box(43, 35, 49, 36), GOLD, right=1)
    return p.im


# ── 늑대인간 둘: 앞을 보는 둥근 얼굴 · 주둥이 · 어깨털
def wolf(fur, eye, scar):
    p = Pic()
    mane = poly((6, 59), (4, 50), (8, 46), (5, 40), (9, 37), (7, 30), (11, 27), (10, 18), (45, 18), (44, 27), (48, 30), (46, 37), (50, 40), (47, 46), (51, 50), (49, 59))
    p.part(mane, fur, right=3, hi={(x, y) for x, y in mane if (x * 2 + y) % 11 == 0 and x < 34})
    for s in (0, 1):   # 귀
        e = poly((9, 21), (10, 3), (13, 2), (22, 14), (16, 22)); i = poly((12, 18), (13, 8), (18, 15))
        p.part(mir(e) if s else e, fur, right=2); p.px(mir(i) if s else i, 'c98a92')
    f = poly((14, 17), (21, 11), (34, 11), (41, 17), (45, 28), (41, 36), (36, 43), (19, 43), (14, 36), (10, 28)); p.part(f, fur, right=2, low=2)
    for s in (0, 1):   # 볼털
        c = poly((12, 26), (6, 31), (11, 32), (8, 37), (15, 38), (17, 32)); p.part(mir(c) if s else c, fur, right=1)
    p.px(poly((18, 25), (24, 27), (25, 33), (18, 33)) | mir(poly((18, 25), (24, 27), (25, 33), (18, 33))), fur[0])
    mz = poly((21, 31), (34, 31), (38, 37), (34, 43), (28, 45), (27, 45), (21, 43), (17, 37)); p.part(mz, ('ffffff', fur[0], fur[1]), right=1, low=2)
    p.part(poly((24, 30), (31, 30), (30, 34), (28, 35), (27, 35), (25, 34)), ('6a5a78', '2c2338', '1b1020'), right=1, line=False); p.px([(25, 31), (26, 31)], '8a7a98')
    p.px({(27, 36), (28, 36), (27, 37), (28, 37)}, K)
    p.px(box(21, 39, 26, 39) | box(29, 39, 34, 39) | {(20, 38), (35, 38), (27, 38), (28, 38)}, K)
    for x in (22, 33): p.px([(x, 40), (x, 41)], 'ffffff')
    for s in (0, 1):   # 사람처럼 뜬 눈
        e = box(16, 25, 20, 29); p.px(mir(e) if s else e, K)
        g = box(16, 26, 20, 28); p.px(mir(g) if s else g, eye[1]); w = {(17, 26), (17, 27)} if not s else {(36, 26), (36, 27)}
        p.px({(18, 26), (18, 27), (18, 28)} if not s else {(37, 26), (37, 27), (37, 28)}, K); p.px(w, 'ffffff')
    for x in (15, 16, 17, 18, 19, 20, 21): p.px([(x, 22 + (x - 15) // 3), (W - 1 - x, 22 + (x - 15) // 3)], fur[2])
    p.px(box(27, 13, 28, 18) | box(23, 14, 23, 17) | box(32, 14, 32, 17), fur[2])
    if scar: p.px([(37, 19), (37, 20), (38, 21), (38, 22), (38, 30), (39, 31), (39, 32)], 'b0605c')
    return p


def astra():
    """은갈기 부락의 주인: 은빛 갈기 · 얼음빛 눈 · 한쪽 눈의 흉터 · 송곳니를 꿴 금목걸이 · 털 망토의 남색 띠"""
    fur = ('ffffff', 'c6cede', '7f88a6'); p = wolf(fur, ('d8f6ff', '7cc8f0'), True)
    for s in (0, 1):   # 어깨로 흘러내린 갈기
        m = poly((10, 44), (17, 46), (22, 52), (20, 59), (3, 59), (5, 51)); p.part(mir(m) if s else m, fur, right=2, hi={(x, y) for x, y in m if (x + y) % 6 == 0} if not s else None)
    p.part(poly((21, 49), (34, 49), (37, 59), (18, 59)), ('6f86c0', '3e5088', '263058'), right=2)
    n = {(x, 48 + (x - 14) * (41 - x) // 46) for x in range(14, 42)}; n |= {(x, y + 1) for x, y in n}; p.part(n, GOLD, right=0)
    for x, y in ((17, 51), (22, 54), (27, 55), (32, 54), (37, 51)): p.part({(x, y), (x + 1, y), (x, y + 1), (x + 1, y + 1), (x, y + 2)}, CREAM, right=1)
    p.part(box(8, 11, 10, 13), GOLD, right=1)   # 귀고리
    return p.im


def grey():
    """쫓겨난 늑대인간 그레이: 재 묻은 갈색 털 · 호박빛 눈 · 접힌 한쪽 귀 · 해진 목도리"""
    fur = ('b9a79c', '7c6a66', '483c44'); p = wolf(fur, ('ffe89a', 'f0b43c'), False)
    p.im.paste((0, 0, 0, 0), (39, 0, 56, 15))
    p.part(poly((36, 13), (42, 8), (49, 12), (50, 17), (45, 17), (41, 21)), fur, right=2); p.px([(43, 12), (44, 13), (45, 14), (46, 14)], 'c98a92')
    sc = poly((12, 46), (20, 44), (35, 44), (43, 46), (45, 52), (36, 55), (19, 55), (10, 52)); p.part(sc, ('a8c0a0', '66836c', '3c5248'), right=2, hi={(x, y) for x, y in sc if (x + y) % 7 == 0 and x < 32})
    p.part(poly((16, 52), (23, 53), (21, 59), (15, 59)), ('a8c0a0', '66836c', '3c5248'), right=1)
    p.px(box(34, 48, 38, 51), '8a5838'); p.px([(33, 47), (39, 47), (33, 52), (39, 52), (35, 49), (37, 50)], 'd8b890')   # 기운 자국
    return p.im


# ── 오도: 반쯤 비치는 수도원장. 주교관 · 빛나는 눈 · 종이 달린 지팡이
def odo():
    p = Pic(); dx = 1; sk = ('c8f4ea', '7cc4bc', '9adcd0'); HAIR = ('eafffa', 'a6dcd6', '5c9a9c'); ROBE = ('e8ead8', 'b4baa8', '747c78')
    p.part(poly((12, 20), (43, 20), (46, 36), (44, 48), (11, 48), (9, 36)), HAIR, right=3)
    neck(p, sk); coat(p, ROBE, 1)
    both(p, poly((20, 45), (16, 47), (18, 59), (24, 59)), GOLD, right=1)
    p.px({(x, y) for x in (20, 35) for y in (51, 52, 56, 57)}, 'c08a30')
    head(p, sk, dx, 42)
    p.px({(16 + dx, 35), (17 + dx, 36), (39 + dx, 35), (38 + dx, 36)}, sk[1])
    for x in (18 + dx, 34 + dx):   # 눈동자 없는 눈
        p.px(box(x - 1, 27, x + 4, 32), '2c6a72'); p.px(box(x, 28, x + 3, 31), 'e0fffa'); p.px(box(x + 1, 29, x + 2, 30), 'ffffff')
    brows(p, 'sad', dx, HAIR[0], 24); brows(p, 'sad', dx, HAIR[2], 23)
    p.px([(28, 32), (28, 33), (28, 34), (29, 34)], sk[1])
    bd = poly((14, 34), (18, 38), (24, 36), (29, 38), (34, 36), (39, 38), (43, 34), (42, 44), (38, 52), (31, 58), (28, 59), (25, 58), (19, 52), (15, 44)); p.part(bd, HAIR, right=2, hi={(x, y) for x, y in bd if x in (20, 25, 30) and 41 < y < 53})
    p.px({(x, y) for x, y in bd if x in (23, 28, 34) and 44 < y < 56}, HAIR[2]); p.px(box(26, 40, 31, 40), '2c6a72')
    mt = poly((12, 22), (11, 13), (18, 6), (27, 0), (30, 0), (39, 6), (46, 13), (45, 22)); p.part(mt, ROBE, right=3, hi={(x, y) for x, y in mt if x in (15, 16) and y > 9})
    p.part(box(12, 19, 45, 22), GOLD, right=2, hi=box(13, 19, 28, 19)); p.part(box(27, 3, 30, 18), GOLD, right=1); p.part(box(22, 9, 35, 11), GOLD, right=1); p.px(box(28, 9, 29, 11), '3f9c98')
    # 지팡이 + 작은 종
    p.part(box(49, 26, 50, 59), ('c08a5c', '8a5838', '5a3428'), right=1)
    p.part((ell(43, 15, 54, 27) - ell(46, 18, 51, 24)) - box(42, 22, 46, 28), GOLD, right=1)
    p.part(poly((44, 26), (46, 26), (48, 31), (42, 31)), GOLD, right=1); p.px([(45, 32)], K)
    fist(p, 46, 46, sk, 7, 5)
    # 아래로 갈수록 비침 (망령)
    for y in range(50, H):
        for x in range(W):
            r, g, b, a = p.im.getpixel((x, y))
            if a: p.im.putpixel((x, y), (r, g, b, 255 - (y - 49) * 14))
    return p.im


# ── 로완: 수도원에서 북을 치던 자경단원. 밀짚모자 · 짧은 수염 · 조끼 · 북과 북채
STRAW = ('ffe6a0', 'd9a94e', '93682e')


def rowan():
    p = Pic(); dx = 1; sk = ('f6c698', 'c08468', 'e8907c'); HR = ('a86a4a', '70432f', '432824')
    neck(p, sk); coat(p, ('efe4cc', 'c8b698', '8c7a68'), 0)
    both(p, poly((20, 45), (12, 48), (12, 59), (23, 59), (22, 50)), ('a87050', '784832', '4a2a26'), right=1)
    ears(p, sk); head(p, sk, dx, 43); cheeks(p, sk, dx, 1)
    bd = poly((13, 33), (17, 38), (23, 37), (28, 38), (34, 37), (40, 38), (43, 33), (41, 42), (35, 47), (21, 47), (15, 42)); p.part(bd, HR, right=2, hi=box(18, 40, 23, 40))
    eyes(p, 'open', dx, '7a5230', dark='40281c'); brows(p, 'sad', dx, HR[1], 25); p.art(26, 41, 'K....K\n.KKKK.')
    p.px([(28, 34), (28, 35), (29, 35)], sk[1])
    p.part(poly((12, 30), (11, 20), (44, 20), (45, 30), (42, 27), (39, 22), (33, 24), (27, 22), (20, 25), (15, 23), (14, 30)), HR, right=1)
    crown = poly((15, 16), (16, 8), (21, 4), (35, 4), (40, 8), (41, 16)); p.part(crown, STRAW, right=3, hi={(x, y) for x, y in crown if (x + y) % 4 == 0 and x < 33})
    p.part(box(15, 13, 41, 16), RED, right=2)
    br = poly((3, 21), (13, 16), (43, 16), (53, 21), (52, 24), (41, 20), (15, 20), (4, 24)); p.part(br, STRAW, right=2, hi={(x, y) for x, y in br if (x * 2 + y) % 7 == 0})
    # 북 + 북채 둘
    dr = poly((16, 51), (40, 51), (39, 61), (17, 61)); p.part(dr, RED, right=3); p.part(ell(15, 46, 41, 54), ('fff8e6', 'f0dcb4', 'b89878'), right=2)
    p.px({(x, 56 + abs(x % 6 - 3)) for x in range(18, 39)}, GOLD[1])
    for s in (0, 1):
        st = {(9 + k, 50 - k // 4) for k in range(13)} | {(9 + k, 51 - k // 4) for k in range(13)} | box(21, 46, 23, 48)
        p.part(mir(st) if s else st, ('e8c078', 'b5833d', '7a5228'), right=1)
    fist(p, 6, 49, sk, 7, 5); fist(p, 43, 49, sk, 7, 5)
    return p.im


# ── 드워프 둘
def bron():
    """강철수염 브론: 구리 왕관 · 은빛 겹 수염과 금 고리 · 짙은 눈썹 · 계산하는 눈 · 털 망토 · 외상 장부"""
    p = Pic(); dx = 1; sk = ('f0b088', 'b06a54', 'd88070'); ST = ('f4f6fc', 'b4bccc', '6e7690'); CU = ('f0a070', 'b8683e', '743a28'); FUR = ('c8b088', '8a6f50', '544038')
    p.part(poly((9, 18), (46, 18), (49, 34), (50, 52), (5, 52), (6, 34)), ST, right=3)
    coat(p, ('a86a50', '743f38', '482430'), 4)
    both(p, ell(-2, 44, 15, 62), FUR, hi={(x, y) for x, y in ell(-2, 44, 15, 62) if (x * 2 + y) % 5 == 0})
    ears(p, sk); head(p, sk, dx, 42); cheeks(p, sk, dx, 1)
    eyes(p, 'half', dx, '8a6a2a', dark='4a3414')
    for s in (0, 1):
        b = poly((15, 27), (17, 23), (24, 25), (26, 28), (20, 27)); p.part(mir(b) if s else b, ST, right=1)
    p.part(ell(24, 31, 32, 37), (sk[0], sk[2], sk[1]), right=1, hi={(26, 32), (27, 32), (26, 33)})
    bd = poly((11, 31), (15, 37), (22, 38), (28, 40), (34, 38), (41, 37), (45, 31), (47, 44), (43, 54), (35, 61), (21, 61), (13, 54), (9, 44)); p.part(bd, ST, right=2, hi={(x, y) for x, y in bd if x in (15, 21, 29) and y > 41})
    p.px({(x, y) for x, y in bd if x in (18, 24, 32, 38) and y > 43}, ST[2])
    both(p, poly((28, 37), (22, 36), (14, 40), (11, 44), (18, 44), (26, 42)), ST, right=1); p.px(box(26, 43, 31, 43), K)
    for x in (16, 27, 37): p.part(box(x, 52, x + 3, 54), GOLD, right=1)
    cr = poly((11, 21), (9, 8), (16, 13), (20, 4), (25, 12), (28, 2), (32, 12), (37, 4), (41, 13), (48, 8), (46, 21)); p.part(cr, CU, right=2, hi={(x, y) for x, y in cr if (x - 1, y) not in cr})
    p.part(box(11, 18, 46, 22), CU, right=2, hi=box(12, 18, 30, 18))
    for x, g in ((16, '3f9c98'), (27, 'ffd75e'), (38, '3f9c98')): p.part(box(x, 19, x + 3, 21), (g, g, '1f5a60' if g[0] == '3' else 'c08a30'), right=1)
    # 외상 장부
    p.part(box(37, 50, 50, 60), ('d0705a', '94404a', '5a2434'), right=2, hi=box(37, 50, 50, 50)); p.part(box(40, 53, 47, 55), CREAM, right=1); fist(p, 33, 54, sk, 7, 5)
    return p.im


def hargan():
    """그림발트: 털모자 · 두 갈래로 땋은 주황 수염 · 솔빛 망토 · 열린 문을 그린 둥근 방패 · 미안한 눈썹"""
    p = Pic(); dx = 1; sk = ('f4bc94', 'b87860', 'e08a78'); BD = ('ffab62', 'd06c2c', '843a20'); IR = ('b4bcd0', '6c7690', '3e465e'); CU = ('f0a070', 'b8683e', '743a28')
    p.part(poly((10, 24), (45, 24), (47, 42), (44, 52), (11, 52), (8, 42)), BD, right=3)
    PINE = ('6cb0a4', '3a7c78', '245456'); FUR = ('d8caa8', '9a8a70', '5a4c40'); LT = ('c08a5c', '8a5838', '5a3428')
    coat(p, PINE, 3)
    col = poly((10, 47), (18, 44), (38, 44), (46, 47), (47, 53), (9, 53)); p.part(col, FUR, hi={(x, y) for x, y in col if (x + y) % 4 == 0})
    ears(p, sk); head(p, sk, dx, 42); cheeks(p, sk, dx, 1)
    eyes(p, 'open', dx, '4a80a0', dark='28485e')
    for s in (0, 1):
        b = poly((16, 26), (18, 24), (25, 23), (25, 25), (19, 27)); p.part(mir(b) if s else b, BD, right=1, line=False)
    p.part(ell(25, 32, 31, 37), (sk[0], sk[2], sk[1]), right=1, hi={(26, 33), (27, 33)})
    bd = poly((12, 31), (15, 37), (22, 38), (28, 39), (34, 38), (41, 37), (44, 31), (45, 42), (40, 50), (28, 54), (16, 50), (11, 42)); p.part(bd, BD, right=2, hi={(x, y) for x, y in bd if (x - y // 2) % 8 == 0 and x < 34})
    both(p, poly((28, 37), (21, 37), (14, 41), (19, 43), (27, 42)), BD, right=1); p.px(box(26, 43, 31, 43), K)
    for s in (0, 1):
        for i in range(4): b = ell(19 + i % 2, 44 + i * 4, 25 + i % 2, 48 + i * 4); p.part(mir(b) if s else b, BD, right=1)
    h = poly((9, 22), (9, 14), (15, 6), (23, 2), (34, 2), (42, 6), (48, 14), (48, 22)); p.part(h, LT, right=3, hi={(x, y) for x, y in h if 7 <= y - abs(x - 24) // 4 <= 9 and 14 <= x <= 25})
    p.px({(28, y) for y in range(3, 17)} | {(17, y) for y in range(8, 17)} | {(39, y) for y in range(8, 17)}, LT[2])
    fr = poly((6, 20), (10, 16), (47, 16), (51, 20), (50, 25), (7, 25)); p.part(fr, FUR, right=2, hi={(x, y) for x, y in fr if (x * 2 + y) % 5 == 0})
    sh = ell(36, 41, 62, 67); p.part(sh, CU, right=3); p.part(ell(39, 44, 59, 64), PINE, right=2)
    p.part(box(44, 51, 54, 62) | box(46, 49, 52, 50), ('ffffff', 'eee4ce', 'b8a890'), right=1); p.part(box(47, 54, 51, 62), ('fff2b8', 'ffc24a', 'e8762a'), right=1)
    p.px([(40, 47), (43, 43), (50, 42), (38, 54), (40, 59)], 'ffd75e')
    return p.im


# ── 카시안: 제국 기사의 검은 갑옷을 입은 뱀파이어. 묶은 검은 머리 · 뾰족 귀 · 잠 못 잔 붉은 눈 · 은창
def cassian():
    p = Pic(); dx = 1; sk = ('f4e2e2', 'bc98ac', 'd8a8b0'); HR = ('6a6284', '35304a', '1d1a2c'); SC = ('d0505c', '8e2a3c', '541a30')
    p.part(poly((12, 14), (43, 14), (46, 28), (48, 42), (44, 51), (11, 51), (8, 42), (10, 28)), HR, right=3, hi={(10, y) for y in range(33, 45)})
    neck(p, sk); coat(p, DARKSTEEL, 2)
    for s in (0, 1):
        q = ell(3, 46, 18, 61); q = mir(q) if s else q; p.part(q, DARKSTEEL, hi={(x, y) for x, y in q if (x, y - 1) not in q and 5 < x < 14}); p.px({(x, y) for x, y in q if y in (52, 57)}, 'b8b2c8')
    p.part(poly((24, 50), (32, 50), (34, 59), (22, 59)), ('5c5666', '35303c', '201c28'), right=1); p.px({(28, y) for y in range(51, 60, 3)}, 'b8b2c8')
    for s in (0, 1):
        ear = poly((13, 28), (9, 26), (5, 24), (7, 29), (10, 32), (13, 33)); p.part(mir(ear) if s else ear, (sk[0], sk[0], sk[1]), right=1); inn = {(9, 28), (10, 29), (10, 30)}; p.px(mir(inn) if s else inn, sk[2])
    head(p, sk, dx, 43)
    p.part(poly((16, 44), (40, 44), (43, 49), (35, 53), (21, 53), (13, 49)), SC, right=2, hi=box(18, 45, 27, 45)); p.part(poly((34, 50), (40, 49), (42, 59), (36, 59)), SC, right=1)
    eyes(p, 'half', dx, 'c8344a', dark='6e1830'); p.px(box(19, 34, 22, 34) | box(35, 34, 38, 34), sk[1])
    brows(p, 'sad', dx, HR[1], 26); mouth(p, 'flat', dx, 39); p.px([(28, 34), (28, 35), (29, 35)], sk[1])
    fr = poly((11, 38), (9, 24), (12, 13), (20, 6), (26, 4), (32, 4), (39, 7), (45, 14), (47, 25), (45, 38), (42, 32), (41, 24), (36, 19), (34, 26), (31, 30), (29, 22), (24, 18), (21, 27), (18, 23), (15, 30), (13, 38))
    p.part(fr, HR, right=1, hi={(x, y) for x, y in fr if 10 <= y - abs(x - 25) // 5 <= 11 and 15 <= x <= 33 and x % 6})
    for x0, y0, x1, y1 in ((22, 11, 18, 21), (30, 12, 31, 24), (38, 12, 43, 26)): p.px({(round(x0 + (x1 - x0) * t / 20), round(y0 + (y1 - y0) * t / 20)) for t in range(21)}, HR[2])
    # 은창
    p.part(box(50, 14, 51, 59), ('b0744c', '7a4634', '482634'), right=1); p.part(poly((50, 0), (51, 0), (54, 9), (51, 14), (50, 14), (47, 9)), ('ffffff', 'dce4f0', '9aa6c0'), right=2, hi={(50, y) for y in range(2, 13)}); p.part(box(48, 15, 53, 16), GOLD, right=1)
    fist(p, 46, 48, ('5c5666', '35303c', '201c28'), 8, 6)
    return p.im


ALL = {'evern': evern, 'evern_bed': lambda: evern(True), 'isolde': isolde, 'astra': astra, 'grey': grey, 'odo': odo, 'rowan': rowan, 'bron': bron, 'hargan': hargan, 'cassian': cassian}
if __name__ == '__main__':
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    for n, f in ALL.items():
        if not sys.argv[2:] or n in sys.argv[2:]:
            f().resize((W * 6, H * 6), Image.NEAREST).save(f'{out}/{n}.png')

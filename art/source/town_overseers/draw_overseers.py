"""이름 있는 감독관 도트 (2026-12-24): 볼크 · 리라 · 핀치 · 마르타 · 루 · 오스릭.
특별 동료 (../town_companions/draw_companions.py)의 붓 · 색 · 크기를 그대로 씀. 차이 = 무기 대신 맡은 일의 연장 (망치 · 토끼 · 장부 · 국자 · 나뭇가지 · 피 병).
한 칸 40×40, 발바닥 = 맨 아래 줄, 가로 가운데 = 20. 시트 160×120: 가로 서기 · 걸음 1 · 걸음 2 · 팔 없는 몸, 세로 앞 · 옆 (오른쪽) · 뒤.
python draw_overseers.py <저장할 폴더>  (게임에 바로 넣으려면 assets/pixel)"""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'town_companions'))
import draw_companions as D
from draw_companions import (K, FRONT, SIDE, BACK, R, SKIN, HEAD, LEATHER, Cel, dome, eyes, face, legs, skirt, torso, arm, side_arm, cape, belt, line, quiver)

R.update(
    chest=('a85c3c', '74382c', '46222a'), rust=('ee7a44', 'c04a30', '7c2a30'), ash=('f2f0f8', 'c0bcd2', '807c9c'), wolf=('a8b6d2', '7484aa', '485478'),
    honey=('ffd468', 'e49a34', '9c5630'), plum=('b45c9c', '7e3a78', '4a224e'), mustard=('f0bc58', 'c08434', '7c5030'), moss=('5cae68', '2f7850', '1c4a40'),
    apron=('b87a50', '8a5238', '58302c'), hide=('c49468', '946444', '5c3c34'), wine=('d85868', '9c2c48', '5c1a34'), pine=('5a8c80', '34605c', '1e3c40'))

def bare_arm(k, side, sk, sleeve, glove, dy=0):
    """걷어붙인 팔: 소매 1줄 · 맨살 · 장갑. 손 자리를 돌려줌"""
    x = 10 if side == 0 else 27; y = 25 + dy
    m = (sleeve[1], sleeve[2], sleeve[2]) if side else sleeve
    k.blob(y, [(x + (0 if side else 1), x + (2 if not side else 1)), (x, x + 2)], m, 1, 1)
    k.box(x, y + 2, 3, 3, SKIN[sk][0]); k.box(x + 2, y + 2, 1, 3, SKIN[sk][1])
    k.box(x, y + 5, 3, 2, glove[1]); k.row(y + 5, x, x + 1, glove[0]); k.end()
    return x, y + 5

def later(f):
    """앞 · 옆모습의 연장은 머리보다 앞에: 몸을 그리며 모아 두었다가 맨 끝에 그림"""
    def g(k, v, st, arms):
        k.late = []; f(k, v, st, arms)
        k.part = 'side' if v == SIDE else 'body'
        for t in k.late: t()
    g.__name__ = f.__name__; return g
def hold(k, v, tool, x, y, col):
    def t(): tool(); fist(k, x, y, col)
    t() if v == BACK else k.late.append(t)

def chin(k, line, sk):
    """머리색 외곽선이 턱 밑에서 수염처럼 보이지 않게 살색 그늘로"""
    p = k.im.load(); skin = {D.c(q) for q in SKIN[sk]} | {D.c('a8503e')}
    for y in range(20, D.N):
        for x in range(D.N):
            if p[x, y] == D.c(line) and p[x, y - 1] in skin: p[x, y] = D.c(SKIN[sk][1])

def fist(k, x, y, col): k.box(x, y, 3, 2, col); k.end()

# ── 볼크: 대장장이. 붉은 두건 · 짧은 수염 · 그을린 가죽 앞치마 · 큰 망치. 겁 많은 눈썹
@later
def volk(k, v, st, arms):
    H, sk, A, S = R['chest'], 'tan', R['apron'], R['slate']
    def hammer(x, y, f=1):
        """자루를 쥐고 머리를 위로"""
        k.art(x - 3, y - 11, """
.sssss.
sSSMMMd
sSMMMMd
sMMMMdd
.ddddd.
...l...
...lm..
...lm..
...lm..
...lm..
...lm..
...lm..
...lm..
...m...""", s='ffffff', S='d6daea', M='a0a8c4', d='5c6288', l=LEATHER[0], m=LEATHER[2]); k.end()
    legs(k, v, st, R['night'], LEATHER)
    torso(k, v, S)
    if v == FRONT:
        for y in range(25, 32): k.row(y, 15 if y > 26 else 17, 24 if y > 26 else 22, A[1])
        for y in range(25, 31): k.px(15 if y > 26 else 17, y, A[0])
        k.px(24, 28, A[2]); k.px(24, 30, A[2]); k.row(27, 17, 22, A[0])
        line(k, [(17, 24), (22, 24)], A[2]); k.px(20, 29, A[2]); k.px(22, 30, '3a2428'); k.px(17, 30, '3a2428')
    elif v == SIDE:
        for y in range(25, 32): k.row(y, 20 if y > 26 else 22, 23, A[1])
        k.row(29, 16, 20, A[2])
    else:
        k.row(29, 14, 25, A[2]); line(k, [(17, 24), (17, 25), (22, 24), (22, 25)], A[1]); k.px(19, 30, A[1]); k.px(20, 30, A[1]); k.px(20, 31, A[2])
    k.end()
    if v != BACK:   # 앞치마 자락이 무릎까지
        a, b = (15, 24) if v == FRONT else (19, 23)
        k.blob(32, [(a, b), (a, b), (a, b)], A, 1, 1); k.end()
    if v == SIDE:
        if arms:
            x, y = side_arm(k, st, S, (SKIN[sk][0], SKIN[sk][0], SKIN[sk][1]), sk, 3); hold(k, v, lambda x=x, y=y: hammer(x + 5, y + 2), x, y, LEATHER[1])
    elif arms:
        l, r = (1, 0) if v == BACK else (0, 1)
        bare_arm(k, l, sk, S, LEATHER, -(st == 2))
        x, y = bare_arm(k, r, sk, S, LEATHER, -(st == 1) - 1); hold(k, v, lambda x=x, y=y: hammer(x + (5 if r else -3), y + 2), x, y, LEATHER[1])
    dome(k, H)
    if v == BACK:
        for x in (13, 16, 20, 23, 26): line(k, [(x, y) for y in range(17, 23)], H[2])
    k.end()
    if v != BACK:
        face(k, v, sk, '5a3424', top=14, mouth=None)
        if v == FRONT:
            for y, a, b in ((19, 13, 13), (19, 26, 26), (20, 13, 15), (20, 24, 26), (21, 13, 26), (23, 15, 24)): k.row(y, a, b, H[1])
            k.row(20, 17, 22, H[1]); k.row(21, 18, 21, 'c8705a'); k.row(23, 16, 23, H[2]); k.px(15, 21, H[0]); k.px(18, 23, H[1]); k.px(17, 20, H[0])
            k.px(26, 15, '9adcff'); k.px(26, 17, '5fb4f0')   # 식은땀
            k.px(14, 19, '8a5a4c')   # 검댕
        else:
            line(k, [(23, 15), (24, 15), (25, 16)], H[2])
            for y, a, b in ((20, 19, 20), (21, 19, 28), (23, 20, 25)): k.row(y, a, b, H[1])
            k.row(20, 25, 28, H[1]); k.row(21, 26, 27, 'c8705a'); k.px(21, 17, '9adcff'); k.px(21, 18, '5fb4f0'); k.row(23, 20, 25, H[2]); k.px(21, 22, H[0]); k.px(22, 20, '6a4a44')
        k.end(H[2])
    # 두건 (이마 위 전부)
    W = R['wine']
    dome(k, W, half=[5, 7, 8, 9, 9, 9])
    for x, y in ((15, 11), (19, 9), (23, 10), (21, 12), (26, 12), (17, 13)): k.px(x, y, 'f8d8c8')
    k.end(W[2])
    if v == FRONT: k.art(28, 12, "ww.\nwdw\n.w.\n..d", w=W[1], d=W[2]); k.end()
    elif v == SIDE: k.art(7, 13, ".ww\nwwd\n.wd\nw.."  , w=W[1], d=W[2]); k.end()
    else: k.art(17, 13, "ww.ww\n.www.\nwd.dw\nw...w", w=W[0], d=W[2]); k.end()

# ── 리라: 사냥막. 초록 두건 · 붉은 앞머리와 옆머리 · 등에 멘 활 · 은 목걸이 (기사단 견습) · 잡은 토끼
@later
def lira(k, v, st, arms):
    H, G, sk = R['rust'], R['moss'], 'fair'
    def hare(x, y, f=1):
        k.art(x - 2, y, """
.f..f.
.fp.fp
.ff.ff
.ffFFd
.fKFKd
..fFd.
.ffFFd
.fwwFd
.fwwFd
..f.d.""", f='fff0dc', F='dcbc98', d='a07c60', w='ffffff', p='f0a4a0', K='3a2428'); k.end()
    if v != BACK: quiver(k, v, 'f06a5c')
    if v != BACK: cape(k, v, G, st, torn=False)
    legs(k, v, st, R['dark'], R['hide'])
    torso(k, v, R['cream'])
    if v == FRONT:
        for y in range(25, 32):
            k.row(y, 14, 16, R['hide'][1]); k.row(y, 22, 25, R['hide'][1]); k.px(14, y, R['hide'][0]); k.px(25, y, R['hide'][2])
        k.box(19, 26, 2, 2, 'eef2ff'); k.px(20, 27, '8c96b8')
    elif v == SIDE:
        for y in range(25, 32): k.row(y, 16, 21, R['hide'][1])
    belt(k, v, buckle='eceaf4'); a, b = (14, 25) if v != SIDE else (16, 23)
    k.row(32, a, b, R['hide'][1]); k.row(33, a, b, R['hide'][2]); k.end()
    if v == BACK: cape(k, v, G, st, torn=False); quiver(k, v, 'f06a5c')
    if v == SIDE:
        if arms: x, y = side_arm(k, st, G, LEATHER, sk, 3); hold(k, v, lambda x=x, y=y: hare(x + 1, y - 4), x, y - 1, SKIN[sk][0])
    elif arms:
        l, r = (1, 0) if v == BACK else (0, 1)
        arm(k, v, l, G, LEATHER, sk, -(st == 2))
        x, y = arm(k, v, r, G, LEATHER, sk, -(st == 1) - 1); hold(k, v, lambda x=x, y=y: hare(x + (2 if r else -1), y - 4), x, y - 1, SKIN[sk][0])
    dome(k, G); k.part = 'head'
    k.row(7, 18, 21, G[1]) if v != SIDE else (k.row(7, 13, 17, G[1]), k.row(9, 9, 11, G[1]))
    if v == BACK:
        line(k, [(20, y) for y in range(8, 21)], G[2])
        k.row(24, 15, 24, G[1]); k.row(25, 17, 22, G[2])
        for x in (13, 26): line(k, [(x, y) for y in range(17, 22)], G[2])
    k.end()
    if v == BACK: return
    face(k, v, sk, '3c7ad0', top=14, mouth='d0606a')
    if v == FRONT:
        for y, a, b in ((13, 14, 25), (14, 13, 26), (15, 13, 18), (15, 22, 26), (16, 13, 14), (16, 25, 26)): k.row(y, a, b, H[1])
        line(k, [(15, 13), (16, 13), (17, 13), (15, 14), (22, 14), (23, 13)], H[0]); line(k, [(19, 14), (18, 15), (22, 15), (16, 15), (20, 14)], H[2])
        for x in (12, 27): line(k, [(x, y) for y in range(15, 24)], H[1])
        line(k, [(13, 21), (13, 22), (13, 23), (26, 21), (26, 22), (26, 23)], H[1]); line(k, [(12, 24), (27, 24)], H[2])
        for x in (17, 22): k.px(x, 20, 'e09a80')   # 주근깨
    else:
        for y, a, b in ((13, 19, 26), (14, 19, 27), (15, 19, 23), (16, 19, 21), (17, 19, 20), (18, 19, 20), (19, 19, 20), (20, 19, 20), (21, 19, 20), (22, 19, 20), (23, 19, 20)): k.row(y, a, b, H[1])
        line(k, [(21, 13), (22, 13), (20, 14)], H[0]); line(k, [(23, 15), (21, 16), (20, 23), (25, 14)], H[2]); k.px(25, 20, 'e09a80')
    k.end(G[2])

# ── 핀치: 징세소. 가르마 탄 은발 · 금테 안경 · 귀에 깃펜 · 겨자색 조끼 · 붉은 장부 · 돈주머니
@later
def finch(k, v, st, arms):
    H, M, sk = R['ash'], R['mustard'], 'light'
    def book(x, y):
        k.art(x - 3, y - 4, """
rrrrrr.
rRRRRdp
rRyyRdp
rRyyRdp
rRRRRdp
rRRRRdp
ddddddp
.pppppp""", r='f07868', R='c42c42', d='7e1a34', y='ffd75e', p='fff4dc'); k.end()
    legs(k, v, st, R['night'], R['black'])
    torso(k, v, M)
    if v == FRONT:
        for i, y in enumerate(range(24, 28)): k.row(y, 17 + i // 2, 22 - i // 2, 'fffaf0')
        k.box(19, 24, 2, 2, 'c42c42'); k.px(19, 26, '7e1a34'); k.px(20, 26, 'c42c42')
        for y in (28, 30): k.px(19, y, 'ffe9a0')
        line(k, [(22, 29), (23, 30), (24, 29)], 'ffe08a')    # 시곗줄
    elif v == SIDE: k.row(24, 21, 23, 'fffaf0'); k.px(23, 25, 'c42c42')
    else: k.row(29, 15, 24, M[2]); k.px(19, 30, 'ffe08a')
    a, b = (14, 25) if v != SIDE else (16, 23); k.row(31, a, b, M[2]); k.end()
    if v != BACK:   # 돈주머니
        x = 14 if v == FRONT else 17
        k.art(x - 1, 30, ".yy.\nhmmd\nhmmd\n.dd.", y='ffd75e', h=R['hide'][0], m=R['hide'][1], d=R['hide'][2]); k.end()
    W = R['cream']; cuff = R['night']
    if v == SIDE:
        if arms: x, y = side_arm(k, st, W, cuff, sk, 4); hold(k, v, lambda x=x, y=y: book(x + 3, y), x, y, SKIN[sk][0])
    elif arms:
        l, r = (1, 0) if v == BACK else (0, 1)
        arm(k, v, l, W, cuff, sk, -(st == 2))
        x, y = arm(k, v, r, W, cuff, sk, -(st == 1) - 1); book(x + (4 if r else -1), y); fist(k, x, y, SKIN[sk][0])
    half = HEAD[:-2] + [6, 5] if v == BACK else HEAD
    dome(k, H, half=half)
    if v == BACK:
        line(k, [(16, y) for y in range(8, 13)], H[2])
        for x in (13, 17, 21, 25): line(k, [(x, y) for y in range(16, 21)], H[2])
    k.end()
    def quill(x, y, f=1): k.art(x, y, "....w\n...ww\n..wwg\n..wgg\n.wwg.\n.wg..\n.q...\nq....", w='8ad0f8', g='4a86d8', q='fff4dc') if f > 0 else k.art(x, y, "w....\nww...\ngww..\nggw..\n.gww.\n..gw.\n...q.\n....q", w='8ad0f8', g='4a86d8', q='fff4dc'); k.end()
    if v == BACK: quill(8, 8, -1); return
    face(k, v, sk, '4a78b0', top=13, mouth=None)
    if v == FRONT:
        for y, a, b in ((13, 13, 15), (13, 18, 26), (14, 13, 14), (14, 21, 26), (15, 13, 13), (15, 24, 26), (16, 26, 26)): k.row(y, a, b, H[1])
        line(k, [(16, 9), (16, 10), (16, 11), (17, 12), (18, 13), (20, 14), (21, 14), (23, 15)], H[2]); line(k, [(19, 11), (21, 11), (22, 12), (20, 12)], H[0])
        Y = 'e8a83e'   # 금테 안경
        for x in (13, 22): k.row(16, x, x + 4, Y); k.row(20, x, x + 4, Y); line(k, [(x, 17), (x, 18), (x, 19), (x + 4, 17), (x + 4, 18), (x + 4, 19)], Y)
        for x in (14, 23):
            for y in (17, 18, 19): k.row(y, x, x + 2, 'dff2ff')
            k.px(x + 1, 17, K); k.px(x + 1, 18, K); k.px(x + 1, 19, '4a78b0')
        k.row(17, 18, 21, Y); k.row(21, 18, 21, 'a8503e'); k.px(22, 20, 'f59a86') ; k.px(17, 21, 'a8503e')
    else:
        for y, a, b in ((13, 19, 27), (14, 19, 25), (15, 19, 22), (16, 19, 20), (17, 19, 19)): k.row(y, a, b, H[1])
        line(k, [(26, 13), (24, 14), (21, 15), (20, 16)], H[2])
        Y = 'e8a83e'; k.row(16, 23, 27, Y); k.row(20, 23, 27, Y); k.row(17, 19, 23, Y); line(k, [(23, 18), (23, 19), (27, 17), (27, 18), (27, 19)], Y)
        for y in (17, 18, 19): k.row(y, 24, 26, 'dff2ff')
        k.px(25, 17, K); k.px(25, 18, K); k.px(25, 19, '4a78b0'); k.row(21, 25, 27, 'a8503e'); k.px(22, 20, 'f59a86')
    k.end(H[2])
    if v != BACK: chin(k, H[2], sk)
    quill(26, 8) if v == FRONT else quill(11, 8, -1)

# ── 마르타: 식당. 자주색 끈으로 묶은 올림머리 은발 · 자주색 옷 · 앞치마 · 식칼과 국자. 다 봤지만 묻지 않는 눈
@later
def martha(k, v, st, arms):
    H, P, C, sk = R['ash'], R['plum'], R['cream'], 'light'
    def cleaver(x, y, f=1):
        k.art(x - (1 if f > 0 else 4), y - 7, """
wwwwww
wssssd
wssosd
wssssd
wddddd
l.....
l.....
m.....""" if f > 0 else """
wwwwww
wssssd
wsossd
wssssd
wddddd
.....l
.....l
.....m""", w='ffffff', s='ccd2e6', d='7c84a8', o='4a4662', l=LEATHER[0], m=LEATHER[2]); k.end()
    def ladle(x, y):
        k.art(x - 1, y + 1, ".s.\n.s.\n.s.\nsSd\nsSd\n.d.", s='f4d08a', S='d09848', d='8a5a34'); k.end()
    skirt(k, v, st, P); torso(k, v, P)
    if v == FRONT:
        for y in range(25, 31): k.row(y, 17, 22, C[1]); k.px(17, y, C[0])
        for y in range(31, 36): k.row(y, 15 - (y > 33), 24 + (y > 33), C[1]); k.px(15 - (y > 33), y, C[0])
        k.row(35, 14, 25, C[2]); k.row(30, 14, 25, C[2]); k.px(21, 33, 'c8705a'); k.px(20, 34, 'c8705a')
    elif v == SIDE:
        for y in range(25, 31): k.row(y, 21, 23, C[1])
        for y in range(31, 36): k.row(y, 19, 24, C[1])
        k.row(30, 16, 23, C[2])
    else:
        k.row(30, 14, 25, C[1]); k.box(18, 30, 4, 2, C[0]); line(k, [(18, 32), (18, 33), (21, 32), (21, 33), (21, 34)], C[1])
    k.end()
    cuff = C
    if v == SIDE:
        if arms: x, y = side_arm(k, st, P, cuff, sk, 3); hold(k, v, lambda x=x, y=y: cleaver(x + 4, y + 2), x, y, SKIN[sk][0])
    elif arms:
        l, r = (1, 0) if v == BACK else (0, 1)
        x, y = arm(k, v, l, P, cuff, sk, -(st == 2)); ladle(x + (0 if l == 0 else 2), y); fist(k, x, y, SKIN[sk][0])
        x, y = arm(k, v, r, P, cuff, sk, -(st == 1) - 1); cleaver(x + (2 if r else 0), y, 1 if r else -1); fist(k, x, y, SKIN[sk][0])
    # 올림머리
    k.part = 'head'; bx = 17 if v != SIDE else 11
    k.at(bx, 4)
    k.blob(3 if v != SIDE else 5, [(bx + 1, bx + 4), (bx, bx + 5), (bx, bx + 5), (bx, bx + 5), (bx + 1, bx + 4)], H, 2, 2); k.end()
    dome(k, H)
    if v == BACK:
        for x in (13, 17, 22, 26): line(k, [(x, y) for y in range(17, 22)], H[2])
    k.end()
    if v != BACK:
        face(k, v, sk, '6a4a8a', top=14, mouth=None)
        if v == FRONT:
            for y, a, b in ((14, 13, 17), (14, 22, 26), (15, 13, 15), (15, 24, 26), (16, 13, 13), (16, 26, 26)): k.row(y, a, b, H[1])
            line(k, [(18, 14), (16, 15), (21, 14), (23, 15)], H[2])
            for x in (14, 23): k.row(18, x, x + 2, K); k.row(17, x, x + 2, SKIN[sk][1])   # 반쯤 감은 눈
            k.px(15, 19, '6a4a8a'); k.px(14, 19, 'ffffff'); k.px(24, 19, '6a4a8a'); k.px(23, 19, 'ffffff'); k.px(16, 19, K); k.px(25, 19, K)
            k.row(21, 19, 21, 'a8503e'); k.px(18, 21, SKIN[sk][1])
        else:
            for y, a, b in ((14, 19, 26), (15, 19, 22), (16, 19, 20), (17, 19, 19)): k.row(y, a, b, H[1])
            line(k, [(25, 14), (22, 15)], H[2]); k.row(17, 23, 25, SKIN[sk][1]); k.row(18, 23, 25, K); k.px(26, 21, 'a8503e')
        k.end(H[2])
    if v != BACK: chin(k, H[2], sk)
    # 올림머리를 묶은 자주색 끈 · 머릿결
    k.part = 'head'
    if v == SIDE: k.row(9, 12, 17, P[1]); k.px(12, 9, P[0]); line(k, [(18, 10), (20, 11), (22, 12), (17, 12), (19, 13)], H[2])
    else:
        k.row(8, 17, 22, P[1]); k.row(8, 17, 18, P[0]); k.row(9, 18, 21, P[2])
        line(k, [(16, 10), (15, 11), (14, 12), (23, 10), (24, 11), (25, 12), (19, 11), (19, 12), (20, 11)], H[2])
    k.end(None)

# ── 루: 늑대 귀 · 꼬리 · 송곳니 · 헐렁한 가죽옷 · 맨발 · 주워 온 나뭇가지
@later
def lu(k, v, st, arms):
    H, B, sk = R['wolf'], R['hide'], 'light'
    def tail():
        w = (0, 1, -1)[st]
        if v == SIDE: k.art(5, 25 - (st > 0), ".hh....\nhhmm...\nhmmmm..\nhmmmmm.\n.mmdmmm\n..dddmm", h='dfe6f4', m=H[1], d=H[2])
        elif v == BACK: k.art(17 + w, 30, "..mm..\n.hmmm.\n.hmmd.\n.hmmd.\nhhmmd.\nhhmd..\n.wd...", h=H[0], m=H[1], d=H[2], w='ffffff')
        else: k.art(5 - max(w, 0), 26, ".hh...\nhhmm..\nhmmm..\nhmmmm.\n.mmmmm\n..dmmm\n...ddd", h='dfe6f4', m=H[1], d=H[2])
        k.end()
    def branch(x, y):
        k.at(x, y)
        for i in range(12):
            k.px(x - 3 + i, y + 3 - i // 2, LEATHER[0]); k.px(x - 3 + i, y + 4 - i // 2, LEATHER[2])
        k.end(); k.art(x + 7, y - 5, "g..\nGgg\n.G.", g='8ad05a', G='3c8444'); k.end()
    if v != BACK: tail()
    # 맨발 · 짧은 바지
    S, s, r = SKIN[sk]
    legs(k, v, st, R['dark'], (S, S, s))
    torso(k, v, B)
    if v == FRONT:
        k.row(24, 16, 23, 'fff4dc'); k.row(25, 15, 24, 'd8c09c')
        for x, y in ((17, 26), (20, 26), (23, 26)): k.px(x, y, 'd8c09c')
        line(k, [(16, 29), (17, 30), (22, 28)], B[2])
    elif v == SIDE: k.row(24, 16, 23, 'fff4dc'); k.row(25, 16, 23, 'd8c09c')
    else: k.row(24, 15, 24, 'fff4dc'); k.row(25, 14, 25, 'd8c09c'); line(k, [(17, 28), (18, 29), (22, 27)], B[2])
    a, b = (14, 25) if v != SIDE else (16, 23)
    k.row(30, a, b, 'e8dcc0'); k.row(31, a, b, B[1])
    for x in range(a, b + 1, 2): k.px(x, 32, B[1]); k.px(x + 1, 32, B[2]); k.px(x, 33, B[2])
    k.end()
    if v == BACK: tail()
    wrap = ('fff4dc', 'd8c09c', '9a7c68')
    if v == SIDE:
        if arms: x, y = side_arm(k, st, B, wrap, sk, 3); branch(x + 1, y); fist(k, x, y, S)
    elif arms:
        l, rr = (1, 0) if v == BACK else (0, 1)
        arm(k, v, l, B, wrap, sk, -(st == 2))
        x, y = arm(k, v, rr, B, wrap, sk, -(st == 1) - 1)
        if rr: branch(x + 1, y)
        else:
            k.at(x, y)
            for i in range(9): k.px(x + 4 - i, y + 2 - i // 2, LEATHER[0]); k.px(x + 4 - i, y + 3 - i // 2, LEATHER[2])
            k.end(); k.art(x - 7, y - 4, "..g\nggG\n.G.", g='8ad05a', G='3c8444'); k.end()
        fist(k, x, y, S)
    # 귀
    k.part = 'head'
    if v == SIDE: k.art(12, 3, "..h...\n.hhm..\n.hppm.\nhhppmm\nhhhmmm\nhhhmmm", h=H[0], m=H[1], p='f0a4a0')
    else:
        q = 'f0a4a0' if v == FRONT else H[2]
        k.art(10, 4, "h....\nhhh..\nhpph.\nhppmm\nhhmmm\n.hmmm", h=H[0], m=H[1], p=q); k.art(25, 4, "....m\n..mmm\n.mppd\nmmppd\nmmmdd\nmmmd.", m=H[1], d=H[2], p=q)
    k.end()
    dome(k, H)
    for x, y in ((10, 17), (10, 21), (29, 16), (29, 20)): k.px(x, y, H[1])
    if v == BACK:
        for x in (13, 16, 20, 24, 26): line(k, [(x, y) for y in range(16, 23 + x % 2)], H[2])
        for x in (14, 19, 22): line(k, [(x, y) for y in range(12, 15)], H[0])
        for x in (12, 14, 18, 21, 25, 27): k.px(x, 24, H[1])
    k.end()
    if v == BACK: return
    face(k, v, sk, 'e8a020', top=14, mouth='a8503e')
    if v == FRONT:
        for x, n in ((13, 4), (14, 3), (15, 2), (16, 1), (18, 1), (19, 3), (20, 2), (21, 1), (23, 1), (24, 2), (25, 3), (26, 4)): line(k, [(x, 14 + i) for i in range(n)], H[1])
        line(k, [(17, 13), (19, 13), (22, 13), (15, 12), (24, 12), (19, 16), (14, 16)], H[2]); line(k, [(16, 11), (18, 11), (17, 12)], H[0])
        k.row(21, 18, 21, 'a8503e'); k.px(21, 22, 'ffffff'); k.px(19, 20, SKIN[sk][0]); k.px(20, 20, SKIN[sk][0])
        k.row(20, 17, 17, 'c87860')
    else:
        for y, a, b in ((14, 19, 27), (15, 19, 24), (16, 19, 22), (17, 19, 20), (18, 19, 20), (19, 19, 19)): k.row(y, a, b, H[1])
        line(k, [(26, 14), (23, 15), (21, 16), (20, 18)], H[2]); k.px(26, 22, 'ffffff')
    k.end(H[2])
    chin(k, H[2], sk)

# ── 오스릭: 병원. 삐친 금발 · 이마에 올린 고글 · 얼룩진 흰 가운 · 피 병. 신난 얼굴
@later
def osric(k, v, st, arms):
    H, C, G, sk = R['honey'], ('ffffff', 'e4e2ee', 'a8a4c2'), R['pine'], 'fair'
    def flask(x, y):
        k.art(x - 2, y - 8, """
..c..
.www.
..w..
.wgw.
wrrrd
wRrrd
rRrrd
.ddd.""", c='c07a48', w='eafaff', g='bfe4f0', r='e0243c', R='ff8a94', d='8a1430'); k.end()
    if v == SIDE: k.blob(31, [(14, 19), (14, 19), (13 - (st > 0), 19), (13 - (st > 0), 18), (12 - (st > 0), 17)], C, 1, 2); k.end()
    if v == FRONT: k.blob(31, [(13, 26)] * 6, (C[1], C[2], C[2]), 1, 1); k.end()
    legs(k, v, st, R['night'], R['dark'])
    torso(k, v, C)
    if v == FRONT:
        for y in range(24, 32): k.row(y, 17, 22, G[1]); k.px(17, y, G[0])
        for y in (26, 28, 30): k.px(20, y, 'ffd75e')
        line(k, [(16, 24), (16, 25), (16, 26), (23, 24), (23, 25), (23, 26)], C[2])
    elif v == SIDE:
        for y in range(24, 32): k.row(y, 22, 23, G[1])
    else: k.row(29, 15, 24, C[2])
    k.end()
    if v == FRONT:
        for x in (13, 24): k.blob(31, [(x, x + 2)] * 5, C, 1, 1); k.end()
        k.at(25, 33); k.px(25, 33, 'e0243c'); k.px(25, 34, 'e0243c'); k.px(24, 34, 'c8506a'); k.end(None)
    if v == BACK:
        k.blob(31, [(13, 26), (13, 26), (12, 27), (12, 27), (12, 27)], C, 2, 2); line(k, [(19, y) for y in range(32, 36)], C[2]); k.end()
    glove = R['hide']
    if v == SIDE:
        if arms: x, y = side_arm(k, st, C, glove, sk, 4); hold(k, v, lambda x=x, y=y: flask(x + 4, y), x, y, glove[1])
    elif arms:
        l, r = (1, 0) if v == BACK else (0, 1)
        x, y = arm(k, v, l, C, glove, sk, -(st == 2)); fist(k, x, y, glove[1])
        x, y = arm(k, v, r, C, glove, sk, -(st == 1) - 2); hold(k, v, lambda x=x, y=y: flask(x + (4 if r else -2), y + 1), x, y, glove[1])
    k.part = 'head'
    dome(k, H)
    for x, y in ((13, 7), (14, 6), (14, 7), (18, 7), (19, 6), (19, 7), (20, 7), (24, 7), (25, 6), (25, 7), (10, 12), (29, 11), (30, 10), (9, 11), (10, 18), (29, 19), (10, 21), (30, 18)): k.px(x, y, H[1] if x > 13 else H[0])
    if v == BACK:
        for x in (13, 16, 20, 23, 26): line(k, [(x, y) for y in range(17, 22 + x % 2)], H[2])
        for x in (12, 15, 19, 22, 26): k.px(x, 24, H[1])
    k.end()
    if v != BACK:
        face(k, v, sk, '3a9a6a', top=15, mouth=None)
        if v == FRONT:
            for x, n in ((13, 3), (14, 2), (16, 1), (17, 2), (20, 1), (22, 2), (23, 1), (25, 2), (26, 3)): line(k, [(x, 15 + i) for i in range(n)], H[1])
            line(k, [(14, 16), (17, 16), (22, 16), (25, 16)], H[2])
            k.row(20, 17, 22, 'a8303e'); k.row(21, 18, 21, 'ffffff'); k.row(22, 18, 21, SKIN[sk][0])
        else:
            for y, a, b in ((15, 19, 25), (16, 19, 22), (17, 19, 20), (18, 19, 19)): k.row(y, a, b, H[1])
            line(k, [(24, 15), (21, 16)], H[2]); k.row(20, 25, 27, 'a8303e'); k.row(21, 25, 27, 'ffffff')
        k.end(H[2])
    # 고글
    a, b = (11, 28)
    if v == BACK: k.row(13, a, b, LEATHER[1]); k.row(14, a, b, LEATHER[2]); k.box(18, 13, 4, 2, 'e8a83e'); k.end(); return
    k.row(12, a, b, LEATHER[1]); k.row(13, a, b, LEATHER[2]); k.end(None)
    for x in ((14, 21) if v == FRONT else (23,)):
        k.art(x, 10, ".yyy.\nyLlly\nyllgy\n.yyy.", y='c88a3c', L='ffffff', l='7ae0e8', g='2c98a8')
    if v == FRONT: k.row(12, 19, 20, 'c88a3c')
    k.end()

PEOPLE = dict(volk=volk, lira=lira, finch=finch, martha=martha, lu=lu, osric=osric)
D.COLLAR.update({volk: ('b8765a', '4a4662'), lira: ('fffaf0', '2f7850'), finch: ('fffaf0', 'f4e6d0'), martha: ('fffaf0', '7e3a78'), lu: ('fff4dc', 'd8c09c'), osric: ('5a8c80', 'e4e2ee')})

def export(out):
    for d in ('companions', 'characters/walk'): os.makedirs(f'{out}/{d}', exist_ok=True)
    for n, f in PEOPLE.items():
        D.cell(f, FRONT).save(f'{out}/companions/{n}.png'); D.sheet(f).save(f'{out}/characters/walk/{n}.png')

if __name__ == '__main__': export(sys.argv[1])

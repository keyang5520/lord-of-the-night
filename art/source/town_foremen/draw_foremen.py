"""이름 없는 감독관 ★1~3 도트 (2026-12-24): 여덟 사람 (남 넷 · 여 넷) × ★ 세 가지 = 24벌.
크기 · 붓 · 시트 순서는 특별 동료 · 이름 있는 감독관과 같음 (40×40). 눈은 영지민처럼 점 두 개 = 튀지 않게.
영지민과 다른 점 (모두 같음): 남색 긴 외투 · 흰 옷깃 · 어깨에서 허리로 내려오는 띠 · 손에 든 나무 받침판 (일감 표).
띠 색 = 동료 카드의 ★ 색 (★1 초록 · ★2 파랑 · ★3 보라). ★3은 금 단추 · 금 어깨 줄.
python draw_foremen.py <저장할 폴더>  (게임에 바로 넣으려면 assets/pixel)"""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'town_overseers'))
import draw_overseers as O
from draw_overseers import D, chin, hold, later
from draw_companions import K, FRONT, SIDE, BACK, R, SKIN, HEAD, LEATHER, dome, legs, torso, arm, side_arm, line

R.update(coat=('5c6c98', '3a4670', '242c4e'), sand=('f0c890', 'c08c58', '84583c'), ink=('5a4a72', '35294a', '1f1730'), ginger=('f08a4c', 'bc4e30', '74283a'))
SKIN.update(deep=('b87850', '7d4638', '9c5644'))
SASH = {1: ('8adc6c', '4a9c48', '2c6a3c'), 2: ('84c4ff', '3f80d8', '28509c'), 3: ('d49af4', '9450c4', '5c2c86')}
C = R['coat']

def board(k, x, y):
    k.art(x - 3, y - 5, """
..ggg..
lwwwwwd
lwiiiwd
lwwwwwd
lwiiwwd
lwwwwwd
lwiiiwd
dddddd.""", g='e8a83e', w='fff6e0', i='8a7890', l=LEATHER[0], d=LEATHER[2]); k.end()

def body(k, v, st, arms, sk, star, pants):
    S = SASH[star]; gold = star == 3
    if v == SIDE:   # 뒤로 살짝 날리는 외투 자락
        k.blob(31, [(15, 23), (15, 23), (14, 23), (14 - (st > 0), 23)], C, 2, 1); k.end()
    legs(k, v, st, R[pants], R['dark'])
    torso(k, v, C)
    if v == FRONT:
        k.row(24, 16, 23, 'fffaf0'); k.px(17, 25, 'fffaf0'); k.px(22, 25, 'fffaf0')
        for y in (27, 29): k.px(22, y, 'ffd75e' if gold else 'c8d0e4')
        for i in range(8): k.px(14 + i, 24 + i, S[0]); k.px(15 + i, 24 + i, S[1]); k.px(13 + i, 24 + i, S[2]) if i else None
    elif v == SIDE:
        for i in range(7): k.px(17 + i, 24 + i, S[0]); k.px(16 + i, 24 + i, S[1])
        k.row(24, 21, 23, 'fffaf0')
    else:
        for i in range(8): k.px(25 - i, 24 + i, S[0]); k.px(24 - i, 24 + i, S[1]); k.px(26 - i, 24 + i, S[2]) if i else None
    k.end()
    if v != SIDE:   # 무릎까지 오는 외투, 앞은 갈라짐
        k.blob(31, [(13, 26), (13, 26), (13, 26), (12, 27)], C, 2, 2)
        k.row(31, 13, 26, S[1]); k.row(31, 13, 15, S[0]); k.row(31, 25, 26, S[2])
        if v == FRONT: line(k, [(19, 32), (19, 33), (19, 34), (20, 33), (20, 34)], C[2]); k.px(15, 31, 'ffd75e' if gold else 'eceaf4')
        else: line(k, [(19, 33), (19, 34)], C[2])
        k.end()
    cuff = ('ffe9a0', 'ffd75e', 'b8762c') if gold else (C[0], C[2], C[2])
    if v == SIDE:
        if arms: x, y = side_arm(k, st, C, cuff, sk, 3); hold(k, v, lambda x=x, y=y: board(k, x + 3, y), x, y, SKIN[sk][0])
    elif arms:
        l, r = (1, 0) if v == BACK else (0, 1)
        arm(k, v, l, C, cuff, sk, -(st == 2))
        x, y = arm(k, v, r, C, cuff, sk, -(st == 1) - 1); hold(k, v, lambda x=x, y=y: board(k, x + (3 if r else -1), y), x, y, SKIN[sk][0])

def dots(k, v):
    """영지민과 같은 점 눈"""
    for x in ((15, 24) if v == FRONT else (25,)): k.px(x, 17, K); k.px(x, 18, K)

def head(k, v, sk, hair, style, cap=None, beard=None, glasses=False):
    H = R[hair]; S, s, r = SKIN[sk]; k.part = 'head'
    if style == 'pony' and v != FRONT:
        if v == SIDE: k.blob(15, [(6, 11), (5, 11), (5, 10), (5, 10), (6, 10), (6, 10), (7, 9)], H, 2, 2)
        k.end()
    if style == 'bun':
        x = 17 if v != SIDE else 10; y = 5 if v != SIDE else 9
        k.blob(y, [(x + 1, x + 4), (x, x + 5), (x, x + 5), (x, x + 5)], H, 2, 2); k.end()
    if style == 'long' and v != BACK:
        a, b = (11, 28) if v == FRONT else (10, 19); k.blob(19, [(a, b)] * 5, H, 2, 2); k.end()
    bald = style == 'bald'
    top = (S, S, s) if bald else H
    half = HEAD[:-3] + [9, 9, 8] if style == 'long' and v == BACK else HEAD
    dome(k, top, half=half)
    if v == BACK:
        if bald: 
            for y in range(17, 24): k.row(y, 11 + max(0, y - 21), 28 - max(0, y - 21), H[1] if y < 23 else H[2])
        for x in (13, 17, 21, 25): line(k, [(x, y) for y in range(17, 22)], H[2])
        k.end()
        if style == 'pony': k.blob(13, [(17, 22), (17, 22), (17, 22), (17, 22), (17, 22), (17, 22), (17, 22), (18, 21), (18, 21)], H, 2, 2); k.end()
    else:
        if not bald: k.end(); k.part = 'head'
        if v == FRONT:
            for y in range(14, 23): e = max(0, y - 20); k.row(y, 13 + e, 26 - e, S)
            k.row(23, 15, 24, s); dots(k, v)
            for x in (13, 25): k.row(20, x, x + 1, r)
            if not bald and not cap:
                F = dict(short=((13, 5), (14, 3), (15, 1), (17, 2), (18, 3), (20, 1), (22, 2), (24, 1), (25, 3), (26, 5)), bun=((13, 5), (14, 4), (15, 3), (17, 1), (22, 1), (24, 3), (25, 4), (26, 5)),
                         long=((13, 9), (14, 4), (15, 3), (16, 3), (17, 3), (18, 3), (19, 3), (20, 3), (21, 3), (22, 3), (23, 3), (24, 3), (25, 4), (26, 9)), pony=((13, 5), (14, 3), (15, 3), (16, 3), (17, 2), (18, 1), (24, 1), (25, 3), (26, 5)))[style]
                for x, n in F: line(k, [(x, 13 + i) for i in range(n)], H[1])
            elif cap: line(k, [(13, y) for y in (15, 17, 18)] + [(26, y) for y in (15, 17, 18)], H[1])
            if bald: line(k, [(13, y) for y in range(17, 22)] + [(26, y) for y in range(17, 22)], H[1])
            if beard == 'full':
                for y, a, b in ((20, 13, 15), (20, 24, 26), (21, 13, 26), (23, 15, 24)): k.row(y, a, b, H[1])
                k.row(20, 17, 22, H[0]); k.row(23, 16, 23, H[2]); k.row(21, 19, 20, 'b8604e')
            elif beard == 'mustache': k.row(20, 17, 22, H[1]); k.px(15, 21, H[1]); k.px(24, 21, H[1]); k.row(21, 16, 17, H[1]); k.row(21, 22, 23, H[1])
            if glasses:
                for x in (13, 22): k.row(15, x, x + 4, 'c8d0e4'); k.row(19, x, x + 4, '8a90ac'); line(k, [(x, y) for y in (17, 18)] + [(x + 4, y) for y in (17, 18)], '8a90ac')
                k.row(17, 18, 21, '8a90ac')
        else:
            for y in range(14, 23): k.row(y, 19, 28 - max(0, y - 19), S)
            k.row(23, 19, 24, s); k.px(29, 19, S); dots(k, v); k.row(20, 22, 23, r)
            if bald: k.box(17, 17, 3, 5, H[1])
            elif not cap:
                for y, b in ((13, 27), (15, 23 if style != 'long' else 27), (17, 20), (18, 19)): k.row(y, 19, b, H[1])
            else: k.row(15, 19, 21, H[1]); k.row(17, 19, 20, H[1])
            if beard == 'full':
                k.row(20, 18, 20, H[1]); k.row(20, 25, 28, H[0]); k.row(21, 18, 28, H[1]); k.row(23, 20, 24, H[2])
            elif beard == 'mustache': k.row(20, 25, 28, H[1]); k.px(24, 21, H[1])
            if glasses: k.row(15, 23, 27, 'c8d0e4'); k.row(19, 23, 27, '8a90ac'); line(k, [(23, 17), (23, 18), (27, 17), (27, 18)], '8a90ac'); k.row(17, 19, 22, '8a90ac')
        k.end(H[2] if not bald else K); chin(k, H[2], sk)
    if cap:   # 챙 달린 모자, 앞에 놋쇠 표
        dome(k, C, half=[5, 7, 8, 9, 9]); k.end(C[2])
        a, b = (11, 28)
        k.row(13, a, b, cap[1]); k.row(13, a, a + 3, cap[0]); k.row(13, b - 2, b, cap[2])
        if v == FRONT: k.box(19, 11, 2, 2, 'ffd75e')
        elif v == SIDE: k.row(15, 22, 31, C[2]); k.row(13, 27, 30, cap[1])
        k.end()

PEOPLE = dict(
    m1=dict(sk='light', hair='brown', style='short', cap=True, beard='mustache', pants='slate'),
    m2=dict(sk='tan', hair='silver', style='bald', beard='full', pants='dark'),
    m3=dict(sk='light', hair='gold', style='short', pants='olive'),
    m4=dict(sk='deep', hair='ink', style='short', beard='full', pants='slate'),
    f1=dict(sk='light', hair='brown', style='bun', glasses=True, pants='dark'),
    f2=dict(sk='fair', hair='ink', style='long', pants='slate'),
    f3=dict(sk='tan', hair='silver', style='bun', pants='olive'),
    f4=dict(sk='fair', hair='ginger', style='pony', cap=True, pants='dark'))

def make(name, star):
    p = dict(PEOPLE[name]); pants = p.pop('pants'); cap = p.pop('cap', None)
    @later
    def f(k, v, st, arms):
        body(k, v, st, arms, p['sk'], star, pants); head(k, v, cap=SASH[star] if cap else None, **p)
    D.COLLAR[f] = ('fffaf0', 'e4dcd0'); return f

def export(out):
    for d in ('companions', 'characters/walk'): os.makedirs(f'{out}/{d}', exist_ok=True)
    for n in PEOPLE:
        for star in SASH:
            f = make(n, star); file = f'foreman_{n}_{star}'
            D.cell(f, FRONT).save(f'{out}/companions/{file}.png'); D.sheet(f).save(f'{out}/characters/walk/{file}.png')

if __name__ == '__main__': export(sys.argv[1])

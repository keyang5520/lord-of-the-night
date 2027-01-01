"""2막 동료의 영지 도트 (2027-01-01): 그레이 · 로완 · 그림발트. draw_companions.py의 붓과 크기를 그대로 씀 (앞 · 옆 · 뒤, 서기 · 걸음 둘 · 팔 없는 몸).
python draw_act2.py <저장할 폴더>  (게임에 바로 넣으려면 assets/pixel)"""
import os
import sys
import draw_companions as D
from draw_companions import (R, SKIN, LEATHER, FRONT, SIDE, BACK, K, dome, face, legs, torso, arm, side_arm, belt, line, skirt, cell, sheet)

FUR = ('b9a79c', '7c6a66', '483c44')
PALE = ('efe2d2', 'c8b4a2', '8c7868')
MOSS = ('a8c0a0', '66836c', '3c5248')
STRAW = ('ffe6a0', 'd9a94e', '93682e')
BEARD = ('ffab62', 'd06c2c', '843a20')
COPPER = ('f0a070', 'b8683e', '743a28')
SKIN['wolf'] = (FUR[1], FUR[2], FUR[2])


def grey(k, v, st, arms):
    """늑대인간 그레이: 갈색 털 · 접힌 한쪽 귀 · 호박빛 눈 · 해진 초록 목도리 · 꼬리"""
    if v != FRONT:   # 꼬리
        if v == SIDE: k.blob(29, [(12, 16), (10, 15), (9, 14), (8, 13), (8, 12), (9, 11)], FUR, 1, 1)
        k.end()
    legs(k, v, st, R['dark'], FUR)
    torso(k, v, R['slate'])
    belt(k, v, buckle='c8b4a2'); k.end()
    if v == BACK: k.blob(28, [(18, 21), (17, 22), (17, 22), (18, 23), (19, 23), (20, 22)], FUR, 1, 1); k.end()
    if arms:
        if v == SIDE: side_arm(k, st, R['slate'], FUR, 'wolf', 1)
        else:
            arm(k, v, 0, R['slate'], FUR, 'wolf', -(st == 1)); arm(k, v, 1, R['slate'], FUR, 'wolf', -(st == 2))
    # 머리
    dome(k, FUR); k.end()
    if v != SIDE:
        k.at(11, 8)
        for i, (a, b) in enumerate([(10, 11), (10, 12), (10, 13), (10, 14), (10, 15), (11, 15)]): k.row(4 + i, a, b, FUR[0] if i < 2 else FUR[1])
        if v == FRONT: k.px(11, 7, 'c98a92'); k.px(12, 8, 'c98a92'); k.px(11, 8, 'c98a92')
        k.end(); k.at(28, 8)   # 접힌 귀
        for i, (a, b) in enumerate([(25, 28), (25, 30), (26, 31), (28, 31), (29, 31)]): k.row(7 + i, a, b, FUR[1] if i < 2 else FUR[2])
        k.end()
    else:
        k.at(17, 8)
        for i, (a, b) in enumerate([(15, 16), (15, 17), (15, 18), (15, 19), (15, 20)]): k.row(5 + i, a, b, FUR[0] if i < 2 else FUR[1])
        k.px(17, 8, 'c98a92'); k.end()
    k.part = 'head'
    if v == FRONT:
        k.box(13, 16, 5, 3, PALE[1]); k.box(22, 16, 5, 3, PALE[1])
        for x, o in ((14, 0), (23, 1)):
            k.row(16, x, x + 2, K); k.row(17, x, x + 2, 'f0b43c'); k.px(x + 1, 17, K); k.row(18, x, x + 2, 'f0b43c'); k.px(x + 1, 18, K)
        k.row(19, 16, 23, PALE[0]); k.row(20, 15, 24, PALE[0]); k.row(21, 15, 24, PALE[1]); k.row(23, 17, 22, PALE[1])
        k.row(18, 18, 21, '2c2338'); k.row(19, 19, 20, '2c2338'); k.row(21, 16, 18, K); k.row(21, 21, 23, K); k.px(19, 20, K); k.px(20, 20, K)
        k.end(None)
    elif v == SIDE:
        for y, a, b in ((18, 24, 32), (19, 24, 33), (20, 24, 32), (21, 23, 31)): k.row(y, a, b, PALE[0] if y < 21 else PALE[1])
        k.row(18, 32, 33, '2c2338'); k.px(33, 19, '2c2338'); k.row(20, 27, 32, K); k.row(16, 22, 24, K); k.row(17, 22, 24, 'f0b43c'); k.px(24, 17, K); k.end()
    sp = [(13, 26), (12, 27), (13, 26)] if v != SIDE else [(14, 24), (13, 25), (14, 24)]
    k.part = 'side' if v == SIDE else 'body'
    k.blob(23, sp, MOSS, 3, 3)
    if v == FRONT: k.blob(25, [(14, 17)] * 5, MOSS, 1, 1)
    k.end()


def drum(k, x, y, w=10):
    k.at(x, y)
    for i in range(w): k.px(x + i, y, 'f0dcb4'); k.px(x + i, y + 1, 'fff8e6' if 1 < i < w - 3 else 'b89878')
    for j in range(2, 6):
        for i in range(w): k.px(x + i, y + j, 'ffd75e' if (i + j) % 4 == 0 else ('e0566a' if i < 3 else 'a82838' if i > w - 3 else 'c8384a'))
    k.end()


def rowan(k, v, st, arms):
    """로완: 밀짚모자 · 짧은 수염 · 가죽 조끼 · 배에 멘 붉은 북"""
    H = R['brown']; sk = 'tan'
    legs(k, v, st, R['olive'], LEATHER)
    torso(k, v, R['cream'])
    a, b = (14, 25) if v != SIDE else (16, 23)
    for y in range(24, 31):
        for x in range(a, b + 1):
            if v == BACK or x < a + 4 or x > b - 4: k.px(x, y, LEATHER[1 if x < b - 2 else 2])
    belt(k, v); k.end()
    if v == BACK: line(k, [(15 + i, 24 + i) for i in range(7)], R['red'][1]); k.end(None)
    if arms:
        if v == SIDE: side_arm(k, st, R['cream'], R['cream'], sk, 2)
        else:
            arm(k, v, 0, R['cream'], R['cream'], sk, -(st == 1)); arm(k, v, 1, R['cream'], R['cream'], sk, -(st == 2))
    if v == FRONT: drum(k, 15, 28)
    elif v == SIDE: drum(k, 21, 28, 7)
    k.part = 'head'
    k.blob(15, [(11, 28)] * 6 + [(12, 27), (13, 26), (14, 25)], H, 2, 3); k.end()
    if v != BACK:
        face(k, v, sk, '7a5230', top=14, mouth=None)
        if v == FRONT:
            for y, a, b in ((20, 13, 14), (20, 25, 26), (21, 14, 25), (23, 16, 23)): k.row(y, a, b, H[1])
            k.row(20, 17, 22, H[1]); k.row(21, 18, 21, 'd98468'); k.row(23, 17, 22, H[2])
        else:
            for y, a, b in ((20, 19, 21), (21, 19, 27), (23, 20, 25)): k.row(y, a, b, H[1])
        k.end(None)
    k.blob(7, [(15, 24), (14, 25), (13, 26), (13, 26), (13, 26)], STRAW, 3, 3)
    k.row(12, 13, 26, 'c8384a'); k.row(13, 13, 26, 'a82838'); k.end()
    k.at(20, 15)
    o = k.raw[1]; k.raw = (0, o)
    k.row(14, 7, 32, STRAW[1]); k.row(15, 8, 31, STRAW[2]); k.row(14, 7, 17, STRAW[0])
    for x in range(9, 31, 3): k.px(x, 14, STRAW[2] if x > 17 else STRAW[1])
    k.end()


def shield(k, x, y, r=5):
    k.at(x, y)
    for j in range(-r, r + 1):
        for i in range(-r, r + 1):
            q = i * i + j * j
            if q <= r * r + 2: k.px(x + i, y + j, 'ffd75e' if q <= 2 else (COPPER[0] if i + j < 0 else COPPER[1]) if q > (r - 1) ** 2 else ('3a7c78' if i + j < 0 else '245456'))
    k.end()


def hargan(k, v, st, arms):
    """그림발트: 털모자 · 가슴까지 오는 주황 수염 · 솔빛 망토 · 둥근 방패"""
    S = ('6cb0a4', '3a7c78', '245456'); sk = 'light'
    legs(k, v, st, R['slate'], R['dark'])
    torso(k, v, S)
    for y in range(29, 34):
        a, b = (14, 25) if v != SIDE else (16, 23)
        for x in range(a, b + 1): k.px(x, y, S[1 if (x + y) % 2 else 2])
    belt(k, v); k.end()
    if arms:
        if v == SIDE: x, y = side_arm(k, st, S, LEATHER, sk, 2); shield(k, x + 3, y - 1, 4)
        else:
            l, r = (1, 0) if v == BACK else (0, 1)
            arm(k, v, l, S, LEATHER, sk, -(st == 1)); x, y = arm(k, v, r, S, LEATHER, sk, -(st == 2)); shield(k, x + (1 if r else 0), y - 1, 4)
    k.part = 'head'
    k.blob(15, [(11, 28)] * 6 + [(12, 27), (13, 26), (14, 25)], BEARD, 2, 3); k.end()
    if v == BACK:
        k.part = 'body'; k.blob(23, [(15, 24), (16, 23), (17, 22)], BEARD, 1, 1); k.end()
        k.part = 'head'
    else:
        face(k, v, sk, '4a80a0', top=15, mouth=None)
        k.end(None)
        if v == FRONT:
            k.blob(19, [(11, 14), (11, 15)], BEARD, 1, 0); k.blob(19, [(25, 28), (24, 28)], BEARD, 0, 1)
            k.blob(20, [(13, 26), (12, 27), (12, 27), (12, 27)], BEARD, 3, 3); k.row(20, 18, 21, 'f59a86'); k.row(21, 18, 21, K); k.end(BEARD[2])
            k.part = 'body'; k.blob(24, [(14, 25), (14, 25), (15, 24), (16, 23), (17, 22), (18, 21)], BEARD, 2, 2); k.row(27, 17, 22, COPPER[2]); k.end()
        else:
            k.blob(20, [(18, 28), (18, 28), (19, 28), (20, 28)], BEARD, 2, 2); k.end(BEARD[2])
            k.part = 'side'; k.blob(24, [(19, 26), (20, 26), (21, 25), (22, 24)], BEARD, 1, 1); k.end()
        k.part = 'head'
    dome(k, LEATHER, y=7, half=[5, 7, 8, 9, 9, 9])
    k.end()
    F = R['fur']
    for y in (12, 13, 15):
        for x in range(10, 30): k.px(x, y, F[(x * 2 + y) % 5 % 3])
    k.end(LEATHER[2])


D.COLLAR.update({grey: (MOSS[0], MOSS[1]), rowan: ('fffaf0', 'f4e6d0'), hargan: (BEARD[1], BEARD[1])})
FILES = dict(h_grey=grey, h_rowan=rowan, h_hargan=hargan)
if __name__ == '__main__':
    out = sys.argv[1]
    for d in ('companions', 'characters/walk'): os.makedirs(f'{out}/{d}', exist_ok=True)
    for n, f in FILES.items():
        cell(f, FRONT).save(f'{out}/companions/{n}.png')
        sheet(f).save(f'{out}/characters/walk/{n}.png')

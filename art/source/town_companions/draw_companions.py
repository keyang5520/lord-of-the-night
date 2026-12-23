"""특별 동료 도트 (2026-12-23): 브람 · 브란 · 세라 · 카스 · 엘린 + 미라벨.
영지민 (tools/building_art/people.py)과 같은 도트 크기 · 같은 외곽선 색 · 큰 머리. 차이 = 반짝이는 큰 눈 · 망토 · 장비 · 무기.
크기는 영지민과 같음. 한 칸 40×40, 발바닥 = 맨 아래 줄, 가로 가운데 = 20. 시트 160×120: 가로 서기 · 걸음 1 · 걸음 2 · 팔 없는 몸, 세로 앞 · 옆 (오른쪽) · 뒤 (영지민 시트와 같은 순서).
python draw_companions.py <저장할 폴더>  (게임에 바로 넣으려면 assets/pixel)"""
import sys, os
from PIL import Image

N = 40
K = '1b1020'                                   # 영지민과 같은 외곽선
FRONT, SIDE, BACK = 0, 1, 2
def c(h): return tuple(int(h[i:i+2], 16) for i in (0, 2, 4)) + (255,)

# 재질: 밝음 · 중간 · 어두움
R = dict(
    shag=('7a5a4c', '4c3630', '2e2024'), brown=('b0744a', '7c4a34', '4c2a2c'), gold=('ffe08a', 'e8a83e', 'a8623a'), silver=('ffffff', 'd2cfe6', '9088b4'),
    steel=('eceaf4', 'a8aec8', '666c92'), leather=('c07a48', '8a4e34', '562c2a'), dark=('6e4636', '4c2e2c', '321c24'),
    green=('6cba52', '3c8444', '22543c'), blue=('5f9cf0', '3566c4', '24347e'), teal=('4cc8b0', '22897f', '145452'),
    night=('66608a', '443e60', '2a253f'), navy=('5c62a8', '3b3d78', '24244e'), cream=('fffaf0', 'f4e6d0', 'c8b0ae'), fur=('fff4dc', 'd8c09c', '9a7c68'),
    black=('57496e', '35294a', '221934'), red=('f06a5c', 'c42c42', '7e1a34'), olive=('8a8a62', '62603e', '403c30'), slate=('6a6684', '4a4662', '302c44'),
    brass=('fff0a8', 'ffc94a', 'b8762c'))
SKIN = dict(light=('ffcfa0', 'd98f74', 'f59a86'), tan=('eeb283', 'b8765a', 'd98468'), fair=('ffdcc0', 'e0a08c', 'f8a09a'), pale=('fdeae6', 'd0aabe', 'f4a8b4'))
LEATHER = R['leather']

# 영지민과 같은 크기 (2026-12-23): 자리는 큰 밑그림(머리 20 · 키 32칸)으로 적고, 아래 줄 · 칸을 빼서 머리 18 · 키 25칸으로 줄임.
# 외곽선은 줄인 뒤에 두르므로 끊기지 않음. 무기 · 작은 물건(raw)은 자리만 옮기고 모양은 그대로
CUT_Y = (14, 16, 22, 26, 29, 31, 35, 36)
CUT_X = dict(head=(11, 28), body=(11, 16, 18, 21, 23, 28), side=(11, 17, 22, 28))   # 몸통 8 · 팔 2 · 발 3칸 = 영지민과 같은 몸 폭
def mx(x, part): return x + sum(q > x for q in CUT_X[part] if q < 20) if x < 20 else x - sum(q < x for q in CUT_X[part] if q >= 20)
def my(y): return y + sum(q > y for q in CUT_Y)

class Cel:
    def __init__(s, view=0): s.im = Image.new('RGBA', (N, N)); s.lay = {}; s.part = 'side' if view == 1 else 'body'; s.raw = None
    def px(s, x, y, col):
        if s.raw: s.lay[(x + s.raw[0], y + s.raw[1])] = col
        elif y not in CUT_Y and x not in CUT_X[s.part]: s.lay[(mx(x, s.part), my(y))] = col
    def at(s, x, y):
        """여기부터 end()까지는 (x, y)를 기준으로 줄이지 않고 그림"""
        s.raw = (mx(x, s.part) - x, my(y) - y); return s
    def row(s, y, a, b, col):
        for x in range(a, b + 1): s.px(x, y, col)
    def box(s, x, y, w, h, col):
        for j in range(h): s.row(y + j, x, x + w - 1, col)
    def art(s, ox, oy, rows, /, **p):
        keep = s.raw; s.raw = keep or (mx(ox, s.part) - ox, my(oy) - oy)
        for y, r in enumerate(rows.strip('\n').split('\n')):
            for x, ch in enumerate(r):
                if ch != '.': s.px(ox + x, oy + y, p[ch])
        s.raw = keep
    def blob(s, y0, spans, ramp, light=2, dark=2, hi=True):
        """줄마다 (왼쪽, 오른쪽). 왼쪽은 밝게, 오른쪽 · 바닥은 어둡게"""
        for i, (a, b) in enumerate(spans):
            for x in range(a, b + 1):
                d = b - x < dark or i >= len(spans) - 1
                l = hi and x - a < light and i < len(spans) - 2 and not d
                s.px(x, y0 + i, ramp[2] if d else ramp[0] if l else ramp[1])
    def end(s, line=K):
        """한 겹 끝: 둘레에 외곽선을 두르고 그림에 얹음"""
        p = s.im.load()
        if line:
            for (x, y) in s.lay:
                for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    q = (x + a, y + b)
                    if q not in s.lay and 0 <= q[0] < N and 0 <= q[1] < N:
                        p[q] = c(line if line == K or (p[q][3] and p[q] != c(K)) else K)
        for (x, y), col in s.lay.items():
            if 0 <= x < N and 0 <= y < N: p[x, y] = c(col)
        s.lay = {}; s.raw = None

HEAD = [5, 7, 8, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 8, 7, 6]     # 반폭 (가운데 = 19.5), y 8~23
def dome(k, ramp, y=8, half=HEAD, dx=0):
    k.part = 'head'
    n = len(half)
    for i, h in enumerate(half):
        for x in range(20 - h + dx, 20 + h + dx):
            u = x - dx - 20
            d = u >= h - 2 - (i > 9) or i >= n - 2
            l = i in (1, 2, 3, 4, 5) and -h + 1 <= u <= -h + 5 - abs(i - 2) and not d
            k.px(x, y + i, ramp[2] if d else ramp[0] if l else ramp[1])

def eyes(k, view, col, lash=K, y=17, wide=True):
    if view == FRONT:
        for x, o in ((14, 0), (23, 1)):
            k.row(y, x, x + 2, lash)
            a = x + (0 if o else 1)
            k.px(a, y + 1, 'ffffff'); k.px(a + 1, y + 1, col); k.px(a, y + 2, col); k.px(a + 1, y + 2, lash)
    else:
        k.row(y, 23, 25, lash); k.px(24, y + 1, 'ffffff'); k.px(25, y + 1, col); k.px(24, y + 2, col); k.px(25, y + 2, lash)

def face(k, view, sk, eye, top=14, mouth='a8503e', bottom=22, y=17):
    k.part = 'head'
    """앞: 열린 얼굴 · 옆: 앞쪽 절반 + 코"""
    S, s, r = SKIN[sk]
    if view == FRONT:
        for yy in range(top, bottom + 1):
            e = max(0, yy - (bottom - 2)); k.row(yy, 13 + e, 26 - e, S)
        k.row(bottom, 15, 24, s)
        eyes(k, view, eye, y=y)
        for x in (13, 25): k.row(y + 3, x, x + 1, r)
        if mouth: k.row(y + 4, 19, 20, mouth)
    else:
        for yy in range(top, bottom + 1):
            k.row(yy, 19, 28 - max(0, yy - (bottom - 3)), S)
        k.row(bottom, 19, 25, s); k.px(29, y + 2, S)
        eyes(k, view, eye, y=y); k.row(y + 3, 22, 23, r)
        if mouth: k.row(y + 4, 26, 27, mouth)

# ── 몸
def legs(k, view, step, pants, boot):
    """step 0 서기 · 1 · 2 걸음"""
    if view != SIDE:
        for i, x in enumerate((14, 21)):
            up = 1 if step == i + 1 else 0
            k.blob(32 - up, [(x, x + 4)] * 4, pants, 1, 1); k.end()
            k.blob(35 - up, [(x + i, x + 3 + i)] * 4, boot, 1, 1); k.end()
    elif step == 0:
        k.blob(32, [(16, 21)] * 4, pants, 1, 1); k.end()
        k.blob(35, [(16, 21), (16, 21), (16, 23), (16, 23)], boot, 1, 1); k.end()
    else:
        far, near = ((13, 1), (22, 0)) if step == 1 else ((22, 1), (13, 0))
        for x, dim in (far, near):
            a, b = (boot, pants) if not dim else ((boot[1], boot[2], boot[2]), (pants[1], pants[2], pants[2]))
            k.blob(33, [(16, 20) if x < 18 else (18, 22), (x, x + 4)], b, 1, 1)
            k.blob(35, [(x, x + 4), (x, x + 4), (x, x + 5), (x, x + 5)], a, 1, 1); k.end()

def skirt(k, view, step, ramp, w=0, foot='dark', hem=None):
    f = R[foot]
    if view != SIDE:
        for i, x in enumerate((15, 21)):
            up = 1 if step == i + 1 else 0
            k.box(x, 37 - up, 4, 2, f[1]); k.end()
        sp = [(14, 25), (14, 25), (13, 26), (13, 26), (12, 27), (12, 27), (11 - w, 28 + w), (11 - w, 28 + w)]
    else:
        for x, up in (((17, 0),) if step == 0 else ((14, 0), (22, 0))): k.box(x, 37 - up, 5, 2, f[1]); k.end()
        sp = [(16, 23), (16, 23), (15, 23), (15, 24), (14, 24), (14, 25), (13, 25), (13, 25)]
    k.blob(29, sp, ramp, 2, 2)
    if hem: k.row(36, sp[-1][0], sp[-1][1], hem)

def torso(k, view, ramp):
    k.blob(24, [(14, 25)] * 8 if view != SIDE else [(16, 23)] * 8, ramp, 2, 2)

def arm(k, view, side, sleeve, cuff, sk, dy=0, out=0):
    """side 0 = 화면 왼쪽 · 1 = 오른쪽. 손 자리를 돌려줌"""
    x = (10 - out) if side == 0 else (27 + out)
    y = 25 + dy
    dark = side == 1
    m = (sleeve[1], sleeve[2], sleeve[2]) if dark else sleeve
    k.blob(y, [(x + (0 if side else 1), x + (2 if not side else 1)), (x, x + 2), (x, x + 2)], m, 1, 1)
    k.box(x, y + 3, 3, 2, cuff[1]); k.row(y + 3, x, x + 2, cuff[0])
    k.box(x, y + 5, 3, 2, SKIN[sk][0]); k.px(x + 2, y + 6, SKIN[sk][1]); k.end()
    return x, y + 5

def side_arm(k, step, sleeve, cuff, sk, fwd=0):
    dx = {0: 0, 1: 3, 2: -3}[step] + fwd
    k.box(18, 25, 3, 2, sleeve[0]); k.box(18 + dx // 3, 27, 3, 1, sleeve[1])
    k.box(18 + dx * 2 // 3, 28, 3, 2, cuff[1]); k.box(18 + dx, 30, 3, 2, SKIN[sk][0]); k.end()
    return 18 + dx, 30

def cape(k, view, ramp, step=0, torn=True, y=24, wide=0):
    """등 뒤 망토. 앞 · 옆은 몸 뒤에 먼저, 뒤는 몸 위에"""
    if view == SIDE:
        s = 1 if step else 0
        sp = [(15, 18), (14, 18), (13, 18), (13, 18), (12, 18), (12 - s, 18), (11 - s, 18), (11 - s, 18), (10 - s, 17), (10 - s * 2, 17), (9 - s * 2, 17)]
    else:
        w = 1 if view == BACK else 0; sp = [(13 - min(i // 3, 1 + w), 26 + min(i // 3, 1 + w)) for i in range(12)]
    k.blob(y, sp, ramp, 2, 2)
    if view == BACK:
        for x in (16, 23):
            for i in range(3, len(sp) - 1): k.px(x, y + i, ramp[2])
        for i in range(2, len(sp) - 2): k.px(19, y + i, ramp[0])
    if torn:
        a, b = sp[-1]; yy = y + len(sp)
        for x in range(a, b + 1):
            if (x - a) % 4 in (0, 1): k.px(x, yy, ramp[2])
    k.end()

def belt(k, view, y=30, col=LEATHER, buckle='ffd75e'):
    a, b = (14, 25) if view != SIDE else (16, 23)
    k.row(y, a, b, col[1]); k.row(y + 1, a, b, col[2])
    if view == FRONT: k.box(19, y, 2, 2, buckle)
    elif view == SIDE: k.box(22, y, 1, 2, buckle)

def line(k, pts, col):
    for x, y in pts: k.px(x, y, col)

def bow(k, x, y, flip=False, h=14):
    """세로 활: 줄은 왼쪽, 활대는 오른쪽 (flip이면 반대)"""
    k.at(x, y); o = k.raw = (k.raw[0], k.raw[1] - 1)
    half = [0, 1, 2, 3, 3, 4, 4]; w = half + [4] * (h - 14) + half[::-1]
    f = -1 if flip else 1
    for i, d in enumerate(w):
        k.px(x + f * d, y + i, LEATHER[0 if i < h // 2 else 1]); k.px(x + f * (d + 1), y + i, LEATHER[2])
    m = y + h // 2
    for i in (-1, 0, 1): k.px(x + f * 4, m + i, 'ffe08a')
    k.end(); k.raw = o
    for i in range(1, h - 1): k.px(x, y + i, 'fff4dc')
    k.end(None)

def quiver(k, view, feather='fff4dc'):
    if view == FRONT:   # 왼쪽 어깨 너머
        k.art(7, 13, """
f.f.f
fffgf
.fgf.
.lmd.
.lmd.
.lmmd
..lmd
..lmd
..lmmd
...lmd""", f=feather, g='c8b0ae', l=LEATHER[0], m=LEATHER[1], d=LEATHER[2])
    elif view == SIDE:
        k.art(9, 20, """
f.f..
fff..
.gff.
.lmd.
.lmmd
..lmd
..lmmd
...lmd
...lmd""", f=feather, g='c8b0ae', l=LEATHER[0], m=LEATHER[1], d=LEATHER[2])
    else:
        k.art(17, 21, """
....f.f.f
....ffgff
....lfgf.
....lmmd.
...lmmd..
...lmmd..
..lmmd...
..lmmd...
.lmmd....
.lmd.....""", f=feather, g='c8b0ae', l=LEATHER[0], m=LEATHER[1], d=LEATHER[2])
    k.end()

# ── 여섯 사람. f(k, view, step, arms)
def bram(k, v, st, arms):
    H, sk = R['shag'], 'tan'
    if v != BACK: cape(k, v, R['green'], st)
    if v != BACK: quiver(k, v)
    legs(k, v, st, R['dark'], LEATHER)
    torso(k, v, R['green'])
    if v == FRONT:
        for i in range(6): k.px(15 + i, 25 + i, LEATHER[1])
        k.box(19, 28, 2, 1, 'eceaf4')
    belt(k, v); k.end()
    if v == BACK: cape(k, v, R['green'], st); quiver(k, v)
    if v == SIDE:
        if arms:
            x, y = side_arm(k, st, R['green'], LEATHER, sk, 3); bow(k, x + 2, 21)
            k.box(x, y, 3, 2, SKIN[sk][0]); k.end()
    elif arms:
        l, r = (1, 0) if v == BACK else (0, 1)
        x, y = arm(k, v, r, R['green'], LEATHER, sk, -(st == 1))
        bow(k, x + (3 if r else -1), 21, not r); k.box(x, y, 3, 2, SKIN[sk][0]); k.end()
        x, y = arm(k, v, l, R['green'], LEATHER, sk, -(st == 2))
        trap(k, x - (4 if l == 0 else 0), y - 2)
    fur = [(13, 26), (12, 27)] if v != SIDE else [(14, 24), (13, 25)]
    F = R['fur']
    for i, (a, b) in enumerate(fur):
        for x in range(a, b + 1): k.px(x, 23 + i, F[(x * 2 + i * 3) % 5 % 3 ])
    for x in range(fur[1][0] + 1, fur[1][1], 3): k.px(x, 25, F[1])
    k.end(LEATHER[2])
    dome(k, H)
    for x, y in ((14, 7), (18, 7), (19, 7), (24, 7), (10, 13), (29, 12), (10, 19), (29, 20)): k.px(x, y, H[1])
    for a in ((13, 11), (17, 10), (22, 11)): line(k, [(a[0], a[1]), (a[0] - 1, a[1] + 1), (a[0] - 1, a[1] + 2)], H[0])
    if v == BACK:
        for x in (13, 16, 20, 23, 26): line(k, [(x, y) for y in range(16, 23 + x % 2)], H[2])
        for x in (12, 15, 18, 22, 25): k.px(x, 24, H[1])
    k.end()
    if v == BACK: return
    face(k, v, sk, '6e4636', top=13, mouth=None)
    if v == FRONT:
        for x, y in ((13, 13), (14, 13), (17, 13), (18, 13), (18, 14), (19, 13), (22, 13), (25, 13), (26, 13), (26, 14), (13, 14)): k.px(x, y, H[2])
        k.row(16, 14, 16, H[2]); k.row(16, 23, 25, H[2])
        for y, a, b in ((20, 13, 14), (20, 25, 26), (21, 14, 25), (22, 15, 24), (23, 16, 23)): k.row(y, a, b, H[1])
        k.row(20, 17, 22, H[1]); k.row(21, 18, 21, 'c8705a'); k.row(23, 16, 23, H[2])
        for x, y in ((15, 22), (18, 23), (23, 22), (21, 23)): k.px(x, y, H[0])
        for y in (15, 16, 17): k.px(12, y, 'b8a8a0'); k.px(27, y, 'b8a8a0')   # 새치
    else:
        k.row(13, 19, 27, H[2]); k.px(22, 14, H[2]); k.px(25, 14, H[2]); k.row(16, 23, 25, H[2]); k.row(16, 18, 18, H[1])
        for y, a, b in ((20, 19, 21), (21, 19, 28), (22, 19, 27), (23, 20, 25)): k.row(y, a, b, H[1])
        k.row(20, 25, 28, H[1]); k.row(21, 26, 27, 'c8705a'); k.row(23, 20, 25, H[2]); k.px(22, 22, H[0]); k.px(24, 23, H[0])
        for y in (15, 16, 17): k.px(18, y, 'b8a8a0')
    k.end(H[2])

def trap(k, x, y):
    k.art(x, y, """
..m.m..
.mMMMm.
mMrrrMm
.MmmmM.
mMrrrMm
.mMMMm.
..m.m..""", m='eceaf4', M='8088ac', r='8a4238'); k.end()

def brann(k, v, st, arms):
    H, S = R['brown'], R['steel']; sk = 'light'
    def blade(pts, w=1):
        k.at(*pts[-1])
        for i, (x, y) in enumerate(pts): k.px(x, y, 'ffffff'); k.px(x + 1, y, 'c4cce0'); k.px(x + 1, y + 1, '8088ac')
        k.end()
    if v == FRONT: blade([(35 - i, 8 + i) for i in range(16)])
    if v != BACK: cape(k, v, R['blue'], st)
    legs(k, v, st, S, LEATHER)
    torso(k, v, LEATHER)
    if v == FRONT:
        for x in range(16, 24): k.px(x, 24, S[x % 2]); 
        for i in range(7): k.px(15 + i, 25 + i // 1 if i < 6 else 30, LEATHER[0])
        k.box(22, 26, 2, 1, 'ffd75e')
    belt(k, v, buckle='eceaf4')
    a, b = (14, 25) if v != SIDE else (16, 23)
    for x in range(a, b + 1): k.px(x, 32, S[x % 2])
    k.end()
    if v == FRONT:   # 앞으로 내려온 외투 자락
        for x in (13, 25): k.blob(28, [(x, x + 1)] * 7, R['blue'], 1, 0); k.end(LEATHER[2])
        k.art(27, 31, "ld....\nlmd...\n.lmd..\n..lmd.\n...mss", l=LEATHER[0], m=LEATHER[1], d=LEATHER[2], s=S[1]); k.end()
    if v == BACK:
        cape(k, v, R['blue'], st)
    def pauldron(x, w=5):
        k.blob(23, [(x + 1, x + w - 2), (x, x + w - 1), (x, x + w - 1)], S, 2, 1); k.end()
    if v == SIDE:
        if arms:
            x, y = side_arm(k, st, LEATHER, LEATHER, sk, 3)
            blade([(x - i - 1, y - i) for i in range(17) if x - i - 1 < 13][::-1]); k.box(x, y, 3, 2, SKIN[sk][0]); k.px(x + 3, y + 1, 'ffd75e'); k.end()
        pauldron(17)
    else:
        if arms:
            l, r = (1, 0) if v == BACK else (0, 1)
            arm(k, v, l, LEATHER, LEATHER, sk, -(st == 2))
            x, y = arm(k, v, r, LEATHER, LEATHER, sk, -(st == 1) - 1)
            if v == FRONT: pass
            if v == BACK: blade([(4 + i, 10 + i) for i in range(8)]); 
            k.box(x - 1, y - 1, 5, 1, 'ffd75e'); k.box(x, y, 3, 2, SKIN[sk][0]); k.box(x + 1, y + 2, 1, 2, LEATHER[1]); k.end()
        for x in (10, 26): pauldron(x, 4)
    # 머리칼 → 얼굴 → 투구
    k.part = 'head'
    k.blob(15, [(11, 28)] * 6 + [(12, 27), (13, 26), (14, 25)], H, 2, 3)
    if v == BACK:
        for x in (14, 18, 21, 25): line(k, [(x, y) for y in range(17, 23)], H[2])
    k.end()
    if v != BACK:
        face(k, v, sk, '8a5a2c', top=15)
        if v == FRONT:
            k.row(15, 13, 26, H[2])
            for x in (13, 14, 17, 21, 22, 26): k.px(x, 16, H[1])
        else: k.row(15, 19, 28, H[2]); k.px(19, 16, H[1]); k.px(20, 16, H[1])
        k.end(H[2] if v == FRONT else K)
    dome(k, S, y=8, half=[5, 7, 8, 9, 9])
    for y in (8, 9, 10, 11): k.px(20, y, S[2])
    for y, col in ((13, S[0]), (14, S[1]), (15, S[2])):
        k.row(y, 10, 29, col)
    k.row(13, 22, 29, S[1]); k.row(12, 11, 28, S[2])
    for x in (13, 20, 26): k.px(x, 14, S[2] if x != 20 else 'c07a48')
    k.px(24, 9, 'c07a48'); k.px(25, 10, 'c07a48')   # 녹
    if v != FRONT:   # 목가리개
        a, b = (11, 28) if v == BACK else (11, 17)
        for i in range(4): k.row(16 + i, a + i // 2, b - (i // 2 if v == BACK else i // 2), S[1 if i % 2 == 0 else 2])
    k.end()

def sera(k, v, st, arms):
    H, T = R['gold'], R['teal']; sk = 'fair'
    if v != BACK: cape(k, v, T, st)
    if v == SIDE: quiver(k, v)
    legs(k, v, st, R['olive'], LEATHER)
    torso(k, v, LEATHER)
    if v == FRONT:
        for y in (26, 28): k.row(y, 17, 22, LEATHER[2])
        k.row(24, 17, 22, 'fff4dc')
    belt(k, v, buckle='eceaf4'); a, b = (14, 25) if v != SIDE else (16, 23)
    for x in range(a, b + 1): k.px(x, 32, LEATHER[1]);
    for x in range(a, b + 1, 3): k.px(x, 33, LEATHER[1]); k.px(x + 1, 33, LEATHER[2])
    k.end()
    if v == FRONT:   # 허리 화살통
        k.art(7, 28, "f.f....\nffglm..\n.fllmmd\n..lmmd.", f='fff4dc', g='c8b0ae', l=LEATHER[0], m=LEATHER[1], d=LEATHER[2])
        k.end()
    if v == BACK: cape(k, v, T, st); quiver(k, v)
    if v == SIDE:
        if arms:
            x, y = side_arm(k, st, R['cream'], LEATHER, sk, 3); bow(k, x + 2, 21, h=15); k.box(x, y, 3, 2, SKIN[sk][0]); k.end()
    elif arms:
        l, r = (1, 0) if v == BACK else (0, 1)
        arm(k, v, l, R['cream'], LEATHER, sk, -(st == 2))
        x, y = arm(k, v, r, R['cream'], LEATHER, sk, -(st == 1) - 1); bow(k, x + (3 if r else -1), 20, not r, h=16); k.box(x, y, 3, 2, SKIN[sk][0]); k.end()
    sp = [(13, 26), (12, 27)] if v != SIDE else [(15, 24), (14, 24)]
    k.blob(23, sp, T, 3, 3)
    if v == FRONT: k.box(19, 24, 2, 1, 'ffd75e')
    k.end(LEATHER[2])
    dome(k, H)
    if v == BACK:
        line(k, [(19, y) for y in range(9, 17)], H[2])
        for i in range(6): k.px(18 - i, 16 + i // 2, H[2]); k.px(20 + i, 16 + i // 2, H[2])
        for x in (13, 26): line(k, [(x, y) for y in range(18, 22)], H[2])
    k.end()
    if v != BACK:
        face(k, v, sk, '4a8a3a', top=13, mouth='d0606a')
        if v == FRONT:   # 가운데 가르마
            for y, a, b in ((13, 13, 17), (13, 22, 26), (14, 13, 15), (14, 24, 26), (15, 13, 14), (15, 25, 26), (16, 13, 13), (16, 26, 26)): k.row(y, a, b, H[1])
            for i in range(6): k.px(19 - i, 12 + i // 2 + (i > 3), H[2]); k.px(20 + i, 12 + i // 2 + (i > 3), H[2])
            line(k, [(19, 9), (19, 10), (20, 11)], H[2])
        else:
            for y, a, b in ((13, 19, 26), (14, 19, 23), (15, 19, 21), (16, 19, 20), (17, 19, 19)): k.row(y, a, b, H[1])
            for i in range(8): k.px(27 - i, 13 + i // 2, H[2])
        k.end(H[2])
    # 땋은 머리는 없음 (2026-12-23 사용자 결정)

def kas(k, v, st, arms):
    G, sk = R['night'], 'tan'
    def dagger(x, y, f):
        k.at(x, y); k.raw = (k.raw[0], k.raw[1] - 1)
        k.box(x, y, 2, 1, 'ffd75e')
        for i in range(5): k.px(x + (f * (i // 2 + 1)), y + 1 + i, 'ffffff'); k.px(x + 1 + f * (i // 2 + 1), y + 1 + i, 'a8b4d0')
        k.end()
    if v != BACK:   # 뒷자락 (짧고 갈라짐)
        k.blob(28, [(13, 26), (12, 27), (12, 27), (12, 27), (12, 27), (13, 26)] if v == FRONT else [(13, 18), (12, 18), (11, 17), (10, 17), (9, 16), (9, 14)], G, 1, 2); k.end()
    legs(k, v, st, R['black'], R['dark'])
    torso(k, v, R['slate'])
    if v == FRONT:
        for i in range(6): k.px(15 + i, 25 + i, LEATHER[1]); k.px(24 - i, 25 + i, LEATHER[1]); k.px(16 + i, 25 + i, LEATHER[0]) if i < 5 else None
        k.box(19, 27, 2, 2, 'eceaf4'); k.px(23, 28, 'ffffff'); k.px(23, 29, 'a8b4d0'); k.px(25, 28, 'ffffff')
    if v == BACK:
        for i in range(6): k.px(15 + i, 25 + i, LEATHER[1]); k.px(24 - i, 25 + i, LEATHER[1])
    belt(k, v, buckle='eceaf4')
    k.end()
    if v != BACK:
        k.box(22, 31, 4, 3, 'c8a468'); k.row(31, 22, 25, 'f0d8a0'); k.row(33, 22, 25, '8a6a48'); k.end(LEATHER[2])   # 주머니
    else:
        k.blob(31, [(13, 26), (13, 26), (12, 27), (12, 27)], G, 2, 2); line(k, [(19, y) for y in (32, 33, 34)] + [(20, 34)], K); k.end()
    if v == SIDE:
        if arms:
            x, y = side_arm(k, st, G, LEATHER, sk, 1)
            k.at(x, y)
            for i in range(7): k.px(x + 3 + i, y + 1 - i // 3, 'ffffff'); k.px(x + 3 + i, y + 2 - i // 3, 'a8b4d0')
            k.end(); k.box(x, y, 3, 2, SKIN[sk][0]); k.px(x + 3, y, 'ffd75e'); k.px(x + 3, y + 1, 'ffd75e'); k.end()
    elif arms:
        x, y = arm(k, v, 0, G, LEATHER, sk, -(st == 2) - 1); dagger(x, y + 1, -1)
        x, y = arm(k, v, 1, G, LEATHER, sk, -(st == 1) - 1); dagger(x + 1, y + 1, 1)
    dome(k, G)   # 뾰족한 두건
    k.row(7, 19, 22, G[1]) if v != SIDE else k.row(7, 15, 18, G[1])
    if v == BACK:
        line(k, [(20, y) for y in range(8, 19)], G[2]); line(k, [(14, y) for y in range(15, 21)] + [(25, y) for y in range(15, 21)], G[2])
    k.row(24, 15, 24, G[2]); k.row(25, 17, 22, G[2]); k.end()
    if v == BACK: return
    S, s, r = SKIN[sk]
    if v == FRONT:
        for y, a, b in ((13, 14, 25), (14, 13, 26), (15, 12, 27), (16, 12, 27), (17, 12, 27), (18, 12, 27), (19, 12, 27), (20, 13, 26), (21, 14, 25), (22, 15, 24)): k.row(y, a, b, '1b1020')
        for y in (15, 16, 17, 18): k.row(y, 14, 25, S)
        k.row(15, 14, 25, '7c4a34'); k.px(17, 15, S); k.px(21, 15, S)
        for x in (15, 22): k.row(17, x, x + 2, K); k.px(x + (0 if x > 20 else 2), 18, K)       # 웃는 눈
        k.px(16, 18, 'ffc94a'); k.px(23, 18, 'ffc94a'); k.px(22, 18, S); k.px(17, 18, S); k.px(14, 18, K); k.px(25, 18, K)
        for y, a, b in ((19, 14, 25), (20, 14, 25), (21, 15, 24), (22, 16, 23)): k.row(y, a, b, R['black'][1])
        k.row(19, 14, 20, R['black'][0]); k.row(21, 17, 22, R['black'][2])
    else:
        for y, a in ((13, 23), (14, 21), (15, 20), (16, 20), (17, 20), (18, 20), (19, 20), (20, 21), (21, 21), (22, 22)): k.row(y, a, 28, '1b1020')
        for y in (15, 16, 17, 18): k.row(y, 22, 28, S)
        k.row(15, 22, 28, '7c4a34'); k.row(17, 24, 26, K); k.px(25, 18, 'ffc94a'); k.px(26, 18, K); k.px(29, 18, S)
        for y, b in ((19, 29), (20, 29), (21, 28), (22, 27)): k.row(y, 22, b, R['black'][1])
        k.row(19, 22, 27, R['black'][0])
    k.end()

def elin(k, v, st, arms):
    V, C, sk = R['navy'], R['cream'], 'fair'
    skirt(k, v, st, V, 0); torso(k, v, V)
    if v == FRONT:
        for y in range(31, 36): k.row(y, 15 - (y > 33), 24 + (y > 33), C[1])
        for x in (17, 22): line(k, [(x, y) for y in range(32, 36)], C[2])
        for y in range(24, 30): k.row(y, 16, 23, C[1])
        k.px(23, 27, C[2]); k.px(23, 28, C[2])
        k.row(26, 18, 21, 'ffc94a'); k.box(19, 25, 2, 4, 'ffc94a'); k.px(20, 28, 'b8762c')
    elif v == SIDE:
        for y in range(31, 36): k.row(y, 20, 24, C[1])
        for y in range(24, 30): k.row(y, 21, 23, C[1])
    belt(k, v); k.end()
    if v == FRONT:   # 약병 · 가방
        for x, q in ((13, 'ff9a3c'), (15, '5ad0c0')): k.px(x, 31, 'fff4dc'); k.box(x, 32, 1, 2, q)
        k.end(V[2]); k.box(24, 31, 4, 4, LEATHER[1]); k.row(31, 24, 27, LEATHER[0]); k.px(25, 33, 'ffd75e'); k.end(V[2])
    if v == BACK: k.box(12, 31, 4, 4, LEATHER[1]); k.row(31, 12, 15, LEATHER[0]); k.end()
    def censer(x, y):
        k.at(x, y); o = k.raw = (k.raw[0], k.raw[1] - 3)
        for i in range(3): k.px(x - 1, y + i, 'c8b0ae'); k.px(x + 1, y + i, 'c8b0ae')
        k.art(x - 2, y + 2, "..g..\n.ggb.\ngbgbd\nggggd\n.bgd.\n..g..", g='ffc94a', b='7a4a24', d='b8762c'); k.end(); k.raw = o
        for i, d in enumerate((0, 1, 1, 0, -1, -1, 0)): k.px(x - 3 + d, y - 3 - i, 'e4dcf0' if i < 5 else 'b8b2c8')
        k.end(None)
    cuff = (C[0], C[1], C[2])
    if v == SIDE:
        if arms: x, y = side_arm(k, st, V, cuff, sk, 4); censer(x + 2, y + 2)
    elif arms:
        l, r = (1, 0) if v == BACK else (0, 1)
        arm(k, v, r, V, cuff, sk, -(st == 1))
        x, y = arm(k, v, l, V, cuff, sk, -(st == 2) - 1, 1); censer(x + 1 - (1 if l == 0 else -1), y + 2)
    # 베일
    half = [5, 7, 8, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 8, 8, 7]
    if v == SIDE:
        k.blob(20, [(9, 18), (9, 18), (9, 17), (8, 17), (8, 17), (8, 16), (8, 15), (8, 13)], V, 2, 1); k.end()
        half = HEAD
    dome(k, V, half=half + ([8, 8] if v == BACK else []) if v != SIDE else half)
    if v == BACK:
        for x in (14, 19, 24): line(k, [(x, y) for y in range(17, 27)], V[2])
        k.row(27, 13, 26, V[2])
    k.end()
    if v == BACK: return
    face(k, v, sk, '6a7ab8', top=15, mouth=None)
    if v == FRONT:
        k.row(12, 15, 24, C[0]); k.row(13, 14, 25, C[0]); k.row(14, 13, 26, C[1]); k.row(15, 13, 26, C[2])
        k.px(17, 20, 'c8485a'); k.px(22, 20, 'c8485a'); k.row(21, 18, 21, 'c8485a')
        k.px(14, 21, C[1]); k.px(25, 21, C[1]); k.row(22, 14, 25, C[1]); k.row(23, 16, 23, C[2]); k.row(22, 16, 23, SKIN[sk][0])
    else:
        k.row(12, 22, 26, C[0]); k.row(13, 20, 27, C[0]); k.row(14, 19, 28, C[1]); k.row(15, 19, 28, C[2])
        for y in range(16, 23): k.row(y, 18, 19, C[1])
        k.row(22, 20, 25, C[1]); k.row(23, 19, 25, C[2]); k.px(27, 20, 'c8485a'); k.px(26, 21, 'c8485a')
    k.end()

def mirabel(k, v, st, arms):
    H, sk, D, T = R['silver'], 'pale', R['black'], R['red']
    if v == FRONT:   # 긴 뒷머리
        k.blob(20, [(11, 28)] * 9, H, 3, 3); k.end()
    if v == SIDE: k.blob(20, [(11, 18), (10, 18), (10, 18), (9, 17), (9, 17), (8 - (st > 0), 17), (8 - (st > 0), 16), (8 - (st > 0), 16), (8 - (st > 0), 15), (9, 14), (9, 12)], H, 2, 2); k.end()
    skirt(k, v, st, D, 0, 'dark', None)
    if v != SIDE:
        for x in (16, 19, 23): line(k, [(x, y) for y in range(31, 36)], D[0] if x == 19 else D[2])
    torso(k, v, D)
    a, b = (10, 29) if v != SIDE else (13, 25)
    for x in range(a, b + 1): k.px(x, 34, D[0] if x % 3 == 0 else D[1]);
    if v == FRONT:
        k.row(24, 17, 22, D[0]); k.px(19, 25, 'd8243c'); k.px(20, 25, 'd8243c'); k.row(30, 14, 25, T[2])
    k.end()
    if v == FRONT:   # 숄 두 자락 (금 술)
        for x, f in ((12, 1), (24, -1)):
            k.blob(24, [(x + 1, x + 3), (x, x + 3), (x, x + 3), (x, x + 3), (x, x + 3), (x, x + 3), (x, x + 2), (x, x + 2), (x, x + 2), (x, x + 2)], T, 1, 1)
            line(k, [(x + 1, 26), (x + 2, 29), (x + 1, 32)], 'ffc94a')
            for d in (0, 2): k.px(x + d, 34, 'ffc94a')
            k.end()
    if arms and v == FRONT:   # 팔짱
        up = st > 0
        k.blob(27, [(15, 24), (15, 24), (15, 24)], D, 2, 2); k.box(13, 28, 3, 1, SKIN[sk][0]); k.box(23, 28, 3, 1, SKIN[sk][0]); k.row(27, 16, 23, D[0])
        k.end()
    if v == SIDE:
        k.blob(24, [(16, 22), (15, 22), (15, 22), (14, 21), (14, 21), (14, 20), (13, 19)], T, 2, 2)
        line(k, [(17, 26), (19, 28), (16, 29)], 'ffc94a'); [k.px(x, 31, 'ffc94a') for x in (13, 15, 17, 19)]; k.end()
        if arms: k.box(20, 27, 5, 2, D[1]); k.box(24, 27, 2, 2, SKIN[sk][0]); k.end()
    if v == BACK:
        if arms:
            for x in (10, 27): k.blob(25, [(x, x + 2)] * 5, D, 1, 1); k.end()
        k.blob(24, [(12, 27), (11, 28), (11, 28), (11, 28), (12, 27), (14, 25), (16, 23), (18, 21)], T, 2, 2)
        line(k, [(12, 29), (14, 30), (16, 31), (19, 32), (20, 32), (23, 31), (25, 30), (27, 29)], 'ffc94a'); k.end()
    # 귀
    k.part = 'head'
    S, s, r = SKIN[sk]
    if v == FRONT:
        k.art(8, 18, "S...\nSSSS\n.RSS", S=S, R=r); k.art(28, 18, "...S\nSSSS\nSSR.", S=S, R=r); k.end()
    if v == BACK:
        k.art(8, 18, "S...\nSSSS\n.SSS", S=S); k.art(28, 18, "...S\nSSSS\nSSS.", S=S); k.end()
    half = HEAD if v != BACK else HEAD[:-3] + [9, 9, 9, 9, 9, 8, 8, 8, 7, 6, 5]
    dome(k, H, half=half)
    if v != BACK:
        for x, y in ((15, 6), (16, 6), (17, 7), (24, 6), (23, 6), (22, 7)): k.px(x, y, H[1])     # 삐친 머리
    else:
        for x, y in ((15, 6), (16, 6), (17, 7), (24, 6), (23, 6), (22, 7)): k.px(x, y, H[1])
        for x in (14, 17, 20, 23, 25): line(k, [(x, y) for y in range(15, 27)], H[2])
        for x in (14, 21): line(k, [(x, y) for y in range(18, 27)], H[0])
    k.end()
    if v == BACK: return
    face(k, v, sk, 'e0243c', top=14, mouth=None)
    if v == FRONT:
        for x, n in ((13, 4), (14, 2), (17, 1), (18, 2), (19, 3), (20, 2), (23, 1), (25, 2), (26, 4)): line(k, [(x, 14 + i) for i in range(n)], H[1])
        line(k, [(16, 14), (21, 14), (24, 14), (18, 15), (20, 15)], H[2]); line(k, [(16, 11), (15, 12), (23, 11), (24, 12)], H[2])
        for x in (15, 23): k.px(x + 0, 18, 'ff8a94') if x == 23 else k.px(15, 18, 'ff8a94')
        k.row(21, 19, 20, 'b8485a')
        k.end(H[2])
        k.at(12, 20)
        for i in range(6): k.row(20 + i, 10, 12, H[1]); k.px(10 + i % 3, 20 + i, H[0]); k.px(12 - i % 2, 20 + i, H[2])   # 땋은 쪽
        k.row(25, 10, 12, 'd8243c'); k.end()
        k.blob(20, [(27, 29)] * 6, H, 1, 1); k.end()
    else:
        for y, a, b in ((14, 19, 27), (15, 19, 22), (16, 19, 21), (17, 19, 20), (18, 19, 19)): k.row(y, a, b, H[1])
        k.px(24, 15, H[1]); k.px(26, 15, H[2]); k.px(22, 16, H[2]); k.px(27, 21, 'b8485a'); k.px(26, 21, SKIN[sk][0]); k.px(24, 18, 'ff8a94')
        k.end(H[2])
        k.art(14, 18, "S...\nSSS.\n.SRS", S=S, R=r); k.end()

PEOPLE = dict(bram=bram, brann=brann, sera=sera, kas=kas, elin=elin, mirabel=mirabel)

# 턱 밑 옷깃: 영지민처럼 목 자리에 검은 줄 대신 옷 색이 보이게
COLLAR = {bram: ('fff4dc', 'd8c09c'), brann: ('d98f74', '3566c4'), sera: ('ffd75e', '22897f'), kas: ('66608a', '443e60'), elin: ('fffaf0', 'f4e6d0'), mirabel: ('d8243c', '57496e')}
def collar(k, f):
    a, b = COLLAR[f]; k.part = 'body'
    k.row(24, 14, 25, b); k.row(24, 19, 20, a); k.end(None)

def cell(f, view, step=0, arms=True):
    k = Cel(view); f(k, view, step, arms)
    if view == FRONT: collar(k, f)
    return k.im
def sheet(f):
    im = Image.new('RGBA', (N * 4, N * 3))
    for v in (FRONT, SIDE, BACK):
        for i in range(4): im.paste(cell(f, v, i % 3, i < 3), (i * N, v * N))
    return im

# 게임 파일 이름 (assets/pixel/ 아래 자리 그대로)
FILES = dict(bram='h_bram', brann='h_brann', sera='h_sera', kas='h_kas', elin='h_elin', mirabel='lord')
def export(out):
    for d in ('companions', 'characters/walk'): os.makedirs(f'{out}/{d}', exist_ok=True)
    for n, f in PEOPLE.items():
        front = cell(f, FRONT)
        if n == 'mirabel': front.crop((8, 8, 32, 40)).save(f'{out}/characters/lord.png')   # 지금 lord.png와 같은 24×32, 발 자리도 같음
        else: front.save(f'{out}/companions/{FILES[n]}.png')
        sheet(f).save(f'{out}/characters/walk/{FILES[n]}.png')

if __name__ == '__main__': export(sys.argv[1])

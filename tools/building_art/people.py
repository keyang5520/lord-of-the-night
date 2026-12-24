"""사람 · 짐승 도트 그림 (2026-12-22 새 느낌: 큰 머리 · 검은 보라 외곽선 · 진한 색).
큰 머리 18칸 + 짧은 몸 11줄. 영지민 · 포로 18×29 (팔 자리는 work_motion.gd _body와 맞춤), 영주 · 세바스 · 동료 · 사람 적 24×28, 늑대 32×24.
python tools/building_art/people.py <assets/pixel 폴더> [--all]
미라벨 (characters/lord · walk/lord)과 이름 있는 동료 다섯은 art/source/town_companions에서 그림 (C-230): 여기서는 미라벨을 뽑지 않음 (--all이어도).
이름 있는 감독관 여섯 (volk · lira · finch · martha · lu · osric)은 art/source/town_overseers에서 그림 (C-274): 여기서는 뽑지 않음 (--all이어도)."""
import sys, os
from PIL import Image

K = '1b1020'
HAIR = dict(  # 밝음 · 중간 · 어두움
    red=('ee7d4a', 'b5432e', '74233a'), blond=('ffe08a', 'e8a83e', '9c5a30'), brown=('a86a48', '6e3f34', '40222c'),
    black=('5a4a72', '35294a', '1f1730'), grey=('eceaf4', 'b8b2c8', '7d7692'), silver=('ffffff', 'd2cfe6', '9088b4'),
    purple=('9a64b8', '6a3a86', '3f2258'), orange=('ffb45e', 'dc7a2c', '8a4228'), steel=('b9c4da', '7f8cab', '4a5478'))
SKIN = dict(light=('ffcfa0', 'd98f74', 'f59a86'), tan=('e0a070', 'ad6a50', 'd07a60'), dark=('b0704c', '7d4638', '9c5644'),
            pale=('fbe4e0', 'c9a4b8', 'f0a0a8'), ghoul=('a8c890', '6e9270', '86a87a'), stone=('b9b2c8', '8d86a0', 'b9b2c8'))

# 머리 16×15. H/h/D 머리칼, S/s 살, E 눈, R 볼
HEAD = {
'short': '''
....KKKKKKKK....
..KKHhhhHHHDKK..
.KHhhhHHHHHHHDK.
.KHhhHHHHHHHHDK.
KHhHHHHHHHHHHDDK
KHHHHDHHHDHHHDDK
KHHHDSDHDSSDHHDK
KHHDSSSDSSSSDHDK
KHDSSSSSSSSSSDDK
KHDSSESSSSESSDDK
KDDSSESSSSESSDDK
.KDRSSSSSSSSRDK.
.KKsSSSSSSSSsKK.
..KKssssssssKK..
....KKKKKKKK....''',
'spiky': '''
..KK.KKK.KKK.KK.
.KhHKhHHKHHDKDK.
.KhhHhhHHHHHHDK.
KKHhhHHHHHHHHDKK
KHhHHHHHHHHHHHDK
KHHHHHDHHHDHHDDK
KHHDHDSDHDSDHDDK
.KHDDSSSDSSSDDK.
KKDSSSSSSSSSSDKK
KSDSSESSSSESSDSK
KsSSSESSSSESSSsK
.KSRSSSSSSSSRSK.
.KKsSSSSSSSSsKK.
..KKssssssssKK..
....KKKKKKKK....''',
'bald': '''
................
....KKKKKKKK....
..KKSSSSSSSsKK..
.KSSSSSSSSSSssK.
KSSSSSSSSSSSSssK
KSSSSSSSSSSSSssK
KHSSSSSSSSSSSsDK
KHHSSSSSSSSSSHDK
KHHHHSSSSHHHSHDK
KHDSSESSSSESSDDK
KDDSSESSSSESSDDK
.KHHSSSssSSSHHK.
.KhHHHHHHHHHHDK.
.KKhHHHHHHHHDKK.
...KhHHHHHHDK...''',
'bare': '''
................
....KKKKKKKK....
..KKSSSSSSSsKK..
.KSSSSSSSSSSssK.
KSSSSSSSSSSSSssK
KSSSSSSSSSSSSssK
KSSSSSSSSSSSSssK
KSSssSSSSSSssssK
KSssSSSSSSSSsssK
KSSSSESSSSESSssK
KsSSSESSSSESSssK
.KsRSSSSSSSSRsK.
.KKsSSSssSSSsKK.
..KKssssssssKK..
....KKKKKKKK....''',
'beard': '''
....KKKKKKKK....
..KKHhhhHHHDKK..
.KHhhhHHHHHHHDK.
.KHhhHHHHHHHHDK.
KHhHHHHHHHHHHDDK
KHHHHDDDDDDHHDDK
KHHDSSSSSSSSDHDK
KHDSSSSSSSSSSDDK
KHDDDDSSSSDDDDDK
KHDSSESSSSESSDDK
KDHSSESSSSESSHDK
.KHHSSSssSSSHHK.
.KHhHHHHHHHHHDK.
..KHhHHHHHHHDK..
...KKDDDDDDKK...''',
'long': '''
....KKKKKKKK....
..KKHhhhHHHDKK..
.KHhhhHHHHHHHDK.
KHhhHHHHHHHHHHDK
KHhHHHHHHHHHHHDK
KHHHHHHHHHHHHHDK
KHHHHDHHHHDHHHDK
KHHHDSDHHDSDHHDK
KHHDSSSDDSSSDHDK
KHHDSESSSSESDHDK
KHHDSESSSSESDHDK
KHHDRSSSSSSRDHDK
KHHDsSSSSSSsDHDK
KHHDKssssssKDHDK
KHDDKKKKKKKKDDDK''',
'bun': '''
......KKKK......
.....KHhHDK.....
....KKHHHDKK....
..KKHhDDDDHDKK..
.KHhhhHHHHHHHDK.
KHhhHHHHHHHHHDDK
KHHHHHHDDHHHHHDK
KHHDDSDHHDSDDHDK
KHDSSSSDDSSSSDDK
KHDSSESSSSESSDDK
KDDSSESSSSESSDDK
.KDRSSSSSSSSRDK.
.KKsSSSSSSSSsKK.
..KKssssssssKK..
....KKKKKKKK....''',
'pony': '''
....KKKKKKKK....
..KKHhhhHHHDKKK.
.KHhhhHHHHHHDHHK
.KHhhHHHHHHHDKHK
KHhHHHHHHHHHDKHK
KHHHHHHHHDHHDDHK
KHHDHHDHDSDHDKHK
KHDSDDSDSSSDDKDK
KHDSSSSSSSSSDKDK
KHDSSESSSSESSDKK
KDDSSESSSSESSDK.
.KDRSSSSSSSSRDK.
.KKsSSSSSSSSsKK.
..KKssssssssKK..
....KKKKKKKK....''',
'scarf': '''
....KKKKKKKK....
..KKXxxxXXXYKK..
.KXxxxXXXXXXXYK.
KXxxXXXXXXXXXXYK
KXxXXXXXXXXXXXYK
KXXXXXXXXXXXXXYK
KXXYYYYYYYYYYXYK
KXYHHHDHHHDHHYYK
KXYDSSSDSSSSDYYK
KYDSSESSSSESSDYK
KYDSSESSSSESSDYK
.KYRSSSSSSSSRYK.
.KKsSSSSSSSSsKK.
..KKssssssssKYYK
....KKKKKKKK.KK.''',
'straw': '''
.....KKKKKK.....
...KKXxxxXXKK...
..KXxxxXXXXXYK..
..KXxxXXXXXXYK..
..KZZZZZZZZZZK..
KKXXxxXXXXXXYYKK
KXxxxXXXXXXXXXYK
KKYYYYYYYYYYYYKK
.KHDSSSDSSSSDDK.
.KDSSESSSSESSDK.
.KDSSESSSSESSDK.
.KSRSSSSSSSSRSK.
.KKsSSSSSSSSsKK.
..KKssssssssKK..
....KKKKKKKK....''',
'helm': '''
....KKKKKKKK....
..KKXxxxXXXYKK..
.KXxxxXXXXXXXYK.
KXxxXXXXXXXXXXYK
KXxXXXXXXXXXXXYK
KXXXXXXXXXXXXXYK
KZZZZZZZZZZZZZZK
KXYDSSSYYSSSDXYK
KXYSSSSYYSSSSXYK
KXYSSESYYSESSXYK
KXYSSESSSSESSXYK
KXYRSSSSSSSSRXYK
.KYYsSSSSSSsYYK.
..KKKssssssKKK..
....KKKKKKKK....''',
'hood': '''
.......KK.......
....KKKXXKKK....
..KKXxxXXXXYKK..
.KXxxxXXXXXXXYK.
KXxxXXXXXXXXXXYK
KXxXXXXXXXXXXXYK
KXXXYYYYYYYYXXYK
KXXYHHHDHHHHYXYK
KXYDSSSDSSSSDYYK
KXYSSESSSSESSYYK
KXYSSESSSSESSYYK
KXYRSSSSSSSSRYYK
KXYYsSSSSSSsYYYK
.KXYYssssssYYYK.
..KKKKKKKKKKKK..''',
'wizard': '''
........KKKK....
......KKXXXYK...
.....KXxXXYKK...
....KXxXXXXYK...
....KXxXXXXYK...
...KXxXXXXXXYK..
...KZZZZZZZZZK..
.KKXXxxXXXXXYYKK
KXxxxxXXXXXXXXYK
.KKKYYYYYYYYKKK.
KhHDSESSSSESDHDK
KhHDSESSSSESDHDK
KHHRSSSSSSSSRHDK
.KHDsSSSSSSsDDK.
..KKKKKKKKKKKK..''',
'wolfear': '''
.KK..........KK.
KHHK.KKKKKK.KHDK
KHRHKHhhHHHKHRDK
KHHHhhhHHHHHHHDK
.KHhhHHHHHHHHDK.
KHhHHHHHHHHHHDDK
KHHHHDHHHDHHHDDK
KHHDDSDHDSSDDHDK
KHDSSSSDSSSSSDDK
KHDSSESSSSESSDDK
KDDSSESSSSESSDDK
.KDRSSSSSSSSRDK.
.KKsSSWSSSSSsKK.
..KKssssssssKK..
....KKKKKKKK....''',
'cap': '''
....KKKKKKKK....
..KKXxxxXXXYKK..
.KXxxxXXXXXXXYK.
.KXxXXXXXXXXXYK.
KKZZZZZZZZZZZZKK
KXXXXXXXXXXXXXYK
KKYYYYYYYYYYYYKK
.KHDSSSDSSSSDDK.
.KDSSSSSSSSSSDK.
.KDSSESSSSESSDK.
.KSSSESSSSESSSK.
.KSRSSSssSSSRSK.
.KKsSSHHHHSSsKK.
..KKsHHssHHsKK..
....KKKKKKKK....''',
'mask': '''
....KKKKKKKK....
..KKXxxxXXXYKK..
.KXxxxXXXXXXXYK.
KXxxXXXXXXXXXXYK
KXxXXXXXXXXXXXYK
KXXYYYYYYYYYYYYK
KYYHHDHHHDHHDYKK
.KDSSSSSSSSSSDK.
.KDDDSSSSSDDDDK.
.KDSSESSSSESSDK.
.KDSSESSSSESSDK.
.KQqqqQQQQQQQQK.
.KKQqQQQQQQQQKK.
..KKQQQQQQQQKK..
....KKKKKKKK....''',
'mirabel': '''
....KKKKKKKK....
..KKHhhhHHHDKK..
.KHhhhhHHHHHHDK.
KHhhhHHHHHHHHHDK
KHhhHHHHHHHHHHDK
KHhHHHHHDHHHHHDK
KHHHHDHDSDHHHHDK
KHHHDSDSSSDHHHDK
KHHDSSSSSSSDDHDK
KSHDSeSSSSeSDHSK
KKHDSeSSSSeSDHKK
KHHDRSSSSSSRDHDK
KHHDsSSsKSSsDHDK
KHHDKssssssKDHDK
KHDDKKKKKKKKDDDK''',
}
# 몸 18×11 (영지민 · 영주 · 동료 · 사람 적 모두 같음). 팔 = 2~3 · 14~15열, 손 = 넷째 줄 → work_motion.gd _body가 이 자리를 지움
DRESS = '''
..KBLWCssssCWBbK..
.KBLKWWWWWWWwKBbK.
.KBLKWWWWWWWwKBbK.
.KSSKTTTTTTTTKSsK.
..KKKWWWWWWWwKKK..
...KBLWWWWWwBbK...
..KBLBWWWWWwBbbK..
..KBBBWWWWwwbbbK..
..KKKKKKKKKKKKKK..
....KFfK..KFfK....
....KKKK..KKKK....'''
PANTS = '''
..KBLWCssssCWBbK..
.KBLKWWWWWWWwKBbK.
.KBLKWWWWWWWwKBbK.
.KSSKWWWWWWwwKSsK.
..KKKTTTTTTTTKKK..
...KBLBBBBBBbbK...
...KPPPPPPPPppK...
...KPPPPKKPPppK...
...KKKKKKKKKKKK...
...KFFfK..KFFfK...
...KKKKK..KKKKK...'''

# 포로: 소매가 뜯긴 자루 옷 · 덧댄 천 · 새끼줄 허리끈 · 맨발 · 손목 쇠고랑
RAGS = '''
..KSLBBssBBBBbSK..
.KSSKLBBBBBBbKSsK.
.KSSKLBPPBBBbKSsK.
.KFFKBBPPBsBbKFFK.
..KKKTTTTTTTTKKK..
...KBLBBBBsBbbK...
...KBBKBBbBKBbK...
...KKSSKKKKSSKK...
....KSsK..KSsK....
....KSsK..KSsK....
....KKKK..KKKK....'''

def c(h): return tuple(int(h[i:i+2], 16) for i in (0, 2, 4)) + (255,)
def mul(h, k): return ''.join('%02x' % max(0, min(255, int(int(h[i:i+2], 16) * f))) for i, f in zip((0, 2, 4), k))
def tri(h): return (mul(h, (1.32, 1.3, 1.22)), h, mul(h, (.6, .55, .7)))

def pal(hair='brown', skin='light', B='3566c4', W=None, C='fff4dc', T='ffd75e', P='4a3a5e', F='8a4a30', X='d0404a', Z=None, Q='35294a', eye=K):
    h, s, b, p, x, q = HAIR[hair], SKIN[skin], tri(B), tri(P), tri(X), tri(Q)
    w = tri(W) if W else b
    return dict(K=K, h=h[0], H=h[1], D=h[2], S=s[0], s=s[1], R=s[2], E=eye, e='d8243c', L=b[0], B=b[1], b=b[2], W=w[1], w=w[2] if W is None else mul(W, (.82, .74, .8)),
                C=C, T=T, P=p[1], p=p[2], F=F, f=mul(F, (.6, .55, .8)), x=x[0], X=x[1], Y=x[2], Z=Z or 'ffd75e', q=q[0], Q=q[1])

def stamp(im, art, ox, oy, pl):
    for y, r in enumerate(art.strip('\n').split('\n')):
        for x, ch in enumerate(r):
            if ch != '.' and 0 <= ox + x < im.width and 0 <= oy + y < im.height:
                im.putpixel((ox + x, oy + y), c(pl[ch]))

def rect(im, x, y, w, h, col):
    for j in range(h):
        for i in range(w):
            if 0 <= x + i < im.width and 0 <= y + j < im.height: im.putpixel((x + i, y + j), c(col))

BAKER = '''
......KKKKKK......
.....KHhhHHDK.....
....KHhhHHHHDK....
....KHHHHHHDDK....
.....KDDDDDDK.....
..KKHHHDDDDHHHKK..
.KHHhhhhHHHHHHHDK.
.KHhhhHHHHHHHHDDK.
KHHhHHHHHHHHHHHDDK
KHHHHHDHHHHDHHHDDK
KHHHDDSDHHDSDDHDDK
KHHDSSSSDDSSSSDDDK
KHDSSSSSSSSSSSSDDK
KHDSSKSSSSSSKSSDDK
KDDSSKSSSSSSKSSDDK
KDDRRSSSSSSSSRRDDK
.KKsSSSSSSSSSSsKK.
..KKKssssssssKKK..
..KBLWWssssWWBbK..
.KBLKWWWWWWWwKBbK.
.KBLKWWWWWWWwKBbK.
.KSSKwwwwwwwwKSsK.
..KKKWWWWWWWwKKK..
...KBLWWWWWwBbK...
..KBLBWWWWWwBbbK..
..KBBBWWWWwwbbbK..
..KKKKKKKKKKKKKK..
....KFfK..KFfK....
....KKKK..KKKK....'''

def wide(head):
    """머리 16칸 → 18칸 (가운데 두 줄을 늘려 눈 사이를 벌림), 볼은 두 칸, 턱 밑은 비워 목이 보이게"""
    rows = [r[:8] + r[7:8] + r[8:9] + r[8:] for r in HEAD[head].strip('\n').split('\n')]
    rows = [r.replace('RS', 'RR', 1)[:9] + r[::-1].replace('RS', 'RR', 1)[::-1][9:] if 'R' in r and 'S' in r and 'E' not in r else r for r in rows]
    if 'KKKKKKKKKK' in rows[-1]: rows[-1] = rows[-1].replace('K' * 10, '.' * 10, 1) if rows[-1][4:14] == 'K' * 10 else rows[-1][:4] + '.' * 10 + rows[-1][14:]
    if head == 'helm': rows = [r.replace('SYYYYS', 'SSYYSS') for r in rows]
    return '\n'.join(rows)

def person(im, head, body, ox, bottom, pl):
    stamp(im, {'dress': DRESS, 'rags': RAGS}.get(body, PANTS), ox, bottom - 11, pl); stamp(im, wide(head), ox, bottom - 25, pl)

def resident(head, body, **kw):
    im = Image.new('RGBA', (18, 29)); person(im, head, body, 0, 29, pal(**kw))
    return im

def hero(head, body, extra=None, behind=None, **kw):
    im = Image.new('RGBA', (24, 28)); pl = pal(**kw)
    if behind: behind(im, pl)
    person(im, head, body, 3, 28, pl)
    if extra: extra(im, pl)
    return im

def baker():   # 처음 시안 그대로 (올림머리가 커서 따로 그림)
    im = Image.new('RGBA', (18, 29))
    p = dict(K=K, H='b5432e', h='ee7d4a', D='74233a', S='ffcfa0', s='d98f74', R='f59a86', B='3566c4', L='5f9cf0', b='24347e', W='fff4dc', w='cdb7b8', F='8a4a30', f='5a2c28')
    stamp(im, BAKER, 0, 0, p)
    return im

def tool(rows, ox, oy, **col):
    p = dict(K=K, w='c07a48', d='6b3a2e', m='eceaf4', M='9088b4', g='ffd75e', r='d0404a', R='8e2238', c='fff4dc', a='7ad05c', b='4390cc')
    p.update(col)
    return lambda im, pl: stamp(im, rows, ox, oy, p)
def both(*fs):
    def f(im, pl):
        for g in fs: g(im, pl)
    return f

HAMMER = '''
KKKKKK
KmmmMK
KmmMMK
KKwdKK
.KwdK.
.KwdK.
.KwdK.
.KwdK.
.KwdK.
..KK..'''
AXE = '''
.KKKK.
KmmwdK
KmmwdK
KmMwdK
.KKwdK
..KwdK
..KwdK
..KwdK
..KwdK
...KK.'''
BOW = '''
..KKK
.KwdK
KwK.c
Kw..c
KwK.c
Kd..c
KwK.c
Kw..c
KdK.c
.KwdK
..KKK'''
SWORD = '''
.KK.
KmMK
KmMK
KmMK
KmMK
KmMK
KggK
.KdK
..K.'''
STAFF = '''
.KKK.
KbmbK
KbbbK
.KKK.
.KwK.
.KwK.
.KdK.
.KwK.
.KwK.
.KdK.
.KwK.
.KwK.
.KdK.
.KwK.
..K..'''
CROSS = '''
..KKK..
.KKgKK.
KgggggK
.KKgKK.
..KgK..
..KgK..
..KgK..
..KKK..'''
BOOK = '''
KKKKKK
KrrrRK
KrggRK
KrrrRK
KccccK
KKKKKK'''
LADLE = '''
.KK.
KwdK
KwdK
KwdK
KmMK
KmMK
.KK.'''
FLASK = '''
.KKK.
.KcK.
KKaKK
KaaaK
KacaK
KaaaK
.KKK.'''
XBOW = '''
KKKKKKK
KmwwwmK
.KKwKK.
..KwK..
..KdK..
..KKK..'''
TAIL = '''
.KKK
KhHK
KHHK
KHDK
KKDK
.KK.'''

def glasses(im, pl):
    for x in (8, 15):
        for i in (-1, 1): rect(im, x + i, 12, 1, 2, 'c4ecf4')
        rect(im, x - 1, 11, 3, 1, '44222a'); rect(im, x - 1, 14, 3, 1, '44222a')
    rect(im, 10, 12, 4, 1, '44222a')
def goggles(im, pl):
    rect(im, 3, 7, 18, 1, '44222a')
    for x in (7, 13): rect(im, x, 6, 4, 3, K); rect(im, x + 1, 6, 2, 2, '6ee0e0')
def chest(rows, ox, oy, **col): return tool(rows, ox, oy, **col)
TCROSS = '''
.gg.
gggg
.gg.
.gg.'''
def shoulder(im, pl):
    for x in (5, 16): rect(im, x, 18, 3, 1, 'dfe4f0')

def lord():   # 미라벨: 은발 긴 머리 + 한쪽 땋음, 뾰족 귀, 붉은 눈, 검은 드레스, 붉은 숄
    def shawl(im, pl):
        r = ('f06a5c', 'c42c42', '7e1a34')
        for y, x0, x1 in ((17, 7, 16), (18, 6, 17), (19, 5, 18), (20, 5, 18)):
            for x in range(x0, x1 + 1):
                if y == 17 and 10 <= x <= 13 or y == 20 and 9 <= x <= 14: continue
                rect(im, x, y, 1, 1, r[0] if (x + y) % 5 == 0 else r[1] if x < 14 else r[2])
        rect(im, 11, 18, 2, 1, 'ffd75e')
        for x in (5, 18): rect(im, x, 20, 1, 1, 'ffd75e')
        for y in range(15, 22):   # 땋은 머리 (왼쪽 앞)
            rect(im, 5, y, 2, 1, 'ffffff' if y % 3 == 0 else 'd2cfe6' if y % 3 == 1 else '9088b4')
        rect(im, 5, 22, 2, 1, 'c42c42')
    def back(im, pl):
        rect(im, 3, 16, 18, 9, K); rect(im, 4, 16, 16, 8, '9088b4'); rect(im, 4, 16, 3, 8, 'd2cfe6')
    return hero('mirabel', 'dress', shawl, back, hair='silver', skin='pale', B='3a2c52', W='4e3c6c', C='fff4dc', T='4e3c6c', F='35294a')

def sebas():
    def tie(im, pl):
        rect(im, 10, 18, 4, 2, 'fff4dc'); rect(im, 11, 18, 2, 1, 'c42c42')
        rect(im, 10, 14, 4, 1, 'b8b2c8')
    return hero('short', 'pants', tie, hair='grey', skin='light', B='35294a', W='35294a', C='fff4dc', T='7d7692', P='2a2038', F='1f1730')

RESIDENTS = dict(
    baker=baker,
    boy=lambda: resident('spiky', 'pants', hair='blond', B='e07a2c', T='6b3a2e', P='3a5aa8'),
    elder=lambda: resident('bald', 'pants', hair='grey', B='6e4a3a', W='dcc9a0', C='eceaf4', T='44222a', P='4a4468'),
    farmer=lambda: resident('straw', 'pants', hair='brown', B='3fa050', T='44222a', P='7d4632', X='e8a83e', Z='d0404a'),
    girl=lambda: resident('long', 'dress', hair='black', B='c8344a', T='fff4dc', F='6e1830'),
    guard=lambda: resident('helm', 'pants', skin='tan', hair='brown', B='7d86a8', W='a82a3e', C='b9c4da', T='ffd75e', P='4a4468', X='8a94b4', Z='ffd75e'),
    herbwife=lambda: resident('scarf', 'dress', hair='black', skin='dark', B='2f8a4c', W='fff4dc', T='cdb7b8', X='d0404a'),
    maid=lambda: resident('pony', 'dress', hair='orange', B='35294a', W='fff4dc', T='cdb7b8', F='35294a'),
    smith=lambda: resident('beard', 'pants', hair='red', skin='dark', B='3f5fa0', W='8a5a3c', C='8a5a3c', T='44222a', P='40344e'),
    weaver=lambda: resident('long', 'dress', hair='purple', B='8a52c0', T='ffd75e'))
CHARACTERS = dict(lord=lord, sebas=sebas,
    ghoul=lambda: hero('bare', 'pants', hair='steel', skin='ghoul', B='5a6484', T='44222a', P='454a68', eye='d8243c'),
    luka=lambda: hero('spiky', 'pants', tool(BOOK, 9, 18, r='c07a48', R='7d4632'), hair='brown', B='25857f', T='6b3a2e', P='3a5aa8'),
    otto=lambda: hero('cap', 'pants', hair='grey', B='2f4a80', W='2f4a80', C='fff4dc', T='ffd75e', P='6b3a2e', X='2f4a80', Z='d0404a'))
def prisoner(head, grime, dirt='8a5a4a', **kw):
    """누더기 포로 18×29. grime = 얼굴 · 옷 얼룩 자리"""
    im = resident(head, 'rags', T='c9a060', F='8d86a0', **kw)
    for x, y, w, h in grime: rect(im, x, y, w, h, dirt)
    return im
# 지하 감옥 포로 (cellar_view.gd가 포로 번호로 하나를 고름)
PRISONERS = {f'rags{i + 1}': f for i, f in enumerate((
    lambda: prisoner('beard', ((5, 12, 2, 1), (12, 25, 1, 1)), hair='brown', skin='tan', B='8a7458', P='a8553c'),
    lambda: prisoner('spiky', ((12, 13, 2, 1), (6, 23, 1, 1)), hair='blond', B='77705c', P='4f6a86'),
    lambda: prisoner('bald', ((6, 8, 2, 1), (11, 22, 1, 1)), hair='grey', B='94805c', P='5f7a4c'),
    lambda: prisoner('long', ((6, 14, 2, 1),), hair='black', B='85705e', P='7e4a72'),
    lambda: prisoner('short', ((12, 14, 2, 1), (7, 8, 1, 1)), hair='red', B='6f6a62', P='a8762c'),
    lambda: prisoner('bun', ((5, 14, 2, 1),), hair='orange', skin='dark', B='8a7458', P='3f7a78')))}
def _spec(f):
    """위 표의 머리 · 몸 · 색을 그대로 읽음 (시트용)"""
    got = {}
    keep = globals()['resident'], globals()['hero']
    globals()['resident'] = lambda head, body, **kw: got.update(a=(head, body, kw))
    globals()['hero'] = lambda head, body, extra=None, behind=None, **kw: got.update(a=(head, body, kw))
    f()
    globals()['resident'], globals()['hero'] = keep
    return got.get('a', ('baker', 'dress', {}))
WALKERS = {n: _spec(f) for n, f in RESIDENTS.items()}
WALKERS['ghoul'] = _spec(CHARACTERS['ghoul'])
WALKERS['sebas'] = _spec(CHARACTERS['sebas'])   # 지도 위 연출에서 걸음
COMPANIONS = dict(
    volk=lambda: hero('beard', 'pants', tool(HAMMER, 18, 13), hair='brown', skin='tan', B='a8552e', W='6b3a2e', C='6b3a2e', T='ffd75e', P='40344e'),
    lira=lambda: hero('hood', 'pants', tool(BOW, 0, 13), hair='red', B='2f8a4c', T='44222a', P='6b3a2e', X='2f8a4c'),
    finch=lambda: hero('short', 'pants', both(glasses, tool(BOOK, 17, 19)), hair='grey', B='b87a2c', W='fff4dc', T='44222a', P='5a4468'),
    martha=lambda: hero('bun', 'dress', tool(LADLE, 19, 16), hair='grey', B='7e2f6a', W='fff4dc', T='cdb7b8', F='44222a'),
    lu=lambda: hero('wolfear', 'pants', None, tool(TAIL, 0, 18, h='eceaf4', H='b8b2c8', D='7d7692'), hair='steel', B='b0693f', T='44222a', P='6e3f34'),
    osric=lambda: hero('spiky', 'pants', both(goggles, tool(FLASK, 19, 18)), hair='blond', B='3f8a5a', W='fff4dc', T='6b3a2e', P='5a3a3e'),
    abel=lambda: hero('short', 'dress', chest(TCROSS, 10, 18), hair='blond', B='e6dcc8', C='ffd75e', T='ffd75e', F='8a4a30'),
    garet=lambda: hero('helm', 'pants', both(shoulder, tool(SWORD, 19, 11)), hair='steel', B='7886b0', W='3566c4', C='b9c4da', T='ffd75e', P='4a5478', X='8f9cc0', Z='3566c4', F='4a5478'),
    niel=lambda: hero('wizard', 'dress', tool(STAFF, 19, 11), hair='silver', B='6c3aa4', T='ffd75e', X='6c3aa4', F='3f2268'))
ENEMIES = dict(
    bandit=lambda: hero('mask', 'pants', tool(SWORD, 19, 11), hair='brown', skin='tan', B='8a5a3c', T='44222a', P='4a3340', X='c8344a', Q='35294a'),
    bandit_archer=lambda: hero('hood', 'pants', tool(BOW, 0, 13), hair='brown', skin='tan', B='a8762c', T='44222a', P='5a3a3e', X='6b3a2e'),
    bandit_accountant=lambda: hero('short', 'pants', both(glasses, tool(BOOK, 9, 19)), hair='orange', B='b8862c', W='fff4dc', T='44222a', P='5a3a3e'),
    priest=lambda: hero('bare', 'dress', both(chest(TCROSS, 10, 18, g='fff4dc'), tool(CROSS, 17, 12)), hair='brown', B='b87a2c', T='fff4dc', F='6b3a2e'),
    silver_monk=lambda: hero('hood', 'dress', tool(AXE, 18, 13), hair='black', B='35294a', T='b9b2c8', X='35294a', F='1f1730', eye='d8243c'))

# 늑대 (오른쪽을 봄) 24×16
WOLF = '''
................KK..KK..
...............KhHKKhHK.
...............KhHHHHHK.
.KK...........KhhHHHHHDK
KhHK..KKKKKKKKhhHHHEHHDK
KhHHKKhhhhhhhhhHHHHHHHKK
.KhHHhhhhHHHHHHHHHHHsssK
..KKHhHHHHHHHHHHHHKWsKK.
....KHHHHHHHHHHHHDKKKK..
....KHHHHHHHHHHHHDK.....
....KHHDDDDDDHHHDDK.....
....KHHDKKKKKDHHDK......
....KHDK....KHDKDK......
....KHDK....KHDKDK......
....KHHK....KHHKK.......
....KKKK....KKKK........'''
def wolf(cols, eye, mark=None):
    im = Image.new('RGBA', (24, 16)); h, H, D = cols
    stamp(im, WOLF, 0, 0, dict(K=K, h=h, H=H, D=D, E=eye, s=H, W='fff4dc'))
    if mark: rect(im, 12, 6, 1, 5, mark); rect(im, 11, 8, 3, 1, mark)
    return im
BIG = '''
.....................KK....KK...
....................KhHK..KhHK..
....................KhRHKKhRHK..
....................KhHHHHHHHDK.
.KK................KhhHHHHHHHDK.
KhHK..............KhhHHHHHHHHDDK
KhHHK...KKKKKKKKKKhhhHHHHEEHHHDK
KhHHHKKKhhhhhhhhhhhhHHHHHEEHHHHK
.KhHHHhhhhhhhhHHHHHHHHHHHHHHHDDK
.KhHHhhhhHHHHHHHHHHHHHHHHHHsssKK
..KKhhhHHHHHHHHHHHHHHHHKWKWssK..
....KhHHHHHHHHHHHHHHHHHKKKKKK...
....KhHHHHHHHHHHHHHHHHDK........
....KHHHHHHHHHHHHHHHHHDK........
....KHHHHHHHHHHHHHHHHDDK........
....KHHHHDDDDDDDDHHHHDDK........
....KHHHDDKKKKKKDHHHHDK.........
....KHHDKDK....KHHDKDDK.........
....KHHDKDK....KHHDKDK..........
....KHHDKDK....KHHDKDK..........
....KHHDKDK....KHHDKDK..........
....KHHDKDK....KHHDKDK..........
....KHHHKKK....KHHHKKK..........
....KKKKK......KKKKK............'''
def ash_fang():
    im = Image.new('RGBA', (32, 24))
    stamp(im, BIG, 0, 0, dict(K=K, h='eceaf4', H='b0a9c4', D='6e6786', R='c42c42', E='d8243c', s='8d86a0', W='ffffff'))
    rect(im, 15, 8, 1, 6, 'e8a83e'); rect(im, 17, 9, 1, 5, 'e8a83e')   # 흉터
    return im
ENEMIES.update(ash_fang=ash_fang, wolf=lambda: wolf(('b8b2c8', '857d98', '544d68'), 'ffd75e'), sigil_wolf=lambda: wolf(('6a5488', '46366a', '281e40'), 'f0405a', 'ffd75e'))

# ── 네 방향 움직임 시트 (2026-12-22): 가로 = 서기 · 걸음 1 · 걸음 2 · 팔 없는 몸 (일할 때 팔은 work_motion.gd가 그림), 세로 = 앞 · 옆 (오른쪽) · 뒤.
# 앞모습 머리 · 몸에서 옆 · 뒷모습을 만들어 색과 모자가 늘 같음
SIDE_PANTS = """
.....KBCsssCK.....
.....KBBWWWwK.....
.....KBBWWWwK.....
.....KBBWWWwK.....
.....KTTTTTTK.....
.....KBBBBBbK.....
.....KPPPPPpK.....
.....KPPPPPpK.....
.....KKKKKKKK.....
.....KFFFFfK......
.....KKKKKKK......"""
SIDE_PANTS_WALK = """
.....KBCsssCK.....
.....KBBWWWwK.....
.....KBBWWWwK.....
.....KBBWWWwK.....
.....KTTTTTTK.....
.....KBBBBBbK.....
....KPPPPPPPpK....
...KPPpKKKPPPpK...
...KKKK...KKKKK...
..KFFfK...KFFfK...
..KKKKK...KKKKK..."""
SIDE_DRESS = """
.....KBCsssCK.....
.....KBBWWWwK.....
.....KBBWWWwK.....
.....KTTTTTTK.....
.....KBBWWWwK.....
....KBBBWWWwbK....
....KBBBWWWwbK....
...KBBBBWWWwbbK...
...KKKKKKKKKKKK...
.....KFFFFfK......
.....KKKKKKK......"""
SIDE_DRESS_WALK = """
.....KBCsssCK.....
.....KBBWWWwK.....
.....KBBWWWwK.....
.....KTTTTTTK.....
.....KBBWWWwK.....
....KBBBWWWwbK....
...KBBBBWWWwbbK...
...KBBBBWWWwbbK...
...KKKKKKKKKKKK...
...KFFfK..KFFfK...
...KKKKK..KKKKK..."""
ARM = {0: ((8, 1), (8, 2), (8, 3), (8, 4)), 1: ((8, 1), (9, 2), (10, 3), (11, 3)), 2: ((8, 1), (7, 2), (6, 3), (5, 3))}   # 옆모습 팔 (어깨 → 손)

FACE = set('SsREe')
def _rows(s): return s.strip('\n').split('\n')

def back_head(rows, cover, shade):
    """뒤통수: 얼굴 자리를 머리칼 (투구 · 두건 · 망토면 그 색)로 덮고 아래 두 줄은 그늘"""
    out = []
    last = max(i for i, r in enumerate(rows) if FACE & set(r))
    for i, r in enumerate(rows):
        dark = i >= last - 1
        body = ''.join((shade if dark or (x in (5, 12) and i > last - 6) else cover) if ch in FACE else ch for x, ch in enumerate(r))
        out.append(body)
    return out

def side_head(rows, cover, shade, bald=False):
    """옆얼굴 (오른쪽을 봄): 뒤쪽 절반은 머리칼, 앞은 얼굴 · 눈 하나 · 코"""
    out = []
    eyes = [i for i, r in enumerate(rows) if set('Ee') & set(r)]
    eye = next(ch for ch in 'eE' if any(ch in r for r in rows)) if eyes else 'K'
    if not eyes: eyes = [i for i, r in enumerate(rows) if 'SSK' in r and r.count('K') == 4 and 'S' in r][:2]   # 올림머리 그림은 눈이 K
    for i, r in enumerate(rows):
        skin = [x for x, ch in enumerate(r) if ch in FACE]
        if not skin and i > eyes[-1] and not bald:   # 긴 머리 끝: 뒤쪽만 (수염은 그대로)
            out.append(r[:7] + '.' * (len(r) - 7)); continue
        if not skin or i < eyes[0] - 4:
            out.append(r); continue
        n = len(r); left = next(x for x, ch in enumerate(r) if ch != '.'); right = max(x for x, ch in enumerate(r) if ch != '.')
        row = list(r)
        if i < eyes[0]:                       # 앞머리 아래: 앞쪽만 이마
            for x in range(left + 1, right):
                if x < 10: row[x] = cover if r[x] in FACE or r[x] == 'D' else r[x]
            if i >= eyes[0] - 1:
                for x in range(11, right): row[x] = 'S'
            out.append(''.join(row)); continue
        hair_to = 7 if i <= eyes[-1] else 6
        for x in range(left + 1, right):
            if x <= hair_to: row[x] = r[x] if r[x] not in FACE and x < 4 else (shade if x == hair_to else cover)
            else: row[x] = 'S'
        low = i > eyes[-1]
        edge = 16 if not low else min(right, 17 - max(1, i - eyes[-1]))   # 턱으로 갈수록 좁게
        for x in range(edge, n): row[x] = '.'
        row[edge] = 'K'
        if i in eyes: row[13] = eye
        if i == eyes[0]: row[9] = 's'         # 귀
        if i == eyes[-1]:
            row[9] = 's'; row[16] = 'S'
            if n > 17: row[17] = 'K'          # 코
        if i == eyes[-1] + 1: row[12] = 'R'; row[11] = 'R'
        if low and i >= eyes[-1] + 2: row[edge - 1] = 's'
        out.append(''.join(row))
    return out

def beard_side(rows, eyes_last):
    out = []
    for i, r in enumerate(rows):
        if i > eyes_last and 'S' in r:
            r = ''.join('H' if ch in 'SR' and x < 13 or ch in 's' else ch for x, ch in enumerate(r))
        out.append(r)
    return out

def back_body(rows, dress):
    """등: 앞치마 · 셔츠 앞섶 대신 옷 색 + 앞치마 끈"""
    out = []
    for y, r in enumerate(rows):
        r = ''.join({'W': 'B', 'w': 'b', 'C': 'B', 's': 'b' if y == 0 else 's'}.get(ch, ch) for ch in r)
        out.append(r)
    return out

def legs(rows, left):
    """앞 · 뒤 걷기: 한쪽 발과 반대쪽 손을 한 칸 들어 올림"""
    g = [list(r) for r in rows]
    half = range(0, 9) if left else range(9, 18)
    for y in (len(g) - 3, len(g) - 2):
        for x in half: g[y][x] = g[y + 1][x] if y + 1 < len(g) else '.'
    for x in half: g[-1][x] = '.'
    g[-3] = [rows[-3][x] if x in half and rows[-3][x] != '.' and g[-3][x] == '.' else g[-3][x] for x in range(18)]
    arm = range(14, 18) if left else range(0, 4)
    for y in (2, 3):
        for x in arm: g[y][x] = rows[y + 1][x] if y + 1 <= 3 else '.'
    return [''.join(r) for r in g]

def armless(rows):
    g = [list(r) for r in rows]
    for y in range(1, 5):
        for x in (0, 1, 2, 3, 14, 15, 16, 17): g[y][x] = '.'
        g[y][4] = g[y][13] = 'K'
    return [''.join(r) for r in g]

def sheet(head, body, **kw):
    """한 사람 시트 72×87 (18×29 네 칸 × 세 줄)"""
    pl = pal(**kw); dress = body == 'dress'
    front = _rows(DRESS if dress else PANTS); hat = head in ('helm', 'scarf', 'hood', 'cap', 'mask')
    cover, shade = ('X', 'Y') if hat else ('S', 's') if head == 'bare' else ('H', 'D')
    if head == 'baker':
        top = _rows(BAKER)[:18]; front = _rows(BAKER)[18:]; dress = True
        pl = dict(K=K, H='b5432e', h='ee7d4a', D='74233a', S='ffcfa0', s='d98f74', R='f59a86', E=K, B='3566c4', L='5f9cf0', b='24347e', W='fff4dc', w='cdb7b8', C='fff4dc', T='cdb7b8', F='8a4a30', f='5a2c28')
        top = [r.replace('SKS', 'SES') if i in (13, 14) else r for i, r in enumerate(top)]
    else: top = _rows(wide(head))
    side_top = [r[::-1] for r in top] if head == 'pony' else top   # 묶은 머리는 뒤로
    if head == 'pony': side_top = [r.replace('Dh', 'hD') for r in side_top]
    side = side_head(side_top, cover, shade, head in ('bald', 'beard'))
    if head in ('bald', 'beard'): side = beard_side(side, max(i for i, r in enumerate(side) if 'E' in r))
    if head == 'bald': side = [''.join('S' if ch == 'H' and i < 7 else ch for ch in r) for i, r in enumerate(side)]
    back = back_head(top, cover, shade)
    if head == 'bald': back = [''.join('S' if ch == 'H' and i < 5 else 's' if ch == 'D' and i < 5 else ch for ch in r) for i, r in enumerate(back)]
    im = Image.new('RGBA', (72, 87))
    def put(col, row, hd, bd, arm=None):
        cell = Image.new('RGBA', (18, 29))
        stamp(cell, '\n'.join(bd), 0, 29 - len(bd), pl); stamp(cell, '\n'.join(hd), 0, 0 if head == 'baker' else 4, pl)
        if arm is not None:
            pts = ARM[arm]
            for x, y in pts:
                for dx, dy in ((-1, 0), (1, 0), (0, 1)):
                    if (x + dx, y + dy) not in pts and 18 + y + dy < 28: rect(cell, x + dx, 18 + y + dy, 1, 1, pl['b'] if y < 3 else K)
            for i, (x, y) in enumerate(pts): rect(cell, x, 18 + y, 1, 1, pl['L'] if i < 2 else pl['S'])
        im.paste(cell, (col * 18, row * 29))
    b = back_body(front, dress)
    s0, s1 = (_rows(SIDE_DRESS), _rows(SIDE_DRESS_WALK)) if dress else (_rows(SIDE_PANTS), _rows(SIDE_PANTS_WALK))
    for row, hd, bd in ((0, top, front), (2, back, b)):
        put(0, row, hd, bd); put(1, row, hd, legs(bd, True)); put(2, row, hd, legs(bd, False)); put(3, row, hd, armless(bd))
    put(0, 1, side, s0, 0); put(1, 1, side, s1, 1); put(2, 1, side, s1, 2); put(3, 1, side, s0)
    return im


if __name__ == '__main__':
    root = sys.argv[1]
    for k, r, w in [(k, r, 16) for k, r in HEAD.items()] + [('dress', DRESS, 18), ('pants', PANTS, 18), ('rags', RAGS, 18), ('baker', BAKER, 18)]:
        for i, l in enumerate(r.strip('\n').split('\n')): assert len(l) == w, (k, i, len(l), l)
    # 모험 나가는 사람(영주 · 동료)과 적은 사용자가 따로 그림 (2026-12-22) → --all 을 붙일 때만 뽑음
    lord_too = '--all' in sys.argv
    town = {k: f for k, f in CHARACTERS.items() if k != 'lord'}  # 미라벨은 art/source/town_companions (C-230)
    others = {k: f for k, f in COMPANIONS.items() if k not in ('volk', 'lira', 'finch', 'martha', 'lu', 'osric')}  # 감독관 여섯은 art/source/town_overseers (C-274)
    sets = [('characters/residents', RESIDENTS), ('characters/prisoners', PRISONERS), ('characters', town)] + ([('companions', others), ('enemies', ENEMIES)] if lord_too else [])
    for sub, d in sets:
        os.makedirs(f'{root}/{sub}', exist_ok=True)
        for n, f in d.items(): f().save(f'{root}/{sub}/{n}.png')
    # 네 방향 시트 (영지민 10 · 구울 · 세바스). 앞모습 서기 칸 = 위에서 뽑은 그림 그대로
    os.makedirs(f'{root}/characters/walk', exist_ok=True)
    for n, (head, body, kw) in WALKERS.items():
        im = sheet(head, body, **kw)
        if n == 'sebas':   # 앞모습에 나비넥타이 · 콧수염 (한 장 그림과 같게)
            for x in range(0, 72, 18):
                rect(im, x + 7, 19, 4, 2, 'fff4dc'); rect(im, x + 8, 19, 2, 1, 'c42c42'); rect(im, x + 7, 15, 4, 1, 'b8b2c8')
        im.save(f'{root}/characters/walk/{n}.png')

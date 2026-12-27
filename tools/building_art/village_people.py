"""밤 마을 사람 (C-322): 영지민과 같은 크기 (18×29) · 같은 붓 (people.py). 네 방향 시트 72×87은 영지민 시트와 칸이 같음.
python tools/building_art/village_people.py <출력 폴더>"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import people as Q
from PIL import Image

Q.HEAD.update(
were='''
.KK..........KK.
KhHK........KhHK
KHRHKKKKKKKKHRHK
KHHHhhhHHHHHHHDK
.KHhhHHHHHHHHDK.
KHhHHHHHHHHHHHDK
KHHHHHHHHHHHHHDK
KHHDDDHHHHDDDHDK
KHHHEHHHHHHEHHDK
KHHHEHSSSSHEHHDK
KDHHSSSSSSSSHDDK
KDDHSSSKKSSSHDDK
.KDDSSSSSSSSDDK.
..KKSSWKKWSSKK..
....KKKKKKKK....''',
goblin='''
................
....KKKKKKKK....
..KKSSSSSSSsKK..
.KSSSSSSSSSSssK.
KKSSSSSSSSSSSsKK
KSKSSSSSSSSSsKSK
KSSKSSSSSSSSKSsK
KRSSSSSSSSSSSSRK
.KRSSESSSSESSRK.
..KKSESSSSESKK..
...KSSSssSSSsK..
...KSKKKKKKSsK..
...KSSWSSWSssK..
....KKssssKKK...
......KKKK......''',
dwarf='''
....KKKKKKKK....
..KKXxxxXXXYKK..
.KXxxxXXXXXXXYK.
KXxxXXXXXXXXXXYK
KZZZZZZZZZZZZZZK
KXYYSSSSSSSSYYYK
KYHHSSSSSSSSHDYK
KYSSESSSSSSESSYK
KHSSESSssSSESSDK
KHHSSSSssSSSSHDK
KHHHHHHHHHHHHHDK
KHhHHHKKKKHHHHDK
KHhhHHHHHHHHHHDK
.KHhHHHHHHHHHDK.
.KKHHhHHHHHHDKK.''')
Q.SKIN.update(wolf=('eceaf4', 'b8b2c8', 'f0a0a8'), wolfb=('e8c8a0', 'b88a68', 'f0a0a8'), gob=('9cc85a', '5f8a3c', 'd88a5a'), wra=('2e2458', '1f1840', '2e2458'))
Q.HAIR.update(fur=('b9c4da', '7f8cab', '4a5478'), furb=('c08a5c', '8a5a3c', '50302c'), fork=('ffb45e', 'dc7a2c', '8a4228'))

WHO = dict(
    were_a=('were', 'pants', dict(hair='fur', skin='wolf', B='8a5a3c', W='a82a3e', C='d9a066', T='44222a', P='4a3a5e', F='7f8cab', eye='e8a020')),
    were_b=('were', 'dress', dict(hair='furb', skin='wolfb', B='5e4c94', W='dcb989', C='fff4dc', T='a82a3e', F='8a5a3c', eye='e8a020')),
    were_c=('were', 'pants', dict(hair='black', skin='wolf', B='7c7650', W='7c7650', C='b0743f', T='44222a', P='5a3a3e', F='35294a', eye='e8a020')),
    gob_a=('goblin', 'pants', dict(skin='gob', eye='6e1830', B='a82a3e', T='ffd75e', P='4a3a5e', F='5f8a3c')),
    gob_b=('goblin', 'pants', dict(skin='gob', B='25857f', W='dcb989', T='44222a', P='6b3a2e', F='5f8a3c')),
    gob_c=('goblin', 'dress', dict(skin='gob', B='cb8a34', W='7e2f6a', T='ffd75e', F='5f8a3c')),
    dwarf_a=('dwarf', 'pants', dict(hair='red', skin='tan', B='3f5fa0', W='8a5a3c', C='8a5a3c', T='ffd75e', P='40344e', X='8a94b4', Z='ffd75e')),
    dwarf_b=('dwarf', 'pants', dict(hair='grey', skin='light', B='a82a3e', C='ffd75e', T='44222a', P='4a3a5e', X='c08a3c', Z='fff4dc')),
    dwarf_c=('dwarf', 'dress', dict(hair='fork', skin='light', B='2f8a4c', W='fff4dc', T='cdb7b8', X='7d4632', Z='ffd75e')),
    wraith_a=('hood', 'dress', dict(hair='black', skin='wra', B='6c5ca8', W='7e6cbc', C='dcd8f4', T='4a3f80', X='5e4c94', F='6c5ca8', eye='8fe0f0')),
    wraith_b=('hood', 'dress', dict(hair='black', skin='wra', B='4f6a9c', W='6480b4', C='dcd8f4', T='35497c', X='456094', F='4f6a9c', eye='8fe0f0')))


SIDE = dict(were='''
...KK.............
..KhHK............
..KHRHKKKKKK......
..KHHHhhhHHHKK....
.KHhhhHHHHHHHHK...
.KhHHHHHHHHHHHHK..
KHhHHHHHHHHHHHHK..
KHHHHHHHHHDDHHHKK.
KHHHHHHHHHHEHHHSKK
KHHHHHHHHHHEHSSSSK
KDHHHHHHHHHSSSSSKK
KDHHHHHHHHSSKKKKK.
.KDDHHHHHHSSSSSK..
..KKDDHHHHSKKKK...
....KKKKKKKK......''', goblin='''
..................
.....KKKKKKKK.....
...KKSSSSSSSsKK...
..KSSSSSSSSSSSSK..
KKKSSSSSSSSSSSSK..
KSSKKSSSSSSSSSSK..
.KSSSKSSSSSSSSSKK.
.KRRSSSSSSSSSSSSSK
..KRRSsSSSSSESSSSK
...KKSSSSSSSESSSKK
...KsSSSSSSSSSSK..
...KsSSSSSSKKKKK..
....KsSSSSSSSWK...
.....KKsssssKK....
.......KKKKK......''', dwarf='''
....KKKKKKKKK.....
..KKXxxxXXXXYKK...
.KXxxxXXXXXXXXYK..
KXxxXXXXXXXXXXXK..
KZZZZZZZZZZZZZZK..
KYYYYYYHHSSSSSSK..
.KHHHHHHsSSSSSSK..
.KHHHHHHsSSSESSKK.
.KHHHHHHHSSSESSSSK
.KDHHHHHHHSSSSSSKK
.KDHHHHHHHHHHHHHK.
..KHHhHHHHHHKKHHK.
..KDHhhHHHHHHHHHK.
...KDHhHHHHHHHDK..
....KKKHHHHHDKK...''', hood='''
.....KKKKKK.......
...KKXxxXXXKK.....
..KXxxxXXXXXYK....
.KXxxXXXXXXXXYK...
.KXxXXXXXXXXXXYK..
KXxXXXXXXXXYYYYK..
KXXXXXXXXYYSSSSK..
KXXXXXXXXYSSSSSSK.
KXXXXXXXXYSSSESSK.
KXXXXXXXXYSSSESSK.
KXXXXXXXXYSSSSSK..
KYXXXXXXXXYSSSSK..
.KYXXXXXXXXYYYK...
.KYYXXXXXXXXYK....
..KKKKKKKKKKK.....''')


def sheet(head, body, kw):
    """people.py의 시트에서 옆 · 뒷머리만 종족 그림으로"""
    keep = Q.side_head, Q.back_head
    Q.side_head = lambda rows, *a: Q._rows(SIDE[head])
    skin, dark = {'were': ('H', 'D'), 'goblin': ('S', 's'), 'dwarf': ('H', 'D'), 'hood': ('X', 'Y')}[head]
    def back(rows, *a):
        out = []
        for i, r in enumerate(rows):
            for ch in 'SRE' + ('D' if head == 'were' and 5 < i < 11 else ''): r = r.replace(ch, skin)
            r = r.replace('s', dark)
            if i > 4: r = r[:2] + r[2:16].replace('K', skin) + r[16:] if 5 < i < 12 else r
            if head == 'dwarf' and i > 4: r = r.replace('Y', 'H').replace(dark, skin) if i < 12 else r
            if head == 'hood': r = r.replace('H', 'X').replace('D', 'Y') if i < 13 else r
            out.append(r.replace('W', dark))
        return out
    Q.back_head = back
    try: return Q.sheet(head, body, **kw)
    finally: Q.side_head, Q.back_head = keep


def ghostly(im):
    """발 대신 흩어지는 자락 · 비쳐 보임 (외곽선은 푸른 보라)"""
    px = im.load()
    for y in range(im.height):
        r = y % 29
        for x in range(im.width):
            c = px[x, y]
            if not c[3]: continue
            if c[:3] == (0x1b, 0x10, 0x20): c = (0x3a, 0x34, 0x6e, 255)
            a = 225
            if r >= 26: a = 0 if (x // 2 + (r - 26)) % 2 or r == 28 else 120
            elif r >= 23: a = 175
            px[x, y] = c[:3] + (a,)
    return im


if __name__ == '__main__':
    out = sys.argv[1]; os.makedirs(out + '/walk', exist_ok=True)
    for n, (h, b, kw) in WHO.items():
        s = sheet(h, b, kw)
        if n.startswith('wraith'): s = ghostly(s)
        s.save(f'{out}/walk/{n}.png'); s.crop((0, 0, 18, 29)).save(f'{out}/{n}.png')

"""상점 화면 그림 (scripts/territory/shop_look.gd · shop_screen.gd가 한 칸 3~4픽셀로 그림. counter · cart_counter는 지금 화면에서 안 씀):
awning.png (차양, 늘 화면 맨 위) · wall.png (뒷벽 · 진열장) · counter.png (카운터 + 저울 · 금화, 위 HEAD줄은 비침) · cart_wall.png · cart_counter.png (어둠의 상인, 같은 그림을 보랏빛 밤 색으로)
· 무기 아이콘 9 (iron · steel · dwarf × blade · bow · focus, 16×16).
상인 자신은 talk_people.py (merchant · cart).
python tools/building_art/shop_art.py assets/pixel/shop"""
import sys, os
from PIL import Image, ImageDraw
W, WALL_H, HEAD, COUNTER_H = 280, 130, 24, 60   # 가운데 맞춤, 넓은 창에서도 남게 넉넉히
O = '5a3428'   # 뒤쪽 물건 외곽선 (상인의 검은 보라보다 연하게 → 상인이 앞으로 보임)
K = '1b1020'
def c(h): return tuple(int(h[i:i+2], 16) for i in (0, 2, 4)) + (255,)
class Art:
    def __init__(s, w, h): s.im = Image.new('RGBA', (w, h)); s.d = ImageDraw.Draw(s.im)
    def box(s, x, y, w, h, col): s.d.rectangle((x, y, x + w - 1, y + h - 1), fill=c(col))
    def rows(self, x, bottom, rows, line=O, **col):
        """글자 그림: 아래 줄이 bottom에 닿음. '.' 비침 · 'K' 외곽선 · 바깥 외곽선은 자동"""
        rs = rows.strip('\n').split('\n'); y0 = bottom - len(rs) + 1
        pts = {(x + i, y0 + j): ch for j, r in enumerate(rs) for i, ch in enumerate(r) if ch != '.'}
        for (a, b) in pts:
            for u, v in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                q = (a + u, b + v)
                if q not in pts and q[1] <= bottom and 0 <= q[0] < self.im.width and 0 <= q[1] < self.im.height: self.im.putpixel(q, c(line))
        for q, ch in pts.items():
            if 0 <= q[0] < self.im.width and 0 <= q[1] < self.im.height: self.im.putpixel(q, c(line if ch == 'K' else col[ch]))

def flask(a, b): return ("..kk..\n..ww..\n..ww..\n.wbbw.\nwbbbBB\nbbbbBB\nbbbBBB\n.bBBB.", dict(k='b0744c', w='f2f6ea', b=a, B=b))
def bottle(a, b): return (".k.\n.w.\n.a.\naab\nwab\nwab\naab\naab\naab", dict(k='b0744c', w='fff4dc', a=a, b=b))
def jar(a, b): return ("kkkkkk\n.wwww.\nwaaaab\nwaaaab\naacccb\naaaabb\n.bbbb.", dict(k='c89a5c', w='fff4dc', a=a, b=b, c='fff4dc'))
def books(*cs):
    h = [10, 9, 11, 9]; rows = [''] * 11; col = {}
    for i, (a, b) in enumerate(cs):
        m, n = 'abcd'[i], 'ABCD'[i]; col[m] = a; col[n] = b
        for y in range(11): rows[y] += ('...' if y < 11 - h[i % 4] else (m + m + n if y != 11 - h[i % 4] + 2 else 'ggg')) + 'K' * (i < len(cs) - 1 and y >= 11 - min(h[i % 4], h[(i + 1) % 4])) + '.' * (i < len(cs) - 1 and y < 11 - min(h[i % 4], h[(i + 1) % 4]))
    return '\n'.join(rows), dict(col, g='ffd75e')
BREAD = ("..lll.lll..\n.llallllal.\nlaallaallab\nKKKKKKKKKKK\nwvwvwvwvwvw\nvwvwvwvwvwv\n.wvwvwvwvw.", dict(l='f0b860', a='d6943a', b='a8682c', w='d8a868', v='a87444'))
CANDLE = ("..f..\n.fyf.\n..y..\n..w..\n.www.\n.wwv.\n.wwv.\nggggG\n.gGG.", dict(f='ff9a3c', y='ffe89a', w='fff4dc', v='d8c0a4', g='ffd75e', G='c08a30'))
CLOTH = ("..rrr..ggg..\n.rrRrrggGgg.\n.rRrRrgGgGg.\n.rrRrrggGgg.\n..rRRKKgGG..\n.KKbbbbKK...\n..bbBbbb....\n..bBbBbb....\n..bbBbBb....\n...bBBb.....", dict(r='d8606a', R='a83c50', g='7cb88c', G='4a8a68', b='7a9ad0', B='4a68a8'))
CHEST = (".wwwwwwwwww.\nwWWWWWWWWWWv\nwWWWWggWWWWv\nKKKKKggKKKKK\nwWWWWGgWWWWv\nwWWWWWWWWWWv\nwWWWWWWWWWWv\nvvvvvvvvvvvv", dict(w='d89a60', W='b0744c', v='7a4634', g='ffd75e', G='c08a30'))
SACK = ("...kk....\n..bbbb...\n..kkkk...\n.bbbbbb..\nbBbbbbbv.\nbbbggbbvv\nbbbggbbvv\nbbbbbbbvv\n.bbbbvvv.", dict(k='a87444', b='e8c898', B='fff4dc', v='c09a68', g='d0404a'))
GLOBE = (".bbbgb...\nbwbggbB..\nbbbgbbBy.\nbgbbbgBy.\nbggbbgBy.\n.bgbBBy..\n..yyyy...\n...yy....\n..yyyy...", dict(b='7ab0e0', B='4a78b0', w='ffffff', g='7cb86c', y='c08a30'))
GEM = ("..ppPP..\n.pwpPPQ.\npwppPPQQ\n.ppPPQQ.\n..pPPQ..\n...PQ...\n.gggggg.\nggggggGG", dict(p='e0b8ff', P='b080e8', Q='7a50b8', w='ffffff', g='ffd75e', G='c08a30'))
R1, G1, B1, P1, Y1 = ('e8606a', 'b03848'), ('7cc48c', '4a8a68'), ('7aa8e8', '4a68b0'), ('b48ce0', '7a58a8'), ('ffcf5c', 'd6943a')
SETS = [
 [[flask(*R1), flask(*B1), flask(*G1), bottle(*P1)], [books(R1, B1, G1, Y1), CANDLE], [CLOTH, SACK], [CHEST, jar(*G1), jar(*R1)]],
 [[GLOBE, books(B1, P1, R1)], [bottle(*G1), jar(*Y1), flask(*P1), bottle(*R1)], [BREAD, GEM], [SACK, CHEST]],
]

def cabinet(a, x, top, bottom, sets):
    """진열장 하나 (38칸 폭): 선반 4줄 + 물건"""
    w = 38
    a.box(x - 1, top - 1, w + 2, bottom - top + 2, O); a.box(x, top, w, bottom - top + 1, 'b98352'); a.box(x, top, w, 1, 'e6bb84'); a.box(x, top + 1, 1, bottom - top, 'd8a468'); a.box(x + w - 1, top + 1, 1, bottom - top, '96643c')
    ih = (bottom - top) // 4
    for k in range(4):
        y0 = top + 3 + k * ih; y1 = y0 + ih - 4
        a.box(x + 2, y0 - 1, w - 4, y1 - y0 + 2, O); a.box(x + 3, y0, w - 6, y1 - y0 + 1, 'd3a26a'); a.box(x + 3, y0, w - 6, 2, 'a8743f'); a.box(x + 3, y0, 1, y1 - y0 + 1, 'bd8850')
        items = sets[k]; ws = [max(len(r) for r in it[0].split('\n')) for it in items]
        gap = (w - 6 - sum(ws)) / (len(items) + 1); px = x + 3 + gap
        for it, iw in zip(items, ws): a.rows(round(px), y1, it[0], **it[1]); px += iw + gap
        a.box(x + 1, y1 + 1, w - 2, 1, 'f0cc94')

def wall():
    a = Art(W, WALL_H); H = WALL_H
    a.box(0, 0, W, H, 'edcb98')
    for x in range(W // 2 - 5 - 14 * 10, W, 10):   # 널빤지 벽
        a.box(x, 0, 1, H, 'd9b27c'); a.box(x + 1, 0, 1, H, 'f6dcae')
        for y in ((x * 7) % 37 + 10, (x * 7) % 37 + 70): a.box(x + 4, y, 3, 1, 'dcb680')
    top = 60
    for i in range(3):   # 가운데 (상인 자리)를 비우고 양옆으로 진열장
        cabinet(a, W // 2 - 30 - 38 - i * 43, top, H - 2, SETS[i % 2]); cabinet(a, W // 2 + 30 + i * 43, top, H - 2, SETS[(i + 1) % 2])
    return a.im

def awning():
    """들보 + 빨강 · 크림 차양 (상점 건물과 같은 무늬)"""
    a = Art(W, 14); a.box(0, 0, W, 3, 'c08a58'); a.box(0, 2, W, 1, O)
    for x in range(-4, W, 8):
        red = ((x + 4) // 8) % 2 == 0; t = ('e8606a', 'd0404a', '9c2c3e') if red else ('fff8e6', 'fbe8c4', 'd8b88c')
        a.box(x, 3, 8, 8, t[1]); a.box(x, 3, 8, 2, t[0]); a.box(x + 7, 3, 1, 8, t[2]); a.box(x, 11, 8, 1, t[2]); a.box(x + 1, 12, 6, 1, t[2]); a.box(x - 1, 11, 1, 1, O); a.box(x, 12, 1, 1, O); a.box(x + 7, 12, 1, 1, O); a.box(x + 1, 13, 6, 1, O)
    return a.im

SCALE = """
........g........
...ggggggggggg...
..g....gGg....g..
.g.g....G....g.g.
.g.g....G....g.g.
g...g...G...g...g
ggggG...G...ggggG
.gGG....G....gGG.
........G........
.......gGg.......
.....gggGGGG....."""
COINS = """
......wyyyY......
......KKKKK......
......wyyyY......
wyyyY.KKKKK......
KKKKK.wyyyY.wyyyY
wyyyY.KKKKK.KKKKK
KKKKK.wyyyY.wyyyY
wyyyY.KKKKK.KKKKK
KKKKK.wyyyY.wyyyY
wyyyY.KKKKK.KKKKK
KKKKK.wyyyY.wyyyY"""
APPLES = """
....rr.rrr....
..rrRrrrRrgg..
.rRwrrRrwrgGg.
.rrrRrrrRrrGg.
KKKKKKKKKKKKKK
wvwvwvwvwvwvwv
vwvwvwvwvwvwvw
.wvwvwvwvwvwv.
..vwvwvwvwvw.."""
LEDGER = """
............ff..
...........ffF..
...........fF...
..........fF....
..........K.....
.pppppp.ppKppp..
pplllpppplllppp.
ppppppppppppppp.
pplllllpplllppp.
bbbbbbbbbbbbbbbb"""
BARREL = """
...wwwwwwwwwwww...
..wwwWWWwwwWWWvv..
.wwwwWWWwwwWWWvvv.
.mmmmmmmmmmmmMMMM.
.MMMMMMMMMMMMMMMM.
wwwwwWWWwwwwWWWvvv
wwwwwWWWwwwwWWWvvv
wwwwwWWWwwwwWWWvvv
wwwwwWWWwwwwWWWvvv
wwwwwWWWwwwwWWWvvv
wwwwwWWWwwwwWWWvvv
.mmmmmmmmmmmmMMMM.
.MMMMMMMMMMMMMMMM.
.wwwwWWWwwwWWWvvv.
..wwwWWWwwwWWWvv..
...wwwwwwwwwwvv..."""
CRATE = """
wwwwwwwwwwwwwwwwwwww
wWWWWWWWWWWWWWWWWWWv
KKKKKKKKKKKKKKKKKKKK
wWKvvvvvvvvvvvvvvKWv
wWKKwvvvvvvvvvvvKKWv
wWKvKwvvvvvvvvvKvKWv
wWKvvKwvvvvvvvKvvKWv
wWKvvvKwvvvvvKvvvKWv
wWKvvvvKwvvvKvvvvKWv
wWKvvvvvKwvKvvvvvKWv
wWKvvvvvvKKvvvvvvKWv
KKKKKKKKKKKKKKKKKKKK
wWWWWWWWWWWWWWWWWWWv
vvvvvvvvvvvvvvvvvvvv"""
VEG = """
..gg...gg...gg..gg..
.gGgg.gGgg.gGg.gGgg.
..gG...gG..gG...gG..
.oooo.oooo.rrr.oooo.
ooooOoooOOrrrRRoooOO"""
WOOD = dict(w='d89a60', W='b0744c', v='8a5838')
def counter():
    a = Art(W, HEAD + COUNTER_H); y = HEAD; m = W // 2
    a.box(0, y - 1, W, 1, K); a.box(0, y, W, 10, 'dba468'); a.box(0, y, W, 1, 'f4cf96')
    for i, x in enumerate(range(3, W, 17)): a.box(x, y + 2 + (i * 5) % 7, 9, 1, 'c98f54')
    a.box(0, y + 10, W, 3, 'b97c48'); a.box(0, y + 10, W, 1, 'f0c488'); a.box(0, y + 13, W, 1, O)
    a.box(0, y + 14, W, COUNTER_H, 'dcb27e'); a.box(0, y + 14, W, 2, 'b98a58')
    for x in range(m % 28 - 14, W, 28):   # 앞판
        a.box(x, y + 14, 1, COUNTER_H, 'b98a58'); a.box(x + 1, y + 16, 1, COUNTER_H, 'eccb98')
    # 앞판: 틀 두른 널
    for x in range(m % 28 - 14 - 28, W, 28):
        a.box(x + 5, y + 20, 19, 24, 'c99c66'); a.box(x + 6, y + 21, 18, 23, 'eccb98'); a.box(x + 6, y + 21, 17, 22, 'd3a56e')
    # 앞에 쌓아 둔 짐: 나무통 · 채소 상자 · 자루 (가운데 깔개 · 점 줄은 비움)
    fl = y + 31
    a.box(0, fl - 1, W, COUNTER_H, 'a8743f'); a.box(0, fl - 1, W, 1, O); a.box(0, fl, W, 1, 'c08a58')
    for q in (-1, 1):
        for k, off in enumerate((24, 47, 68, 91, 113)):
            kind = (k + (q > 0)) % 3; x0 = m + off if q > 0 else m - off - 20
            if kind == 0: a.rows(x0, fl, BARREL, line=K, m='aab2bc', M='6c7480', **WOOD)
            elif kind == 1: a.rows(x0, fl, CRATE, line=K, **WOOD); a.rows(x0, fl - 15, VEG, line=K, g='7cc46c', G='4a8a48', o='f0983c', O='c06a28', r='e8606a', R='b03848')
            else: a.rows(x0, fl, SACK[0], line=K, **SACK[1]); a.rows(x0 + 9, fl, SACK[0], line=K, **SACK[1])
    # 가운데 깔개 (물건 놓는 자리)
    x = m - 14
    a.box(x - 1, y + 1, 30, 20, K); a.box(x, y + 1, 28, 19, 'b8384c'); a.box(x, y + 1, 28, 9, 'd0505c'); a.box(x + 1, y + 1, 1, 18, 'ffd75e'); a.box(x + 26, y + 1, 1, 18, 'ffd75e'); a.box(x + 1, y + 17, 26, 1, 'ffd75e'); a.box(x, y + 10, 28, 1, '8e2238')
    for i in range(0, 28, 3): a.box(x + i, y + 20, 2, 2, 'ffd75e')
    a.rows(m - 48, y + 6, SCALE, line=K, g='ffd75e', G='c08a30', y='ffe89a'); a.rows(m + 30, y + 6, COINS, line=K, y='ffd75e', Y='c08a30', w='fff4b0')
    # 카운터 위 물건들 (가운데 물건 자리만 비움)
    WK = dict(w='d8a868', v='a87444', r='e8606a', R='b03848', g='7cc46c', G='4a8a48')
    a.rows(m + 48, y + 6, LEDGER, line=K, p='fff8e6', l='b8a088', b='8a3a4c', f='ffffff', F='b8c8d8')
    for x, it in ((-62, CANDLE), (66, jar(*Y1)), (75, flask(*P1)), (-88, flask(*G1)), (-97, bottle(*R1)), (-80, flask(*B1)), (102, GLOBE), (113, books(R1, B1, G1)), (-127, CHEST), (128, CANDLE)): a.rows(m + x, y + 6, it[0], line=K, **it[1])
    a.rows(m + 85, y + 7, APPLES, line=K, **WK)
    a.rows(m - 112, y + 7, BREAD[0], line=K, **BREAD[1])
    return a.im

def night(im, more=()):
    """어둠의 상인용: 밝기만 남겨 밤 보라로, 원래 색은 조금만. 불꽃 · 보석 · 금은 은은하게 남김"""
    out = im.copy(); px = out.load(); keep = {c(h) for h in ('ff9a3c', 'ffe89a', 'e0b8ff', 'b080e8') + tuple(more)}
    for y in range(out.height):
        for x in range(out.width):
            q = px[x, y]
            if q[3] == 0 or q in keep or q == c(K): continue
            l = (q[0] * .3 + q[1] * .59 + q[2] * .11) / 255; l = l ** 1.6; t = (22 + 74 * l, 14 + 52 * l, 40 + 92 * l)
            px[x, y] = tuple(round(t[i] * .84 + q[i] * .16 * (.35 + .65 * l)) for i in range(3)) + (255,)
    return out

METAL = dict(iron=('e2e6ea', 'aab2bc', '6c7480'), steel=('ffffff', 'b4d0ec', '6a8cb8'), dwarf=('fff0a8', 'f0b84c', 'a8642c'))
BLADE = "............ll\n...........lml\n..........lmd.\n.........lmd..\n........lmd...\n.......lmd....\n......lmd.....\n.gg..lmd......\n..ggmmd.......\n...ggd........\n...wggg.......\n..ww..gg......\n.ww...........\ngg............"
BOW = "mmWWWWWwww....\nms.....WWwwg..\n..s......Wggg.\n...s.......gw.\n....s......Www\n.....s......Ww\n......s.....Ww\n.......s.....W\n........s....W\n.........s...W\n..........s..W\n...........s.W\n............sm\n............mm"
FOCUS = "....ggggg.....\n...gPPpppg....\n..gPwPpppqg...\n..gPPppppqg...\n..gppppqqqg...\n...gpqqqqg....\n....ggggg.....\n.....mld......\n......l.......\n......W.......\n......W.......\n......W.......\n.....mld......"
def gear():
    r = {}
    for m, (l, md, d) in METAL.items():
        for n, g in (('blade', BLADE), ('bow', BOW), ('focus', FOCUS)):
            a = Art(16, 16); a.rows(1, 14, g, line=K, l=l, m=md, d=d, g=md if n == 'focus' else 'e0a83c', w='ffffff' if n == 'focus' else 'c08a5c', W='8a5838', s='f4f2fa', P='e0b8ff', p='a070e0', q='6a40a8'); r[f'{m}_{n}'] = a.im
    return r

if __name__ == '__main__':
    out = sys.argv[1]; os.makedirs(out, exist_ok=True)
    w, k, t = wall(), counter(), awning()
    for n, im in {'wall': w, 'awning': t, 'cart_awning': night(t), 'counter': k, 'cart_wall': night(w), 'cart_counter': night(k, ('ffd75e', 'c08a30', 'fff4b0')), **gear()}.items(): im.save(f'{out}/{n}.png')

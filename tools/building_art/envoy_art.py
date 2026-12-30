"""남작의 사자: 대화창 초상 (56x60 -> 336x360) + 지도 도트 (한 장 40x40, 걷기 160x120)
python tools/building_art/envoy_art.py <저장소 폴더> <내보낼 폴더>   (tools/building_art/talk_people.py의 붓을 빌려 씀)"""
import sys, os
sys.path.insert(0, os.path.join(sys.argv[1], 'tools/building_art'))
from PIL import Image
from talk_people import *
OUT = sys.argv[2]
WIG = ('ffffff', 'e6e0ee', 'a9a0bd'); COAT = ('ffd25e', 'd99a2b', '8f5a22'); HAT = ('5a4a72', '35294a', '1f1730')
GOLD = ('ffe89a', 'ffd75e', 'c08a30'); PLUME = ('ff7a6a', 'c8303c', '7a1c34'); LACE = ('ffffff', 'f6eee0', 'c9b8b4'); PAPER = ('fff8e4', 'f2dfb4', 'c4a070')
SK = ('f7cdb0', 'cf8f7c', 'e88a86')

def portrait(face=''):
    p = Pic(); dx = 1; sk = SK
    # 뒤로 길게 휜 붉은 깃털
    pl = poly((37, 9), (41, 3), (47, 0), (53, 2), (55, 8), (53, 14), (50, 17), (51, 11), (49, 7), (45, 7), (41, 12))
    p.part(pl, PLUME, hi={(x, y) for x, y in pl if y < 4}); p.px([(42, 8), (44, 5), (47, 3), (50, 4), (52, 7), (52, 11)], PLUME[2])
    neck(p, sk); coat(p, COAT, 1)
    for s in (0, 1):   # 금실 어깨 술
        e = poly((9, 48), (15, 46), (19, 49), (9, 52)); p.part(mir(e) if s else e, GOLD)
        t = {(x, y) for x in (9, 11, 13, 15) for y in (53, 54)}; p.px(mir(t) if s else t, GOLD[2])
    # 기운 자국 (품삯이 밀린 남작네 살림)
    p.part(box(41, 55, 46, 59), ('8fae72', '5f8a5a', '3c5c48'), right=1); p.px([(40, 56), (40, 58), (47, 56), (47, 58), (42, 54), (44, 54)], 'fff4dc')
    # 겹겹이 레이스
    for y, w in ((54, 5), (50, 7), (45, 9)):
        m = box(28 - w, y, 27 + w, y + 3) | {(x, y + 4) for x in range(28 - w, 28 + w) if x % 3}
        p.part(m, LACE, right=1)
    # 가발: 뒷머리와 옆의 돌돌 말린 머리 세 단
    p.part(ell(9, 8, 46, 40), WIG, right=3)
    for s in (0, 1):
        for y in (20, 27, 34):
            r = ell(6, y, 15, y + 7); p.part(mir(r) if s else r, WIG, right=2)
            m = {(9, y + 3), (10, y + 2), (11, y + 2), (12, y + 3), (12, y + 4), (11, y + 5)}; p.px(mir(m) if s else m, WIG[2])
    head(p, sk, dx, 43)
    p.px(box(17, 36, 20, 37) | box(37, 36, 40, 37), sk[2])
    # 내리깐 눈 · 한쪽만 치켜올린 눈썹
    eyes(p, {'': 'half', 'sour': 'open'}[face], dx)
    p.px([(18, 25), (19, 25), (20, 26), (21, 26), (22, 26), (23, 27)] if face == '' else [(18, 24), (19, 24), (20, 25), (21, 25), (22, 26), (23, 26)], '6a5a78')
    p.px([(35, 23), (36, 22), (37, 22), (38, 22), (39, 23), (40, 24)] if face == '' else [(35, 26), (36, 26), (37, 25), (38, 25), (39, 24), (40, 24)], '6a5a78')
    # 길고 뾰족한 코
    nose = poly((28, 29), (30, 29), (31, 34), (33, 36), (30, 37), (27, 36)); p.px(nose, sk[0]); p.px([(31, 33), (32, 34), (33, 35), (34, 36), (33, 37), (32, 37), (31, 37), (30, 37), (29, 37), (28, 37)], sk[1]); p.px([(32, 36), (31, 36)], sk[2])
    # 기름 바른 콧수염: 양 끝이 말려 올라감
    p.px(box(24, 39, 28, 39) | box(31, 39, 35, 39) | {(22, 40), (23, 40), (24, 40), (25, 40), (21, 40), (20, 39), (19, 38), (20, 37), (21, 38), (34, 40), (35, 40), (36, 40), (37, 40), (38, 40), (39, 39), (40, 38), (39, 37), (38, 38), (29, 38), (30, 38)}, K)
    p.px(box(27, 41, 31, 41) if face == '' else box(27, 41, 32, 41), '8e3a3e'); p.px([(32, 41)] if face == '' else [(26, 42), (33, 42)], '8e3a3e')
    p.px({(29, 43), (30, 43)}, K)   # 턱의 점 수염
    # 세모 모자
    crown = poly((15, 17), (16, 9), (22, 5), (34, 5), (40, 9), (41, 17)); p.part(crown, HAT, hi=box(19, 8, 25, 9))
    brim = poly((2, 9), (6, 9), (13, 15), (28, 12), (43, 15), (50, 9), (54, 9), (52, 16), (44, 22), (28, 20), (12, 22), (4, 16)); p.part(brim, HAT, hi={(x, y) for x, y in brim if 8 < x < 20 and y == 17})
    edge = {(x, y) for x, y in brim if (x, y - 1) not in brim}; p.px(edge, GOLD[1]); p.px({(x, y) for x, y in edge if x > 34}, GOLD[2])
    p.part(ell(25, 13, 30, 18), GOLD, right=1); p.px([(27, 15), (28, 15), (27, 16), (28, 16)], PLUME[1])
    # 두루마리 고발장 + 붉은 봉랍
    p.part(poly((8, 45), (14, 43), (17, 58), (11, 59)), PAPER, hi=poly((9, 46), (10, 46), (12, 57), (11, 57))); p.part(box(6, 43, 15, 45), PAPER, right=1)
    p.px([(12, 48), (13, 48), (12, 50), (13, 50), (14, 50)], PAPER[2])
    p.part(ell(12, 51, 16, 55), PLUME, right=1); fist(p, 9, 55, sk, 7, 4)
    return p.im

for f, n in (('', 'envoy'), ('sour', 'envoy_sour')):
    portrait(f).resize((336, 360), 0).save(f'{OUT}/{n}.png')

# ── 지도 도트: 세바스 걷기 시트의 몸과 얼굴 위에 새 옷 · 가발 · 모자
src = Image.open(os.path.join(sys.argv[1], 'assets/pixel/characters/walk/sebas.png')).convert('RGBA')
sheet = Image.new('RGBA', (160, 120))
def rgb(h): return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
HATF = """
.........KKKKK..........
.......KKhhnnnKK........
.KKK..KhhnnnnnnnK..KKK..
KgggKKKnnnnnnnnnKKKgggK.
KnnngggnnnnynnnngggnnnK.
.KnnnnngggyrygggnnnnnK..
..KKnnnnnnnynnnnnnnKK...
....KKKKKKKKKKKKKKK.....
"""
HATS = """
.......KKKKKK...........
.....KKhhnnnnK..........
KKK.KhhnnnnnnnK.....KK..
KggKKnnnnnnnnnnKKKKKggK.
KnnggnnnnnnnnnggggggnnK.
.KnnngggggggggnnnnnnKK..
..KKnnnnnnnnnnnnnKKK....
....KKKKKKKKKKKKK.......
"""
HATB = HATF.replace('y', 'n').replace('r', 'n').replace('nnnnnnnggg', 'nnnnnnnggg')
PLF = "..KKKK.\n.KPPPPK\nKPpppPK\nKpKKKpK\nKpK..KK\n.K....."
COL = {'K': K, 'n': HAT[1], 'h': HAT[0], 'g': GOLD[1], 'y': GOLD[1], 'r': PLUME[1], 'p': PLUME[1], 'P': PLUME[0], 'w': WIG[1], 'W': WIG[0], 's': WIG[2], 'o': PAPER[1], 'O': PAPER[0], 'c': COAT[1], 'l': LACE[1], 'S': SK[0], 'd': SK[1], 'G': '5f8a5a'}
def art(im, ox, oy, rows, flip=False):
    rows = rows.strip('\n').split('\n')
    for y, r in enumerate(rows):
        for x, ch in enumerate(r[::-1] if flip else r):
            if ch != '.' and 0 <= ox + x < 40 and 0 <= oy + y < 40: im.putpixel((ox + x, oy + y), rgb(COL[ch]) + (255,))
for row in range(3):
    for col in range(4):
        cell = src.crop((col * 18, row * 29, col * 18 + 18, row * 29 + 29)); im = Image.new('RGBA', (40, 40))
        for y in range(29):
            for x in range(18):
                r, g, b, a = cell.getpixel((x, y))
                if not a: continue
                h = '%02x%02x%02x' % (r, g, b); lum = (r + g + b) / 3
                skin = r > 200 and r - b > 40
                if h != K and not skin:
                    if y < 17 and lum > 110: h = WIG[0] if lum > 215 else WIG[1] if lum > 165 else WIG[2]
                    elif y >= 15:
                        if y >= 27: h = '3a2430'
                        elif y >= 24: h = '5a4a72'
                        else: h = COAT[1] if lum < 60 else COAT[0] if lum < 150 else LACE[1]
                elif skin: h = SK[1] if g < 170 else SK[0]
                im.putpixel((x + 11, y + 11), rgb(h) + (255,))
        bob = 0
        if row == 0:
            art(im, 9, 20, "KKK\nwwwK\nWssK\nwwwK\nWssK\nKKK".replace('wwwK', 'KwwK').replace('WssK', 'KWsK')); art(im, 27, 20, "KKK\nKwwK\nKsWK\nKwwK\nKsWK\n.KKK")
            art(im, 16, 26, "K.KddK.K\n.KK..KK.")
            art(im, 17, 28, ".llll.\nllllll\n.llll."); art(im, 24, 31, "GG\nGG")
            art(im, 24, 7, PLF); art(im, 8, 10, HATF)
            if col < 3: art(im, 8, 28, "KKKK\nKOoK\nKrrK\nKooK\nKKKK")
        elif row == 1:
            art(im, 27, 22, "SSK\nSSSK\nKKK."); art(im, 25, 26, "KKKK\n...K")
            art(im, 14, 20, ".sss\nsWws\nswss\n.ss.\nsWws\n.sss")
            art(im, 10, 7, PLF, True); art(im, 9, 10, HATS)
            if col < 3: art(im, 25, 28, "KKKKK\nKOooK\nKrooK\nKKKKK")
        else:
            art(im, 17, 25, "KKKKKK\nKrrrrK\nKKwsKK\n.KwsK.\n.KwsK.\n..KK..")
            art(im, 9, 7, PLF, True); art(im, 8, 10, HATB)
        sheet.paste(im, (col * 40, row * 40))
os.makedirs(f'{OUT}/walk', exist_ok=True)
sheet.save(f'{OUT}/walk/envoy.png'); sheet.crop((0, 0, 40, 40)).save(f'{OUT}/envoy_map.png')
c2 = Image.new('RGBA', (1400, 480), (74, 156, 74, 255))
for i, n in enumerate(('envoy', 'envoy_sour')): c2.alpha_composite(Image.open(f'{OUT}/{n}.png'), (i * 330, 60))
c2.alpha_composite(sheet.resize((640, 480), 0), (720, 0)); c2.save(f'{OUT}/preview.png')

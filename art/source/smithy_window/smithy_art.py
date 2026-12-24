"""대장간 제작 창 그림 (C-278): 뒷배경 한 장. 창 안쪽 (1068×588)에 한 칸 5픽셀로 가운데 · 아래 맞춤.
forge.png 280×117 (화덕 불 켜짐) · forge_cold.png (불 꺼짐: 주인 없음). 가운데 물건 · 사람은 게임이 위에 그림.
붓 · 색은 tools/building_art/shop_art.py를 가져다 씀.
python tools/building_art/smithy_art.py assets/pixel/smithy"""
import sys, os
sys.path.insert(0, os.environ.get('SHOP_ART', os.path.dirname(os.path.abspath(__file__))))
from shop_art import Art, O, K, BARREL, WOOD, METAL, BLADE, BOW, CANDLE
W, H, CX, FLOOR = 280, 117, 132, 84   # CX = 목록과 정보 칸 사이의 가운데
ANVIL = """
mmmmmmmmmmmmmmmmmmmmmm....
lllllllllllllllllllllllll.
mmmmmmmmmmmmmmmmmmmmmmmdd.
.ddmmmmmmmmmmmmmmmmmddd...
....ddmmmmmmmmmmmdd.......
.......mmmmmmmdd..........
.......mmmmmmmdd..........
.....mmmmmmmmmmmdd........
...mmmmmmmmmmmmmmmdd......"""
STUMP = """
wwwwwwwwwwwwwwwwww
wWWwWWWWwWWWWwWWWv
vWWWWvWWWWWWWvWWWv
vWWWWvWWWWWWWvWWvv
vWWWWWWWvWWWWWWWvv
vvWWWWWWvWWWWWWvvv"""
HAMMER = "mmmm.\nmmmdd\nmmmdd\n..w..\n..W..\n..w..\n..W..\n..w..\n..W.."
TONGS = "m...d\nm...d\n.m.d.\n..m..\n.d.m.\n.d.m.\n.d.m.\n.d.m.\n.d.m.\n.d.m."
def flame(a, x, y, w, h):
    """불: 바깥 주황 → 노랑 → 흰 심지, 들쭉날쭉한 혀"""
    tips = (.55, .9, .62, 1.0, .7, .95, .5)
    for i in range(w):
        t = tips[i * len(tips) // w]; e = 1 - abs(i - w / 2 + .5) / (w / 2) * .5; k = int(h * t * e)
        for j in range(k):
            f = j / max(h * e, 1); a.box(x + i, y - j, 1, 1, 'fff4b0' if f < .22 and 3 < i < w - 4 else 'ffd75e' if f < .45 else 'ff9a3c' if f < .75 else 'e85a30')
def back(lit=True):
    a = Art(W, H)
    a.box(0, 0, W, H, '8a6a5c')                       # 돌벽
    for j, y in enumerate(range(0, FLOOR, 7)):
        a.box(0, y, W, 1, '6e5048')
        for x in range(-(j % 2) * 7, W, 14):
            a.box(x, y, 1, 7, '6e5048'); a.box(x + 1, y + 1, 12, 1, '9c7c6a')
            if (x * 5 + j * 11) % 9 == 0: a.box(x + 1, y + 1, 13, 6, '7e5e52')
            if (x * 3 + j * 7) % 11 == 0: a.box(x + 1, y + 1, 13, 6, '96786a')
    for x in (4, 90, 172, 268): a.box(x - 1, 0, 8, FLOOR, O); a.box(x, 0, 6, FLOOR, 'a8683c'); a.box(x, 0, 1, FLOOR, 'd09058'); a.box(x + 5, 0, 1, FLOOR, '7a4a2c')  # 기둥
    a.box(0, 0, W, 6, 'a8683c'); a.box(0, 0, W, 1, 'd09058'); a.box(0, 5, W, 1, '7a4a2c'); a.box(0, 6, W, 1, O)
    a.box(0, FLOOR, W, H - FLOOR, '6c5a5c'); a.box(0, FLOOR - 1, W, 1, O)                  # 돌바닥
    for j, y in enumerate((FLOOR, FLOOR + 5, FLOOR + 12, FLOOR + 21)):
        a.box(0, y, W, 1, '584848' if j else '7c6a68')
        nxt = (FLOOR + 5, FLOOR + 12, FLOOR + 21, H)[j]
        for x in range((j * 9) % 18, W, 18 + j * 3): a.box(x, y, 1, nxt - y, '584848'); a.box(x + 2, y + 1, 9, 1, '7c6a68')
    # 화덕: 굴뚝 갓 + 벽돌 몸 + 아궁이
    x0, x1 = CX - 27, CX + 27
    a.box(CX - 11, 6, 22, 22, O); a.box(CX - 10, 6, 20, 22, '74504a'); a.box(CX - 10, 6, 2, 22, '96685c')
    for i in range(9):
        w = 24 + i * 4; a.box(CX - w // 2 - 1, 26 + i * 2, w + 2, 2, O); a.box(CX - w // 2, 26 + i * 2, w, 2, ('5c6470', '4e5662')[i % 2]); a.box(CX - w // 2, 26 + i * 2, 3, 2, '8a94a2')
    a.box(x0 - 3, 44, 60, 4, O); a.box(x0 - 2, 44, 58, 3, 'aab2bc'); a.box(x0 - 2, 46, 58, 1, '6c7480')
    a.box(x0 - 1, 48, 56, FLOOR - 47, O); a.box(x0, 48, 54, FLOOR - 48, 'a85440')
    for j, y in enumerate(range(48, FLOOR, 5)):
        a.box(x0, y, 54, 1, '7a3a32')
        for x in range(x0 + (j % 2) * 5, x1, 10): a.box(x, y, 1, min(5, FLOOR - y), '7a3a32'); y + 1 < FLOOR and a.box(x + 1, y + 1, min(6, x1 - x - 1), 1, 'c87058')
    m0, mw, mt = CX - 18, 36, 53
    a.box(m0 - 1, mt + 2, mw + 2, FLOOR - mt - 6, K); a.box(m0 + 1, mt, mw - 2, 3, K); a.box(m0, mt + 3, mw, FLOOR - mt - 8, '3a1a20')
    if lit: a.box(m0 + 2, mt + 6, mw - 4, 20, '6a2420'); flame(a, m0 + 2, FLOOR - 7, mw - 4, 24)
    for i in range(0, mw, 4): a.box(m0 + i, FLOOR - 7 - (i // 4) % 2, 4, 3, ('e85a30', 'ff9a3c')[(i // 4) % 2] if lit else ('4a4048', '383038')[(i // 4) % 2])
    a.box(m0 - 3, FLOOR - 4, mw + 6, 4, '8a94a2'); a.box(m0 - 3, FLOOR - 4, mw + 6, 1, 'c8d0d8'); a.box(m0 - 3, FLOOR - 1, mw + 6, 1, O)
    if lit:                                                                                # 바닥에 번진 불빛
        px = a.im.load()
        for y in range(FLOOR, H):
            for x in range(W):
                d = abs(x - CX) / (34 + (y - FLOOR) * 1.2); k = max(0, 1 - d) * (1 - (y - FLOOR) / 44)
                k = int(k * 4) / 4 * .5
                p = px[x, y]; px[x, y] = tuple(round(p[i] + (t - p[i]) * k) for i, t in enumerate((255, 150, 70))) + (255,)
    I = METAL['iron']; S = METAL['steel']
    a.box(93, 26, 13, 2, O); a.box(93, 25, 13, 1, 'd09058')                                 # 벽에 건 연장
    a.rows(97, 36, HAMMER, line=K, m=I[1], d=I[2], w='d89a60', W='8a5838'); a.rows(161, 38, TONGS, line=K, m=I[0], d=I[1]); a.box(158, 26, 12, 2, O); a.box(158, 25, 12, 1, 'd09058')
    for bx in (40, 60, 190, 212, 234):                                                      # 양옆 무기 걸이
        a.box(bx - 2, 30, 18, 2, O); a.box(bx - 2, 29, 18, 1, 'd09058')
        a.rows(bx, 46, BOW if bx in (60, 212) else BLADE, line=K, l=S[0], m=S[1], d=S[2], g='e0a83c', w='c08a5c', W='8a5838', s='f4f2fa')
    for bx in (38, 62, 192, 216, 240): a.rows(bx, FLOOR + 6, BARREL, line=K, m='aab2bc', M='6c7480', **WOOD)
    # 모루 + 나무 밑동 (가운데 앞), 물건은 모루 위 가운데
    a.rows(CX - 9, 108, STUMP, line=K, **WOOD); a.box(CX - 9, 103, 18, 1, 'e8b880')
    a.rows(CX - 12, 101, ANVIL, line=K, l='e2e6ea', m='8a94a2', d='565e6a')
    return a.im
if __name__ == '__main__':
    out = sys.argv[1]; os.makedirs(out, exist_ok=True)
    back(True).save(f'{out}/forge.png'); back(False).save(f'{out}/forge_cold.png')

"""7일 밤의 남작: 걷기 시트 (160x120, 앞 = 지금 baron_day 그림 그대로) + 남작의 마차 (지금 마차의 색만 바꾸고 초승달을 뺌)
python tools/building_art/baron_visit_art.py <저장소> <내보낼 폴더>"""
import sys, os
from PIL import Image
G, OUT = sys.argv[1], sys.argv[2]
P = G + '/assets/pixel/'
def rgb(h): return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,)
K = '1b1020'
HAIR = ('c9c5cf', '8d8a97', '5c5968'); BODY = ('6d7590', '3d4259', '262a3d'); GOLD = 'ffd75e'; TEAL = '2f9c92'; FUR = 'b7a888'; FURD = '85775c'
day = Image.open(P + 'characters/baron_day.png').convert('RGBA'); seb = Image.open(P + 'characters/walk/sebas.png').convert('RGBA')
sheet = Image.new('RGBA', (160, 120))
def dots(im, rows, ox, oy, col):
    for y, r in enumerate(rows.split('/')):
        for x, ch in enumerate(r):
            if ch != '.': im.putpixel((ox + x, oy + y), rgb(col[ch]))
C = {'K': K, 'g': GOLD, 't': TEAL, 'h': HAIR[1], 'H': HAIR[0], 'd': HAIR[2], 'f': FUR, 'F': FURD, 'b': BODY[1], 'B': BODY[0]}
for col in range(4):
    im = Image.new('RGBA', (40, 40)); im.alpha_composite(day, (8, 12))
    if col in (1, 2):   # 한 발씩 듦
        x0, x1 = (8, 20) if col == 1 else (20, 32)
        foot = im.crop((x0, 35, x1, 40)); im.paste((0, 0, 0, 0), (x0, 35, x1, 40)); im.alpha_composite(foot, (x0, 34))
    sheet.paste(im, (col * 40, 0))
    for row in (1, 2):
        cell = seb.crop((col * 18, row * 29, col * 18 + 18, row * 29 + 29)); im = Image.new('RGBA', (40, 40))
        for y in range(29):
            for x in range(18):
                r, g, b, a = cell.getpixel((x, y))
                if not a: continue
                h = '%02x%02x%02x' % (r, g, b); lum = (r + g + b) / 3; skin = r > 200 and r - b > 40
                if h != K and not skin:
                    if y < 17 and lum > 90: h = HAIR[0] if lum > 215 else HAIR[1] if lum > 150 else HAIR[2]
                    elif y >= 15: h = BODY[0] if lum > 90 else BODY[1] if lum > 32 else BODY[2]
                elif skin: h = 'c98f78' if g < 170 else 'f0bd94'
                im.putpixel((x + 11, y + 11), rgb(h))
        if row == 1:
            dots(im, 'ggggggggggggggt', 13, 17, C)                       # 머리띠
            dots(im, 'Kddh/Kdhh/Kdhh/.Kdh/..KK', 11, 23, C)              # 등 뒤로 긴 머리
            dots(im, 'hhhh/dhhhK/.dhhK/..dhK/...K', 23, 23, C)           # 수염
            dots(im, '.KKKKK/KFfFfK/KgggggK', 15, 26, C)                 # 털 깃과 어깨 갑옷
        else:
            dots(im, 'gggggggggggggggg', 12, 17, C)
            dots(im, 'KhdhhhdhhdhK/KhdhhhdhhdhK/.KhdhhdhhdK./..KKKKKKKK', 14, 25, C)
            dots(im, 'KKK/Kgg/KBb', 9, 27, C); dots(im, 'KKK/ggK/bBK', 28, 27, C)
        sheet.paste(im, (col * 40, row * 40))
os.makedirs(OUT + '/walk', exist_ok=True); sheet.save(OUT + '/walk/baron_day.png')
# 마차: 보라 → 이끼 낀 짙은 초록, 붉은 커튼 → 갈색, 초승달 → 빈 문장 방패, 말 → 갈색
for n in ('cart', 'cart_w0', 'cart_w1', 'cart_w2', 'cart_w3'):
    im = Image.open(P + 'cellar/%s.png' % n).convert('RGBA'); px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if not a or '%02x%02x%02x' % (r, g, b) == K: continue
            l = (r * 3 + g * 5 + b * 2) / 10
            if x < 63:
                if 24 <= x <= 37 and 22 <= y <= 38 and r > 180 and g > 130: px[x, y] = rgb('2f4a3a')
                elif b > r and b > g: px[x, y] = (int(l * .72), int(l * 1.12), int(l * .82), 255)
                elif r > 110 and g < 70 and b < 90 and y < 50: px[x, y] = (int(r * .72), int(r * .5), int(r * .32), 255)
            elif abs(r - g) < 40 and b >= g: px[x, y] = (min(255, int(l * 1.55)), int(l * .98), int(l * .68), 255)
    for y, r in enumerate('KKKKKKK/KgggggK/KgfFfgK/KgfFfgK/KgfFfgK/.KgFgK./..KgK../...K...'.split('/')):
        for x, ch in enumerate(r):
            if ch != '.': px[27 + x, 24 + y] = rgb({'K': K, 'g': 'c08a30', 'f': '7a4634', 'F': '482634'}[ch])
    im.save(OUT + '/baron_%s.png' % n)

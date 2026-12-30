"""8일 낮의 바르그: 걷기 시트 (160x120, 앞 = 지금 varg 그림 그대로) + 타고 오는 검은 말 (마차의 말에서 수레를 뗌)
python tools/building_art/varg_visit_art.py <저장소> <내보낼 폴더>"""
import sys, os
from PIL import Image
G, OUT = sys.argv[1], sys.argv[2]
P = G + '/assets/pixel/'
def rgb(h): return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,)
K = '1b1020'
HAIR = ('5a5468', '373240', '262230'); COAT = ('9a6040', '754832', '4a2c26'); FUR = ('cdbf9c', '9a8b6c'); G1 = 'ffd75e'; SKIN = ('d99a72', 'b06a4e')
day = Image.open(P + 'characters/varg.png').convert('RGBA'); seb = Image.open(P + 'characters/walk/sebas.png').convert('RGBA')
C = {'K': K, 'g': G1, 'h': HAIR[1], 'H': HAIR[0], 'd': HAIR[2], 'f': FUR[0], 'F': FUR[1], 'c': COAT[1], 'C': COAT[2], 's': SKIN[0], 'w': 'f4ecd8'}
def dots(im, rows, ox, oy):
    for y, r in enumerate(rows.split('/')):
        for x, ch in enumerate(r):
            if ch != '.': im.putpixel((ox + x, oy + y), rgb(C[ch]))
sheet = Image.new('RGBA', (160, 120))
for col in range(4):
    im = Image.new('RGBA', (40, 40)); im.alpha_composite(day, (10, 11))
    if col in (1, 2):
        x0, x1 = (10, 20) if col == 1 else (20, 30)
        foot = im.crop((x0, 36, x1, 40)); im.paste((0, 0, 0, 0), (x0, 36, x1, 40)); im.alpha_composite(foot, (x0, 35))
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
                    elif y >= 15: h = COAT[0] if lum > 90 else COAT[1] if lum > 32 else COAT[2]
                elif skin: h = SKIN[1] if g < 170 else SKIN[0]
                im.putpixel((x + 11, y + 11), rgb(h))
        if row == 1:
            dots(im, 'Khdd/Khhd/Khdd/.Kgg/.KKK', 11, 20)            # 뒤로 묶은 머리와 금 고리
            dots(im, 'sssss/sssKsK/sssKsK/hsssK/hhhhhK/dhhwgK/.dhhhK/..KKK', 22, 22)         # 수염 · 금니
            dots(im, '..KKKKKK/.KfFfFfK/KfFfFfFfK/KFfFfFfFK/.KKcccKK', 14, 26)  # 털 어깨
        else:
            dots(im, 'KhdhhhhhdhhK/KhdhhhhhdhhK/.KdhhhhhhdK./..KKggKKKK../....KhhK', 14, 22)
            dots(im, 'KfFfFfFfFfFfFfK/KFfFfFfFfFfFfFK', 12, 27)
        sheet.paste(im, (col * 40, row * 40))
os.makedirs(OUT + '/walk', exist_ok=True); sheet.save(OUT + '/walk/varg.png')
# 말: 마차 그림의 오른쪽 말만. 고삐 · 채 · 띠를 말 털빛으로 덮고 검은 말로
for n in ('cart', 'cart_w0', 'cart_w1', 'cart_w2', 'cart_w3'):
    im = Image.open(P + 'cellar/%s.png' % n).convert('RGBA').crop((70, 0, 128, 70)); px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if not a: continue
            if x < 5 and y > 30 or (x < 32 and y < 28): px[x, y] = (0, 0, 0, 0); continue
            if '%02x%02x%02x' % (r, g, b) == K: continue
            if abs(r - g) < 40 and b >= g:
                l = (r * 3 + g * 5 + b * 2) / 10; px[x, y] = (int(l * .50 + 8), int(l * .42 + 4), int(l * .44 + 8), 255)
            elif x < 34 and y > 28: px[x, y] = rgb('3a2f38')
    for bx, by, bw, bh, col in ((14, 27, 15, 3, K), (15, 28, 13, 8, '6e3326'), (15, 28, 13, 1, 'a8573a'), (15, 35, 13, 1, G1), (20, 36, 1, 9, '4a2c26'), (19, 45, 3, 2, 'c08a30')):   # 안장 · 등자
        for y in range(by, by + bh):
            for x in range(bx, bx + bw): px[x, y] = rgb(col)
    for y in range(32, 54):   # 꼬리
        x0 = max(1, 6 - (y - 32) // 2) if y < 42 else 1; x1 = 6 if y < 46 else 5 if y < 51 else 3
        for x in range(x0, x1 + 1): px[x, y] = rgb(K if x in (x0, x1) or y == 53 else HAIR[1])
    im.save(OUT + '/varg_horse_%s.png' % n)
    ride = im.copy(); man = sheet.crop((0, 40, 40, 80)).crop((0, 0, 40, 36)); ride.alpha_composite(man, (2, 0))
    for y in range(34, 46):   # 다리
        for x in range(20, 26):
            ride.putpixel((x, y), rgb(K if x in (20, 25) or y == 45 else COAT[1] if y < 41 else '3a2620'))
    ride.save(OUT + '/varg_ride_%s.png' % n)

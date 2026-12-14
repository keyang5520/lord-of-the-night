# 영주 미라벨 시험 그림 (C-060): 초상 64×64 · 몸 32×48. 실행: python lord_test.py (Pillow 필요)
from PIL import Image, ImageDraw

P = dict(
    bg=(27, 22, 34), smoke1=(42, 36, 51), smoke2=(58, 50, 71),
    out=(14, 11, 18),
    sk0=(214, 205, 230), sk1=(176, 164, 200), sk2=(132, 118, 160), sk3=(92, 79, 118),
    hr0=(92, 76, 118), hr1=(60, 49, 80), hr2=(41, 33, 55), hr3=(23, 18, 30),
    eye=(226, 40, 58), glow=(255, 120, 120), scl=(238, 234, 248),
    lip=(120, 98, 140),
    ct0=(74, 69, 102), ct1=(52, 48, 73), ct2=(37, 32, 51), ct3=(24, 20, 34),
    au0=(240, 214, 140), au1=(200, 160, 82), au2=(128, 94, 45),
    rd0=(184, 50, 61), rd1=(142, 31, 42), rd2=(94, 18, 25),
)


def poly(d, pts, c):
    d.polygon(pts, fill=P[c])


def px(img, pts, c):
    for x, y in pts:
        if 0 <= x < img.width and 0 <= y < img.height:
            img.putpixel((x, y), P[c] + (255,))


def line(d, a, b, c):
    d.line([a, b], fill=P[c])


def outline(img, col='out'):
    w, h = img.size
    src = img.copy()
    for y in range(h):
        for x in range(w):
            if src.getpixel((x, y))[3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and src.getpixel((nx, ny))[3] > 0:
                        img.putpixel((x, y), P[col] + (255,))
                        break


# ---------------- portrait 64x64 ----------------
def portrait():
    S = 64
    fg = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(fg)
    # cape (red lining) behind shoulders
    poly(d, [(0, 50), (10, 44), (14, 64), (0, 64)], 'rd1')
    poly(d, [(64, 50), (54, 44), (50, 64), (64, 64)], 'rd2')
    poly(d, [(0, 54), (6, 50), (9, 64), (0, 64)], 'rd2')
    # hair back mass
    poly(d, [(19, 14), (24, 7), (32, 5), (40, 7), (46, 14), (48, 30), (50, 46),
             (47, 58), (42, 50), (22, 50), (17, 58), (14, 46), (16, 30)], 'hr2')
    # coat shoulders
    poly(d, [(4, 64), (6, 52), (14, 46), (25, 43), (32, 50), (39, 43), (50, 46),
             (58, 52), (60, 64)], 'ct1')
    poly(d, [(36, 46), (39, 43), (50, 46), (58, 52), (60, 64), (40, 64)], 'ct2')
    poly(d, [(6, 56), (14, 48), (20, 47), (12, 64), (5, 64)], 'ct0')
    # small dress collar (C-060: 드레스 깃)
    poly(d, [(25, 45), (31, 48), (32, 52), (26, 49)], 'ct0')
    poly(d, [(39, 45), (33, 48), (32, 52), (38, 49)], 'ct2')
    # neck
    poly(d, [(28, 37), (36, 37), (36, 46), (32, 50), (28, 46)], 'sk2')
    poly(d, [(32, 38), (36, 37), (36, 46), (32, 50)], 'sk3')
    # face
    face = [(23, 16), (41, 16), (42, 26), (40, 32), (36, 37), (32, 41), (28, 37), (24, 32), (22, 26)]
    poly(d, face, 'sk0')
    poly(d, [(33, 16), (41, 16), (42, 26), (40, 32), (36, 37), (32, 41), (33, 30)], 'sk1')
    poly(d, [(37, 24), (42, 24), (40, 32), (36, 37), (34, 38)], 'sk2')
    # ears (pointed)
    poly(d, [(23, 25), (14, 20), (17, 24), (23, 30)], 'sk1')
    poly(d, [(41, 25), (50, 20), (47, 24), (41, 30)], 'sk2')
    px(fg, [(18, 23), (19, 24), (20, 25), (21, 26)], 'sk2')
    px(fg, [(46, 23), (45, 24), (44, 25), (43, 26)], 'sk3')
    # hair: bangs + side strands over face
    poly(d, [(20, 14), (26, 8), (32, 7), (38, 8), (44, 14), (45, 20), (41, 17), (38, 22),
             (35, 16), (32, 21), (29, 16), (26, 22), (23, 17), (19, 21)], 'hr1')
    poly(d, [(20, 16), (23, 17), (24, 28), (22, 44), (19, 52), (18, 36)], 'hr1')
    poly(d, [(44, 16), (41, 17), (40, 28), (42, 44), (45, 54), (46, 36)], 'hr2')
    poly(d, [(28, 8), (33, 7), (30, 13), (27, 19)], 'hr0')
    for a, b in [((24, 9), (21, 18)), ((30, 9), (28, 17)), ((22, 20), (20, 34)), ((43, 20), (44, 36)), ((21, 36), (19, 48))]:
        line(d, a, b, 'hr0')
    for a, b in [((35, 9), (37, 18)), ((41, 11), (43, 19)), ((39, 26), (41, 42))]:
        line(d, a, b, 'hr3')
    # shadow under bangs
    px(fg, [(x, 22) for x in range(26, 31)] + [(x, 22) for x in range(33, 39)], 'sk1')
    px(fg, [(x, 23) for x in range(35, 40)], 'sk2')
    # brows (thin, gentle — C-060 미라벨)
    px(fg, [(24, 22), (25, 21), (26, 21), (27, 21), (28, 22)], 'hr2')
    px(fg, [(40, 22), (39, 21), (38, 21), (37, 21), (36, 22)], 'hr2')
    # eyes: big and round, red, 3 rows
    for ex in (23, 35):
        px(fg, [(ex + k, 25) for k in range(1, 5)], 'hr3')          # upper lid
        px(fg, [(ex, 26), (ex + 5, 26), (ex, 27), (ex + 5, 27)], 'hr3')  # corners
        for row in (26, 27, 28):
            px(fg, [(ex + k, row) for k in range(1, 5)], 'scl')
        px(fg, [(ex + 2, 26), (ex + 3, 26), (ex + 2, 27), (ex + 3, 27)], 'eye')
        px(fg, [(ex + 2, 28), (ex + 3, 28)], 'rd1')
        px(fg, [(ex + 2, 26)], 'glow')
        px(fg, [(ex + k, 29) for k in range(1, 5)], 'sk2')          # lower lid line
    # nose (small)
    px(fg, [(32, 31), (32, 32)], 'sk2')
    # mouth (small) + tiny fang
    px(fg, [(31, 35), (32, 35), (33, 35)], 'lip')
    px(fg, [(33, 36)], 'scl')
    # cheekbone / jaw line
    px(fg, [(35, 33), (36, 32), (37, 31)], 'sk3')
    # gold trim on collar + clasp
    for a, b in [((14, 46), (25, 43)), ((39, 43), (50, 46)), ((25, 45), (31, 48)), ((39, 45), (33, 48))]:
        line(d, a, b, 'au1')
    poly(d, [(32, 50), (35, 54), (32, 58), (29, 54)], 'au1')
    px(fg, [(31, 52), (31, 53), (30, 54)], 'au0')
    px(fg, [(33, 55), (32, 57), (34, 54)], 'au2')
    px(fg, [(32, 54)], 'rd0')
    # coat fold highlights
    for a, b in [((10, 54), (8, 63)), ((52, 52), (55, 63)), ((20, 50), (17, 63))]:
        line(d, a, b, 'ct0')
    # long side hair down past the shoulders (C-060: 허리까지 긴 머리)
    poly(d, [(20, 16), (23, 17), (24, 30), (23, 44), (22, 64), (14, 64), (16, 44), (18, 30)], 'hr1')
    poly(d, [(44, 16), (41, 17), (40, 30), (41, 44), (42, 64), (50, 64), (48, 44), (46, 30)], 'hr2')
    for a, b in [((21, 30), (18, 62)), ((43, 30), (46, 62))]:
        line(d, a, b, 'hr0')
    outline(fg)
    # background with smoke
    bg = Image.new('RGBA', (S, S), P['bg'] + (255,))
    b = ImageDraw.Draw(bg)
    for box, a0, a1, c in [((-20, -6, 22, 40), 290, 40, 'smoke1'), ((40, -10, 84, 34), 140, 260, 'smoke1'),
                           ((-6, 18, 20, 44), 300, 60, 'smoke2'), ((46, 22, 72, 48), 120, 240, 'smoke2'),
                           ((-14, 30, 14, 62), 300, 20, 'smoke1'), ((50, 0, 70, 20), 150, 270, 'smoke2')]:
        b.arc(box, a0, a1, fill=P[c], width=2)
    bg.alpha_composite(fg)
    return bg


# ---------------- full body 32x48 ----------------
def body():
    W, H = 32, 48
    Y = 4  # C-060: 키를 4픽셀 작게 (머리부터 아래로 밂)
    fg = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(fg)

    def T(pts):
        return [(x, y + Y) for x, y in pts]

    # cape back (red lining shows on sides)
    poly(d, T([(8, 12), (24, 12), (29, 40), (24, 43), (8, 43), (3, 40)]), 'ct3')
    poly(d, T([(8, 14), (4, 40), (7, 42), (10, 20)]), 'rd1')
    poly(d, T([(24, 14), (28, 40), (25, 42), (22, 20)]), 'rd2')
    poly(d, T([(5, 36), (4, 40), (7, 42)]), 'rd0')
    # long hair back, down to the waist
    poly(d, T([(11, 3), (16, 1), (21, 3), (22, 8), (23, 20), (22, 28), (19, 30), (13, 30), (10, 28), (9, 20), (10, 8)]), 'hr2')
    # dress skirt to the ankles (red hem)
    poly(d, [(10, 30), (22, 30), (25, 46), (7, 46)], 'ct1')
    poly(d, [(16, 30), (22, 30), (25, 46), (16, 46)], 'ct2')
    line(d, (7, 45), (25, 45), 'rd0')
    px(fg, [(12, 47), (13, 47), (19, 47), (20, 47)], 'out')
    px(fg, [(12, 34), (11, 39), (10, 43)], 'ct0')
    # bodice
    poly(d, T([(10, 13), (22, 13), (23, 22), (22, 26), (10, 26), (9, 22)]), 'ct1')
    poly(d, T([(16, 13), (22, 13), (23, 22), (22, 26), (16, 26)]), 'ct2')
    # belt gold
    poly(d, T([(10, 25), (22, 25), (22, 26), (10, 26)]), 'au1')
    px(fg, T([(15, 25), (16, 25), (15, 26), (16, 26)]), 'au0')
    # arms
    poly(d, T([(7, 14), (10, 13), (11, 22), (9, 27), (7, 26)]), 'ct0')
    poly(d, T([(22, 13), (25, 14), (25, 26), (23, 27), (21, 22)]), 'ct2')
    px(fg, T([(7, 27), (8, 27), (8, 28)]), 'sk1')
    px(fg, T([(24, 27), (23, 28), (24, 28)]), 'sk2')
    # collar gold + brooch
    for a, b in [((11, 13), (16, 17)), ((21, 13), (16, 17))]:
        line(d, (a[0], a[1] + Y), (b[0], b[1] + Y), 'au1')
    px(fg, T([(16, 17), (16, 18)]), 'rd0')
    poly(d, T([(10, 10), (13, 9), (12, 14)]), 'ct2')
    poly(d, T([(22, 10), (19, 9), (20, 14)]), 'ct3')
    # neck + face
    poly(d, T([(15, 10), (17, 10), (17, 13), (15, 13)]), 'sk2')
    poly(d, T([(13, 4), (19, 4), (19, 8), (17, 11), (15, 11), (13, 8)]), 'sk0')
    poly(d, T([(16, 4), (19, 4), (19, 8), (17, 11), (16, 11)]), 'sk1')
    # bangs + long side strands
    poly(d, T([(12, 2), (16, 1), (20, 2), (21, 5), (19, 4), (17, 6), (16, 4), (14, 6), (13, 4), (11, 5)]), 'hr1')
    poly(d, T([(11, 5), (13, 6), (12, 16), (11, 28), (9, 28), (10, 16)]), 'hr1')
    poly(d, T([(21, 5), (19, 6), (20, 16), (21, 28), (23, 28), (22, 16)]), 'hr2')
    px(fg, T([(14, 2), (13, 3)]), 'hr0')
    # eyes: round, red
    px(fg, T([(14, 6), (18, 6)]), 'hr3')
    px(fg, T([(14, 7), (18, 7)]), 'eye')
    px(fg, T([(13, 7), (19, 7)]), 'scl')
    px(fg, T([(16, 9)]), 'lip')
    outline(fg)
    return fg


def up(img, k):
    return img.resize((img.width * k, img.height * k), Image.NEAREST)


p = portrait()
b = body()
p.save('lord_portrait_64.png'); b.save('lord_body_32x48.png')
sheet = Image.new('RGBA', (64 * 8 + 32 * 8 + 48, 64 * 8), P['bg'] + (255,))
sheet.alpha_composite(up(p, 8), (0, 0))
bb = Image.new('RGBA', (32, 48), P['bg'] + (255,)); bb.alpha_composite(b)
sheet.alpha_composite(up(bb, 8), (64 * 8 + 24, (64 * 8 - 48 * 8) // 2))
sheet.save('lord_preview.png')
print('ok')

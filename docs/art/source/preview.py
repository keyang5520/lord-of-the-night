import sys, random
from PIL import Image
sys.path.insert(0, '/home/claude/px')
import art

out = sys.argv[1]
tiles, B, C = art.main(out)
BG = (58, 44, 34, 255)

def sheet(items, cell, cols, scale):
    rows = (len(items) + cols - 1) // cols
    im = Image.new('RGBA', (cols * cell, rows * cell), BG)
    for i, (k, img) in enumerate(items):
        x = (i % cols) * cell + (cell - img.width) // 2
        y = (i // cols) * cell + (cell - img.height) // 2
        im.alpha_composite(img, (x, y))
    return im.resize((im.width * scale, im.height * scale), Image.NEAREST)

sheet(list(tiles.items()), 20, 7, 4).save(f'{out}/preview_tiles.png')
sheet(list(B.items()), 68, 6, 2).save(f'{out}/preview_buildings.png')
sheet(list(C.items()), 20, 5, 4).save(f'{out}/preview_characters.png')

# sample territory scene 24 x 15 tiles
W, H = 24, 15
rnd = random.Random(7)
scene = Image.new('RGBA', (W * 16, H * 16), BG)
grid = [['grass' if rnd.random() < 0.7 else 'grass2' for _ in range(W)] for _ in range(H)]
for x in range(W):
    grid[0][x] = 'forest'
    if x < 6 or x > 18:
        grid[1][x] = 'forest'
for y in range(H):
    grid[y][0] = 'forest'; grid[y][W - 1] = 'rock' if y > 8 else 'forest'
for y in range(2, 6):
    for x in range(9, 15):
        grid[y][x] = 'castle_ground'
for y in range(6, H):
    grid[y][11] = 'path'; grid[y][12] = 'path'
for x in range(3, 21):
    grid[9][x] = 'path'
for y in range(11, H):
    for x in range(18, 22):
        grid[y][x] = 'water'
grid[12][17] = 'herb'; grid[13][16] = 'herb'; grid[3][3] = 'rock'
for y in range(H):
    for x in range(W):
        scene.alpha_composite(tiles[grid[y][x]], (x * 16, y * 16))
place = [('castle', 9, 1), ('house', 3, 6), ('house', 5, 10), ('canteen', 14, 6), ('blood_vault', 7, 2),
         ('lumber_yard', 1, 2), ('gallows', 9, 7), ('well', 13, 10), ('ruin', 7, 11), ('smithy', 16, 2)]
for k, x, y in place:
    scene.alpha_composite(B[k], (x * 16, y * 16))
for k, x, y in [('servant', 182, 150), ('servant2', 100, 158), ('ghoul', 40, 70), ('lord', 180, 92), ('sebas', 208, 92)]:
    scene.alpha_composite(C[k], (x, y))
scene.resize((scene.width * 3, scene.height * 3), Image.NEAREST).save(f'{out}/preview_scene.png')
print('ok')

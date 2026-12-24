"""확인용 그림만: 실제 게임 크기 (32px 장비 격자 · 36px 전리품 칸)와 4배 (64px), 기존 아이콘과 나란히.
저장소 맨 위에서: python art/source/story_art/exclusive/src/preview.py"""
from PIL import Image
E = "art/source/story_art/exclusive/"; I = "assets/pixel/icons/"; S = "assets/pixel/shop/"
N = ["bram", "brann", "kas", "sera", "elin"]
rows = [[E+f"ex_{n}.png" for n in N] + [S+"steel_blade.png", S+"steel_bow.png", I+"accessory.png"],
        [E+f"mat_ex_{n}.png" for n in N] + [I+"wolf_fang.png", I+"hide.png", I+"herb.png"]]
W = 8*88+24+16; im = Image.new("RGB", (W, 2*(88+56+56+24)+8), (30, 24, 34))
def cell(x, y, size, px, p, sil=False):
    im.paste((90, 84, 94), (x, y, x+size, y+size)); im.paste((18, 13, 20), (x+1, y+1, x+size-1, y+size-1))
    a = Image.open(p).convert("RGBA").resize((px, px), 0)
    if sil: a = Image.merge("RGBA", [a.getchannel("A").point(lambda v: 200 if v else 0)]*3 + [a.getchannel("A")])
    o = (size-px)//2; im.paste(a, (x+o, y+o), a)
for r, row in enumerate(rows):
    y = 12+r*224
    for i, p in enumerate(row):
        x = 12+i*88+(16 if i > 4 else 0)
        cell(x, y, 80, 64, p); cell(x+12, y+88, 56, 36, p); cell(x, y+150, 38, 32, p); cell(x+42, y+150, 38, 32, p, True)
im.save("art/source/story_art/preview/exclusive_icons.png")

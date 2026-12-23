"""지금 그림으로 preview.png (인물 7) · preview_battle.png (전투 화면)를 만듦. GIF는 show.lua. 실행: python preview_now.py
변신 후 모습은 ../../battle_fx/lord/vamp_on.png · vamp_hit.png (C-227), 적은 ../enemy_night, 배경은 게임 것"""
import os
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__)); DOT = os.path.join(HERE, "..", ".."); FX = os.path.join(DOT, "..", "battle_fx", "lord"); GAME = os.path.join(DOT, "..", "..", "..", "assets", "pixel", "battle")
FONT = ImageFont.truetype("C:/Windows/Fonts/malgunbd.ttf", 13)
META = {l.split()[0]: list(map(int, l.split()[1:6])) for l in open(os.path.join(FX, "frames.txt"))}


def hero(n, f=0, foe=False):
    return Image.open(os.path.join(DOT, "enemy_night" if foe else "hero_night", n + "_sheet.png")).convert("RGBA").crop((f * 144, 0, f * 144 + 144, 116)), 54, 108


def form(n, f=0):
    w, h, _, ax, ay = META[n]; return Image.open(os.path.join(FX, n + ".png")).convert("RGBA").crop((f * w, 0, f * w + w, h)), ax, ay


def put(page, sprite, x, y, flip=False, shadow=True):
    im, ax, ay = sprite
    if flip: im = im.transpose(Image.Transpose.FLIP_LEFT_RIGHT); ax = im.width - 1 - ax
    if shadow: s = Image.new("RGBA", page.size); ImageDraw.Draw(s).ellipse([x - 27, y - 6, x + 27, y + 6], fill=(5, 4, 10, 140)); page.alpha_composite(s)
    t = Image.new("RGBA", page.size); t.paste(im, (x - ax, y - ay)); page.alpha_composite(t)


def name(page, x, y, text, c=(207, 226, 248)):
    ImageDraw.Draw(page).text((x, y), text, font=FONT, fill=c, anchor="mt", stroke_width=1, stroke_fill=(12, 9, 16))


page = Image.new("RGBA", (560, 290), (20, 34, 36, 255))
for x0, y0, x1, y1 in ((8, 8, 276, 282), (284, 8, 552, 141), (284, 149, 552, 282)): ImageDraw.Draw(page).rectangle([x0, y0, x1, y1], fill=(25, 42, 45, 255))
put(page, hero("mirabel"), 66, 212); name(page, 66, 226, "미라벨 (평소)"); put(page, form("vamp_on", 2), 190, 212, shadow=False); name(page, 190, 226, "미라벨 (변신 후)", (255, 160, 168))
for k, (n, t) in enumerate((("bram", "브람"), ("bran", "브란"), ("sera", "세라"), ("kas", "카스"), ("elin", "엘린"))):
    x, y = ((330, 122), (412, 122), (506, 122), (366, 263), (462, 263))[k]; put(page, hero(n), x, y); name(page, x + 34 if False else x, y + 2 if False else y - 108, t)
page.convert("RGB").resize((560 * 4, 290 * 4), 0).save(os.path.join(HERE, "..", "preview.png"))

night, lit = (Image.open(os.path.join(GAME, "bg", "camp_%s.png" % k)).convert("RGBA") for k in ("night", "lit")); m = Image.new("L", night.size); ImageDraw.Draw(m).ellipse([310, 68, 466, 224], fill=255); ImageDraw.Draw(m).ellipse([444, 60, 520, 136], fill=255)
field = Image.composite(lit, night, m).resize((1152, 648), 0)
who = [("elin", 0, 330, 262, 0, "엘린"), ("bram", 14, 262, 330, 0, "브람"), ("sera", 14, 300, 452, 0, "세라"), ("kas", 12, 470, 270, 0, "카스"), ("bran", 12, 560, 446, 0, "브란")]
foes = [("bandit_archer", 0, 856, 246, "도적 궁수"), ("bandit_raider", 0, 846, 392, "도적단 돌격대"), ("vigilante", 0, 720, 404, "자경단"), ("empire_scout", 0, 972, 226, "정찰병")]
todo = [(y, "ally", n, f, x, t) for n, f, x, y, _, t in who] + [(y, "foe", n, f, x, t) for n, f, x, y, t in foes] + [(352, "hit", "bandit", 28, 634, "도적")]
for y, kind, n, f, x, t in sorted(todo):
    if kind == "hit": put(field, form("vamp_hit", 2), x - 74, y + 4, shadow=False)
    put(field, hero(n, f, kind != "ally"), x, y, kind != "ally"); name(field, x, y + 8, t, (207, 226, 248) if kind == "ally" else (255, 220, 192)); d = ImageDraw.Draw(field); hp = {"hit": .3}.get(kind, .9)
    d.rectangle([x - 25, y - 101, x + 25, y - 94], fill=(12, 9, 16)); d.rectangle([x - 24, y - 100, x - 24 + int(48 * hp), y - 95], fill=(123, 208, 138) if kind == "ally" else (224, 56, 76))
field.convert("RGB").resize((2304, 1296), 0).save(os.path.join(HERE, "..", "preview_battle.png"))

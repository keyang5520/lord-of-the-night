"""동료 스킬 미리보기 (C-227 ②): 전투 배경에서 처음부터 끝까지. → ../show/이름.gif + 이름.png (네 순간). 실행: python show_party.py [bram ...]
게임에는 아무것도 안 넣음."""
import math, os, sys
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__)); ART = os.path.join(HERE, "..", ".."); OUT = os.path.join(HERE, "..", "show"); os.makedirs(OUT, exist_ok=True)
W, H, Z, DT = 320, 200, 3, 45
DIR, META = {}, {}
for d in ("party", "party_big"):  # 같은 이름이면 큰 버전이 이김
    for l in open(os.path.join(HERE, "..", d, "frames.txt")): n, *v = l.split(); META[n] = list(map(int, v)); DIR[n] = d
load = lambda *p: Image.open(os.path.join(ART, *p)).convert("RGBA"); SHEET = {}
FONT = ImageFont.truetype("C:/Windows/Fonts/malgunbd.ttf", 11)
BG = {k: load("battle_ui", "bg", "bg_%s.png" % k) for k in ("night", "lit")}


def fx(n):
    if n not in SHEET: SHEET[n] = load("battle_fx", DIR[n], n + ".png")
    return SHEET[n]


def ground(x, y, lit=0, at=(0, 0), r=0):
    """배경 도트 하나 = 인물 도트 둘. 불빛 원 안은 밝은 판"""
    box = (x, y, x + W // 2, y + H // 2); im = BG["night"].crop(box)
    if r:
        m = Image.new("L", im.size); ImageDraw.Draw(m).ellipse([at[0] / 2 - r / 2, at[1] / 2 - r / 2.6, at[0] / 2 + r / 2, at[1] / 2 + r / 2.6], fill=255); im = Image.composite(BG["lit"].crop(box), im, m)
    return im.resize((W, H), 0)


class Stage:
    def __init__(s, bg): s.im = bg.copy()
    def put(s, im, x, y): t = Image.new("RGBA", s.im.size); t.paste(im, (round(x), round(y))); s.im.alpha_composite(t)
    def man(s, who, frame, x, y, flip=False, tint=None, alpha=1.0):
        path = ("battle_dot", "hero_night", who + "_sheet.png") if who in ("bram", "bran", "sera", "kas", "elin") else ("battle_dot", "enemy_night", who + "_sheet.png")
        if who not in SHEET: SHEET[who] = load(*path)
        c = SHEET[who].crop((frame * 144, 0, frame * 144 + 144, 116)); foot = 54
        if flip: c = c.transpose(Image.Transpose.FLIP_LEFT_RIGHT); foot = 89
        if tint: k = Image.new("RGBA", c.size, (*tint, 255)); k.putalpha(c.getchannel("A")); c = k
        if alpha < 1: c.putalpha(c.getchannel("A").point(lambda v: int(v * alpha)))
        elif not tint: sh = Image.new("RGBA", s.im.size); ImageDraw.Draw(sh).ellipse([x - 26, y - 6, x + 26, y + 6], fill=(6, 4, 12, 130)); s.im.alpha_composite(sh)
        s.put(c, x - foot, y - 108)
    def play(s, n, t, x, y, loop=False, flip=False):
        w, h, k, ax, ay = META[n][:5]; ms = META[n][5:]
        if t < 0 or (t >= sum(ms) and not loop): return
        t %= sum(ms); i = 0
        while t >= ms[i]: t -= ms[i]; i += 1
        c = fx(n).crop((i * w, 0, i * w + w, h))
        if flip: c = c.transpose(Image.Transpose.FLIP_LEFT_RIGHT); ax = w - ax
        s.put(c, x - ax, y - ay)
    def tint(s, c, a): s.im.alpha_composite(Image.new("RGBA", s.im.size, (*c, int(255 * max(a, 0)))))


lerp = lambda a, b, u: a + (b - a) * min(max(u, 0), 1)
ease = lambda u: 1 - (1 - min(max(u, 0), 1)) ** 3
idle = lambda t, p=0: int(t / 140 + p) % 8
def act(t, times, first):  # 동작 장
    for i, m in enumerate(times):
        t -= m
        if t < 0: return first + i
    return None
SWING = [70, 70, 70, 150, 50, 70, 100, 80, 80, 80, 80, 100]; BOW = [80, 80, 70, 80, 120, 180, 60, 80, 100, 80, 80, 100]
reel = lambda t, p=9: 0 if t < 0 or t > 420 else p * (1 - t / 420) ** 2 + (math.sin(t / 21) * 2 * (1 - t / 420) if t > 40 else 0)


def bram(t):
    s = Stage(ground(186, 104)); foe = 232 if t > 900 else lerp(276, 232, t / 900); hit = 1300; a = act(t - 150, SWING, 8)
    s.tint((10, 6, 4), .35 * (1 if 800 < t < 2150 else 0))
    held = hit <= t; walking = t < 900
    s.man("bandit", (20 + int(t / 100) % 8) if walking else (28 if 0 <= t - hit < 180 else 29 if held and t < hit + 1100 else idle(t)), foe + (math.sin(t / 25) * 1.5 if hit < t < hit + 500 else 0), 168, True, tint=(255, 244, 236) if 0 <= t - hit < 70 else None)
    s.man("bram", a if a else idle(t), 70, 172)
    if 420 <= t < 760: u = (t - 420) / 340; s.play("trap_fly", t, lerp(92, 232, u), lerp(120, 170, u) - math.sin(u * 3.14) * 46, loop=True)
    s.play("trap_set", t - 730, 232, 172) if t < 980 else None
    s.play("maw", t - 730, 232, 168)
    return s.im, (5 if 0 <= t - hit < 60 else 3 if 0 <= t - hit < 200 else 0), "브람 · 덫 놓기"


def bran(t):
    s = Stage(ground(186, 104, at=(258, 160), r=130)); pull = ease((t - 1120) / 800); x = 248 - 96 * pull
    s.play("aegis_back", t - 240, 74, 170); fr = act(t - 200, SWING, 8)
    s.man("vigilante", 28 if 700 < t < 900 else (20 + int(t / 90) % 8 if pull > 0 and pull < 1 else idle(t)), x + 34, 160, True)
    s.man("bandit", 28 if 640 < t < 840 else (20 + int(t / 90) % 8 if pull > 0 and pull < 1 else idle(t, 3)), x, 176, True)
    s.man("bran", fr if fr else idle(t), 74, 172); s.play("aegis", t - 240, 74, 170)
    if t > 900: s.play("taunt_on", t, x, 74, loop=True); s.play("taunt_on", t + 200, x + 34, 55, loop=True)
    if t > 1500: s.play("guard_on", t, 74, 172, loop=True)
    return s.im, (5 if 480 <= t < 560 else 2 if 560 <= t < 760 else 0), "브란 · 끌어내기"


def sera(t):
    out = t > 1330; s = Stage(ground(186, 104, at=(250, 168), r=0 if out else 150)); fr = act(t - 250, [120, 120, 120, 150, 200, 200, 60, 80, 100, 80, 80, 100], 8)
    fl = (250 - 23, 170 - 80); s.man("vigilante_off" if out else "vigilante", 28 if 0 <= t - 1330 < 160 else 29 if 0 <= t - 1330 < 400 else idle(t), 250 + reel(t - 1330, 7), 170, True)
    s.man("sera", fr if fr else idle(t), 62, 172); s.play("gather", t - 360, 104, 117)
    if 1150 <= t < 1330: u = (t - 1150) / 180; x, y = lerp(112, fl[0], u), lerp(117, fl[1], u); s.play("hawk", t, x, y, loop=True)
    s.play("gale", t - 1330, *fl)
    if 0 <= t - 1330 < 50: s.tint((240, 255, 250), .16)
    return s.im, (5 if 0 <= t - 1330 < 80 else 2 if 0 <= t - 1330 < 260 else 0), "세라 · 횃불 쏘기"


def kas(t):
    s = Stage(ground(186, 104)); go = 500; hit = go + 160; f = 236 if t > 480 else lerp(200, 236, t / 480); s.tint((8, 4, 20), .45 if go < t < 2150 else 0)
    s.man("bandit", 20 + int(t / 80) % 8 if t < go else (28 if t < hit + 1000 else 29 if t < 2500 else idle(t)), f + (math.sin(t / 17) * 3 if hit < t < hit + 420 else 0), 170, t > go, tint=(255, 244, 236) if hit < t < hit + 420 and int(t / 45) % 3 == 0 else None)
    if t < go: s.man("kas", idle(t), 60, 172)
    elif t < hit + 420:  # 사라졌다 나타나며 베기
        spots = [(190, 172, 0), (280, 174, 1), (206, 178, 0), (272, 168, 1), (196, 172, 0)]; k = min(int((t - go) / 116), 4); u = (t - go) % 116 / 116; px, py, fl = spots[k]; ox, oy, of = spots[k - 1] if k else (60, 172, 0)
        for q in range(4): v = q / 4; s.man("kas", 12, lerp(ox, px, v), lerp(oy, py, v), bool(fl), tint=(116, 92, 190), alpha=.5 * v * (1 - u))
        s.man("kas", 12 + min(int(u * 3), 2), px, py, bool(fl))
    else: s.man("kas", act(t - hit - 420, [90, 90, 90, 90], 15) or idle(t), 176, 174)
    s.play("execute", t - hit, f, 128); s.play("bound_on", t, f, 128, loop=True) if t > hit + 1420 else None
    return s.im, (4 if hit < t < hit + 400 and int(t / 45) % 2 else 6 if 0 <= t - (hit + 842) < 90 else 0), "카스 · 붙잡기"


def elin(t):
    s = Stage(ground(186, 104)); s.tint((30, 22, 8), .25 if 500 < t < 2300 else 0); healed = t > 1300; up = t > 1420
    s.play("rose_back", t - 480, 214, 172); fr = act(t - 200, SWING, 8)
    s.man("bran", 34 if not up else (32 if t < 1540 else idle(t)), 214, 172); s.man("elin", fr if fr else idle(t), 78, 172); s.play("censer", t - 220, 78, 172)
    if 420 <= t < 640:
        for q in range(4): u = (t - 420 - q * 25) / 190; s.play("ember", t + q * 50, lerp(100, 214, u), lerp(126, 120, u) - math.sin(u * 3.14) * (26 + q * 9), loop=True) if 0 < u < 1 else None
    s.play("rose", t - 480, 214, 172); hp = .25 + .6 * ease((t - 900) / 1000); d = ImageDraw.Draw(s.im); d.rectangle([213 - 25, 70, 213 + 25, 76], fill=(12, 9, 16)); d.rectangle([213 - 24, 71, 213 - 24 + int(48 * hp), 75], fill=(123, 208, 138))
    return s.im, 0, "엘린 · 응급 처치"


LENGTH = {"bram": 2600, "bran": 2500, "sera": 3050, "kas": 2900, "elin": 2700}; SHOTS = {"bram": (1090, 1240, 1340, 1620), "bran": (470, 580, 980, 1330), "sera": (700, 1240, 1370, 1850), "kas": (800, 1400, 1510, 1760), "elin": (620, 900, 1300, 1700)}
for name in sys.argv[1:] or LENGTH:
    def shot(t):
        im, shake, title = globals()[name](t); im = im.convert("RGB")
        if shake: k = t // DT; a, b = (shake if k % 2 else -shake), (shake // 2 if k % 3 else -shake // 2); big = im.resize((W + 12, H + 8), 0); big.paste(im, (6 + a, 4 + b)); im = big.crop((6, 4, 6 + W, 4 + H))
        ImageDraw.Draw(im).text((8, 6), title, font=FONT, fill=(240, 232, 244), stroke_width=1, stroke_fill=(12, 9, 16)); return im.resize((W * Z, H * Z), 0)
    frames = [shot(t) for t in range(0, LENGTH[name], DT)]; frames[0].save(os.path.join(OUT, name + ".gif"), save_all=True, append_images=frames[1:], duration=DT, loop=0)
    page = Image.new("RGB", (W * Z * 2 + 6, H * Z * 2 + 6))
    for k, t in enumerate(SHOTS[name]): page.paste(shot(t), (k % 2 * (W * Z + 6), k // 2 * (H * Z + 6)))
    page.save(os.path.join(OUT, name + ".png")); print(name)

if not sys.argv[1:]:  # 다섯을 한 장에
    page = Image.new("RGB", (W * 2 * 2 + 4, H * 2 * 3 + 8), (20, 16, 26))
    for k, n in enumerate(LENGTH): im = Image.open(os.path.join(OUT, n + ".png")).crop((W * Z + 6, H * Z + 6, W * Z * 2 + 6, H * Z * 2 + 6) if n != "bran" else (0, H * Z + 6, W * Z, H * Z * 2 + 6)); page.paste(im.resize((W * 2, H * 2), 0), (k % 2 * (W * 2 + 4), k // 2 * (H * 2 + 4)))
    page.save(os.path.join(OUT, "all.png"))

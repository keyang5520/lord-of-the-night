"""눈으로 보는 용도: ../preview.gif · preview.png (C-227). 실행: python preview.py"""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
LORD, DOT = os.path.join(ROOT, "lord"), os.path.join(ROOT, "..", "battle_dot")
META = {l.split()[0]: list(map(int, l.split()[1:])) for l in open(os.path.join(LORD, "frames.txt"))}
STRIP = {n: Image.open(os.path.join(LORD, n + ".png")).convert("RGBA") for n in META}
BODY = {k: Image.open(os.path.join(DOT, p)).convert("RGBA") for k, p in (("foe", "enemy_night/bandit_sheet.png"), ("ally", "hero_night/bran_sheet.png"), ("lord", "hero_night/mirabel_sheet.png"))}
FONT = ImageFont.truetype("C:/Windows/Fonts/malgunbd.ttf", 13)
W, H, COLS, FOOT = 212, 170, 5, 150
# 이름, 인물, [(그림, 자리 f 발 · c 가슴 · h 머리 · s 왼쪽, 시작 ms, 반복, 인물 뒤)]
CELLS = [
    ("낚아채기", "foe", [("claw", "c", 300, 0, 0)]), ("박쥐 장막", "", [("veil", "c", 200, 0, 0)]), ("밤안개", "foe", [("mist", "c", 0, 1, 0)]),
    ("달 가리기", "", [("eclipse", "c", 200, 0, 0), ("eclipse_on", "c", 850, 1, 0)]), ("불씨 삼키기", "", [("snuff", "c", 200, 0, 0)]),
    ("속삭임", "foe", [("whisper", "h", 200, 0, 0), ("lure_on", "h", 880, 1, 0)]), ("꼭두각시", "foe", [("puppet", "f", 100, 0, 0), ("puppet_on", "f", 485, 1, 0)]),
    ("그림자 올가미", "foe", [("tether", "c", 300, 0, 0)]), ("한 획 (벤 상처)", "foe", [("gash", "c", 300, 0, 0)]), ("피의 표식", "foe", [("mark", "c", 200, 0, 0), ("mark_on", "h", 720, 1, 0)]),
    ("붉은 자국", "", [("trail", "c", 200, 0, 0), ("stain", "f", 760, 1, 0)]), ("남김없이", "foe", [("fang", "c", 200, 0, 0)]), ("피의 가호", "ally", [("bless", "f", 150, 0, 0), ("bless_on", "f", 1080, 1, 0)]),
    ("돌아보지 마", "foe", [("grip", "f", 100, 0, 0), ("grip_on", "f", 400, 1, 0)]), ("붉은 밤", "ally", [("rage_on", "f", 0, 1, 1)]),
    ("서약의 잔", "ally", [("oath", "f", 100, 0, 0)]), ("붉은 달이 짐", "", [("frenzy_off", "c", 300, 0, 0)]), ("돌아보지 마의 눈", "", [("dread", "c", 200, 0, 0)]),
    ("낚아채기 (끝까지 참음)", "foe", [("claw_4", "c", 300, 0, 0)]), ("한 획", "", [("stroke", "s", 200, 0, 0)])]


def frame(name, t, loop):
    times = META[name][5:]
    if t < 0 or (t >= sum(times) and not loop): return None
    t %= sum(times)
    for i, ms in enumerate(times):
        t -= ms
        if t < 0: return i


def lay(cell, im, x, y):
    top = Image.new("RGBA", cell.size); top.paste(im, (x, y)); cell.alpha_composite(top)


def scene(t):
    out = Image.new("RGB", (W * COLS, H * 4))
    for k, (name, who, effects) in enumerate(CELLS):
        cell = Image.new("RGBA", (W, H), (24, 36, 40, 255) if (k % COLS + k // COLS) % 2 else (28, 41, 45, 255))
        for under in (1, 0):
            if not under and who:
                i = 11 if who == "lord" else t // 140 % 8
                im = BODY[who].crop((i * 144, 0, i * 144 + 144, 116))
                lay(cell, im.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if who == "foe" else im, W // 2 - (89 if who == "foe" else 54), FOOT - 108)
            for fx, at, start, loop, behind in effects:
                i = frame(fx, t - start, loop)
                if behind != under or i is None: continue
                w, h, _, ax, ay = META[fx][:5]; im = STRIP[fx].crop((i * w, 0, i * w + w, h))
                if at == "s": im = im.resize((w // 2, h), 0); ax //= 2
                x, y = {"f": (W // 2, FOOT), "c": (W // 2, FOOT - 46 if who else 84), "h": (W // 2, FOOT - 94), "s": (20, 84)}[at]
                lay(cell, im, x - ax, y - ay)
        ImageDraw.Draw(cell).text((6, 3), name, font=FONT, fill=(236, 226, 240, 255))
        out.paste(cell.convert("RGB"), (k % COLS * W, k // COLS * H))
    return out


frames = [scene(t) for t in range(0, 2000, 60)]
frames[0].save(os.path.join(ROOT, "preview.gif"), save_all=True, append_images=frames[1:], duration=60, loop=0)
scene(500).save(os.path.join(ROOT, "preview.png"))


def form():
    """본모습: 소녀 → 고치 → 여왕 → 할큄 → 흩어짐 (2배)"""
    out = []
    def shot(name, i, girl=False, pose=11):
        w, h, _, ax, ay = META[name][:5]; cell = Image.new("RGBA", (w, h), (20, 26, 32, 255))
        if girl: lay(cell, BODY["lord"].crop((pose * 144, 0, pose * 144 + 144, 116)), ax - 54, ay - 108)
        lay(cell, STRIP[name].crop((i * w, 0, i * w + w, h)), 0, 0); out.append((cell.convert("RGB").resize((w * 2, h * 2), 0), META[name][5 + i]))
    for i in range(19): shot("vamp_in", i, i < 6)
    for i in range(8): shot("vamp_on", i)
    for i in range(9): shot("vamp_hit", i)
    for i in range(4): shot("vamp_on", i)
    for i in range(META["vamp_off"][2]): shot("vamp_off", i, i > 9, 34)
    out.append((out[-1][0], 500))
    out[0][0].save(os.path.join(ROOT, "preview_form.gif"), save_all=True, append_images=[f for f, _ in out[1:]], duration=[ms for _, ms in out], loop=0)


form()


def party():
    """동료 재주 모음"""
    here = os.path.join(ROOT, "party"); meta = {l.split()[0]: list(map(int, l.split()[1:])) for l in open(os.path.join(here, "frames.txt"))}; strip = {n: Image.open(os.path.join(here, n + ".png")).convert("RGBA") for n in meta}
    body = {k: Image.open(os.path.join(DOT, "hero_night", k + "_sheet.png")).convert("RGBA") for k in ("bram", "bran", "sera", "kas", "elin")}; body["foe"] = BODY["foe"]
    cells = [("브람 · 덫 놓기", "", [("trap_set", "f", 200, 0), ("trap_on", "f", 640, 1)]), ("덫을 밟음", "foe", [("trap_snap", "f", 300, 0), ("trap_hold", "f", 860, 1)]), ("길들인 이빨", "foe", [("trap_wolf", "f", 300, 0)]), ("터지는 덫", "foe", [("trap_blast", "f", 300, 0)]),
             ("물러나는 동안", "bran", [("guard_on", "f", 0, 1)]), ("도발당한 적", "foe", [("taunt_on", "h", 0, 1)]), ("날아오는 횃불 떨굼", "", [("torch_hit", "c", 300, 0)]),
             ("젖은 화살", "", [("splash", "c", 300, 0)]), ("정확한 셈", "foe", [("expose", "c", 300, 0)]), ("사슬에 묶임", "foe", [("bound_on", "c", 0, 1)]), ("빚 독촉", "foe", [("coins", "f", 300, 0)]),
             ("살아 계시죠", "kas", [("revive", "f", 100, 0)]), ("향 피우기", "elin", [("censer", "f", 200, 0)]), ("잠드는 향", "foe", [("incense", "c", 0, 1), ("drowse_on", "h", 0, 1)])]
    out = []
    for t in range(0, 1800, 60):
        page = Image.new("RGB", (W * 4, H * 4))
        for k, (name, who, effects) in enumerate(cells):
            cell = Image.new("RGBA", (W, H), (24, 36, 40, 255) if (k % 4 + k // 4) % 2 else (28, 41, 45, 255)); mid = 70 if name.startswith("브란") else W // 2
            if who: i = t // 140 % 8; im = body[who].crop((i * 144, 0, i * 144 + 144, 116)); lay(cell, im.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if who == "foe" else im, mid - (89 if who == "foe" else 54), FOOT - 108)
            for fx, at, start, loop in effects:
                ms = meta[fx][5:]; q = t - start
                if q < 0 or (q >= sum(ms) and not loop): continue
                q %= sum(ms); i = next(a for a in range(len(ms)) if sum(ms[:a + 1]) > q); w, h, _, ax, ay = meta[fx][:5]
                x, y = {"f": (mid, FOOT), "c": (mid, FOOT - 44 if who else 90), "h": (mid, FOOT - 98)}[at]; lay(cell, strip[fx].crop((i * w, 0, i * w + w, h)), x - ax, y - ay)
            ImageDraw.Draw(cell).text((6, 3), name, font=FONT, fill=(236, 226, 240, 255)); page.paste(cell.convert("RGB"), (k % 4 * W, k // 4 * H))
        out.append(page)
    out[0].save(os.path.join(ROOT, "preview_party.gif"), save_all=True, append_images=out[1:], duration=60, loop=0)
    return out[10]


party().save(os.path.join(ROOT, "preview_party.png"))

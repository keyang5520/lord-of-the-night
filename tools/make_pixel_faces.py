"""대화창 도트 초상 표정 만들기 (사용자 도트 그림 2장 → 표정별 그림).

원본: art/source/chat/pixel_mirabel_pout.png · pixel_sebas.jpg (864 × 1152, 흰 바탕, 도트 한 칸 ≈ 4.4px)
출력: art/source/chat/pixel/<표정>.png (같은 크기) → tools/make_portraits.gd가 assets/portraits/로 자름

세 가지 방법:
- 포즈가 다른 미라벨 (당황 · 난처 · 우쭐 · 기침 · 하품): C-155 일러스트 (art/source/chat/image_*.jpg, 사용자 도트 그림과 같은 구도)를
  같은 도트 칸 (196 × 262)으로 줄이고 사용자 도트 그림의 색 64개로만 칠함
- 미라벨 화남 · 웃음 · 세바스 표정: 사용자 도트 그림의 눈 · 입만 도트 칸 단위로 다시 그림
- 효과: 땀 · 화남 표시 · 볼 빗금 · 김 · 반짝
실행: python tools/make_pixel_faces.py
"""
from pathlib import Path
from PIL import Image, ImageEnhance, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "art/source/chat"
OUT = SRC / "pixel"
K = 864 / 196  # 원본 px / 도트 한 칸


def cell_rect(cx: int, cy: int) -> tuple:
    return (round(cx * K), round(cy * K), round((cx + 1) * K), round((cy + 1) * K))


def put(img: Image.Image, cx: int, cy: int, color: tuple) -> None:
    x0, y0, x1, y1 = cell_rect(cx, cy)
    img.paste(color, (x0, y0, x1, y1))


def rows(img: Image.Image, cx: int, cy: int, lines: list, pal: dict) -> None:
    """ASCII 그림: '.' = 그대로, 그 밖은 팔레트 글자"""
    for j, line in enumerate(lines):
        for i, ch in enumerate(line):
            if ch != "." and ch != " ":
                put(img, cx + i, cy + j, pal[ch])


def clear_eye(img: Image.Image, box: tuple, skin: tuple, dark_limit: int = 115) -> None:
    """눈 칸만 피부로: 어둡거나 붉은 칸 · 눈 흰자 (머리카락 회색 · 피부는 그대로)"""
    cx0, cy0, cx1, cy1 = box
    px = img.load()
    for cy in range(cy0, cy1 + 1):
        for cx in range(cx0, cx1 + 1):
            x0, y0, x1, y1 = cell_rect(cx, cy)
            r, g, b = px[(x0 + x1) // 2, (y0 + y1) // 2][:3]
            redish = r - g > 38 and r - b > 25
            dark = (r + g + b) / 3 < dark_limit
            whiteish = r > 240 and g > 228 and b > 228 and abs(r - b) < 20
            if redish or dark or whiteish:
                put(img, cx, cy, skin)


def fill(img: Image.Image, box: tuple, color: tuple) -> None:
    cx0, cy0, cx1, cy1 = box
    for cy in range(cy0, cy1 + 1):
        for cx in range(cx0, cx1 + 1):
            put(img, cx, cy, color)


def mirror(lines: list) -> list:
    return [l[::-1] for l in lines]


# ── 효과 (두 사람 같이) ──
FX = {
    "W": (225, 242, 252), "w": (120, 175, 225), "o": (60, 95, 150),  # 땀
    "A": (230, 50, 70), "a": (130, 20, 40),  # 화남 표시
    "P": (238, 238, 244), "p": (170, 170, 190),  # 김 · 숨
    "Y": (255, 236, 150), "y": (220, 170, 60),  # 반짝
    "Q": (215, 60, 80),  # 볼 빗금
}
SWEAT = [
    "...o...",
    "...o...",
    "..oWo..",
    ".oWWwo.",
    "oWWWwwo",
    "oWWwwwo",
    ".owwwo.",
    "..ooo..",
]
ANGER = [
    ".aa...aa.",
    "aAAa.aAAa",
    "aAa...aAa",
    ".........",
    ".........",
    "aAa...aAa",
    "aAAa.aAAa",
    ".aa...aa.",
]
PUFF = [
    ".pPPp...",
    "pPPPPp..",
    "pPPPPPpp",
    ".pPPpPPp",
    "....pPp.",
]
SPARK = [
    "..y..",
    "..Y..",
    "yYYYy",
    "..Y..",
    "..y..",
]
BLUSH_LINES = [
    "Q.Q.Q",
    ".Q.Q.",
]


# ── 미라벨 ──
MS = (244, 229, 222)
MPAL = dict(FX)
MPAL.update({
    "L": (55, 14, 24), "R": (190, 24, 46), "r": (112, 8, 28), "H": (255, 238, 238),
    "E": (252, 246, 246), "M": (150, 70, 80), "m": (105, 30, 45), "T": (225, 115, 125),
    "B": (240, 182, 186), "S": MS, "t": (200, 230, 250),
})
# 눈 상자 (도트 칸): 보는 쪽 왼눈 · 오른눈
M_LEYE = (78, 67, 90, 75)
M_REYE = (100, 64, 114, 72)
M_MOUTH = (92, 81, 101, 87)
M_LEYE_AT = (78, 67)
M_REYE_AT = (101, 64)
M_MOUTH_AT = (93, 82)

M_EYES = {
    # 웃는 눈 ^^
    "arc": [
        "............",
        "............",
        "....LLLL....",
        "..LL....LL..",
        ".L........L.",
    ],
    # 감은 눈 (졸림 · 하품)
    "shut": [
        "............",
        "............",
        "............",
        ".LLLLLLLLLL.",
        "..L.L..L.L..",
    ],
    # 꽉 감은 눈 (기침): 왼눈 >
    "squeeze": [
        ".L..........",
        "..LL........",
        "....LLL.....",
        "......LLL...",
        "....LLL.....",
        "..LL........",
        ".L..........",
    ],
    # 동그랗게 뜬 눈 (당황)
    "wide": [
        "...LLLLLL...",
        "..LErRRrEL..",
        ".LErRHHRrEL.",
        ".LErRHRRrEL.",
        ".LErRRRRrEL.",
        "..LErRRrEL..",
        "...LLLLLL...",
    ],
    # 반쯤 감은 눈 (우쭐)
    "half": [
        "............",
        "............",
        "LLLLLLLLLLL.",
        ".LrRRHRrEL..",
        "..rRRRRr....",
    ],
    # 치켜뜬 눈 (화남): 왼눈, 안쪽(오른쪽)이 내려감
    "angry": [
        "LL..........",
        "..LLL.......",
        ".....LLLL...",
        "..rRRRRrLLL.",
        "..rRRHRr....",
        "...rRRr.....",
    ],
    # 처진 눈 (난처): 왼눈, 바깥(왼쪽)이 내려감
    "sad": [
        ".......LLLL.",
        "....LLL.....",
        "..LLrRRrE...",
        ".L.rRRHRr...",
        "....rRRr....",
        "......t.....",
    ],
}

M_MOUTHS = {
    "smile": [
        "M......M",
        ".M....M.",
        "..MMMM..",
    ],
    "laugh": [
        "MMMMMMMM",
        "MmmmmmmM",
        ".MmTTmM.",
        "..MMMM..",
    ],
    "yawn": [
        "..MMMM..",
        ".MmmmmM.",
        ".MmmmmM.",
        ".MmTTmM.",
        "..MMMM..",
    ],
    "wavy": [
        ".M..M..M",
        "M.MM.MM.",
    ],
    "frown": [
        "........",
        "..MMMM..",
        ".M....M.",
    ],
    "smirk": [
        ".......M",
        "......M.",
        "..MMMM..",
    ],
    "cough": [
        "..MMM...",
        ".MmmmM..",
        "..MMM...",
    ],
    "tight": [
        "........",
        ".MMMMMM.",
        "........",
    ],
}


_PALETTE = None


def pixel_pose(jpg: str) -> Image.Image:
    """C-155 일러스트 → 사용자 도트 그림과 같은 칸 · 색의 도트"""
    global _PALETTE
    if _PALETTE is None:
        ref = Image.open(SRC / "pixel_mirabel_pout.png").convert("RGB")
        _PALETTE = ref.resize((196, 262), Image.BOX).quantize(colors=64, dither=Image.Dither.NONE)
    im = Image.open(SRC / jpg).convert("RGB")
    small = im.resize((196, 262), Image.BOX).filter(ImageFilter.UnsharpMask(radius=1.2, percent=90, threshold=2))
    small = ImageEnhance.Contrast(small).enhance(1.1)
    q = small.quantize(palette=_PALETTE, dither=Image.Dither.NONE).convert("RGB")
    return q.resize(im.size, Image.NEAREST)


def mirabel(eyes: str, mouth: str, extra: list, pose: str = "") -> Image.Image:
    img = pixel_pose(pose) if pose else Image.open(SRC / "pixel_mirabel_pout.png").convert("RGB")
    if eyes:
        clear_eye(img, M_LEYE, MS)
        clear_eye(img, M_REYE, MS)
        shape = M_EYES[eyes]
        rows(img, *M_LEYE_AT, shape, MPAL)
        right = shape if eyes in ("wide", "arc", "shut", "half") else mirror(shape)
        rows(img, *M_REYE_AT, right, MPAL)
    if mouth:
        fill(img, M_MOUTH, MS)
        rows(img, *M_MOUTH_AT, M_MOUTHS[mouth], MPAL)
    for name, cx, cy in extra:
        rows(img, cx, cy, FX_SHAPES[name], MPAL)
    return img


# ── 세바스 ──
SS = (232, 192, 175)
SPAL = dict(FX)
SPAL.update({
    "L": (70, 40, 35), "I": (60, 70, 85), "i": (120, 135, 150), "E": (245, 238, 232),
    "M": (150, 90, 78), "m": (95, 50, 45), "S": SS,
})
# 오른눈 (안경 없는 쪽) · 왼눈 (외눈 안경 밑)
S_REYE = (93, 57, 106, 62)
S_REYE_AT = (94, 58)
S_MOUTH = (88, 81, 100, 84)
S_LEYE_AT = (79, 60)
S_MOUTH_AT = (89, 81)

S_EYES = {
    "open": [
        "..LLLLLLL.",
        ".LEIIiEEL.",
        "..EIIiE...",
    ],
    "wide": [
        "..LLLLLLL.",
        ".LEEEEEEL.",
        ".LEEIIEEL.",
        "..LEEEEL..",
    ],
    "stern": [
        "LLL.......",
        "...LLLLLL.",
        "..EIIiEL..",
    ],
}
S_MOUTHS = {
    "smile": [
        "M.........M",
        ".MM.....MM.",
        "...MMMMM...",
    ],
    "frown": [
        "...MMMMM...",
        ".MM.....MM.",
    ],
    "o": [
        "....MMM....",
        "...MmmmM...",
        "....MMM....",
    ],
}


def sebas(eyes: str, mouth: str, extra: list) -> Image.Image:
    img = Image.open(SRC / "pixel_sebas.jpg").convert("RGB")
    if eyes:
        clear_eye(img, S_REYE, SS, 120)
        rows(img, *S_REYE_AT, S_EYES[eyes], SPAL)
        left = S_EYES[eyes] if eyes != "stern" else mirror(S_EYES[eyes])
        rows(img, *S_LEYE_AT, [l[:8] for l in left], SPAL)
    if mouth:
        fill(img, S_MOUTH, SS)
        rows(img, *S_MOUTH_AT, S_MOUTHS[mouth], SPAL)
    for name, cx, cy in extra:
        rows(img, cx, cy, FX_SHAPES[name], SPAL)
    return img


FX_SHAPES = {
    "sweat": SWEAT, "anger": ANGER, "puff": PUFF, "spark": SPARK, "blush": BLUSH_LINES,
}

# 표정 id → (눈, 입, 효과 [(이름, 칸x, 칸y)])
MIRABEL = {
    "mirabel_pout": ("", "", []),
    "mirabel_flustered": ("", "", [("sweat", 118, 52)], "image_5040a343.jpg"),
    "mirabel_troubled": ("", "", [("sweat", 118, 52)], "image_15da70e4.jpg"),
    "mirabel_smug": ("", "", [("spark", 120, 50)], "image_585143b3.jpg"),
    "mirabel_cough": ("", "", [], "image_b83e27bb.jpg"),
    "mirabel_yawn": ("", "", [], "image_b7bcb4c7.jpg"),
    "mirabel_angry": ("angry", "tight", [("anger", 116, 44)]),
    "mirabel_laugh": ("arc", "laugh", [("blush", 79, 77), ("blush", 103, 75)]),
}
SEBAS = {
    "sebas": ("", "", []),
    "sebas_smile": ("", "smile", []),
    "sebas_stern": ("stern", "frown", []),
    "sebas_surprised": ("wide", "o", [("sweat", 108, 44)]),
    "sebas_sigh": ("", "o", [("puff", 112, 80)]),
    "sebas_worried": ("open", "frown", [("sweat", 108, 44)]),
}


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for name, spec in MIRABEL.items():
        mirabel(*spec).save(OUT / f"{name}.png")
    for name, (e, m, fx) in SEBAS.items():
        sebas(e, m, fx).save(OUT / f"{name}.png")
    print("saved", len(MIRABEL) + len(SEBAS), "faces to", OUT)


if __name__ == "__main__":
    main()

"""적 시트 → 게임 그림 (C-229). 실행: python export.py  (Pillow · numpy 필요)
assets/pixel/battle/foe/이름.png: 가로 7칸. 위 = 동작 장 순서 그대로, 아래 = 같은 자세의 흰 실루엣 (맞을 때 번쩍임)
assets/pixel/battle/foe/foes.json: 칸 · 발 자리 · 줄 수 · 키 · 몸 상자 · 동작 (첫 장 0부터, 장 수) · 닿는 장 (0부터) · 장마다 초"""
import json, math
from pathlib import Path
import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent.parent
OUT = HERE.parents[3] / "assets/pixel/battle/foe"
COLS, WHITE = 7, (255, 244, 236)
OUT.mkdir(parents=True, exist_ok=True)
table = {}
for meta in sorted((HERE / "frames").glob("*.json")):
    name, m = meta.stem, json.loads(meta.read_text())
    (w, h), (fx, fy) = m["cell"], m["foot"]
    sheet = np.array(Image.open(HERE / f"{name}_sheet.png").convert("RGBA"))
    n = sheet.shape[1] // w
    assert n == len(m["times"]), name
    rows = math.ceil(n / COLS)
    out = np.zeros((h * rows * 2, w * COLS, 4), np.uint8)
    for f in range(n):
        cell = sheet[:, f * w:(f + 1) * w]
        y, x = f // COLS * h, f % COLS * w
        out[y:y + h, x:x + w] = cell
        white = np.zeros_like(cell)
        white[cell[..., 3] > 90] = (*WHITE, 255)
        out[y + h * rows:y + h * rows + h, x:x + w] = white
    Image.fromarray(out).save(OUT / f"{name}.png", optimize=True)
    # 첫 장의 몸 상자: 불꽃 · 재 같은 낱점은 빼고 (가로 · 세로로 3픽셀 넘게 찬 줄만)
    body = sheet[:, :w, 3] > 90
    ys, xs = np.where(body.sum(1) > 3)[0], np.where(body.sum(0) > 3)[0]
    table[name] = {"cell": [w, h], "foot": [fx, fy], "rows": rows, "tall": int(fy - ys[0]), "box": [int(xs[0] - fx), int(ys[0] - fy), int(xs[-1] - fx), int(ys[-1] - fy)],
                   "hit": m["hit"] - 1, "tags": {k: [a - 1, b - a + 1] for k, (a, b) in m["tags"].items()}, "times": m["times"]}
(OUT / "foes.json").write_text(json.dumps(table, separators=(",", ":")).replace('},"', '},\n"'), encoding="utf-8")
print(len(table), "장")

"""preview2.png (사용자가 준 새 모습, 2026-12-23)에서 원래 도트를 되살림: 한 칸 = 1408/560픽셀. → look_이름.png (144 × 116, 발 (54, 108), 배경 투명)
실행: python look_cut.py"""
import os
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__)); S = np.asarray(Image.open(os.path.join(HERE, "..", "preview2.png")).convert("RGB"), float)
PX, PY = S.shape[1] / 560, S.shape[0] / 290
AT = {"mirabel": (66, 212, 34), "bram": (330, 122, 40), "bran": (412, 122, 40), "sera": (506, 122, 40), "kas": (366, 263, 48), "elin": (462, 263, 36)}  # 발 자리 · 오른쪽으로 어디까지


def cut(fx, fy, right):
    n = np.zeros((116, 144, 3))
    for j in range(116):
        for i in range(54 + right):
            cx, cy = (fx - 54 + i + .5) * PX, (fy - 108 + j + .5) * PY
            if cy > 1 and cy < S.shape[0] - 1: n[j, i] = np.median(S[round(cy - 1):round(cy + 1), round(cx - 1):round(cx + 1)].reshape(-1, 3), 0)
            else: n[j, i] = (22, 40, 42)
    n[:, 54 + right:] = (22, 40, 42); n[:22] = (22, 40, 42)  # 이름 글자
    near = lambda c, t: np.abs(n - c).max(-1) <= t; bg, ink = np.array((22., 40, 42)), np.array((11., 18, 24)); u = np.clip(((n - bg) @ (ink - bg)) / ((ink - bg) @ (ink - bg)), 0, 1)
    like = np.abs(n - (bg + (ink - bg) * u[..., None])).max(-1) <= 5  # 배경 ~ 그림자 사이 색
    out = np.zeros((116, 144), bool); out[0] = out[:, 0] = out[:, -1] = True; todo = list(zip(*np.nonzero(out)))
    hole = near(bg, 5); seen = np.zeros_like(out)
    for y0, x0 in zip(*np.nonzero(hole)):  # 팔 · 활 사이로 보이는 배경: 7칸 넘게 뭉친 것만
        if seen[y0, x0]: continue
        c = [(y0, x0)]; seen[y0, x0] = True
        for y, x in c:
            for v, w in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
                if 0 <= v < 116 and 0 <= w < 144 and hole[v, w] and not seen[v, w]: seen[v, w] = True; c.append((v, w))
        if len(c) >= 7: todo += c
    for y, x in todo: out[y, x] = True
    while todo:
        y, x = todo.pop()
        for v, w in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
            if 0 <= v < 116 and 0 <= w < 144 and like[v, w] and not out[v, w]: out[v, w] = True; todo.append((v, w))
    lab = np.zeros((116, 144), int); keep = np.zeros((116, 144), bool); k = 0
    for y0, x0 in zip(*np.nonzero(~out)):
        if lab[y0, x0]: continue
        k += 1; todo = [(y0, x0)]; lab[y0, x0] = k; c = []
        while todo:
            y, x = todo.pop(); c.append((y, x))
            for v in range(max(y - 1, 0), min(y + 2, 116)):
                for u in range(max(x - 1, 0), min(x + 2, 144)):
                    if not out[v, u] and not lab[v, u]: lab[v, u] = k; todo.append((v, u))
        if len(c) >= 9: keep[tuple(zip(*c))] = True
    return np.dstack([n, keep * 255]).round().astype(np.uint8) * keep[..., None].astype(np.uint8)


if __name__ == "__main__":
    for n, a in AT.items(): Image.fromarray(cut(*a)).save(os.path.join(HERE, "look_%s.png" % n))

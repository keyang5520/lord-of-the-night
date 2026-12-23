"""미라벨 개선안 2 (art/source/chat/미라벨_디자인_개선안2.png, 배경 투명, 도트 한 칸 = 5.25픽셀)에서 원래 격자를 되살림 (C-227).
→ queen_wing_l · wing_r · body · arm_l · arm_r.png (「변신 후」를 다섯 층으로) · girl_v2.png (「평소 모습」, 얼굴을 옮길 때 씀). 실행: python queen_cut.py"""
import os
import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__)); P = 5.25
SRC = np.asarray(Image.open(os.path.join(HERE, "..", "..", "chat", "미라벨_디자인_개선안2.png")).convert("RGBA"), float)


def native(x0, x1, y0, y1):
    q = SRC[y0:y1, x0:x1]; g = q[..., :3] @ [.3, .59, .11] * (q[..., 3] > 128); ph = []
    for ax in (1, 0):  # 칸의 시작 자리
        e = np.abs(np.diff(g, axis=ax)).sum(1 - ax); ph.append(np.angle(((e - e.mean()) * np.exp(2j * np.pi * (np.arange(len(e)) + 1) / P)).sum()) / (2 * np.pi) * P % P)
    ox, oy = ph; out = np.zeros((int((y1 - y0 - oy) / P), int((x1 - x0 - ox) / P), 4), np.uint8)
    for j in range(out.shape[0]):
        for i in range(out.shape[1]):
            cx, cy = ox + (i + .5) * P, oy + (j + .5) * P; out[j, i] = np.median(q[int(cy - 1.4):int(cy + 1.6), int(cx - 1.4):int(cx + 1.6)].reshape(-1, 4), 0)
    out[..., 3] = np.where(out[..., 3] > 127, 255, 0); out[out[..., 3] == 0] = 0; return out


def pieces(m):
    """이어진 덩어리 번호 (8방향)와 크기"""
    lab = np.zeros(m.shape, int); size = [0]
    for y, x in zip(*np.nonzero(m)):
        if lab[y, x]: continue
        k = len(size); todo = [(y, x)]; lab[y, x] = k; n = 0
        while todo:
            a, b = todo.pop(); n += 1
            for c in range(max(a - 1, 0), min(a + 2, m.shape[0])):
                for d in range(max(b - 1, 0), min(b + 2, m.shape[1])):
                    if m[c, d] and not lab[c, d]: lab[c, d] = k; todo.append((c, d))
        size.append(n)
    return lab, np.array(size)


def spread(img, known, want):
    """want 칸을 가장 가까운 known 칸의 색으로 채움"""
    ys, xs = np.nonzero(known); out = img.copy()
    for y, x in zip(*np.nonzero(want)): k = ((ys - y) ** 2 + (xs - x) ** 2).argmin(); out[y, x] = img[ys[k], xs[k]]
    return out


if __name__ == "__main__":
    save = lambda n, a: Image.fromarray(a).save(os.path.join(HERE, n + ".png"))
    save("girl_v2", native(95, 475, 270, 740))
    q = native(580, 1290, 150, 745); lab, size = pieces(q[..., 3] > 0); fg = np.isin(lab, np.nonzero(size > 60)[0]) & (lab > 0)  # 흩어진 핏방울은 따로 그림
    h, w = fg.shape; r, g, b = (q[..., k].astype(int) for k in range(3)); lum = r * .3 + g * .59 + b * .11; Y, X = np.mgrid[0:h, 0:w]
    fg &= ~((b > r + 14) & (g > r))  # 머리끝에 묻은 푸른 점
    def poly(p): im = Image.new("1", (w, h)); ImageDraw.Draw(im).polygon(p, fill=1); return np.array(im)
    red = (r > g + 24) & (r > b + 12) | (lum < 40)
    wl = poly([(0, 0), (50, 0), (49, 6), (43, 12), (45, 23), (42, 26), (41, 31), (46, 38), (52, 42), (50, 44), (42, 47), (42, 56), (26, 83), (0, 83)]) & fg & red
    wr = poly([(92, 0), (134, 0), (134, 80), (100, 64), (110, 46), (99, 48), (96, 43), (86, 41), (89, 35), (91, 28), (97, 21), (99, 12)]) & fg & red
    for m in (wl, wr): lab, size = pieces(m); m &= lab == size.argmax()
    al = poly([(59, 34), (67, 34), (67, 39), (62, 47), (56, 54), (56, 63), (42, 63), (42, 54), (48, 50), (53, 46), (58, 40)]) & fg & ~((lum > 95) & (Y < 50))
    ar = poly([(85, 41), (90, 43), (95, 48), (98, 50), (103, 48), (108, 53), (107, 62), (95, 62), (93, 56), (88, 53), (85, 49)]) & fg
    body = fg & ~wl & ~wr; under = (al & (X > 60)) | (ar & (X < 91)); full = body.copy()
    rgb_body = spread(q, body & ~al & ~ar & (lum < 90), under); body &= ~((al | ar) & ~under)
    el = poly([(42, 12), (62, 18), (64, 42), (48, 43)]) & fg & ~wl; er = poly([(100, 10), (84, 18), (82, 42), (97, 43)]) & fg & ~wr
    dark = lum < 60; layers = {"wing_l": (wl | el, spread(q, wl & ~dark, el)), "wing_r": (wr | er, spread(q, wr & ~dark, er)), "body": (body, rgb_body), "arm_l": (al, q), "arm_r": (ar, q)}
    for n, (m, im) in layers.items(): save("queen_" + n, np.dstack([im[..., :3] * m[..., None], m * np.uint8(255)]).astype(np.uint8))

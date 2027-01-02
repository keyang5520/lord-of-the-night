"""보스전 소리를 코드로 합성해 assets/audio/ 에 wav로 씀 (make_audio.py의 부품을 씀, 외부 소리 없음).

곡: boss_loop (보스전) · boss_hot_loop (HP가 줄면 그 위에 겹침, 같은 길이) · finale_hot_loop (남작, finale_loop와 같은 박자 · 길이)
효과음: boss_enter 등장 · boss_phase 단계 · boss_fall 쓰러짐 · boss_howl 늑대 울음 · boss_thunder 천둥
실행: python tools/make_boss_sounds.py [music|sfx]   (numpy 필요)
"""
import sys

import numpy as np

from make_audio import SR, Song, _motif, note_hz, write_wav

rnd = np.random.RandomState(23)


# ---------- 음악 ----------
BOSS_BPM, BOSS_BARS = 144, 32
# D단조 4/4: 반음으로 죄어드는 바탕 (D - Eb - D - Bb / G - Eb - A - A)
BOSS_ROOTS = [(38, 1), (38, 1), (39, 0), (38, 1), (43, 1), (39, 0), (45, 0), (45, 0)]


def music_boss():
    """보스전: D단조 4/4, 144bpm, 32마디 (약 53초). 큰북과 낮은 현이 쉬지 않고 뜀."""
    s = Song(BOSS_BPM, BOSS_BARS, 4)
    for bar in range(BOSS_BARS):
        root, minor = BOSS_ROOTS[bar % 8]
        t = bar * 4
        part = bar // 8
        third = 3 if minor else 4
        for k in range(8):  # 말발굽처럼 뛰는 낮은 현
            d = (0, 0, 12, 0, 0, 1, 12, 0)[k] if minor else (0, 0, 12, 0, 0, 7, 12, 0)[k]
            s.pluck(root + d, t + k * 0.5, 0.26 if k in (0, 3, 6) else 0.15, 0.45, 0.66)
        for at, g, low in ((0, 0.62, 42), (1.5, 0.4, 46), (3, 0.5, 42)):
            s.drum(t + at, g, low, 0.42)
        if bar % 8 == 7:  # 여덟 마디마다 북이 몰아침
            for k in range(8):
                s.drum(t + 2 + k * 0.25, 0.2 + k * 0.05, 62 + k * 3, 0.2)
        s.strings([root, root + 12, root + 12 + third], t, 4, 0.2 if part else 0.13, 0.74, 0.06)
        if part in (1, 3):
            for at in (1, 3):
                s.strings([root + 24, root + 24 + third, root + 31], t + at, 0.45, 0.13, 0.7, 0.02)
        if bar % 4 == 0:
            s.bell(50, t, 0.13, 4.0)
    m = _motif(62)
    for start, up in ((8, 0), (24, 0)):
        for note, at, ln in zip(m, (0, 4, 8, 14, 16, 20, 24), (4, 4, 6, 2, 4, 4, 7)):
            s.lead(note + up, start * 4 + at, ln, 0.15, (1, 0.7, 0.5, 0.38, 0.28, 0.16, 0.08))
    s.save("boss_loop.wav")


def music_boss_hot():
    """보스 HP가 줄면 겹치는 층: 쉴 새 없는 북 · 높은 현의 떨림 · 합창. boss_loop와 길이가 같음."""
    s = Song(BOSS_BPM, BOSS_BARS, 4)
    for bar in range(BOSS_BARS):
        root, minor = BOSS_ROOTS[bar % 8]
        t = bar * 4
        third = 3 if minor else 4
        for k in range(16):
            s.drum(t + k * 0.25, 0.3 if k in (0, 3, 6, 10, 12) else 0.11, 74 if k % 2 else 60, 0.16, 0.2)
            s.tick(t + k * 0.25, 0.07 if k % 4 == 0 else 0.035)
        for k in range(16):  # 반음으로 떠는 높은 현
            s.pluck(root + 36 + (1 if k % 4 == 1 else (third if k % 4 == 3 else 0)), t + k * 0.25, 0.055, 0.2, 0.72)
        for d in (12, 12 + third, 19):  # 「아」 합창
            s.lead(root + 12 + d, t, 4, 0.05, (1, 0.35, 0.5, 0.12, 0.2, 0.05), 0.03)
    s.save("boss_hot_loop.wav", 0.66)


def music_finale_hot():
    """남작전에서 finale_loop 위에 겹치는 층 (C단조 3/4, 156bpm, 56마디): 성문 종 · 달리는 북 · 합창."""
    s = Song(156, 56, 3)
    a = [(36, 1), (36, 1), (44, 0), (44, 0), (41, 1), (41, 1), (43, 0), (43, 0)]
    b = [(39, 0), (39, 0), (46, 0), (46, 0), (44, 0), (41, 1), (43, 0), (43, 0)]
    for bar, (root, minor) in enumerate(a + a + b + a + b + a + a):
        t = bar * 3
        third = 3 if minor else 4
        for k in range(12):
            s.drum(t + k * 0.25, 0.34 if k in (0, 6, 9) else 0.1, 72 if k % 3 else 50, 0.18, 0.18)
        for d in (12, 12 + third, 19):
            s.lead(root + 12 + d, t, 3, 0.05, (1, 0.35, 0.5, 0.12, 0.2, 0.05), 0.03)
        for k in range(6):
            s.pluck(root + 36 + (1 if k == 5 and minor else (third if k % 2 else 0)), t + k * 0.5, 0.06, 0.25, 0.72)
        if bar % 4 == 0:
            s.bell(36, t, 0.2, 4.5)
    s.save("finale_hot_loop.wav", 0.66)


# ---------- 효과음 ----------
def _t(sec):
    return np.arange(int(sec * SR)) / SR


def _add(x, y, at, gain=1.0):
    i = int(at * SR)
    x[i:i + len(y)] += y[:max(len(x) - i, 0)] * gain


def _boom(sec, low, punch=2.2, ring=4.0):
    """낮은 북: 높은 데서 떨어지는 음."""
    t = _t(sec)
    return np.sin(2 * np.pi * (low * t + low * punch * (1 - np.exp(-22 * t)) / 22)) * np.exp(-ring * t)


def _hiss(sec, width, fall):
    t = _t(sec)
    return np.convolve(rnd.randn(len(t)), np.ones(width) / width, "same") * np.sqrt(width) * np.exp(-fall * t) * 0.3


def _brass(note, sec, bright=0.78, rise=0.05):
    t = _t(sec)
    f = note_hz(note)
    y = sum(bright ** k * np.sin(2 * np.pi * f * (k + 1) * t + 0.12 * np.sin(2 * np.pi * 4.6 * t)) for k in range(10) if f * (k + 1) < SR * 0.45)
    return y * np.minimum(t / rise, 1) * np.minimum((sec - t) / (sec * 0.45), 1) / 3


def _room(x, wet=0.3):
    out = np.concatenate([x, np.zeros(int(0.8 * SR))])
    dry = out.copy()
    for sec, g in ((0.031, 0.5), (0.053, 0.42), (0.089, 0.36), (0.131, 0.3), (0.197, 0.24), (0.283, 0.18), (0.409, 0.12), (0.577, 0.07)):
        i = int(sec * SR)
        out[i:] += dry[:-i] * g * wet * 2
    return out


def _save(name, x, peak):
    write_wav("sfx/%s.wav" % name, list(_room(x)), peak)


def sfx_boss():
    x = np.zeros(int(2.4 * SR))  # 등장: 빨려 들었다가 쿵 · 어긋난 금관 화음
    suck = _t(0.42)
    _add(x, np.convolve(rnd.randn(len(suck)), np.ones(7) / 7, "same") * (suck / 0.42) ** 3, 0.0, 0.6)
    _add(x, _boom(1.8, 36, 2.6, 2.6), 0.42, 1.3)
    _add(x, _hiss(0.5, 4, 14), 0.42, 0.7)
    for note, g in ((38, 1.0), (45, 0.6), (50, 0.5), (51, 0.42)):
        _add(x, _brass(note, 1.7), 0.44, 0.5 * g)
    _save("boss_enter", x, 0.9)

    x = np.zeros(int(1.6 * SR))  # 단계: 쩍 갈라짐 + 솟구치는 금관
    _add(x, _hiss(0.3, 2, 22), 0.0, 1.0)
    _add(x, _boom(1.2, 44, 3.0, 4.0), 0.0, 1.2)
    _add(x, _boom(1.0, 40, 3.0, 4.0), 0.22, 1.0)
    for k, note in enumerate((50, 51, 56, 57)):
        _add(x, _brass(note, 0.9 - k * 0.08, 0.82, 0.02), 0.05 + k * 0.07, 0.34)
    _save("boss_phase", x, 0.88)

    x = np.zeros(int(3.0 * SR))  # 쓰러짐: 베는 소리 → 고요 → 깊은 쿵 · 종
    _add(x, _hiss(0.22, 2, 26), 0.0, 1.2)
    _add(x, _boom(0.5, 90, 1.5, 12), 0.0, 0.8)
    _add(x, _boom(2.2, 30, 2.4, 1.9), 0.55, 1.5)
    _add(x, _hiss(0.9, 9, 6), 0.55, 0.6)
    t = _t(2.4)
    for r, a, d in ((1, 1, 1.2), (2.01, 0.5, 2.0), (2.99, 0.3, 3.0), (4.2, 0.16, 4.2)):
        _add(x, a * np.sin(2 * np.pi * note_hz(50) * r * t) * np.exp(-d * t), 0.58, 0.45)
    _save("boss_fall", x, 0.92)

    x = np.zeros(int(2.5 * SR))  # 늑대 울음: 솟았다 길게 꺾임, 멀리서 하나 더
    for at, base, gain in ((0.0, 300.0, 1.0), (0.55, 372.0, 0.38)):
        t = _t(1.8)
        f = base * (1 + 0.75 * np.clip(t / 0.35, 0, 1) ** 0.7 - 0.55 * np.clip((t - 1.05) / 0.75, 0, 1) ** 1.6) * (1 + 0.012 * np.sin(2 * np.pi * 5.6 * t))
        ph = 2 * np.pi * np.cumsum(f) / SR
        y = np.sin(ph) + 0.42 * np.sin(2 * ph) + 0.2 * np.sin(3 * ph) + 0.08 * np.sin(4 * ph)
        y += np.convolve(rnd.randn(len(t)), np.ones(4) / 4, "same") * 0.12
        _add(x, y * np.minimum(t / 0.14, 1) * np.minimum((1.8 - t) / 0.7, 1), at, gain)
    _save("boss_howl", x, 0.7)

    x = np.zeros(int(2.6 * SR))  # 천둥: 갈라지는 소리 뒤로 구르는 낮은 울림
    _add(x, _hiss(0.35, 3, 12), 0.0, 0.8)
    t = _t(2.5)
    roll = np.convolve(rnd.randn(len(t)), np.ones(90) / 90, "same") * 9
    roll *= np.exp(-1.5 * t) * (0.6 + 0.4 * np.sin(2 * np.pi * 3.1 * t) * np.sin(2 * np.pi * 1.3 * t + 1))
    _add(x, roll, 0.05, 1.0)
    _save("boss_thunder", x, 0.72)


if __name__ == "__main__":
    want = sys.argv[1] if len(sys.argv) > 1 else ""
    if want != "music":
        sfx_boss()
    if want != "sfx":
        music_boss()
        music_boss_hot()
        music_finale_hot()

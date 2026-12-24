"""C-262 전투 소리 시안: 외부 소리 없이 전부 합성 (numpy). 실행: python make_battle_audio.py <내보낼 폴더>"""
import os, sys, wave
import numpy as np

SR = 22050
R = np.random.RandomState(233)


def t_(d): return np.arange(int(d * SR)) / SR
def curve(d, pts): x = t_(d); return np.interp(x, [p[0] for p in pts], [p[1] for p in pts])
def wn(d): return R.uniform(-1, 1, int(d * SR))


def band(x, lo, hi):
    """주파수로 거르기 (가장자리는 부드럽게)"""
    X = np.fft.rfft(x, len(x) + SR // 4); f = np.fft.rfftfreq(len(x) + SR // 4, 1 / SR)
    g = 1 / (1 + (lo / np.maximum(f, 1)) ** 6) / (1 + (f / hi) ** 6)
    return np.fft.irfft(X * np.sqrt(g))[:len(x)]


def voice(f0, harm, formants):
    """목소리 같은 소리: 배음 합 + 입 모양 (formants = [(Hz, 폭, 세기)])"""
    ph = 2 * np.pi * np.cumsum(f0) / SR; out = np.zeros(len(f0))
    for k in range(1, harm + 1):
        f = f0 * k; a = sum(g * np.exp(-((f - c) / w) ** 2) for c, w, g in formants) + .04
        out += np.sin(ph * k + k * .7) * a / k ** .8 * (f < SR * .45)
    return out


def add(dst, src, at=0.0, g=1.0):
    i = int(at * SR); n = i + len(src)
    if n > len(dst): dst = np.concatenate([dst, np.zeros(n - len(dst))])
    dst[i:n] += src * g; return dst


def room(x, sec, wet, dark=2500):
    """울림: 잦아드는 잡음과 겹치기"""
    ir = band(wn(sec), 120, dark) * np.exp(-t_(sec) * 5 / sec); ir /= np.sqrt((ir ** 2).sum())
    n = len(x) + len(ir); y = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(ir, n), n)
    return np.concatenate([x, np.zeros(len(ir))]) + wet * y


def thump(f0, f1, d, k=1.0):
    f = f1 + (f0 - f1) * np.exp(-t_(d) * 26); return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t_(d) * 5 / d) * k


def swish(d, lo, hi, peak=.6):
    x = t_(d) / d; y = np.zeros(len(x)); n = wn(d); step = 8
    for q in range(step):  # 낮은 띠에서 높은 띠로 쓸려 올라감
        c = lo * (hi / lo) ** (q / (step - 1)); y += band(n, c * .8, c * 1.25) * np.exp(-((x - (q + .5) / step * peak * 1.4) / .16) ** 2)
    return y / np.abs(y).max()


def rip(d, k=1.0):
    """살과 천이 찢기는 결: 잘게 끊기는 잡음"""
    x = t_(d); g = np.repeat(R.rand(int(d * 160) + 1) ** 2, SR // 160 + 1)[:len(x)]
    return band(wn(d) * g, 700, 5200) * np.exp(-x * 5 / d) * 3 * k


def drip(f, d=.09):
    return np.sin(2 * np.pi * np.cumsum(f * (1 + .9 * t_(d) / d)) / SR) * np.exp(-t_(d) * 45)


def heart(k=1.0): return add(thump(95, 48, .22, k), thump(80, 42, .2, k * .7), .17)


def claw(power, kill=False):
    """휙 → 찢김 → 몸에 닿는 쿵. 많이 참을수록 낮고 두껍게"""
    d = .1 + .05 * power; x = swish(d, 900 - 400 * power, 5200 - 1600 * power, .35) * .55; hit = .03  # 누르자마자 닿아야 하므로 휙 소리는 뒤로 끌림
    for q in range(4 if power < .6 else 5): x = add(x, rip(.09 + .05 * power, .5 + .4 * power), hit + q * .013)
    x = add(x, thump(190 - 60 * power, 62 - 20 * power, .16 + .22 * power), hit, .8 + .5 * power)
    x = add(x, band(wn(.012), 1500, 8000), hit, .9)
    if power > .6: x = room(x, .5, .28)
    if kill:
        x = add(x, thump(110, 34, .5), hit + .1, 1.1)
        for q, f in enumerate((520, 410, 610, 360)): x = add(x, drip(f), hit + .2 + q * .075, .3)
        x = room(x, .7, .3)
    return np.tanh(x * 1.4)


def whisper():
    """뜻 모를 네 마디의 숨소리 + 끝에 홀리는 낮은 울림"""
    x = np.zeros(int(.9 * SR))
    for at, d, lo, hi, g in ((0, .16, 3200, 7500, .55), (.13, .17, 700, 1900, 1), (.32, .12, 2800, 6500, .6), (.42, .26, 500, 1500, 1.1)):
        x = add(x, band(wn(d), lo, hi) * np.sin(np.pi * t_(d) / d) ** 1.3 * 1.6, at, g)
    x = room(x, .8, .55, 6000); d = 1.1; e = np.sin(np.pi * np.clip(t_(d) / d, 0, 1)) ** 1.5
    for f in (330, 392, 495): x = add(x, np.sin(2 * np.pi * np.cumsum(f * (1 - .06 * t_(d) + .006 * np.sin(t_(d) * 38))) / SR) * e, .42, .09)
    return x


def mark():
    """송곳니가 박힘 → 피가 번짐 → 두근"""
    x = add(band(wn(.02), 1200, 6000) * 1.2, thump(210, 70, .16), 0, 1); x = add(x, band(wn(.02), 900, 5000), .055, .8)
    s = .34; x = add(x, band(wn(s), 200, 1100) * np.sin(np.pi * t_(s) / s) * (1 + .7 * np.sin(t_(s) * 150)), .1, .9)
    return room(add(x, heart(1.5), .36), .5, .2)


def snuff():
    """불이 타닥이다 안으로 빨려 듦 → 꿀꺽 → 핏방울 하나"""
    x = np.zeros(int(.3 * SR))
    for q in range(6): x = add(x, band(wn(.008), 1500, 7000), R.rand() * .2, .5)
    s = .27; u = t_(s) / s; x = add(x, band(wn(s), 300, 4200) * u ** 3, .02, 1.7)  # 거꾸로 커지는 숨 = 빨아들임
    x = add(x, thump(260, 58, .2), .29, 1.3); f = curve(.13, [(0, 170), (.05, 90), (.13, 230)])
    x = add(x, np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t_(.13) / .13), .36, .7)
    x = add(x, band(wn(.4), 2500, 7000) * np.exp(-t_(.4) * 9), .33, .28)
    return room(add(x, drip(620), .62, .55), .4, .2)


def howl(base, d, rough=0.0):
    f = curve(d, [(0, .55), (d * .14, .98), (d * .3, 1.06), (d * .62, 1.0), (d * .82, .86), (d, .58)]) * base
    f *= 1 + .011 * np.sin(2 * np.pi * 4.6 * t_(d)) * curve(d, [(0, 0), (d * .4, 1), (d, 1)]) + .004 * np.interp(t_(d), np.arange(0, d + .1, .05), R.randn(len(np.arange(0, d + .1, .05))))
    x = voice(f, 12, [(base * 1.05, base * .5, 1), (900, 260, .5), (1500, 300, .16)])
    if rough: x *= 1 + rough * np.sin(np.pi * np.cumsum(f) / SR)  # 반 음높이로 떨리는 거친 목
    x += band(wn(d), 500, 2400) * .13
    return x * curve(d, [(0, 0), (d * .1, .8), (d * .3, 1), (d * .7, .85), (d, 0)])


def howl_pack():
    x = howl(430, 1.9)
    x = add(x, howl(505, 1.5), .75, .5); x = add(x, howl(375, 1.7), 1.2, .4)
    return room(x, 1.4, .5)


def howl_big():
    """1일 밤 끝, 숲 안쪽의 큰 울음: 낮고 길고 거칠게, 메아리 둘"""
    x = howl(196, 3.2, .45) + .5 * howl(98, 3.2, .3); x = band(x, 60, 1300)
    x = add(add(x.copy(), band(x, 80, 700), .62, .34), band(x, 80, 450), 1.25, .18)
    return room(x, 2.4, .8, 1100)


ALL = {"claw_light": (lambda: claw(.1), .8), "claw_full": (lambda: claw(1), .92), "claw_kill": (lambda: claw(.8, True), .92),
       "whisper": (whisper, .6), "mark": (mark, .8), "snuff": (snuff, .78), "howl_pack": (howl_pack, .75), "howl_big": (howl_big, .8)}

if __name__ == "__main__":
    os.makedirs(sys.argv[1], exist_ok=True)
    for name, (fn, peak) in ALL.items():
        x = fn(); x = x / np.abs(x).max() * peak; end = np.nonzero(np.abs(x) > .004)[0][-1] + 1; x = x[:end]
        n = min(len(x), 400); x[-n:] *= np.linspace(1, 0, n)
        with wave.open(os.path.join(sys.argv[1], name + ".wav"), "wb") as w:
            w.setparams((1, 2, SR, 0, "NONE", "")); w.writeframes((x * 32767).astype("<i2").tobytes())
        X = np.abs(np.fft.rfft(x)) ** 2; f = np.fft.rfftfreq(len(x), 1 / SR)
        print(f"{name:11s} {len(x) / SR:.2f}s 중심 {(X * f).sum() / X.sum():.0f}Hz rms {np.sqrt((x ** 2).mean()):.3f} 최대 자리 {np.abs(x).argmax() / SR:.2f}s")

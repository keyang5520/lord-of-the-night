"""효과음 · 음악 샘플을 코드로 합성해 assets/audio/ 에 wav로 씀.

외부 소리 파일을 하나도 쓰지 않음 (사인파 · 사각파 · 잡음 · Karplus-Strong 현).
결과물은 이 프로젝트가 직접 만든 것이라 상업용으로 자유롭게 씀.
실행: python tools/make_audio.py [music|sfx|scene|raid]   (음악은 numpy 필요, 효과음은 표준 라이브러리만)
"""
import math
import os
import random
import struct
import wave

SR = 22050
ROOT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "audio")
rng = random.Random(7)


# ---------- 기본 부품 ----------
def note_hz(n: int) -> float:
    """MIDI 번호 → Hz (69 = A4)."""
    return 440.0 * 2 ** ((n - 69) / 12)


def env_adsr(i, n, a, d, s, r):
    t = i / SR
    dur = n / SR
    if t < a:
        return t / a if a > 0 else 1.0
    if t < a + d:
        return 1.0 - (1.0 - s) * (t - a) / d
    if t > dur - r:
        return s * max(0.0, (dur - t) / r)
    return s


def osc(kind, phase):
    p = phase % 1.0
    if kind == "sin":
        return math.sin(2 * math.pi * p)
    if kind == "sq":
        return 1.0 if p < 0.5 else -1.0
    if kind == "tri":
        return 4 * abs(p - 0.5) - 1
    if kind == "saw":
        return 2 * p - 1
    return 0.0


def tone(f0, dur, kind="sin", f1=None, a=0.005, d=0.05, s=0.6, r=0.05, vol=1.0, vib=0.0):
    n = int(dur * SR)
    out = []
    ph = 0.0
    for i in range(n):
        k = i / n
        f = f0 if f1 is None else f0 * (f1 / f0) ** k
        if vib:
            f *= 1 + vib * math.sin(2 * math.pi * 5.5 * i / SR)
        ph += f / SR
        out.append(osc(kind, ph) * env_adsr(i, n, a, d, s, r) * vol)
    return out


def noise(dur, a=0.001, d=0.05, s=0.0, r=0.01, vol=1.0, lp=1.0):
    """잡음. lp(0~1)가 작을수록 둔한 소리."""
    n = int(dur * SR)
    out = []
    y = 0.0
    for i in range(n):
        y += lp * (rng.uniform(-1, 1) - y)
        out.append(y * env_adsr(i, n, a, d, s, r) * vol)
    return out


def pluck(f, dur, vol=1.0, bright=0.5):
    """Karplus-Strong 현 (류트 · 하프시코드 느낌)."""
    n = int(dur * SR)
    period = max(2, int(SR / f))
    buf = [rng.uniform(-1, 1) for _ in range(period)]
    out = []
    idx = 0
    decay = 0.996
    for i in range(n):
        v = buf[idx]
        nxt = buf[(idx + 1) % period]
        buf[idx] = decay * (bright * v + (1 - bright) * 0.5 * (v + nxt))
        out.append(v * vol)
        idx = (idx + 1) % period
    # 끝을 살짝 줄여 딸깍 소리 방지
    fade = min(n, int(0.02 * SR))
    for j in range(fade):
        out[n - fade + j] *= 1 - j / fade
    return out


def bell(f, dur, vol=1.0):
    """종 · 차임: 비정수 배음 사인 합."""
    parts = [(1.0, 1.0, 1.0), (2.76, 0.5, 1.6), (5.4, 0.25, 2.5), (0.5, 0.35, 0.7)]
    n = int(dur * SR)
    out = [0.0] * n
    for ratio, amp, dk in parts:
        for i in range(n):
            t = i / SR
            out[i] += math.sin(2 * math.pi * f * ratio * t) * amp * math.exp(-t * dk * 3 / dur)
    a = int(0.003 * SR)
    for i in range(min(a, n)):
        out[i] *= i / a
    return [x * vol * 0.5 for x in out]


def mix_into(dst, src, at_sec, gain=1.0):
    start = int(at_sec * SR)
    need = start + len(src)
    if need > len(dst):
        dst.extend([0.0] * (need - len(dst)))
    for i, v in enumerate(src):
        dst[start + i] += v * gain


def lowpass(x, alpha):
    y = 0.0
    out = []
    for v in x:
        y += alpha * (v - y)
        out.append(y)
    return out


def reverb(x, wet=0.25, loop=False):
    """간단한 콤 필터 4개 잔향. loop=True면 꼬리를 앞쪽으로 감아 이음새 없이 반복."""
    n = len(x)
    delays = [int(SR * d) for d in (0.0297, 0.0371, 0.0411, 0.0437)]
    fb = 0.78
    tail = int(SR * 2.0)
    total = n + tail
    src = x + [0.0] * tail
    acc = [0.0] * total
    for dl in delays:
        buf = [0.0] * total
        for i in range(total):
            v = src[i] + (buf[i - dl] * fb if i >= dl else 0.0)
            buf[i] = v
            acc[i] += v
    acc = lowpass(acc, 0.35)
    out = [src[i] + wet * acc[i] / 4 for i in range(total)]
    if loop:
        res = out[:n]
        for i in range(tail):
            res[i % n] += wet * acc[n + i] / 4
        return res
    return out


def normalize(x, peak=0.85):
    m = max(1e-9, max(abs(v) for v in x))
    return [v * peak / m for v in x]


def write_wav(rel, x, peak=0.85):
    path = os.path.join(ROOT, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    x = normalize(x, peak)
    if rel.startswith("sfx/"):  # 잔향 꼬리 뒤 무음 자르기
        end = len(x)
        while end > 1 and abs(x[end - 1]) < 0.003:
            end -= 1
        x = x[:end]
        fade = min(len(x), int(0.01 * SR))
        for j in range(fade):
            x[len(x) - fade + j] *= 1 - j / fade
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, v)) * 32767)) for v in x))
    print(f"{rel}: {len(x) / SR:.2f}s")


# ---------- 효과음 ----------
def sfx_all():
    # 버튼 클릭: 짧은 나무 톡
    x = tone(1400, 0.04, "tri", 900, a=0.001, d=0.03, s=0.0, r=0.005)
    mix_into(x, noise(0.015, d=0.012, vol=0.3, lp=0.6), 0)
    write_wav("sfx/ui_click.wav", x, 0.6)

    # 확인: 올라가는 두 음
    x = []
    mix_into(x, tone(note_hz(76), 0.08, "tri", d=0.06, s=0.3, r=0.02), 0)
    mix_into(x, tone(note_hz(83), 0.14, "tri", d=0.1, s=0.3, r=0.04), 0.07)
    write_wav("sfx/ui_confirm.wav", x, 0.6)

    # 취소: 내려가는 두 음
    x = []
    mix_into(x, tone(note_hz(74), 0.08, "tri", d=0.06, s=0.3, r=0.02), 0)
    mix_into(x, tone(note_hz(67), 0.14, "tri", d=0.1, s=0.3, r=0.04), 0.07)
    write_wav("sfx/ui_cancel.wav", x, 0.55)

    # 건설: 망치 세 번 + 마지막 쿵
    x = []
    for k, t in enumerate((0.0, 0.22, 0.44)):
        h = tone(320 - k * 20, 0.09, "sq", 180, a=0.001, d=0.06, s=0.0, r=0.01, vol=0.35)
        mix_into(h, noise(0.07, d=0.05, vol=0.8, lp=0.5), 0)
        mix_into(x, h, t)
    mix_into(x, tone(90, 0.35, "sin", 50, a=0.002, d=0.3, s=0.0, r=0.05, vol=1.2), 0.66)
    mix_into(x, noise(0.3, d=0.25, vol=0.6, lp=0.08), 0.66)
    write_wav("sfx/build_hammer.wav", reverb(x, 0.15), 0.8)

    # 건설 완료: 작은 종 아르페지오
    x = []
    for k, n in enumerate((72, 76, 79, 84)):
        mix_into(x, bell(note_hz(n), 0.9, 0.8), k * 0.09)
    write_wav("sfx/build_done.wav", reverb(x, 0.3), 0.7)

    # 코인: 금속 두 번 띵
    x = []
    mix_into(x, tone(note_hz(88), 0.06, "sq", d=0.05, s=0.2, r=0.01, vol=0.5), 0)
    mix_into(x, tone(note_hz(95), 0.28, "sq", d=0.2, s=0.1, r=0.06, vol=0.5), 0.06)
    write_wav("sfx/coin.wav", lowpass(x, 0.6), 0.55)

    # 타격(둔기 · 주먹): 낮은 쿵 + 잡음
    x = tone(160, 0.14, "sin", 60, a=0.001, d=0.12, s=0.0, r=0.02)
    mix_into(x, noise(0.09, d=0.07, vol=0.9, lp=0.25), 0)
    write_wav("sfx/hit_blunt.wav", x, 0.85)

    # 베기: 휙 (잡음이 위로 쓸림)
    n = int(0.22 * SR)
    x = []
    y = 0.0
    for i in range(n):
        k = i / n
        alpha = 0.05 + 0.6 * k
        y += alpha * (rng.uniform(-1, 1) - y)
        x.append(y * math.sin(math.pi * k) ** 1.5)
    mix_into(x, tone(2200, 0.05, "tri", 1600, d=0.04, s=0.0, r=0.01, vol=0.25), 0.16)
    write_wav("sfx/hit_slash.wav", x, 0.75)

    # 흡혈: 낮게 울렁이며 내려가는 소리
    x = tone(420, 0.6, "saw", 140, a=0.03, d=0.2, s=0.6, r=0.2, vol=0.5, vib=0.04)
    x = lowpass(x, 0.12)
    mix_into(x, noise(0.6, a=0.05, d=0.4, s=0.2, r=0.15, vol=0.3, lp=0.05), 0)
    write_wav("sfx/blood_drain.wav", reverb(x, 0.25), 0.8)

    # 레벨업: 올라가는 아르페지오 + 반짝
    x = []
    for k, n in enumerate((60, 64, 67, 72, 76, 79, 84)):
        mix_into(x, tone(note_hz(n), 0.18, "sq", d=0.12, s=0.25, r=0.05, vol=0.35), k * 0.055)
    mix_into(x, bell(note_hz(96), 0.7, 0.5), 0.38)
    write_wav("sfx/level_up.wav", reverb(lowpass(x, 0.5), 0.25), 0.7)

    # 밤 시작: 낮은 교회 종 한 번
    x = bell(note_hz(43), 3.0, 1.0)
    mix_into(x, bell(note_hz(55), 2.5, 0.3), 0)
    write_wav("sfx/night_bell.wav", reverb(x, 0.35), 0.8)


def sfx_gate_bell():
    """갈림길 면접 종 (C-220): 줄을 잡고 흔드는 작은 놋쇠 종, 땡 — 땡 — 땡 (점점 여리게)."""
    x = []
    for k, (n, vol) in enumerate(((81, 1.0), (79, 0.75), (81, 0.5))):
        mix_into(x, bell(note_hz(n), 1.3, vol), k * 0.42)
        mix_into(x, noise(0.012, d=0.01, vol=0.25 * vol, lp=0.7), k * 0.42)  # 추가 부딪치는 소리
    write_wav("sfx/gate_bell.wav", reverb(x, 0.2), 0.7)


# ---------- 음악 ----------
def sfx_skills():
    """영주 스킬마다 다른 소리 (J-1): 눈을 감아도 무엇을 썼는지 알게."""
    # 박쥐 장막: 날개 떼가 파닥이며 낮아짐 + 불 꺼지는 바람
    x = [0.0] * int(0.95 * SR)
    for k in range(11):
        mix_into(x, noise(0.07, 0.008, 0.05, 0.0, 0.01, 0.5, 0.30 - k * 0.018), k * 0.055)
    mix_into(x, lowpass(noise(0.8, 0.05, 0.5, 0.0, 0.2, 0.9), 0.12), 0.12)
    write_wav("sfx/skill_veil.wav", reverb(x, 0.2))
    # 불씨 삼키기: 치익 + 꿀꺽
    x = [0.0] * int(0.6 * SR)
    mix_into(x, noise(0.24, 0.002, 0.2, 0.0, 0.02, 0.7, 0.9), 0.0)
    mix_into(x, tone(260, 0.13, "sin", f1=90, a=0.01, d=0.05, s=0.5, r=0.05, vol=0.9), 0.24)
    mix_into(x, tone(180, 0.11, "sin", f1=70, a=0.01, d=0.05, s=0.4, r=0.05, vol=0.8), 0.36)
    write_wav("sfx/skill_snuff.wav", x)
    # 속삭임: 숨소리 셋 + 높은 유리 떨림
    x = [0.0] * int(1.1 * SR)
    for k, at in enumerate((0.0, 0.2, 0.42)):
        mix_into(x, noise(0.17, 0.04, 0.1, 0.0, 0.04, 0.45, 0.55 - k * 0.1), at)
    mix_into(x, tone(880, 0.8, "sin", f1=660, a=0.15, d=0.2, s=0.5, r=0.3, vol=0.25, vib=0.02), 0.15)
    mix_into(x, tone(1318, 0.6, "sin", f1=988, a=0.2, d=0.2, s=0.4, r=0.2, vol=0.15, vib=0.03), 0.3)
    write_wav("sfx/skill_whisper.wav", reverb(x, 0.4))
    # 올가미: 휘릭 + 팽팽한 줄 + 쿵
    x = [0.0] * int(0.6 * SR)
    mix_into(x, noise(0.12, 0.05, 0.05, 0.0, 0.01, 0.6, 0.6), 0.0)
    mix_into(x, pluck(98, 0.4, 0.9, 0.8), 0.12)
    mix_into(x, tone(90, 0.14, "sin", f1=45, a=0.002, d=0.1, s=0.0, r=0.02, vol=1.0), 0.24)
    write_wav("sfx/skill_tether.wav", x)
    # 피의 가호: 심장 두 번 + 낮은 화음
    x = [0.0] * int(1.0 * SR)
    for at in (0.0, 0.16):
        mix_into(x, tone(74, 0.13, "sin", f1=48, a=0.004, d=0.1, s=0.0, r=0.02, vol=1.0), at)
    for f in (220, 277, 330):
        mix_into(x, tone(f, 0.7, "tri", a=0.08, d=0.2, s=0.5, r=0.3, vol=0.18), 0.22)
    write_wav("sfx/skill_bless.wav", reverb(x, 0.3))
    # 되받아침: 쇳소리
    x = [0.0] * int(0.7 * SR)
    for f, v in ((1850, 0.5), (2790, 0.35), (4110, 0.2)):
        mix_into(x, bell(f, 0.55, v), 0.0)
    mix_into(x, noise(0.04, 0.001, 0.03, 0.0, 0.005, 0.9, 1.0), 0.0)
    write_wav("sfx/skill_parry.wav", x)
    # 돌아보지 마: 숨이 거꾸로 빨려 들어가다 뚝
    n = noise(0.45, 0.42, 0.01, 0.0, 0.01, 0.9, 0.35)
    x = [0.0] * int(0.75 * SR)
    mix_into(x, n, 0.0)
    mix_into(x, tone(62, 0.28, "saw", f1=41, a=0.002, d=0.2, s=0.1, r=0.05, vol=0.7), 0.45)
    write_wav("sfx/skill_dread.wav", lowpass(x, 0.5))
    # 서약의 잔: 잔 울림 + 따르는 소리
    x = [0.0] * int(1.0 * SR)
    mix_into(x, bell(698, 0.9, 0.5), 0.0)
    for k in range(6):
        mix_into(x, tone(300 + 60 * k, 0.06, "sin", f1=380 + 70 * k, a=0.005, d=0.03, s=0.3, r=0.02, vol=0.4), 0.22 + k * 0.07)
    write_wav("sfx/skill_oath.wav", reverb(x, 0.2))
    # 노림이 시작됨: 활시위 · 이를 가는 긴장
    x = [0.0] * int(0.6 * SR)
    mix_into(x, tone(196, 0.5, "saw", f1=311, a=0.25, d=0.1, s=0.6, r=0.05, vol=0.35, vib=0.02), 0.0)
    write_wav("sfx/menace.wav", lowpass(x, 0.25))


def sfx_scenes():
    """연출의 효과음 (「지하의 토빈」 · 도망 컷씬). 제 난수를 써서 다른 소리는 안 바뀜."""
    r = random.Random(41)

    # 마차 바퀴: 자갈길에 구르는 낮은 소리 + 말발굽 + 삐걱. 마차가 멈추면 게임이 끊음 (가장 긴 굴러오기보다 길게)
    n = int(9.0 * SR)
    x, y, z = [], 0.0, 0.0
    for i in range(n):
        t = i / SR
        y += 0.05 * (r.uniform(-1, 1) - y)
        z += 0.35 * (r.uniform(-1, 1) - z)
        x.append((y * 3.2 + z * 0.16) * (0.75 + 0.25 * math.sin(2 * math.pi * 3.1 * t)) * min(1.0, t / 0.5))
    beat, k = 0.0, 0
    while beat < 8.7:  # 발굽: 따각 따각 (네 박 = 말 다리 네 장)
        clop = tone(520 if k % 2 else 430, 0.05, "tri", 240, a=0.001, d=0.04, s=0.0, r=0.01, vol=0.75)
        mix_into(clop, noise(0.02, d=0.015, vol=0.4, lp=0.4), 0)
        mix_into(x, clop, beat + r.uniform(0, 0.015), 0.8 if k % 2 else 1.0)
        beat += 0.2 if k % 2 == 0 else 0.32
        k += 1
    for at in (1.3, 3.4, 5.2, 7.1):  # 나무 축이 삐걱
        mix_into(x, lowpass(tone(310, 0.32, "saw", 390, a=0.08, d=0.1, s=0.5, r=0.12, vol=0.16, vib=0.05), 0.3), at)
    write_wav("sfx/cart_wheels.wav", x, 0.55)

    # 쇠사슬 끌리는 소리: 고리가 잇달아 부딪치며 바닥을 긁음
    x = noise(1.3, a=0.15, d=0.5, s=0.5, r=0.5, vol=0.12, lp=0.5)
    at = 0.05
    while at < 1.2:
        f = r.uniform(1500, 3400)
        mix_into(x, tone(f, 0.07, "tri", f * 0.97, a=0.001, d=0.05, s=0.1, r=0.02, vol=r.uniform(0.3, 0.8)), at)
        mix_into(x, tone(f * 1.51, 0.05, "sin", a=0.001, d=0.04, s=0.0, r=0.01, vol=0.3), at)
        at += r.uniform(0.035, 0.11)
    write_wav("sfx/chain_drag.wav", reverb(lowpass(x, 0.55), 0.3), 0.6)

    # 철컥: 자물쇠가 돌고 (틱) 쇠가 풀려 떨어짐 (쿵 · 짤랑)
    x = []
    mix_into(x, tone(1900, 0.04, "sq", 1300, a=0.001, d=0.03, s=0.0, r=0.01, vol=0.4), 0)
    mix_into(x, noise(0.03, d=0.02, vol=0.5, lp=0.6), 0)
    mix_into(x, tone(780, 0.12, "tri", 420, a=0.001, d=0.1, s=0.0, r=0.02, vol=0.9), 0.11)
    mix_into(x, noise(0.05, d=0.04, vol=0.7, lp=0.35), 0.11)
    for k, f in enumerate((2300, 1850, 2600)):
        mix_into(x, tone(f, 0.09, "tri", f * 0.98, a=0.001, d=0.07, s=0.1, r=0.02, vol=0.35 - 0.08 * k), 0.24 + 0.07 * k)
    write_wav("sfx/chain_open.wav", reverb(x, 0.2), 0.7)

    # 우는 소리: 관 뚜껑 너머의 흐느낌. 들이쉬는 숨 (잡음) + 떨리며 내려가는 목소리, 뒤로 갈수록 작아짐
    x = []
    for at, f, dur, vol in ((0.0, 470, 0.55, 0.8), (0.75, 500, 0.32, 0.9), (1.15, 460, 0.7, 1.0), (2.35, 520, 0.28, 0.8), (2.72, 480, 0.26, 0.8),
                            (3.05, 450, 0.85, 0.95), (4.4, 440, 0.4, 0.6), (4.95, 400, 0.9, 0.5)):
        mix_into(x, noise(0.16, a=0.07, d=0.04, s=0.5, r=0.05, vol=0.35 * vol, lp=0.45), max(0.0, at - 0.16))
        for k, part in ((1.0, 1.0), (2.0, 0.5), (3.0, 0.22)):  # 목소리 = 배음 셋
            mix_into(x, tone(f * k, dur, "sin", f * k * 0.74, a=0.05, d=0.1, s=0.75, r=dur * 0.4, vol=part * vol, vib=0.022), at)
        mix_into(x, noise(dur, a=0.05, d=0.1, s=0.5, r=dur * 0.4, vol=0.12 * vol, lp=0.3), at)
    write_wav("sfx/cry.wav", reverb(lowpass(x, 0.16), 0.22), 0.5)


def sfx_raid():
    """쳐들어오는 소리 (행렬 · 방어전): 북 · 쿵 · 뿔피리 · 발소리 · 빗장 · 횃불 · 바람 · 문 부서짐. 임시 소리. 제 난수를 써서 다른 소리는 안 바뀜."""
    r = random.Random(3)

    def hiss(dur, fc, fade, gain=1.0, rise=0.0):
        """낮은 잡음 (fc Hz 아래, 두 번 걸러 부드럽게), 1초에 e^-fade 배로 잦아듦"""
        k = 1 - math.exp(-2 * math.pi * fc / SR)
        out, y, z = [], 0.0, 0.0
        for i in range(int(dur * SR)):
            t = i / SR
            y += k * (r.uniform(-1, 1) - y)
            z += k * (y - z)
            out.append(z / math.sqrt(k) * 1.6 * gain * math.exp(-t * fade) * (min(1.0, t / rise) if rise > 0 else 1.0))
        return out

    def skin(dur, f, drop, rate, fade, gain=1.0, over=0.0):
        """북 가죽: 높은 데서 f로 뚝 떨어지는 울림 (over = 위에 얹는 배음)"""
        out, ph = [], 0.0
        for i in range(int(dur * SR)):
            t = i / SR
            ph += 2 * math.pi * f * (1 + drop * math.exp(-t * rate)) / SR
            out.append(gain * (math.sin(ph) * math.exp(-t * fade) + over * math.sin(ph * 1.6) * math.exp(-t * fade * 2.1)))
        return out

    def mix(*parts):  # (소리, 초, 세기)
        out = []
        for x, at, gain in parts:
            mix_into(out, x, at, gain)
        return out

    write_wav("sfx/war_drum.wav", reverb(mix((skin(1.4, 52, 1.1, 28, 4.2, 1.0, 0.5), 0, 1), (hiss(0.2, 900, 45), 0, 0.8)), 0.22), 0.8)
    write_wav("sfx/war_boom.wav", reverb(mix((skin(2.6, 38, 1.5, 14, 1.7), 0, 1), (hiss(0.7, 500, 9), 0, 0.7)), 0.25), 0.9)

    dur, ph, x = 2.6, 0.0, []
    for i in range(int(dur * SR)):  # 뿔피리: 배음 여덟, 뒤로 갈수록 떨림
        t = i / SR
        ph += 2 * math.pi * 98 * (1 + 0.012 * math.sin(2 * math.pi * 4.5 * t) * min(1.0, max(0.0, t - 0.6))) / SR
        x.append(sum(math.sin(ph * k) / k ** 1.15 for k in range(1, 9)) * min(1.0, t / 0.25) * min(1.0, (dur - t) / 0.9))
    write_wav("sfx/war_horn.wav", reverb(lowpass(x, 0.22), 0.25), 0.55)

    x = [0.0] * int(6.2 * SR)
    for k in range(29):  # 열둘의 발이 조금씩 어긋나며, 다가올수록 커짐
        for _ in range(3):
            mix_into(x, hiss(0.12, 700, 50), k * 0.2 + r.random() * 0.05, 0.10 + 0.012 * k)
    write_wav("sfx/war_steps.wav", x, 0.5)

    knock = lambda: mix((skin(0.3, 170, 0.0, 1, 40), 0, 1), (hiss(0.2, 1500, 70), 0, 0.8))
    write_wav("sfx/door_bolt.wav", reverb(mix((knock(), 0, 1), (knock(), 0.14, 0.8)), 0.15), 0.5)
    write_wav("sfx/torch_lit.wav", hiss(0.5, 2500, 8, rise=0.03), 0.45)
    x = hiss(12.0, 260, 0)
    for i in range(len(x)):
        t = i / SR
        x[i] *= (0.6 + 0.4 * math.sin(2 * math.pi * t / 7)) * min(1.0, t / 0.8) * min(1.0, (12.0 - t) / 2.5)
    write_wav("sfx/night_wind.wav", x, 0.3)

    x = []
    for at, g in ((0.0, 1.0), (0.09, 0.7), (0.22, 0.8), (0.41, 0.4), (0.6, 0.25)):  # 쩍 갈라지고 조각이 떨어짐
        mix_into(x, skin(0.5, 90, 0.8, 30, 14), at, g)
        mix_into(x, hiss(0.4, 3200, 26), at, g * 1.2)
    write_wav("sfx/door_break.wav", reverb(x, 0.22), 0.9)


def pad(freqs, dur, vol=0.12, kind="tri"):
    """천천히 부풀었다 사라지는 화음 (오르간 · 현 패드)."""
    n = int(dur * SR)
    out = [0.0] * n
    for f in freqs:
        for det in (0.997, 1.003):
            ph = rng.random()
            for i in range(n):
                ph += f * det / SR
                e = env_adsr(i, n, dur * 0.25, 0.1, 1.0, dur * 0.3)
                out[i] += osc(kind, ph) * e * vol
    return lowpass(out, 0.15)


# ---------- 음악 (numpy, 가산 합성) ----------
# 여섯 곡이 「서약」 동기 하나를 나눠 씀: 1 - 5 - b6 - b3 - 2 - 7 - 1 (낮에는 장조로). 선율 · 화성 · 편곡 모두 여기 적은 대로 새로 지은 것.

class Song:
    """박자 위에 음을 얹는 도화지. 끝을 넘는 울림은 처음으로 접어 이음새 없이 돎."""

    def __init__(self, bpm, bars, meter):
        import numpy
        self.np = numpy
        self.beat = 60.0 / bpm
        self.meter = meter
        self.n = int(round(bars * meter * self.beat * SR))
        self.x = numpy.zeros(self.n)
        self.wet = numpy.zeros(self.n)
        self.rnd = numpy.random.RandomState(11)

    def put(self, wave_, at_beat, gain, send=0.3):
        i = (int(at_beat * self.beat * SR) + self.np.arange(len(wave_))) % self.n
        self.np.add.at(self.x, i, wave_ * gain)
        self.np.add.at(self.wet, i, wave_ * gain * send)

    def _t(self, sec):
        return self.np.arange(int(sec * SR)) / SR

    def _harm(self, f, t, amps, decay=0.0, vib=0.0):
        np = self.np
        ph = 2 * np.pi * f * t
        if vib:
            ph = ph + vib * np.sin(2 * np.pi * 5.1 * t) * np.minimum(t / 0.35, 1.0)
        y = np.zeros(len(t))
        for k, a in enumerate(amps, 1):
            if f * k < SR * 0.45 and a:
                y += a * np.sin(ph * k) * (np.exp(-decay * k * t) if decay else 1.0)
        return y

    def _edge(self, y, a, r):
        np = self.np
        na, nr = max(int(a * SR), 1), max(int(r * SR), 1)
        y[:na] *= np.linspace(0, 1, na)[:len(y[:na])]
        y[-nr:] *= np.linspace(1, 0, nr)[-len(y[-nr:]):]
        return y

    def pluck(self, note, at, gain, ring=1.6, bright=0.55):
        t = self._t(ring)
        amps = [bright ** k for k in range(9)]
        self.put(self._edge(self._harm(note_hz(note), t, amps, 1.9), 0.003, 0.05), at, gain)

    def strings(self, notes, at, beats, gain, dark=0.62, swell=0.35):
        t = self._t(beats * self.beat + 0.5)
        y = 0
        for note in notes:
            for cents in (-5, 6):
                y = y + self._harm(note_hz(note) * 2 ** (cents / 1200), t + self.rnd.rand() * 0.01, [dark ** k / (1 + 0.3 * k) for k in range(8)], 0.0, 0.05)
        self.put(self._edge(y, min(swell, beats * self.beat * 0.5), 0.5), at, gain / (2 * len(notes)), 0.5)

    def lead(self, note, at, beats, gain, amps=(1, 0.12, 0.2, 0.03, 0.06), breath=0.0):
        t = self._t(beats * self.beat * 0.97 + 0.1)
        y = self._harm(note_hz(note), t, amps, 0.0, 0.16)
        if breath:
            y += self.np.convolve(self.rnd.randn(len(t)), self.np.ones(6) / 6, "same") * breath
        self.put(self._edge(y, 0.05, 0.16), at, gain, 0.55)

    def bell(self, note, at, gain, ring=3.2):
        t = self._t(ring)
        np = self.np
        y = sum(a * np.sin(2 * np.pi * note_hz(note) * r * t) * np.exp(-d * t) for r, a, d in ((1, 1, 1.3), (2.01, 0.5, 2.1), (2.99, 0.3, 3.2), (4.2, 0.16, 4.5)))
        self.put(self._edge(y, 0.003, 0.1), at, gain, 0.7)

    def drum(self, at, gain, low=52, ring=0.34, snap=0.12):
        t = self._t(ring)
        np = self.np
        y = np.sin(2 * np.pi * (low * t + low * 1.4 * (1 - np.exp(-28 * t)) / 28 * 2)) * np.exp(-11 * t)
        y += np.convolve(self.rnd.randn(len(t)), np.ones(5) / 5, "same") * np.exp(-60 * t) * snap * 4
        self.put(self._edge(y, 0.001, 0.03), at, gain, 0.25)

    def tick(self, at, gain, ring=0.05):
        t = self._t(ring)
        y = self.np.diff(self.rnd.randn(len(t) + 1)) * self.np.exp(-85 * t)
        self.put(y, at, gain, 0.15)

    def save(self, rel, peak=0.72):
        np = self.np
        out = self.x.copy()
        for sec, g in ((0.031, 0.32), (0.047, 0.28), (0.071, 0.24), (0.109, 0.2), (0.163, 0.16), (0.241, 0.12), (0.367, 0.08)):  # 고리로 도는 잔향
            out += np.roll(self.wet, int(sec * SR)) * g
        out = np.tanh(out / (np.abs(out).max() * 0.8)) 
        write_wav("music/" + rel, list(out * peak), peak)


def _motif(root, major=False):
    """「서약」 동기 (MIDI)."""
    return [root + d for d in ((0, 7, 9, 4, 2, -1, 0) if major else (0, 7, 8, 3, 2, -1, 0))]


def music_day():
    """낮의 영지: G장조 3/4, 92bpm, 40마디 (약 78초). 뜯는 현 + 피리. A(16) B(8) A'(8) 쉼(8)."""
    s = Song(92, 40, 3)
    a = [(43, 0), (52, 1), (48, 0), (50, 0), (43, 0), (47, 1), (45, 1), (50, 0)]
    b = [(52, 1), (47, 1), (48, 0), (43, 0), (45, 1), (52, 1), (48, 0), (50, 0)]
    prog = a + a + b + a + [(48, 0), (43, 0), (45, 1), (50, 0)] * 2
    shapes = [(0, 7, 12, 15, 12, 7), (0, 12, 7, 15, 19, 12), (0, 7, 15, 12, 7, 15)]
    for bar, (root, minor) in enumerate(prog):
        t = bar * 3
        s.pluck(root - (12 if root > 47 else 0) + 12, t, 0.30, 2.0, 0.42)
        if bar < 32 or bar % 2 == 0:
            for k, d in enumerate(shapes[(bar // 4 + bar % 3) % 3]):
                d = d - 1 if (minor and d == 15) else (d + 1 if (not minor and d == 15) else d)
                if bar % 8 == 7 and k > 3:
                    continue
                s.pluck(root + 12 + d - (1 if minor and d == 16 else 0), t + k * 0.5, 0.11 + 0.03 * (k % 3 == 0), 1.2, 0.5)
        third = 3 if minor else 4
        s.strings([root + 12, root + 12 + third, root + 19], t, 3, 0.10 if bar >= 8 else 0.05)
    m = _motif(67, True)
    tune = [(m[0], 24, 2), (m[1], 26, 1), (m[2], 27, 3), (m[3], 30, 2), (m[4], 32, 1), (m[5], 33, 2), (m[6], 35, 1), (69, 36, 3), (71, 39, 2), (67, 41, 1), (66, 42, 2), (69, 44, 1), (74, 45, 3),
            (76, 48, 2), (74, 50, 1), (71, 51, 3), (72, 54, 1), (71, 55, 1), (69, 56, 1), (67, 57, 3), (69, 60, 2), (72, 62, 1), (71, 63, 2), (67, 65, 1), (72, 66, 2), (76, 68, 1), (74, 69, 3)]
    for note, at, ln in tune:
        s.lead(note, at, ln, 0.15, breath=0.02)
    for note, at, ln in tune[:13]:
        s.lead(note + (12 if at in (24, 45) else 0), at + 48, ln, 0.11, breath=0.02)
    for bar in (0, 8, 16, 24, 32, 36):
        s.bell(79, bar * 3, 0.05)
    s.save("day_territory_loop.wav")


def music_night():
    """밤 지도: D단조 4/4, 63bpm, 24마디 (약 91초). 낮은 현과 성긴 뜯음, 사이마다 비워 둠."""
    s = Song(63, 24, 4)
    prog = [(38, 1), (38, 1), (34, 0), (34, 0), (43, 1), (43, 1), (45, 0), (45, 0)]
    prog = prog + [(38, 1), (41, 0), (36, 0), (34, 0), (43, 1), (38, 1), (45, 0), (45, 0)] + prog
    for bar, (root, minor) in enumerate(prog):
        t = bar * 4
        third = 3 if minor else 4
        s.strings([root, root + 12, root + 12 + third, root + 19], t, 4.2, 0.20, 0.5, 1.2)
        order = [(0, 24), (1.5, 24 + third), (2.5, 31), (3.25, 36)] if bar % 2 == 0 else [(0.5, 31), (2, 24 + third)]
        if bar % 8 != 7:
            for at, d in order:
                s.pluck(root + d, t + at, 0.10, 2.4, 0.4)
    m = _motif(62)
    for base, up in ((8, 0), (40, 12), (72, 0)):
        for note, at, ln in zip(m, (0, 2, 4, 7, 8, 10, 12), (2, 2, 3, 1, 2, 2, 3)):
            s.lead(note + up, base + at, ln, 0.12, (1, 0.35, 0.18, 0.1, 0.05))
    for at in (0, 32, 64, 80):
        s.bell(50, at, 0.10, 5.0)
    s.save("night_loop.wav")


def music_battle():
    """보통 전투: D단조 4/4, 112bpm, 32마디 (약 69초). 발소리 같은 북 + 현의 짧은 되풀이."""
    s = Song(112, 32, 4)
    prog = ([(38, 1), (38, 1), (34, 0), (36, 0)] * 2 + [(43, 1), (38, 1), (34, 0), (45, 0)] * 2) * 2
    for bar, (root, minor) in enumerate(prog):
        t = bar * 4
        third = 3 if minor else 4
        part = bar // 8
        cell = (0, 12, 7, 12, third + 12, 12, 7, 12) if part % 2 == 0 else (0, 7, 12, 7, 0, third + 12, 12, 7)
        for k, d in enumerate(cell):
            s.pluck(root + d, t + k * 0.5, 0.17 if k % 4 == 0 else 0.11, 0.5, 0.6)
        s.drum(t, 0.42)
        s.drum(t + 2.5, 0.26, 62)
        if part:
            s.drum(t + 1.5, 0.18, 74, 0.2)
        for k in range(4):
            s.tick(t + k + 0.5, 0.05)
        if part != 2 or bar % 2 == 0:
            s.strings([root + 12, root + 12 + third, root + 19], t, 4, 0.13 if part else 0.08, 0.6)
        if bar % 8 == 7:
            for k in range(4):
                s.drum(t + 2 + k * 0.5, 0.2 + 0.05 * k, 80 - 6 * k, 0.18)
    m = _motif(62)
    for base, up, g in ((32, 0, 0.13), (96, 12, 0.12)):
        for rep in (0, 16):
            for note, at, ln in zip(m, (0, 1.5, 3, 6, 8, 10, 12), (1.5, 1.5, 3, 2, 2, 2, 3)):
                s.lead(note + up, base + rep + at, ln, g, (1, 0.5, 0.33, 0.2, 0.12))
    s.save("battle_loop.wav")


def music_strong():
    """강적 · 본모습 · 방어전: E단조 7/8로 절뚝이는 걸음, 40마디 (약 63초)."""
    s = Song(134, 40, 3.5)
    prog = [(40, 1), (40, 1), (41, 0), (40, 1), (36, 0), (38, 0), (35, 0), (35, 0)]
    for bar in range(40):
        root, minor = prog[bar % 8]
        t = bar * 3.5
        part = bar // 8
        third = 3 if minor else 4
        for k, d in enumerate((0, 0, 12, 0, 7, 0, third + 12)):
            s.pluck(root + d - (12 if root > 40 else 0) + 12, t + k * 0.5, 0.19 if k in (0, 2, 4) else 0.10, 0.4, 0.68)
        for at, g, low in ((0, 0.5, 46), (1, 0.28, 60), (2, 0.36, 52)):
            s.drum(t + at, g, low)
        if part != 3:
            s.drum(t + 3, 0.2, 86, 0.16)
            for k in range(7):
                s.tick(t + k * 0.5, 0.05 if k % 2 else 0.03)
        s.strings([root, root + 12, root + 12 + third], t, 3.5, 0.18 if part in (1, 2, 4) else 0.10, 0.72, 0.08)
    m = _motif(64)
    for start, up in ((8, 0), (16, 12), (32, 12)):
        for note, at, ln in zip(m, (0, 3.5, 7, 12, 14, 17.5, 21), (3.5, 3.5, 5, 2, 3.5, 3.5, 6)):
            s.lead(note + up, start * 3.5 + at, ln, 0.13, (1, 0.6, 0.42, 0.3, 0.2, 0.1))
    s.save("strong_loop.wav")


def music_finale():
    """결전: C단조 3/4, 156bpm, 56마디 (약 65초). 무도회처럼 돌다가 무너지는 춤곡."""
    s = Song(156, 56, 3)
    a = [(36, 1), (36, 1), (44, 0), (44, 0), (41, 1), (41, 1), (43, 0), (43, 0)]
    b = [(39, 0), (39, 0), (46, 0), (46, 0), (44, 0), (41, 1), (43, 0), (43, 0)]
    for bar, (root, minor) in enumerate(a + a + b + a + b + a + a):
        t = bar * 3
        part = bar // 8
        third = 3 if minor else 4
        low = root - 12 if root > 41 else root
        s.pluck(low, t, 0.34, 0.9, 0.55)
        s.drum(t, 0.40 if part else 0.22, 48)
        if part != 3:
            for at in (1, 2):
                for d in (12, 12 + third, 19):
                    s.pluck(root + d, t + at, 0.075, 0.35, 0.6)
                s.tick(t + at, 0.05)
        if part in (2, 4, 6):
            s.strings([low + 12, low + 12 + third, low + 19, low + 24], t, 3, 0.2, 0.68, 0.1)
            s.drum(t + 1.5, 0.16, 70, 0.2)
    m = _motif(60)
    line = list(zip(m, (0, 3, 6, 11, 12, 15, 18), (3, 3, 5, 1, 3, 3, 5)))
    for start, up in ((8, 12), (24, 12), (40, 12), (48, 24)):
        for note, at, ln in line:
            s.lead(note + up - (12 if up == 24 else 0), start * 3 + at, ln, 0.14, (1, 0.55, 0.3, 0.25, 0.1))
    for start in (16, 32):
        for k, note in enumerate((75, 74, 70, 72, 68, 67, 65, 67)):
            s.lead(note, start * 3 + k * 3, 3, 0.13, (1, 0.5, 0.3, 0.2, 0.1))
    for bar in (0, 24, 40):
        s.bell(48, bar * 3, 0.16, 4.5)
    s.save("finale_loop.wav")


def music_supper():
    """식탁 · 결말: F장조와 D단조 사이 4/4, 58bpm, 18마디 (약 74초). 현 하나와 유리잔."""
    s = Song(58, 18, 4)
    prog = [(41, 0), (38, 1), (34, 0), (36, 0), (41, 0), (45, 1), (43, 1), (36, 0), (38, 1), (38, 1), (34, 0), (45, 0), (38, 1), (34, 0), (43, 1), (36, 0), (41, 0), (41, 0)]
    for bar, (root, minor) in enumerate(prog):
        t = bar * 4
        third = 3 if minor else 4
        for at, d in ((0, 0), (1, 12), (2, 12 + third), (3, 19)) if bar % 3 else ((0, 0), (1.5, 19), (2.5, 24)):
            s.pluck(root + d, t + at, 0.15, 2.6, 0.42)
        if bar >= 4:
            s.strings([root + 12, root + 12 + third, root + 19], t, 4.2, 0.09, 0.45, 1.0)
        if bar % 4 == 2:
            s.bell(root + 36 + third, t + 3, 0.035, 2.5)
    for note, at, ln in zip(_motif(62), (32, 34, 36, 39, 40, 42, 44), (2, 2, 3, 1, 2, 2, 4)):
        s.lead(note + 12, at, ln, 0.08, (1, 0.1, 0.05))
    s.save("supper_loop.wav")


if __name__ == "__main__":
    import sys
    want = sys.argv[1] if len(sys.argv) > 1 else ""
    if want == "scene":
        sfx_scenes()
        sys.exit()
    if want == "raid":
        sfx_raid()
        sys.exit()
    if want != "music":
        sfx_all()
        sfx_gate_bell()
        sfx_skills()
        sfx_scenes()
        sfx_raid()
    if want != "sfx":
        for song in (music_day, music_night, music_battle, music_strong, music_finale, music_supper):
            song()

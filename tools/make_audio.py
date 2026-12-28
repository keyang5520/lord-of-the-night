"""효과음 · 음악 샘플을 코드로 합성해 assets/audio/ 에 wav로 씀.

외부 소리 파일을 하나도 쓰지 않음 (사인파 · 사각파 · 잡음 · Karplus-Strong 현).
결과물은 이 프로젝트가 직접 만든 것이라 상업용으로 자유롭게 씀.
실행: python tools/make_audio.py   (파이썬 표준 라이브러리만, numpy 필요 없음)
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


def music_day():
    """낮 영지: C장조 6/8 느낌, 류트 아르페지오 + 피리 선율. 100bpm, 8마디 루프."""
    bpm = 100
    beat = 60 / bpm
    bar = beat * 3  # 3/4
    bars = 8
    total = bar * bars
    x = [0.0] * int(total * SR)
    # 코드 진행 (근음 MIDI): C  Am  F  G  C  Em  F  G
    chords = [(48, (0, 4, 7)), (45, (0, 3, 7)), (41, (0, 4, 7)), (43, (0, 4, 7)),
              (48, (0, 4, 7)), (40, (0, 3, 7)), (41, (0, 4, 7)), (43, (0, 4, 7))]
    for b, (root, iv) in enumerate(chords):
        t0 = b * bar
        # 베이스: 마디 첫 박
        mix_into(x, pluck(note_hz(root - 12 + 12), bar * 0.95, 0.55, 0.3), t0)
        # 류트 아르페지오: 8분음 6개
        pat = [iv[0], iv[1], iv[2], iv[1] + 12, iv[2], iv[1]]
        for k, s in enumerate(pat):
            mix_into(x, pluck(note_hz(root + 12 + s), beat * 1.4, 0.32, 0.55), t0 + k * beat / 2)
        mix_into(x, pad([note_hz(root + 12 + s) for s in iv], bar, 0.035), t0)
    # 피리 선율 (박 단위: (MIDI, 시작 박, 길이 박)), 24박
    mel = [(76, 0, 2), (74, 2, 1), (72, 3, 2), (76, 5, 1), (77, 6, 3), (76, 9, 1), (74, 10, 2),
           (72, 12, 2), (71, 14, 1), (72, 15, 2), (74, 17, 1), (77, 18, 2), (76, 20, 1), (74, 21, 3)]
    for n, st, ln in mel:
        f = tone(note_hz(n), ln * beat * 0.95, "tri", a=0.04, d=0.1, s=0.7, r=0.12, vol=0.22, vib=0.006)
        mix_into(x, lowpass(f, 0.5), st * beat)
    x = x[: int(total * SR)]
    write_wav("music/day_territory_loop.wav", reverb(x, 0.22, loop=True), 0.8)


def music_night():
    """밤: A단조, 느린 오르간 패드 + 하프시코드 아르페지오 + 멀리서 종. 72bpm, 8마디 루프."""
    bpm = 72
    beat = 60 / bpm
    bar = beat * 4
    bars = 8
    total = bar * bars
    x = [0.0] * int(total * SR)
    # Am  F  Dm  E  Am  F  Dm  E(긴장)
    chords = [(45, (0, 3, 7)), (41, (0, 4, 7)), (38, (0, 3, 7)), (40, (0, 4, 7)),
              (45, (0, 3, 7)), (41, (0, 4, 7)), (38, (0, 3, 7)), (40, (0, 4, 8))]
    for b, (root, iv) in enumerate(chords):
        t0 = b * bar
        mix_into(x, pad([note_hz(root + s) for s in iv] + [note_hz(root - 12)], bar * 1.05, 0.05, "saw"), t0)
        # 하프시코드: 16분음 아르페지오 (위로 갔다 내려옴), 마디 뒤 절반만
        seq = [iv[0], iv[1], iv[2], iv[0] + 12, iv[2], iv[1]]
        for k in range(8):
            s = seq[k % len(seq)]
            mix_into(x, pluck(note_hz(root + 24 + s), beat, 0.22, 0.75), t0 + bar / 2 + k * beat / 4)
        # 낮은 현 베이스
        mix_into(x, pluck(note_hz(root - 12 + 12), bar, 0.5, 0.2), t0)
    # 2마디마다 멀리서 종
    for b in range(0, bars, 2):
        mix_into(x, bell(note_hz(57), 3.0, 0.25), b * bar)
    # 선율 (단음, 느린 첼로풍 톱니파 + 저역통과)
    mel = [(69, 0, 3), (72, 3, 1), (71, 4, 4), (69, 8, 2), (65, 10, 2), (64, 12, 4),
           (69, 16, 3), (72, 19, 1), (74, 20, 4), (72, 24, 2), (71, 26, 2), (68, 28, 4)]
    for n, st, ln in mel:
        f = tone(note_hz(n - 12), ln * beat * 0.97, "saw", a=0.15, d=0.2, s=0.75, r=0.3, vol=0.2, vib=0.01)
        mix_into(x, lowpass(f, 0.08), st * beat)
    x = x[: int(total * SR)]
    write_wav("music/night_loop.wav", reverb(x, 0.4, loop=True), 0.8)


if __name__ == "__main__":
    sfx_all()
    sfx_gate_bell()
    sfx_skills()
    music_day()
    music_night()

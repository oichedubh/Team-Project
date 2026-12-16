"""Steve's sound generator for Cape Camp.

Every sound is synthesised from scratch with numpy (no samples), then saved
as 16-bit mono 44.1 kHz WAV for Godot. Run from the repository root:
    python3 tools/sound/make_sounds.py
Output goes to game/assets/sounds/.
"""
import os
import wave

import numpy as np

SR = 44100
OUT_DIR = os.path.join("game", "assets", "sounds")
rng = np.random.default_rng(3)


def t_of(dur):
    return np.arange(int(SR * dur)) / SR


def env(n, attack=0.005, decay=None, curve=4.0):
    """Quick attack then exponential-ish fade to silence."""
    t = np.arange(n) / SR
    a = np.clip(t / max(attack, 1e-4), 0, 1)
    total = n / SR
    d = np.clip(1 - t / total, 0, 1) ** curve if decay is None else np.exp(-t / decay)
    return a * d


def tone(freq, dur, kind="sine", phase=0.0):
    t = t_of(dur)
    f = np.broadcast_to(freq, t.shape) if np.ndim(freq) else np.full(t.shape, float(freq))
    ph = 2 * np.pi * np.cumsum(f) / SR + phase
    if kind == "sine":
        return np.sin(ph)
    if kind == "square":
        return np.sign(np.sin(ph)) * 0.6
    if kind == "triangle":
        return 2 / np.pi * np.arcsin(np.sin(ph))
    if kind == "saw":
        return 2 * ((ph / (2 * np.pi)) % 1) - 1
    raise ValueError(kind)


def noise(dur):
    return rng.uniform(-1, 1, int(SR * dur))


def lowpass(x, cutoff):
    """Simple one-pole low-pass filter; cutoff may be an array (sweeps)."""
    c = np.broadcast_to(cutoff, x.shape) if np.ndim(cutoff) else np.full(x.shape, float(cutoff))
    a = 1 - np.exp(-2 * np.pi * c / SR)
    y = np.zeros_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += a[i] * (x[i] - acc)
        y[i] = acc
    return y


def highpass(x, cutoff):
    return x - lowpass(x, cutoff)


def pad(x, dur):
    out = np.zeros(int(SR * dur))
    out[: len(x)] = x[: len(out)]
    return out


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[: len(p)] += p
    return out


def at(x, start, total):
    out = np.zeros(int(SR * total))
    s = int(SR * start)
    out[s: s + len(x)] += x[: len(out) - s]
    return out


def note(n):
    """MIDI note number to frequency."""
    return 440.0 * 2 ** ((n - 69) / 12)


def pluck(freq, dur, bright=0.5):
    """Karplus-Strong plucked string (lute-like)."""
    n = int(SR * dur)
    period = int(SR / freq)
    buf = rng.uniform(-1, 1, period)
    buf = lowpass(buf, 2000 + 6000 * bright)
    out = np.zeros(n)
    for i in range(n):
        out[i] = buf[i % period]
        nxt = buf[(i + 1) % period]
        buf[i % period] = 0.996 * 0.5 * (buf[i % period] + nxt)
    return out


def save(x, name, peak=0.85):
    x = np.asarray(x, dtype=float)
    fade = min(len(x), int(SR * 0.004))
    x[-fade:] *= np.linspace(1, 0, fade)
    m = np.max(np.abs(x)) or 1
    x = x / m * peak
    os.makedirs(OUT_DIR, exist_ok=True)
    path = os.path.join(OUT_DIR, name)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())
    print(f"{path}  {len(x) / SR:.2f}s")


# ------------------------------------------------------------------ effects
def hit_thwack():
    d = 0.18
    body = tone(np.linspace(180, 70, int(SR * d)), d) * env(int(SR * d), 0.001, 0.05)
    crack = lowpass(noise(d), np.linspace(5000, 800, int(SR * d))) * env(int(SR * d), 0.0005, 0.02)
    return mix(body * 0.9, crack * 1.4)


def coin_clink():
    d = 0.35
    n = int(SR * d)
    a = (tone(note(88), d) + 0.4 * tone(note(88) * 2.76, d)) * env(n, 0.001, 0.08)
    b = tone(note(93), d - 0.06) + 0.4 * tone(note(93) * 2.76, d - 0.06)
    b = b * env(len(b), 0.001, 0.12)
    return mix(a * 0.7, at(b, 0.06, d))


def upgrade_ding():
    d = 0.8
    out = np.zeros(int(SR * d))
    for i, m in enumerate((72, 76, 79, 84)):
        dd = d - i * 0.07
        n = int(SR * dd)
        s = (tone(note(m), dd, "triangle") + 0.3 * tone(note(m) * 2, dd)) * env(n, 0.002, 0.18)
        out += at(s, i * 0.07, d)
    return out


def enemy_defeat_boing():
    d = 0.6
    n = int(SR * d)
    t = t_of(d)
    f = 220 + 160 * np.sin(2 * np.pi * 9 * t) * np.exp(-t * 4) + 200 * t
    s = tone(f, d, "triangle") * env(n, 0.002, 0.25)
    pop = lowpass(noise(0.05), 3000) * env(int(SR * 0.05), 0.0005, 0.01)
    return mix(s, pop * 0.8)


def boss_alarm():
    """A heraldic two-note horn call, played twice."""
    d = 1.6
    out = np.zeros(int(SR * d))
    for k, (m, st, ln) in enumerate(((60, 0.0, 0.18), (67, 0.2, 0.5), (60, 0.8, 0.18), (67, 1.0, 0.55))):
        n = int(SR * ln)
        f = note(m) * (1 + 0.004 * np.sin(2 * np.pi * 5.5 * t_of(ln)))
        s = tone(f, ln, "saw") + 0.5 * tone(f * 1.005, ln, "saw")
        s = lowpass(s, 1800) * env(n, 0.03, None, 0.6)
        out += at(s, st, d)
    drum = lowpass(noise(0.25), 400) * env(int(SR * 0.25), 0.001, 0.08)
    out += at(drum * 1.5, 0.0, d) + at(drum * 1.5, 0.8, d)
    return out


def ground_pound_thud():
    d = 0.7
    n = int(SR * d)
    boom = tone(np.linspace(90, 35, n), d) * env(n, 0.001, 0.18)
    rumble = lowpass(noise(d), 250) * env(n, 0.002, 0.25)
    debris = highpass(lowpass(noise(d), 3000), 800) * env(n, 0.01, 0.08)
    return mix(boom * 1.2, rumble * 2.5, at(debris * 0.4, 0.04, d))


def blur_rush_whoosh():
    d = 0.5
    n = int(SR * d)
    t = t_of(d)
    shape = np.sin(np.pi * t / d) ** 2
    cut = 400 + 4000 * shape
    s = lowpass(noise(d), cut) * shape
    return s


def zap_buzz():
    d = 0.4
    n = int(SR * d)
    t = t_of(d)
    f = 520 + 380 * np.sin(2 * np.pi * 30 * t)
    s = tone(f, d, "square") * env(n, 0.002, 0.12)
    crackle = highpass(noise(d), 3000) * (rng.uniform(0, 1, n) > 0.92) * env(n, 0.001, 0.1)
    return mix(lowpass(s, 3500), crackle * 0.8)


def shield_bloop():
    d = 0.4
    n = int(SR * d)
    f = np.linspace(300, 900, n) ** 1.0
    s = tone(f, d) * env(n, 0.004, 0.12)
    s2 = tone(f * 1.5, d) * env(n, 0.004, 0.08) * 0.3
    return mix(s, s2)


def away_jingle():
    """Cheerful little lute flourish ending on a chord."""
    seq = [(67, 0.0), (71, 0.12), (74, 0.24), (79, 0.36), (78, 0.54), (79, 0.66)]
    d = 2.0
    out = np.zeros(int(SR * d))
    for m, st in seq:
        out += at(pluck(note(m), 0.6, 0.7), st, d)
    for m in (55, 62, 67, 71, 74):
        out += at(pluck(note(m), 1.2, 0.5) * 0.7, 0.9 + (m - 55) * 0.004, d)
    bell = tone(note(91), 1.0) * env(int(SR * 1.0), 0.002, 0.3) * 0.3
    out += at(bell, 0.9, d)
    return out


def main():
    save(hit_thwack(), "hit_thwack.wav")
    save(enemy_defeat_boing(), "enemy_defeat_boing.wav")
    save(coin_clink(), "coin_clink.wav")
    save(upgrade_ding(), "upgrade_ding.wav")
    save(boss_alarm(), "boss_alarm.wav")
    save(ground_pound_thud(), "ground_pound_thud.wav")
    save(blur_rush_whoosh(), "blur_rush_whoosh.wav")
    save(zap_buzz(), "zap_buzz.wav")
    save(shield_bloop(), "shield_bloop.wav")
    save(away_jingle(), "away_jingle.wav")


if __name__ == "__main__":
    main()

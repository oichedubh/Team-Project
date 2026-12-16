"""Steve's sound generator for Gatewarden.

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





def blur_rush_whoosh():
    d = 0.5
    n = int(SR * d)
    t = t_of(d)
    shape = np.sin(np.pi * t / d) ** 2
    cut = 400 + 4000 * shape
    s = lowpass(noise(d), cut) * shape
    return s





def sword_clang():
    """Metal on metal: inharmonic ringing partials plus a sharp click."""
    d = 0.6
    n = int(SR * d)
    out = np.zeros(n)
    for f, a, dec in ((1250, 1.0, 0.18), (1870, 0.7, 0.12), (2930, 0.5, 0.09), (4100, 0.35, 0.06), (620, 0.4, 0.1)):
        out += a * tone(f * (1 + 0.002 * rng.uniform(-1, 1)), d) * env(n, 0.0005, dec)
    click = highpass(noise(0.02), 2000) * env(int(SR * 0.02), 0.0002, 0.004)
    thud = tone(np.linspace(160, 80, int(SR * 0.08)), 0.08) * env(int(SR * 0.08), 0.0005, 0.03)
    return mix(out * 0.6, click * 1.2, thud * 0.8)


def arrow_thwip():
    d = 0.25
    n = int(SR * d)
    twang = tone(np.linspace(240, 190, n), d, "triangle") * env(n, 0.001, 0.06)
    hiss = lowpass(highpass(noise(d), 1500), np.linspace(7000, 2000, n)) * env(n, 0.01, 0.07)
    return mix(twang * 0.8, hiss * 0.9)


def monster_grunt():
    """A short, silly 'hrrmph' made from a growly vowel."""
    d = 0.32
    n = int(SR * d)
    t = t_of(d)
    f0 = 110 + 40 * np.sin(np.pi * t / d) - 30 * t / d
    src = tone(f0, d, "saw") + 0.3 * noise(d)
    s = lowpass(src, 900) + 0.5 * lowpass(highpass(src, 500), 1400)
    wob = 1 + 0.3 * np.sin(2 * np.pi * 28 * t)
    return s * wob * env(n, 0.02, None, 1.5)


def smoke_poof():
    d = 0.45
    n = int(SR * d)
    pop = tone(np.linspace(500, 120, int(SR * 0.06)), 0.06) * env(int(SR * 0.06), 0.0005, 0.02)
    hiss = lowpass(noise(d), np.linspace(3000, 300, n)) * env(n, 0.005, 0.12)
    sparkle = np.zeros(n)
    for k, m in enumerate((96, 100, 103)):
        b = tone(note(m), 0.2) * env(int(SR * 0.2), 0.001, 0.05)
        sparkle += at(b, 0.08 + k * 0.05, d)
    return mix(pop * 1.2, hiss * 1.3, sparkle * 0.25)


def boss_war_horn():
    """A deep two-note war horn with a drum hit, played twice."""
    d = 2.2
    out = np.zeros(int(SR * d))
    for m, st, ln in ((45, 0.0, 0.45), (52, 0.5, 0.6), (45, 1.15, 0.4), (52, 1.6, 0.6)):
        n = int(SR * ln)
        f = note(m) * (1 + 0.006 * np.sin(2 * np.pi * 5 * t_of(ln)))
        s = tone(f, ln, "saw") + 0.6 * tone(f * 1.006, ln, "saw") + 0.3 * tone(f * 2, ln, "saw")
        s = lowpass(s, 1100) * env(n, 0.06, None, 0.5)
        out += at(s, st, d)
    drum = (lowpass(noise(0.4), 220) * 2 + tone(np.linspace(70, 45, int(SR * 0.4)), 0.4)) * env(int(SR * 0.4), 0.001, 0.1)
    out += at(drum * 1.2, 0.0, d) + at(drum * 1.2, 1.15, d)
    return out


def mighty_swing():
    d = 0.6
    whoosh = blur_rush_whoosh()[: int(SR * 0.3)]
    n2 = int(SR * 0.35)
    thud = tone(np.linspace(110, 40, n2), 0.35) * env(n2, 0.001, 0.1)
    rumble = lowpass(noise(0.35), 300) * env(n2, 0.001, 0.12)
    return mix(at(whoosh * 0.9, 0.0, d), at(thud * 1.2 + rumble * 2.0, 0.22, d))


def hunters_focus_hum():
    """A bowstring pulled tight, humming and rising."""
    d = 0.8
    n = int(SR * d)
    t = t_of(d)
    f = 180 + 120 * (t / d) ** 0.6
    s = tone(f, d, "triangle") + 0.4 * tone(f * 2, d) + 0.2 * tone(f * 3.01, d)
    trem = 0.8 + 0.2 * np.sin(2 * np.pi * 7 * t)
    creak = lowpass(noise(d), 1200) * 0.15
    return (s * trem + creak) * env(n, 0.1, None, 1.2)


def fire_flask():
    """Glass smash, then a whoosh of flame and fizzing."""
    d = 0.9
    n = int(SR * d)
    smash = np.zeros(int(SR * 0.25))
    for k in range(14):
        f = rng.uniform(2500, 7000)
        st = rng.uniform(0, 0.06)
        ln = rng.uniform(0.05, 0.15)
        b = tone(f, ln) * env(int(SR * ln), 0.0005, ln / 4)
        smash += at(b, st, 0.25)
    smash += highpass(noise(0.25), 3000) * env(int(SR * 0.25), 0.0005, 0.03)
    flame = lowpass(noise(d), 900 + 600 * np.sin(np.pi * t_of(d) / d)) * env(n, 0.05, None, 1.5)
    fizz = highpass(noise(d), 5000) * (rng.uniform(0, 1, n) > 0.7) * env(n, 0.1, None, 2)
    return mix(smash * 0.7, at(flame * 1.6, 0.04, d), at(fizz * 0.3, 0.1, d))


def stone_ward_shimmer():
    """A rocky thunk, then magical shimmering bells."""
    d = 1.0
    thunk = (tone(np.linspace(140, 70, int(SR * 0.12)), 0.12) + lowpass(noise(0.12), 600)) * env(int(SR * 0.12), 0.001, 0.04)
    out = at(thunk, 0, d)
    for k, m in enumerate((79, 83, 86, 91, 95)):
        ln = d - 0.06 - k * 0.06
        b = (tone(note(m), ln) + 0.3 * tone(note(m) * 2.01, ln)) * env(int(SR * ln), 0.005, 0.25)
        b *= 0.8 + 0.2 * np.sin(2 * np.pi * 9 * t_of(ln))
        out += at(b * 0.35, 0.06 + k * 0.06, d)
    return out


def away_fanfare():
    """Trumpet-ish fanfare: da-da-da-daaa, then a lute chord."""
    d = 2.2
    out = np.zeros(int(SR * d))
    for m, st, ln in ((67, 0.0, 0.12), (67, 0.15, 0.12), (67, 0.3, 0.12), (72, 0.45, 0.35), (71, 0.85, 0.15), (72, 1.02, 0.7)):
        n = int(SR * ln)
        f = note(m) * (1 + 0.004 * np.sin(2 * np.pi * 6 * t_of(ln)))
        s = lowpass(tone(f, ln, "saw") + 0.5 * tone(f * 1.004, ln, "saw"), 2600) * env(n, 0.015, None, 0.7)
        out += at(s * 0.6, st, d)
    for k, m in enumerate((48, 55, 60, 64, 67)):
        out += at(pluck(note(m), 1.1, 0.5) * 0.5, 1.02 + k * 0.012, d)
    return out


def main():
    save(sword_clang(), "sword_clang.wav")
    save(arrow_thwip(), "arrow_thwip.wav")
    save(monster_grunt(), "monster_grunt.wav")
    save(smoke_poof(), "smoke_poof.wav")
    save(coin_clink(), "coin_clink.wav")
    save(upgrade_ding(), "upgrade_ding.wav")
    save(boss_war_horn(), "boss_war_horn.wav")
    save(mighty_swing(), "mighty_swing.wav")
    save(hunters_focus_hum(), "hunters_focus_hum.wav")
    save(fire_flask(), "fire_flask.wav")
    save(stone_ward_shimmer(), "stone_ward_shimmer.wav")
    save(away_fanfare(), "away_fanfare.wav")
    save(hit_thwack(), "hit_thwack.wav")


if __name__ == "__main__":
    main()

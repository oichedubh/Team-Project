"""Steve's sounds and music for game 4, Runestack.

Everything here is original and synthesised from scratch with numpy (no
samples), in the same way as make_sounds.py and make_menu_music.py.

Effects (16-bit mono WAV):
  runestack_turn.wav  - a short wooden tick when a stone turns
  runestack_land.wav  - a soft stone "clack" when a stone settles
  runestack_clear.wav - a bright chime when rows clear
  runestack_four.wav  - a bigger rising chime for four rows at once
  runestack_rubble.wav - a low grinding rumble when rubble pushes up

Music (OGG, loops): music_runestack_loop.ogg - a busy, cheerful puzzle tune
in A minor, 4/4 at 132 beats per minute, 16 bars (about 29 s). A marimba-like
lead over plucked harp arpeggios, a round bass and light drums. Written for
this game; not based on any existing melody.

Run from the repository root:
    python3 tools/sound/make_runestack_sounds.py
Output goes to game/assets/sounds/.
"""
import os
import subprocess
import sys
import wave

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from make_sounds import SR, OUT_DIR, env, note, save, lowpass, highpass  # noqa: E402
from make_menu_music import harp, reverb  # noqa: E402

rng = np.random.default_rng(44)


def t_of(dur):
    return np.arange(int(SR * dur)) / SR


def bell(freq, dur, decay=0.5):
    """Glassy chime: a few inharmonic partials that ring and fade."""
    t = t_of(dur)
    out = np.zeros_like(t)
    for ratio, amp, k in ((1, 1, 1), (2.76, 0.4, 1.8), (5.4, 0.2, 3), (8.9, 0.08, 4.5)):
        out += amp * np.sin(2 * np.pi * freq * ratio * t) * np.exp(-t * k / decay)
    return out * np.minimum(1, t / 0.002)


def marimba(freq, dur=0.6):
    """Wooden bar: a sine with a quick-fading overtone four times higher."""
    t = t_of(dur)
    body = np.sin(2 * np.pi * freq * t) * np.exp(-t * 6)
    knock = 0.35 * np.sin(2 * np.pi * freq * 3.98 * t) * np.exp(-t * 30)
    return (body + knock) * np.minimum(1, t / 0.002)


def bass(freq, dur):
    """Round plucked bass: sine plus a little second harmonic, quick fade."""
    t = t_of(dur + 0.05)
    sig = np.sin(2 * np.pi * freq * t) + 0.3 * np.sin(4 * np.pi * freq * t)
    return sig * np.exp(-t * 3.5) * np.minimum(1, t / 0.005) * np.clip((dur + 0.05 - t) / 0.05, 0, 1)


def kick():
    t = t_of(0.25)
    f = 120 * np.exp(-t * 18) + 45
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 14)


def shaker():
    n = int(SR * 0.06)
    return highpass(rng.normal(0, 1, n), 6000) * env(n, 0.003, 0.015)


def snap():
    n = int(SR * 0.12)
    return lowpass(highpass(rng.normal(0, 1, n), 1500), 6000) * env(n, 0.001, 0.03)


# ------------------------------------------------------------------ effects
def runestack_turn():
    d = 0.07
    t = t_of(d)
    tick = np.sin(2 * np.pi * 1900 * t) * np.exp(-t * 90)
    tock = 0.6 * np.sin(2 * np.pi * 1250 * t) * np.exp(-t * 60)
    return tick + tock


def runestack_land():
    d = 0.16
    n = int(SR * d)
    t = t_of(d)
    thump = np.sin(2 * np.pi * np.cumsum(220 * np.exp(-t * 20) + 90) / SR) * np.exp(-t * 30)
    grit = lowpass(rng.normal(0, 1, n), 2500) * env(n, 0.001, 0.02)
    return thump + 0.5 * grit


def runestack_clear():
    total = 0.7
    out = np.zeros(int(SR * total))
    for i, m in enumerate((76, 81, 84)):  # E, A, C: a bright A minor sparkle
        s = int(SR * i * 0.05)
        b = bell(note(m), total - i * 0.05, 0.35)
        b = b[: len(out) - s]
        out[s:s + len(b)] += b * (0.8 + 0.1 * i)
    sweep = highpass(rng.normal(0, 1, len(out)), 3000) * env(len(out), 0.08, 0.12) * 0.15
    return out + sweep


def runestack_four():
    total = 1.3
    out = np.zeros(int(SR * total))
    for i, m in enumerate((69, 72, 76, 81, 84, 88)):  # a rising A minor run
        s = int(SR * i * 0.07)
        b = bell(note(m), total - i * 0.07, 0.5)[: len(out) - s]
        out[s:s + len(b)] += b
    low = bell(note(45), total, 0.8) * 0.6
    return out + low


def runestack_rubble():
    d = 0.45
    n = int(SR * d)
    t = t_of(d)
    rumble = lowpass(rng.normal(0, 1, n), 300) * 4
    grind = lowpass(highpass(rng.normal(0, 1, n), 400), 1500) * (0.5 + 0.5 * np.sin(2 * np.pi * 23 * t))
    thud = np.sin(2 * np.pi * np.cumsum(90 * np.exp(-t * 6) + 40) / SR)
    return (rumble + 0.4 * grind + 0.8 * thud) * env(n, 0.02, 0.15)


# ------------------------------------------------------------------ music
BPM = 132
BEAT = 60 / BPM
BAR = 4 * BEAT
BARS = 16
TOTAL = BARS * BAR
TAIL = 2.0

A3, B3, C4, D4, E4, F4, G4, Gs4 = 57, 59, 60, 62, 64, 65, 67, 68
CHORDS = {
    "Am": (45, [A3, C4, E4]),
    "F": (41, [F4 - 12, A3, C4]),
    "C": (48, [C4, E4, G4]),
    "G": (43, [B3, D4, G4]),
    "E": (40, [Gs4 - 12, B3, E4]),
    "Em": (40, [G4 - 12, B3, E4]),
    "Dm": (50, [D4, F4, A3 + 12]),
}
PROGRESSION = [
    "Am", "F", "C", "G",
    "Am", "F", "E", "E",
    "F", "G", "Em", "Am",
    "Dm", "G", "C", "E",
]

# Lead (marimba): per bar, (midi note, beat in bar, beats long).
A4, B4, C5, D5, E5, F5, G5, Gs5, A5 = 69, 71, 72, 74, 76, 77, 79, 80, 81
MELODY = [
    [(E5, 0, 1), (A4, 1, 0.5), (C5, 1.5, 0.5), (E5, 2, 0.5), (D5, 2.5, 0.5), (C5, 3, 1)],
    [(F5, 0, 1), (E5, 1, 0.5), (D5, 1.5, 0.5), (C5, 2, 1), (A4, 3, 1)],
    [(G5, 0, 1), (E5, 1, 0.5), (G5, 1.5, 0.5), (C5, 2, 0.5), (D5, 2.5, 0.5), (E5, 3, 1)],
    [(D5, 0, 1.5), (B4, 1.5, 0.5), (G5, 2, 1), (D5, 3, 1)],

    [(E5, 0, 1), (A4, 1, 0.5), (C5, 1.5, 0.5), (E5, 2, 0.5), (A5, 2.5, 0.5), (G5, 3, 1)],
    [(F5, 0, 0.5), (G5, 0.5, 0.5), (A5, 1, 1), (F5, 2, 0.5), (E5, 2.5, 0.5), (D5, 3, 1)],
    [(E5, 0, 1.5), (B4, 1.5, 0.5), (Gs5 - 12, 2, 1), (B4, 3, 1)],
    [(E5, 0, 1), (D5, 1, 0.5), (C5, 1.5, 0.5), (B4, 2, 2)],

    [(A4, 0, 0.5), (C5, 0.5, 0.5), (F5, 1, 1), (E5, 2, 0.5), (F5, 2.5, 0.5), (A5, 3, 1)],
    [(G5, 0, 1), (D5, 1, 0.5), (B4, 1.5, 0.5), (D5, 2, 0.5), (G5, 2.5, 0.5), (B4, 3, 1)],
    [(E5, 0, 0.5), (G5, 0.5, 0.5), (B4, 1, 0.5), (E5, 1.5, 0.5), (G5, 2, 1), (E5, 3, 1)],
    [(A5, 0, 1.5), (E5, 1.5, 0.5), (C5, 2, 1), (A4, 3, 1)],

    [(D5, 0, 0.5), (F5, 0.5, 0.5), (A5, 1, 1), (F5, 2, 0.5), (D5, 2.5, 0.5), (A4, 3, 1)],
    [(B4, 0, 0.5), (D5, 0.5, 0.5), (G5, 1, 1), (F5, 2, 0.5), (D5, 2.5, 0.5), (B4, 3, 1)],
    [(C5, 0, 0.5), (E5, 0.5, 0.5), (G5, 1, 0.5), (E5, 1.5, 0.5), (C5, 2, 0.5), (G5, 2.5, 0.5), (E5, 3, 1)],
    [(Gs5, 0, 1), (B4, 1, 0.5), (E5, 1.5, 0.5), (Gs5, 2, 0.5), (B4 + 12, 2.5, 0.5), (Gs5, 3, 1)],
]
assert len(MELODY) == BARS and len(PROGRESSION) == BARS


def make_music():
    length = int(SR * (TOTAL + TAIL))
    left = np.zeros(length)
    right = np.zeros(length)

    def add(sig, start, gain=1.0, pan=0.0):
        s = int(SR * start)
        sig = sig[: length - s] * gain
        left[s:s + len(sig)] += sig * np.cos((pan + 1) * np.pi / 4)
        right[s:s + len(sig)] += sig * np.sin((pan + 1) * np.pi / 4)

    for bar, name in enumerate(PROGRESSION):
        root, tones = CHORDS[name]
        start = bar * BAR
        # Harp arpeggio in eighth notes: up and down the chord.
        pattern = [tones[0], tones[1], tones[2], tones[1] + 12, tones[2], tones[1], tones[0] + 12, tones[2]]
        for i, m in enumerate(pattern):
            add(harp(note(m), 0.9, 0.6), start + i * BEAT / 2, 0.12, -0.4)
        # Bass: root on 1, fifth-ish bounce on the "and" of 2, root on 3.
        add(bass(note(root), BEAT * 1.4), start, 0.5)
        add(bass(note(root + 7), BEAT * 0.45), start + 1.5 * BEAT, 0.35)
        add(bass(note(root), BEAT * 0.9), start + 2 * BEAT, 0.45)
        add(bass(note(root + 12), BEAT * 0.45), start + 3.5 * BEAT, 0.3)
        # Drums: kick on 1 and 3, snap on 2 and 4, shaker on every eighth.
        for b in (0, 2):
            add(kick(), start + b * BEAT, 0.55)
        if bar >= 4:
            for b in (1, 3):
                add(snap(), start + b * BEAT, 0.12, 0.1)
        for i in range(8):
            add(shaker(), start + i * BEAT / 2, 0.06 if i % 2 else 0.035, 0.35)

    for bar, notes in enumerate(MELODY):
        for m, beat, beats in notes:
            add(marimba(note(m), max(0.4, beats * BEAT + 0.2)), bar * BAR + beat * BEAT, 0.3, 0.2)
            # A quieter echo an octave up in the second half, for sparkle.
            if bar >= 8:
                add(marimba(note(m + 12), 0.35), bar * BAR + beat * BEAT + 0.01, 0.07, -0.3)

    left = left * 0.85 + reverb(left, 1.2, seed=3) * 0.3
    right = right * 0.85 + reverb(right, 1.2, seed=4) * 0.3

    # Fold the ringing tail back onto the start so the loop is seamless.
    n = int(SR * TOTAL)
    stereo = np.stack([left, right], axis=1)
    loop = stereo[:n].copy()
    tail = stereo[n:]
    loop[: len(tail)] += tail
    loop = loop / np.max(np.abs(loop)) * 0.7

    wav = os.path.join(OUT_DIR, "music_runestack_loop.wav")
    with wave.open(wav, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((loop * 32767).astype("<i2").tobytes())
    ogg = os.path.join(OUT_DIR, "music_runestack_loop.ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "5", ogg], check=True)
    os.remove(wav)
    print(ogg)


def main():
    save(runestack_turn(), "runestack_turn.wav", 0.6)
    save(runestack_land(), "runestack_land.wav", 0.75)
    save(runestack_clear(), "runestack_clear.wav", 0.8)
    save(runestack_four(), "runestack_four.wav", 0.85)
    save(runestack_rubble(), "runestack_rubble.wav", 0.8)
    if "--effects-only" not in sys.argv:
        make_music()


if __name__ == "__main__":
    main()

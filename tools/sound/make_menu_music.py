"""Steve's menu music for Gatewarden: a gentle, wistful fantasy waltz.

An original tune (written for this game, not based on any existing melody)
for the start menu and title screen. A flute carries the melody over a harp
playing a waltz pattern (bass on beat 1, chord on beats 2 and 3) and soft
strings, with a hall reverb. D minor, turning to F major in the middle,
3/4 time at 84 beats per minute, 32 bars (about 69 s) so it loops cleanly.

Everything is synthesised here: no samples. Saves a WAV, then uses ffmpeg to
make the OGG that Godot loops. Run from the repo root:
    python3 tools/sound/make_menu_music.py
"""
import os
import subprocess
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from make_sounds import SR, OUT_DIR, note  # noqa: E402

try:
    from scipy.signal import lfilter
except ImportError:  # slower fallback without SciPy
    lfilter = None
    from make_sounds import lowpass  # noqa: E402,F811

BPM = 84
BEAT = 60 / BPM
BAR = 3 * BEAT
BARS = 32
TOTAL = BARS * BAR
TAIL = 4.0  # seconds of ringing and reverb, folded back onto the start
rng = np.random.default_rng(9)

if lfilter is not None:
    def lowpass(x, cutoff):
        """One-pole low-pass filter (same as make_sounds.lowpass, but fast)."""
        a = 1 - np.exp(-2 * np.pi * cutoff / SR)
        return lfilter([a], [1, a - 1], x)

# --- Chords, one per bar: (root, chord tones). MIDI numbers, middle C = 60.
D, E, F, G, A, Bb, C, Cs = 62, 64, 65, 67, 69, 70, 72, 61
CHORDS = {
    "Dm": (D - 24, [D, F, A]),
    "Bb": (Bb - 36, [D, F, Bb - 12]),
    "F": (F - 24, [F, A, C]),
    "C": (C - 36, [E, G, C]),
    "C/E": (E - 24, [E, G, C]),
    "Gm": (G - 24, [D, G, Bb - 12]),
    "A": (A - 36, [E, A, Cs + 12]),
    "Am": (A - 36, [E, A, C]),
}
PROGRESSION = [
    # A: wistful, in D minor
    "Dm", "Bb", "F", "C", "Dm", "Bb", "Gm", "A",
    # A again, ending home on D minor
    "Dm", "Bb", "F", "C", "Bb", "Gm", "A", "Dm",
    # B: brighter, leaning to F major
    "F", "C/E", "Dm", "Am", "Bb", "F", "Gm", "C",
    # B again, rising, then a turn back to the start
    "F", "C", "Dm", "Bb", "Gm", "A", "Dm", "A",
]

# --- Melody (flute): one list per bar of (midi note, beat in bar, beats long).
D5, E5, F5, G5, A5, Bb5, C6, D6 = 74, 76, 77, 79, 81, 82, 84, 86
A4, Bb4, C5, Cs5, G4, E4 = 69, 70, 72, 73, 67, 64
MELODY = [
    [(A4, 0, 2), (D5, 2, 1)],
    [(F5, 0, 1.5), (E5, 1.5, 0.5), (D5, 2, 1)],
    [(C5, 0, 2), (A4, 2, 1)],
    [(G4, 0, 3)],
    [(A4, 0, 1), (D5, 1, 1), (F5, 2, 1)],
    [(A5, 0, 2), (G5, 2, 0.5), (F5, 2.5, 0.5)],
    [(G5, 0, 1.5), (F5, 1.5, 0.5), (D5, 2, 1)],
    [(E5, 0, 1), (Cs5, 1, 2)],

    [(A4, 0, 2), (D5, 2, 1)],
    [(F5, 0, 1.5), (G5, 1.5, 0.5), (F5, 2, 1)],
    [(A5, 0, 2), (C6, 2, 1)],
    [(G5, 0, 3)],
    [(F5, 0, 1.5), (E5, 1.5, 0.5), (D5, 2, 1)],
    [(Bb4, 0, 1), (D5, 1, 1), (G5, 2, 1)],
    [(F5, 0, 1), (E5, 1, 1), (Cs5, 2, 1)],
    [(D5, 0, 3)],

    [(C5, 0, 1), (F5, 1, 1), (A5, 2, 1)],
    [(G5, 0, 2), (E5, 2, 1)],
    [(F5, 0, 1.5), (E5, 1.5, 0.5), (D5, 2, 1)],
    [(E5, 0, 3)],
    [(D5, 0, 1), (F5, 1, 1), (Bb5, 2, 1)],
    [(A5, 0, 2), (F5, 2, 1)],
    [(G5, 0, 1), (A5, 1, 0.5), (Bb5, 1.5, 0.5), (A5, 2, 0.5), (G5, 2.5, 0.5)],
    [(E5, 0, 3)],

    [(C6, 0, 2), (A5, 2, 1)],
    [(G5, 0, 1.5), (F5, 1.5, 0.5), (E5, 2, 1)],
    [(F5, 0, 1), (A5, 1, 1), (D6, 2, 1)],
    [(D6, 0, 1.5), (C6, 1.5, 0.5), (Bb5, 2, 1)],
    [(Bb5, 0, 1), (A5, 1, 1), (G5, 2, 1)],
    [(E5, 0, 1.5), (F5, 1.5, 0.5), (E5, 2, 1)],
    [(D5, 0, 3)],
    [(Cs5, 1, 1), (E5, 2, 1)],
]
assert len(MELODY) == BARS and len(PROGRESSION) == BARS


# --- Instruments. Each returns a mono signal.

def harp(freq, dur=2.5, bright=1.0):
    """Plucked harp string: decaying harmonics, the high ones fading faster."""
    t = np.arange(int(SR * dur)) / SR
    out = np.zeros_like(t)
    for k in range(1, 9):
        f = freq * k * (1 + 0.0004 * k * k)  # a touch of string stiffness
        if f > SR / 2.2:
            break
        amp = bright ** (k - 1) / k ** 1.4
        decay = 1.2 + 1.1 * k * (freq / 440) ** 0.4
        out += amp * np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28)) * np.exp(-decay * t)
    attack = np.minimum(1, t / 0.004)
    return out * attack


def flute(freq, dur):
    """Breathy flute: soft harmonics, gentle vibrato that grows in, breath noise."""
    n = int(SR * (dur + 0.25))
    t = np.arange(n) / SR
    vib_depth = 0.006 * np.minimum(1, np.maximum(0, t - 0.25) / 0.4)
    phase = 2 * np.pi * np.cumsum(freq * (1 + vib_depth * np.sin(2 * np.pi * 5.0 * t))) / SR
    tone = np.sin(phase) + 0.22 * np.sin(2 * phase) + 0.06 * np.sin(3 * phase)
    breath = lowpass(rng.normal(0, 1, n), 3500) - lowpass(rng.normal(0, 1, n), 900)
    sig = tone + 0.05 * breath * (1 + np.sin(phase))
    attack = np.minimum(1, t / 0.07)
    release = np.clip((dur + 0.25 - t) / 0.25, 0, 1)
    swell = 0.85 + 0.15 * np.minimum(1, t / max(dur, 0.3))
    return sig * attack * release * swell


def strings(freqs, dur):
    """Soft string section: detuned saws, filtered, with slow swell and fade."""
    n = int(SR * (dur + 0.8))
    t = np.arange(n) / SR
    out = np.zeros(n)
    for f in freqs:
        for detune in (-0.004, 0.0, 0.0045):
            ph = rng.uniform(0, 1)
            out += 2 * ((f * (1 + detune) * t + ph) % 1) - 1
    out = lowpass(lowpass(out, 1400), 1400) / (3 * len(freqs))
    attack = np.minimum(1, t / 0.6)
    release = np.clip((dur + 0.8 - t) / 0.8, 0, 1)
    return out * attack * release


def reverb(x, seconds=2.4, seed=0):
    """Hall reverb: convolve with a decaying, darkening noise burst."""
    r = np.random.default_rng(seed)
    n = int(SR * seconds)
    t = np.arange(n) / SR
    ir = r.normal(0, 1, n) * np.exp(-3.0 * t / seconds * 2.3)
    ir = lowpass(ir, 5000) * 0.6 + lowpass(ir, 1500) * 0.4
    ir[: int(SR * 0.02)] = 0  # short gap before the reflections
    ir /= np.sqrt(np.sum(ir ** 2))
    size = 1 << int(np.ceil(np.log2(len(x) + n)))
    wet = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(ir, size), size)
    return wet[: len(x)]


def main():
    length = int(SR * (TOTAL + TAIL))
    left = np.zeros(length)
    right = np.zeros(length)

    def add(sig, start, gain=1.0, pan=0.0):
        """pan: -1 left, 0 centre, 1 right."""
        s = int(SR * start)
        sig = sig[: length - s] * gain
        left[s:s + len(sig)] += sig * np.cos((pan + 1) * np.pi / 4)
        right[s:s + len(sig)] += sig * np.sin((pan + 1) * np.pi / 4)

    for bar, name in enumerate(PROGRESSION):
        root, tones = CHORDS[name]
        start = bar * BAR
        in_b = 16 <= bar < 32
        # Harp waltz: deep bass note on 1, chord on 2 and 3.
        add(harp(note(root), 3.0, 0.55), start, 0.55, -0.35)
        add(harp(note(root + 12), 2.0, 0.5), start, 0.25, -0.35)
        for beat in (1, 2):
            for i, m in enumerate(tones):
                add(harp(note(m), 1.6, 0.6), start + beat * BEAT + i * 0.012, 0.16, -0.25)
        # In the B section the harp adds a rising arpeggio in eighth notes.
        if in_b:
            arp = [tones[0] + 12, tones[1] + 12, tones[2] + 12, tones[1] + 24, tones[2] + 12, tones[1] + 12]
            for i, m in enumerate(arp):
                add(harp(note(m), 1.4, 0.7), start + i * BEAT / 2, 0.09, 0.4)
        # Strings hold the chord, quietly at first, fuller in the B section.
        sgain = 0.16 if bar < 8 else (0.22 if bar < 16 else 0.3)
        add(strings([note(root + 12)] + [note(m - 12) for m in tones], BAR), start, sgain, 0.0)

    # Harp run up into the loop point, in the last bar (under the A chord).
    run = [57, 61, 64, 69, 73, 76]
    for i, m in enumerate(run):
        add(harp(note(m), 1.5, 0.8), (BARS - 1) * BAR + BEAT + i * BEAT / 3, 0.13, 0.3)

    # Flute melody. The first 8 bars are a little softer, so the loop opens gently.
    for bar, notes in enumerate(MELODY):
        for m, beat, beats in notes:
            gain = 0.2 if bar < 8 else 0.26
            add(flute(note(m), beats * BEAT * 0.97), bar * BAR + beat * BEAT, gain, 0.15)
        # In the last 8 bars, strings echo the melody an octave lower.
        if bar >= 24:
            for m, beat, beats in notes:
                add(strings([note(m - 12)], beats * BEAT * 0.9), bar * BAR + beat * BEAT, 0.12, -0.1)

    # Hall reverb, a different one per side for width.
    left = left * 0.75 + reverb(left, seed=1) * 0.5
    right = right * 0.75 + reverb(right, seed=2) * 0.5

    # Fold the ringing tail back onto the start so the loop is seamless.
    n = int(SR * TOTAL)
    stereo = np.stack([left, right], axis=1)
    loop = stereo[:n].copy()
    tail = stereo[n:]
    loop[: len(tail)] += tail
    loop = loop / np.max(np.abs(loop)) * 0.7

    import wave
    wav = os.path.join(OUT_DIR, "music_menu_loop.wav")
    with wave.open(wav, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((loop * 32767).astype("<i2").tobytes())
    ogg = os.path.join(OUT_DIR, "music_menu_loop.ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "5", ogg], check=True)
    os.remove(wav)
    print(ogg)


if __name__ == "__main__":
    main()

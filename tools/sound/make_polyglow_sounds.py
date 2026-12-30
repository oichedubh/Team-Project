"""Steve's sounds and music for game 6, Polyglow.

Everything here is original and synthesised from scratch with numpy (no
samples), with the same helpers as The Tower's and Runestack's sounds.

Effects (16-bit mono WAV):
  polyglow_swap.wav        - a quick soft slide when two pieces swap
  polyglow_nope.wav        - two dull low notes when a swap matches nothing
  polyglow_pop_1 to 5.wav  - a glassy chord when pieces burst, one step higher
                             for each match in a chain
  polyglow_blast.wav       - a sweep and thump when a Beam or Nova goes off
  polyglow_prism.wav       - a shimmering run when a Prism goes off

Music (OGG, loops): music_polyglow_loop.ogg - a bright, unhurried synth tune
in E minor, 4/4 at 112 beats per minute, 16 bars (about 34 s): a rolling
arpeggio, warm chords, a round bass, light drums and a bell melody. Written
for this game; not based on any existing melody.

Run from the repository root:
    python3 tools/sound/make_polyglow_sounds.py
Output goes to game/assets/sounds/.
"""
import os
import subprocess
import sys
import wave

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from make_sounds import SR, OUT_DIR, env, note, save, lowpass, highpass  # noqa: E402
from make_menu_music import reverb  # noqa: E402
from make_runestack_sounds import bell, kick, shaker, snap, t_of  # noqa: E402
from make_tower_sounds import pulse, sweep, warm  # noqa: E402

rng = np.random.default_rng(66)


def layer(total, parts):
    """Adds up (signal, start in seconds, loudness) into one sound."""
    out = np.zeros(int(SR * total))
    for sig, start, gain in parts:
        s = int(SR * start)
        sig = sig[: len(out) - s]
        out[s:s + len(sig)] += sig * gain
    return out


def swap():
    t = t_of(0.12)
    return sweep(420, 760, 0.12, 30) * np.sin(np.pi * t / 0.12) ** 2


def nope():
    low = [sweep(f, f * 0.94, 0.12, 10) * np.exp(-t_of(0.12) * 22) for f in (190, 150)]
    return layer(0.26, [(low[0], 0, 1), (low[1], 0.1, 1)])


def pop(step):
    # Up an E minor pentatonic scale, a step for each match in the chain.
    root = (64, 67, 69, 71, 74)[step]
    parts = [(bell(note(root + up), 0.45, 0.16), i * 0.025, 0.8 - 0.15 * i) for i, up in enumerate((0, 7, 12))]
    crackle = highpass(rng.normal(0, 1, int(SR * 0.08)), 3500) * env(int(SR * 0.08), 0.001, 0.02)
    return layer(0.45, parts + [(crackle, 0, 0.2)])


def blast():
    t = t_of(0.4)
    n = len(t)
    air = highpass(lowpass(rng.normal(0, 1, n), 5000 * np.exp(-t * 7) + 300), 200)
    return sweep(900, 70, 0.4, 14) * np.exp(-t * 9) + 1.2 * air * env(n, 0.004, 0.1)


def prism():
    notes = (64, 67, 71, 74, 76, 79, 83, 88)
    return layer(1.1, [(bell(note(m), 0.7, 0.3), i * 0.045, 0.6) for i, m in enumerate(notes)] + [(blast(), 0, 0.35)])


BEAT = 60 / 112
BAR = 4 * BEAT
BARS = 16
TAIL = 3.0
CHORDS = {  # bass note, then the chord
    "Em": (40, (59, 64, 67)), "C": (36, (60, 64, 67)), "G": (43, (59, 62, 67)), "D": (38, (57, 62, 66)),
    "Am": (45, (57, 60, 64)), "Bm": (35, (59, 62, 66)),
}
PROGRESSION = ["Em", "C", "G", "D", "Em", "C", "Am", "D", "C", "D", "Bm", "Em", "Am", "C", "D", "D"]
# Bell melody: per bar, (midi note, beat in the bar).
MELODY = [
    [], [], [(79, 0), (78, 2.5)], [(74, 1)],
    [(76, 0), (79, 1.5), (83, 3)], [(84, 1), (83, 2.5)], [(81, 0.5), (76, 2)], [(78, 0), (81, 2.5)],
    [(79, 0), (84, 1.5)], [(81, 0), (78, 1.5), (74, 3)], [(78, 1), (83, 2.5)], [(79, 0), (76, 2)],
    [(84, 0), (81, 1.5), (76, 3)], [(79, 1), (76, 2.5)], [(78, 0), (74, 1.5), (81, 3)], [(78, 1.5)],
]
assert len(MELODY) == BARS and len(PROGRESSION) == BARS


def make_music():
    n = int(SR * BARS * BAR)
    length = n + int(SR * TAIL)
    left, right = np.zeros(length), np.zeros(length)

    def add(sig, start, gain, pan=0.0):
        s = int(SR * start)
        sig = sig[: length - s] * gain
        left[s:s + len(sig)] += sig * np.cos((pan + 1) * np.pi / 4)
        right[s:s + len(sig)] += sig * np.sin((pan + 1) * np.pi / 4)

    for bar, name in enumerate(PROGRESSION):
        root, tones = CHORDS[name]
        start = bar * BAR
        for i, m in enumerate(tones):
            add(warm(note(m), BAR + 0.6), start, 0.05, (i - 1) * 0.5)
        for i in range(16):  # the rolling arpeggio, wandering side to side
            m = tones[(0, 1, 2, 1, 2, 0, 1, 2)[i % 8]] + (12 if i % 8 in (3, 5, 7) else 0)
            add(pulse(note(m), 0.22), start + i * BEAT / 4, 0.1 if i % 4 else 0.14, 0.5 * np.sin(i * np.pi / 8))
        for beat, up in ((0, 0), (1.5, 0), (2, 12), (3, 7)):
            add(pulse(note(root + up), 0.4), start + beat * BEAT, 0.32)
        if bar >= 2:
            add(kick(), start, 0.4)
            add(kick(), start + 2 * BEAT, 0.36)
            for i in range(1, 8, 2):
                add(shaker(), start + i * BEAT / 2, 0.035, 0.4)
        if bar >= 4:
            for b in (1, 3):
                add(snap(), start + b * BEAT, 0.08, 0.1)
        for m, beat in MELODY[bar]:
            add(bell(note(m), 1.6, 0.5), start + beat * BEAT, 0.1, -0.25)

    left = left * 0.85 + reverb(left, 1.6, seed=7) * 0.35
    right = right * 0.85 + reverb(right, 1.6, seed=8) * 0.35
    # Fold the ringing tail back onto the start so the loop is seamless.
    stereo = np.stack([left[:length], right[:length]], axis=1)
    loop = stereo[:n].copy()
    loop[: length - n] += stereo[n:]
    loop = loop / np.max(np.abs(loop)) * 0.7

    wav = os.path.join(OUT_DIR, "music_polyglow_loop.wav")
    with wave.open(wav, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((loop * 32767).astype("<i2").tobytes())
    ogg = os.path.join(OUT_DIR, "music_polyglow_loop.ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "5", ogg], check=True)
    os.remove(wav)
    print(ogg)


def main():
    save(swap(), "polyglow_swap.wav", 0.35)
    save(nope(), "polyglow_nope.wav", 0.4)
    for step in range(5):
        save(pop(step), f"polyglow_pop_{step + 1}.wav", 0.5)
    save(blast(), "polyglow_blast.wav", 0.6)
    save(prism(), "polyglow_prism.wav", 0.6)
    make_music()


if __name__ == "__main__":
    main()

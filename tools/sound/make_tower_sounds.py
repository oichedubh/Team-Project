"""Steve's sounds and music for game 5, The Tower.

Everything here is original and synthesised from scratch with numpy (no
samples), in the same way as make_sounds.py and make_runestack_sounds.py.

Effects (16-bit mono WAV), kept quiet because they play often:
  tower_shot.wav - a soft, short zap when the tower shoots
  tower_pop.wav  - a bubbly pop when an enemy bursts
  tower_hurt.wav - a low thud when the tower is hit

Music (OGG, loops): music_tower_loop.ogg - a calm, slightly tense space tune
in D minor, 4/4 at 100 beats per minute, 16 bars (about 38 s): slow warm
chords, a pulsing bass and a sparse bell melody. Written for this game; not
based on any existing melody.

Run from the repository root:
    python3 tools/sound/make_tower_sounds.py
Output goes to game/assets/sounds/.
"""
import os
import subprocess
import sys
import wave

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from make_sounds import SR, OUT_DIR, env, note, save, lowpass  # noqa: E402
from make_menu_music import reverb  # noqa: E402
from make_runestack_sounds import bell, kick, shaker, t_of  # noqa: E402

rng = np.random.default_rng(55)


def sweep(start, end, dur, rate):
    t = t_of(dur)
    return np.sin(2 * np.pi * np.cumsum(end + (start - end) * np.exp(-t * rate)) / SR)


def tower_shot():
    t = t_of(0.09)
    return sweep(1500, 500, 0.09, 40) * np.exp(-t * 45)


def tower_pop():
    t = t_of(0.14)
    n = len(t)
    return sweep(240, 760, 0.14, 25) * np.exp(-t * 28) + 0.3 * lowpass(rng.normal(0, 1, n), 3000) * env(n, 0.001, 0.02)


def tower_hurt():
    t = t_of(0.28)
    n = len(t)
    return sweep(190, 60, 0.28, 18) * np.exp(-t * 14) + 0.5 * lowpass(rng.normal(0, 1, n), 700) * env(n, 0.001, 0.05)


BEAT = 60 / 100
BAR = 4 * BEAT
BARS = 16
TAIL = 3.0
CHORDS = {  # bass note, then the chord
    "Dm": (38, (62, 65, 69)), "Bb": (34, (58, 62, 65)), "F": (41, (60, 65, 69)),
    "C": (36, (60, 64, 67)), "Gm": (43, (58, 62, 67)), "A": (33, (57, 61, 64)),
}
PROGRESSION = ["Dm", "Dm", "Bb", "F", "Gm", "Dm", "C", "A", "Bb", "C", "F", "Dm", "Gm", "Bb", "A", "A"]
# Bell melody: per bar, (midi note, beat in the bar).
MELODY = [
    [(81, 0), (77, 1.5), (76, 3)], [(74, 0)], [(77, 0.5), (74, 2)], [(72, 0), (77, 2.5)],
    [(79, 0), (77, 1.5), (74, 3)], [(81, 1)], [(79, 0), (76, 2)], [(73, 0), (76, 1), (81, 2.5)],
    [(82, 0), (81, 1.5), (77, 3)], [(79, 0), (84, 2)], [(81, 0.5), (77, 2)], [(74, 0), (76, 1), (77, 2)],
    [(79, 0), (82, 1.5), (79, 3)], [(77, 0), (74, 2)], [(76, 0), (73, 1.5), (69, 3)], [(73, 1), (76, 2)],
]
assert len(MELODY) == BARS and len(PROGRESSION) == BARS


def warm(freq, dur):
    """Soft held note: two slightly detuned stacks of quiet harmonics."""
    t = t_of(dur)
    out = sum(np.sin(2 * np.pi * freq * d * k * t) / k ** 2 for d in (0.997, 1.003) for k in (1, 2, 3, 4))
    return out * np.minimum(1, t / 0.5) * np.clip((dur - t) / 0.7, 0, 1)


def pulse(freq, dur=0.28):
    t = t_of(dur)
    return (np.sin(2 * np.pi * freq * t) + 0.4 * np.sin(4 * np.pi * freq * t)) * np.exp(-t * 9) * np.minimum(1, t / 0.004)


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
            add(warm(note(m), BAR + 0.6), start, 0.07, (i - 1) * 0.5)
        for i in range(8):
            add(pulse(note(root + (12 if i % 4 == 3 else 0))), start + i * BEAT / 2, 0.3 if i % 2 == 0 else 0.2)
        if bar >= 4:
            add(kick(), start, 0.35)
            add(kick(), start + 2 * BEAT, 0.3)
            for i in range(1, 8, 2):
                add(shaker(), start + i * BEAT / 2, 0.03, 0.4)
        for m, beat in MELODY[bar]:
            add(bell(note(m), 1.6, 0.6), start + beat * BEAT, 0.11, -0.25)

    left = left * 0.8 + reverb(left, 1.8, seed=5) * 0.4
    right = right * 0.8 + reverb(right, 1.8, seed=6) * 0.4
    # Fold the ringing tail back onto the start so the loop is seamless.
    stereo = np.stack([left[:length], right[:length]], axis=1)
    loop = stereo[:n].copy()
    loop[: length - n] += stereo[n:]
    loop = loop / np.max(np.abs(loop)) * 0.7

    wav = os.path.join(OUT_DIR, "music_tower_loop.wav")
    with wave.open(wav, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((loop * 32767).astype("<i2").tobytes())
    ogg = os.path.join(OUT_DIR, "music_tower_loop.ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "5", ogg], check=True)
    os.remove(wav)
    print(ogg)


def main():
    save(tower_shot(), "tower_shot.wav", 0.16)
    save(tower_pop(), "tower_pop.wav", 0.3)
    save(tower_hurt(), "tower_hurt.wav", 0.5)
    make_music()


if __name__ == "__main__":
    main()

"""Steve's music loop for Gatewarden: a cheerful medieval tune.

Plucked lute melody, a soft drone and a tabor (hand drum), in D Dorian at
120 beats per minute, 8 bars long so it loops cleanly. Saves a WAV, then
uses ffmpeg to make the OGG that Godot loops. Run from the repo root:
    python3 tools/sound/make_music.py
"""
import os
import subprocess
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from make_sounds import SR, OUT_DIR, at, env, lowpass, noise, note, pluck, save, tone  # noqa: E402

BPM = 120
BEAT = 60 / BPM
BARS = 8
TOTAL = BARS * 4 * BEAT

# melody: (midi note, start beat, length in beats); D Dorian
D, E, F, G, A, B, C = 62, 64, 65, 67, 69, 71, 72
MELODY = [
    (A, 0, 1), (D + 12, 1, 1), (C, 2, 0.5), (B, 2.5, 0.5), (A, 3, 1),
    (G, 4, 1), (A, 5, 0.5), (G, 5.5, 0.5), (F, 6, 1), (E, 7, 1),
    (D, 8, 1), (F, 9, 1), (A, 10, 1), (C, 11, 1),
    (B, 12, 1.5), (A, 13.5, 0.5), (G, 14, 2),
    (A, 16, 1), (D + 12, 17, 1), (C, 18, 0.5), (B, 18.5, 0.5), (A, 19, 1),
    (G, 20, 1), (B, 21, 1), (C, 22, 0.5), (B, 22.5, 0.5), (A, 23, 1),
    (G, 24, 0.5), (F, 24.5, 0.5), (E, 25, 1), (F, 26, 1), (G, 27, 1),
    (E, 28, 1.5), (C - 12 + 12, 29.5, 0.5), (D, 30, 2),
]
# bass roots per bar
ROOTS = [D - 12, C - 24, D - 12, G - 24, D - 12, G - 24, C - 24, D - 12]


def main():
    n = int(SR * TOTAL)
    out = np.zeros(n)
    tail = np.zeros(int(SR * 2))
    full = np.concatenate([out, tail])

    def add(sig, start):
        s = int(SR * start)
        full[s:s + len(sig)] += sig[: len(full) - s]

    for m, b, ln in MELODY:
        add(pluck(note(m), ln * BEAT + 0.4, 0.75) * 0.8, b * BEAT)
    for bar, r in enumerate(ROOTS):
        for beat in (0, 2):
            add(pluck(note(r), 2 * BEAT + 0.3, 0.3) * 0.6, (bar * 4 + beat) * BEAT)
            add(pluck(note(r + 7), BEAT, 0.4) * 0.25, (bar * 4 + beat + 1) * BEAT)
    # drone on D and A
    t = np.arange(len(full)) / SR
    drone = (tone(note(D - 24), len(full) / SR, "saw") + tone(note(A - 24), len(full) / SR, "saw"))
    drone = lowpass(drone, 500) * (0.07 + 0.01 * np.sin(2 * np.pi * 0.25 * t))
    full += drone
    # tabor: boom on 1 and 3, tap on the off-beats
    boom = lowpass(noise(0.2), 180) * env(int(SR * 0.2), 0.001, 0.06) * 2.0
    tap = lowpass(noise(0.06), 2500) * env(int(SR * 0.06), 0.001, 0.015) * 0.5
    for b in range(BARS * 4):
        add(boom if b % 2 == 0 else tap * 1.4, b * BEAT)
        add(tap, (b + 0.5) * BEAT)

    # fold the ringing tail back onto the start so the loop is seamless
    loop = full[:n].copy()
    loop[: len(tail)] += full[n:]
    wav = os.path.join(OUT_DIR, "music_village_loop.wav")
    save(loop, "music_village_loop.wav", peak=0.7)
    ogg = os.path.join(OUT_DIR, "music_village_loop.ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "5", ogg], check=True)
    os.remove(wav)
    print(ogg)


if __name__ == "__main__":
    main()

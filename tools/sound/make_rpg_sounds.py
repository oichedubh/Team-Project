"""Music for game 7, Lanternmoor. All synthesised, no samples, both tunes original.

- music_rpg_town_loop.ogg: a gentle walking tune in G major for harp, flute and
  strings (88 beats a minute, 16 bars).
- music_rpg_battle_loop.ogg: a driving tune in D minor with drums (144 beats a
  minute, 16 bars).

Run from the repository root:
    python3 tools/sound/make_rpg_sounds.py
"""
import os
import subprocess
import sys
import wave

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from make_sounds import SR, OUT_DIR, note  # noqa: E402
from make_menu_music import flute, harp, reverb, strings  # noqa: E402
from make_runestack_sounds import bass, kick, shaker, snap  # noqa: E402

CHORDS = {
    "G": (43, (55, 59, 62)), "C": (48, (55, 60, 64)), "D": (50, (54, 57, 62)), "Em": (40, (55, 59, 64)), "Am": (45, (57, 60, 64)), "Bm": (47, (54, 59, 62)),
    "Dm": (38, (57, 62, 65)), "Bb": (46, (58, 62, 65)), "F": (41, (57, 60, 65)), "Gm": (43, (58, 62, 67)), "A": (45, (57, 61, 64)), "Cm": (48, (55, 60, 63)),
}
# Each bar: (note, beats). 0 is a rest.
TOWN_CHORDS = "G Em C D G Bm C D Em C G D Am Em C D".split()
TOWN = [
    [(74, 1), (71, .5), (74, .5), (79, 2)], [(78, 1), (76, .5), (74, .5), (71, 2)], [(72, 1), (76, 1), (74, .5), (72, .5), (71, 1)], [(69, 3), (0, 1)],
    [(74, 1), (71, .5), (74, .5), (79, 1), (81, 1)], [(83, 1.5), (81, .5), (78, 2)], [(79, 1), (76, 1), (72, 1), (76, 1)], [(74, 3), (0, 1)],
    [(83, 1.5), (81, .5), (79, 1), (76, 1)], [(79, 1.5), (76, .5), (72, 2)], [(74, 1), (79, 1), (78, .5), (79, .5), (83, 1)], [(81, 3), (0, 1)],
    [(72, 1), (76, 1), (81, 1.5), (79, .5)], [(79, 1), (78, .5), (76, .5), (71, 2)], [(76, 1), (74, .5), (72, .5), (71, 1), (67, 1)], [(69, 2), (66, 1), (69, 1)],
]
BATTLE_CHORDS = "Dm Dm Bb A Dm Dm Gm A F C Gm A Bb Gm A A".split()
BATTLE = [
    [(74, .5), (74, .5), (77, .5), (76, .5), (74, 1), (69, 1)], [(74, .5), (76, .5), (77, .5), (79, .5), (81, 2)], [(82, 1), (81, .5), (79, .5), (77, 1), (74, 1)], [(76, 1.5), (73, .5), (69, 2)],
    [(74, .5), (74, .5), (77, .5), (76, .5), (74, 1), (81, 1)], [(86, 1.5), (84, .5), (81, 2)], [(82, .5), (81, .5), (79, 1), (82, .5), (81, .5), (79, 1)], [(81, 3), (0, 1)],
    [(84, 1.5), (81, .5), (77, 1), (81, 1)], [(79, 1.5), (76, .5), (72, 2)], [(74, 1), (79, 1), (82, 1), (79, 1)], [(81, 1), (76, 1), (73, 2)],
    [(82, 1), (77, .5), (82, .5), (86, 2)], [(82, 1), (79, .5), (82, .5), (86, 1), (87, 1)], [(85, 1), (81, 1), (76, 1), (81, 1)], [(73, .5), (76, .5), (81, .5), (76, .5), (85, 2)],
]


class Track:
    def __init__(self, bpm, bars):
        self.beat = 60 / bpm
        self.total = int(SR * bars * 4 * self.beat)
        self.sides = np.zeros((2, self.total + SR * 4))

    def add(self, sound, beat, gain, pan=0.0):
        start = int(SR * beat * self.beat)
        sound = np.asarray(sound)[: self.sides.shape[1] - start] * gain
        self.sides[0, start:start + len(sound)] += sound * np.cos((pan + 1) * np.pi / 4)
        self.sides[1, start:start + len(sound)] += sound * np.sin((pan + 1) * np.pi / 4)

    def save(self, name, wet):
        out = np.stack([side + reverb(side, seed=i + 1) * wet for i, side in enumerate(self.sides)], axis=1)
        loop = out[: self.total].copy()
        tail = out[self.total:]
        loop[: len(tail)] += tail  # the ringing end folds onto the start, so it loops
        loop = loop / np.max(np.abs(loop)) * 0.72
        path = os.path.join(OUT_DIR, name)
        with wave.open(path + ".wav", "wb") as w:
            w.setnchannels(2)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes((loop * 32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", path + ".wav", "-c:a", "libvorbis", "-q:a", "4", path + ".ogg"], check=True)
        os.remove(path + ".wav")
        print(path + ".ogg", round(self.total / SR, 1), "s")


def tune(track, bars, play):
    for bar, notes in enumerate(bars):
        beat = bar * 4
        for pitch, beats in notes:
            if pitch:
                play(track, pitch, beat, beats, bar)
            beat += beats


def town():
    t = Track(88, 16)
    for bar, name in enumerate(TOWN_CHORDS):
        root, notes = CHORDS[name]
        start = bar * 4
        t.add(harp(note(root), 3, 0.5), start, 0.5, -0.3)
        t.add(harp(note(root + 7), 2, 0.5), start + 2, 0.25, -0.3)
        for i, step in enumerate((0, 1, 2, 1, 0, 1, 2, 1)):
            t.add(harp(note(notes[step] + (12 if i == 6 else 0)), 1.5, 0.6), start + i / 2, 0.16, -0.15)
        t.add(strings([note(n) for n in notes], 4 * t.beat), start, 0.14 if bar < 8 else 0.24)

    def lead(track, pitch, beat, beats, bar):
        track.add(flute(note(pitch), beats * track.beat * 0.95), beat, 0.22, 0.2)
        if bar >= 8:
            track.add(harp(note(pitch - 12), 1.6, 0.7), beat, 0.12, 0.4)
    tune(t, TOWN, lead)
    t.save("music_rpg_town_loop", 0.45)


def battle():
    t = Track(144, 16)
    for bar, name in enumerate(BATTLE_CHORDS):
        root, notes = CHORDS[name]
        start = bar * 4
        for i in range(8):
            t.add(bass(note(root + (12 if i % 4 == 3 else 0)), 0.22), start + i / 2, 0.42)
            t.add(harp(note(notes[i % 3] + 12), 0.6, 0.8), start + i / 2, 0.1, 0.35)
            t.add(shaker(), start + i / 2, 0.1 if i % 2 else 0.05, 0.3)
        t.add(strings([note(n) for n in notes], 3.6 * t.beat), start, 0.26, -0.1)
        for beat in (0, 1.5, 2):
            t.add(kick(), start + beat, 0.6)
        for beat in (1, 3) if bar % 4 != 3 else (1, 2.5, 3, 3.5):
            t.add(snap(), start + beat, 0.3, -0.1)

    def lead(track, pitch, beat, beats, bar):
        length = beats * track.beat * 0.85
        track.add(strings([note(pitch), note(pitch - 12)], length), beat, 0.5, 0.1)
        track.add(flute(note(pitch), length), beat, 0.13, 0.25)
        track.add(harp(note(pitch), 0.8, 0.9), beat, 0.2, -0.2)
    tune(t, BATTLE, lead)
    t.save("music_rpg_battle_loop", 0.25)


if __name__ == "__main__":
    town()
    battle()

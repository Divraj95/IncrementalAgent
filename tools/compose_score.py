"""Rebuild Clover Downs' original score and effects using Python 3 and ffmpeg.

Run python3 tools/compose_score.py from any working directory. Playback uses
the checked-in audio, so neither Python nor ffmpeg is required to play.
Pitches below are MIDI note numbers (60 is middle C). Times in the score are
eighth notes. The score is in 3/4 and loops after its last turnaround.
"""

from array import array
from math import exp, pi, sin
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
import wave

RATE = 24000
EIGHTH = 60 / 108 / 2
OUT = Path(__file__).resolve().parents[1] / "art" / "audio"

# One bar per row: bass, mandolin chord, melody (eighth-note offset, note, length).
THEME = [
    (50, (62, 66, 69), [(1, 69, 1), (2, 71, 1), (3, 74, 2)]),
    (55, (62, 67, 71), [(0, 71, 3), (4, 67, 1)]),
    (52, (64, 67, 71), [(0, 64, 2), (2, 66, 1), (3, 67, 2)]),
    (45, (61, 64, 69), [(0, 69, 3)]),
    (50, (62, 66, 69), [(1, 69, 1), (2, 71, 1), (3, 74, 2)]),
    (47, (62, 66, 71), [(0, 78, 2), (2, 76, 1), (4, 74, 1)]),
    (55, (62, 67, 71), [(0, 71, 3), (4, 69, 1)]),
    (45, (61, 64, 67), [(0, 69, 2), (3, 73, 1), (4, 76, 1)]),
    (47, (62, 66, 71), [(0, 78, 2), (3, 76, 2)]),
    (54, (61, 66, 69), [(0, 73, 3), (4, 69, 1)]),
    (55, (62, 67, 71), [(0, 71, 2), (2, 74, 1), (3, 79, 2)]),
    (50, (62, 66, 69), [(0, 78, 4)]),
    (52, (64, 67, 71), [(0, 76, 1), (2, 74, 1), (3, 71, 2)]),
    (45, (61, 64, 69), [(0, 69, 2), (3, 73, 2)]),
    (50, (62, 66, 69), [(0, 74, 4)]),
    (45, (61, 64, 69), [(2, 64, 1), (4, 66, 1)]),
]

# A quieter contrasting strain moves through G and E minor, with space between
# the phrases. The returning theme picks up a soft high mandolin arpeggio.
TRIO = [
    (55, (62, 67, 71), [(0, 67, 3), (4, 71, 1)]),
    (52, (64, 67, 71), [(0, 76, 2), (3, 74, 2)]),
    (48, (60, 64, 67), [(0, 72, 4)]),
    (50, (62, 66, 69), [(3, 69, 1), (4, 71, 1)]),
    (55, (62, 67, 71), [(0, 74, 2), (3, 71, 2)]),
    (48, (60, 64, 67), [(0, 67, 3), (4, 64, 1)]),
    (52, (64, 67, 71), [(0, 67, 3)]),
    (45, (61, 64, 69), [(2, 64, 2), (4, 73, 1)]),
]
SCORE = THEME + TRIO + THEME



def tone(samples, start, length, note, instrument, volume):
    """Add one soft-edged chip voice. Wrap release tails for seamless loops."""
    frequency = 440 * 2 ** ((note - 69) / 12)
    frames = int(length * RATE)
    offset = round(start * RATE)
    for frame in range(frames):
        t = frame / RATE
        angle = 2 * pi * t * frequency
        edge = min(1, t / .010, (frames - frame) / (RATE * .040))
        # Small harmonic series avoid aliasing the edges of raw pulse waves.
        if instrument == "reed":
            signal = sin(angle) + .24 * sin(3 * angle) + .07 * sin(5 * angle)
            gain = .48 + .52 * exp(-4 * t)
        elif instrument == "pluck":
            signal = sin(angle) + .38 * sin(2 * angle) + .22 * sin(4 * angle)
            gain = exp(-7.5 * t)
        else:
            signal = sin(angle) + .25 * sin(2 * angle)
            gain = exp(-2.6 * t)
        samples[(offset + frame) % len(samples)] += volume * gain * edge * signal


def write_wav(path, samples):
    peak = max(map(abs, samples))
    if peak > .95:
        raise ValueError(f"{path} lacks headroom: {peak:.2f}")
    pcm = array("h", (round(32767 * sample) for sample in samples))
    if sys.byteorder == "big":
        pcm.byteswap()
    with wave.open(str(path), "wb") as output:
        output.setparams((1, 2, RATE, len(pcm), "NONE", ""))
        output.writeframes(pcm.tobytes())


def compose_theme():
    samples = array("f", [0.0]) * round(len(SCORE) * 6 * EIGHTH * RATE)
    for bar, (bass, chord, melody) in enumerate(SCORE):
        start = bar * 6 * EIGHTH
        tone(samples, start, 2.5 * EIGHTH, bass, "bass", .18)
        if bar % 4 != 3:
            tone(samples, start + 4 * EIGHTH, 1.4 * EIGHTH, bass + 7, "bass", .09)
        reprise = bar >= len(THEME) + len(TRIO)
        in_trio = len(THEME) <= bar < len(THEME) + len(TRIO)
        if reprise:
            for tick, pitch in ((1, chord[0]), (3, chord[1]), (5, chord[2])):
                tone(samples, start + tick * EIGHTH, .25, pitch + 12, "pluck", .035)
        # Slightly stagger the strings of each offbeat chord.
        for beat, accent in ((2, .052), (4, .042)):
            for string, pitch in enumerate(chord):
                tone(samples, start + beat * EIGHTH + .014 * string,
                     .39, pitch, "pluck", accent)
        for tick, pitch, duration in melody:
            tone(samples, start + tick * EIGHTH, duration * EIGHTH * .91,
                 pitch, "pluck" if in_trio else "reed", .22 if in_trio else .18)
            # A quiet delayed reed gives the simple pulse a little distance.
            tone(samples, start + tick * EIGHTH + .125, duration * EIGHTH,
                 pitch, "reed", .025)
    with TemporaryDirectory() as scratch:
        wav = Path(scratch) / "club_waltz.wav"
        write_wav(wav, samples)
        subprocess.run(["ffmpeg", "-nostdin", "-loglevel", "error", "-y",
                        "-i", str(wav), "-c:a", "libvorbis", "-q:a", "5",
                        "-metadata", "title=The Clover Waltz",
                        str(OUT / "club_waltz.ogg")], check=True)


def compose_cues():
    # Seconds between notes, seconds per note, pitches. 'gate' sounds the horn,
    # 'finish' settles a ticket, and 'win' lifts the last note above the chord.
    cues = {
        "select": (.045, .075, (74, 81)),
        "gate": (.125, .17, (62, 69, 74)),
        "call": (.065, .11, (69, 74)),
        "finish": (.14, .22, (69, 66, 62)),
        "win": (.10, .24, (74, 78, 81, 86)),
        "upgrade": (.07, .19, (66, 69, 74)),
        "prestige": (.14, .29, (62, 66, 69, 74, 78, 81, 86)),
    }
    for name, (spacing, duration, pitches) in cues.items():
        length = (len(pitches) - 1) * spacing + duration + .03
        samples = array("f", [0.0]) * round(length * RATE)
        for i, note in enumerate(pitches):
            tone(samples, i * spacing, duration, note,
                 "reed" if name == "gate" else "pluck", .27)
        write_wav(OUT / f"{name}.wav", samples)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    compose_theme()
    compose_cues()

"""Makes the sound file of a piece from its notes and guitar samples (game/features/sound/SOURCES.md).

usage: python3 tools/music/render.py <notes.json> <folder of the samples>
It writes <notes>.ogg and <notes>.md5 next to the notes. It needs ffmpeg with libvorbis.
"""

import array
import hashlib
import json
import pathlib
import subprocess
import sys

RATE = 32000
NAMES = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
# How loud each part is, and the seconds a string takes to be quiet after its note.
BASS, PICKED, MELODY, RELEASE = 0.55, 0.3, 0.9, 0.7
# The loudest sample of the file, of full volume.
PEAK = 0.4
# The room: seconds of each echo, what an echo keeps of the one before, and how much is heard.
ECHOES, KEPT, ROOM = (0.0297, 0.0371, 0.0411, 0.0437), 0.78, 0.12


def number(note):
    """The MIDI number of a note such as "C#4"."""
    return NAMES.index(note[:-1]) + 12 * (int(note[-1]) + 1)


def ffmpeg(arguments, data=None):
    command = ["ffmpeg", "-v", "error", "-y", *arguments]
    return subprocess.run(command, input=data, stdout=subprocess.PIPE, check=True).stdout


def sample(folder, pitch, cache):
    """The recording of the note nearest to `pitch`, from its attack on, and how much faster to play it."""
    recorded = {number(path.stem): path for path in folder.glob("*.flac")}
    near = min(recorded, key=lambda each: abs(each - pitch))
    if near not in cache:
        raw = ffmpeg(["-i", str(recorded[near]), "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"])
        wave = array.array("f", raw)
        loudest = max(map(abs, wave))
        start = next(at for at, value in enumerate(wave) if abs(value) > 0.05 * loudest)
        cache[near] = array.array("f", (value / loudest for value in wave[max(start - 64, 0):]))
    return cache[near], 2 ** ((pitch - near) / 12)


def pluck(mix, wave, speed, start, seconds, loudness):
    """Adds one note to `mix`. What passes its end goes to its start, so that the piece repeats."""
    length = min(int((seconds + RELEASE) * RATE), int((len(wave) - 1) / speed))
    fade = min(int(RELEASE * RATE), length)
    for at in range(length):
        place = at * speed
        before = int(place)
        value = wave[before] + (wave[before + 1] - wave[before]) * (place - before)
        value *= loudness * min(1.0, (length - at) / fade)
        mix[(start + at) % len(mix)] += value


def notes(piece):
    """All notes as (beat, note, beats, loudness)."""
    per_bar = piece["beats_per_bar"]
    for index, (bass, picked, melody) in enumerate(piece["bars"]):
        first = index * per_bar
        yield first, bass, per_bar, BASS
        for step, which in enumerate((0, 1, 2, 1, 0), start=1):
            yield first + step / 2, picked[which], 1.5, PICKED
        for name, beats in melody:
            yield first, name, beats, MELODY
            first += beats


def room(mix):
    """The mix with echoes. It runs twice, so that the start has the echoes of the end."""
    wet = [0.0] * len(mix)
    for seconds in ECHOES:
        line = [0.0] * int(seconds * RATE)
        for turn in range(2):
            for at, value in enumerate(mix):
                slot = (turn * len(mix) + at) % len(line)
                echo = line[slot]
                line[slot] = value + echo * KEPT
                if turn:
                    wet[at] += echo
    return [dry + ROOM * echo for dry, echo in zip(mix, wet)]


def main(notes_file, folder):
    piece = json.loads(notes_file.read_text())
    beat = 60 * RATE / piece["beats_per_minute"]
    mix = [0.0] * round(len(piece["bars"]) * piece["beats_per_bar"] * beat)
    cache = {}
    for at, name, beats, loudness in notes(piece):
        wave, speed = sample(folder, number(name), cache)
        pluck(mix, wave, speed, round(at * beat), beats * beat / RATE, loudness)
    mix = room(mix)
    scale = PEAK / max(map(abs, mix))
    raw = array.array("f", (value * scale for value in mix)).tobytes()
    ogg = str(notes_file.with_suffix(".ogg"))
    exact = ["-fflags", "+bitexact", "-flags:a", "+bitexact", "-map_metadata", "-1"]
    ffmpeg(["-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "2", *exact, ogg], raw)
    notes_file.with_suffix(".md5").write_text(hashlib.md5(notes_file.read_bytes()).hexdigest() + "\n")


if __name__ == "__main__":
    main(pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2]))

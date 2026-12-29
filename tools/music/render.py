"""Makes the sound files of a piece from its notes and samples of instruments (game/features/sound/SOURCES.md).

usage: python3 tools/music/render.py <notes.json> <folder of the samples>
It writes one .ogg for each mix of the piece, and <notes>.md5, next to the notes. It needs ffmpeg with libvorbis.
Each instrument is a layer with its own effects. A mix says how loud each layer is. It plays the whole piece and
repeats, or only the bars `[first, count]`; with `once` it does not repeat, and dies away after them.
"""

import array
import hashlib
import json
import math
import pathlib
import random
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor

RATE, RETRO_RATE = 32000, 22050
RAW = ["-f", "f32le", "-ar", str(RATE), "-ac", "1"]
NAMES = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
# The orders in which the three strings of a bar are picked in half beats. 3 is the bass, None a rest.
PICKING = ([None, 0, 1, 2, 3, 1, 0, None], [None, 0, 1, None, 0, 2, 1, 0])
# Semitones between the name of a file and what it sounds like: the strings are named an octave too low.
OFFSETS = {"guitar": 0, "bass": 12, "cello": 12}
# An echo after three quarters of a beat and after twice that.
ECHO = "aecho=0.95:0.6:{0}|{1}:0.30|0.15"
EFFECTS = {
    "picked": "highpass=f=55,chorus=0.7:0.8:22|31:0.35|0.30:0.35|0.5:2|1.6," + ECHO + ",highshelf=f=1500:g=8,lowpass=f=7000",
    "melody": "highpass=f=90,volume=12dB,asoftclip=type=tanh,equalizer=f=650:t=o:w=2:g=5,lowpass=f=4500,"
    "tremolo=f=4.133:d=0.3," + ECHO,
    "distorted": "highpass=f=70,volume=30dB,asoftclip=type=tanh,highpass=f=110,equalizer=f=900:t=o:w=2:g=5,"
    "lowpass=f=3600,lowpass=f=4200,aecho=0.95:0.5:484:0.2",
    "strings": "highpass=f=70,equalizer=f=500:t=o:w=2:g=5,lowpass=f=4000",
    "organ": "highpass=f=50,lowpass=f=700,lowpass=f=900",
    "drums": "lowpass=f=1800",
    "pulse": "lowpass=f=1800",
    "war": "lowpass=f=1800",
}
# Seconds that a mix which plays once goes on after its last bar, and how long it dies away.
TAIL_SECONDS, DIE_SECONDS = 2.0, 2.5


def number(note):
    """The MIDI number of a note such as "C#4"."""
    return NAMES.index(note[:-1]) + 12 * (int(note[-1]) + 1)


def ffmpeg(arguments, data=None):
    return subprocess.run(["ffmpeg", "-v", "error", "-y", *arguments], input=data, stdout=subprocess.PIPE, check=True).stdout


def load(path):
    """A recording from its attack on, at full volume."""
    wave = array.array("f", ffmpeg(["-i", str(path), *RAW, "-"]))
    loudest = max(map(abs, wave))
    start = next(at for at, value in enumerate(wave) if abs(value) > 0.04 * loudest)
    return array.array("f", (value / loudest for value in wave[max(start - 64, 0):]))


class Layer:
    """The sound of one instrument over the whole piece."""

    def __init__(self, piece, samples):
        self.piece, self.samples, self.waves = piece, samples, {}
        self.beat = 60 / piece["beats_per_minute"]
        self.mix = array.array("f", [0.0]) * round(len(piece["bars"]) * piece["beats_per_bar"] * self.beat * RATE)

    def note(self, folder, pitch, beat, beats, loudness, cents=0, **shape):
        """Plays the recording nearest to `pitch`, faster or slower."""
        files = {number(path.stem) + OFFSETS[folder]: path for path in (self.samples / folder).iterdir()}
        near = min(files, key=lambda each: abs(each - pitch))
        self.put(files[near], 2 ** ((pitch - near + cents / 100) / 12), beat, beats, loudness, **shape)

    def put(self, path, speed, beat, beats, loudness, release=0.7, attack=0.0):
        """Adds one recording. What passes the end of the piece goes to its start, so that it repeats."""
        if path not in self.waves:
            self.waves[path] = load(path)
        wave = self.waves[path]
        start, size = round(beat * self.beat * RATE), len(self.mix)
        length = min(int((beats * self.beat + release) * RATE), int((len(wave) - 1) / speed))
        fade, rise = min(int(release * RATE), length), max(int(attack * RATE), 1)
        for at in range(length):
            place = at * speed
            before = int(place)
            value = wave[before] + (wave[before + 1] - wave[before]) * (place - before)
            self.mix[(start + at) % size] += value * loudness * min(1.0, (length - at) / fade, (at + 1) / rise)


def picked(layer):
    """The bass and the strings that are picked, each with a second string that is a little out of tune."""
    chance = random.Random(7)
    for bar, (bass, strings, _) in enumerate(layer.piece["bars"]):
        first = bar * layer.piece["beats_per_bar"]
        layer.note("guitar", number(bass), first, 4, 0.75)
        for step, which in enumerate(PICKING[bar % 2] if strings else []):
            if which is None:
                continue
            pitch, at = number([*strings, bass][which]), first + step / 2 + chance.uniform(0, 0.018)
            loudness = (0.42 if which == 3 else 0.3) * chance.uniform(0.8, 1.1)
            layer.note("guitar", pitch, at, 1.6, loudness)
            layer.note("guitar", pitch, at + 0.012, 1.6, loudness * 0.45, cents=9)
            layer.note("guitar", pitch + 12, at + 0.02, 1.2, loudness * 0.3, cents=-5)


def melody(layer):
    for bar, (_, _, tune) in enumerate(layer.piece["bars"]):
        at = bar * layer.piece["beats_per_bar"]
        for name, beats in tune:
            if name:
                layer.note("guitar", number(name), at, beats, 0.9)
                layer.note("guitar", number(name), at + 0.015, beats, 0.35, cents=-8)
            at += beats


def distorted(layer):
    """Low fifths."""
    for beat, name, beats in layer.piece["distorted"]:
        for interval, loudness in ((0, 0.8), (7, 0.55), (12, 0.3)):
            layer.note("guitar", number(name) + interval, beat, beats, loudness, release=0.25)


def strings(layer):
    """The contrabass holds the bass of each bar from the third on, and cellos hold a few notes over it."""
    for bar, (bass, _, _) in enumerate(layer.piece["bars"][2:], start=2):
        layer.note("bass", number(bass), bar * layer.piece["beats_per_bar"], 3.6, 0.4, release=1.4, attack=0.9)
    for beat, name in layer.piece["cellos"]:
        layer.note("cello", number(name), beat, 3.4, 0.22, release=1.6, attack=1.4)


def organ(layer):
    """Slow waves under everything. Each makes whole turns in the piece, so that the start fits the end."""
    size = len(layer.mix)
    waves = [(round(hertz * size / RATE), loudness) for hertz, loudness in layer.piece["organ"]]
    for at in range(size):
        turn = at / size
        value = sum((2 * ((turn * turns) % 1) - 1) * loudness for turns, loudness in waves)
        layer.mix[at] = value * (0.62 + 0.38 * math.sin(math.tau * turn * 5)) * 0.3


def drums(layer, part="drums"):
    """The layer `pulse` has more of them, for the mix that presses on."""
    for beat, name, speed, beats, loudness in layer.piece[part]:
        layer.put(layer.samples / "drums" / (name + ".wav"), speed, beat, beats, loudness, release=1 if beats < 4 else 4)


def war(layer):
    """The drums of a fight: the same in every bar, as [beat in the bar, name, speed, beats, loudness]."""
    for bar in range(len(layer.piece["bars"])):
        for beat, name, speed, beats, loudness in layer.piece["war"]:
            path = layer.samples / "drums" / (name + ".wav")
            layer.put(path, speed, bar * layer.piece["beats_per_bar"] + beat, beats, loudness, release=0.5)


def cut(piece, mix, wave):
    """The part of a layer that the mix plays."""
    if "bars" not in mix:
        return wave
    bar = piece["beats_per_bar"] * 60 / piece["beats_per_minute"] * RATE
    first, count = mix["bars"]
    return wave[round(first * bar):round((first + count) * bar)]


def second_turn(wave, size, rate):
    """The second of three turns, which has the echoes of the one before. Its first quarter of a second comes out of
    the third, because the slow waves of the effects do not end where they began."""
    turn, blend = array.array("f", wave[size:2 * size]), rate // 4
    for at in range(blend):
        turn[at] = wave[2 * size + at] * (1 - at / blend) + turn[at] * at / blend
    return turn


def render(job):
    """One layer with its effects."""
    name, piece, samples = job
    layer = Layer(piece, samples)
    drums(layer, name) if name == "pulse" else globals()[name](layer)
    echo = [round(times * 750 * layer.beat) for times in (1, 2)]
    turns = (layer.mix * 2 + layer.mix[:RATE]).tobytes()
    wet = array.array("f", ffmpeg([*RAW, "-i", "-", "-af", EFFECTS[name].format(*echo), *RAW, "-"], turns))
    return name, second_turn(wet, len(layer.mix), RATE)


def room():
    """The echo of a stone hall: noise that gets quiet and dull."""
    chance, value, hall = random.Random(3), 0.0, array.array("f")
    for at in range(int(2.8 * RATE)):
        value += (chance.uniform(-1, 1) - value) * 0.28 * math.exp(-at / RATE * 0.5)
        hall.append(value * math.exp(-at / RATE * 2.3) * min(1, at / 640))
    power = math.sqrt(sum(each * each for each in hall))
    return array.array("f", (each / power for each in hall))


def write(target, piece, mix, layers):
    """Adds the layers, the hall and the sound of an old game: fewer samples and fewer steps of loudness."""
    layers = {name: cut(piece, mix, wave) for name, wave in layers.items()}
    loudness = [mix["layers"].get(name, 0) for name in layers]
    dry = array.array("f", (math.sumprod(at, loudness) for at in zip(*layers.values())))
    hall = target.with_suffix(".room")
    hall.write_bytes(room().tobytes())
    graph = (
        f"[0]asplit[d][w];[w][1]afir=gtype=none[r];[d][r]amix=inputs=2:weights=1 {mix['room']}:normalize=0,"
        f"highshelf=f=900:g=7,aresample={RETRO_RATE},acrusher=bits={mix['bits']}:mode=lin:mix=0.6:aa=1,lowpass=f=8500"
    )
    out = ["-f", "f32le", "-ar", str(RETRO_RATE), "-ac", "1"]
    once = mix.get("once", False)
    turns = (dry + array.array("f", [0.0]) * int(TAIL_SECONDS * RATE) if once else dry * 2 + dry[:RATE]).tobytes()
    wet = array.array("f", ffmpeg([*RAW, "-i", "-", *RAW, "-i", str(hall), "-filter_complex", graph, *out, "-"], turns))
    hall.unlink()
    turn = died_away(wet) if once else second_turn(wet, round(len(dry) * RETRO_RATE / RATE), RETRO_RATE)
    scale = mix["peak"] / max(map(abs, turn))
    exact = ["-fflags", "+bitexact", "-flags:a", "+bitexact", "-map_metadata", "-1"]
    turn = array.array("f", (value * scale for value in turn))
    ffmpeg([*out, "-i", "-", "-c:a", "libvorbis", "-q:a", "3", *exact, str(target)], turn.tobytes())


def died_away(wave):
    """An end: silent at its last sample."""
    size = int(DIE_SECONDS * RETRO_RATE)
    for at in range(size):
        wave[len(wave) - 1 - at] *= at / size
    return wave


def main(notes, samples):
    piece = json.loads(notes.read_text())
    with ProcessPoolExecutor() as pool:
        layers = dict(pool.map(render, [(name, piece, samples) for name in EFFECTS]))
    for name, mix in piece["mixes"].items():
        write(notes.with_name(name + ".ogg"), piece, mix, layers)
    notes.with_suffix(".md5").write_text(hashlib.md5(notes.read_bytes()).hexdigest() + "\n")


if __name__ == "__main__":
    main(pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2]))

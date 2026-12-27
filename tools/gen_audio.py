#!/usr/bin/env python3
"""Synthesises every sound of TVPLAY: Wild Run. All melodies and timbres are original.

    python3 tools/gen_audio.py            # write assets/audio/{sfx,music}
    python3 tools/gen_audio.py --verify   # check the files on disk

Needs numpy and ffmpeg (libvorbis). Output is deterministic: all noise is seeded by name.
Music is rendered into a circular buffer and filtered in the frequency domain, so note
tails and reverb wrap round to the start and the loop point is seamless.
"""
import os
import subprocess
import sys
import wave
import zlib

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SFX_DIR = os.path.join(ROOT, "assets", "audio", "sfx")
MUSIC_DIR = os.path.join(ROOT, "assets", "audio", "music")
SR = 32000
TAU = 2 * np.pi

SFX_NAMES = """jump land step spin hurt death token relic extra_life crate_break explosion
tnt_beep bounce stomp enemy_pop spit boar_charge checkpoint switch gate crumble boss_roar
boss_slam boss_hit boss_defeat level_complete ui_move ui_select ui_back""".split()
MUSIC_NAMES = "menu jungle ruins caves boss".split()


# ---------------------------------------------------------------- primitives
def rng(key):
    return np.random.default_rng(zlib.crc32(key.encode()))


def tline(dur):
    return np.arange(int(round(dur * SR))) / SR


def sweep(f0, f1, dur, curve=1.0):
    """Phase (radians) of a tone gliding from f0 to f1."""
    x = np.linspace(0, 1, int(round(dur * SR))) ** curve
    f = f0 * (f1 / f0) ** x
    return TAU * np.cumsum(f) / SR


def env(n, attack=0.004, decay=None, release=0.01):
    """Raised-cosine attack and release, optional exponential decay."""
    e = np.ones(n)
    if decay:
        e *= np.exp(-np.arange(n) / SR / decay)
    a = min(n, max(1, int(attack * SR)))
    r = min(n, max(1, int(release * SR)))
    e[:a] *= 0.5 - 0.5 * np.cos(np.linspace(0, np.pi, a))
    e[-r:] *= 0.5 + 0.5 * np.cos(np.linspace(0, np.pi, r))
    return e


def shape(x, lo=0.0, hi=None):
    """Zero-phase circular band filter (smooth 2nd/4th order slopes)."""
    n = len(x)
    f = np.fft.rfftfreq(n, 1 / SR)
    g = np.ones(len(f))
    if lo:
        r = (f / lo) ** 2
        g *= r / (1 + r)
    if hi:
        g /= 1 + (f / hi) ** 4
    return np.fft.irfft(np.fft.rfft(x) * g, n)


def noise(key, dur, lo=0.0, hi=None):
    n = int(round(dur * SR))
    x = shape(rng(key).standard_normal(n + 2048), lo, hi)[:n]
    return x / (np.max(np.abs(x)) + 1e-9)


def midi(name):
    base = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}[name[0]]
    rest = name[1:]
    if rest[0] in "#b":
        base += 1 if rest[0] == "#" else -1
        rest = rest[1:]
    return 12 * (int(rest) + 1) + base


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


# ---------------------------------------------------------------- instruments
def partials(f, dur, spec, attack=0.004, release=0.03, vib=0.0, detune=0.0):
    """spec: list of (ratio, amplitude, decay seconds or None)."""
    t = tline(dur)
    ph = TAU * f * t
    if vib:
        ph += vib * np.clip((t - 0.12) / 0.2, 0, 1) * np.sin(TAU * 5.2 * t)
    out = np.zeros(len(t))
    for ratio, amp, decay in spec:
        if f * ratio > SR * 0.42:
            continue
        v = np.sin(ph * ratio)
        if detune:
            v = 0.5 * (np.sin(ph * ratio * (1 + detune)) + np.sin(ph * ratio * (1 - detune)))
        if decay:
            v = v * np.exp(-t / decay)
        out += amp * v
    return out * env(len(t), attack, None, release)


def marimba(f, d):
    return partials(f, max(d, 0.45), [(1, 1, 0.28), (3.93, 0.28, 0.05), (9.2, 0.06, 0.015)],
                    0.003, 0.12)


def flute(f, d):
    return partials(f, d + 0.06, [(1, 1, None), (2, 0.18, None), (3, 0.07, None)],
                    0.035, 0.09, vib=0.35)


def whistle(f, d):
    return partials(f, d + 0.1, [(1, 1, None), (2, 0.05, None)], 0.05, 0.14, vib=0.5)


def pluck(f, d):
    spec = [(k, 1.0 / k ** 1.4, 0.45 / k ** 0.8) for k in range(1, 9)]
    return partials(f, max(d, 0.5), spec, 0.003, 0.1)


def bell(f, d):
    return partials(f, max(d, 1.3), [(1, 1, 0.55), (2.0, 0.22, 0.35), (2.76, 0.2, 0.16),
                                     (5.4, 0.07, 0.07)], 0.003, 0.3)


def brass(f, d):
    spec = [(k, 1.0 / k ** 1.25, None) for k in range(1, 9)]
    x = partials(f, d + 0.03, spec, 0.025, 0.07, vib=0.18)
    return 0.75 * x * (0.75 + 0.25 * np.exp(-tline(d + 0.03)[:len(x)] / 0.12))


def pad(f, d):
    return 0.55 * partials(f, d + 0.35, [(1, 1, None), (2, 0.25, None), (3, 0.1, None)],
                           0.25, 0.4, detune=0.0028)


def bass(f, d):
    # Upper harmonics keep the line audible on small TV speakers.
    return partials(f, d, [(1, 1, 0.9), (2, 0.45, 0.4), (3, 0.18, 0.22), (4, 0.07, 0.12)],
                    0.008, 0.05)


INSTR = {f.__name__: f for f in (marimba, flute, whistle, pluck, bell, brass, pad, bass)}


def drum(kind, variant=0):
    k = "drum_%s_%d" % (kind, variant)
    if kind == "kick":
        return np.sin(sweep(150, 52, 0.22, 0.35)) * env(int(0.22 * SR), 0.002, 0.08)
    if kind == "snare":
        n = int(0.18 * SR)
        return (0.7 * noise(k, 0.18, 900, 6000) + 0.5 * np.sin(sweep(230, 180, 0.18))) * \
            env(n, 0.002, 0.045)
    if kind == "brush":
        return noise(k, 0.14, 1500, 6500) * env(int(0.14 * SR), 0.008, 0.04)
    if kind == "shaker":
        return noise(k, 0.08, 4500, 9500) * env(int(0.08 * SR), 0.012, 0.022)
    if kind == "hat":
        return noise(k, 0.05, 6000, 10000) * env(int(0.05 * SR), 0.002, 0.012)
    if kind in ("wood", "woodlo"):
        f = 950 if kind == "wood" else 640
        return (np.sin(TAU * f * tline(0.09)) + 0.3 * np.sin(TAU * f * 2.4 * tline(0.09))) * \
            env(int(0.09 * SR), 0.002, 0.018)
    if kind in ("conga", "congalo", "tom", "tomlo"):
        f = {"conga": 300, "congalo": 215, "tom": 170, "tomlo": 112}[kind]
        d = 0.28
        return (np.sin(sweep(f * 1.35, f, d, 0.25)) + 0.12 * noise(k, d, 300, 2500)) * \
            env(int(d * SR), 0.003, 0.085)
    if kind == "chime":
        return bell(3136.0 if variant % 2 else 2637.0, 0.9) * 0.5
    raise ValueError(kind)


# ---------------------------------------------------------------- song renderer
class Loop:
    def __init__(self, bpm, bars):
        self.spb = 60.0 / bpm
        self.n = int(round(bars * 4 * self.spb * SR))
        self.dry = np.zeros((2, self.n))
        self.send = np.zeros((2, self.n))

    def add(self, x, beat, gain, pan=0.0, rev=0.2):
        start = int(round(beat * self.spb * SR)) % self.n
        idx = (start + np.arange(len(x))) % self.n
        a = (pan + 1) * np.pi / 4
        for ch, g in enumerate((np.cos(a), np.sin(a))):
            v = x * gain * g * 1.414
            np.add.at(self.dry[ch], idx, v)
            np.add.at(self.send[ch], idx, v * rev)

    def note(self, inst, name_or_midi, beat, beats, gain, pan=0.0, rev=0.2):
        m = midi(name_or_midi) if isinstance(name_or_midi, str) else name_or_midi
        self.add(INSTR[inst](hz(m), beats * self.spb), beat, gain, pan, rev)

    def melody(self, inst, bar, line, gain, pan=0.0, rev=0.25, octave=0):
        """line: bars separated by '|', notes 'E5:1.5', rests 'r:1'."""
        for i, text in enumerate(line.split("|")):
            beat = (bar + i) * 4.0
            total = 0.0
            for tok in text.split():
                name, length = tok.split(":")
                length = float(length)
                if name != "r":
                    self.note(inst, midi(name) + 12 * octave, beat + total, length * 0.95,
                              gain, pan, rev)
                total += length
            assert abs(total - 4) < 1e-6, "bar %d of %r has %s beats" % (bar + i, text, total)

    def drums(self, kind, bar, pattern, gain, pan=0.0, rev=0.1):
        """pattern: 16 steps per bar; x = hit, o = soft hit."""
        assert len(pattern) == 16, pattern
        for i, c in enumerate(pattern):
            if c != ".":
                self.add(drum(kind, i % 4), bar * 4 + i * 0.25, gain * (1 if c == "x" else 0.5),
                         pan, rev)

    def master(self, rt, wet, target_rms):
        n = self.n
        ir_n = min(n, int(rt * SR))
        t = np.arange(ir_n) / SR
        out = np.zeros((2, n))
        for ch in range(2):
            ir = rng("reverb%d" % ch).standard_normal(ir_n) * np.exp(-6.9 * t / rt)
            pre = int(0.014 * SR)
            ir[:pre] = 0
            ir[pre:] *= np.linspace(0, 1, ir_n - pre).clip(0, 0.02) * 50
            ir = shape(np.pad(ir, (0, n - ir_n)), 250, 5000)
            ir /= np.sqrt(np.sum(ir ** 2)) + 1e-9
            tail = np.fft.irfft(np.fft.rfft(self.send[ch]) * np.fft.rfft(ir), n)
            out[ch] = shape(self.dry[ch] + wet * tail, 55, 9000)
        out *= target_rms / (np.sqrt(np.mean(out ** 2)) + 1e-9)
        # Memoryless soft knee: periodic input stays periodic.
        knee, ceil = 0.5, 0.79
        mag = np.abs(out)
        soft = knee + (ceil - knee) * np.tanh((mag - knee) / (ceil - knee))
        return np.where(mag > knee, np.sign(out) * soft, out)


CHORDS = {"": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10),
          "maj7": (0, 4, 7, 11), "sus": (0, 5, 7), "add9": (0, 4, 7, 14), "dim": (0, 3, 6)}


def chord(name):
    """'F#m7' -> (root pitch class, intervals)."""
    cut = 2 if len(name) > 1 and name[1] in "#b" else 1
    return midi(name[:cut] + "0") % 12, CHORDS[name[cut:]]


def voicing(name, low):
    pc, iv = chord(name)
    return sorted(low + (pc + i - low) % 12 for i in iv)


def harmony(song, bar, chords, pad_gain=0.0, pad_low=55, bass_pat=None, bass_gain=0.3,
            comp=None):
    """bass_pat: [(beat, beats, semitones above root)];
    comp: (instrument, [beats], gain, note length, pan)."""
    for i, name in enumerate(chords.split()):
        b = (bar + i) * 4
        pc, _ = chord(name)
        root = 36 + (pc - 36) % 12
        notes = voicing(name, pad_low)
        if pad_gain:
            for j, m in enumerate(notes):
                song.note("pad", m, b, 4, pad_gain, -0.5 + j / (len(notes) - 1), 0.35)
        for beat, beats, semi in bass_pat or []:
            if semi == "third":
                semi = chord(name)[1][1]
            song.note("bass", root + semi, b + beat, beats, bass_gain, 0.0, 0.03)
        if comp:
            inst, beats, gain, length, pan = comp
            for beat in beats:
                for m in notes[:3]:
                    song.note(inst, m + 12, b + beat, length, gain, pan, 0.25)


def arpeggio(song, inst, bar, chords, order, step, gain, low=67, pan=0.3, rev=0.35):
    for i, name in enumerate(chords.split()):
        notes = voicing(name, low)
        notes += [m + 12 for m in notes]
        for k in range(int(round(4 / step))):
            song.note(inst, notes[order[k % len(order)]], (bar + i) * 4 + k * step, step * 1.6,
                      gain, pan if k % 2 == 0 else -pan, rev)


# ---------------------------------------------------------------- music
def song_menu():
    """D major, 108 bpm, A A' B A'' (28 bars): warm call to adventure."""
    s = Loop(108, 28)
    a_ch = "D A Bm G D F#m G A"
    b_ch = "G A F#m Bm"
    end_ch = "Em G Asus A"
    a1 = ("F#5:1.5 E5:.5 D5:1 A4:1 | C#5:1 E5:1 A5:2 | B5:1.5 A5:.5 F#5:1 D5:1 |"
          " G5:1 B5:1 A5:2 | F#5:1.5 G5:.5 A5:1 D6:1 | C#6:1 A5:1 F#5:2 |"
          " G5:.5 A5:.5 B5:1 D6:1 B5:1 | A5:3 r:1")
    b = ("D5:.5 G5:.5 B5:1.5 A5:.5 G5:1 | E5:.5 A5:.5 C#6:1.5 B5:.5 A5:1 |"
         " A5:1 F#5:1 C#5:1 F#5:1 | D5:2 F#5:1 B4:1")
    tail = "E5:1 G5:1 B5:2 | D6:1 B5:1 G5:2 | A5:1 D6:1 E6:2 | C#6:2 E5:.5 G5:.5 A5:1"
    s.melody("flute", 0, a1, 0.20, -0.1)
    s.melody("flute", 8, a1, 0.20, -0.1)
    s.melody("bell", 8, a1, 0.045, 0.4, 0.4)
    s.melody("whistle", 16, b, 0.17, 0.15)
    s.melody("flute", 20, "|".join(a1.split("|")[4:]), 0.19, -0.1)
    s.melody("flute", 24, tail, 0.20, -0.1)
    lope = [(0, 1.4, 0), (1.5, 0.5, 0), (2, 1, 7), (3, 1, 12)]
    for bar, ch in ((0, a_ch), (8, a_ch), (20, "D F#m G A"), (24, end_ch)):
        harmony(s, bar, ch, 0.05, 55, lope, 0.24)
        arpeggio(s, "pluck", bar, ch, [0, 1, 2, 3, 2, 1, 2, 1], 0.5, 0.055, 62)
    harmony(s, 16, b_ch, 0.07, 55, [(0, 2, 0), (2, 2, 7)], 0.24,
            ("pluck", [1, 2.5, 3], 0.045, 0.5, 0.35))
    for bar in range(28):
        s.drums("shaker", bar, "o.x.o.x.o.x.o.x.", 0.09, 0.35)
        if bar >= 4 and not 16 <= bar < 20:
            s.drums("kick", bar, "x.......x.o.....", 0.28)
            s.drums("brush", bar, "....x.......x...", 0.12, -0.2)
        if 8 <= bar < 16 or bar >= 20:
            s.drums("wood", bar, "......o.......o.", 0.10, -0.45)
        if bar in (15, 19, 27):
            s.drums("tom", bar, "............x.x.", 0.2, 0.25)
            s.drums("tomlo", bar, ".............x.x", 0.2, -0.25)
    return s.master(1.4, 0.55, 0.13)


def song_jungle():
    """G major pentatonic-leaning, 126 bpm, A A' B A'' (32 bars): bouncy marimba."""
    s = Loop(126, 32)
    a_ch = "G G C D G Em C D"
    b_ch = "Em C G D Em C Am D"
    a = ("G5:.5 B5:.5 D6:.5 r:.5 B5:.5 G5:.5 A5:1 | B5:.5 r:.5 G5:.5 E5:.5 D5:1 r:1 |"
         " E5:.5 G5:.5 C6:1 B5:.5 A5:.5 G5:1 | A5:.5 F#5:.5 D5:1 r:.5 D5:.5 E5:.5 F#5:.5 |"
         " G5:.5 B5:.5 D6:.5 r:.5 E6:.5 D6:.5 B5:1 | G5:.5 r:.5 B5:.5 G5:.5 E5:1 G5:1 |"
         " C6:.5 B5:.5 A5:.5 G5:.5 A5:1 E5:1 | F#5:.5 A5:.5 D6:.5 C6:.5 A5:1 r:1")
    b = ("E5:1.5 G5:.5 B5:2 | C6:1.5 B5:.5 G5:2 | D5:1 G5:1 B5:1.5 A5:.5 | A5:3 r:1 |"
         " E5:1.5 G5:.5 B5:1 E6:1 | D6:1.5 C6:.5 G5:2 | A5:1 C6:1 E6:1 C6:1 |"
         " D6:2 A5:.5 B5:.5 C6:.5 D6:.5")
    end = ("G5:.5 B5:.5 D6:.5 r:.5 E6:.5 D6:.5 B5:1 | G5:.5 r:.5 B5:.5 G5:.5 E5:1 G5:1 |"
           " C6:.5 D6:.5 E6:.5 C6:.5 D6:1 A5:1 | G5:1 D5:.5 E5:.5 G5:1 r:1")
    s.melody("marimba", 0, a, 0.24, -0.15, 0.15)
    s.melody("marimba", 8, a, 0.24, -0.15, 0.15)
    s.melody("flute", 8, a, 0.06, 0.3, 0.3, -1)
    s.melody("flute", 16, b, 0.17, 0.1, 0.3)
    s.melody("marimba", 24, "|".join(a.split("|")[:4]) + "|" + end, 0.24, -0.15, 0.15)
    bounce = [(0, 0.75, 0), (1.5, 0.5, 7), (2, 0.75, 0), (3, 0.5, 7), (3.5, 0.5, 12)]
    for bar, ch in ((0, a_ch), (8, a_ch), (24, "G G C D G Em D G")):
        harmony(s, bar, ch, 0.0, 55, bounce, 0.27, ("marimba", [0.5, 1.5, 2.5, 3.5], 0.04,
                                                     0.3, 0.4))
    harmony(s, 16, b_ch, 0.05, 55, bounce, 0.25)
    arpeggio(s, "marimba", 16, b_ch, [0, 2, 1, 2, 3, 2, 1, 2], 0.5, 0.05, 55)
    for bar in range(32):
        s.drums("kick", bar, "x.....o.x.......", 0.28)
        s.drums("shaker", bar, "x.oox.oox.oox.oo", 0.085, 0.4)
        s.drums("conga", bar, "...x..x.....xx..", 0.14, -0.45, 0.15)
        s.drums("congalo", bar, "..........x....." if bar % 2 == 0 else "..x.......x....x",
                0.14, -0.3, 0.15)
        if bar >= 8:
            s.drums("wood", bar, "....x.......x.o.", 0.11, 0.5)
        if bar % 8 == 7:
            s.drums("tom", bar, "........x.x.x...", 0.16, 0.2)
            s.drums("tomlo", bar, ".........x.x.xxx", 0.17, -0.2)
    return s.master(1.0, 0.45, 0.135)


def song_ruins():
    """A dorian, 96 bpm, A B A' (24 bars): tip-toe mystery with a wink."""
    s = Loop(96, 24)
    a_ch = "Am Am D Am F G Am E"
    b_ch = "C G Dm Am F C Dm E"
    a = ("A4:.5 r:.5 C5:.5 r:.5 E5:1 D#5:.5 E5:.5 | A5:1.5 G5:.5 E5:2 |"
         " F#5:.5 r:.5 D5:.5 r:.5 F#5:1 A5:1 | E5:3 r:1 |"
         " F5:.5 r:.5 A5:.5 r:.5 C6:1 B5:.5 A5:.5 | B5:1.5 G5:.5 D5:2 |"
         " C5:.5 E5:.5 A5:.5 B5:.5 C6:1 A5:1 | B5:2 G#5:1 r:1")
    b = ("E5:2 G5:1 C6:1 | B5:2 D5:2 | F5:1.5 E5:.5 D5:1 A5:1 | E5:3 r:1 |"
         " A5:2 F5:1 C5:1 | G5:2 E5:1 C5:1 | D5:1 F5:1 A5:1 D6:1 | B5:2 r:.5 E5:.5 G#5:.5 B5:.5")
    s.melody("pluck", 0, a, 0.22, -0.2, 0.35)
    s.melody("flute", 8, b, 0.17, 0.1, 0.5)
    s.melody("pluck", 16, a, 0.20, -0.2, 0.35)
    s.melody("whistle", 16, a, 0.085, 0.3, 0.55)
    creep = [(0, 0.5, 0), (1.5, 0.5, 0), (2, 0.5, 7), (3, 0.5, "third")]
    for bar, ch in ((0, a_ch), (16, a_ch)):
        harmony(s, bar, ch, 0.045, 52, creep, 0.27)
        arpeggio(s, "marimba", bar, ch, [0, 2, 1, 2], 1.0, 0.045, 60, 0.45)
    harmony(s, 8, b_ch, 0.07, 52, [(0, 2, 0), (2.5, 1.5, 7)], 0.25)
    arpeggio(s, "bell", 8, b_ch, [0, 1, 2, 4], 1.0, 0.026, 72, 0.5, 0.5)
    for bar in range(24):
        s.drums("woodlo", bar, "x.......o.......", 0.16, -0.4, 0.3)
        s.drums("wood", bar, "....x.......x.x." if bar % 2 else "....x.......x...",
                0.12, 0.4, 0.3)
        s.drums("shaker", bar, "..o...o...o...oo", 0.08, 0.25)
        if bar >= 4:
            s.drums("kick", bar, "x.........o.....", 0.23)
        if 8 <= bar < 16:
            s.drums("congalo", bar, "......x.....x...", 0.13, -0.2, 0.3)
        if bar % 8 == 7:
            s.drums("tomlo", bar, "........x..x..x.", 0.17, 0.1, 0.4)
    return s.master(2.0, 0.65, 0.12)


def song_caves():
    """E lydian colours, 90 bpm, A B A' (20 bars): airy crystal shimmer."""
    s = Loop(90, 20)
    a_ch = "Emaj7 F# Emaj7 F# C#m7 Amaj7 F#sus F#"
    b_ch = "Amaj7 G#m7 F#m7 B7 Amaj7 G#m7 F#m7 Bsus"
    end_ch = "Emaj7 F# Amaj7 Bsus"
    a = ("B5:1.5 G#5:.5 D#6:2 | C#6:1 A#5:1 F#5:2 | G#5:.5 B5:.5 D#6:1 E6:2 |"
         " C#6:3 r:1 | E6:1.5 D#6:.5 B5:1 G#5:1 | C#6:1.5 B5:.5 G#5:2 |"
         " B5:1 C#6:1 F#5:2 | A#5:3 r:1")
    b = ("C#5:2 E5:1 G#5:1 | B4:2 D#5:1 F#5:1 | A4:1 C#5:1 E5:1.5 F#5:.5 | D#5:3 r:1 |"
         " E5:2 G#5:1 C#6:1 | B5:2 F#5:2 | A5:1 G#5:1 E5:1 C#5:1 | F#5:2 E5:2")
    end = "B5:1.5 G#5:.5 D#6:2 | C#6:1 A#5:1 F#5:2 | E6:2 C#6:2 | B5:3 r:1"
    s.melody("bell", 0, a, 0.14, -0.15, 0.55)
    s.melody("whistle", 8, b, 0.16, 0.1, 0.6)
    s.melody("bell", 16, end, 0.14, -0.15, 0.55)
    s.melody("whistle", 16, end, 0.07, 0.25, 0.6, -1)
    drift = [(0, 2.5, 0), (2.5, 0.5, 7), (3, 1, 12)]
    for bar, ch in ((0, a_ch), (8, b_ch), (16, end_ch)):
        harmony(s, bar, ch, 0.085, 56, drift, 0.21)
        order = [0, 2, 4, 5, 3, 4, 1, 2] if bar != 8 else [0, 1, 2, 3, 4, 3, 2, 1]
        arpeggio(s, "pluck", bar, ch, order, 0.5, 0.04, 68, 0.55, 0.55)
    for bar in range(20):
        s.drums("chime", bar, "x..............." if bar % 4 == 0 else "..........o.....",
                0.055, 0.6 if bar % 2 else -0.6, 0.8)
        s.drums("shaker", bar, "..o...x...o...x.", 0.07, -0.35, 0.4)
        if bar >= 4:
            s.drums("kick", bar, "x.......o.......", 0.2)
            s.drums("wood", bar, "....o.......o..o", 0.07, 0.35, 0.6)
    return s.master(2.8, 0.75, 0.115)


def song_boss():
    """D minor, 144 bpm, A A B A' (32 bars): driving, heroic, never frightening."""
    s = Loop(144, 32)
    a_ch = "Dm Dm Bb C Dm F Gm A"
    b_ch = "Gm C F Bb Gm Dm Bb A"
    a = ("D5:1 F5:.5 A5:1.5 G5:.5 F5:.5 | E5:.5 F5:.5 D5:1 r:1 A4:1 |"
         " Bb4:1 D5:.5 F5:1.5 E5:.5 D5:.5 | E5:1.5 G5:.5 C5:2 |"
         " D5:1 F5:.5 A5:1.5 Bb5:.5 A5:.5 | C6:1.5 A5:.5 F5:2 |"
         " Bb5:1 A5:1 G5:1 D5:1 | C#5:1 E5:1 A5:1.5 r:.5")
    b = ("G5:2 Bb5:1 D6:1 | C6:1.5 Bb5:.5 G5:2 | A5:2 C6:1 F5:1 | D6:3 r:1 |"
         " Bb5:1 A5:.5 G5:.5 D5:2 | F5:1 E5:.5 D5:.5 A5:2 |"
         " Bb5:.5 r:.5 Bb5:.5 r:.5 D6:1 Bb5:1 | A5:1 C#6:1 E6:1 r:1")
    s.melody("brass", 0, a, 0.14, -0.1, 0.2)
    s.melody("brass", 8, a, 0.14, -0.1, 0.2)
    s.melody("marimba", 8, a, 0.09, 0.4, 0.2)
    s.melody("flute", 16, b, 0.17, 0.15, 0.3)
    s.melody("brass", 16, b, 0.06, -0.3, 0.3, -1)
    s.melody("brass", 24, a, 0.14, -0.1, 0.2)
    s.melody("flute", 24, a, 0.07, 0.3, 0.3)
    drive = [(i * 0.5, 0.45, 12 if i in (3, 7) else 0) for i in range(8)]
    for bar, ch in ((0, a_ch), (8, a_ch), (16, b_ch), (24, a_ch)):
        harmony(s, bar, ch, 0.035, 53, drive, 0.21,
                ("brass", [1.5, 3.5], 0.028, 0.35, 0.35) if bar != 16 else None)
        arpeggio(s, "pluck", bar, ch, [0, 1, 2, 1], 0.25 if bar >= 16 else 0.5, 0.038, 62, 0.45,
                 0.15)
    for bar in range(32):
        s.drums("kick", bar, "x.....x.x.....o.", 0.32)
        s.drums("snare", bar, "....x.......x...", 0.16, 0.05, 0.15)
        s.drums("hat", bar, "x.o.x.o.x.o.x.o.", 0.085, 0.35)
        if 16 <= bar < 24 or bar >= 28:
            s.drums("tomlo", bar, "..x.......x.....", 0.14, -0.35)
        if bar % 8 == 7:
            s.drums("tom", bar, "........xx.x....", 0.2, 0.3)
            s.drums("tomlo", bar, "............xxxx", 0.22, -0.3)
    return s.master(1.1, 0.45, 0.14)


# ---------------------------------------------------------------- sound effects
def place(dur, *parts):
    """parts: (start seconds, gain, samples)."""
    out = np.zeros(int(round(dur * SR)))
    for start, gain, x in parts:
        i = int(start * SR)
        x = x[:len(out) - i]
        out[i:i + len(x)] += gain * x
    return out


def tone(f0, f1, dur, decay=None, attack=0.005, harm=(), curve=1.0, release=0.02):
    ph = sweep(f0, f1, dur, curve)
    x = np.sin(ph)
    for k, a in harm:
        x += a * np.sin(ph * k)
    return x * env(len(x), attack, decay, release)


def burst(key, dur, lo, hi, decay=None, attack=0.003, release=0.02):
    x = noise(key, dur, lo, hi)
    return x * env(len(x), attack, decay, release)


def jingle(inst, notes, step, length, dur):
    return place(dur, *[(i * step, 1.0, INSTR[inst](hz(midi(n)), length))
                        for i, n in enumerate(notes.split())])


def debris(key, dur, count, f_lo, f_hi, spread):
    r = rng(key)
    parts = []
    for i in range(count):
        f = r.uniform(f_lo, f_hi)
        t = (i / count) ** 1.3 * spread + r.uniform(0, 0.02)
        x = burst("%s%d" % (key, i), 0.09, f * 0.6, f * 1.7, 0.018)
        x = x + 0.6 * tone(f, f * 0.8, 0.09, 0.02)
        parts.append((t, r.uniform(0.4, 1.0) * (1 - 0.5 * i / count), x))
    return place(dur, *parts)


def rumble(key, dur, lo, hi, rate):
    t = tline(dur)
    return noise(key, dur, lo, hi)[:len(t)] * (0.65 + 0.35 * np.sin(TAU * rate * t))


def make_sfx():
    """name -> (samples, loudness in dB relative to the common target)."""
    out = {}
    out["jump"] = (tone(280, 640, 0.20, 0.12, harm=[(2, 0.18)], curve=0.6), 0)
    out["land"] = (place(0.16, (0, 1, tone(170, 70, 0.14, 0.045)),
                         (0, 0.5, burst("land", 0.1, 150, 1500, 0.025))), -2)
    out["step"] = (place(0.08, (0, 1, burst("step", 0.07, 250, 2200, 0.014)),
                         (0, 0.6, tone(190, 110, 0.06, 0.018))), -3)
    n = int(0.34 * SR)
    t = tline(0.34)
    whirl = noise("spin", 0.34, 500, 3800)[:n] * (0.55 + 0.45 * np.sin(TAU * 17 * t))
    out["spin"] = (place(0.34, (0, 0.8, whirl * env(n, 0.06, None, 0.16)),
                         (0, 0.5, tone(330, 760, 0.32, 0.25, 0.05, [(1.5, 0.3)], release=0.1))), -2)
    out["hurt"] = (place(0.36, (0, 1, tone(560, 300, 0.15, 0.12, harm=[(2, 0.3), (3, 0.12)])),
                         (0.13, 0.9, tone(420, 210, 0.22, 0.13, harm=[(2, 0.3), (3, 0.12)]))), 0)
    out["death"] = (jingle("pluck", "G5 E5 C5 G4", 0.16, 0.5, 0.95) +
                    place(0.95, (0.56, 0.5, tone(392, 196, 0.36, 0.3, 0.03, release=0.1))), 0)
    out["token"] = (place(0.30, (0, 0.8, bell(hz(midi("B5")), 0.1)[:int(0.08 * SR)] *
                                 env(int(0.08 * SR), 0.003, None, 0.02)),
                          (0.065, 1, partials(hz(midi("E6")), 0.23, [(1, 1, 0.08), (2, 0.25, 0.05),
                                                                  (3, 0.08, 0.03)]))), -3)
    out["relic"] = (jingle("bell", "C5 E5 G5 B5 D6 G6", 0.09, 0.8, 1.7) +
                    place(1.7, (0.45, 0.35, pad(hz(midi("C5")), 0.8)),
                          (0.45, 0.3, pad(hz(midi("G5")), 0.8))), 0)
    out["extra_life"] = (jingle("marimba", "G5 C6 E6 D6 G6", 0.1, 0.5, 0.95) +
                         0.4 * jingle("flute", "G5 C6 E6 D6 G6", 0.1, 0.12, 0.95), 0)
    out["crate_break"] = (place(0.45, (0, 1, burst("crate", 0.14, 200, 3200, 0.04)),
                                (0, 0.7, tone(210, 100, 0.12, 0.04)),
                                (0.02, 0.8, debris("crate_bits", 0.43, 8, 350, 1300, 0.26))), 0)
    boom = place(1.1, (0, 1.0, tone(150, 42, 0.8, 0.22, harm=[(2, 0.5), (3, 0.2)], curve=0.4)),
                 (0, 0.9, burst("boom", 1.0, 80, 1400, 0.22, 0.006, 0.2)),
                 (0.05, 0.4, debris("boom_bits", 0.9, 10, 250, 900, 0.55)))
    out["explosion"] = (np.tanh(1.4 * boom), 1)
    out["tnt_beep"] = (tone(988, 988, 0.13, None, 0.006, [(2, 0.12)], release=0.03), -3)
    out["bounce"] = (place(0.36, (0, 1, tone(190, 560, 0.34, 0.2, harm=[(2, 0.25)], curve=0.45) *
                                  (1 + 0.25 * np.sin(TAU * 24 * tline(0.34))))), 0)
    out["stomp"] = (place(0.22, (0, 1, tone(260, 80, 0.18, 0.06, harm=[(2, 0.3)])),
                          (0, 0.55, burst("stomp", 0.09, 300, 2500, 0.022))), 0)
    out["enemy_pop"] = (place(0.28, (0, 1, tone(300, 950, 0.09, None, 0.004)),
                              (0.07, 0.5, burst("pop", 0.2, 900, 4500, 0.05)),
                              (0.09, 0.4, tone(1320, 1760, 0.15, 0.06))), -1)
    out["spit"] = (place(0.22, (0, 0.8, tone(520, 170, 0.14, 0.07, curve=0.5)),
                         (0, 0.6, burst("spit", 0.2, 700, 3500, 0.05, 0.015))), -2)
    snort = rumble("boar", 0.7, 120, 900, 13)
    hooves = debris("hooves", 0.7, 8, 130, 260, 0.55)
    out["boar_charge"] = (snort * env(len(snort), 0.08, None, 0.2) * 0.8 + hooves +
                          0.5 * tone(95, 160, 0.7, None, 0.1, [(2, 0.6), (3, 0.3)], release=0.2), -1)
    out["checkpoint"] = (jingle("bell", "D5 A5 D6", 0.12, 0.7, 1.1) +
                         0.5 * jingle("marimba", "D5 A5 D6", 0.12, 0.4, 1.1), -1)
    out["switch"] = (place(0.24, (0, 0.8, burst("sw", 0.04, 900, 4000, 0.008)),
                           (0, 1, tone(300, 240, 0.08, 0.03)),
                           (0.08, 0.8, tone(660, 660, 0.15, 0.05, harm=[(2.4, 0.3)]))), -2)
    grind = rumble("gate", 1.2, 90, 800, 19)
    out["gate"] = (place(1.35, (0, 0.8, grind * env(len(grind), 0.1, None, 0.25)),
                         (0, 0.4, tone(82, 110, 1.2, None, 0.1, [(2, 0.5), (3, 0.3)], release=0.2)),
                         (1.12, 1.0, tone(160, 70, 0.22, 0.06))), -1)
    crack = debris("crumble", 0.8, 16, 200, 800, 0.55)
    low = rumble("crumble_low", 0.8, 80, 600, 11)
    out["crumble"] = (crack + 0.5 * low * env(len(low), 0.05, None, 0.35), -1)
    t = tline(1.3)
    ph = TAU * np.cumsum(np.interp(t, [0, 0.3, 0.8, 1.3], [95, 150, 125, 70]) *
                         (1 + 0.05 * np.sin(TAU * 27 * t))) / SR
    voice = sum(a * np.sin(k * ph) for k, a in
                [(1, 0.6), (2, 0.9), (3, 1.0), (4, 0.7), (5, 0.45), (6, 0.25), (7, 0.12)])
    voice = voice / 3 + 0.35 * noise("roar", 1.3, 250, 1500)[:len(t)]
    out["boss_roar"] = (voice * env(len(t), 0.12, None, 0.4), 1)
    out["boss_slam"] = (place(0.9, (0, 1.0, tone(130, 45, 0.6, 0.17, harm=[(2, 0.55), (3, 0.3)],
                                                 curve=0.4)),
                              (0, 0.7, burst("slam", 0.5, 120, 1800, 0.08)),
                              (0.06, 0.45, debris("slam_bits", 0.75, 9, 220, 700, 0.45))), 1)
    out["boss_hit"] = (place(0.5, (0, 1, tone(240, 90, 0.2, 0.07, harm=[(2, 0.4)])),
                             (0, 0.5, burst("bhit", 0.12, 500, 3500, 0.03)),
                             (0.02, 0.45, bell(hz(midi("A5")), 0.4)[:int(0.46 * SR)] *
                              env(int(0.46 * SR), 0.003, 0.15, 0.1))), 0)
    out["boss_defeat"] = (place(2.2, (0, 0.8, debris("defeat", 1.2, 18, 180, 800, 0.9)),
                                (0, 0.7, tone(220, 55, 1.0, 0.5, 0.02, [(2, 0.4)], release=0.2))) +
                          place(2.2, (0.85, 0.7, jingle("bell", "D5 F#5 A5 D6 F#6", 0.11, 0.8,
                                                        1.35)),
                                (1.3, 0.3, pad(hz(midi("D5")), 0.5)),
                                (1.3, 0.25, pad(hz(midi("A5")), 0.5))), 0)
    fan = "G5 G5 G5 C6 A5 C6"
    starts = [0, 0.14, 0.28, 0.44, 0.74, 0.92]
    lens = [0.11, 0.11, 0.12, 0.26, 0.16, 0.9]
    parts = []
    for name, at, ln in zip(fan.split(), starts, lens):
        parts += [(at, 0.55, brass(hz(midi(name)), ln)), (at, 0.5, marimba(hz(midi(name)), ln))]
    parts += [(0.92, 0.45, pad(hz(midi(n)), 0.8)) for n in ("C5", "E5", "G5")]
    parts += [(0.44, 0.35, bass(hz(midi("C3")), 0.4)), (0.92, 0.4, bass(hz(midi("C3")), 0.95))]
    out["level_complete"] = (place(2.3, *parts), 0)
    out["ui_move"] = (tone(720, 760, 0.06, 0.025, 0.004, [(2, 0.1)]), -7)
    out["ui_select"] = (place(0.2, (0, 0.9, tone(660, 660, 0.07, 0.04)),
                              (0.06, 1, tone(990, 990, 0.13, 0.05, harm=[(2, 0.12)]))), -4)
    out["ui_back"] = (place(0.2, (0, 0.9, tone(660, 660, 0.07, 0.04)),
                            (0.06, 1, tone(440, 440, 0.13, 0.05, harm=[(2, 0.12)]))), -4)
    return out


def finish_sfx(x, rel_db):
    """Band-limit for TV speakers, match short-term loudness, fade both ends."""
    pad_n = 1600
    x = shape(np.pad(x, (pad_n, pad_n)), 70, 8500)[pad_n:-pad_n]
    x *= env(len(x), 0.002, None, 0.012)
    win = int(0.05 * SR)
    power = np.convolve(np.pad(x, (0, max(0, win - len(x)))) ** 2, np.ones(win) / win, "valid")
    x *= 10 ** ((-15 + rel_db) / 20) / np.sqrt(power.max())
    peak = np.max(np.abs(x))
    ceil = 10 ** (-3 / 20)
    if peak > ceil:
        x *= ceil / peak
    return x


# ---------------------------------------------------------------- files
def pcm16(x, key):
    """TPDF dither, silent at the edges so one-shots start and end on zero."""
    r = rng("dither" + key)
    d = r.random(x.shape) - r.random(x.shape)
    y = np.clip(np.round(x * 32767 + d), -32767, 32767).astype("<i2")
    y[0] = y[-1] = 0
    return y


def write_wav(path, samples, channels):
    with wave.open(path, "wb") as w:
        w.setnchannels(channels)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(samples.tobytes())


def write_ogg(path, stereo):
    raw = np.round(stereo.T * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", "2",
                    "-i", "-", "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "3",
                    "-fflags", "+bitexact", "-flags:a", "+bitexact", path], input=raw, check=True)


def generate(only=None):
    os.makedirs(SFX_DIR, exist_ok=True)
    os.makedirs(MUSIC_DIR, exist_ok=True)
    sfx = make_sfx()
    assert sorted(sfx) == sorted(SFX_NAMES), set(sfx) ^ set(SFX_NAMES)
    for name in SFX_NAMES:
        write_wav(os.path.join(SFX_DIR, name + ".wav"), pcm16(finish_sfx(*sfx[name]), name), 1)
    for name in MUSIC_NAMES:
        write_ogg(os.path.join(MUSIC_DIR, name + ".ogg"), globals()["song_" + name]())


def decode(path):
    info = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "stream=channels,sample_rate",
                           "-of", "csv=p=0", path], capture_output=True, check=True, text=True)
    rate, ch = [int(v) for v in info.stdout.strip().split(",")[:2]]
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, "<f4").reshape(-1, ch).T, rate


def db(v):
    return 20 * np.log10(v + 1e-9)


def verify():
    bad, total = [], 0
    for kind, names, ext in (("sfx", SFX_NAMES, "wav"), ("music", MUSIC_NAMES, "ogg")):
        for name in names:
            path = os.path.join(ROOT, "assets", "audio", kind, name + "." + ext)
            if not os.path.exists(path):
                bad.append("missing " + path)
                continue
            size = os.path.getsize(path)
            total += size
            x, rate = decode(path)
            dur = x.shape[1] / rate
            peak = np.max(np.abs(x))
            line = "%-5s %-15s %6.2fs %7.1fkB peak %5.1f rms %5.1f" % (
                kind, name, dur, size / 1024, db(peak), db(np.sqrt(np.mean(x ** 2))))
            if peak >= 0.98:
                bad.append(name + " near clipping")
            if kind == "sfx":
                edge = max(abs(x[0, 0]), abs(x[0, -1]))
                line += " edge %.4f" % edge
                if edge > 0.001 or x.shape[0] != 1:
                    bad.append(name + " edge/channels")
            else:
                # The jump across the loop point must look like any other sample step.
                seam = np.max(np.abs(x[:, 0] - x[:, -1]))
                typical = np.percentile(np.abs(np.diff(x, axis=1)), 99.9)
                w = int(0.05 * rate)
                head, tail = db(np.sqrt(np.mean(x[:, :w] ** 2))), db(np.sqrt(np.mean(x[:, -w:] ** 2)))
                line += " seam %.4f (p99.9 step %.4f) head %.1f tail %.1f" % (seam, typical,
                                                                           head, tail)
                if seam > typical:
                    bad.append(name + " loop discontinuity")
                if not 40 <= dur <= 70:
                    bad.append(name + " duration")
            print(line)
    print("total %.2f MB" % (total / 1e6))
    if total > 8e6:
        bad.append("over 8 MB")
    print("FAIL: " + "; ".join(bad) if bad else "OK: all checks passed")
    return 1 if bad else 0


if __name__ == "__main__":
    if "--verify" not in sys.argv:
        generate()
    sys.exit(verify())

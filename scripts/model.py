"""Bit-exact Python model of the visualiser, and the generator for the VHDL test data.

Only needed if you want to change something: the generated files are already in the kit.
Requires numpy.  Run from anywhere:  python model.py
"""
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parent.parent

FS = 100e6 / 2048          # 48.828 kHz: the 100 MHz board clock divided by 2048
N = 1024                   # FFT length
STAGES = 10
BITS = 18                  # width of samples, results and twiddle factors
FULL = 2 ** (BITS - 1)
BARS = 64
HEIGHT = 480
FRAMES = 48                # frames of test music for the display


# ---------------------------------------------------------------- FFT

def twiddles():
    """cos and -sin for k = 0 .. N/2-1, clipped because +1.0 does not fit."""
    angle = 2 * np.pi * np.arange(N // 2) / N
    fixed = lambda v: np.minimum(np.round(v * FULL), FULL - 1).astype(np.int64)
    return fixed(np.cos(angle)), fixed(-np.sin(angle))


def fft(samples):
    """Radix-2 decimation in time. Every butterfly halves its result, so the output is FFT/N."""
    order = [int(f"{i:0{STAGES}b}"[::-1], 2) for i in range(N)]
    re = np.array(samples, dtype=np.int64)[order]
    im = np.zeros(N, dtype=np.int64)
    wr, wi = twiddles()
    for stage in range(STAGES):
        half = 2**stage
        a = np.array([i for i in range(N) if not i & half])
        b = a + half
        k = (a % half) * (N // (2 * half))
        tr = re[b] * wr[k] - im[b] * wi[k]
        ti = re[b] * wi[k] + im[b] * wr[k]
        ar, ai = re[a] << (BITS - 1), im[a] << (BITS - 1)
        # Add half an output step, then shift: rounds to nearest while halving.
        half_step = 1 << (BITS - 1)
        re[a], im[a] = (ar + tr + half_step) >> BITS, (ai + ti + half_step) >> BITS
        re[b], im[b] = (ar - tr + half_step) >> BITS, (ai - ti + half_step) >> BITS
        if max(re.max(), im.max()) >= FULL or min(re.min(), im.min()) < -FULL:
            raise OverflowError("FFT result does not fit")
    return re[:N // 2], im[:N // 2]


# ---------------------------------------------------------------- bar heights

def bar_edges():
    """First FFT bin of each bar: evenly spaced in pitch, and at least one bin wide."""
    edges = [1]
    for i in range(1, BARS + 1):
        ideal = 45 * (16000 / 45) ** (i / BARS) / (FS / N)
        edges.append(max(edges[-1] + 1, int(round(ideal))))
    return edges


def log2_fixed(v):
    """log2 with 4 fraction bits: position of the top bit, then the 4 bits below it."""
    if v == 0:
        return 0
    top = int(v).bit_length() - 1
    return top * 16 + (((int(v) << 4) >> top) & 15)


def bar_heights(re, im, edges):
    big, small = np.maximum(abs(re), abs(im)), np.minimum(abs(re), abs(im))
    magnitude = big + (small >> 2) + (small >> 3)      # close to sqrt(re^2 + im^2)
    loudest = [magnitude[a:b].max() for a, b in zip(edges, edges[1:])]
    # 3 pixels per 1/16 octave of level, with quiet noise cut off at the bottom.
    return [min(HEIGHT - 20, max(4, 3 * (log2_fixed(v) - 72))) for v in loudest]


def hann():
    return np.round((0.5 - 0.5 * np.cos(2 * np.pi * np.arange(N) / N)) * (FULL - 1)).astype(np.int64)


# ---------------------------------------------------------------- test signals

def music(seconds):
    """A short made-up tune: bass drum, chord notes with harmonics, and hi-hat."""
    rng = np.random.default_rng(1)
    out = np.zeros(int(seconds * FS))

    def add(start, sound):
        i = int(start * FS)
        sound = sound[:max(0, len(out) - i)]
        out[i:i + len(sound)] += sound

    t = np.arange(int(0.5 * FS)) / FS
    for beat in np.arange(0, seconds, 0.5):
        add(beat, 0.5 * np.sin(2 * np.pi * (50 * t + 6 * (1 - np.exp(-t * 25)))) * np.exp(-t * 9))
        hiss = np.diff(rng.standard_normal(len(t) + 1))
        add(beat + 0.25, 0.06 * hiss * np.exp(-t * 35))
    notes = [220, 277.2, 329.6, 440, 554.4, 659.3, 880, 1108.7]
    for i, start in enumerate(np.arange(0, seconds, 0.125)):
        f = notes[(i * 3) % len(notes)]
        tone = sum(np.sin(2 * np.pi * f * h * t) / h**1.2 for h in range(1, 13))
        add(start, 0.16 * tone * np.exp(-t * 7))
    return out / abs(out).max() * 0.9


def display_frames():
    edges, window = bar_edges(), hann()
    hop = 2 * N                                         # one picture every 42 ms
    audio = np.round(music((FRAMES * hop + N) / FS) * (FULL - 1)).astype(np.int64)
    level, peak, frames = [4] * BARS, [4] * BARS, []
    for f in range(FRAMES):
        block = audio[f * hop:f * hop + N]
        new = bar_heights(*fft((block * window) >> (BITS - 1)), edges)
        level = [max(n, old - 24) for n, old in zip(new, level)]     # rise at once, fall slowly
        peak = [max(l, old - 6) for l, old in zip(level, peak)]
        frames.append((level, peak))
    return frames


def fft_tests():
    n = np.arange(N)
    impulse = np.zeros(N, dtype=np.int64)
    impulse[1] = FULL - 1
    tone = np.round(0.9 * (FULL - 1) * np.cos(2 * np.pi * 100 * n / N)).astype(np.int64)
    rng = np.random.default_rng(2)
    noise = rng.integers(-FULL, FULL, N)
    loudest = np.where(np.cos(2 * np.pi * 37 * n / N + 0.3) >= 0, FULL - 1, -FULL)
    return [impulse, tone, noise, loudest, np.full(N, -FULL)]


# ---------------------------------------------------------------- VHDL output

def vhdl_array(values):
    values = [int(v) for v in values]
    rows = [", ".join(map(str, values[i:i + 12])) for i in range(0, len(values), 12)]
    return ",\n        ".join(rows)


def constant(name, kind, values):
    return f"    constant {name} : {kind}(0 to {len(values) - 1}) := (\n        {vhdl_array(values)});\n"


HEADER = "-- Generated by scripts/model.py. Do not edit by hand.\n"


def main():
    wr, wi = twiddles()
    (ROOT / "rtl" / "twiddle_pkg.vhd").write_text(
        HEADER + "-- W(k) = cos(2*pi*k/1024) - j*sin(2*pi*k/1024), scaled by 2**17.\n"
        "package twiddle_pkg is\n    type twiddle_array is array (natural range <>) of integer range -131072 to 131071;\n"
        + constant("TW_RE", "twiddle_array", wr) + constant("TW_IM", "twiddle_array", wi) + "end package;\n")

    tests = fft_tests()
    results = [fft(t) for t in tests]
    (ROOT / "tb" / "fft_vectors_pkg.vhd").write_text(
        HEADER + "package fft_vectors_pkg is\n    type int_array is array (natural range <>) of integer;\n"
        f"    constant N_TESTS : integer := {len(tests)};\n"
        + constant("SAMPLES", "int_array", np.concatenate(tests))
        + constant("EXPECTED_RE", "int_array", np.concatenate([r for r, _ in results]))
        + constant("EXPECTED_IM", "int_array", np.concatenate([i for _, i in results])) + "end package;\n")

    frames = display_frames()
    (ROOT / "tb" / "display_vectors_pkg.vhd").write_text(
        HEADER + "package display_vectors_pkg is\n    type int_array is array (natural range <>) of integer;\n"
        f"    constant MAX_FRAMES : integer := {FRAMES};\n"
        + constant("LEVELS", "int_array", [v for level, _ in frames for v in level])
        + constant("PEAKS", "int_array", [v for _, peak in frames for v in peak]) + "end package;\n")
    print(f"{len(tests)} FFT tests, {FRAMES} display frames")


if __name__ == "__main__":
    main()

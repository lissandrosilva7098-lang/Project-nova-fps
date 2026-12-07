#!/usr/bin/env python3
"""Generate dedicated NOVA laser sounds from Kenney CC0 stems and original sweeps."""
import argparse
from pathlib import Path
import subprocess
import wave

import numpy as np

RATE = 48_000
DEFAULT = Path(__file__).resolve().parents[2]


def take(source, family, index):
    path = source / "assets/audio/kenney" / f"{family}_{index:03}.ogg"
    raw = subprocess.check_output(("ffmpeg", "-nostdin", "-loglevel", "error",
                                    "-i", str(path), "-ar", str(RATE), "-ac", "1",
                                    "-f", "f32le", "-"))
    data = np.frombuffer(raw, dtype="<f4")
    peak = float(np.max(np.abs(data)))
    start = np.flatnonzero(abs(data) > peak * .04)[0]
    return data[max(0, start - 72):] / peak


def smooth(x, rate, attack=.003, release=.05):
    x = x.copy()
    n = min(len(x) // 3, int(attack * rate))
    m = min(len(x) // 3, int(release * rate))
    x[:n] *= np.sin(np.linspace(0, np.pi / 2, n)) ** 2
    x[-m:] *= np.cos(np.linspace(0, np.pi / 2, m)) ** 2
    return x


def source_layer(length, clip, gain, delay, speed=1.0):
    off = int(RATE * delay)
    data = np.interp(np.arange(0, len(clip), speed), np.arange(len(clip)), clip)
    data = smooth(data[:length - off], RATE)
    out = np.zeros(length)
    out[off:off + len(data)] = data * gain
    return out


def sweep(t, high, low, fall, decay, harmonics, phase_depth=0.0, modulation=90.0):
    # Exponential down-sweep; no ballistic crack or noise layer.
    f = low + (high - low) * np.exp(-t / fall)
    phase = 2 * np.pi * np.cumsum(f) / RATE
    phase += phase_depth * np.sin(2 * np.pi * modulation * t)
    x = sum(g * np.sin(h * phase) for h, g in enumerate(harmonics, 1))
    return smooth(x * np.exp(-t / decay), RATE, .004, .055)


def write_wav(path, audio, rate):
    with wave.open(str(path), "wb") as file:
        file.setparams((1, 2, rate, 0, "NONE", "not compressed"))
        file.writeframes(np.round(audio * 32767).astype("<i2").tobytes())


def write_ogg(path, audio):
    subprocess.run(("ffmpeg", "-nostdin", "-y", "-loglevel", "error", "-f", "f32le",
                    "-ar", str(RATE), "-ac", "1", "-i", "-", "-ar", "32000",
                    "-c:a", "libvorbis", "-q:a", "5", str(path)),
                   input=audio.astype("<f4").tobytes(), check=True)


def normalize(x, peak):
    return peak * x / np.max(np.abs(x))


def build(sources, output, preview=None):
    folder = output / "assets/audio/sfx/weapons"
    n = folder / "nemesis_vortex"
    z = folder / "zephyr_pulse"
    n.mkdir(parents=True, exist_ok=True)
    z.mkdir(parents=True, exist_ok=True)
    audition = []
    for i, (f, short, high) in enumerate(((1.0, 0, 1920), (1.025, 1, 2045), (.97, 2, 1880))):
        t = np.arange(int(RATE * .22)) / RATE
        # Light/blue: immediate laser zipper, high contrast, little tail.
        x = source_layer(len(t), take(sources, "laserSmall", short), .74, .0, f)
        x += source_layer(len(t), take(sources, "laserRetro", (short + 1) % 3), .21, .005, 1.15)
        x += .34 * sweep(t, high, 365, .021, .057, (1, .21, .10), .18, 128)
        x = normalize(x, .72)
        write_ogg(z / f"fire_{i + 1}.ogg", x)
        audition.extend((x, np.zeros(int(RATE * .25))))
    audition.append(np.zeros(int(RATE * .6)))
    for i, (stem, speed, high, low) in enumerate(((0, .91, 1090, 185), (1, .88, 1155, 174),
                                                  (2, .92, 1030, 193), (2, .84, 1180, 181))):
        t = np.arange(int(RATE * .31)) / RATE
        # Purple: wider charged beam, lower fundamentals and rougher harmonics.
        x = source_layer(len(t), take(sources, "laserLarge", stem), .68, .0, speed)
        x += .37 * sweep(t, high, low, .043, .095, (1, .42, .23), .50, 68 + i * 5)
        x += .12 * sweep(t, high * .72, low * 1.2, .063, .10, (1, .15), .20, 48)
        x = normalize(x, .72)
        write_wav(n / f"fire_{i + 1}.wav", x, RATE)
        audition.extend((x, np.zeros(int(RATE * .30))))
    for i, (high, low) in enumerate(((660, 126), (715, 128))):
        t = np.arange(int(RATE * .30)) / RATE
        x = .54 * sweep(t, high, low, .067, .081, (1, .44, .18), .3, 56)
        x += source_layer(len(t), take(sources, "forceField", i), .25, .015, 1.10)
        x = normalize(x, .29)
        write_wav(n / f"fire_energy_{i + 1}.wav", x, RATE)
    if preview:
        t = np.concatenate(audition)
        write_wav(preview, t, RATE)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, default=DEFAULT)
    parser.add_argument("--output", type=Path, default=DEFAULT)
    parser.add_argument("--preview", type=Path)
    args = parser.parse_args()
    build(args.source, args.output, args.preview)


if __name__ == "__main__":
    main()

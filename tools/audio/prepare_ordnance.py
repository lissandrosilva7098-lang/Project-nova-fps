#!/usr/bin/env python3
"""Convert selected CC0 game SFX recordings into short, normalized mobile OGGs.

Supply the directory containing the extracted Prepared SFX Library; see
assets/audio/ordnance/README.md. Requires FFmpeg with libvorbis and numpy.
"""
import argparse
from pathlib import Path
import subprocess

import numpy as np

RATE = 32000
# Independent source takes, rather than re-pitching one clip across every class.
CUES = {
    "sidearm": (0.25, 95, ["A_34P", "F_41P", "X_31P"]),
    "rifle": (0.29, 85, ["D_24P", "D_32P", "U_14P"]),
    "smg": (0.24, 120, ["G_20P", "G_22P", "P_16P"]),
    "precision": (0.53, 75, ["W_24P", "W_29P", "T_17P"]),
    "scatter": (0.39, 80, ["K_17P", "K_22P", "N_26P"]),
    "heavy": (0.60, 65, ["O_17P", "O_21P", "N_30P"]),
}

def prepare(input_path: Path, output_path: Path, length: float, low_cut: int) -> None:
    pcm = subprocess.check_output([
        "ffmpeg", "-nostdin", "-v", "error", "-i", str(input_path),
        "-af", f"pan=mono|c0=c0,highpass=f={low_cut}",
        "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"])
    src = np.frombuffer(pcm, dtype="<f4")
    if not src.size:
        raise ValueError(f"Audio vazio: {input_path}")
    peak = int(np.argmax(np.abs(src)))
    pre = int(RATE * .022)
    onset = max(0, peak - pre)
    count = int(length * RATE)
    out = np.zeros(count, dtype="<f4")
    take = src[onset:onset + count]
    out[:len(take)] = take
    out *= .76 / max(.001, float(np.max(np.abs(out))))
    out[:32] *= np.linspace(0.0, 1.0, 32, dtype="<f4")
    fade = int(RATE * .065)
    out[-fade:] *= np.linspace(1.0, 0.0, fade, dtype="<f4")
    subprocess.run([
        "ffmpeg", "-nostdin", "-y", "-v", "error", "-f", "f32le",
        "-ar", str(RATE), "-ac", "1", "-i", "-", "-c:a", "libvorbis",
        "-q:a", "4", "-map_metadata", "-1", str(output_path)],
        input=out.tobytes(), check=True)

def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("destination", type=Path)
    args = parser.parse_args()
    args.destination.mkdir(parents=True, exist_ok=True)
    files = {p.stem: p for p in args.source.rglob("*.wav")}
    for category, (seconds, low_cut, takes) in CUES.items():
        for index, take in enumerate(takes):
            prepare(files[take], args.destination / f"{category}_{index:03d}.ogg", seconds, low_cut)

if __name__ == "__main__":
    main()

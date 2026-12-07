#!/usr/bin/env python3
"""Prepare the five ballistic palettes from the CC0 Prepared SFX Library WAVs.

Supply the extracted library as the only argument. Keep the real attacks and
short field tails; no synthesized, interface, detonation or laser layers.
"""
import argparse
from pathlib import Path
import subprocess

import numpy as np

from prepare_weapon_personalities import OUT, RATE, save

# (takes, clip length, tail fade, high pass, body frequency/gain,
#  upper-mid clarity frequency/gain, target peak)
PROFILES = {
    "relay": (("D_24P", "D_32P", "U_14P"), .38, .09, 46, 170, 1.8, 2300, 3.4, .77),
    "lumen": (("A_34P", "F_41P", "X_31P"), .29, .07, 66, 235, .8, 3200, 2.8, .70),
    "vesper": (("G_20P", "G_22P", "P_16P"), .23, .07, 83, 285, .9, 3800, 2.1, .67),
    "meridian": (("W_24P", "W_29P", "T_17P"), .63, .12, 41, 127, 2.0, 1900, 2.3, .79),
    "caldera": (("O_17P", "O_21P", "N_30P"), .27, .09, 38, 140, 3.1, 2450, 2.2, .65),
}


def prepare(path, length, fade, hp, body, body_db, edge, edge_db, target):
    filters = (f"pan=mono|c0=c0,highpass=f={hp},"
               f"equalizer=f={body}:t=o:w=1.4:g={body_db},"
               f"equalizer=f={edge}:t=o:w=1.6:g={edge_db},lowpass=f=13500")
    pcm = subprocess.check_output([
        "ffmpeg", "-nostdin", "-v", "error", "-i", str(path), "-af", filters,
        "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"])
    src = np.frombuffer(pcm, dtype="<f4")
    # Detect the first transient arriving within the shot, rather than aligning
    # on (and possibly chopping off the attack before) its loudest later peak.
    peak = float(np.max(np.abs(src)))
    attack = int(np.flatnonzero(np.abs(src) > peak * .16)[0])
    assert peak > .001
    margin = int(.003 * RATE)
    start = max(0, attack - margin)
    cut = src[start:start + round(length * RATE)].copy()
    ramp = min(margin, len(cut) // 2, attack - start)
    if ramp:
        cut[:ramp] *= np.linspace(0, 1, ramp)
    tail = min(round(fade * RATE), len(cut) // 3)
    cut[-tail:] *= np.cos(np.linspace(0, np.pi / 2, tail)) ** 2
    cut *= target / np.max(np.abs(cut))
    return cut


def main():
    args = argparse.ArgumentParser(description=__doc__)
    args.add_argument("source", type=Path)
    files = {p.stem: p for p in args.parse_args().source.rglob("*.wav")}
    for weapon, (takes, *mix) in PROFILES.items():
        for take in takes:
            if take not in files:
                raise FileNotFoundError(f"CC0 original ausente: {take}.wav")
        for i, take in enumerate(takes, 1):
            save(weapon, f"fire_{i}", prepare(files[take], *mix))
    print(f"15 disparos preparados em {OUT}")


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Build the in-game mono weapon palettes; see the asset README for licensed inputs."""
from functools import lru_cache
from pathlib import Path
import subprocess
import sys

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
RATE = 32000
OUT = ROOT / "assets/audio/sfx/weapons"
PACKS: Path
SOURCE = ROOT / "assets/audio"

# Per-weapon: independent sets of foley and recorded first-person shots.
# (recording family, Sci-Fi accent stem, accent ratio/delay, sound length, interface stems)
FIREARMS = {
    "lumen": ("sidearm", "laserSmall", .14, .014, .27, ("tick_001", "click_003", "switch_002", "select_002")),
    "relay": ("rifle", "computerNoise", .12, .019, .33, ("switch_003", "drop_002", "click_004", "open_002")),
    "vesper": ("smg", "laserRetro", .19, .008, .22, ("tick_004", "toggle_001", "close_003", "switch_006")),
    "meridian": ("precision", "forceField", .21, .045, .52, ("scratch_001", "open_004", "switch_007", "drop_004")),
    "caldera": ("heavy", "explosionCrunch", .22, .024, .30, ("drop_003", "close_004", "scratch_004", "close_001")),
    "zephyr_pulse": ("zephyr", "laserLarge", .30, .021, .39, ("glitch_004", "confirmation_002", "toggle_004", "glitch_002")),
}


def pack(which, stem):
    return PACKS / which / "Audio" / f"{stem}.ogg"


def normal(x):
    return x / max(1e-9, float(np.max(np.abs(x))))


@lru_cache(maxsize=None)
def read(path):
    data = subprocess.check_output(("ffmpeg", "-v", "error", "-i", str(path),
                                    "-f", "f32le", "-ac", "1", "-ar", str(RATE), "-"))
    x = np.frombuffer(data, dtype="<f4")
    start = int(np.argmax(np.abs(x) > max(.001, float(np.max(np.abs(x))) * .035)))
    return normal(x[max(0, start - 48):])


def shape(x, seconds, fade=.035):
    x = np.array(x[:int(seconds * RATE)], dtype=np.float32)
    n = min(int(fade * RATE), len(x) // 2)
    x[-n:] *= np.linspace(1, 0, n)
    return x


def compose(seconds, *layers):
    mix = np.zeros(int(seconds * RATE), dtype=np.float32)
    for path, gain, delay, length in layers:
        off = int(delay * RATE)
        src = shape(read(path), min(length, seconds - delay))
        mix[off:off + len(src)] += src * gain
    # Limit transients smoothly; preserve room for simultaneously played impacts.
    return normal(np.tanh(mix * 1.2)) * .78


def save(weapon, name, signal):
    target = OUT / weapon / f"{name}.ogg"
    target.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(("ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ar", str(RATE),
                    "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", str(target)),
                   input=signal.astype("<f4").tobytes(), check=True)


def make_firearms():
    events = ("reload_start", "reload_mid", "reload_end", "equip")
    for gun, (family, accent, gain, delay, length, controls) in FIREARMS.items():
        for i in range(3):
            main = ((SOURCE / "sfx" / f"weapon_pulse_fire_{i + 1}.wav") if family == "zephyr"
                    else (SOURCE / "ordnance" / f"{family}_{i:03d}.ogg"))
            layers = [(main, .85, 0, length),
                      (pack("sci-fi-sounds", f"{accent}_{i:03d}"), gain, delay, length)]
            if gun == "caldera":
                layers.append((pack("sci-fi-sounds", f"lowFrequency_explosion_{i % 2:03d}"), .22, .015, .28))
            save(gun, f"fire_{i + 1}", compose(length, *layers))
        for i, (event, stem) in enumerate(zip(events, controls)):
            layers = [(pack("interface-sounds", stem), .52, 0, .15)]
            if gun in {"meridian", "caldera", "zephyr_pulse"}:
                layers.append((pack("sci-fi-sounds", f"{accent}_{i % 3:03d}"), .14, .028, .14))
            save(gun, event, compose(.18, *layers) * (.55 if event == "equip" else .64))
        save(gun, "dry_fire", compose(.13, (pack("interface-sounds", controls[0]), .5, 0, .12)) * .43)


def make_blades():
    for dagger in (False, True):
        blade = "vestigio_ion" if dagger else "crimson_katana"
        for i, letter in enumerate(("a", "b")):
            swing = SOURCE / "sfx" / "katana" / f"swing_{letter}.wav"
            hit = SOURCE / "sfx" / "katana" / f"impact_{letter}.wav"
            draw = f"scratch_{i + (1 if dagger else 3):03d}"
            swing_layers = [(swing, .27 if dagger else .86, 0, .12 if dagger else .29),
                            (pack("interface-sounds", draw), .46 if dagger else .25, .018, .13)]
            if dagger:
                swing_layers.append((pack("sci-fi-sounds", f"laserSmall_{i + 3:03d}"), .48, .010, .14))
            save(blade, f"fire_{i + 1}", compose(.20 if dagger else .30, *swing_layers))
            save(blade, f"impact_enemy_{i + 1}", compose(.24,
                 (hit, .44 if dagger else .85, 0, .16),
                 (pack("sci-fi-sounds", f"{'forceField' if dagger else 'impactMetal'}_{i + 2:03d}"),
                  .57 if dagger else .28, .012, .19)) * .85)
            save(blade, f"impact_metal_{i + 1}", compose(.25,
                 (pack("sci-fi-sounds", f"impactMetal_{i + (0 if dagger else 3):03d}"), .78, 0, .25)) * .72)
        save(blade, "equip", compose(.21,
             (pack("interface-sounds", "switch_004" if dagger else "scratch_005"), .55, 0, .16)) * .66)


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit("Usage: prepare_weapon_personalities.py /path/to/extracted/packs")
    PACKS = Path(sys.argv[1]).resolve()
    make_firearms()
    make_blades()

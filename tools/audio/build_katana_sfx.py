"""Original synthetic Katana SFX. No samples, dependencies, or external inputs."""
import math
from pathlib import Path
import random
import struct
import wave

RATE = 24000
OUT = Path(__file__).resolve().parents[2] / "assets/audio/sfx/katana"


def sample(name: str, seed: int, ring: bool) -> None:
    rng = random.Random(seed)
    duration = 0.23 if ring else 0.30
    out = bytearray()
    low = 0.0
    previous = 0.0
    for i in range(int(RATE * duration)):
        t = i / RATE
        raw = rng.uniform(-1.0, 1.0)
        low += 0.20 * (raw - low)
        air = raw - low
        if ring:
            click = (raw - previous) * 0.23 * math.exp(-t * 110)
            modes = 0.0
            for f, amp, decay in [(580, .15, 27), (1243, .12, 32), (2488, .11, 44), (3810, .05, 65)]:
                modes += amp * math.sin(math.tau * (f + seed % 31) * t) * math.exp(-t * decay)
            signal = click + modes + low * 0.25 * math.exp(-t * 40)
            envelope = min(1.0, t / 0.001) * max(0.0, min(1.0, (duration - t) * 44))
        else:
            p = t / duration
            pulse = math.exp(-((p - .54) / .19) ** 2)
            small_ring = math.sin(math.tau * (670 * t + 1300 * t * t)) * 0.042 * pulse
            signal = (air * .34 + low * .45) * pulse + small_ring
            envelope = math.sin(math.pi * p) ** 2
        previous = raw
        out.extend(struct.pack("<h", int(max(-1.0, min(1.0, signal * envelope)) * 32767)))
    with wave.open(str(OUT / (name + ".wav")), "wb") as result:
        result.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        result.writeframes(out)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    sample("swing_a", 577, False)
    sample("swing_b", 856, False)
    sample("impact_a", 341, True)
    sample("impact_b", 493, True)

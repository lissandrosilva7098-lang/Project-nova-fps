#!/usr/bin/env python3
"""Ambiência sonora ORIGINAL do lobby "Bastião Órion" (síntese por código, como
tools/generate_audio.py): nada de gravações nem bibliotecas de terceiros.

Saída (WAV mono, 22,05 kHz, 16 bits, em assets/audio/ambience/), em laço sem emenda
(o fim faz uma transição cruzada com o começo):
  - hub_orion_ambience.wav (8 s): ventilação técnica tonal e estável,
    sem ruído de vento, tráfego, ondas ou passagens de nave;
  - hub_sphere_hum.wav (6 s): zumbido da esfera holográfica (harmônicos com batimento),
    tocado em 3D perto do terraço.

Uso: python3 tools/generate_hub_audio.py   (só precisa de numpy)
"""
import sys
import wave
from pathlib import Path

import numpy as np

RATE = 22050
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio" / "ambience"
CROSSFADE = 1.5


def loop_seamless(x):
    """Laço sem emenda: os últimos CROSSFADE segundos se misturam ao começo."""
    n = int(CROSSFADE * RATE)
    body = x[:-n].copy()
    fade = np.linspace(0.0, 1.0, n)
    body[:n] = body[:n] * fade + x[-n:] * (1.0 - fade)
    return body


def save(name, x, peak=0.6):
    x = x / max(1e-6, np.max(np.abs(x))) * peak
    data = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    OUT.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUT / name), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(data.tobytes())
    print(f"  assets/audio/ambience/{name} {len(x) / RATE:.1f} s")


def ambience(seconds=8.0):
    """Tons inteiramente periódicos; não há faixa de ruído nem pulsos em ondas."""
    t = np.arange(int(seconds * RATE)) / RATE
    # Um motor elétrico distante: frequências estáveis, sem rajadas de volume.
    return (0.64 * np.sin(2 * np.pi * 64.0 * t)
            + 0.22 * np.sin(2 * np.pi * 96.0 * t + 0.43)
            + 0.10 * np.sin(2 * np.pi * 128.0 * t + 1.18)
            + 0.04 * np.sin(2 * np.pi * 192.0 * t + 0.62))


def sphere_hum(seconds=6.0):
    total = seconds + CROSSFADE
    t = np.arange(int(total * RATE)) / RATE
    # Harmônicos levemente desafinados (batimento) e um brilho que pulsa.
    hum = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((146.8, 0.5), (147.6, 0.4), (220.2, 0.25), (293.6, 0.12)))
    shimmer = np.sin(2 * np.pi * 1174.7 * t) * (0.5 + 0.5 * np.sin(2 * np.pi * t / seconds * 3)) * 0.05
    return loop_seamless(hum * (0.8 + 0.2 * np.sin(2 * np.pi * t / seconds * 2)) + shimmer)


def main():
    save("hub_orion_ambience.wav", ambience(), peak=0.13)
    if "--station-only" not in sys.argv:
        save("hub_sphere_hum.wav", sphere_hum(), peak=0.5)


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Ambiência sonora ORIGINAL do lobby "Bastião Órion" (síntese por código, como
tools/generate_audio.py): nada de gravações nem bibliotecas de terceiros.

Saída (WAV mono, 22,05 kHz, 16 bits, em assets/audio/ambience/), em laço sem emenda
(o fim faz uma transição cruzada com o começo):
  - hub_orion_ambience.wav (16 s): zumbido grave da cidade (drones em 55/82,5 Hz que
    respiram devagar), ruído marrom filtrado (vento e tráfego distante), "passagens"
    de naves ao longe (ruído com varredura) e sinos suaves e raros;
  - hub_sphere_hum.wav (6 s): zumbido da esfera holográfica (harmônicos com batimento),
    tocado em 3D perto do terraço.

Uso: python3 tools/generate_hub_audio.py   (só precisa de numpy)
"""
import wave
from pathlib import Path

import numpy as np

RATE = 22050
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio" / "ambience"
SEED = 20261127
CROSSFADE = 1.5


def lowpass(x, cutoff):
    """Passa-baixa de um polo (suficiente para ruído de fundo)."""
    a = np.exp(-2.0 * np.pi * cutoff / RATE)
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc = (1 - a) * v + a * acc
        y[i] = acc
    return y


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


def ambience(seconds=16.0):
    rng = np.random.default_rng(SEED)
    total = seconds + CROSSFADE
    t = np.arange(int(total * RATE)) / RATE
    # Drones graves que respiram (período = duração do laço, sem emenda).
    breath = 0.75 + 0.25 * np.sin(2 * np.pi * t / seconds)
    drone = (np.sin(2 * np.pi * 55 * t) * 0.5 + np.sin(2 * np.pi * 82.5 * t + 0.7) * 0.3
             + np.sin(2 * np.pi * 110.4 * t) * 0.12) * breath
    # Vento/tráfego: ruído marrom filtrado, com rajadas lentas.
    brown = np.cumsum(rng.normal(0, 1, t.size))
    brown -= lowpass(brown, 0.3)
    wind = lowpass(brown, 400.0)
    wind = wind / np.max(np.abs(wind)) * (0.55 + 0.45 * np.sin(2 * np.pi * t * 2 / seconds + 1.3) ** 2)
    # Passagens de naves ao longe: ruído com filtro que abre e fecha.
    passes = np.zeros_like(t)
    for start, length in ((2.5, 5.0), (10.0, 4.0)):
        k0 = int(start * RATE)
        k1 = min(t.size, k0 + int(length * RATE))
        seg = rng.normal(0, 1, k1 - k0)
        env = np.sin(np.linspace(0, np.pi, k1 - k0)) ** 2
        passes[k0:k1] += lowpass(seg, 900.0) * env
    # Sinos suaves e raros (sinal da cidade).
    chimes = np.zeros_like(t)
    for start, freq in ((4.0, 659.3), (4.35, 880.0), (12.5, 587.3)):
        k0 = int(start * RATE)
        tt = np.arange(t.size - k0) / RATE
        chimes[k0:] += (np.sin(2 * np.pi * freq * tt) + 0.3 * np.sin(2 * np.pi * freq * 2.01 * tt)) * np.exp(-tt * 1.8)
    mix = drone * 0.45 + wind * 0.5 + passes * 0.25 + chimes * 0.05
    return loop_seamless(mix)


def sphere_hum(seconds=6.0):
    total = seconds + CROSSFADE
    t = np.arange(int(total * RATE)) / RATE
    # Harmônicos levemente desafinados (batimento) e um brilho que pulsa.
    hum = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((146.8, 0.5), (147.6, 0.4), (220.2, 0.25), (293.6, 0.12)))
    shimmer = np.sin(2 * np.pi * 1174.7 * t) * (0.5 + 0.5 * np.sin(2 * np.pi * t / seconds * 3)) * 0.05
    return loop_seamless(hum * (0.8 + 0.2 * np.sin(2 * np.pi * t / seconds * 2)) + shimmer)


def main():
    save("hub_orion_ambience.wav", ambience())
    save("hub_sphere_hum.wav", sphere_hum(), peak=0.5)


if __name__ == "__main__":
    main()

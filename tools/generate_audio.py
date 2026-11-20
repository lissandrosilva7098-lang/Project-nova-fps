#!/usr/bin/env python3
"""Gera os efeitos sonoros ORIGINAIS do Projeto NOVA (síntese por código).

Nenhum som aqui vem de jogos, bibliotecas de terceiros ou gravações: cada onda
é sintetizada por fórmulas (osciladores, ruído filtrado e envelopes), com
semente fixa para o resultado ser idêntico a cada execução.

Saída: WAV mono, 44,1 kHz, 16 bits, em assets/audio/sfx/.
Uso:   python3 tools/generate_audio.py
"""
import wave
from pathlib import Path

import numpy as np

RATE = 44100
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio" / "sfx"
PEAK = 0.85


def t_axis(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def env_exp(n, attack_s=0.002, decay=8.0):
    """Ataque rápido e queda exponencial; `decay` é a constante sobre a duração total."""
    t = np.arange(n) / RATE
    attack = np.minimum(t / max(attack_s, 1e-4), 1.0)
    return attack * np.exp(-decay * t / (n / RATE))


def sweep(seconds, f0, f1, curve=2.0):
    """Seno cuja frequência vai de f0 a f1 (curva exponencial)."""
    t = t_axis(seconds)
    progress = t / seconds
    freq = f1 + (f0 - f1) * (1.0 - progress) ** curve
    phase = 2.0 * np.pi * np.cumsum(freq) / RATE
    return np.sin(phase)


def lowpass(x, cutoff_hz):
    alpha = 1.0 - np.exp(-2.0 * np.pi * cutoff_hz / RATE)
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += alpha * (v - acc)
        y[i] = acc
    return y


def highpass(x, cutoff_hz):
    return x - lowpass(x, cutoff_hz)


def noise(rng, seconds):
    return rng.uniform(-1.0, 1.0, int(RATE * seconds))


def pad(x, n):
    out = np.zeros(n)
    out[: min(len(x), n)] = x[:n]
    return out


def mix(*layers):
    n = max(len(layer) for layer in layers)
    return sum(pad(layer, n) for layer in layers)


def shaped(x, decay, attack_s=0.002):
    n = len(x)
    return x * env_exp(n, attack_s, decay)


def soft_clip(x, drive=1.5):
    return np.tanh(x * drive) / np.tanh(drive)


def normalize(x):
    peak = np.max(np.abs(x))
    return x / peak * PEAK if peak > 0 else x


def fade_edges(x, ms=3.0):
    n = int(RATE * ms / 1000.0)
    ramp = np.linspace(0.0, 1.0, n)
    x[:n] *= ramp
    x[-n:] *= ramp[::-1]
    return x


def save(name, x):
    OUT.mkdir(parents=True, exist_ok=True)
    data = (fade_edges(normalize(x)) * 32767.0).astype("<i2")
    with wave.open(str(OUT / f"{name}.wav"), "wb") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(RATE)
        handle.writeframes(data.tobytes())


# --- Sons ----------------------------------------------------------------

def pulse_fire(rng, variation):
    f0 = 2100.0 + variation * 140.0
    zap = shaped(sweep(0.20, f0, 260.0 + variation * 20.0, 2.5), 7.0)
    zap2 = shaped(sweep(0.20, f0 * 2.0, 520.0, 2.5), 11.0) * 0.35
    thump = shaped(sweep(0.16, 130.0, 48.0, 1.5), 9.0) * 0.9
    crack = shaped(highpass(noise(rng, 0.04), 2500.0), 60.0, 0.0005) * 0.7
    tail = shaped(lowpass(noise(rng, 0.22), 1400.0), 14.0) * 0.18
    return soft_clip(mix(zap, zap2, thump, crack, tail), 1.3)


def impact_world(rng, variation):
    burst = shaped(lowpass(noise(rng, 0.14), 4200.0 - variation * 700.0), 26.0, 0.0005)
    ping = shaped(sweep(0.12, 900.0 + variation * 180.0, 380.0, 2.0), 22.0) * 0.5
    sparks = shaped(highpass(noise(rng, 0.10), 5000.0), 40.0, 0.0005) * 0.45
    return mix(burst, ping, sparks)


def impact_enemy(rng, variation):
    thud = shaped(sweep(0.16, 190.0 - variation * 20.0, 62.0, 1.8), 14.0) * 1.0
    body = shaped(lowpass(noise(rng, 0.12), 1800.0), 24.0, 0.0005) * 0.6
    sparkle = shaped(sweep(0.09, 3000.0, 1900.0, 1.2), 30.0) * 0.35
    return mix(thud, body, sparkle)


def hit_marker(_rng):
    tick = shaped(sweep(0.05, 2400.0, 1700.0, 1.0), 40.0, 0.0005)
    return tick


def enemy_hurt(rng):
    t = t_axis(0.22)
    fm = np.sin(2.0 * np.pi * 70.0 * t)
    phase = 2.0 * np.pi * np.cumsum(420.0 - 240.0 * (t / 0.22)) / RATE + 3.0 * fm
    buzz = shaped(np.sin(phase), 9.0, 0.001)
    grit = shaped(highpass(noise(rng, 0.22), 1800.0), 18.0) * 0.25
    return soft_clip(mix(buzz, grit), 1.6)


def enemy_kill(rng):
    fall = shaped(sweep(0.55, 1100.0, 55.0, 2.2), 4.2)
    fm = shaped(sweep(0.55, 340.0, 40.0, 2.0), 5.0) * 0.5
    burst = shaped(lowpass(noise(rng, 0.30), 2600.0), 10.0, 0.001) * 0.7
    zap = shaped(highpass(noise(rng, 0.06), 3500.0), 45.0, 0.0005) * 0.5
    return soft_clip(mix(fall, fm, burst, zap), 1.4)


def reload_start(rng):
    click = shaped(highpass(noise(rng, 0.03), 1500.0), 70.0, 0.0005)
    whine = shaped(sweep(0.28, 320.0, 980.0, 1.0), 3.0, 0.02) * 0.55
    clunk = shaped(sweep(0.08, 210.0, 90.0, 1.5), 30.0, 0.0005) * 0.8
    out = mix(click, clunk)
    return mix(out, np.concatenate([np.zeros(int(RATE * 0.05)), whine]))


def reload_end(rng):
    clack1 = shaped(highpass(noise(rng, 0.04), 1200.0), 55.0, 0.0005)
    thump = shaped(sweep(0.10, 240.0, 80.0, 1.5), 28.0, 0.0005) * 0.9
    chime = shaped(sweep(0.22, 1320.0, 1260.0, 1.0), 12.0, 0.004) * 0.55
    first = mix(clack1, thump)
    second = np.concatenate([np.zeros(int(RATE * 0.09)), mix(clack1 * 0.8, thump * 0.6)])
    third = np.concatenate([np.zeros(int(RATE * 0.16)), chime])
    return mix(first, second, third)


def dry_fire(rng):
    click = shaped(highpass(noise(rng, 0.04), 1800.0), 80.0, 0.0003)
    tick = shaped(sweep(0.05, 1500.0, 900.0, 1.0), 60.0, 0.0003) * 0.4
    return mix(click, tick)


def player_hurt(rng):
    thump = shaped(sweep(0.22, 150.0, 55.0, 1.6), 9.0, 0.001)
    crunch = shaped(soft_clip(lowpass(noise(rng, 0.25), 1500.0), 4.0), 12.0, 0.001) * 0.6
    zap = shaped(sweep(0.14, 900.0, 300.0, 1.5), 16.0) * 0.4
    return mix(thump, crunch, zap)


def main():
    rng = np.random.default_rng(20240614)
    for index in range(3):
        save(f"weapon_pulse_fire_{index + 1}", pulse_fire(rng, index))
    for index in range(2):
        save(f"impact_world_{index + 1}", impact_world(rng, index))
        save(f"impact_enemy_{index + 1}", impact_enemy(rng, index))
    save("hit_marker", hit_marker(rng))
    save("enemy_hurt", enemy_hurt(rng))
    save("enemy_kill", enemy_kill(rng))
    save("weapon_reload_start", reload_start(rng))
    save("weapon_reload_end", reload_end(rng))
    save("weapon_dry_fire", dry_fire(rng))
    save("player_hurt", player_hurt(rng))
    for path in sorted(OUT.glob("*.wav")):
        print(f"{path.name}: {path.stat().st_size / 1024:.1f} KB")


if __name__ == "__main__":
    main()

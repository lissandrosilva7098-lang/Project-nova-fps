#!/usr/bin/env python3
"""Pacote de áudio da arma Vórtice Nêmesis (design sonoro em camadas, reprodutível).

Cada som é uma MISTURA de:
  - amostras CC0 do Kenney (Starter Kit FPS: estalos, mecânica, impactos), usadas como
    transiente ou textura — cópias em tools/audio/sources/kenney_starter_kit_fps/
    (licença e README originais ao lado; ver ASSET_CREDITS.md);
  - camadas sintetizadas ORIGINAIS: grave/sub (thump com queda de altura), corpo
    (ruído filtrado + saturação), estalo, energia (varredura descendente com
    harmônicos e grão de "plasma"), ressonâncias metálicas e cauda curta (reverb).

Saída: WAV mono 16 bit 48 kHz em assets/audio/sfx/weapons/<id_da_arma>/ com os nomes
do contrato da Fase 02.4. Pico em -1 dBFS e loudness igual dentro de cada grupo
(variações de disparo, impactos...). Semente fixa: resultado idêntico a cada execução.

Uso (numpy, scipy e soundfile, gratuitos via pip):
    python -I tools/audio/build_weapon_sounds.py            # gera os WAV
    python -I tools/audio/build_weapon_sounds.py --report   # só mede os arquivos gerados
    python -I tools/audio/build_weapon_sounds.py --spectrogram docs/capturas/fase02_4/audio_espectrograma.png
"""
import sys
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy import signal

ROOT = Path(__file__).resolve().parents[2]
SOURCES = Path(__file__).resolve().parent / "sources" / "kenney_starter_kit_fps"
WEAPON_ID = "nemesis_vortex"
OUT = ROOT / "assets" / "audio" / "sfx" / "weapons" / WEAPON_ID
OLD_FIRE = [ROOT / f"assets/audio/sfx/weapon_pulse_fire_{i}.wav" for i in (1, 2, 3)]
RATE = 48000
PEAK_DBFS = -1.0
SEED = 2404


# ---------------------------------------------------------------- utilidades

def secs(n):
    return n / RATE


def n_of(seconds):
    return int(round(seconds * RATE))


def t_axis(seconds):
    return np.arange(n_of(seconds)) / RATE


def load_source(name, gain=1.0):
    """Amostra CC0: mono, 48 kHz, sem DC."""
    data, rate = sf.read(SOURCES / name, always_2d=True)
    mono = data.mean(axis=1)
    if rate != RATE:
        g = np.gcd(int(rate), RATE)
        mono = signal.resample_poly(mono, RATE // g, int(rate) // g)
    mono = mono - np.mean(mono)
    peak = np.max(np.abs(mono)) or 1.0
    return mono / peak * gain


def segment(x, start, end):
    return x[n_of(start):n_of(end)].copy()


def repitch(x, factor):
    """Muda altura e duração juntas (como tocar mais devagar/rápido). factor < 1 = mais grave."""
    up, down = 1000, int(round(1000 * factor))
    g = np.gcd(up, down)
    return signal.resample_poly(x, up // g, down // g)


def sos_filter(x, kind, freq, order=4):
    sos = signal.butter(order, freq, btype=kind, fs=RATE, output="sos")
    return signal.sosfilt(sos, x)


def lp(x, f, order=4):
    return sos_filter(x, "lowpass", f, order)


def hp(x, f, order=4):
    return sos_filter(x, "highpass", f, order)


def bp(x, lo, hi, order=3):
    return sos_filter(x, "bandpass", (lo, hi), order)


def env(n, attack=0.001, decay=0.08, hold=0.0, curve=1.0):
    """Envoltória: ataque linear, sustentação e queda exponencial (constante `decay` em s)."""
    t = np.arange(n) / RATE
    a = np.clip(t / max(attack, 1e-5), 0.0, 1.0)
    d = np.exp(-np.maximum(t - attack - hold, 0.0) / max(decay, 1e-4)) ** curve
    return a * d


def shaped(x, attack=0.001, decay=0.08, hold=0.0):
    return x * env(len(x), attack, decay, hold)


def pad(x, n):
    out = np.zeros(n)
    m = min(len(x), n)
    out[:m] = x[:m]
    return out


def place(x, offset_s, n):
    out = np.zeros(n)
    o = n_of(offset_s)
    m = max(0, min(len(x), n - o))
    out[o:o + m] = x[:m]
    return out


def mix(n, *layers):
    """layers: (sinal, ganho, deslocamento_em_s)."""
    out = np.zeros(n)
    for x, gain, offset in layers:
        out += place(x, offset, n) * gain
    return out


def saturate(x, drive=2.0):
    return np.tanh(x * drive) / np.tanh(drive)


def noise(rng, seconds):
    return rng.standard_normal(n_of(seconds))


def pink(rng, seconds):
    """Ruído rosa aproximado (filtro de Paul Kellet simplificado por IIR)."""
    w = noise(rng, seconds)
    b = [0.049922035, -0.095993537, 0.050612699, -0.004408786]
    a = [1, -2.494956002, 2.017265875, -0.522189400]
    return signal.lfilter(b, a, w) * 8.0


def sweep(seconds, f0, f1, curve=3.0, phase=0.0):
    """Seno com frequência caindo de f0 a f1 (queda exponencial controlada por `curve`)."""
    t = t_axis(seconds)
    p = t / seconds
    freq = f1 + (f0 - f1) * np.exp(-curve * p)
    ph = phase + 2.0 * np.pi * np.cumsum(freq) / RATE
    return np.sin(ph), freq


def sub_thump(seconds, f0, f1, decay, drive=1.6):
    s, _ = sweep(seconds, f0, f1, curve=6.0)
    return saturate(s * env(len(s), 0.0015, decay), drive)


def resonator(x, freqs, q, decays, rng):
    """Banco de ressonâncias inarmônicas excitado por `x` (som de metal, sem bipe puro)."""
    out = np.zeros(len(x))
    for f, d in zip(freqs, decays):
        b, a = signal.iirpeak(f * (1.0 + rng.uniform(-0.01, 0.01)), q, fs=RATE)
        ring = signal.lfilter(b, a, x)
        out += ring * env(len(x), 0.0005, d)
    return out


def reverb(x, seconds=0.32, damp=4500.0, mix_amount=0.18, rng=None):
    """Cauda curta: convolução com ruído decrescente filtrado (sala metálica pequena)."""
    rng = rng or np.random.default_rng(SEED)
    ir = noise(rng, seconds) * env(n_of(seconds), 0.004, seconds / 6.0)
    ir = lp(ir, damp, 2)
    ir[: n_of(0.006)] *= 0.2  # pré-atraso suave: o transiente continua seco
    ir /= np.sqrt(np.sum(ir ** 2))
    wet = signal.fftconvolve(x, ir)[: len(x) + len(ir)]
    dry = pad(x, len(wet))
    return dry + wet * mix_amount


def finish(x, tail_db=-60.0, fade_in=0.0005, fade_out=0.012):
    """Tira DC, corta silêncio no começo e no fim e aplica fades sem clique."""
    x = hp(x, 25.0, 2)
    peak = np.max(np.abs(x)) or 1.0
    thr = peak * 10 ** (tail_db / 20.0)
    idx = np.nonzero(np.abs(x) > thr)[0]
    if len(idx):
        x = x[max(0, idx[0] - n_of(0.0005)): idx[-1] + 1]
    fi, fo = max(1, n_of(fade_in)), max(1, n_of(fade_out))
    x[:fi] *= np.linspace(0.0, 1.0, fi)
    x[-fo:] *= np.linspace(1.0, 0.0, fo) ** 2
    return x


def loudness(x):
    """Loudness de curto prazo: maior RMS em janela de 50 ms (dB)."""
    w = n_of(0.05)
    if len(x) <= w:
        return 20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-12)
    sq = np.convolve(x ** 2, np.ones(w) / w, mode="valid")
    return 10 * np.log10(np.max(sq) + 1e-12)


def peak_normalize(x, dbfs=PEAK_DBFS):
    return x / (np.max(np.abs(x)) or 1.0) * 10 ** (dbfs / 20.0)


def level_group(sounds):
    """Pico em -1 dBFS e a mesma loudness em todas as variações do grupo."""
    sounds = {k: peak_normalize(v) for k, v in sounds.items()}
    target = min(loudness(v) for v in sounds.values())
    return {k: v * 10 ** ((target - loudness(v)) / 20.0) for k, v in sounds.items()}


# ---------------------------------------------------------------- desenho dos sons

class Sources:
    def __init__(self):
        self.blaster = load_source("blaster.ogg")
        self.repeater = load_source("blaster_repeater.ogg")
        self.hurt = load_source("enemy_hurt.ogg")
        self.destroy = load_source("enemy_destroy.ogg")
        self.mech = load_source("weapon_change.ogg")
        self.land = load_source("land.ogg")


def energy_layer(rng, seconds, f0, f1, grit=0.35):
    """Varredura descendente com harmônicos, modulação rápida ("plasma") e ruído que
    acompanha a altura. Faixa limitada e envoltória curta: energia, não apito."""
    s1, freq = sweep(seconds, f0, f1, curve=4.0)
    s2, _ = sweep(seconds, f0 * 2.01, f1 * 2.01, curve=4.0, phase=0.7)
    s3, _ = sweep(seconds, f0 * 2.98, f1 * 2.98, curve=4.0, phase=1.9)
    tone = s1 + 0.55 * s2 + 0.3 * s3
    t = t_axis(seconds)
    am = 1.0 + 0.6 * np.sin(2 * np.pi * (55 + 30 * rng.random()) * t + rng.random() * 6)
    hiss = bp(noise(rng, seconds), 600, 5200, 2) * (freq / f0)
    out = saturate(tone * am * 0.5, 2.5) + hiss * grit
    return lp(out, 6500, 2) * env(len(out), 0.002, seconds / 4.5)


def fire(src, k):
    """Disparo principal: sub + corpo + estalo (CC0) + energia + cauda."""
    rng = np.random.default_rng(SEED + 10 + k)
    pitch = (1.0, 0.965, 1.03, 0.985)[k]
    n = n_of(0.56)
    sub = sub_thump(0.30, 92 * pitch, 41 * pitch, 0.07, drive=2.6)
    body = saturate(bp(pink(rng, 0.25), 140, 1900, 2) * env(n_of(0.25), 0.001, 0.045), 2.2)
    crack_sample = hp(segment(src.repeater, 0.0, 0.035 + 0.004 * k), 1400) * env(n_of(0.035 + 0.004 * k), 0.0002, 0.012)
    click = hp(noise(rng, 0.004), 3000) * env(n_of(0.004), 0.0001, 0.0012)
    blaster_body = shaped(lp(repitch(segment(src.blaster, 0.0, 0.18), 0.62 * pitch), 2600), 0.001, 0.06)
    energy = energy_layer(rng, 0.24, (760 + 40 * k) * pitch, 150 * pitch, grit=0.4)
    dry = mix(n, (sub, 0.42, 0.0), (body, 0.95, 0.0), (crack_sample, 0.9, 0.0), (click, 0.5, 0.0),
              (blaster_body, 0.55, 0.002), (energy, 0.42, 0.004))
    dry = saturate(dry * 1.1, 1.3)
    wet = reverb(dry, 0.30, 4200, 0.16, rng)
    return finish(wet[:n], tail_db=-58)


def fire_energy(src, k):
    """Camada de energia/cauda (opcional, por cima do disparo): rodamoinho que desce."""
    rng = np.random.default_rng(SEED + 30 + k)
    n = n_of(0.55)
    swirl = energy_layer(rng, 0.42, 520 + 90 * k, 95, grit=0.6)
    t = t_axis(0.42)
    phaser = np.sin(2 * np.pi * (7.5 + 2 * k) * t) * 0.5 + 0.5
    swirl = swirl * (0.6 + 0.4 * phaser)
    tail = shaped(lp(repitch(segment(src.blaster, 0.05, 0.40), 0.55 + 0.05 * k), 1800), 0.01, 0.14)
    hum = sub_thump(0.45, 70, 48, 0.16, drive=1.2)
    dry = mix(n, (swirl, 0.8, 0.0), (tail, 0.45, 0.0), (hum, 0.35, 0.0))
    return finish(reverb(dry, 0.32, 3600, 0.22, rng)[:n])


def impact_projectile(src, k):
    """Detonação do projétil de energia: sub + estouro + crepitar de plasma."""
    rng = np.random.default_rng(SEED + 50 + k)
    n = n_of(0.46)
    sub = sub_thump(0.30, 85 - 8 * k, 36, 0.09, drive=2.0)
    burst = saturate(bp(pink(rng, 0.2), 180, 3200, 2) * env(n_of(0.2), 0.0008, 0.04), 2.5)
    boom = shaped(lp(repitch(segment(src.destroy, 0.0, 0.16), 0.78 - 0.06 * k), 3000), 0.001, 0.07)
    crackle = np.zeros(n_of(0.3))
    for _ in range(26):
        p = rng.integers(0, len(crackle) - 200)
        crackle[p:p + 120] += hp(noise(rng, 0.0025), 2500)[:120] * rng.uniform(0.2, 1.0)
    crackle *= env(len(crackle), 0.01, 0.07)
    zap = energy_layer(rng, 0.12, 900, 220, grit=0.5)
    dry = mix(n, (sub, 0.5, 0.0), (burst, 0.9, 0.0), (boom, 0.8, 0.0), (crackle, 0.4, 0.01), (zap, 0.3, 0.0))
    return finish(reverb(saturate(dry, 1.2), 0.28, 4000, 0.2, rng)[:n])


def impact_metal(src, k):
    """Projétil em metal: estalo + ressonâncias inarmônicas curtas + baque."""
    rng = np.random.default_rng(SEED + 70 + k)
    n = n_of(0.40)
    excite = np.zeros(n)
    excite[: n_of(0.003)] = hp(noise(rng, 0.003), 800)
    modes = np.array([1.0, 2.37, 3.61, 5.19, 6.93]) * (820 + 160 * k)
    ring = resonator(excite, modes, 38, [0.11, 0.07, 0.05, 0.035, 0.025], rng)
    ring = ring / (np.max(np.abs(ring)) or 1.0)
    thud = sub_thump(0.16, 140, 70, 0.035, drive=1.5)
    snap = hp(segment(src.hurt, 0.0, 0.05), 1200) * env(n_of(0.05), 0.0002, 0.012)
    land = repitch(src.land, 0.9) * 1.0
    grit = bp(noise(rng, 0.08), 2500, 9000, 2) * env(n_of(0.08), 0.0003, 0.012)
    dry = mix(n, (ring, 0.9, 0.0), (thud, 0.28, 0.0), (snap, 0.7, 0.0), (land, 0.5, 0.0), (grit, 0.5, 0.0))
    return finish(reverb(dry, 0.25, 6000, 0.14, rng)[:n])


def impact_enemy(src, k):
    """Projétil em inimigo (armadura + energia): baque grave, estalo abafado, chiado curto."""
    rng = np.random.default_rng(SEED + 90 + k)
    n = n_of(0.38)
    thud = sub_thump(0.22, 110 - 10 * k, 52, 0.06, drive=2.2)
    crunch = saturate(lp(pink(rng, 0.12), 1400, 2) * env(n_of(0.12), 0.0006, 0.03), 3.0)
    hurt = shaped(lp(repitch(src.hurt, 0.82 + 0.05 * k), 3500), 0.0005, 0.05)
    sizzle = bp(noise(rng, 0.14), 1800, 7000, 2) * env(n_of(0.14), 0.002, 0.03)
    sizzle *= 0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 90 * t_axis(0.14)))
    dry = mix(n, (thud, 0.5, 0.0), (crunch, 0.9, 0.0), (hurt, 0.7, 0.003), (sizzle, 0.3, 0.006))
    return finish(reverb(dry, 0.22, 3800, 0.12, rng)[:n])


def mech_click(src, start, end, factor=1.0, gain=1.0):
    seg = segment(src.mech, start, end)
    if factor != 1.0:
        seg = repitch(seg, factor)
    return seg * env(len(seg), 0.0002, 0.03) * gain


def reload_start(src):
    """Trava solta + cartucho desliza para fora + energia baixando."""
    rng = np.random.default_rng(SEED + 110)
    n = n_of(0.50)
    unlatch = mech_click(src, 0.09, 0.16, 0.8)
    slide = bp(pink(rng, 0.18), 400, 3500, 2) * env(n_of(0.18), 0.06, 0.04)
    thump = sub_thump(0.12, 120, 70, 0.03, 1.2)
    down, _ = sweep(0.35, 420, 70, curve=2.5)
    down = saturate(down * 0.6, 2.0) * env(n_of(0.35), 0.005, 0.09)
    hiss = bp(noise(rng, 0.35), 900, 4000, 2) * env(n_of(0.35), 0.002, 0.07)
    dry = mix(n, (unlatch, 1.0, 0.0), (thump, 0.25, 0.0), (slide, 0.35, 0.05), (down, 0.18, 0.02), (hiss, 0.12, 0.02))
    return finish(reverb(dry, 0.2, 5000, 0.1, rng)[:n])


def reload_mid(src):
    """Cartucho novo entrando: deslize curto e encaixe metálico."""
    rng = np.random.default_rng(SEED + 120)
    n = n_of(0.40)
    slide = bp(pink(rng, 0.14), 500, 4500, 2) * np.linspace(0.2, 1.0, n_of(0.14))
    clack = mech_click(src, 0.26, 0.34, 0.9, 1.0)
    thud = sub_thump(0.14, 150, 75, 0.035, 1.4)
    excite = np.zeros(n_of(0.2))
    excite[:60] = hp(noise(rng, 0.00125), 1000)[:60]
    ring = resonator(excite, [1650, 3900, 6100], 30, [0.04, 0.025, 0.018], rng)
    ring /= np.max(np.abs(ring)) or 1.0
    dry = mix(n, (slide, 0.3, 0.0), (clack, 1.0, 0.14), (thud, 0.3, 0.14), (ring, 0.2, 0.14))
    return finish(reverb(dry, 0.2, 5000, 0.1, rng)[:n])


def reload_end(src):
    """Trava fecha + energia sobe (carga do núcleo) + estalo final."""
    rng = np.random.default_rng(SEED + 130)
    n = n_of(0.58)
    lock = mech_click(src, 0.26, 0.34, 1.05)
    up_t = t_axis(0.36)
    freq = 90 + 520 * (up_t / 0.36) ** 1.6
    ph = 2 * np.pi * np.cumsum(freq) / RATE
    up = saturate(np.sin(ph) + 0.4 * np.sin(2 * ph + 0.5) + 0.2 * np.sin(3 * ph), 2.0)
    up *= np.clip(up_t / 0.3, 0, 1) * np.exp(-np.maximum(up_t - 0.3, 0) / 0.02)
    up = lp(up, 4000, 2)
    hum = sub_thump(0.4, 60, 55, 0.14, 1.2) * np.clip(np.arange(n_of(0.4)) / n_of(0.25), 0, 1)
    snap = mech_click(src, 0.09, 0.16, 1.2, 0.8)
    dry = mix(n, (lock, 1.0, 0.0), (up, 0.16, 0.06), (hum, 0.3, 0.06), (snap, 0.7, 0.40))
    return finish(reverb(dry, 0.25, 4500, 0.14, rng)[:n])


def equip(src):
    """Empunhar: manuseio (mecânica) + núcleo acordando (zumbido grave que sobe)."""
    rng = np.random.default_rng(SEED + 140)
    n = n_of(0.60)
    handle = mech_click(src, 0.0, 0.16, 0.85, 0.9)
    t = t_axis(0.45)
    freq = 55 + 70 * (t / 0.45)
    ph = 2 * np.pi * np.cumsum(freq) / RATE
    wake = saturate(np.sin(ph) + 0.5 * np.sin(2 * ph) + 0.25 * np.sin(4 * ph + 1.0), 2.2)
    wake *= np.clip(t / 0.25, 0, 1) * env(len(t), 0.001, 0.2)
    shimmer = bp(noise(rng, 0.45), 2000, 6000, 2) * np.clip(t / 0.3, 0, 1) * env(len(t), 0.001, 0.12)
    clack = mech_click(src, 0.26, 0.34, 1.0, 0.8)
    dry = mix(n, (handle, 0.9, 0.0), (wake, 0.22, 0.05), (shimmer, 0.06, 0.08), (clack, 0.9, 0.36))
    return finish(reverb(dry, 0.25, 4500, 0.14, rng)[:n])


def dry_fire(src):
    """Gatilho sem munição: estalo seco + faísca elétrica curta (sem tom)."""
    rng = np.random.default_rng(SEED + 150)
    n = n_of(0.16)
    click = mech_click(src, 0.26, 0.31, 1.3)
    fizz = bp(noise(rng, 0.06), 2500, 8000, 2) * env(n_of(0.06), 0.001, 0.012)
    thud = sub_thump(0.06, 160, 100, 0.012, 1.2)
    dry = mix(n, (click, 1.0, 0.0), (fizz, 0.22, 0.004), (thud, 0.3, 0.0))
    return finish(dry[:n])


def build_all() -> dict:
    src = Sources()
    groups = [
        {f"fire_{k + 1}": fire(src, k) for k in range(4)},
        {f"fire_energy_{k + 1}": fire_energy(src, k) for k in range(2)},
        {f"impact_projectile_{k + 1}": impact_projectile(src, k) for k in range(2)},
        {f"impact_metal_{k + 1}": impact_metal(src, k) for k in range(3)},
        {f"impact_enemy_{k + 1}": impact_enemy(src, k) for k in range(3)},
        {"reload_start": reload_start(src), "reload_mid": reload_mid(src), "reload_end": reload_end(src)},
        {"equip": equip(src)},
        {"dry_fire": dry_fire(src)},
    ]
    sounds = {}
    for group in groups:
        sounds.update(level_group(group))
    OUT.mkdir(parents=True, exist_ok=True)
    for name, x in sounds.items():
        sf.write(OUT / f"{name}.wav", np.clip(x, -1.0, 1.0), RATE, subtype="PCM_16")
    return sounds


# ---------------------------------------------------------------- medição

def metrics(path: Path) -> dict:
    x, rate = sf.read(path, always_2d=True)
    m = x.mean(axis=1)
    spec = np.abs(np.fft.rfft(m)) ** 2
    freqs = np.fft.rfftfreq(len(m), 1.0 / rate)
    total = np.sum(spec) or 1.0
    return {
        "arquivo": path.name, "canais": x.shape[1], "taxa": rate,
        "duracao_s": len(m) / rate,
        "pico_dbfs": 20 * np.log10(np.max(np.abs(m)) + 1e-12),
        "rms_dbfs": 20 * np.log10(np.sqrt(np.mean(m ** 2)) + 1e-12),
        "loud_50ms_db": loudness(m) if rate == RATE else float("nan"),
        "centroide_hz": float(np.sum(spec * freqs) / total),
        "abaixo_150hz_pct": float(100 * np.sum(spec[freqs < 150]) / total),
    }


def report(paths) -> None:
    print(f"{'arquivo':26s} {'dur(s)':>6s} {'pico':>6s} {'RMS':>6s} {'cent(Hz)':>8s} {'<150Hz':>7s}  formato")
    for p in paths:
        r = metrics(p)
        print(f"{r['arquivo']:26s} {r['duracao_s']:6.3f} {r['pico_dbfs']:6.1f} {r['rms_dbfs']:6.1f} "
              f"{r['centroide_hz']:8.0f} {r['abaixo_150hz_pct']:6.1f}%  {r['canais']}ch {r['taxa']} Hz")


def spectrogram(png: Path) -> None:
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    pairs = [("ANTES: weapon_pulse_fire_1 (Pulso Zéfiro)", OLD_FIRE[0]),
             ("DEPOIS: nemesis_vortex/fire_1", OUT / "fire_1.wav"),
             ("DEPOIS: nemesis_vortex/impact_projectile_1", OUT / "impact_projectile_1.wav")]
    fig, axes = plt.subplots(2, 2, figsize=(13, 8))
    for ax, (title, path) in zip([axes[0, 0], axes[0, 1], axes[1, 0]], pairs):
        x, rate = sf.read(path, always_2d=True)
        m = x.mean(axis=1)
        f, t, s = signal.spectrogram(m, fs=rate, nperseg=1024, noverlap=896)
        ax.pcolormesh(t, f, 10 * np.log10(s + 1e-12), shading="auto", vmin=-120, vmax=-30, cmap="magma")
        ax.set_yscale("symlog", linthresh=200)
        ax.set_ylim(20, rate / 2)
        ax.set_xlim(0, 0.6)
        ax.axhline(150, color="cyan", lw=0.8, ls="--")
        ax.set_title(title, fontsize=10)
        ax.set_xlabel("tempo (s)")
        ax.set_ylabel("Hz (linha ciano = 150 Hz)")
    ax = axes[1, 1]
    for label, path, color in (("antes: weapon_pulse_fire_1", OLD_FIRE[0], "tab:blue"),
                               ("depois: fire_1", OUT / "fire_1.wav", "tab:red")):
        x, rate = sf.read(path, always_2d=True)
        f, p = signal.welch(x.mean(axis=1), fs=rate, nperseg=2048)
        ax.semilogx(f, 10 * np.log10(p + 1e-14), label=label, color=color)
    ax.axvline(150, color="cyan", lw=0.8, ls="--")
    ax.set_xlim(20, 24000)
    ax.set_title("Espectro médio (Welch): disparo antes × depois", fontsize=10)
    ax.set_xlabel("Hz")
    ax.set_ylabel("dB/Hz")
    ax.legend()
    fig.tight_layout()
    png.parent.mkdir(parents=True, exist_ok=True)
    fig.savefig(png, dpi=90)
    print("espectrograma:", png)


if __name__ == "__main__":
    if "--report" not in sys.argv and "--spectrogram" not in sys.argv:
        build_all()
    generated = sorted(OUT.glob("*.wav"))
    report(generated + OLD_FIRE)
    total = sum(p.stat().st_size for p in generated)
    print(f"{len(generated)} arquivos, {total / 1024:.0f} KiB em WAV PCM 16 bit")
    if "--spectrogram" in sys.argv:
        spectrogram(ROOT / sys.argv[sys.argv.index("--spectrogram") + 1])

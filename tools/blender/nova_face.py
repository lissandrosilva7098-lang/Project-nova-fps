"""Rosto, pele, olhos e cabelo do protagonista v3 (texturas e malhas procedurais).

Tudo ORIGINAL do Projeto NOVA (gerado por código): a pele é pintada pela POSIÇÃO 3D de
cada texel (o UV da cabeça é rasterizado guardando posição/normal), então barba, lábios,
sobrancelhas, rubor e poros caem no lugar certo do rosto qualquer que seja o UV. O
cabelo é uma calota com fios + mechas em cartões (alfa), a barba é uma casca rente ao
rosto com fios curtos. Sem foto, sem textura de terceiros.

Pontos do rosto (Blender: x direita, y frente, z cima; metros) medidos na base humana
moldada (nova_human.TARGETS), com a cabeça no descanso do esqueleto.
"""
import math

import numpy as np

# Marcos do rosto ---------------------------------------------------------------------
NOSE_TIP = np.array([0.0, 0.169, 1.656])
MOUTH = np.array([0.0, 0.158, 1.627])     # entre os lábios
CHIN = np.array([0.0, 0.150, 1.592])
BROW_Z = 1.718
HAIRLINE_Z = 1.757                        # linha do cabelo na testa (centro; v3.1: 1,4 cm mais baixa)
HEAD_CENTER = np.array([0.0, 0.055, 1.70])


# --- Ruído 3D (valor, trilinear, periódico em nada: só posição) --------------------------
class Noise3:
    def __init__(self, seed, cells=64):
        rng = np.random.default_rng(seed)
        self.grid = rng.random((cells, cells, cells))
        self.n = cells

    def __call__(self, P, freq):
        """P (..., 3) em metros; `freq` em ciclos por metro."""
        q = P * freq
        i0 = np.floor(q).astype(np.int64)
        f = q - i0
        f = f * f * (3 - 2 * f)
        n = self.n
        out = 0.0
        for dx in (0, 1):
            for dy in (0, 1):
                for dz in (0, 1):
                    w = ((f[..., 0] if dx else 1 - f[..., 0]) * (f[..., 1] if dy else 1 - f[..., 1])
                         * (f[..., 2] if dz else 1 - f[..., 2]))
                    out = out + w * self.grid[(i0[..., 0] + dx) % n, (i0[..., 1] + dy) % n, (i0[..., 2] + dz) % n]
        return out

    def fbm(self, P, freq, octaves=4, gain=0.5):
        total, amp, norm = 0.0, 1.0, 0.0
        for o in range(octaves):
            total = total + amp * self(P + o * 1.37, freq * (2.0 ** o))
            norm += amp
            amp *= gain
        return total / norm


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


# --- Rasterização do UV (mapa de posição) ---------------------------------------------
def rasterize(tris_uv, tris_pos, tris_nrm, tris_tag, size):
    """Para cada texel coberto: posição 3D, normal e etiqueta do triângulo.
    tris_uv (n,3,2) em [0,1] (v para cima); devolve arrays (size, size, ...) + máscara."""
    pos = np.zeros((size, size, 3))
    nrm = np.zeros((size, size, 3))
    tag = np.full((size, size), -1, dtype=np.int32)
    for t in range(len(tris_uv)):
        uv = tris_uv[t] * size
        uv[:, 1] = size - uv[:, 1]  # linha 0 do PNG = v alto
        x0, y0 = np.floor(uv.min(axis=0)).astype(int) - 1
        x1, y1 = np.ceil(uv.max(axis=0)).astype(int) + 1
        x0, y0 = max(x0, 0), max(y0, 0)
        x1, y1 = min(x1, size - 1), min(y1, size - 1)
        if x1 < x0 or y1 < y0:
            continue
        xs, ys = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
        a, b, c = uv
        d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(d) < 1e-12:
            continue
        w0 = ((b[1] - c[1]) * (xs - c[0]) + (c[0] - b[0]) * (ys - c[1])) / d
        w1 = ((c[1] - a[1]) * (xs - c[0]) + (a[0] - c[0]) * (ys - c[1])) / d
        w2 = 1 - w0 - w1
        inside = (w0 >= -0.02) & (w1 >= -0.02) & (w2 >= -0.02)
        if not inside.any():
            continue
        W = np.stack([w0, w1, w2], axis=-1)[inside]
        yy = (ys[inside] - 0.5).astype(int)
        xx = (xs[inside] - 0.5).astype(int)
        pos[yy, xx] = W @ tris_pos[t]
        n = W @ tris_nrm[t]
        nrm[yy, xx] = n / (np.linalg.norm(n, axis=-1, keepdims=True) + 1e-9)
        tag[yy, xx] = tris_tag[t]
    return pos, nrm, tag


def dilate(img, mask, steps=12):
    """Espalha as cores para fora da máscara (evita costura escura nas bordas do UV)."""
    img = img.copy()
    mask = mask.copy()
    for _ in range(steps):
        acc = np.zeros_like(img)
        cnt = np.zeros(mask.shape)
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, -1), (1, -1), (-1, 1)):
            m = np.roll(np.roll(mask, dy, 0), dx, 1)
            acc += np.roll(np.roll(img, dy, 0), dx, 1) * m[..., None] if img.ndim == 3 else np.roll(np.roll(img, dy, 0), dx, 1) * m
            cnt += m
        new = (~mask) & (cnt > 0)
        if img.ndim == 3:
            img[new] = acc[new] / cnt[new][:, None]
        else:
            img[new] = acc[new] / cnt[new]
        mask = mask | new
    return img


# --- Máscaras do rosto --------------------------------------------------------------------
def masks(P, N):
    """Regiões do rosto a partir da posição (P) e normal (N) de cada texel."""
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    ax = np.abs(x)
    front = N[..., 1]
    m = {}
    # Couro cabeludo: acima da linha do cabelo (mais baixa nas têmporas e na nuca).
    line = HAIRLINE_Z - 0.006 * (ax / 0.05) ** 2 + 0.012 * smoothstep(0.045, 0.07, ax)
    back = smoothstep(0.06, -0.02, y)  # atrás das orelhas a linha desce até a nuca
    line = line * (1 - back) + (1.615 + 0.02 * smoothstep(0.03, 0.07, ax)) * back
    side = smoothstep(0.065, 0.08, ax) * smoothstep(0.10, 0.06, y)  # acima das orelhas
    line = np.minimum(line, line * (1 - side) + 1.712 * side)
    m["scalp"] = smoothstep(line - 0.004, line + 0.006, z)
    # Barba curta: maxilar, queixo, bigode; acima do pescoço; abaixo da maçã do rosto.
    cheek_line = 1.650 - 0.018 * smoothstep(0.028, 0.05, ax) + 0.05 * smoothstep(0.05, 0.078, ax)
    cheek_line = cheek_line - 0.008 * smoothstep(0.02, 0.0, ax)  # bigode rente ao nariz
    upper = smoothstep(cheek_line + 0.004, cheek_line - 0.008, z)
    # v3.1: barba curta APARADA no contorno da mandíbula (não desce pelo pescoço).
    neck_line = 1.578 + 0.010 * smoothstep(0.02, 0.07, ax) + 0.026 * smoothstep(0.10, 0.035, y)
    lower = smoothstep(neck_line - 0.004, neck_line + 0.004, z)
    sideburn = smoothstep(0.055, 0.07, ax) * smoothstep(0.075, 0.03, y) * smoothstep(1.71, 1.66, z)
    beard = np.maximum(upper * lower, sideburn * smoothstep(1.60, 1.63, z))
    beard *= smoothstep(-0.01, 0.03, y)
    m["mustache"] = smoothstep(0.012, 0.004, np.abs(z - 1.637)) * smoothstep(0.03, 0.022, ax) * smoothstep(0.14, 0.15, y)
    lips_d = np.sqrt((x / 0.024) ** 2 + ((z - MOUTH[2]) / 0.0105) ** 2)
    m["lips"] = smoothstep(1.0, 0.75, lips_d) * smoothstep(0.135, 0.15, y)
    beard = np.maximum(beard, m["mustache"]) * (1 - m["lips"])
    m["beard"] = np.clip(beard, 0, 1)
    # Sobrancelhas: faixa curva acima de cada olho.
    bx = ax - 0.033
    brow_c = BROW_Z + 0.004 - 0.25 * bx ** 2 * 40 + 0.002 * smoothstep(0.0, 0.02, bx)
    thick = 0.0062 - 0.0022 * smoothstep(0.0, 0.03, bx)  # v3.1: grossas, afinando para fora
    m["brow"] = (smoothstep(thick + 0.003, thick - 0.001, np.abs(z - brow_c)) * smoothstep(0.054, 0.046, np.abs(bx + 0.002))
                 * smoothstep(0.012, 0.018, ax) * smoothstep(0.1, 0.13, y))
    # Olhos (contorno das pálpebras), nariz, maçãs, orelhas.
    eye_d = np.sqrt(((ax - 0.031) / 0.0175) ** 2 + ((z - 1.693) / 0.0105) ** 2)
    m["lid"] = smoothstep(1.4, 0.9, eye_d) * smoothstep(0.13, 0.15, y)
    m["lash"] = smoothstep(0.22, 0.0, np.abs(eye_d - 1.0)) * smoothstep(1.689, 1.696, z) * smoothstep(0.13, 0.15, y)
    m["crease"] = smoothstep(0.12, 0.0, np.abs(np.sqrt(((ax - 0.031) / 0.019) ** 2 + ((z - 1.697) / 0.011) ** 2) - 1.0)) * smoothstep(1.698, 1.703, z) * smoothstep(0.12, 0.14, y)
    m["socket"] = smoothstep(2.2, 1.0, np.sqrt(((ax - 0.031) / 0.022) ** 2 + ((z - 1.697) / 0.016) ** 2))
    m["nose"] = smoothstep(0.03, 0.0, np.sqrt(x ** 2 + ((z - 1.66) * 0.7) ** 2)) * smoothstep(0.14, 0.16, y)
    m["cheek"] = smoothstep(0.03, 0.0, np.sqrt((ax - 0.045) ** 2 + (z - 1.668) ** 2 + (y - 0.125) ** 2))
    m["ear"] = smoothstep(0.07, 0.08, ax) * smoothstep(1.64, 1.66, z) * smoothstep(1.74, 1.72, z) * smoothstep(0.07, 0.04, y)
    m["tzone"] = np.maximum(m["nose"], smoothstep(0.03, 0.0, ax) * smoothstep(1.72, 1.735, z) * smoothstep(HAIRLINE_Z, HAIRLINE_Z - 0.02, z))
    m["front"] = front
    return m


def skin_textures(P, N, tag, size, seed=11):
    """Albedo (sRGB 0..255), altura (para o normal) e rugosidade da pele + íris."""
    noise = Noise3(seed)
    noise2 = Noise3(seed + 1)
    m = masks(P, N)
    covered = tag >= 0
    # Tom base (v3.1): pele clara/oliva com leve bronzeado (ref. 4) — a v3 saiu escura demais.
    base = np.array([232.0, 184.0, 138.0])
    var = noise.fbm(P, 18.0, 3) - 0.5
    alb = base[None, None, :] * (1.0 + 0.10 * var[..., None])
    blotch = noise2.fbm(P, 60.0, 3) - 0.5
    alb *= 1.0 + 0.08 * blotch[..., None]
    # Rubor: nariz, maçãs, orelhas, pálpebras.
    red = np.clip(0.6 * m["nose"] + 0.45 * m["cheek"] + 0.5 * m["ear"] + 0.35 * m["lid"], 0, 1)
    alb = alb * (1 - 0.12 * red[..., None]) + np.array([214.0, 128.0, 110.0]) * 0.12 * red[..., None]
    # Lábios.
    alb = alb * (1 - 0.45 * m["lips"][..., None]) + np.array([170.0, 108.0, 96.0]) * 0.45 * m["lips"][..., None]
    # Boca fechada, expressão séria: linha escura entre os lábios (sem brilho de dente).
    seam = smoothstep(0.0018, 0.0004, np.abs(P[..., 2] - MOUTH[2])) * smoothstep(0.026, 0.018, np.abs(P[..., 0])) * smoothstep(0.13, 0.145, P[..., 1])
    alb = alb * (1 - 0.75 * seam[..., None]) + np.array([60.0, 34.0, 30.0]) * 0.75 * seam[..., None]
    # Barba curta: sombra azulada/marrom + pontos dos fios (densos).
    dots = noise(P, 2200.0)
    dots2 = noise2(P, 1500.0)
    stubble = np.clip((dots * 0.6 + dots2 * 0.4 - 0.35) * 3.0, 0, 1)
    beard = m["beard"]
    shadow = beard * 0.55
    alb = alb * (1 - shadow[..., None]) + np.array([92.0, 76.0, 68.0]) * shadow[..., None]
    alb = alb * (1 - (beard * stubble * 0.75)[..., None]) + np.array([26.0, 21.0, 18.0]) * (beard * stubble * 0.75)[..., None]
    # Sobrancelhas: traços de pelo inclinados (para fora e para cima).
    ax = np.abs(P[..., 0])
    # fios na direção de dentro para fora (ruído esticado ao longo do pelo)
    along = ax * 140.0
    across = (P[..., 2] - 0.3 * ax) * 1600.0
    streak = noise(np.stack([along, across, P[..., 1] * 140.0], axis=-1), 1.0)
    brow = m["brow"] * np.clip(0.75 + 0.8 * (streak - 0.5), 0.45, 1.0)
    alb = alb * (1 - 0.93 * brow[..., None]) + np.array([24.0, 18.0, 15.0]) * 0.93 * brow[..., None]
    # Couro cabeludo escuro (os vãos entre as mechas não mostram pele clara).
    sc = m["scalp"]
    alb = alb * (1 - 0.85 * sc[..., None]) + np.array([52.0, 39.0, 31.0]) * 0.85 * sc[..., None]
    # Contorno das pálpebras e cavidade dos olhos um pouco mais escuros.
    alb *= 1.0 - 0.16 * (m["lid"] * smoothstep(0.6, 1.0, m["lid"]))[..., None] - 0.10 * m["socket"][..., None]
    # Cílios (linha escura na borda da pálpebra de cima) e prega da pálpebra.
    alb = alb * (1 - 0.85 * m["lash"][..., None]) + np.array([20.0, 15.0, 13.0]) * 0.85 * m["lash"][..., None]
    alb *= 1.0 - 0.18 * m["crease"][..., None]
    # Pintas/sardas muito discretas e cicatriz pequena na sobrancelha (vivido, não boneco).
    freck = np.clip((noise2(P, 900.0) - 0.82) * 6.0, 0, 1) * (1 - beard) * (1 - sc)
    alb *= 1.0 - 0.18 * freck[..., None]
    scar = (smoothstep(0.0012, 0.0, np.abs((P[..., 0] + 0.042) + (P[..., 2] - 1.722) * 0.35))
            * smoothstep(0.012, 0.0, np.abs(P[..., 2] - 1.722)) * (P[..., 1] > 0.12))
    alb = alb * (1 - 0.5 * scar[..., None]) + np.array([196.0, 150.0, 132.0]) * 0.5 * scar[..., None]
    # Altura (normal): poros, linhas da testa, pés de galinha, fios da barba.
    pores = noise(P, 2600.0) * 0.6 + noise2(P, 1500.0) * 0.4
    height = (pores - 0.5) * 0.22 * (1 - sc)
    forehead = smoothstep(1.735, 1.745, P[..., 2]) * smoothstep(HAIRLINE_Z - 0.004, HAIRLINE_Z - 0.016, P[..., 2]) * smoothstep(0.035, 0.0, ax)
    height += 0.08 * forehead * np.sin(P[..., 2] * 2 * math.pi / 0.0065 + 3 * noise(P, 120.0))
    crow = smoothstep(0.012, 0.0, np.abs(ax - 0.054)) * smoothstep(0.012, 0.0, np.abs(P[..., 2] - 1.694))
    height += 0.06 * crow * np.sin((P[..., 2] - 1.694) * 2 * math.pi / 0.004)
    height += 0.6 * beard * stubble
    height += 0.5 * brow
    height -= 0.25 * m["crease"]
    # Rugosidade: pele 0,55; zona T e lábios mais lisos; barba e couro mais foscos.
    rough = 0.60 + 0.06 * (noise2.fbm(P, 30.0, 2) - 0.5)
    rough = rough - 0.10 * m["tzone"] - 0.06 * m["lips"] + 0.18 * beard + 0.25 * sc
    alb = np.where(covered[..., None], alb, base[None, None, :])
    return np.clip(alb, 0, 255), height, np.clip(rough, 0.25, 0.95), m


def iris_texture(size, seed=3):
    """Quadrado do olho (íris castanho-esverdeada, pupila, esclera rosada nas bordas).
    Coordenadas do quadrado: centro = frente do olho."""
    rng = np.random.default_rng(seed)
    ys, xs = np.mgrid[0:size, 0:size]
    u = (xs + 0.5) / size * 2 - 1
    v = (ys + 0.5) / size * 2 - 1
    r = np.sqrt(u * u + v * v)
    a = np.arctan2(v, u)
    sclera = np.array([196.0, 182.0, 172.0])  # v3.1: menos branca (olho vivo, não boneco)
    img = np.ones((size, size, 3)) * sclera
    veins = np.clip(np.sin(a * 23 + rng.uniform(0, 6)) * np.sin(a * 41) - 0.6, 0, 1) * smoothstep(0.6, 1.0, r)
    img = img * (1 - 0.25 * veins[..., None]) + np.array([170.0, 70.0, 60.0]) * 0.25 * veins[..., None]
    img *= (1 - 0.35 * smoothstep(0.55, 1.0, r))[..., None]
    R_IRIS = 0.50
    fib = 0.5 + 0.5 * np.sin(a * 60 + 3 * np.sin(a * 7)) * np.sin(a * 37 + r * 20)
    iris_col = np.array([92.0, 64.0, 38.0]) * (0.7 + 0.45 * fib[..., None])
    iris_col = iris_col * (1 - smoothstep(0.25, 0.08, r)[..., None] * 0.0) + np.array([40.0, 22.0, 0.0]) * smoothstep(0.3, 0.15, r)[..., None]
    inner = smoothstep(R_IRIS, R_IRIS - 0.02, r)
    img = img * (1 - inner[..., None]) + iris_col * inner[..., None]
    ring = smoothstep(0.05, 0.0, np.abs(r - R_IRIS + 0.015))
    img = img * (1 - 0.7 * ring[..., None]) + np.array([30.0, 22.0, 16.0]) * 0.7 * ring[..., None]
    pupil = smoothstep(0.19, 0.17, r)
    img = img * (1 - pupil[..., None]) + np.array([8.0, 7.0, 7.0]) * pupil[..., None]
    rough = np.full((size, size), 0.06)
    return img, rough


LOCK_COLUMNS = 10


# --- Textura do cabelo (atlas) ---------------------------------------------------------------
def hair_atlas(size, seed=21):
    """Atlas 2×2 do cabelo: metade de cima = mechas para os cartões (fios ondulados com
    alfa afinando na ponta); embaixo à esquerda = calota densa; embaixo à direita = barba
    curta. RGBA sRGB, mais a altura (para o normal) e a rugosidade."""
    rng = np.random.default_rng(seed)
    img = np.zeros((size, size, 4))
    height = np.zeros((size, size))
    dark = np.array([22.0, 17.0, 14.0])   # v3.1: castanho quase preto (ref. 4)
    light = np.array([78.0, 58.0, 44.0])

    def strands(w, h, count, length, wave, width, taper=True, alpha_base=0.0):
        col = np.zeros((h, w, 3))
        alpha = np.full((h, w), alpha_base)
        hgt = np.zeros((h, w))
        cover = np.zeros((h, w))
        for _ in range(count):
            x0 = rng.uniform(0, w)
            y0 = rng.uniform(-0.1 * h, 0.05 * h) if taper else rng.uniform(0, h)
            ln = rng.uniform(*length) * h
            ph = rng.uniform(0, 6.28)
            amp = rng.uniform(0.3, 1.0) * wave * w
            shade = rng.uniform(0, 1)
            c = dark * (1 - shade) + light * shade
            steps = int(ln)
            ts = np.arange(steps)
            xs = (x0 + amp * np.sin(ts / max(ln, 1) * 2 * math.pi * rng.uniform(0.6, 1.4) + ph)) % w
            ys = y0 + ts
            ok = (ys >= 0) & (ys < h)
            xi = xs[ok].astype(int)
            yi = ys[ok].astype(int)
            fade = 1.0 - (ts[ok] / max(steps, 1)) ** 2 if taper else np.ones(ok.sum())
            for dx in range(-(width // 2), width // 2 + 1):
                xx = (xi + dx) % w
                a = fade * (1.0 if dx == 0 else 0.5)
                upd = a > alpha[yi, xx]
                alpha[yi[upd], xx[upd]] = a[upd]
                col[yi[upd], xx[upd]] = c
                hgt[yi, xx] = np.maximum(hgt[yi, xx], a * (1 - abs(dx) * 0.4))
                cover[yi, xx] += a
        return col, alpha, hgt

    half = size // 2
    # Mechas (metade de cima, raiz em cima): fios com alfa afinando na ponta.
    col, alpha, hgt = strands(size, half, int(6 * size), (0.6, 1.0), 0.012, max(3, size // 400), True)
    # LOCK_COLUMNS colunas = uma mecha cada (os cartões usam uma coluna inteira): o alfa
    # afina nas bordas da mecha e na ponta, então o cartão não aparece como retângulo.
    cw = size / LOCK_COLUMNS
    xs = (np.arange(size) + 0.5) % cw / cw * 2.0 - 1.0
    prof = np.clip(1.0 - np.abs(xs) ** 2.2, 0.0, 1.0)
    ys = (np.arange(half) + 0.5) / half
    tip = np.clip((1.0 - ys) / 0.35, 0.0, 1.0) ** 0.7
    shape = np.clip(prof[None, :] * 1.25 - (1.0 - tip[:, None]) * (0.35 + 0.65 * np.abs(xs)[None, :]), 0.0, 1.0)
    # v3.1: raiz mais escura (sombra dentro do volume), ponta um pouco mais clara; borda
    # da mecha com alfa bem suave (o cartão não pode mostrar a borda reta).
    root = (0.45 + 0.55 * np.clip(ys / 0.4, 0.0, 1.0) ** 0.8)[:, None, None]
    soft = np.clip(1.0 - np.abs(xs) ** 1.5, 0.0, 1.0) ** 1.4
    shape = shape * soft[None, :]
    img[:half, :, :3], img[:half, :, 3], height[:half] = col * root, np.clip(alpha * shape, 0, 1) * 255, hgt * shape
    # Calota densa (embaixo à esquerda): base escura opaca + fios.
    col, alpha, hgt = strands(half, half, int(1.6 * size), (0.3, 0.7), 0.02, max(2, size // 512), False, 0.0)
    base = dark * 0.7
    a = np.clip(alpha, 0, 1)[..., None]
    img[half:, :half, :3] = base * (1 - a) + col * a
    img[half:, :half, 3] = 255.0
    height[half:, :half] = hgt
    # Barba curta (embaixo à direita): traços curtos e curvos, densos, com alfa.
    q = half
    col = np.zeros((q, q, 3))
    alpha = np.zeros((q, q))
    hgt = np.zeros((q, q))
    for _ in range(int(6 * size)):
        x0, y0 = rng.uniform(0, q, 2)
        ang = rng.uniform(-0.6, 0.6) + math.pi / 2
        ln = rng.uniform(0.012, 0.03) * q
        curl = rng.uniform(-0.05, 0.05)
        shade = rng.uniform(0, 0.4)
        c = dark * (1 - shade) + light * shade
        for t in range(int(ln)):
            xx = int(x0 + math.cos(ang + curl * t) * t) % q
            yy = int(y0 + math.sin(ang + curl * t) * t) % q
            alpha[yy, xx] = 1.0
            col[yy, xx] = c
            hgt[yy, xx] = 1.0
    alpha = np.maximum(alpha, 0.0)
    img[half:, half:, :3] = col
    img[half:, half:, 3] = alpha * 255
    height[half:, half:] = hgt
    rough = 0.74 - 0.08 * height
    return img, height, rough

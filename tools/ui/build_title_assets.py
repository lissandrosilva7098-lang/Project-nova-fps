#!/usr/bin/env python3
"""Gera os assets da tela de entrada (Fase 3, A1) a partir da arte do dono.

Entrada: `docs/referencias/imagens/ref1_tela_entrada.png` (1672x941, arte do
próprio dono do projeto). A composição e a identidade são preservadas; o script
apenas:

1. remove os textos gravados (logotipo central, marca do canto, "TOQUE PARA
   COMEÇAR", versão/build) com *inpainting* (OpenCV), já que o jogo redesenha
   esses elementos por cima, animados e com dados reais;
2. amplia para 2048x1152 (Lanczos + nitidez leve);
3. gera as máscaras que o shader da tela usa para animar UMA camada só
   (profundidade para a paralaxe, nuvens, tecido da bandeira/capa, feixe de luz,
   estrelas e luzes da cidade), um ruído que repete nas bordas e a versão
   desfocada do fundo para o menu principal;
4. recria o logotipo "NOVA" (tipografia geométrica fina, mesma posição da
   referência), o brilho da estrela, o emblema do canto e a nave recortada;
5. escreve `ui/title/title_layout.gd` com as coordenadas da composição (fonte
   única das posições usadas pela cena) e os `.import` de cada textura;
6. (opcional) gera o subconjunto latino da fonte Montserrat (SIL OFL 1.1).

Uso (venv com Pillow, numpy e opencv-python-headless; ver docs/PIPELINE_3D.md):
    python -I tools/ui/build_title_assets.py [--font Montserrat[wght].ttf] [--preview DIR]

A fonte original vem de
https://raw.githubusercontent.com/google/fonts/main/ofl/montserrat/Montserrat%5Bwght%5D.ttf
(sha256 0f7b311b2f3279e4eef9b2f968bcdbab6e28f4daeb1f049f4f278a902bcd82f7).
Sem `--font` o subconjunto já versionado é mantido.

Tudo é determinístico (sementes fixas): rodar de novo recria os mesmos arquivos.
"""
from __future__ import annotations

import argparse
import math
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
REF = ROOT / "docs/referencias/imagens/ref1_tela_entrada.png"
OUT = ROOT / "assets/ui/title"
LAYOUT_GD = ROOT / "ui/title/title_layout.gd"
SRC_W, SRC_H = 1672, 941
TARGET_W, TARGET_H = 2048, 1152
MASK_W, MASK_H = 1024, 576
SEED = 20261126

# ---------------------------------------------------------------------------
# Geometria da composição, em pixels da referência (1672x941)
# ---------------------------------------------------------------------------
# Letras do logotipo central (polígonos medidos sobre a referência).
LETTER_N = [
    [(584, 247), (596, 247), (596, 341), (584, 341)],            # haste esquerda (fina)
    [(584, 247), (607, 247), (680, 341), (657, 341)],            # diagonal (grossa)
    [(667, 247), (680, 247), (680, 341), (667, 341)],            # haste direita (fina)
]
# "O": anel elíptico com contraste (laterais grossas, topo e base finos).
LETTER_O = {"center": (796.5, 290.5), "outer": (64.5, 51.5), "inner": (48.5, 46.0)}
LETTER_V = [[(897, 252.5), (920, 252.5), (952, 321), (986, 252.5), (1007, 252.5), (952, 348)]]
LETTER_A = [[(1025, 339), (1080, 251.5), (1134, 339), (1112, 339), (1080, 277), (1042, 339)]]
STAR_CENTER = (796.0, 292.0)
# Órbita: elipse inclinada que envolve o "O".
ORBIT = {"center": (807.0, 290.0), "radii": (136.0, 38.0), "angle_deg": -44.0}
UNDERLINE_Y = 382.5
UNDERLINE_X = (588.0, 1132.0)
DIAMOND = {"center": (860.5, 383.0), "outer": 13.5, "inner": 5.0}
PROMPT_CENTER = (866.0, 435.0)
PROMPT_CAP_HEIGHT = 16.0
BRAND_EMBLEM_BOX = (46, 22, 112, 106)         # emblema do canto (x0, y0, x1, y1)
BRAND_TEXT_BOX = (128, 55, 242, 76)
VERSION_BOX = (1525, 32, 1645, 80)
LOGO_BOX = (584, 247, 1134, 348)
# Feixes de luz (torre e cascata) e a nave da esquerda.
BEAM_BOXES = [(1296, 300, 1330, 625), (1246, 630, 1272, 770)]
SHIP_BOX = (112, 486, 282, 545)
SUN_CENTER = (262.0, 438.0)
# Bandeira e capa: polígonos e o ponto/linha de onde o tecido "pende".
FLAG_POLY = [(48, 100), (62, 92), (195, 138), (186, 150), (180, 250), (166, 340), (156, 420),
             (150, 462), (120, 475), (100, 492), (70, 470), (40, 425), (18, 400), (26, 300), (36, 160)]
FLAG_BAR = ((58.0, 96.0), (200.0, 140.0))     # barra de onde a bandeira pende
FLAG_POLE = ((62.0, 62.0), (0.0, 470.0))
# Horizonte (abaixo dele: mar de nuvens, montanhas, cidade, penhascos) e a
# silhueta da cidade com o anel orbital (profundidade intermediária).
HORIZON = [(0, 452), (180, 470), (330, 488), (520, 505), (700, 498), (840, 512), (960, 522),
           (1100, 548), (1300, 560), (1460, 540), (1672, 452)]
CITY_POLY = [(940, 700), (940, 520), (990, 470), (1040, 450), (1090, 420), (1150, 352), (1230, 300),
             (1330, 258), (1440, 228), (1560, 212), (1672, 210), (1672, 640), (1500, 690), (1300, 720)]
# Região onde fica o herói (rocha, personagem, capa, bandeira) para o recorte.
HERO_REGION = [(0, 420), (250, 430), (330, 300), (560, 300), (690, 700), (720, 941), (0, 941)]
CAPE_POLY = [(352, 448), (415, 425), (452, 455), (440, 520), (410, 600), (380, 650), (345, 705),
             (322, 762), (290, 752), (230, 742), (165, 712), (108, 668), (150, 640), (235, 585),
             (300, 525), (335, 480)]
MOON = ((1215.0, 125.0), 92.0)
LOGO_SCALE = 2.2            # pixels da textura do logotipo por pixel da referência
LOGO_PAD = 20               # margem para o brilho, em pixels da referência
SHIP_SCALE = 2.0
CAPE_ANCHOR = (410.0, 440.0)


def to_target(points, sx: float = TARGET_W / SRC_W, sy: float = TARGET_H / SRC_H):
    return [(x * sx, y * sy) for x, y in points]


# ---------------------------------------------------------------------------
# Utilidades
# ---------------------------------------------------------------------------
def poly_mask(shape, polys, scale: float = 1.0) -> np.ndarray:
    mask = np.zeros(shape, np.uint8)
    for poly in polys:
        pts = np.array([[x * scale, y * scale] for x, y in poly], np.float32)
        cv2.fillPoly(mask, [np.round(pts * 16).astype(np.int32)], 255, cv2.LINE_AA, shift=4)
    return mask


def ellipse_mask(shape, center, radii, angle: float = 0.0, scale: float = 1.0) -> np.ndarray:
    mask = np.zeros(shape, np.uint8)
    c = (int(round(center[0] * scale * 16)), int(round(center[1] * scale * 16)))
    r = (int(round(radii[0] * scale * 16)), int(round(radii[1] * scale * 16)))
    cv2.ellipse(mask, c, r, angle, 0, 360, 255, -1, cv2.LINE_AA, shift=4)
    return mask


def dilate(mask: np.ndarray, radius: int) -> np.ndarray:
    if radius <= 0:
        return mask
    kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * radius + 1, 2 * radius + 1))
    return cv2.dilate(mask, kernel)


def erode(mask: np.ndarray, radius: int) -> np.ndarray:
    kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * radius + 1, 2 * radius + 1))
    return cv2.erode(mask, kernel)


def box_mask(shape, box) -> np.ndarray:
    mask = np.zeros(shape, np.uint8)
    x0, y0, x1, y1 = box
    mask[y0:y1, x0:x1] = 255
    return mask


def smoothstep(e0: float, e1: float, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def tileable_noise(rng: np.random.Generator, size: int, beta: float) -> np.ndarray:
    """Ruído fractal 1/f que repete nas bordas, normalizado em 0..1."""
    white = rng.standard_normal((size, size))
    freq = np.fft.fftfreq(size)
    fx, fy = np.meshgrid(freq, freq)
    radius = np.sqrt(fx * fx + fy * fy)
    radius[0, 0] = 1.0
    spectrum = np.fft.fft2(white) / radius ** beta
    spectrum[0, 0] = 0.0
    field = np.real(np.fft.ifft2(spectrum))
    field -= field.min()
    return field / max(field.max(), 1e-6)


def save_png(path: Path, array: np.ndarray, mode: str | None = None) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(array, mode).save(path, optimize=True)


# ---------------------------------------------------------------------------
# 1. Remoção dos textos gravados
# ---------------------------------------------------------------------------
def letters_mask(shape, scale: float = 1.0) -> np.ndarray:
    mask = poly_mask(shape, LETTER_N + LETTER_V + LETTER_A, scale)
    outer = ellipse_mask(shape, LETTER_O["center"], LETTER_O["outer"], 0.0, scale)
    inner = ellipse_mask(shape, LETTER_O["center"], LETTER_O["inner"], 0.0, scale)
    return np.maximum(mask, cv2.subtract(outer, inner))


def text_removal_mask(img: np.ndarray) -> np.ndarray:
    hsv = cv2.cvtColor(img, cv2.COLOR_BGR2HSV)
    value = hsv[..., 2].astype(np.int16)
    sat = hsv[..., 1].astype(np.int16)
    b, g, r = (img[..., i].astype(np.int16) for i in range(3))
    shape = value.shape
    # Fundo local (mediana larga) para achar o que é "mais claro que o entorno".
    background = cv2.medianBlur(cv2.cvtColor(img, cv2.COLOR_BGR2GRAY), 31).astype(np.int16)
    gray = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY).astype(np.int16)
    brighter = gray - background

    mask = np.zeros(shape, np.uint8)
    # Letras: geometria medida + pixels claros perto dela (brilho/halo).
    geo = letters_mask(shape)
    near = dilate(geo, 9) > 0
    mask[dilate(geo, 4) > 0] = 255
    mask[near & (brighter > 22)] = 255
    # Estrela do "O": núcleo, halo e raios.
    cx, cy = STAR_CENTER
    star = np.zeros(shape, np.uint8)
    cv2.circle(star, (int(cx), int(cy)), 30, 255, -1)
    cv2.rectangle(star, (int(cx) - 5, 184), (int(cx) + 5, 406), 255, -1)
    cv2.rectangle(star, (700, int(cy) - 4), (895, int(cy) + 4), 255, -1)
    mask = np.maximum(mask, star)
    halo = dilate(star, 14) > 0
    mask[halo & (brighter > 14)] = 255
    # Órbita: faixa ao redor da elipse com pixels azuis claros.
    ring = np.zeros(shape, np.uint8)
    (ox, oy), (ra, rb), ang = ORBIT["center"], ORBIT["radii"], ORBIT["angle_deg"]
    cv2.ellipse(ring, (int(ox), int(oy)), (int(ra), int(rb)), ang, 0, 360, 255, 18)
    blue = (b - r > 22) & (value > 60)
    mask[(ring > 0) & (blue | (brighter > 20))] = 255
    cv2.ellipse(mask, (int(ox), int(oy)), (int(ra), int(rb)), ang, 0, 360, 255, 5)
    # Linha sob o logotipo e o losango.
    y = int(round(UNDERLINE_Y))
    cv2.rectangle(mask, (int(UNDERLINE_X[0]) - 6, y - 3), (int(UNDERLINE_X[1]) + 6, y + 3), 255, -1)
    dx, dy = DIAMOND["center"]
    cv2.rectangle(mask, (int(dx) - 18, int(dy) - 18), (int(dx) + 18, int(dy) + 18), 255, -1)
    # Textos pequenos: o que é claro e pouco saturado dentro das caixas.
    for box, threshold, grow in (((715, 420, 1010, 452), 18, 3), (BRAND_EMBLEM_BOX, 16, 3),
                                 (BRAND_TEXT_BOX, 16, 3), (VERSION_BOX, 14, 2)):
        region = box_mask(shape, box) > 0
        hits = np.zeros(shape, np.uint8)
        hits[region & (brighter > threshold) & (sat < 110)] = 255
        mask = np.maximum(mask, dilate(hits, grow))
    return mask


def halo_zone(core: np.ndarray) -> np.ndarray:
    """Região do brilho difuso (bloom) ao redor do que foi apagado."""
    zone = dilate(core, 16)
    star = np.zeros(core.shape, np.uint8)
    cv2.circle(star, (int(STAR_CENTER[0]), int(STAR_CENTER[1])), 62, 255, -1)
    y = int(round(UNDERLINE_Y))
    cv2.rectangle(star, (int(UNDERLINE_X[0]) - 30, y - 14), (int(UNDERLINE_X[1]) + 30, y + 14), 255, -1)
    return np.maximum(zone, star)


def remove_texts(img: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """Apaga os textos em duas escalas.

    O traço (núcleo) é preenchido por inpainting. O brilho difuso em volta é de
    baixa frequência: as baixas frequências da área vêm de um inpainting largo
    (sem o brilho) e as altas frequências (textura do planeta, estrelas) são
    devolvidas a partir da imagem com só o núcleo apagado.
    """
    core = text_removal_mask(img)
    no_core = cv2.inpaint(img, core, 7, cv2.INPAINT_TELEA).astype(np.float32)
    zone = halo_zone(core)
    wide = cv2.inpaint(img, zone, 9, cv2.INPAINT_TELEA).astype(np.float32)
    wide = cv2.GaussianBlur(wide, (0, 0), 5.0)
    detail = no_core - cv2.GaussianBlur(no_core, (0, 0), 5.0)
    keep_detail = 1.0 - cv2.GaussianBlur(dilate(core, 3), (0, 0), 3.0).astype(np.float32)[..., None] / 255.0
    rebuilt = wide + detail * keep_detail
    weight = cv2.GaussianBlur(zone, (0, 0), 6.0).astype(np.float32)[..., None] / 255.0
    clean = no_core * (1.0 - weight) + rebuilt * weight
    # O inpainting alisa o núcleo; devolve um grão parecido com o do entorno.
    rng = np.random.default_rng(SEED)
    grain = rng.normal(0.0, 2.0, img.shape).astype(np.float32)
    soft = cv2.GaussianBlur(core, (0, 0), 1.5).astype(np.float32)[..., None] / 255.0
    clean = np.clip(clean + grain * soft, 0, 255).astype(np.uint8)
    return clean, np.maximum(core, zone // 3)


# ---------------------------------------------------------------------------
# 2. Recortes: herói (para a profundidade) e nave da esquerda (sprite animado)
# ---------------------------------------------------------------------------
def hero_mask(img: np.ndarray) -> np.ndarray:
    """Rocha, personagem, capa e bandeira em primeiro plano (GrabCut guiado)."""
    shape = img.shape[:2]
    gray = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY).astype(np.float32) / 255.0
    blur = cv2.GaussianBlur(gray, (0, 0), 2.5)
    region = poly_mask(shape, [HERO_REGION]) > 0
    flag = poly_mask(shape, [FLAG_POLY])
    cv2.line(flag, tuple(int(v) for v in FLAG_POLE[0]), tuple(int(v) for v in FLAG_POLE[1]), 255, 9)
    seeds = np.full(shape, cv2.GC_BGD, np.uint8)
    seeds[region] = cv2.GC_PR_BGD
    seeds[region & (blur < 0.26)] = cv2.GC_PR_FGD
    seeds[region & (blur < 0.14)] = cv2.GC_FGD
    seeds[region & (blur > 0.5)] = cv2.GC_BGD
    seeds[flag > 0] = cv2.GC_PR_FGD
    seeds[erode(flag, 7) > 0] = cv2.GC_FGD
    x0, y0, x1, y1 = 0, 40, 760, SRC_H
    sub = seeds[y0:y1, x0:x1].copy()
    bgd = np.zeros((1, 65), np.float64)
    fgd = np.zeros((1, 65), np.float64)
    cv2.setRNGSeed(SEED)
    cv2.grabCut(np.ascontiguousarray(img[y0:y1, x0:x1]), sub, None, bgd, fgd, 6, cv2.GC_INIT_WITH_MASK)
    result = np.zeros(shape, np.uint8)
    result[y0:y1, x0:x1] = np.where((sub == cv2.GC_FGD) | (sub == cv2.GC_PR_FGD), 255, 0)
    result = cv2.morphologyEx(result, cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5)))
    count, labels, stats, _ = cv2.connectedComponentsWithStats(result)
    keep = np.zeros_like(result)
    for index in range(1, count):
        if stats[index, cv2.CC_STAT_AREA] > 1500:
            keep[labels == index] = 255
    return keep


def ship_mask(img: np.ndarray) -> np.ndarray:
    """Silhueta da nave da esquerda (GrabCut no retângulo da nave)."""
    x0, y0, x1, y1 = SHIP_BOX
    seeds = np.zeros(img.shape[:2], np.uint8)
    bgd = np.zeros((1, 65), np.float64)
    fgd = np.zeros((1, 65), np.float64)
    cv2.setRNGSeed(SEED)
    cv2.grabCut(img, seeds, (x0, y0, x1 - x0, y1 - y0), bgd, fgd, 8, cv2.GC_INIT_WITH_RECT)
    fg = np.where((seeds == cv2.GC_FGD) | (seeds == cv2.GC_PR_FGD), 255, 0).astype(np.uint8)
    fg = cv2.morphologyEx(fg, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5)))
    count, labels, stats, _ = cv2.connectedComponentsWithStats(fg)
    if count <= 1:
        return fg
    largest = 1 + int(np.argmax(stats[1:, cv2.CC_STAT_AREA]))
    return np.where(labels == largest, 255, 0).astype(np.uint8)


def ship_sprite(img: np.ndarray, mask: np.ndarray) -> np.ndarray:
    x0, y0, x1, y1 = SHIP_BOX
    size = (int((x1 - x0) * SHIP_SCALE), int((y1 - y0) * SHIP_SCALE))
    rgb = cv2.resize(img[y0:y1, x0:x1], size, interpolation=cv2.INTER_LANCZOS4)
    alpha = cv2.resize(mask[y0:y1, x0:x1], size, interpolation=cv2.INTER_LINEAR)
    alpha = cv2.GaussianBlur(alpha, (0, 0), 0.9)
    # Remove o tom rosado do céu que fica na borda do recorte.
    alpha = np.clip((alpha.astype(np.float32) - 40.0) * 1.25, 0, 255).astype(np.uint8)
    # O retângulo pega um pedaço do céu rosado e claro: a nave é mais escura,
    # exceto o brilho azul dos motores.
    lum = cv2.cvtColor(rgb, cv2.COLOR_BGR2GRAY).astype(np.float32) / 255.0
    engine = (rgb[..., 0].astype(np.int16) - rgb[..., 2].astype(np.int16)) > 20
    hull = np.where(engine, 1.0, 1.0 - smoothstep(0.62, 0.74, cv2.GaussianBlur(lum, (0, 0), 1.0)))
    alpha = (alpha.astype(np.float32) * hull).astype(np.uint8)
    rgba = cv2.cvtColor(rgb, cv2.COLOR_BGR2RGBA)
    rgba[..., 3] = alpha
    return rgba


def remove_ship(img: np.ndarray, mask: np.ndarray) -> np.ndarray:
    grown = dilate(mask, 5)
    filled = cv2.inpaint(img, grown, 11, cv2.INPAINT_TELEA).astype(np.float32)
    # Nuvens suaves: um leve desfoque some com os riscos do inpainting.
    smooth = cv2.GaussianBlur(filled, (0, 0), 3.0)
    weight = cv2.GaussianBlur(grown, (0, 0), 3.0).astype(np.float32)[..., None] / 255.0
    return np.clip(filled * (1.0 - weight) + smooth * weight, 0, 255).astype(np.uint8)


# ---------------------------------------------------------------------------
# 3. Máscaras de animação (lidas pelo shader da tela)
# ---------------------------------------------------------------------------
def segment_distance(shape, a, b) -> np.ndarray:
    yy, xx = np.mgrid[0:shape[0], 0:shape[1]].astype(np.float32)
    ax, ay = a
    bx, by = b
    vx, vy = bx - ax, by - ay
    t = np.clip(((xx - ax) * vx + (yy - ay) * vy) / (vx * vx + vy * vy), 0.0, 1.0)
    return np.hypot(xx - (ax + t * vx), yy - (ay + t * vy))


def below_horizon(shape) -> np.ndarray:
    poly = HORIZON + [(SRC_W, SRC_H), (0, SRC_H)]
    return poly_mask(shape, [poly]).astype(np.float32) / 255.0


def depth_map(hero: np.ndarray) -> np.ndarray:
    """0 = céu/planeta (fundo) ... 1 = herói. Usada na paralaxe por deformação."""
    shape = hero.shape
    yy = np.mgrid[0:shape[0], 0:shape[1]][0].astype(np.float32)
    ground = (0.12 + 0.55 * smoothstep(460.0, 940.0, yy)) * cv2.GaussianBlur(below_horizon(shape), (0, 0), 10.0)
    city = cv2.GaussianBlur(poly_mask(shape, [CITY_POLY]).astype(np.float32) / 255.0, (0, 0), 10.0) * 0.32
    # O herói é dilatado: a deformação acontece no céu/nuvens em volta, não nele.
    near = cv2.GaussianBlur(dilate(hero, 7).astype(np.float32) / 255.0, (0, 0), 6.0)
    return np.clip(np.maximum(np.maximum(ground, city), near), 0.0, 1.0)


def cloud_mask(img: np.ndarray, hero: np.ndarray) -> np.ndarray:
    """Mar de nuvens: claro, pouco saturado e de pouco detalhe, abaixo do horizonte."""
    gray = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY).astype(np.float32) / 255.0
    lum = cv2.GaussianBlur(gray, (0, 0), 3.0)
    high = gray - cv2.GaussianBlur(gray, (0, 0), 1.5)
    detail = np.sqrt(cv2.GaussianBlur(high * high, (0, 0), 4.0))
    soft = 1.0 - smoothstep(0.018, 0.05, detail)
    bright = smoothstep(0.28, 0.52, lum)
    region = cv2.GaussianBlur(below_horizon(gray.shape), (0, 0), 8.0)
    away = 1.0 - cv2.GaussianBlur(dilate(hero, 12).astype(np.float32) / 255.0, (0, 0), 6.0)
    mask = bright * soft * region * away
    mask = cv2.morphologyEx(mask, cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (7, 7)))
    return np.clip(cv2.GaussianBlur(mask, (0, 0), 4.0) * 1.15, 0.0, 1.0)


def sparkle_mask(img: np.ndarray, hero: np.ndarray, clouds: np.ndarray) -> np.ndarray:
    """Estrelas e luzes pequenas (cidade, planeta, motores): cintilação."""
    gray = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY).astype(np.float32)
    opened = cv2.morphologyEx(gray, cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (7, 7)))
    tophat = gray - opened
    points = smoothstep(14.0, 60.0, tophat)
    local = cv2.medianBlur(gray.astype(np.uint8), 31).astype(np.float32) / 255.0
    shape = gray.shape
    city = poly_mask(shape, [CITY_POLY]) > 0
    allowed = (local < 0.2) | city
    moon = np.zeros(shape, np.uint8)
    cv2.circle(moon, (int(MOON[0][0]), int(MOON[0][1])), int(MOON[1]), 255, -1)
    blocked = (dilate(hero, 4) > 0) | (moon > 0) | (clouds > 0.25)
    blocked |= box_mask(shape, (LOGO_BOX[0] - 40, LOGO_BOX[1] - 70, LOGO_BOX[2] + 40, 452)) > 0
    blocked |= box_mask(shape, SHIP_BOX) > 0
    for box in BEAM_BOXES:
        blocked |= box_mask(shape, box) > 0
    return np.where(allowed & ~blocked, points, 0.0).astype(np.float32)


def beam_mask(img: np.ndarray) -> np.ndarray:
    """Feixe da torre e cascata de luz: pulso de energia."""
    hsv = cv2.cvtColor(img, cv2.COLOR_BGR2HSV)
    value = hsv[..., 2].astype(np.int16)
    b = img[..., 0].astype(np.int16)
    r = img[..., 2].astype(np.int16)
    core = np.zeros(img.shape[:2], np.uint8)
    for box in BEAM_BOXES:
        region = box_mask(core.shape, box) > 0
        core[region & (b - r > 25) & (value > 140)] = 255
    core = dilate(core, 1).astype(np.float32) / 255.0
    glow = cv2.GaussianBlur(core, (0, 0), 9.0)
    return np.clip(cv2.GaussianBlur(core, (0, 0), 1.5) + glow * 2.5, 0.0, 1.0)


def cloth_mask(shape) -> np.ndarray:
    """Peso da ondulação: 0 onde o tecido está preso, 1 nas pontas soltas."""
    flag = poly_mask(shape, [FLAG_POLY]).astype(np.float32) / 255.0
    from_bar = segment_distance(shape, *FLAG_BAR)
    from_pole = segment_distance(shape, *FLAG_POLE)
    flag_weight = smoothstep(6.0, 230.0, from_bar) ** 0.8 * smoothstep(4.0, 45.0, from_pole)
    cape = poly_mask(shape, [CAPE_POLY]).astype(np.float32) / 255.0
    yy, xx = np.mgrid[0:shape[0], 0:shape[1]].astype(np.float32)
    from_anchor = np.hypot(xx - CAPE_ANCHOR[0], yy - CAPE_ANCHOR[1])
    cape_weight = smoothstep(40.0, 340.0, from_anchor) ** 1.2
    weight = np.maximum(flag * flag_weight, cape * cape_weight)
    # Borda suave: a silhueta do tecido ondula junto com o céu logo atrás.
    grown = cv2.dilate(weight, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (7, 7)))
    return np.clip(cv2.GaussianBlur(grown, (0, 0), 3.0), 0.0, 1.0)


def noise_texture() -> np.ndarray:
    """RGBA 256x256 que repete: RG = turbulência, B = fase aleatória, A = névoa."""
    rng = np.random.default_rng(SEED + 7)
    channels = [tileable_noise(rng, 256, 1.9), tileable_noise(rng, 256, 1.9),
                tileable_noise(rng, 256, 0.35), tileable_noise(rng, 256, 1.45)]
    return (np.stack(channels, axis=-1) * 255.0 + 0.5).astype(np.uint8)


def to_mask_res(channel: np.ndarray) -> np.ndarray:
    return cv2.resize(channel, (MASK_W, MASK_H), interpolation=cv2.INTER_AREA)


def to_byte(channel: np.ndarray) -> np.ndarray:
    return (np.clip(channel, 0.0, 1.0) * 255.0 + 0.5).astype(np.uint8)


# ---------------------------------------------------------------------------
# 4. Ampliação do fundo
# ---------------------------------------------------------------------------
def upscale(img: np.ndarray) -> Image.Image:
    rgb = Image.fromarray(cv2.cvtColor(img, cv2.COLOR_BGR2RGB))
    big = rgb.resize((TARGET_W, TARGET_H), Image.LANCZOS)
    return big.filter(ImageFilter.UnsharpMask(radius=1.0, percent=28, threshold=3))


def menu_backdrop(big: Image.Image) -> Image.Image:
    small = big.resize((MASK_W, MASK_H), Image.LANCZOS)
    return small.filter(ImageFilter.GaussianBlur(3.2))


# ---------------------------------------------------------------------------
# 5. Logotipo, brilho da estrela e emblema (recriados, vetoriais)
# ---------------------------------------------------------------------------
SUPERSAMPLE = 4


def logo_geometry():
    origin = (LOGO_BOX[0] - LOGO_PAD, LOGO_BOX[1] - LOGO_PAD)
    width = math.ceil((LOGO_BOX[2] - LOGO_BOX[0] + 2 * LOGO_PAD) * LOGO_SCALE)
    height = math.ceil((LOGO_BOX[3] - LOGO_BOX[1] + 2 * LOGO_PAD) * LOGO_SCALE)
    return origin, (width, height)


def render_logo() -> np.ndarray:
    """Letras prateadas (gradiente metálico, chanfro, brilho) em RGBA."""
    origin, (width, height) = logo_geometry()
    ss = LOGO_SCALE * SUPERSAMPLE
    shape = (height * SUPERSAMPLE, width * SUPERSAMPLE)
    shifted = [[(x - origin[0], y - origin[1]) for x, y in poly] for poly in LETTER_N + LETTER_V + LETTER_A]
    mask = poly_mask(shape, shifted, ss)
    center = (LETTER_O["center"][0] - origin[0], LETTER_O["center"][1] - origin[1])
    outer = ellipse_mask(shape, center, LETTER_O["outer"], 0.0, ss)
    inner = ellipse_mask(shape, center, LETTER_O["inner"], 0.0, ss)
    mask = np.maximum(mask, cv2.subtract(outer, inner)).astype(np.float32) / 255.0
    yy = np.mgrid[0:shape[0], 0:shape[1]][0].astype(np.float32)
    y_src = origin[1] + yy / ss
    t = np.clip((y_src - LOGO_BOX[1]) / (LOGO_BOX[3] - LOGO_BOX[1]), 0.0, 1.0)
    stops_t = np.array([0.0, 0.3, 0.52, 0.78, 1.0], np.float32)
    stops_c = np.array([[0.98, 0.98, 0.99], [0.83, 0.85, 0.88], [0.69, 0.71, 0.76],
                        [0.88, 0.89, 0.92], [0.64, 0.66, 0.71]], np.float32)
    color = np.stack([np.interp(t, stops_t, stops_c[:, i]) for i in range(3)], axis=-1)
    # Metal escovado: riscos finos e longos.
    rng = np.random.default_rng(SEED + 3)
    streaks = rng.standard_normal((shape[0] // 8 + 2, shape[1] // 2 + 2)).astype(np.float32)
    streaks = cv2.resize(streaks, (shape[1] + 16, shape[0] + 16), interpolation=cv2.INTER_CUBIC)
    streaks = cv2.GaussianBlur(streaks, (0, 0), 3.0)[:shape[0], :shape[1]]
    color *= (1.0 + 0.045 * streaks)[..., None]
    # Chanfro: luz de cima-esquerda, sombra embaixo-direita, reflexo azulado na borda.
    soft = cv2.GaussianBlur(mask, (0, 0), 1.6 * SUPERSAMPLE)
    gy, gx = np.gradient(soft)
    bevel = (-gx - gy) * 6.0 * SUPERSAMPLE
    edge = np.clip(np.abs(gx) + np.abs(gy), 0, 1) * 4.0 * SUPERSAMPLE
    edge = np.clip(edge, 0.0, 0.35)[..., None]
    color += np.clip(bevel, -0.18, 0.2)[..., None]
    color = color * (1.0 - edge) + np.array([0.72, 0.8, 0.97], np.float32) * edge
    color = np.clip(color, 0.0, 1.0)
    letters = cv2.resize(np.dstack([color * mask[..., None], mask]), (width, height), interpolation=cv2.INTER_AREA)
    alpha = letters[..., 3]
    rgb = np.where(alpha[..., None] > 1e-4, letters[..., :3] / np.maximum(alpha[..., None], 1e-4), 0.0)
    # Brilho difuso (bloom) em volta, como na referência.
    glow = (cv2.GaussianBlur(alpha, (0, 0), 5.5 * LOGO_SCALE) * 0.55
            + cv2.GaussianBlur(alpha, (0, 0), 1.6 * LOGO_SCALE) * 0.35)
    glow = np.clip(glow, 0.0, 1.0)
    glow_rgb = np.array([0.8, 0.87, 1.0], np.float32)
    out_a = alpha + glow * (1.0 - alpha)
    out_rgb = (rgb * alpha[..., None] + glow_rgb * (glow * (1.0 - alpha))[..., None]) / np.maximum(out_a[..., None], 1e-4)
    return (np.dstack([np.clip(out_rgb, 0, 1), np.clip(out_a, 0, 1)]) * 255.0 + 0.5).astype(np.uint8)


def render_flare(size: int = 256) -> np.ndarray:
    """Núcleo da estrela do "O": ponto quente, halo dourado e raios curtos (aditivo)."""
    half = size / 2.0
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    dx, dy = xx - half + 0.5, yy - half + 0.5
    r = np.hypot(dx, dy)
    core = np.exp(-(r / 3.0) ** 2) * 2.2
    inner = np.exp(-(r / 10.0) ** 2) * 0.9
    halo = np.exp(-(r / 42.0) ** 2) * 0.32
    horiz = np.exp(-(dy / 1.3) ** 2) * np.exp(-np.abs(dx) / 34.0) * 0.9
    vert = np.exp(-(dx / 1.3) ** 2) * np.exp(-np.abs(dy) / 30.0) * 0.9
    d1, d2 = (dx + dy) / math.sqrt(2), (dx - dy) / math.sqrt(2)
    diag = (np.exp(-(d1 / 1.0) ** 2) * np.exp(-np.abs(d2) / 12.0)
            + np.exp(-(d2 / 1.0) ** 2) * np.exp(-np.abs(d1) / 12.0)) * 0.35
    white = np.array([1.0, 0.98, 0.94], np.float32)
    gold = np.array([1.0, 0.74, 0.38], np.float32)
    orange = np.array([1.0, 0.52, 0.2], np.float32)
    rgb = (core + vert)[..., None] * white + (inner + horiz + diag)[..., None] * gold + halo[..., None] * orange
    rgb = 1.0 - np.exp(-rgb * 1.3)
    rgb *= (1.0 - smoothstep(half * 0.82, half, r))[..., None]
    alpha = np.max(rgb, axis=-1)
    return (np.dstack([rgb, alpha]) * 255.0 + 0.5).astype(np.uint8)


def render_spike(width: int = 32, height: int = 512) -> np.ndarray:
    """Raio longo (usado na vertical e, girado, na horizontal); aditivo."""
    yy, xx = np.mgrid[0:height, 0:width].astype(np.float32)
    dx = xx - width / 2.0 + 0.5
    v = np.abs((yy + 0.5) / height * 2.0 - 1.0)
    line = np.exp(-(dx / 1.6) ** 2) * (1.0 - v) ** 1.8
    glow = np.exp(-(dx / 6.0) ** 2) * (1.0 - v) ** 3.0 * 0.4
    value = np.clip(line + glow, 0.0, 1.0)
    rgb = value[..., None] * np.array([0.92, 0.96, 1.0], np.float32)
    return (np.dstack([rgb, value]) * 255.0 + 0.5).astype(np.uint8)


EMBLEM_POLYS = [
    # Lâmina central (ponta para cima, guarda curta) — unidades de 0 a 100.
    [(50, 3), (54.2, 27), (58, 31), (54, 34), (53.5, 64), (50, 97), (46.5, 64), (46, 34), (42, 31), (45.8, 27)],
    # Asas em "V" (três penas finas e separadas de cada lado).
    [(4, 8), (10, 8), (44, 60), (41.5, 64)],
    [(10, 32), (15.5, 33), (42, 70), (39.5, 73)],
    [(17, 54), (22, 56), (41, 79), (39, 82)],
    [(96, 8), (90, 8), (56, 60), (58.5, 64)],
    [(90, 32), (84.5, 33), (58, 70), (60.5, 73)],
    [(83, 54), (78, 56), (59, 79), (61, 82)],
]


def render_emblem(size: int = 256) -> np.ndarray:
    ss = size * SUPERSAMPLE / 100.0
    shape = (size * SUPERSAMPLE, size * SUPERSAMPLE)
    mask = poly_mask(shape, EMBLEM_POLYS, ss).astype(np.float32) / 255.0
    mask = cv2.resize(mask, (size, size), interpolation=cv2.INTER_AREA)
    yy = np.mgrid[0:size, 0:size][0].astype(np.float32) / size
    shade = 1.0 - 0.22 * yy
    rgb = np.stack([shade * 0.97, shade * 0.98, shade], axis=-1)
    glow = np.clip(cv2.GaussianBlur(mask, (0, 0), 5.0) * 0.45, 0, 1)
    alpha = mask + glow * (1.0 - mask)
    glow_rgb = np.array([0.75, 0.85, 1.0], np.float32)
    out = (rgb * mask[..., None] + glow_rgb * (glow * (1.0 - mask))[..., None]) / np.maximum(alpha[..., None], 1e-4)
    return (np.dstack([np.clip(out, 0, 1), alpha]) * 255.0 + 0.5).astype(np.uint8)


# ---------------------------------------------------------------------------
# 6. Fonte, layout e importação
# ---------------------------------------------------------------------------
FONT_UNICODES = (list(range(0x20, 0x7F)) + list(range(0xA0, 0x180)) + list(range(0x2010, 0x2028))
                 + list(range(0x2030, 0x203B)) + [0x20AC, 0x2122, 0x2190, 0x2191, 0x2192, 0x2193, 0x25C6])


def subset_font(source: Path) -> None:
    """Subconjunto latino da Montserrat variável (a OFL permite; a licença vai junto)."""
    from fontTools import subset

    target = OUT / "fonts/Montserrat-Latin.ttf"
    target.parent.mkdir(parents=True, exist_ok=True)
    options = subset.Options()
    options.layout_features = ["*"]
    options.name_IDs = ["*"]
    options.notdef_outline = True
    font = subset.load_font(str(source), options)
    subsetter = subset.Subsetter(options)
    subsetter.populate(unicodes=FONT_UNICODES)
    subsetter.subset(font)
    subset.save_font(font, str(target), options)
    license_file = source.parent / "OFL.txt"
    if license_file.exists():
        (target.parent / "OFL.txt").write_text(license_file.read_text(encoding="utf-8"), encoding="utf-8")


def vec(point) -> str:
    return f"Vector2({point[0]:.1f}, {point[1]:.1f})"


def write_layout(ship_rect, logo_size) -> None:
    origin, _ = logo_geometry()
    x0, y0, x1, y1 = LOGO_BOX
    beam_x = (BEAM_BOXES[0][0] + BEAM_BOXES[0][2]) / 2.0
    lines = [
        "class_name TitleLayout",
        "extends RefCounted",
        "## Composição da tela de entrada, em pixels da referência (1672x941).",
        "##",
        "## GERADO por `tools/ui/build_title_assets.py` (fonte única das posições);",
        "## não edite à mão: mude o script e rode de novo.",
        "",
        f"const SOURCE_SIZE := Vector2({SRC_W}.0, {SRC_H}.0)",
        f"const LOGO_RECT := Rect2({x0}.0, {y0}.0, {x1 - x0}.0, {y1 - y0}.0)",
        f"const LOGO_TEXTURE_ORIGIN := {vec(origin)}",
        f"const LOGO_TEXTURE_SIZE := Vector2({logo_size[0]}.0, {logo_size[1]}.0)",
        f"const LOGO_TEXTURE_SCALE := {LOGO_SCALE}",
        f"const STAR_CENTER := {vec(STAR_CENTER)}",
        f"const ORBIT_CENTER := {vec(ORBIT['center'])}",
        f"const ORBIT_RADII := {vec(ORBIT['radii'])}",
        f"const ORBIT_ANGLE_DEG := {ORBIT['angle_deg']}",
        f"const UNDERLINE_Y := {UNDERLINE_Y}",
        f"const UNDERLINE_X := {vec(UNDERLINE_X)}",
        f"const DIAMOND_CENTER := {vec(DIAMOND['center'])}",
        f"const DIAMOND_OUTER := {DIAMOND['outer']}",
        f"const DIAMOND_INNER := {DIAMOND['inner']}",
        f"const PROMPT_CENTER := {vec(PROMPT_CENTER)}",
        f"const PROMPT_CAP_HEIGHT := {PROMPT_CAP_HEIGHT}",
        f"const SHIP_RECT := Rect2({ship_rect[0]:.1f}, {ship_rect[1]:.1f}, {ship_rect[2]:.1f}, {ship_rect[3]:.1f})",
        f"const SUN_CENTER := {vec(SUN_CENTER)}",
        f"const BEAM_TOP := {vec((beam_x, BEAM_BOXES[0][1]))}",
        f"const BEAM_BOTTOM := {vec((beam_x, BEAM_BOXES[0][3]))}",
        "",
    ]
    LAYOUT_GD.parent.mkdir(parents=True, exist_ok=True)
    LAYOUT_GD.write_text("\n".join(lines), encoding="utf-8")


IMPORT_TEMPLATE = """[remap]

importer="texture"
type="CompressedTexture2D"
{uid}
[deps]

source_file="res://{path}"

[params]

compress/mode={mode}
compress/high_quality={high_quality}
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate={mipmaps}
mipmaps/limit=-1
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=0
"""

# arquivo: (modo, alta qualidade, mipmaps). Modo 0 = sem perdas (máscaras e
# bordas nítidas), 2 = compressão VRAM (ASTC 4x4/BPTC com alta qualidade).
IMPORTS = {
    "title_bg.png": (2, True, True),
    "title_bg_blur.png": (2, False, False),
    "title_masks.png": (0, False, False),
    "title_sparkle.png": (0, False, False),
    "title_noise.png": (0, False, False),
    "title_logo.png": (0, False, True),
    "title_flare.png": (0, False, False),
    "title_spike.png": (0, False, False),
    "title_emblem.png": (0, False, True),
    "title_ship.png": (0, False, True),
}


def write_imports() -> None:
    for name, (mode, high_quality, mipmaps) in IMPORTS.items():
        target = OUT / (name + ".import")
        uid = ""
        if target.exists():
            for line in target.read_text(encoding="utf-8").splitlines():
                if line.startswith("uid="):
                    uid = line + "\n"
        rel = (OUT / name).relative_to(ROOT).as_posix()
        target.write_text(IMPORT_TEMPLATE.format(uid=uid, path=rel, mode=mode,
                                                 high_quality=str(high_quality).lower(),
                                                 mipmaps=str(mipmaps).lower()), encoding="utf-8")


# ---------------------------------------------------------------------------
# Programa
# ---------------------------------------------------------------------------
def overlay_preview(clean: np.ndarray, logo: np.ndarray, path: Path) -> None:
    """Logotipo recriado sobre o fundo limpo, para comparar com a referência."""
    origin, (width, height) = logo_geometry()
    base = Image.fromarray(cv2.cvtColor(clean, cv2.COLOR_BGR2RGB)).convert("RGBA")
    size = (round(width / LOGO_SCALE), round(height / LOGO_SCALE))
    layer = Image.fromarray(logo, "RGBA").resize(size, Image.LANCZOS)
    base.alpha_composite(layer, (int(origin[0]), int(origin[1])))
    base.convert("RGB").save(path)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--font", type=Path, help="Montserrat[wght].ttf original (opcional)")
    parser.add_argument("--preview", type=Path, help="pasta para imagens de conferência")
    args = parser.parse_args()

    src = cv2.imread(str(REF), cv2.IMREAD_COLOR)
    if src is None or src.shape[1] != SRC_W or src.shape[0] != SRC_H:
        raise SystemExit(f"referência ausente ou com tamanho inesperado: {REF}")
    OUT.mkdir(parents=True, exist_ok=True)
    clean, removal = remove_texts(src)
    ship = ship_mask(src)
    save_png(OUT / "title_ship.png", ship_sprite(src, ship), "RGBA")
    clean = remove_ship(clean, ship)
    hero = hero_mask(clean)

    big = upscale(clean)
    big.save(OUT / "title_bg.png", optimize=True)
    menu_backdrop(big).save(OUT / "title_bg_blur.png", optimize=True)

    clouds = cloud_mask(clean, hero)
    masks = np.dstack([to_byte(to_mask_res(depth_map(hero))), to_byte(to_mask_res(clouds)),
                       to_byte(to_mask_res(cloth_mask(hero.shape))), to_byte(to_mask_res(beam_mask(clean)))])
    save_png(OUT / "title_masks.png", masks, "RGBA")
    sparkle = sparkle_mask(clean, hero, clouds)
    sparkle_small = cv2.resize(sparkle, (MASK_W, MASK_H), interpolation=cv2.INTER_AREA) * 2.2
    save_png(OUT / "title_sparkle.png", to_byte(sparkle_small), "L")
    save_png(OUT / "title_noise.png", noise_texture(), "RGBA")

    logo = render_logo()
    save_png(OUT / "title_logo.png", logo, "RGBA")
    save_png(OUT / "title_flare.png", render_flare(), "RGBA")
    save_png(OUT / "title_spike.png", render_spike(), "RGBA")
    save_png(OUT / "title_emblem.png", render_emblem(), "RGBA")
    if args.font:
        subset_font(args.font)

    x0, y0, x1, y1 = SHIP_BOX
    write_layout((x0, y0, x1 - x0, y1 - y0), logo.shape[1::-1])
    write_imports()

    if args.preview:
        args.preview.mkdir(parents=True, exist_ok=True)
        cv2.imwrite(str(args.preview / "01_mascara_textos.png"), removal)
        cv2.imwrite(str(args.preview / "02_sem_textos.png"), clean)
        cv2.imwrite(str(args.preview / "03_heroi.png"), hero)
        cv2.imwrite(str(args.preview / "04_mascaras.png"), cv2.cvtColor(masks[..., :3], cv2.COLOR_RGB2BGR))
        cv2.imwrite(str(args.preview / "05_feixe_tecido.png"), np.dstack([masks[..., 3], masks[..., 2], masks[..., 2]]))
        cv2.imwrite(str(args.preview / "06_brilhos.png"), to_byte(sparkle))
        overlay_preview(clean, logo, args.preview / "07_logo_sobre_fundo.png")
    for name in IMPORTS:
        print(f"{name}: {Image.open(OUT / name).size} {(OUT / name).stat().st_size / 1024:.0f} KiB")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())



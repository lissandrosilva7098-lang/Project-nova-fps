"""Create original seamless albedo, tangent normal and R/AO for the NOVA FPS glove.

Run with Python, NumPy and Pillow. No source scans are consumed. Only the six
combat maps are written; the previous sleeve and legacy variant stay intact.
"""
from pathlib import Path

import numpy as np
from PIL import Image

N = 1024
OUT = Path(__file__).resolve().parents[2] / "assets/thirdparty/nova_gloves"
YY, XX = np.mgrid[:N, :N].astype(np.float32) / N
RNG = np.random.default_rng(6211)


def wrapped_value_noise(cells):
    tile = RNG.uniform(-1, 1, (cells, cells)).astype(np.float32)
    y, x = YY * cells, XX * cells
    j, i = y.astype(np.int32), x.astype(np.int32)
    s, t = y - j, x - i
    s, t = s*s*(3-2*s), t*t*(3-2*t)
    return (
        (tile[j, i] * (1-t) + tile[j, (i+1) % cells] * t) * (1-s)
        + (tile[(j+1) % cells, i] * (1-t) + tile[(j+1) % cells, (i+1) % cells] * t) * s
    )


def cells_height(nx, ny):
    a, b = XX * nx, YY * ny
    i, j = a.astype(np.int32), b.astype(np.int32)
    jitter = RNG.uniform(.13, .87, (ny, nx, 2)).astype(np.float32)
    first = np.full_like(XX, 8)
    second = first.copy()
    for dy in (-1,0,1):
        for dx in (-1,0,1):
            p = jitter[(j+dy) % ny, (i+dx) % nx]
            dist = ((a-i-dx-p[:,:,0]) * .95)**2 + ((b-j-dy-p[:,:,1]) * 1.04)**2
            second = np.minimum(second, np.maximum(first, dist))
            first = np.minimum(first, dist)
    rim = np.sqrt(second) - np.sqrt(first)
    core = 1.0 - np.exp(-8.0 * rim)
    return core, rim


def to_u8(a):
    return np.uint8(np.clip(a, 0, 1) * 255 + 0.5)


def write(name, a):
    path = OUT / (name + "_combat_1024.webp")
    if "_albedo" in name:
        Image.fromarray(to_u8(a)).save(path, quality=90, method=6)
    else:
        # Keep the material channels independent (no chroma subsampling);
        # quantization removes insignificant variation below the GPU blocks.
        v = to_u8(a).astype(np.uint16)
        v = np.minimum(255, ((v + 2) // 4) * 4).astype(np.uint8)
        Image.fromarray(v).save(path, lossless=True, method=6)


def normal(h, strength):
    x = (np.roll(h, 1, axis=1) - np.roll(h, -1, axis=1)) * strength
    y = (np.roll(h, -1, axis=0) - np.roll(h, 1, axis=0)) * strength
    l = np.sqrt(1 + x*x + y*y)
    return .5 + .5*np.stack([x/l, y/l, 1/l], -1)


def leather():
    large, rim = cells_height(44, 57)
    small, _ = cells_height(127, 151)
    flow = wrapped_value_noise(10)
    micro = wrapped_value_noise(245)
    pores = np.clip((small - .24), 0, .7)
    sand = wrapped_value_noise(32) * .4 + flow * .6
    # Mottling and compression, not broad fake highlights.
    dye = 0.458 + large*.065 + pores*.025 + sand*.065 + micro*.009 - np.exp(-rim*19)*.039
    albedo = dye[:,:,None] * np.array([.93, .97, 1.025], dtype=np.float32)
    rough = .86 - large*.105 + sand*.055 + (1-small)*.043
    ao = .95 - np.exp(-rim*15)*.105
    h = large*.52 + small*.15 + flow*.04 + micro*.011
    return albedo, normal(h, 2.0), np.stack([rough, ao, np.zeros_like(ao)], -1)


def textile():
    # Twill weave with staggered floats. Wrapped phases let the cuff tile cleanly.
    variation = wrapped_value_noise(11)
    u = 2*np.pi*(105*XX + .14 * variation)
    v = 2*np.pi*(113*YY + .14 * variation)
    across = (0.5 + 0.5*np.cos(u))**1.9
    down = (0.5 + 0.5*np.cos(v))**1.7
    passes = .5 + .5*np.cos(2*np.pi*(35*XX - 38*YY))
    warp = across * (.61 + .39 * passes)
    weft = down * (1.0 - .33 * passes)
    woven = np.maximum(warp, weft*.88)
    filament = .5 + .5*np.cos(3*u + .31*np.sin(v))
    speckle = wrapped_value_noise(242)
    dye = .392 + woven*.117 + filament*across*.015 + variation*.044 + speckle*.017
    col = dye[:,:,None] * np.array([.94, .98, 1.04], dtype=np.float32)
    rough = .92 - .088*woven + .029*variation
    ao = .78 + woven*.18
    h = woven*.38 + passes*.035 + filament*across*.014 + speckle*.013
    return col, normal(h, 1.7), np.stack([rough, ao, np.zeros_like(ao)], -1)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for key, build in (("leather", leather), ("textile", textile)):
        for layer, pixels in zip(("albedo", "normal", "surface"), build()):
            write(f"{key}_{layer}", pixels)

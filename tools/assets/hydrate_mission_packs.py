#!/usr/bin/env python3
"""Hydrate NOVA's native mission assets in a fresh GitHub checkout.

Run once before Godot --import. Downloads the exact licensed public files
pinned below. Cache sits outside the game; no ZIP scripts or demos execute.
Set --cache to an already verified folder to avoid internet transfers.
"""
from __future__ import annotations

import argparse
import copy
import json
import re
import shutil
from html import unescape
from http.cookiejar import CookieJar
from pathlib import Path, PurePosixPath
from tempfile import NamedTemporaryFile
from urllib.parse import urlencode, urlsplit
from urllib.request import Request, HTTPCookieProcessor, build_opener
from zipfile import ZipFile

from import_mission_packs_native import apollo, megakit, polyy, check_archive, h, write_json
from import_mission_packs_native import APOLLO_SHA, MEGA_SHA, POLYY_SHA

UA = "NOVA-Godot-Mission-Assets/0.3.46"
POLYY_PAGE = "https://polyyai.itch.io/3d-aliens-pack"
KENNEY_SHA = "215e79bd5415cff93665183390f0343ed9acf87780306331013b78520170c6d8"
DAY_SHA = "19fd33660839a003263ae35b808011d39982be43207a24a30d3dc309547bb3de"
PH = "https://dl.polyhaven.org/file/ph-assets/"
FERN = {
    "fern_02_4k.gltf": (PH + "Models/gltf/4k/fern_02/fern_02_4k.gltf", "7d5d458d4be38edceff922586234fa906377db5257e66d7cdde34b37e79788f7"),
    "alpha.png": (PH + "Models/png/4k/fern_02/fern_02_alpha_4k.png", "50dd262282e9787ae8abf4475b5d2071df8a88f5242f480602a0672347bd7ff9"),
    "textures/fern_02_diff_4k.jpg": (PH + "Models/jpg/4k/fern_02/fern_02_diff_4k.jpg", "f924354b032fcde77830b0c33c4dff80b4b143f793e70126894788f199b61960"),
    "textures/fern_02_nor_gl_4k.jpg": (PH + "Models/jpg/4k/fern_02/fern_02_nor_gl_4k.jpg", "14125a030e3fab96f52343215a65167ea46bcabae4bdef3444ba8ae22cb05e41"),
    "fern_02.bin": (PH + "Models/gltf/8k/fern_02/fern_02.bin", "fe1abb762bcbbc7ad9e86925c8080437a62add257d9280e9142fdc85c226e64c"),
    "textures/fern_02_arm_4k.jpg": (PH + "Models/jpg/4k/fern_02/fern_02_arm_4k.jpg", "0ccfb4d98966c0e69769e9ddd5be872e34bb1d2f8aece3aff6d42fd3e61f8f1c"),
}


def _request(url: str, *, referer: str | None = None, form: dict | None = None) -> Request:
    headers = {"User-Agent": UA}
    if referer:
        headers["Referer"] = referer
    if form is not None:
        headers.update({"X-Requested-With": "XMLHttpRequest",
                        "Origin": "https://polyyai.itch.io"})
    return Request(url, data=urlencode(form).encode() if form is not None else None, headers=headers)


def fetch(opener, url: str, dest: Path, expected: str, *, referer: str | None = None) -> Path:
    if dest.is_file():
        check_archive(dest, expected)
        return dest
    dest.parent.mkdir(parents=True, exist_ok=True)
    with opener.open(_request(url, referer=referer), timeout=120) as response:
        with NamedTemporaryFile(dir=dest.parent, suffix=".download", delete=False) as output:
            tmp = Path(output.name)
            try:
                shutil.copyfileobj(response, output)
                output.flush()
                check_archive(tmp, expected)
                tmp.replace(dest)
            except Exception:
                tmp.unlink(missing_ok=True)
                raise
    return dest


def _public_polyy_url(opener) -> str:
    """Ordinary public no-payment download flow for the creator's free asset."""
    def parse_csrf(html: str) -> str:
        m = re.search(r'<meta name="csrf_token" value="([^"]+)"', html)
        if not m:
            raise ValueError("Página de download Polyy não forneceu o formulário público")
        return unescape(m[1])

    def get(url: str, referer: str | None = None, form: dict | None = None) -> str:
        with opener.open(_request(url, referer=referer, form=form), timeout=45) as response:
            return response.read(1024 * 1024).decode()

    page = get(POLYY_PAGE)
    free_page = json.loads(get(POLYY_PAGE + "/download_url", POLYY_PAGE,
                               {"csrf_token": parse_csrf(page)}))["url"]
    if urlsplit(free_page).hostname != "polyyai.itch.io":
        raise ValueError("O download grátis não veio do domínio oficial da Polyy")
    details = get(free_page, POLYY_PAGE)
    if not re.search(r'data-upload_id="21097068"', details):
        raise ValueError("A fonte oficial não lista o ZIP validado do pacote de alienígenas")
    request = POLYY_PAGE + "/file/21097068?source=game_download&after_download_lightbox=1&as_props=1"
    return json.loads(get(request, free_page, {"csrf_token": parse_csrf(details)}))["url"]


def kenney(src: Path, folder: Path) -> None:
    check_archive(src, KENNEY_SHA)
    folder.mkdir(parents=True, exist_ok=True)
    manifest = []
    with ZipFile(src) as z:
        files = sorted(x for x in z.namelist() if x.startswith("Models/GLB format/") and x.endswith(".glb"))
        if len(files) != 97:
            raise ValueError("Kenney Space Station Kit esperado com 97 GLBs")
        # Os GLBs referenciam este atlas por URI relativo e com esta caixa.
        textures = folder / "Textures"
        textures.mkdir(exist_ok=True)
        (textures / "colormap.png").write_bytes(z.read("Models/GLB format/Textures/colormap.png"))
        for entry in files:
            filename = PurePosixPath(entry).name
            data = z.read(entry)
            if data[:4] != b"glTF":
                raise ValueError("GLB inválido: " + filename)
            (folder / filename).write_bytes(data)
            manifest.append({"file": filename, "sha256": h(data)})
        (folder / "LICENSE.txt").write_bytes(z.read("License.txt"))
    write_json(folder / "MANIFEST_NATIVE.json", manifest)


def sky(src: Path, folder: Path) -> None:
    check_archive(src, DAY_SHA)
    folder.mkdir(parents=True, exist_ok=True)
    with ZipFile(src) as z:
        for name in ("DaySkyHDRI054A_4K_HDR.exr", "DaySkyHDRI054A_4K_TONEMAPPED.jpg"):
            (folder / name).write_bytes(z.read(name))


def fern(cache: Path, folder: Path) -> None:
    from PIL import Image
    (folder / "textures").mkdir(parents=True, exist_ok=True)
    with Image.open(cache / "textures/fern_02_diff_4k.jpg") as rgb, Image.open(cache / "alpha.png") as mask:
        if rgb.size != (4096, 4096) or rgb.size != mask.size:
            raise ValueError("Atlas e máscara nativos Fern 02 em 4096² esperados")
        diffuse = rgb.convert("RGBA")
        diffuse.putalpha(mask.convert("L"))
        diffuse.save(folder / "textures/fern_02_RGBA_4k.png", compress_level=6)
    for name in ("textures/fern_02_arm_4k.jpg", "textures/fern_02_nor_gl_4k.jpg", "fern_02.bin"):
        shutil.copyfile(cache / name, folder / name)
    doc = json.loads((cache / "fern_02_4k.gltf").read_text())
    for i in doc["images"]:
        if i["uri"].endswith("diff_4k.jpg"):
            i.update(uri="textures/fern_02_RGBA_4k.png", mimeType="image/png")
    for index, node in enumerate(doc["nodes"]):
        a = copy.deepcopy(doc)
        a["scenes"] = [{"name": node["name"], "nodes": [index]}]
        a["nodes"][index].pop("translation", None)
        a["scene"] = 0
        write_json(folder / (node["name"] + ".gltf"), a)


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--cache", type=Path, default=Path.home() / ".cache/nova-mission-packs")
    ap.add_argument("--project", type=Path, default=Path(__file__).resolve().parents[2])
    args = ap.parse_args()
    cache = args.cache.resolve()
    out = args.project.resolve() / "assets/thirdparty"
    opener = build_opener(HTTPCookieProcessor(CookieJar()))
    apollo(fetch(opener, "https://store.godotengine.org/asset/rbgamedesign/apollo-collection-01/download/8877/",
                 cache / "APOLLO-Godot.zip", APOLLO_SHA), out / "apollo_native")
    megakit(fetch(opener, "https://opengameart.org/sites/default/files/modular_scifi_megakitstandard.zip",
                  cache / "MegaKit-Standard.zip", MEGA_SHA), out / "quaternius_megakit")
    p = cache / "Polyy-Aliens.zip"
    if not p.is_file():
        fetch(opener, _public_polyy_url(opener), p, POLYY_SHA, referer=POLYY_PAGE)
    polyy(p, out / "polyy_native")
    kenney(fetch(opener, "https://opengameart.org/sites/default/files/kenney_space-station-kit.zip",
                 cache / "Kenney-Station.zip", KENNEY_SHA), out / "kenney_station_native")
    sky(fetch(opener, "https://ambientcg.com/get?file=DaySkyHDRI054A_4K.zip",
              cache / "DaySky054A-4K.zip", DAY_SHA), out / "ambientcg_day_sky")
    for path, (url, digest) in FERN.items():
        fetch(opener, url, cache / "fern-4k" / path, digest)
    fern(cache / "fern-4k", out / "polyhaven/fern_02_native")
    print("NOVA: acervo de missões pronto para o Godot importar")


if __name__ == "__main__":
    main()

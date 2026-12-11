"""Põe em compressão de VRAM (ETC2/ASTC no Android) as texturas 3D que vieram dos packs
importadas como "Lossless"/"Lossy".

Uso: python3 -I ci/texturas_vram.py <relatorio.txt> [pasta ...]   (padrão: assets Assets)

Por quê: textura em modo Lossless/Lossy fica DESCOMPRIMIDA na memória de vídeo (RGBA8):
uma 4K ocupa ~85 MB, contra ~21 MB em VRAM comprimida. Os packs trazem centenas assim
(4K do chão, personagens AAA Hunt, árvores), e o "Carregando o mundo" passava de 3 GB de
memória de vídeo perto dos 40% — no celular o jogo fechava ali. A troca vale só na
montagem; os .import dos zips não mudam. Texturas de interface (pastas ui/icons/hud/fonts)
e os addons ficam como estão.
"""
import os
import re
import sys

relatorio = sys.argv[1]
pastas = sys.argv[2:] or ["assets", "Assets"]
PULA = re.compile(r"/(ui|icons?|hud|fonts?|gui)/", re.I)
mudados, mantidos = [], 0
for pasta in pastas:
    for raiz, _d, arquivos in os.walk(pasta):
        for nome in arquivos:
            if not nome.endswith(".import"):
                continue
            # HDR (.exr/.hdr) fica como está: em VRAM pediria ASTC HDR, que nem toda GPU tem.
            if nome.lower().endswith((".exr.import", ".hdr.import")):
                mantidos += 1
                continue
            caminho = os.path.join(raiz, nome)
            try:
                s = open(caminho, encoding="utf-8").read()
            except (UnicodeDecodeError, OSError):
                continue
            if 'importer="texture"' not in s:
                continue
            m = re.search(r"^compress/mode=(\d+)$", s, re.M)
            if m is None or m.group(1) not in ("0", "1") or PULA.search("/" + caminho.replace(os.sep, "/")):
                mantidos += 1
                continue
            s = re.sub(r"^compress/mode=\d+$", "compress/mode=2", s, flags=re.M)
            # alta qualidade: ASTC 4x4 no Android (diferença quase invisível do original)
            if re.search(r"^compress/high_quality=", s, re.M):
                s = re.sub(r"^compress/high_quality=.*$", "compress/high_quality=true", s, flags=re.M)
            else:
                s = s.replace("compress/mode=2\n", "compress/mode=2\ncompress/high_quality=true\n", 1)
            # obriga a reimportar: o [remap] antigo aponta para o .ctex sem VRAM
            s = re.sub(r"^path=.*\n", "", s, flags=re.M)
            open(caminho, "w", encoding="utf-8").write(s)
            mudados.append(caminho)
with open(relatorio, "w", encoding="utf-8") as f:
    f.write("\n".join(mudados) + "\n")
print(f"::notice::Texturas 3D passadas para compressão de VRAM: {len(mudados)} (mantidas: {mantidos})")

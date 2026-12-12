"""Tira o GLB de cada chefe da Torre dos zips do Sketchfab que vêm nos packs do Muse.

Uso: python3 -I ci/extrair_bosses_torre.py <pasta-dos-zips> <manifesto.md> <destino> <relatorio.txt>

Os packs torre-bosses-parte1..3 trazem bosses/<nome>.zip (um zip do Sketchfab por chefe,
com source/<arquivo>.glb e texturas soltas). O manifesto do Muse
(assets/library/tower-bosses-MANIFEST.md) diz, para cada id, o arquivo dentro do zip, o
tamanho e o SHA-256. Este script grava só esse GLB em <destino>/<id>.glb, confere tamanho e
SHA-256 e apaga o zip (as texturas soltas já vão dentro do GLB). Um SHA diferente do
manifesto para a montagem.

Modelos removidos do jogo (REMOVIDOS) têm o zip apagado sem extrair e nunca entram nos
pacotes, mesmo que voltem num pack: o VORMAK saiu de vez por copiar um personagem protegido.
"""
import hashlib
import os
import sys
import unicodedata
import zipfile

pasta, manifesto, destino, relatorio = sys.argv[1:5]

# id -> arquivo-fonte dentro do zip do Sketchfab; não entram no jogo em hipótese nenhuma
REMOVIDOS = {"vormak": "source/VORMAK  The Ashen Headsman.glb"}


def nfc(t):
    return unicodedata.normalize("NFC", t)


esperado = {}  # arquivo-fonte (NFC) -> (id, tamanho, sha)
for linha in open(manifesto, encoding="utf-8"):
    partes = [p.strip() for p in linha.strip().strip("|").split("|")]
    if len(partes) == 6 and partes[0].isdigit() and partes[3].startswith("source/"):
        esperado[nfc(partes[3])] = (partes[1], int(partes[4]), partes[5].lower())
TOTAL = 49  # 20 chefes + 29 elites (era 50 antes de tirar o VORMAK)
fonte_removida = {nfc(f): bid for bid, f in REMOVIDOS.items()}
if any(f in fonte_removida or v[0] in REMOVIDOS for f, v in esperado.items()):
    raise SystemExit("Manifesto lista um modelo removido do jogo (REMOVIDOS); tire a linha")
if len(esperado) != TOTAL:
    raise SystemExit(f"Manifesto com {len(esperado)} chefes, esperado {TOTAL}")

os.makedirs(destino, exist_ok=True)
linhas, erros = [], []
if os.path.isdir(pasta):
    zips = sorted(n for n in os.listdir(pasta) if n.lower().endswith(".zip"))
else:
    zips = []
for nome in zips:
    caminho = os.path.join(pasta, nome)
    try:
        z = zipfile.ZipFile(caminho)
    except zipfile.BadZipFile:
        erros.append(f"INVÁLIDO  {nome}")
        continue
    with z:
        removidos = [fonte_removida[nfc(i.filename)] for i in z.infolist() if nfc(i.filename) in fonte_removida]
        if removidos:
            z.close()
            os.remove(caminho)
            linhas.append(f"REMOVIDO  {nome} -> {removidos[0]} (apagado, não entra no jogo)")
            continue
        achados = [i for i in z.infolist() if nfc(i.filename) in esperado]
        if len(achados) != 1:
            erros.append(f"SEM GLB   {nome} ({len(achados)} arquivos do manifesto)")
            continue
        info = achados[0]
        bid, tam, sha = esperado[nfc(info.filename)]
        alvo = os.path.join(destino, bid + ".glb")
        h = hashlib.sha256()
        with z.open(info) as src, open(alvo + ".tmp", "wb") as dst:
            while True:
                bloco = src.read(16 * 1024 * 1024)
                if not bloco:
                    break
                h.update(bloco)
                dst.write(bloco)
    tamanho = os.path.getsize(alvo + ".tmp")
    if h.hexdigest() != sha or tamanho != tam:
        os.remove(alvo + ".tmp")
        erros.append(f"SHA ERRADO {nome} -> {bid} ({tamanho} bytes, {h.hexdigest()})")
        continue
    os.replace(alvo + ".tmp", alvo)
    os.remove(caminho)
    linhas.append(f"OK        {nome} -> {bid}.glb ({tamanho / 1048576:.1f} MiB, SHA confere)")

for bid in REMOVIDOS:
    sobra = os.path.join(destino, bid + ".glb")
    if os.path.exists(sobra):
        os.remove(sobra)
        linhas.append(f"REMOVIDO  {bid}.glb (apagado do destino, não entra no jogo)")
presentes = sorted(n[:-4] for n in os.listdir(destino) if n.endswith(".glb"))
linhas.append(f"GLBs dos chefes no projeto: {len(presentes)} de {TOTAL}")
with open(relatorio, "a", encoding="utf-8") as f:
    f.write("\n".join(linhas + erros) + "\n")
print("\n".join(linhas + erros))
print(f"::notice::Chefes da Torre: {len(presentes)}/{TOTAL} GLBs no projeto, {len(erros)} problemas")
if any(e.startswith(("SHA ERRADO", "INVÁLIDO", "SEM GLB")) for e in erros):
    raise SystemExit(1)

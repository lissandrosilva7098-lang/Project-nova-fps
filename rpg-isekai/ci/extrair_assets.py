"""Extrai o zip de assets por cima do projeto, sem sobrescrever arquivos versionados no git.

Uso: python3 -I ci/extrair_assets.py <zip> <raiz_do_projeto> <relatorio.txt> [pasta_destino]

Com pasta_destino (ex.: assets/packs_muse), um zip cujas pastas de topo não sejam
assets/, Assets/ ou addons/ é extraído dentro dessa pasta, para o conteúdo ficar
junto do resto dos assets (e ir para os pacotes baixáveis, não para o APK).
"""
import collections
import os
import subprocess
import sys
import zipfile

zpath, raiz, relatorio = sys.argv[1], os.path.abspath(sys.argv[2]), sys.argv[3]
pasta_destino = sys.argv[4].strip("/") if len(sys.argv) > 4 and sys.argv[4] not in ("", ".") else ""
versionados = set(subprocess.check_output(["git", "-C", raiz, "ls-files"], text=True).splitlines())
CONHECIDAS = {"assets", "Assets", "addons", "scripts", "tests", "tools", ".godot"}
DE_ASSETS = {"assets", "Assets", "addons"}

with zipfile.ZipFile(zpath) as z:
    infos = [i for i in z.infolist() if not i.is_dir()]
    tops = {i.filename.split("/", 1)[0] for i in infos}
    prefixo = ""
    if len(tops) == 1:
        unico = next(iter(tops))
        if unico not in CONHECIDAS and all("/" in i.filename for i in infos):
            prefixo = unico + "/"
    # Só as pastas de topo decidem; arquivos soltos no topo (ex.: um leia-me) vão
    # para a pasta_destino, para não cair na raiz do projeto.
    pastas_topo = {i.filename[len(prefixo):].split("/", 1)[0] for i in infos if "/" in i.filename[len(prefixo):]}
    dentro = ""
    if pasta_destino and not pastas_topo <= DE_ASSETS:
        dentro = pasta_destino + "/"
    por_pasta = collections.Counter()
    bytes_pasta = collections.Counter()
    pulados, codigo_no_zip, gravados = [], [], 0
    for i in infos:
        nome = i.filename[len(prefixo):] if prefixo and i.filename.startswith(prefixo) else i.filename
        solto = pasta_destino and not dentro and "/" not in nome
        norm = os.path.normpath((pasta_destino + "/" if solto else dentro) + nome)
        if norm.startswith("..") or os.path.isabs(norm):
            raise SystemExit(f"Caminho inseguro no zip: {i.filename}")
        topo = norm.split("/", 1)[0]
        por_pasta[topo] += 1
        bytes_pasta[topo] += i.file_size
        if norm.endswith((".gd", ".tscn", ".godot", ".cfg")):
            codigo_no_zip.append(norm)
        if norm in versionados:
            pulados.append(norm)
            continue
        destino = os.path.join(raiz, norm)
        os.makedirs(os.path.dirname(destino), exist_ok=True)
        with z.open(i) as src, open(destino, "wb") as dst:
            while True:
                bloco = src.read(16 * 1024 * 1024)
                if not bloco:
                    break
                dst.write(bloco)
        gravados += 1

with open(relatorio, "w") as f:
    f.write(f"Prefixo removido: {prefixo or '(nenhum)'}  extraído dentro de: {dentro or '(raiz)'}\n")
    f.write(f"Arquivos no zip: {len(infos)}  extraídos: {gravados}  pulados (já versionados no git): {len(pulados)}\n\n")
    f.write("Por pasta de topo (arquivos, MiB):\n")
    for k, v in sorted(por_pasta.items()):
        f.write(f"  {k}: {v} arquivos, {bytes_pasta[k] / 1048576:.0f} MiB\n")
    f.write("\nArquivos de código/cena no zip (o git ganha quando já existem):\n")
    for n in codigo_no_zip[:300]:
        f.write(f"  {n}{'  [pulado]' if n in versionados else ''}\n")
    f.write("\nPulados por já existirem no git:\n")
    for n in pulados[:300]:
        f.write(f"  {n}\n")
print(open(relatorio).read()[:4000])
print(f"::notice::Assets extraídos: {gravados} arquivos; {len(pulados)} pulados por já estarem no git; prefixo '{prefixo}'")

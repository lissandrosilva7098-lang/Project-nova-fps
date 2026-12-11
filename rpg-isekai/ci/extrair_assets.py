"""Extrai o zip de assets por cima do projeto, sem sobrescrever arquivos versionados no git.

Uso: python3 -I ci/extrair_assets.py <zip> <raiz_do_projeto> <relatorio.txt>
"""
import collections
import os
import subprocess
import sys
import zipfile

zpath, raiz, relatorio = sys.argv[1], os.path.abspath(sys.argv[2]), sys.argv[3]
versionados = set(subprocess.check_output(["git", "-C", raiz, "ls-files"], text=True).splitlines())
CONHECIDAS = {"assets", "addons", "scripts", "tests", "tools", ".godot"}

with zipfile.ZipFile(zpath) as z:
    infos = [i for i in z.infolist() if not i.is_dir()]
    tops = {i.filename.split("/", 1)[0] for i in infos}
    prefixo = ""
    if len(tops) == 1:
        unico = next(iter(tops))
        if unico not in CONHECIDAS and all("/" in i.filename for i in infos):
            prefixo = unico + "/"
    por_pasta = collections.Counter()
    bytes_pasta = collections.Counter()
    pulados, codigo_no_zip, gravados = [], [], 0
    for i in infos:
        nome = i.filename[len(prefixo):] if prefixo and i.filename.startswith(prefixo) else i.filename
        norm = os.path.normpath(nome)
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
    f.write(f"Prefixo removido: {prefixo or '(nenhum)'}\n")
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

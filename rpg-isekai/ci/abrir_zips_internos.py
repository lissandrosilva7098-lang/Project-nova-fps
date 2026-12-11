"""Abre os zips que vêm dentro de um pack de modelos (ex.: os 18 do Atahan3D), para o
Godot importar os modelos e eles irem para os pacotes baixáveis do jogo.

Uso: python3 -I ci/abrir_zips_internos.py <pasta> <relatorio.txt>

Cada zip vira uma pasta com o mesmo nome (sem .zip) e o zip é apagado. Zips que trazem
um projeto ou código (project.godot, .gd, .cs, .tscn, .unitypackage) ficam fechados:
abrir isso dentro do jogo misturaria configurações e scripts de outro projeto.
"""
import os
import sys
import zipfile

pasta, relatorio = sys.argv[1], sys.argv[2]
CODIGO = (".gd", ".cs", ".tscn", ".tres", ".godot", ".unitypackage", ".gdextension", ".dll", ".so")
linhas = []
for raiz, _dirs, arquivos in os.walk(pasta):
    for nome in sorted(arquivos):
        if not nome.lower().endswith(".zip"):
            continue
        caminho = os.path.join(raiz, nome)
        try:
            z = zipfile.ZipFile(caminho)
        except zipfile.BadZipFile:
            linhas.append(f"INVÁLIDO  {caminho}")
            continue
        with z:
            membros = [i for i in z.infolist() if not i.is_dir()]
            codigo = [i.filename for i in membros if i.filename.lower().endswith(CODIGO) or i.filename.endswith("project.godot")]
            if codigo:
                linhas.append(f"FECHADO   {caminho} ({len(membros)} arquivos; tem projeto/código, ex.: {codigo[0]})")
                continue
            destino = caminho[:-4]
            total = 0
            for i in membros:
                norm = os.path.normpath(i.filename)
                if norm.startswith("..") or os.path.isabs(norm):
                    raise SystemExit(f"Caminho inseguro em {caminho}: {i.filename}")
                alvo = os.path.join(destino, norm)
                os.makedirs(os.path.dirname(alvo), exist_ok=True)
                with z.open(i) as src, open(alvo, "wb") as dst:
                    while True:
                        bloco = src.read(16 * 1024 * 1024)
                        if not bloco:
                            break
                        dst.write(bloco)
                total += i.file_size
        os.remove(caminho)
        linhas.append(f"ABERTO    {caminho} -> {len(membros)} arquivos, {total / 1048576:.0f} MiB")
with open(relatorio, "w") as f:
    f.write("\n".join(linhas) + "\n")
print("\n".join(linhas))
abertos = sum(1 for l in linhas if l.startswith("ABERTO"))
print(f"::notice::Zips internos de {pasta}: {abertos} abertos, {len(linhas) - abertos} fechados ou inválidos")

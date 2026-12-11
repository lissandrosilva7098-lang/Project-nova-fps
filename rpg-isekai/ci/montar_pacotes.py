"""Separa o conteúdo pesado do jogo em pacotes .zip que o jogo baixa na primeira abertura.

Uso: python3 -I ci/montar_pacotes.py <export_completo.pck|.zip> <pasta_saida> <base_url> <versao> <conteudo.json> [essenciais.txt]

Com essenciais.txt (lista de res:// que a abertura do jogo carrega, gerada pelo próprio jogo
com -- --listar-essenciais=), esses recursos vão primeiro, em pacotes marcados "essencial":
o jogo baixa só eles antes de abrir e o resto chega em segundo plano.

Entrada: o pacote completo exportado pelo Godot (--export-pack "Android Debug" completo.pck;
o formato .pck aceita mais de 4 GB, o .zip do exportador não),
já com os recursos importados para Android. Tudo que fica em res://assets/ e res://Assets/
(e os arquivos de .godot/ que esses recursos usam) vai para os pacotes; o resto fica no APK.
Os pacotes são zip sem compressão (ZIP_STORED): o Godot lê arquivos guardados assim direto,
sem descompactar, e o carregamento no celular fica rápido. Cada pacote fica abaixo de
TAMANHO_MAX, bem abaixo do limite de 2 GB por arquivo do Releases.
Nome do pacote leva o começo do SHA-256: pacote igual entre versões não é baixado de novo.
"""
import hashlib
import json
import os
import re
import struct
import sys
import zipfile

TAMANHO_MAX = 1000 * 1024 * 1024
DATA_FIXA = (2026, 1, 1, 0, 0, 0)
EXTRAS = (".godot/uid_cache.bin", ".godot/global_script_class_cache.cfg")
# Os nomes podem ter espaço ("rowing-oar_Fresh pixel orm.png"): vai até a aspas.
REF = re.compile(r'res://(\.godot/[^"\n]+)')



class Pck:
    """Leitor mínimo do .pck do Godot 4 (formato 2 a 4: índice de arquivos com offsets de 64 bits)."""

    def __init__(self, caminho):
        self.f = open(caminho, "rb")
        cab = self.f.read(40)
        magia = cab[:4]
        versao, _maj, _min, _pat, bandeiras = struct.unpack("<5I", cab[4:24])
        if magia != b"GDPC" or versao not in (2, 3, 4):
            raise SystemExit(f"Não é um .pck do Godot 4 conhecido: {caminho} (versão {versao})")
        if bandeiras & 1:
            raise SystemExit("O .pck tem índice criptografado; exporte sem criptografia")
        base, indice = struct.unpack("<2Q", cab[24:40])
        if versao == 2:
            # Formato 2: sem offset do índice; ele vem logo após os 16 inteiros reservados.
            indice = 24 + 8 + 16 * 4
        self.f.seek(indice)
        n = struct.unpack("<I", self.f.read(4))[0]
        self.entradas = {}
        for _ in range(n):
            tam_nome = struct.unpack("<I", self.f.read(4))[0]
            nome = self.f.read(tam_nome).rstrip(b"\0").decode("utf-8")
            desloc, tamanho = struct.unpack("<2Q", self.f.read(16))
            self.f.read(16)  # md5
            fl = struct.unpack("<I", self.f.read(4))[0]
            if fl & 1:
                raise SystemExit(f"Arquivo criptografado no .pck: {nome}")
            if fl & 2:
                continue  # marcado como removido (pacote de correção)
            inicio = (base if bandeiras & 2 else 0) + desloc
            self.entradas[nome] = (inicio, tamanho)

    def nomes(self):
        return list(self.entradas)

    def tamanho(self, nome):
        return self.entradas[nome][1]

    def ler(self, nome):
        inicio, tamanho = self.entradas[nome]
        self.f.seek(inicio)
        return self.f.read(tamanho)

    def blocos(self, nome, bloco=16 * 1024 * 1024):
        inicio, tamanho = self.entradas[nome]
        pos = 0
        while pos < tamanho:
            self.f.seek(inicio + pos)
            dados = self.f.read(min(bloco, tamanho - pos))
            if not dados:
                raise SystemExit(f".pck cortado em {nome}")
            pos += len(dados)
            yield dados


class Zip:
    def __init__(self, caminho):
        self.z = zipfile.ZipFile(caminho)
        self.infos = {i.filename: i for i in self.z.infolist() if not i.is_dir()}

    def nomes(self):
        return list(self.infos)

    def tamanho(self, nome):
        return self.infos[nome].file_size

    def ler(self, nome):
        return self.z.read(self.infos[nome])

    def blocos(self, nome, bloco=16 * 1024 * 1024):
        with self.z.open(self.infos[nome]) as src:
            while True:
                dados = src.read(bloco)
                if not dados:
                    return
                yield dados


origem, saida, base_url, versao, json_saida = sys.argv[1:6]
lista_ess = sys.argv[6] if len(sys.argv) > 6 else ""
essenciais_src = set()
if lista_ess:
    with open(lista_ess, encoding="utf-8") as f:
        for linha in f:
            linha = linha.strip()
            if linha.startswith("res://"):
                essenciais_src.add(linha[len("res://"):])
    if not essenciais_src:
        raise SystemExit(f"A lista do pacote inicial está vazia: {lista_ess}")
os.makedirs(saida, exist_ok=True)

if True:
    z = Pck(origem) if origem.lower().endswith(".pck") else Zip(origem)
    infos = {n: n for n in z.nomes()}
    fontes = sorted(n for n in infos if n.lower().startswith("assets/"))
    escolhidos = set(fontes)
    sem_dado = []
    for n in fontes:
        if n.endswith((".import", ".remap")):
            texto = z.ler(n).decode("utf-8", "replace")
            for ref in REF.findall(texto):
                if ref in infos:
                    escolhidos.add(ref)
                else:
                    sem_dado.append(f"{n} -> {ref}")
    for extra in EXTRAS:
        if extra in infos:
            escolhidos.add(extra)

    # Agrupa por pasta de origem para os pacotes mudarem pouco entre versões:
    # cada arquivo importado vai junto do recurso que o usa.
    dono = {}
    for n in fontes:
        dono[n] = n
        if n.endswith((".import", ".remap")):
            for ref in REF.findall(z.ler(n).decode("utf-8", "replace")):
                dono.setdefault(ref, n)
    def essencial(n):
        if not essenciais_src:
            return False
        if n in EXTRAS:
            return True
        d = dono.get(n, n)
        src = d[: -len(".import")] if d.endswith(".import") else d[: -len(".remap")] if d.endswith(".remap") else d
        if src in essenciais_src:
            return True
        # arquivos de dados soltos (json, md, txt) e pequenos vão junto do começo
        return d == n and not n.endswith((".import", ".remap")) and z.tamanho(n) < 1024 * 1024

    def agrupar(nomes):
        res, atual, tam = [], [], 0
        for n in sorted(nomes, key=lambda n: (dono.get(n, "~" + n), n)):
            t = z.tamanho(n)
            if atual and tam + t > TAMANHO_MAX:
                res.append(atual)
                atual, tam = [], 0
            atual.append(n)
            tam += t
        if atual:
            res.append(atual)
        return res

    ess = {n for n in escolhidos if essencial(n)}
    grupos_ess = agrupar(ess)
    grupos = grupos_ess + agrupar(escolhidos - ess)

    pacotes = []
    for idx, grupo in enumerate(grupos, 1):
        tmp = os.path.join(saida, f"tmp-{idx:02d}.zip")
        with zipfile.ZipFile(tmp, "w", compression=zipfile.ZIP_STORED, allowZip64=True) as out:
            for n in grupo:
                zi = zipfile.ZipInfo(n, DATA_FIXA)
                zi.compress_type = zipfile.ZIP_STORED
                zi.external_attr = 0o644 << 16
                with out.open(zi, "w", force_zip64=z.tamanho(n) > 2**31) as dst:
                    for bloco in z.blocos(n):
                        dst.write(bloco)
        h = hashlib.sha256()
        with open(tmp, "rb") as f:
            for bloco in iter(lambda: f.read(16 * 1024 * 1024), b""):
                h.update(bloco)
        sha = h.hexdigest()
        nome = f"rpg-conteudo-{idx:02d}-{sha[:10]}.zip"
        os.replace(tmp, os.path.join(saida, nome))
        tamanho = os.path.getsize(os.path.join(saida, nome))
        pacotes.append({"arquivo": nome, "tamanho": tamanho, "sha256": sha, "arquivos": len(grupo), "essencial": idx <= len(grupos_ess)})
        print(f"{nome}: {len(grupo)} arquivos, {tamanho / 1048576:.0f} MiB{' (inicial)' if idx <= len(grupos_ess) else ''}", flush=True)

    # Amostras para o teste de fumaça: recursos de origem espalhados pelos pacotes.
    # Só recursos que o Godot conseguiu importar (o .import aponta para dado que existe).
    sem_importacao = []
    recursos = []
    for n in fontes:
        if n.endswith(".import"):
            refs = REF.findall(z.ler(n).decode("utf-8", "replace"))
            if refs and all(r in infos for r in refs):
                recursos.append(n[: -len(".import")])
            else:
                sem_importacao.append(n[: -len(".import")])
    recursos += [n[: -len(".remap")] for n in fontes if n.endswith(".remap")]
    recursos = sorted(set(recursos))
    passo = max(1, len(recursos) // 40)
    amostras = ["res://" + r for r in recursos[::passo][:40]]

manifesto = {
    "versao": versao,
    "base_url": base_url,
    "total": sum(p["tamanho"] for p in pacotes),
    "pacotes": [{k: p[k] for k in ("arquivo", "tamanho", "sha256", "essencial")} for p in pacotes],
    "amostras": amostras,
}
with open(json_saida, "w") as f:
    json.dump(manifesto, f, indent=2, ensure_ascii=False)
print(f"::notice::Pacotes de conteúdo: {len(pacotes)}, total {manifesto['total'] / 1048576:.0f} MiB, {len(escolhidos)} arquivos")
inicial = sum(p["tamanho"] for p in pacotes if p["essencial"])
print(f"::notice::Pacote inicial (baixado antes de jogar): {sum(1 for p in pacotes if p['essencial'])} pacote(s), {inicial / 1048576:.0f} MiB; {len(essenciais_src)} recursos na lista")
if sem_dado:
    print(f"::warning::{len(sem_dado)} referências a .godot/ sem arquivo no export (ex.: {sem_dado[0]})")
if sem_importacao:
    print(f"::warning::{len(sem_importacao)} arquivos que o Godot não importou (ficam fora do jogo até corrigir), ex.: {sem_importacao[0]}")
    with open(os.path.join(os.environ.get("LOGS", os.path.dirname(json_saida)), "06-nao-importados.txt"), "w") as f:
        f.write("\n".join(sem_importacao) + "\n")

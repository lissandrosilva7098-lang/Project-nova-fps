# Texturas e materiais

> Especificação viva. Estado real primeiro; plano depois. Atualize ao mudar o sistema. Estados: Planejado · Em desenvolvimento · Implementado · Testado (computador) · Pendente · Bloqueado.

## Estado
PBR com conjuntos da Godot TPS Demo (CC-BY 3.0) e texturas procedurais próprias (numpy, semente fixa); compressão VRAM (ETC2/ASTC no Android); regra: sem emissão branca com textura de emissão; albedo ≤ 1 (o build da arma bloqueia valores maiores).

## Pacote de texturas HD avançadas (Planejado, onda C)
`.pck` opcional com texturas 2048 px nos MESMOS caminhos `res://`, carregado no boot por `ProjectSettings.load_resource_pack(path, true)` antes de qualquer cena; importado pelo seletor de arquivos do Android para `user://packs/`; removível; independente dos presets gráficos; o jogo funciona sem ele. Fontes HD: versões 2048 geradas junto das normais (ex.: `assets/textures/protagonist/hd/`), fora do APK.

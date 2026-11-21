# Pipeline 3D do Projeto NOVA (Blender headless → Godot 4.7)

Desde a Fase 02.3 os modelos do NOVA são gerados por **script** no Blender, sem interface gráfica, e validados com **capturas reais do Godot**. Tudo é reproduzível: apagar os modelos e rodar os scripts recria os mesmos arquivos.

## Ferramentas (todas gratuitas)

| Ferramenta | Versão | Papel |
|---|---|---|
| Blender como módulo Python (`pip install bpy`) | 5.2.4 LTS, Python 3.13 | modelagem, booleanos, chanfros, UV, redução de malha, exportação |
| Godot | 4.7-stable | importação, materiais, render de validação (`--rendering-method mobile`) |
| xvfb + Mesa (lavapipe, Vulkan por software) | do sistema | render real do Godot sem GPU/monitor, para capturas |
| Python 3 + Pillow | do sistema | preparo das texturas (redução a 1024 px) e folhas de comparação |

Também funciona com o Blender instalado normalmente: `blender --background --python tools/blender/build_assets.py`.

## Passo a passo

```bash
# 1. Ambiente do Blender (uma vez)
python3.13 -m venv blenv && blenv/bin/pip install bpy==5.2.4

# 2. Modelos: arma Pulso Zéfiro + arquitetura da arena (OBJ em assets/models/)
blenv/bin/python tools/blender/build_assets.py
#    com os robôs (precisa de um clone de github.com/godotengine/tps-demo):
blenv/bin/python tools/blender/build_assets.py --characters /caminho/tps-demo

# 3. Texturas de terceiros (reduz a 1024 px e copia a licença)
python3 tools/prepare_thirdparty_assets.py /caminho/tps-demo

# 4. Materiais PBR (.tres) e cena da arena (.tscn)
python3 -I tools/generate_materials.py
python3 -I tools/generate_arena.py

# 5. Importar no Godot e testar
godot --headless --path . --import
godot --headless --path . --script res://tests/test_runner.gd

# 6. Validação visual REAL (Godot, não Blender)
xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-method mobile \
    --resolution 1280x720 --script res://tools/capture_arena.gd -- capturas/ depois_
xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-method mobile \
    --resolution 1280x720 --script res://tools/measure_arena.gd
```

## Scripts

| Arquivo | O que faz |
|---|---|
| `tools/blender/nova_bpy.py` | biblioteca: caixas/cilindros/cunhas com chanfro, booleanos exatos, arrays, união, UV por projeção em caixa (1 m = 1 UV, texel uniforme), sombreamento suave com arestas vivas, exportação OBJ (−Z à frente, Y para cima) |
| `tools/blender/build_weapon.py` | Pulso Zéfiro em 7 peças (corpo, cano, coronha, empunhadura, carregador, mira, faixa de brilho) |
| `tools/blender/build_architecture.py` | pilar, contraforte, portal, poste, barreiras, caixas, blocos (cada um com malha de brilho separada) |
| `tools/blender/convert_tps_characters.py` | importa os robôs da TPS Demo, reduz a malha (Decimate), renomeia e organiza as animações (NLA) e exporta GLB |
| `tools/blender/build_assets.py` | roda tudo e imprime os triângulos de cada malha |
| `tools/generate_materials.py` | cria os materiais PBR (albedo, normal, ORM, emissão com cor preta) e os `.import` das texturas |
| `tools/generate_arena.py` | monta a arena (geometria, colisões, luzes, céu, sonda de reflexo) |
| `tools/capture_arena.gd` / `tools/capture_diagnostics.gd` | capturas reais do jogo em enquadramentos fixos |
| `tools/measure_arena.gd` | draw calls, objetos, primitivas e memória de vídeo nos mesmos enquadramentos |

## Orçamento e otimização (Android)

| Item | Limite usado | Atual |
|---|---|---|
| Arma em primeira pessoa | 4–9 mil triângulos | ~6,7 mil |
| Inimigo | 2–9 mil | ~6,5 mil |
| Jogador | ≤ 14 mil | ~10,8 mil |
| Arena (malhas únicas, testado) | ≤ 60 mil | dentro (teste `test_visuals`) |
| Texturas | 1024 px, compressão VRAM (ETC2/ASTC no Android) | ~34 MB em VRAM |
| Sombras do sol | 2 divisões, até 50 m | — |

- Peças repetidas compartilham malha e material; o `StaticMeshBatcher` agrupa por material.
- Brilhos ficam em malhas separadas, sem sombra.
- **LOD:** ainda não há níveis de detalhe. O caminho é gerar no Blender versões reduzidas (Decimate, como nos robôs) e usar `visibility_range` do Godot. Fica para quando o FPS no aparelho pedir.
- **Rig e animação:** os robôs usam o esqueleto e as animações originais da TPS Demo (reduzidas e reorganizadas no Blender). Rig próprio só faz sentido com um personagem próprio.

## Regras

- Validar no Godot, nunca no Blender: as capturas do jogo são feitas pelo `capture_arena.gd`.
- Asset de terceiros só com licença verificada e registro em `ASSET_CREDITS.md`.
- Nada de serviço pago.

## Blender Skills (arjun988/blender-skills)

Avaliado na Fase 02.3 (clone local, versão 1.3.0, licença MIT, 94 skills em Markdown para Claude Code/Cursor/Kiro/Codex, incluindo `hard-surface`, `godot-export`, `lod-pipeline`, `materials`, `uv-workflow`, `rigging`, `genre-shooter`, `sci-fi-punk-worlds`, `asset-optimization`). As skills **executam pelo Blender MCP** (addon `blender-mcp` dentro de um Blender **com interface** ouvindo em `localhost:9876`; o `.mcp.json` de exemplo é para Windows). Neste pipeline sem interface o MCP não se aplica, então as skills servem só como **referência de boas práticas** — nada foi instalado no projeto. Ver o relatório da Fase 02.3.

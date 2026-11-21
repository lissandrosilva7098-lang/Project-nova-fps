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

## Protagonista (Fase 02.4) — personagem próprio com esqueleto, capa e animações

Script: `tools/blender/build_protagonist.py` (usa `nova_bpy.py`, com as funções novas `grid_box`, `deform`, `loft`, `set_color`, `bind`, `export_glb` acrescentadas sem mudar as antigas).

```bash
/tmp/claude-0/tools/blenv/bin/python -I tools/blender/build_protagonist.py   # ~10 s
godot --headless --path . --import
xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-method mobile \
    --resolution 1280x720 --script res://tools/capture_protagonist.gd -- docs/capturas/fase02_4
```

Saídas (todas geradas, reproduzíveis):

| Arquivo | Conteúdo |
|---|---|
| `assets/models/characters/nova_protagonist.glb` | malhas com pele, esqueleto de 32 ossos, 10 animações |
| `assets/models/characters/nova_protagonist.glb.import` | liga cada material do GLB ao `.tres` externo (**versionado à força**, ver abaixo); os ciclos são marcados pelo `CharacterVisual` |
| `assets/materials/protagonist_*.tres` | 10 materiais (um por peça; as duas ombreiras dividem `protagonist_pauldron`) |
| `assets/textures/protagonist/*.png` (+ `.import`) | texturas **procedurais próprias**, 512 px, repetíveis: desgaste de metal (albedo, normal, ORM) e trama de tecido (normal, ORM); compressão VRAM |

Como é feito:
- **Peças hard-surface** com chanfro real (Bevel com normais endurecidas), placas abauladas (`grid_box` + `deform`/esferização) e tubos com anéis (`loft`) nas articulações do traje.
- **Cores por vértice** (aço escuro, grafite, bronze, marfim, traje, capa) num único material por peça: várias cores com uma chamada de desenho. No Godot os materiais usam `vertex_color_use_as_albedo` e `vertex_color_is_srgb`.
- **Pesos**: placas rígidas presas a um osso (ou mistura fixa, ex. ombreira 60 % braço / 40 % clavícula); traje com pesos pela distância aos ossos (2 influências); capa com pesos coluna (L/C/R) × elo (1..4), topo preso ao peito.
- **Animações**: poses por função a 30 quadros/s, com chave em todos os quadros (interpolação linear). As mãos que seguram a arma usam **IK de 2 ossos** calculado no script: o `weapon.R` fica exatamente no ponto da empunhadura com o cano para a frente. Ciclos com a última chave igual à primeira.
- **`shoot`/`reload` só de parte superior**: o exportador do Blender grava todos os ossos; `upper_only()` tira do GLB os canais das pernas/quadril/capa. O importador do Godot volta a completar os ossos sem canal com a pose de descanso, e o `CharacterVisual` remove essas faixas ao carregar (`upper_body_animations`).
- **Convenção de ossos** (conferida no Godot): osso do Blender apontando para +Z com roll 0 chega ao Godot com base identidade. O `weapon.R` aponta para +Y do Blender, o que no Godot dá +Y do osso = cima da arma e -Z = cano.

### Capa: `SpringBoneSimulator3D` (Godot 4.7)
O `CharacterVisual` cria em tempo de execução um `SpringBoneSimulator3D` filho do `Skeleton3D` quando acha cadeias `cape.<coluna>.<n>`: 3 cadeias × 4 juntas (+ ponta estendida), rigidez 1,6, arrasto 0,5, gravidade 0,6, centro na origem do mundo (a capa sente o deslocamento e o giro do personagem) e 5 cápsulas de colisão (quadril, coxas e canelas) para não atravessar as pernas. As animações também têm chave nos ossos da capa (levanta na corrida, no ar e na queda); as molas acrescentam o balanço secundário. Custo: só CPU, 12 juntas e 5 cápsulas por personagem — desprezível perto da física e do render. SoftBody3D foi descartado (caro no Android).

### Orçamento do protagonista
| Malha | Triângulos |
|---|---|
| Helmet | 2350 |
| Torso | 2472 |
| Legs | 2904 |
| Arms | 2032 |
| Pauldron_L / Pauldron_R | 820 + 820 |
| Belt | 656 |
| Undersuit | 624 |
| Cape | 192 |
| Visor (olhos e filetes ciano) | 172 |
| Core | 164 |
| **Total** | **13 206** (limite 14 000) |

11 malhas = 11 chamadas de desenho (mais as de sombra). O Godot gera LODs automáticos das malhas na importação (`meshes/generate_lods=true`).

### Observações
- O `.gitignore` ignora `*.import`. Os `.import` do protagonista (GLB e texturas) foram adicionados com `git add -f`, porque definem os materiais externos e a compressão VRAM. Sugestão: exceção no `.gitignore` para `assets/textures/**/*.png.import` e `assets/models/characters/nova_protagonist.glb.import`.
- `player.gd` gira o `BodyMesh` 180° em Y a cada quadro (convenção do robô da TPS Demo, que olha para +Z). O protagonista olha para -Z (contrato), então esse giro precisa virar 0° quando ele for ligado ao jogador (tarefa 2A).
- Prévia: `characters/preview/protagonist_preview.tscn`. A captura prende a Pulso Zéfiro ao `weapon.R` só para mostrar o contrato; a arma definitiva vem das tarefas 1C/2A.

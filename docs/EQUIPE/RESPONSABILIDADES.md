# Responsabilidades e donos de arquivos

Regra: **quem é dono edita; os demais pedem ao dono (via coordenador).** Dois agentes nunca editam o mesmo arquivo ao mesmo tempo. Pastas compartilhadas listadas no fim.

| Área / agente | Dono de |
|---|---|
| **Coordenador** | `CLAUDE.md`, `.claude/**`, `docs/EQUIPE/**`, `README.md`, `docs/ROADMAP.md`, `docs/FASE*.md`, `project.godot` (autoloads/config), integração e commits |
| **Arte 3D e assets** (`arte-3d-assets`) | `assets/**`, `tools/blender/**`, `tools/generate_materials.py`, `tools/generate_visuals.py`, `tools/prepare_thirdparty_assets.py`, `characters/**`, `weapons/models/**`, `ASSET_CREDITS.md`, `docs/PIPELINE_3D.md` |
| **Gameplay e combate** (`gameplay-combate`) | `player/**`, `camera/**`, `combat/**`, `weapons/*.gd`, `abilities/**`, `core/input/**`, `core/physics/**`, `ui/hud/**`, `ui/touch*`, `ui/debug/**`, `resources/definitions/{weapons,abilities,camera_profiles}`, `docs/ENTRADA.md` |
| **Mundo, mapas e missões** (`mundo-mapas-missoes`) | `world/**`, `missions/**`, `tools/generate_arena.py`, `resources/definitions/{missions,scenes}`, `core/scenes/**` |
| **Inimigos, IA e progressão** (`inimigos-ia-progressao`) | `enemies/**` (lógica, não o modelo), `inventory/**`, `equipment/**`, `progression/**`, `save_system/sections/**` (progressão), `resources/definitions/{enemies,equipment}` |
| **Qualidade e otimização** (`qualidade-otimizacao`) | `tests/**`, `tools/validate_project.py`, `tools/capture_*.gd`, `tools/measure_arena.gd`, `.github/workflows/**`, `docs/{VALIDACAO_AUTOMATICA,RELATORIO_VALIDACAO,DESEMPENHO_E_FPS,EXPORTACAO_ANDROID}.md` |

## Áreas compartilhadas (alteração só com coordenação do coordenador)
`core/**` (exceto `core/input`, `core/physics`, `core/scenes`), `audio/**`, `ui/main_menu`, `ui/pause`, `ui/settings`, `ui/common`, `save_system/*.gd`, `resources/config`, `export_presets.cfg`. O coordenador atribui UM responsável por tarefa.

## Cruzamentos comuns
- Novo inimigo: IA escreve a definição/lógica; arte entrega modelo/animações; qualidade valida.
- Novo mapa: mundo gera a cena; arte entrega peças/materiais; IA define spawns; qualidade mede custo.
- Nova arma: gameplay escreve definição/lógica; arte entrega modelo; qualidade valida.
- Testes de uma mudança: o dono escreve os testes da sua área em `tests/cases/` **em arquivo próprio da tarefa**; qualidade revisa e roda a suíte completa.

## Fronteiras esclarecidas (resolvem ambiguidades encontradas no teste de roteamento)
- **Assalto / ondas / encontros:** a *estrutura* (definição de ondas, objetivos, eventos, gatilhos, cena da arena do assalto) é do **mundo** (`missions/**`, `resources/definitions/missions`). *Quais inimigos* e *como se comportam* é da **IA**. O mundo referencia ids de inimigos definidos pela IA; os ids/nomes são combinados num "contrato" escrito pelo coordenador antes de começar.
- **Chefe:** comportamento, fases de combate, vida e loot = **IA**; arena, gatilho e cena do encontro = **mundo**; modelo e animações = **arte**.
- **HUD de ondas/chefe/objetivo:** é UI de combate ⇒ **gameplay** implementa (`ui/hud/**`); o mundo/IA fornecem os dados (sinais no `EventBus`).
- **Áudio e VFX:** `audio/**` e VFX de arma = **gameplay**; sons/efeitos como asset (arquivos, licenças) = **arte**; música/ambiência de mapa = **mundo** pede, arte fornece.
- **Cena do inimigo (`enemies/enemy.tscn`) e AnimationPlayer:** lógica e mapeamento estado→animação = **IA**; arquivos de modelo/animação (`.glb`) = **arte**.
- **Registro de testes:** `tests/test_runner.gd` descobre `tests/cases/test_*.gd` sozinho (sem registro manual). O dono escreve seu arquivo de teste; **qualidade** revisa e roda a suíte.
- **Novo "sistema" (ex.: motor de ondas que não existe):** conta como mudança arquitetural ⇒ o coordenador propõe o desenho e **espera aprovação do dono**. Nova arma, novo inimigo ou novo mapa usando sistemas existentes **não** exigem aprovação.

## Fase 3 — papéis pedidos pelo dono × agentes reais
| Papel pedido | Nesta sessão (agente acionável) | A partir da próxima sessão |
|---|---|---|
| 1 Pesquisa visual e técnica | `arte-3d-assets` (WebSearch) | `pesquisa-visual` (só escreve em `docs/referencias/`) |
| 2 Modelagem 3D | `arte-3d-assets` | `arte-3d-assets` |
| 3 Arte e texturas | `arte-3d-assets` | `arte-3d-assets` |
| 4 Animações | `arte-3d-assets` (keyframes) + `gameplay-combate` (AnimationTree) | `animacao` |
| 5 Gameplay e combate | `gameplay-combate` | `gameplay-combate` |
| 6 Ambientes e missões | `mundo-mapas-missoes` | `mundo-mapas-missoes` |
| 7 QA e testes | `qualidade-otimizacao` | `qualidade-otimizacao` |
| 8 Otimização Android | `qualidade-otimizacao` | `otimizacao-android` |
| (extra) VFX | `gameplay-combate` | `vfx-efeitos` (`vfx/**`, `assets/vfx/**`, `assets/shaders/**`) |
| IA, inimigos, progressão, loot | `inimigos-ia-progressao` | `inimigos-ia-progressao` |

## Fase 3 — donos das pastas novas
| Pasta | Dono |
|---|---|
| `ui/title/**`, `assets/ui/title/**`, `tools/ui/**` | arte (tela de entrada) |
| `assets/ui/icons/**`, `ui/hud/**` (mobile) | gameplay |
| `world/interaction/**`, `world/missions/**`, `world/hub/**`, `missions/**`, `resources/definitions/missions/**` | mundo |
| `inventory/**`, `equipment/**`, `progression/**`, `resources/definitions/items/**` | IA/progressão |
| `abilities/**`, `resources/definitions/abilities/**`, `vfx/**` (até a sessão com `vfx-efeitos`) | gameplay |
| `core/events/event_bus.gd` (contrato de sinais) | coordenador |

# Estado do Projeto NOVA (congelado em 2026-11-21)

> **Desde a Fase 3 o estado vivo é `STATUS_ATUAL.md` (raiz) e os bugs estão em `BUGS_E_PENDENCIAS.md`.** Este arquivo fica como registro do fim da Fase 02.3/02.4.

> Todos os agentes consultam este arquivo ao começar e o atualizam ao terminar. Última atualização: Fase 02.3 entregue; equipe de agentes configurada. Branch: `ccr-8c2eba1e-5sc3c5`.

## 1. Visão
Looter-shooter offline para Android, jogado em FPS e TPS, com identidade sci-fi própria (arena tecnológica, acentos ciano/magenta), foco em sensação de tiro, loot e progressão. Qualidade visual alta mas **original** (referência de qualidade, não de cópia). Jogado no RedMagic 11 Pro Plus (toque, mouse/teclado em monitor externo, controle Machenike G5 Pro). Desenvolvimento 100% pelo celular do dono: tudo precisa ser validado em nuvem/CI.

## 2. Arquitetura (resumo; detalhes em `docs/ARQUITETURA.md`, `DECISOES_TECNICAS.md`, `CONVENCOES.md`)
Godot 4.7, GDScript tipado, renderizador Mobile (Vulkan), autoloads de serviço (EventBus, GameSettings, InputService, SaveManager, AudioManager, GameManager...). Jogo orientado a dados (`GameDefinition` `.tres`: armas, inimigos, habilidades, equipamentos, missões). Mapas gerados por script (`tools/generate_arena.py`). Entrada unificada (toque/teclado-mouse/controle). Save em seções com migração.

## 3. Sistemas implementados (validados em computador; físico pendente)
- Personagem, vida, locomoção, FPS/TPS, câmera; controles de toque; teclado/mouse (cursor transparente no gameplay); controle (mapeamento Android, diagnóstico por camadas F9).
- Arma Pulso Zéfiro (modelo Blender), disparo, recarga, munição, feedback.
- Inimigo Rastreador (robô animado, IA IDLE/PATROL/CHASE/ATTACK/DEAD), respawn, HUD, pausa, configurações (gráficos, áudio, controles, câmera, depuração), áudio de combate.
- Arena Zênite (arquitetura Blender, PBR da TPS Demo CC-BY 3.0, ReflectionProbe, sombras 2 divisões), batching de malhas.
- Pipeline 3D (Blender headless), testes (230 testes, 1650 verificações), CI (validação + APK debug + ZIPs).

## 4. Em desenvolvimento
Nada em andamento. (Aguardando teste físico da Fase 02.3.)

## 5. Pendentes (roadmap)
Mais armas e categorias, recuo/zoom, habilidades/poderes, navegação por malha e mais inimigos/chefes, loot/raridades, inventário/equipamento/progressão, missões/assaltos e novas regiões, salvar combate/progresso, remapeamento de controles, botão de mira no toque, música/ambiência, LOD, personagem próprio com rig, medir presets gráficos no aparelho. Detalhes: `docs/ROADMAP.md`.

## 6. Dependências e ferramentas (verificadas nesta sessão)
| Ferramenta | Situação |
|---|---|
| Godot 4.7-stable | `/tmp/claude-0/tools/Godot_v4.7-stable_linux.x86_64` — funciona (ambiente efêmero: pode precisar baixar de novo, com SHA-512) |
| Blender 5.2.4 LTS (módulo `bpy`) | venv `/tmp/claude-0/tools/blenv` — funciona headless (efêmero: `pip install bpy==5.2.4`, Python 3.13) |
| Python 3 + Pillow | disponível |
| xvfb + Mesa lavapipe | disponível: capturas reais do Godot sem GPU |
| git | disponível; push direto funciona |
| `gh` CLI | **sem login** (token inválido): usar as ferramentas GitHub MCP para Actions/artefatos |
| GitHub Actions | `godot-validate.yml`, `android-debug.yml` |
| Blender Skills (arjun988) | avaliado, **não instalado**: exige Blender com GUI + MCP; só referência (`/home/user/kenneynl/blender-skills`, efêmero) |
| Pesquisa/assets | WebSearch disponível; sites de assets (Poly Haven etc.) estavam bloqueados; usado repositório público (Godot TPS Demo) |
Sem serviços pagos, sem credenciais pessoais.

## 7. Equipe e responsabilidades
Ver `docs/EQUIPE/RESPONSABILIDADES.md` (donos de arquivos) e `PROTOCOLO.md` (acionamento, fluxo, relatório). Agentes em `.claude/agents/`.

## 8. Problemas conhecidos
- Machenike G5 Pro: causa de "nenhum botão funciona" **não confirmada**; usar diagnóstico F9 no aparelho.
- DeskPad não lista o NOVA: hipóteses no `docs/FASE02_3.md`; correção possível exige Gradle (decisão do dono).
- Cursor/captura do mouse no Android, FPS real, calor e visual na GPU do aparelho: só o teste físico confirma.
- Qualidade visual ainda abaixo de AAA; sem LOD; ambiente de desenvolvimento efêmero (ferramentas em `/tmp` somem entre sessões).

## 9. Próximas tarefas prioritárias
1. Teste físico da Fase 02.3 (arena, cursor, controle F9, DeskPad, FPS com F10) → decidir correções.
2. Conforme resultado: ajustes de entrada/controle; depois escolher a próxima fase (não definida pelo dono).

## 10. Histórico
| Fase | Resumo | Doc |
|---|---|---|
| 01 | Fundação, arquitetura, save, configurações | `README`, `ARQUITETURA` |
| 02 | Personagem, câmera, arena, arma, inimigo, HUD, testes, CI | `FASE02` |
| 02.1 | Tiro, teclado/mouse, controle, monitor externo, FPS, áudio, batching | `FASE02_1` |
| 02.2 | Captura do mouse, mira, diagnóstico, mapeamento de controle, 1ª evolução visual | `FASE02_2` |
| 02.3 | Arena branca corrigida, arte Blender/PBR, robôs, cursor, teste do controle, painel desligado | `FASE02_3`, `PIPELINE_3D` |
| Equipe | Configuração dos 6 agentes e documentação central | `docs/EQUIPE/` |

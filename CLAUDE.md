# Projeto NOVA — instruções para o Claude Code

Jogo offline para Android (looter-shooter, FPS/TPS) em **Godot 4.7 / GDScript**. O dono trabalha **somente pelo celular** (sem PC): tudo é validado aqui e pelo GitHub Actions; o aparelho é um RedMagic 11 Pro Plus, com mouse/monitor externo e controle Machenike G5 Pro.

## Recuperar o contexto (toda sessão começa aqui)
1. Este arquivo → 2. `STATUS_ATUAL.md` (fase, estado por sistema, próxima tarefa exata) → 3. `BUGS_E_PENDENCIAS.md` se a tarefa tocar em bug → 4. só a especificação do sistema em `docs/ESPECIFICACOES/` e o plano `docs/FASE3_PLANO.md` (contrato de ids/sinais). Não releia históricos inteiros (`docs/HISTORICO_SESSOES/`) sem necessidade.
Ao terminar: atualizar `STATUS_ATUAL.md`, `BUGS_E_PENDENCIAS.md`, um arquivo em `docs/HISTORICO_SESSOES/`, conferir `git status` e deixar tudo commitado e enviado.

## Identidade
Sci-fi original (protagonista guerreiro com capacete de orelhas de lobo, capa, armadura branca/preta/vermelha — refs. em `docs/referencias/imagens/`), FPS/TPS, armas e habilidades, inimigos e chefes, missões/assaltos, hub, equipamentos e progressão. Qualidade inspirada em Destiny 2/Destiny Rising sem copiar conteúdo protegido. Proibido: gacha, energia/limites diários, progressão por login.

## Equipe de agentes (leia primeiro)
A sessão principal do Claude Code **faz o papel de COORDENADOR** e aciona os especialistas definidos em `.claude/agents/`:
`arte-3d-assets`, `gameplay-combate`, `mundo-mapas-missoes`, `inimigos-ia-progressao`, `qualidade-otimizacao` (e `coordenador`, usado para planejar/revisar).
Briefing comum dos agentes: `docs/EQUIPE/BRIEFING_FASE3.md`. Documentação da equipe, em `docs/EQUIPE/`: `ESTADO_DO_PROJETO.md` (estado vivo), `RESPONSABILIDADES.md` (donos de arquivos), `PROTOCOLO.md` (acionamento, fluxo, relatório). **Consulte antes de agir e atualize ao terminar.**

## Regras permanentes
- Idioma: português do Brasil (código, comentários, commits, relatórios).
- Branch de trabalho: a indicada na sessão (Fase 02.4: `claude/nova-fase-02-4-540dd9`; antes `ccr-8c2eba1e-5sc3c5`); não criar outras sem pedido. Os workflows do CI só rodam nos branches listados em `on.push.branches`: ao trocar de branch, acrescente-o lá. Commits coerentes por etapa; PR só se o dono pedir.
- Não refazer nem descartar trabalho existente; preservar arquitetura (`docs/ARQUITETURA.md`, `docs/DECISOES_TECNICAS.md`, `docs/CONVENCOES.md`).
- Aprovação do dono antes de: mudança arquitetural, excluir sistemas, ações destrutivas/irreversíveis, serviços pagos, credenciais pessoais, alterar outros repositórios.
- Assets: só gratuitos com licença verificada, registrados em `ASSET_CREDITS.md` (ver `docs/DIRETRIZES_PERMANENTES.md`); sem cópia de obras protegidas.
- Honestidade: simulação/render em computador ≠ teste físico no Android. Nunca declarar compatível/validado o que só o aparelho confirma. Nunca declarar pronto sem executar os testes.
- Nunca enfraquecer testes para ficar verde; nunca versionar segredos/keystores.

## Comandos de validação
- Estático: `python3 -I tools/validate_project.py`
- Godot local: `/tmp/claude-0/tools/Godot_v4.7-stable_linux.x86_64` (verifique; pode precisar baixar o 4.7-stable oficial com checksum)
- Importar: `godot --headless --path . --import`
- Testes: `xvfb-run -a godot --headless --path . --script res://tests/test_runner.gd [-- --only=nome]` (minutos; use segundo plano)
- Capturas reais (exigem `mesa-vulkan-drivers`; sem ele o Godot cai em silêncio para OpenGL — confira "Forward Mobile" no log): `VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-method mobile --resolution 1280x720 --script res://tools/capture_arena.gd -- <pasta>`
- Blender headless: pacote `bpy` 5.2.4 em venv (`/tmp/claude-0/tools/blenv`, recriável com `pip install bpy==5.2.4`); ver `docs/PIPELINE_3D.md`.
- Worktrees dos agentes ficam em `.claude/worktrees/` (ignorado pelo git); o coordenador integra por `cherry-pick` e remove o worktree.
- CI: workflows `godot-validate.yml` e `android-debug.yml` (APK, ZIPs) rodam a cada push no branch.

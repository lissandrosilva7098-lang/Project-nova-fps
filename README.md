# Project NOVA FPS

Looter-shooter offline de ficção científica, para Android, feito em **Godot 4.7** (GDScript).

**Versão mais recente:** prévia **0.3.48** (07/12/2026), em validação, na branch `atelier/nova-0.3.48-gravidade`. A branch padrão do repositório ainda está na 0.3.36. Estado e pendências em [STATUS_ATUAL.md](STATUS_ATUAL.md); histórico de versões em [CHANGELOG.md](CHANGELOG.md).

## Como abrir uma cópia nova

1. Use a mesma versão do Godot para o editor e para os templates Android.
2. Restaure os pacotes nativos de missão antes de abrir `project.godot`. O script verifica os hashes dos originais licenciados; não executa arquivos dos pacotes.

   ```sh
   python3 -m venv /tmp/nova-assets-venv
   /tmp/nova-assets-venv/bin/python -m pip install 'Pillow==13.0.0'
   /tmp/nova-assets-venv/bin/python tools/assets/hydrate_mission_packs.py
   ```

   Use Python 3.11 ou superior. Se já tiver o cache desses mesmos originais, use `--cache /caminho/do/cache`. Não leia uma cópia nova como se estivesse completa sem esse passo.
3. Abra `project.godot` e deixe terminar a importação. A cena inicial é `core/boot/boot.tscn`. Na Estação Limiar, abra Atividades para acessar Campanha e Assaltos; use a nave para os planetas exploráveis.

Veja [os pacotes e as missões](docs/entregas/PACKS_POR_MISSAO_046.md), [os créditos](ASSET_CREDITS.md) e o [handoff](HANDOFF.md). O teste físico do mouse no DeskPad e da qualidade visual no RedMagic continua necessário.

## Onde está cada coisa
Veja `docs/ARQUITETURA.md`. Resumo das pastas: `core/` (serviços globais), `save_system/`, `audio/`, `ui/`, `player/`, `camera/`, `world/`, `resources/definitions/` (dados), e os módulos de jogo (`combat/`, `weapons/`, `abilities/`, `enemies/`, `missions/`, `inventory/`, `equipment/`, `progression/`).

## Documentação
- `docs/ARQUITETURA.md` — módulos, serviços e fluxos
- `docs/DECISOES_TECNICAS.md` — escolhas e motivos
- `docs/EXPORTACAO_ANDROID.md` — como gerar o APK/AAB
- `docs/GUIA_DE_EXTENSAO.md` — como acrescentar conteúdo sem mexer no núcleo
- `docs/CONVENCOES.md` — nomes e estilo
- `docs/DIRETRIZES_PERMANENTES.md` — regras sobre recursos externos e ambiente de trabalho
- `STATUS_ATUAL.md` — versão, branch e pendências atuais
- `CHANGELOG.md` — histórico de versões
- `TASKS.md` — próximos testes e tarefas
- `BUGS_E_PENDENCIAS.md` — bugs e pendências conhecidos
- `docs/FASE02.md` — histórico: primeira versão jogável
- `docs/VALIDACAO_AUTOMATICA.md` — workflow do GitHub Actions e testes
- `docs/EXPORTACAO_ANDROID.md` — APK de debug pelo GitHub Actions e como instalar
- `docs/ROADMAP.md` — pendências para as próximas fases
- `docs/RELATORIO_VALIDACAO.md` — o que foi e o que não foi verificado
- `ASSET_CREDITS.md` — créditos e licenças dos recursos de terceiros

## Validação
`python3 tools/validate_project.py` confere caminhos, ids de recursos, nós únicos, autoloads, constantes e definições de dados. Não substitui abrir o projeto no Godot. Os testes de comportamento rodam com `godot --headless --path . --script res://tests/test_runner.gd` (ver `docs/VALIDACAO_AUTOMATICA.md`).

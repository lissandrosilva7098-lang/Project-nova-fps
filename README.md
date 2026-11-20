# Nova — Fase 01: arquitetura e fundação

Looter-shooter offline com progressão de RPG para Android, feito em **Godot 4.7** (GDScript). Universo, personagens e mecânicas são originais.

**Estado:** Fase 02 (primeira versão jogável) implementada e validada em modo headless com o Godot 4.7 no GitHub Actions. **Ainda não foi jogada em um aparelho Android.** Há um personagem, câmera em 1ª e 3ª pessoa, controles de toque, a Arena Zênite, uma arma e um inimigo provisórios e a interface de jogo. Não há campanha, loot, inventário nem habilidades. Veja `docs/FASE02.md` (o que existe, limitações) e `docs/RELATORIO_VALIDACAO.md`.

## Como abrir
1. Instale o Godot **4.7** (a mesma versão em editor e templates de exportação).
2. Importe a pasta (`project.godot`) e rode. A cena inicial é `core/boot/boot.tscn`.
3. Fluxo esperado: boot → menu principal → Novo jogo → Arena Zênite (andar, correr, pular, atirar, alternar 1ª/3ª pessoa, pausar, voltar ao menu).

Em desktop: WASD, Espaço, Shift, mouse (olhar e atirar), R (recarregar), V (câmera), P (pausa), Esc (voltar). Controles de toque aparecem automaticamente em aparelhos touch (ou em Configurações > Controles).

## Onde está cada coisa
Veja `docs/ARQUITETURA.md`. Resumo das pastas: `core/` (serviços globais), `save_system/`, `audio/`, `ui/`, `player/`, `camera/`, `world/`, `resources/definitions/` (dados), e as pastas de módulos futuros (`combat/`, `weapons/`, `abilities/`, `enemies/`, `missions/`, `inventory/`, `equipment/`, `progression/`).

## Documentação
- `docs/ARQUITETURA.md` — módulos, serviços e fluxos
- `docs/DECISOES_TECNICAS.md` — escolhas e motivos
- `docs/EXPORTACAO_ANDROID.md` — como gerar o APK/AAB
- `docs/GUIA_DE_EXTENSAO.md` — como acrescentar conteúdo sem mexer no núcleo
- `docs/CONVENCOES.md` — nomes e estilo
- `docs/DIRETRIZES_PERMANENTES.md` — regras sobre recursos externos e ambiente de trabalho
- `docs/FASE02.md` — primeira versão jogável: o que existe, como estender, limitações
- `docs/VALIDACAO_AUTOMATICA.md` — workflow do GitHub Actions e testes
- `docs/EXPORTACAO_ANDROID.md` — APK de debug pelo GitHub Actions e como instalar
- `docs/ROADMAP.md` — pendências para as próximas fases
- `docs/RELATORIO_VALIDACAO.md` — o que foi e o que não foi verificado
- `ASSET_CREDITS.md` — créditos de recursos de terceiros (vazio por enquanto)

## Validação
`python3 tools/validate_project.py` confere caminhos, ids de recursos, nós únicos, autoloads, constantes e definições de dados. Não substitui abrir o projeto no Godot. Os testes de comportamento rodam com `godot --headless --path . --script res://tests/test_runner.gd` (ver `docs/VALIDACAO_AUTOMATICA.md`).

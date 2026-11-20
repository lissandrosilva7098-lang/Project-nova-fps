# Nova — Fase 01: arquitetura e fundação

Looter-shooter offline com progressão de RPG para Android, feito em **Godot 4.7** (GDScript). Universo, personagens e mecânicas são originais.

**Estado:** fundação da Fase 01 concluída e validada estaticamente. **Ainda não foi aberta no Godot** (ver `docs/RELATORIO_VALIDACAO.md`). Não há combate, missões, inventário nem outros sistemas de gameplay: isso é da Fase 02 em diante.

## Como abrir
1. Instale o Godot **4.7** (a mesma versão em editor e templates de exportação).
2. Importe a pasta (`project.godot`) e rode. A cena inicial é `core/boot/boot.tscn`.
3. Fluxo esperado: boot → menu principal → Novo jogo → sandbox técnico (andar, pular, correr, alternar 1ª/3ª pessoa, pausar).

Em desktop: WASD, Espaço, Shift, V (câmera), P (pausa), Esc (voltar). Controles de toque aparecem automaticamente em aparelhos touch (ou em Configurações > Controles).

## Onde está cada coisa
Veja `docs/ARQUITETURA.md`. Resumo das pastas: `core/` (serviços globais), `save_system/`, `audio/`, `ui/`, `player/`, `camera/`, `world/`, `resources/definitions/` (dados), e as pastas de módulos futuros (`combat/`, `weapons/`, `abilities/`, `enemies/`, `missions/`, `inventory/`, `equipment/`, `progression/`).

## Documentação
- `docs/ARQUITETURA.md` — módulos, serviços e fluxos
- `docs/DECISOES_TECNICAS.md` — escolhas e motivos
- `docs/EXPORTACAO_ANDROID.md` — como gerar o APK/AAB
- `docs/GUIA_DE_EXTENSAO.md` — como acrescentar conteúdo sem mexer no núcleo
- `docs/CONVENCOES.md` — nomes e estilo
- `docs/DIRETRIZES_PERMANENTES.md` — regras sobre recursos externos e ambiente de trabalho
- `docs/ROADMAP.md` — pendências para a Fase 02
- `docs/RELATORIO_VALIDACAO.md` — o que foi e o que não foi verificado
- `ASSET_CREDITS.md` — créditos de recursos de terceiros (vazio por enquanto)

## Validação
`python3 tools/validate_project.py` confere caminhos, ids de recursos, nós únicos, autoloads, constantes e definições de dados. Não substitui abrir o projeto no Godot.

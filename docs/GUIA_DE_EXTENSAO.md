# Guia de extensão

Regra geral: **acrescente, não reescreva**. Os serviços do núcleo não precisam mudar para receber conteúdo novo.

## Nova definição de conteúdo (arma, poder, inimigo, equipamento, missão)
1. Crie a classe em `<módulo>/data/<nome>_definition.gd`, com `extends GameDefinition`, `const CATEGORY := &"..."` e `get_category()`. Veja `camera/data/camera_profile.gd` e `core/settings/graphics_preset.gd`.
2. Crie os `.tres` em `resources/definitions/<categoria>/`, com `id` em minúsculas/números/`_`. O `DataRegistry` os encontra sozinho.
3. Consulte com `DataRegistry.get_definition(Classe.CATEGORY, id)` e faça o cast.
4. Sobrescreva `validate()` com as regras da definição. Rode `tools/validate_project.py`.

## Nova configuração
Declare a chave em `SettingKeys`, a especificação em `SettingsSchema.build()` e use `GameSettings.get_*`. A tela de configurações mostra a opção sozinha.

## Nova seção de save
Crie `<Modulo>SaveSection extends SaveSection` (id e versão estáveis; `capture_state`, `restore_state`, `reset_to_defaults`) e registre-a com `SaveManager.register_section()` (veja como o `GameManager` faz com o perfil). Mudou o formato da seção? Aumente `SECTION_VERSION` e trate a versão antiga em `restore_state`. Mudanças no formato global do arquivo entram em `SaveMigrations`.

## Nova ação de entrada
Constante e linha em `InputActions.register_defaults()`. Para toque, acrescente um `TouchButton` em `ui/hud/touch/touch_controls.tscn` apontando para a ação.

## Novo mundo
1. Cena com raiz `WorldRoot` (ou herdeira), `player_scene` apontando para `player/player.tscn`, pelo menos um `SpawnPoint` padrão e o HUD `ui/hud/game_hud.tscn`.
2. `SceneDefinition` `.tres` em `resources/definitions/scenes/` (`kind = WORLD`).
3. Opcional: `EnvironmentQualityAdapter` apontando para a luz e o ambiente.

## Nova perspectiva ou perfil de câmera
Novo `CameraProfile` `.tres`. Perspectivas além de 1ª/3ª pessoa exigem estender a enum de `CameraRig`.

## Novo evento global
Sinal em `EventBus` com comentário. Use só para o que mais de um módulo precisa saber.

## Recursos externos
Siga `DIRETRIZES_PERMANENTES.md` e registre em `ASSET_CREDITS.md`.

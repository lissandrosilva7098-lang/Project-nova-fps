# Fase 02 — primeira versão jogável

Objetivo: transformar a fundação da Fase 01 em uma primeira experiência de gameplay testável no Android: personagem, câmera em 1ª e 3ª pessoa, controles de toque, cenário de teste, uma arma, um inimigo e a interface de jogo. **Não é o jogo completo** e não é uma versão de lançamento.

## O que existe agora

| Área | Entrega | Onde |
|---|---|---|
| Personagem | Movimento relativo à câmera, andar/correr/pular, gravidade, colisão, vida, morte e reaparecimento, estado de locomoção (parado, andando, correndo, pulo, queda, aterrissagem) e inclinação procedural do corpo | `player/`, `combat/health_component.gd` |
| Câmera | 1ª/3ª pessoa com transição suave, limites verticais, sensibilidade, colisão por volume esférico, corpo escondido pela distância real, ponto de encaixe de arma que acompanha a inclinação | `camera/` |
| Cenário | **Arena Zênite**: piso, paredes-limite, plataformas com rampas, degraus de salto, coberturas, portal, luzes sem sombra | `world/arena/`, `tools/generate_arena.py` |
| Toque | Analógico com corrida automática, área de olhar, botões de disparo, recarga, pulo, corrida, câmera e pausa; opacidade e tamanho nas configurações; `apply_layout()` para personalização futura | `ui/hud/touch/` |
| Arma | `WeaponDefinition` (dados), `WeaponController` (hitscan), efeitos com pool, arma provisória **Pulso Zéfiro** | `weapons/`, `resources/definitions/weapons/` |
| Inimigo | `EnemyDefinition` (dados), `Enemy` (patrulha, percepção, perseguição, ataque, morte), `EnemySpawner`, inimigo provisório **Rastreador** | `enemies/`, `resources/definitions/enemies/` |
| Interface | Vida, arma e munição, recarga, mira com marcador de acerto, vida do alvo, aviso de dano, tela de eliminação, pausa e volta ao menu | `ui/hud/gameplay_hud.*`, `ui/hud/crosshair.gd` |
| Testes | Executor em GDScript e casos de teste de comportamento | `tests/` |

"Novo jogo" agora entra na Arena Zênite (`SceneIds.DEFAULT_WORLD = nova_arena`). O sandbox técnico da Fase 01 continua no projeto como cena registrada.

## Controles

| Ação | Teclado e mouse | Toque | Controle |
|---|---|---|---|
| Mover | WASD / setas | analógico (esquerda) | analógico esquerdo |
| Olhar | mouse | arrastar na metade direita | analógico direito |
| Pular | Espaço | Pular | A |
| Correr | Shift | empurrar o analógico até o fim para frente, ou botão Correr | clique do analógico esquerdo |
| Disparar | botão esquerdo | Fogo | gatilho direito |
| Recarregar | R | Rec. | X |
| Alternar 1ª/3ª pessoa | V | 1ª/3ª | clique do analógico direito |
| Pausar | P / Esc | II | Start |

## Como o disparo funciona (1ª e 3ª pessoa)

1. Um raio parte do **centro da câmera** (o que está sob a mira) e define o ponto visado.
2. Um segundo raio parte do **cano da arma** até esse ponto. Se uma cobertura estiver entre a arma e o alvo, ela recebe o tiro.
3. O dano vai para o `HealthComponent` do que foi atingido. O mesmo código serve às duas perspectivas, porque a mira sempre sai da câmera e o cano só corrige o trajeto.

A cadência acumula o resto do tempo de cada quadro, então o número de tiros por segundo não depende da taxa de quadros.

## Como estender

**Nova arma:** crie um `.tres` de `WeaponDefinition` em `resources/definitions/weapons/` (id em minúsculas, nome do arquivo igual ao id). Categoria, modo de disparo, dano, cadência, dispersão, projéteis por disparo, pente, reserva, recarga, alcance, cor do rastro e cena do modelo são dados. O modelo precisa ter um nó `Muzzle` (e, opcionalmente, `MuzzleFlash`). O jogador equipa pelo id (`Player.starting_weapon_id`).

**Novo inimigo:** crie um `.tres` de `EnemyDefinition` em `resources/definitions/enemies/` e um `EnemySpawner` com o `enemy_id` no mundo. Comportamentos novos entram como novos estados ou componentes em `enemies/`.

**Novo mundo:** veja `GUIA_DE_EXTENSAO.md`. A arena é gerada por `tools/generate_arena.py`; para ajustar o layout edite o script e rode `python3 tools/generate_arena.py`.

**Personalizar o layout de toque:** `TouchControls.apply_layout({ id: { "offset": Vector2, "scale": float } })`. Os ids estão nas constantes `TouchControls.ELEMENT_*`. Ainda não há tela de edição nem gravação do layout.

## Testes

```
python3 tools/validate_project.py
godot --headless --path . --import
godot --headless --path . --script res://tests/test_runner.gd
godot --headless --path . --script res://tests/test_runner.gd -- --only=weapon
```

Os testes verificam comportamento, e não só carregamento: movimento e frenagem, direção relativa à câmera, pulo e gravidade, colisão com paredes, consistência entre 30, 60 e 120 ticks de física, transição e limites da câmera, colisão da câmera, ações e multitoque dos controles, cadência, dano, munição, recarga, dispersão, percepção e linha de visão do inimigo, ataque e esquiva, morte, patrulha, reaparecimento, HUD, e um fluxo real (entrar na arena, derrubar um inimigo com a entrada de disparo, pausar pelo botão, retomar e voltar ao menu). O workflow `godot-validate.yml` roda tudo a cada push (ver `VALIDACAO_AUTOMATICA.md`) e publica o projeto completo como artefato `projeto-nova-fase02`.

## Limitações conhecidas (precisam de um aparelho Android)

- **Nada foi jogado em um celular.** Os testes rodam em modo headless (vídeo e áudio fictícios), sem tela real.
- **Conforto dos controles:** posição, tamanho e alcance dos botões foram medidos em geometria (cerca de 9% da tela, polegares nas laterais), mas só um aparelho real confirma o conforto, o multitoque físico e a área segura de recortes.
- **Desempenho e temperatura:** FPS, calor e memória no RedMagic 11 Pro Plus não foram medidos. A arena usa 4 luzes pontuais sem sombra, 1 luz direcional, menos de 120 malhas e materiais simples; os presets gráficos da Fase 01 continuam valendo.
- **Aparência:** o corpo do jogador, o inimigo e a arma são geometria provisória. Não há animações esqueléticas, áudio de disparo, música nem efeitos sonoros do combate. As texturas da arena foram geradas por script.
- **Câmera em 1ª pessoa:** a arma é um modelo simples na camada comum; pode atravessar paredes muito próximas.
- **Inimigos:** andam em linha reta e deslizam nas paredes, sem navegação por malha; obstáculos complexos podem prendê-los.
- **Renderizador:** shaders e materiais só foram carregados pelo motor em modo headless. Erros de renderização visíveis só aparecem em tela real.
- **Exportação Android:** o APK de debug passou a ser gerado pelo CI (`android-debug.yml`, ver `EXPORTACAO_ANDROID.md`); ele foi verificado no runner, mas **não foi instalado nem executado em um aparelho**. AAB de produção não existe.
- **Salvamento:** o jogo continua salvando o perfil da Fase 01; vida, munição e inimigos não são salvos.

## Fora de escopo (não iniciado)

Campanha, outros planetas, assaltos, loot, inventário, árvore de habilidades, mais armas e inimigos, áudio de combate, multiplayer e qualquer recurso externo. Nenhum asset de terceiros foi baixado; `ASSET_CREDITS.md` continua sem entradas.

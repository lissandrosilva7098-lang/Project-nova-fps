# Relatório de validação — Fase 01

## Resumo honesto
**O projeto nunca foi aberto nem executado no Godot.** O ambiente de desenvolvimento não tem o motor, não tem `gdtoolkit` e não tem acesso para instalá-los. Toda a verificação abaixo é **estática**. Ela reduz o risco de erros de referência, mas **não garante** que não haja erros de GDScript ou de carregamento de cena. O primeiro passo da próxima etapa é abrir no Godot 4.7 e corrigir o que o editor apontar.

## O que foi verificado (`python3 tools/validate_project.py`)
Resultado da última execução: **0 erros, 0 avisos**.

| Verificação | Resultado |
|---|---|
| Arquivos: 47 scripts `.gd`, 11 cenas `.tscn`, 10 `.tres` (8 definições + tema + áudio) | contados |
| 53 caminhos `res://` em código, cenas e configuração | todos existem |
| 10 autoloads de `project.godot` e `run/main_scene` | todos existem |
| `ExtResource`/`SubResource` das cenas e recursos | ids declarados, sem duplicatas |
| Pais dos nós nas cenas | todos existem |
| `%NomeÚnico` usados nos scripts | todos existem na cena do script |
| 387 referências `Classe.membro` / `Autoload.membro` | todas existem no script de destino |
| `class_name` duplicados ou iguais a autoload | nenhum |
| Definições `.tres`: classe, `id` válido e único, propriedades existentes | ok |
| Presets `low/medium/high` (usados por `PlatformInfo`), cenas `main_menu` e `foundation_sandbox`, perfis de câmera | presentes |
| Camadas de física: constantes de `PhysicsLayers` x nomes em `project.godot` | batem |
| Ações de `InputActions` com mapeamento | todas |
| `export_presets.cfg`: Android, arm64 apenas, pacote, sem senha de keystore | ok |
| Delimitadores balanceados, funções vazias, marcadores de pendência | nenhum problema |

O próprio validador foi testado: em uma cópia com 4 defeitos injetados (caminho inexistente, sinal inexistente, nó único inexistente, id inválido) ele os encontrou.

## O que NÃO foi possível verificar
- Sintaxe e tipagem de GDScript no motor (parser real).
- Carregamento das cenas e dos `.tres` no editor.
- Execução: boot, menu, novo jogo, sandbox, câmera, controles de toque, pausa, save/continuar.
- Importação do projeto, geração das camadas e do cache de classes (`.godot/`).
- Exportação Android e instalação em aparelho; desempenho, calor e memória reais.
- Compatibilidade do Vulkan/OpenGL em aparelhos reais.

## Problemas encontrados durante a recuperação
- `event_bus.gd` foi encurtado por engano e teve três sinais removidos; os seis sinais originais foram restaurados.
- Os 26 scripts preservados foram lidos e mantidos; nenhum foi sobrescrito, exceto o `event_bus.gd` citado (restaurado ao conteúdo original).
- Faltavam as definições `.tres` exigidas pelo `boot.gd`; foram criadas.

## Limitações conhecidas
- O jogador é uma cápsula de validação, sem modelo nem animações.
- Não há esquemas de dados específicos de armas, inimigos, habilidades etc.: só a base (`GameDefinition`) e as pastas dos módulos. Ficam para a Fase 02.
- O áudio de interface é sintetizado; não há música nem efeitos reais.

---

## Atualização (Fase 02)
O projeto **foi aberto, importado e executado no Godot 4.7** em modo headless pelo GitHub Actions (`docs/VALIDACAO_AUTOMATICA.md`), com testes de comportamento. Isso não substitui jogar em um aparelho Android; ver as limitações em `docs/FASE02.md`. O texto acima descreve a verificação da Fase 01 e foi mantido como registro histórico.

---

## Fase 02.4 — validação final (onda 3, agente de qualidade)

Base: `4e8d7c8` (tudo da fase integrado: ponte do mouse, tabela do controle, protagonista com elmo de lobo e capa, Vórtice Nêmesis como arma inicial com sons/VFX, inimigos ajustados, luz por zonas). Godot 4.7-stable (`/usr/local/bin/godot`).

### Resultados executados aqui
| Verificação | Resultado |
|---|---|
| Validador estático | 0 erros, 0 avisos (110 scripts, 18 cenas, 303 caminhos `res://`, 1906 referências). No checkout principal, com `.claude/worktrees/` dentro, eram 61 falsos erros (196 com mais worktrees): agora pastas ocultas são ignoradas, como no Godot. |
| Importação limpa (`--import`, sem `.godot/`) | código 0, 0 linhas de erro |
| Suíte completa, executor antigo | 309 passaram, 0 falharam, 2831 verificações, 0 linhas de erro (4 min 25 s) |
| Suíte completa, executor novo (erro do motor = falha) | 309 passaram, 0 falharam, 2831 verificações, 0 linhas de erro (4 min 26 s, rodada 2x) — nenhum teste escondia erro |
| Autoteste do executor (`tests/runner_self_check/`) | 1 passou, 2 falharam de propósito (SCRIPT ERROR e `push_error`) — antes os dois saíam `TEST_OK` |
| Fumaça do jogo real (`tests/smoke_gameplay.gd`) | 18 verificações, 0 falhas, 0 erros do motor: boot → menu → Novo jogo → arena → andar/correr 6,1 m → 3 tiros (24→21) → recarga (24/24) → 1ª/3ª pessoa ida e volta → pausa e volta → pular → menu |
| Pacote do preset "Android Debug" (`--export-pack`, mesmo filtro do APK) | 536 entradas; protagonista (glb, 7 materiais, 5 texturas ETC2), Nêmesis (definição, cena, 10 malhas, textura) e 19/19 sons `.sample` presentes |

**Executor (relato do agente de gameplay): confirmado.** Um `SCRIPT ERROR` só interrompia a função do teste; o `await` do executor voltava normalmente e o teste saía `TEST_OK` (reproduzido: 3 testes, 2 com erro, resumo "falharam=0"). O CI já reprovava pelo `grep` de linhas `ERROR:` no log, mas o resumo local mentia. Agora um `Logger` (`OS.add_logger`) conta erro de script, de shader e do motor como falha do teste em execução. Nenhum teste existente passou a falhar.

### Coberturas específicas (teste que cobre e número medido)
- Arma na mão em 3ª pessoa: `test_fase02_4_third_person::test_weapon_is_held_by_the_weapon_bone_in_third_person` — GripRight a 0,0 cm do punho (limite 4 cm), também correndo/atirando/recarregando; palma esquerda a < 4 cm da armação.
- Mira livre em 3ª pessoa: `test_crosshair_is_not_covered_by_the_body_in_third_person` — margem mínima 4,6% da altura da tela (mirando no limite de baixo; peça mais perto: ombreira direita).
- Viewmodel sem atravessar a câmera: `test_fase02_4_weapon::test_first_person_framing_stays_in_front_of_the_camera` — arma em x 0,12…0,85, y −1,82…−0,16 da tela.
- 10 animações e ciclos fechados: `test_fase02_4_protagonist::test_ten_animations_with_the_right_cycles` (7 ciclos LOOP_LINEAR com 1ª chave = última; `shoot`/`reload` só tronco e braços).
- 19 sons em QOA, mono, 44,1/48 kHz: `test_fase02_4_weapon_assets::test_weapon_sound_set_imports_for_android`; cue certo por evento: `test_each_event_plays_the_right_cue_of_the_weapon`; pior caso de mistura: `test_worst_case_mix_does_not_clip` — pico −2,21 dBFS (parede) e −1,06 dBFS (inimigo), sem clipping, mas com só ~1 dB de folga.
- Modelos importam sem erro: importação limpa acima e `test_fase02_4_protagonist`/`test_fase02_4_weapon_assets`.

### Capturas finais reais (Vulkan 1.4, "Forward Mobile", lavapipe)
`docs/capturas/fase02_4/final_01..08_*.jpg` (arena), `final_tps_parado_mirando.jpg`, `final_tps_lado.jpg`, `final_fps_repouso.jpg`, `final_fps_disparo.jpg`.

| Captura | média | p5 | p50 | p95 | % quase preto (<16) | % estourado (≥250) |
|---|---|---|---|---|---|---|
| 01 entrada 3p | 67,8 | 17 | 56 | 126 | 4,3 | 0,01 |
| 02 entrada 1p | 62,4 | 14 | 51 | 127 | 6,1 | 0 |
| 03 coberturas 3p | 80,5 | 22 | 70 | 126 | 1,6 | 0,01 |
| 04 parede norte 1p | 49,6 | 3 | 38 | 127 | 22,0 | 0 |
| 05 inimigo 3p | 73,8 | 16 | 73 | 125 | 4,7 | 0 |
| 06 plataforma 1p | 58,8 | 14 | 50 | 124 | 6,3 | 0 |
| 07 lateral oeste 3p | 71,8 | 14 | 61 | 124 | 6,1 | 0,01 |
| 08 canto pilar 1p | 54,9 | 9 | 36 | 129 | 18,3 | 0 |
| tps parado mirando | 51,7 | 7 | 45 | 122 | 15,8 | 0,01 |
| tps lado | 47,1 | 7 | 31 | 124 | 16,7 | 0 |
| fps repouso | 47,1 | 8 | 33 | 123 | 16,1 | 0 |
| fps disparo | 47,7 | 8 | 33 | 123 | 16,0 | 0 |

Nada estourado (≤ 0,14% em todas as 23 capturas feitas). As áreas quase pretas são o céu noturno e o piso escuro em grade. `tps_mira_cima` (não versionada) tem 45,6% quase preto porque a câmera olha para o céu.

Problemas visuais vistos:
1. **1ª pessoa sem mãos/braços:** a Nêmesis aparece sozinha no canto da tela, sem mãos ("arma flutuando"). Era igual com a Pulso Zéfiro. Dono: arte/gameplay.
2. **Carcaça da Nêmesis quase branca na 1ª pessoa** (albedo claro sob a luz fria). Destoa da arena escura, mas não chega a estourar (p95 123). Dono: arte.
3. **Capa chapada:** vermelho e dourado lisos, sem dobras visíveis nas capturas paradas; nas costas parece uma placa. Dono: arte.
4. **3ª pessoa mirando para cima:** a arma some atrás do corpo. A mira continua livre. Dono: gameplay (pose/correção da mira).
5. **Problemas de enquadramento da ferramenta, não do jogo:** em `final_04` um robô fica colado à câmera e é cortado pelo plano próximo; em `final_05` a câmera fica atrás da borda da plataforma e o jogador aparece pequeno e sobreposto a um robô (mesmo enquadramento de antes da fase, `luz_depois_05`).
- A mira não é coberta pelo personagem em nenhuma captura de 3ª pessoa. Não há áreas pretas indevidas.

### Desempenho (contagens do motor, `tools/measure_arena.gd`, mesmo ambiente para os três commits)
| Enquadramento | Fase 02.3 (`4b3767c`) | Meio da fase (`3283d73`: protagonista + luz) | Final (`4e8d7c8`) | Final sem o jogador |
|---|---|---|---|---|
| entrada_3p draw calls / primitivas | 92 / 169 mil | 114 / 182 mil | 115 / 193 mil | 93 / 148 mil |
| centro_1p | 70 / 116 mil | 75 / 124 mil | 75 / 118 mil | 65 / 110 mil |
| canto_1p | 38 / 78 mil | 42 / 79 mil | 42 / 79 mil | 32 / 71 mil |

O doc da Fase 02.3 registrou 90/65/38 em outro ambiente; aqui o mesmo commit mede 92/70/38. Daí a comparação acima, toda feita no mesmo ambiente.

Diferenças:
- Em 3ª pessoa o personagem custa ~22 draw calls (era ~12 com o robô), porque o protagonista tem materiais por peça e cada peça desenha na passada principal e na de sombra. O resto da subida entre a 02.3 e o meio da fase (+13 draw calls na cena sem jogador) vem da luz por zonas.
- A arma final soma ~11 mil primitivas na 3ª pessoa (Nêmesis na mão mais a sombra dela) e quase nada em draw calls (+1).
- Em 1ª pessoa a Nêmesis ficou 6 mil primitivas mais leve que a Zéfiro no centro.
- Memória estática: 92 MB; nós: 414 (360 na 02.3).
- A VRAM medida aqui (381 MB) usa texturas de desktop e não representa o Android (ETC2).
- O renderizador por software não mede FPS.

### CI (preparado, sem push)
- `godot-validate.yml`: passos novos "Fumaça do jogo real" e "Autoteste do executor".
- `android-debug.yml`: exige no APK `nova_protagonist` (glb, materiais, texturas), `nemesis_vortex` (definição, cena, 10 malhas, textura) e os 19 sons de `assets/audio/sfx/weapons/nemesis_vortex/`. As expressões foram conferidas contra o pacote local e reprovam quando falta um arquivo.
- O APK ignora pushes que só mexem em `docs/**`, `tests/**`, `tools/**` e `**.md`, mas mudanças no próprio workflow disparam a execução.

### Só o aparelho confirma (RedMagic 11 Pro Plus)
- Mouse capturado de verdade pela ponte Android (cursor some, giro sem parar na borda, recaptura após perder o foco).
- Controle Machenike G5 Pro: todos os botões e gatilhos pela tabela única (usar o diagnóstico F9).
- Som da Nêmesis no alto-falante e no fone: volume, clipping real (folga de só ~1 dB no pior caso medido) e latência.
- FPS, tempo de quadro e calor com o protagonista e a luz por zonas (painel F10). O adaptador de qualidade precisa ser observado no aparelho.
- Visual na GPU Adreno: tons, emissão, sombras, capa com molas e carcaça clara da arma.

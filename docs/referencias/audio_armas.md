# Áudio de armas — convenção, fontes e métricas (Fase 02.4)

## Convenção: um conjunto de sons por arma
```
res://assets/audio/sfx/weapons/<id_da_arma>/
    fire_1..fire_N            disparo principal (≥ 3 variações; o jogo sorteia e varia a altura)
    fire_energy_1..N          camada de energia/cauda (opcional: por cima do disparo, ex. último tiro da rajada)
    impact_projectile_1..N    detonação do projétil (no ponto de impacto, posicional)
    impact_metal_1..N         impacto em superfície metálica do cenário
    impact_enemy_1..N         impacto em inimigo
    reload_start, reload_mid, reload_end
    equip, dry_fire
```
- `<id_da_arma>` é o id da definição (`nemesis_vortex`, `zephyr_pulse`...). Arma nova = pasta nova com os mesmos nomes; a onda 2 (gameplay/áudio) monta os cues a partir da pasta do id. Sons que faltarem podem cair no padrão genérico de `res://assets/audio/sfx/`.
- Formato de origem: WAV mono, 16 bit, 48 kHz (44,1 kHz também aceito). Disparos ≤ ~0,6 s, impactos ≤ ~0,5 s, mecânica ≤ 0,7 s. Pico −1 dBFS; loudness igual dentro de cada grupo de variações.
- Importação Android: o importador WAV do Godot 4.7 usa por padrão `compress/mode=2` = **QOA** ("Quality OK Audio", ~3,2 bits/amostra, decodificação barata em CPU). Conferido no `.import` gerado e em tempo de execução (`AudioStreamWAV.format == FORMAT_QOA`, testado em `test_fase02_4_weapon_assets.gd`). Os `.import` não são versionados (regra do `.gitignore`), então vale o padrão do motor; para fixar explicitamente, seria preciso uma exceção no `.gitignore` (arquivo de outra área — decisão do coordenador).
- Tamanho da Nêmesis: 19 arquivos, **691 KiB** em WAV PCM no repositório; **~140 KiB** de dados QOA importados (o que vai para o APK).

## Gerador
`tools/audio/build_weapon_sounds.py` (numpy, scipy, soundfile; matplotlib só para o espectrograma). Semente fixa.
```
python -I tools/audio/build_weapon_sounds.py                 # gera os WAV
python -I tools/audio/build_weapon_sounds.py --report        # mede (inclui os sons antigos da Zéfiro)
python -I tools/audio/build_weapon_sounds.py --spectrogram docs/capturas/fase02_4/audio_espectrograma.png
```
Camadas de cada disparo: **sub** (seno 92 → 41 Hz, queda de ~70 ms, saturado para ter harmônicos audíveis em alto-falante pequeno) + **corpo** (ruído rosa 140–1900 Hz, saturado) + **estalo** (início de `blaster_repeater.ogg`, passa-alta 1,4 kHz, + clique de ruído de 4 ms) + **textura** (`blaster.ogg` uma 6ª abaixo, passa-baixa) + **energia** (varredura descendente 760 → 150 Hz com 2º e 3º harmônicos, modulação de ~55–85 Hz como grão de "plasma" e chiado que acompanha a altura — baixo na mistura, para não virar "laser de brinquedo") + **cauda** (reverb curto por convolução, 0,3 s). Impactos em metal usam um banco de ressonâncias inarmônicas excitado por ruído (não senos puros); impactos em inimigo, baque grave + estalo abafado + `enemy_hurt.ogg` mais grave + chiado; recarga/equipar usam os cliques de `weapon_change.ogg` com deslizes de ruído e varreduras de energia (descendo na retirada, subindo no fim).

## Fontes externas (todas CC0)
Kenney — **Starter Kit FPS**, https://github.com/KenneyNL/Starter-Kit-FPS. O `README.md` do kit diz: *"Assets included in this package (2D sprites, 3D models and sound effects) are CC0 licensed"* (o código do kit é MIT; não usado). Baixado em 2026-11-21 de `https://raw.githubusercontent.com/KenneyNL/Starter-Kit-FPS/main/<arquivo>` (ramo `main`; o hash do commit não pôde ser lido porque a API e as páginas do GitHub estão bloqueadas pelo proxy). Cópias sem alteração, com README e LICENSE, em `tools/audio/sources/kenney_starter_kit_fps/` (com `.gdignore` em `tools/audio/`, para não entrar no APK).

| Arquivo | SHA-256 | Uso |
|---|---|---|
| `sounds/blaster.ogg` | `9ddb14d878e6af60941f7e7f7c97563c16b1c6cb1471658bb5211fcde1897783` | textura do disparo, cauda de energia |
| `sounds/blaster_repeater.ogg` | `cba57117005b2ebe355dc67c2c72f92ba390a24a89ef28facf23814779d0cb0d` | estalo/transiente do disparo |
| `sounds/enemy_hurt.ogg` | `59e4ed89a582a03e96086ce031ae30b46630d371fc02d2c566059bd4e0d1dab8` | estalo do impacto em metal, corpo do impacto em inimigo |
| `sounds/enemy_destroy.ogg` | `3205e84c18ab40eabdb70fa8a779489b666f1e452e3815b3c2b3b71fb418d006` | estouro da detonação do projétil |
| `sounds/weapon_change.ogg` | `0b39e0f0d733cae3c44a838d67ab8c8510cf3b245016e398a7eb9ab13cda1449` | cliques e travas (recarga, equipar, gatilho vazio) |
| `sounds/land.ogg` | `145a1c17125dc4d344ac135bc5073e35ea12e19700ca30ee6e1e477010b4dca0` | baque do impacto em metal |
| `README.md` (declaração CC0) | `69d77c39c3c05692b6a0ddbc626615d403421ab3c7b884b0a5ad4ae90368c02a` | texto da licença |
| `LICENSE.md` (MIT do código) | `8e99e4045f71bb96d77a1765c815511c63c9f9185bfada2b8917e041ced00754` | texto da licença |

Nada de Destiny, Warframe ou outro jogo comercial. Sites de som (kenney.nl, opengameart, freesound, sonniss) estão bloqueados neste ambiente.

## Métricas (medidas pelo `--report`, 2026-11-21)
Centroide e "< 150 Hz" são do espectro de potência do arquivo inteiro.

| Arquivo | Duração (s) | Pico (dBFS) | RMS (dBFS) | Centroide (Hz) | Energia < 150 Hz |
|---|---|---|---|---|---|
| fire_1 | 0,429 | −1,0 | −15,8 | 466 | 53,0 % |
| fire_2 | 0,430 | −2,0 | −16,1 | 449 | 47,9 % |
| fire_3 | 0,438 | −1,2 | −16,2 | 602 | 40,2 % |
| fire_4 | 0,442 | −2,1 | −16,7 | 520 | 38,8 % |
| fire_energy_1 | 0,550 | −1,0 | −17,7 | 560 | 19,7 % |
| fire_energy_2 | 0,550 | −1,1 | −17,3 | 450 | 46,7 % |
| impact_projectile_1 | 0,457 | −1,0 | −15,8 | 937 | 47,9 % |
| impact_projectile_2 | 0,436 | −1,3 | −14,5 | 610 | 62,8 % |
| impact_metal_1 | 0,242 | −3,1 | −22,7 | 2003 | 59,2 % |
| impact_metal_2 | 0,233 | −1,0 | −22,5 | 1954 | 57,7 % |
| impact_metal_3 | 0,244 | −4,0 | −22,8 | 1423 | 69,2 % |
| impact_enemy_1 | 0,295 | −2,0 | −18,3 | 351 | 52,2 % |
| impact_enemy_2 | 0,289 | −1,0 | −18,2 | 289 | 67,4 % |
| impact_enemy_3 | 0,293 | −2,8 | −18,0 | 265 | 73,4 % |
| reload_start | 0,409 | −1,0 | −16,4 | 724 | 31,6 % |
| reload_mid | 0,379 | −3,5 | −17,8 | 760 | 63,6 % |
| reload_end | 0,579 | −3,9 | −16,4 | 414 | 25,9 % |
| equip | 0,600 | −1,0 | −17,3 | 282 | 77,2 % |
| dry_fire | 0,065 | −1,0 | −14,9 | 1323 | 63,7 % |
| **antes:** weapon_pulse_fire_1 | 0,220 | −1,6 | −15,1 | 1407 | 22,8 % |
| **antes:** weapon_pulse_fire_2 | 0,220 | −1,5 | −15,1 | 1495 | 22,9 % |
| **antes:** weapon_pulse_fire_3 | 0,220 | −1,6 | −15,1 | 1596 | 22,5 % |

Leitura: o disparo antigo era uma varredura tonal (linhas nítidas descendo de ~2 kHz no espectrograma — o "oiu") com pouco grave; o novo é largo em frequência, com o dobro da fração de grave, corpo contínuo entre 150 Hz e 2 kHz e sem linha tonal dominante. Picos abaixo de −1 dBFS em algumas variações são de propósito: a loudness de curto prazo (maior RMS em 50 ms) é igualada dentro do grupo e ninguém passa de −1 dBFS. Espectrograma: `docs/capturas/fase02_4/audio_espectrograma.png`.

## Limites honestos
- As métricas provam conteúdo de grave, corpo e ausência de tom puro; **não provam que soa bem**. A avaliação auditiva (fone e alto-falante do RedMagic) é do dono.
- O grave abaixo de ~100 Hz praticamente não sai em alto-falante de celular; por isso o sub é saturado (gera harmônicos em 180–300 Hz). Confirmar no aparelho.
- Ligação no jogo (cues por arma, volumes relativos, `fire_energy` no último tiro da rajada) é da onda 2.

# Desempenho e limite de FPS

## Por que o jogo ficou em ~60 FPS

O número que você viu (60 FPS) tem uma causa **certa** e causas **possíveis**, e a distinção importa:

| # | Causa | Situação |
|---|---|---|
| 1 | **O próprio jogo limitava em 60.** O limite de FPS padrão era 60 (`graphics/fps_limit`, presets Baixo=30, Médio=60, Alto=60, Ultra=120) e `Engine.max_fps` era ajustado para esse valor. | **Certa** (está no código). Mesmo um aparelho de 144 Hz não passaria de 60 com o preset padrão. |
| 2 | **Monitor externo a 60 Hz.** Com a sincronização vertical ligada, o teto é a taxa de atualização da tela **em uso**. Ligado a um monitor 1920×1080, normalmente 60 Hz. | **Provável** no teste do monitor; só o painel de desempenho no aparelho mostra a taxa real. |
| 3 | **Swappy (pacing de quadros do Android).** No modo automático (padrão do Godot) ele pode **reduzir sozinho** a taxa para estabilizar o ritmo. | **Possível**. Agora `display/window/frame_pacing/android/swappy_mode=0` (sem redução automática). |
| 4 | **Taxa adaptativa do aparelho** (o sistema baixa a taxa por economia ou modo de jogo). | **Possível**; é decisão do Android/RedMagic, fora do jogo. |
| 5 | **O aparelho não aguentar mais.** Com ~60 FPS estáveis e folga, não parece ser o caso, mas não está medido. | **Em aberto** até medir. |

## O que mudou

- **Opções de limite**: 30, 45, 60 (padrão), 90, 120 e Sem limite. Nada é forçado em 120. As opções 90/120 informam que dependem de uma tela de 90/120 Hz ou mais; "Sem limite" informa que a tela e a sincronização vertical ainda mandam.
- **Painel de desempenho** (Opções → Depuração) agora mostra:
  - **FPS reais** medidos pelo motor, tempo de quadro médio e **pior quadro** do intervalo;
  - **Tela** (Hz detectados), **Limite** das opções, **VSync** e uma frase dizendo **o que está limitando** ("teto 60 pela tela (60 Hz)" ou "teto 60 pelo limite das opções");
  - **CPU e GPU de renderização** em ms (a GPU pode aparecer "n/d" se o driver não informar);
  - draw calls, objetos, primitivas, VRAM, RAM, nós, resolução da janela, escala 3D/UI, renderizador e último dispositivo de entrada.
- Atenção ao "tempo de quadro": ele **inclui a espera da sincronização vertical**. Num jogo travado em 60 Hz ele mostra ~16,7 ms mesmo sobrando folga; os tempos de CPU/GPU de renderização mostram o trabalho real.

## Como testar o teto no aparelho (RedMagic 11 Pro Plus)

1. Opções → Depuração → Painel de desempenho: ligado.
2. Opções → Gráficos → Limite de FPS: 120 (ou Sem limite) e Sincronização vertical: ligada.
3. Na tela do aparelho (sem monitor): o painel deve mostrar a taxa da tela (ex.: 120 ou 144 Hz) e o FPS acompanhando até o limite escolhido.
4. Com o monitor externo: a tela mostrará a taxa do monitor; o FPS não passa dela com VSync ligado. Desligar o VSync pode soltar o FPS acima, **mas o monitor só exibe quadros na sua taxa**.
5. Se mesmo assim o FPS ficar preso, anote o texto do painel (linha "teto ...") e o modo de energia/jogo do aparelho.

## Limites efetivos (cálculo implementado em `FramePacing`)

`teto = menor(limite das opções, taxa da tela)` com VSync ligado; só o limite das opções com VSync desligado; sem teto algum com "Sem limite" e VSync desligado. Isso é lógica de jogo, testada em CI; **o FPS real depende do aparelho**.

## Otimizações desta fase (dados do aparelho: 60 FPS, ~90 MB RAM, ~171 MB VRAM, 344 objetos, renderizador Mobile)

| Otimização | Efeito esperado | Evidência |
|---|---|---|
| `StaticMeshBatcher`: malhas da arena com o mesmo material viram poucos objetos | Menos objetos e menos desenhos, também nas passadas de sombra (a contagem de 344 objetos inclui as cascatas de sombra do sol) | Teste em CI: **mesmos vértices, mesmos limites e todas as colisões**, com menos da metade dos objetos |
| Atlas de sombras de luzes pontuais 4096 → 1024 | Menos VRAM (o atlas de 4096² custa dezenas de MB) sem mudar a imagem: nenhuma luz pontual da arena usa sombra | Teste em CI confirma que nenhuma luz pontual tem sombra |
| `ShotEffects` dorme sem efeitos na tela | Zero processamento fora do combate | Teste em CI |
| Disparos e sons sem criar nós | Sem picos de alocação durante o combate | Teste em CI (contagem de nós estável) |
| Medição de CPU/GPU só com o painel ligado | Sem custo para quem não mede | Código |

Sem perda arbitrária de qualidade: nenhum preset foi rebaixado. Quanto isso melhora o FPS/VRAM **no RedMagic** só o painel de desempenho no aparelho dirá.

## Fase 02.4: contagens com o protagonista, a Vórtice Nêmesis e a luz por zonas

Medidas com `tools/measure_arena.gd` no mesmo ambiente para os três commits. O renderizador é por software (Vulkan lavapipe, "Forward Mobile"), então só as contagens valem.

| Enquadramento | Fase 02.3 | Final 02.4 | Final sem o jogador |
|---|---|---|---|
| entrada_3p (draw calls / primitivas) | 92 / 169 mil | 115 / 193 mil | 93 / 148 mil |
| centro_1p | 70 / 116 mil | 75 / 118 mil | 65 / 110 mil |
| canto_1p | 38 / 78 mil | 42 / 79 mil | 32 / 71 mil |

Em 3ª pessoa o personagem custa ~22 draw calls, porque cada peça tem material próprio e também desenha na passada de sombra. Se o FPS cair no aparelho, esse é o primeiro alvo: juntar materiais do corpo ou tirar a sombra das peças pequenas. Detalhes e comparação com o meio da fase estão em `docs/RELATORIO_VALIDACAO.md`. O FPS real e o calor só se medem no aparelho (F10).

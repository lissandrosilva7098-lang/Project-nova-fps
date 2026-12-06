# Acabamento dos disparos NOVA

O `WeaponController` prepara apenas o perfil **visual** uma vez por disparo, antes de exibir rastro/impacto; não altera munição, dano, controle nem o teste físico. A cor autoral fria e cromática do clarão existente (Zéfiro e Nêmesis) diferencia o pulso em jogo; armas com material sem cor explícita recebem clarão âmbar.

| Leitura de tela | Balístico | Energia |
| --- | --- | --- |
| Boca | Núcleo quente curto, sem faixa brilhante atrás da boca | Anel menor violeta/ciano e impulso frio |
| Rastro | Pacote curto mais rápido, com a cor autoral preservada | Pacote luminoso, fino e um pouco mais duradouro |
| Impacto | Faíscas e breve poeira suave apenas no cenário | Fagulhas frias e clarão elétrico, sem poeira extra |

- No máximo **6 emissores** (66 partículas combinadas), 10 rastros, 10 impactos e 4 cartões de poeira; sem luz dinâmica, recursos alocados no disparo, nem renderização adicional da cena. Os emissores em repouso ficam ocultos para nem aparecer na fila de desenho.
- Pelotas coincidentes em até ~47 ms e 20 cm mantêm sua lógica de combate, mas dividem uma ocorrência de VFX. Poeira não duplica num mesmo ponto e é descartada além de 38 m.
- Os três cartões do clarão ficam à frente da boca e respeitam a profundidade das mãos/arma. Foi preservada a cor específica que cada arma registra no jogo.
- [Kenney Particle Pack](../../assets/vfx/kenney_shot_profiles/README.md) e [Smoke Particle Assets](../../assets/vfx/kenney_smoke_particles/README.md): somente os sprites usados são distribuídos; ambos CC0 com os arquivos originais de licença.

## Validar escopo sem exportar APK

```sh
godot --headless --path . --editor --import --quit
godot --headless --path . --script res://tests/test_runner.gd -- --only=nova_shot_fx
```

Os scripts opcionais `tools/qa_capture_shot_fx.gd` e `tools/qa_capture_live_grip_fx.gd` requerem renderizador gráfico real. O segundo congela a pose real que o jogo selecionou (quadril, mira e corrida), captura o mesmo frame com/sem efeito e registra os pontos em tela. A captura com Vulkan Mobile/Lavapipe serve para avaliar o visual, não para afirmar FPS do RedMagic.


### Medição diagnóstica do custo de desenho

`tools/qa_probe_fx_render_cost.gd` mede os draws visíveis no mesmo estúdio vazio, com cadência simulada de 15 disparos/s. Medição local Vulkan Mobile via Lavapipe (38 quadros por cenário):

| Cenário sintético | Base (média / pico) | Refino (média / pico) |
| --- | ---: | ---: |
| Repouso | 0 / 0 | 0 / 0 |
| Um projétil por disparo | 5,53 / 11 | 8,03 / 11 |
| Oito pelotas coincidentes por disparo | 25,37 / 27 | 13,37 / 18 |

O disparo simples ganha as faíscas efetivamente visíveis e a poeira; o pico ficou igual a essa base. Impactos coincidentes reduzem o sobretrabalho. Não são números de FPS nem substituem teste no RedMagic.

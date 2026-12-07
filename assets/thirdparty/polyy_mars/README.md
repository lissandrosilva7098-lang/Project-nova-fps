# Polyy.AI • dois alienígenas para Marte

- Origem: [3D Aliens Pack (Polyy.AI)](https://polyyai.itch.io/3d-aliens-pack), arquivo 3D Aliens Pack.zip. SHA-256: `e3afb9c495cb16c17732ec2bb49d7783beda0be3dc12551b017f1e4b7ee44988`.
- Licença: CC0 1.0; consulte LICENSE.txt original. A página do autor declara uso de IA assistida. Nenhum script, GIF ou cena de demonstração externo é usado.
- Fontes preservadas: `rigged/alien_soldier.glb` (1,72 m) → `mars_alien_soldier.glb` e `rigged/alien_scout.glb` (1,66 m) → `mars_alien_scout.glb`. A adaptação não altera geometria, pesos, hierarquia, pivô nem chaves das animações selecionadas.
- Orientação de origem: em pé em Y=0, frente +Z; o visual pode girar 180° para o eixo de deslocamento −Z do NOVA.
- Um material PBR por modelo: albedo e normal 1024×1024 em JPEG 4:4:4, roughness e metallic 768×768 com G/B preservados em PNG; o canal R não usado pela fonte foi neutralizado. As imagens ficam embutidas no Godot.
- Compactação: removidas 15 animações não usadas por modelo e reempacotados os buffers dos GLBs; o rig humanoide de 52 juntas permanece completo. No Godot, o prefixo original `mixamorig:` torna-se `mixamorig_`.

| Fonte | Alias estável | Duração |
|---|---|---:|
| Idle Alert | `idle` | 5,0 s |
| Float Idle | `hover_idle` | 6,0 s |
| Float Forward | `hover_move` | 3,2 s |
| Float Spread | `hover_guard` | 5,0 s |
| Beckon | `signal` | 2,67 s |

Os aliases de flutuação são animações no lugar, não controle de gravidade ou física; `signal` é um gesto original, não um ataque importado.

# Biblioteca Terra · etapa 1

- **Rock Moss Set 01**, Kless Gyzen, [Poly Haven](https://polyhaven.com/a/rock_moss_set_01), [CC0 1.0](https://polyhaven.com/license). Foram selecionadas as rochas 02 e 05, mantendo geometria de origem, UV e PBR em uma redução para 2.100 triângulos por variante. GLB 1K com albedo, relevo OpenGL e rugosidade, opaco. Origem central no chão: A 2,644 × 1,262 × 3,264 m; B 1,824 × 1,211 × 3,005 m (X/Y/Z). Sem colisão embutida para permitir LOD e instanciamento; para rochas em rotas acessíveis use colisores simples separados.
- **Concrete 049**, ambientCG, [fonte](https://ambientcg.com/view?id=Concrete049), [CC0 1.0](https://docs.ambientcg.com/license/). Extraídos exclusivamente Color, NormalGL, AO e Roughness do [ZIP 1K JPG](https://ambientcg.com/get?file=Concrete049_1K-JPG.zip). Reamostragem para 512², empacotamento AO/Roughness/Metallic (R/G/B, B=0) e material Godot triplanar, apropriado a concreto moldado de posto ou túnel. Não foi executado nem incorporado nenhum recurso de cena do ZIP.

CC0 permite adaptação, uso comercial e redistribuição. Créditos são voluntários; nenhuma mídia de Destiny é usada nesta pasta. Os hashes são as mídias upstream antes de transformação; os fontes ficam fora do jogo. Modelos e mapas importados e verificados sob renderer Mobile em Godot 4.7.2 headless (não mede FPS no RedMagic). Os setores passam a usar os recursos apenas quando o layout os instanciar.

## SHA-256 upstream
~~~
textures/rock_moss_set_01_nor_gl_1k.jpg eb4aad3f207f1dc5b624d74ae240372171626a66912bd71adf7bd3e518181d6e
textures/rock_moss_set_01_rough_1k.jpg 4d6ec46623abd8e2cdb855f59c7ce31873ad61b36b60e4de579e9e776a497c6b
rock_moss_set_01_1k.gltf c36675aca9c6b2be7785c2534cf413b03ec82a5a2a5407a2b1c0cdb0346c9727
rock_moss_set_01.bin de8360e6175879aaf02c171911069cf5f1852547f9ca7f10e440085dbcc3315e
textures/rock_moss_set_01_diff_1k.jpg 40cea65d8aa4ee73a93b04af19963834d061eee9779c3fc2c1cba76eef812ccc
9059f073d3424a8eefdf87dfa9deaf227c5ca9fe47b9f54f47a761ea96ad199d  concrete.zip
~~~

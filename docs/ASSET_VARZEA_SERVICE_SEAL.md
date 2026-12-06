# Módulo de manutenção da Várzea · aço pintado oxidado

Objeto decorativo original NOVA, não uma porta funcional. É um módulo de parede sem colisão incorporada; os níveis podem encaixá-lo à sua própria colisão, sem criar uma passagem falsa. Blender em tools/blender/build_varzea_service_seal.py. [Render de estúdio do objeto e PBR](capturas/terra/varzea_service_seal.jpg).

Material original [Rusty Metal Sheet](https://polyhaven.com/a/rusty_metal_sheet) de **Amal Kumar**, Poly Haven, [CC0 1.0 com redistribuição](https://polyhaven.com/license). Os três JPEGs são as entregas oficiais de 2048², sem recompactar ou usar a imagem de prévia do site. Registro SHA-256 dos arquivos exatos:

- albedo.jpg: `1bba003f3da47728b7108fb54a8f51fec17b3d62d89eefb2bf711688e2e929b6` — [arquivo oficial](https://dl.polyhaven.org/file/ph-assets/Textures/jpg/2k/rusty_metal_sheet/rusty_metal_sheet_diff_2k.jpg)
- normal.jpg: `dbcdb93c3cd9d332ed29e144540ef81798f637a8c5ccd057e52cad28b60f3750` — [arquivo oficial](https://dl.polyhaven.org/file/ph-assets/Textures/jpg/2k/rusty_metal_sheet/rusty_metal_sheet_nor_gl_2k.jpg)
- orm.jpg: `74b60652855d424870baf353cc1535ad85602b6889ea1f0e064b00886b333ce9` — [arquivo oficial](https://dl.polyhaven.org/file/ph-assets/Textures/jpg/2k/rusty_metal_sheet/rusty_metal_sheet_arm_2k.jpg)

Godot: normal OpenGL, textura ARM (R: oclusão, G: rugosidade, B: metal), mipmaps/compactação GPU, pele externa reutilizável sem embutir as três texturas no GLB. Uma malha, seis superfícies, 3.292 triângulos, ~2,33 × 2,79 × 0,56 m. Importação e recursos conectados verificados com Godot 4.7.2, sem teste no Android físico. Verificar com `godot --headless --path . --script res://tools/verify_varzea_service_seal.gd` após importar o projeto.

A aplicação neste arquivo é o próprio módulo 3D. Não modifica o relevo, a decoração abaixo de Órion ou uma missão de Terra, e não representa um subterrâneo completo.

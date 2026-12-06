# Acabamento de campo: Lúmen P4 e Vórtice Nêmesis

As malhas modulares, a diagramação, os códigos de oficina e as miniaturas são
do Project NOVA. As referências artísticas foram usadas para estudar contraste
e escala do desgaste, não como fonte de malhas, ícones ou capturas distribuídas.

- **Metal 037** da ambientCG: [asset](https://ambientcg.com/view?id=Metal037),
  [CC0 1.0 Universal](https://docs.ambientcg.com/license/).
  O acabamento usa derivados das imagens Color, NormalGL e Roughness. Campos
  de desgaste seguem os contornos das peças e não repetem a amostra inteira.
- ZIP original (não incluído): Metal037_1K-JPG.zip.
  SHA-256: 8c00ba7b0da30590903a047d38c0ca9511082e9c2669008c456c8dd7cbc08e2d.
- Impressões no atlas são rasterizadas, sem incluir arquivos de fonte.
  Os dois ícones PNG são capturas das cenas reais em um viewport do Godot.

## Regerar ou conferir

1. Extraia os ativos base intocados do commit 1c69508995d0760783ada1957d91605598e8fe88:
   assets/models/weapons/aurora/lumen_slide.glb,
   assets/models/weapons/aurora/lumen.glb e
   assets/models/weapons/nemesis_body.obj. Use destinos fora da árvore.
2. Execute:
       blender -b --python-exit-code 1 -P tools/blender/refine_field_forge.py -- --lumen-slide-source /tmp/lumen_slide.glb --lumen-receiver-source /tmp/lumen.glb --vortex-body-source /tmp/nemesis_body.obj --uv-dir /tmp/field_forge_uv
3. Execute (requer Pillow, NumPy e SciPy):
       python tools/build_nova_field_forge_maps.py --metal037-zip /tmp/Metal037_1K-JPG.zip --uv-dir /tmp/field_forge_uv
4. Importe no Godot 4.7. Teste com test_field_forge.gd,
   test_aurora_sidearm_art.gd e test_fase02_4_weapon_assets.gd.
5. Após conferir o render, gere as miniaturas no Godot Mobile com
   tools/ui/render_field_forge_icons.gd e valide a leitura também em 64 × 36.

Os atlas usam oclusão (R), rugosidade (G) e metal (B) numa única textura.
Os mapas 2K são importados com mipmaps e compressão de VRAM. A Lúmen
compartilha um atlas entre seu módulo móvel e as placas superiores do
receptor. O módulo ganhou 88 triângulos superficiais de chanfro, sem ampliar a
silhueta máxima; o receptor não mudou de geometria e tem uma única superfície
adicional para separar placa e empunhadura. A carenagem do Vórtice mantém a
mesma geometria e o mesmo número de superfícies. Não se adicionaram luzes,
decalques em 3D ou novas passagens de efeitos.

## Escopo da validação

- Comparação da malha fixa da Lúmen com a base: mesmos 2.136 triângulos
  em coordenadas; as marcas e chanfros novos ficam acima da empunhadura.
- Módulo móvel: 632 → 720 triângulos; módulos, cassete, ponto de mira,
  ponto do efeito e garras de referência continuam independentes.
- Carenagem do Vórtice: mesmas 4.070 faces e mesmas posições/normais.
  Mudam as UVs da carenagem e o contraste dos seus acabamentos.
- As miniaturas passam pela iluminação do Godot Mobile e são PNG de
  448 × 252 com alfa. Relevo verificado num viewport real no Godot
  4.7.2/Vulkan Mobile; isso não é medição de FPS no Android.

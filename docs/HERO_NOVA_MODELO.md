# NOVA Hero — estudo das duas referências

Trabalho 3D realizado em Blender sobre a base jogável do NOVA, não uma captura de conceito. Usa o mesmo esqueleto, as 11 animações, a cabeça humana e a capa com molas existentes. O casco fica num módulo separado que o jogo pode equipar ou recolher. Nenhuma alteração no modelo dos braços em primeira pessoa.

| Peça | Intervenção |
| --- | --- |
| Peito | Peitoral central cerâmico, placas laterais sobrepostas, marca NOVA gravada, fendas escuras, fixadores e friso emissivo real. |
| Abdome | Quatro pares de lâminas grafite suspensas e cintas estruturais separadas. |
| Ombros e braços | Casco carmim com duas placas principais por ombro; bíceps, cotoveleiras, aletas claras e proteção do punho com facetas próprias. |
| Cintura | Fechos de malas em relevo, placa central escura e proteção pélvica. |
| Pernas | Proteção externa contrastando com a coxa de tecido, joelho suspenso, garfo vermelho na canela, placas prateadas em V e botas segmentadas. |
| Capa | Abertura maior na barra, com o mesmo tecido preto e vermelho, rasgos e animadores do NOVA. |
| Capacete | Casco metálico segmentado, juntas escuras, acabamento das laterais em cerâmica e visor azul modelado, não apenas pintado. |

Três mapas PBR originais (768 × 768) dão microarranhões, material gasto, oclusão, metal e rugosidade. Placas usam chanfros e tons de contato próprios. O limite do protagonista completo é de 22.000 triângulos; o GLB integrado usa 20.069, sem mudar o orçamento de inimigos ou primeira pessoa.

## Reproduzir

Pegue o GLB original de 97a8090 antes de aplicar o script. Gere o corpo de maneira independente com Blender e do capacete com o gerador separado em build_nova_helmet.py (ou seu GLB de trabalho). A composição incorpora somente o novo casco ao joint head existente.

1. Blender: tools/blender/refine_hero_body.py -- BASE.glb CORPO.glb.
2. Python: tools/blender/generate_hero_surfaces.py (numpy e Pillow).
3. Python: tools/blender/compose_hero_helmet.py CORPO.glb CAPACETE.glb SAIDA.glb.
4. Blender: tools/blender/render_hero_turnaround.py -- SAIDA.glb PASTA_BASE PASTA_PROJETO PASTA_RENDER.

As provas de frente e três quartos são renderizações do GLB integrado no Blender, não imagens geradas nem capturas de Android.

Os arquivos de viewport do Blender ficam disponíveis como provas: [frente](capturas/hero-v4/hero-frente.jpg) e [três quartos](capturas/hero-v4/hero-tres-quartos.jpg). O arquivo GLB de descanso em tools/blender/data/hero é apenas o módulo do capacete, não uma imagem de referência nem um modelo substituto.

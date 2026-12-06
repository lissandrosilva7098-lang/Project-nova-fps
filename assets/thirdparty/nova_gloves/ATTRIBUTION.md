# NOVA — Couro e trama das luvas em primeira pessoa

Mapas derivados de [Leather 001](https://ambientcg.com/view?id=Leather001) e [Fabric 038](https://ambientcg.com/view?id=Fabric038) por ambientCG, sob [CC0 1.0](https://docs.ambientcg.com/license/). Os mapas de origem são baixados dos arquivos oficiais 1K:

| Material | Download | SHA-256 do arquivo original |
| --- | --- | --- |
| Leather001 | [1K-JPG](https://ambientcg.com/get?file=Leather001_1K-JPG.zip) | `8d3ac9280bec6a1e1e5384b93e5130414a085033290dde305bacaddd0aa6b96a` |
| Fabric038 | [1K-JPG](https://ambientcg.com/get?file=Fabric038_1K-JPG.zip) | `916013d2fb513b37f905d51e76c62bad19a8a6a127b40b2ba30d357d11937e8c` |

Para este jogo foram usados Color, NormalGL e Roughness (não há deslocamento de vértices). Albedo tingido para carvão e ardósia sem remover os detalhes da fonte; normais OpenGL reforçadas e normalizadas; rugosidade remapeada para couro acetinado e tecido mais fosco. Reduzidos para 512 × 512 e exportados em WebP. Os dois materiais são dielétricos, sem emissão e sem brilho metálico. Nenhuma imagem de referência do usuário é distribuída.


## Passe fotométrico em 1K

| Material | Arquivo oficial | SHA-256 |
| --- | --- | --- |
| [Leather038](https://ambientcg.com/view?id=Leather038), couro escaneado | [2K-JPG](https://ambientcg.com/get?file=Leather038_2K-JPG.zip) | `839601ca19c499d1b0745cbfe1cd678b6747ec44217cbebffe6cf404980513be` |
| [Fabric038](https://ambientcg.com/view?id=Fabric038), trama da manga e dos reforços | [2K-JPG](https://ambientcg.com/get?file=Fabric038_2K-JPG.zip) | `23b5652b20ef530e139f80fb808650e158330f5c2d94f4021a43a59a7898d2cc` |

Fontes [CC0 1.0](https://docs.ambientcg.com/license/). `tools/build_fp_glove_maps.py`
gera WebP de 1024×1024 com albedo recolorido, normais OpenGL normalizadas e
rugosidade em R. O tecido usa AO em G. Nenhuma imagem de referência foi usada
como textura. A manga em primeira pessoa usa a trama; o material do corpo
e dos NPCs não muda.

### Acabamento NOVA Combat (1K)

Os seis arquivos `*_combat_1024.webp` são texturas procedurais originais do
Project NOVA, reproduzíveis com `tools/textures/build_fp_glove_finish.py`.
Não reutilizam as fotografias acima. O couro cobre toda a mão e os dedos;
a sarja cobre dorso, painéis dos dedos, almofada da palma e punho conforme
as partes existentes da luva. As versões anteriores continuam disponíveis,
inclusive a textura do uniforme usada na manga.

O albedo guarda cor e grão; o normal usa o espaço tangente; a textura
`surface` armazena rugosidade em R e oclusão em G. São usados mapas 1K com
mipmaps e compressão de textura da GPU para conservar o detalhe em movimento.

### Luva e proteção pretas do piloto Vórtex

- [Leather032](https://ambientcg.com/view?id=Leather032), por ambientCG,
  [CC0 1.0](https://docs.ambientcg.com/license/). Arquivo oficial
  [1K-JPG](https://ambientcg.com/get?file=Leather032_1K-JPG.zip), SHA-256
  `ead949244cdd20e4634b9ab5ca5bcb54c496ee316c673d5cdc37ca896e27aad3`.
- `tools/textures/build_vortex_black_leather.py` converte Color, NormalGL e
  Roughness para WebP 1K. Mantém os riscos no relevo/rugosidade sem áreas
  cinza pintadas; nenhum deslocamento de vértice.
- A manga preta reutiliza Fabric038, já creditado acima, com novo material
  dedicado. Os ajustes são aplicados só à apresentação FPS do piloto Vórtex.

### Ondulações da manga do Vórtex

`textile_softfold_normal_1024.webp` combina detalhes existentes de
[Fabric038](https://ambientcg.com/view?id=Fabric038), ambientCG (CC0), com
ondulações procedurais no normal, usando `tools/textures/build_vortex_sleeve_folds.py`.
É exclusivo da manga do piloto; não usa deslocamento de vértices.

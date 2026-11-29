# Base humana MakeHuman (CC0 1.0)

Arquivos copiados SEM alteração (só comprimidos com gzip) do repositório oficial
`makehumancommunity/makehuman` (ramo `master`, baixados em 2026-11-27 de
`https://raw.githubusercontent.com/makehumancommunity/makehuman/master/makehuman/data/...`):

| Arquivo | Origem (`makehuman/data/...`) |
|---|---|
| `base.obj.gz` | `3dobjs/base.obj` (malha base hm08) |
| `caucasian-male-young.target.gz`, `african-male-young.target.gz`, `asian-male-young.target.gz` | `targets/macrodetails/` |
| `universal-male-young-maxmuscle-averageweight.target.gz`, `universal-male-young-maxmuscle-minweight.target.gz` | `targets/macrodetails/` |
| `male-young-maxmuscle-averageweight-maxheight.target.gz` | `targets/macrodetails/height/` |
| `male-young-maxmuscle-averageweight-idealproportions.target.gz` | `targets/macrodetails/proportions/` |
| `head-*.target.gz`, `chin-*`, `l-/r-cheek-*`, `eyebrows-*`, `forehead-*`, `nose-*`, `mouth-*`, `neck-*`, `l-/r-eye-height2-decr` | `targets/<grupo>/<nome>.target` (alvos de detalhe do rosto, mesma licença) |

Licença: os próprios arquivos declaram no cabeçalho "This asset was explicitly released as
CC0 in september 2020"; o `LICENSE.md` do repositório diz que a malha base, os alvos
(targets), texturas e roupas são CC0 1.0 Universal (texto em `LICENSE.ASSETS.md`, cópia
fiel). O código do MakeHuman (AGPL) NÃO é usado: só estes dados.

Uso: `tools/blender/nova_human.py` lê a malha e aplica os alvos (homem jovem musculoso);
o `build_protagonist.py` (v3) esculpe o rosto por cima (mandíbula, maçãs, arco da
sobrancelha), baixa os braços para a pose de descanso do esqueleto, dobra os dedos e gera
a cabeça, o macacão e as luvas do protagonista. Registrado em `ASSET_CREDITS.md`.

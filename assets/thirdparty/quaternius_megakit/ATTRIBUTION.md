# Quaternius Modular SciFi MegaKit — Standard

- Autor: **Quaternius**. [Página oficial do pacote](https://quaternius.com/packs/modularscifimegakit.html).
- Edição usada: **Standard**, gratuita. [ZIP publicado pelo autor no OpenGameArt](https://opengameart.org/sites/default/files/modular_scifi_megakitstandard.zip).
- SHA-256 do ZIP recebido: `4ca9acbc7a13e7baa48e24c4853b779889b7ab21587004c36668826e705c8a10`.
- Licença: [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/); o arquivo `License_Standard.txt` acompanha a seleção sem alterações.

Os módulos desta pasta são as próprias malhas glTF e seus buffers do pacote, não recriações. A seleção inclui pisos/platôs, paredes, vigas, portas abertas, colunas e adereços. A lista de fontes individuais com hash SHA-256 está em `SOURCE-MANIFEST.tsv`.

NOVA reorganiza os arquivos, faz os modelos compartilharem um diretório de atlas, usa as variantes neutra e azul presentes nesse mesmo Standard e exporta esses atlas em PNG de até 1536 px (cores) ou 1024 px (mapas auxiliares). Foram excluídas as primitivas opcionais de decal, evitando incorporar o atlas de marcas. Os dados binários de geometria mantidos foram copiados sem modificação. Layout, sinalização, luzes e colisões simplificadas são de NOVA.

Para reproduzir a seleção a partir do ZIP original extraído: `python3 tools/earth/sync_quaternius_standard.py "/caminho/Modular SciFi MegaKit[Standard]"` (Pillow).

# Acabamento Aurora

Mapas normais OpenGL e rugosidade derivados de **Metal 012**, de Lennart Demes / [ambientCG](https://ambientcg.com/view?id=Metal012), sob [CC0 1.0](https://docs.ambientcg.com/license/). Origem: `Metal012_1K-JPG.zip` (SHA-256 `c4792207f133357c6a6bfb008f6192b8691268fb0a2ca95b45825ac797e5028f`).

Os mapas de 1024 px foram reduzidos a 256 px com Lanczos e salvos em WebP sem perdas; a rugosidade foi remapeada para variar suavemente sobre a superfície. A geometria, cor e as emissões originais do catálogo NOVA foram preservadas. Os mapas são compartilhados por Vésper, Lúmen, Meridian, Caldeira e Relay. Nêmesis, Zéfiro e Katana mantêm seus materiais.

### Edição de alta fidelidade (2K)

- [Metal 012](https://ambientcg.com/view?id=Metal012), ambientCG, CC0 1.0:
  `Metal012_2K-JPG.zip`, SHA-256
  `68eba86af3ab65a1394cacc84bb35b92cd1006e9459ec5a6a4c9467d51a73d59`.
- [Painted Metal 012](https://ambientcg.com/view?id=PaintedMetal012), ambientCG, CC0 1.0:
  `PaintedMetal012_2K-JPG.zip`, SHA-256
  `e52b3753c4739e225d14dd5ec8d8875d2c6c28bbffad372764c18d83210c9761`.
- Conversão reproduzível em `tools/build_aurora_surface_maps.py`: Color
  perde a cor da fonte para não sobrescrever as tintas NOVA, NormalGL
  mantém o detalhe de superfície e Roughness é remapeado para a liga e
  o revestimento do jogo. Mapas ficam em 2048 × 2048, com mipmaps.

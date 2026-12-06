# Polimento final: Katana Carmesim e Glaive Eclipse

Polimento sobre os modelos aprovados na 0.3.28, sem alteração das silhuetas ou da jogabilidade.

- **Katana Carmesim:** trama carmesim agora usa cor e microrrelevo de tecido mapeados sobre as duas fitas modeladas. Couro fosco, aço acetinado, bisel mais claro e ferragens grafite/cobre têm respostas distintas à luz. Dois mapas de 128 px no GLB, sem aumentar triângulos ou superfícies. As posições, normais e os índices do modelo aprovado são preservados byte a byte. Continuidade do crédito: [Katana Carmesim](ASSET_CRIMSON_KATANA.md).
- **Glaive Eclipse:** materiais da cena de inspeção são locais a cada instância. Mantém as duas malhas, UVs, albedo, mapas de relevo/rugosidade e os elementos violetas originais; elimina o brilho excessivo da liga e da cerâmica e reduz a energia dos filetes sem apagar a cor. Combate com Glaive continua pendente.
- A regeneração da Katana é reproduzível com `python3 tools/blender/finish_aurora_katana.py katana-aprovada-0.3.28.glb novo.glb`. Para validar, execute os casos Godot da Katana, da inspeção Eclipse e do acabamento de lâminas.

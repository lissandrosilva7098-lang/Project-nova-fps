# Ateliê de lâminas — NOVA

O passe remodela o exterior de três modelos fictícios. Não muda a origem
dos props, as animações, o alcance, o dano ou as compras.

| Item | Trabalho visual | Triângulos expostos no GLB |
|---|---|---|
| Katana Carmesim | Forma derivada de Dari preservada; novo grão longitudinal de aço com normal e rugosidade em 512 px; trama carmesim em 256 px e gravações de latão existentes. Mesma geometria, divisão de materiais e escala do Ateliê. | 4.114 |
| Adaga Íon Vestígio | Ombros cerâmicos curvos com biséis escalonados, leito grafite com as incrustações preservadas e empunhadura com anéis arredondados. Os limites e o ponto de alinhamento permanecem os mesmos. | 3.568 |
| Glaive Eclipse | Pontes facetadas e ilhós ao redor do crescente, frisos prateados, menos subdivisões nos detalhes curtos. A haste e a cabeça continuam em malhas separadas. Só inspeção; não habilita combate. | 22.982 |

A Katana é derivada de **Crimson Katana** de Dari (@dariiiii), CC BY 4.0.
Consulte [o crédito do ativo](ASSET_CRIMSON_KATANA.md) para o link original,
a licença e as condições do empacotamento do projeto.

## Reprodução

- Katana: use `tools/blender/build_katana_carmesim.py` com a fonte normalizada
  do histórico. Depois aplique `tools/blender/finish_aurora_katana.py` ao
  GLB sem mapas ou a uma cópia do acabamento Ateliê anterior, para incluir trama, rugosidade e normais do aço.
- Adaga: `tools/blender/build_vestigio_dagger.py`, com os mapas já licenciados
  de microdesgaste e borracha presentes no projeto.
- Eclipse: `tools/blender/model_glaive_eclipse.py`, fase `4`. O GLB contém
  os mapas procedurais em 256 px da fase anterior e não depende de um asset
  externo.

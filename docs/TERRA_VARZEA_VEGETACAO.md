# Várzea Cobalto: herbário e sub-bosque

Os leitos de regeneração cercam a antiga estação. No caminho de chegada, samambaias pinadas e touceiras de juncos antecipam o baixio sombreado, sem cobrir trilhas nem os acessos ao refúgio e ao coletor. São grupos pequenos, com espécies e alturas intercaladas.

Modelos autorais gerados por malha: as samambaias têm ráquis contínua e folíolos bifacetados, e os juncos têm lâminas alongadas e curva própria. Materiais autorais em shader, sem texturas externas. Os lotes usam duas densidades de malha para as samambaias, distâncias locais e nenhum collider ou sombra dinâmica por folha.

Integração: instanciar o helper varzea_vegetation.gd e chamar install(parent, surface_point). A função de terreno recebe Vector2 e devolve Vector3.

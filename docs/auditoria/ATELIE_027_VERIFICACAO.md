# NOVA 0.3.27: verificação de deformação

A terceira passada trabalhou silhueta e encaixe das peças. A quarta acrescentou geometria, viseira, superfícies e trama da capa. A quinta ajustou folgas e corrigiu pesos que puxavam cinto e pernas junto com os braços. Os commits mantêm as três etapas separadas.

## Comparação das malhas exportadas

Blender, mesmas cinco posições no tempo em cada uma das onze animações de cada GLB. Ambos têm 32 ossos e 11 clipes. A coluna de contagem soma ocorrências de arestas com comprimento acima de 1,7 vez o de repouso e alongamento absoluto maior que 10 mm, nas 55 amostras. O maior desvio absoluto também considera compressão.

| Peça | Contagem 0.3.26 | Contagem 0.3.27 | Maior desvio anterior → atual |
| --- | ---: | ---: | ---: |
| Cinto | 2023 | 0 | 594,8 → 0 mm |
| Pernas | 5094 | 0 | 610,6 → 26,3 mm |
| Torso | 1183 | 0 | 199,4 → 45,4 mm |
| Braços | 3280 | 605 | 88,7 → 34,8 mm |

A capa, o capuz e a roupa de baixo são flexíveis; esse teste não trata toda dobra como falha. A auditoria mede deformação na malha; não cobre toda interseção, toda pose interpolada nem desempenho no Android. A checagem de encaixe do capacete é separada e não encontrou contato com capuz, ombros ou peito nas 73 poses amostradas.

Reproduzir para ambos os arquivos:

```sh
blender -b --python tools/blender/audit_hero_skin_motion.py -- caminho/nova_protagonist.glb --samples 5 --json relatorio.json
```

A Katana Carmesim mantém a interação e as animações existentes. A Glaive Eclipse tem malha e prévia no Arsenal e Inventário, com a recompensa original preservada; o combate da Glaive não foi habilitado.

# Estúdio Aurora · Relé A3, Pulso Zéfiro e Vésper S9

Redesenho de arte 3D exclusivamente para os elementos fictícios do NOVA:

| Modelo | Silhueta, acabamento e peças distintas |
| --- | --- |
| Relé A3 | Longarina estreita, duas placas inclinadas em ardósia, mangas e anéis em bronze, ponte traseira vazada, célula com duas leituras. |
| Pulso Zéfiro | Duas quilhas, cerâmica clara, saídas óticas protegidas, partes traseiras vazadas, célula prateada com janela longitudinal. |
| Vésper S9 | Perfil baixo, carcaça petróleo, cantos e frente em cinza e cobre, peça superior móvel, célula de indicador âmbar circular. |

As peças foram reconstruídas por seção, com raios nas quinas, rebaixos,
liga, polímero e cerâmica diferenciados. A maior parte dos detalhes vem
da silhueta e de peças com profundidade, não de brilho. Preservados os PBR
leves/Ultra, a malha do marcador de oficina, os marcadores de encaixe,
as origens de VFX, o encaixe óptico e os pivôs originais. Nada altera
dano, velocidade, cadência, munição ou controles. Modelos anteriores
continuam no repositório como fallback de arte.

## Regenerar no Blender

```sh
blender -b -t 4 --python tools/blender/remodel_aurora_compacts.py -- .
```

Exporta as peças de corpo, célula e revestimento separadamente, mais o
módulo móvel da Vésper, para `assets/models/weapons/aurora/estudio/`.
A vitrine, as interfaces da Loja/Síntese e a primeira pessoa instanciam
as mesmas cenas de jogo. Sem texturas extras de alta resolução; os mapas
existentes continuam compartilhados.

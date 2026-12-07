# NOVA · acabamento exterior das armas longas

Este passe trabalha apenas na arte 3D fictícia. As peças usam os encaixes da edição anterior; não há mudanças de empunhadura, mira, troca, recarga ou atributos de combate.

- **Vórtice Nêmesis:** seção abaulada de seis anéis com troca gradual de inclinação; sulcos diagonais da carenagem original mantidos. A dianteira mistura perfis curtos na curva e o apoio traseiro recebe o mesmo tratamento. Sem mudança no núcleo violeta.
- **Meridiano R7:** cerâmica fosca larga na região central, filetes acetinados e longarina grafite com perfis que convergem nas pontas.
- **Caldeira M6:** casca grafite arredondada, cobre embutido e escamas alternando aço e liga oxidada. A camada exterior conserva os limites laterais da arte anterior.

Reprodução (a partir da raiz do projeto):

```sh
blender -b -t 2 -P tools/blender/build_weapon_nemesis.py -- --geometry-only --parts=body,stock
blender -b -t 2 -P tools/blender/refine_aurora_foundry.py -- "$PWD" --longs-only
```

Os limites são verificados por `aurora_longarm_art` e `fase02_4_weapon_assets`. As mudanças preservam os mesmos recursos usados pelo FPS e pelas vitrines.

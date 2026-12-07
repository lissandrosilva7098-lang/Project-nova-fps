# Fundição Aurora · R7, M6 e P4

Passe de arte original, exclusivamente visual:

- **Meridiano R7:** recortes mais contínuos entre cerâmica polar, liga acetinada
  e o grafite nas laterais. A saia da longarina e a nervura superior reforçam
  o perfil esguio sem substituir a luneta ou engrossar o volume da carcaça.
- **Caldeira M6:** ombros facetados em grafite, placas com liga oxidada quente
  e nervuras de acabamento destacam o volume pesado, mantendo tambor e silhueta.
- **Lúmen P4:** carcaça superior redesenhada com seções afuniladas, rebaixos
  reais e transição de materiais. O receptor tem uma inserção de liga e a
  base da peça animada recebeu acabamento próprio.

O catálogo, o inventário e a vitrine carregam o mesmo modelo do jogo.
Mudam malhas externas e materiais visuais. Pivôs da mão, mira, flash, conjunto
móvel de recarga e as definições de combate são os mesmos. Não há novas
texturas obrigatórias: o acabamento reaproveita o conjunto PBR Aurora.

Reprodução no Blender:

    blender --background --factory-startup -t 2 -P tools/blender/refine_aurora_foundry.py -- "$PWD"

Os conjuntos novos do R7 e M6 são limitados a 420 triângulos por módulo decorativo, preservando o teto original de 13.500 por corpo completo.
Os GLBs antigos continuam como histórico no jogo, sem alterar os nomes ou
endereços dos itens.

# Refinamento da armadura do protagonista

A malha original feita para o NOVA é mantida. A partir das imagens 1000116330.png e 1000116329.png foram modeladas no Blender placas sobrepostas prateadas no peito, segmentos grafite no abdome, detalhes em relevo nas ombreiras vermelhas e um capacete opcional com visor azul. A capa preta/vermelha original, a pele, os olhos, o cabelo, a barba, as peças do traje, o ponto da arma e o esqueleto animado permanecem. Não foi feita nenhuma mudança nos braços da câmera em primeira pessoa neste passo.

- 15.985 triângulos (teto de 16.000), mais duas superfícies apenas com o capacete visível.
- 32 ossos, a mesma skin e 11 clipes originais. A geometria nova segue os ossos do peito, coluna, ombros e cabeça já existentes.
- CharacterVisual.set_combat_helmet_visible(true) mostra o capacete e esconde só rosto/cabelo; false restaura o rosto. Modelos sem o capacete não mudam. A cena também pode configurar combat_helmet_enabled.
- Para reproduzir, extraia assets/models/characters/nova_protagonist.glb do commit 54287f96 e execute: blender -b --python-exit-code 1 -P tools/blender/overlay_protagonist.py -- CAMINHO_ORIGINAL.glb CAMINHO_SAIDA.glb

# Linha Aurora: Meridiano R7 e Caldeira M6

A arte anterior era composta de caixas principais com poucos recortes. Os novos corpos são malhas autorais feitas e exportadas no Blender. O Meridiano tem perfil de precisão, corpo afunilado, proteção lateral recortada e luneta física; a Caldeira tem perfil industrial largo, refrigeração chanfrada, peças circulares e tambor removível. Os dois têm cerâmica polar, grafite naval, titânio e filetes carmim.

## Edição e reprodução

    blender --background --python tools/blender/build_long_aurora.py -- --weapon both --source /tmp/nova-editaveis

O gerador salva os arquivos Blender com cada painel identificável e exporta a versão de jogo compactada em assets/models/weapons/aurora/. Para comparativos, adicione as opções --compare para a pasta dos GLBs anteriores e --renders para a pasta de saída. O comparativo usa as mesmas câmera, luzes e exposição e renderiza o GLB realmente exportado, não a malha de trabalho. Os acabamentos PBR da linha Aurora continuam controlados no Godot pelos presets normais e Ultra.

## Integração

Cada cena continua com o marcador original das duas mãos, o ponto de mira e a origem do efeito de disparo. O nó direto Magazine tem GLB próprio no pivô do encaixe; o animador de recarga existente move e restaura o carregador. Não foram alteradas as definições de combate. Os corpos exportados têm cerca de 12,1 mil triângulos, e os carregadores, aproximadamente 1,5 mil (Meridiano) e 2,8 mil (Caldeira), com materiais compartilhados em cada GLB.

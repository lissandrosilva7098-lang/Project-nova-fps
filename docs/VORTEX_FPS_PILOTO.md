# Vórtex: piloto de acabamento em primeira pessoa

O Vórtex é o primeiro equipamento a validar a apresentação da luva: couro
preto no corpo da mão e couro azul nos painéis e no punho. Esses dois materiais
só são ativados ao equipar o Vórtex. Outras armas e lâminas mantêm o visual
anterior enquanto a comparação do piloto estiver em revisão. A manga
técnica, a proteção e os detalhes antes cinza também ficam pretos no Vórtex.
Na proteção e no preto da luva, os mapas ambientCG Leather032 dão grão e
rugosidade de couro. Na manga, a trama 1K Fabric038 recebe um material preto
dedicado, sem reaproveitar o cinza dos vértices do modelo.

## Fluxo para adaptar outra arma

1. Use a cena e malha atuais do próprio equipamento no teste. Mantenha o
   campo de visão, a iluminação e a imagem de fundo iguais nas comparações.
2. Marque onde a palma encosta na empunhadura e onde fica a mão de apoio.
   Ajuste dedos, polegar e punho para a malha daquela arma, sem reutilizar
   a pose ou as coordenadas do Vórtex de forma automática.
3. Deixe o movimento de girar a mão passar pelo antebraço, mantendo o punho
   próximo da linha da mão. Revise repouso, saque, corrida, mira e recarga.
   A animação deve continuar seguindo a troca real do carregador e o tempo
   do sistema de armas. No Vórtex, o último ajuste aproxima apenas a malha
   visível da palma em repouso, pivotando na empunhadura dominante. Os ossos
   e os pontos da mira, do cano e da pegada não são deslocados. A compensação
   sai durante a mira, os disparos e o transporte do carregador.
4. Reaproveite os materiais preto/azul, inclusive a diferença de rugosidade
   e escala do grão, só depois da revisão visual. Evite copiar desgaste,
   cores emissivas e proporções de outras armas.
5. Compare o resultado no Godot e execute os testes do rig e de enquadramento.
   Ainda é preciso verificar o desempenho no Android antes de liberar APK.

A correção do punho é local ao modelo de primeira pessoa. Não altera eixo de
mira, dano, munição, câmera do mundo nem os modelos das armas.

A manga preta chega ao pulso sem aumentar o comprimento do braço. A luva
continua de couro escuro. A tira e o fecho foram removidos a pedido;
uma pequena faixa de pele entre a barra e a luva compartilha pesos entre
o antebraço e a mão para acompanhar a recarga. O detalhe só aparece no piloto.

### Caimento da manga

A manga externa tem mais folga no antebraço, dobras diagonais assimétricas e
uma abertura ajustada antes da pele do punho. O volume é da própria malha, com tecido
preto PBR próprio, não só um vinco desenhado. A proteção do antebraço segue no lugar. No Vórtex, uma manga preta contínua
do ombro ao pulso substitui a camada interna, sem ampliar a silhueta com
dois tubos sobrepostos. O punho e os ossos mantêm o comprimento, a
pegada e a câmera não mudam, e o modelo não usa imagens de referência como
textura.

### Luva anatômica do piloto

A luva do Vórtex usa uma variante exclusiva derivada da base humana MakeHuman
já creditada no projeto. Ela tem mais resolução nos volumes da mão e nas
dobras dorsais sobre as juntas, com reforços contínuos e costurados no dorso e
na base do polegar. O lado em contato com a arma, os ossos, a pega, a câmera e
os clipes originais continuam no lugar. O tecido/couro não é recriado a
partir de pixels da referência, e os dedos não têm ponteiras azuis isoladas.
A malha anterior fica oculta apenas enquanto está ativo o piloto.

### Acabamento da abertura e das ondulações

A abertura da luva tem uma linha plana com o couro virado para dentro. A
faixa de pele conserva a espessura na recarga: a mistura de pesos acontece
por baixo da barra da manga, e a parte visível acompanha mais o punho. As
pequenas ondulações combinam um normal map derivado do tecido Fabric038
com dobras procedurais suaves, sem aumentar a silhueta nem alterar a mão.

As pregas de blusa de frio são modeladas em arcos assimétricos no tecido
distal, com cristas e vales antes da barra que deixam o pano reunido sem
voltar a alargar o antebraço. Não substituem nem atravessam a faixa de
pele. A abertura da manga, a pele e o couro continuam sendo superfícies
separadas. Este passe não altera a malha da luva ou a pose.

No fechamento de moletom, a barra canelada usa UV próprio. Ela começa no
mesmo anel e com os mesmos pesos onde terminam as pregas (duas regiões da
mesma camada, sem camisa por baixo da costura). A faixa de pele interpola os
contornos reais da barra e do couro, inclusive no peso dos ossos, sem
afunilar no meio. A normal da barra é original
(`tools/textures/build_vortex_knit_rib.py`) e não contém pixels das referências.

# Ateliê do protagonista NOVA

Continuação da armadura aprovada em 0.3.26. A fonte para comparação e reprodução é o GLB do commit 98e4c0ec. As duas imagens enviadas são referências de forma e material, não um modelo nem texturas do jogo. A anatomia, o rosto original, os 32 ossos, os 11 clipes, o traje e a identidade do NOVA continuam. Os braços em primeira pessoa não foram alterados.

## 3. Encaixe e proporção

Ajuste geométrico no peito e na clavícula, expansão suave da silhueta acima do apoio dos ombros, liberação no cotovelo e joelho, confirmação de espaçamento nas ancas e biqueira com recorte mais estreito sem levantar a sola. O capacete foi ajustado separadamente com a faixa azul mais contida e retirando as cores de vértice que contaminavam a prata. Corpo completo: 20.069 triângulos, nenhum a mais no passo 3.

Use tools/blender/atelier_body.py e tools/blender/build_helmet_pass3.py no Blender; o script compose_atelier_helmet.py reata o módulo exclusivamente ao osso head.

## 4. Estrutura e materiais

Novas retenções angulares nos ombros, fivelas de clavícula, costuras secundárias sob o peito, pinos do cotovelo, três rasgos rasos no bracelete, fechos no quadril e cinto, pistão do joelho visível, contorno da canela e vãos da bota. A capa recebe volume nas pregas em S, preserva as ancoragens e os mesmos rasgos, com trama fina acrescentada ao normal. São 732 triângulos novos no corpo (3,6%), além de 304 no casco para visor rebaixado e miudezas mecânicas; total de 21.105. Ajuste material por família de peça, sem trocar malha ou materiais da visão em primeira pessoa.

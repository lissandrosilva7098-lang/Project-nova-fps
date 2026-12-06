# Ateliê do protagonista NOVA

Continuação da armadura aprovada em 0.3.26. A fonte para comparação e reprodução é o GLB do commit 98e4c0ec. As duas imagens enviadas são referências de forma e material, não um modelo nem texturas do jogo. A anatomia, o rosto original, os 32 ossos, os 11 clipes, o traje e a identidade do NOVA continuam. Os braços em primeira pessoa não foram alterados.

## 3. Encaixe e proporção

Ajuste geométrico no peito e na clavícula, expansão suave da silhueta acima do apoio dos ombros, liberação no cotovelo e joelho, confirmação de espaçamento nas ancas e biqueira com recorte mais estreito sem levantar a sola. O capacete foi ajustado separadamente com a faixa azul mais contida e retirando as cores de vértice que contaminavam a prata. Corpo completo: 20.069 triângulos, nenhum a mais no passo 3.

Use tools/blender/atelier_body.py e tools/blender/build_helmet_pass3.py no Blender; o script compose_atelier_helmet.py reata o módulo exclusivamente ao osso head.

## 4. Estrutura e materiais

Novas retenções angulares nos ombros, fivelas de clavícula, costuras secundárias sob o peito, pinos do cotovelo, três rasgos rasos no bracelete, fechos no quadril e cinto, pistão do joelho visível, contorno da canela e vãos da bota. A capa recebe volume nas pregas em S, preserva as ancoragens e os mesmos rasgos, com trama fina acrescentada ao normal. São 732 triângulos novos no corpo (3,6%), além de 304 no casco para visor rebaixado e miudezas mecânicas; total de 21.105. Ajuste material por família de peça, sem trocar malha ou materiais da visão em primeira pessoa.

## 5. Prova de movimento e correção de deformação

Em vez de mudar poses ou esconder a malha, corrigimos as influências cruzadas do rig: a cintura tinha pesos de antebraço, e vértices da coxa seguiam a mão ao mirar. As peças do cinto seguem agora apenas a anca; braço, torso e pernas só recebem influência de juntas compatíveis. Os leves encaixes nas bordas do cotovelo, ombro e tornozelo abrem folga. Nas transições da malha antiga, o peso foi suavizado sem flexionar as placas novas. Nenhum osso foi alterado ou deslocado no arquivo, e os clipes originais seguem com o mesmo payload.

| Checagem de movimento | Antes | Depois |
|---|---:|---:|
| Arestas com aumento >4,3 cm e >1,6× em cinco quadros avaliados no Blender (soma; pode repetir a mesma aresta em outro quadro) | 913 | 0 |
| Pares de triângulos de cotovelos, joelhos, ombros e tornozelos observados em 12 poses iguais (soma, inclui sobreposições de montagem) | 4.911 | 4.281 |
| Contatos casco/cachecol, peito e ombros em 73 verificações do módulo (inclui 7 extremos de cabeça) | ocorrências no passo anterior | 0 |

São amostras de walk, run, aim, reload e crouch. O agachamento da prova Blender reproduz os deslocamentos e ângulos definidos no controlador, não é um novo clipe. Incorporação e câmeras de prova usam o GLB final, sem desenho por cima. O modelo final soma 21.105 triângulos, dentro do orçamento de 22 mil, preserva 32 ossos e 11 animações. O dispositivo físico ainda é necessário para validar desempenho e encaixe em tempo real.

Provas: [0.3.26 com a mesma câmera](capturas/atelie-hero/antes-3q.jpg), [resultado de três quartos](capturas/atelie-hero/final-3q.jpg), [caminhada](capturas/atelie-hero/walk.jpg), [corrida](capturas/atelie-hero/run.jpg), [mira](capturas/atelie-hero/aim.jpg), [recarga](capturas/atelie-hero/reload.jpg), [agachamento](capturas/atelie-hero/crouch.jpg). Os scripts Blender e a saída em [ATELIE_POSES.json](ATELIE_POSES.json) permitem repetir a comparação.

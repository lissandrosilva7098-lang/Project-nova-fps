# NOVA FPS: perfis de empunhadura R217 (prévia)

Base: ba8701a6ef80b29fef57a0c4e04143615e38cb66. Alterações só em primeira
pessoa; sistema de munição, gatilho, mira de mundo, cena da arma, malha da
luva e terceira pessoa não são substituídos. Branch isolada, sem merge.

## Auditoria: três referências da rodada anterior

- Arena: arma e luvas saíam do quadro por cerca de 3–4 quadros nas trocas.
  O clipe mostrava a descida/subida, então isso não equivalia a ocultar um nó.
- Close lateral da Challenger: a faixa do pulso dobrava abruptamente quando a
  manga de apoio ficava quase vertical; o polegar dominante avançava acima do
  ponto de contato.
- Na retirada, a mão de apoio parecia pinçar um canto do carregador. Alguns
  quadros de inserção estavam ocultos pelo braço. Não se presume colisão
  apenas por falta de visibilidade. Esses closes não validavam a Vésper.
- A captura e as mesmas malhas foram usadas para anatomia e composição,
  não como recursos artísticos de terceiros.

## Integração e calibração

- `weapons/data/fps_grip_profile.gd`: recurso opcional com os nós de pega,
  contatos dos dedos em espaço local da arma, contatos normalizados no
  volume do Magazine, assistência de cotovelo e clipes opcionais.
- `weapons/data/weapon_definition.gd`: referencia o perfil visual. Cada ponto de
  contato tem coordenadas próprias nos perfis em `weapons/fps_grips/`.
  Challenger, Vésper e Point demonstram a seleção. Sem perfil, a arma
  continua no visual anterior, inclusive após equipar uma lâmina.
- `player/components/fps_arm_rig.gd`: preserva o mesmo nó R217 nas armas
  calibradas; reposiciona cotovelo e dedos, limita a dobra anatômica,
  mistura as fases de soltura/aderência e corrige o trajeto da mão de
  apoio somente quando a troca necessita correção.
- `weapons/viewmodel_feedback.gd`: uma única amplitude e relógio em cada
  troca entre dois perfis; durante a troca de modelo, a nova arma
  herda a posição da âncora dominante e converge até a posição própria.
- `camera/camera_rig.gd`: reaproveita respiração, corrida, salto e
  aterrissagem no viewmodel calibrado, sem alterar o alinhamento ADS.
- `tests/cases/test_fps_arms.gd` e `tools/qa_r217_weapon_profiles.gd`:
  validam seleção de uma única luva, skin real e passos do controle na
  arena, não só se o projeto abre.

## Como habilitar outra arma sem mexer no rig comum

1. Confirme os marcadores GripRight e GripLeft e o nó da peça removível.
2. Crie um recurso FpsGripProfile; informe caminhos distintos se necessário.
3. Meça marcas em espaço local do modelo e associe aos nomes dos ossos.
   No Magazine, use coordenadas de 0–1 pela caixa da própria peça; pontos
   levemente fora de 0–1 são úteis para manter a ponta fora da carcaça.
4. Atribua o recurso em WeaponDefinition e verifique os contatos ativos,
   o intervalo de soltura, a troca de volta e o enquadramento de mira.
   Tipos ainda não calibrados não devem herdar um ajuste de outra arma.

## Limites

Esta etapa não muda a malha nem atesta colisão de toda a superfície da
luva. O teste de pose dá amostragem dos ossos e marcadores. Fora da câmera
FPS, a extremidade da manga é recortada como no modelo R217 existente.
Desempenho, controles e visual ainda precisam de teste no RedMagic.

Nos perfis que pedem acompanhamento da palma, a faixa de aderência durante
a retirada e a chegada do carregador é derivada do mesmo relógio do modelo.
A mão deixa o apoio dianteiro antes, acompanha a peça, atravessa a fase vazia
sem segurar um objeto invisível e só retorna após o encaixe. A Challenger mantém
a janela específica aprovada como base; os contatos digitais continuam
configuráveis. O polegar ainda precisa de polimento na inspeção lateral.

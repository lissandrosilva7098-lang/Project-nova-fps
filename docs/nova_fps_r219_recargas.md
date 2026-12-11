# Project NOVA FPS · R219: empunhaduras e recargas

Base R218: `024d36b17b715d7502bd85cbb37ceaa8db464bd5`.
Modelos, materiais, armadura, luvas, pesos, comprimentos ósseos e controlador de
munição continuam os mesmos. A mudança é limitada à apresentação FPS das três
armas; não altera a recarga em terceira pessoa.

## Auditoria

Nos closes R218, a mão às vezes fechava pela quina do carregador e o marcador
da palma se afastava enquanto a peça descia. Os três subsistemas já liam a
mesma recarga, mas usavam janelas e curvas diferentes de alcance, retirada e
encaixe. O render ainda somava um atraso de apresentação entre a peça e a mão,
e o alcance especial da Challenger só misturava totalmente com a peça já
durante a entrada. As fotos não provavam interseção de volumes.

## Alterações

- `weapons/data/fps_reload_choreography.gd`: fase comum de render sobre o relógio
  existente, curvas suaves de pega inicial, retirada, troca, entrada, soltura e
  retorno; a trajetória interna continua mesmo quando a peça deixa de aparecer.
- `weapons/data/fps_grip_profile.gd` e `weapons/fps_grips/{challenger,vesper,point}.tres`:
  uma configuração por arma. A Challenger usa curso longo e apresentação de
  carabina; a Vésper inclina mais no eixo longitudinal e mantém a mão junto à
  célula por mais tempo; a Point tem curso curto e retorna ao apoio lateral
  da empunhadura em vez de procurar um guarda-mão.
- `weapons/weapon_model_animator.gd` e `weapons/viewmodel_feedback.gd`: o mesmo
  perfil orienta a peça e a apresentação do modelo FPS. O instante real de
  encaixe/munição do jogo, o recuo e a troca existentes ficaram intactos.
- `player/components/fps_arm_rig.gd`: IK segue o marcador da peça antes da
  retirada e durante a inserção; quando a mão retorna, a influência passa
  para o mesmo ponto do apoio original. O cotovelo segue a orientação do
  punho sem alterar o encaixe, e a última falange do polegar de apoio tem
  menor abertura para trás nos três perfis. Não foram editados keyframes
  nem substituídos modelos.
- `tools/qa_r219_reload.gd`: três recargas completas, 12 cancelamentos
  (inclusive troca no intervalo sem a peça e cancelamento pós-encaixe),
  comparação das transformações da peça com o perfil, teste da perspectiva
  em terceira pessoa e regressão de locomoção, ADS, disparo e troca.
- `.github/workflows/nova-fps-r219-reloads-preview.yml`: camada de verificação
  para APK ARM64 com instalação separada e prévia vinculada ao commit.

## Conferência

Godot 4.7.2 em desktop: 293 amostras detalhadas da recarga FPS e 780
amostras dos outros estados/cenários monitorados; 294 amostras em terceira
pessoa sem divergência na trajetória anterior da peça. A medição palma–marcador
durante o transporte visível é uma sonda do rig, não uma medição de contato da
pele nem garantia de ausência de interseções em toda a luva. A Point mantém
a maior folga residual no marcador. Recortes da manga fora da câmera não
foram editados. Não houve teste físico nem medição de desempenho no RedMagic.

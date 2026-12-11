# Project NOVA FPS R220 · recargas em nove fases

Base: R219, `fbda4a6fcfb21a63cd05fd187631632dd6a0a4dd`.
Só apresentação de primeira pessoa. Sem mudança de câmera, armadura, malha,
texturas, peças das armas, consumo de munição ou tempos de jogabilidade.

## Auditoria dos modelos

- Challenger: o GLB contém `Receiver` e `Magazine` separados; usa o carregador
  prismático já modelado e o encaixe original.
- Vésper: a cena tem `Magazine/VesperMagazine` e `Core/Slide` independentes.
  A corrediça já responde a disparos e não ganhou uma função fictícia de recarga.
  O gesto de recarga trabalha o cartucho inferior existente.
- Point: a peça `Magazine` separada no GLB é um cartucho traseiro plano. O
  gesto segue o encaixe dele, e não um carregador novo no punho.

## Coreografia

1. Início da apresentação. 2. Abandono do apoio. 3. Alcance contornando a arma,
fechamento dos dedos e pausa antes da retirada. 4. Extração pelo eixo do
encaixe, seguida de afastamento. 5. Troca com a peça fora de quadro; o rig
abre e volta a fechar os dedos. 6. Alinhamento e inserção. 7. Pressão e
pausa de assentamento; a mão continua na peça. 8. Dedos se soltam antes de
a mão retornar ao ponto de apoio. 9. Recuperação da pose.

A Challenger faz um arco mais longo; a Vésper tem menor giro da arma e
cotovelo guiado para dentro; a Point usa deslocamentos curtos junto ao
cartucho traseiro e a apresentação não desce tanto antes da retirada.
O pulso e dedos continuam sujeitos ao mesmo rig e limites. Nenhuma
peça é gerada ou adicionada.

## Arquivos

- `weapons/data/fps_reload_choreography.gd`: nove intervalos e curvas
  separadas para alcance, peça, dedos e apresentação.
- `weapons/fps_grips/{challenger,vesper,point}.tres`: tempos, direções
  e pontos intermediários diferentes por arma.
- `player/components/fps_arm_rig.gd`: palma resolvida pelo IK original,
  guia de cotovelo e abertura dos dedos no rig existente.
- `weapons/viewmodel_feedback.gd`: fases de apresentação e reação de
  assentamento sem deslocar marcadores da arma.
- `tools/qa_r220_landmarks.gd` e `.github/workflows/nova-fps-r220-phases-preview.yml`:
  verificação das fases e revisão da exportação Android de teste.

## Validação e limites

O teste de Godot 4.7.2 verifica as nove fases em cada perfil, encaixe no
evento original, recargas/cancelamentos, e a rota legada em terceira pessoa.
As pranchas comparam o mesmo tempo da R219 e R220 e o vídeo roda em velocidade
normal. Sondas da palma e do pulso não verificam colisão de toda a superfície
da luva. A anatomia e a abertura residual dos dedos ainda devem ser
julgadas nos quadros de cada arma. Sem teste físico no RedMagic.

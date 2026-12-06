# Revisão visual da primeira pessoa

Esta revisão não muda os cenários, o corpo do personagem, o dano ou a trajetória
dos projéteis. Os quatro grupos de alteração podem ser auditados separadamente:

1. **Pegada e enquadramento.** A armadura recua no quadro para dar espaço às
   mãos; costuras no dorso e trama no punho têm materiais diferentes. O encaixe
   dos dedos é por arma. Na recarga, a mão acompanha o volume do carregador
   animado e solta no trecho sem carregador. O ponto de mira continua no eixo.
2. **Arsenal.** Lúmen, Vórtice, Vésper, Relé, Pulso Zéfiro, Caldera e Meridiano
   usam acabamentos e ícones do próprio modelo. Mantêm os pontos de pegada,
   cano, mira e a troca original. A Íon Vestígio recebeu UV, normal e rugosidade
   sem aumentar o número de triângulos. Carmesim e Vestígio usam rastros de
   duração curta, desenhados somente durante o movimento.
3. **Efeitos.** Perfil âmbar nos disparos cinéticos, perfil violeta nos
   energéticos, trilhas afinadas e faíscas/poeira agrupadas. Os emissores ocultam
   as próprias malhas em repouso. As texturas e licenças foram incluídas nos
   presets Android. Resultado visual e FPS não são equivalentes; não se infere
   execução a 60 FPS no RedMagic só pelas capturas de computador.

## Conferência

```sh
python3 tools/validate_project.py
godot --headless --path . --import
godot --headless --path . --script res://tests/test_runner.gd -- --only=test_fps_arms
godot --headless --path . --script res://tests/test_runner.gd -- --only=test_nova_shot_fx
godot --headless --path . --script res://tests/test_runner.gd -- --only=test_blade_motion_ribbon
godot --headless --path . --script res://tests/test_runner.gd -- --only=test_vestigio_ion
```

Conferir no visor: palma de apoio, dedos e material em repouso; vista da manga
só ao movimentar o carregador; mira e sinalização do HUD; contraste do clarão
sem cobrir a luva; corte e avanço distintos, sem rastro durante o repouso.
As licenças das texturas estão em [ASSET_CREDITS.md](../ASSET_CREDITS.md).

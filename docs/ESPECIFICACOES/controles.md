# Controles

> Especificação viva. Estado real primeiro; plano depois. Atualize ao mudar o sistema. Estados: Planejado · Em desenvolvimento · Implementado · Testado (computador) · Pendente · Bloqueado.

## Estado
- Teclado/mouse: Testado em computador; captura no Android pela ponte `core/input/android_input_bridge.gd` (físico pendente, BUGS F1).
- Controle: tabela única `core/input/gamepad_mapping.gd` (`ACTION_BUTTONS`, `ACTION_AXES`, `UI_BUTTONS`); teclas de controle descartadas pelo motor são convertidas; físico pendente (F2).
- Toque: analógico, área de olhar, botões atuais; HUD mobile novo em desenvolvimento (A2).
- Diagnóstico: F9 / Select+Start 1 s (eventos brutos, dispositivos Android, veredito por camada).

## Mapeamento do controle
Esquerdo mover · direito câmera · RT atirar · LT mirar · A pular · X recarregar · Y interagir · B voltar · LB/RB habilidades (ainda com reserva de tiro/mira, BUGS B6) · L3 correr · R3 FPS/TPS · Start pausa · Select opções · D-pad ↑ troca de arma (Fase 3).

## Detalhes técnicos
`docs/ENTRADA.md` (citações do código do Godot 4.7 e do Android).

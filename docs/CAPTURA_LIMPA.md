# Captura limpa do Project NOVA

- No Android, abra a pausa no Bastião ou durante uma missão e toque em **Capturar sem HUD**. No teclado, pressione **F12**.
- A imagem PNG vem diretamente do viewport do jogo, sem incluir a camada de captura do sistema, HUD, botões, mapa, diagnóstico ou menus. A pausa e a visibilidade anterior retornam após o frame.
- No Android 10 ou superior, o jogo tenta publicar só a imagem recém-criada no álbum **Project NOVA** da Galeria, via MediaStore (sem pedir acesso à biblioteca). A imagem fica pendente até gravar e conferir o tamanho.
- Se a Galeria estiver indisponível ou no desktop, o PNG fica em `user://Capturas` (armazenamento do próprio jogo). O aviso diz onde foi salvo; o fallback privado do Android não é o álbum público.
- Comparar esse PNG com um print do Android ajuda a separar o que foi renderizado no jogo do que foi acrescentado pela composição do sistema. A captura não altera a intensidade da luz ou os ajustes gráficos do jogo.

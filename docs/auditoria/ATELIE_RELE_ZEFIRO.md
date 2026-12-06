# Oficina NOVA: Relé A3 e Pulso Zéfiro

Modelagem original no Blender 4.3, sem recursos copiados de armas reais ou de outros jogos. As duas armas fictícias do jogo mantêm todas as definições de dano, munição, tempo de recarga e som. Pontos Muzzle, SightAnchor, GripRight e GripLeft continuam nas coordenadas anteriores.

- **Relé A3:** corpo arredondado com seis mudanças de seção, radiador de aletas fresadas, bocal de dupla borda fisicamente vazado, janela lateral com relé óptico, inserts de bronze e placas inclinadas de ardósia.
- **Pulso Zéfiro:** carenagem mais fina em cerâmica, aberturas em volta do condensador, trilho óptico vazado, apoio traseiro vazado, duplo retentor frontal, apoios diagonais e parafusos rebaixados. Os detalhes de cátodo, garganta, sensores e marcas de ferramenta têm profundidade, não são decalques.
- Em ambos, uma célula desenhada no Blender fica num GLB separado sob o nó `Magazine`, consumido pela animação de recarga já existente. A carenagem é um objeto multissuperfície com a projeção e o acabamento do jogo, sem um nó 3D por parafuso.
- Orçamento de geometria de primeira pessoa: Relé 13.368 + 1.536 triângulos; Zéfiro 13.424 + 1.504, antes de efeitos. O código de exportação determinístico fica em `tools/blender/model_rele_zephyr.py`. O APK e a aparência no aparelho continuam sujeitos à validação da versão Android.

[Comparativo renderizado no Blender, mesma câmera e luz](../capturas/atelie/rele_zefiro_antes_depois.jpg): Relé em cima, Zéfiro embaixo; antigo à esquerda e novo à direita. A imagem é uma prévia geométrica de estúdio, não captura do APK. A leitura final do relevo/tintas no aparelho passa pelos materiais do Godot.

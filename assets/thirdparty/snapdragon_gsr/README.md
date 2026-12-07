# Snapdragon Game Super Resolution 1 (SGSR 1)

O filtro em `core/rendering/snapdragon_gsr.gdshader` adapta a configuração
RGB do [shader espacial oficial](https://github.com/SnapdragonGameStudios/snapdragon-gsr/blob/main/sgsr/v1/include/glsl/sgsr1_shader_mobile.frag)
(blob Git `7074999ee7cba4989fb807b805c104620166e991`, © 2025 Qualcomm
Innovation Center, Inc.). Licença [BSD-3-Clause](LICENSE.txt), reproduzida no
APK. Não é um endosso da Qualcomm, nem AMD FidelityFX, nem reflexos SSR.

Em **Configurações → Gráficos → Upscaling → Snapdragon GSR 1 · Fidelidade**,
o mundo 3D é renderizado em uma textura menor. O filtro espacial resolve o
quadro na resolução da janela. O HUD continua na resolução original. Em
escala interna efetiva de 100%, o filtro é ignorado: não há upscaling a fazer.
Para experimentar, use 75–85% e compare com Bilinear.

A porta mantém pesos e limiar do shader oficial. O agrupamento de texels foi
adaptado à linguagem SHADER do Godot e evita `textureGather` no backend de
compatibilidade. Ela não depende de uma API de driver proprietária. O
processamento tem custo: não implica aumento garantido de FPS ou autonomia;
compare no dispositivo de destino.

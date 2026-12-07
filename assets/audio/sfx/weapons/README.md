# Paletas de áudio do arsenal NOVA

Cada arma toca a própria paleta, inclusive golpes, impacto contra inimigo/superfície e saque das duas lâminas. Nas armas de fogo há gravações/efeitos alternativos por disparo, sons de extrair/encaixar/fechar o carregador, saque e gatilho vazio. Os impactos gerais e a Nêmesis Vórtice original permanecem onde já funcionavam.

| Arma | Timbre do disparo/ataque |
|---|---|
| Lúmen P4 | Pistola com estalo curto, sem descarga eletrônica |
| Relé A3 | Estampido de carabina com cauda acústica de campo |
| Vésper S9 | Estalos compactos de submetralhadora com cauda mais curta |
| Meridiano R7 | Estampido de rifle de precisão e a cauda mais longa |
| Caldeira M6 | Disparo grave de arma pesada, com cauda controlada para rajadas |
| Pulso Zéfiro | Pulso original mais uma descarga elétrica breve |
| Vórtice Nêmesis | Sons originais próprios preservados, incluindo a camada de energia |
| Katana Carmesim | Varredura mais longa, com aço perceptível no impacto |
| Adaga Íon Vestígio | Golpe curto eletrificado, com impacto separado |

## Fontes e licença

- Kenney, [Interface Sounds](https://kenney.nl/assets/interface-sounds) ([página do autor no OpenGameArt](https://opengameart.org/content/interface-sounds), [ZIP obtido por lá](https://opengameart.org/sites/default/files/kenney_interfaceSounds.zip)): CC0 1.0. SHA-256 ZIP: `f2193d072726d6758a5f7871b2dcc54dcce0d5c35c6f0a62f92549b327c81232`.
- Kenney, [Sci-Fi Sounds](https://kenney.nl/assets/sci-fi-sounds) ([página do autor no OpenGameArt](https://opengameart.org/content/sci-fi-sounds), [ZIP obtido por lá](https://opengameart.org/sites/default/files/sci-fi_sounds.zip)): CC0 1.0. SHA-256 ZIP: `119340f351a5098ad814f78719438c0da355a9ce8a4c8a3af6a8d48aa3d49e04`.
- Ben Jaszczak, Brian Nelson, Kevin Heras e Matthew Nanney, [The Free Firearm Sound Library](https://opengameart.org/content/the-free-firearm-sound-library): CC0 1.0. Os cinco disparos balísticos usam 15 tomadas WAV do pacote original, sem sintetizador ou sons de interface na mistura. O SHA-256 do pacote e a licença estão em [Ordnance](../../ordnance/README.md). A [receita balística](../../../../tools/audio/prepare_ballistic_fire.py) registra as tomadas, recorte e equalização. Execute `python3 tools/audio/prepare_ballistic_fire.py /pasta/do/pacote-extraído` para regenerá-los; as tomadas de energia e recarga usam a receita abaixo.
- Sons originais do NOVA para Pulso Zéfiro e katana, combinados com as fontes acima. Os sons preexistentes da Nêmesis permanecem inalterados.

As licenças originais do Kenney acompanham os efeitos: [Interface Sounds](licenses/Kenney-interface-sounds.txt) e [Sci-Fi Sounds](licenses/Kenney-sci-fi-sounds.txt). O jogo distribui os 62 efeitos curtos usados, mixados para Ogg Vorbis mono a 32 kHz. A [receita](../../../../tools/audio/prepare_weapon_personalities.py) registra as amostras individuais, as camadas e os tempos. Para refazer, extraia os dois ZIPs em subpastas `interface-sounds` e `sci-fi-sounds` de uma pasta de trabalho e execute `python3 tools/audio/prepare_weapon_personalities.py /caminho/da/pasta` com FFmpeg e NumPy disponíveis.

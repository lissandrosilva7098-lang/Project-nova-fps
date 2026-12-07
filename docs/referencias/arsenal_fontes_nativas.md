# Auditoria do arsenal e mapas nativos — 0.3.46

## Modelos de jogo

O catálogo tem 22 armas com modelos próprios e uso no jogo (15 verificadas anteriormente e sete novos modelos Quaternius). Um GLB de
carregador, um trilho, um acabamento ou uma versão de estúdio não é contado
como arma separada.

- **Kit inicial:** Challenger, Pulso Zéfiro e Vórtice Nêmesis. A Challenger
  continua sendo a primária inicial.
- **Brann-7 e/ou Síntese:** Lúmen, Vésper, Relé, Meridiano, Caldera, Point,
  HitPoints, Codreanu, Katana Carmesim, Fio Boreal e Íon Vestígio, segundo
  os estoques e as receitas já existentes.
- **Assalto Zênite:** Glaive Eclipse. O mesmo prêmio e modelo artesanal de
  duas peças do NOVA agora podem ser equipados e usados nos golpes, em
  primeira ou terceira pessoa. A inspeção não concede posse, e a arma
  não ganhou um disparo fictício. O ícone é um render do próprio modelo.

## A1MERCet nativo 4K — CC0 1.0

Os arquivos originais dos quatro modelos foram recuperados pela opção
gratuita do autor. Cada imagem de cor, normal, rugosidade e metalicidade
vem diretamente dos bytes JPEG compactados no Blender original. São
**16 imagens 4096 × 4096 sem redimensionamento, recompressão do JPEG ou
aumento artificial de resolução**. O Godot importa essas imagens como
texturas com mipmaps, filtro anisotrópico e compressão de VRAM de alta
qualidade. O arquivo de estúdio não é incluído no jogo.

| Modelo | Arquivo-fonte, licença CC0 | SHA-256 do Blender original |
|---|---|---|
| Challenger | [Página do autor](https://a1mercet.itch.io/sci-fi-challenger) | `b67f7d207801c4ba0e968d740c3fc21de545f272dc912636e8d3845d2789dffd` |
| HitPoints | [Página do autor](https://a1mercet.itch.io/sci-fi-weapon-hitpoints) | `080d6142f8e79c54abf44f46bb0d1f3af4d0f9624b38ca3a1b87284656114b0b` |
| Point | [Página do autor](https://a1mercet.itch.io/sci-fi-weapon-point) | `10a311d2dd5a3e29fd7f557892f503f9110c2b33cd0502fc9341d9c08bf15dab` |
| Codreanu | [Página do autor](https://a1mercet.itch.io/sci-fi-weapon-codreanu) | `1559cab6911a7a9dfb9322971da30b77589caa19b7cca1fb784709f5c77ec2f5` |

Os `*_surface.tres` na pasta `assets/models/weapons/a1mercet/native_4k`
substituem apenas o material de pintura texturizado de cada GLB. Os
inserts emissivos, UVs, receptores, carregadores, poses e pontos de mira
permanecem os mesmos. Também não há uma segunda cópia 3D para o Codreanu
usado pelos inimigos de Marte.

## Outros modelos baixados

- **Fio Boreal / Mint CC0:** as três imagens de cor, ORM e normal, de
  2048 × 2048, já correspondem byte a byte às da
  [publicação original](https://mint.gg/free-3d-models/sci-fi-energy-sword).
  A emissão extra do NOVA também é 2048 × 2048. Não há versão 4K publicada
  nesse download, então mantivemos a resolução nativa.
- **Katana Carmesim / Dari CC BY 4.0:** a adaptação do jogo continua
  incluída, com a geometria licenciada e os materiais de aço e tecido
  refeitos para o NOVA. Não se afirma que os mapas estilizados atuais
  são os mapas originais em maior resolução; o arquivo integral do
  distribuidor não foi recuperado nesta revisão.
- **[Packs de OBUR Games](https://sketchfab.com/OburGames):** não encontramos
  os arquivos originais/ZIPs desse autor na árvore do projeto ou no
  acervo de trabalho disponível. Os packs verificados estão listados
  com CC Attribution; a API oficial exige autenticação para baixar o
  arquivo original. Não foram incluídas réplicas ou malhas do visualizador
  como se fossem os arquivos do pack.


## Alternativa liberada — pack Quaternius CC0

Em vez de usar réplicas dos packs bloqueados, foram adicionadas as sete
armas reais do [Sci-Fi Gun Pack](https://quaternius.com/packs/scifigun.html).
Elas ficam no estoque normal de Brann‑7: Arco Q‑9, Siroco Q‑12, Rubra Q‑24,
Pulsar Q‑32, Vigília Q‑40, Vértice Q‑60 e Índice Q‑77. O pack de 2018 usa
malhas e paletas por face, sem mapas fotográficos nativos; os renders
do Arsenal vêm desses modelos reais. As fontes e os hashes de cada
Blender estão na [procedência do pack](../../assets/thirdparty/quaternius_scifi_guns/README.md).

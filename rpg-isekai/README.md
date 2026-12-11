# RPG Isekai — Primeira Aventura (Godot 4.7)

RPG de ação em terceira pessoa: você desperta nível 1 e desarmado numa floresta,
encontra um baú, enfrenta um slime, percebe sinais de goblins perigosos, segue a
estrada até a Cidade de Lúmina, conhece moradores, entra para a Guilda, escolhe
uma classe, conclui a primeira missão, compra uma melhoria e salva o progresso.

## Rodada 490: layout do anel entre os circulos

- Quintal na frente das 16 casas/instalacoes do anel (calcada de pedra, lanterna e canteiro ao lado da porta, sem bloquear entrada) + 8 jardins de bolso nos vazios entre os predios (gramado, cerejeira/pinheiro, flores, banco, lanterna), por todo o arredor entre circulo interno e segunda muralha, sem amontoar. Missoes variadas nao foram aprofundadas nesta rodada (etapa posterior, como pedido).
- **Testes: 2.640 verificacoes, 0 falhas** (`tests-490.log`). Captura 490 conferida (ceu azul vibrante com nuvens brancas; anel ainda esparso a leste e base do preview plana).

## Rodadas 487-489: segunda muralha + anel de casas/servicos

- Segunda muralha raio 124 na ponta da estrada do castelo, em volta de tudo; entre circulo interno (68) e segunda muralha, 16 casas/instalacoes espacadas por todo o arredor (min >=24m), entráveis com servico basico, rua anelar e caminhos as portas. Castelo gigante com alas claras.
- Historia principal por eventos fora da guilda (sem patente); guilda = contratos secundarios. Base de missoes variadas por casa/instalacao com recompensa/save (aprofundar depois).
- **Testes: 2.638 verificacoes, 0 falhas** (`tests-489.log`). Captura 488 conferida.

## Rodada 486: circulo aberto

- Removida muralha interna raio 42 que duplicava anel e apertava praca/jardim; caminho circular de jardim aberto (32 itens), sem colisao. Dentro do circulo: castelo gigante, jardim frente/lados/tras, praca e fonte; casas/instalacoes/guilda fora (raio min >68). Portas livres.
- **Testes: 2.621 verificacoes, 0 falhas** (`tests-486.log`). Captura 486 aerea base completa conferida (casas fora; arcos/rua anelar ainda leem densos, castelo azul-cinza, ceu sem nuvens no angulo alto).

## Rodadas 483-485: pedra legivel + layout circulo + jardim do castelo

- 483: pedra creme em escala legivel (UV 6->2.2, normal contido,
  anisotropia), azul dos telhados contido, parterres formais na
  avenida norte. Testes 2.614/0.
- 484 LAYOUT (correcao Lissandro): dentro do circulo (muralha
  raio 68) so castelo gigante, jardim, praca e fonte. Casas,
  mercado, igreja, quartel e instalacoes decorativas em anel
  externo (raio min 88); nucleo funcional (guilda, ferraria,
  loja, estalagem, casas dos moradores, NPCs, portas, objetivos)
  deslocado inteiro p/ fora, a leste do portao (centro 104,-449),
  preservando posicoes relativas, interiores e save.
- 485: jardim/quintal ao redor de TODO o castelo — frente,
  laterais e tras: gramados 4K, cerejeiras/pinheiros, canteiros,
  bancos e lanternas (44 itens). Portas livres (9).
- **Testes: 2.619 verificacoes, 0 falhas** (`tests-485.log`).
- Captura 485 aerea base completa conferida: praca/fonte/jardim
  dentro, casas fora; ceu sem nuvens neste angulo alto, castelo
  KayKit azul-cinza, estilizado nao AAA.

## Rodadas 480-481: extensoes acabadas + capital espacosa

- 480: meio-fio pedra creme 4K, lanternas e canteiros nas
  extensoes sul/leste/oeste (42 itens), fora da pista/portas.
- 481 proporcao referencia espacosa: fonte->castelo 56->84 m
  (castelo recuado, avenida norte estendida), avenidas 18 m
  nos dois eixos, jardins amplos nos quadrantes entre ruas
  (gramado 4K/canteiros/bancos, 16 itens), muralha externa
  raio 68. Portas livres (9), gameplay/save intactos.
- **Testes: 2.610 verificacoes, 0 falhas** (`tests-481.log`).
- Capturas 480/481 base completa conferidas. Honesto: miolo
  do distrito ainda denso vs referencia; estilizado nao AAA.

## Rodada 479: dimensoes ruas ponta a ponta (capital)

- Medido: muralha externa diam. 136 m, praca raio 24, castelo
  72 m, avenidas 14 m x 136 m — ruas curtas/estreitas na
  proporcao das referencias. Ampliado: avenidas 18 m (16 L-O),
  ponta a ponta 224 m L-O e 186 m castelo->ponta sul, praca
  raio 30 (diam. 60), fileiras de pinheiros nas extensoes e
  pilares de ponta com telhado azul. Portas livres (9),
  gameplay/save intactos.
- **Testes: 2.605 verificacoes, 0 falhas** (`tests-479.log`).
- Captura 479 aerea base completa mostrando as extensoes.

## Rodada 478: paleta das referencias (capital)

- Pedra da capital: a textura PavingStones153 e amarela na
  origem e lia arenosa; tint neutro agora e corrigido p/ pedra
  CREME clara das referencias (mosaico colorido intacto).
- Castelo KayKit: tint agora pega no shader kaykit_detail
  (uniform tint + _tint_model_recursive em ShaderMaterial) —
  pedra clara quente em vez de cinza escuro.
- Telhados azuis vivos (conicos + atlas KayKit): realce p/
  azul real das referencias, sem marinho. Portas livres (9).
- **Testes: 2.602 verificacoes, 0 falhas** (`tests-478.log`).
- Captura 478 base completa, azul vibrante com nuvens brancas.

## Rodadas 476-477: estandartes + referencias novas (capital)

- 476: 16 estandartes/escudos imperiais na face interna da
  muralha externa, fora de portoes/portas. Captura 476.
- 477 referencias (sem copiar logo/design): muralhas/torres/
  portoes da capital em pedra clara 4K (sai o tijolo vermelho),
  fonte com borda OCTOGONAL de pedra clara + friso dourado na
  praca circular, 2 torres frontais claras de telhado conico
  azul com janelas douradas acesas, pinheiros + cerejeiras rosa
  na avenida sul. Portas livres (9).
- **Testes: 2.600 verificacoes, 0 falhas** (`tests-477.log`).
- Captura 477 aerea base completa, azul vibrante com nuvens
  brancas. Honesto: castelo KayKit segue cinza (tint nao pega
  no shader do modelo), pedra le arenosa, fonte octogonal
  pequena no enquadramento aereo.

## Rodada 475: pergolados imperiais com rosas (capital)

- 8 pergolados na rua anelar diagonal (fora de avenidas/portas):
  madeira texturizada, arco de rosas CC0 ja creditado, flores,
  banco, lanterna; colisao so nos postes. Portas livres (9).
- **Testes: 2.596 verificacoes, 0 falhas** (`tests-475.log`).
- Captura 475 preview isolado base completa, azul vibrante com
  nuvens brancas; torres dominam o enquadramento.

## Rodadas 473-474: pavilhoes + ciclo completo do ceu sem salto

- **473 capital**: 4 pavilhoes de jardim imperiais nos quadrantes
  (pedra/tijolo 4K, colunas madeira, telhado conico azul, bancos,
  flores, lanterna; portas livres). Captura 473.
- **474 ceu slowmotion**: um unico ceu DaySky o dia todo, sem
  trocar env.sky. Paleta horaria smoothstep (sky_cycle_palette)
  dirige fundo em gradiente, nuvens DaySky tingindo junto, nevoa,
  ambiente e cor/energia do sol/sombras: tarde -> por do sol
  laranja/rosa -> noite azul-escura com estrelas -> amanhecer ->
  dia azul vibrante aprovado #2f8dca. Atmosfera aplicada a cada
  frame. Capturas 474 tarde/noite/amanhecer, mesma vista capital.
- **Testes: 2.594 verificacoes, 0 falhas** (`tests-474.log`).

## Rodada 471: ceu azul vibrante da referencia solida (urgente)

- Referencia solida do Lissandro amostrada: dominante #2f8dca
  (47,141,202). Ceu inteiro nesse azul vibrante como camada sobre
  as nuvens (autorizado por ele), sem marinho/teal. Causa do
  marinho: valor linear renderizava direto no Compatibility
  (7,85,170); corrigido p/ sRGB amostrado. Captura 471 conferida
  pixel a pixel: ceu (50,143,204) ~ referencia. Nevoa no tom.

## Rodada 470: canais da avenida sul (foco capital)

- Canais ornamentais de agua nas laterais da avenida sul (16 itens:
  12 trechos com bordas de pedra 4K + 4 pontinhas de madeira), fora
  da pista e das portas (9 acessos livres). DaySky corrigido (469)
  mantido. Testes: 2.582/0 (`tests-470.log`). Captura 470.

## Rodadas 468-469: braseiros da praca + correcao do ceu

- **468**: 8 braseiros imperiais acesos ao redor da praca cerimonial
  (pedra 4K, chama emissiva, luz quente, portas livres).
- **469 correcao ceu**: azul da referencia do Lissandro (#0071b3 /
  #0e84c4 / #3791cf) so no fundo do DaySky, mascara forte de
  dominancia azul; nuvens pixel a pixel intactas. Comparacao
  antes/depois mesma vista nas capturas 469. Testes: 2.580/0.

## Rodadas 466-467: praca cerimonial + DaySky azul vivo

- **466 praca cerimonial**: mosaico imperial concentrico (3 aneis
  ouro/azure + 8 raios planos sobre o calcamento, sem bloquear
  passagem) e 4 obeliscos de tijolo/pedra 4K com faixa dourada e
  telhadinho azul nos quadrantes da praca, longe das portas
  (9 acessos livres, auditoria verde).
- **467 DaySky azul vivo/ciano** (referencia do Lissandro): mesmo
  panorama DaySkyHDRI054A, shader `daysky_vivid.gdshader` tinge so
  o azul entre as nuvens no tom azure/ciano vivo; forma, posicao e
  nuvens brancas preservadas (mascara por brilho/saturacao).
  Nevoa diurna no mesmo tom. Noite/por do sol segue ceu anime.
- **Testes**: **2.578 verificacoes, 0 falhas** (`tests-467.log`).
  Captura **467** praca/fonte/castelo com ceu azul vivo, base
  completa 1920x1080 (preview isolado helper real). Honesto:
  nuvens do DaySky nesta direcao sao finas/acinzentadas, nao os
  cumulus brancos fofos da referencia — nao foram alteradas.

## Rodada 465: arcos triunfais imperiais na capital

- **3 arcos triunfais** sobre as avenidas sul/leste/oeste: pilares de
  tijolo 4K nas laterais (fora da pista, vao livre no meio), viga e
  friso de pedra 4K, telhadinhos azuis, leoes freegameassets CC0 ja
  creditados e letreiro LUMINA dos dois lados. Colisao so nos pilares;
  portas seguem livres (9 acessos). DaySky padrao de dia;
  gameplay/save nao movidos; fora da capital nao mexido.
- **Testes**: **2.575 verificacoes, 0 falhas** (`tests-465.log`).
  Captura **465** terrea praca->arco sul, base completa 1920x1080
  (preview isolado com helper real; arco em contraluz le escuro).

## Rodada 464: rua anelar, bandeirolas, pocos e mais vida na capital

- **Rua anelar pavimentada** (raio 54, 28 segmentos paving 4K) ligando
  os distritos entre muralha interna e externa, pulando os eixos das
  avenidas; **8 floreiras de pedra** texturizadas com flores na borda.
- **4 pocos de pedra** com telhadinho de telha azul e agua nos
  quadrantes, com colisao, longe das portas e das casas do anel.
- **6 varais de bandeirolas imperiais** (azul/ouro/vermelho/branco)
  atravessando as avenidas a 6-7 m, sem bloquear passagem.
- **+6 NPCs de vida** (ronda x2, mensageiro, padeira, jardineiro,
  musico; total 18 na capital). Portas seguem livres (9 acessos).
  DaySky padrao de dia; gameplay/save nao movidos; fora da capital
  nao mexido.
- **Testes**: **2.573 verificacoes, 0 falhas** (`tests-464.log`).
  Captura **464** capital aerea base completa 1920x1080 (preview
  isolado com helper real).

## Rodadas 461-463: capital densa, fonte jorrando, interiores ricos

- **461 foco total capital**: mercado vivo (barracas/carrinhos/caixas),
  ruas ramificadas com lanternas/bancos/canteiros, jardins internos e
  12 NPCs de vida (mercado/praca/portoes); auditoria de portas: casa
  nao bloqueia entrada de outra (9 acessos livres).
- **462 fonte jorra de verdade**: 16 jatos de particulas em arco com
  gravidade + jato central + respingo/espuma (antes cilindro estatico).
- **463 interiores/instalacoes ricos**: guilda, ferraria, loja,
  estalagem e 5 casas da cidade ganharam 62 pecas de mobilia real ja
  baixada/creditada (KayKit Dungeon + Quaternius Fantasy Props/
  Furniture, CC0: estandartes, tochas, estantes, mesas/cadeiras,
  poltronas, bancada, suporte de armas, boneco de treino, pocoes,
  candelabros) ja texturizadas na entrada, sem bloquear portas/saidas;
  +6 NPCs de vida dentro (mesas da guilda/estalagem, aprendiz, cliente)
  e 5 distritos sinalizados com placa+estandarte (Mercado, Igreja,
  Quartel Imperial, Residencial, Jardins Imperiais). DaySky segue ceu
  padrao de dia. Gameplay/save/interagiveis nao movidos.
- **Testes**: **2.567 verificacoes, 0 falhas** (`tests-463.log`).
  Captura **463** interior da guilda 1920x1080 base completa do salao
  (preview isolado, rotulos ocultos so na foto).
- **Honesto**: interior estilizado, nao AAA; paredes leem tijolo pelo
  detalhe 4K, mesas KayKit grandes com pratos/garrafas do proprio
  modelo, Lina atras do balcao aparece pouco; FPS/RedMagic nao
  medidos; APK bloqueado; fora da capital nao foi mexido nesta rodada.

## Rodadas 457–460: DaySky padrão, capital ampliada, jardins e Synty

- **457 DaySky**: as nuvens "voltaram ao normal" nas 455/456 porque aqueles
  previews forçavam o céu anime para testar as cumulus; no jogo, as nuvens
  3D de esfera ainda apareciam por cima do HDRI. Agora o **DaySky é o céu
  padrão de dia** e nuvens 3D/Sky3D ficam ocultas com ele ativo (sistema
  preservado; noite/pôr do sol segue céu anime).
- **458/459 Capital ampliada** (escala do vídeo, sem copiar design): castelo
  72 m dominante, praça raio 24 m com fonte maior, avenidas de 14 m,
  muralha externa raio 68 m com muitas torres de telhado azul, segundo anel
  de casas, jardins maiores. Capturas com **base completa** (chão de grama
  4K, jardins, árvores, densidade) — preview pelado não é apresentação.
- **Jardins**: cerejeiras reais e arcos de rosas baixados sem login
  (3DAssets.dev, CC0, creditados; convertidos via Blender pois o GLB
  original usa WebP/quantização que o Godot não importa), flores/arbustos
  Quaternius e estátuas/fonte/banco/cerca freegameassets já baixados.
- **460 Synty**: 23 pacotes grátis baixados; integrados Starter/Pride
  Weapons (Godot) e Bow/Crossbow + SIMPLE FX convertidos, na capital.
  SIMPLE Sky de reserva; Sidekick Unreal não viável; licença Synty
  creditada, sem redistribuir arquivos soltos.
- **Ordem de foco (Lissandro, 2026-12-10)**: foco total na capital primeiro,
  tudo a partir dela; só depois fora dela — áreas florestais, divisas de
  regiões e monstros.
- **Testes**: **2.557 verificações, 0 falhas** (`tests-460.log`).
- **Honesto**: DaySky é nublado azul-cinza (céu da 458/459 mostra isso);
  cerejeira baixada é modelo simples (2,3k tris) tingido de rosa; capital
  ainda estilizada, não AAA; capturas são previews isolados com base
  completa (in-world estoura a RAM aqui); FPS/RedMagic não medidos;
  APK bloqueado.

## Rodadas 455–456: cumulus em torre + picos/rochas irregulares

- **455**: aglomerados cumulus em torre (base plana, coroa central) com shader v2 de deslocamento/erosão por tufo; picos distantes em anéis ruidosos com pedra 4K + capa de neve 4K irregular; rochas de prop facetadas com Rock058 4K — substituindo cone e esfera lisos.
- **456** (revisão do relatório das 06:45): ruído dos picos reforçado, malha 26×8 e tufos cumulus menos fundidos; captura em luz de dia com as cores reais do mundo.
- **Testes**: **2.542 verificações, 0 falhas** (`tests-455.log`/`tests-456.log`).
- **Honesto**: nas capturas 455/456 a neve irregular e as rochas facetadas melhoraram, mas os picos ainda leem como cones escuros e as nuvens seguem fileira de esferas — longe das referências de nuvens reais. Próximo: técnica nova de nuvens (cartões volumétricos/malhas texturizadas licenciadas) e crista de pico mais marcada. FPS/RedMagic não medidos; APK bloqueado; Synty aguarda login.

## Cumulus em torre + props irregulares (455)

- **Nuvens**: shader `cumulus_puff.gdshader` v2 — ruído 3D desloca os
  vértices (silhueta de couve-flor, sem esfera perfeita), borda dissolve
  com erosão por ruído, interior com densidade variável, topo quente
  contido e base azulada/malva. Aglomerados em **torre** (`_cumulus_cluster`):
  base larga alinhada, meio volumoso, coroa só no centro — nada de
  fileira de esferas, disco ou nuvem fofa. Céu anime: domain warp nas
  cumulus + cirrus finos; saturação cinematográfica 0,94 mantida.
- **Props procedurais mais fracos**: cones lisos de montanha (fundo +
  Picos Gelados) viraram **picos irregulares facetados** com pedra 4K +
  normal e capa de neve 4K seguindo o ruído; esferas-pedra (floresta/
  cidade, Picos, costa, caverna) viraram **rochas facetadas deslocadas**
  com Rock058 4K — já texturizadas na entrada (regra permanente).
- **Testes**: **2.542 verificações, 0 falhas** (`tests-455.log`, +6 checks).
- **Captura 455** 1920×1080 preview isolado com os helpers reais do jogo,
  conferida visualmente; in-world segue estourando a RAM aqui. Honesto:
  nuvem ainda é aglomerado de lobos estilizados (não cumulus pintada/
  volumétrica real) e pico isolado ainda lê cônico de longe; FPS/
  RedMagic não medidos; APK bloqueado; Synty aguarda login.

## Auditoria mundial de texturas (454): nada liso fora da capital

Regra permanente do Lissandro aplicada no sistema, não peça a peça:
construção já entra texturizada em alta qualidade.

- **Procedural**: primitivas grandes de construção/prop (`add_box`/
  `add_cyl`/`add_sphere` ≥1,1 m — paredes, torres, tendas, pontes,
  móveis, pilares das 46 regiões, interiores, bases, POIs) nascem com
  detalhe **4K triplanar** (`assets/buildings/model_detail.gdshader`,
  ambientCG CC0 já creditado: tijolo/tábuas/pedra/grama por cor).
  Peça pequena (personagem/equipamento), emissiva (janela/magia) e
  transparente seguem chapadas de propósito.
- **Modelos chapados fora da capital**: Kenney Fantasy/Castle/Props/
  Graveyard e KayKit Dungeon (barracas, carroça, portão, tenda, cerca,
  barris, caixas, pilares, móveis) recebem o mesmo detalhe 4K
  preservando atlas/cor de cada superfície.
- **Contagem na suíte**: 9.519 instâncias procedurais texturizadas +
  536 superfícies de modelo. Gameplay/save intactos (só material).
- **Testes**: **2.536 verificações, 0 falhas** (`tests-454.log`).
- **Captura 454** 1920×1080 = preview isolado conferido (casa/torre/
  muralha de tijolo, praça de pedra, ponte/carroça/barraca de madeira);
  in-world segue estourando a RAM aqui. Honesto: forma continua
  estilizada/low-poly em vários props — textura não vira AAA; FPS/
  RedMagic não medidos; APK bloqueado; Synty aguarda login.

## Rodada visual longa — etapa 1 (447): grama, cumulus, grading cinematográfico

Base de qualidade: vídeo de referência enviado pelo Lissandro (sem copiar
design/logo). **Saturação cinematográfica, não estourada**: grading global
saturação 1,12 → **0,94**, contraste 1,06; azul do céu suavizado; névoa
não lava mais o céu (`fog_sky_affect` 0,35).

- **Grama em lâminas** (shader global): gradiente raiz escura → ponta
  quente contida, variação de matiz por instância, rajadas de vento
  viajando pelo campo; fim do verde neon chapado.
- **Nuvens cumulus** (shader original `cumulus_puff.gdshader`): borda
  suave por fresnel, topo creme-rosado e base malva/azulada em sombra —
  aplicado às nuvens 3D do mundo e aos aglomerados do Campo Odyron.
  Céu: nuvens do pôr do sol com base malva e topo creme-rosado.
- **Água**: reflexo do céu quente por fresnel + ondas em duas direções.
- **Campo Odyron** (região de destaque): 7 colinas suaves de relevo,
  caminho de terra curvo, lagoa refletindo, 14.000 tufos de grama,
  arbustos/flores/rochas/cerca (densidade), 14 aglomerados cumulus.
- **Testes**: **2.512 verificações, 0 falhas** (`tests-447.log`).
- **Captura 447** 1920×1080 = preview isolado conferido visualmente
  (in-world segue estourando a RAM aqui). Honesto: ainda longe da
  referência — nuvens ainda leem como aglomerado de esferas, pinheiros
  estilizados, sem textura pintada à mão. Próximas etapas: espalhar
  grama/relevo/densidade pelo mundo, sombras/água em mais regiões.

## Pack Sketchfab integrado — 62/65 (rodada 440–444)

**62 dos 65 modelos** Sketchfab estão em `assets/models/sketchfab/`
(3,0 GB com texturas extraídas; malhas sem simplificação, texturas com
compressão VRAM padrão Android) e creditados em `ASSET_CREDITS.md`
(CC BY = atribuição; CC BY-SA = derivados sob a mesma licença; CC0 livre).
Fora por ora, por decisão do Lissandro: cavalo, adaga medieval e bosque
de pinheiros.

- **Criaturas nos spawns** (`_sketchfab_swap`): goblin, slime, esqueleto e
  Ogro das Profundezas usam o modelo Sketchfab; fallback anterior se o
  arquivo faltar. Maioria dos GLBs é estática (sem animações): movimento
  continua por código; exceções com animação incluem urso (14), troll (12),
  ogro e slime (1 cada).
- **Mundo/equipamentos/personagens**: 56 locais com streaming preguiçoso
  (carrega <55 u, teto de 3 simultâneos, descarrega >85 u e libera o
  cache — anti-OOM): demônios, cavaleiros góticos, baú-mímico, urso,
  cervo, troll, guerreiro ancestral, necromante, cavaleiro esquecido,
  Aelthira, magos, armas/escudo/armaduras em mostruário, tavernas/
  estalagem/interior modular, árvores CC0, baús (incl. rúnico), barril,
  carroça, props, jaula, grades e pilares de ruína.
- **Só na biblioteca**: vila modular (10.339 malhas — instanciar estouraria
  o orçamento de draw calls; fica registrada sem local no mundo).
- **Testes**: suíte completa **2.500 verificações, 0 falhas**
  (`hidden_files/tests-440.log`), incluindo 62/65 com arquivo, 56 locais,
  teto de streaming e swaps de goblin/slime/esqueleto.
- **Capturas 440–444** em 1920×1080 são **previews isolados**
  (`tools/preview_sketchfab.gd`): a captura in-world estourou a RAM deste
  ambiente repetidas vezes (mundo inteiro + MSAA 8x em llvmpipe, OOM em
  `_ready`), mesmo uma por vez. Conferido visualmente: o "goblin" baixado
  é um humanoide bandido e o "slime" é um cubo verde — é o conteúdo real
  dos arquivos; cavaleiro gótico, escudo/espada, interior de taverna e
  urso renderizam bem.
- Dragão Ancestral segue o Wrath of the Dragon (Fabian Orrego, CC BY,
  ~24,6 m, estático com balanço por código).

## Como rodar

Com o Godot 4.7:

```sh
~/workspace/godot/Godot_v4.7-stable_linux.x86_64 --path ~/workspace/rpg-isekai-godot
```

Ou abra a pasta do projeto no editor do Godot e aperte Play (cena principal: `main.tscn`).


Biblioteca integrada e mundo denso: props da Medieval Village/Fantasy
Props (Quaternius CC0) na cidade, vila e Guilda; NPCs com outfits
Quaternius; armas reais KayKit Fantasy Weapons Bits nas 60 peças (e nas
miniaturas do inventário); Masmorra com dungeon modular Quaternius +
KayKit Dungeon e inimigos Imp/Puglin do Bestiary; sons do 400+ Sounds
Pack (CC0) e Godot Skies (CC0) como céu reserva. A vegetação agora cobre
o **mundo inteiro** — 337 mil tufos de grama, 4.600 árvores e 8.700
arbustos/flores/cactos em MultiMesh por chunk com culling por distância,
com estilo por bioma (pinheiros nevados nos Picos, cactos no Deserto,
cogumelos no Charco, cerejeiras rosas, bambu verde, flores coloridas
nas regiões florais), fora de estradas, praça e água.


Câmera 1ª/3ª pessoa: tecla **P**, botão touch 📷 e botão extra do
controle alternam; nas configurações (F1) há slider de distância
(0 = 1ª pessoa nos olhos do personagem, até 16 m em 3ª pessoa sobre o
ombro), salvo no save; a rodinha do mouse aproxima até a 1ª pessoa.

Bases inimigas e IA: 6 acampamentos/fortins/esconderijos de goblins e
bandidos pelo mundo, com tenda, banner, fogueira viva, baú saqueável
(recompensa única, salva) e esquadrão coordenado — tanque na frente,
arqueiro atrás, flancos cercando, patrulha, detecção por visão/
distância, limite de perseguição com volta ao posto, feridos recuam e
reforços são chamados. Armadilhas ao redor das bases: espinhos,
armadilha de urso, caixa que cai e alarme que alerta os guardas.
Animações por ação (KayKit Character Animations + Universal Animation
Library Quaternius CC0): andar/correr/pular/dash/bloqueio/coletar/
ataques variados/sentado na montaria; NPCs de outfit conversando.


Copas coloridas texturizadas: as árvores grandes laranja/rosa/amarela
das referências e as cerejeiras usam textura de folhas de verdade
(variantes tingidas das texturas CC0 do Quaternius, tronco intacto) —
sem tint chapado nem esfera sem textura. Saturação natural (1,12) para
não estourar vermelho/verde em neon. Monstros quadriculados saíram;
ficam os texturizados/animados.

Visual anime: cel/toon shading em todos os materiais, contorno no protagonista, cores vibrantes saturadas, céu azul com nuvens fofas, grama verde viva balançando mais, luz quente e partículas brilhantes douradas no ar. Não há modelo de personagem anime licenciado na biblioteca (KayKit/Quaternius são estilizados ocidentais) — o estilo vem de shading/cor/luz, sem copiar design de outro jogo.

## Controles

- **WASD** — mover
- **Shift** — correr
- **Espaço** — pular
- **Botão direito do mouse (segurar) ou setas** — girar a câmera
- **Clique esquerdo ou F** — atacar
- **Q** — habilidade da classe • **V** — segundo poder da classe (controle: clique no analógico direito; touch: botão Poder 2)
- **E** — interagir (baú, placas, NPCs, quadro de missões, loja, cristal)
- **1–6** — escolher classe quando o painel estiver aberto (guerreiro, mago, assassino, necromante, curandeiro, arqueiro)
- **I** — inventário • **M** — mapa do mundo • **R** — usar poção de vida • **T** — usar Poção Maior fabricada • **G** — usar Elixir do Brejo fabricado
- **F5** — salvar • **F9** — carregar

### Controles touch (celular)

Em tela sensível ao toque os controles aparecem sozinhos; em qualquer tela,
o primeiro toque também os revela:

- **Joystick virtual** (canto inferior esquerdo) — mover de forma analógica;
  empurrar até o fim corre, inclinar pouco anda devagar.
- **Botões** Atacar, Habil. (habilidade da classe), Usar (interagir), Pular
  e Poção (canto inferior direito) — acionam os mesmos sistemas do teclado.
- **Arrastar o lado direito da tela** — girar a câmera.
- Botões pequenos no topo: **Salvar**, **Mapa** e **Itens** (inventário).

Os controles touch foram testados por simulação automatizada neste ambiente
(eventos de toque/arrasto e botões), mas **ainda não foram testados num
aparelho Android real** — a exportação APK está bloqueada aqui por falta de
templates de exportação do Godot, Android SDK e Java (ver “O que falta”).

## O que está jogável

Sequência completa e integrada: despertar na floresta → baú com espada → combate
com slime → sinais de goblins Nv.5 (perigosos de verdade) → estrada e placa →
Cidade de Lúmina com moradores → Guilda e escolha de classe (guerreiro, mago,
assassino, necromante, curandeiro ou arqueiro, cada um com arma/atributos/
habilidade próprios) → quadro de missões →
missão de caçar 3 slimes → recompensa em moedas e XP (sobe de nível) → compra de
melhoria na loja → salvar/carregar no cristal ou com F5/F9.

HUD com vida, mana, XP, nível, moedas, patente da Guilda e objetivo atual;
feixe de luz marca o próximo objetivo; diálogos guiam o tutorial durante a ação.

História principal em 3 capítulos: examine o **Marco do Despertar** na floresta
para abrir o **Cap. I — O Véu Rasgado** (a Ordem do Eclipse rasgou o Véu entre
mundos e corrompeu as Sentinelas, os chefes ancestrais). A Mestra Helena guia os
capítulos: patente Bronze → **Cap. II — As Sentinelas** (conclua uma masmorra de
portal e derrote o Dragão Ancestral até a patente Lenda) → **Cap. III — O Retorno
ao Marco**, fechando o Véu com recompensa. O objetivo da história aparece no HUD
com feixe de luz quando não há missão da Guilda em andamento. No inventário (I),
cada item aparece como **miniatura 3D do objeto real** — espada, cajado, arco,
armadura, poção — com estrelas e quantidade em legenda pequena. **Cada classe
só usa os próprios equipamentos** (mago não equipa espada, guerreiro não equipa
cajado): a grade do inventário e a ferraria mostram só itens da classe atual
(+ poções universais) e os drops caem sempre da sua classe.

Atmosfera viva: **ciclo dia/noite** (24h de jogo em 12 min reais) com sol/lua,
céu, névoa e luz ambiente mudando, lanternas/cristais/fogueiras acendendo à
noite e relógio pequeno no HUD; descansar em santuário/fogueira/estalagem
avança até 07:00. **Clima por região**: chuva nas regiões úmidas (Pântano,
Costa, Selva…) e neve nos Picos Gelados, com partículas e som de chuva.
**Música ambiente sintetizada** em loop (exploração, cidade e combate, troca
automática) com volume/mudo no painel de ajuda (F1). Hora, clima e volume
salvam no save.

Ferraria do Tom (leste da praça da Cidade de Lúmina): compre armas e
armaduras melhores para a sua classe (tiers 1–2 com moedas e nível) e forje
o tier 3 com materiais de chefes/dungeons + moedas. Equipar muda dano,
defesa, vida, mana e velocidade de verdade e aparece no personagem.

Dungeons por portais: três portais brilhantes pelo mapa (Cripta Profunda
Nv.12 perto da Ponte dos Campos, Marés Abissais Nv.25 na Costa das Marés e
Abismo Astral Nv.45 no Planalto) levam a interiores grandes com 4 guardas +
chefe e baú selado; ao concluir o objetivo, um portal de saída aparece na
câmara do chefe e devolve você ao ponto de entrada. O mapa (M) marca os
portais. Necromante invoca esqueletos servos e drena vida; Curandeiro cura,
cria escudo e fere mortos-vivos com luz sagrada; Arqueiro atira flechas
perfurantes e põe armadilha.

Expansão jogável: depois da primeira sequência, o quadro da Guilda oferece a
missão das **Ruínas do Amanhecer** (a oeste da cidade, trilha de pedras e placa):
derrotar 3 esqueletos Nv.3 guardiões, pegar a Relíquia do Amanhecer no altar
(bloqueada enquanto houver guardiões), entregar à Mestra Helena e subir para a
patente **Bronze** (+150 moedas, +90 XP). Inventário funcional com **I**
(arma, poção, relíquia, moedas, patente) e poção de vida com **R**.

Segunda expansão jogável: **mapa do mundo com M** (regiões do Vale de Lúmina,
posição do jogador com direção e marcador do objetivo atual, desenhado ao vivo)
e a missão **“Lobos nos Campos do Vento”** no quadro da Guilda após a patente
Bronze: cruzar a ponte a leste do rio até a plantação com moinho, derrotar
3 lobos Nv.4, coletar 5 ervas medicinais brilhantes e entregar à Mestra Helena
para subir à patente **Prata** (+180 moedas, +110 XP e 1 poção). O solo da
plantação usa a textura CC0 “Withered Grass” do Poly Haven (ver créditos).

Terceira expansão jogável: a missão **“O Ogro da Caverna do Eco”** no quadro da
Guilda após a patente Prata. A caverna fica a nordeste, ao norte dos Campos do
Vento (marcada no mapa com M): entrada no monte de pedra, túnel, câmara com
cristais luminosos, 2 morcegos Nv.5 e o chefe **Ogro das Profundezas Nv.7**.
O golpe forte do chefe é telegrafado — círculo vermelho no chão, braços
levantados e ⚠ por 1,25s; sair do círculo evita os 26 de dano. Derrotar o
chefe libera o **Baú do Eco** (Coração de Cristal, +120 moedas e 1 poção) e
entregar na Guilda sobe a patente para **Ouro** (+260 moedas, +150 XP). As
paredes e o piso da caverna usam a textura CC0 “Rock Wall” do Poly Haven
(ver créditos). Save/load preserva missão, chefe, baú e cristal.

Quarta expansão jogável: a **Vila do Rio Claro**, na margem leste do rio ao
sul dos Campos do Vento (trilha pela margem e ponte de madeira ao sul, marcada
no mapa com M), com casas, poço, jardim de ervas e moradores com diálogo —
Prefeita Sora, Bram o ferreiro, Yuna a alquimista e Pip. A missão secundária
**“Remédio para a Vila”** pede coletar 3 Flores do Rio na margem e derrotar
2 slimes do rio Nv.4, com recompensa de 140 moedas, 90 XP e 2 ervas
medicinais. A **bancada de fabricação** da vila usa materiais coletáveis de
verdade — ervas medicinais do jardim/recompensa e fragmentos de cristal da
Caverna do Eco (coletáveis na câmara e no Baú do Eco): Poção Maior (2 ervas,
cura 90 com T), Amuleto do Eco (2 fragmentos + 1 erva, +25 de vida máxima
permanente e visível no personagem) e Fio de Cristal na arma (1 fragmento +
80 moedas, +6 de dano permanente). A ponte, a bancada e as caixas da vila usam
a textura CC0 “Brown Planks 03” do Poly Haven (ver créditos). Save/load
preserva missão da vila, materiais, poções maiores e equipamento fabricado;
carregar no meio da missão recria os slimes do rio restantes.

Quinta expansão jogável: o **Pântano Sombrio**, rio abaixo ao sul da Vila do
Rio Claro (passarela de madeira, placa de aviso e região marcada no mapa com
M), com solo de lama, poças turvas que **reduzem a velocidade** de quem
atravessa, árvores mortas, névoa baixa, vaga-lumes, cogumelos luminosos,
cabana sobre palafitas e o altar da **Lótus Negra**. A missão **“A Lótus
Negra do Pântano Sombrio”** aparece no quadro da Guilda após a patente Ouro:
derrotar 3 **sapos venenosos Nv.6** e 2 **espíritos do brejo Nv.7** (que
deixam essência do brejo), colher a Lótus Negra — bloqueada pela névoa
enquanto houver guardiões — e entregar à Mestra Helena para subir à patente
**Platina** (+340 moedas, +200 XP e 1 Poção Maior; a própria lótus rende
+80 moedas e 60 XP ao colher). O solo de lama usa a textura CC0 “Mud Forest”
do Poly Haven (ver créditos). Save/load preserva missão, lótus e essência;
carregar no meio da missão recria os guardiões restantes.

Sexta expansão jogável: os **Picos Gelados**, a noroeste além das Ruínas do
Amanhecer (trilha de pedras, placa de aviso e região marcada no mapa com M),
com solo de neve, picos com topo nevado, pinheiros, cristais de gelo, neve
no ar, acampamento de aventureiros e o santuário da **Coroa de Gelo**. A
missão **“A Coroa de Gelo dos Picos Gelados”** aparece no quadro da Guilda
após a patente Platina: derrotar 3 **lobos da neve Nv.8** e o chefe **Golem
de Gelo Nv.10** — cujo impacto é telegrafado com círculo vermelho, ⚠ e
1,25s de preparo; sair do círculo evita os 34 de dano — e pegar a Coroa de
Gelo, bloqueada enquanto houver guardiões (+120 moedas e 80 XP ao pegar; o
golem deixa 2 fragmentos de cristal). Entregar à Mestra Helena sobe a
patente para **Diamante** (+450 moedas, +260 XP, 1 Poção Maior e 1 Elixir do
Brejo). O solo de neve usa a textura CC0 “Snow 02” do Poly Haven (ver
créditos). Save/load preserva missão, coroa e elixires; carregar no meio da
missão recria os guardiões restantes.

Nova receita na bancada de fabricação da Vila do Rio Claro: **Elixir do
Brejo** (1 essência do brejo dos espíritos do Pântano Sombrio + 1 erva
medicinal), que restaura vida e mana por completo com a tecla **G**.

Sétima expansão jogável: a **Masmorra do Rei Caído**, a sudoeste da floresta
(trilha de pedras, placa de aviso e região marcada no mapa com M). A entrada
é um portal de pedra na colina (E para entrar/sair); o interior subterrâneo
tem sala de entrada, sala dos guardas, cripta a oeste com sarcófagos, câmara
do tesouro a leste com um **Baú Esquecido** de exploração (+90 moedas e
1 Elixir do Brejo, uma vez só) e a arena do trono ao norte, ligados por
corredores com tochas roxas e luzes reais. A missão **“O Cálice do Rei
Caído”** aparece no quadro da Guilda após a patente Diamante: derrotar
4 **esqueletos amaldiçoados Nv.9**, 2 **espectros da cripta Nv.10** e o chefe
**Rei Caído Nv.12** (720 de vida; golpe espectral telegrafado com círculo
vermelho, ⚠ e 1,25s de preparo — sair do círculo evita os 42 de dano; ele
deixa 3 fragmentos de cristal) e abrir o **Baú do Rei Caído** atrás do trono,
selado enquanto o chefe viver (+200 moedas, 1 Poção Maior e o Cálice).
Entregar à Mestra Helena sobe a patente para **Mestre** (+600 moedas, +340 XP,
2 Poções Maiores e 1 Elixir do Brejo). Paredes e piso usam a textura CC0
“Castle Brick 01” do Poly Haven (ver créditos). Save/load preserva missão,
cálice e baú lateral; carregar no meio da missão, inclusive dentro da
masmorra, recria os guardiões restantes e mantém o jogador no interior.

Oitava expansão jogável: as **Terras Cinzentas**, ao sul da floresta (trilha
de pedras, placa queimada e região marcada no mapa com M), com solo
vulcânico, poças de lava que **queimam** quem fica dentro, pilares de
basalto, árvores queimadas, vulcão ao fundo e o ninho com pilha de ouro e
ovos. A missão **“O Dragão Ancestral das Terras Cinzentas”** aparece no
quadro da Guilda após a patente Mestre: derrotar 3 **salamandras de brasa
Nv.11** e o chefe voador **Dragão Ancestral Nv.15** (950 de vida; voa em
círculos batendo as asas e telegrafa o **sopro de fogo** com círculo
vermelho, ⚠ e 1,4s de preparo — sair do círculo evita os 50 de dano; após
soprar ele **pousa** por alguns segundos, janela para atacar de perto; ele
deixa 3 escamas de dragão) e abrir o **Baú do Tesouro do Dragão** no ninho,
selado enquanto ele viver (+300 moedas, 2 Poções Maiores e o Coração de
Dragão Ancestral). Entregar à Mestra Helena sobe a patente para **Lenda**
(+800 moedas, +450 XP, 2 Poções Maiores e 2 Elixires do Brejo). O solo
vulcânico usa a textura CC0 “Volcanic Rock Tiles” do Poly Haven (ver
créditos); o dragão é geometria low-poly original por código, não modelo
fiel/AAA. Save/load preserva missão, coração e escamas; carregar no meio da
missão recria as salamandras restantes e o dragão voando sobre o ninho.

Nova receita na bancada de fabricação da Vila do Rio Claro: **Armadura de
Escamas de Dragão** (2 escamas do Dragão Ancestral + 1 fragmento de cristal),
com peitoral de escamas visível no personagem, **+40 de vida máxima** e
**-25% de dano recebido** permanentes. Aparece no inventário e o save/load
preserva a armadura equipada e as escamas restantes. Ao alcançar a patente
Lenda com escamas no inventário, o objetivo aponta para a bancada.

Nona expansão jogável: a **Costa das Marés**, a leste dos Campos do Vento
(trilha de pedras, placa de aviso e região marcada no mapa com M, com o mar
desenhado na borda leste), com areia, mar com espuma na arrebentação,
palmeiras, conchas, estrelas-do-mar, barco naufragado e o Farol das Marés.
A missão **“O Leviatã das Marés”** aparece no quadro da Guilda após a patente
Lenda: derrotar 3 **caranguejos gigantes Nv.13** e o chefe **Leviatã das
Marés Nv.17** (1.250 de vida; a **onda gigante** é telegrafada com círculo
vermelho, ⚠ e 1,25s de preparo — sair do círculo evita os 58 de dano; ele
deixa 3 pérolas do mar) e abrir o **Baú da Pérola do Leviatã**, selado
enquanto ele viver (+400 moedas, 2 Poções Maiores e a Pérola do Leviatã).
Entregar à Mestra Helena sobe a patente para **Mito** (+1.000 moedas, +600 XP,
2 Poções Maiores e 2 Elixires do Brejo). A areia usa a textura CC0
“Coast Sand 01” do Poly Haven (ver créditos); caranguejos e Leviatã são
geometria low-poly original por código. Save/load preserva missão, pérola e
pérolas do mar; carregar no meio da missão recria os guardiões restantes.

Décima expansão jogável: o **Deserto das Miragens**, a oeste da floresta
(trilha de pedras, placa de aviso e região marcada no mapa com M — o limite
oeste do mundo foi ampliado), com areia vermelha, dunas, cactos, ossos e o
**Oásis das Miragens** com palmeiras. A missão **“A Fênix das Miragens”**
aparece no quadro da Guilda após a patente Mito: derrotar 3 **escorpiões de
areia Nv.15** e o chefe **Fênix das Miragens Nv.19** (1.600 de vida; voa
baixo batendo as asas e a **chuva de brasas** é telegrafada com círculo
vermelho, ⚠, asas erguidas e 1,25s de preparo — sair do círculo evita os
66 de dano; ela deixa 3 penas da Fênix) e abrir o **Baú da Ampulheta** junto
ao oásis, selado enquanto ela viver (+500 moedas, 2 Poções Maiores e a
Ampulheta das Miragens). Entregar à Mestra Helena sobe a patente para
**Eterno** (+1.300 moedas, +750 XP, 2 Poções Maiores e 2 Elixires do Brejo).
A areia usa a textura CC0 “Red Sand” do Poly Haven (ver créditos);
escorpiões e Fênix são geometria low-poly original por código. Save/load
preserva missão, ampulheta e penas; carregar no meio da missão recria os
guardiões restantes.

Décima primeira expansão jogável: a **Selva Esmeralda**, a nordeste além da
Costa das Marés (trilha de pedras, placa coberta de musgo e região marcada no
mapa com M), com solo de floresta, árvores gigantes com cipós, samambaias,
flores e cogumelos luminosos, névoa verde, vaga-lumes e o **Templo de Jade**
com pilares quebrados e cristais. A missão **“A Serpente Ancestral da Selva
Esmeralda”** aparece no quadro da Guilda após a patente Eterno: derrotar
3 **onças da selva Nv.17** e o chefe **Serpente Ancestral Nv.21** (2.000 de
vida; corpo enrolado, pescoço erguido e capuz de jade; o **cuspe de veneno**
é telegrafado com círculo vermelho, capuz erguido, ⚠ e 1,25s de preparo —
sair do círculo evita os 74 de dano; ela deixa 3 escamas de jade) e abrir o
**Baú do Coração de Jade** no templo, selado enquanto ela viver (+600 moedas,
2 Poções Maiores e o Coração de Jade). Entregar à Mestra Helena sobe a
patente para **Primordial** (+1.600 moedas, +900 XP, 2 Poções Maiores e
2 Elixires do Brejo). O solo usa a textura CC0 “Forest Floor” do Poly Haven
(ver créditos); onças e serpente são geometria low-poly original por código.
Save/load preserva missão, coração e escamas de jade; carregar no meio da
missão recria os guardiões restantes.


Décima segunda expansão jogável: o **Planalto Astral**, a sudoeste além da
Masmorra do Rei Caído (trilha de pedras, placa de obsidiana e região marcada
no mapa com M), com solo de rocha escura, cratera da estrela cadente com
meteorito, pilares de obsidiana, cristais astrais, rochas flutuantes, névoa
violeta e o **Observatório em Ruínas** com cúpula quebrada e luneta. A missão
**“O Titã Astral do Planalto Astral”** aparece no quadro da Guilda após a
patente Primordial: derrotar 3 **gárgulas de obsidiana Nv.19** (voam baixo
batendo as asas) e o chefe **Titã Astral Nv.23** (2.600 de vida; gigante de
pedra e cristal com núcleo brilhante; a **queda de meteoro** é telegrafada
com círculo vermelho de raio maior, braços erguidos, ⚠ e 1,25s de preparo —
sair do círculo evita os 82 de dano; ele deixa 3 fragmentos astrais) e abrir
o **Baú da Estrela Cadente** no observatório, selado enquanto ele viver
(+700 moedas, 2 Poções Maiores e o Núcleo Astral). Entregar à Mestra Helena
sobe a patente para **Transcendente** (+2.000 moedas, +1.100 XP, 2 Poções
Maiores e 2 Elixires do Brejo). O solo usa a textura CC0 “Dark Rock” do Poly
Haven (ver créditos); gárgulas e titã são geometria low-poly original por
código. Save/load preserva missão, núcleo e fragmentos astrais; carregar no
meio da missão recria os guardiões restantes.

Décima terceira expansão jogável: o **Cânion Âmbar**, a sudeste além do
Pântano Sombrio (trilha de pedras, placa de arenito e região marcada no mapa
com M — o limite leste do mundo foi ampliado), com solo de arenito, paredes
em camadas, arco natural, leito seco, âmbar luminoso, fóssil gigante e o
**Santuário do Âmbar** com obelisco. A missão **“O Grifo Ancestral do Cânion
Âmbar”** aparece no quadro da Guilda após a patente Transcendente: derrotar
3 **grifos do cânion Nv.21** (voam baixo batendo as asas) e o chefe **Grifo
Ancestral Nv.25** (3.200 de vida; grifo gigante de penas douradas; o
**mergulho cortante** é telegrafado com círculo vermelho de raio maior, asas
erguidas, ⚠ e 1,25s de preparo — sair do círculo evita os 90 de dano; ele
deixa 3 penas de grifo) e abrir o **Baú do Âmbar Eterno** no santuário,
selado enquanto ele viver (+800 moedas, 2 Poções Maiores e o Âmbar Eterno).
Entregar à Mestra Helena sobe a patente para **Celestial** (+2.400 moedas,
+1.300 XP, 2 Poções Maiores e 2 Elixires do Brejo). O solo usa a textura CC0
“Cliff Side” do Poly Haven (ver créditos); grifos são geometria low-poly
original por código. Save/load preserva missão, âmbar e penas; carregar no
meio da missão recria os guardiões restantes.

Décima quarta expansão jogável: o **Bosque Lunar**, ao sul além do Pântano
Sombrio (trilha de pedras claras, placa prateada e região marcada no mapa
com M — o limite sul do mundo foi ampliado), com solo de floresta tingido
de azul, árvores prateadas de copas violeta, cogumelos luminosos, névoa
azul, vaga-lumes prateados e o **Santuário Lunar** com pedras em círculo
e lua crescente. A missão **“A Coruja Ancestral do Bosque Lunar”** aparece
no quadro da Guilda após a patente Celestial: derrotar 3 **corujas lunares
Nv.23** (voam baixo batendo as asas) e a chefe **Coruja Ancestral Nv.27**
(3.800 de vida; coruja gigante prateada com coroa crescente; a **rajada
lunar** é telegrafada com círculo vermelho de raio maior, asas erguidas,
⚠ e 1,25s de preparo — sair do círculo evita os 98 de dano; ela deixa 3
penas lunares) e abrir o **Baú do Coração da Lua** no santuário, selado
enquanto ela viver (+900 moedas, 2 Poções Maiores e o Coração da Lua
Cheia). Entregar à Mestra Helena sobe a patente para **Divino** (+2.800
moedas, +1.450 XP, 2 Poções Maiores e 2 Elixires do Brejo). O solo usa a
textura CC0 “Forest Ground 05” do Poly Haven (ver créditos); corujas são
geometria low-poly original por código. Save/load preserva missão,
coração e penas; carregar no meio da missão recria os guardiões restantes.

Nova receita na bancada: **Broche de Penas de Grifo** (2 penas de grifo do
Grifo Ancestral + 1 fragmento de cristal + 350 moedas), visível no peito
do personagem, com **+4 de dano permanente**. O objetivo pós-Celestial
aponta para a bancada quando há penas suficientes; inventário e save/load
preservam o broche. A bancada agora tem 10 receitas.

Nova receita na bancada: **Botas Astrais** (2 fragmentos astrais do Titã
Astral + 1 fragmento de cristal + 400 moedas), visíveis nos pés do
personagem, com **+12% de velocidade de movimento** permanente (acumula com
o Manto de Penas da Fênix). O objetivo pós-Transcendente aponta para a
bancada quando há fragmentos suficientes; inventário e save/load preservam
as botas.

Nova receita na bancada: **Escudo de Jade** (2 escamas de jade da Serpente
Ancestral + 1 fragmento de cristal + 300 moedas), visível no braço do
personagem, com **-15% de dano recebido** permanente (acumula com a Armadura
de Escamas de Dragão). O objetivo pós-Primordial aponta para a bancada quando
há escamas suficientes; inventário e save/load preservam o escudo.

Nova receita na bancada de fabricação da Vila do Rio Claro: **Colar de
Pérolas** (2 pérolas do mar do Leviatã + 1 fragmento de cristal), visível
no pescoço do personagem, com **+40 de mana máxima** permanente. Aparece no
inventário e o save/load preserva o colar equipado e as pérolas restantes.

Nova receita na bancada: **Manto de Penas da Fênix** (2 penas da Fênix +
1 erva medicinal + 250 moedas), visível nas costas do personagem, com
**+15% de velocidade de movimento** e **regeneração de mana mais rápida**
(2,2 → 3,6/s) permanentes. O objetivo pós-Eterno aponta para a bancada
quando há penas suficientes; inventário e save/load preservam o manto.

**Loja da Mira expandida** (Cidade de Lúmina, E na Mira abre o painel): além
do reforço da arma (50 moedas), o catálogo libera após o reforço — para
ninguém gastar as moedas do objetivo da primeira missão — com poção de vida
(30), Poção Maior (90), Elixir do Brejo (220), erva medicinal (25) e
fragmento de cristal (180) repetíveis, e melhorias permanentes limitadas:
**Vigor** +10 de vida máxima (400, até 5×), **Mana** +10 de mana máxima
(350, até 5×) e **Fio de guerra** +2 de dano (600, até 3×). É o sumidouro
de moedas que faltava na auditoria: só as melhorias somam 5.550 moedas de
gasto opcional, sem quebrar o balanceamento (+50 de vida/mana e +6 de dano
no máximo). Inventário lista as melhorias compradas e o save/load preserva
os níveis (com saneamento acima do limite).

**Otimização mobile por distância**: a decoração estática longe do jogador
sai da renderização (atualizado a cada 0,4s, com histerese), mas continua
na árvore — colisão, lógica e save não mudam. Nunca são escondidos: jogador,
feixe do objetivo e decoração perto dele, inimigos, coletáveis com estado,
terreno/rio/mar e o fundo (montanhas, nuvens, vulcão); a masmorra
subterrânea e a superfície também se separam. Medido neste ambiente (não é
FPS de aparelho): malhas visíveis caem de 2.935 para 2.007 no spawn da
floresta (-32%), 1.870 na cidade (-36%), 1.279 no Deserto das Miragens
(-56%) e 681 dentro da masmorra (-77%). Não é LOD/streaming de verdade —
os nós continuam existindo; o ganho real no RedMagic ainda precisa ser
medido no aparelho.

## Progressão até o nível 100

A estrutura de progressão foi verificada por testes automatizados (sem inflar
o nível do jogador): a curva de XP pede `50 + (nível - 1) × 40` XP por nível
(50 XP do nível 1 para o 2; 3.970 XP do 99 para o 100), totalizando
**198.990 XP acumulados** do nível 1 ao 100. Cada nível concede **+12 de
vida máxima e +6 de mana máxima** (no nível 100: +1.188 de vida e +594 de
mana sobre a base, fora classe e equipamentos) e restaura vida/mana ao subir.
O nível 100 é o teto: XP além dele não acumula. O HUD mostra “Nv. X/100” e o
inventário mostra o XP atual/necessário. Honestidade: o conteúdo atual
(missões até a patente Beta) rende 208.531 XP somando missões, chefes e baús (sem farm), acima dos 198.990 necessários — o conteúdo leva ao nível 100 jogando, sem farm (verificado em teste).

## Auditoria de qualidade e balanceamento (2026-12-09)

Números medidos neste ambiente (não é FPS de aparelho):

- Conteúdo completo sem farm: **9.021 XP** (nível 21, com 421/850 XP) e
  cerca de **10.982 moedas** brutas; na auditoria os únicos gastos eram o
  reforço (50), o Fio de Cristal (80) e o Manto de Penas (250). A Loja da
  Mira expandida (acima) resolve o sumidouro: 5.550 moedas em melhorias
  limitadas + consumíveis/materiais repetíveis.
- Chefes com arma de fim de jogo (dano 28–30): Ogro 12–13 golpes,
  Golem 18–19, Rei Caído 24–26, Dragão 32–34, Leviatã 42–45 e
  Fênix 54–58 golpes de DPS contínuo.
- Correções da auditoria: ataque básico do mago custava 6 de mana com
  regeneração de 2,2/s (pool de ~238 = 39 tiros, insuficiente para os
  56 tiros da Fênix) — agora custa 2 e não consome cooldown sem mana;
  projétil do mago não alcançava o dragão pousado (y=2,65) — tolerância
  vertical ampliada; partículas de evento (golpes/baús/nível) eram
  emissores permanentes que se acumulavam a sessão inteira — agora são
  one-shot e se liberam; save/load saneia valores inválidos; painel do
  inventário transbordava com muitos itens — ampliado.
- Desempenho medido aqui: cena com 3.753 nós (2.972 malhas, 8 luzes
  pontuais, 77 emissores de partículas ambientes, 100 rótulos 3D),
  pronta em ~2,4 s headless; custo de CPU das rotinas por frame
  (inimigos + projéteis + HUD + interação) ~0,20 ms/frame neste
  ambiente. O culling por distância (acima) reduz as malhas visíveis de
  2.935 para 681–2.007 conforme a região. Isso **não** prova desempenho
  no RedMagic/Android — os nós continuam na árvore, sem LOD/streaming de
  verdade, o que segue sendo o principal risco mobile a medir no aparelho.

## Testes

```sh
~/workspace/godot/Godot_v4.7-stable_linux.x86_64 --headless --path ~/workspace/rpg-isekai-godot --script tests/run_tests.gd
```

Capturas reais do jogo (modo de captura interno):

```sh
xvfb-run -a ~/workspace/godot/Godot_v4.7-stable_linux.x86_64 --path ~/workspace/rpg-isekai-godot --resolution 1280x720 -- --capture
```

## O que falta (próximas etapas)

- Mais regiões e novos territórios além do Mirante do Arco-Íris, e mais chefes.
- Mais missões e patentes além de Beta, mais receitas e equipamentos.
- LOD/streaming de verdade e medição de desempenho num aparelho Android
  (hoje há só culling por distância, medido neste ambiente).
- Mais assets externos CC0 (texturas do Poly Haven já integradas — ver
  `ASSET_CREDITS.md`; Kenney segue bloqueado neste ambiente) e animações mais ricas.
- Build APK Android e teste físico no RedMagic: os controles touch já
  funcionam e foram testados por simulação, mas neste ambiente não há
  templates de exportação do Godot 4.7 (`~/.local/share/godot/export_templates`
  vazio), nem Android SDK/Java/adb, nem `export_presets.cfg` — por isso o APK
  ainda não foi gerado nem o jogo foi testado num aparelho real.
- Conteúdo de XP suficiente para chegar ao nível 100 jogando (a estrutura
  até o 100 está verificada e o conteúdo sem farm já fecha o nível 100).

- **Vales da Aurora** (norte, além dos Picos Gelados; limite norte ampliado): missão após Divino com 3 cervos aurorais Nv.25 e o Cervo Ancestral Nv.29 (pisada auroral telegrafada, raio 7,2, 106 de dano; sair do círculo evita), Baú do Coração da Aurora e patente **Absoluto**. Receita **Tiara Lunar** (2 penas lunares + 1 fragmento + 450 moedas, +50 de vida máxima, visível). Solo com textura CC0 "Snow 03" (Poly Haven).

- **Campos de Vidro do Eclipse** (noroeste, além dos Picos Gelados): missão após Absoluto com 3 quimeras de vidro Nv.27 e a **Quimera Ancestral Nv.31** (5.000 de vida; queda do eclipse telegrafada, raio 7,6, 114 de dano; sair do círculo evita), Baú do Coração do Eclipse selado (+1.100 moedas, 2 Poções Maiores, 550 XP), entrega +3.600 moedas/+1.750 XP e patente **Infinito**. Receita **Arco de Chifre Auroral** (2 chifres aurorais + 1 fragmento + 500 moedas, +6 de dano, visível nas costas). Solo com textura CC0 "Dark Rock 02" (Poly Haven, 16ª textura). Conteúdo sem farm: **33.291 XP** (nível 41). Testes: **614 verificações, 0 falhas**; capturas reais 89–94.

- **Alturas do Firmamento** (nordeste, além da Selva Esmeralda): missão após Infinito com 3 falcões do firmamento Nv.29 e o **Roc Ancestral Nv.33** (5.600 de vida; queda do firmamento telegrafada, raio 8,0, 122 de dano; sair do círculo evita; deixa 3 penas do Roc), Baú do Coração do Firmamento selado (+1.200 moedas, 2 Poções Maiores, 600 XP), entrega +4.000 moedas/+1.900 XP e patente **Supremo**. Receita **Coroa do Eclipse** (2 fragmentos de eclipse + 1 fragmento + 550 moedas, +60 de mana máxima, visível na cabeça). Solo com textura CC0 "Marble 01" (Poly Haven, 17ª textura). Conteúdo sem farm: **38.991 XP** (nível 44). Testes: **655 verificações, 0 falhas**; capturas reais 95–100.

- **Lago Espelhado** (sudoeste, além do Planalto Astral): missão após Supremo com 3 lagartos de cristal Nv.31 e a **Hidra Ancestral Nv.35** de três cabeças (6.200 de vida; jato abissal telegrafado, raio 8,4, 130 de dano; sair do círculo evita; deixa 3 escamas da hidra), Baú do Coração do Lago selado (+1.300 moedas, 2 Poções Maiores, 650 XP), entrega +4.400 moedas/+2.050 XP e patente **Onipotente**. Receita **Asas do Roc** (2 penas do Roc + 1 fragmento + 600 moedas, +8% de velocidade e +30 de mana máxima, visíveis nas costas). Solo com textura CC0 "Damp Beach Sand" (Poly Haven, 18ª textura). Conteúdo sem farm: **45.161 XP** (nível 47). Testes: **697 verificações, 0 falhas**; capturas reais 101–106.

- **Jardins da Árvore Primordial** (sudeste, além do Cânion Âmbar): missão após Onipotente com 3 treants jovens Nv.33 e o **Guardião da Árvore Primordial Nv.37** (7.000 de vida; chuva de sementes telegrafada, raio 8,8, 140 de dano; sair do círculo evita; deixa 3 sementes primordiais), Baú do Coração da Árvore selado (+1.500 moedas, 2 Poções Maiores, 750 XP), entrega +4.800 moedas/+2.350 XP e patente **Onisciente**. Receita **Elmo de Escamas da Hidra** (2 escamas da hidra + 1 fragmento + 700 moedas, +60 de vida máxima e -10% de dano recebido, visível na cabeça). Solo com textura CC0 "Grass Ground" (Poly Haven, 19ª textura). Conteúdo sem farm: **52.221 XP** (nível 51). Testes: **738 verificações, 0 falhas**; capturas reais 107–112.

- **Monte Prisma** (norte central, além da Cidade de Lúmina): missão após Onisciente com 3 raposas de prisma Nv.35 (1.180 de vida) e a **Raposa de Prisma Ancestral Nv.39** de nove caudas (7.800 de vida; refração prismática telegrafada, raio 9,2, 150 de dano; sair do círculo evita; deixa 3 fragmentos de prisma), Baú do Coração do Prisma selado (+1.700 moedas, 2 Poções Maiores, 850 XP), entrega +5.200 moedas/+2.600 XP e patente **Semideus**. Receita **Cajado da Semente Primordial** (2 sementes primordiais + 1 fragmento + 800 moedas, +8 de dano e +40 de mana máxima, visível nas costas). Solo com textura CC0 "Rocky Terrain 02" (Poly Haven, 20ª textura). Conteúdo sem farm: **60.011 XP** (nível 55). Testes: **780 verificações, 0 falhas**; capturas reais 113–118.

- **Recife Coralino** (leste, ao sul da Costa das Marés): missão após Semideus com 3 sirenas do recife Nv.37 (1.280 de vida) e a **Sereia Ancestral Nv.41** (8.600 de vida; canto abissal telegrafado, raio 9,6, 160 de dano; sair do círculo evita; deixa 3 fragmentos de coral), Baú do Coração do Recife selado (+1.900 moedas, 2 Poções Maiores, 950 XP), entrega +5.600 moedas/+2.850 XP e patente **Divindade**. Receita **Lente Prismática** (2 fragmentos de prisma + 1 fragmento + 900 moedas, +5 de dano e +70 de mana máxima, visível nos olhos; bancada com 17 receitas). Solo com textura CC0 "Coral Ground 02" (Poly Haven, 21ª textura). Conteúdo sem farm: **68.531 XP** (nível 58). Testes: **822 verificações, 0 falhas**; capturas reais 119–124.

- **Labirinto de Ônix** (oeste, entre o Deserto das Miragens e os Picos Gelados): missão após Divindade com 3 minotauros jovens Nv.39 (1.380 de vida) e o **Minotauro Ancestral Nv.43** (9.400 de vida; investida sísmica telegrafada, raio 10,0, 170 de dano; sair do círculo evita; deixa 3 chifres de ônix), Baú do Coração de Ônix selado (+2.100 moedas, 2 Poções Maiores, 1.050 XP), entrega +6.000 moedas/+3.100 XP e patente **Criador**. Receita **Tridente de Coral** (2 fragmentos de coral + 1 fragmento + 1.000 moedas, +7 de dano, visível nas costas; bancada com 18 receitas). Solo com textura CC0 "Cobblestone Floor 02" (Poly Haven, 22ª textura). Conteúdo sem farm: **77.781 XP** (nível 62). Testes: **863 verificações, 0 falhas**; capturas reais 125–130.
- **Planície de Sal** (centro-oeste, entre o Deserto das Miragens e o Planalto Astral): missão após Criador com 3 aranhas de sal Nv.41 (1.480 de vida) e o **Basilisco de Sal Ancestral Nv.45** (10.200 de vida; olhar petrificante telegrafado, raio 10,4, 180 de dano; sair do círculo evita; deixa 3 olhos de sal), Baú do Coração de Sal selado (+2.300 moedas, 2 Poções Maiores, 1.150 XP), entrega +6.400 moedas/+3.300 XP e patente **Origem**. Receita **Égide de Ônix** (2 chifres de ônix + 1 fragmento + 1.100 moedas, +60 de vida máxima e +40 de mana máxima, visível no braço; bancada com 19 receitas). Solo com textura CC0 "Dry Ground 01" (Poly Haven, 23ª textura). Conteúdo sem farm: **87.711 XP** (nível 66). Testes: **904 verificações, 0 falhas**; capturas reais 131–136.
- **Ruínas de Marfim** (centro-norte, entre o Monte Prisma e as Alturas do Firmamento): missão após Origem com 3 gárgulas de marfim Nv.43 (1.600 de vida) e a **Esfinge de Marfim Ancestral Nv.47** (11.000 de vida; rugido do enigma telegrafado, raio 10,8, 190 de dano; sair do círculo evita; deixa 3 penas de marfim), Baú do Coração de Marfim selado (+2.500 moedas, 2 Poções Maiores, 1.250 XP), entrega +6.800 moedas/+3.600 XP e patente **Gênesis**. Receita **Amuleto do Olhar de Sal** (2 olhos de sal + 1 fragmento + 1.200 moedas, +10 de dano, visível no peito; bancada com 20 receitas). Solo com textura CC0 "Marble Tiles" (Poly Haven, 24ª textura). Conteúdo sem farm: **98.421 XP** (nível 70). Testes: **947 verificações, 0 falhas**; capturas reais 137–142.
- **Cataratas de Safira** (sul, entre o Bosque Lunar e os Jardins da Árvore Primordial): missão após Gênesis com 3 ondinas de safira Nv.45 (1.720 de vida) e o **Unicórnio de Safira Ancestral Nv.49** (11.800 de vida; chuva de safiras telegrafada, raio 11,2, 200 de dano; sair do círculo evita; deixa 3 chifres de safira), Baú do Coração de Safira selado (+2.700 moedas, 2 Poções Maiores, 1.350 XP), entrega +7.200 moedas/+3.800 XP e patente **Éden**. Receita **Capa de Penas de Marfim** (2 penas de marfim + 1 fragmento + 1.300 moedas, +10% de velocidade e +50 de mana máxima, visível nas costas; bancada com 21 receitas). Solo com textura CC0 "Rock Pitted Mossy" (Poly Haven, 25ª textura). Conteúdo sem farm: **109.811 XP** (nível 74). Testes: **991 verificações, 0 falhas**; capturas reais 143–148.
- **Campos de Lavanda** (sudoeste, entre as Terras Cinzentas e o Lago Espelhado): missão após Éden com 3 mariposas de lavanda Nv.47 (1.840 de vida) e a **Mariposa Ancestral Nv.51** (12.600 de vida; nuvem de pólen telegrafada, raio 11,6, 210 de dano; sair do círculo evita; deixa 3 asas de lavanda), Baú do Coração de Lavanda selado (+2.900 moedas, 2 Poções Maiores, 1.450 XP), entrega +7.600 moedas/+4.000 XP e patente **Elísio**. Receita **Lança de Safira** (2 chifres de safira + 1 fragmento + 1.400 moedas, +11 de dano e +60 de vida máxima, visível nas costas; bancada com 22 receitas). Solo com textura CC0 "Flower Scattered Dirt" (Poly Haven, 26ª textura). Conteúdo sem farm: **121.881 XP** (nível 78). Testes: **1.035 verificações, 0 falhas**; capturas reais 149–154.
- **Bosque de Bambu** (centro-sul, entre as Terras Cinzentas e o Pântano Sombrio): missão após Elísio com 3 pandas de bambu Nv.49 (1.960 de vida) e o **Panda Ancestral Nv.53** (13.600 de vida; queda de bambu telegrafada, raio 12,0, 220 de dano; sair do círculo evita; deixa 3 brotos de bambu), Baú do Coração de Bambu selado (+3.100 moedas, 2 Poções Maiores, 1.550 XP), entrega +8.000 moedas/+4.200 XP e patente **Olimpo**. Receita **Véu de Asas de Lavanda** (2 asas de lavanda + 1 fragmento + 1.500 moedas, +12 de dano e +60 de mana máxima, visível nas costas; bancada com 23 receitas). Solo com textura CC0 "Forest Leaves 03" (Poly Haven, 27ª textura). Conteúdo sem farm: **134.631 XP** (nível 82). Testes: **1.079 verificações, 0 falhas**; capturas reais 155–160.

## Rodada 2026-12-09 — Planície de Sal / patente Origem / Égide de Ônix

- Novo território **Planície de Sal** no centro-oeste, entre o Deserto das Miragens e o Planalto Astral (centro ~(-88,16), Santuário de Sal em (-97,24), sem expandir limites nem reescalar o mapa): placa de sal, trilha descendo do Deserto, solo seco claro, crostas e cristais de sal e Santuário de Sal com pilares brancos e arco.
- Missão após Criador no quadro da Guilda: 3 aranhas de sal Nv.41 (1.480 vida, 380 moedas/860 XP cada) + **Basilisco de Sal Ancestral Nv.45** (10.200 vida, olhar petrificante telegrafado raio 10,4 / 180 de dano, ⚠ + círculo vermelho; sair evita; deixa 3 olhos de sal), Baú do Coração de Sal selado (+2.300 moedas, 2 Poções Maiores, 1.150 XP), entrega +6.400 moedas/+3.300 XP/2 Poções Maiores/2 elixires, patente **Origem**. Mapa/objetivo/inventário/save-load (inclusive load no meio da missão recriando guardiões restantes e posição no centro-oeste) ligados.
- Receita **Égide de Ônix**: 2 chifres de ônix + 1 fragmento + 1.100 moedas, +60 de vida máxima e +40 de mana máxima permanentes, visível no braço; objetivo aponta a bancada após Criador sem bloquear a missão. Bancada com 19 receitas (painel compactado; conferida na captura 136 sem corte, incluindo o botão de fechar).
- Asset novo: textura CC0 **"Dry Ground 01"** de Rob Tuytel (Poly Haven), MD5 `f928726e24cf06765877ae77b9a04b4a` conferido com a API, licença CC0 reconfirmada, registrada em ASSET_CREDITS.md (23 texturas CC0 no total). Personagens/chefes seguem low-poly original por código.
- Testes: importação headless OK; **904 verificações, 0 falhas** (41 novas). Capturas reais **131–136** geradas e inspecionadas (131/132/133/135/136 recapturadas após ajustar enquadramento, aviso do olhar e painel da bancada; círculo vermelho visível na 132; mapa 134 e bancada 136 sem corte).
- XP sem farm: **87.711 XP** → nível **66** (1.261/2.650). Estrutura suporta nível 100; conteúdo ainda não leva até lá.
- Não testado: gameplay manual prolongado, Android/touch em aparelho real e RedMagic. APK continua bloqueado (sem templates/SDK neste ambiente). Próximo passo: novo território/missão após Origem ou receita com olhos de sal, mantendo etapas verificáveis.

## Rodada 2026-12-09 — Ruínas de Marfim / patente Gênesis / Amuleto do Olhar de Sal

- Novo território **Ruínas de Marfim** no centro-norte, entre o Monte Prisma e as Alturas do Firmamento (centro ~(58,-124), Santuário de Marfim em (58,-133), sem expandir limites nem reescalar o mapa): placa de marfim na entrada oeste, trilha vindo do Monte Prisma, piso de mármore, colunas quebradas, blocos caídos, obeliscos, braseiros e Santuário de Marfim com pilares e arco dourado. (O centro-sul cogitado antes é ocupado pelo vulcão das Terras Cinzentas em (-18,112); por isso o território foi realocado e conferido nas capturas.)
- Missão após Origem no quadro da Guilda: 3 gárgulas de marfim Nv.43 (1.600 vida, 400 moedas/920 XP cada) + **Esfinge de Marfim Ancestral Nv.47** (11.000 vida, rugido do enigma telegrafado raio 10,8 / 190 de dano, ⚠ + círculo vermelho e asas erguidas; sair evita; deixa 3 penas de marfim), Baú do Coração de Marfim selado (+2.500 moedas, 2 Poções Maiores, 1.250 XP), entrega +6.800 moedas/+3.600 XP/2 Poções Maiores/2 elixires, patente **Gênesis**. Mapa/objetivo/inventário/save-load (inclusive load no meio da missão recriando guardiões restantes e posição no centro-norte) ligados.
- Receita **Amuleto do Olhar de Sal**: 2 olhos de sal + 1 fragmento + 1.200 moedas, +10 de dano permanente, visível no peito; objetivo aponta a bancada após Origem sem bloquear a missão. Bancada com 20 receitas (botões compactados; conferida na captura 142 sem corte, incluindo o botão de fechar).
- Asset novo: textura CC0 **"Marble Tiles"** de Charlotte Baglioni (Poly Haven), MD5 `8a023d7399c685ab7b539b05a433bc89` conferido com a API, licença CC0 reconfirmada, registrada em ASSET_CREDITS.md (24 texturas CC0 no total). Personagens/chefes seguem low-poly original por código.
- Testes: importação headless OK; **947 verificações, 0 falhas** (43 novas). Capturas reais **137–142** geradas e inspecionadas (137–141 recapturadas após realocar o território para fora do vulcão/caverna e ajustar enquadramento e cores; círculo vermelho visível na 138; mapa 140 e bancada 142 sem corte).
- XP sem farm: **98.421 XP** → nível **70** (1.131/2.810). Estrutura suporta nível 100; conteúdo ainda não leva até lá.
- Não testado: gameplay manual prolongado, Android/touch em aparelho real e RedMagic. APK continua bloqueado (sem templates/SDK neste ambiente). Próximo passo: novo território/missão após Gênesis ou receita com penas de marfim, mantendo etapas verificáveis.

## Rodada 2026-12-09 — Cataratas de Safira / patente Éden / Capa de Penas de Marfim

- Novo território **Cataratas de Safira** ao sul, entre o Bosque Lunar e os Jardins da Árvore Primordial (centro ~(58,108), Santuário de Safira em (66,116), sem expandir limites nem reescalar o mapa): placa de safira, trilha vindo do Bosque Lunar, solo de rocha musgosa, penhasco com três quedas d'água, poças de espuma, cristais de safira e Santuário de Safira com pilares de cristal e arco azul.
- Missão após Gênesis no quadro da Guilda: 3 ondinas de safira Nv.45 (1.720 vida, 420 moedas/980 XP cada) + **Unicórnio de Safira Ancestral Nv.49** (11.800 vida, chuva de safiras telegrafada raio 11,2 / 200 de dano, ⚠ + círculo vermelho e asas erguidas; sair evita; deixa 3 chifres de safira), Baú do Coração de Safira selado (+2.700 moedas, 2 Poções Maiores, 1.350 XP), entrega +7.200 moedas/+3.800 XP/2 Poções Maiores/2 elixires, patente **Éden**. Mapa/objetivo/inventário/save-load (inclusive load no meio da missão recriando guardiões restantes e posição no sul-centro) ligados.
- Receita **Capa de Penas de Marfim**: 2 penas de marfim + 1 fragmento + 1.300 moedas, +10% de velocidade e +50 de mana máxima permanentes, visível nas costas; objetivo aponta a bancada após Gênesis sem bloquear a missão. Bancada com 21 receitas (botões compactados; conferida na captura 148 sem corte, incluindo o botão de fechar).
- Asset novo: textura CC0 **"Rock Pitted Mossy"** de Dimitrios Savva e Rico Cilliers (Poly Haven), MD5 `03b18a8408cda2cd99c08da2b567c6ce` conferido com a API, licença CC0 reconfirmada, registrada em ASSET_CREDITS.md (25 texturas CC0 no total). Personagens/chefes seguem low-poly original por código.
- Testes: importação headless OK; **991 verificações, 0 falhas** (44 novas). Capturas reais **143–148** geradas e inspecionadas (círculo vermelho/⚠ visíveis na 144; mapa 146 e bancada 148 sem corte).
- XP sem farm: **109.811 XP** → nível **74** (1.041/2.970). Estrutura suporta nível 100; conteúdo ainda não leva até lá.
- Não testado: gameplay manual prolongado, Android/touch em aparelho real e RedMagic. APK continua bloqueado (sem templates/SDK neste ambiente). Próximo passo: novo território/missão após Éden ou receita com chifres de safira, mantendo etapas verificáveis.

## Rodada 2026-12-09 — Campos de Lavanda / patente Elísio / Lança de Safira

- Novo território **Campos de Lavanda** a sudoeste, entre as Terras Cinzentas e o Lago Espelhado (centro ~(-48,96), Santuário de Lavanda em (-56,104), sem expandir limites nem reescalar o mapa): placa de lavanda, trilha vindo das Terras Cinzentas, solo florido, fileiras de arbustos de lavanda, árvores floridas e Santuário de Lavanda com pilares roxos e arco. (Um pilar de basalto das Terras Cinzentas que caía na entrada foi realocado para (-30,80).)
- Missão após Éden no quadro da Guilda: 3 mariposas de lavanda Nv.47 (1.840 vida, 440 moedas/1.040 XP cada) + **Mariposa Ancestral Nv.51** (12.600 vida, nuvem de pólen telegrafada raio 11,6 / 210 de dano, ⚠ + círculo vermelho e asas erguidas; sair evita; deixa 3 asas de lavanda), Baú do Coração de Lavanda selado (+2.900 moedas, 2 Poções Maiores, 1.450 XP), entrega +7.600 moedas/+4.000 XP/2 Poções Maiores/2 elixires, patente **Elísio**. Mapa/objetivo/inventário/save-load (inclusive load no meio da missão recriando guardiões restantes e posição no sudoeste) ligados.
- Receita **Lança de Safira**: 2 chifres de safira + 1 fragmento + 1.400 moedas, +11 de dano e +60 de vida máxima permanentes, visível nas costas; objetivo aponta a bancada após Éden sem bloquear a missão. Bancada com 22 receitas (botões compactados; conferida na captura 154 sem corte, incluindo o botão de fechar).
- Asset novo: textura CC0 **"Flower Scattered Dirt"** de Dimitrios Savva (Poly Haven), MD5 `ab3ec9ccc82ca305c47eb045eae69813` conferido com a API, licença CC0 reconfirmada, registrada em ASSET_CREDITS.md (26 texturas CC0 no total). Personagens/chefes seguem low-poly original por código.
- Testes: importação headless OK; **1.035 verificações, 0 falhas** (44 novas). Capturas reais **149–154** geradas e inspecionadas (149/150/151/154 recapturadas após ajustar enquadramento, árvores, pilar de basalto sobreposto e painel da bancada; círculo vermelho/⚠ visíveis na 150; mapa 152 e bancada 154 sem corte).
- XP sem farm: **121.881 XP** → nível **78** (991/3.130). Estrutura suporta nível 100; conteúdo ainda não leva até lá.
- Não testado: gameplay manual prolongado, Android/touch em aparelho real e RedMagic. APK continua bloqueado (sem templates/SDK neste ambiente). Próximo passo: novo território/missão após Elísio ou receita com asas de lavanda, mantendo etapas verificáveis.

## Rodada 2026-12-09 — Bosque de Bambu / patente Olimpo / Véu de Asas de Lavanda

- Novo território **Bosque de Bambu** no centro-sul, entre as Terras Cinzentas e o Pântano Sombrio (centro ~(16,72), Santuário de Bambu em (22,78), sem expandir limites nem reescalar o mapa): placa de bambu, trilha vindo da floresta, solo de folhas, moitas de bambu com colmos e nós, pedras, tufos de grama e Santuário de Bambu com pilares de bambu e portal verde.
- Missão após Elísio no quadro da Guilda: 3 pandas de bambu Nv.49 (1.960 vida, 460 moedas/1.100 XP cada) + **Panda Ancestral Nv.53** (13.600 vida, queda de bambu telegrafada raio 12,0 / 220 de dano, ⚠ + círculo vermelho e braços erguidos; sair evita; deixa 3 brotos de bambu), Baú do Coração de Bambu selado (+3.100 moedas, 2 Poções Maiores, 1.550 XP), entrega +8.000 moedas/+4.200 XP/2 Poções Maiores/2 elixires, patente **Olimpo**. Mapa/objetivo/inventário/save-load (inclusive load no meio da missão recriando guardiões restantes e posição no centro-sul) ligados.
- Receita **Véu de Asas de Lavanda**: 2 asas de lavanda + 1 fragmento + 1.500 moedas, +12 de dano e +60 de mana máxima permanentes, visível nas costas; objetivo aponta a bancada após Elísio sem bloquear a missão. Bancada com 23 receitas (título de materiais quebrado em 3 linhas; conferida na captura 160 sem corte, incluindo o botão de fechar).
- Asset novo: textura CC0 **"Forest Leaves 03"** de Dimitrios Savva (fotografia) e Rob Tuytel (processamento) (Poly Haven), MD5 `d407c7adebb2d943107eb91a30a9f909` conferido com a API, licença CC0 reconfirmada, registrada em ASSET_CREDITS.md (27 texturas CC0 no total). Personagens/chefes seguem low-poly original por código.
- Testes: importação headless OK; **1.079 verificações, 0 falhas** (44 novas). Capturas reais **155–160** geradas e inspecionadas (156/160 recapturadas após encurtar o aviso do telegrafo e quebrar o título da bancada; círculo vermelho visível na 156; mapa 158 e bancada 160 sem corte).
- XP sem farm: **134.631 XP** → nível **82** (981/3.290). Estrutura suporta nível 100; conteúdo ainda não leva até lá.
- Não testado: gameplay manual prolongado, Android/touch em aparelho real e RedMagic. APK continua bloqueado (sem templates/SDK neste ambiente). Próximo passo: novo território/missão após Olimpo ou receita com brotos de bambu, mantendo etapas verificáveis.

## Rodada 2026-12-09 — Vale das Cerejeiras / patente Apoteose / Armadura de Bambu

- Novo território **Vale das Cerejeiras** no centro-norte, entre as Ruínas do Amanhecer e os Sinais de goblins (centro ~(-30,-40), Santuário das Cerejeiras em (-24,-34), sem expandir limites nem reescalar o mapa): placa de cerejeira, trilha vindo do norte, solo florido, cerejeiras rosas, lago raso com pétalas, lanternas de pedra e Santuário das Cerejeiras com pilares rosados e portal. (O leste cogitado antes, entre Recife e Cânion, é ocupado pela parede norte do Cânion Âmbar; por isso o território foi realocado e conferido nas capturas, com exclusão da floresta aleatória na área.)
- Missão após Olimpo no quadro da Guilda: 3 garças de cerejeira Nv.51 (2.080 vida, 480 moedas/1.160 XP cada) + **Garça Ancestral Nv.55** (14.400 vida, tempestade de pétalas telegrafada raio 12,4 / 230 de dano, ⚠ + círculo vermelho e asas erguidas; sair evita; deixa 3 pétalas eternas), Baú do Coração das Cerejeiras selado (+3.300 moedas, 2 Poções Maiores, 1.650 XP), entrega +8.400 moedas/+4.400 XP/2 Poções Maiores/2 elixires, patente **Apoteose**. Mapa/objetivo/inventário/save-load (inclusive load no meio da missão recriando guardiões restantes e posição no centro-norte) ligados.
- Receita **Armadura de Bambu**: 2 brotos de bambu + 1 fragmento + 1.600 moedas, +13 de dano e +70 de vida máxima permanentes, visível no tronco e ombros; objetivo aponta a bancada após Olimpo sem bloquear a missão. Bancada com 24 receitas (conferida na captura 166 sem corte, incluindo o botão de fechar).
- Asset novo: textura CC0 **"Flower Scattered Gravel"** de Dimitrios Savva (Poly Haven), MD5 `1c33c6cdc3423453aafd57bb05a49a7e` conferido com a API, licença CC0 reconfirmada, registrada em ASSET_CREDITS.md (28 texturas CC0 no total). Personagens/chefes seguem low-poly original por código.
- Testes: importação headless OK; **1.123 verificações, 0 falhas** (44 novas). Capturas reais **161–166** geradas e inspecionadas (161–165 recapturadas após realocar o território para fora da parede do cânion; círculo vermelho visível na 162; mapa 164 e bancada 166 sem corte).
- XP sem farm: **148.061 XP** → nível **86** (1.011/3.450). Estrutura suporta nível 100; conteúdo ainda não leva até lá.
- Não testado: gameplay manual prolongado, Android/touch em aparelho real e RedMagic. APK continua bloqueado (sem templates/SDK neste ambiente). Próximo passo: novo território/missão após Apoteose ou receita com pétalas eternas, mantendo etapas verificáveis.

## Rodada 2026-12-09 — Vale das Orquídeas / patente Eternidade / Manto de Pétalas Eternas

- Novo território **Vale das Orquídeas** no centro-oeste, entre o Deserto das Miragens e a Masmorra (centro ~(-58,-8), Santuário das Orquídeas em (-52,-2), sem expandir limites nem reescalar o mapa): placa de orquídea, trilha vindo do Deserto, solo de floresta, orquídeas roxas/rosas, lago, lanternas de pedra e Santuário das Orquídeas com pilares roxos e portal. (Os locais cogitados antes caíam sobre o rio em x=34 e sobre a praia da Costa das Marés; o território foi realocado e conferido nas capturas.)
- Missão após Apoteose no quadro da Guilda: 3 libélulas de orquídea Nv.53 (2.200 vida, 500 moedas/1.220 XP cada) + **Libélula Ancestral Nv.57** (15.500 vida, vendaval de orquídeas telegrafado raio 12,8 / 240 de dano, ⚠ + círculo vermelho e asas erguidas; sair evita; deixa 3 asas de orquídea), Baú do Coração das Orquídeas selado (+3.500 moedas, 2 Poções Maiores, 1.750 XP), entrega +8.800 moedas/+4.600 XP/2 Poções Maiores/2 elixires, patente **Eternidade**. Mapa/objetivo/inventário/save-load (inclusive load no meio da missão recriando guardiões restantes e posição no centro-oeste) ligados.
- Receita **Manto de Pétalas Eternas**: 2 pétalas eternas + 1 fragmento + 1.800 moedas, +14 de dano e +70 de mana máxima permanentes, visível nas costas; objetivo aponta a bancada após Apoteose sem bloquear a missão. Bancada com 25 receitas (botões em uma linha; conferida na captura 172 sem corte, incluindo o botão de fechar).
- Asset novo: textura CC0 **"Forest Ground 04"** de Rob Tuytel (fotografia/processamento) e Rico Cilliers (ajuste menor) (Poly Haven), MD5 `6ad9df4d731a238299806f739a26af83` conferido com a API, licença CC0 reconfirmada, registrada em ASSET_CREDITS.md (29 texturas CC0 no total). Personagens/chefes seguem low-poly original por código.
- Testes: importação headless OK; **1.167 verificações, 0 falhas** (44 novas). Capturas reais **167–172** geradas e inspecionadas (167–171 recapturadas após realocar o território para fora do rio/praia; círculo vermelho visível na 168; mapa 170 e bancada 172 sem corte).
- XP sem farm: **162.171 XP** → nível **90** (1.081/3.610). Estrutura suporta nível 100; conteúdo ainda não leva até lá.
- Não testado: gameplay manual prolongado, Android/touch em aparelho real e RedMagic. APK continua bloqueado (sem templates/SDK neste ambiente). Próximo passo: novo território/missão após Eternidade ou receita com asas de orquídea, mantendo etapas verificáveis.

## Rodada 2026-12-09 — Colinas dos Girassóis / patente Ômega / Asas da Libélula Ancestral

- Novo território **Colinas dos Girassóis** a sudoeste, entre a Masmorra e o Planalto Astral (centro ~(-58,58), Santuário dos Girassóis em (-52,64), sem expandir limites nem reescalar o mapa): placa de girassol, trilha, solo de grama, girassóis altos, lago raso, colmeias douradas e Santuário dos Girassóis com pilares e portal. (O leste cogitado antes caía sobre o rio da Vila do Rio Claro e a parede do Cânion Âmbar; o território foi realocado e conferido nas capturas.) Correção incluída: o objetivo da missão das Orquídeas dizia "centro-leste" e agora diz centro-oeste, como o território.
- Missão após Eternidade no quadro da Guilda: 3 abelhas douradas Nv.55 (2.350 vida, 520 moedas/1.280 XP cada) + **Abelha Rainha Ancestral Nv.59** (16.400 vida, enxame dourado telegrafado raio 13,2 / 250 de dano, ⚠ + círculo vermelho e asas erguidas; sair evita; deixa 3 favos dourados), Baú do Coração dos Girassóis selado (+3.700 moedas, 2 Poções Maiores, 1.850 XP), entrega +9.200 moedas/+4.800 XP/2 Poções Maiores/2 elixires, patente **Ômega**. Mapa/objetivo/inventário/save-load (inclusive load no meio da missão recriando guardiões restantes e posição no sudoeste) ligados.
- Receita **Asas da Libélula Ancestral**: 2 asas de orquídea + 1 fragmento + 2.000 moedas, +15 de dano e +80 de mana máxima permanentes, visíveis nas costas; objetivo aponta a bancada após Eternidade sem bloquear a missão. Bancada com 26 receitas (conferida na captura 178 sem corte, incluindo o botão de fechar).
- Asset novo: textura CC0 **"Sparse Grass"** de Amal Kumar (Poly Haven), MD5 `5d0aba796e1b5882555161c16b10ee9d` conferido com a API, licença CC0 reconfirmada, registrada em ASSET_CREDITS.md (30 texturas CC0 no total). Personagens/chefes seguem low-poly original por código.
- Testes: importação headless OK; **1.211 verificações, 0 falhas** (44 novas). Capturas reais **173–178** geradas e inspecionadas (recapturadas após realocar o território para fora do rio/parede do cânion; círculo vermelho do enxame visível na 174; mapa 176 e bancada 178 sem corte).
- XP sem farm: **176.961 XP** → nível **94** (1.191/3.770); faltam 22.029 XP para o nível 100. Estrutura suporta nível 100; conteúdo ainda não leva até lá.
- Não testado: gameplay manual prolongado, Android/touch em aparelho real e RedMagic. APK continua bloqueado (sem templates/SDK neste ambiente). Próximo passo: novo território/missão após Ômega ou receita com favos dourados, mantendo etapas verificáveis.

## Rodada 2026-12-09 — Pedreira de Ametista / patente Alfa / Armadura de Favos Dourados

- Novo território **Pedreira de Ametista** no centro-oeste, entre o Deserto das Miragens e o Vale das Cerejeiras (centro ~(-58,-42), Santuário de Ametista em (-52,-36), sem expandir limites nem reescalar o mapa): placa de ametista, trilha, solo rochoso, aglomerados de cristais roxos, blocos de pedra cortados e Santuário de Ametista com pilares e arco. (O local cogitado antes, ao sul entre o Pântano Sombrio e as Cataratas de Safira, caía dentro do Pântano; o território foi realocado e conferido nas capturas, com exclusão da floresta aleatória na área.)
- Missão após Ômega no quadro da Guilda: 3 golems de ametista Nv.57 (2.500 vida, 540 moedas/1.340 XP cada) + **Colosso de Ametista Ancestral Nv.61** (17.500 vida, avalanche de ametista telegrafada raio 13,6 / 260 de dano, ⚠ + círculo vermelho e braços erguidos; sair evita; deixa 3 núcleos de ametista), Baú do Coração de Ametista selado (+3.900 moedas, 2 Poções Maiores, 1.950 XP), entrega +9.600 moedas/+5.000 XP/2 Poções Maiores/2 elixires, patente **Alfa**. Mapa/objetivo/inventário/save-load (inclusive load no meio da missão recriando guardiões restantes e posição no centro-oeste) ligados.
- Receita **Armadura de Favos Dourados**: 2 favos dourados + 1 fragmento + 2.100 moedas, +16 de dano e +80 de vida máxima permanentes, visível no tronco e ombros; objetivo aponta a bancada após Ômega sem bloquear a missão. Bancada com 27 receitas (conferida na captura 184 sem corte, incluindo o botão de fechar).
- Asset novo: textura CC0 **"Rocky Terrain 03"** de Amal Kumar (Poly Haven), MD5 `09fc27f99a2ff9438b82d8f347dc0306` conferido com a API, licença CC0 reconfirmada, registrada em ASSET_CREDITS.md (31 texturas CC0 no total). Personagens/chefes seguem low-poly original por código.
- Testes: importação headless OK; **1.255 verificações, 0 falhas** (44 novas). Capturas reais **179–184** geradas e inspecionadas (recapturadas após realocar o território para fora do Pântano Sombrio; círculo vermelho da avalanche visível na 180; mapa 182 e bancada 184 sem corte).
- XP sem farm: **192.431 XP** → nível **98** (1.341/3.930); faltam 6.559 XP para o nível 100. Estrutura suporta nível 100; conteúdo ainda não leva até lá.
- Não testado: gameplay manual prolongado, Android/touch em aparelho real e RedMagic. APK continua bloqueado (sem templates/SDK neste ambiente). Próximo passo: novo território/missão após Alfa ou receita com núcleos de ametista, mantendo etapas verificáveis.

## Rodada 2026-12-09 — Mirante do Arco-Íris / patente Beta / Coroa de Ametista / nível 100 sem farm

- Novo território **Mirante do Arco-Íris** ao norte, entre os Vales da Aurora e o Monte Prisma (centro ~(0,-121), Santuário do Arco-Íris em (5,-126), sem expandir limites nem reescalar o mapa): placa, trilha vindo da Cidade de Lúmina, solo de grama/pedra, arcos coloridos do arco-íris, poças, flores coloridas e Santuário do Arco-Íris com pilares e arco. Dois pinheiros nevados da Aurora que caíam na área foram realocados para oeste.
- Missão após Alfa no quadro da Guilda: 3 fadas do arco-íris Nv.59 (2.650 vida, 560 moedas/1.400 XP cada) + **Rainha das Fadas Ancestral Nv.63** (18.500 vida, chuva do arco-íris telegrafada raio 14,0 / 270 de dano, ⚠ + círculo vermelho e asas erguidas; sair evita; deixa 3 asas de arco-íris), Baú do Coração do Arco-Íris selado (+4.100 moedas, 2 Poções Maiores, 2.000 XP), entrega +10.000 moedas/+5.200 XP/2 Poções Maiores/2 elixires, patente **Beta**. Mapa/objetivo/inventário/save-load (inclusive load no meio da missão recriando guardiões restantes e posição no norte central) ligados.
- Receita **Coroa de Ametista**: 2 núcleos de ametista + 1 fragmento + 2.200 moedas, +17 de dano e +80 de mana máxima permanentes, visível na cabeça; objetivo aponta a bancada após Alfa sem bloquear a missão. Bancada com 28 receitas (conferida na captura 190 sem corte, incluindo o botão de fechar; título de materiais ganhou linha própria para as moedas).
- Asset novo: textura CC0 **"Aerial Grass Rock"** de Rob Tuytel (Poly Haven), MD5 `e920ce36afd0abff000b8366d3d768d3` conferido com a API, licença CC0 reconfirmada, registrada em ASSET_CREDITS.md (32 texturas CC0 no total). Personagens/chefes seguem low-poly original por código.
- Testes: importação headless OK; **1.301 verificações, 0 falhas** (46 novas). Capturas reais **185–190** geradas e inspecionadas (185/186/189 recapturadas por enquadramento; círculo vermelho da chuva visível na 186; mapa 188 e bancada 190 sem corte).
- XP sem farm: 192.431 + 3×1.400 + 4.700 + 2.000 + 5.200 = **208.531 XP**, acima dos 198.990 necessários — **o conteúdo agora leva ao nível 100 jogando, sem farm** (verificado em teste partindo do nível 98 com 1.341 XP e jogando a missão inteira; XP excedente não acumula no teto).
- Não testado: gameplay manual prolongado, Android/touch em aparelho real e RedMagic. APK continua bloqueado (sem templates/SDK neste ambiente). Próximo passo: receita com asas de arco-íris, novo território/missão após Beta, balanceamento ou build Android, mantendo etapas verificáveis.

## Rodada 2026-12-09 — Auditoria/polimento pós-Beta / Asas do Arco-Íris

- **Receita Asas do Arco-Íris** (usa as asas da Rainha das Fadas): 2 asas de arco-íris + 1 fragmento + 2.300 moedas, +18 de dano e +90 de vida máxima permanentes, visíveis nas costas com penas coloridas; recusa sem materiais e não fabrica duas vezes. Bancada agora com **29 receitas**. Objetivo textual, marcador/feixe e mapa apontam a bancada após Beta (antes o objetivo pós-Beta era genérico e o feixe sumia com tudo concluído).
- **Auditoria de UI**: o inventário de fim de jogo tem dezenas de linhas e transbordava o painel fixo — agora inventário e bancada têm **rolagem** (roda do mouse/arrastar), botões da bancada subiram de fonte 7 para 13 com altura legível e o título de materiais não corta mais à direita.
- **Auditoria de docs**: trechos desatualizados corrigidos (progressão/XP e "o que falta" ainda citavam nível 37/78 e patentes antigas; o conteúdo sem farm é 208.531 XP e fecha o nível 100).
- Asset novo: textura CC0 **"Cobblestone Floor 03"** de Rob Tuytel (Poly Haven), MD5 `d5e23f634ea666527747ea22734d1984` conferido com a API, licença CC0 reconfirmada, registrada em ASSET_CREDITS.md (**33 texturas CC0** no total), aplicada ao piso da praça da Cidade de Lúmina. Personagens/chefes seguem low-poly original por código (simples, não AAA).
- Testes: importação headless OK; **1.318 verificações, 0 falhas** (17 novas: objetivo/marcador/feixe pós-Beta, receita/recusa/consumo/efeitos/visível/não duplicar, inventário, rolagem, 29 receitas, fonte legível e save/load das asas). Capturas reais **191–196** geradas e inspecionadas (191 bancada rolada até a receita nova sem corte, 192 asas equipadas no Mirante, 193 inventário de fim de jogo rolável com a praça texturizada ao fundo, 194 objetivo pós-Beta na vila, 195 mapa com marcador na bancada, 196 cidade nível 100/Beta).
- Não testado: gameplay manual prolongado, Android/touch em aparelho real e RedMagic. APK continua bloqueado (sem templates/SDK neste ambiente). Rótulos do mapa se sobrepõem em alguns pontos (muitas regiões). Próximo passo: novo território/missão após Beta, balanceamento fino ou build Android, mantendo etapas verificáveis.

## Rodada 2026-12-09 — Jardim das Borboletas Azuis / patente Gama

- Novo território **Jardim das Borboletas Azuis** a noroeste, entre as Ruínas do Amanhecer e os Picos Gelados (centro ~(-64,-74), Santuário das Borboletas em (-58,-68), sem expandir limites nem reescalar o mapa): placa azul, trilha vindo das Ruínas, solo de grama texturizado, lago raso com vitórias-régias, hortênsias azuis, árvores floridas azuis e Santuário das Borboletas com pilares, arco e luz. (As posições cogitadas antes, ao sudeste, caíam sobre o Pântano Sombrio/Cânion Âmbar; o território foi realocado e conferido nas capturas. A região vizinha das Ruínas/Picos aparece ao fundo — o mapa está denso.)
- Missão após Beta no quadro da Guilda (pós-nível 100): 3 borboletas azuis Nv.61 (2.850 vida, 580 moedas/1.460 XP cada) + **Borboleta Monarca Ancestral Nv.65** (19.800 vida, vendaval de escamas azuis telegrafado raio 14,4 / 280 de dano, ⚠ + círculo vermelho e asas erguidas; sair evita; deixa 3 escamas de borboleta), Baú do Coração das Borboletas selado (+4.300 moedas, 2 Poções Maiores, 2.100 XP), entrega +10.400 moedas/+5.400 XP/2 Poções Maiores/2 elixires, patente **Gama**. Mapa/objetivo/inventário/save-load (inclusive load no meio da missão recriando guardiões restantes e posição no noroeste) ligados. Escamas ficam como material para receita futura.
- Asset novo: textura CC0 **"Leafy Grass"** de Charlotte Baglioni (Poly Haven), MD5 `0dbc071e91d6905edfcfbe8eb785a1ab` conferido com a API, licença CC0 reconfirmada, registrada em ASSET_CREDITS.md (reutilizada; **33 texturas CC0 distintas** no total). Personagens/chefes seguem low-poly original por código (simples, não AAA).
- Testes: importação headless OK; **1.351 verificações, 0 falhas** (33 novas). Capturas reais **197–202** geradas e inspecionadas (197 entrada/santuário, 198 vendaval telegrafado com círculo vermelho, 199 borboletas e santuário, 200 mapa com Borboletas, 201 baú do coração, 202 inventário/patente Gama).
- Não testado: gameplay manual prolongado, Android/touch em aparelho real e RedMagic. APK continua bloqueado (sem templates/SDK neste ambiente). Próximo passo: receita com escamas de borboleta, novo território/missão após Gama, balanceamento fino ou build Android, mantendo etapas verificáveis.

## Rodada 2026-12-09 — Terraço dos Ipês / patente Delta / Manto de Escamas Azuis

- Receita **Manto de Escamas Azuis** (usa as escamas da Borboleta Monarca): 2 escamas de borboleta + 1 fragmento + 2.400 moedas, +19 de dano e +90 de mana máxima permanentes, visível nas costas; recusa sem materiais e não fabrica duas vezes. Bancada agora com **30 receitas**. Objetivo textual, marcador/feixe e mapa apontam a bancada após Gama (antes da missão nova, sem bloquear o quadro da Guilda).
- Novo território **Terraço dos Ipês** ao sul, entre o Pântano Sombrio e as Cataratas de Safira (centro ~(62,88), Santuário dos Ipês em (67,93), sem expandir limites nem reescalar o mapa): placa de ipê, trilha vindo do Pântano, solo de grama/terra texturizado, degraus de terraço, pétalas amarelas, ipês floridos e santuário com pilares e arco. As regiões vizinhas (Pântano/Safira/Cânion) aparecem ao fundo — o mapa está denso.
- Missão após Gama no quadro da Guilda (pós-nível 100): 3 tucanos de ipê Nv.63 (3.050 vida, 600 moedas/1.520 XP cada) + **Tucano Ancestral Nv.67** (21.100 vida, chuva de flores de ipê telegrafada raio 14,8 / 290 de dano, ⚠ + círculo vermelho e asas erguidas; sair evita; deixa 3 penas de ipê), Baú do Coração dos Ipês selado (+4.500 moedas, 2 Poções Maiores, 2.200 XP), entrega +10.800 moedas/+5.600 XP/2 Poções Maiores/2 elixires, patente **Delta**. Mapa/objetivo/inventário/save-load (inclusive load no meio da missão recriando guardiões restantes e posição no sul) ligados. Penas de ipê ficam como material para receita futura.
- Asset novo: textura CC0 **"Grass Path 3"** de Rob Tuytel (Poly Haven), MD5 `c4a7eb198fdc7773e56abd8b640a98c8` conferido com a API, licença CC0 reconfirmada, registrada em ASSET_CREDITS.md (**34 texturas CC0 distintas** no total). Personagens/chefes seguem low-poly original por código (simples, não AAA).
- Testes: importação headless OK; **1.396 verificações, 0 falhas** (45 novas: objetivo/marcador/feixe da receita, recusa/consumo/efeitos/visível/não duplicar, 30 receitas, missão, guardiões/chefe, baú selado, telegrafado dentro/fora do círculo, recompensas, patente Delta, inventário, save/load e load no meio da missão). Capturas reais **203–208** geradas e inspecionadas (203–205/207 recapturadas pelo sul após a câmera cair dentro do Pântano/árvore; círculo vermelho visível na 204; mapa 206 e bancada 208 sem corte).
- Não testado: gameplay manual prolongado, Android/touch em aparelho real e RedMagic. APK continua bloqueado (sem templates/SDK neste ambiente). Próximo passo: receita com penas de ipê, novo território/missão após Delta, balanceamento fino ou build Android, mantendo etapas verificáveis.

- **Claro das Hortênsias** (centro-sul, entre a Floresta do Despertar e o Bosque de Bambu): missão após Delta com 3 jaguatiricas de hortênsia Nv.65 (3.250 de vida) e a **Jaguatirica Ancestral Nv.69** (22.400 de vida; salto floral telegrafado, raio 15,2, 300 de dano; sair do círculo evita; deixa 3 garras de hortênsia), Baú do Coração das Hortênsias selado (+4.700 moedas, 2 Poções Maiores, 2.300 XP), entrega +11.200 moedas/+5.800 XP e patente **Épsilon**. Receita **Coroa de Penas de Ipê** (2 penas de ipê + 1 fragmento + 2.500 moedas, +20 de dano e +100 de vida máxima, visível na cabeça; bancada com 31 receitas). Solo com textura CC0 "Forest Ground 06" (Poly Haven, 35ª textura distinta). Testes: **1.441 verificações, 0 falhas**; capturas reais 209–214.
- **Vale das Dálias** (oeste, entre a Masmorra do Rei Caído e o Claro das Hortênsias): missão após Épsilon com 3 beija-flores de dália Nv.67 (3.450 de vida) e o **Beija-flor Ancestral Nv.71** (23.700 de vida; chuva de pétalas telegrafada, raio 15,6, 310 de dano; sair do círculo evita; deixa 3 penas de dália), Baú do Coração das Dálias selado (+4.900 moedas, 2 Poções Maiores, 2.400 XP), entrega +11.600 moedas/+6.000 XP e patente **Zeta**. Receita **Luvas de Garras de Hortênsia** (2 garras de hortênsia + 1 fragmento + 2.600 moedas, +21 de dano e +100 de mana máxima, visíveis nas mãos; bancada com 32 receitas). Solo com textura CC0 "Forest Leaves 02" (Poly Haven). Testes: **1.486 verificações, 0 falhas**; capturas reais 215–220.

- **Lago das Magnólias** (sul, entre o Bosque de Bambu e o Bosque Lunar): missão após Zeta com 3 flamingos de magnólia Nv.69 (3.650 de vida) e o **Flamingo Ancestral Nv.73** (25.100 de vida; vendaval de magnólias telegrafado, raio 16,0, 320 de dano; sair do círculo evita; deixa 3 penas de magnólia), Baú do Coração das Magnólias selado (+5.100 moedas, 2 Poções Maiores, 2.500 XP), entrega +12.000 moedas/+6.200 XP e patente **Eta**. Receita **Manto de Penas de Dália** (2 penas de dália + 1 fragmento + 2.700 moedas, +22 de dano e +110 de vida máxima, visível nas costas; bancada com 33 receitas). Solo com textura CC0 "Yellow Flower Mulch" (Poly Haven, 37ª textura distinta; contagem corrigida — "Leafy Grass" reutilizada não conta duas vezes). Testes: **1.531 verificações, 0 falhas**; capturas reais 221–226.

## Rodada 2026-12-09 — Bosque das Camélias / patente Teta / Leque de Penas de Magnólia

- Receita **Leque de Penas de Magnólia** (usa as penas do Flamingo Ancestral): 2 penas de magnólia + 1 fragmento + 2.800 moedas, +23 de dano e +110 de mana máxima permanentes, visível nas costas; recusa sem materiais e não fabrica duas vezes. Bancada agora com **34 receitas**. Objetivo textual, marcador/feixe e mapa apontam a bancada após Eta, sem bloquear a missão nova.
- Novo território **Bosque das Camélias** a sudoeste, entre as Colinas dos Girassóis e o Lago Espelhado (centro ~(-64,78), Santuário das Camélias em (-58,84), sem expandir limites nem reescalar o mapa): placa de camélia legível com E, trilha, solo de folhas texturizado, lago raso com vitórias-régias, camélias vermelhas/rosas/brancas, arbustos floridos e santuário com pilares, arco e luz. (O leste cogitado antes caía sobre o moinho/Campos do Vento e foi descartado após inspeção das capturas; regiões vizinhas aparecem ao fundo — o mapa está denso.)
- Missão após Eta no quadro da Guilda (pós-nível 100): 3 cisnes de camélia Nv.71 (3.850 vida, 680 moedas/1.760 XP cada) + **Cisne Ancestral Nv.75** (26.500 vida; vendaval de camélias telegrafado raio 16,4 / 330 de dano, ⚠ + círculo vermelho e asas erguidas; sair evita; deixa 3 penas de camélia), Baú do Coração das Camélias selado (+5.300 moedas, 2 Poções Maiores, 2.600 XP), entrega +12.400 moedas/+6.400 XP/2 Poções Maiores/2 elixires, patente **Teta**. Mapa, objetivo/feixe, inventário e save/load ligados, incluindo load no meio da missão recriando guardiões restantes e preservando a posição no sudoeste. Penas de camélia ficam como material para receita futura.
- Asset novo: textura CC0 **"Leaves Forest Ground"** de Dimitrios Savva/Dario Barresi (Poly Haven), baixada de verdade (1.135.712 bytes), MD5 `6e9cd579b50046182663e3ab33681fc8` conferido com a API, licença CC0 reconfirmada, registrada em ASSET_CREDITS.md (**38 texturas CC0 distintas** no total). Personagens/chefes seguem low-poly original por código (simples, não AAA).
- Testes: importação headless OK; **1.576 verificações, 0 falhas** (45 novas: objetivo/marcador/feixe da receita, recusa/consumo/efeitos/visível/não duplicar, 34 receitas, missão, guardiões/chefe, baú selado, telegrafado dentro/fora do círculo, recompensas, patente Teta, inventário, save/load e load no meio da missão). Capturas reais **227–232** geradas e inspecionadas (227 entrada, 228 vendaval com círculo vermelho, 229 cisnes/santuário, 230 mapa com Camélias, 231 baú/santuário, 232 bancada com a receita nova sem corte).
- Não testado: gameplay manual prolongado, Android/touch em aparelho real e RedMagic. APK continua bloqueado (sem templates/SDK neste ambiente). Próximo passo: receita com penas de camélia, novo território/missão após Teta, balanceamento fino ou build Android, mantendo etapas verificáveis.

## Rodada 2026-12-09 — Pomar das Gardênias / patente Iota / Manto de Penas de Camélia

- Receita **Manto de Penas de Camélia**: 2 penas de camélia + 1 fragmento + 2.900 moedas, +24 de dano e +120 de vida máxima permanentes, visível nas costas; recusa sem materiais e não fabrica duas vezes. Bancada agora com **35 receitas**. Objetivo/marcador/feixe apontam a bancada após Teta, sem bloquear a missão nova.
- Novo território **Pomar das Gardênias** a leste, entre a Costa das Marés e a Selva Esmeralda (centro ~(84,-58), Santuário das Gardênias em (90,-52), sem expandir limites nem reescalar o mapa): placa legível com E, trilha, solo de caminho de grama texturizado, lago raso com vitórias-régias, gardênias brancas/creme, arbustos floridos e santuário com pilares, arco e luz. (A posição inicial sobre o Cânion Âmbar foi descartada após inspeção das capturas; mapa denso, regiões vizinhas ao fundo.)
- Missão após Teta no quadro da Guilda (pós-nível 100): 3 pavões de gardênia Nv.73 (4.050 vida, 700 moedas/1.820 XP cada) + **Pavão Ancestral Nv.77** (28.100 vida; vendaval de gardênias telegrafado raio 16,8 / 340 de dano, ⚠ + círculo vermelho e asas erguidas; sair evita; deixa 3 penas de gardênia), Baú do Coração das Gardênias selado (+5.500 moedas, 2 Poções Maiores, 2.700 XP), entrega +12.800 moedas/+6.600 XP/2 Poções Maiores/2 elixires, patente **Iota**. Mapa, objetivo/feixe, inventário e save/load ligados, incluindo load no meio da missão recriando guardiões restantes e preservando a posição no leste.
- Asset novo: textura CC0 **"Grass Path 2"** de Rob Tuytel (Poly Haven), baixada de verdade (716.010 bytes), MD5 `48cebe95af233211c9469a9bfe2f42f2` conferido com a API, licença CC0 reconfirmada, registrada em ASSET_CREDITS.md (**39 texturas CC0 distintas**). Personagens/chefes seguem low-poly original por código (simples, não AAA).
- Testes: importação headless OK; **1.621 verificações, 0 falhas** (45 novas: objetivo/marcador/feixe da receita, recusa/consumo/efeitos/visível/não duplicar, 35 receitas, missão, guardiões/chefe, baú selado, telegrafado dentro/fora do círculo, recompensas, patente Iota, inventário, save/load e load no meio da missão). Capturas reais **233–238** geradas e inspecionadas (233 entrada, 234 vendaval com círculo vermelho, 235 pavões/santuário, 236 mapa com Gardênias, 237 baú/santuário, 238 bancada com a receita nova sem corte).
- Não testado: gameplay manual prolongado, Android/touch em aparelho real e RedMagic. APK continua bloqueado (sem templates/SDK neste ambiente). Próximo passo: receita com penas de gardênia, novo território/missão após Iota, balanceamento fino ou build Android.

## Rodada 2026-12-09 — Recanto das Figueiras / patente Capa / Diadema de Penas de Gardênia

- Receita **Diadema de Penas de Gardênia**: 2 penas de gardênia + 1 fragmento + 3.000 moedas, +25 de dano e +130 de vida máxima permanentes, visível na cabeça; recusa sem materiais e não fabrica duas vezes. Bancada agora com **36 receitas**. Objetivo/marcador/feixe apontam a bancada após Iota, sem bloquear a missão nova.
- Novo território **Recanto das Figueiras** a leste, entre o Recife Coralino e o Cânion Âmbar (centro ~(96,40), Santuário das Figueiras em (102,46), sem expandir limites nem reescalar o mapa): placa legível com E, trilha descendo do Recife, solo de folhas texturizado, lago raso com vitórias-régias, figueiras com frutos roxos, arbustos floridos e santuário com pilares, arco e luz. Mapa denso: Recife ao norte e Cânion ao sul aparecem ao fundo; um bloco de pedra do cânion fica no fundo do enquadramento do baú.
- Missão após Iota no quadro da Guilda (pós-nível 100): 3 araras de figueira Nv.75 (4.250 vida, 720 moedas/1.880 XP cada) + **Arara Ancestral Nv.79** (29.800 vida; vendaval de penas telegrafado raio 17,2 / 350 de dano, ⚠ + círculo vermelho e asas erguidas; sair evita; deixa 3 penas de arara), Baú do Coração das Figueiras selado (+5.700 moedas, 2 Poções Maiores, 2.800 XP), entrega +13.200 moedas/+6.800 XP/2 Poções Maiores/2 elixires, patente **Capa**. Mapa, objetivo/feixe, inventário e save/load ligados, incluindo load no meio da missão recriando guardiões restantes e preservando a posição no leste. Penas de arara ficam como material para receita futura.
- Asset novo: textura CC0 **"Forest Leaves 04"** de Rob Tuytel (Poly Haven), baixada de verdade (423.500 bytes), MD5 `4ab1368d2d0d7fee652caa5f71f706bf` conferido com a API, licença CC0 reconfirmada, registrada em ASSET_CREDITS.md (**40 texturas CC0 distintas**). Personagens/chefes seguem low-poly original por código (simples, não AAA).
- Testes: importação headless OK; **1.666 verificações, 0 falhas** (45 novas: objetivo/marcador/feixe da receita, recusa/consumo/efeitos/visível/não duplicar, 36 receitas, missão, guardiões/chefe, baú selado, telegrafado dentro/fora do círculo, recompensas, patente Capa, inventário, save/load e load no meio da missão). Capturas reais **239–244** geradas e inspecionadas (239 entrada com araras, 240 vendaval telegrafado com círculo/aviso, 241 araras e santuário, 242 mapa com Figueiras, 243 jogador no Recanto diante do objetivo do baú — baú no limite do enquadramento, atrás do bloco do cânion —, 244 bancada com a receita nova).
- Não testado: gameplay manual prolongado, Android/touch em aparelho real e RedMagic. APK continua bloqueado (sem templates/SDK neste ambiente). Próximo passo: receita com penas de arara, novo território/missão após Capa, balanceamento fino ou build Android.

## Rodada 2026-12-09 — Charco dos Cogumelos / patente Lambda / Asas de Arara Ancestral

- Receita **Asas de Arara Ancestral**: 2 penas de arara + 1 fragmento + 3.100 moedas, +26 de dano e +140 de vida máxima permanentes, visíveis nas costas (penas vermelhas/azuis/douradas); recusa sem materiais e não fabrica duas vezes. Bancada agora com **37 receitas**. Objetivo/marcador/feixe apontam a bancada após Capa, sem bloquear a missão nova. (Correção na rodada: o toast da entrega das Figueiras dizia +12.800 moedas; o valor somado é +13.200 — toast corrigido.)
- Novo território **Charco dos Cogumelos** a centro-oeste, entre a Masmorra do Rei Caído e o Vale das Dálias (centro ~(-50,44), Santuário dos Cogumelos em (-40,50), sem expandir limites nem reescalar o mapa): placa legível com E, trilha descendo da Masmorra, solo musgoso texturizado, poças do charco, cogumelos gigantes e cogumelos luminosos e santuário com pilares-cogumelo, arco e luz. Mapa denso: Masmorra ao norte, Planalto/Girassóis a oeste e Dálias a leste aparecem ao fundo das capturas.
- Missão após Capa no quadro da Guilda (pós-nível 100): 3 cogumelos vagantes Nv.77 (4.450 vida, 740 moedas/1.920 XP cada) + **Rei Cogumelo Ancestral Nv.81** (30.600 vida; explosão de esporos telegrafada raio 17,6 / 360 de dano, ⚠ + círculo vermelho e braços erguidos; sair evita; deixa 3 esporos luminosos), Baú do Coração dos Cogumelos selado (+5.900 moedas, 2 Poções Maiores, 2.800 XP), entrega +13.600 moedas/+7.000 XP/2 Poções Maiores/2 elixires, patente **Lambda**. Mapa, objetivo/feixe, inventário e save/load ligados, incluindo load no meio da missão recriando guardiões restantes e preservando a posição no centro-oeste. Esporos luminosos ficam como material para receita futura.
- Asset novo: textura CC0 **"Moss Wood"** de Rob Tuytel (Poly Haven), baixada de verdade (915.794 bytes), MD5 `3de94c0b72a86b272335c3726dfc705b` conferido com a API, licença CC0 reconfirmada, registrada em ASSET_CREDITS.md (**41 texturas CC0 distintas**). Personagens/chefes seguem low-poly original por código (simples, não AAA).
- Testes: importação headless OK; **1.711 verificações, 0 falhas** (45 novas: objetivo/marcador/feixe da receita, recusa/consumo/efeitos/visível/não duplicar, 37 receitas, missão, guardiões/chefe, baú selado, telegrafado dentro/fora do círculo, recompensas, patente Lambda, inventário, save/load e load no meio da missão). Capturas reais **245–250** geradas e inspecionadas (245 entrada do charco, 246 explosão de esporos telegrafada com círculo/aviso, 247 cogumelos e santuário, 248 mapa com Cogumelos, 249 baú do Coração dos Cogumelos, 250 bancada com a receita nova).
- Não testado: gameplay manual prolongado, Android/touch em aparelho real e RedMagic. APK continua bloqueado (sem templates/SDK neste ambiente). Próximo passo: receita com esporos luminosos, novo território/missão após Lambda, balanceamento fino ou build Android.

## Rodada 2026-12-09 — Clareira das Azaleias (mantida) + visual com modelos 3D reais CC0

- **Mudança de direção:** a rodada de território foi interrompida pelo usuário ("parecendo Roblox", quer nível AAA). O conteúdo já implementado e testado foi mantido íntegro em vez de revertido: receita **Manto de Esporos Luminosos** (2 esporos + 1 fragmento de cristal + 3.200 moedas → +27 dano/+150 mana, capa visível; bancada com **38 receitas**), território **Clareira das Azaleias** realocado do candidato nordeste (72,-94) — que sobrepunha o piso da Selva Esmeralda — para o sudeste-central (centro (72,34), Santuário das Azaleias (75,35), entre Recife Coralino e Cânion Âmbar), missão após Lambda com 3 veados de azaleia Nv.79 (4.650 vida, 760 moedas/1.980 XP) + **Veado Ancestral das Azaleias Nv.83** (31.600 vida; pisada floral telegrafada raio 18,0/370 de dano; deixa 3 chifres de azaleia), Baú do Coração das Azaleias (+6.100 moedas, 2 Poções Maiores, 2.900 XP), entrega +14.000 moedas/+7.200 XP/2 Poções Maiores/2 elixires, patente **Mu**. Textura CC0 nova "Forest Ground 01" (Rob Tuytel, Poly Haven, MD5 conferido): **42 texturas CC0 distintas**. Sem capturas dedicadas da Clareira (numeração reaproveitada para antes/depois do visual).
- **Modelos 3D reais baixados e integrados (todos CC0, créditos em ASSET_CREDITS.md):** KayKit Adventurers (Knight = protagonista animado Idle/Walking/Running/ataque; Mage/Rogue/Barbarian = NPCs), KayKit Skeletons (Skeleton_Minion = esqueletos inimigos), Kenney Nature Kit (árvores de todo o mapa + rochas/arbustos/cogumelos da floresta inicial), Kenney Fantasy Town Kit (barracas/lanternas/carroças na praça e na vila). Só o visual trocou: colisões, labels, telegrafos, dicionários e save não mudaram.
- **Renderização:** sol mais forte com sombras em 4 splits e blur, tonemap ACES, glow, névoa/ambiente reajustados e mapas PBR reais (normal + ARM do Poly Haven, MD5 conferidos) nos solos/praça que já usavam as difusas correspondentes (leafy_grass, grass_ground, forest_floor, cobblestone_floor_03, forrest_ground_01, brown_planks_03).
- **Tentativas de download registradas:** KayKit via GitHub/codeload OK (API do GitHub deu 403 por rate limit; org inexistente deu 404); Kenney direto do site OK (link assinado); Quaternius via itch.io funciona, mas o Stylized Nature MegaKit tem 99 MB e não foi integrado; Poly Haven modelos acessíveis via API, mas o glTF 1K de `coast_rocks_01` tem .bin de 19 MB (pesado demais, não integrado); OpenGameArt acessível (HTTP 200), sem integração nesta rodada.
- **Honestidade:** isto ainda **não é AAA**. Chefes e a maioria dos inimigos, casas/prédios e a maior parte da decoração das regiões continuam low-poly original por código; os modelos novos são estilizados (KayKit/Kenney), não fotorrealistas. Falta para AAA de verdade: modelos/texturas de alta fidelidade em tudo, animações em todos os inimigos/chefes, iluminação global/SSAO (renderer Compatibility não suporta), LOD/streaming e otimização medida em aparelho.
- Testes: importação headless OK; **1.756 verificações, 0 falhas**. Capturas antes/depois nas mesmas cenas **251–256** geradas e inspecionadas (251/254 floresta inicial, 252/255 cidade, 253/256 chefe Rei Cogumelo; nas "depois" os equipamentos fabricados do protagonista foram ocultados só na captura para o modelo aparecer).
- Não testado: gameplay manual prolongado, Android/touch em aparelho real e RedMagic (inclusive FPS com os modelos novos). APK continua bloqueado (sem templates/SDK neste ambiente).

## Rodada visual 2 (2026-12-09) — prédios medievais, dungeon, PBR completo e assets do NOVA

- **Prédios reais KayKit Medieval Hexagon (CC0):** casas/prédios da Cidade de Lúmina e da Vila do Rio Claro e castelo da Guilda substituem as caixas por código, mantendo colisões originais (`assets/models/kaykit_medieval/`).
- **Props KayKit Dungeon Remastered (CC0):** barris, caixas, banners, mesa/cadeira, pilares e baú dourado no interior da Masmorra do Rei Caído, sem colisão nova.
- **Esqueletos com variantes:** Minion/Warrior/Mage/Rogue do KayKit Skeletons (CC0), sorteados por inimigo.
- **PBR completo:** mapas normal/ARM baixados para os 36 solos restantes (72 arquivos, MD5 conferido) — todas as 42 texturas difusas agora têm relevo/oclusão/rugosidade.
- **Assets do Project NOVA (autorização do Lissandro):** conífera e árvore de folhas largas (CC BY 4.0, Dari), Tree Small 02 e Fern 02 e rochas com musgo (CC0, Poly Haven) e Stone Pack (CC BY 4.0, ashkan.fancy), copiados sem alterar o NOVA e creditados em `ASSET_CREDITS.md`.
- **Capturas:** 257–262 em `files/` do objetivo (cidade, guilda, vila, masmorra, esqueletos, floresta).
- **Testes:** suíte completa 1.756 verificações, 0 falhas; importação headless OK.
- **Honestidade:** continua estilizado, não AAA de estúdio nem fotorrealista. Chefes, maioria dos inimigos/animais e decoração de muitas regiões seguem low-poly por código. Não testado em aparelho/Android/RedMagic; APK segue bloqueado neste ambiente.

## Rodada visual 3 (2026-12-09) — chefes Quaternius, guilda fechada viva, cidade viva e grama 3D

- **Chefes/inimigos com modelos animados Quaternius (CC0):** 27 modelos baixados do dataset Hugging Face `codepawl/quaternius-glb` (licença CC0 conferida no `LICENSES.md` do dataset; créditos em `ASSET_CREDITS.md`). Troca visual em 32 tipos: slime, morcego, Ogro/ciclope, sapo, espírito/fantasma, Golem de Gelo/yeti, espectro, Rei Caído/esqueleto, Dragão Ancestral, caranguejo, Leviatã/tubarão, Serpente, Titã/demônio, cervos (Aurora/Azaleias), treants/árvore, Unicórnio/cavalo, mariposas/vespas, pandas, libélulas/abelhas, abelhas/vespas, aranha de sal, Basilisco/cobra e cogumelos (guardas e Rei). Só visual: gameplay, labels, telegrafos, indicadores e save intactos. Animais de fazenda ambientes (vaca/ovelha/cavalo/porco/galinha) na Vila e nos Campos. Continuam low-poly por código: lobos, onça/jaguatirica, raposa, grifos, corujas, falcões, fênix, hidra, quimera, minotauros, esfinge, sirenas, garças, cisnes, pavões, araras, tucanos, flamingos, beija-flores, borboletas, fadas, salamandras, escorpiões, lagartos, gárgulas e golems de pedra — sem modelo gratuito adequado encontrado nesta rodada.
- **Vegetação/rochas reais espalhadas:** árvores (Kenney/NOVA), samambaias CC0 e rochas com musgo/pedras em 13 regiões (Campos, Pântano, Picos, Lago Espelhado, Monte Prisma, Recife, Labirinto, Planície de Sal, Ruínas de Marfim, Cataratas, Lavanda, Bambu, Cogumelos).
- **Guilda como local fechado (pedido do Lissandro):** porta no castelo da Guilda (E) leva a salão interior jogável (sob a cidade, câmera aproxima lá dentro): chão de tábuas PBR, tapete, paredes com lambril/vigas/janelas quentes, balcão com canecas/papéis/sino, prateleiras de garrafas, banners, pilares, quadro de missões interno, lareira com fogo/partículas/luz quente, mesas/cadeiras/barris/caixas KayKit Dungeon e porta de saída. **Atendente Lina no balcão** entrega missões novas e recebe missões concluídas pelo mesmo fluxo real da Mestra Helena/quadro (Helena continua fora, sem quebrar testes/save). **10 aventureiros vivos** dentro: 4 sentados nas mesas bebendo/conversando (animação de sentar + balões de fala rotativos em pt-BR), 2 no quadro escolhendo missão, 1 no balcão falando com a Lina, 1 bebendo na lareira e 2 andando pelo salão.
- **Cidade mais viva:** poço de Lúmina, bancos na fonte, cercas margeando a estrada, braseiro aceso com luz, placa de direções, caixas/barris/arbustos/carroça/lanternas extras e 2 moradores andando/conversando (praça e estrada).
- **Grama e flores 3D (pedido do Lissandro):** tufos/flores Kenney Nature Kit (CC0) baixados e instanciados com MultiMesh — **4.742 instâncias** em 10 áreas verdes, sem colisão, fora de estrada/praça/rio/interiores, culling por distância por área.
- **Capturas:** 263–278 em `files/` do objetivo (slime, dragão, Rei Cogumelo, vila com animais, campos/pântano com decor, leviatã/tubarão, serpente, interior da guilda balcão/mesas/quadro/lareira, praça viva, porta da guilda, grama/flores na floresta e nos campos; antes da grama: 263/267).
- **Testes:** importação headless OK; suíte completa **1.765 verificações, 0 falhas** (novas: aventureiros presentes, interações da guilda, entrar/sair, atendente entrega/recebe missão pelo fluxo real, save/load dentro da guilda, contagem de grama instanciada).
- **Honestidade:** continua estilizado, não AAA de estúdio nem fotorrealista. Interior da guilda é um salão subterrâneo teleportado (como a masmorra), não o interior literal do modelo do castelo. Balões de fala são textos rotativos, sem conversa com IA. Não testado em aparelho/Android/RedMagic (inclusive FPS com grama/chefs novos); APK segue bloqueado neste ambiente. Próxima fila do Lissandro: mecânicas, poderes, quantidade de mana e mapas completos.

## Rodada 2026-12-09 — mecânicas/poderes/mana/mapas + estruturas/dungeons/controles/inimigos

- **Mecânicas completadas:** fôlego (stamina 100: correr drena, regenera), dash/esquiva com i-frames (C, toque duplo em Shift, botão mobile, B no controle; custo 25 de fôlego, cooldown 0,7s), bloqueio ativo (X/LB/LT/botão Defesa: -65% de dano drenando fôlego), efeitos de status (queimadura 5/s e veneno 6/s nos inimigos, lentidão -45% de velocidade; jogador pode queimar/envenenar/ficar lento por sapo/serpente/aranha, golem/lobo da neve, salamandra/fênix/lava), números de dano flutuantes, contador de combo, tremida de câmera ao derrotar, descanso com restauração total no Cristal de Salvamento, fogueira do acampamento e Altar Antigo. Combate corpo a corpo/projétil, IA perseguir/retornar/atacar, telegrafos de chefe, loot, economia, poções, morte/respawn e save/load já existiam e foram mantidos.
- **Poderes por classe com cooldown e tiers:** Guerreiro Golpe Giratório (10 mana, 6s, aplica lentidão), Mago Rajado Arcano (16 mana, 5s, 3–5 orbes que queimam), Assassino Avanço Sombrio (8 mana, 4s, dash + veneno no alvo mais perto). Tier 1–5 por nível (Nv1–19 … Nv81–100) aumenta dano/orbes. Barra de habilidade e de fôlego na HUD com números de vida/mana/fôlego e tempo de recarga.
- **Mana (quantidade):** máxima = 50 + 6/nível + 40 se mago + 10/compra na loja (+ itens fabricados por cima). Mago nível 1/50/100: 90/384/684. Regeneração = (2,2 + 0,04/nível)/s × classe (mago ×1,4, assassino ×1,1, guerreiro ×0,9), metade em combate com inimigo por perto, Manto de Penas ×2,2. Poção de mana nova (+50, tecla H, 40 moedas na Loja da Mira, botão mobile).
- **Mapas completos:** lista única de regiões testável (46 regiões nomeadas dentro dos limites do mundo), interiores marcados no mapa (Guilda, Caverna, Masmorra e, após descobrir, Cripta/Toca), rosa dos ventos, legenda e bússola no topo da HUD apontando o objetivo atual com direção e distância.
- **Estruturas pelo mundo:** Torre de Vigia abandonada com baú de saque, Ponte do Rio de madeira sobre o rio ao sul, Acampamento dos Caçadores com tendas e fogueira de descanso, Altar Antigo com bênção restauradora.
- **Dungeons escondidas:** Cripta Escondida atrás das rochas a sudoeste da floresta (salão, corredor, sala dos guardas com 3 Guardas da Cripta Nv.18 + arqueiro, baú dourado selado com recompensa, saída, save/load dentro) e Toca dos Goblins sob os Sinais de goblins (2 goblins da toca, baú selado, saída). Props KayKit Dungeon CC0 já creditados.
- **Variedade de inimigos:** 8 arquétipos novos com modelos animados CC0 (Quaternius/KayKit já creditados) e comportamentos próprios — Rato Veloz (rápido), Aranha Venenosa, Vespa Caçadora (voadora), Ciclope Tanque (resiste a empurrão), Arqueiro Esqueleto (atira projétil e recua), Fantasma Invocador (chama ratos), Cogumelo Explosivo (pavio + explosão), Demônio Bruto — espalhados por regiões/cripta/toca, com variantes elite (escala maior, nome dourado, atributos e bônus de moedas). Continuam low-poly por código os animais sem modelo gratuito adequado (lobos, felinos, aves etc.).
- **Controles (teclado/mouse/controle/mobile):** tela de ajuda F1/Start/botão ❔ documenta os três esquemas. Teclado WASD/Shift/Espaço/C/X/F/Q/E/R/T/G/H/I/M/F5/F9; mouse clique ataca, meio interage, direito+arrastar câmera, rodinha zoom; controle analógicos mover/câmera, A pular, B dash, X atacar, Y interagir, RB habilidade, LB/LT bloquear, RT atacar, D-pad mapa/inventário/poções, Start ajuda, Back salvar; mobile joystick + botões (atacar/habilidade/pular/esquiva/defesa/usar/poções/mapa/inventário/salvar/ajuda) e câmera por arrasto. Loja foca o primeiro item para D-pad/teclado. Testado por simulação automatizada de eventos dos três esquemas; **teste físico no RedMagic/controle Machenike continua pendente do Lissandro**.
- **Capturas:** 279–289 em `files/` do objetivo (mapa completo, HUD na guilda, floresta, bússola, entrada/interior da cripta, toca, interface mobile, tela de controles, estruturas, grupo de inimigos variados).
- **Testes:** importação headless OK; suíte completa **1.850 verificações, 0 falhas**.
- **Honestidade:** continua estilizado, não AAA de estúdio. Dungeons escondidas são interiores subterrâneos teleportados (como guilda/masmorra). Não testado em aparelho/Android/RedMagic/controle físico; APK segue bloqueado neste ambiente.

## Rodada 2026-12-09 — 5 dungeons de portal, segundo poder, HUD 3 barras e progressão por nível

- **Mais 2 dungeons por portal (5 no total):** Forja Abissal Nv.60 (portal laranja nas Terras Cinzentas; guardas Diabrete de Brasa, chefe Senhor da Forja Nv.68 com modelo de dragão Quaternius CC0; baú dá 5.200 moedas, 4.800 XP e **3 escamas de dragão** para a Lâmina do Dragão T3 da Ferraria) e Corredor Glacial Nv.75 (portal azul nos Picos Gelados; Morcegos Glaciais, chefe Colosso do Gelo Nv.84; baú dá 7.500 moedas, 7.000 XP e **3 fragmentos astrais** para o Cajado Astral T3). Mesmo fluxo das anteriores: entrar pelo portal, derrotar 4 guardas + chefe, baú selado, portal de saída aparece ao concluir; mapa marca os 5 portais; save/load dentro e fora.
- **Segundo poder por classe (V / clique no analógico direito / botão Poder 2 no touch):** Guerreiro Escudo de Guerra (escudo + dano ao redor), Mago Nova Arcana (explosão que queima), Assassino Chuva de Adagas (projéteis perfurantes em leque), Necromante Dreno Sombrio (dano em área drenando vida), Curandeiro Bênção Restauradora (cura grande + dano em mortos-vivos), Arqueiro Tiro Carregado (flecha perfurante de dano alto). Custo de mana, cooldown e tiers 1–5 por nível, com VFX de partículas.
- **HUD limpa (pedido do Lissandro):** só **3 barras finas** (10px) no canto — vida vermelha, **mana azul** e **estamina branca**. XP e cooldowns viraram número/ícone pequeno, sem barra extra. A estamina branca drena ao correr, rolar/dash e esquivar (e ao bloquear), regenera, esmaece quando cheia e aparece ao drenar.
- **Progressão de atributos por nível/classe:** além de +12 de vida máxima e +6 de mana máxima por nível, cada classe ganha por nível dano, defesa %, estamina máxima e (assassino/arqueiro) velocidade — ex.: Guerreiro Nv.100 acumula +34,65 de dano, +14,85% de defesa e +79,2 de estamina; Mago foca dano; Assassino foca estamina/velocidade. Recalculado por delta a partir de base+nível+classe+equipamento (save/load e Ferraria sem duplicar). Toast de level up detalha os ganhos e o inventário (I) abre com painel de status: nível/XP, dano, defesa, estamina, velocidade e regen. de mana.
- **Aves:** tentativa nova em fontes gratuitas — coruja animada CC0 encontrada no GitHub (Vuena), mas o conteúdo clonado foi bloqueado pela verificação de segurança do ambiente e **não foi integrado**; grifo/coruja/falcão/fênix/garça/cisne/pavão/flamingo seguem low-poly por código.
- **Capturas:** 316–324 em `files/` do objetivo (portal da Forja, interior com o Senhor da Forja, portal Glacial, Nova Arcana, mapa com 5 portais, HUD 3 barras, estamina drenando, painel de status, level up).
- **Testes:** importação headless OK; suíte completa **2.042 verificações, 0 falhas** (dungeons novas entrar/objetivo/baú com material/saída, segundo poder das 6 classes, HUD exatamente 3 barras/cores/dreno correndo e esquivando, atributos em níveis 1/50/100 por classe, save/load e Ferraria sem duplicar bônus, defesa de nível reduzindo dano).
- **Honestidade:** continua estilizado, não AAA. Interiores de portal são salas subterrâneas teleportadas. Não testado em aparelho/Android/RedMagic; APK segue bloqueado neste ambiente.

## Rodada 2026-12-09 — árvore de habilidades, estrelas, menu limpo, interiores e aves

- **Árvore de habilidades por classe (K / botão touch "✦ Hab." / clique analógico esquerdo):** 3 ramos (Poder 1, Poder 2, Utilidade) com nós de custo, pré-requisito e nível máximo; efeitos reais (+10% de efeito/rank, cooldown/mana menores, Mestre +25% e +1 projétil/invocação ou +raio, Vigor/Guarda/Passos). Estatísticas gastáveis: vida, mana, estamina, defesa, dano, velocidade (máx. 20 cada).
- **Pontos de habilidade:** missão +3, chefe +5, elite +3, inimigo comum +1 a cada 5 abates. Saldo na HUD (✦), na árvore e no menu de personagem. **Reset** com confirmação devolve todos os pontos (árvore + estatísticas) sem duplicar bônus; save/load preserva pontos/nós/alocações.
- **Equipamentos 1–5 estrelas:** catálogo da Ferraria expandido para 60 itens (arma/armadura 1–5★ × 6 classes), IDs antigos preservados (T1=1★, T2=3★, T3=5★). Mais estrelas = atributos melhores e preço maior; 1–3★ compráveis, 4–5★ forjados com materiais. **Drops no mundo** com chances por estrela (comum 8%/4%/1,5%/0,4%/0,1%; elite e chefe melhores), caixa colorida por raridade + label; coletar entra no inventário (duplicado vira moedas).
- **Menu PERSONAGEM/INVENTÁRIO limpo (I):** dois painéis, personagem 3D girável com slots ao redor, grade 6×5 de quadrados com ícone/estrelas/quantidade (vazios só contorno), detalhe só do item selecionado e status essenciais. Sem informações desnecessárias na HUD/menus.
- **Estabelecimentos com interior:** Ferraria do Tom, Loja da Mira, Estalagem do Descanso (Rosa) e Oficina do Bram agora são entrados por porta, com atendente e tarefa dentro (comprar/forjar, comprar, descansar/salvar, fabricar), além da Guilda. Save/load dentro/fora preserva posição e interior.
- **Aves com modelo real:** coruja, falcão, garça, flamingo, cisne, pavão e águias CC0 do 3DAssets.dev (geradas por IA segundo o manifesto, estáticas, sem bater de asas); Fênix é águia tingida por falta de modelo CC0 adequado. Ver `ASSET_CREDITS.md`.
- **Balanceamento simulado:** `balance_report()` simula XP 1→100 (198.990), os 5 portais no nível/equipamento esperados (tempo de abate, golpes até morrer parado) e economia (recompensas pagam o conjunto 5★); nenhuma parede impossível evidente nas hipóteses documentadas no código.
- **HUD mobile:** layout responsivo retrato/paisagem conferido em capturas simuladas (720×1280 e 1280×720).
- **Testes:** suíte completa **2.102 verificações, 0 falhas**. Capturas 325–335.
- **Honestidade:** estilizado, não AAA; interiores são salas subterrâneas teleportadas; aves estáticas; APK bloqueado; Android/RedMagic/controle físico não testados em aparelho.

## Rodada 2026-12-09 — casas entradas, aves animadas, playtest longo e visual das 60 peças

- **Casas dos moradores entradas por porta:** 9 casas (5 na Cidade de Lúmina, 4 na Vila do Rio Claro) com interior simples (mesa/cadeiras, cama, baú) e morador dentro conversando com fala própria. Save/load dentro/fora preserva casa e posição.
- **Aves animadas por código:** modelos CC0 seguem estáticos (sem rig de asas), mas voam com balanço de corpo/modelo + sobe-desce; amplitude cheia nas voadoras e leve nas de chão. Não é bater de asas de verdade.
- **Playtest automatizado longo:** guilda (teclado) → portal (gamepad, objetivo completo e saída) → Ferraria (touch) → árvore/reset → equipamento 5★ → menu (gamepad), sem travar.
- **Visual próprio das 60 peças:** forma por classe/slot e cor/tamanho/brilho/ornamentos por estrela na arma/armadura equipadas, na prévia do menu e no drop no mundo; ícone próprio na grade (símbolo por classe/slot, ornamento por estrela, fundo por raridade, borda da classe). Sem asset novo.
- **Testes:** suíte completa **2.143 verificações, 0 falhas**. Capturas 336–341.
- **Honestidade:** estilizado, não AAA; interiores teleportados; APK bloqueado; Android/RedMagic/controle físico não testados.

## Rodada 2026-12-09 — mundo gigante e explorável

- **Expansão:** centros das 46 regiões escalados 5,5× com layout local preservado (nada esticou); mundo ~1.120 × 1.420 unidades (antes 224 × 278). Floresta → Cidade: 550u.
- **Entre regiões:** 62 estradas longas, vegetação/rochas no caminho e nos vazios, 10 Santuários da Estrada (descanso) e 24 encontros de estrada.
- **Travessia:** andar 7,0 / correr 12,5 u/s, fôlego drenando menos; viagem rápida pelo mapa (M, clique) só para região já visitada.
- **Save:** antigo migra a posição; novo guarda `world_scale` e regiões visitadas.
- **Desempenho medido (não é FPS):** malhas visíveis na Cidade 4.252 → 1.267 com culling reforçado, mesmo com mais malhas no total (9.875 → 11.695).
- **Testes:** suíte completa **2.156 verificações, 0 falhas**. Capturas 342–345.
- **Honestidade:** vazios entre regiões ainda mais simples que as regiões; estilizado, não AAA; APK bloqueado; aparelho não testado.

## Rodada 2026-12-09 — vazios exploráveis: lugares descobríveis, terreno variado e travessia completa

- **18 lugares descobríveis nos vazios** (encostados nas estradas, longe dos aglomerados): ruínas com pilares e cristal, acampamento com fogueira (descanso), lago com ponte de madeira, mirante em colina com bandeira, tesouros vigiados por 2 inimigos (o baú só abre depois de derrotá-los: moedas + Poção Maior, sem duplicar) e bosque fechado com cogumelos luminosos. Descoberta por proximidade (16u): toast na hora e losango dourado com o nome **no mapa só depois de visitar**; examinar rende 120 moedas na primeira vez. Save/load preserva descobertas e baús abertos.
- **Terreno variado nos vazios:** 8 manchas de solo/textura reaproveitando texturas CC0 já creditadas (pradaria, campo seco, rochedo e lagoa), longe de estradas/regiões, só visuais (sem colisão nova, sem quebrar estradas/save).
- **Conectividade corrigida:** o grafo das 62 estradas deixava 5 regiões isoladas (41/46); `_connect_road_components()` liga os componentes mais próximos — agora **63 estradas, 46/46 regiões alcançáveis a pé**.
- **Travessia medida (`traversal_report()`, Dijkstra pelo grafo de estradas):** Floresta do Despertar → Gardênias (extremo mais distante) = **1.976u em 12 regiões, ~158s correndo** (12,5 u/s), com **5 Santuários da Estrada no caminho** — sem beco sem saída.
- **Testes:** suíte completa **2.180 verificações, 0 falhas** (+24: tipos/distância dos POIs, descoberta e mapa, descanso no acampamento, baú vigiado bloqueado/liberado/sem duplicar, save/load, terreno, travessia). Capturas 346–351.
- **Honestidade:** POIs são estruturas procedurais por código (sem asset novo); vazios seguem mais simples que as regiões; estilizado, não AAA; APK bloqueado; Android/RedMagic/controle físico não testados em aparelho.

## Rodada 2026-12-09 — vida nas estradas, menu corrigido, nomes de monstros e auditoria de assets do NOVA

- **Viajantes:** 3 caravanas móveis nas estradas longas (carroça com cavalo, toldo, carga e motorista): **mercador ambulante Seu Onofre** vende poções/materiais na estrada (preço maior que o da Loja da Mira, sem precisar voltar à cidade), **Comboio da Vila** aceita escolta até o fim da estrada (+450 moedas/+100 XP, uma vez) e **Caravana dos Peregrinos** conversa. A interação acompanha a caravana em movimento; posições salvam no save.
- **Eventos de estrada:** 3 **emboscadas** com guardas (recompensa ao limpar, sem duplicar), **Vera, caçadora de tesouros** num mirante com baú vigiado (+500 moedas e 1 Elixir) e **exploradores** nos acampamentos/bosques dos POIs conversando. Save/load preserva emboscadas, comboio, baú e caravanas.
- **Trilhas secundárias:** faixa estreita de terra ligando cada POI à estrada principal e POIs próximos entre si, sem quebrar o grafo 46/46.
- **Bug do menu corrigido (captura 341):** a placa da armadura 5★ cobria rosto/corpo e as ombreiras eram esferas gigantes; agora placa proporcional ao torso, ombreiras em tamanho normal, prévia do menu com orientação certa e arma sem atravessar o personagem (captura 360 limpa; 341 regenerada).
- **Nome dos monstros:** aparece uma vez ao chegar perto (fade in, ~3s), some com fade e não reaparece enquanto continuar perto; só volta se sair do raio (22u) e se aproximar de novo. Ao tomar dano, nome+HP reaparece brevemente.
- **Auditoria de assets do NOVA:** não há .zip no clone (packs já extraídos). Dos 23 packs `thirdparty` + `earth/textures/models`, o que combina com fantasia já estava usado (vegetação/rochas) e nesta rodada entraram arbusto de conífera (earth_bastille, Dari CC BY), Crimson Katana cravada nas ruínas (Dari CC BY) e textura Rock Face 03 (Poly Haven CC0). O restante é sci-fi (estações, armas, robôs, alienígenas, cidade futurista), shader de upscaling ou material invisível — tabela completa no STATUS do objetivo.
- **Testes:** suíte completa **2.213 verificações, 0 falhas**. Capturas 352–360.
- **Honestidade:** caravanas/props procedurais por código (sem asset novo além dos do NOVA); estilizado, não AAA; APK bloqueado; Android/RedMagic/controle físico não testados em aparelho.

**Atmosfera + Asset Library (2026-12-09):** ciclo dia/noite jogável com
Sky3D (MIT, nuvens/estrelas/lua, céu de São Paulo), clima por região
(chuva/neve com partículas e som), música ambiente sintetizada
(exploração/cidade/combate, volume na ajuda F1), descanso avança até
07:00, save preserva hora/clima/volume. Equipamento travado por classe
(equipar/inventário/ferraria/drops/save). Grama texturizada densa
(SimpleGrassTextured), partículas com textura Kenney, impactos e passos
Kenney CC0, chefes com fase 2 a 50% de vida. Suíte: 2.267 verificações,
0 falhas. Estilizado, não AAA; APK bloqueado; aparelho não testado.

**Natação + montaria + biblioteca massiva (2026-12-09):** nadar no rio,
no mar da Costa e nos lagos dos POIs (velocidade menor, Shift nada rápido,
fôlego drena e sem fôlego perde vida, splash ao entrar/sair); cavalo
Quaternius CC0 chamável/montável com **J** ou botão touch 🐴 (galope com
Shift gastando fôlego, desmonta na água/interior, posição salva).
Downloads em volume sem login, qualidade máxima: Stylized Nature MegaKit
Standard da Quaternius (CC0, 68 modelos — árvores/arbustos/flores/rochas
integrados ao mundo), Pixel Fantasy (208 GLB CC0) e Painterly Fantasy
(34 GLB CC0) do freegameassets (props integrados na cidade/vila, resto
biblioteca em `assets/models/freegameassets/`), addons da Godot Asset
Library em `assets/library/` (Terrain3D, ProtonScatter, água SSR,
Weather, GLoot, Dialogue Manager, Music Controller — MIT, biblioteca
para integração futura). Suíte: 2.284 verificações, 0 falhas. Capturas
369–372. Estilizado, não AAA; APK bloqueado; aparelho não testado.

**Biblioteca itch.io + vegetação densa + 2,9 GB (2026-12-09):** packs CC0
baixados sem login do itch.io (KayKit completo, Quaternius MegaKits
Standard de vila/props/outfits/bestiário, animações universais, Godot
Skies, 400 Sounds Pack) em `assets/library/itch/` (zips + extraídos,
`.gdignore`). Vegetação densificada em **todas as 46 regiões** (30
árvores + 26 arbustos/flores + 16 samambaias + 12 rochas por região) e
nas estradas (passo de 7u). **Tamanho medido: `assets/` = 2,9 GB**
(3.070.480.479 bytes), acima do mínimo de 2 GB pedido. Capturas
373–374 (antes: 371). Suíte segue 2.284 verificações, 0 falhas.

Rodada 389–394: Deserto limpo (areia no lugar certo — 35 planos de chão
de região corrigidos para o mundo gigante; sem árvore verde no bioma,
só cactos/árvore morta/oásis), animação de morte/queda dos inimigos,
especializações de classe (12, Nv.20+, na árvore K), pinguins/morcego/
outfits/props da biblioteca, céu Genshin (Sky3D cumulus/cirrus densos +
64 nuvens fofas 3D que acompanham o jogador, sempre visíveis de dia) e
paisagem das referências (penhascos azul-acinzentados, árvores grandes
laranja/rosa/amarelas, pedras lisas, cercas de madeira nas estradas).
Downloads hi-res sem login: Poly Haven/ambientCG 4K, Kenney 35 packs,
OpenGameArt/game-icons — `assets/` ≈ 6,6 GB (biblioteca `.gdignore`
não entra no APK até integrar). Testes: 2.379 verificações, 0 falhas.

Rodada 395–398: céu anime original (shader próprio: azul vivo saturado com
gradiente até o horizonte, nuvens cumulus grandes/fofas com sombra azulada
+ 64 nuvens 3D, pôr do sol quente, noite estrelada; Sky3D segue movendo
sol/lua), gradação de cor sem neon (saturação 1,28), solos principais com
texturas **4K** Poly Haven CC0 (10 conjuntos diff/nor/arm em
`assets/textures_hires/`, VRAM+mipmaps), ruínas reais OGA 3TD (CC0) com
textura de pedra 4K + Kenney Graveyard/Castle (CC0) e monstros Kenney
texturizados nas Ruínas, skybox Kenney CC0 de fallback. Auditoria
anti-blocky: pinheiro ciano/arbustos/tufos Kenney sem textura substituídos
por Quaternius texturizado; monstros OGA chapados ficaram fora. Escala
grande mantida (mundo não encolhe p/ KayKit) e troca de protagonista
preparada (`swap_protagonist_visual`, altura humana 1,8 m) p/ o personagem
do NOVA. `assets/` ≈ 7,1 GB. Testes: 2.391 verificações, 0 falhas.
Capturas 395–398.

## Rodadas 403–410
Props/placas/santuários chapados trocados por modelos texturizados (339;
santuários 10/10). Céu com 170 nuvens 3D grandes + cumulus maior/denso.
Verticalidade: 324 penhascos/paredes gigantes, anel de montanhas, 7
estruturas gigantes, Vala Profunda com ponte jogável e terraço em degraus.
Capturas 403–410.
Profundidade espalhada: 6 valas/cânions com ponte, 7 terraços, rochas
gigantes escuras com textura 4K, nuvens cumulus esparsas com volume
(grandes no horizonte, pequenas no alto) e 5 montanhas escaláveis até
o topo (rampa em espiral, platô gramado, recompensa, cachoeira/lago).
Capturas 411–417; suíte 2.418 verificações, 0 falhas.

## Rodada 418–421 — montanha suavizada, água anime, qualidade máxima
Núcleo das 5 montanhas escaláveis suavizado: 5 camadas por montanha com
platô gramado (grama ambientCG Grass004 4K CC0 integrada da biblioteca
hi-res), tint claro azul-acinzentado, pedras/árvores amarelas nas bordas;
rampa em espiral com 50 apoios de pedra (Rock064 4K CC0) até o chão, sem
flutuar. Água anime original (`assets/water_anime/anime_water.gdshader`):
azul profundo→turquesa, ondas/brilho e modo cachoeira, aplicada em 20
superfícies (lagos das montanhas, cachoeiras com espuma/margem arenosa 4K,
rios das valas, lagos POI e Lago Espelhado). Qualidade máxima: MSAA 8x
(3D/2D) + FXAA, anisotropia 16x, sombras 8192, resolução/capturas
1920×1080. Capturas 418–421; suíte 2.430 verificações, 0 falhas.

## Rodada 422–425 — bordas irregulares, lagos, auditoria do prompt
Platôs das 5 montanhas escaláveis elípticos/deslocados/girados por camada,
com 490 rochas (Rock058 4K ambientCG CC0 integrada), arbustos,
samambaias, grama alta e flores nas bordas quebrando o formato de disco;
grama Grass001 4K ambientCG CC0 alternando com Grass004. Margem dos
lagos das montanhas baixa e com vãos (água visível, enquadrada nas
capturas 422–424 em 1920×1080 MSAA). Auditoria do prompt mestre:
reputação na Guilda (+25 ao entregar missão/patente, títulos, bônus de
venda), facções jogáveis Guilda/Caçadores/Moradores (tecla U, reputação
por facção; Ordem do Eclipse hostil), venda de itens na Loja da Mira
(botões VENDER poção/erva/fragmento, preço com bônus), respawn de
criaturas selvagens após 45 s longe do jogador (chefes/missão não) e
carregamento por regiões com região ativa/contadores sobre o culling
existente. Save/load preserva reputação/facção/vendas. Suíte 2.446
verificações, 0 falhas (tests-422.log).

## Rodada 426–429 — horizonte visível, nuvens altas, platô orgânico
Causa do horizonte plano encontrada e corrigida: o anel de montanhas
ficava além do alcance da câmera (far 600) e era escondido pelo
culling. Agora camera.far=1800, nós Horizon* isentos do culling,
picos mais altos com topo nevado Snow010A 4K (ambientCG CC0 integrada
da biblioteca hi-res) e 36 colinas verdes na frente dos picos
(profundidade). Nuvens 3D mais altas (mín. 92 m) e suaves (emissão
baixa, base azulada). Platôs das montanhas com lóbulo lateral
orgânico e laterais da rampa com terra úmida Ground037 4K (ambientCG
CC0 integrada). Capturas 426–429 em 1920×1080; suíte 2.457
verificações, 0 falhas (tests-426.log).

## Rodada 429–430 — picos distantes texturizados
Picos/anel/colinas do horizonte com textura 4K + normal forte
(Rock058/Rock064 ambientCG CC0 nos picos, Ground110 4K ambientCG CC0
integrada da biblioteca hi-res e Grass001 nas colinas) e 48 ombros
rochosos laterais quebrando a silhueta. Capturas 429 (nuvens altas
recapturada) e 430 (picos texturizados) em 1920×1080; 431 não gerou
(timeout de captura). Suíte 2.461 verificações, 0 falhas (tests-429.log).

## Rodada 431–433 — nuvens suaves, rochas próximas, hi-res novo, renderização
Nuvens 3D mais altas (mín. 128 m), menores e com material suave
translúcido sem cel shading (a bolha dura do toon saiu), tufos
alongados. Núcleos das 5 montanhas escaláveis com pedra 4K neutra
Rock058/Rock064 (sem laje azul chapada de perto), saias de
terra/pedra sob os platôs escondendo a borda de disco e grama dos
platôs menos neon. Biblioteca hi-res integrada de verdade:
Ground054 (areia dos lagos), PavingStones153 (calçamento da praça)
e Planks037A (madeira de pontes/cercas), todos ambientCG CC0 4K com
normal — 20 conjuntos hi-res. Renderização em qualidade máxima sem
simplificar: sombras direcionais até 280 m com splits ajustados,
blur menor e glow softlight (renderer Compatibility; MSAA 8x +
FXAA + anisotropia 16x + 1920×1080 mantidos). Sketchfab: aguardando
os 19 modelos baixados com a conta do Lissandro para integrar sem
simplificação. Suíte 2.472 verificações, 0 falhas (tests-431.log).

## Rodada 437–439 — Vale Dourado (referência estilo Genshin do Lissandro)
Nova região de destaque ao sul da Floresta do Despertar, na direção da
referência enviada (sem copiar arte/design): 5 terraços escaláveis por
rampas de terra em zigue-zague, faces de rocha quente bege-rosada
(Rock058 4K ambientCG CC0 tingida quente, normal suave), platôs
gramados verdes (Grass004/Grass001 4K), aglomerados de árvores de
outono laranja/amarelas (textura de folhas real) misturados a pinheiros
verde-escuros altos, 160 tufos de grama alta dourada em primeiro plano
(MultiMesh), 5 formações rochosas gigantes ao fundo e penhascos do
mundo tingidos quentes. Capturas 437–439 em 1920×1080 qualidade máxima
(16:18, luz quente). Suíte 2.491 verificações, 0 falhas
(tests-437.log). Honestidade: ainda longe do nível da referência —
terraços leem como faixas/caixas, sem textura pintada à mão nem
geometria autoral suave; personagem KayKit, não anime.

## Rodada 445–446 — Vila modular fundida + Campo Odyron
Vila modular Sketchfab (Satendra Saraswat, CC BY): as 10.339 malhas
foram fundidas por material em 9 malhas
(`tools/merge_vila_modular.py` → `modular_medieval_environment_merged.glb`),
sem simplificar geometria (562.755 triângulos preservados) nem perder
texturas. Entrou no mundo como Bairro Medieval a sudeste da Vila do
Rio Claro, com streaming por proximidade e colisão básica.
Campo Odyron (referência Anime Odyron do Lissandro, sem copiar
design/logo): grama alta densa em lâminas (9.000 tufos), pinheiros,
luz quente, nuvens rosadas, crânio de dragão gigante, moinho, castelo
branco de torres azuis/janelas acesas, praça com fonte e cerejeiras.
Capturas 445 (vila fundida) e 446 (campo) são previews isolados
1920×1080 — captura in-world estoura a RAM deste ambiente.
Suíte 2.507 verificações, 0 falhas (tests-446.log).

## Etapa 2 — visual cinematográfico espalhado (448)
Base de qualidade do vídeo de referência (sem copiar design): grama em
lâminas, relevo suave, densidade, lagoas e sombras espalhados pelas 46
regiões respeitando o bioma (107.952 tufos novos, 92 colinas, 367 props,
19 lagoas com shader de água). Grading cinematográfico com saturação
contida (0,94, sem neon) e névoa quente no pôr do sol. Suíte 2.518
verificações, 0 falhas (tests-448.log). Captura 448 é preview isolado
1920×1080 — in-world segue estourando a RAM deste ambiente.

## Etapa 3 — castelo/praça/fonte + anti-serrilhado (449)
Castelo do Campo Odyron virou modelo real KayKit Medieval (CC0) em escala
imponente com torres laterais, janelas acesas e estandartes; praça com
paving 4K, fonte em camadas com água do shader e jatos, lanternas quentes
e bancos; nuvens cumulus com mais tufos em camadas. Grading cinematográfico
mantido (saturação 0,94).
**Anti-serrilhado (pedido do Lissandro)**: grama trocou discard duro por
alpha-to-coverage com MSAA 8x + filtro anisotrópico no shader e lâmina mais
larga em 3 planos; materiais gerais com filtro anisotrópico e AA de
cobertura; copas lisas (pinheiro/comum/torcida/arbusto) ganharam detail de
folhas reais leafy_grass 4K (Poly Haven CC0) mantendo o recorte alpha.
Auditoria: MSAA 3D 8x ativo; FXAA de tela e MSAA 2D NÃO funcionam no
renderer Compatibility (avisos do Godot) — o AA real é MSAA 3D + cobertura.
Suíte 2.521 verificações, 0 falhas (tests-449.log). Captura 449 preview
isolado 1920×1080 conferida: castelo visível ao fundo, praça/fonte ficam
atrás da grama/colina neste enquadramento; pinheiros ainda escuros.

## Etapa 4 — Capital Imperial de Lúmina (450)
Cidade principal como reino/império: castelo imperial KayKit (46 m) atrás
da guilda com torres laterais, janelas acesas e estandartes; praça no meio
ampliada (anel paving 4K, fonte em camadas com jatos/lanternas/bancos);
avenidas pavimentadas N-S/L-O e 9 ruas ramificadas da praça para as
instalações ao redor (guilda, ferraria, loja, estalagem, casas; saída leste
rumo à Oficina do Bram na vila) com poste de placas; muralha circular de
tijolo 4K com ameias e 8 torres, portões sul/leste/oeste com vão livre;
distrito denso (mercado/igreja/quartel/casas KayKit), barracas, árvores
texturizadas/cerejeiras, grama em lâminas com AA nos jardins e luz quente.
Grading cinematográfico mantido (saturação 0,94). Gameplay/save intactos
(interagíveis não movidos). Suíte 2.527 verificações, 0 falhas
(tests-450.log). Captura 450 preview isolado 1920×1080 conferida (fonte,
praça, castelo e distrito visíveis; crânio herdado do preview à esquerda).

## Casas da capital texturizadas (451)
Casas KayKit usavam atlas de cor chapada (lisas). Shader novo
`assets/buildings/kaykit_detail.gdshader` aplicado em todo prédio
kaykit_medieval ao instanciar: mantém a cor do atlas e multiplica detalhe
4K triplanar classificado por cor — parede clara=tijolo Bricks097,
telhado colorido=telha RoofingTiles013A, madeira=tábuas Planks037A,
pedra=Rock058 (ambientCG CC0 já integrados/creditados). Regra permanente
do Lissandro registrada no GOAL.md: construção já entra texturizada em
alta qualidade, nunca lisa pra texturizar depois. Captura 451 preview
isolado conferida (tijolo nas paredes, grão de telha/madeira visível).

## Rodada 452/453 — telhados, moinho e HDRI (2026-12-09 noite)
- Cones amarelo/laranja chapados do atlas KayKit (quartel e torres) agora
  viram telha terracota dessaturada com detalhe 4K no shader
  `kaykit_detail.gdshader`; telhados cônicos procedurais da capital
  (castelo, muralha, portões) usam `_conical_roof()` com telha 4K + normal.
- Moinhos refeitos com `_build_windmill()`: torre de tijolo 4K, telhado
  cônico de telha, porta/janela e 4 pás de vela com tábuas 4K, moldura e
  travessas (Campo Odyron e Campos do Vento). Nada entra liso.
- Céu diurno HDRI real: DaySkyHDRI054A 4K (ambientCG, CC0, importado pelo
  Lissandro via Drive) em `assets/skies_hdri/`; de dia substitui o céu
  anime com luz ambiente/reflexo do panorama, à noite/pôr do sol volta o
  céu anime. Crédito em ASSET_CREDITS.md.
- Capturas 452 (telhados/moinho) e 453 (HDRI) em qualidade máxima;
  suíte: 2.531 verificações, 0 falhas.

## Rodada 461/462 — foco total capital: densidade, portas livres, fonte viva (2026-12-10)
- Ordem do Lissandro: foco total na capital primeiro, tudo a partir dela;
  só depois florestas/divisas/monstros. Nada fora da capital nesta rodada.
- Mercado vivo dentro da capital: 8 barracas Kenney CC0 + caixas/barris
  KayKit Dungeon com detalhe 4K + 4 carrinhos (28 itens); ruas cheias com
  lanternas/bancos/canteiros (40); jardins internos com +6 cerejeiras
  reais e flores/arbustos (118 no total); 12 NPCs de vida (mercadores,
  guardas dos portões/castelo, moradores, aventureiros, jardineira)
  conversáveis, sem mexer em missão/save.
- Auditoria de portas/acessos: guilda/loja/estalagem/ferraria + casas da
  cidade com caminho livre — nenhum centro de casa a menos de 15 m de uma
  entrada (9 entradas livres, check na suíte). Casa em frente à outra não
  bloqueia porta.
- Fonte jorra de verdade: 16 jatos de partículas em arco com gravidade da
  bacia superior à inferior + jato central alto + respingo e anéis de
  espuma na bacia (antes: cilindro estático). Disco amarelo que cobria a
  praça virou anel fino; FX de plano branco removido da fonte.
- DaySky segue céu de dia. Capturas 461 (capital densa, base completa) e
  462 (fonte próxima) 1920×1080. Suíte: 2.563 verificações, 0 falhas
  (tests-462.log).

## Rodada 472 — postos de guarda + nuvens de volta (2026-12-10)
- Correção do céu: o azul vibrante #2f8dca da referência sólida fica
  como fundo e as nuvens do DaySky voltam na frente, extraídas do
  panorama por máscara de saturação com alfa no shader
  `daysky_vivid.gdshader`. Nuvem neutralizada para branco com o
  sombreamento original, sem tingimento azul.
- Capital: 6 postos de guarda imperiais (2 por portão sul/leste/oeste),
  guaritas de pedra/tijolo/madeira texturizados 4K, telhado cônico azul,
  janela acesa, estandarte e barril, fora do vão e das portas
  (9 acessos livres auditados). Gameplay/save intactos.
  Suíte: 2.584 verificações, 0 falhas (tests-472.log). Captura 472
  1920×1080 conferida: azul vibrante com nuvens brancas na frente.


## Rodada 482 — frente do castelo p/ praça (2026-12-10)
Foco total na capital: terraço amplo de pedra creme 4K com escadaria
central e balaustrada com esferas douradas diante do castelo, gramados
abertos com pinheiro/cerejeira/flores flanqueando a avenida norte e
janelas douradas + estandarte azul/ouro na fachada sul (referências,
sem copiar logo/design). Avenida central livre, 9 portas auditadas,
gameplay/save intactos, nada fora da capital. Captura 482 preview
isolado base completa 1920×1080 (terraço pouco visível atrás do
distrito neste ângulo; céu azul vibrante com nuvens brancas).
Suíte: 2.612 verificações, 0 falhas (tests-482.log).

## Rodadas 491-492 — passeio arborizado + NPCs de missão (2026-12-10)
Passeio junto à segunda muralha (raio 114): árvores/cerejeiras/pinheiros,
arbustos floridos, bancos/lanternas e barris/caixas em lugares estratégicos
por todo o arredor, fora das avenidas/portas. Cada casa/instalação do anel
ganhou NPC conversável visível (modelo KayKit) dando a missão variada.
Portas livres, gameplay/save intactos. Suíte: 2.642 verificações, 0 falhas
(tests-492.log). Captura 492 preview isolado 1920x1080 conferida.

## Rodada 493 — refino dentro das muralhas (2026-12-10)
Sebes baixas em arco nos quadrantes diagonais da praça, canteiros e
bancos voltados à fonte, arbustos/flores e bordas de pedra texturizada
ao longo dos caminhos radiais até cada porta do anel, e topiaria no
jardim do castelo — 152 itens nas margens, sem colisão nova e sem
bloquear avenidas, caminhos ou portas. Reuso de modelos já
licenciados/creditados (Quaternius/freegameassets CC0, pedra 4K
ambientCG CC0); nada comprado. Suíte: 2.644 verificações, 0 falhas
(tests-493.log). Captura 493 preview isolado 1920x1080 conferida.

## Rodada 494 — refino dentro das muralhas (2026-12-10)
12 clusters estratégicos no jardim interno (raio 58): árvore
(cerejeira/pinheiro/comum) + arbusto florido + banco + lanterna
= 48 itens, fora das avenidas, sem colisão nova e sem bloquear
portas/caminhos. Reuso de modelos já licenciados/creditados;
nada comprado. Suíte: 2.646 verificações, 0 falhas
(tests-494.log). Captura 494 preview isolado 1920x1080 conferida.

## Rodada 495 — refino dentro das muralhas (2026-12-10)
8 recantos de descanso nos vazios entre os caminhos radiais do anel
(raio 80): piso circular de pedra texturizada, banco, arbusto florido,
flores, lanterna e objeto estratégico (carroça, poço, placa ou barris)
= 48 itens, longe das avenidas/portas, sem colisão nova. NPCs de missão
do anel mantidos. Reuso de modelos já licenciados/creditados; nada
comprado. Suíte: 2.648 verificações, 0 falhas (tests-495.log).
Captura 495 preview isolado 1920x1080 conferida.

## Rodada 496 — refino dentro das muralhas (2026-12-10)
Aleias verdes na entrada de cada caminho radial do anel (raio 72):
árvore (cerejeira/pinheiro/comum) + arbusto florido de cada lado do
caminho, flores e marco de pedra texturizada nas margens = 96 itens,
sem bloquear caminho/portas/avenidas e sem colisão nova. Reuso de
modelos já licenciados/creditados; nada comprado. Suíte: 2.650
verificações, 0 falhas (tests-496.log).
Captura 496 preview isolado 1920x1080 conferida.

## Rodada 497 — refino dentro das muralhas (2026-12-10)
Canteiros formais na margem interna da rua anelar (raio 90, entre
os caminhos radiais das casas): base de pedra texturizada, arbusto
florido central e flores nas pontas = 64 itens, fora das avenidas
e sem bloquear rua/portas/caminhos, sem colisão nova. Reuso de
modelos já licenciados/creditados; nada comprado. Suíte: 2.652
verificações, 0 falhas (tests-497.log).
Captura 497 preview isolado 1920x1080 conferida.

## Rodada 498 — grama em tudo que é verde dentro das muralhas (2026-12-10)
52.000 tufos de grama em lâminas densos (MultiMesh único, shader
alpha-to-coverage/MSAA sem serrilhado, balanço no vento) em jardins,
gramados, quintais, anel e jardim do castelo frente/lados/trás.
Fora de avenidas, praça pavimentada, rua anelar, caminhos radiais,
portas, prédios e muralhas. Suíte: 2.654 verificações, 0 falhas
(tests-498.log). Captura 498 preview isolado 1920x1080.

## Rodada 499 — cerejeiras texturizadas + auditoria dentro das muralhas (2026-12-10)
Auditoria: as 56 copas de cerejeira dentro das muralhas usavam o
material "blossom" em cor chapada e a malha não tem UV. Agora todas
recebem textura de pétalas reais em alta qualidade
(`cherry_blossom_petals_2k.jpg`, derivada da Leafy Grass 4K Poly
Haven CC0 já creditada) projetada por triplanar + normal map + AA
de cobertura. Suíte: 2.656 verificações, 0 falhas (tests-499.log).
Captura 499 preview isolado 1920x1080 conferida.

## Rodada 500 — cerejeiras de folhas e pedra clara (2026-12-10)
Correção pedida por Lissandro: cerejeiras pareciam algodão-doce e
castelo/instalação estavam pintados de azul intenso. Cerejeiras da
capital trocadas por árvores retorcidas Quaternius CC0 com copa de
folhas recortadas rosa (textura de folhas real, silhueta irregular).
Shader de material KayKit refeito por função: parede cinza-azulada
vira pedra clara creme com tijolo/pedra 4K, azul saturado só é
telhado em face inclinada (azul ardósia claro, telha 4K), azul
vertical vira madeira pintada dessaturada, janela/trim quente vira
ouro, telhado quente vira terracota. Telhados cônicos/em degraus
clareados (telha escura multiplicava para marinho). Suíte: 2.658
verificações, 0 falhas (tests-500.log). Captura 500 preview isolado
1920x1080 conferida. Limites: estilizado, não AAA; FPS/RedMagic não
medidos; APK bloqueado.

## Rodada 501 — portões do palácio e das muralhas (2026-12-10)
Portão de acesso ao Palácio Imperial pela avenida norte (antes da
escadaria/terraço) e portões S/L/O das duas muralhas (interna raio
68 e externa raio 124, os de entrar de fora para dentro) refeitos
elaborados: torres gêmeas grandes de pedra clara texturizada 4K com
base/cornijas/janelas douradas/seteiras, telhados cônicos de telha
terracota (sem azul intenso), arco de aduelas com pedra-chave,
casa de guarda sobre o vão com escudo/friso dourado, grade de ferro
levantada, folhas de madeira texturizada abertas nas laterais com
faixas/pregos/argolas de metal, estandartes nas duas faces,
lanternas e 2 guardas conversáveis por portão (14 no total).
Colisão só nas torres/batentes; vão livre jogável de 18–19,2 m na
largura das avenidas. Suíte: 2.661 verificações, 0 falhas
(tests-501.log). Capturas 501 portão externo sul e portão do
palácio, preview isolado 1920×1080 conferidas. Limites: estilizado,
não AAA; FPS/RedMagic não medidos; APK bloqueado.

## Rodada 502 — Floresta Segura + invasão ao castelo (2026-12-10)
Primeira área florestal fora das muralhas: anel denso ao redor da
capital (raio 128–182 m, fora da segunda muralha de 124 m), com 380
árvores texturizadas (pinheiros/comuns/retorcidas Quaternius CC0 já
creditado), 280 itens de sub-bosque, 60.000 tufos de grama em lâminas
em todo o verde e caminhos de terra texturizada livres nos portões
S/L/O com lanternas e placas. Área SEGURA: nenhum monstro comum
nasce, fica ou persegue dentro dela (auditoria 0; quem já existia no
anel foi empurrado para fora). Monstros só atravessam a floresta no
evento de mundo aleatório de invasão ao castelo: aviso de 25 s com
portão sorteado, horda de 12+ monstros (com líder) nasce fora da
floresta, marcha pelo caminho do portão, entra pela muralha e vai até
o palácio; derrotar todos dá moedas/XP/Poção Maior e reagenda o
próximo evento (timer/vitórias no save/load). Suíte: 2.670
verificações, 0 falhas (tests-502.log). Captura 502 floresta/portão
sul preview isolado 1920×1080 conferida (aérea do anel não gerou:
timeout de render neste ambiente). Limites: estilizado, não AAA;
FPS/RedMagic não medidos; APK bloqueado.

## Rodada 503 — Floresta Segura 3x + trilhas + coletáveis (2026-12-10)
Pedido do Lissandro: expandir a Floresta Segura com 3x o tamanho,
ramificações de percurso (trilhas), flores medicinais e outros
coletáveis mais fáceis. Anel 128–182 m -> 128–258 m (~3,0x a área),
densidade mantida: 1.140 árvores texturizadas, 840 itens de
sub-bosque, 180.000 tufos de grama em lâminas. Trilhas de terra
texturizada: principais dos portões S/L/O, 22 ramificações curvas
para clareiras e 3 trilhas anelares ligando o percurso (175 trechos).
76 coletáveis fáceis nas clareiras/margens (26 flores medicinais ->
ervas de fabricação, cogumelos comestíveis, frutinhas silvestres):
coleta com E, inventário, respawn em 120 s e timer no save/load.
Segue segura: 0 monstros comuns (nem renascem nela); só a horda do
evento aleatório de invasão atravessa, agora nascendo fora do anel
maior. Bolsões de Campo dos slimes/Ruínas/Arco-Íris ficam fora da
zona segura p/ não quebrar as missões vizinhas. Suíte: 2.680
verificações, 0 falhas (tests-503.log). Limites: estilizado não AAA;
FPS/RedMagic não medidos; APK bloqueado.

## Rodada 504 — trilhas estreitas sinuosas (2026-12-10)
Pedido do Lissandro: as trilhas da Floresta Segura não devem ser só
retas — floresta densa pede curvas estreitas. Rede de trilhas
refeita: principais dos portões S/L/O em S sinuoso (funil de 7 m no
portão afinando para 3,6 m), 22 ramificações em curva de Bézier
(3,2→2,6 m) para as clareiras, diagonais sinuosas e 3 anelares
onduladas (~3 m) — 28 curvas, 1.228 trechos curtos (máx. 9,3 m,
nenhum trecho reto longo), 249 mudanças de direção. Renderização
em malha de fita única de terra texturizada seguindo as curvas (sem
caixas retas), árvores/sub-bosque mais perto das margens, clareiras
livres, lanternas acompanhando as curvas e índice espacial para a
exclusão de árvores/grama. Ramificações, 76 coletáveis (25 flores
medicinais), portões e segurança (0 monstros) mantidos; a horda do
evento de invasão agora marcha seguindo as curvas da trilha
principal, em formação fechada. Suíte: 2.686 verificações, 0 falhas
(tests-504.log). Captura 504 preview isolado 1920×1080. Limites:
estilizado não AAA; FPS/RedMagic não medidos; APK bloqueado.

## Rodada 505 — 6 biomas além da Floresta Segura (2026-12-10)
- Borda externa da Floresta Segura: 258 m do centro da capital (diâmetro 516 m). Ao redor, 6 biomas exploráveis em setores de 60°, cada um do raio 258 ao 516 m (diâmetro total 1.032 m): Tundra da Aurora, Selva Esmeralda Profunda, Pântano Negro, Floresta Ancestral, Terras de Cinza e Brasa e Deserto de Sal e Pedra.
- Cada bioma: solo/plantas/árvores/grama próprios, monstros conforme o bioma (22 por bioma, 132 no total, Nv.5 na divisa a Nv.22 na borda), 3 acampamentos com esquadrão coordenado (alerta/cerco/flanco/patrulha/reforços), 72 armadilhas de 4 tipos, 5 baús (3 de acampamento + 2 escondidos) com recompensa rara e equipamento 3–5★ da classe.
- Materiais raros por bioma/monstro: Cristal de Aurora, Seiva Esmeralda, Essência do Pântano Negro, Coração de Carvalho Antigo, Brasa Viva e Sal Solar — drop no mundo, inventário, venda na Mira e save/load.
- Elementos anime isekai originais por bioma (sem copiar designs): cristais de mana, fonte mágica, santuário, ruínas antigas, círculo de runas, portal funcional de volta à capital, árvore gigante e 5 espíritos/fadas flutuando (30 no total).
- Vilarejo por bioma (Aurora, Seiva, Brejo, Carvalho, Brasa e Sal): 3 casas entráveis cada (18 no total), morador dentro prestando serviço conforme o bioma (loja/forja/fabricação/descanso+salvar), morador e guarda fora — 30 NPCs de vilarejo.
- Trilhas curvas estreitas ligando tudo (43 curvas, 42 marcos de divisa, largura máx. 3,5 m, nenhum trecho reto > 9 m). Monstro de bioma não entra na Floresta Segura (leash); só a horda do evento de invasão atravessa.
- Testes: 2.712 verificações, 0 falhas. Captura: `505-seis-biomas-acampamento-floresta-ancestral.png`.

## Rodada 506 — densidade dos 6 biomas + 30 baús por bioma (2026-12-10)
- Densidade refeita por bioma (MultiMesh em células de 90 m, variantes próprias, bosques + cobertura do setor, fora de trilhas/acampamentos/bases/ruínas/vilarejos/água): árvores [460, 920, 780, 920, 560, 420], plantas [620, 1450, 1350, 1300, 760, 780], rochas [520, 300, 340, 360, 720, 680], props [850, 950, 950, 950, 900, 950] e grama em lâminas [18000, 70000, 56000, 66000, 22000, 16000] (Tundra, Selva, Pântano, Floresta Ancestral, Cinza/Brasa, Deserto).
- Sítios por bioma: 5 acampamentos, 2 bases inimigas fortificadas novas (paliçada com portão, 2 torres de vigia, tendas, fogueira, banner, esquadrão de 5 com ataque em grupo e reforços, 4 armadilhas), 8 aglomerados de ruínas antigas (templo/arco/pilares/muros/círculo de runas) e 12 detalhes (totem, cristais de mana, posto de vigia, círculo de pedras, altar). Total: 30 acampamentos, 12 bases, 48 ruínas, 72 detalhes, 42 esquadrões e 168 armadilhas nos 6 biomas.
- Baús: 30 por bioma, 180 no total — 5 de acampamento + 2 de base + 8 de ruínas + 15 escondidos por bioma (90 escondidos, 48 de ruínas, 30 de acampamento, 12 de base). Baú de acampamento/base só abre após derrotar os guardas; recompensa escala com a profundidade (moedas/XP/poção/fragmentos/material raro do bioma/equipamento 3–5★ da classe), abertura persiste no save.
- Auditoria em teste: folga mínima da densidade até a borda das trilhas 1,2 m e até sítios 11,0 m; trilhas, acampamentos e vilarejos livres.
- Testes: 2.718 verificações, 0 falhas (`tests-506.log`). Captura: `506-biomas-densidade-floresta-ancestral.png`. Reuso de assets já licenciados/creditados (Quaternius Nature CC0, Kenney CC0, ruínas OGA já creditadas); nada comprado. Honesto: estilizado, não AAA; FPS/RedMagic não medidos; APK bloqueado neste ambiente.

## Rodada 507 — árvores dos biomas grandes + vista de cima (2026-12-10)
- Conferência da 506: era impressão real — CommonTree/Pine nativos têm 7–10 m e a escala crua 0,95–1,55 deixava as árvores comuns dos biomas com ~7–15 m, menores que as da Floresta Segura (13–21 m) e minúsculas perto da árvore gigante de 38 m.
- Correção: altura normalizada pela altura nativa de cada variante, variada por bioma — Tundra 14–22 m, Selva 16–26 m, Pântano 15–24 m, Floresta Ancestral 15–24 m, Cinza/Brasa 13–21 m, Deserto 12–19 m. Médias auditadas 15,6–21,1 m. Tronco com folga mínima de 4,4 m da borda das trilhas (antes 2,6 m), densidade mantida (árvores [460, 903, 780, 920, 560, 420]).
- Capturas: `507-vista-cima-capital-floresta-6-biomas.png` (disco inteiro de 1.032 m: capital + Floresta Segura + 6 biomas) e `507-chao-olhando-cima-arvores.png` (camera no chao olhando p/ cima pras arvores).
- Testes: 2.720 verificações, 0 falhas (`tests-507.log`). Honesto: estilizado, não AAA; preview isolado; FPS/RedMagic não medidos; APK bloqueado neste ambiente.

## Rodada 508 — vistas do chão nos 6 biomas (2026-12-10, relatório 19:10)
- Sem mudança de gameplay: rodada de conferência visual no nível do jogador em cada bioma além da Floresta Segura (raio 258–516 m), usando o helper real `_build_imperial_capital()` em preview isolado 1920×1080 (`tools/preview_508.gd`/`preview_508b.gd`).
- Capturas conferidas visualmente: `508-chao-tundra-aurora.png` (pinheiros grandes, neve, trilhas, castelo ao fundo), `508-chao-selva-esmeralda.png` (densa, flores, trilhas; copas vermelhas das retorcidas aparecem no meio), `508-chao-pantano-negro.png` (troncos retorcidos cinza, copas vermelhas bem saturadas, lama/cogumelos/grama; câmera a 2,2 m — a 9 m e 18 m ficava dentro da copa), `508-chao-floresta-ancestral.png` (troncos grandes, trilha sinuosa, espírito visível), `508-chao-cinza-e-brasa.png` (árvores mortas cinza, solo vulcânico, arbustos vermelhos) e `508-chao-deserto-sal-e-pedra.png` (areia vermelha, árvores mortas, pedras, círculo de runas, castelo ao fundo; recapturado a 18 m após galhos taparem a 1ª tentativa).
- Suíte reexecutada solo no relatório: 2.720 verificações, 0 falhas, exit 0 (`tests-1910-2026-12-10.log`), confirmando a 507. Logs de captura: `capture-508.log` (timeout com sombras, 1/6), `capture-508b.log` (6/6 sem sombras no preview), `capture-508c.log` (Deserto ok, Pântano ainda na copa), `capture-508d.log` (Pântano ok a 2,2 m).
- Honesto: estilizado, não AAA; preview isolado (in-world OOM aqui); FPS/RedMagic não medidos; APK bloqueado neste ambiente; nada comprado. Próximo: julgamento do Lissandro sobre as vistas (sobretudo a saturação vermelha do Pântano) e, a partir daí, expansão além dos 516 m com biomas ainda mais monstruosos/poderosos.

## Rodada 510 — crash na abertura (2026-12-11)
- Lissandro: jogo não abria no aparelho (tela escura, música de abertura e fecha).
- Causa provável: `_ready()` construía o mundo inteiro síncrono antes do 1º frame (capital, 6 biomas, vegetação, centenas de milhares de instâncias) + 23 texturas 4K sem compressão VRAM (~64 MB cada na GPU) + sombras 8192 — pico de memória/tempo na inicialização no Android.
- Correção mínima: no aparelho a construção vai em etapas com tela de carregamento ("Carregando o mundo... %") entre frames, física pausada durante o boot e música só após carregar; headless/testes/captura seguem síncronos. Texturas 4K de `textures_hires` agora com compressão VRAM + mipmaps; sombras 8192→4096 (MSAA 8x mantido).
- Testes: 2.720 verificações, 0 falhas, exit 0. Honesto: sem teste físico no RedMagic; se ainda fechar, próximo passo é logcat do aparelho e streaming por região de verdade.

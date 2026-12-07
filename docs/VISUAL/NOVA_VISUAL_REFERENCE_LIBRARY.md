# NOVA — Biblioteca de referências visuais (fase de identidade visual)

Data: 2026-11-28 · Autor: agente de pesquisa visual/técnica · Estado: **auditoria, nada integrado ao repositório**.

## 0. Como ler este documento (honestidade de fonte)

- **Páginas web: NÃO foram abertas.** O `WebFetch` falhou por DNS bloqueado na rede desta sessão para `store.godotengine.org`, `quaternius.com` e `rbgamedesign.itch.io`. Pela regra da sessão parei de tentar outros sites. Tudo que vem da web aqui saiu de **resumos do mecanismo de busca** (`WebSearch`). **Não vi nenhuma imagem dessas páginas.** Por isso cada referência mostra a coluna "Visto", que diz exatamente o que foi lido.
- **Arquivos locais vistos de fato (imagens abertas):** catálogo do APOLLO (`scratchpad/draft_dl/ex/Godot_Edition/Preview/APOLLO_COLLECTION_01_CATALOG_4K.png`), uma textura do pacote de estação (`11_corridor_wall_panels_basecolor.png`), o trim `T_Trim_01_BaseColor.png` do MegaKit e capturas reais do NOVA (lobby 1920x1080, assalto, arena 02.4, HUD de toque 2400x1080).
- **Nenhuma imagem foi salva em `$W/referencias/`.** Não tenho Bash e o `WebFetch` não grava binários. As prévias CC0 (Poly Haven, ambientCG) ficam como **links**. Imagens de jogos comerciais (Destiny, Halo, Titanfall, Mass Effect, Alien) **nunca** devem ser baixadas: só links e princípios.
- Destiny/Destiny Rising servem só como **régua de qualidade**. Não copiar personagens, cenários, interface, nomes, emblemas nem composições.

Legenda de "Visto": **R** = só o resumo da busca · **L** = arquivo local aberto · **T** = texto de licença lido no arquivo.

---

## 1. Lobby "Bastião Órion" (praça noturna, torre, esfera, planeta)

| # | Título | Link | Autor/estúdio | Fonte | Contexto | O que aproveitar (princípio) | Categoria | Visto |
|---|---|---|---|---|---|---|---|---|
| L1 | Mass Effect's sci-fi style traces back to a titan of the artistic world | https://www.techradar.com/gaming/consoles-pc/mass-effects-gorgeous-sci-fi-style-can-trace-itself-back-to-a-titan-of-the-artistic-world | BioWare (diretor de arte Derek Watts), matéria TechRadar | imprensa | Syd Mead citado como a maior influência da Cidadela | Arquitetura monumental de linhas longas e limpas, poucos volumes grandes em vez de muitos pequenos | arquitetura futurista | R |
| L2 | The one man who influenced Mass Effect more than anyone | https://kotaku.com/the-one-man-who-influenced-mass-effect-more-than-anyone-471882745 | Kotaku (sobre Syd Mead) | imprensa | Conceito de estação toroidal de Mead comparado às áreas habitadas da Cidadela | Cidade-estação com horizonte curvo e camadas de profundidade: primeiro plano humano, meio arquitetônico, fundo de megaestrutura | arquitetura espacial | R |
| L3 | Building some of the biggest things in video games | https://kotaku.com/building-some-of-the-biggest-things-in-video-games-1789888952 | Kotaku (estudos de escala de Pavel Savchuk) | imprensa | Estudos de escala de megaestruturas | Escala lida por referência humana: corrimãos, portas e pessoas ao lado do gigante | escala | R |
| L4 | Halo Infinite – The Tower Interior | https://neilmcknight.artstation.com/projects/qQJDQN | Neil McKnight (343 Industries) | ArtStation | Conceito de espaço interno grande | Hierarquia de espaços: definir primeiro o módulo pequeno, depois os grandes salões | hub, arquitetura | R |
| L5 | World building and art direction of Destiny | https://80.lv/articles/world-building-and-art-direction-of-destiny/ | Bungie (palestra GDC 2013) via 80.lv | artigo | A equipe chama o estilo de "mythic science fiction" e cita a arte sci-fi dos anos 70 para cores envelhecidas | Paleta "envelhecida": cor saturada só em pontos de foco, o resto dessaturado | direção de arte geral | R |
| L6 | Video: Bungie's world of Destiny from concept to production | https://gamedeveloper.com/design/video-bungie-s-world-of-i-destiny-i-from-concept-to-production | Christopher Barrett, Joe Staten (Bungie) | Game Developer / GDC Vault | Palestra GDC 2013 sobre construção de mundo | Processo: conceito, depois leitura de silhueta, depois materiais | direção de arte geral | R |
| L7 | Reflections showcase (UE4) | https://docs.unrealengine.com/4.26/Resources/Showcases/Reflections | Epic Games | documentação | Demo com concreto molhado e água pingando para dar refletividade; reflexo em espaço de tela para "assentar" objetos | Piso molhado como multiplicador de luz noturna. No celular: máscara de poças (o NOVA já tem `puddle_mask`) e rugosidade variável, sem reflexo em tempo real caro | piso, iluminação | R |
| L8 | Cyberpunk UE night street with dynamic lighting, no Lumen | https://80.lv/articles/cyberpunk-unreal-engine-night-street-with-dynamic-lighting-no-lumen | Pasquale Scionti via 80.lv | artigo | Rua noturna sem iluminação global em tempo real | Noite convincente com luzes locais e emissivos, sem GI dinâmico (equivale ao orçamento do Forward Mobile) | iluminação fria/quente | R |
| L9 | Poly Haven — Clarens Night 02 (HDRI) | https://polyhaven.com/a/clarens_night_02 | Poly Haven | biblioteca CC0 | O resumo cita as tags "mountain, hilltop, stars, milky way, moon" | Só para reflexos ou luz ambiente noturna. O céu do lobby continua original (planeta e nebulosa próprios) | HDRI noturno | R |
| L10 | Poly Haven — licença | https://polyhaven.com/license | Poly Haven | licença | Todos os assets são CC0; não se pode alegar autoria nem relicenciar | Fonte segura para texturas e HDRIs de apoio | licença | R |

## 2. Arena Zênite / Assalto (instalação militar externa, coberturas)

| # | Título | Link | Autor/estúdio | Fonte | Contexto | O que aproveitar (princípio) | Categoria | Visto |
|---|---|---|---|---|---|---|---|---|
| A1 | The Art of Halo Infinite | https://www.halowaypoint.com/news/the-art-of-halo-infinite | 343 Industries | site oficial | Conceitos de hangar e área de carga de nave militar | Linguagem militar funcional: tudo tem função aparente (trilhos, guinchos, numeração, faixas de segurança) | instalação militar | R |
| A2 | Halo Infinite: FOB Hotel & Juliet | https://mahreenfatima.artstation.com/projects/eJRn1w | Mahreen Fatima (343) | ArtStation | Base avançada (FOB) | Base modular "montada no local": contêineres, barreiras e postes repetidos com variação | coberturas, módulos | R |
| A3 | Halo Infinite – Forerunner Environment | https://sharlene.artstation.com/projects/3dNWXB | Sharlene (343) | ArtStation | A artista diz ter feito parede frontal, pilares e objetos de cobertura, além de texturas de padrão reaproveitadas | Biblioteca pequena de padrões reaproveitada em toda a arquitetura dá unidade | paredes modulares, padrão | R |
| A4 | Environment design of Destiny 2 | https://80.lv/articles/environment-design-of-destiny-2/ | Kevin Whitmeyer (Bungie) via 80.lv | artigo | Arquitetura, ambiente e materiais (o resumo só trouxe a introdução) | Régua de qualidade: separar massa grande, painéis médios e detalhe pequeno | direção de arte geral | R |
| A5 | The making of a sci-fi corridor (UE4 breakdown) | https://gamedeveloper.com/art/the-making-of-a-sci-fi-corridor-ue4-scene-breakdown | Game Developer | artigo técnico | Sobe a resolução de captura de reflexo (o padrão de 128 deixa o reflexo borrado) | No Godot Mobile: poucas ReflectionProbe bem posicionadas valem mais que muitas | metal, reflexo | R |
| A6 | The making of Alien: Isolation | https://www.pcgamer.com/the-making-of-alien-isolation | Creative Assembly via PC Gamer | imprensa | A equipe perguntava se cada asset "poderia ter sido feito em 1979" e descartava o que não passava; estação com aspecto "usado" | **Regra de coerência própria:** criar um teste equivalente para o NOVA (por exemplo, "isto foi fabricado pela Frota de Órion?") | desgaste, coerência | R |
| A7 | Poly Haven — Rusty Metal 03 | https://polyhaven.com/a/rusty_metal_03 | Poly Haven | biblioteca CC0 | Textura de metal com ferrugem (o resumo não mostra os mapas) | Camada de desgaste em bordas e base de coberturas, não no painel inteiro | metal industrial, desgaste | R |
| A8 | 3dtextures.me — tag sci-fi | https://3dtextures.me/tag/sci-fi/ | 3dtextures.me | biblioteca | Painéis, placas e passarelas sci-fi com tag "cc0" | Candidatas a pisos e placas. Confirmar a licença em cada página antes de baixar | painéis, pisos | R |
| A9 | ambientCG — licença | https://docs.ambientcg.com/license | ambientCG | licença | CC0 1.0; crédito opcional, com texto sugerido | Fonte segura de PBR e HDRI | licença | R |
| A10 | ambientCG — reempacotamento (out/2025) | https://docs.ambientcg.com/updates/2025/10/18/repackaging-of-nearly-all-assets-on-ambientcg/ | ambientCG | aviso oficial | Pacotes em .zip; HDRIs passam a trazer .usdc, .tres e .blend; nomes de arquivo ajustados | Download já sai em `.tres` do Godot, o que facilita integrar por script | pipeline | R |

## 3. Estação / interiores modulares (assaltos internos, corredores)

| # | Título | Link | Autor/estúdio | Fonte | Contexto | O que aproveitar | Categoria | Visto |
|---|---|---|---|---|---|---|---|---|
| E1 | APOLLO — Modular Space Station Collection 01 | https://rbgamedesign.itch.io/ (página do produto **não encontrada**) | RBGamedesign | anexo do Release (CC BY 4.0) | Catálogo 4K com 16 peças padrão, 22 módulos e 28 objetos; parede grafite com painéis cinza-claros, luz ciano embutida no teto, piso em favo de mel, HUB com cúpula de vidro hexagonal | Grade de 4 m, cúpula separável e luz embutida linear. Paleta grafite + cinza + ciano, próxima do NOVA | paredes modulares, interiores | L, T |
| E2 | Quaternius — Modular Sci-Fi MegaKit (Standard) | https://quaternius.itch.io/modular-sci-fi-megakit | Quaternius | anexo do Release (CC0) | Trim `T_Trim_01` com recortes chanfrados, frisos claros, luminárias e faixa ventilada; peças em grade (paredes, colunas, plataformas, decalques) | **Trim sheet**: uma textura serve dezenas de peças (bom para draw calls no celular) | trim, paredes, props | L, T |
| E3 | Kenney — Space Station Kit | https://kenney.nl/assets/space-station-kit | Kenney | kenney.nl (CC0) | 90 arquivos, interior sci-fi low poly | Só para blocagem e protótipo. O estilo é caricato (já recusado na 02.2 por incoerência) | blocagem | R |
| E4 | Quaternius — Sci-Fi Essentials Kit | https://quaternius.itch.io/sci-fi-essentials-kit | Quaternius | itch.io (CC0) | "60+ modelos": inimigos robôs animados, armas e props; feito para combinar com o MegaKit | Telas animadas e props pequenos para o primeiro plano | props | R |
| E5 | "5 free sci-fi spaceship station textures" | **origem desconhecida** | desconhecido | anexo do Release | 5 materiais (01 painted hull, 11 corridor wall, 21 metal floor, 32 glowing circuits, 45 red mars dust). A textura vista tem 2048 px e aspecto pintado à mão, com riscos estilizados | Só como referência de leitura (painel com moldura dupla e rebites). **Não usar** (sem licença) | painéis | L |

## 4. Armas e equipamentos

| # | Título | Link | Autor/estúdio | Fonte | Contexto | O que aproveitar | Categoria | Visto |
|---|---|---|---|---|---|---|---|---|
| W1 | Respawn Entertainment Titanfall 2 Art Blast | https://magazine.artstation.com/2016/11/respawn-entertainment-titanfall-2-art-blast/ | Respawn | ArtStation Magazine | 18 artistas, incluindo os de armas | Armas com "personalidade de perfil": a silhueta lateral identifica a arma | armas | R |
| W2 | Weaponized: Designing the Weapons of Titanfall | https://news.xbox.com/en-us/?p=4771 | Ryan Lastimosa (Respawn) | Xbox Wire | Processo de design de armas | Função primeiro (empunhadura, carregador, mira), depois o estilo | armas | R |
| W3 | G2A5 Battle Rifle | https://brockhaurd.artstation.com/projects/WYXN2 | Brockhaurd (Respawn) | ArtStation | Massa traseira (diópter) e ergonomia do perfil | Em 1ª pessoa, a metade traseira da arma ocupa a tela: concentrar o detalhe ali | armas 1P | R |
| W4 | Titan Sword (Titanfall 2) | https://bee-bee.artstation.com/projects/YqOJX | bee-bee (Respawn) | ArtStation | Modelagem e texturização a partir do conceito ortográfico de Ryan Lastimosa. O mesmo resumo cita uma DoubleTake de "mira aberta" com "personalidade mais forte", mas sem link identificável | Modelar a partir de vistas ortográficas próprias; um traço marcante por arma é melhor que muitos detalhes | armas | R |
| W5 | Kenney — Blaster Kit | https://kenney.nl/assets/blaster-kit | Kenney | kenney.nl (CC0) | Cerca de 20 blasters, alvos, munição | Só blocagem. Estilo incoerente com o NOVA | armas (protótipo) | R |

## 5. Personagens e inimigos

| # | Título | Link | Autor/estúdio | Fonte | Contexto | O que aproveitar | Categoria | Visto |
|---|---|---|---|---|---|---|---|---|
| P1 | On monster design | https://gamedeveloper.com/design/on-monster-design | Game Developer | artigo | Silhueta é a primeira preocupação; inimigos humanos sofrem de "problema de distinção"; som em segundo lugar | Cada classe de inimigo do NOVA precisa de silhueta própria a 30 m em tela de 6,8" | leitura de inimigo | R |
| P2 | Readability in boss design (escrito a partir de palestra GDC) | https://medium.com/p/c3d04f642c9a | designer de Death's Gambit | Medium | Legibilidade = telegrafar (antes) + expectativa (depois); não reduzir legibilidade para criar dificuldade | O Colosso Guardião telegrafa com emissivo e pose, não só com número | chefes | R |
| P3 | Building Customizable Characters for Bungie | https://gdcvault.com/play/1020412/Building-Customizable-Characters-for-Bungie | Scott Shepherd (Bungie) | GDC Vault | Ferramentas para variedade de personagens | Variar por módulos (capacete, ombreiras, capa) sobre a mesma base | personagens | R |
| P4 | Quaternius — Animated Mech Pack | https://opengameart.org/node/126992 | Quaternius | OpenGameArt (tag CC0) | O resumo só trouxe título e tag | Candidato de blocagem de inimigo mecânico. Conferir antes | inimigos (protótipo) | R |
| P5 | Sci-fi Knight - A futuristic armoured character (CGTrader) | https://cgtrader.com/products/sci-fi-knight-a-futuristic-armoured-character | vendedor CGTrader | loja | Pago (US$ 10), "Royalty Free" | **Não usar.** Listado só porque surgiu na busca pelos FBX (ver `LICENCAS_E_PROCEDENCIA.md`) | — | R |

## 6. Interface / HUD

| # | Título | Link | Autor/estúdio | Fonte | Contexto | O que aproveitar | Categoria | Visto |
|---|---|---|---|---|---|---|---|---|
| U1 | Tenacious Design and The Interface of Destiny | https://gdcvault.com/play/1023107/Tenacious-Design-and-The-Interface | David Candland (Bungie), GDC 2016 | GDC Vault | Gestão de itens e fluxo entre sistemas | Fluxo entre telas (arsenal, inventário, mapa) com o mínimo de toques. Princípio, sem visual | UI fluxo | R |
| U2 | Halo Infinite UI: "VISR OS" | https://www.windowscentral.com/halo-infinite-inside-oct-2021 | 343 via Windows Central | imprensa | Uma linguagem de UI única para menus, HUD, armas e veículos | **Criar o "sistema operacional" do NOVA**: a mesma moldura chanfrada, a mesma fonte e o mesmo ciano no HUD, nos menus e nas telas das armas | UI sistema | R |
| U3 | Jeff Christy — conceitos de UI Halo 5/Infinite | https://www.purexbox.com/news/2022/07/bungie-designer-shows-off-awesome-halo-5-and-halo-infinite-ui-concepts | Jeff Christy | imprensa | Conceitos não usados | Explorar variações antes de fixar | UI | R |
| U4 | Kenney — UI Pack Sci-Fi | https://www.kenney.nl/assets/ui-pack-sci-fi | Kenney | kenney.nl (CC0) | 130 PNG, vetor, 2 fontes | Base CC0 para recortes 9-slice. Recolorir e redesenhar para a identidade do NOVA | UI recursos | R |
| U5 | game-icons.net | https://game-icons.net/about.html | Lorc, Delapouite e outros | site (CC BY 3.0) | Ícones SVG; crédito por autor | Ícones de habilidades e inventário, com atribuição por ícone | ícones | R |
| U6 | Destiny Rising (mobile) | https://comicbook.com/gaming/news/destiny-rising-developers-explain-the-games-origin-loot-changes-and-season-2-3-plans/ | NetEase via comicbook.com | imprensa (secundária) | Segundo o resumo, efeitos, partículas e animações foram ajustados para desempenho, mantendo a direção de arte do console | **Cortar VFX e partículas antes de cortar a direção de arte** | mobile | R |

## 7. Técnica Godot / mobile

| # | Título | Link | Fonte | O que aproveitar | Visto |
|---|---|---|---|---|---|
| T1 | Overview of renderers (4.7) | https://docs.godotengine.org/en/4.7/tutorials/rendering/renderers.html | doc oficial | ReflectionProbe no Mobile: até 8 por malha. O resumo diz que LightmapGI tem suporte no Mobile, mas a página de GI da versão em desenvolvimento diz o contrário: **testar no aparelho** | R |
| T2 | Internal rendering architecture (4.7) | https://docs.godotengine.org/en/4.7/engine_details/architecture/internal_rendering_architecture.html | doc oficial | Forward Mobile = passada única, sem compute. `hdr_2d` aumenta a banda. Misturar sub-passes com passes normais custa caro | R |

**Contagem:** Lobby 10 · Arena/Assalto 10 · Estação/interiores 5 · Armas 5 · Personagens/inimigos 5 · UI 6 · Técnica 2 = **43 referências**. Destas, 3 foram abertas localmente (E1, E2, E5); 40 vêm só de resumo de busca. Imagens salvas: **0**. AssetSmithy foi pesquisado e **não apareceu** em nenhuma busca. CGTrader e Textures.com entram só pela licença (ver `LICENCAS_E_PROCEDENCIA.md`).

---

## 8. Comparação com o estado atual do NOVA (com base nas capturas que vi)

### Lobby — `docs/capturas/fase3/lobby_1920x1080_{chegada,praca,intendente}.jpg`
O que já funciona: a composição central (torre com anéis, esfera holográfica, planeta enorme ao fundo) tem um ponto focal claro. O piso molhado reflete as luzes quentes. Há contraste frio/quente (azul geral, janelas âmbar). O HUD é enxuto e bem hierarquizado.
O que falta:
1. **Materiais dos prédios**: fachadas quase lisas em azul-escuro, com janelas como cartões emissivos repetidos. Faltam frisos, painéis, recuos e variação de rugosidade (ver E2/A3: trim sheet + padrão reaproveitado).
2. **Tom único azul em tudo**: céu, prédios e piso têm o mesmo matiz e a mesma saturação. Falta separar zonas por cor de luz (por exemplo, intendente âmbar, arquivista violeta, estrategista ciano), mantendo a cor saturada só nos focos (L5).
3. **Escala humana no meio da cena**: poucos objetos reais na altura do jogador (corrimãos, bancos, caixas, terminais com volume). A escala do gigante não se lê por comparação (L3).
4. **Telas do intendente**: as listras laranja parecem ruído. Pedem conteúdo legível (ícones e barras do "sistema operacional" do NOVA, U2).
5. Os figurantes aparecem como silhuetas holográficas brilhantes. Funciona como estilo, mas fica ambíguo se são pessoas ou hologramas.

### Arena Zênite / Assalto — `assalto_01_entrada.jpg`, `assalto_06_guarda_de_elite.jpg`, `fase02_4/final_03_coberturas_3p.jpg`, `hud_toque_2400x1080_fps.jpg`
1. **Arranha-céus de fundo são blocos cinza lisos** com um filete emissivo no topo. Leem como placeholder (A1/A2: função aparente).
2. **Piso claro bege, uniforme e muito luminoso**, com textura da TPS Demo bem repetida. Disputa a atenção com inimigos e HUD. Falta desgaste localizado (A6/A7) e variação de material entre área de passagem e área de cobertura.
3. **A parede de cinturão repete o mesmo módulo de janelas** por centenas de metros, e a repetição fica visível.
4. **Luz plana**: céu violeta-azulado e uma direcional só, sem névoa de profundidade. Os planos não se separam (falta perspectiva atmosférica).
5. Os inimigos vermelhos (robô da TPS Demo) leem bem por cor, mas são "emprestados". A silhueta própria do NOVA ainda falta (P1).
6. As capturas da arena ainda mostram o protagonista v2 (armadura preta, capa vermelha com borda laranja), enquanto o lobby usa o v3. As identidades estão desalinhadas.

### Armas — `hud_toque_2400x1080_fps.jpg`, `fase02_4/arma_*`
A Vórtice Nêmesis tem um perfil legível (casco branco/lilás, filetes violeta). Em 1ª pessoa, o casco parece plástico liso: falta separar material (metal escovado no trilho, borracha na empunhadura, desgaste nas arestas) na metade traseira, que é a que aparece na tela (W3).

### UI
HUD de toque coerente (botões octogonais e contornos ciano). Falta um "sistema operacional" que una o HUD às telas 3D do mundo e das armas (U2), e o painel de objetivo mistura inglês ("ASSAULT ZENITH CORE") com português.

---

## 9. Inspiração → decisão original do NOVA

| Inspiração (princípio observado) | Decisão original proposta para o NOVA | Custo técnico (mobile) |
|---|---|---|
| Arquitetura monumental de linhas longas (Mead/Cidadela, L1–L2) | Torre-farol do Bastião com **três anéis assimétricos** e nervuras verticais âmbar (âmbar = Frota de Órion); prédios com recuos em degraus, nunca torres lisas | baixo (geometria simples + 1 trim sheet) |
| Cor saturada só no foco (Destiny, L5) | Regra 80/15/5: 80% grafite/azul dessaturado, 15% cinza-claro, 5% ciano/âmbar/vermelho do protagonista | nulo |
| Piso molhado (L7) | Manter a `puddle_mask`; poças só em rotas de passagem, refletindo âmbar; o resto do piso fica fosco | baixo (rugosidade por máscara; sem SSR) |
| Linguagem de UI única (VISR OS, U2) | **"ÓRION-OS"**: moldura chanfrada a 45°, Montserrat, ciano para dados, âmbar para missões, vermelho só para perigo; usado no HUD, nas telas do lobby e nos visores das armas | baixo |
| Teste de coerência "1979" (Alien, A6) | Teste do NOVA: "isto foi fabricado pela Frota de Órion (militar, reparável, numerado)?" Se não, sai | nulo |
| Base modular montada no local (Halo FOB, A2) | Arena Zênite como **posto avançado**: coberturas com numeração e faixas de içamento, contêineres com logotipo próprio, barreiras repetidas com 3 variações | baixo (instâncias/MultiMesh) |
| Trim sheet + padrão reaproveitado (MegaKit E2, A3) | Um trim sheet próprio do NOVA de 2048 px (painéis, frisos, luminárias, grelhas) para todas as paredes da arena e do lobby | **reduz** draw calls e memória |
| Silhueta primeiro (P1) | Cada inimigo com um traço único: Rastreador baixo e largo; Guarda de Elite alto com escudo vertical; Colosso com coroa de emissores | médio (modelos próprios) |
| Cortar VFX antes da arte (Destiny Rising, U6) | Orçamento: partículas e sobreposições caem primeiro no modo desempenho; materiais e iluminação ficam | nulo |
| Detalhe na traseira da arma em 1ª pessoa (W3) | Nêmesis: trilho em metal escovado, empunhadura emborrachada, desgaste nas arestas só na metade traseira | baixo (máscara no ORM existente) |
| Perspectiva atmosférica (A1, A4) | Névoa de profundidade violeta-escura na arena e névoa azul no lobby, para separar o fundo do primeiro plano | baixo (névoa do Environment) |

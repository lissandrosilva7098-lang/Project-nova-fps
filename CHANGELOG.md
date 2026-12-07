## 0.3.48 · Em validação — Poço Gravitacional e Atividades

- Poço Gravitacional integrado: slot 2, HUD e toque, dano periódico, cobertura, trava de movimento, VFX de mundo e de tela, documentação e testes.
- Combatentes escalam com o jogador; ajustes de tiro e magia.
- Menu Atividades em tela cheia, ilustrado com cenários reais do NOVA e fundo Entre Mundos.
- Desempenho: texturas da Estação Limiar carregam em segundo plano; Terra e Marte preparam a superfície durante o voo orbital, preservando a montagem direta das patrulhas planetárias.
- Medições da Limiar e roteiro de teste no RedMagic registrados em `TEST_REPORT.md`; pacote correto da prévia Android documentado em `HANDOFF.md`.
- Validação pendente: vários commits desta etapa foram marcados `[skip ci]` e a branch ainda não está nos gatilhos dos workflows, portanto não há CI conclusivo da 0.3.48 nem teste físico registrado. O ajuste de enquadramento das 18 armas de fogo está separado, em rascunho, no PR #1.
- Sabiá em primeira pessoa: mãos reposicionadas para 9h/3h, giro visual do volante contido e cotovelos mais baixos/externos, para o braço não atravessar o aro no giro máximo.
- Não há entrada 0.3.47 registrada neste changelog.

## 0.3.46 · Em validação — Missões independentes e DeskPad

- Acervo de instalações distribuído em missões próprias: APOLLO, MegaKit, Kenney, Niko e Viktor, sem espalhar todas as estruturas nos mundos abertos. Polyy acrescenta hostis e civis distintos; Lucerna acrescenta vegetação nativa e céu de alta resolução.
- Arsenal com 22 armas jogáveis, incluindo os sete modelos originais do Quaternius, os materiais nativos 4K de A1MERCet e a Glaive Eclipse utilizável.
- O mouse do DeskPad pode girar a câmera em repouso sem segurar o clique; a pausa devolve o cursor. O caso automatizado cobre a câmera real do jogo, mas falta teste físico.
- Em primeira pessoa, o conjunto visual se aproxima da câmera, sem a antiga braçadeira rígida. Manga, punho exposto e luva são separados; o disparo e a mira não foram deslocados.
- Restauração reprodutível das fontes licenciadas no checkout e nas rotinas do GitHub Actions.

## 0.3.45 · 07/12/2026 — Cartografia e Arquivo de Quarentena

- Sabiá com câmera presa à direção do carro e limite real de 50 km/h. O direcional esquerdo ainda alterna a perspectiva, sem ativar visão lateral durante a condução.
- Menus OLED pretos com texto branco e ícones vermelhos por padrão. A cor dos ícones pode ser trocada nas configurações e fica salva.
- A Terra e Marte usam cartas vetoriais que seguem relevo e rotas físicas. Objetivos ativos mostram instrução, rumo e distância quando há um alvo espacial.
- Painel de atividades com cartões para Campanha e Assaltos, além das atividades existentes. Arquivo de Quarentena adiciona um interior de campanha feito com peças PBR selecionadas do APOLLO e do MegaKit.
- Trocas diretas de cena usam uma dissolução sem a antiga barra de carregamento. O voo pelo hangar preserva a animação orbital.
- Na Challenger em primeira pessoa, o antebraço dominante fica mais visível ao repousar, sem deslocar a mira ou o ponto do disparo.

## 0.3.44 · 07/12/2026 — Revisão da Fenda Rubra

- Saque no chão entra no inventário ao passar perto, sem botão. Se o inventário ou a reserva de munição estiverem cheios, o excedente permanece no local; baús e terminais continuam por interação.
- Os marcianos reagem mais cedo, alternam distância e perseguição e procuram uma saída quando o piso à frente não sustenta o caminho. Os ataques continuam anunciados. Vigias usam um modelo adaptado da Codreanu (A1MERCet) e Semeadores usam uma versão do Fio Boreal (Mint), com encaixes e acabamento próprios.
- Regolito com camadas de cor, sulcos e relevo de rocha. Cascalho batelado perto do jogador, luz mais baixa e detalhes de metal no habitat, no relé e no observatório.
- Duas saídas suaves no fundo da ravina e assistência para degraus baixos durante a caminhada. Os saltos e a escalada continuam separados.

## 0.3.43 · 07/12/2026 — Estação Limiar e revisão de campo

- Estação Limiar substitui o nome da base nos menus, na viagem e nos marcadores, sem alterar identificadores de saves. As duas asas da nave bloqueiam o jogador e o núcleo não emite mais o zumbido de proximidade.
- Sabiá: LT freia e, mantido, recua; o aviso de embarque do controle mostra apenas Y. Sem faixa de desembarque na HUD. Painel de velocidade na cabine e motorista visível em primeira pessoa.
- Configurações em grafite com detalhes de cobre. A câmera em terceira pessoa continua disponível em Configurações → Câmera → Perspectiva.
- Ajuste lateral de ombro e enquadramento em primeira pessoa ao parar e andar, com encaixes de punho preservados. Granada com explosão espacial, resposta visual e dano ao próprio jogador; quedas altas descontam vida.
- Navegação prepara a chegada à Terra durante a animação e distribui o trabalho visual da superfície, em vez de concentrá-lo em um único quadro.

## 0.3.42 · 07/12/2026 — Tecelões da Poeira

- Marte ganha dois Tecelões da Poeira, uma variante exclusiva que conjura um campo violeta no ponto escolhido. O alerta fica visível por 1,21 s; sair do círculo, buscar cobertura sólida ou derrubar o Tecelão antes do pulso evita o dano.
- Modelo original Alien Enforcer, adaptado com animação de conjuração, foco tecnológico e recursos do sistema atual de XP e loot. Vigias de Hélio e Semeadores de Sílex continuam nas patrulhas.

## 0.3.41 · 07/12/2026 — Arsenal e instalações

- Challenger é a primária inicial e começa equipada nos jogos novos. Perfis anteriores ganham a arma sem custo. Outra primária escolhida pelo jogador fica onde está; o antigo padrão Nêmesis é migrado só uma vez. Nêmesis e builds salvas continuam disponíveis.
- HitPoints (secundária especial), Point (pistola primária) e Codreanu (pesada) chegam à loja do Órion. Quatro modelos originais adaptados com mapas PBR, ícones, recarga e encaixes visuais independentes.
- Na Terra, Céu fotográfico + Ultra usa o panorama nublado AllSky Overcast Low, 4096×2048 sem perdas a partir da edição oficial para Godot. Outros modos de céu permanecem.
- Instalações de Marte recebem acabamentos industriais e um adereço CC0, sem mover piso, rotas ou pontos de missão.

## 0.3.40 · 07/12/2026 — Marte: Fenda Rubra

- Marte é o segundo destino explorável do NOVA: navegue a partir do Bastião ou da Terra, caminhe pelas trilhas do vale e use a nave para voltar.
- Fenda Rubra conecta a zona de pouso, a crista basáltica, o relé, o habitat e o observatório; há um abrigo fora da carta. A rota pode ser explorada sem trocas de cena dentro do vale.
- A carta de Marte usa o relevo real e indica a posição do jogador. O rover pode ser chamado em áreas com piso livre.
- Duas variantes alienígenas exclusivas de Marte: Vigia de Hélio com pulsos de energia desviáveis e Semeador de Sílex com lâmina de curto alcance. As derrotas usam o sistema de XP e inventário do NOVA.
- Inclui também a trilha de trânsito orbital de Theodore Kerr, dutos da Estação Aurora e as melhorias de áudio, viagem e materiais posteriores à 0.3.39.

## 0.3.37 · 06/12/2026

- Luvas FPS de couro grafite com painel e punho de tecido trançado: malhas separadas, grão, relevo e rugosidade próprios, sem brilho plástico ou mapas fictícios. Seis mapas 512 × 512 derivados de materiais ambientCG CC0, com créditos.
- Reencaixe da mão de apoio e do polegar nas armas, com flexão limitada do punho na empunhadura e na recarga. Mão direita e manopla mantêm o encaixe sem aquele ângulo rígido em L. Pose de recarga retorna progressivamente à pega.
- Preservados o rig FPS, parkour, pulo duplo, builds de armas e céu por imagem da 0.3.36.

## 0.3.36 · 06/12/2026

- Inimigos perseguem por descidas alcançáveis e retomam o combate depois de aterrissar. Evitam quedas altas ou sem piso.
- Correndo, B/Agachar inicia um deslize com a cápsula abaixada. A saída tenta levantar sem atravessar tetos. Fora de Órion, pule em direção a uma borda livre para agarrar e subir; o pulo duplo permanece em espaço livre.
- Perfil e Builds do Arsenal exibem só as armas e sua inspeção 3D. Aplicar uma build pelo menu não troca a armadura, inclusive com builds antigas.
- Luvas, dedos e punhos refinados em primeira pessoa, com apoio real das mãos durante a escalada. Novos acabamentos e ícones sincronizados de Vórtice Nêmesis, Relé e Pulso Zéfiro.
- Várzea Cobalto ganha vestígios de obras antigas e pavimento desgastado entre a vegetação. O relevo e o acesso existente permanecem.
- **Configurações → Gráficos → Céu por imagem (mais leve)** alterna o céu original com um panorama de nuvens em 4K. A paisagem sob Órion permanece intacta.

## 0.3.35 · 06/12/2026

- **Controles:** Pular assume o lugar do antigo Pulsar; Agachar vai para o lugar do antigo Pular. No ar, o segundo toque dá um impulso vertical. Granada e Soco estão identificados nos controles de combate. Ocultar o analógico deixa a área de movimento ativa, só não desenha o controle.
- **Armas:** toque em Trocar alterna armas leves; segurar seleciona lâmina ou arma pesada equipada. Lâminas não gastam munição. Meridiano usa cartuchos especiais de guardiões. O HUD sinaliza a arma sacada e explica como equipar se o grupo estiver vazio.
- **Primeira pessoa e personagem:** braços presos aos ombros durante a corrida, mãos mais visíveis e equipadas. Nove ícones renderizados dos modelos reais. Armadura ajustada sem trocar rosto, esqueleto ou animações.
- **Terra:** pórtico desobstruído, abrigo aterrado e escotilha com batente próprio na Várzea. Inimigos alcançam plataformas válidas sem atravessar teto ou apoiar-se em trilhos estreitos.
- **Disparo e recarga:** efeitos CC0 da Kenney e recarga adaptada de um clipe Quaternius; fontes e licenças em [ASSET_CREDITS.md](ASSET_CREDITS.md).

## 0.3.34 · 06/12/2026

- **Entrada do Bastião no Android**: o carregamento continua em segundo plano, sem disparar vários carregadores filhos ao abrir Órion. A entrada mostra progresso e oferece nova tentativa se a carga não avançar. Texturas opcionais Ultra passam a entrar depois do primeiro quadro 3D.
- **Texturas Ultra no Android**: preservadas as superfícies PBR de 2K e o panorama de 4K, sem a camada extra de nuvens volumétricas. Em janelas acima de Full HD, o orçamento reduz só a resolução interna do 3D, não a HUD ou o limite de FPS.
- Ícone Android composto sem moldura interna, com arte principal e camadas adaptativas de 512 × 512.

## 0.3.33 · 06/12/2026

- **Coletor da Várzea**: novo setor subterrâneo, com elevador desbloqueado após resgatar a recompensa de **Eco da Várzea**, galeria de inspeção, sala de máquinas, passagem lateral e arquivo final. A saída devolve o jogador à superfície.
- Reative os dois relés, derrote o Guardião do Coletor e seu Óculo e abra o baú: 140 XP e três fragmentos iônicos. A conclusão e o resgate são salvos separadamente; com inventário cheio, é possível voltar sem perder a recompensa.
- Armadura original para o Guardião, aviso âmbar de ataque, concreto e aço oxidado PBR de 2K e módulos industriais originais. Consulte `docs/TERRA_COLETOR_ARQUITETURA.md`.

## 0.3.32 · 06/12/2026

- **Várzea Cobalto**, região conectada da Terra: trilha nova, posto de monitoramento e atalho para o Refúgio 04. O relevo anterior e a vista sob Órion permanecem.
- Samambaias e juncos nos bancos e no herbário. Rochas musgosas, concreto e aço oxidado com arquivos PBR livres e créditos rastreáveis.
- Dois **Óculos Exploradores** visíveis e derrotáveis na Várzea, com comportamento de batedor, animações e loot pelo sistema existente.
- **Eco da Várzea** começa no terminal da estação: investigar o sensor externo, recolher o registro no refúgio e transmiti-lo. Recompensa persistente e concedida somente uma vez.
- O coletor inferior é uma entrada selada nesta entrega. A próxima etapa abre o setor subterrâneo; este APK traz a superfície, não um subterrâneo completo.
- [Direção e referências](docs/TERRA_VARZEA_REFERENCIAS.md) · [Aço e vedação](docs/ASSET_VARZEA_SERVICE_SEAL.md). Teste físico RedMagic pendente.

## 0.3.31 · 06/12/2026

- **Editar HUD** em Configurações > Controles. Posicione ou redimensione os controles de toque, cancele o rascunho, restaure os padrões e salve o layout.
- A prévia não dispara ações de jogo. O layout é salvo no dispositivo e adaptado à área segura ao trocar resolução. Os atalhos durante o jogo continuam seguindo o dispositivo de entrada.
- [Guia do editor](docs/EDITOR_HUD.md). A expansão da Terra é uma entrega separada; teste físico RedMagic pendente.

## 0.3.30 · 06/12/2026

- Novos painéis de **Builds**, **Síntese de Armas** e **Armeiro Brann-7**, com equipamentos, materiais, estoque e salvamento reais.
- Android esconde os quatro atalhos de toque quando detecta teclado ou controle, sem alterar os comandos físicos.
- Casco da nave de viagem em metal preto liso, sem listras decorativas; terminal e animações de voo preservados.
- Pulo duplo com um impulso extra por salto; granada de **Pulso Iônico** com recarga em combate (**G**, direcional **para baixo** ou **Pulso** no toque).
- **Adaga Íon Vestígio** jogável, obtida na Síntese por cinco fragmentos de reciclagem e equipada no espaço de glaive.
- [Referências e roteiro de teste](docs/REFERENCIAS_MENUS_ORION.md) · [Arte da adaga](docs/capturas/atelie/vestigio_ion.jpg) · [Release do polimento visual anterior](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-a3c9d45f6c8d). RedMagic físico ainda não validado.

## 0.3.29 · 06/12/2026

- Acabamento final do protagonista sem alterar a silhueta aprovada: atlas PBR de cerâmica, grafite, tecido e couro, desgaste localizado e marcas NOVA/ÓRION. Geometria, rig e clipes preservados.
- Identidade visual própria para cada uma das sete armas de fogo, materiais ajustados e visualização com iluminação menos estourada no Arsenal. A mira, a pegada e as animações permanecem.
- Katana Carmesim com trama de tecido e aço acetinado. Glaive Eclipse com metal diferenciado e emissão violeta moderada, ainda apenas para inspeção.
- [Comparativo do herói](docs/capturas/hero-polimento/close.jpg) · [Antes e depois das lâminas](docs/capturas/atelie/polimento_laminas.jpg) · [APK da edição anterior](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-6183507ae5d9/projeto-nova-debug.apk). Teste físico no RedMagic pendente.

## 0.3.28 · 06/12/2026

- Protagonista remodelado: ombreiras curvas com encaixe assimétrico, peitoral redesenhado, cintura afunilada, placas nas pernas e botas novas. Capacete, capa, rig e os 11 clipes permanecem.
- O Arsenal valida nove modelos próprios: oito armas jogáveis e a Glaive Eclipse somente para inspeção. A recompensa do Assalto foi preservada.
- [Antes e depois](docs/capturas/atelie/heroi_silhueta_antes_depois.jpg) · [Poses animadas](docs/capturas/atelie/heroi_silhueta_em_movimento.jpg) · [Catálogo](docs/auditoria/CATALOGO_ARMAS_MODELADAS.md). Teste físico no RedMagic pendente.

## 0.3.25–0.3.27 · 06/12/2026

- **0.3.27** · Três passadas no herói, correção de pesos das placas, Katana Carmesim e prévia da Glaive Eclipse. [Release](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-0a832e51576f)
- **0.3.26** · Primeira edição de modelagem do herói e sete armas de fogo. [Release](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-98e4c0ec7775)
- **0.3.25** · Correções da mira depois de recarregar, controles do gamepad, loot visível, nitidez, áudio e diagnósticos de entrada no Android. [Release](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-1721fdbee70f)

## 0.3.24 · 06/12/2026

- Corrigida a mira do mouse com HUD de toque e o artefato preto do braço FPS.
- Removidos os fundos de vida/super, perfil e arma; mapa acessível pelo menu ou M.
- Conectadas as galerias e os pilares do anel do Farol; retirados seis figurantes decorativos, preservados os três vendedores.
- Casco metálico das naves, decolagem e chegada elaboradas, sem tela genérica de carregamento na travessia.
- Maior alcance e cobertura vegetal, cordilheiras em camadas e materiais de chão; acabamento PBR 2K nas armas Aurora sob Texturas Ultra HD.

[Release](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-b2e5e00ba9aa) · [APK](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-b2e5e00ba9aa/projeto-nova-debug.apk)

## 0.3.16–0.3.22 · 06/12/2026

- **0.3.16** · Primeira pessoa, braços e feedback das armas. [Release](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-86fb84eca5d4) · [APK](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-86fb84eca5d4/projeto-nova-debug.apk)
- **0.3.17** · Terra: árvores reconstruídas, grama, nuvens e neblina. [Release](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-e9850c310dbc) · [APK](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-e9850c310dbc/projeto-nova-debug.apk)
- **0.3.18** · Vendedores, inimigos e materiais Aurora. [Release](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-80922ebdc53a) · [APK](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-80922ebdc53a/projeto-nova-debug.apk)
- **0.3.19** · Órion: núcleo, bordas, rampas e terminais. [Release](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-6cfc238ced9e) · [APK](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-6cfc238ced9e/projeto-nova-debug.apk)
- **0.3.20** · Arsenal com inspeção 3D, filtros e builds persistentes. [Release](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-9460f5cb15b3) · [APK](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-9460f5cb15b3/projeto-nova-debug.apk)
- **0.3.21** · Agachar, ocultar analógico e corrigir temporizadores do Véu. [Release](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-3b1bace38dbd) · [APK](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-3b1bace38dbd/projeto-nova-debug.apk)
- **0.3.22** · Atalho do mapa, terreno, materiais e perfil de desempenho. [Release](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-7dc631e306fb) · [APK](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-7dc631e306fb/projeto-nova-debug.apk)

## Expansão NOVA 0.3.13–0.3.15 · 05/12/2026

- 0.3.13: passarela física até o Farol, Síntese, horizonte florestal, corrida R3 e locomoção em FPS/TPS.
- 0.3.14: Terra inicial (288 × 288 m), recursos dos ZIPs, nave, mapa, seis patrulhas, campanha, cache, som e animações inimigas.
- 0.3.15: Katana Carmesim do ZIP original sem munição, novos perfis de loot e persistência das recompensas.

- **0.3.13**: [Release](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-bed795111322) · [APK](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-bed795111322/projeto-nova-debug.apk)
- **0.3.14**: [Release](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-09d77340ec1a) · [APK](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-09d77340ec1a/projeto-nova-debug.apk)
- **0.3.15**: [Release](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-bbb6485f7b07) · [APK](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-bbb6485f7b07/projeto-nova-debug.apk)

## Ícone Android 0.3.11

Bordas preenchidas por uma ampliação desfocada da arte oficial. Máscara arredondada elimina os cantos pretos e preserva o nome NOVA. Validação no aparelho pendente.

## Remoção da plataforma abaixo do Farol

A superfície LowerCity foi removida da cena e do gerador a pedido do usuário. Teste visual no RedMagic pendente. Os problemas de dois sóis e dos inimigos continuam registrados.

## Revisão da praça e do piso do Farol

Removida a malha das faixas luminosas azuis da praça. O piso distante sob o Farol passou a usar o material de placas da praça, com projeção em metros, em lugar da textura excessivamente repetida. Verificação no Android e aprovação visual pendentes. Permanecem abertas as pendências dos dois sóis e dos inimigos.

## Ícone e horizonte publicados na versão 0.3.8

O APK foi publicado com o código cf2b21c649ce8317a871c059bd243b456414af6b. Ícone com proporção preservada, margem segura e camadas adaptativas próprias. Horizonte de Órion com panorama natural Qwantani Noon e mistura atmosférica. A captura real está em docs/capturas/aurora/horizonte_natural.jpg.

Validação Godot e compilação Android aprovadas. Pacote com versionCode 8 e versionName 0.3.8, assinatura v2/v3 verificada. APK com 126.505.768 bytes. [Download](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-cf2b21c649ce/projeto-nova-debug.apk). [Validação](https://github.com/lissandrosilva7098-lang/Project-nova-fps/actions/runs/46543542259).

Aprovação visual no RedMagic pendente. Permanecem abertas as pendências relatadas pelo usuário sobre dois sóis e a qualidade, texturas e animações dos inimigos, incluindo Knighty e WW.

## Revisão do ícone e horizonte

Ícone Android com proporção preservada e camadas adaptativas próprias. Panorama natural estático de lago e colinas integrado à faixa do horizonte de Órion, com névoa e transição suave para o céu. Responsável ChatGPT. Aprovação no aparelho pendente.

Relato do usuário após a versão 0.3.7. Dois sóis visíveis. Qualidade dos inimigos insuficiente. Knighty.fbx e WW.fbx aparecem sem texturas adequadas e sem animações perceptíveis no aparelho. A integração e os testes automatizados da versão anterior precisam de revisão visual. Pendências abertas para correção posterior.

## NOVA 0.3.7 · 30/11/2026

Lobby e Zênite com manhã e nuvens. Radar funcional, controles circulares e colimadores físicos. Cinco armas originais da linha Aurora, menu Personagem e três builds. Inimigos dos FBXs, munição derrubada e Véu espectral. Corrigidos corredor de tiro, câmera ao olhar para cima e sobreposição de controles.

## Entrega visual 0.3.6 publicada · 30/11/2026

Publicado o APK de teste do commit [0b36f8f32606](https://github.com/lissandrosilva7098-lang/Project-nova-fps/commit/0b36f8f32606affde3e47a598c1f134c52124fcb). Capturas padrão e Ultra disponíveis em `docs/capturas/orion/`.

## Bastião Órion 0.3.6 — revisão visual

Responsável anterior: ChatGPT. Base de referência: 019fedec30b2f533fdcd7fa48d24ddd6b27d9618, branch ccr-8c2eba1e-5sc3c5.

Última tarefa concluída: seis ZIPs localizados na release de auditoria, identificados pelo SHA-256 e inventariados. O pacote de estação, o APOLLO e o céu ambientCG foram extraídos e adaptados. Detalhes e licenças em ASSET_CREDITS.md.

Estado atual: praça, fachadas, naves, Farol, cúpulas, terminal e carga usam a nova seleção de materiais. Luz principal quente, névoa reduzida, arma guardada no lobby, céu fotográfico com camada volumétrica opcional no lobby e na arena. Configurações → Gráficos → Texturas Ultra HD troca a resolução durante a sessão.

Arquivos alterados: geradores do hub e arena, cenas, materiais e shaders de ambiente, controle de qualidade, apresentação da arma, esquema de configurações, teste do lobby, presets de exportação e workflow Android.

Próxima tarefa: avaliar a composição no RedMagic, registrar desempenho padrão/Ultra e obter aprovação visual. Após esta etapa, retomar as referências do HUD e das armas. A fila inclui mapa funcional no canto superior direito, slots abaixo do mapa, ADS pela mira física em primeira pessoa, menu de personagem/builds, duas moedas (cristal roxo e moeda básica amarela), tela de entrada única, inimigos, animações e munição derrubada.

Problemas pendentes: percepção de escala, iluminação e custo térmico precisam de teste físico. Licenças dos dois FBXs ainda não identificadas.

# Entrega validada em CI — NOVA 0.3.5 — 29/11/2026

Responsável: ChatGPT. Commit de código/build: a57462a4dbe0a2305ea4a21bf6217f3413a36b0d. Branch: ccr-8c2eba1e-5sc3c5.

Implementado: curadoria dos materiais PBR já existentes (estruturas, naves e armas), concreto CC0 Poly Haven em hub_stone/hub_wet_stone; mira holográfica por arma (anel violeta Nêmesis / chevron ciano Zéfiro); opção persistente Controles > Atirar e mirar junto (padrão desligado); mira oculta em recarga/troca/morte, ao esvaziar permanece oculta até novo disparo. Ícone corrigido para PNG verdadeiro 512 px com blob/hash conferido. Build Android agora falha caso a importação registre erro de recurso.

Testes reais em CI: 391 passaram, 0 falhas, 4.478 verificações. APK/exportação/assinatura aprovados; log sem erro de imagem ou script. Validação Godot completa 46297103436: success. Build Android 46297103437: concluído, Release publicada.

APK (94.498.116 bytes): https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-a57462a4dbe0/projeto-nova-debug.apk
Release: https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-a57462a4dbe0

Falhas intermediárias corrigidas: exports dos perfis estavam antes de script nos .tres; teste da última bala precisava aguardar a cadência e usar ticks físicos; ícone tinha extensão PNG com conteúdo WebP e depois transferência truncada, substituído por PNG 512 com SHA de blob validado. Texturas de concreto também tiveram hashes de blob conferidos.

O usuário informou que a versão anterior funciona. Esta 0.3.5 ainda precisa de avaliação visual e teste no RedMagic: mira manual e tiro+mira, trocar armas, esvaziar/recarregar/voltar a atirar, materiais no lobby/Assalto. Nenhum novo modelo 3D foi integrado; nenhum gasto. Créditos em ASSET_CREDITS.md e guia em NOVA_MATERIALS.md. Próxima tarefa: feedback do teste físico desta Release; continuar desta base completa.

---

# Entrega em validação — 29/11/2026: materiais e mira por arma

Responsável: ChatGPT. Base confirmada: 4a9cca5 (conteúdo completo restaurado). O usuário confirmou funcionamento do APK ce1d428b no aparelho, sem detalhar medições.

Aplicação dos PBR existentes a estruturas, naves e armas; concreto adicional CC0 Concrete/Rob Tuytel/Poly Haven em hub_stone e hub_wet_stone (3 mapas 1024 px, origem e hashes registrados). Nenhum modelo novo; nenhum gasto. Guia NOVA_MATERIALS.md.

Mira holográfica por arma: Nêmesis anel violeta, Zéfiro chevron ciano. Visível durante mira, oculta ao recarregar/trocar/morrer e com pente vazio; após esvaziar, volta só ao novo disparo real. Opção Controles > Atirar e mirar junto, desligada por padrão; funciona com toque, mouse e gatilho, mantendo mira manual. Implementação não altera trajetória/cadência/dano e não faz mira automática em inimigos.

Novos testes de integração: tiro+mira ligado/desligado, pente vazio/reabastecimento/disparo, perfil do HUD ao trocar, lobby/recarga e material concreto. CI e APK serão conferidos após este commit. Visual final e conforto dependem do RedMagic.

---

# Correção de continuidade — 29/11/2026

A auditoria anterior examinou a branch antiga e produziu um APK regressivo. O conteúdo completo existia no commit c16b9459ed4e68ff3946e65332b8a21c0f4d02fd (ccr-0ef3c016-6p3xap), incluindo lobby Bastião Órion, entrada animada, protagonista v3.1, Vórtice Nêmesis/Pulso Zéfiro, inventário/progressão e Assalto. A integração restaura a árvore completa desse commit e preserva o histórico das duas linhas com commit de integração de dois pais.

Correções: opção persistida de disparo contínuo; arrasto no próprio botão de tiro gira a câmera com sensibilidade de toque; arrastar além do topo do analógico trava movimento para frente e corrida após soltar, novo toque no analógico cancela; pausa, perda de foco e saída limpam a trava. Ícone do usuário em assets/ui/app/nova_app_icon.png, usado no projeto e nos presets Android (Godot ajusta os tamanhos na exportação).

Arquivos de continuidade antigos abaixo foram superados por esta correção. STATUS_ATUAL.md preserva os checkpoints do Claude; trabalho que existia apenas nos worktrees dele não pode ser recuperado do GitHub.

Próxima tarefa: CI completo e APK em Releases; depois testar no RedMagic. Nenhuma aprovação física presumida. Não retomar pelo APK regressivo nova-android-4098d7acc8c4.


## Resultado da entrega — 29/11/2026

Responsável: ChatGPT. Commit de código: ce1d428b74c7bdd5b455201b88e2803f438b2932. Integração com dois pais: 8f1730e8fe52d3bf22c5e798e7daa5fe0bd34735, preservando c16b945 e a linha anterior.

Build Android 46293344445 concluído com sucesso. Suíte no job do APK: 386 testes aprovados, 0 falhas, 4.451 verificações. Importação, exportação e verificação do APK aprovadas. Release: https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-ce1d428b74c7 . APK: https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-ce1d428b74c7/projeto-nova-debug.apk (89.606.634 bytes).

Conteúdo restaurado: base completa c16b945 (1.322 entradas da árvore, nenhuma ausente), lobby/entrada/protagonista v3.1, Nêmesis e Zéfiro, progressão e Assalto. Correções de toque: tiro contínuo opcional; arrasto no botão Fogo gira mira; corrida travada mantém movimento após soltar e cancela com novo toque no analógico ou limpeza de entrada. Imagem enviada pelo usuário aplicada ao ícone do projeto e presets Android. Validado em computador/CI; teste físico no RedMagic pendente.

Próxima tarefa: instalar esta Release no aparelho, verificar entrada/lobby/protagonista/troca das armas, ícone e gestos de toque. Não usar o APK regressivo 4098d7ac como base. Conteúdo não publicado dos worktrees do Claude permanece fora desta recuperação.

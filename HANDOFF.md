## Handoff · NOVA 0.3.50 — Fronteiras

- Base publicada: prévia 0.3.49 (`0db01eb582ff`). A Terra dobra a área percorrível, sem trocar as coordenadas das atividades antigas. Marte preserva as rotas e passa a usar relevo distante em camadas e um céu de poeira.
- Consulte [mudanças, curadoria de packs e roteiro no RedMagic](docs/NOVA_0.3.50_FRONTEIRAS.md) e [regras das bases](docs/NOVA_PLANET_OUTPOSTS.md). FPS, travadas de chegada e controles físicos exigem teste no aparelho.
- Qualquer APK para atualizar a prévia deve ter ID `com.projetonova.game.teste`, mesma assinatura e código de versão maior. Não exporte ou compartilhe as credenciais.

## Handoff · desempenho sobre NOVA 0.3.46

- Branch [`atelier/nova-0.3.46-desempenho`](https://github.com/lissandrosilva7098-lang/Project-nova-fps/tree/atelier/nova-0.3.46-desempenho), baseada em `8df1a40`. Limiar carrega as texturas do perfil em segundo plano. Terra e Marte preparam a superfície durante o trânsito orbital e conservam a chegada pelo pad.
- [Medições e roteiro do RedMagic](TEST_REPORT.md). O perfil de CPU mostra picos menores na entrada e na troca de cena. As metas de 110 objetos e 175 mil triângulos ainda falham na Limiar. A compilação de shaders e a renderização no Android e os picos remanescentes da Terra precisam de teste no aparelho.
- Esta revisão não acionou o Actions nem publicou APK. Para atualizar por cima da [prévia Android 0.3.46](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-8df1a40196a0-teste), exporte o APK de teste ARM64 com o ID `com.projetonova.game.teste`, a mesma assinatura da prévia e `versionCode` maior que 46 (e que o da última prévia publicada). `com.projetonova.game` é o pacote normal e não atualiza a prévia. Aplique a configuração no ambiente de exportação de teste, sem alterar o pacote normal. Antes de publicar no GitHub Releases, confira o ID e a versão do APK com `aapt2 dump badging` e compare o SHA-256 do certificado com o da prévia instalada usando `apksigner verify --print-certs`. Não versione a chave nem a senha. Se a chave da prévia não estiver disponível, não publique o APK como atualização por cima.

## Handoff · NOVA 0.3.46

- **Ao clonar:** siga a restauração dos arquivos licenciados no [README](README.md) antes de importar. Os arquivos de missão de maior volume são reconstruídos de originais com hash fixo. Não copie ZIPs de terceiros no Git sem checar os termos em `ASSET_CREDITS.md`.
- **Conteúdo:** [inventário por missão](docs/entregas/PACKS_POR_MISSAO_046.md). As instalações novas pertencem a atividades próprias na Estação Limiar, não aos mapas abertos. Verifique início, colisões, objetivo, combate, extração e persistência ao mudar uma missão.
- **No RedMagic com DeskPad:** mover o mouse sem clicar logo ao entrar, pausar e retomar, trocar a janela/monitor e verificar a volta da captura. Testar também o modo sem captura. Testes simulados não validam a política de ponteiro de cada modo desktop.
- **Mão:** conferir repouso, corrida, ADS e fim da recarga em armas leves, pesadas e lâminas. Escurecido e aproximado não substitui conferir a silhueta em movimento; o traje de terceira pessoa é independente.
- **Publicação:** o APK oficial é entregue apenas no GitHub. Não confundir validação local com um Actions concluído nem emitir uma Release antes das verificações.

## Histórico · NOVA 0.3.45

- No RedMagic, revise: velocidade do Sabiá em descida e giro; câmera sem olhar livre ao volante; mudança da cor dos ícones persistindo depois de fechar o jogo; cartas da Terra e de Marte; transição fria e repetida; instruções, rumo e metros nos objetivos.
- Estação Limiar → Atividades → Campanha → Arquivo de Quarentena. O [inventário de kits](docs/ARQUIVO_QUARENTENA_PACOTES.md) separa peças usadas de material ainda não integrado. Não confundir a presença do arquivo-fonte com um mapa jogável.
- O gráfico, as transições e os controles físicos precisam de confirmação no aparelho; automação headless não mede FPS Android.

## Histórico · NOVA 0.3.44 — Fenda Rubra

- No RedMagic: recolha itens andando, encha a reserva para verificar que munição sobrando fica no chão, depois gaste munição e atravesse a área de coleta novamente. Não confundir saque físico com baús ou recompensas diretas de missão.
- Teste a patrulha de Marte perto da crista, saia a pé do fundo da ravina pelos dois caminhos e confira os encaixes de Codreanu e Fio de Sílex. Veja o rendimento visual com Ultra e Órion/Terra com a mesma configuração.
- A homologação automatizada não substitui inspeção da iluminação/material nem FPS no aparelho.

## Histórico · NOVA 0.3.43 — Estação Limiar

- Nome de exibição atualizado; `hub_orion` e demais identificadores dos saves permanecem.
- Prioridades no RedMagic: LT do Sabiá freando antes de dar ré; câmera em terceira pessoa e corpo na cabine; colisão das asas e ausência de zumbido junto ao núcleo; granada sob os pés e quedas altas; transição fria e repetida à Terra.
- Em Configurações → Câmera → Perspectiva, selecione Terceira pessoa. Em teclado também existe T.
- Não inferir FPS ou tempo de chegada no RedMagic de testes headless. Conferir perfis Ultra e padrão no aparelho.

## Histórico · NOVA 0.3.40 — Fenda Rubra

- Branch de integração: `atelier/nova-fps-revisao-20261206`. A entrada no segundo planeta é pelo console de navegação e usa `mars_cinder` / `mars_landing`.
- O mapa jogável de Marte é uma região delimitada (192 × 192 m), e não uma reprodução de todo o globo. As rotas físicas e âncoras são declaradas em `world/mars/mars_world.gd`; a carta lê a mesma geometria.
- Os alienígenas são montados apenas na cena de Marte. As suas definições reutilizam a saúde, a detecção básica, o radar, o XP e o loot existentes. Os materiais originais e a licença constam em `ASSET_CREDITS.md`.
- Teste no dispositivo: Órion → Marte, caminhada até o Relé e o Observatório, rover no vale, cobertura contra o Vigia, esquiva contra o Semeador, reabertura da carta e retorno para Órion. Conferir FPS e temperatura no RedMagic, incluindo Ultra.

## Histórico · NOVA 0.3.35

Versão cumulativa publicada em 06/12/2026. Fonte do APK: `d6cc34c7d35756818067e5c07528eae4ebfad853`. [Release](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-d6cc34c7d357) · [APK assinado](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-d6cc34c7d357/projeto-nova-debug.apk) · [Validação Godot 4.7](https://github.com/lissandrosilva7098-lang/Project-nova-fps/actions/runs/47684823001) · [Exportação Android](https://github.com/lissandrosilva7098-lang/Project-nova-fps/actions/runs/47684851134). Na exportação: 549 testes e 7.082 verificações, zero falhas. Use este APK, não os links históricos abaixo.

- **Órion e Android:** progresso e recuperação de carga travada, entrada com recursos Ultra opcionais postergados, panorama 4K e superfícies 2K sem a camada volumétrica adicional no Android. Janelas Android maiores que Full HD usam um orçamento de pixels só para o 3D. Ícone e camadas do launcher em 512 × 512.
- **HUD e combate:** Configurações → Controles → Editar HUD → Esconder analógico oculta o desenho, não o movimento. Pular e Agachar nas novas posições; segundo toque de pulo no ar dá impulso. Soco e Granada são distintos. Toque em Trocar alterna leves; segurar seleciona pesada ou lâmina equipada. Meridiano usa munição especial; Glaive não gasta munição.
- **Terra e arte:** Várzea Cobalto, missão Eco da Várzea e Coletor da Várzea já estão no APK. A missão concluída abre o elevador; dois relés, Guardião e Óculo liberam baú persistente. Pórtico, abrigo e escotilha corrigidos; inimigos transpõem plataformas válidas. Braços e traje ajustados, nove ícones renderizados dos modelos e efeitos/recarga CC0 integrados.

**Próxima verificação:** teste físico no RedMagic 11 Pro+ com DeskPad/monitor (ainda não confirmado). Se o início continuar travando, anote a última indicação de progresso e se apareceu uma opção de tentar novamente depois de cerca de 45 s. O prazo cobre a espera pelo carregador em segundo plano, não a instanciação da cena ou a apresentação inicial. Se abrir e continuar em 30 FPS, compare no mesmo local com Ultra desligado/ligado: F10 ou Configurações → Depuração → Painel de desempenho. Registre FPS, Hz, limite, VSync, janela e tempos de renderização, mantendo as demais opções. O número “3D” do painel é a escala solicitada, não a escala efetiva com o orçamento Android.

## Histórico · NOVA 0.3.24

[Release](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-b2e5e00ba9aa) · [APK](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-b2e5e00ba9aa/projeto-nova-debug.apk) · `b2e5e00ba9aab813c4670cf30ad7bb8818acb964`. A versão é cumulativa. O APK de teste usa o mesmo certificado das últimas versões; não é produto da Play Store.

Depois de instalar por cima, teste o mouse com a HUD de toque visível. No Hangar Oeste selecione Terra: a decolagem, o voo e a chegada fazem a transição sem o painel genérico. Na Terra, Mapa fica em Pausa → Mapa ou M. Em Gráficos, Ultra tem o maior alcance e conserva o detalhe das superfícies. Se o mouse não responder, copie o relatório de F9 com o periférico conectado.

[Auditoria, causas e roteiro no celular](docs/auditoria/FIDELIDADE_DEZ_2026.md)

## Histórico · NOVA 0.3.22

Use o [APK cumulativo](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-7dc631e306fb/projeto-nova-debug.apk) ou a [Release](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-7dc631e306fb). Código publicado: `7dc631e306fb49965208dcdbe694685dfe7b71ce`. Preservados saves, navegação, campanha, patrulhas e fabricação existentes.

O jogo é só em primeira pessoa; o rig de terceira pessoa fica disponível apenas para desenvolvimento. Em Órion, confira as três estações laterais. Na Terra, compare a estrada e as árvores, passe sob um teto baixo e confirme que não dá para levantar até ter espaço. L3 agacha e R3 alterna a corrida. O Véu mostra o efeito e depois a recarga na mesma linha temporal.

Pendente: FPS sustentados, aquecimento, conferência touch e Machenike G5 Pro no RedMagic 11 Pro+. O Arsenal não simula mods, Poder por item ou estabilidade independente.

[Auditoria do refinamento](docs/auditoria/REFINAMENTO_NOVA_ANDROID.md) · [Perfil e roteiro móvel](docs/auditoria/REFINAMENTO_PERFIL.md).

## Histórico · NOVA 0.3.15

Três etapas validadas, assinadas e integradas à branch principal, preservando o histórico.

- **0.3.13**: [Release](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-bed795111322) · [APK](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-bed795111322/projeto-nova-debug.apk)
- **0.3.14**: [Release](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-09d77340ec1a) · [APK](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-09d77340ec1a/projeto-nova-debug.apk)
- **0.3.15**: [Release](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-bbb6485f7b07) · [APK](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-bbb6485f7b07/projeto-nova-debug.apk)

Terra: Hangar Oeste → console → Terra → confirmar. Console do pouso volta a Órion. Katana: Síntese do Farol → 8 Fragmentos Iônicos → slot corpo a corpo → V, toque ou B.

Pendente no RedMagic 11 Pro+: aprovação visual, verificação física do Machenike G5 Pro, FPS sustentados e aquecimento com texturas normais/Ultra. Planícies de Vidro é a primeira região, não o planeta inteiro.

[Auditoria e roteiro de testes](https://github.com/lissandrosilva7098-lang/Project-nova-fps/blob/bbb6485f7b07c2eb7c6c13a54f6a077420ecf7d6/docs/auditoria/EXPANSAO_NOVA_ANDROID.md).

## Ícone corrigido no NOVA 0.3.11

APK publicado, assinatura e suíte automatizada verificadas. Bordas preenchidas com imagem derivada da arte oficial e nome preservado. Visual no RedMagic pendente. [APK](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-142125714199/projeto-nova-debug.apk). Commit 142125714199ea283beb8fe145cea495cf113f38.

## Ícone Android 0.3.11

Bordas preenchidas por uma ampliação desfocada da arte oficial. Máscara arredondada elimina os cantos pretos e preserva o nome NOVA. Validação no aparelho pendente.

## NOVA 0.3.10 publicada

Removida a plataforma LowerCity sob o Farol, também do gerador. APK publicado e 396 testes aprovados com 4607 verificações. Revisão visual no RedMagic pendente. [APK](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-7506f5d4fb1e/projeto-nova-debug.apk). Commit 7506f5d4fb1e95e9bd5d4c044de7275a967de779.

## Remoção da plataforma abaixo do Farol

A superfície LowerCity foi removida da cena e do gerador a pedido do usuário. Teste visual no RedMagic pendente. Os problemas de dois sóis e dos inimigos continuam registrados.

## NOVA 0.3.9 publicada

Faixas luminosas azuis da praça removidas. Piso sob o Farol usa placas com escala corrigida. Suíte Godot e exportação Android aprovadas. Aprovação visual no aparelho pendente. [APK](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-e87a25ef9de1/projeto-nova-debug.apk). Código e87a25ef9de19184fed969ad709ce743513aa8a1.

## Revisão da praça e do piso do Farol

Removida a malha das faixas luminosas azuis da praça. O piso distante sob o Farol passou a usar o material de placas da praça, com projeção em metros, em lugar da textura excessivamente repetida. Verificação no Android e aprovação visual pendentes. Permanecem abertas as pendências dos dois sóis e dos inimigos.

## Ícone e horizonte publicados na versão 0.3.8

O APK foi publicado com o código cf2b21c649ce8317a871c059bd243b456414af6b. Ícone com proporção preservada, margem segura e camadas adaptativas próprias. Horizonte de Órion com panorama natural Qwantani Noon e mistura atmosférica. A captura real está em docs/capturas/aurora/horizonte_natural.jpg.

Validação Godot e compilação Android aprovadas. Pacote com versionCode 8 e versionName 0.3.8, assinatura v2/v3 verificada. APK com 126.505.768 bytes. [Download](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-cf2b21c649ce/projeto-nova-debug.apk). [Validação](https://github.com/lissandrosilva7098-lang/Project-nova-fps/actions/runs/46543542259).

Aprovação visual no RedMagic pendente. Permanecem abertas as pendências relatadas pelo usuário sobre dois sóis e a qualidade, texturas e animações dos inimigos, incluindo Knighty e WW.

## Revisão do ícone e horizonte

Ícone Android com proporção preservada e camadas adaptativas próprias. Panorama natural estático de lago e colinas integrado à faixa do horizonte de Órion, com névoa e transição suave para o céu. Responsável ChatGPT. Aprovação no aparelho pendente.

Relato do usuário após a versão 0.3.7. Dois sóis visíveis. Qualidade dos inimigos insuficiente. Knighty.fbx e WW.fbx aparecem sem texturas adequadas e sem animações perceptíveis no aparelho. A integração e os testes automatizados da versão anterior precisam de revisão visual. Pendências abertas para correção posterior.

## APK 0.3.7 publicado · 30/11/2026

396 testes aprovados e exportação Android assinada verificada. [Download do APK](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-cc5baafdd7a3/projeto-nova-debug.apk). Referência de código cc5baafdd7a37b46dc0f70dcfe40d0567bd56131. Validação no aparelho e aprovação visual pendentes.

## NOVA 0.3.7 · 30/11/2026

**ÚLTIMA TAREFA CONCLUÍDA** — Integrados lobby de manhã, nuvens em treinamento e Assalto, radar e controles móveis, colimadores físicos, cinco armas Aurora, menu Personagem com três builds, munição derrubada, Véu espectral de dez segundos e quatro inimigos dos envios.

**ESTADO ATUAL** — Compilação Android em curso. Corrigida a sobreposição do painel de armas na escala máxima. Aprovação visual e testes físicos no RedMagic pendentes.

**PRÓXIMA TAREFA** — Confirmar instalação e uso no Android, registrar FPS, aquecimento e avaliação visual.

**RESPONSÁVEL ANTERIOR** — ChatGPT.

**ARQUIVOS ALTERADOS** — Cenas, geradores, câmera, jogador, inimigos, modelos, definições, HUD, menu de personagem, persistência, testes e exportação Android.

**COMMIT DE REFERÊNCIA** — cc5baafdd7a37b46dc0f70dcfe40d0567bd56131.

**PROBLEMAS PENDENTES** — Validação física e aprovação visual. Compra de cristais requer integração de pagamentos.

## Entrega visual 0.3.6 publicada · 30/11/2026

**ÚLTIMA TAREFA CONCLUÍDA** — Entrega do APK do Bastião Órion com os materiais dos ZIPs, malhas APOLLO, céu do lobby e da Arena Zênite, texturas Ultra HD e arma guardada no lobby.

**ESTADO ATUAL** — APK publicado. A suíte passou nos 392 testes e as capturas da entrada foram verificadas no renderizador Mobile da Godot. [APK 0.3.6](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-0b36f8f32606/projeto-nova-debug.apk)

**PRÓXIMA TAREFA** — Validar no RedMagic a leitura do Farol e da esfera, comparar os modos padrão e Ultra do mesmo ponto e medir FPS e temperatura antes de ampliar o detalhamento.

**RESPONSÁVEL ANTERIOR** — ChatGPT.

**ARQUIVOS ALTERADOS** — Relatórios de continuidade e as duas capturas em `docs/capturas/orion/`. O histórico de implementação está abaixo.

**COMMIT DE REFERÊNCIA** — [0b36f8f32606](https://github.com/lissandrosilva7098-lang/Project-nova-fps/commit/0b36f8f32606affde3e47a598c1f134c52124fcb) na branch `ccr-8c2eba1e-5sc3c5`.

**PROBLEMAS PENDENTES** — Aprovação visual e medição no Android. Fachadas mais simétricas e praça com menos personagens que na referência. HUD, economia, ADS físico e builds seguem na fila.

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


---

## Registro anterior (histórico, não usar como estado atual)

# NOVA FPS — Handoff compartilhado

> Atualizado em 29/11/2026 após auditoria do repositório oficial.

## APK DISPONÍVEL — 29/11/2026

O workflow Android foi ajustado para publicar o APK debug verificado em GitHub Releases, sem usar o armazenamento de artefatos do Actions. Build do commit `4098d7acc8c4` concluído com sucesso: release `nova-android-4098d7acc8c4`, APK de 66.071.518 bytes em `https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-4098d7acc8c4/projeto-nova-debug.apk`. O workflow de validação deixou de publicar artefatos; os testes continuam intactos. Ainda falta teste físico no RedMagic.

## ENTREGA EM VALIDAÇÃO — 29/11/2026

ChatGPT adicionou em Controles a opção persistida de disparo contínuo ao segurar para armas semiautomáticas, mantendo cadência, projéteis, dano e munição; também adicionou trava de corrida ao arrastar o analógico acima do círculo. Arquivos: `core/settings/setting_keys.gd`, `core/settings/settings_schema.gd`, `weapons/weapon_controller.gd`, `ui/hud/touch/virtual_stick.gd`, `tests/cases/test_weapon.gd`, `tests/cases/test_touch_controls.gd`. CI do commit `1e89895`: validador, importação, carregamento e testes de comportamento aprovados (231 testes, 1.656 verificações, 0 falhas); workflow geral vermelho porque o armazenamento de artefatos do GitHub atingiu a cota. Teste físico Android ainda pendente. Próximo responsável: validar toque real no aparelho e resolver a cota de artefatos antes do próximo APK.

## ÚLTIMA TAREFA CONCLUÍDA

O último desenvolvedor, Claude, configurou a equipe de agentes especializados, as responsabilidades por área e o protocolo de continuidade. Nenhuma funcionalidade do jogo foi alterada nessa última entrega.

Commit: `e9865d4d9edb73f8023aecf3a374471ac5564dbd`  
Branch: `ccr-8c2eba1e-5sc3c5`

## ESTADO ATUAL

- Projeto Godot 4.7 / GDScript para Android, offline, com renderizador Mobile.
- Fase 02.3 implementada em código e aprovada nos workflows registrados.
- Gameplay atual: boot, menu, arena, movimentação, FPS/TPS, toque, teclado/mouse, arma Pulso Zéfiro, inimigo Rastreador, HUD, pausa, configurações, áudio e save.
- CI Godot mais recente da branch atual: sucesso no run `44867274408`.
- APK debug mais recente aprovado: commit `4b3767c`, run `44865789687`.
- Documentação central existente em `docs/EQUIPE/`; os arquivos raiz de continuidade foram criados nesta entrega.
- Não há comprovação física atual para RedMagic, Machenike G5 Pro, DeskPad, FPS, calor, memória, áudio ou visual final.

## PRÓXIMA TAREFA

1. Obter/instalar o APK debug aprovado no RedMagic 11 Pro Plus.
2. Testar, nesta ordem: abertura, arena, cursor/captura, mira, controle Machenike pelo diagnóstico F9, DeskPad, FPS com F10, calor/memória, áudio e aparência.
3. Registrar evidências e resultados em `TEST_REPORT.md`.
4. Corrigir apenas falhas confirmadas.
5. Só depois decidir o primeiro escopo executável da Fase 03 visual.

## RESPONSÁVEL ANTERIOR

Claude — último commit funcional/documental: `e9865d4`.

## ARQUIVOS ALTERADOS

Nesta auditoria:

- `CURRENT_STATUS.md`
- `HANDOFF.md`
- `ROADMAP.md`
- `TASKS.md`

Na entrega anterior do Claude: documentação em `CLAUDE.md`, `.claude/agents/` e `docs/EQUIPE/`.

## COMMIT DE REFERÊNCIA

- Cabeça da branch: `e9865d4`
- Fundação: `0711c33`
- Fase 02: `42e4a46`
- Fase 02.3: cadeia de commits iniciada em `d6ae81e`, `477111c` e `4b3767c`
- Organização da equipe: `e9865d4`

## PROBLEMAS PENDENTES

- Teste físico de cursor/captura no Android.
- Machenike G5 Pro sem compatibilidade declarada.
- DeskPad sem listagem confirmada/corrigida.
- FPS, calor, memória, áudio e visual no RedMagic.
- Sincronização corrida/câmera/animação ainda sem auditoria específica.
- Ausência de protagonista oficial final.
- Ausência de campanha, Assalto, loot, habilidades, chefes e progressão completa.
- Ausência de `NOVA_VISUAL_BIBLE.md`.
- Não gastar créditos Tripo/Meshy nem comprar assets sem autorização do usuário.

## REGRA DE CONTINUIDADE

Antes de qualquer alteração, consultar este arquivo, `CURRENT_STATUS.md`, `ROADMAP.md`, `TASKS.md`, `docs/EQUIPE/ESTADO_DO_PROJETO.md` e os commits recentes. Ao finalizar, atualizar o handoff e registrar testes reais.


## Resultado da entrega — 29/11/2026

Responsável: ChatGPT. Commit de código: ce1d428b74c7bdd5b455201b88e2803f438b2932. Integração com dois pais: 8f1730e8fe52d3bf22c5e798e7daa5fe0bd34735, preservando c16b945 e a linha anterior.

Build Android 46293344445 concluído com sucesso. Suíte no job do APK: 386 testes aprovados, 0 falhas, 4.451 verificações. Importação, exportação e verificação do APK aprovadas. Release: https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-ce1d428b74c7 . APK: https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-ce1d428b74c7/projeto-nova-debug.apk (89.606.634 bytes).

Conteúdo restaurado: base completa c16b945 (1.322 entradas da árvore, nenhuma ausente), lobby/entrada/protagonista v3.1, Nêmesis e Zéfiro, progressão e Assalto. Correções de toque: tiro contínuo opcional; arrasto no botão Fogo gira mira; corrida travada mantém movimento após soltar e cancela com novo toque no analógico ou limpeza de entrada. Imagem enviada pelo usuário aplicada ao ícone do projeto e presets Android. Validado em computador/CI; teste físico no RedMagic pendente.

Próxima tarefa: instalar esta Release no aparelho, verificar entrada/lobby/protagonista/troca das armas, ícone e gestos de toque. Não usar o APK regressivo 4098d7ac como base. Conteúdo não publicado dos worktrees do Claude permanece fora desta recuperação.

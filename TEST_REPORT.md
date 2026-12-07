## NOVA 0.3.46 · Estação Limiar e trânsito orbital · 07/12/2026

Base [`8df1a40`](https://github.com/lissandrosilva7098-lang/Project-nova-fps/commit/8df1a40196a081d6dec3fba0011caea4e5b99930). A branch [`atelier/nova-0.3.46-desempenho`](https://github.com/lissandrosilva7098-lang/Project-nova-fps/tree/atelier/nova-0.3.46-desempenho) contém os commits [Limiar](https://github.com/lissandrosilva7098-lang/Project-nova-fps/commit/15b3672b192d5c31e3328c8502099a99c5260c47) e [viagem](https://github.com/lissandrosilva7098-lang/Project-nova-fps/commit/7f9bff190eaa82c8dcb4f2fb5256fa5b0d08c352). A verificação das patrulhas levou a um [ajuste de compatibilidade](https://github.com/lissandrosilva7098-lang/Project-nova-fps/commit/2c32d972d3dd4f7b27246b6cefb8fbd3bb5a1693) para preservar a montagem síncrona de inimigos quando o mundo abre fora do voo.

### Estação Limiar

Em Godot 4.7.2 para Linux, o perfil de CPU mediu o quadro em que `SceneManager` adiciona a instância à árvore. Na rodada de referência usada na tabela, a leitura síncrona do panorama e das superfícies ocupou 511 ms na primeira entrada e 397 ms na seguinte. A instanciação do `PackedScene` levou cerca de 12 ms por entrada e os dois lotes estáticos juntos ficaram entre 42 e 45 ms. A primeira execução e a repetição foram no mesmo processo, com a primeira entrada fria para a estação.

O carregador passou a ler em segundo plano somente os arquivos do perfil selecionado e mantém suas referências até a aplicação na cena. A aplicação ficou em 0,20 ms e 0,17 ms na mesma ordem. O tempo total de espera por recursos e o maior intervalo sem quadro medem coisas diferentes. A alteração preserva os mesmos arquivos, sombreamento e configuração do perfil. O teste no modo Ultra confirmou superfícies de 2048 px e panorama de 4096 px em ambas as entradas.

| Entrada | Maior intervalo antes | Maior intervalo depois |
| --- | ---: | ---: |
| Primeira entrada | 784,0 ms, quadro 106 | 246,9 ms, quadro 173 |
| Segunda entrada | 630,3 ms, quadro 244 | 119,1 ms, quadro 338 |

A execução em Vulkan Forward Mobile por software usou llvmpipe em janela de 512 × 288 e o carregador em série da estação. O quadro 258 da base ficou 133 s sem retornar ao laço e, nesse intervalo, registrou 110 compilações de superfície, 27 de desenho e 42 de especialização. Na versão corrigida, a aplicação das texturas na montagem levou 8,2 e 0,21 ms, mas ainda houve picos de 115,5 e 13,8 s nos quadros 280 e 508. A execução corrigida reutilizou o cache de driver da primeira tentativa, por isso os valores de renderização não formam uma comparação controlada. Os dados de renderização virão do RedMagic.

A suíte focada no lobby teve 13 testes aprovados, 1 falha e 347 verificações. A falha anterior de geometria permanece em **142 objetos e 218.594 triângulos**, acima de 110 e 175.000, com 4 luzes pontuais. O teste usa os limites da revisão-base.

### Viagem

O pico de CPU da revisão-base ocorreu na troca para a superfície. Em Marte, a geração do terreno ocupou 407–469 ms em um único quadro, junto da criação de outros elementos. Na Terra, a leitura da eclusa Aurora, dos modelos de vegetação e das patrulhas, assim como a criação do jogador e dos inimigos, concentrava trabalho em poucos quadros. A confirmação e a decolagem sem renderização ficaram perto do intervalo normal entre quadros. A concorrência entre renderização e carregamento durante a decolagem ainda precisa de medição no aparelho.

A confirmação deixou de pedir a cena de destino. A solicitação começa quando a órbita cobre o viewport, que suspende o 3D do mundo de origem enquanto o viewport próprio da nave continua ativo. O mundo anterior é descartado antes da instanciação do destino. Durante a preparação pós-troca, os modelos são lidos em segundo plano. O terreno marciano e as patrulhas dos dois planetas são montados em partes. A cena continua encoberta pela órbita até poder revelar o pouso. O fluxo conserva a nave, os enquadramentos, a música e a transição de desembarque.

Maiores intervalos medidos em CPU, em milissegundos. Cada célula indica antes → depois. Os testes aceleraram o relógio da cinematográfica em 4× para a coleta sem renderização. Os intervalos medidos são de relógio real no computador e o projeto mantém o limite do perfil gráfico.

| Rota | Confirmação e embarque | Decolagem | Troca e preparação | Pouso e desembarque | Controle no destino |
| --- | ---: | ---: | ---: | ---: | ---: |
| Terra · 1ª viagem | 18,8 → 17,3 | 18,2 → 16,8 | 468,0 → 262,9 | 18,6 → 17,8 | 17,0 → 17,1 |
| Terra · 2ª viagem | 20,9 → 16,8 | 17,0 → 16,9 | 184,6 → 84,2 | 17,5 → 17,9 | 19,1 → 17,0 |
| Marte · 1ª viagem | 16,9 → 16,9 | 16,7 → 17,7 | 880,5 → 29,0 | 17,4 → 17,8 | 19,1 → 18,4 |
| Marte · 2ª viagem | 17,2 → 16,8 | 16,8 → 16,9 | 629,5 → 28,4 | 17,4 → 17,8 | 17,5 → 16,8 |

Na primeira viagem, a preparação levou cerca de 3,6 s nas duas medições da Terra. Em Marte, passou de 0,9 para 1,7 s. A montagem em partes prolonga a espera em Marte enquanto mantém o globo em movimento. Ainda há picos na Terra, inclusive na criação inicial do personagem. O objetivo desta revisão foi reduzir os quadros mais longos durante a passagem.

A revalidação após o ajuste das patrulhas passou em **32 testes e 362 verificações**, incluindo acesso à oficina APOLLO, superfícies dos planetas, inimigos e a suíte de navegação de 2 testes e 98 verificações. A suíte de navegação percorre o console e os retornos, verifica a órbita ativa durante a montagem, a restauração do viewport, o spawn, a pausa explícita e a ausência da tela genérica nos voos. A coleta repetiu duas viagens por planeta e seus retornos, com `earth_landfall`, `mars_landing` e `orion_hangar` confirmados. O validador estático registrou 0 erros e 56 avisos já presentes. A suíte global não foi rodada nesta revisão. Houve tentativas headless que esgotaram o prazo do carregador, na entrada e na ida à Terra. Para repetir a coleta de viagem sem esse bloqueio do ambiente de testes, a cena da estação e os shaders de céu/terreno foram resolvidos antes da rodada final. Os planetas continuaram sendo carregados e instanciados durante cada viagem. O procedimento mede principalmente a montagem e a entrega de controle, com uma condição de cache diferente da referência. A suíte de navegação da revisão-base já preparava a cena da estação no thread principal para contornar a condição do modo headless.

### Roteiro no RedMagic 11 Pro+

1. Com a versão que estiver medindo, escolha Alto e feche o jogo completamente. Grave a primeira entrada na Limiar. Volte ao título e entre de novo sem fechar o processo. Use o painel em Configurações → Depuração → Painel de desempenho, ou F10 no teclado, e anote os maiores tempos de quadro na entrada e ao assumir o controle.
2. Faça Limiar → Terra → Limiar duas vezes. Repita Limiar → Marte → Limiar. Marque na gravação a confirmação, a decolagem, a imagem orbital, o pouso e os primeiros segundos com o controle. Confira o pad de cada planeta e o Hangar Oeste no retorno.
3. Repita em Ultra no mesmo modo de tela e confira de perto o piso, as paredes do hangar e a nave. O globo deve continuar se movendo durante a espera orbital. Observe se a interface de pausa ou a tela de carregamento aparecem sem comando.

Medição física, renderização no RedMagic e validação de atualização por cima continuam pendentes. Esta etapa não disparou Actions e não gerou APK ou Release.

## NOVA 0.3.24 · 06/12/2026

Godot 4.7-stable, 449 testes aprovados, 0 falhas e 5.253 verificações. [Validação Godot](https://github.com/lissandrosilva7098-lang/Project-nova-fps/actions/runs/47616891934) · [Exportação Android](https://github.com/lissandrosilva7098-lang/Project-nova-fps/actions/runs/47616926965).

APK debug arm64, pacote com.projetonova.game, versionCode 24, 188.115.527 bytes. SHA-256 `c762f560ef8bea68ea10f8a95d26e90081b45f61016a270c6e3dd7c756f2fab9`. Assinaturas v2/v3 verificadas, mesmo certificado do build 0.3.22 (`9d6a40dc36ff3a320e9de14972f50848849a6c43e0cb8dc98771b331799141e8`). [Release](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-b2e5e00ba9aa) · [APK](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-b2e5e00ba9aa/projeto-nova-debug.apk).

Verificações novas: 20 testes de entrada física simulada; ausência de triângulos esticados no braço da Vésper; três níveis de grama; funções reais do Mapa; ida e volta sem o painel genérico; continuidade do chassis e orçamento de 175 mil triângulos e 110 objetos de malha visíveis após batching do Órion. O computador não reproduz DeskPad físico, FPS/VRAM reais do Android nem aquecimento.

[Auditoria, causas e roteiro no celular](docs/auditoria/FIDELIDADE_DEZ_2026.md).

## Refinamento NOVA 0.3.16 a 0.3.22 · 06/12/2026

Checagens e casos: 424/4.913, 426/4.932, 429/4.986, 430/5.015, 436/5.046, 441/5.138 e 443/5.147, por versão crescente. Todas as suítes de jogo com zero falhas. Godot 4.7: 443 testes, zero falhas, 5.147 verificações. [Validação](https://github.com/lissandrosilva7098-lang/Project-nova-fps/actions/runs/47608026013) · [Exportação Android](https://github.com/lissandrosilva7098-lang/Project-nova-fps/actions/runs/47608170678). APK 150.339.873 bytes, versionCode 22, assinatura v2/v3 com o mesmo certificado das versões 0.3.15–0.3.21. 

[Auditoria do refinamento](docs/auditoria/REFINAMENTO_NOVA_ANDROID.md) · [Perfil e roteiro móvel](docs/auditoria/REFINAMENTO_PERFIL.md).

Pendente: FPS sustentados, aquecimento, conferência touch e Machenike G5 Pro no RedMagic 11 Pro+. O Arsenal não simula mods, Poder por item ou estabilidade independente.

## Validação Android · 05/12/2026

| Versão | Testes aprovados | Falhas | Verificações | Exportação |
| --- | ---: | ---: | ---: | --- |
| 0.3.13 | 401 | 0 | 4664 | [Android](https://github.com/lissandrosilva7098-lang/Project-nova-fps/actions/runs/47558431108) |
| 0.3.14 | 416 | 0 | 4847 | [Android](https://github.com/lissandrosilva7098-lang/Project-nova-fps/actions/runs/47559549714) |
| 0.3.15 | 422 | 0 | 4921 | [Android](https://github.com/lissandrosilva7098-lang/Project-nova-fps/actions/runs/47560377787) |

Godot 4.7: importação, carregamento, execução das suítes e exportação aprovados. APKs com a mesma assinatura de depuração da 0.3.12, esquemas v2/v3 verificados. As suítes cobrem Farol, Síntese e save, animações, viagem e desembarque, colisões, objetivos, golpe sem munição e loot real.

Pendente no RedMagic 11 Pro+: aprovação visual, verificação física do Machenike G5 Pro, FPS sustentados e aquecimento com texturas normais/Ultra. Planícies de Vidro é a primeira região, não o planeta inteiro.

## Ícone corrigido no NOVA 0.3.11

APK publicado, assinatura e suíte automatizada verificadas. Bordas preenchidas com imagem derivada da arte oficial e nome preservado. Visual no RedMagic pendente. [APK](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-142125714199/projeto-nova-debug.apk). Commit 142125714199ea283beb8fe145cea495cf113f38.

## NOVA 0.3.10 publicada

Removida a plataforma LowerCity sob o Farol, também do gerador. APK publicado e 396 testes aprovados com 4607 verificações. Revisão visual no RedMagic pendente. [APK](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-7506f5d4fb1e/projeto-nova-debug.apk). Commit 7506f5d4fb1e95e9bd5d4c044de7275a967de779.

## NOVA 0.3.9 publicada

Faixas luminosas azuis da praça removidas. Piso sob o Farol usa placas com escala corrigida. Suíte Godot e exportação Android aprovadas. Aprovação visual no aparelho pendente. [APK](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-e87a25ef9de1/projeto-nova-debug.apk). Código e87a25ef9de19184fed969ad709ce743513aa8a1.

## Ícone e horizonte publicados na versão 0.3.8

O APK foi publicado com o código cf2b21c649ce8317a871c059bd243b456414af6b. Ícone com proporção preservada, margem segura e camadas adaptativas próprias. Horizonte de Órion com panorama natural Qwantani Noon e mistura atmosférica. A captura real está em docs/capturas/aurora/horizonte_natural.jpg.

Validação Godot e compilação Android aprovadas. Pacote com versionCode 8 e versionName 0.3.8, assinatura v2/v3 verificada. APK com 126.505.768 bytes. [Download](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-cf2b21c649ce/projeto-nova-debug.apk). [Validação](https://github.com/lissandrosilva7098-lang/Project-nova-fps/actions/runs/46543542259).

Aprovação visual no RedMagic pendente. Permanecem abertas as pendências relatadas pelo usuário sobre dois sóis e a qualidade, texturas e animações dos inimigos, incluindo Knighty e WW.

## Ícone e horizonte · validação em andamento

Conferido o nome NOVA no recorte circular simulado do Android. Conferido o panorama Qwantani Noon de 360 graus. Validação renderizada e compilação da integração em andamento. Relato do usuário após a versão 0.3.7. Dois sóis visíveis. Qualidade dos inimigos insuficiente. Knighty.fbx e WW.fbx aparecem sem texturas adequadas e sem animações perceptíveis no aparelho. A integração e os testes automatizados da versão anterior precisam de revisão visual. Pendências abertas para correção posterior.

## NOVA 0.3.7 publicada · 30/11/2026

Código da entrega `cc5baafdd7a37b46dc0f70dcfe40d0567bd56131`.

| Verificação | Resultado |
| --- | --- |
| Suíte Godot 4.7 | 396 testes aprovados, zero falhas e 4.608 verificações. |
| Fluxo completo do jogo | Workflow de validação aprovado, incluindo entrada, lobby, combate, câmera, pausa e autoteste do executor. |
| APK Android | 125.714.318 bytes, assinatura v2 e v3 verificadas. Conferida a presença dos modelos e do material Vefects no pacote. |
| Capturas | Sete imagens renderizadas em Godot Mobile em docs/capturas/aurora. |
| RedMagic físico | Instalação, FPS, temperatura e aprovação visual pendentes. |

SHA-256 do APK `4db126a961fe5338ef73d42bf3fa604b31a26451229e44519306d0a717129683`.

[Compilação e publicação](https://github.com/lissandrosilva7098-lang/Project-nova-fps/actions/runs/46536622622) · [Validação](https://github.com/lissandrosilva7098-lang/Project-nova-fps/actions/runs/46536622701) · [Release](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-cc5baafdd7a3)

## Entrega visual 0.3.6 publicada · 30/11/2026

Código testado em [0b36f8f32606](https://github.com/lissandrosilva7098-lang/Project-nova-fps/commit/0b36f8f32606affde3e47a598c1f134c52124fcb).

| Verificação | Resultado |
| --- | --- |
| [Suíte Godot 4.7](https://github.com/lissandrosilva7098-lang/Project-nova-fps/actions/runs/46318000039) | 392 testes aprovados, zero falhas, 4.490 verificações. O autoteste separado do executor produziu as duas falhas intencionais esperadas. |
| [Exportação Android](https://github.com/lissandrosilva7098-lang/Project-nova-fps/actions/runs/46318000022) | Suíte aprovada, pacote de depuração assinado e publicado. SHA-256 do APK: `f8202e752e20b1eded391ef3b7feb4b20750e23da36b26131f839ed5933ee652`. |
| [Captura renderizada](https://github.com/lissandrosilva7098-lang/Project-nova-fps/actions/runs/46317994976) | Entrada do jogador em 1280 × 720 nos modos [padrão](docs/capturas/orion/orion_padrao.jpg) e [Ultra HD](docs/capturas/orion/orion_ultra.jpg), Vulkan Mobile por software. |
| Orçamento estático do lobby | 102 objetos de malha, 157.735 triângulos e 3 luzes pontuais na medição da suíte. |
| RedMagic 11 Pro Plus | FPS, temperatura, memória e aprovação visual aguardam medição no aparelho. |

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

# Testes — restauração 29/11/2026

Suíte histórica preservada na base c16b945. Novos testes cobrem disparo contínuo, mira ao arrastar no tiro e trava de corrida após soltar. CI e exportação ainda serão executados após este commit. Teste físico pendente.


## Resultado da entrega — 29/11/2026

Responsável: ChatGPT. Commit de código: ce1d428b74c7bdd5b455201b88e2803f438b2932. Integração com dois pais: 8f1730e8fe52d3bf22c5e798e7daa5fe0bd34735, preservando c16b945 e a linha anterior.

Build Android 46293344445 concluído com sucesso. Suíte no job do APK: 386 testes aprovados, 0 falhas, 4.451 verificações. Importação, exportação e verificação do APK aprovadas. Release: https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-ce1d428b74c7 . APK: https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-ce1d428b74c7/projeto-nova-debug.apk (89.606.634 bytes).

Conteúdo restaurado: base completa c16b945 (1.322 entradas da árvore, nenhuma ausente), lobby/entrada/protagonista v3.1, Nêmesis e Zéfiro, progressão e Assalto. Correções de toque: tiro contínuo opcional; arrasto no botão Fogo gira mira; corrida travada mantém movimento após soltar e cancela com novo toque no analógico ou limpeza de entrada. Imagem enviada pelo usuário aplicada ao ícone do projeto e presets Android. Validado em computador/CI; teste físico no RedMagic pendente.

Próxima tarefa: instalar esta Release no aparelho, verificar entrada/lobby/protagonista/troca das armas, ícone e gestos de toque. Não usar o APK regressivo 4098d7ac como base. Conteúdo não publicado dos worktrees do Claude permanece fora desta recuperação.

## 0.3.46 — verificação para integração

- A restauração das fontes públicas funcionou também com cache vazio, usando hashes do APOLLO, MegaKit, Polyy, Kenney, ambientCG e Poly Haven. O validador estático termina com 0 erros; a importação headless do Godot 4.7.2 não acusou erro de script.
- Testes focados: DeskPad e entrada 50/389; câmera real 1/7; braços em jogo 14/786; pulso e manga 10/129; enquadramento 3/252; HUD 21/217; layout móvel/controle 1/20. Esses números são testes/verificações, não FPS do RedMagic.
- Missões novas foram executadas localmente: Estação Arquivista 2/144, Estaleiro de Reequipamento 2/122, Operação Lastro 2/48, Rede Meridiana 2/75, Vigília de Âmbar 2/34, Estação de Revezamento 1/32, Distrito Hélix 1/42, Reserva Lucerna 1/45, Corredor de Contenção 1/58, Convés de Suporte 1/38. Arsenal Quaternius 8/454.
- Não declarar a suíte global verde: na rodada ampla, verificações anteriores ainda apontaram orçamento do lobby e do protagonista, iluminação e divergências de validação antigas. Alguns testes desatualizados do HUD e da braçadeira foram corrigidos e reexecutados isoladamente; isso não apaga as falhas mais amplas.
- GitHub Actions: o teste isolado sem checkout ([execução 47783597156](https://github.com/lissandrosilva7098-lang/Project-nova-fps/actions/runs/47783597156)) encerrou antes da alocação do runner. A etapa de APK também ganhou separação entre exportação/alinhamento e assinatura para limitar memória. Sem APK validado no repositório e sem teste físico, a entrega continua em validação.
- Um APK ARM64 **0.3.46**, pacote `com.projetonova.game`, foi exportado e assinado separadamente no ambiente de verificação. A assinatura v2/v3 e a integridade do ZIP foram confirmadas. Os mapas acima estão no APK; não foi publicado como Release. A rodada ampla atingiu o relógio de 600 s, portanto o Actions passa a executar três blocos exaustivos com logs separados, mantendo todas as verificações obrigatórias.

### Revalidação após restaurar o checkout de 0.3.46

- Reconstituídos os arquivos da branch com conferência de hash. Os quatro GLBs do Convés de Suporte que excedem a capacidade do conector puderam ser reproduzidos a partir do RAR CC0 original e do conversor versionado: os quatro hashes Git coincidiram.
- Entrada: 21 testes e 132 verificações de gamepad, mais 21 testes e 211 verificações do fluxo misto. Em modo automático, um toque com controle conectado não repõe a HUD de combate móvel; desconectar permite que ela volte.
- Iluminação da oficina APOLLO: duas luzes globais causavam sobreposição no modelo e fora da oficina. Ficou uma luz local que não atinge a praça. O teste do mapa real passou 14 verificações, incluindo luz dos lotes, acesso ao terminal e colisões. O teste de orçamento confirmou quatro luzes no lobby, sem falhas de sobreposição. Ainda falha em 142 malhas e 218.594 triângulos, contra as metas anteriores de 110 e 175.000; os limites não foram alterados.
- Em checkout frio, as primeiras leituras de preloads aparecem antes da importação. O workflow geral também precisa completar a primeira passagem, salvar o log e exigir uma segunda passagem sem erros. A reimportação do projeto restaurado, com diretório de configuração gravável, registrou zero erros.

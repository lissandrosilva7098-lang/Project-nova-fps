# NOVA: auditoria e entregas da expansão Android

**Base auditada:** `ccr-8c2eba1e-5sc3c5`, commit `06a990b0e7cb`, NOVA 0.3.12. A branch `nova/terra-auditoria` contém os manifestos SHA-256 do anexo privado e a inspeção geométrica dos dois FBXs originais. Os modelos e o estado do jogo não foram inferidos da lista antiga de tarefas.

- O jogo já registra inventário, equipamentos/loadouts, recompensas de missão e saves em serviços comuns; o Bastião e os modos existentes não devem ganhar inventário paralelo.
- As capturas do RedMagic mostram a borda sem piso até a torre e a perspectiva sobre o panorama seco. A colisão do muro norte confirmava que não era só composição visual: a torre existente não era alcançável a pé.
- O personagem já tinha clipes completos, mas a seleção dos clipes e o movimento da visão em primeira pessoa não acompanhavam bem a caminhada. O controle usava L3 para corrida e R3 para câmera.
- O Knighty original não trazia imagens, materiais, rig nem clipes; a recuperação no 0.3.12 adicionou UVs, materiais PBR, rig e seis clipes. O WW original também não trazia rig ou imagens e permanece preservado no anexo; a malha otimizada do jogo é separada.
- O anexo privado contém os ZIPs Poly Haven Tree Small 02, Coniferous Forest Assets Pack, Various Forest Assets Pack, APOLLO, kit de estação e Crimson Katana, entre outros. Os três de vegetação são candidatos diretos ao mapa; os originais permanecem no anexo. Não embutir a katana sem verificar a licença aplicável.

## Entrega 0.3.13: Farol, Síntese, locomoção e vista

- Teste de aparelho: sair do terraço norte e cruzar a passarela até a estação do Farol sem pular; interagir e criar uma arma se houver Fragmentos Iônicos. As receitas usam o inventário e o save existentes.
- Teste de aparelho: caminhar e correr em FPS/TPS, acionar a corrida uma vez no R3 e voltar a andar ao desativar; mirar e deslocar lateralmente sem disparar a corrida. L3 agora alterna câmera, sem mudar o eixo da mira.
- Teste visual: encarar o Farol e olhar para baixo; a nova vista deve mostrar floresta, montanhas e ruínas tecnológicas em vez do panorama seco.
- A Terra e os fluxos de viagem e atividades não fazem parte deste APK. Só serão apresentados como testáveis em outro estágio após integração e verificação.

## Referências de linguagem visual e sonora

O menu de destino, os painéis de personagem e atividades e a organização por slots seguem princípios de leitura e hierarquia, não elementos copiados. Referências primárias: [Diretor de Destiny 2](https://help.bungie.net/hc/en-us/articles/45946334996756--7-Understanding-The-Director), [tela de menus](https://help.bungie.net/hc/en-us/articles/45753961638292--6-Navigating-The-Menu-Screen), [inventário](https://help.bungie.net/hc/en-us/articles/360049199931-Destiny-2-Inventory-Management-Postmaster-Vault-and-Character-Inventory) e [Sci-Fi Sounds CC0](https://kenney.nl/assets/sci-fi-sounds).

## Entrega 0.3.14: Terra / Planícies de Vidro

- Primeiro setor contínuo da Terra, 288 × 288 m, com floresta e rochas dos ZIPs fornecidos, estrada antiga, base Bastilha, Relé Norte, laboratório subterrâneo e esconderijos. Vegetação instanciada por setores de 48 m e colisões simplificadas. Atribuição dos derivados em `assets/earth/ATTRIBUTION.md`.
- No Hangar Oeste do Bastião, interagir com o console NAVEGAÇÃO ao lado da nave, selecionar Terra, confirmar a decolagem e desembarcar. Na Terra, o console do campo de pouso faz o retorno pelo mesmo sistema de viagens. O mapa local mostra terreno, estradas, marcos e jogador, sem revelar caches.
- Seis patrulhas, a campanha inicial Sinal Partido e um cache secreto usam o MissionRunner e o inventário existentes. A campanha e o cache não premiam duas vezes. Os itens reais e o progresso são armazenados no save.
- Áudio original da Nêmesis e da Zéfiro preservado. Cinco armas Aurora receberam perfis de disparo distintos com variações Kenney CC0, e o arsenal usa sons adicionais de troca, recarga intermediária, explosão da Caldeira e habilidade. Não há nova arma corpo a corpo nesta etapa.
- Verificação no RedMagic: entrar na Terra, seguir uma trilha e entrar no Arquivo a pé, concluir uma patrulha, voltar ao Bastião, fechar e abrir o jogo e conferir o saldo/itens. Medir estabilidade e aquecimento com Texturas Ultra desativado/ativado. Não afirmar 60 FPS até medir no aparelho.

## Entrega 0.3.15: recompensas e Katana Carmesim

- Reconhecimento e guardiões têm tabelas próprias, com faixa de nível, material utilizável na Síntese, conservação da distribuição de chefes e chance pequena de equipamento lendário onde houver candidatos.
- O HUD recebe somente itens e materiais realmente adicionados. Quando equipamento se converte em material, o resultado mostrado é o material, não a peça inexistente. O ganho de item grava o save ativo.
- A Katana de Dari usa a versão preparada do ZIP fornecido; equipamento do slot corpo a corpo via Síntese e teste por ação corpo a corpo (V, botão de toque e B no controle). O ativo derivado fica no APK, não no pacote de fontes.
- Checagem no dispositivo: testar um golpe em primeira e terceira pessoa, conferir que não consome munição, derrotar um guardião e verificar a recompensa depois de recarregar o save.

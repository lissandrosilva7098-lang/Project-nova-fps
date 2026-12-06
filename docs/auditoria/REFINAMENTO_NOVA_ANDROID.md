# Auditoria do refinamento Android

Base: `ccr-8c2eba1e-5sc3c5`, commit `cd16cc4ab6148623fe4d7b5e28b6b619d48298d9` (NOVA 0.3.15), anterior aos trabalhos desta rodada. O repositório é privado. As capturas enviadas pelo jogador foram examinadas, mas não incluídas no repositório.

## Evidência e causas verificadas

| Área | O que foi encontrado |
| --- | --- |
| Câmera | As capturas da Terra mostram TPS. Órion impunha essa perspectiva no código; a configuração, o controle, o toque e o teclado ainda permitiam alternar. O GLB dedicado aos braços FPS já existia; o controller visual movia principalmente a arma. A apresentação do corpo em menus pode ser preservada sem manter um modo TPS jogável. |
| Terra | As duas capturas mostram chão pintado sem cobertura rasteira, céu quase uniforme e montanhas com contornos muito angulares. Uma mostra um tronco fragmentado e folhas suspensas, ao lado de coníferas saudáveis. O exportador anterior simplificava a malha completa; Tree Small 02 ficou com apenas 27 triângulos de tronco. Todos os três GLBs de árvores usavam transparência BLEND para as folhas, incompatível com ordenação por árvore em um lote MultiMesh inteiro. |
| HUD | Nas duas capturas da Terra, o botão Mapa cobre a munição. Era um CanvasLayer com posição fixa, independente do painel de armas. |
| Órion | O piso visual central mede 56 × 52 m, mas o colisor antigo mede 120 × 120 m; os limites invisíveis não seguem a arquitetura. Há um núcleo decorativo sem a proteção física correspondente, e barreiras do Farol sem preenchimento visível. As imagens mais antigas do hangar e do Farol são referências de composição, não prova do novo terreno de Órion. |
| Modelos | O inventário Git tem 19 GLBs (55,2 MB), além de OBJ/fontes; nenhum FBX é usado diretamente na branch. A origem e os limites dos FBXs originais do anexo privado estão em `EXPANSAO_NOVA_ANDROID.md`. O maior GLB é Tree Small 02 (21,2 MB), com normais 4K; Oren, Iara e Brann precisam manter papéis e identidades existentes. |
| Arsenal e builds | Inventário, armas equipadas e três builds já persistem. Comparações devem reutilizar atributos reais; não fingir que existem encaixes ou atributos independentes onde a mecânica ainda não os implementa. |
| Habilidade | O efeito e o cooldown do jogador e os contadores de toque e desktop avançavam separadamente. A recarga começava junto da ativação; a duração e o contador de recarga precisam seguir a mesma máquina de estados da simulação. |

## Direção e direitos

- Silhuetas reconhecíveis e armadura modular: [referências artísticas da Bungie](https://www.bungie.net/7/en/News/article/46035/7_Destiny-2-Artist-Reference-Portal).
- Vendedores com função e pontos reconhecíveis: [A Torre](https://help.bungie.net/hc/en-us/articles/45546622514580--5-What-is-the-Tower).
- Armas, builds e interação por categoria: [menus de Destiny 2](https://help.bungie.net/hc/en-us/articles/45753961638292--6-Navigating-The-Menu-Screen), [inventário](https://help.bungie.net/hc/en-us/articles/360049199931-Destiny-2-Inventory-Management-Postmaster-Vault-and-Character-Inventory), [Diretor e uso de ícones](https://www.bungie.net/7/en-us/News/Article/monument_of_triumph_is_live). Essas referências não autorizam reutilizar recursos protegidos; não foram incorporadas ao APK.
- Texturas candidatas CC0 como [Leaves Forest Ground](https://polyhaven.com/a/leaves_forest_ground) foram pesquisadas. Só consideramos integrados os recursos listados com fonte, licença, arquivo e uso em `ASSET_CREDITS.md` ou no diretório do ativo.

## Critério de entrega

Cada etapa é um commit auditável. A validação Godot 4.7 executa a suíte do projeto; cada APK é exportado, testado e assinado separadamente. As contagens de renderização por software indicam custo relativo, mas não demonstram FPS real nem temperatura no RedMagic. O APK usa o mesmo identificador e certificado de depuração das versões anteriores.

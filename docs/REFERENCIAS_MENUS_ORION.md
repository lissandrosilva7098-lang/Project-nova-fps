# Direção dos menus de Órion

Referências visuais consultadas nas páginas oficiais da Bungie. O NOVA usa seus próprios modelos, ícones, nomes, tipografia e recursos; nenhuma imagem oficial é distribuída com o projeto.

| Tela | Princípio de referência | Decisão NOVA |
| --- | --- | --- |
| Builds | Vista de conjunto do personagem e atalhos para salvar/trocar configurações. [Evolução na Configuração de Personagens](https://www.bungie.net/7/pt-br/News/article/buildcrafting) · [Navegação do menu](https://help.bungie.net/hc/en-us/articles/45753961638292--6-Navigating-The-Menu-Screen) | Armas e armaduras separadas ao redor do herói. Inspeção, raridade e atributos do registro real. Ações de salvar e equipar vinculadas aos slots já persistidos. |
| Síntese | Estação física com escolha da arma, prévia e exigências antes de confirmar. [Guia de criação de armas](https://help.bungie.net/hc/en-us/articles/4415502983188-Weapon-Crafting-Guide) | Ambiente frio de bancada; receituário e materiais faltantes claros. Mostrar o saldo real; consumir e conceder numa transação do inventário atual. Não apresentar vantagens ou projetos que não existam. |
| Armeiro Brann-7 | Vendedor com catálogo e custos apresentados separadamente da criação. [Guia da Torre](https://help.bungie.net/hc/en-us/articles/45546622514580--5-What-is-the-Tower) | Balcão âmbar, estoque, detalhe do item e ação de compra explícita. Não duplicar o Arsenal e não usar pagamentos reais. |

A curva de pulo toma como referência o segundo impulso no ar do [movimento do Caçador](https://www.bungie.net/en/Explore/Detail/DestinyInventoryItemDefinition/4282591831), não os valores ou os nomes de Destiny. No NOVA, verificar segundo toque, aterrissagem, respawn e ausência de terceiro impulso.

## Checklist de integração

- Em Órion, abrir separadamente Builds, Síntese e Armeiro, confirmar foco e retorno por controle, teclado e toque sem bloquear o jogador.
- Salvar e aplicar build real. Fechar/reabrir, conferir armas e armaduras equipadas e sem gerar itens.
- Comprar e fabricar com saldo suficiente e insuficiente; verificar débito, posse e persistência. Inspecionar a nova adaga pelo Arsenal.
- Com teclado ou controle, confirmar que os quatro atalhos móveis não ficam por cima da tela. Confirmar retorno do modo toque sem reativar atalhos por evento emulado.
- Conferir o mesmo casco no hangar, na decolagem e na chegada à Terra, preservando o terminal e o cenário original.
- Confirmar pulo duplo no mesmo comando, ação da granada com recarga e a adaga no inventário, com ataque e comportamento anterior da Katana preservados.
- Revisar no RedMagic depois de instalar o APK assinado. Testes Linux/headless não confirmam a detecção física do DeskPad nem desempenho do aparelho.

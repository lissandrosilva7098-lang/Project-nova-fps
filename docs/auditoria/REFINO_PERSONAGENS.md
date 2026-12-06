# Etapa 3: personagens e materiais

Base auditada: NOVA 0.3.15. As capturas antigas recebidas mostram o hangar e o Farol de Órion, não os vendedores ou os inimigos; o diagnóstico de personagens veio das cenas e dos glTFs reais. A referência visual [The Tower, Bungie](https://help.bungie.net/hc/en-us/articles/45546622514580--5-What-is-the-Tower) é de leitura imediata da função de cada vendedor de uma base, não de reprodução de malhas, iconografia ou personagens protegidos.

| Componente auditado | Estado encontrado | Alteração |
| --- | --- | --- |
| Iara Vex | A projeção usava a mesma malha do protagonista. | Perfil de comandante próprio, capacete de viseira larga, placa assimétrica e padrão azul. A projeção permanece identificada pelo emissor aos pés; o painel continua sendo Atividades. |
| Brann-7 e Oren Sael | Mesmo robô com tintas diferentes, com acabamento metálico também nas partes flexíveis. | Brann recebe chassi pesado com duas lentes e articulações aparentes; Oren recebe traje longo, gola enlevada e leitor de pulso no braço. Os painéis atuais, Arsenal e Habilidades, permanecem associados aos IDs. |
| Cíclope / Scolitex | Os glTFs têm UV/esqueleto, mas os slots de material compartilhavam parâmetros idênticos dentro de cada modelo. O aviso luminoso acionava somente a malha de olho invisível do protótipo. | Carapaça âmbar do Cíclope e contraste cobre/petróleo no Scolitex. Os materiais do modelo ganham normal e rugosidade distintas; as lentes visíveis e individuais sinalizam o golpe, sem modificar dano, distância ou clipes. |
| Guarda do Farol / Lobo | O Guarda já possui UV, rig e aço escovado recuperado; o Lobo não trouxe UV no original e já usa mapeamento triplanar. | Guarda preserva textura, materiais e rig com relevo metálico adicional; o Lobo não foi substituído. |
| Protagonista / armas | O rig existente do protagonista continua sendo o corpo do jogo e os materiais do arsenal possuem caminhos próprios. | Avatares de vendedor não substituem esses recursos; braços/armas em primeira pessoa são tratados pela etapa 1. |

Cada vendedor tem uma malha skinned própria, até seis superfícies PBR e 11 ossos. As instâncias reutilizam as malhas geradas, e a renderização encerra a 45 m sem adicionar luzes dinâmicas. O movimento de olhar usa o jogador na área de interação; o gesto não substitui o evento usado pela interface. Fases de repouso diferentes evitam sincronização artificial. Reutilização do pacote Metal Plate 02 e novos [créditos ambientCG](../../assets/thirdparty/nova_people/ATTRIBUTION.md). A malha, os clipes e os trajes são originais de NOVA.

Roteiro: entrar em Órion, observar altura, acabamento e gesto de cada vendedor, testar os três painéis e, no mapa da Terra, verificar lentes do Cíclope/Scolitex ao preparar ataques. Renderização, temperaturas e desempenho sustentado no RedMagic 11 Pro+ precisam de teste no aparelho.

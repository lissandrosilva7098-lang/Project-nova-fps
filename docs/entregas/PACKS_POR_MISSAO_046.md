# NOVA · mapa de integração de packs 0.3.46

Objetivo: entrar em uma missão pela Estação Limiar e jogar no mapa próprio daquela instalação. Instalar um arquivo no projeto, instanciar o modelo no mapa, testá-lo jogando e publicar uma versão no GitHub são estados diferentes.

## Originais recuperados ou substituições aceitas

| Família | Fonte verificada e fidelidade | Integração / papel |
|---|---|---|
| RBGamedesign APOLLO Collection 01 | ZIP da Godot Asset Store com o mesmo SHA-256 do anexo privado; CC BY 4.0. 66 modelos e mapas originais, sem reescalar. | Operação Lastro, Estação Arquivista e Estaleiro de Reequipamento. As variantes de mesma sala (com/sem teto, por exemplo) não devem ser sobrepostas. |
| Quaternius Modular Sci-Fi MegaKit Standard | CC0, fonte do OpenGameArt já usada pelo projeto; 191 modelos glTF originais e 21 atlas na dimensão original, até 2048. | Rede Meridiana, 188 peças estáticas em uso e três espécimes animados. Pro/Source não são o Standard. |
| Polyy.AI 3D Aliens Pack | ZIP original CC0; 16 GLBs com 20 clipes nativos por modelo. | Corredor de Contenção, sete adversários e nove civis em três abrigos. A escala de animação dos inimigos não implica que os clipes originais incluem locomoção de combate. |
| Kenney Space Station Kit 1.0 | OpenGameArt, upload de Kenney, CC0. 97 GLBs exatamente como entregues. | Vigília de Âmbar; três dutos também são usados na Estação de Revezamento. Substituição para a função do Starter Kit de Creepy Cat. |
| 3DModelsCC0 Sci-fi Props | Nove FBXs originais convertidos sem simplificar malhas nem redimensionar texturas. São 32 mapas a 2048² e quatro mapas da cadeira a 4096² no jogo. | Convés de Suporte usa os nove adereços, com gerador, câmara, armário, contêiner e terminal integrados à missão. |
| Niko 3D Models | Seis edifícios adaptados do projeto original, autorização comercial do autor em créditos. | Apagão no Distrito Hélix. Fachadas com colisão; não simula interiores inexistentes no conjunto. |
| Viktor Hahn Station 02 | CC BY 4.0; duas malhas adaptadas estão no projeto. | Estação de Revezamento: Exterior original e circuito interno feito no NOVA com Kenney. |
| Dari / floresta | As malhas licenciadas anteriormente já estão no NOVA. Os arquivos integrais da entrega privada não estavam disponíveis no checkout. | Reserva Lucerna usa o subconjunto existente e quatro variações de Fern 02 de Rico Cilliers e Rob Tuytel, CC0, com recorte/normal/ARM nativos em 4K. |
| ambientCG Day Sky HDRI 054 A 4K | CC0; SHA-256 do ZIP exato do anexo e mapa HDR/tonemapped do autor, sem reescalar. | Reserva Lucerna. Em Ultra, fonte HDR original; demais perfis podem economizar memória sem fingir que têm o mesmo formato. |
| A1MERCet e Mint | Challenger, HitPoints, Point, Codreanu: 16 fontes 4096² CC0 originais, materiais importados preservam o rig. Fio Boreal/Mint: mapas 2048² nativos já verificados. | Equipáveis e persistentes, sem trocar as armas base. |
| Referências de armas OBUR e Freeform | Originais não disponibilizados na cópia de trabalho e exigem acesso autorizado no provedor. | Nova família Quaternius Sci-Fi Gun Pack (7 armas fictícias CC0). Seus materiais originais usam cores de superfície e não têm mapas 4K; não foram retocados apenas para alegar uma resolução que não existe. |

## Restrições verificadas

- O ZIP exato **Sci-fi Starter Kit / Creepy Cat** foi recuperado da Godot Asset Store e conferido. Embora a ficha externa diga MIT, o `LICENSE.txt` do pacote proíbe o upload dos assets a repositórios e serviços de arquivos. O NOVA não inclui os arquivos; a função de instalação modular passa ao kit CC0 Kenney.
- O sampler **5 Free Sci-Fi Spaceship & Station Textures** do AssetSmithy pode ser usado em jogos, mas o autor proíbe repartir as imagens brutas. Como a entrega é um repositório para continuar o projeto, a alternativa é o conjunto de materiais PBR CC0 em resolução nativa da Rede Meridiana, não uma cópia do sampler no GitHub.
- O FBX WW, o FBX Knighty e os ZIPs restantes existem como anexos de um rascunho privado do GitHub, não na árvore de trabalho. Geometria, licença e versão não devem ser inferidas pelo nome. A auditoria anterior registra os rigs recuperados no jogo. Não substituir por versões não verificadas nem publicar os originais de terceiros sem permissão.
- Os demos, fontes Blender repetidas, FBX/OBJ duplicados da mesma malha, código de editor de terceiros e gifs promocionais não são conteúdo de jogo. Originais recuperados não foram executados. A conversão APOLLO separa imagens e buffers sem reduzir resolução, mantendo dependências locais e hashes.
- O [teste isolado de runner](https://github.com/lissandrosilva7098-lang/Project-nova-fps/actions/runs/47783597156) não fez checkout nem compilação: falhou com zero etapas e sem runner tanto quanto o workflow de APK. As anotações privadas não são retornadas pelo acesso atual. Não atribuir a falha a um erro de código sem o log do GitHub.

# Project NOVA · Capacete do protagonista

Primeira entrega para aprovação da geometria. A cena Blender contém 81 objetos de malha editáveis, organizados em oito coleções funcionais, três pranchas de referência incorporadas, quatro câmeras e iluminação de estúdio. Os cinco materiais de estudo são tons de cinza. A luz e as cores da referência não foram projetadas sobre o modelo.

## A · Leitura da referência

A imagem fornecida tem 1536 × 635 px. As caixas aproximadas do desenho são x=58…493, y=124…623 na frente, x=565…975, y=141…582 no perfil e x=1028…1416, y=138…582 atrás. A frente foi desenhada maior. As três vistas foram registradas separadamente para representar um campo quadrado comum de 374 mm. O perfil permanece voltado para a esquerda. A frente, o perfil e as costas usam câmeras ortográficas. A quarta câmera é perspectiva.

Na vista frontal, o escudo acima da lente se estreita de cerca de 145 px para 75 px. Sua aresta inferior desce até aproximadamente y=408. A lente termina em torno de y=545 no centro e encurta perto das têmporas. Em perfil, o ressalto da testa chega a x≈565 e o queixo recua até x≈625. O conjunto lateral divide-se em um suporte poligonal, coroa escalonada, junta e tampa. Atrás, o arco abaixo da placa occipital muda de altura nos dois lados antes de alcançar a nuca.

A imagem fornece proporções projetadas. A espessura das placas, o interior, a profundidade dos chanfros e a posição do pivô exigiram estimativas. A simetria bilateral e a profundidade das peças do lado oculto foram inferidas. Usaram-se 0,68 mm por pixel de perfil como escala de trabalho, com fatores de imagem 1,125 para a frente e 1,015 para as costas. A elevação das câmeras foi estimada em 5°, 0° e 1,8°, respectivamente. A escala absoluta foi escolhida em relação ao protagonista existente.

## B–D · Construção e revisão

O modelo tem um casco interno oco, coroa longitudinal, escudo frontal central, asas temporais, lente recuada, guarda mandibular, insertos diagonais, módulos de anéis independentes, rebordo cervical e insígnias em relevo. A mandíbula avança na frente da abertura do pescoço. O casco interno acompanha a face inferior das placas. O arquivo de autoria mantém os modificadores de chanfro e as normais das placas. As referências ficam na coleção Blueprint, oculta ao abrir o arquivo. As imagens correspondentes também estão cadastradas no fundo de cada câmera ortográfica.

A comparação usa renderizações do modelo e uma mistura a 50% com as imagens originais registradas. O traço turquesa segue a silhueta renderizada. No quadro de apresentação foi uniformizado apenas o fundo externo de cada recorte. As imagens do blueprint mantêm os pixels do capacete da referência.

| Vista | Interseção/união das máscaras externas | Distância dos contornos, percentil 95 |
| --- | ---: | ---: |
| Frente | 94,7% | 12,3 px |
| Perfil | 96,2% | 8,1 px |
| Costas | 93,9% | 16,2 px |

A máscara de referência foi traçada manualmente. A distância usa os dois sentidos entre contornos em pixels da vista original. Essas métricas descrevem somente o contorno externo. As junções de placas, o relevo orbital e o encaixe do visor devem ser avaliados diretamente nas imagens. Os desvios mais visíveis concentram-se nos ombros superiores do casco, na transição da mandíbula para a gola e na largura do rebordo inferior visto por trás. A vista de baixo e o interior não possuem referência.

## E–F · Materiais de estudo e exportação

O GLB tem 27.764 triângulos, 12 malhas funcionais, 27 superfícies de material e cinco materiais de estudo, sem texturas externas. A exportação reúne ferragens rígidas para reduzir a fragmentação do arquivo de jogo. O Blender mantém as peças individuais. UVs de produção, texturas PBR, validação de interseções com as outras armaduras e orçamento de desempenho no aparelho ficam para depois da aprovação geométrica.

Dimensões do GLB em Godot (largura × altura × profundidade): **0,2670 × 0,2971 × 0,2771 m**. O eixo vertical é +Y e a frente é −Z. O pivô local fica no encaixe da cabeça. O ponto de repouso do osso real do protagonista, no espaço do esqueleto, é aproximadamente (0, 1,659338, −0,043162) m. Para montar o acessório, instancie o GLB como filho de um BoneAttachment3D ligado ao osso head, com transformação local identidade.

## Verificação

O arquivo de autoria foi reaberto no Blender 4.3.2. A verificação das malhas com modificadores avaliados encontrou zero arestas não-manifold em cada peça e zero triângulos de área inferior a 10⁻¹³ m². O GLB passou por verificação de índices, coordenadas e normais. A importação no Godot 4.7.2 e a cena de revisão foram executadas em modo headless. O GLB acompanhou a posição e a rotação do osso head de nova_protagonist.glb em −28°, 0° e +28° de giro. Esse teste cobre vínculo rígido, sem medir folga em todas as animações nem desempenho no Android.

A cena Revisao.tscn abre a inspeção do asset no Godot. Os quatro botões selecionam as vistas e o arrasto gira a câmera. O capacete anterior continua disponível no projeto.

# Arsenal · Carga de campo

O Arsenal abre na configuração de armas, no Bastião Órion e na pausa de campo. O catálogo de inspeção continua em uma aba separada, e as telas do Intendente e da Síntese mantêm seus próprios controles. A configuração mostra o Super Véu e três espaços de armas. A vitrine é feita dos modelos 3D equipados, sem renderizar um corpo de terceira pessoa. Um espaço vazio é mostrado como vazio; inspecionar uma arma não a equipa nem a adiciona ao inventário.

| Espaço | Reserva | Papel |
|---|---|---|
| Primária | Infinita, mas o carregador tem capacidade e recarga | Combate sustentado |
| Secundária | Especial, a mais rara dos cartuchos | Armas lendárias, para situações em que o desempenho justifica o gasto |
| Pesada | Pesada, escassa, mas mais frequente que a especial | Armas de alto impacto. Lâminas ocupam este espaço, mas não consomem cartuchos |

O jogo separa o espaço de equipamento da raridade. Comum, Épico e Lendário descrevem a disponibilidade e a identidade de cada arma, não uma ordem absoluta de eficácia. Compare dano por disparo, cadência, alcance, dispersão e tempo de recarga em vez de ordenar automaticamente pelo rótulo. Para preservar perfis e builds anteriores, os IDs internos dos espaços continuam `kinetic`, `energy` e `glaive`.

## Óculo Explorador

A unidade aliada reaproveita o modelo já usado na Terra. Segue o personagem flutuando de lado, recua em passagens apertadas e volta à formação quando há espaço. O seguidor não ataca, não recebe dano nem gera recompensas. As outras unidades hostis do mesmo modelo e os confrontos existentes continuam no mapa.

## Teste no Android

1. Abra o Arsenal, alterne entre os três espaços e filtre por raridade. Equipe uma arma que possui, salve uma build e reaplique. O modelo central deve acompanhar a arma realmente equipada.
2. Esgote o carregador da Primária e recarregue. Gaste munição da Secundária; troque de arma, reabra o Arsenal e volte a ela. A reserva especial não deve recarregar sozinha.
3. Na Terra, corra, pule e vire uma quina estreita. O Óculo mantém distância, nunca bloqueia a mira e não deve atravessar a parede para alcançar o jogador.
4. Abra o Arsenal pela pausa de campo e use Voltar. A pausa continua aberta até você escolher Continuar. O menu continua navegável com toque e direcional.

### Composição da vitrine

As três armas flutuam em coluna fixa: Primária, Secundária, Pesada. A
selecionada recebe foco, luz e um pequeno aumento de escala sem trocar de
posição com as outras duas. O visual usa a cena 3D indicada pela definição
da arma, a mesma usada no jogo. Alterar o recurso de modelo atualiza a
vitrine sem precisar criar uma segunda versão da arma para o menu.

Há dois espaços de build ativos. A antiga terceira build continua intacta
nos dados do perfil para compatibilidade, mas não pode ser aplicada nem
sobrescrita neste menu. A revisão não muda o combate, o balanceamento da
munição nem o comportamento do Óculo.


O acabamento da vitrine usa fundo grafite neutro, gravura orbital e luz de
estúdio quente com recorte frio discreto. As três armas continuam em uma
coluna sem placas opacas; o papel das cores é indicar raridade e foco, não
pintar a tela inteira. A seleção, o toque e a navegação por controle
continuam independentes do acabamento visual.

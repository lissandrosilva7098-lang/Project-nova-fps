# Arsenal NOVA: espaços, raridade e munição

O Arsenal oferece três espaços de combate independentes. Os IDs antigos
`kinetic`, `energy` e `glaive` continuam no save. São nomes técnicos,
não tipos de dano.

| Espaço | Recurso | Armas disponíveis |
| --- | --- | --- |
| Primária | Reserva infinita; carregador e tempo de recarga continuam valendo. | Vórtice Nêmesis (Épico), Lúmen P4, Relé e Vésper (Comum) |
| Secundária | Cartucho especial (roxo). O tipo mais difícil de encontrar. | Pulso Zéfiro e Meridiano R7 (Lendário) |
| Pesada | Cartucho pesado (âmbar); katana/adaga ocupam o espaço, mas não usam munição. | Caldeira M6, Katana Carmesim e Adaga Íon Vestígio (Épico) |

No controle e no toque, pressione para alternar primária e secundária e
segure para sacar a pesada selecionada. A raridade indica disponibilidade
e identidade; pistola e carabina comuns mantêm dano por tiro competitivo,
e Vésper tem alta cadência à curta distância. Rifle lendário de precisão
tem impacto alto e cadência baixa. A Caldeira tem o maior volume de fogo,
compensado pela reserva finita, dispersão e recarga. São valores iniciais
de balanceamento, não medidas de desempenho ou do RedMagic.

A cada baixa há no máximo um cartucho físico nos seguintes percentuais:

| Tipo de inimigo | Pesada | Especial |
| --- | ---: | ---: |
| Comum | 24% | 5% |
| Elite | 42% | 12% |
| Chefe marcado no evento | 65% | 21% |

As chances são independentes do sorteio de itens. Cada cartucho recupera
até um carregador na reserva da arma compatível em mãos ou no Arsenal
atual. A reserva infinita não recolhe cartuchos. Se a reserva compatível
estiver cheia ou não houver arma equipada daquele tipo, o cartucho não é
consumido. Itens das armas continuam usando inventário, síntese, vendedores,
recompensas e regras de não duplicação já existentes.

As armas limitadas começam com um carregador e a reserva zerada. Em jogo,
trocar arma, desequipar e reequipar, morrer ou viajar não cria cartuchos.
Pente e reserva por arma limitada são guardados na seção versionada
`loadout` do save; saves antigos adotam a regra nova ao carregar. Um item
equipado que mudou de categoria vai para o slot novo se estiver vago; caso
contrário permanece no inventário, sem forçar a troca. Builds de armas
usam a mesma migração e preservam o equipamento legado.

# Habilidades

> Especificação viva. Estado real primeiro; plano depois. Atualize ao mudar o sistema. Estados: Planejado · Em desenvolvimento · Implementado · Testado (computador) · Pendente · Bloqueado.

## Estado: Planejado (onda B)
`AbilityDefinition` (id, slot, recarga, cena de efeito, parâmetros) + `AbilityController` no jogador, ações `ability_1` (LB/Q) e `ability_2` (RB/F), HUD com recarga radial pelos sinais `ability_used`/`ability_ready`.

Iniciais: `vortex_burst` (Explosão Vórtice — esfera de energia arremessada, dano em área e puxão leve) e `phase_dash` (Investida de Fase — avanço curto com invulnerabilidade breve e rastro). Recarga só como equilíbrio de combate (sem energia diária). Atributo Foco reduz a recarga.

# Movimentação

> Especificação viva. Estado real primeiro; plano depois. Atualize ao mudar o sistema. Estados: Planejado · Em desenvolvimento · Implementado · Testado (computador) · Pendente · Bloqueado.

## Estado (Testado)
Andar, correr (L3/Shift/analógico na borda), pular, gravidade, inclinação do corpo, reaparecimento ao cair. `player/player.gd`, `player/components/player_locomotion.gd`. Velocidade lida por `walk` < 3,2 m/s ≤ `run`.

## Planejado
Esquiva/deslizamento e investida (`phase_dash`, habilidade da onda B), atributo Mobilidade do loadout modificando velocidade (API do `PlayerData`).

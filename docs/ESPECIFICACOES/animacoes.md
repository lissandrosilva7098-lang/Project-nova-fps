# Animações

> Especificação viva. Estado real primeiro; plano depois. Atualize ao mudar o sistema. Estados: Planejado · Em desenvolvimento · Implementado · Testado (computador) · Pendente · Bloqueado.

## Estado (Testado — computador)
Protagonista v3: 11 animações por keyframes no Blender (`tools/blender/build_protagonist.py`),
mesmos nomes e ossos do contrato: `idle`, `idle_combat`, `walk`, `run`, `jump`, `air`, `fall`, `aim`,
`shoot`, `reload` + **`idle_lobby`** (nova). `AnimationTree` com locomoção + pose de mira e
`shoot`/`reload` filtrados à parte superior; correção de mira do tronco; capa com molas.
Inimigo: animações da TPS Demo ligadas ao estado.

Revisão v3 ("menos robótico"):
- pés plantados por IK (`plant_feet`) em `idle`, `idle_lobby`, `idle_combat`, `aim`: o quadril
  transfere o peso de uma perna para a outra sem os pés escorregarem;
- respiração (peito abre, ombros sobem) em todos os parados; `idle` passou a 4 s (2 respirações);
- contrarrotação tronco × quadril e cabeça que estabiliza o olhar em `walk`/`run`; rolamento do
  pé (calcanhar → ponta), joelho absorvendo o contato, quadril balançando de lado;
- sobreposição/atraso: quadril → tronco → braços → arma (fases deslocadas);
- `shoot` com retorno de mola; `reload` com o tronco acompanhando a mão; `jump` com antecipação.

`idle_lobby` (6 s, ciclo; em `CharacterVisual.loop_animations`): parado relaxado para o lobby —
peso na perna direita (contrapposto), arma pendurada ao lado da perna, mão esquerda no cinto,
respiração lenta, olhar passeando. v3.1: a mão direita segura a arma por `hold_gun` (cano para o chão, ao lado da coxa, visível de frente e de 3/4). Para usar: `visual.play(&"idle_lobby")` (o dono do lobby integra).

## Planejado
Braços FP (`fp_idle`, `fp_fire`, `fp_reload`, `fp_equip`, `fp_sprint`, `fp_melee` — prontos), golpes
da glaive, dano/morte do jogador, animações dos novos inimigos e do chefe.

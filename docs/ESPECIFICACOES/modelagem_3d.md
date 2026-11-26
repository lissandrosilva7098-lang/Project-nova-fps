# Modelagem 3D

> Especificação viva. Estado real primeiro; plano depois. Atualize ao mudar o sistema. Estados: Planejado · Em desenvolvimento · Implementado · Testado (computador) · Pendente · Bloqueado.

## Pipeline (Testado)
Blender 5.2.4 headless (`bpy` em venv), scripts reprodutíveis em `tools/blender/` (`nova_bpy.py` + um script por asset), exportação GLB (personagens) ou OBJ por peça + `.tscn` (armas), validação no Godot por teste e captura real. Detalhes: `docs/PIPELINE_3D.md`.

## Orçamentos mobile
Personagem ≤ 14 mil tri · arma 1ª pessoa ≤ 9 mil · inimigo ≤ 9 mil · chefe ≤ 20 mil · braços FP ≤ 6 mil · texturas ≤ 1024 px (2048 no pacote HD).

## Tripo
Estratégia em `docs/FASE3_PLANO.md` §6 (nada gasto; sem conector nesta sessão).

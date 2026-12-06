# Adaga Íon Vestígio

Arma fictícia original do NOVA, feita em Blender para o jogo: cerâmica lunar, bisel de aço escovado, canal de grafite, empunhadura modular e discretas incrustações turquesa e latão. O GLB está integrado ao Arsenal, sem render decorativo substituindo o modelo. A origem visual fica no centro da empunhadura, com a ponta em −Z no Godot.

- A Síntese no Bastião Orion consome 5 fragmentos e registra a adaga no inventário existente. Equipe-a no espaço Glaive. O equipamento e a posse usam o salvamento normal.
- O mesmo comando Golpe funciona imediatamente. Sacar mantém a adaga em mãos e o comando de Disparo executa o golpe curto quando sacada. A animação usa avanço e recuperação próprios, com a mão presa à empunhadura; a Katana mantém o arco anterior.
- Janela curta, alcance menor que a Katana e nenhuma alteração de munição. A lógica compartilhada usa a colisão existente e respeita paredes. O Glaive Eclipse continua sem ataque.
- Regerar: `blender -b -t 4 --python tools/blender/build_vestigio_dagger.py -- assets/models/weapons/aurora/vestigio_ion.glb`.

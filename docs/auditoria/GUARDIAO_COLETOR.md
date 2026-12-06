# Guardião do Coletor

Cena reutilizável: `res://enemies/terra_coletor_guardiao/terra_coletor_guardiao.tscn`. ID de derrota: `terra_coletor_guardiao`. A cena pode ser instanciada diretamente em um ponto no chão pela lógica de encontros. Esta mudança não posiciona inimigos nem altera missões.

O chassi/rig/clipes de Carapaça usam o Enemy_QuadShell da Quaternius, Sci-Fi Essentials Kit Standard CC0 1.0 ([atribuição](../../assets/models/enemies/quaternius/ATTRIBUTION.md)). A coroa basáltica, placas cerâmicas âmbar, espinha prateada e células de carga são geometria original do NOVA feita em Blender, presa ao osso Body. Quatro materiais PBR procedurais; nada depende de uma textura nova. Reconstrua no diretório do projeto com `blender -b --python tools/enemies/build_coletor_guardiao_armor.py`.

O guardião acende as células e projeta um anel de 4,8 m durante 1,18 s antes da descarga fictícia de 23 pontos. É possível sair do anel ou usar cobertura, inclusive depois que a preparação já começou. Ele permanece exposto por 2,35 s após o pulso e abandona a perseguição que o leva a mais de 13 m do ponto de início. Usa colisão de cilindro, locomoção terrestre, descarte e o loot existente de guarda (sem inventário paralelo). Não usa luz dinâmica por unidade. O anel tem 96 triângulos e só aparece durante a preparação e o instante do impacto.

Validação: `godot --headless --path . --script res://tests/test_runner.gd -- --only=terra_coletor_guardiao`. O teste confronta geometria/material no enquadramento 3D real, abrigo, dano, recuo e derrota. Não mede FPS de um aparelho Android.

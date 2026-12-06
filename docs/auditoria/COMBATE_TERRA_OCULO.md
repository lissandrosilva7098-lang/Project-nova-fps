# Óculo Explorador: encontro de combate reutilizável

- Cena: `res://enemies/terra_oculo/terra_oculo.tscn`. Instanciar no chão, como os demais inimigos. Definição: `res://resources/definitions/enemies/terra_oculo.tres`. Esta etapa não altera mapas ou missões; a colocação ambiental pertence à etapa de atividades.
- Batedor de 48 PV. Percebe o jogador com os raios de cobertura compartilhados, abre a íris durante 0,62 s e dispara um pulso fictício de 9 de dano. A cobertura é conferida novamente no impacto. O batedor recua após cada tentativa e não dispara de novo durante o mesmo intervalo. Ataque e recuo usam os clipes originais de rig importado; a cápsula continua seguindo o terreno. O movimento não é voo livre.
- A defesa do jogador localiza a cápsula pelos mesmos raycasts das armas. Vida, dano, radar, munição, evento de derrota, experiência e loot seguem os sistemas existentes (`enemy_common`); sem inventário novo. Após a morte, a cápsula desliga e a cena é removida.
- Uma malha PBR com uma cópia de material por unidade, sem partículas ou luz dinâmica por ator. A 36 m, IA e animação inativas em patrulha/repouso se o ator estiver apoiado. Não medido ainda em aparelho Android.
- Origem e licença em [ASSET_TERRA_OCULO.md](../ASSET_TERRA_OCULO.md) ou no `LICENSE.txt` junto ao GLB.
- Teste: `godot --headless --path . --script res://tests/test_runner.gd -- --only=terra_oculo`.

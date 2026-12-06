# Terra: recuperação da floresta e atmosfera

Base: `cd16cc4ab614` (0.3.15). As fotos do usuário mostram material preto e galhos soltos na árvore baixa das Planícies de Vidro; as outras espécies permanecem reconhecíveis. Auditoria dos GLBs versionados:

- A copa do **Tree Small 02** anterior usava `BLEND`, mas o canal alfa no GLB era completamente opaco, apesar de a textura original Poly Haven em 16 bits ter transparência. As três espécies usavam `BLEND`, inadequado para folhas instanciadas em lotes de 48 m.
- O tronco anterior tinha 27 triângulos e 15 posições conectadas. Nos galhos havia 524 componentes geométricos em apenas 770 triângulos; mediana de 3 posições por componente. Reduzir toda a árvore de uma vez quebrou a estrutura.
- Reparo pela fonte oficial CC0 do mesmo modelo, não por substituição genérica: tronco contínuo com 1.349 triângulos; 64 galhos originais conectados com 4.199 triângulos; 9.400 triângulos de folhas escolhidos em ilhas completas e ampliados em torno da posição original para recuperar a densidade da copa. O alfa original é recombinado manualmente; 477.245 texels transparentes e 571.331 sólidos no corte de 0,39. Mantidos UVs, textura de cor, mapa normal e roughness nos três materiais. A conífera e a ameixeira mantêm as geometrias originais e ganham `MASK`, material de duas faces e compactação PBR.
- Os três GLBs somam aproximadamente 7,2 MB em vez de 33,5 MB. Cor e alfa até 1024 px, normal e roughness até 512 px. São derivados móveis, não substitutos dos arquivos-fonte originais. Licenças em `assets/earth/ATTRIBUTION.md`.

## No mapa

- Cobertura 3D de alturas, cores e formas diferentes em células de 24 m. A vegetação usa a mesma diagonal de interpolação da malha física. Arbustos continuam nas clareiras; grama e plantas largas agrupam-se em zonas úmidas e nas bordas de árvores e pedras. Estradas, centro das trilhas, plataformas, missões e túnel continuam transitáveis.
- Próximo: touceira curvada com nove lâminas; longe: quatro lâminas baratas com as mesmas posições. Sem colisor, sombra projetada ou atualização de cada planta pela CPU. A animação de vento é no shader. A copa usa LOD importado e culling com origem local do lote.
- Céu com nuvens projetadas em duas camadas, 3 amostragens de uma única textura procedural de 256 px, sem ray marching e sem invalidar o cubemap a cada quadro. Sol direcional, serra e névoa continuam separados.

## Reprodução

De uma linha de comando na raiz, com Blender 4.3+ e Pillow:

```sh
python3 tools/terra/download_tree_small_02_source.py /tmp/nova-tree
blender -b /tmp/nova-tree/tree_small_02_1k.blend -t 2 \
  --python tools/terra/restore_tree_small_02.py -- /tmp/nova-tree/tree_raw.glb
python3 tools/terra/optimize_tree_glb.py /tmp/nova-tree/tree_raw.glb assets/earth/tree_small_02.glb \
  --leaf-diffuse /tmp/nova-tree/textures/tree_small_02_leaves_diff_1k.png \
  --leaf-alpha /tmp/nova-tree/textures/tree_small_02_leaves_alpha_1k.png
for species in conifer deciduous; do
  git show cd16cc4ab6148623fe4d7b5e28b6b619d48298d9:assets/earth/$species.glb > /tmp/nova-tree/$species.glb
  python3 tools/terra/optimize_tree_glb.py /tmp/nova-tree/$species.glb assets/earth/$species.glb
done
python3 tools/terra/verify_mobile_glb.py assets/earth
godot --headless --editor --import --quit
godot --headless --script res://tests/test_runner.gd -- --only=earth_frontier
```

Teste Android: no Hangar Oeste de Órion, selecione **Terra**; caminhe pela estrada desde o pouso e pela borda da mata, contorne as árvores baixas de perto, atravesse uma encosta e desça a pé ao Arquivo. Observe juntas das folhas, vento, borda da trilha, nuvens e profundidade da serra. Meça FPS sustentado e aquecimento no RedMagic; a validação headless não os mede.


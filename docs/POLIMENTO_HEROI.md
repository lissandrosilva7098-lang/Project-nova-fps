# Acabamento final do herói NOVA

Polimento de materiais, sem remodelar a silhueta aprovada na versão 0.3.28.
Compare com a mesma câmera, exposição e luz: [detalhe do peito e ombros](capturas/hero-polimento/close.jpg),
[corpo inteiro](capturas/hero-polimento/full.jpg) e [corrida](capturas/hero-polimento/run.jpg).

- Cerâmica clara com brilho difuso controlado e escoriações localizadas nas regiões de contato.
- Verniz vermelho nas ombreiras, grafite nos encaixes, tecido trançado nos vãos e couro com costura no cinto.
- Identificação NOVA / ORION em uma ombreira e série N-07 discreta no peito, sem novas peças geométricas.
- Seis malhas originais compartilham três mapas de 1024² (cor, normal e ORM), com mipmaps e ETC2 para Android. Não há novos materiais por peça nem superfícies adicionais.
- Capa, capacete, cabeça, mãos em primeira pessoa, animações e pesos não foram refeitos.

## Reproduzir e verificar

Origem: `assets/models/characters/nova_protagonist.glb` no commit `6183507ae5d93a324914c69c707e573cb3e5f067`.
Guarde uma cópia como `nova-028.glb`. O gerador só aceita exatamente essa origem aprovada. Ele usa apenas NumPy e Pillow; não incorpora texturas ou fontes externas.

```sh
python3 tools/blender/hero_finish.py nova-028.glb nova-acabamento.glb assets/textures/protagonist/hero
python3 tools/blender/verify_hero_finish.py nova-028.glb nova-acabamento.glb
blender -b --python-exit-code 1 -P tools/blender/render_hero_finish.py -- \
  "$PWD/nova-acabamento.glb" "$PWD" "$PWD/assets/textures/protagonist/hero" /tmp/nova-acabamento --finish
```

O verificador ignora exclusivamente os seis intervalos de dados UV e a anotação de origem; todos os outros bytes do GLB são iguais. Os 23.293 triângulos, 32 ossos e 11 clipes foram mantidos. O teste do Godot 4.7 verifica a aplicação real dos atlas, a preservação de superfícies e a paleta aprovada. Os comparativos são do modelo real no Blender, não imagens conceituais; desempenho em aparelho continua sendo uma verificação separada.

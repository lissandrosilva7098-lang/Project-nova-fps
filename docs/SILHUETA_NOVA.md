# NOVA: nova silhueta do protagonista

Comparação da mesma malha usada no jogo, com a mesma lente ortográfica, câmera,
iluminação e texturas: [frente .27 e curva](capturas/hero-silhueta/frente.jpg) /
[3/4 .27 e curva](capturas/hero-silhueta/tres-quartos.jpg) /
[poses animadas](capturas/hero-silhueta/poses.jpg).

A armadura ganhou carenagem ondulada nos ombros, com junta de grafite e um suporte
mecânico de comunicação à esquerda. O peitoral tem uma ponte cerâmica com o
emblema NOVA modelado, placas com chanfros e recortes diagonais. Tassetas de
grafite articulam acima do cinto utilitário. Braços e pernas têm placas
afinadas, relevo usinado e articulações aparentes. A bota tem perfil assimétrico,
bico sem quinas grossas, sola assentada e tornozelo separado da caneleira.
Capa, capacete, rosto, luvas, cabelos e primeira pessoa não foram remodelados.

## Produção reproduzível

A origem é o modelo no commit `0a832e51576f40e8261a32857bf8c760eefe1bda`.
Com o Blender 4.3.2 ou compatível, salve esse GLB como `base-0.3.27.glb`:

```sh
blender -b --python-exit-code 1 -P tools/blender/hero_silhouette.py --   base-0.3.27.glb assets/models/characters/nova_protagonist.glb
python3 tools/blender/verify_silhouette_source.py   base-0.3.27.glb assets/models/characters/nova_protagonist.glb
blender -b --python-exit-code 1 -P tools/blender/render_atelier.py --   "$PWD/assets/models/characters/nova_protagonist.glb" "$PWD" "$PWD" /tmp/nova-silhueta --blend
```

O último comando produz o `.blend` editável já com rig, clipes, materiais,
texturas empacotadas e estúdio. Não é necessário colocar esse arquivo no APK.
O script mantém os 32 ossos, as 11 animações e os dados binários de bind
intactos. O GLB final tem 23.293 triângulos (antes 21.105); os dados
de malhas antigas não referenciadas foram removidos do binário.

## Verificação

- Godot 4.7: reimportação do asset e testes locais de herói, armadura, perspectiva e apresentação.
- 55 poses dos clipes reais no Blender: 0 casos de alongamento significativo nas pernas
  (regra: fator maior que 1,7 e alongamento maior que 10 mm, ignorando arestas
  menores que 2 mm). O ombro e as peças rígidas novas têm autoria por um só osso;
  a trama atrás dos joelhos usa fusão contínua em vários ossos.
- Na sondagem de 12 poses, as interseções entre ombro e peitoral caíram de 60
  para 0, e as do encaixe do tornozelo de 3.930 para 543 (pares de triângulos,
  não número de defeitos visuais). Junções sobrepostas ainda fazem contato;
  não há alegação de ausência universal de clipping.
- O teste de prata usa a área projetada para a frente: a nova peça tem superfície
  e forro traseiro novos, razão pela qual a área bruta de todos os triângulos
  não representava o visual. As amostras antes/depois são 34,87%/20,33% para
  torso, 22,24%/14,43% para braços e 26,94%/21,79% para pernas.
- Este trabalho não mede desempenho ou estabilidade no aparelho Android.

# Vórtice Nêmesis, oficina de modelagem

Não é uma recoloração. O corpo usa carenagens laterais independentes com
perfil poligonal e recortes atravessando a malha; a ponta divide-se em duas
pontas afiadas em torno do acelerador. A carcaça de grafite tem braços
diagonais, fixadores e contatos internos. A coronha ganhou reforços com
contorno côncavo, e a mira conserva o eixo do retículo ao ganhar peças laterais.

Peças mudadas: **Body, Frame, Stock e Sight**. A pose das mãos, o ponto dos
efeitos, a célula animada, o material do núcleo, sons e números de combate
não mudaram. A montagem visível soma 12.090 triângulos, abaixo do teto de
14 mil do teste de detalhe de primeira pessoa.

Conceito ficcional original do NOVA, com as texturas já licenciadas no repositório.
Render feito no Blender com a mesma câmera, luz e materiais, usando os OBJ
antigo e final: [antes/depois](../capturas/atelie/nemesis_antes_depois.jpg).

## Regenerar somente as partes refeitas

```bash
blender -b --python tools/blender/build_weapon_nemesis.py -- \
  --geometry-only --parts=body,frame,stock,sight
```

O teste `tests/cases/test_nemesis_atelier.gd` carrega a cena real, confere
cada mesh e preservação dos marcadores de mão, efeitos e recarga. A validação
de colisão, sombra e FPS no RedMagic continua separada.

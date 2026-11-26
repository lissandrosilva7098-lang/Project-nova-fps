# Personagem principal

> Especificação viva. Estado real primeiro; plano depois. Atualize ao mudar o sistema. Estados: Planejado · Em desenvolvimento · Implementado · Testado (computador) · Pendente · Bloqueado.

## Estado
- v1 Testado: `assets/models/characters/nova_protagonist.glb` (13,2 mil tri, 11 malhas, 32 ossos, 10 animações, capa com `SpringBoneSimulator3D`), gerado por `tools/blender/build_protagonist.py`. `CharacterVisual` com materiais por peça e camadas (`AnimationTree`). Colisão: cápsula r 0,35 × 1,8.
- v2 Em desenvolvimento: fiel às refs. 2/3 (`docs/referencias/imagens/`), mantendo nomes de ossos/malhas/animações.

## Decisões
- Capacete: forma fechada da ref. 2/3 com viseira azul + orelhas angulares de lobo (ref. 1). Ver `docs/FASE3_PLANO.md` §2.
- Rosto humano da ref.: para hub/cinemáticas via Tripo (planejado), não procedural.
- Peças separadas (`Helmet`, `Torso`, `Pauldron_L/R`, `Arms`, `Legs`, `Cape`, `Core`, `Visor`, `Belt`, `Undersuit`) ligadas aos espaços do loadout para personalização futura.

## Pendências
Braços em 1ª pessoa integrados (onda B); mão esquerda na arma (B3); LOD; variações de material por raridade.

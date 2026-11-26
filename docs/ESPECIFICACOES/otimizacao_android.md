# Otimização Android

> Especificação viva. Estado real primeiro; plano depois. Atualize ao mudar o sistema. Estados: Planejado · Em desenvolvimento · Implementado · Testado (computador) · Pendente · Bloqueado.

## Estado
Presets Baixo/Médio/Alto/Ultra aplicados de verdade pelo `EnvironmentQualityAdapter` (sombra, divisões, glow, distância, luzes de preenchimento só no Alto/Ultra). Contagens (software): entrada 3ª pessoa ~105 draw calls / 176 mil primitivas. Painel F10 para medir no aparelho. Sem LOD ainda.

## Metas e regras
60 FPS como referência (não prometido sem medição no aparelho); sem luzes dinâmicas por efeito; ≤ 1 omni + 1 spot por superfície; partículas escaláveis pela qualidade dos efeitos; texturas ≤ 1024 px fora do pacote HD; orçamentos de malha em `modelagem_3d.md`.

## Planejado (onda C)
Medir cada sistema novo (draw calls, primitivas, memória), LOD dos personagens/arquitetura se o FPS pedir, perfil de partículas por preset, roteiro de medição no RedMagic.

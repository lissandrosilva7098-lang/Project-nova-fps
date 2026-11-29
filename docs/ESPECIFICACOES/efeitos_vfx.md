# Efeitos especiais (VFX)

> Especificação viva. Estado real primeiro; plano depois. Atualize ao mudar o sistema. Estados: Planejado · Em desenvolvimento · Implementado · Testado (computador) · Pendente · Bloqueado.

## Estado
Tiro: clarão na cor da arma + jato em cone, rastro, faíscas com rampa de cor, pulso do núcleo — com pool, sem luzes dinâmicas por tiro (Testado).

## Planejado (onda B)
Biblioteca `vfx/` (cenas reutilizáveis + catálogo `VfxLibrary` + pool) com GPUParticles3D, materiais aditivos sem sombra, e opção "Qualidade dos efeitos" (baixo 0,35 · médio 0,6 · alto 1,0 · ultra 1,0 + extras). Cada efeito documenta: nome, finalidade, parâmetros, partículas, tempo de vida, custo estimado e níveis. Efeitos: disparo/impacto por arma, explosão, Explosão Vórtice, Investida de Fase, rastro da glaive, onda de choque, ataques do chefe, morte/desintegração.

# NOVA 0.3.3 — acabamento visual do lobby Bastião Órion (versão de teste)

## Novidades
- **Céu:** planeta nítido com halo de atmosfera, lua, estrelas mais ricas e cidade distante no horizonte.
- **Arquitetura:** prédios laterais com arcadas de vitrines quentes, cantos chanfrados, sacadas de vidro e coroas; passarela curva elevada; cidade de fundo com 4 formatos de torre.
- **Farol de Órion** (torre central): seis lâminas curvas, dois anéis orbitando e feixe de luz em três camadas até o céu.
- **Atmosfera:** névoa de profundidade e de altura, contraste azul-frio/dourado, piso molhado refletindo as luzes, luminárias quentes nos balcões.
- **Vida:** árvores e floreiras com folhagem, 6 figurantes, 5 naves em movimento com rastro, ambiência sonora da cidade e zumbido da esfera.
- **Correções:** telas do Intendente não estouram mais no brilho; marcadores e rótulos do mapa não se sobrepõem.
- **Protagonista:** parado no lobby, usa a pose relaxada `idle_lobby`.
- Tudo da 0.3.2 (ENTRAR → lobby direto, menu do lobby, NPCs, protagonista v3).

## O que testar no RedMagic
1. FPS e aquecimento no lobby (F10) — o cenário ficou mais pesado (≈147 mil triângulos, 101 objetos, 3 luzes).
2. Volume da ambiência sonora e se o piso molhado e a névoa aparecem bem na tela do aparelho.
3. Legibilidade dos marcadores dos NPCs em 2400x1080.

## Ainda provisório
Faixa amarronzada no lado noturno do planeta (B19); naves, figurantes e NPCs com modelos provisórios (B20); protagonista v3.1 e painéis completos (equipar/comparar) em produção.

## Testes
Suíte completa: 383 testes, 0 falhas, 4439 verificações, sem erros do motor; validador estático 0 erros. Validado em computador; não testado no aparelho.

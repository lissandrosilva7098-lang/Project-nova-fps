# NOVA 0.3.3 — acabamento visual do lobby e protagonista v3.1 (versão de teste)

## Novidades
- **Céu:** planeta nítido com halo de atmosfera, lua, estrelas mais ricas e cidade distante no horizonte.
- **Arquitetura:** prédios laterais com arcadas de vitrines quentes, cantos chanfrados, sacadas de vidro e coroas; passarela curva elevada; cidade de fundo com 4 formatos de torre.
- **Farol de Órion** (torre central): seis lâminas curvas, dois anéis orbitando e feixe de luz em três camadas até o céu.
- **Atmosfera:** névoa de profundidade e de altura, contraste azul-frio/dourado, piso molhado refletindo as luzes, luminárias quentes nos balcões.
- **Vida:** árvores e floreiras com folhagem, 6 figurantes, 5 naves em movimento com rastro, ambiência sonora da cidade e zumbido da esfera.
- **Correções:** telas do Intendente não estouram mais no brilho; marcadores e rótulos do mapa não se sobrepõem.
- **Protagonista:** parado no lobby, usa a pose relaxada `idle_lobby`.
- **Protagonista v3.1** (sua ref. 4): pele clara/oliva, olhos maiores, sobrancelhas grossas, barba aparada no contorno, cabelo em camadas (215 mechas, topo ondulado), armadura com recortes, rebites e lascas, ombreiras maiores com 3 lâminas, placa vermelha no antebraço, cachecol em rolo, capa mais longa. Braços em 1ª pessoa com mão humana no lugar dos dedos em caixa. Corpo com 15 173 triângulos (teto subiu de 14 000 para 16 000, documentado).
- Tudo da 0.3.2 (ENTRAR → lobby direto, menu do lobby, NPCs, protagonista v3).

## O que testar no RedMagic
1. FPS e aquecimento no lobby (F10) — o cenário ficou mais pesado (≈147 mil triângulos, 101 objetos, 3 luzes).
2. Volume da ambiência sonora e se o piso molhado e a névoa aparecem bem na tela do aparelho.
3. Legibilidade dos marcadores dos NPCs em 2400x1080.
4. Protagonista: cabelo, barba e capa (transparências) e as mãos em 1ª pessoa no aparelho.

## Ainda provisório
Faixa amarronzada no lado noturno do planeta (B19); naves, figurantes e NPCs com modelos provisórios (B20); protagonista ainda distante da ilustração (cabelo com mechas visíveis de perto, armadura mais em blocos, capa estreita de frente); painéis completos (equipar/comparar) em produção.

## Testes
Suíte completa: 383 testes, 0 falhas, 4439 verificações, sem erros do motor; validador estático 0 erros. Validado em computador; não testado no aparelho.

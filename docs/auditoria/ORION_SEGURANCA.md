# Bastião Órion: colisões e estações laterais

## Causas corrigidas

- O piso de 56 × 52 m era acompanhado de um colisor de 120 × 120 m. As antigas caixas de limite chegavam a 8 m de altura e não acompanhavam os guarda-corpos. Agora o piso frontal acompanha a área visível; as paredes de borda são os próprios guarda-corpos da praça, terraço e passarela.
- O pedestal central era uma única caixa rasa que deixava atravessar garras e a esfera. Agora possui degraus cilíndricos, garras aproximadas por cápsulas e um volume esférico interno. Os anéis luminosos continuam somente como hologramas.
- A passarela principal mantém o piso e a chegada à Síntese. Vidro, montantes e corrimão completam a proteção lateral, enquanto o vão de entrada permanece aberto.
- Colisores específicos nos pavilhões, alguns postes, colunas, asas expostas da nave e balcão; piso do pouso com o mesmo contorno do disco e rampas rasas a sul e leste. A loja não usa mais uma caixa inteira no lugar do interior. Cúpulas e a passarela alta decorativa continuam fora do percurso atual.
- Duas estações acessíveis no mirante da praça abrem Materiais/Inventário e Equipamento/Builds existentes; Cartografia no terraço abre o mapa do Bastião. Os consoles têm colisão própria e só aceitam interação pelo lado do painel. Bancos no mirante norte são mobiliário de descanso, sem prometer recuperação artificial ou um sistema de assentos.

## Verificação no aparelho

Correr e pular nas bordas da praça, nos cantos do terraço e dos dois lados da passarela. Ir a pé até o Farol e abrir Síntese. Saindo pelo Hangar Oeste, confirmar que o console da nave mantém o fluxo de viagem. No cais e no terraço, verificar que um corpo não atravessa o vidro, as asas nem as garras acessíveis. Abrir e fechar as três estações laterais e os vendedores existentes pelo toque e pelo controle.

As novas malhas estáticas usam o agrupador existente e materiais do projeto, sem novas texturas nem luzes dinâmicas. Não foi medido desempenho no RedMagic nesta etapa. O script `python tools/generate_orion_safety.py` regenera apenas o novo subconjunto.

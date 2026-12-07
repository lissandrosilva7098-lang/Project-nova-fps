# Estação Arquivista · complexo APOLLO dedicado

Em **Estação Limiar → Atividades → Campanha**, escolha **Estação Arquivista**, nível recomendado 4. A missão abre uma cena orbital própria, fora dos planetas exploráveis. Recupere o prontuário na enfermaria e valide o filtro no sanitário, em qualquer ordem. Religue a engenharia, autorize o posto de segurança no comando, derrote o destacamento e transmita o registro pelo depósito. A extração retorna à Estação Limiar e entrega 240 XP e seis Fragmentos Iônicos ao inventário existente.

## O que de fato está montado

- Cúpula hexagonal original, com seus quatro acessos a ramos distintos e o teto de vidro separado.
- Seis interiores originais mobiliados: enfermaria, comando, segurança, depósito, engenharia e sanitário.
- Corredores de 2, 4 e 8 m, eclusa médica dupla, cotovelo de serviço e bifurcações. São **21 módulos ligados por 20 emendas caminháveis**, contando cúpula, salas e trechos.
- **28 dos 66 modelos nativos** estão referenciados nesse mapa: módulos, tetos, cúpula e props. Os demais permanecem disponíveis no pacote importado, incluindo variantes alternativas de sala/teto que não devem ser sobrepostas. As dezenas de móveis integradas nas malhas originais das salas não são contadas como arquivos independentes.

**APOLLO — Modular Space Station Collection 01**, RBGamedesign, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). [Página do pacote](https://rbgamedesign.itch.io/apollo-collection-01) e [manifesto nativo e licenças](../assets/thirdparty/apollo_native/). Geometria e texturas das fontes preservadas no nível nativo. Nenhum script demonstrativo foi incorporado ou executado. A NOVA montou seu próprio grafo com as medidas dos encaixes, abre as folhas de porta nativas, usa colisões físicas simplificadas, acrescenta sinalização brasileira e mantém os objetivos no sistema existente. Para reduzir o custo, as superfícies estáticas são agrupadas por material e módulo; a faixa de renderização não desativa a física.

A navegação e os objetivos foram verificados no Godot; o custo em FPS e memória ainda precisa de medição no RedMagic.

## Auditoria de objetos e variantes

A pasta de mobiliário tem **28** modelos independentes. **21** têm um correspondente visual dentro das malhas de sala montadas: quatro aparatos de engenharia, quatro de comando, seis do depósito, seis da enfermaria e o cesto sanitário. Desses 21, **19** aparecem somente como parte da sala; carga e cesto também têm uma segunda posição avulsa. A comparação usou nomes de hierarquia no GLTF e medidas das peças; algumas surgem com nomes diferentes no ambiente montado (por exemplo `Medizin_Dokumentation`, `Medizin_Schrank_1` e `Objekt Abfallbehaelter`). Isso não é uma afirmação de identidade binária entre móveis reposicionados e seus arquivos separados.

O mapa monta **nove** arquivos avulsos de mobiliário: cinco peças de serviço gerais, caixa de carga, cesto auxiliar e as duas caixas de prateleira. Isso inclui os quatro avulsos que faltavam na primeira montagem: **Regalkiste**, **Seitenregalbox**, **Fluessigkeitskanister** e **Versorgungsfass**. Os dois modelos avulsos que também aparecem nas salas originais são usados em posições diferentes, não encaixados sobre os móveis originais. Ao contabilizar famílias visuais, portanto, não some móveis da sala e arquivos avulsos como se fossem modelos novos independentes.

Não foram encaixadas por cima as versões `HUB-01_Zentralhub_Glaskuppel_Y-UP` e `Energieraum_PREMIUM_V01_mit_Dach_TUER_SCHILD_FIX03`: suas versões abertas, cúpula/teto separados e interiores correspondentes já estão em uso. `GANG_V4_KREUZ_4M` e `GANG_V4_ENDSTUECK_4M` podem compor uma missão separada de ramais fechados; não foram inseridos em passagens já testadas. Os trechos de piso, teto, paredes, perfis e portas avulsas do grupo **01_Standard** que ficaram fora são peças para um futuro mapa de montagem manual; não equivalem a salas novas por si mesmos.

# Protagonista do NOVA — pesquisa de referências e decisões de design (Fase 02.4, tarefa 1B)

> Pesquisa feita em 2026-11-21 pelo agente `arte-3d-assets`. **Nenhuma imagem, modelo ou
> textura de terceiros foi baixada ou copiada para o repositório.** As referências serviram
> só para entender temas gerais (elmo de animal, capa, armadura pesada); o modelo do NOVA foi
> desenhado e gerado do zero por script (`tools/blender/build_protagonist.py`).

## 1. Como a pesquisa foi feita (e seus limites)

- Ferramenta: busca na web (WebSearch). O **WebFetch foi bloqueado** pelo ambiente para os
  sites consultados (`www.destinypedia.com`, `dotesports.com` responderam "host fora dos
  domínios permitidos"). Por isso **não abri as páginas nem vi imagens**: tudo abaixo vem dos
  **resumos em texto** devolvidos pela busca. Onde o resumo não dizia algo, isso está
  marcado como "não encontrado" — nada foi inventado.
- Observação sobre o nome: o pedido citava "Worf"; o protagonista de *Destiny: Rising* se chama
  **Wolf** (a busca só encontrou esse nome).

## 2. O que foi encontrado

### Wolf (Destiny: Rising, NetEase/Bungie)
Fontes: [Destinypedia — Wolf/Rising](https://www.destinypedia.com/Wolf/Rising),
[Dot Esports — mudar a aparência](https://dotesports.com/destiny/news/change-appearance-destiny-rising),
[Game8 — Destiny Rising](https://game8.co/games/Destiny-Rising/archives/546576),
[GamesHorizon — aparência](https://gameshorizon.com/guides/how-to-change-appearance-in-destiny-rising/),
[Wikipedia — Destiny: Rising](https://en.wikipedia.org/wiki/Destiny:_Rising),
[GamesHorizon — personagens](https://gameshorizon.com/guides/destiny-rising-all-hero-characters-and-abilities/).

- Wolf é o protagonista, um Portador da Luz "erguido" pela personagem Zev; personagem Solar
  4★ da Temporada 0, entregue de graça no início.
- A aparência é **personalizável** (gênero, voz, aparência); a troca só libera depois do
  tutorial, em Haven. As roupas vêm por "Character Ornaments" (trocas completas de traje; três
  no lançamento), em geral vendidas na loja.
- Arma: fuzis automáticos (primária) e lança-granadas (pesada).
- **Não encontrado nos resumos:** descrição do capacete (inclusive o "capacete com aparência
  de cabeça de lobo"), da capa, das ombreiras, do peitoral, das proporções ou da paleta. A
  Destinypedia foi descrita pela própria busca como página curta. O único "elmo de lobo" que
  apareceu foi um tópico antigo (2015) sobre um item do *Destiny 1* (capa da Bandeira de
  Ferro), sem relação com o *Rising*.
- Conclusão honesta: não há base, nesta pesquisa, para dizer como é o elmo do Wolf. O elmo de
  lobo do NOVA parte do **pedido do dono** (tema "lobo") e de referências gerais abaixo.

### Space Wolves (Warhammer 40.000, Games Workshop) — só como conceito geral
Fontes: [Warhammer Community — Heresy Thursday](https://www.warhammer-community.com/en-gb/articles/M9dfLHZN/heresy-thursday-new-treats-for-well-behaved-space-wolves/),
[Goonhammer — How To Paint Everything: Space Wolves](https://goonhammer.com/how-to-paint-everything-space-wolves),
[Wargamer — Space Wolves reveal](https://www.wargamer.com/warhammer-40k/space-wolves-reveal),
[Weta Workshop — Space Wolves helm (réplica)](https://www.wetanz.com/us/space-wolves-helm).

- Visual de inspiração nórdica; peles e pelagem de lobo quebram a armadura lisa.
- Elmos que lembram **cabeças de lobo rosnando** (segundo a Warhammer Community).
- Capas de pele, talismãs, marcações coloridas por unidade.

### Capas em ficção científica — The Mandalorian (Lucasfilm)
Fontes: [StarWars.com — Inside Intel: Mandalorian armor](https://starwars.com/news/star-wars-inside-intel-mandalorian-armor),
[Heroic Hollywood — arte conceitual inicial](https://heroichollywood.com/din-djarin-the-mandalorian-star-wars-early-concept-art),
[Looper — tipos de armadura](https://www.looper.com/308951/the-truth-behind-the-mandalorians-different-types-of-armor-exclusive),
[MPCC — requisitos de traje (fonte de fã)](https://sites.google.com/view/joinmpcc/costume-requirements/canon-characters/din-djarin-s2s3).

- A armadura é montada aos poucos (peças de origens diferentes; ombreira forjada no 1º episódio).
- A arte conceitual inicial **não tinha capa**; a capa veio depois, como peça de tecido
  pesado (lã ou semelhante), cruzando o pescoço e com a barra gasta (fonte de fã).

### Elmos de animais em ficção científica — Stargate (guardas de Apófis/Hórus)
Fontes: [GateWorld — Serpent guard](https://gateworld.net/wiki/Serpent_guard),
[RDAnderson — léxico Serpent](https://www.rdanderson.com/stargate/lexicon/entries/serpent.htm),
[Hackaday — máscara animatrônica de Hórus](https://hackaday.com/2011/11/17/this-animatronic-horus-guard-mask-is-so-good-even-anubis-would-be-fooled).

- Elmos retráteis com forma de cabeça de animal (cobra, falcão), reservados a uma guarda de
  elite. Sobre o elmo de Anúbis/chacal a busca não trouxe detalhe confiável.

### Cavaleiros com elmo de lobo (arte conceitual)
Fonte: [ArtStation — "Sir Ivailo, the Wolf Knight"](https://yourejustjellyfish.artstation.com/projects/n03WkE).

- O autor descreve o elmo de lobo como elemento central: proteção e sinal de perigo ao mesmo
  tempo (inspiração em armaduras medievais, *Dark Souls*, *The Witcher*). Fantasia, não sci-fi.

## 3. Inspiração → decisão ORIGINAL do NOVA

| Tema observado | Decisão do NOVA (original) |
|---|---|
| Elmo com cara de lobo rosnando (conceito geral, Space Wolves/cavaleiros) | Elmo **facetado em placas** de aço escuro: focinho longo e afunilado formado por dorso, laterais, ponta e mandíbula separados; testa em "V"; friso de bronze do focinho até a crista; **presas de marfim** curtas; sem pelos, sem rosto orgânico, sem crânio/caveira |
| Olhos de elmo de elite | **Duas fendas ciano** inclinadas na base do focinho (malha `Visor`, emissiva), no lugar de lentes ou viseira em T |
| Orelhas de lobo | Orelhas **piramidais de 4 faces**, inclinadas para trás, com placa interna de bronze — formato geométrico, não animal |
| Pelagem/juba (peles nórdicas) | Três **lâminas metálicas** por lado abrindo para trás a partir das bochechas e crista de 3 aletas de bronze: a silhueta da juba vira hard-surface |
| Capa de pele ou de lã | Capa de tecido **ameixa-escuro** (magenta apagado da paleta do NOVA) com **barra em ponta** e debrum de bronze, presa por fivelas atrás dos ombros; balança com molas (`SpringBoneSimulator3D`) |
| Ombreiras de armadura pesada | Ombreiras **abauladas e inclinadas para fora** com duas lamelas embaixo, friso de bronze na borda, aleta no alto e emblema **hexagonal** (o hexágono é motivo do NOVA, repetido no núcleo) |
| Peitoral de cavaleiro/space marine | Peitoral em "V" com placas peitorais sobrepostas e **núcleo de energia hexagonal no peito** (malha `Core`, ciano) com conduítes de bronze — elemento que não vem de nenhuma das referências |
| Armadura montada aos poucos (Mandalorian) | Armadura **modular por peça** (Helmet, Torso, Pauldron_L/R, Arms, Legs, Belt, Cape, Core, Visor, Undersuit), cada uma com material próprio, para personalização futura (loot de visual) |
| Paleta das referências (cinza-azulado com amarelo, beskar prateado, dourado egípcio) | Paleta do NOVA: **aço escuro/grafite**, **bronze envelhecido**, acentos **ciano** (olhos, núcleo, filetes nos antebraços, canelas, cinto e mochila) e magenta apagado na capa |
| Proporções heroicas | 1,86 m com as orelhas; elmo um pouco maior que uma cabeça real para ler bem em terceira pessoa no celular; ombros largos (0,80 m de ombreira a ombreira) |

O que **não** foi usado: nenhum nome, emblema, marcação, logotipo, arma ou forma específica
das obras citadas; nenhum arquivo delas. As obras citadas são de seus donos (Bungie/NetEase,
Games Workshop, Lucasfilm/Disney, MGM); o NOVA não tem relação com elas.

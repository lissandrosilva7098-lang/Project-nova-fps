# NOVA — Bíblia visual

> Proposta da fase de identidade visual (2026-11-28). **Ainda não aprovada pelo dono; nada foi integrado.**
> Fontes: `NOVA_VISUAL_REFERENCE_LIBRARY.md` (princípios observados, com links), `TEXTURE_AUDIT.md` e `MATERIAIS_PADRAO.md` (receitas de material), `MOBILE_VISUAL_BUDGET.md` (limites medidos), refs. do dono em `docs/referencias/imagens/` (ref4 protagonista, ref5–7 lobby).
> Destiny/Destiny Rising servem só como régua de **qualidade**. Nenhum personagem, cenário, interface, logotipo, nome ou emblema deles entra no NOVA.

## 0. Diretriz do dono (2026-11-28) — prioridade máxima
O NOVA busca a **melhor qualidade gráfica possível no RedMagic 11 Pro Plus**. O preset **Ultra/Máximo** não sofre limites artificiais: texturas de alta resolução, PBR completo, normais de qualidade, sombras de alta qualidade, iluminação e reflexos avançados, névoa volumétrica quando viável, VFX detalhados e LOD adequado. Otimizações (compressão, carregamento sob demanda, LOD, mipmaps, culling) só são aceitas **sem perda perceptível** de qualidade. Os presets Médio e Econômico reduzem para aparelhos menores, sem limitar o Ultra. O pacote HD traz arte HD **real**.

## 1. Tese
O NOVA é a **Frota de Órion**: um exército de fronteira que fabrica, numera, conserta e reaproveita tudo. A imagem tem que parecer **militar, funcional e habitada**: metal pintado e gasto, luz útil, sinalização, cabos e frisos. É o contrário de "sci-fi branco e liso".
**Teste de coerência** para cada asset: *"a Frota de Órion fabricou isto? É militar, reparável e numerado?"* Se a resposta for não, o asset sai ou é adaptado.

## 2. Paleta
Regra **80/15/5**: 80% neutros escuros dessaturados, 15% claros de armadura e estrutura, e 5% de cores de foco.

| Papel | Cor (sRGB) | Uso |
|---|---|---|
| Grafite base | `#1B2027` – `#2A313B` | estruturas, paredes, piso fosco |
| Aço azulado | `#3B4654` – `#5A6676` | painéis, metal escovado |
| Claro de armadura | `#C9CED6` – `#E3E6EA` | protagonista, placas de destaque, sinalização (sempre com desgaste) |
| **Ciano Órion** (dados) | `#3FD7FF` | UI, hologramas, telas, linhas de energia do lobby |
| **Âmbar Frota** (missão/calor) | `#FFB347` – `#FF8A1F` | luminárias, missões, balcões, nervuras da torre |
| **Vermelho Nova** (identidade/perigo) | `#D32A2A` | protagonista, perigo, inimigos; nunca decorativo no cenário |
| Violeta Zênite | `#6B4BD8` | só na Arena Zênite (céu, névoa) e na Vórtice Nêmesis |

A saturação fica nos focos (NPCs, objetivos, armas). O fundo é sempre mais frio e mais escuro que o primeiro plano.

## 3. Materiais principais (detalhes em `MATERIAIS_PADRAO.md`)
- **Metal industrial pintado:** a base de tudo. Pintura fosca (rugosidade 0,55–0,75), metal exposto só nas bordas (máscara de borda/curvatura no ORM).
- **Metal escovado:** trilhos, armas, corrimãos. Rugosidade 0,3–0,45, metálico 1.
- **Painéis tecnológicos:** um **trim sheet próprio** de 2048 px (frisos, grelhas, luminárias, parafusos), reaproveitado em todas as paredes. Reduz materiais e draw calls.
- **Pisos:** grelha metálica nas passarelas, placas com junta no resto. Poças só nas rotas de passagem.
- **Emissivos:** linhas finas e nunca superfícies inteiras. Energia ≤ 2,5 no Mobile, e o glow cuida do resto.
- **Vidro, telas e hologramas:** vidro escuro com reflexo de probe. As telas mostram o **ÓRION-OS** (ícones e barras legíveis, nada de ruído). Holograma com linhas de varredura e borda fresnel.
- **Proibido:** plástico liso brilhante, branco puro sem desgaste, cromado espelhado, ruído procedural "genérico" como única fonte de detalhe.

## 4. Iluminação
- **Duas temperaturas por cena:** uma fonte-chave fria (lua ou céu) e acentos quentes funcionais (luminárias, balcões). Cada NPC ou zona tem uma cor de luz própria: Intendente em âmbar, Arquivista em violeta suave, Estrategista em ciano.
- **Perspectiva atmosférica obrigatória:** névoa de profundidade e de altura, sem névoa volumétrica no Mobile.
- **Sombras:** uma única luz direcional projeta sombra (2 divisões); as luzes pontuais não projetam.
- **Reflexo:** probes estáticos e rugosidade por máscara, sem SSR.

## 5. Identidade arquitetônica
- Volumes em **degraus e recuos**, cantos chanfrados a 45° (a mesma assinatura do ÓRION-OS), contrafortes e nervuras verticais.
- **Nunca torres lisas**: todo volume tem base, corpo e coroa, e cada um tem uma função aparente (antenas, dissipadores, docas).
- **Escala humana** em primeiro plano: corrimãos, bancos, caixas numeradas, terminais com volume, cabos, sinalização no piso.
- **Modularidade:** peças de grade fixa (MegaKit CC0 como base de forma, retexturizado com o trim sheet do NOVA), com 3 variações por tipo de peça para evitar repetição.

## 6. Desgaste
- Concentrado onde há uso: bordas, quinas, degraus, maçanetas, rotas de passagem. Áreas protegidas ficam limpas.
- Escala de desgaste: lobby **leve** (cidade cuidada), arena **pesado** (posto avançado em combate), armas **médio** (só na metade traseira visível em 1ª pessoa).
- Feito por máscara de borda no ORM e decalques baratos (números, faixas de içamento, marcas de queimado), não por geometria.

## 7. Industrial × tecnológico
- **Industrial:** a estrutura que sustenta, em grafite e aço, com parafusos e grelhas.
- **Tecnológico:** o que informa ou energiza, com linhas ciano, telas e hologramas.
- **Regra:** o tecnológico fica embutido no industrial (molduras, frisos), nunca solto. Proporção: 85% industrial e 15% tecnológico, ou mais tecnológico só nos pontos focais.

## 8. Lobby "Bastião Órion"
- **Preservar:** o céu estrelado, o planeta com halo, as naves com rastro, o piso molhado reflexivo, o Farol (torre com anéis e esfera holográfica) e a regra azul-frio/âmbar.
- **Evoluir:**
  1. fachadas com o trim sheet (frisos, painéis, recuos) no lugar dos cartões de janela repetidos;
  2. zonas de cor por NPC;
  3. objetos de escala humana na praça;
  4. telas do ÓRION-OS legíveis;
  5. figurantes distinguíveis de hologramas.
- **Âncora:** o Farol com três anéis assimétricos e nervuras âmbar, que são a marca da Frota.

## 9. Arena Zênite
- **Conceito:** posto avançado militar montado no local. Coberturas numeradas, faixas de içamento, contêineres com a marca da Frota, barreiras em 3 variações.
- **Quebrar a "arena quadrada":** níveis diferentes (passarelas, rampas), uma estrutura dominante (torre de comunicação ou antena) como ponto de orientação e fundo com silhuetas funcionais (no lugar dos blocos lisos).
- **Piso:** trocar o bege claro uniforme por placas grafite com faixas de sinalização. As rotas ficam gastas e as áreas de cobertura mais escuras. O piso nunca pode disputar com os inimigos.
- **Luz:** céu violeta-escuro, névoa de profundidade violeta e luminárias âmbar nas coberturas. **Os inimigos têm sempre o maior contraste da cena** (vermelho Nova e emissivos).

## 10. Armas, personagens e inimigos
- **Armas:** perfil legível de longe; materiais separados (metal escovado no trilho, borracha na empunhadura, emissivo só nos canais de energia); desgaste nas arestas da metade traseira; cada arma com uma cor de acento (Nêmesis em violeta, Zéfiro em ciano).
- **Protagonista:** a ref. 4 do dono é a lei (rosto à mostra, armadura branco/cinza segmentada, vermelho nos ombros, joelhos e canelas, capa escura com barra vermelha rasgada). O claro de armadura sempre vem com desgaste.
- **Inimigos:** **silhueta primeiro**, com um traço único por arquétipo (Rastreador baixo e largo; Guarda de Elite alto com escudo vertical; chefe com coroa de emissores). Sempre o vermelho Nova e os emissivos de perigo, e nada do inimigo tem a cor ciano dos aliados.
- **NPCs:** humanos e sintéticos da Frota, com roupa funcional e a cor de zona do seu posto.

## 11. Interface (ÓRION-OS)
Moldura chanfrada a 45° e Montserrat. Ciano para dados, âmbar para missões e vermelho só para perigo. A mesma linguagem vale no HUD, nas telas do lobby e nos visores das armas. **Tudo em português do Brasil:** corrigir o "ASSAULT ZENITH CORE" do painel de objetivo.

## 12. Critérios de aceite visual (para cada etapa)
1. Captura real em Vulkan Mobile antes e depois, no mesmo enquadramento, comparada com as refs.
2. A paleta 80/15/5 é respeitada; os inimigos e os objetivos têm o maior contraste da cena.
3. Nenhum material plástico ou genérico; o desgaste fica onde faz sentido.
4. O Ultra mostra a melhor versão possível. Os presets menores ficam dentro do seu orçamento. FPS, calor e throttling são confirmados no RedMagic antes de declarar pronto.
5. Licença verificada e crédito no `ASSET_CREDITS.md`.

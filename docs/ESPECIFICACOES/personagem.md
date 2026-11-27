# Personagem principal

> Especificação viva. Estado real primeiro; plano depois. Atualize ao mudar o sistema. Estados: Planejado · Em desenvolvimento · Implementado · Testado (computador) · Pendente · Bloqueado.

## Estado
- v1 (lobo, aço/bronze) e v2 (capacete fechado com orelhas, refs. 2/3): substituídos — histórico no git.
- **v3 Testado (computador)**, fiel à ref. 4 (`docs/referencias/imagens/ref4_protagonista_rosto.jpg`):
  `assets/models/characters/nova_protagonist.glb`, gerado por `tools/blender/build_protagonist.py`
  (+ `nova_human.py`, `nova_face.py`). 13 985 triângulos, 12 malhas, 32 ossos (mesmos nomes),
  11 animações (as 10 do contrato + `idle_lobby`), capa com `SpringBoneSimulator3D`. Base humana
  MakeHuman CC0 (ver `ASSET_CREDITS.md`). Testes: `tests/cases/test_fase3_protagonist_v3.gd`,
  `test_fase02_4_protagonist.gd`. Capturas reais: `docs/capturas/fase3/protagonista_v3_*.jpg`.
- Braços em 1ª pessoa: `nova_fp_arms.glb` (`build_fp_arms.py`), luvas pretas, manopla branca,
  punho vermelho, luzes vermelhas (como o v3). Ainda com dedos em caixas chanfradas (ver pendências).

## Peças (malha → material)
| Malha | O quê | Material |
|---|---|---|
| `Helmet` | Cabeça à mostra (rosto, orelhas, pescoço) + olhos com íris — é o espaço "capacete" do loadout | `protagonist_skin` |
| `Hair` | Cabelo (calota + mechas) e barba curta | `protagonist_hair` (alfa; sem sombra própria) |
| `Hood` | Capuz baixado / cachecol grosso em volta do pescoço | `protagonist_hood` |
| `Torso` | Peitorais, esterno com emblema original, abdômen em faixas, costelas, costas, alças e fivelas | `protagonist_torso` |
| `Pauldron_L/R` | Ombreiras vermelhas grandes em camadas (as duas vermelhas, como na ref. 4) | `protagonist_pauldron` |
| `Arms` | Bíceps, cotoveleira, manopla, punho vermelho, costas da mão + luvas (malha humana) | `protagonist_arms` |
| `Legs` | Coxas em duas placas, joelheiras, V vermelho nas canelas, caneleiras, botas pesadas | `protagonist_legs` |
| `Belt` | Cinto largo de couro com bolsas, fivela, placa da virilha | `protagonist_belt` |
| `Undersuit` | Traje preto (malha humana) | `protagonist_undersuit` |
| `Cape` | Capa longa escura, barra vermelha rasgada | `protagonist_cape` |
| `Core` | Frisos vermelhos luminosos (emissão baixa, 2,2) | `protagonist_core` |

## Decisões
- Rosto humano procedural sobre base CC0 (não Tripo): o dono pediu o rosto da ref. 4 agora.
- O nome `Helmet` ficou para não quebrar o contrato/os testes de outras áreas (alvo da cabeça do
  inimigo, mira em 3ª pessoa); um capacete de verdade pode voltar como peça trocável do loadout.
- Cabelo com alfa em MISTURA + profundidade (o recorte deixa a malha com pele preta no llvmpipe).

## Pendências
- Ver no aparelho: custo/ordem das transparências (capa + cabelo), nitidez do rosto, LOD.
- Braços FP: trocar os dedos em caixas pela mão humana (mesma base) quando houver tempo.
- Itens "Elmo ..." do loadout descrevem capacetes que o v3 não mostra (decisão de design).
- Variações de material por raridade; mão esquerda na arma (B3).

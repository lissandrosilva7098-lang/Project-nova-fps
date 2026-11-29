# Vórtice Nêmesis (`nemesis_vortex`) — referência e decisões de desenho

Arma ORIGINAL do Projeto NOVA (Fase 02.4, tarefa 1C). A referência pedida pelo dono foi a **sensação** da Graviton Lance (Destiny 2): fuzil de pulso exótico "cósmico". Nada foi baixado, copiado ou traçado de imagens, modelos, texturas ou sons do jogo.

## 1. Pesquisa (2026-11-21)

Como foi feita: buscas na web (WebSearch). **As páginas em si não puderam ser abertas**: `www.destinypedia.com`, `destiny2.wiki.fextralife.com` e `light.gg` não resolvem no proxy deste ambiente (bloqueadas). Só os trechos devolvidos pelo buscador foram lidos. Por isso a pesquisa visual é **limitada** — não houve imagem nem descrição detalhada da forma.

Fontes que apareceram (lidas só como trecho de busca):
- https://www.destinypedia.com/Graviton_Lance
- https://destiny2.wiki.fextralife.com/Graviton+Lance
- https://light.gg/db/items/3628991658
- https://mein-mmo.de/en/destiny-2-graviton-lanze,186389/
- https://mobalytics.gg/destiny-2/weapons/exotic/3628991658-graviton-lance
- https://blasters4masters.com/product/graviton-lance-d2 (anúncio de réplica: cita "silhueta icônica, configuração de cano dividido e detalhes temáticos do Vazio")
- https://gamespot.com/articles/destiny-2-groovy-graviton-lance-is-getting-a-huge-buff-in-pve/1100-6515748/

O que se observou (em palavras):
| Aspecto | Observado nas fontes |
|---|---|
| Tipo | Fuzil de pulso exótico, elemento "Vazio" (roxo/violeta no jogo) |
| Silhueta | "Cano dividido" (split-barrel) citado por um anúncio de réplica; nada mais detalhado |
| Tema | Cosmologia: texto descreve o espaço-tempo como tapeçaria e a arma como agulha; piada recorrente "ela dispara buracos negros" |
| Efeitos | Inimigos abatidos são lançados para trás e explodem em energia; a explosão solta projéteis que perseguem alvos próximos; o 2º tiro da rajada "rasga o espaço-tempo" (mais dano, som próprio no 2º tiro) |
| Ornamentos | "Particle Accelerator", "Carina Nebula", "General Relativity" (só os nomes) |
| Acabamento, núcleo, componentes | **Não confirmado** pelas fontes acessíveis |

## 2. Inspiração → decisão ORIGINAL do NOVA

| Inspiração (sensação) | Decisão do NOVA (Vórtice Nêmesis) |
|---|---|
| Arma "cósmica" de energia do Vazio | Paleta própria do NOVA: placas de cerâmica perolada sobre estrutura grafite, filetes **violeta**, núcleo violeta e janela **ciano** no cartucho |
| "Dispara buracos negros" / gravidade | **Núcleo de energia suspenso** numa câmara aberta, à vista dos dois lados, cercado por um **giroscópio de dois arcos** girados em sentidos opostos (nó `Core`, pivô no centro, para pulsar no disparo) |
| "Cano dividido" | **Não usado.** Em vez disso, um **acelerador** de três anéis que afunilam (36 → 32 → 28 mm), com anéis de energia entre eles, terminando numa **coroa de três dentes** a 120° |
| "Acelerador de partículas" (nome de ornamento) | Aletas de refrigeração entre os anéis e alma de aço exposta |
| Silhueta exótica reconhecível | Assinatura própria: **lâmina dorsal** que desce para a frente sobre o acelerador + dois **estabilizadores ventrais** abertos em "V"; capas do guarda-mão inclinadas (formam um "V" visto de frente) |
| Arma premium | Placas com chanfros reais e cortes booleanos (ventilações oblíquas, degrau traseiro, janela na espinha sobre o núcleo, rasgos nas capas), trilho inferior dentado, mira holográfica baixa com retículo |
| Rajada com 2º tiro especial | (para a onda 2) Sons `fire_1..4` com variações + camada `fire_energy_1..2` que pode ser tocada só no último tiro da rajada |

## 3. Modelo

- Script reprodutível: `tools/blender/build_weapon_nemesis.py` (Blender 5.2.4 `bpy` headless). Gera OBJ por peça, materiais e a cena. `--materials-only` refaz só materiais e cena (sem Blender).
- **Formato: OBJ por peça + `.tscn`**, como a Pulso Zéfiro. Motivo: a cena do contrato (nomes de nós, `material_override` por peça, `Marker3D` de mãos e boca, `MuzzleFlash` sob `Muzzle`) fica escrita explicitamente e revisável em texto; não depende de como o importador de GLB nomeia/aninha nós nem de materiais embutidos; o teste conta triângulos direto do `ArrayMesh`. GLB fica para modelos com esqueleto/animação (protagonista).
- Peças (triângulos): Body 2.654 · Frame 1.160 · Barrel 1.872 · Stock 540 · Grip 636 · Magazine 332 · MagazineGlow 12 · Sight 440 · Accent 188 · Core 368 — **total 8.196** (limite 9.000).
- Tamanho (AABB no Godot): 0,10 × 0,29 × 0,89 m — coronha encurtada 4,5 cm na correção 1C-b (Zéfiro: 0,10 × 0,35 × 0,87 m). Mesma origem e orientação da Zéfiro: encaixa no `ViewSocket` sem mudar código.

| Nó (filho da raiz `NemesisVortexModel`) | Tipo | Posição no Godot (x, y, z) | Função |
|---|---|---|---|
| `Muzzle` | Marker3D | (0, 0,02, −0,572) | boca do cano; −Z = direção do tiro (Zéfiro: (0, 0,015, −0,505)) |
| `Muzzle/MuzzleFlash` | MeshInstance3D | (0, 0, 0) | clarão violeta, começa escondido (mesmo uso da Zéfiro) |
| `GripRight` | Marker3D | (0, −0,105, 0,066) | palma da mão direita na empunhadura |
| `GripLeft` | Marker3D | (0, −0,022, −0,335) | mão esquerda sob o guarda-mão (trilho dentado) |
| `Core` | MeshInstance3D | (0, 0,02, −0,205) | núcleo emissivo; malha centrada no próprio pivô (pulsa/escala sem sair do lugar) |
| `Magazine` | MeshInstance3D | (0, −0,078, −0,078) | cartucho; pivô no topo, dentro do poço (desce na recarga); filho `MagazineGlow` acompanha |
| `Body`, `Frame`, `Barrel`, `Stock`, `Grip`, `Sight`, `Accent` | MeshInstance3D | (0, 0, 0) | peças fixas |

Materiais (`assets/materials/weapon_nemesis_*.tres`): `shell` (PBR, albedo perolado próprio de 512 px, normal/ORM `tile_painted_gun_metal`, metal 0, rugosidade 0,7 — a versão anterior multiplicava o albedo por 2,3 e estourava em branco), `frame` (PBR grafite), `steel` (PBR aço), `glow` (violeta 0,70/0,30/1,0, energia 2,4), `core` (violeta 0,52/0,26/1,0, energia 3,4, rim), `cell` (ciano 0,20/0,85/1,0, energia 2,2). Emissivos sem textura e com cor saturada — nada de emissão branca (lição da Fase 02.3). Texturas PBR: Godot TPS Demo (CC-BY 3.0), já no projeto.

## 4. Validação
- Teste `tests/cases/test_fase02_4_weapon_assets.gd` (contrato, orçamento, posições, materiais, pivôs, sons).
- Capturas REAIS do Godot (renderizador mobile, lavapipe): `docs/capturas/fase02_4/arma_lateral.jpg`, `arma_tres_quartos.jpg`, `arma_tres_quartos_traseira.jpg`, `arma_primeira_pessoa.jpg`, `arma_comparacao_zefiro.jpg`; referência "antes" no mesmo enquadramento: `antes_zefiro_*.jpg`. Comando:
  `xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-method mobile --resolution 1280x720 --script res://tools/capture_weapon.gd -- docs/capturas/fase02_4 [cena] [prefixo]`
- Fica para o aparelho: leitura do brilho e do tamanho em tela pequena, cor sob a luz real da arena e custo real na GPU.

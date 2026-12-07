# NOVA — Padrões de material (Godot 4.7, Forward Mobile, Android)

> Auditoria da fase de identidade visual. Receitas para `StandardMaterial3D` / `ORMMaterial3D`.
> Valores calibrados nas capturas reais do Godot (Vulkan Mobile via llvmpipe, em computador) —
> **não** no aparelho. Confirmar no RedMagic 11 Pro Plus antes de fechar números.
> Fontes integráveis: MegaKit (Quaternius, CC0), APOLLO (RBGamedesign, CC BY 4.0 — atribuição e
> indicação de mudanças; procedência a confirmar pelo dono), texturas próprias do NOVA (procedurais,
> Blender/numpy) e a TPS Demo que já está no projeto (CC BY 3.0). O pacote "5 free sci-fi spaceship
> station textures" está **BLOQUEADO** (sem licença/origem) e não aparece em nenhuma receita.

## 0. Regras gerais (valem para todas as receitas)

| Regra | Por quê |
|---|---|
| `albedo_color` ≤ 1 em todos os canais (hoje há 1,25–1,58 em `arena_floor`, `arena_wall`, `arch_dark_metal`) | albedo > 1 devolve mais luz do que recebe: superfície "lavada", bege e sem contraste (é o piso bege das capturas ANTES). Clarear com a luz/exposição, não com o albedo |
| Tinta, borracha, plástico, concreto, tecido: `metallic = 0` | tinta é dielétrica. `metallic` alto em superfície pintada é o que dá o aspecto de plástico cromado escuro |
| Metal nu: `metallic` 0,8–1,0 com albedo sRGB **0,45–0,80** (nunca preto) | metal com albedo escuro + rugosidade baixa vira espelho preto do céu (ver `arch_steel` na prova) |
| Rugosidade de superfícies grandes: **0,45–0,85** | abaixo de ~0,35 em área grande = brilho especular "de plástico" e cintilação no celular (aliasing especular) |
| `metallic_specular` 0,5 (padrão); 0,4–0,45 para tinta fosca | reduz o brilho de borda em tinta |
| Preferir `ORMMaterial3D` (uma textura O/R/M, uma leitura) a `StandardMaterial3D` com a mesma ORM em três espaços | o `StandardMaterial3D` lê a textura três vezes; com triplanar viram nove leituras |
| Triplanar só em paredes/props de orientação livre; piso = projeção planar XZ do mundo (shader de 1 leitura, como `wet_floor.gdshader`) | triplanar = 3× as leituras de cada textura |
| `heightmap_enabled` (parallax) **desligado** no celular | o pacote bloqueado vem com parallax 2,0 ligado; caro e com artefatos nas bordas |
| Normal na convenção **OpenGL (Y+)**; DirectX → inverter G no preparo (ou `process/normal_map_invert_y=true` no `.import`) | MegaKit e APOLLO vêm em DX (teste de integrabilidade, ver TEXTURE_AUDIT) |
| Emissão com textura: cor de emissão **preta** (operador ADD) e energia no multiplicador | regra já existente no NOVA; evita emissão branca somada |
| Variação de cor por zona com `albedo_color` (custo zero), não com textura nova | MegaKit Trim_02 tem versões Red/Blue só no albedo: preferir tingir |
| Quebra de repetição: camada `detail` (albedo RGBA de sujeira macro própria, `detail_uv_layer = UV2`, escala 7–14 m, `detail_blend_mode = MIX`) | custo: +1 textura 512 (+3 leituras se triplanar). Usado no protótipo; tirou o "ladrilho" visível do piso |

## 1. Metal industrial futurista (estruturas, pilares, vigas, contrafortes)
- Base: MegaKit `T_Trim_01` (painel grande) ou `T_Trim_02` (faixa técnica) — ou TPS `tile_steel`.
- `albedo_color` sRGB (0,55–0,70; 0,58–0,73; 0,62–0,80) (frio, sem passar de 1).
- `metallic` 0,5–0,8 (a ORM da MegaKit tem B = 1: usar o multiplicador para baixar); `roughness` 1,0 × textura (fica 0,35–0,6) — se o resultado ficar < 0,4, remapear o canal G no preparo (ver Trim_03 "fosco").
- `normal_scale` 1,0; triplanar mundo, `uv1_scale` 0,25 (4 m por repetição), nitidez 6.
- Sujeira macro (detail) alfa médio 0,08–0,15.

## 2. Metal escovado (armas, corrimãos, peças de máquina)
- `metallic` 1,0; albedo sRGB 0,60–0,78 neutro; `roughness` 0,30–0,45.
- Direção do escovado: textura de rugosidade/normal com riscos alinhados (procedural própria: ruído esticado 1×32) em UV — não triplanar.
- `anisotropy_enabled` só em peça "herói" de 1ª pessoa e só se o aparelho aguentar (custo de fragmento; validar no RedMagic). Alternativa barata: riscos na rugosidade.

## 3. Painéis tecnológicos (paredes de serviço, consoles, portas)
- Base: MegaKit `T_Trim_02` (faixa com grade, parafusos, X de reforço) — melhor candidato integrável.
- `albedo_color` (0,92–0,96; 0,94–0,98; 1,0); `metallic` 0,30–0,55 (0,35 no protótipo final); `roughness` 1,0 × ORM.
- Luzes de painel: `T_Trim_01_Emissive`/`DetailMask` como `emission_texture` (cor preta, energia 1,5–3) — na mesma malha, sem malha extra.
- Em trim sheet com UV próprio (modelo do Blender) o painel encaixa nas bordas; em triplanar no mundo, alinhar 4 m com a altura da parede (8 m = 2 faixas).

## 4. Pisos de estação
- Arena (sol do crepúsculo): manter o desenho da TPS `tile_simple_floor` com `albedo_color` frio ≤ 1 (0,86; 0,90; 0,96), `metallic` 0,45, rugosidade da ORM, sujeira macro (UV2 0,11) — versão A do protótipo.
- Alternativa com mais caráter: favo do APOLLO (`Boden_Waben`, com normal/ORM derivados do albedo), 3 m por repetição, `metallic` 0,35 — versão B.
- Faixas de circulação: grade (`floor_grate_wholes`) só em faixas estreitas; borda com emissivo fino.
- Sempre: rugosidade 0,55–0,8, albedo sRGB ≤ 0,6, projeção planar XZ; piso molhado do lobby = shader `wet_floor` (já existe).

## 5. Paredes modulares
- Painel 4 m (Trim_02) na faixa baixa; painel liso grande (Trim_01) no alto ou nas torres distantes (`uv1_scale` 0,16 ≈ 6 m).
- Ritmo: a cada 2–3 módulos, pilar/contraforte com emissivo vertical (já existe no kit da arena) — evita a parede "papel de parede".
- `albedo_color` por zona (norte mais fria, leste com acento violeta) em vez de texturas diferentes.

## 6. Superfícies desgastadas (máscara de borda)
Sem curvatura no `StandardMaterial3D`, então:
1. **Assar no Blender** (preferido para armas, personagens, props com UV): `nova_bpy.wear_edges` / atributo `edge` (já usado no protagonista) → albedo com metal exposto claro nas quinas, sujeira nos vãos, ORM com rugosidade 0,3 nas quinas e 0,8 nos vãos. 1024 px.
2. **Cor de vértice** (arquitetura triplanar): o script do Blender pinta o chanfro (`nova_bpy` já faz chanfros) no alfa da cor de vértice; um `ShaderMaterial` leve mistura para "metal nu" (albedo 0,62, metallic 1, rough 0,35). 0 textura extra.
3. Riscos gerais: ORM do MegaKit `T_Trim_03` com canal G remapeado (0,49–0,85: "fosco") — usado no protótipo para metal pintado e no casco da arma.

## 7. Estruturas militares (barreiras, caixas, portões)
- Grafite: albedo sRGB 0,08–0,15 (não 0), `metallic` 0, `roughness` 0,55–0,75 (tinta), Trim_03 fosco.
- Vermelho NOVA: albedo (0,55–0,62; 0,08–0,09; 0,06–0,07), `metallic` 0, `roughness` 0,5–0,65.
- Branco da armadura (casco claro): albedo 0,80–0,90, `metallic` 0, `roughness` 0,45–0,6.
- Faixas de aviso e números: decalques MegaKit `T_Decals` (RGBA, CC0) — usar só números/setas/avisos; **não** o logotipo "ASTRANOVA" (marca fictícia do kit, conflita com a identidade NOVA).

## 8. Materiais de naves (casco, motores)
- Casco claro pintado: albedo 0,70–0,85, `metallic` 0, `roughness` 0,40–0,55, painéis no normal (linhas + rebites), sujeira de motor no detail (escura, alfa 0,2 nas bordas de fuga).
- Metal de motor: `metallic` 1, albedo 0,5, `roughness` 0,35–0,5, emissivo do bocal com cor saturada (laranja ou ciano NOVA) energia 2–4.
- Evitar `clearcoat` no celular (segundo lobo especular); se usar, só na nave "herói" do hangar.

## 9. Emissivos (faixas, LEDs, sinalização)
- `albedo_color` escuro (0,02–0,06) da mesma matiz; emissão saturada (ciano NOVA 0,21/0,84/1,0; âmbar; vermelho; violeta).
- Energia: faixas finas 2–3; superfícies grandes 0,8–1,5 (a placa grande de `nova_glow_cyan` com 2,2 estourou para branco na prova — energia 2,2 só em faixa fina).
- Sem sombra (`cast_shadow = OFF`), malhas separadas apenas quando mudam de estado (regra do kit).

## 10. Vidro, telas e hologramas
- **Vidro**: `transparency = ALPHA`, alfa 0,15–0,3, `roughness` 0,05–0,15, `metallic` 0, `cull_mode = DISABLED` só se precisar ver por dentro; sem `refraction` (lê a tela: caro). Poucas camadas sobrepostas (overdraw).
- **Telas**: textura de interface (APOLLO `Anzeige`, `HUD_*`, ou próprias) em `emission_texture`, cor preta, energia 1,0–1,5, albedo quase preto, `roughness` 0,15–0,25 (reflexo de vidro). Para telas pequenas/distantes: `shading_mode = UNSHADED` (mais barato). Telas animadas: shader `screen.gdshader` existente.
- **Hologramas**: shader `hologram.gdshader` existente (aditivo, sem profundidade, fresnel); APOLLO `HUB01_HEX_*` (512 px) serve como padrão de favo da cúpula/escudo.

## 11. Custo-alvo por material (celular)
| Tipo | Texturas | Leituras/pixel |
|---|---|---|
| Arquitetura (ORM, triplanar) | 3 × 1024 (+ detail 512) | 9 (+3) |
| Piso (planar XZ, shader) | 3 × 1024 (+ máscara 512) | 3–4 |
| Prop com UV (ORM) | 3 × 1024 ou 512 | 3 |
| Arma 1ª pessoa (UV, assada) | 3 × 1024 (HD 2048 no pacote opcional) | 3 |
| Emissivo puro | 0–1 | 0–1 |

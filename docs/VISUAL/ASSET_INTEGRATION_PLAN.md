# NOVA — Plano de integração visual por etapas

> Proposta (2026-11-28). **Nada foi integrado.** Cada etapa só começa com a aprovação do dono, vira um commit separado, passa na suíte completa e no CI e gera uma APK de teste (pré-lançamento) para conferir no RedMagic antes da próxima etapa.
> Base: `NOVA_VISUAL_BIBLE.md`, `TEXTURE_AUDIT.md`, `MATERIAIS_PADRAO.md`, `MOBILE_VISUAL_BUDGET.md`, `LICENCAS_E_PROCEDENCIA.md`.

## Etapa 0 — Correções técnicas sem mudança artística (risco baixo, ganho imediato)
Agente: otimizacao-android (revisão de qualidade-otimizacao)
1. Sondas de reflexão: **em reavaliação** (diretriz do dono). Só reduzir `reflection_count` se a comparação rigorosa (lado a lado, mapa de diferença ampliado, diferença máxima por canal) não mostrar perda perceptível. No Ultra, avaliar **aumentar** `reflection_size` e o número de probes para ganhar qualidade.
2. Corrigir os `.import` das 6 texturas 3D do lobby que estão sem compressão e sem mipmaps: 8,5 MB → ~2,3 MB.
3. Tirar do APK as texturas sem uso (`trim_misc_2`, `tile_metal_pillars` e as demais da lista): cerca de 5–6 MB. É exclusão de assets, então precisa do seu OK explícito. Alternativa sem excluir: filtro de exportação.
4. Reduzir para 256 px as texturas quase uniformes (`tile_painted_gun_metal`, `tile_steel`): ~2,5 MiB por conjunto.
5. Fazer o preset Médio cortar de fato as chamadas de desenho (hoje só reduz primitivas), **sem mexer no Ultra**.
6. **Novo:** preset Ultra explorando o limite do RedMagic (Mobile no máximo e avaliação do Forward+ para névoa volumétrica, SSR, SSAO e SSIL), com fallback automático seguro (ver `ULTRA_PRESET_PROPOSTA.md`).
Aceite: suíte e CI verdes; capturas idênticas a olho nu; números do `MOBILE_VISUAL_BUDGET.md` refeitos.

## Etapa 1 — Calibração dos materiais existentes (sem asset novo)
Agente: arte-3d-assets
1. Albedo ≤ 1 nos 7 materiais acima do limite (`arena_floor`, `arena_wall`, `arch_dark_metal`, `weapon_metal`, `arena_platform`, `arena_wall_rivet`, `hub_painted_metal`). Isso acaba com o "bege lavado" da arena.
2. Conferir a convenção das normais (GL × DX) dos 4 conjuntos da TPS Demo sob suspeita, com prova de luz rasante. Só inverter se a prova for conclusiva.
3. Sujeira macro procedural própria (512 px, semente fixa) contra a repetição de piso e parede.
Aceite: capturas antes e depois da arena e do lobby no mesmo enquadramento, dentro do orçamento.

## Etapa 2 — Arena Zênite com MegaKit (CC0) e desgaste
Agentes: arte-3d-assets (materiais) e mundo-mapas-missoes (gerador da arena)
1. Trim sheet com MegaKit `T_Trim_02`, `T_Trim_01` e `T_Trim_03`, que tem a rugosidade remapeada. A normal DX→GL é convertida no preparo. Paredes, torres, coberturas e consoles.
2. Decalques do MegaKit `T_Decals` (números, setas, avisos; **sem** o logotipo "ASTRANOVA" do pacote).
3. Piso: o atual recalibrado mais a sujeira macro. O favo do APOLLO fica só para interiores (à distância ele escurece e vibra).
4. Iluminação e névoa violeta de profundidade (perspectiva atmosférica) e exposição corrigida, porque a versão A escureceu a arena.
5. Estrutura dominante e fundo funcional (Bíblia §9) para quebrar a "arena quadrada". **Leitura dos inimigos preservada**: eles continuam com o maior contraste da cena.
Crédito: Quaternius, CC0 (crédito opcional, registrado mesmo assim).

## Etapa 3 — Lobby Bastião Órion
Agentes: mundo-mapas-missoes e arte-3d-assets
1. Fachadas com o trim sheet no lugar dos cartões de janela repetidos; zonas de cor por NPC; objetos de escala humana; telas do ÓRION-OS legíveis (substituir o "ruído" do Intendente).
2. APOLLO só **depois de o dono confirmar a procedência**: telas `Anzeige` e `Medizin_Anzeige`, escudo e vidro `HUB01_HEX_SHIELD` e `GLASS`, com atribuição CC BY 4.0 exata e a lista das mudanças. As salas GLB do APOLLO (15–30 MB, até 217 mil triângulos, imagens duplicadas) **não** entram como estão.
3. **Preservar:** estrelas, planeta, naves, piso reflexivo, Farol.

## Etapa 4 — Armas
Agente: arte-3d-assets
Vórtice Nêmesis: desgaste de borda e linhas de painel assados no Blender, trilho em metal escovado e empunhadura emborrachada, na metade traseira visível em 1ª pessoa. A troca só de textura deu melhora pequena.

## Etapa 5 — Pacote de Texturas HD Avançadas (opcional)
Agentes: otimizacao-android e qualidade-otimizacao
- PCK de sobreposição (`ProjectSettings.load_resource_pack(..., replace_files=true)`) em `user://packs/`, com SHA-256 e versão de build conferidos. Ligar vale na hora; desligar ou remover vale no próximo boot (o 4.7 não desmonta pacotes). O save não muda.
- O CI gera com `--export-patch`, e o pacote vai como arquivo da Release ao lado da APK. Tamanho estimado: 145–181 MB.
- Só depois das etapas 2–4, quando houver arte HD real (o protótipo usou ampliações). Apenas no RedMagic (preset Alto/Ultra), com teto de 256 MB de VRAM de textura por cena.
- Baixar dentro do jogo exigiria a permissão INTERNET: decisão do dono.

## Etapa 6 — Inimigos próprios (após a licença)
`WW.fbx` e `Knighty.fbx` **continuam bloqueados** até você informar a URL de origem, o arquivo original ou recibo e a licença. Mesmo liberados, precisam de retopologia, coordenadas de textura (UV) — o `WW` não tem —, esqueleto e texturas próprias para o celular.

## Bloqueados (não integrar)
Starter Kit (Creepy Cat), Vefects, as 5 texturas de estação (sem licença), `WW.fbx` e `Knighty.fbx`. O DaySky HDRI é provavelmente CC0 do ambientCG, mas falta confirmar na página oficial, e é um céu diurno de pouco uso. Recomendação: retirar Starter Kit e Vefects do Release em rascunho, porque o texto das licenças proíbe enviá-los a repositórios e serviços de arquivo.

## Pendências que dependem do dono
1. Aprovar ou ajustar a Bíblia visual e a ordem das etapas.
2. Confirmar a procedência do APOLLO (onde foi obtido).
3. Origem e licença de `WW.fbx` e `Knighty.fbx` e das 5 texturas de estação.
4. Decidir sobre retirar Starter Kit e Vefects do Release.
5. Opcional: liberar na rede desta sessão `ambientcg.com`, `polyhaven.com`, `quaternius.com` e `rbgamedesign.itch.io`, para verificar as páginas oficiais e trazer prévias CC0 para a biblioteca.
6. Autorizar o commit dos documentos desta fase em `docs/VISUAL/` (hoje ficam só na área de trabalho).

# Fase 3 — plano técnico, arquitetura e contrato (coordenador)

> Fonte única do planejamento da Fase 3. Consolida os PROMPTS ESPECIAIS 1/3, 2/3, 3/3 e o PROMPT FINAL (2026-11-26).
> Estado vivo: `STATUS_ATUAL.md`. Bugs: `BUGS_E_PENDENCIAS.md`. Especificações por sistema: `docs/ESPECIFICACOES/`.

## 1. Auditoria (resumo; detalhe em `docs/FASE3_AUDITORIA.md`)
Branch real: `claude/nova-fase-02-4-540dd9` (a antiga `ccr-8c2eba1e-5sc3c5` foi a base até a Fase 02.3). Os commits citados nos prompts (`0711c33`, `42e4a46`) são da história antiga e não estão neste clone raso. Testes: 230 → 299+ na Fase 02.4, 0 falhas.

| Situação | Sistemas |
|---|---|
| Implementado e testado em computador | locomoção, FPS/TPS, câmera, entrada unificada (toque/teclado-mouse/controle) com ponte Android, 2 armas (Vórtice Nêmesis inicial, Pulso Zéfiro), disparo/recarga/munição, VFX de tiro com pool, sons por arma, 1 inimigo (Rastreador: IDLE/PATROL/CHASE/ATTACK/DEAD), spawner, arena Zênite com luz por zonas, protagonista v1 (rig, capa com molas, 10 animações em camadas), HUD, pausa, configurações, presets gráficos, save em seções, diagnóstico F9/F10, CI (validação + APK) |
| Parcial | toque (sem botão de mira/habilidades/troca de arma), mão esquerda na arma TPS, braços em 1ª pessoa (não existem: só a arma), HD (não existe), menus (funcionais, visual genérico) |
| Não existe (pastas vazias) | habilidades, corpo a corpo/glaive, inventário, equipamentos, progressão, loot, missões, hub, NPCs, chefes, outros inimigos, navegação por malha, tela de entrada |
| Só o aparelho confirma | captura do mouse, controle G5 Pro, DeskPad, FPS/calor, visual na Adreno, som no alto-falante |

## 2. Contradições resolvidas (decisão do coordenador)
1. **Capacete de lobo × referência 2/3.** A folha do protagonista (refs 2 e 3) mostra capacete fechado com viseira azul, placas brancas/pretas e detalhes vermelhos — sem focinho de lobo; a ref. 1 (entrada) mostra orelhas pontudas. O PROMPT FINAL manda respeitar o capacete da referência. **Decisão:** protagonista v2 = armadura, paleta (branco/preto/vermelho, viseira e núcleo azuis), capa (escura, rasgada, faixa diagonal vermelha/branca com o emblema-estrela) e ombreira vermelha da ref. 2/3; **identidade de lobo** mantida por orelhas angulares e placa frontal estreita no capacete (como na ref. 1). O rosto humano da ref. fica para o hub/cinemáticas via Tripo (modelagem procedural de rosto realista não atinge a qualidade pedida).
2. **"Não começar produção pesada" (prompt 1) × "executar tudo" (prompts 2/3/final).** Vale o mais recente: executar, priorizando uma experiência inicial completa e bem acabada sobre muitos sistemas rasos.
3. **Aprovação para mudança arquitetural (CLAUDE.md) × autonomia pedida.** Os sistemas novos (habilidades, missões, hub, inventário, HD) foram pedidos explicitamente pelo dono; este documento registra o desenho ANTES da implementação. Mudanças de pipeline (build Gradle, Play Asset Delivery) e gastos (Tripo, ElevenLabs) continuam exigindo aprovação explícita.
4. **Equipe de 8 agentes × 6 definidos.** Definições novas só carregam no início de uma sessão. Nesta sessão os papéis são cobertos pelos 6 agentes existentes (mapa em `docs/EQUIPE/RESPONSABILIDADES.md`); as 4 definições novas ficam prontas para a próxima sessão.

## 3. Arquitetura da Fase 3 (extensões dos sistemas existentes — nada é refeito)
Princípio: tudo orientado a dados (`GameDefinition` + `DataRegistry`), comunicação entre módulos pelo `EventBus`, componentes pequenos, testes por tarefa em `tests/cases/`.

| Sistema | Desenho | Dono |
|---|---|---|
| Tela de entrada | `ui/title/title_screen.tscn` 2D: fundo da ref. 1 (sem os textos gravados), camadas e shaders (estrelas, nuvens, brilho do feixe, bandeira), partículas, logotipo animado (Control + shader), "Toque para começar" pulsando, transição para o menu | arte (+ ui) |
| HUD mobile | princípios da ref. 4 (sem copiar): movimento à esquerda, cluster de combate à direita (tiro grande, mira, pulo, recarga, habilidades, troca de arma, corpo a corpo), vida/escudo embaixo ao centro, munição+arma no canto superior direito, objetivo no superior esquerdo, alternar FPP/TPP, botões redimensionáveis por escala segura; some com teclado/controle | gameplay |
| Braços em 1ª pessoa | `assets/models/characters/nova_fp_arms.glb` (luvas e antebraços do v2, rig próprio, animações idle/fire/reload/equip/melee) presos ao `ViewSocket`; a arma vai no osso da mão | arte (modelo) + gameplay (integração) |
| Habilidades | `AbilityDefinition` (id, slot, cooldown, cena de efeito, parâmetros) + `AbilityController` no jogador (`ability_1`/`ability_2`); recarga só como equilíbrio de combate | gameplay |
| Glaive | `WeaponDefinition` com categoria `GLAIVE` + `MeleeProfile` (combo leve 3 golpes, golpe pesado carregado, projétil de energia no pesado); `MeleeController` (arcos de acerto por shape cast), rastro de energia | gameplay (lógica), arte (modelo) |
| VFX | `vfx/` com cenas reutilizáveis (GPUParticles3D + materiais aditivos sem sombra) e catálogo `VfxLibrary`; `amount`/`lifetime`/extras escalam com a opção "Qualidade dos efeitos" (baixo 0,35 · médio 0,6 · alto 1,0 · ultra 1,0+extras); pool por efeito; custo documentado por efeito | gameplay |
| Inimigos | `EnemyDefinition` ganha `archetype` e parâmetros; `enemy.gd` ganha ataque à distância (projétil) e `NavigationAgent3D` com navmesh da arena; arquétipos: `crawler` (atual), `stalker_blade` (rápido, corpo a corpo), `sentinel_gunner` (distância) | IA (lógica), arte (modelos) |
| Chefe | `BossDefinition` + `boss.gd` (estende o inimigo): fases por % de vida, ataques especiais, ponto fraco, barra no HUD por `boss_*` | IA, arte, mundo (arena do encontro) |
| Missões | `MissionDefinition` (.tres) com `ObjectiveDefinition`s em sequência (`kill_count`, `kill_boss`, `reach_area`, `activate`, `defend`, `interact`); `MissionRunner` na cena escuta o `EventBus`; recompensas (xp, itens) | mundo (estrutura), IA (inimigos/encontros) |
| Hub | `world/hub/` "Bastião Órion": espaço 3D com peças do Blender, NPCs (`NpcDefinition`), terminais `Interactable` que abrem painéis (missões, arsenal, inventário, personagem, configurações) | mundo (cena), gameplay (UI), arte (peças/NPC) |
| Inventário/equipamento/progressão | `ItemDefinition` (arma/armadura por espaço, raridade, atributos), `Inventory`, `Loadout` (espaços: `kinetic`, `energy`, `glaive`, `helmet`, `arms`, `chest`, `legs`, `class_item`), `PlayerProgression` (xp/nível), loot de inimigos; `SaveSection`s com migração | IA |
| Pacote HD | `.pck` opcional (`nova_hd_textures.pck`, gerado no CI como artefato separado) com texturas 2048 px nos MESMOS caminhos; serviço `HdTexturePack` carrega com `ProjectSettings.load_resource_pack(..., true)` no boot, antes de qualquer cena; instalar = importar o arquivo pelo seletor nativo do Android para `user://packs/`; remover = apagar; opção e tamanho nas configurações; o jogo funciona sem ele | qualidade/otimização (com arte) |

## 4. Contrato de nomes (ids estáveis)
- **EventBus** (já declarado em `core/events/event_bus.gd`): `enemy_defeated`, `boss_phase_changed`, `boss_health_changed`, `boss_encounter_started/ended`, `mission_started`, `mission_objective_updated`, `mission_completed`, `mission_failed`, `interacted`, `area_reached`, `ability_used`, `ability_ready`, `weapon_switched`, `item_acquired`, `xp_gained`, `level_up`, `loadout_changed`.
- **Inimigos:** `crawler` (Rastreador), `stalker_blade` (Lâmina Espreitadora), `sentinel_gunner` (Sentinela Artilheira). **Chefe:** `warden_colossus` (Colosso Guardião).
- **Armas:** `nemesis_vortex`, `zephyr_pulse`, `eclipse_glaive` (Glaive Eclipse). **Habilidades:** `vortex_burst` (Explosão Vórtice, área; slot 1/LB), `phase_dash` (Investida de Fase; slot 2/RB).
- **Missão:** `assault_zenith_core` ("Assalto: Núcleo de Zênite"). **Hub:** `hub_orion` ("Bastião Órion").
- **Raridades:** `common`, `uncommon`, `rare`, `legendary`, `exotic`. **Espaços:** ver §3.
- **Categorias do `DataRegistry`:** `weapon`, `enemy`, `ability`, `mission`, `item`, `npc`, `boss` (cada uma com pasta em `resources/definitions/`).
- **Interação:** objetos interativos são `Area3D` no grupo `interactable` com `interaction_id: StringName`, `prompt_text: String`, `kind: StringName` (`terminal`, `npc`, `device`, `pickup`), `can_interact(by: Node) -> bool` e `interact(by: Node) -> void` (que emite `EventBus.interacted`). A classe base `Interactable` fica em `world/interaction/` (mundo); a detecção do mais próximo, o aviso "Interagir" no HUD e o acionamento pela ação `interact` ficam no jogador/HUD (gameplay). Gatilhos de área: `MissionTrigger` (`Area3D`, `area_id`) emite `area_reached`.
- **Fim de missão:** o `MissionRunner` emite `mission_completed(mission_id, rewards)` com `rewards = {"xp": int, "items": Array[StringName]}`; o serviço de progressão (IA) aplica; o HUD (gameplay) mostra o painel de resultado.
- **Entrada:** `weapon_swap` (teclado 1/2/3 e roda; controle D-pad ↑; toque: botão), `melee` (teclado V; controle RB quando a glaive não está em mãos é habilidade — o corpo a corpo da glaive usa RT/LT com a glaive equipada).

## 5. Ondas de execução (dependências)
| Onda | Tarefas (agente) |
|---|---|
| 0 | Fechar a Fase 02.4 (qualidade); documentação permanente; este plano (coordenador) |
| A (paralela) | A1 tela de entrada (arte) · A2 HUD mobile + `weapon_swap`/`melee` (gameplay) · A3 protagonista v2 + braços 1ª pessoa (arte) · A4 itens/inventário/equipamento/progressão/loot/save (IA) · A5 sistema de missões + assalto na arena com inimigos atuais (mundo) |
| B | B1 habilidades + glaive + biblioteca VFX + braços integrados (gameplay) · B2 glaive, 2 inimigos e chefe (arte) · B3 arquétipos, navegação e chefe (IA) · B4 hub + NPCs + terminais e missão com os inimigos novos (mundo) |
| C | C1 telas do hub: missões/arsenal/inventário/personagem (gameplay) · C2 pacote HD + perfis + medições + validação completa + CI (qualidade) · C3 documentação e pacote de auditoria do Fable (coordenador) |
**Bloco 4 — prioridades de gameplay do dono (2026-11-27), logo depois do bloco 3:**
- G1 (gameplay-combate): disparo contínuo segurando o botão (toque e controle) respeitando cadência/munição; semiautomáticas continuam um tiro por toque; Vórtice Nêmesis passa a **rajada** (pulso de 3, segurar = rajadas seguidas) e Pulso Zéfiro a **automática** — decisão de design (dados), não "transformar semi em auto"; mira contextual (≈3 inimigos no cone → zoom leve; 1 inimigo → visão pela mira da arma), transição suave, FPS e TPS, **sem** mira automática; opção "atirar + mirar junto" (atirar entra na mira, soltar volta).
- G2 (gameplay-combate, depois de G1 nos arquivos de entrada): troca de arma no **Y** (Xbox) — D-pad ↑ não troca; interagir passa a **segurar X**; remapeamento completo do controle (e teclado) nas configurações, salvo; personalização completa do HUD (mostrar/ocultar, mover, tamanho, opacidade por elemento, editor de layout) salva.
- Cada bloco integrado e validado gera um pré-lançamento no GitHub Releases (`docs/releases/README.md`).

Limite de uso da API: agentes interrompidos são retomados (SendMessage) no próximo período; o estado fica em `STATUS_ATUAL.md`.

## 6. Tripo 3D (700 moedas) — estratégia (NADA gasto nesta sessão)
- **Disponibilidade real:** não há ferramenta/conector Tripo nesta sessão; a rede do ambiente não libera `api.tripo3d.ai`; créditos da conta web e da API de desenvolvedor são planos diferentes (confirmar). Logo, a geração é feita **pelo dono no app/site do Tripo (funciona no celular)** com as configurações abaixo, e o GLB é enviado ao repositório (anexo no chat ou app do GitHub). O pós-processo (Blender) é nosso.
- **Custos (pesquisa 2026-11-26, a confirmar na tela de custo antes de gerar):** página oficial cita modelo HD 15, Smart Mesh P1 35, P2 100, rig 20 créditos; API: imagem→3D 20 (sem textura) a 30 (textura padrão), textura HD +20; avaliações independentes relatam 35–60 por modelo texturizado com rig. Fontes: tripo3d.ai/product-doc/getting-started/pricing-credits, developers.tripo3d.com/en/pricing.
- **Licença:** conferir o plano da conta — em planos gratuitos os modelos podem ficar públicos/sob CC BY; uso comercial exige plano que conceda a propriedade. Registrar em `ASSET_CREDITS.md` antes de integrar.
- **Plano de uso (estimativa):** (1) protagonista por **múltiplas vistas** (frente/lado/costas da ref. 3), 2 tentativas texturizadas ≈ 60–120; (2) a melhor com malha otimizada (Smart Mesh/low-poly) ≈ 35–100; (3) rig automático ≈ 20–25 → **subtotal ≈ 115–245**. (4) Tela de entrada: **0 moedas** (a solução 2D animada sobre a ref. 1 é melhor que 3D aqui). (5) Opcional: cabeça/rosto para o hub ≈ 50–80. **Reserva ≥ 300** para correções. Não fazer gerações "de teste" sem a imagem de entrada preparada (fundo limpo, vistas alinhadas).
- **Depois da geração:** validar no Blender (escala 1,85 m, frente −Z, triângulos ≤ 14 mil ou LOD, UV, texturas ≤ 2048), retargeting para o esqueleto de 32 ossos do v1 (mesmos nomes) para reaproveitar as 10 animações e a capa com molas.

## 7. Critérios de conclusão desta execução
Ver `STATUS_ATUAL.md` (estado por item: Planejado / Em desenvolvimento / Implementado / Testado / Pendente / Bloqueado). Nada é "concluído" sem teste executado; nada é "validado no Android" sem teste físico.

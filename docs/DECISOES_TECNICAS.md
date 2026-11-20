# Decisões técnicas

| Decisão | Escolha | Motivo | Alternativa considerada |
|---|---|---|---|
| Motor | Godot 4.7 (GDScript) | Leve, exportação Android integrada, licença MIT, GDScript é rápido de iterar | Unity/Unreal: mais pesados para um projeto solo mobile |
| Renderizador | **Mobile** (Vulkan) | Feito para GPUs móveis; suporta sombras, glow e MSAA com custo menor que Forward+ | Compatibility (OpenGL): menos recursos; Forward+: caro no celular |
| Alternativa gráfica | `fallback_to_opengl3=true` | Aparelhos sem Vulkan utilizável continuam rodando | Exigir Vulkan: exclui aparelhos antigos |
| Física | Jolt, 60 ticks, interpolação ligada | Melhor estabilidade que a física padrão; interpolação deixa o movimento suave em 90/120 Hz | Física padrão |
| Tela | 1280x720 base, `canvas_items`, `expand`, paisagem por sensor | Interface lógica fixa, escalada para qualquer tela; `expand` aproveita telas largas | Resolução nativa na UI |
| Compressão de textura | ETC2/ASTC | Obrigatório e eficiente no Android | S3TC (desktop) |
| Arquitetura | Autoloads + `EventBus` + definições `.tres` | Baixo acoplamento, conteúdo sem código | Singletons de gameplay (acoplados) |
| Dados | `GameDefinition` por categoria e `id` | Saves guardam só ids; trocar recursos não quebra saves | Dicionários/JSON soltos |
| Configurações | Esquema único (`SettingsSchema`) | Tela, defaults, limites e persistência saem de uma fonte | Tela escrita à mão por opção |
| Save | JSON com cabeçalho, SHA-256, escrita atômica + `.bak`, migrações | Robusto contra queda de energia e apps fechados pelo sistema | Salvar `Resource` direto (frágil com mudanças de código) |
| Entrada | Ações em código; toque emite as mesmas ações | Um único caminho de leitura | Ler toque separado no jogador |
| Arquitetura de exportação | arm64-v8a apenas | Todo aparelho atual é 64 bits; APK menor | Incluir 32 bits |
| Controles de toque | Implementação própria | Controle total sobre ações, zonas mortas e área segura; independe da versão do motor | `VirtualJoystick` nativo do 4.7 (pode ser avaliado depois) |
| Áudio de UI | Sintetizado por código | Sem dependência de arquivos externos na Fase 01 | Arquivos de áudio |
| Recursos externos | Nenhum na Fase 01 | Ver `DIRETRIZES_PERMANENTES.md` | — |

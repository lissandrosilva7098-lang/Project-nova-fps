# Correção de continuidade — 29/11/2026

A auditoria anterior examinou a branch antiga e produziu um APK regressivo. O conteúdo completo existia no commit c16b9459ed4e68ff3946e65332b8a21c0f4d02fd (ccr-0ef3c016-6p3xap), incluindo lobby Bastião Órion, entrada animada, protagonista v3.1, Vórtice Nêmesis/Pulso Zéfiro, inventário/progressão e Assalto. A integração restaura a árvore completa desse commit e preserva o histórico das duas linhas com commit de integração de dois pais.

Correções: opção persistida de disparo contínuo; arrasto no próprio botão de tiro gira a câmera com sensibilidade de toque; arrastar além do topo do analógico trava movimento para frente e corrida após soltar, novo toque no analógico cancela; pausa, perda de foco e saída limpam a trava. Ícone do usuário em assets/ui/app/nova_app_icon.png, usado no projeto e nos presets Android (Godot ajusta os tamanhos na exportação).

Arquivos de continuidade antigos abaixo foram superados por esta correção. STATUS_ATUAL.md preserva os checkpoints do Claude; trabalho que existia apenas nos worktrees dele não pode ser recuperado do GitHub.

Próxima tarefa: CI completo e APK em Releases; depois testar no RedMagic. Nenhuma aprovação física presumida. Não retomar pelo APK regressivo nova-android-4098d7acc8c4.

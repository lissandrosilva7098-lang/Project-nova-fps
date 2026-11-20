# Relatório de validação — Fase 01

## Resumo honesto
**O projeto nunca foi aberto nem executado no Godot.** O ambiente de desenvolvimento não tem o motor, não tem `gdtoolkit` e não tem acesso para instalá-los. Toda a verificação abaixo é **estática**. Ela reduz o risco de erros de referência, mas **não garante** que não haja erros de GDScript ou de carregamento de cena. O primeiro passo da próxima etapa é abrir no Godot 4.7 e corrigir o que o editor apontar.

## O que foi verificado (`python3 tools/validate_project.py`)
Resultado da última execução: **0 erros, 0 avisos**.

| Verificação | Resultado |
|---|---|
| Arquivos: 47 scripts `.gd`, 11 cenas `.tscn`, 10 `.tres` (8 definições + tema + áudio) | contados |
| 53 caminhos `res://` em código, cenas e configuração | todos existem |
| 10 autoloads de `project.godot` e `run/main_scene` | todos existem |
| `ExtResource`/`SubResource` das cenas e recursos | ids declarados, sem duplicatas |
| Pais dos nós nas cenas | todos existem |
| `%NomeÚnico` usados nos scripts | todos existem na cena do script |
| 387 referências `Classe.membro` / `Autoload.membro` | todas existem no script de destino |
| `class_name` duplicados ou iguais a autoload | nenhum |
| Definições `.tres`: classe, `id` válido e único, propriedades existentes | ok |
| Presets `low/medium/high` (usados por `PlatformInfo`), cenas `main_menu` e `foundation_sandbox`, perfis de câmera | presentes |
| Camadas de física: constantes de `PhysicsLayers` x nomes em `project.godot` | batem |
| Ações de `InputActions` com mapeamento | todas |
| `export_presets.cfg`: Android, arm64 apenas, pacote, sem senha de keystore | ok |
| Delimitadores balanceados, funções vazias, marcadores de pendência | nenhum problema |

O próprio validador foi testado: em uma cópia com 4 defeitos injetados (caminho inexistente, sinal inexistente, nó único inexistente, id inválido) ele os encontrou.

## O que NÃO foi possível verificar
- Sintaxe e tipagem de GDScript no motor (parser real).
- Carregamento das cenas e dos `.tres` no editor.
- Execução: boot, menu, novo jogo, sandbox, câmera, controles de toque, pausa, save/continuar.
- Importação do projeto, geração das camadas e do cache de classes (`.godot/`).
- Exportação Android e instalação em aparelho; desempenho, calor e memória reais.
- Compatibilidade do Vulkan/OpenGL em aparelhos reais.

## Problemas encontrados durante a recuperação
- `event_bus.gd` foi encurtado por engano e teve três sinais removidos; os seis sinais originais foram restaurados.
- Os 26 scripts preservados foram lidos e mantidos; nenhum foi sobrescrito, exceto o `event_bus.gd` citado (restaurado ao conteúdo original).
- Faltavam as definições `.tres` exigidas pelo `boot.gd`; foram criadas.

## Limitações conhecidas
- O jogador é uma cápsula de validação, sem modelo nem animações.
- Não há esquemas de dados específicos de armas, inimigos, habilidades etc.: só a base (`GameDefinition`) e as pastas dos módulos. Ficam para a Fase 02.
- O áudio de interface é sintetizado; não há música nem efeitos reais.

---

## Atualização (Fase 02)
O projeto **foi aberto, importado e executado no Godot 4.7** em modo headless pelo GitHub Actions (`docs/VALIDACAO_AUTOMATICA.md`), com testes de comportamento. Isso não substitui jogar em um aparelho Android; ver as limitações em `docs/FASE02.md`. O texto acima descreve a verificação da Fase 01 e foi mantido como registro histórico.

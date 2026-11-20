# Convenções

- **Idioma:** código e identificadores em inglês; comentários, textos de interface e documentação em português.
- **Arquivos e pastas:** `snake_case`. Cena e script do mesmo nome lado a lado (`main_menu.gd` / `main_menu.tscn`).
- **Classes:** `class_name` em `PascalCase`, único no projeto; não pode coincidir com nome de autoload.
- **Funções e variáveis:** `snake_case`; privadas com `_`; constantes `UPPER_SNAKE_CASE`; sinais no passado ou como evento (`setting_changed`).
- **Ids de dados:** `[a-z0-9_]+`, estáveis para sempre (estão nos saves).
- **Tipagem:** declare tipos em parâmetros, retornos e variáveis. Evite números soltos: use constantes.
- **Indentação:** tabulação (ver `.editorconfig`).
- **Nós únicos:** `%Nome` só para nós declarados com `unique_name_in_owner` na própria cena.
- **Acoplamento:** módulos se falam por `EventBus` e serviços; nada de `get_node("../..")` entre módulos.
- **Saves:** guardar ids, nunca caminhos.
- **Desempenho:** sem alocação por quadro em laços quentes; reutilizar players de áudio e nós; sombras e efeitos por preset.
- **Recursos externos:** só com licença verificada e registro em `ASSET_CREDITS.md`.

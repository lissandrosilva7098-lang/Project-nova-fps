# Validação automática (GitHub Actions + Godot 4.7)

Workflow: `.github/workflows/godot-validate.yml`.

**Quando roda:** push e pull request nos branches listados em `on.push.branches` (hoje `ccr-8c2eba1e-5sc3c5` e `claude/nova-fase-02-4-540dd9`), e manualmente em *Actions > Validação Godot 4.7 > Run workflow*. Se a branch de trabalho mudar de nome, atualize as duas listas `branches` do workflow.

**Motor:** Godot `4.7-stable` Linux x86_64, baixado de `godotengine/godot-builds` e conferido contra o `SHA512-SUMS.txt` publicado no mesmo release. O checksum protege contra download corrompido; não é uma assinatura independente. A versão realmente instalada é lida de `godot --version` e o job falha se não for `4.7.x`.

## O que cada etapa verifica

| Etapa | Comando | O que prova |
|---|---|---|
| Validador estático | `python3 -I tools/validate_project.py` | Caminhos, ids, autoloads, constantes e definições. Não usa o motor. Ignora pastas ocultas (`.claude/worktrees`, `.github`), como o Godot. |
| Importação | `godot --headless --path . --import` | O motor importa o projeto sem linhas `ERROR`/`SCRIPT ERROR`/`Parse Error`. |
| Editor headless | `godot --headless --editor --path . --quit` | O editor abre o projeto e termina sem esses erros. |
| Sintaxe por script | `godot --headless --path . --check-only --script res://<arquivo>.gd` | Cada `.gd` passa pelo parser/analisador do GDScript. **Cobertura parcial:** ver a limitação abaixo. |
| Carregamento | `ResourceLoader.load` em todo `.gd`, `.tscn` e `.tres`; cena principal e autoloads | O motor reconhece e carrega os arquivos. Não instancia cenas. |
| Smoke test | `godot --headless --path . --quit-after 120` | A cena inicial roda 120 quadros em modo headless sem erros no log. |
| Testes de comportamento | `godot --headless --path . --script res://tests/test_runner.gd` | Movimento, câmera, arena, controles de toque, arma, inimigo, HUD e um fluxo completo pelo jogo real. Falha se algum teste falhar ou se houver linha de erro do motor. |
| Fumaça do jogo real | `godot --headless --path . --script res://tests/smoke_gameplay.gd` | Da cena principal ao combate só com entradas de jogador (menu, Novo jogo, andar, atirar, recarregar, 1ª/3ª pessoa, pausa, volta ao menu). Falha com qualquer erro do motor. |
| Autoteste do executor | `... test_runner.gd -- --cases-dir=res://tests/runner_self_check` | Prova que um `SCRIPT ERROR`/`push_error` dentro de um teste conta como falha (espera 1 ok e 2 falhas; os erros desse log são propositais). |

**Erros do motor contam como falha do teste (Fase 02.4):** o executor registra um `Logger` (`tests/test_error_logger.gd`). Todo erro de script, de shader ou do motor ocorrido durante um teste o reprova, mesmo com as verificações passando. Avisos não contam. Antes, um `SCRIPT ERROR` só interrompia o teste, que saía `TEST_OK`.

**Limitação do `--check-only`:** o Godot encerra esse modo antes de registrar os autoloads. Um script que usa um autoload pelo nome (por exemplo `GameSettings`) recebe `Identifier not found` mesmo estando correto. O workflow separa esses casos: erro cujo identificador é um autoload do `project.godot` conta como "limitação"; qualquer outro erro conta como falha real. Os scripts na categoria "limitação" são compilados de verdade, com autoloads presentes, na etapa de carregamento e no smoke test. Por isso o resultado dessa etapa aparece como `OK (parcial)`, com a contagem de cada categoria.

O verificador de carregamento é um GDScript embutido no workflow e gravado em pasta temporária do runner. Fica fora do repositório para não alterar as contagens do validador estático. Ele roda em `_initialize()` (e não `_init()`) para que os autoloads já existam.

Os logs de cada etapa ficam no artefato `logs-validacao-godot` da execução, e a tabela de resultados aparece no resumo do job. O passo final imprime as falhas de teste e as linhas de erro do motor.

A execução também publica o artefato **`projeto-nova-fase02`**: todos os arquivos versionados do projeto (sem `.git`, caches nem temporários), prontos para abrir no Godot 4.7. Baixe pela página da execução em *Actions*.

## O que NÃO é coberto

- Jogabilidade percebida (sensação de controle, conforto, equilíbrio). Os testes automatizados verificam regras e comportamentos, não diversão.
- Execução em dispositivo Android, toque, desempenho e consumo de bateria.
- Renderização real: o modo headless usa driver de vídeo e áudio fictícios.
- Exportação Android de **produção** (AAB assinado): exige uma chave própria. O APK de **debug** é gerado por outro workflow, `android-debug.yml` (ver `EXPORTACAO_ANDROID.md`), e verificado no próprio runner; isso também não prova o funcionamento no aparelho.
- Interação real com a tela: os testes entregam eventos de toque direto aos controles; o roteamento de dedos reais só pode ser confirmado em um aparelho.

Um workflow verde significa que o motor importou e carregou os arquivos. Não significa que o jogo está funcional.

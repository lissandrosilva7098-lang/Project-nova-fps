# Protocolo de trabalho da equipe NOVA

## 1. Princípios
Documentação central compartilhada; um dono por arquivo; tarefas pequenas; integração e revisão pelo coordenador; qualidade valida antes de integrar; honestidade sobre o que só o aparelho confirma.

## 2. Como o coordenador escolhe os agentes
| Se o pedido fala de… | Aciona |
|---|---|
| modelo, textura, material, UV, rig, animação, LOD, asset gratuito, visual de arma/personagem/inimigo | `arte-3d-assets` |
| movimento, câmera, mira, controles, tiro, arma (lógica), habilidades/poderes, física, colisão, "sensação" | `gameplay-combate` |
| mapa, região, cenário, exploração, missão, assalto, objetivo, evento, encontro | `mundo-mapas-missoes` |
| IA, inimigo (comportamento), chefe, loot, raridade, equipamento, progressão, recompensa | `inimigos-ia-progressao` |
| teste, bug, regressão, FPS, memória, Android, build, APK, Actions | `qualidade-otimizacao` (**sempre** ao final) |
Pedidos amplos ("fazer um assalto") combinam vários: coordenador monta o plano e a ordem de dependência (ex.: mundo → arte → IA → gameplay → qualidade).

## 3. Fluxo de entrega
1. **Análise:** ler `ESTADO_DO_PROJETO.md`, `git status`/`git log`; detectar conflito com trabalho em andamento (se houver, parar e perguntar).
2. **Plano:** tarefas com objetivo, dono, arquivos permitidos, critério de pronto, testes. Pedidos que exijam decisão arquitetural/destrutiva/paga/irreversível vão ao dono **antes**.
3. **Execução:** acionar especialistas (Agent com `subagent_type` = nome do agente). Em paralelo só com donos/arquivos diferentes; na dúvida `isolation: worktree`. O coordenador ativo é a sessão principal (subagentes não acionam outros subagentes).
4. **Integração:** coordenador revisa diffs, resolve conflitos, roda o validador, faz commits coerentes (1 por etapa) no branch da sessão.
5. **Qualidade:** `qualidade-otimizacao` roda validador estático, importação, suíte completa, medições e CI; reporta falhas sem enfraquecer testes.
6. **Relatório + documentação:** atualizar `ESTADO_DO_PROJETO.md` (sistemas, problemas, histórico, próximas tarefas).
Tarefa **não** está concluída só porque arquivos foram criados: precisa de testes executados e resultados citados.

## 4. Relatório final (modelo)
- O que foi implementado · Agentes que participaram · Arquivos modificados · Testes e resultados (números reais) · Problemas encontrados · O que depende de teste físico · Commit e branch · Aprovações pendentes do dono.

## 5. Como o dono pede uma funcionalidade
Basta descrever o objetivo em linguagem natural ("quero um assalto com 3 ondas e um chefe"). Não é preciso escolher agentes. Útil informar: prioridade, o que NÃO mexer, e se há teste físico recente. Para só planejar, diga "planeje, não implemente".

## 6. Regras de colaboração
Sem sobrescrever trabalho alheio · sem dois agentes no mesmo arquivo · commits reversíveis · nada de serviços pagos/credenciais pessoais · assets só com licença registrada · idioma pt-BR · mudanças arquiteturais, exclusões e decisões irreversíveis só com aprovação.

## 7. Paralelismo, worktrees e integração
- O coordenador é **a sessão principal** (subagentes não acionam subagentes); ele é quem chama os especialistas.
- Antes de paralelizar, escreve um **contrato** (ids, nomes de recursos, sinais) para que donos diferentes trabalhem sem esperar uns pelos outros.
- Tarefas paralelas com `isolation: worktree`: cada agente trabalha em cópia própria; o coordenador **integra** trazendo as mudanças para o branch da sessão (`git merge`/`cherry-pick` do worktree), resolve conflitos, roda o validador e commita. O branch da sessão continua único; nenhum agente faz push.
- Só o coordenador faz commit/push. Agentes entregam: arquivos, resultados de testes e pendências.
- Todo agente, ao começar, lê `ESTADO_DO_PROJETO.md` e confere `git status`; se houver alterações não commitadas fora da sua tarefa, avisa em vez de sobrescrever.

## 8. Limitações conhecidas desta configuração
- Fase 02.4: os 6 agentes foram carregados e acionados pelo nome (`subagent_type`) — confirmado. Subagentes não acionam outros subagentes; o coordenador é a sessão principal.
- O limite de uso da API pode interromper agentes no meio: o trabalho fica salvo no worktree e o agente é retomado com SendMessage depois que o limite volta. Se o worktree tiver sido removido, o agente não pode ser retomado: acione um novo com o contexto.
- O ambiente é efêmero: Godot e Blender em `/tmp` precisam ser reinstalados quando o container for reciclado (comandos em `CLAUDE.md`).

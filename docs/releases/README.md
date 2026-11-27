# Versões de teste (GitHub Releases)

Cada bloco de desenvolvimento integrado **e** validado (suíte completa sem falhas) vira um pré-lançamento com o APK instalável, para o dono baixar pelo celular e comparar versões.

## Como publicar (coordenador)
1. Integrar as entregas do bloco no branch, rodar a suíte completa numa cópia limpa e confirmar 0 falhas.
2. Escrever as notas em `docs/releases/<tag>.md` (o que mudou, correções, o que testar no aparelho, o que ainda é provisório).
3. Commit + push; depois disparar o workflow "APK Android (debug)" (workflow_dispatch) no branch com a entrada `versao=<tag>` (o proxy do ambiente não aceita push de tags; o próprio workflow cria a tag no commit validado). Push de tag `nova-v*`, quando possível, também funciona.
4. O workflow `android-debug.yml` exporta e verifica o APK e o job `pre-lancamento` cria o Release **Pre-release** com `projeto-<tag>.apk` (ex.: `projeto-nova-v0.3.0-bloco2.apk`) e `SHA256SUMS.txt`. Releases anteriores nunca são apagados.

## Nome da tag
`nova-v<maior>.<menor>.<correção>-<etapa>` — ex.: `nova-v0.3.0-bloco2` (Fase 3 = 0.3.x).

## Segurança
Só o job `pre-lancamento` tem permissão de escrita (`contents: write`) e só roda em tag `nova-v*`. O APK é de depuração, assinado com o keystore de debug do CI (gerado no próprio CI, nunca versionado). Nenhuma chave de produção é usada.

## Publicados
| Tag | O que traz | Link |
|---|---|---|
| `nova-v0.3.0-bloco2` | HUD mobile, troca de arma, progressão | Releases do repositório |
| `nova-v0.3.1-entrada-assalto` | Tela de entrada animada e Assalto jogável | Releases do repositório |
| `nova-v0.3.2-lobby` | ENTRAR → lobby 3D Bastião Órion (menu intermediário removido) e protagonista v3 | https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-v0.3.2-lobby |
| `nova-v0.3.3-lobby-visual` | Acabamento visual do lobby e protagonista v3.1 | https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-v0.3.3-lobby-visual |

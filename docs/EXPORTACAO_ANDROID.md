# Exportação para Android

O projeto traz dois presets em `export_presets.cfg`: **Android Debug** (usado pelo CI) e **Android Release** (reservado; ainda sem assinatura de produção). Ambos usam o pacote `com.projetonova.game`, apenas `arm64-v8a`, sem Gradle, modo imersivo e borda a borda. A orientação vem de `project.godot` (`display/window/handheld/orientation=4`, paisagem por sensor).

> **Correção (etapa de exportação).** A versão anterior deste documento listava Build-Tools 35.0.1 e NDK 28.1.13356709, escritos de memória. As versões abaixo foram conferidas no código-fonte do Godot **4.7-stable** (`platform/android/java/app/config.gradle` e `platform/android/export/export_plugin.cpp`).

## O que o Godot 4.7 exige
| Item | Valor | Para quê |
|---|---|---|
| JDK | 17 (Temurin) | `apksigner`, `keytool` |
| Android SDK: `platform-tools` | qualquer atual | o editor valida a presença do `adb` |
| Android SDK: `build-tools` | **36.1.0** (o SDK-alvo é 36) | `apksigner`, `aapt2`, `zipalign` |
| Templates de exportação | `4.7.stable`, **mesma versão do editor** | `android_debug.apk` (APK sem Gradle) |
| Keystore de debug | gerado no CI | assinar o APK de teste |
| NDK 29.0.14206865, CMake, `compileSdk` 36, Kotlin | só em builds **com Gradle** | não usados: `gradle_build/use_gradle_build=false` |

`minSdk` 24 e `targetSdk` 36 vêm do template do Godot. Com Vulkan, o padrão recomendado é a API 29; aparelhos sem Vulkan usam o OpenGL (`rendering_device/fallback_to_opengl3=true`).

## Gerar o APK de debug pelo GitHub (sem computador)
O workflow `.github/workflows/android-debug.yml` ("APK Android (debug)") roda a cada push na branch do projeto (exceto mudanças só em documentação, testes ou ferramentas) e também manualmente: **Actions > APK Android (debug) > Run workflow**.

Ele instala o JDK 17, o Godot 4.7 e os templates (com checksum SHA-512 do release oficial), prepara um SDK mínimo em pasta isolada, gera o keystore de debug, importa o projeto, executa `godot --headless --export-debug "Android Debug"` e **verifica o APK**: integridade do zip, tamanho, pacote, versão, SDK mínimo/alvo, arquitetura (apenas `arm64-v8a`), orientação paisagem no manifesto (`userLandscape`), permissões, assinatura (`apksigner verify`) e alinhamento de 16 KB. Se qualquer item falhar, o job falha e nada é publicado.

O resultado é o artefato **`nova-android-debug`** (APK + `INSTALAR.txt` + `verificacao-apk.txt`), mantido por 30 dias. Os logs ficam em `logs-exportacao-android`.

## Instalar no celular
1. Abra a página da execução no GitHub (pelo navegador do celular, logado) e baixe o artefato `nova-android-debug`. Ele vem em um `.zip`.
2. No app **Arquivos**, abra o zip e extraia `projeto-nova-debug.apk`.
3. Toque no APK. Se o Android pedir, permita "Instalar apps desta fonte" para o app que você usou e volte.
4. Se o Play Protect avisar de um app não verificado, escolha "Instalar mesmo assim": é um build de teste próprio.
5. Abra o **Nova**. O jogo inicia na horizontal.

**Atualizar:** instale o APK novo por cima. O keystore de debug fica em um cache privado do repositório, então as assinaturas se mantêm entre builds. O cache do GitHub expira se ficar 7 dias sem uso; nesse caso a assinatura muda e o Android recusa a atualização: desinstale o jogo e instale de novo (o progresso salvo do teste se perde).

## Segurança
- Nenhuma chave, senha ou keystore entra no repositório (`.gitignore` bloqueia `*.keystore` e `*.jks`).
- A senha do keystore de debug é aleatória, gerada no CI, mascarada nos logs e guardada só no cache privado. Esse certificado serve apenas para testes e não identifica o jogo na Play Store.
- Não há assinatura de produção. Para publicar na Play Store será preciso um AAB assinado com uma chave própria (Gradle, `export_format=1`), fora do escopo desta etapa.

## O que a verificação automática NÃO prova
Que o jogo roda bem no aparelho. Desempenho, temperatura, conforto dos controles, multitoque físico, renderização real (Vulkan) e o ícone temático dependem de teste no celular.

## Avisos conhecidos
- `aapt2` avisa que `mipmap/themed_icon` aponta para `res/mipmap-anydpi-v26/themed_icon.xml`, que não existe. É o resumo de recursos do template do Godot quando não há ícone monocromático configurado (`launcher_icons/adaptive_monochrome_432x432` vazio). Não impede a instalação; confira o ícone no aparelho (com "ícones temáticos" ligados o Android pode exibir o ícone padrão).
- O Godot imprime `cannot connect to daemon at tcp:5037` ao procurar aparelhos USB (`adb`). É esperado no CI.
- Opções `apk_expansion/*` no `export_presets.cfg` são herança de versões antigas e são ignoradas pelo Godot 4.7.

## Pontos de atenção
- `min_sdk` e `target_sdk` estão no padrão do motor; revisar antes de publicar.
- O APK de debug serve para testes; Google Play exige AAB assinado.

## Artefatos publicados (Fase 02.1)

O workflow "APK Android (debug)" publica **arquivos diretos** (sem zip extra) com `actions/upload-artifact@v7` (`archive: false`):

| Arquivo | Conteúdo |
|---|---|
| `projeto-nova-debug.apk` | O APK de teste (assinatura de debug) |
| `projeto-nova-fase02-1-apk.zip` | O APK + `INSTALAR.txt` (instruções) + `verificacao-apk.txt` |
| `projeto-nova-fase02-1-projeto-completo.zip` | Todo o projeto versionado (sem `.git`, caches nem credenciais) |

A verificação do APK agora também exige os sons de combate e a permissão `VIBRATE` (vibração de tiro/dano) dentro do pacote.

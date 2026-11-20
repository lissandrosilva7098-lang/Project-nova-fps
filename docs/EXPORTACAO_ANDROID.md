# Exportação para Android

O projeto traz dois presets em `export_presets.cfg`: **Android Debug** e **Android Release** (pacote `com.projetonova.game`, apenas arm64-v8a, modo imersivo e borda a borda).

## Requisitos (Godot 4.7)
- Godot 4.7 e **templates de exportação da mesma versão**.
- JDK 17.
- Android SDK Platform 35, Build-Tools 35.0.1, Platform-Tools 35 ou superior, Command-line Tools, NDK 28.1.13356709.
- Keystore de debug (o Godot pode gerar) e uma keystore própria para release.

## Etapas
1. Configurar caminhos do SDK/JDK em Editor > Configurações do Editor > Exportação > Android.
2. Projeto > Exportar > escolher o preset > Exportar projeto.
3. Para release: gerar a keystore, preencher usuário/senha **apenas no editor ou em variáveis de ambiente**. O `export_presets.cfg` do projeto não guarda senhas e o `.gitignore` bloqueia keystores.

## Ambiente só com celular
O Godot e o SDK do Android **não rodam no Android**, então a exportação precisa de um ambiente remoto. Opções, sem exigir computador do usuário:
- **CI no GitHub** (recomendado): um workflow baixa o Godot e os templates, instala o SDK e gera o APK/AAB como artefato para baixar no celular. Está listado como pendência no `ROADMAP.md`; nenhum workflow foi criado na Fase 01.
- Ambiente remoto de desenvolvimento (VM/contêiner) com o Godot em modo sem tela.
- Se nenhuma opção estiver disponível, a exportação é a única etapa que exigiria um computador; será avisado antes.

## Pontos de atenção
- O APK de debug serve para testes; Google Play exige AAB assinado (`export_format=1` com build Gradle).
- `min_sdk` e `target_sdk` estão no padrão do motor; revisar antes de publicar.

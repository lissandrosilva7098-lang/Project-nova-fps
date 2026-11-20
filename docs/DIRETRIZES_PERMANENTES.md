# Diretrizes permanentes do Projeto NOVA

Estas diretrizes valem para todas as fases. Foram registradas durante a recuperação da Fase 01 e **ainda não foram implementadas**: nada foi baixado e nenhuma funcionalidade foi criada por causa delas. Elas orientam o planejamento das próximas etapas.

## 1. Uso de recursos gratuitos externos (a partir da Fase 02 ou posterior)

O desenvolvimento futuro está autorizado a pesquisar, selecionar, baixar e integrar recursos gratuitos da internet para complementar a qualidade do jogo.

Categorias previstas:

- Modelos 3D de personagens, inimigos, chefes, armas e cenários.
- Animações e movimentos.
- Texturas, materiais e efeitos visuais.
- Efeitos sonoros, músicas e sons ambientais.
- Ícones, elementos gráficos e interfaces.

### Regras

1. Priorizar recursos gratuitos de alta qualidade e compatíveis com Godot 4.
2. Verificar a licença de cada recurso. Preferir CC0, domínio público ou licenças que permitam uso comercial.
3. Nunca usar recursos piratas, extraídos de jogos comerciais ou que violem direitos autorais.
4. Registrar origem, endereço (URL) e licença de cada recurso em `ASSET_CREDITS.md`, na raiz do projeto.
5. Verificar a compatibilidade e otimizar os recursos para Android (polígonos, texturas, compressão ETC2/ASTC, LOD).
6. Preservar a identidade visual original do NOVA. Não copiar personagens, armas, cenários ou elementos protegidos de Destiny ou de outros jogos.
7. Não substituir sistemas funcionais por recursos externos sem necessidade.
8. Se não houver recurso adequado, usar uma solução provisória (placeholder) e seguir com o desenvolvimento.

### Como isso se encaixa na arquitetura atual

- O módulo `assets/` já separa os recursos por tipo. Recursos externos entram ali, nunca dentro dos módulos de código.
- O jogo é orientado a dados: armas, inimigos e habilidades são definições `.tres` (`GameDefinition`) que apontam para os recursos. Trocar um placeholder por um recurso final significa trocar a referência na definição, sem mexer em código.
- Pacotes importados devem seguir a convenção de nomes do projeto e manter o arquivo de licença original ao lado do recurso.

### Checklist por recurso (para a futura etapa de integração)

- [ ] Licença confirmada na página oficial do recurso, com a URL anotada.
- [ ] Entrada adicionada em `ASSET_CREDITS.md` (nome, autor, URL, licença, data, onde é usado).
- [ ] Formato compatível com Godot 4 (glTF/GLB, PNG/WebP, OGG/WAV).
- [ ] Custo mobile avaliado (triângulos, tamanho de textura, número de materiais, tamanho em disco).
- [ ] Referenciado por uma definição de dados ou cena, sem sobrescrever sistema funcional.
- [ ] Validador do projeto executado depois da integração.

## 2. Restrição do ambiente de desenvolvimento

O responsável pelo projeto trabalha principalmente por um smartphone Android (RedMagic 11 Pro Plus). Portanto:

- Não depender de instalações ou operações que exijam um computador Windows, macOS ou Linux nas mãos do usuário.
- Preferir ferramentas e processos acessíveis pelo Android ou executados em ambientes remotos de desenvolvimento.
- Baixar, organizar e integrar assets diretamente no ambiente de desenvolvimento sempre que possível.
- Não exigir que o usuário abra o Blender ou outros programas desktop. Conversões e otimizações de assets devem ser feitas por scripts no ambiente remoto.
- Qualquer etapa que realmente exija um computador deve ser explicada antes de ser pedida.

Objetivo: todo o desenvolvimento e gerenciamento do projeto deve poder ser feito pelo celular, usando ambientes remotos quando necessário.

## 3. Estado atual

| Item | Estado |
|---|---|
| Diretriz registrada na documentação | Sim (este arquivo) |
| Recursos externos baixados | Nenhum |
| Arquivos existentes alterados por causa da diretriz | Nenhum |
| `ASSET_CREDITS.md` | Criado vazio, como modelo para uso futuro |

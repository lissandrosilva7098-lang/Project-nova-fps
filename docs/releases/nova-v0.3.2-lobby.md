# NOVA 0.3.2 — entrada direta no lobby 3D e protagonista com rosto (versão de teste)

## Novidades
- **ENTRAR leva direto ao lobby 3D "Bastião Órion"**, sem o menu Continuar/Novo Jogo/Configurações (o menu foi removido do jogo). Transição de carregamento suave; travelling de chegada (~5 s, qualquer botão pula); depois você anda pela praça em 3ª pessoa (armas desligadas no lobby).
- **Progresso:** com save, carrega sozinho; na primeira vez, cria o progresso. O save existente nunca é apagado nesse caminho; save ilegível fica intacto e o jogo avisa.
- **Menu do lobby** (botão ☰, Esc/B/voltar do Android): Continuar, Atividades, Configurações, Informações + "Copiar diagnóstico", **Novo jogo com confirmação dupla** (foco começa em Cancelar), Sair do jogo.
- **NPCs:** Estrategista Iara Vex (Atividades → "Assalto: Núcleo de Zênite"), Intendente Brann-7 (Arsenal), Arquivista Oren Sael (Habilidades), com marcadores e distância.
- **Interface do lobby:** perfil com nível/XP, missão principal, moedas, botão ATIVIDADES e barra Personagem · Arsenal · Inventário · Habilidades · Mapa (painéis com seus dados reais; equipar/comparar vem depois).
- **Assalto:** "Voltar ao Bastião Órion" na pausa; ao concluir, volta sozinho ao lobby após 10 s.
- **Protagonista v3** (sua ref. 4): rosto humano à mostra com cabelo e barba (base humana MakeHuman, CC0), armadura em camadas, ombreiras vermelhas, cinto com bolsas, capuz e capa com barra vermelha rasgada; animações mais naturais (peso, respiração, passada calcanhar→ponta) e nova pose parada `idle_lobby`.

## O que testar no RedMagic
1. Abrir o jogo → ENTRAR → lobby: tempo de carregamento, nenhuma tela preta.
2. Andar no lobby com toque, controle Machenike e mouse/teclado; abrir/fechar o menu com o voltar do Android e com o B.
3. Configurações e Novo jogo (cancele na primeira vez para conferir que nada é apagado).
4. FPS no lobby (F10) e a aparência do protagonista (capa e cabelo usam transparência — confirmar se aparecem certos no aparelho).

## Ainda provisório
Visual do lobby abaixo dos conceitos (acabamento em produção); NPCs com modelos provisórios; protagonista ainda distante da ilustração (pele, cabelo, armadura mais detalhada — refinamento v3.1 em produção); dedos dos braços em 1ª pessoa simples; painéis completos do hub e bloco 4 (disparo contínuo, mira contextual, troca no Y) virão depois.

## Testes
Suíte completa: 383 testes, 0 falhas, 4415 verificações, sem erros do motor; validador estático 0 erros. Validado em computador; não testado no aparelho.

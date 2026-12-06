# NOVA 0.3.24 — fidelidade e correções do teste Android

## Causas e mudanças

| Problema | Causa e correção |
| --- | --- |
| Mouse não gira a câmera com HUD de toque visível | `InputService` condicionava a mira à visibilidade dos controles de toque. A HUD e o esquema de entrada agora são independentes. A ponte Android coleta movimento físico em gameplay, inclusive sem evento duplicado do motor, prioriza uma única fonte e normaliza o relativo quando só a medida do viewport é entregue. A soltura atrasada de um toque não rouba o modo do mouse. |
| Triângulo preto no antebraço em primeira pessoa | LODs automáticos da malha skinned do traje continham arestas de cerca de 0,67 m, contra 0,167 m na malha original. Braços FPS mantêm a topologia original; a mão de apoio usa pose rotacional com limites. A regressão usa a Vésper e disparos repetidos. |
| Estruturas interrompidas no Bastião | O tabuleiro suspenso terminava antes dos pavilhões. Os novos corredores técnicos, pilares, bases e escoras conectam tabuleiro, galerias e casco. O anel externo do Farol apoia em uma subestrutura radial presa ao casco central. Guarda-corpos, navegação jogável e passarela de Síntese foram preservados. O corredor superior é infraestrutura, não um novo caminho transitável. |
| Figurantes sem serviço | Seis personagens puramente decorativos saíram da cena. Iara Vex, Brann-7 e Oren Sael mantêm seus pontos de interação e funções. Árvores botânicas substituem as coníferas geométricas dos vasos. |
| Nave com aparência de pedra e viagem com tela de carregamento | O casco compartilha um shader de liga e pintura entre nave estacionada, em viagem e tráfego do Órion. A sequência tem decolagem, órbita e chegada. O destino é solicitado em paralelo e a transição de viagem fica até a cena de destino assumir; o painel genérico não aparece no trajeto nem na volta. Não significa zero tempo de leitura do dispositivo. |
| HUD pesada e botão Mapa sobre a ação | Removidos fundos de vida/super, arma e perfil; mantidos valores, barras, ícones e contornos. Mapa saiu da HUD. Na Terra, fica em Pausa → Mapa ou M; no Órion, no menu e em M. |
| Cenário indistinto a distância | Na Terra, chão e rocha usam mapas de detalhe; há dois planos de montanhas, maior alcance da visão, iluminação atmosférica menos opaca, vegetação rasteira em três LODs e floresta em células. O piso da estrada acompanha o relevo com tesselação mais fina. |
| Armamento sem detalhe de superfície | Vésper, Lúmen, Meridian, Caldera e Relay usam cor, normal e rugosidade 2K em Texturas Ultra HD. O perfil leve mantém os mapas menores e os modelos continuam com suas tintas e emissivos. Veja [créditos Aurora](../../assets/materials/refinamento_aurora/ATTRIBUTION.md) e [créditos Terra](../../assets/earth/ATTRIBUTION.md). |

## Verificação em aparelho

1. No RedMagic, conecte o mouse/teclado como normalmente usa e mova a mira sem esconder a HUD de toque. Teste giros longos sem parar na borda e confirme que o cursor reaparece no menu. Se não funcionar, abra **Configurações → Depuração → Diagnóstico de entrada** (ou F9) e copie o relatório com o mouse conectado.
2. Em primeira pessoa, equipe a Vésper, mire, dispare, recarregue e troque de arma. Confira o punho de apoio nas transições.
3. Examine a galeria lateral e o Farol, atravesse a passarela jogável até a Síntese e use um dos três vendedores.
4. Confirme Terra no console do Hangar Oeste. A animação deve terminar no ponto de pouso, sem mostrar a tela genérica. O retorno continua pelo console da Terra; a navegação existente permanece funcional.
5. Abra o mapa pelo menu de pausa na Terra (Start no controle, Voltar do Android ou M no teclado). Compare os presets Alto e Ultra no mesmo ponto, com atenção a fps sustentado e aquecimento. F10 alterna o painel de desempenho com teclado.

As capturas por software e a validação headless não substituem medições do RedMagic, nem verificam a conexão física USB/Bluetooth ou DeskPad.

## Entrega

[Release](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/tag/nova-android-b2e5e00ba9aa) · [APK](https://github.com/lissandrosilva7098-lang/Project-nova-fps/releases/download/nova-android-b2e5e00ba9aa/projeto-nova-debug.apk) · [Validação Godot](https://github.com/lissandrosilva7098-lang/Project-nova-fps/actions/runs/47616891934) · [Exportação Android](https://github.com/lissandrosilva7098-lang/Project-nova-fps/actions/runs/47616926965)

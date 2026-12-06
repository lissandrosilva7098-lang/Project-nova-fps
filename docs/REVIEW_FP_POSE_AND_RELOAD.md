# Revisão de primeira pessoa: enquadramento e recarga

Este passe é visual. Não altera a câmera do mundo, o eixo da mira, o dano ou
o tempo da recarga. Os renders de referência não acompanham o repositório.

- Repouso: enquadramento usa a arma e a mão como um conjunto próximo da
  câmera. A corrida oscila em torno da mesma pose; a mira tem ancoragem própria.
- Luvas: volume central da palma refeito na malha do Blender, com pesos
  mais estáveis nas dobras e transição de tecido contínua no punho.
  Na Lúmen, mantém-se o contato das duas mãos com o equipamento real.
- Recarga: o ponto de origem do braço interpola para o espaço da câmera
  (tronco), em vez de acompanhar a inclinação toda da arma. A mão segue
  o carregador, sai por baixo no descarte e volta para reinseri-lo.
- HUD: o layout adiado não trabalha sobre uma cena já removida.

A validação local no Godot cobre a câmera, a moldura em diferentes FOVs,
o volume das luvas, a pegada e a trajetória da recarga real do rifle.
A prévia usa a Arena Zênite, com recarga, corrida e mira registradas sem
trocar o céu. Não houve verificação no RedMagic nem lançamento de APK.

# NOVA — Pegada e recarga da Challenger

Base: `f1620e86bf2fae688b0779b1fb899d7549eb5402`.
Este ajuste funciona no rig de primeira pessoa; não substitui o modelo, materiais, câmera, FOV, munição ou tempos aprovados.

- Polegar dominante segue a face externa da carcaça; as duas falanges foram ajustadas contra o modelo real.
- Indicador de apoio contorna a lateral do guarda-mão. O polegar esquerdo se aproxima da superfície sem cruzar a peça.
- Entrada e retorno da recarga unem a pose ao repouso. Na passagem sem carregador, a palma segue um corredor à esquerda da arma, em vez de perseguir a peça invisível ou voltar para dentro da câmera. O alcance do ombro fica contínuo e a caixa de renderização abrange a manga animada.
- A regressão percorre do disparo à recarga completa, mede o deslocamento de ombro/cotovelo/pulso, testa o lado externo da malha e confirma a mesma munição. A validação local não substitui teste físico no RedMagic.

## Reproduzir
```sh
godot --headless --fixed-fps 60 --script res://tests/test_runner.gd -- --only=test_fps_arms
godot --headless --fixed-fps 60 --script res://tests/test_runner.gd -- --only=test_fps_ready_framing
```

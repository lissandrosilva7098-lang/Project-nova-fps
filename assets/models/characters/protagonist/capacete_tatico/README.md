# Capacete tático do protagonista

Modelo modular gerado por `tools/blender/build_protagonist_helmet_tatico.py`
(Blender 4.2.9 LTS, Cycles para os renders). Referência: roupa tática preta
enviada pelo dono em 2026-12-07. Qualidade/detalhe acima de leveza, a pedido
do dono.

- Dimensões externas medidas: **23,2 × 31,0 × 27,8 cm** (largura × altura ×
  profundidade), incluindo módulos laterais e vedação do pescoço.
- Cabeça adulta de referência: ~15,5 × 24 × 20 cm, com folga interna.
- Triângulos: **13.752**. Materiais PBR: preto fosco, grafite, metal escuro,
  visor escuro, emblema e borracha (sem texturas externas).
- Origem no centro do capacete, na altura dos olhos; frente em -Z no glTF.
  Para anexar ao osso `head`, posicionar a origem na altura dos olhos do
  personagem e ajustar o deslocamento fino no encaixe definitivo.
- Componentes nomeados: estrutura principal, visor, mandíbula, barra frontal,
  placa da testa, crista superior, módulos laterais, placas de bochecha,
  placas da nuca, respiros, emblemas triangulares e aro inferior.
- Importação testada no Godot 4.7 (GLTFDocument) sem erros.
- Limitação: os binários (.blend/.glb/renders) não sobem pelo conector do
  GitHub (somente UTF-8); regenerar com o script ou usar o pacote entregue.

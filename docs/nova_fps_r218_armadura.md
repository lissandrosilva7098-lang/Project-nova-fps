# NOVA FPS · R218 — armadura em primeira pessoa

Base preservada: `3179ca9b67ac4cf89b667059696a8072ecafff3d` (R217).
A comparação usou a prancha e os dois vídeos R217 disponíveis. O pedido atual
não trazia novos anexos acessíveis. Nas imagens laterais da R217, o antebraço
se lia como uma única manga escura e a junção da luva deixava uma faixa de pele
que se alargava em flexão. A ponta afastada da manga é o limite do recorte
do viewmodel; não representa um braço de terceira pessoa.

## Malhas e materiais

- `characters/fps/r218_armor_data.gd`: duas superfícies com 1.716 triângulos no
  total. Placas centrais e laterais chanfadas dos antebraços, aros segmentados
  no lado da manga do punho, reforços dorsais das mãos e placas adicionais nas
  falanges proximais do médio, anelar e mínimo. O indicador e o polegar não
  ganharam espessura para proteger o espaço de contato.
- `characters/fps/r218_armor.gd`: instancia a malha uma vez e compartilha a
  geometria entre instâncias. Acabamentos PBR grafite acetinado e metal de
  chanfro sobre o tecido e o couro existentes; microvariação procedural,
  sem novas texturas de imagem, emissivos ou modelos de terceiros.
- `tools/assets/r218/{read_bind,build_armor}.py`: fonte editável da modelagem
  paramétrica e ajuste de superfícies à malha oficial. Para reproduzir:
  `python tools/assets/r218/build_armor.py` com NumPy e SciPy.
- O GLB original é idêntico byte a byte. Silhueta anatômica, dedos, pesos de
  tecido, materiais originais, 28 juntas, poses e rig de contato não foram
  substituídos. As peças novas recebem peso rígido em 10 ossos existentes.
  Dois novos submeshes (~0,7% dos triângulos do viewmodel original);
  não foi adicionada lógica de IK ou física por quadro.

## Integração e validação

A única mudança no controlador é conectar a armadura ao viewmodel R217.
Perfis Challenger/Vésper/Point, câmera, trilhas de animação, disparo,
recarga, troca e fallback das demais armas permanecem inalterados.
`tools/qa_r218_weapon_profiles.gd` verifica a armadura e a regressão
de animações e empunhaduras na Arena Zênite:

```sh
godot --headless --path . --fixed-fps 60 --script res://tools/qa_r218_weapon_profiles.gd -- /tmp/nova-r218-qa --armor
```

O ensaio é de poses/estados e montagem. Não equivale a um teste de contato
submilimétrico ou colisão de toda a superfície. A pele do punho fica visível
como antes; o recorte da manga fora da câmera FPS não foi reconstruído.
A composição foi avaliada em desktop. Não há medição de frame time nem de
temperatura no RedMagic 11 Pro+.

A CI usa Godot 4.7.2, valida a integridade da luva original e o viewmodel
das três armas antes de exportar. A prévia ARM64 tem ID de pacote separado
(`com.projetonova.fpsr218test`) e só é publicada após a verificação do APK.

# Fotografias de armas do Farol e de Brann-7

As sete imagens dos balcões são renders das próprias malhas do NOVA, no mesmo acabamento Ultra do jogo. A câmera de estúdio enquadra a arma inteira, com luz neutra, e o fundo tem alfa real. São texturas WebP **sem perdas**, com 1024 × 576 px; a interface só carrega a arma selecionada. Não há SubViewport, câmera de inspeção nem shader de holograma nos balcões. O catálogo do Arsenal e o HUD continuam com suas próprias imagens e prévias.

## Regeneração

Com o projeto já importado em Godot 4.7, Blender com Cycles e Python com Pillow:

```sh
godot --headless --path . --script res://tools/ui/export_weapon_icon_models.gd -- /tmp/nova-balcao-modelos --counter
blender -b --python-exit-code 1 -P tools/blender/build_counter_weapon_renders.py -- /tmp/nova-balcao-modelos /tmp/nova-balcao-renders
python - <<'PY'
from pathlib import Path
from PIL import Image

for source in Path("/tmp/nova-balcao-renders").glob("*.png"):
    image = Image.open(source).convert("RGBA")
    image.save(Path("assets/ui/armament") / (source.stem + ".webp"), lossless=True, method=6)
PY
```

Novos itens vendidos ou sintetizáveis precisam de uma foto com o ID de `WeaponDefinition`. Os testes de balcão conferem a cobertura das ofertas e receitas reais, o canal alfa e as margens das imagens. O texto “Imagem de catálogo indisponível” evita mostrar outra arma quando um futuro item não tiver render próprio.


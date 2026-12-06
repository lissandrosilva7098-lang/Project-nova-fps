# Capacete NOVA · oficina Blender
Malha original criada para este projeto a partir das referências fornecidas, sem extrair pixels, modelos ou materiais delas. Placas separadas em cerâmica e titânio, casco carvão, canal rebaixado com lente/emitente/difusor azul, suportes do maxilar, parafusos e canais de ventilação.
 
Reprodução (Blender 4.3.2 ou posterior):
```
blender -b --python-exit-code 1 -P tools/blender/build_nova_helmet.py -- --out /tmp/nova-helmet --source . --render
```
O GLB é estático, com o capacete no repouso do protagonista: X transversal, Y vertical, frente −Z. 2.604 triângulos, 10 superfícies nomeadas, nenhum mapa binário novo. Dimensões Godot 4.7: 0,244 × 0,324 × 0,316 m; Y=1,544 a 1,868. A integração usa exclusivamente o osso existente `head` e preserva `CombatHelmet` como opção, em vez de substituir a cabeça e o cabelo.
 
Os seis materiais foscos em `game_materials/` reutilizam os normal/ORM originais de `assets/textures/protagonist`; os materiais da lente e indicadores mantêm os valores emissivos do GLB. O arquivo Blender inclui o set de fotografia e as seis imagens PBR existentes empacotadas, sem criar uma dependência de download. A escala, materiais e integridade do GLB foram testadas em Godot 4.7; validar troca do capacete e iluminação na cena completa depois da integração.

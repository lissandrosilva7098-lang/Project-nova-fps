# Mobilidade e Granada Iônica

**Pulo duplo:** pule e toque mais uma vez no ar. Segurar não ativa o reforço. Um toque extra gera um empurrão curto na direção do movimento, sem sustentar voo. O primeiro salto continua com o mesmo alcance; aterrissar de verdade libera outro ciclo. Cair de uma beirada, reaparecer no ar ou já ter gastado o reforço não permite pular no ar de novo.

A base .29 não tem uma classe Titã jogável nem um controlador de salto por classe, só referências antigas de design. A mobilidade genérica não remove uma regra de classe ativa e mantém os atributos já usados no deslocamento. Uma classe futura pode escolher outro comportamento próprio em cima do componente simples.

**Granada Iônica:** controle no D-pad ↓, teclado G e botão na HUD de toque em combate. É um orbe de energia fictícia: faz um arco curto na direção da mira, pode refletir em paredes e, ao se firmar, anuncia a área com um anel antes de emitir um único pulso. Cobertura sólida evita dano e a área só afeta inimigos. A recarga independente dura 8 segundos; o Véu não é consumido. O tempo aparece no botão por toque ou no indicador compacto com teclado/controle. No Bastião, sem combate, não há arremesso.

Verificações locais reproduzem aterrissagem, tentativa de terceiro pulo, direção, recarga, aviso, oclusão e dano único. Teste no RedMagic deve conferir o alcance visual do anel, o conforto do novo botão e a sensação do impulso.

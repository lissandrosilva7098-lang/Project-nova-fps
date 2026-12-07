# NOVA · passe de modelagem do arsenal

O catálogo atual tem **nove armas jogáveis** e **um protótipo de inspeção**.
Este passe preserva as definições de combate, a identidade de cada arma e as
referências de encaixe que o controlador já usa para mãos, mira e recarga.
Os modelos continuam compartilhados com Arsenal, Intendente, Síntese e loot;
os pictogramas do HUD são capturas transparentes das cenas 3D correspondentes.

- **Vórtice Nêmesis**: carenagens cerâmicas abauladas, reentrâncias oblíquas e
  apoio traseiro em camadas. Núcleo violeta, visor, mãos e carregador permanecem.
- **Relé A3, Pulso Zéfiro e Vésper S9**: silhuetas separadas, novas superfícies
  externas e acabamento de cada célula, mantendo a família visual Aurora.
- **Lúmen P4**: forma mais afunilada na parte superior e detalhes esculpidos no
  corpo e no carregador. **Meridiano R7** e **Caldeira M6** mantêm os perfis de
  precisão e de arma pesada, respectivamente, com novos painéis e acabamento.
- **Katana Carmesim e Adaga Íon Vestígio**: aço e polímero/couro com leituras
  distintas na Katana; geometria cerâmica e recortes de energia na adaga.
- **Glaive Eclipse**: passe de acabamento na peça de coleção, sem liberá-la
  como arma jogável ou adicioná-la ao inventário.

## Regerar ícones

Importe as malhas no Godot. Depois, com um renderizador gráfico (não
`--headless`), execute `godot --path . --script res://tools/ui/capture_weapon_catalog.gd
-- <saida>`. Os arquivos `proof_*.png` são provas em resolução dupla, e os
`weapon_*.png` são os ícones jogáveis, recortados num quadro de 448×252 com
fundo transparente. Reimporte os ícones quando copiar para `assets/ui/icons`.
O valor de qualidade gráfica da captura pertence a um diretório de dados
temporário; não use um perfil de jogador ao gerar provas.

Os testes locais verificam as malhas, o comportamento de recarga, a mira e
o encaixe existentes. A confirmação de desempenho no RedMagic ainda requer
instalar e medir no aparelho.

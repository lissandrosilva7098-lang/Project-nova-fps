# Vistas das atividades

Os WebP são capturas dos cenários do próprio NOVA, sem HUD; não incluem imagens da referência externa. O panorama compartilhado é a vista já usada no horizonte da Estação Limiar, em assets/thirdparty/orion/horizon/orion_terra_observatorio.jpg. As fontes dos cenários permanecem em ASSET_CREDITS.md.

O painel procura primeiro <id_da_missão>.webp, depois <id_da_cena>.webp. Missões da Terra no mesmo mapa têm fotos próprias dos seus locais; as duas operações internas da Estação Aurora usam uma vista comum da instalação. Se uma atividade futura ainda não tiver uma foto, o painel não carrega uma cena nem usa a foto de um local incorreto.

Para adicionar imagens: renderize o local real sem a HUD, use 16:9, mantenha o assunto no centro (a interface recorta as bordas) e salve em WebP.

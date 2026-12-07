extends RefCounted
## Pano de tela cheia montado atrás dos controles; carrega só a imagem desta tela.
## Usa capturas já embaladas pelo catálogo de atividades, sem ampliar o APK.

const _GALLERY := "res://assets/ui/activities/"
const _ART := {
	&"lobby": "estacao_aurora",
	&"pause": "earth_patrol_clear",
	&"settings": "apollo_refit",
	&"character": "campaign_support_deck",
	&"arsenal": "megakit_grid",
	&"inventory": "apollo_archive_full",
	&"abilities": "assault_helix_blackout",
	&"map": "terra_biodome_lucerna",
	&"info": "quarantine_archive",
	&"weapon_synthesis": "varzea_collector",
	&"weapon_vendor": "apollo_meridian",
	&"navigation": "assault_orbital_relay",
	&"earth_atlas": "earth_patrol_defense",
	&"hud_layout": "earth_campaign_broken_signal",
}


static func mount(host: Control, screen: StringName, darkness: float = 0.61) -> void:
	if not _ART.has(screen) or host.has_node(^"MenuBackdrop"):
		return
	var path := _GALLERY + str(_ART[screen]) + ".webp"
	if not ResourceLoader.exists(path, "Texture2D"):
		return
	var picture := TextureRect.new()
	picture.name = "MenuBackdrop"
	picture.texture = load(path) as Texture2D
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(picture)
	host.move_child(picture, 0)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scrim := ColorRect.new()
	scrim.name = "Contrast"
	scrim.color = Color(0.008, 0.013, 0.022, darkness)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.add_child(scrim)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

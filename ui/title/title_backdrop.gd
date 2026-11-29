class_name TitleBackdrop
extends ColorRect
## Fundo animado da tela de entrada (e, desfocado, do menu principal).
##
## Desenha a arte da ref. 1 numa passada só (`title_backdrop.gdshader`),
## preenchendo a tela inteira em qualquer proporção SEM distorcer: a imagem é
## escalada pelo maior fator e cortada no outro eixo. A câmera faz um
## "Ken Burns" lento (zoom/deslocamento) e uma paralaxe sutil pela máscara de
## profundidade. `src_to_screen()` converte um ponto da referência (1672x941)
## para a tela, para que sprites (naves, brilho do sol) acompanhem a câmera.

const BACKGROUND := preload("res://assets/ui/title/title_bg.png")
const BACKGROUND_BLUR := preload("res://assets/ui/title/title_bg_blur.png")
const MASKS := preload("res://assets/ui/title/title_masks.png")
const SPARKLE := preload("res://assets/ui/title/title_sparkle.png")
const NOISE := preload("res://assets/ui/title/title_noise.png")
const SHADER := preload("res://ui/title/title_backdrop.gdshader")

## Zoom mínimo: deixa folga para o deslocamento e a paralaxe sem mostrar a borda.
const BASE_ZOOM := 1.03
const KEN_BURNS_ZOOM := 0.03
const KEN_BURNS_ZOOM_PERIOD := 48.0
const PAN_AMPLITUDE := Vector2(0.008, 0.004)
const PAN_PERIOD := Vector2(62.0, 47.0)
const PARALLAX_AMPLITUDE := Vector2(0.005, 0.002)
const PARALLAX_PERIOD := Vector2(23.0, 31.0)
const DEPTH_ZOOM := 0.02

## Versão do menu: fundo desfocado, escurecido e com menos efeitos.
@export var menu_mode: bool = false
## Zoom extra da abertura (a tela de entrada anima de ~1,12 até 0).
@export var intro_zoom: float = 0.0
## Multiplicador geral de brilho (0 = preto; usado nos fades).
@export var exposure: float = 1.0:
	set(value):
		exposure = value
		if _material != null:
			_material.set_shader_parameter(&"exposure", value)

var _material: ShaderMaterial = null
var _time: float = 0.0
var _zoom: float = BASE_ZOOM
var _pan: Vector2 = Vector2.ZERO
var _parallax: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = Color.BLACK
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter(&"background", BACKGROUND_BLUR if menu_mode else BACKGROUND)
	_material.set_shader_parameter(&"masks", MASKS)
	_material.set_shader_parameter(&"sparkle", SPARKLE)
	_material.set_shader_parameter(&"noise_tex", NOISE)
	_material.set_shader_parameter(&"depth_zoom", DEPTH_ZOOM)
	if menu_mode:
		_material.set_shader_parameter(&"cloth_wave", 0.0)
		_material.set_shader_parameter(&"cloud_flow", 0.6)
		_material.set_shader_parameter(&"star_twinkle", 0.6)
		_material.set_shader_parameter(&"dim", 0.28)
		_material.set_shader_parameter(&"desaturate", 0.18)
		_material.set_shader_parameter(&"vignette", 0.45)
		_material.set_shader_parameter(&"tint", Color(0.86, 0.92, 1.05))
	material = _material
	exposure = exposure
	resized.connect(_update_cover)
	_update_cover()
	_update_camera(0.0)


func _process(delta: float) -> void:
	_update_camera(delta)


## Material do fundo (para os testes e para ajustar efeitos).
func get_backdrop_material() -> ShaderMaterial:
	return _material


## Escala uniforme da arte na tela (pixels de tela por pixel da referência),
## sem o zoom da câmera.
func get_cover_scale() -> float:
	var view := size
	if view.x <= 0.0 or view.y <= 0.0:
		return 1.0
	return maxf(view.x / TitleLayout.SOURCE_SIZE.x, view.y / TitleLayout.SOURCE_SIZE.y)


## Retângulo (em coordenadas deste nó) ocupado pela arte inteira sem o zoom da
## câmera; sempre cobre a tela e tem a proporção da referência.
func get_cover_rect() -> Rect2:
	var art_size := TitleLayout.SOURCE_SIZE * get_cover_scale()
	return Rect2((size - art_size) * 0.5, art_size)


## Ponto da referência -> tela, sem a câmera (para UI ancorada na composição).
func src_to_screen_static(point: Vector2) -> Vector2:
	var rect := get_cover_rect()
	return rect.position + point * get_cover_scale()


## Ponto da referência -> tela, com a câmera e a paralaxe na profundidade dada
## (inverso exato do mapeamento do shader).
func src_to_screen(point: Vector2, depth: float) -> Vector2:
	var rect := get_cover_rect()
	var uv := point / TitleLayout.SOURCE_SIZE
	var focus := Vector2(0.5, 0.5)
	var z := _effective_zoom() * (1.0 + depth * DEPTH_ZOOM)
	var v := focus + (uv - _pan - _parallax * depth - focus) * z
	return rect.position + v * rect.size


## Escala de um sprite na profundidade dada (pixels de tela por pixel da ref.).
func scale_at_depth(depth: float) -> float:
	return get_cover_scale() * _effective_zoom() * (1.0 + depth * DEPTH_ZOOM)


func _effective_zoom() -> float:
	return _zoom + intro_zoom


func _update_cover() -> void:
	if _material == null:
		return
	var rect := get_cover_rect()
	var visible_fraction := Vector2(
		size.x / rect.size.x if rect.size.x > 0.0 else 1.0,
		size.y / rect.size.y if rect.size.y > 0.0 else 1.0)
	_material.set_shader_parameter(&"cover_scale", visible_fraction)


func _update_camera(delta: float) -> void:
	_time += delta
	var breathe := 0.5 - 0.5 * cos(_time * TAU / KEN_BURNS_ZOOM_PERIOD)
	_zoom = BASE_ZOOM + KEN_BURNS_ZOOM * breathe
	_pan = Vector2(sin(_time * TAU / PAN_PERIOD.x) * PAN_AMPLITUDE.x,
		sin(_time * TAU / PAN_PERIOD.y) * PAN_AMPLITUDE.y)
	_parallax = Vector2(sin(_time * TAU / PARALLAX_PERIOD.x) * PARALLAX_AMPLITUDE.x,
		cos(_time * TAU / PARALLAX_PERIOD.y) * PARALLAX_AMPLITUDE.y)
	if menu_mode:
		_pan *= 0.6
		_parallax *= 0.5
	if _material == null:
		return
	_material.set_shader_parameter(&"anim_time", _time)
	_material.set_shader_parameter(&"zoom", _effective_zoom())
	_material.set_shader_parameter(&"pan", _pan)
	_material.set_shader_parameter(&"parallax", _parallax)

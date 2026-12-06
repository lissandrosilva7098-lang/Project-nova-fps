extends Node
## Peça decorativa sem colisão: recua o módulo superior no mesmo evento do
## clarão, sem mover Grip, SightAnchor, Muzzle ou a lógica de disparo.

@export var visual_travel := 0.013
var _slide: Node3D
var _rest := Vector3.ZERO
var _motion: Tween


func _ready() -> void:
	_slide = get_parent().get_node("Core/Slide") as Node3D
	_rest = _slide.position
	_bind.call_deferred()


func _bind() -> void:
	var ancestor := get_parent()
	while ancestor != null:
		if ancestor.has_method(&"get_weapon"):
			var weapon := ancestor.call(&"get_weapon") as WeaponController
			if weapon != null and not weapon.fired.is_connected(_on_fired):
				weapon.fired.connect(_on_fired)
			return
		ancestor = ancestor.get_parent()


func _on_fired(_definition: WeaponDefinition) -> void:
	if _motion != null and _motion.is_valid():
		_motion.kill()
	# A silhueta muda já no quadro do clarão, independentemente da taxa de quadros.
	_slide.position = _rest + Vector3.BACK * (visual_travel * 0.55)
	_motion = create_tween()
	_motion.tween_property(_slide, "position", _rest + Vector3.BACK * visual_travel, 0.020)
	_motion.tween_property(_slide, "position", _rest, 0.069).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

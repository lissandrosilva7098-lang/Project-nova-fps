extends Node3D

@onready var clips: AnimationPlayer = $Oculo.find_children("*", "AnimationPlayer", true, false)[0]
var _elapsed := 0.0
var _phase := 0

func _ready() -> void:
	clips.play(&"idle")

func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= 3.0:
		_elapsed = 0.0
		_phase = (_phase + 1) % 3
		clips.play([&"idle", &"scan", &"evade"][_phase], 0.12)

extends Interactable
## Local equipment status, not a shop, activity, or progression gate.
@onready var _readout: Label3D = $"../DiagnosticReadout"
@onready var _reset: Timer = $"../DiagnosticReset"

func _ready() -> void:
	super._ready()
	_reset.timeout.connect(_show_idle)

func can_interact(by: Node) -> bool:
	return super(by) and by is Player and GameManager.state == GameState.Id.GAMEPLAY and to_local((by as Player).global_position).x < 0.15

func _on_interacted(_by: Node) -> void:
	_readout.text = "ALIMENTAÇÃO  100%\nSENSORES DE DOCA  OK\nPÁTIO LIBERADO"
	_readout.modulate = Color(0.51, 1, 0.78)
	_reset.start()

func _show_idle() -> void:
	_readout.text = "DIAGNÓSTICO DE DOCA\nAGUARDANDO CONSULTA"
	_readout.modulate = Color(0.43, 0.82, 1.0)

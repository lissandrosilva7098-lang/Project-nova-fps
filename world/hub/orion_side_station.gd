extends Interactable
## A estação usa a interface e os dados do lobby, sem loja/inventário paralelo.

@export var panel_id: StringName


func can_interact(by: Node) -> bool:
	if not super(by) or not by is Player or GameManager.state != GameState.Id.GAMEPLAY:
		return false
	var player := by as Player
	# Não atravessar o balcão: só o lado do painel voltado para a circulação.
	return to_local(player.global_position).z > -0.10


func _on_interacted(_by: Node) -> void:
	var world := get_tree().current_scene as HubWorld
	if world == null:
		return
	var hud := world.get_node_or_null(^"LobbyHud") as LobbyHud
	if hud != null:
		hud.open_panel(panel_id)

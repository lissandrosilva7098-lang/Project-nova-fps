extends SceneTree
## Mede o custo de renderização do lobby "Bastião Órion" (world/hub/hub_orion.tscn):
## triângulos e objetos de malha por grupo da cena (depois do StaticMeshBatcher) e,
## em enquadramentos fixos, draw calls/objetos/primitivas como o motor informa.
## Em renderizador por software (xvfb + lavapipe) só as CONTAGENS valem; tempo de
## quadro só se mede no aparelho (painel de desempenho, F10). Confira no log
## "Forward Mobile" (sem o driver Vulkan o Godot cai em silêncio para OpenGL).
##
## Uso: VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a -s "-screen 0 1280x720x24" \
##        godot --path . --rendering-method mobile --resolution 1280x720 --script res://tools/measure_hub.gd

const HUB := "res://world/hub/hub_orion.tscn"
## [nome, posição, yaw (graus), pitch da câmera (graus)]
const VIEWS := [
	["praca", Vector3(0.6, 0.1, 9.0), 0.0, 4.0],
	["intendente", Vector3(9.0, 0.1, 2.6), -24.0, 3.0],
	["terraco", Vector3(2.0, 2.5, -19.0), 16.0, 9.0],
	["mirante_sul", Vector3(0.0, 0.1, 20.0), 180.0, 2.0],
]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	print("MEDIDA renderizador: ", RenderingServer.get_current_rendering_method())
	var settings := root.get_node("GameSettings")
	settings.set_value(&"debug/performance_overlay", false)
	settings.set_value(&"debug/input_diagnostics", false)
	var hub := (load(HUB) as PackedScene).instantiate()
	hub.set("play_arrival", false)
	root.add_child(hub)
	for _i in 40:
		await process_frame
	var player: Node3D = hub.get("player")
	_print_groups(hub, player)
	var rig = player.call("get_camera_rig")
	for view: Array in VIEWS:
		player.call("place_at_spawn", Transform3D(Basis(Vector3.UP, deg_to_rad(view[2])), view[1]))
		var pivot := rig.get_node("Pivot") as Node3D
		rig.call("add_pitch", -pivot.rotation_degrees.x)
		rig.call("add_pitch", view[3])
		for _i in 30:
			await process_frame
		_print_measure(view[0])
	print("MEDIDA memoria_estatica_mb=%.1f nos=%d" % [
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	quit(0)


func _print_groups(hub: Node, player: Node) -> void:
	var total_tris := 0
	var total_objects := 0
	for group: Node in hub.get_children():
		var tris := 0
		var objects := 0
		for node: Node in group.find_children("*", "MeshInstance3D", true, false) + ([group] if group is MeshInstance3D else []):
			var mi := node as MeshInstance3D
			if mi.is_queued_for_deletion() or not mi.is_visible_in_tree() or player.is_ancestor_of(mi) or mi.mesh == null:
				continue
			objects += 1
			for s in mi.mesh.get_surface_count():
				var arrays := mi.mesh.surface_get_arrays(s)
				var indices = arrays[Mesh.ARRAY_INDEX]
				tris += (indices as PackedInt32Array).size() / 3 if indices != null else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
		if objects > 0:
			print("MEDIDA grupo=%s objetos=%d triangulos=%d" % [group.name, objects, tris])
		total_tris += tris
		total_objects += objects
	var omnis := hub.find_children("*", "OmniLight3D", true, false).size()
	var particles := hub.find_children("*", "GPUParticles3D", true, false).size()
	print("MEDIDA total objetos=%d triangulos=%d luzes_pontuais=%d emissores=%d" % [total_objects, total_tris, omnis, particles])


func _print_measure(label: String) -> void:
	print("MEDIDA %s draw_calls=%d objetos=%d primitivas=%d vram_mb=%.1f texturas_mb=%.1f" % [
		label,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])

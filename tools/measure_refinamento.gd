extends SceneTree
## Contagens comparáveis em Órion e na Terra; em headless mede estrutura e não FPS.
## Em execução com --rendering-method mobile sob Xvfb, o FPS é descartado porque o
## driver é por software. As posições são pontos de referência, não um benchmark Android.

const HUB := "res://world/hub/hub_orion.tscn"
const EARTH := "res://world/earth/earth_frontier.tscn"
const HUB_VIEWS := {
	"praca": Vector3(2, 0.1, 9),
	"hangar": Vector3(-22, 0.2, 7),
	"terraco": Vector3(2, 2.5, -19),
}
var _capture_dir := ""

const EARTH_VIEWS := {
	"pouso": Vector2(-2, 110),
	"bosque": Vector2(-20, 56),
	"rele": Vector2(26, -75),
}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-dir="):
			_capture_dir = arg.trim_prefix("--capture-dir=")
			DirAccess.make_dir_recursive_absolute(_capture_dir)
	print("PERFIL_NOVA render=%s display=%s" % [
		RenderingServer.get_current_rendering_method(), DisplayServer.get_name()])
	for path: String in [HUB, EARTH]:
		var packed := load(path) as PackedScene
		if packed == null:
			printerr("PERFIL_NOVA não foi possível carregar ", path)
			quit(1)
			return
		var world := packed.instantiate() as Node3D
		if path == HUB:
			world.set("play_arrival", false)
		root.add_child(world)
		for _frame in range(24):
			await process_frame
		var actor := world.get("player") as Node3D
		if actor == null:
			printerr("PERFIL_NOVA sem jogador em ", path)
			quit(1)
			return
		_profile_structure(world, path.get_file().get_basename())
		if path == HUB:
			for label: String in HUB_VIEWS:
				await _profile_view(actor, HUB_VIEWS[label], label)
		else:
			for label: String in EARTH_VIEWS:
				var point: Vector3 = world.call("surface_point", EARTH_VIEWS[label], 0.16)
				await _profile_view(actor, point, label)
		world.free()
		await process_frame
	quit(0)


func _profile_structure(world: Node3D, label: String) -> void:
	var batches := 0
	var total_instances := 0
	var lod_batches := 0
	for node: Node in world.find_children("*", "MultiMeshInstance3D", true, false):
		var batch := node as MultiMeshInstance3D
		if batch.multimesh == null:
			continue
		batches += 1
		total_instances += batch.multimesh.instance_count
		if batch.visibility_range_end > 0.0:
			lod_batches += 1
	print("PERFIL_NOVA cena=%s malhas=%d lotes=%d instancias_totais=%d lotes_com_distancia=%d colisores=%d emissores=%d" % [
		label,
		world.find_children("*", "MeshInstance3D", true, false).size(),
		batches, total_instances, lod_batches,
		world.find_children("*", "CollisionShape3D", true, false).size(),
		world.find_children("*", "GPUParticles3D", true, false).size(),
	])


func _profile_view(actor: Node3D, pos: Vector3, label: String) -> void:
	actor.call("place_at_spawn", Transform3D(Basis.IDENTITY, pos))
	for _frame in range(24):
		await process_frame
	var live_render := DisplayServer.get_name() != "headless"
	if not _capture_dir.is_empty() and live_render:
		await RenderingServer.frame_post_draw
		var capture := root.get_texture().get_image()
		if capture != null:
			capture.save_jpg(_capture_dir.path_join(label + ".jpg"), 0.88)
	print("PERFIL_NOVA ponto=%s draw_calls=%s primitivas=%s vram_mib=%s memoria_estatica_mib=%.1f" % [
		label,
		str(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))) if live_render else "n/d",
		str(int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))) if live_render else "n/d",
		"%.1f" % (Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0) if live_render else "n/d",
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
	])

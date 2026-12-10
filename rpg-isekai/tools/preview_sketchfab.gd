extends SceneTree
## Preview isolado dos modelos Sketchfab (captura in-world estoura a RAM
## deste ambiente: mundo inteiro + MSAA 8x em llvmpipe). Uso:
## PREVIEW=440 godot --path . --resolution 1920x1080 --script tools/preview_sketchfab.gd
const SHOTS := {
	440: [["goblin", 1.35, -1.2], ["slime", 0.95, 1.3]],
	441: [["gothic_knight", 2.1, 0.0]],
	442: [["old_king_armor", 2.0, -1.6], ["medieval_shield", 1.1, 0.2], ["moonbrand_sword", 1.15, 1.7]],
	443: [["tavern_interior", 6.0, -4.5], ["complete_inn", 7.0, 4.5]],
	444: [["bear_anim", 1.7, 0.0]],
	445: [["modular_medieval_environment_merged", 12.0, 0.0]],
}
const FILES := {440: "440-sketchfab-goblin-slime.png", 441: "441-sketchfab-cavaleiro-gotico.png", 442: "442-sketchfab-equipamentos.png", 443: "443-sketchfab-tavernas.png", 444: "444-sketchfab-urso.png", 445: "445-vila-modular-fundida.png"}

func _aabb(n: Node, xf: Transform3D) -> AABB:
	var box := AABB()
	var first := true
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh != null:
			box = xf * mi.get_aabb()
			first = false
	for c in n.get_children():
		var t := xf
		if c is Node3D:
			t = xf * (c as Node3D).transform
		var b := _aabb(c, t)
		if b.size != Vector3.ZERO:
			box = b if first else box.merge(b)
			first = false
	return box

func _initialize() -> void:
	var num := int(OS.get_environment("PREVIEW"))
	if not SHOTS.has(num):
		num = 440
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.35, 0.55, 0.85)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.9, 0.95, 1.0)
	e.ambient_light_energy = 0.9
	env.environment = e
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -35, 0)
	sun.light_energy = 1.4
	world.add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(220, 220)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.35, 0.55, 0.3)
	plane.material = gm
	ground.mesh = plane
	world.add_child(ground)
	var max_h := 0.0
	var max_dim := 0.0
	for spec in SHOTS[num]:
		var path := "res://assets/models/sketchfab/" + String(spec[0]) + ".glb"
		var ps := load(path) as PackedScene
		if ps == null:
			printerr("PREVIEW sem modelo: ", path)
			continue
		var inst := ps.instantiate() as Node3D
		world.add_child(inst)
		var box := _aabb(inst, Transform3D.IDENTITY)
		var h := maxf(box.size.y, 0.001)
		var target := float(spec[1])
		var s := target / h
		inst.scale = Vector3.ONE * s
		inst.position = Vector3(float(spec[2]), -box.position.y * s, 0)
		max_h = maxf(max_h, target)
		max_dim = maxf(max_dim, maxf(box.size.x, box.size.z) * s)
	var cam := Camera3D.new()
	var dist := maxf(3.4, maxf(max_h * 1.9, max_dim * 0.85))
	cam.position = Vector3(dist * 0.45, max_h * 0.9 + dist * 0.35, dist)
	world.add_child(cam)
	cam.look_at_from_position(cam.position, Vector3(0, max_h * 0.35, 0), Vector3.UP)
	cam.current = true
	for i in 12:
		await process_frame
	var img := root.get_texture().get_image()
	var out := "/home/hatch/workspace/goals/rpg-isekai-de-mundo-aberto-no-godot/files/" + String(FILES[num])
	var err := img.save_png(out)
	print("PREVIEW ", num, " err=", err, " ", img.get_width(), "x", img.get_height(), " -> ", out)
	quit(0 if err == OK else 1)

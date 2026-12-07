extends RefCounted
## Silhuetas geológicas 3D de Argyre. Sem imagem, transparência ou colisões:
## parallax e névoa vêm das posições reais e do WorldEnvironment.
const SIDES := 144
const BANDS := 12
const BASIN := Rect2(-95.965, -148.969, 192.0, 192.0)
const ROCK_DETAIL := preload("res://assets/earth/terrain/rock_face_03_diff_1k.webp")
const STRATA := preload("res://world/mars/mars_rim.gdshader")

static func mount(parent: Node3D, surface: Callable, checkpoint := Callable()) -> void:
	var rock := FastNoiseLite.new()
	rock.seed = 81302
	rock.frequency = 0.022
	rock.fractal_octaves = 3
	for layer: int in 2:
		var name := "EscarpasArgyre" if layer == 0 else "CordilheiraHellas"
		var view := MeshInstance3D.new()
		view.name = name
		view.mesh = await _build(surface, rock, layer, checkpoint)
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(view)


static func _build(surface: Callable, rock: FastNoiseLite, layer: int, checkpoint: Callable) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var material := ShaderMaterial.new()
	material.shader = STRATA
	material.set_shader_parameter(&"cliff_detail", ROCK_DETAIL)
	material.set_shader_parameter(&"deep_rim", layer == 1)
	st.set_material(material)
	var center := BASIN.get_center()
	var edge_heights := PackedFloat32Array()
	var directions := PackedVector2Array()
	var edges := PackedVector2Array()
	for i: int in SIDES:
		var ray := Vector2.from_angle(TAU * float(i) / SIDES)
		var edge := center + ray * (BASIN.size.x * 0.5 / maxf(absf(ray.x), absf(ray.y)))
		directions.append(ray)
		edges.append(edge)
		var point: Vector3 = surface.call(edge.clamp(BASIN.position + Vector2.ONE * 0.06, BASIN.end - Vector2.ONE * 0.06), -0.46)
		edge_heights.append(point.y)
		if i % 20 == 19 and checkpoint.is_valid():
			await checkpoint.call()
	for j: int in range(BANDS + 1):
		var u := float(j) / BANDS
		var start := 0.0 if layer == 0 else 142.0
		var span := 172.0 if layer == 0 else 250.0
		var radial := start + span * u
		for i: int in SIDES:
			var ray := directions[i]
			var p := edges[i] + ray * radial
			var crest := 0.37 + 0.15 * rock.get_noise_2dv(ray * 121.0 + Vector2.ONE * layer)
			var slope := smoothstep(0.0, crest, u) if u <= crest else (1.0 - smoothstep(crest, 1.0, u))
			var spurs := rock.get_noise_2dv(p * 0.40)
			var height := (37.0 if layer == 0 else 84.0) + spurs * (26.0 if layer == 0 else 54.0)
			var cut := rock.get_noise_2dv(p * Vector2(1.0, 0.57)) * (6.0 if layer == 0 else 11.0)
			var base := lerpf(edge_heights[i], (5.5 if layer == 0 else 20.0), smoothstep(0.0, 65.0, radial))
			var y := base + slope * height + smoothstep(0.0, 0.30, u) * cut
			var strata := sin(y * 0.32 + p.x * 0.036 + p.y * 0.025 + spurs * 2.8)
			var low := Color("#52332c") if layer == 0 else Color("#61505a")
			var high := Color("#a56c4f") if layer == 0 else Color("#9e7b72")
			var color := low.lerp(high, clampf(0.5 + slope * 0.28 + strata * 0.14 + spurs * 0.28, 0.0, 1.0))
			# Regolito fino no pé dos paredões, sombreado pelos estratos.
			if layer == 0:
				color = color.lerp(Color("#8b5440"), (1.0 - smoothstep(0.0, 0.20, u)) * 0.65)
			st.set_color(color)
			st.add_vertex(Vector3(p.x, y, p.y))
		if checkpoint.is_valid():
			await checkpoint.call()
	for j: int in BANDS:
		for i: int in SIDES:
			var a := j * SIDES + i
			var b := j * SIDES + (i + 1) % SIDES
			# Clockwise, pointing above the basin, as Godot expects.
			for index: int in [a, a + SIDES, b, b, a + SIDES, b + SIDES]:
				st.add_index(index)
	st.generate_normals()
	return st.commit()

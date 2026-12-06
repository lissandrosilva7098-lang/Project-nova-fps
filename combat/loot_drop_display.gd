class_name LootDropDisplay
extends Node3D
## Mostra equipamento/material que acabou de entrar e ser salvo no inventário.
## É confirmação visual do saque, não uma segunda entrega a ser perdida na viagem.
## A munição usa seu próprio Area3D, com coleta pela reserva da arma.

const GROUP := &"confirmed_loot_display"
const MAX_VISIBLE := 14
const DISPLAY_SECONDS := 18.0

var _definition: ItemDefinition
var _rarity_name: String
var _tint := Color.WHITE
var _amount: int
var _remaining := DISPLAY_SECONDS


static func present(world: Node3D, source_position: Vector3, grants: Array[Dictionary], catalog: ItemCatalog) -> void:
	if not is_instance_valid(world) or not world.is_inside_tree() or world.is_queued_for_deletion():
		return
	var existing := world.get_tree().get_nodes_in_group(GROUP)
	var count := maxi(0, grants.size() + existing.size() - MAX_VISIBLE)
	for i in mini(count, existing.size()):
		existing[i].queue_free()
	var index := 0
	for entry: Dictionary in grants:
		var id: StringName = entry.get(LootService.KEY_ITEM_ID, &"")
		var item := catalog.get_item(id)
		var amount := int(entry.get(LootService.KEY_AMOUNT, 0))
		if item == null or amount < 1:
			continue
		var display := LootDropDisplay.new()
		display.name = "Loot_%s" % id
		display._definition = item
		display._amount = amount
		var rarity := catalog.get_rarity(item.rarity)
		display._rarity_name = rarity.display_name if rarity != null else ""
		display._tint = catalog.get_rarity_color(item.rarity)
		# Separa as peças da munição, que nasce no centro do inimigo.
		var offset := Vector3((0.68 + 0.5 * floorf(index * 0.5)) * (1 if index % 2 == 0 else -1), 0.55, 0.0)
		display.position = world.to_local(source_position + offset)
		world.add_child(display, true)
		index += 1


func _ready() -> void:
	if _definition == null:
		queue_free()
		return
	add_to_group(GROUP)
	var label := Label3D.new()
	label.name = "LootName"
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 0.51
	label.pixel_size = 0.0039
	label.font_size = 31
	label.outline_size = 10
	label.outline_modulate = Color("#080d16")
	label.modulate = _tint.lightened(0.27)
	label.visibility_range_end = 16.0
	var category := "ARMA" if _definition.is_weapon() else ("ARMADURA" if _definition.is_armor() else "MATERIAL")
	var amount := " ×%d" % _amount if _amount > 1 else ""
	var rarity := " · " + _rarity_name.to_upper() if not _rarity_name.is_empty() else ""
	label.text = "%s · %s%s\nNO INVENTÁRIO%s" % [category, _definition.display_name, amount, rarity]
	add_child(label)
	var stand := TorusMesh.new()
	stand.inner_radius = 0.21
	stand.outer_radius = 0.25
	stand.rings = 18
	stand.ring_segments = 6
	_add_mesh(stand, _tint.lightened(0.20), Vector3(0.0, -0.18, 0.0), "LootRing")
	if _definition.is_weapon() and _add_weapon():
		return
	_add_category_marker()


func _process(delta: float) -> void:
	_remaining -= delta
	if _remaining <= 0.0:
		queue_free()


func _add_weapon() -> bool:
	var weapon := DataRegistry.get_definition(WeaponDefinition.CATEGORY, _definition.weapon_id) as WeaponDefinition
	if weapon == null:
		return false
	var path := weapon.model_scene_path
	if path.is_empty() and weapon.id == WeaponDefinition.CRIMSON_KATANA_ID:
		path = WeaponDefinition.CRIMSON_KATANA_MODEL
	if path.is_empty() or not ResourceLoader.exists(path, "PackedScene"):
		return false
	var resource := load(path) as PackedScene
	if resource == null:
		return false
	var instance := resource.instantiate()
	var model := instance as Node3D
	if model == null:
		instance.free()
		return false
	var fit := Node3D.new()
	fit.name = "WeaponModel"
	fit.rotate_y(0.52)
	add_child(fit)
	fit.add_child(model)
	model.process_mode = Node.PROCESS_MODE_DISABLED
	var bounds := AABB()
	var found := false
	var candidates := model.find_children("*", "MeshInstance3D", true, false)
	if model is MeshInstance3D:
		candidates.push_front(model)
	var local := fit.global_transform.affine_inverse()
	for node: Node in candidates:
		var part := node as MeshInstance3D
		if part.mesh == null or not part.is_visible_in_tree():
			continue
		part.layers = 1
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.visibility_range_end = 24.0
		# Uma marca usa override do nó inteiro, sem material base no OBJ.
		# Preserve esse nível: um override por superfície causaria material nulo.
		if part.material_override != null:
			var whole := part.material_override as BaseMaterial3D
			if whole != null:
				part.material_override = _readable_weapon_material(whole)
		else:
			for surface in part.mesh.get_surface_count():
				var original := part.get_active_material(surface) as BaseMaterial3D
				if original != null:
					part.set_surface_override_material(surface, _readable_weapon_material(original))
		var box := (local * part.global_transform) * part.get_aabb()
		bounds = bounds.merge(box) if found else box
		found = true
	if not found:
		fit.queue_free()
		return false
	model.position -= bounds.get_center()
	fit.scale = Vector3.ONE * (0.84 / maxf(0.001, maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))))
	return true


static func _readable_weapon_material(original: BaseMaterial3D) -> BaseMaterial3D:
	var readable := original.duplicate() as BaseMaterial3D
	readable.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	readable.albedo_color = original.albedo_color.lightened(0.12)
	return readable


func _add_category_marker() -> void:
	if _definition.is_armor():
		var plate := BoxMesh.new()
		plate.size = Vector3(0.34, 0.28, 0.10)
		var shell := _add_mesh(plate, _tint.lightened(0.15), Vector3.ZERO, "ArmorPlate")
		shell.rotate_y(0.43)
		var ridge := BoxMesh.new()
		ridge.size = Vector3(0.10, 0.3, 0.12)
		_add_mesh(ridge, _tint.lightened(0.52), Vector3.ZERO, "ArmorRidge").rotation.y = 0.43
	elif _definition.is_weapon():
		var case_mesh := BoxMesh.new()
		case_mesh.size = Vector3(0.43, 0.15, 0.18)
		_add_mesh(case_mesh, _tint.lightened(0.33), Vector3.ZERO, "WeaponCase")
	else:
		var crystal := PrismMesh.new()
		crystal.size = Vector3(0.13, 0.21, 0.11)
		_add_mesh(crystal, Color("#7be6f5"), Vector3(0.06, 0.03, 0), "ResourceShard").rotate_z(0.28)
		_add_mesh(crystal, Color("#bdffff"), Vector3(-0.08, 0.0, 0), "ResourceShardSmall").rotate_z(-0.45)


func _add_mesh(mesh: Mesh, tint: Color, offset: Vector3, node_name: String) -> MeshInstance3D:
	var renderer := MeshInstance3D.new()
	renderer.name = node_name
	renderer.mesh = mesh
	renderer.position = offset
	renderer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	renderer.visibility_range_end = 24.0
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = tint
	renderer.material_override = material
	add_child(renderer)
	return renderer

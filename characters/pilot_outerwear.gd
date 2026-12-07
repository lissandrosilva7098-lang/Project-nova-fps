extends RefCounted
## Reutiliza o visual de piloto aprovado em primeira pessoa no esqueleto do
## corpo inteiro. O GLB de ajuste só entrega malhas: nunca entra na árvore.

const PROTAGONIST := "res://assets/models/characters/nova_protagonist.glb"
const FITTED := "res://assets/models/characters/nova_third_person_pilot.glb"
const MATERIALS := {
	"PilotSleeveCuff": "res://assets/materials/protagonist_fp_vortex_draped_sleeve.tres",
	"PilotKnitCuff": "res://assets/materials/protagonist_fp_vortex_knit_cuff.tres",
	"PilotWristSkin": "res://assets/materials/protagonist_fp_vortex_wrist_skin.tres",
	"PilotAnatomicalGlove": "res://assets/materials/protagonist_fp_vortex_anatomical_leather.tres",
	"PilotLeatherPanels": "res://assets/materials/protagonist_fp_vortex_anatomical_panels.tres",
}


static func apply(body: Node3D, source: PackedScene) -> void:
	if body == null or source == null or source.resource_path != PROTAGONIST:
		return
	var arms := body.find_child("Arms", true, false) as MeshInstance3D
	var undersuit := body.find_child("Undersuit", true, false) as MeshInstance3D
	var core := body.find_child("Core", true, false) as MeshInstance3D
	if arms == null or undersuit == null or core == null:
		return
	var scene := load(FITTED) as PackedScene
	if scene == null:
		return
	var donor := scene.instantiate()
	var fitted_arms := donor.find_child("Arms", true, false) as MeshInstance3D
	var fitted_suit := donor.find_child("Undersuit", true, false) as MeshInstance3D
	var fitted_core := donor.find_child("Core", true, false) as MeshInstance3D
	if fitted_arms != null and fitted_suit != null and fitted_core != null and _same_rest(arms.skin, fitted_arms.skin) \
			and _same_rest(undersuit.skin, fitted_suit.skin) and _same_rest(core.skin, fitted_core.skin):
		var arm_materials: Array[Material] = []
		for surface: int in fitted_arms.mesh.get_surface_count():
			var tag := fitted_arms.get_active_material(surface)
			var path: String = MATERIALS.get(tag.resource_name, "") if tag != null else ""
			var finish := load(path) as Material if not path.is_empty() else null
			if finish != null:
				arm_materials.append(finish)
		if arm_materials.size() == MATERIALS.size() and arm_materials.size() == fitted_arms.mesh.get_surface_count():
			arms.mesh = fitted_arms.mesh
			for i: int in arm_materials.size():
				arms.set_surface_override_material(i, arm_materials[i])
			_replace_single_surface(undersuit, fitted_suit)
			# O Core também tinha os dois frisos das antigas placas de antebraço.
			# Remover só esses frisos evita LEDs soltos no tecido com o tronco intacto.
			_replace_single_surface(core, fitted_core)
	donor.free()


static func _replace_single_surface(target: MeshInstance3D, source: MeshInstance3D) -> void:
	var material := target.get_active_material(0)
	target.mesh = source.mesh
	target.set_surface_override_material(0, material)


## The authored retarget preserves every bind index and inverse rest matrix.
## Changes to the reference rig can fall back to its unmodified original outfit.
static func _same_rest(a: Skin, b: Skin) -> bool:
	if a == null or b == null or a.get_bind_count() != b.get_bind_count():
		return false
	for i: int in a.get_bind_count():
		if a.get_bind_name(i) != b.get_bind_name(i) or not a.get_bind_pose(i).is_equal_approx(b.get_bind_pose(i)):
			return false
	return true


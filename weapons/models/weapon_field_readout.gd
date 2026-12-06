class_name WeaponFieldReadout
extends Node3D
## Indicador físico da unidade de carga do Vórtice. É só apresentação:
## o número vem do mesmo controlador que alimenta o HUD e o inventário.

@onready var _screen: Label3D = $ChargeText


func bind(weapon: WeaponController) -> void:
	weapon.ammo_changed.connect(_show_charge)
	_show_charge(weapon.magazine, weapon.reserve)


func _show_charge(in_cell: int, _reserve: int) -> void:
	var next := "%02d" % maxi(0, in_cell)
	var tint := Color(0.83, 0.55, 0.30) if in_cell <= 3 else Color(0.63, 0.86, 0.86)
	if _screen.text != next:
		_screen.text = next
	if _screen.modulate != tint:
		_screen.modulate = tint

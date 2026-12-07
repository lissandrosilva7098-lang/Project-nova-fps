class_name LoadoutSlots
extends RefCounted
## Espaços do loadout do protagonista (ids estáveis; ver docs/FASE3_PLANO.md §4).
##
## Armas: `kinetic` (troca 1), `energy` (troca 2) e `glaive` (troca 3).
## Armadura: `helmet`, `arms`, `chest`, `legs` e `class_item` (a capa).
## Os ids ficam nos saves e nas definições de item: nunca renomeie.

const KINETIC := &"kinetic"
const ENERGY := &"energy"
const GLAIVE := &"glaive"
const HELMET := &"helmet"
const ARMS := &"arms"
const CHEST := &"chest"
const LEGS := &"legs"
const CLASS_ITEM := &"class_item"

## Ordem das armas na troca (`weapon_swap`: teclado 1/2/3).
const WEAPON_SLOTS: Array[StringName] = [KINETIC, ENERGY, GLAIVE]
const ARMOR_SLOTS: Array[StringName] = [HELMET, ARMS, CHEST, LEGS, CLASS_ITEM]
## Todos os espaços, na ordem de exibição.
const ALL: Array[StringName] = [KINETIC, ENERGY, GLAIVE, HELMET, ARMS, CHEST, LEGS, CLASS_ITEM]

const DISPLAY_NAMES := {
	KINETIC: "Primária",
	ENERGY: "Secundária",
	GLAIVE: "Pesada",
	HELMET: "Capacete",
	ARMS: "Braços",
	CHEST: "Peito",
	LEGS: "Pernas",
	CLASS_ITEM: "Item de classe",
}


static func is_valid_slot(slot: StringName) -> bool:
	return ALL.has(slot)


static func is_weapon_slot(slot: StringName) -> bool:
	return WEAPON_SLOTS.has(slot)


static func is_armor_slot(slot: StringName) -> bool:
	return ARMOR_SLOTS.has(slot)


static func get_display_name(slot: StringName) -> String:
	return str(DISPLAY_NAMES.get(slot, String(slot)))


## Posição da arma na troca (1, 2 ou 3); 0 quando o espaço não é de arma.
static func get_weapon_index(slot: StringName) -> int:
	return WEAPON_SLOTS.find(slot) + 1

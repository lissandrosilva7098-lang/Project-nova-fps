class_name WeaponDefinition
extends GameDefinition
## Definição de arma orientada a dados.
##
## Uma arma nova é um `.tres` em `res://resources/definitions/weapons/`; o
## `WeaponController` lê estes números e não conhece armas específicas. As
## categorias e os modos de disparo já existem para que novas famílias de
## armas (pistola, fuzil, escopeta, rifle de precisão) entrem como dados.

const CATEGORY := &"weapon"
const CRIMSON_KATANA_ID := &"crimson_katana"
const CRIMSON_KATANA_MODEL := "res://assets/earth/crimson_katana.glb"


static func crimson_katana_is_available() -> bool:
	return ResourceLoader.exists(CRIMSON_KATANA_MODEL, "PackedScene")


enum Category { SIDEARM, AUTO_RIFLE, PULSE_RIFLE, SHOTGUN, SNIPER, MELEE }
enum FireMode {
	## Um disparo por toque no gatilho.
	SEMI_AUTO,
	## Dispara enquanto o gatilho estiver pressionado.
	FULL_AUTO,
}

## Usado para selecionar o grupo e filtrar os cartuchos físicos.
## Os IDs serializados 0/1/2 são preservados; munição pesada é nova.
enum AmmoKind { COMMON, SPECIAL, NONE, HEAVY }

@export var firearm_ammo: AmmoKind = AmmoKind.COMMON

enum SightStyle { HOLOGRAPHIC_RING, CHEVRON }

@export var sight_style: SightStyle = SightStyle.HOLOGRAPHIC_RING
@export var sight_color: Color = Color(0.208, 0.839, 1.0, 1.0)

@export var weapon_category: Category = Category.PULSE_RIFLE
@export var fire_mode: FireMode = FireMode.FULL_AUTO
## Dano de cada projétil.
@export_range(0.1, 1000.0, 0.1) var damage: float = 10.0
## Disparos ou golpes por minuto.
@export_range(10.0, 1500.0, 1.0) var fire_rate_rpm: float = 600.0
## Projéteis por disparo (escopetas usam mais de um).
@export_range(1, 20, 1) var pellets: int = 1
## Abertura do cone de dispersão, em graus (0 = perfeitamente preciso).
@export_range(0.0, 15.0, 0.05) var spread_degrees: float = 0.5
@export_range(1, 200, 1) var magazine_size: int = 30
## Munição reserva ao equipar a arma.
@export_range(0, 999, 1) var reserve_ammo: int = 180
@export_range(0.0, 10.0, 0.05) var reload_seconds: float = 1.6
## Alcance do golpe para armas da categoria MELEE.
@export_range(0.1, 4.0, 0.05) var melee_reach_meters: float = 2.2
## Alcance máximo do disparo, em metros.
@export_range(5.0, 500.0, 1.0) var range_meters: float = 80.0
## Cor do rastro do disparo.
@export var tracer_color: Color = Color(0.208, 0.839, 1.0, 1.0)
## Cor do clarão no cano e do jato do disparo. Alfa 0 = mantém a cor do
## clarão do próprio modelo.
@export var muzzle_flash_color: Color = Color(0.0, 0.0, 0.0, 0.0)
## Cor do impacto e das faíscas no cenário. Alfa 0 = usa `tracer_color`.
@export var impact_color: Color = Color(0.0, 0.0, 0.0, 0.0)
## Som do disparo (id de um cue em `AudioCueLibrary`) quando a arma não tem
## `sound_set` ou o conjunto não tem `fire`.
@export var fire_cue: StringName = &"weapon_pulse_fire"
## Sons próprios da arma (pasta por arma). Vazio = sons genéricos.
@export var sound_set: WeaponSoundSet = null
## Optional art calibration; not involved in shooting/reload gameplay.
@export var fps_grip_profile: FpsGripProfile = null
## Fração da recarga (0 a 1) em que o carregador novo encaixa: a animação do
## `Magazine`, o som `reload_mid` e o sinal `reload_inserted` usam este instante.
@export_range(0.2, 0.95, 0.01) var reload_insert_fraction: float = 0.7
## Cena do modelo da arma (precisa ter um nó `Muzzle`; `Core` e `Magazine`,
## se existirem, são animados no disparo e na recarga).
@export_file("*.tscn") var model_scene_path: String = ""
## Calibração do enquadramento FPS, independente do modelo de mundo.
@export_range(0.5, 1.0, 0.01) var fps_mesh_scale := 1.0
@export_range(0.0, 0.6, 0.01) var fps_aim_clearance := 0.0


func get_category() -> StringName:
	return CATEGORY


## Tempo mínimo entre disparos, em segundos.
func get_fire_interval() -> float:
	return 60.0 / maxf(fire_rate_rpm, 1.0)


func is_melee() -> bool:
	return weapon_category == Category.MELEE


func get_ammo_kind() -> AmmoKind:
	return AmmoKind.NONE if is_melee() else firearm_ammo


func is_heavy() -> bool:
	return is_melee() or get_ammo_kind() == AmmoKind.HEAVY


func has_unlimited_reserve() -> bool:
	return get_ammo_kind() == AmmoKind.COMMON


func format_reserve(amount: int) -> String:
	return "∞" if has_unlimited_reserve() else str(maxi(0, amount))


func validate() -> PackedStringArray:
	var problems: PackedStringArray = super()
	if damage <= 0.0:
		problems.append("dano deve ser positivo")
	if fire_rate_rpm <= 0.0:
		problems.append("cadência deve ser positiva")
	if is_melee():
		if not is_finite(melee_reach_meters) or melee_reach_meters <= 0.0 or melee_reach_meters > 4.0:
			problems.append("alcance do golpe inválido")
		if magazine_size != 0 or reserve_ammo != 0 or not is_zero_approx(reload_seconds):
			problems.append("lâmina não usa pente, reserva nem recarga")
		return problems
	if firearm_ammo == AmmoKind.NONE:
		problems.append("arma de fogo deve usar munição primária, especial ou pesada")
	if magazine_size < 1:
		problems.append("pente deve ter ao menos 1 munição")
	if pellets < 1:
		problems.append("pellets deve ser ao menos 1")
	if reload_seconds < 0.0:
		problems.append("tempo de recarga negativo")
	if not model_scene_path.is_empty() and not ResourceLoader.exists(model_scene_path):
		problems.append("modelo inexistente: %s" % model_scene_path)
	if sound_set != null:
		problems.append_array(sound_set.validate())
	return problems


## Cor do clarão do cano (ou `fallback`, quando a arma não define uma).
func get_muzzle_flash_color(fallback: Color) -> Color:
	return muzzle_flash_color if muzzle_flash_color.a > 0.0 else fallback


## Cor do impacto no cenário (a do rastro, quando a arma não define uma).
func get_impact_color() -> Color:
	return impact_color if impact_color.a > 0.0 else tracer_color

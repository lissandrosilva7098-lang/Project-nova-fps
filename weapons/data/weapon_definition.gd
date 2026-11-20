class_name WeaponDefinition
extends GameDefinition
## Definição de arma orientada a dados.
##
## Uma arma nova é um `.tres` em `res://resources/definitions/weapons/`; o
## `WeaponController` lê estes números e não conhece armas específicas. As
## categorias e os modos de disparo já existem para que novas famílias de
## armas (pistola, fuzil, escopeta, rifle de precisão) entrem como dados.

const CATEGORY := &"weapon"

enum Category { SIDEARM, AUTO_RIFLE, PULSE_RIFLE, SHOTGUN, SNIPER }
enum FireMode {
	## Um disparo por toque no gatilho.
	SEMI_AUTO,
	## Dispara enquanto o gatilho estiver pressionado.
	FULL_AUTO,
}

@export var weapon_category: Category = Category.PULSE_RIFLE
@export var fire_mode: FireMode = FireMode.FULL_AUTO
## Dano de cada projétil.
@export_range(0.1, 1000.0, 0.1) var damage: float = 10.0
## Disparos por minuto.
@export_range(10.0, 1500.0, 1.0) var fire_rate_rpm: float = 600.0
## Projéteis por disparo (escopetas usam mais de um).
@export_range(1, 20, 1) var pellets: int = 1
## Abertura do cone de dispersão, em graus (0 = perfeitamente preciso).
@export_range(0.0, 15.0, 0.05) var spread_degrees: float = 0.5
@export_range(1, 200, 1) var magazine_size: int = 30
## Munição reserva ao equipar a arma.
@export_range(0, 999, 1) var reserve_ammo: int = 180
@export_range(0.0, 10.0, 0.05) var reload_seconds: float = 1.6
## Alcance máximo do disparo, em metros.
@export_range(5.0, 500.0, 1.0) var range_meters: float = 80.0
## Cor do rastro do disparo.
@export var tracer_color: Color = Color(0.208, 0.839, 1.0, 1.0)
## Som do disparo (id de um cue em `AudioCueLibrary`).
@export var fire_cue: StringName = &"weapon_pulse_fire"
## Cena do modelo da arma (precisa ter um nó `Muzzle`).
@export_file("*.tscn") var model_scene_path: String = ""


func get_category() -> StringName:
	return CATEGORY


## Tempo mínimo entre disparos, em segundos.
func get_fire_interval() -> float:
	return 60.0 / maxf(fire_rate_rpm, 1.0)


func validate() -> PackedStringArray:
	var problems: PackedStringArray = super()
	if damage <= 0.0:
		problems.append("dano deve ser positivo")
	if fire_rate_rpm <= 0.0:
		problems.append("cadência deve ser positiva")
	if magazine_size < 1:
		problems.append("pente deve ter ao menos 1 munição")
	if pellets < 1:
		problems.append("pellets deve ser ao menos 1")
	if reload_seconds < 0.0:
		problems.append("tempo de recarga negativo")
	if not model_scene_path.is_empty() and not ResourceLoader.exists(model_scene_path):
		problems.append("modelo inexistente: %s" % model_scene_path)
	return problems

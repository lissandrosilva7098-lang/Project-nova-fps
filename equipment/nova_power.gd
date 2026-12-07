class_name NovaPower
extends RefCounted
## One equipped power; the three choices of each element share its cooldown clock.
const DEFAULT := &"veil"
const IDS := [&"veil", &"ghost_step", &"vanishing_guard", &"gravity_well", &"gravity_clamp", &"gravity_repel"]
const NAMES := ["Véu espectral", "Passo fantasma", "Manto de emergência", "Poço Gravitacional", "Grampo gravitacional", "Repulsão gravitacional"]
const DETAILS := [
	"Super de invisibilidade · 10 s de camuflagem.",
	"Invisibilidade · 2,8 s de camuflagem e mobilidade terrestre extra.",
	"Invisibilidade · 4 s de camuflagem e redução temporária de dano.",
	"Super de gravidade · zona ampla de imobilização e dano contínuo.",
	"Gravidade · imobiliza a área pequena que você mirou, com pouco dano.",
	"Gravidade · pulso curto ao seu redor para escapar de inimigos próximos.",
]

static func normalize(id: StringName) -> StringName:
	return id if IDS.has(id) else DEFAULT

static func is_gravity(id: StringName) -> bool:
	return IDS.find(id) >= 3

static func label(id: StringName) -> String:
	return NAMES[IDS.find(normalize(id))]

extends RefCounted
## Personagens novos (AAA Hunt, Vinish, CC BY 4.0) no lugar dos bonecos KayKit.
## Os modelos novos só trazem Idle/Walk/Run; as ações do jogo (ataque, esquiva,
## bloqueio, sentar, pegar, morrer...) vêm das animações KayKit, redirecionadas
## em tempo de execução para o esqueleto humanoide de 17 ossos do AAA Hunt.
## Método: para cada osso, a rotação global da animação de origem relativa à
## pose de descanso (delta) é aplicada sobre a pose de descanso do alvo já
## alinhada à direção do osso de origem (T-pose x A-pose), e o quadril anda
## na proporção da altura do quadril. Calculado uma vez por modelo (cache).

const KAYKIT_SOURCE := "res://assets/models/kaykit/Knight.glb"
const AAA_DIR := "res://assets/packs_muse/aaa-hunt/"

## Ações KayKit usadas pelo jogo que viram animações do modelo novo.
const RETARGET_ANIMS := ["1H_Melee_Attack_Chop", "1H_Melee_Attack_Slice_Diagonal", "1H_Melee_Attack_Stab",
	"2H_Ranged_Shoot", "Blocking", "Death_A", "Death_B", "Dodge_Forward", "Hit_A", "Interact", "Jump_Start",
	"PickUp", "Sit_Chair_Idle", "Spellcast_Shoot", "Use_Item", "T-Pose"]
## Nomes KayKit que o jogo chama e que o modelo novo já tem de fábrica.
const NATIVE_ALIASES := {"Idle": "Idle", "Walking_A": "Walk", "Running_A": "Run"}

## osso do AAA Hunt -> osso KayKit de origem ("" = segue o pai)
const BONE_MAP := {"Hips": "hips", "Spine": "spine", "Chest": "chest", "Neck": "", "Head": "head",
	"UpperArm_L": "upperarm.l", "LowerArm_L": "lowerarm.l", "Hand_L": "wrist.l",
	"UpperArm_R": "upperarm.r", "LowerArm_R": "lowerarm.r", "Hand_R": "wrist.r",
	"UpperLeg_L": "upperleg.l", "LowerLeg_L": "lowerleg.l", "Foot_L": "foot.l",
	"UpperLeg_R": "upperleg.r", "LowerLeg_R": "lowerleg.r", "Foot_R": "foot.r"}
## osso -> filho que dá a direção do osso (alvo e origem)
const TARGET_DIR_CHILD := {"Hips": "Spine", "Spine": "Chest", "Chest": "Neck", "Neck": "Head",
	"UpperArm_L": "LowerArm_L", "LowerArm_L": "Hand_L", "UpperArm_R": "LowerArm_R", "LowerArm_R": "Hand_R",
	"UpperLeg_L": "LowerLeg_L", "LowerLeg_L": "Foot_L", "UpperLeg_R": "LowerLeg_R", "LowerLeg_R": "Foot_R"}
const SOURCE_DIR_CHILD := {"hips": "spine", "spine": "chest", "chest": "head",
	"upperarm.l": "lowerarm.l", "lowerarm.l": "wrist.l", "upperarm.r": "lowerarm.r", "lowerarm.r": "wrist.r",
	"upperleg.l": "lowerleg.l", "lowerleg.l": "foot.l", "upperleg.r": "lowerleg.r", "lowerleg.r": "foot.r"}
const FPS := 30.0

## Personagens trocados: nome KayKit -> modelos novos por perfil (m = masculino,
## f = feminino, n = neutro/encapuzado), em rodízio para não repetir.
const POOLS := {
	"Knight": {"m": ["01-fantasy-heroes/paladin", "10-elves-dwarves-orcs/dwarf-warrior", "01-fantasy-heroes/elf-blademaster", "01-fantasy-heroes/battlemage"],
		"f": ["10-elves-dwarves-orcs/dwarf-shieldmaiden", "10-elves-dwarves-orcs/elf-sentinel"],
		"n": ["01-fantasy-heroes/paladin", "10-elves-dwarves-orcs/elf-sentinel", "10-elves-dwarves-orcs/dwarf-warrior", "01-fantasy-heroes/battlemage", "01-fantasy-heroes/elf-blademaster"]},
	"Barbarian": {"m": ["01-fantasy-heroes/barbarian", "10-elves-dwarves-orcs/dwarf-smith", "10-elves-dwarves-orcs/orc-warrior", "01-fantasy-heroes/monk", "10-elves-dwarves-orcs/dwarf-miner", "10-elves-dwarves-orcs/orc-chieftain"],
		"f": ["10-elves-dwarves-orcs/dwarf-shieldmaiden", "01-fantasy-heroes/druid"],
		"n": ["01-fantasy-heroes/barbarian", "10-elves-dwarves-orcs/dwarf-smith", "10-elves-dwarves-orcs/orc-warrior", "01-fantasy-heroes/monk", "10-elves-dwarves-orcs/dwarf-miner", "10-elves-dwarves-orcs/orc-chieftain"]},
	"Mage": {"m": ["01-fantasy-heroes/wizard", "02-wizards-and-witches/alchemist-mage", "02-wizards-and-witches/archmage", "02-wizards-and-witches/fire-mage", "02-wizards-and-witches/storm-sorcerer", "10-elves-dwarves-orcs/elf-noble", "10-elves-dwarves-orcs/orc-shaman"],
		"f": ["01-fantasy-heroes/sorceress", "02-wizards-and-witches/potion-witch", "01-fantasy-heroes/cleric", "02-wizards-and-witches/crystal-seer", "10-elves-dwarves-orcs/elf-healer", "02-wizards-and-witches/hedge-witch", "02-wizards-and-witches/frost-mage", "02-wizards-and-witches/sea-witch", "02-wizards-and-witches/swamp-witch", "02-wizards-and-witches/wizard-apprentice"],
		"n": ["01-fantasy-heroes/sorceress", "01-fantasy-heroes/wizard", "02-wizards-and-witches/potion-witch", "02-wizards-and-witches/alchemist-mage", "01-fantasy-heroes/cleric", "02-wizards-and-witches/fire-mage", "02-wizards-and-witches/crystal-seer", "10-elves-dwarves-orcs/elf-noble"]},
	"Rogue": {"m": ["01-fantasy-heroes/bard", "10-elves-dwarves-orcs/orc-hunter", "01-fantasy-heroes/rogue", "01-fantasy-heroes/ranger"],
		"f": ["10-elves-dwarves-orcs/elf-archer", "01-fantasy-heroes/druid", "01-fantasy-heroes/rogue", "01-fantasy-heroes/ranger"],
		"n": ["01-fantasy-heroes/rogue", "01-fantasy-heroes/bard", "01-fantasy-heroes/ranger", "10-elves-dwarves-orcs/elf-archer", "10-elves-dwarves-orcs/orc-hunter", "01-fantasy-heroes/druid"]},
}
## Classe do jogador -> herói jogável.
const CLASS_MODELS := {"": "01-fantasy-heroes/paladin", "guerreiro": "01-fantasy-heroes/paladin",
	"mago": "01-fantasy-heroes/battlemage", "assassino": "01-fantasy-heroes/rogue",
	"necromante": "02-wizards-and-witches/shadow-warlock", "curandeiro": "01-fantasy-heroes/cleric",
	"arqueiro": "01-fantasy-heroes/ranger"}
## Palavras do nome exibido que indicam o perfil do personagem.
const FEMININE_WORDS := ["mercadora", "padeira", "guerreira", "arqueira", "maga", "ladina", "caçadora", "cacadora",
	"jardineira", "moradora", "ferreira", "aventureira", "exploradora", "viajante do norte", "atendente", "mestra",
	"lina", "sana", "lyra", "mina", "greta", "odete", "nina", "vera", "yuna", "nara", "lia", "mira", "rosa", "iara", "sora"]
const MASCULINE_WORDS := ["mercador", "padeiro", "guerreiro", "arqueiro", "mago", "ladino", "caçador", "cacador",
	"jardineiro", "morador", "ferreiro", "aventureiro", "explorador", "bárbaro", "barbaro", "cavaleiro", "patrulheiro",
	"mensageiro", "musico", "músico", "hospede", "hóspede", "aprendiz", "mestre", "borin", "rurik", "caio", "tomas",
	"tomás", "finn", "ivo", "onofre", "tom", "bram", "pip"]
## Ações que os NPCs usam (o protagonista recebe todas as de RETARGET_ANIMS).
const NPC_ANIMS := ["Sit_Chair_Idle", "Interact", "Use_Item", "Hit_A", "Death_A", "Death_B", "1H_Melee_Attack_Chop"]

var _src_ready := false
var _src_skel: Skeleton3D = null
var _src_ap: AnimationPlayer = null
var _src_prefix := ""
var _done_paths := {}
var _pool_next := {}
var retargeted_models := 0

static func model_path(rel: String) -> String:
	return AAA_DIR + rel + ".glb"

## Perfil (m/f/n) a partir do nome exibido em pt-BR.
static func profile_for(label: String) -> String:
	var words := label.to_lower().replace(",", " ").replace(".", " ").split(" ", false)
	for w in words:
		if FEMININE_WORDS.has(w):
			return "f"
	for w in words:
		if MASCULINE_WORDS.has(w):
			return "m"
	return "n"

## Modelo novo para um boneco KayKit (rodízio por perfil); se o pack não estiver
## no disco, devolve o caminho KayKit original para o jogo não ficar sem NPC.
func pick(kaykit_name: String, label := "") -> String:
	var fallback := "res://assets/models/kaykit/" + kaykit_name + ".glb"
	var pools: Dictionary = POOLS.get(kaykit_name, {})
	if pools.is_empty():
		return fallback
	var prof := profile_for(label)
	var pool: Array = pools.get(prof, pools["n"])
	var key := kaykit_name + "/" + prof
	var i := int(_pool_next.get(key, 0))
	for k in pool.size():
		var p := model_path(String(pool[(i + k) % pool.size()]))
		if ResourceLoader.exists(p):
			_pool_next[key] = (i + k + 1) % pool.size()
			return p
	return fallback

static func is_new_character(path: String) -> bool:
	return path.begins_with(AAA_DIR) and (path.contains("/01-fantasy-heroes/") or path.contains("/02-wizards-and-witches/") or path.contains("/10-elves-dwarves-orcs/"))

func class_model(cls: String) -> String:
	var p := model_path(String(CLASS_MODELS.get(cls, CLASS_MODELS[""])))
	return p if ResourceLoader.exists(p) else ""

static func _find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n as AnimationPlayer
	for c in n.get_children():
		var r := _find_anim(c)
		if r != null:
			return r
	return null

static func _find_skel(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n as Skeleton3D
	for c in n.get_children():
		var r := _find_skel(c)
		if r != null:
			return r
	return null

func _load_source() -> bool:
	if _src_ready:
		return _src_skel != null
	_src_ready = true
	if not ResourceLoader.exists(KAYKIT_SOURCE):
		return false
	var ps := load(KAYKIT_SOURCE) as PackedScene
	if ps == null:
		return false
	var inst := ps.instantiate()
	_src_skel = _find_skel(inst)
	_src_ap = _find_anim(inst)
	if _src_skel == null or _src_ap == null:
		_src_skel = null
		inst.free()
		return false
	_src_prefix = String(_src_ap.get_node(_src_ap.root_node).get_path_to(_src_skel))
	# guardamos só o esqueleto e o player (soltos da cena de origem)
	return true

## Garante as animações no AnimationPlayer do modelo novo. A biblioteca do
## arquivo importado é compartilhada, então cada ação é feita uma vez por
## arquivo; full = todas as ações do protagonista, senão só as dos NPCs.
func apply(inst: Node, path: String, full := false) -> void:
	var ap := _find_anim(inst)
	var skel := _find_skel(inst)
	if ap == null or skel == null:
		return
	var lib := ap.get_animation_library("")
	if lib == null:
		return
	if not _done_paths.has(path):
		_done_paths[path] = {}
		# apelidos com os nomes que o jogo usa (Idle/Walk/Run de fábrica, em loop)
		for alias in NATIVE_ALIASES:
			var nat := String(NATIVE_ALIASES[alias])
			if lib.has_animation(nat):
				var a := lib.get_animation(nat)
				a.loop_mode = Animation.LOOP_LINEAR
				if alias != nat and not lib.has_animation(alias):
					lib.add_animation(alias, a)
	if ap.has_animation("Idle"):
		ap.autoplay = "Idle"
	var done: Dictionary = _done_paths[path]
	var wanted: Array = RETARGET_ANIMS if full else NPC_ANIMS
	var missing := false
	for nm in wanted:
		if not done.has(nm):
			missing = true
			break
	if not missing or not _load_source():
		return
	var prefix := String(ap.get_node(ap.root_node).get_path_to(skel))
	var ctx := _target_ctx(skel)
	if ctx.is_empty():
		return
	for nm in wanted:
		if done.has(nm):
			continue
		done[nm] = true
		if not lib.has_animation(nm) and _src_ap.has_animation(nm):
			lib.add_animation(nm, _retarget(nm, ctx, prefix))
	retargeted_models = _done_paths.size()

func _global_rest(sk: Skeleton3D) -> Array:
	var out: Array = []
	out.resize(sk.get_bone_count())
	for b in sk.get_bone_count():
		var p := sk.get_bone_parent(b)
		var r := sk.get_bone_rest(b)
		out[b] = r if p < 0 else (out[p] as Transform3D) * r
	return out

func _target_ctx(tsk: Skeleton3D) -> Dictionary:
	var sgr := _global_rest(_src_skel)
	var tgr := _global_rest(tsk)
	var order: Array = [] # ossos do alvo em ordem de hierarquia (pai antes)
	for b in tsk.get_bone_count():
		order.append(b)
	var bones: Array = []
	var a_of := {}
	for b in order:
		var tname := tsk.get_bone_name(b)
		if not BONE_MAP.has(tname):
			return {}
		var sname := String(BONE_MAP[tname])
		var sidx := _src_skel.find_bone(sname) if sname != "" else -1
		if sname != "" and sidx < 0:
			return {}
		var tp := tsk.get_bone_parent(b)
		var align := Quaternion.IDENTITY
		if tp >= 0:
			align = a_of.get(tp, Quaternion.IDENTITY)
		if TARGET_DIR_CHILD.has(tname) and sname != "" and SOURCE_DIR_CHILD.has(sname) and tname != "Hips":
			var tc := tsk.find_bone(String(TARGET_DIR_CHILD[tname]))
			var sc := _src_skel.find_bone(String(SOURCE_DIR_CHILD[sname]))
			var td := ((tgr[tc] as Transform3D).origin - (tgr[b] as Transform3D).origin).normalized()
			var sd := ((sgr[sc] as Transform3D).origin - (sgr[sidx] as Transform3D).origin).normalized()
			if td.length() > 0.5 and sd.length() > 0.5:
				align = _arc(td, sd)
		a_of[b] = align
		bones.append({"t": b, "name": tname, "s": sidx, "tp": tp, "align": align,
			"t_rest_g": (tgr[b] as Transform3D).basis.get_rotation_quaternion(),
			"s_rest_inv": (sgr[sidx] as Transform3D).basis.get_rotation_quaternion().inverse() if sidx >= 0 else Quaternion.IDENTITY})
	var s_hips := _src_skel.find_bone("hips")
	var t_hips := tsk.find_bone("Hips")
	var sh: float = (sgr[s_hips] as Transform3D).origin.y
	var th: float = (tgr[t_hips] as Transform3D).origin.y
	return {"bones": bones, "s_hips": s_hips, "t_hips": t_hips, "ratio": th / maxf(0.01, sh),
		"s_hips_rest": (sgr[s_hips] as Transform3D).origin, "t_hips_rest": tsk.get_bone_rest(t_hips).origin,
		"t_hips_parent": tsk.get_bone_parent(t_hips)}

static func _arc(from: Vector3, to: Vector3) -> Quaternion:
	var d := from.dot(to)
	if d > 0.99999:
		return Quaternion.IDENTITY
	if d < -0.99999:
		var ax := Vector3.UP.cross(from)
		if ax.length() < 0.001:
			ax = Vector3.RIGHT.cross(from)
		return Quaternion(ax.normalized(), PI)
	return Quaternion(from.cross(to).normalized(), acos(clampf(d, -1.0, 1.0)))

## Pose global (rotação e posição) de cada osso de origem num instante.
func _src_globals(anim: Animation, t: float, tracks: Dictionary) -> Array:
	var n := _src_skel.get_bone_count()
	var rot: Array = []
	var pos: Array = []
	rot.resize(n)
	pos.resize(n)
	for b in n:
		var rest := _src_skel.get_bone_rest(b)
		var lq := rest.basis.get_rotation_quaternion()
		var lp := rest.origin
		var tr: Array = tracks.get(b, [-1, -1])
		if int(tr[0]) >= 0:
			lq = anim.rotation_track_interpolate(int(tr[0]), t)
		if int(tr[1]) >= 0:
			lp = anim.position_track_interpolate(int(tr[1]), t)
		var p := _src_skel.get_bone_parent(b)
		if p < 0:
			rot[b] = lq
			pos[b] = lp
		else:
			rot[b] = (rot[p] as Quaternion) * lq
			pos[b] = (pos[p] as Vector3) + (rot[p] as Quaternion) * lp
	return [rot, pos]

var _src_cache := {}
## Poses globais da animação de origem a 30 quadros/s (calculadas uma vez).
func _src_frames(nm: String) -> Array:
	if _src_cache.has(nm):
		return _src_cache[nm]
	var src := _src_ap.get_animation(nm)
	var tracks := {}
	for b in _src_skel.get_bone_count():
		var path := NodePath(_src_prefix + ":" + _src_skel.get_bone_name(b))
		tracks[b] = [src.find_track(path, Animation.TYPE_ROTATION_3D), src.find_track(path, Animation.TYPE_POSITION_3D)]
	var frames: Array = []
	var n := maxi(1, int(ceil(src.length * FPS)))
	for f in n + 1:
		var t := minf(src.length, float(f) / FPS)
		frames.append([t, _src_globals(src, t, tracks)])
	_src_cache[nm] = frames
	return frames

func _retarget(nm: String, ctx: Dictionary, prefix: String) -> Animation:
	var src := _src_ap.get_animation(nm)
	var out := Animation.new()
	out.length = src.length
	out.loop_mode = src.loop_mode
	if nm in ["Sit_Chair_Idle", "Blocking", "Interact", "Use_Item"]:
		out.loop_mode = Animation.LOOP_LINEAR
	var rt := {}
	for bd in ctx["bones"]:
		var ti := out.add_track(Animation.TYPE_ROTATION_3D)
		out.track_set_path(ti, NodePath(prefix + ":" + String(bd["name"])))
		rt[int(bd["t"])] = ti
	var pt := out.add_track(Animation.TYPE_POSITION_3D)
	out.track_set_path(pt, NodePath(prefix + ":Hips"))
	for fr in _src_frames(nm):
		var t: float = fr[0]
		var srot: Array = fr[1][0]
		var spos: Array = fr[1][1]
		var tglob := {}
		var delta_of := {}
		for bd in ctx["bones"]:
			var b := int(bd["t"])
			var tp := int(bd["tp"])
			var delta := Quaternion.IDENTITY
			if int(bd["s"]) >= 0:
				delta = (srot[int(bd["s"])] as Quaternion) * (bd["s_rest_inv"] as Quaternion)
			elif tp >= 0:
				delta = delta_of[tp]
			delta_of[b] = delta
			var gq: Quaternion = (delta * (bd["align"] as Quaternion) * (bd["t_rest_g"] as Quaternion)).normalized()
			tglob[b] = gq
			var lq := gq if tp < 0 else ((tglob[tp] as Quaternion).inverse() * gq).normalized()
			out.rotation_track_insert_key(int(rt[b]), t, lq)
		var hp: Vector3 = ctx["t_hips_rest"] + ((spos[int(ctx["s_hips"])] as Vector3) - (ctx["s_hips_rest"] as Vector3)) * float(ctx["ratio"])
		out.position_track_insert_key(pt, t, hp)
	return out

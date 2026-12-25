class_name CombatUnit
extends RefCounted

## Represents a persistent squad member (for player team) or wave enemy/boss.
## Supports Cross-Era Evolution: evolving upgrades archetype & stats while
## preserving ancestral traits and accumulating Evolution Tier bonuses!

var uid: int = 0
var squad_slot: int = -1 # Permanent Armory loadout slot index (0..7) for friendly units
var def_id: String = ""
var unit_name: String = ""
var team: int = 0 # 0 = player, 1 = enemy
var era: int = 0
var role: String = "front" # "front", "mid", "back"
var visual: String = "neanderthal"
var desc: String = ""
var is_boss: bool = false

var traits: Array[String] = []
var power_ids: Array[String] = []
var power_cooldowns: Dictionary = {} # power_id -> seconds remaining
var evolution_tier: int = 0
var lineage_origin: String = ""

var base_hp: float = 100.0
var base_atk: float = 15.0
var base_atk_speed: float = 1.0
var attack_range: float = 60.0
var move_speed: float = 95.0
var projectile_type: String = "melee"
var heal_ratio: float = 0.0
var shield_grant: float = 0.0
var cleave: bool = false
var splash: float = 0.0

var color: Color = Color.WHITE
var accent: Color = Color.GRAY

# Live combat stats
var max_hp: float = 100.0
var hp: float = 100.0
var max_shield: float = 0.0
var shield: float = 0.0
var atk: float = 15.0
var atk_speed: float = 1.0

var pos: Vector2 = Vector2.ZERO
var home_pos: Vector2 = Vector2.ZERO
var attack_timer: float = 0.0
var stun_timer: float = 0.0
var burn_timer: float = 0.0
var burn_dps: float = 0.0
var hit_flash: float = 0.0
var attack_anim: float = 0.0
var cast_power_flash: float = 0.0
var in_combat_range: bool = false
var anim_phase: float = 0.0
var is_moving: bool = false
var move_cycle: float = 0.0
var dust_timer: float = 0.0
var laugh_timer: float = 0.0
var laugh_text: String = ""
var alive: bool = true

static var _next_uid: int = 1


static func create_from_def(def: Dictionary, unit_team: int, wave_scale_hp: float = 1.0, wave_scale_atk: float = 1.0) -> CombatUnit:
	var u: CombatUnit = CombatUnit.new()
	u.uid = _next_uid
	_next_uid += 1
	u.team = unit_team
	u.apply_definition(def, false)
	u.base_hp *= wave_scale_hp
	u.base_atk *= wave_scale_atk
	u.max_hp = u.base_hp
	u.hp = u.max_hp
	u.atk = u.base_atk
	u.atk_speed = u.base_atk_speed
	u.lineage_origin = u.unit_name
	u.anim_phase = randf() * TAU
	return u


func apply_definition(def: Dictionary, preserve_traits: bool) -> void:
	def_id = String(def.get("id", "unknown"))
	unit_name = String(def.get("name", "Unit"))
	era = int(def.get("era", era))
	role = String(def.get("role", "front"))
	visual = String(def.get("visual", "neanderthal"))
	desc = String(def.get("desc", "Era combatant."))
	is_boss = bool(def.get("is_boss", false))
	if team == 0:
		power_ids = GameDatabase.get_unit_power_ids(def_id)
		for pid in power_ids:
			if not power_cooldowns.has(pid):
				power_cooldowns[pid] = 0.0

	base_hp = float(def.get("hp", 100.0))
	base_atk = float(def.get("atk", 15.0))
	base_atk_speed = float(def.get("atk_speed", 1.0))
	attack_range = float(def.get("range", 60.0))
	move_speed = float(def.get("move_speed", 95.0))
	projectile_type = String(def.get("projectile", "melee"))
	heal_ratio = float(def.get("heal_ratio", 0.0))
	shield_grant = float(def.get("shield_grant", 0.0))
	cleave = bool(def.get("cleave", false))
	splash = float(def.get("splash", 0.0))
	color = def.get("color", Color.WHITE)
	accent = def.get("accent", Color.GRAY)

	var new_traits: Array[String] = []
	var raw_traits: Array = def.get("traits", [])
	for t in raw_traits:
		new_traits.append(String(t))

	if preserve_traits:
		# Keep ancestral traits alongside newly evolved traits (up to 3 total)
		var merged: Array[String] = []
		for t in new_traits:
			if not merged.has(t):
				merged.append(t)
		for old_t in traits:
			if not merged.has(old_t) and merged.size() < 3:
				merged.append(old_t)
		traits = merged
	else:
		traits = new_traits


func evolve_into(def: Dictionary) -> void:
	evolution_tier += 1
	apply_definition(def, true)


func get_evolution_multiplier() -> float:
	return 1.0 + float(evolution_tier) * 0.25


func recalculate_stats(atk_mult: float, hp_mult: float, spd_mult: float, starting_shield_ratio: float, full_heal: bool, respite_heal_ratio: float = -1.0) -> void:
	var evo_mult: float = get_evolution_multiplier()
	var was_alive: bool = alive
	var hp_ratio: float = 1.0
	if max_hp > 0.0 and was_alive:
		hp_ratio = clampf(hp / max_hp, 0.0, 1.0)
	max_hp = maxf(10.0, base_hp * evo_mult * hp_mult)
	atk = maxf(1.0, base_atk * evo_mult * atk_mult)
	atk_speed = maxf(0.35, base_atk_speed * spd_mult)
	max_shield = max_hp * starting_shield_ratio
	if full_heal:
		hp = max_hp
		alive = true
		shield = max_shield
	elif respite_heal_ratio >= 0.0:
		# Between-wave attrition: living units get partial respite heal; KO'd warriors rally bruised
		if was_alive:
			hp = minf(max_hp, maxf(1.0, max_hp * hp_ratio) + max_hp * respite_heal_ratio)
			shield = max_shield
		else:
			alive = true
			hp = max_hp * clampf(respite_heal_ratio + 0.14, 0.32, 0.65)
			shield = max_shield * 0.5
	else:
		# Mid-battle live stat upgrade: preserve exact alive/KO state and HP ratio
		if was_alive:
			hp = clampf(max_hp * hp_ratio, 1.0, max_hp)
			shield = minf(shield, max_shield)
		else:
			hp = 0.0
			shield = 0.0
	if full_heal or respite_heal_ratio >= 0.0:
		stun_timer = 0.0
		burn_timer = 0.0
		burn_dps = 0.0


func has_trait(trait_id: String) -> bool:
	return traits.has(trait_id)


func get_display_title() -> String:
	if evolution_tier > 0:
		return "%s +%d" % [unit_name, evolution_tier]
	return unit_name


func get_power_cd(power_id: String) -> float:
	return maxf(0.0, float(power_cooldowns.get(power_id, 0.0)))


func is_power_ready(power_id: String) -> bool:
	return alive and power_ids.has(power_id) and get_power_cd(power_id) <= 0.0


func has_any_ready_power() -> bool:
	if not alive:
		return false
	for pid in power_ids:
		if get_power_cd(pid) <= 0.0:
			return true
	return false


func tick_powers(dt: float) -> void:
	for pid in power_ids:
		var left: float = float(power_cooldowns.get(pid, 0.0))
		if left > 0.0:
			power_cooldowns[pid] = maxf(0.0, left - dt)

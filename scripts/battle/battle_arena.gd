class_name BattleArena
extends Control

## Enhanced 2D Auto-Battler Arena.
## Renders bespoke painted Era backdrops with smooth crossfades, era-specific ambient
## atmosphere particles, outlined cel-shaded animated characters & bosses with squash/stretch,
## weapon slash smears, trailing damage bars, projectiles, Commander Skills, and VFX.

signal wave_cleared(wave: int, was_boss: bool)
signal squad_wiped(wave: int)
signal enemy_killed(biomass_drop: float, was_boss: bool)
signal loot_dropped(gold_drop: float)
signal ally_died(unit: CombatUnit)
signal skill_state_changed(cooldown_left: float, cooldown_total: float)
signal unit_clicked(unit: CombatUnit)
signal powers_changed

# Tight "Upgrade or Die" Age-Bump scaling curve:
# Every wave escalates firmly so coasting without upgrading gets you overwhelmed,
# Champions & Bosses pack real punch, and each new Era hits hard!
const ERA_BASE_HP_MULT: Array[float] = [1.0, 26.0, 950.0, 32000.0, 1200000.0, 48000000.0]
const ERA_BASE_ATK_MULT: Array[float] = [1.0, 5.2, 32.0, 180.0, 1080.0, 6800.0]
const ERA_HP_SPANS: Array[float] = [18.0, 28.0, 36.0, 44.0, 54.0, 68.0]
const ERA_ATK_SPANS: Array[float] = [6.2, 7.8, 9.2, 10.8, 12.6, 14.8]

const ERA_BG_PATHS: Array[String] = [
	"res://assets/backgrounds/era_0.jpg",
	"res://assets/backgrounds/era_1.jpg",
	"res://assets/backgrounds/era_2.jpg",
	"res://assets/backgrounds/era_3.jpg",
	"res://assets/backgrounds/era_4.jpg",
	"res://assets/backgrounds/era_5.jpg",
]

var current_era: int = 0
var prev_era: int = 0
var era_crossfade: float = 1.0
var current_env: int = 0
var prev_env: int = 0
var env_crossfade: float = 1.0
var lightning_flash: float = 0.0
var _lightning_cd: float = 4.5
var world_scroll_x: float = 0.0
var world_scroll_target: float = 0.0
var ground_props: Array[Dictionary] = []
var weather_drops: Array[Dictionary] = []
var sky_stars: Array[Dictionary] = []
var current_wave: int = 1

const ENV_VARIANTS: Array[Dictionary] = [
	{
		"name": "Golden Dawn",
		"tint": Color(1.06, 0.98, 0.90),
		"unit_light": Color(1.0, 0.88, 0.72),
		"flip": false,
		"zoom": 1.02,
		"pan": Vector2(0.0, 0.0),
		"sky_wash": Color(1.0, 0.72, 0.34, 0.10),
	},
	{
		"name": "Highland Ridge",
		"tint": Color(1.02, 1.04, 1.04),
		"unit_light": Color(0.95, 0.98, 1.0),
		"flip": true,
		"zoom": 1.04,
		"pan": Vector2(0.04, 0.0),
		"sky_wash": Color(0.70, 0.88, 1.0, 0.07),
	},
	{
		"name": "Ember Dusk",
		"tint": Color(1.08, 0.76, 0.60),
		"unit_light": Color(1.0, 0.66, 0.42),
		"flip": false,
		"zoom": 1.03,
		"pan": Vector2(-0.04, 0.0),
		"sky_wash": Color(0.96, 0.34, 0.16, 0.16),
	},
	{
		"name": "Moonlit Night",
		"tint": Color(0.56, 0.66, 0.90),
		"unit_light": Color(0.68, 0.82, 1.0),
		"flip": true,
		"zoom": 1.03,
		"pan": Vector2(0.02, 0.0),
		"sky_wash": Color(0.06, 0.10, 0.24, 0.32),
	},
	{
		"name": "Tempest Front",
		"tint": Color(0.62, 0.70, 0.80),
		"unit_light": Color(0.76, 0.86, 0.98),
		"flip": true,
		"zoom": 1.04,
		"pan": Vector2(-0.03, 0.0),
		"sky_wash": Color(0.08, 0.12, 0.20, 0.28),
	},
	{
		"name": "Blood Eclipse",
		"tint": Color(0.88, 0.54, 0.56),
		"unit_light": Color(1.0, 0.56, 0.48),
		"flip": false,
		"zoom": 1.05,
		"pan": Vector2(0.0, 0.0),
		"sky_wash": Color(0.42, 0.05, 0.08, 0.28),
	},
]
var battle_active: bool = false
var is_paused: bool = false

var player_units: Array[CombatUnit] = []
var enemy_units: Array[CombatUnit] = []
var reinforcement_queue: Array[Dictionary] = []
var reinforcement_timer: float = 0.0
var wave_total_enemies: int = 0
var wave_enemies_slain: int = 0
var wave_elapsed: float = 0.0
var _frenzy_announced: bool = false
var hovered_unit: CombatUnit = null
var selected_unit: CombatUnit = null
var _mouse_pos: Vector2 = Vector2.ZERO
var _auto_power_tick: float = 0.0
var _ally_attack_counter: int = 0
var trait_counts: Dictionary = {}
var relics: Dictionary = {} # relic_id -> stacks

# In-run upgrade multipliers supplied by Main
var run_atk_mult: float = 1.0
var run_hp_mult: float = 1.0

# Commander Skill state
var skill_cooldown_left: float = 0.0
var skill_cooldown_total: float = 14.0
var warcry_timer: float = 0.0

# Loaded era backdrop & realistic unit/boss sprite textures
var era_textures: Array[Texture2D] = []
var unit_sprites: Dictionary = {} # sprite_key -> Texture2D

const SPRITE_KEYS: Array[String] = [
	"neanderthal_club", "bone_hunter", "rock_slinger", "fire_shaman", "cave_totemist",
	"cave_wolf", "rival_hunter", "phalanx_guard", "war_chariot", "oracle_priest",
	"iron_paladin", "arbalest", "alchemist", "dark_knight",
	"psionic_squid", "warp_weaver", "assimilator", "void_raider",
	"boss_mammoth", "boss_colossus", "boss_wyrm", "boss_dreadnought", "boss_orbital", "boss_leviathan",
]

# Visual FX collections
var projectiles: Array[Dictionary] = []
var beams: Array[Dictionary] = []
var floating_texts: Array[Dictionary] = []
var particles: Array[Dictionary] = []
var ambient_motes: Array[Dictionary] = []
var shockwaves: Array[Dictionary] = []
var slash_arcs: Array[Dictionary] = []
var hp_trails: Dictionary = {} # unit.uid -> trailing displayed HP ratio

var elapsed_time: float = 0.0
var shake_intensity: float = 0.0
var era_banner_timer: float = 0.0
var era_banner_title: String = ""
var era_banner_subtitle: String = ""
var wave_delay_timer: float = 0.0
var _pending_next_wave: bool = false
var _pending_wipe_taunt: bool = false
var _wipe_taunt_timer: float = 0.0

const ENEMY_LAUGH_LINES: Dictionary = {
	0: ["OOGA HAHA!", "HAHAHA!", "BONKED!", "MY CLUB BIGGER!", "PUNY TRIBE!"],
	1: ["HA HA HA!", "TOO EASY!", "BOW TO BRONZE!", "MWUHAHA!"],
	2: ["HAHAHA!", "FLESH WOUND!", "KNEEL!", "MWUHAHA!"],
	3: ["BWAHAHA!", "STEAMROLLED!", "HA HA HA!", "OBSOLETE!"],
	4: ["HA-HA-HA!", "TARGET ELIMINATED!", "TOO SLOW!", "MWUHAHA!"],
	5: ["HA-HA-HA!", "FUTILE!", "ILLOGICAL!", "BWAHAHA!"],
}


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(_on_arena_resized)
	mouse_exited.connect(func() -> void: hovered_unit = null; queue_redraw())
	_load_era_textures()
	_load_unit_sprites()
	_init_ambient_motes()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		_mouse_pos = mm.position
		hovered_unit = _find_unit_at_point(_mouse_pos, false)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if (hovered_unit != null and hovered_unit.team == 0) else Control.CURSOR_ARROW
		queue_redraw()
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var hit: CombatUnit = _find_unit_at_point(mb.position, true)
			if hit != null:
				if selected_unit == hit:
					# Clicking an already-selected friendly unit triggers its first ready power!
					for pid in hit.power_ids:
						if hit.is_power_ready(pid):
							trigger_unit_power(hit, pid)
							break
				selected_unit = hit
				unit_clicked.emit(hit)
				AudioManager.play_sfx("ui_click", -10.0, 0.04, 0.05)
				queue_redraw()


func _find_unit_at_point(pt: Vector2, player_only: bool) -> CombatUnit:
	var best: CombatUnit = null
	var best_d: float = INF
	var lists: Array = [player_units] if player_only else [player_units, enemy_units]
	for lst in lists:
		for u in lst:
			if not u.alive:
				continue
			var hit_r: float = 78.0 if u.is_boss else 42.0
			var center: Vector2 = u.pos + Vector2(0.0, -64.0 if u.is_boss else -30.0)
			var d: float = pt.distance_to(center)
			if d <= hit_r and d < best_d:
				best_d = d
				best = u
	return best


func _get_bounds() -> Vector2:
	var w: float = size.x if size.x >= 120.0 else 960.0
	var h: float = size.y if size.y >= 120.0 else 380.0
	return Vector2(w, h)


func _get_ground_band(area_h: float) -> Vector2:
	# Align unit feet (foot_pos.y = pos.y + 16) squarely onto the painted walkable floor (70%..93% of arena height)
	var top_y: float = maxf(76.0, area_h * 0.70 - 16.0)
	var bot_y: float = maxf(top_y + 34.0, minf(area_h * 0.93 - 16.0, area_h - 22.0))
	return Vector2(top_y, bot_y)


func _on_arena_resized() -> void:
	var b: Vector2 = _get_bounds()
	var band: Vector2 = _get_ground_band(b.y)
	var half_x: float = b.x * 0.48
	for u in player_units:
		u.pos.x = clampf(u.pos.x, 38.0, half_x)
		u.pos.y = clampf(u.pos.y, band.x, band.y)
		if u.home_pos == Vector2.ZERO:
			u.home_pos = u.pos
		u.home_pos.x = clampf(u.home_pos.x, 38.0, half_x)
		u.home_pos.y = clampf(u.home_pos.y, band.x, band.y)
	for e in enemy_units:
		e.pos.x = clampf(e.pos.x, 38.0, b.x + 120.0)
		e.pos.y = clampf(e.pos.y, band.x, band.y)
		e.home_pos.y = clampf(e.home_pos.y, band.x, band.y)
	queue_redraw()


func _load_era_textures() -> void:
	era_textures.clear()
	for p in ERA_BG_PATHS:
		if ResourceLoader.exists(p):
			var tex: Variant = load(p)
			if tex is Texture2D:
				era_textures.append(tex)
			else:
				era_textures.append(null)
		else:
			era_textures.append(null)


func _load_unit_sprites() -> void:
	unit_sprites.clear()
	for sk in SPRITE_KEYS:
		var path: String = "res://assets/sprites/" + sk + ".png"
		if ResourceLoader.exists(path):
			var tex: Variant = load(path)
			if tex is Texture2D:
				unit_sprites[sk] = tex


func _resolve_unit_sprite(u: CombatUnit) -> Dictionary:
	if unit_sprites.has(u.def_id):
		return {"tex": unit_sprites[u.def_id], "tint": Color.WHITE, "scale_mod": 1.0}
	match u.def_id:
		"bone_thrower":
			return {"tex": unit_sprites.get("rock_slinger", null), "tint": Color(0.95, 0.80, 0.72), "scale_mod": 0.96}
		"bronze_raider":
			return {"tex": unit_sprites.get("phalanx_guard", null), "tint": Color(0.96, 0.76, 0.68), "scale_mod": 0.98}
		"desert_archer":
			return {"tex": unit_sprites.get("war_chariot", null), "tint": Color(0.98, 0.80, 0.70), "scale_mod": 0.96}
		"war_hound":
			return {"tex": unit_sprites.get("cave_wolf", null), "tint": Color(1.0, 0.86, 0.64), "scale_mod": 0.94}
		"rogue_crossbow":
			return {"tex": unit_sprites.get("arbalest", null), "tint": Color(0.92, 0.72, 0.78), "scale_mod": 0.96}
		"hex_mage":
			return {"tex": unit_sprites.get("alchemist", null), "tint": Color(0.90, 0.74, 0.98), "scale_mod": 0.98}
		"steam_walker", "ironclad_trooper":
			return {"tex": unit_sprites.get("boss_colossus", null), "tint": Color(1.0, 0.84, 0.68) if u.team == 0 else Color(0.90, 0.72, 0.68), "scale_mod": 1.12}
		"trench_gunner", "steam_rifleman":
			return {"tex": unit_sprites.get("arbalest", null), "tint": Color(0.84, 0.92, 0.80) if u.team == 0 else Color(0.92, 0.76, 0.72), "scale_mod": 1.0}
		"tesla_medic", "arc_drone":
			return {"tex": unit_sprites.get("alchemist", null), "tint": Color(0.76, 0.94, 1.0) if u.team == 0 else Color(1.0, 0.76, 0.72), "scale_mod": 1.0}
		"exo_vanguard":
			return {"tex": unit_sprites.get("void_raider", null), "tint": Color(0.72, 0.92, 1.0), "scale_mod": 1.06}
		"laser_marine", "pirate_gunner":
			return {"tex": unit_sprites.get("void_raider", null), "tint": Color(0.68, 0.96, 1.0) if u.team == 0 else Color(1.0, 0.72, 0.82), "scale_mod": 0.98}
		"repair_drone", "turret_pod":
			return {"tex": unit_sprites.get("boss_orbital", null), "tint": Color(0.62, 0.96, 0.98) if u.team == 0 else Color(1.0, 0.72, 0.76), "scale_mod": 0.82}
		"bio_vanguard":
			return {"tex": unit_sprites.get("dark_knight", null), "tint": Color(1.0, 0.78, 0.82), "scale_mod": 1.08}
		"phaser_captain":
			return {"tex": unit_sprites.get("void_raider", null), "tint": Color(1.0, 0.94, 0.66), "scale_mod": 1.0}
		"rift_stalker":
			return {"tex": unit_sprites.get("psionic_squid", null), "tint": Color(1.0, 0.72, 0.88), "scale_mod": 0.98}
		"quantum_wraith":
			return {"tex": unit_sprites.get("warp_weaver", null), "tint": Color(1.0, 0.70, 0.84), "scale_mod": 0.98}
		# Unlockable Rogue Class (MELEE Assassins)
		"flint_stalker":
			return {"tex": unit_sprites.get("bone_hunter", null), "tint": Color(1.0, 0.76, 0.74), "scale_mod": 0.94}
		"bronze_assassin":
			return {"tex": unit_sprites.get("phalanx_guard", null), "tint": Color(1.0, 0.78, 0.62), "scale_mod": 0.92}
		"nightblade_rogue":
			return {"tex": unit_sprites.get("dark_knight", null), "tint": Color(0.76, 0.68, 1.0), "scale_mod": 0.92}
		"clockwork_cutthroat":
			return {"tex": unit_sprites.get("arbalest", null), "tint": Color(1.0, 0.76, 0.56), "scale_mod": 0.94}
		"phase_assassin":
			return {"tex": unit_sprites.get("void_raider", null), "tint": Color(0.68, 0.86, 1.0), "scale_mod": 0.94}
		"cloak_operative":
			return {"tex": unit_sprites.get("void_raider", null), "tint": Color(1.0, 0.64, 0.88), "scale_mod": 0.95}
		# Unlockable Mage Class (RANGED AoE Spellcasters)
		"ash_mystic":
			return {"tex": unit_sprites.get("fire_shaman", null), "tint": Color(1.0, 0.72, 1.0), "scale_mod": 0.98}
		"sun_pyromancer":
			return {"tex": unit_sprites.get("oracle_priest", null), "tint": Color(1.0, 0.86, 0.62), "scale_mod": 1.0}
		"archmage":
			return {"tex": unit_sprites.get("alchemist", null), "tint": Color(0.84, 0.68, 1.0), "scale_mod": 1.02}
		"aether_arcanist":
			return {"tex": unit_sprites.get("alchemist", null), "tint": Color(0.64, 0.92, 1.0), "scale_mod": 1.02}
		"nova_psion":
			return {"tex": unit_sprites.get("psionic_squid", null), "tint": Color(0.92, 0.74, 1.0), "scale_mod": 1.0}
		"subspace_magus":
			return {"tex": unit_sprites.get("warp_weaver", null), "tint": Color(0.82, 0.94, 1.0), "scale_mod": 1.04}
		_:
			return {"tex": unit_sprites.get("neanderthal_club", null), "tint": Color.WHITE, "scale_mod": 1.0}


func reload_textures() -> void:
	_load_era_textures()
	_load_unit_sprites()
	queue_redraw()


func _init_ambient_motes() -> void:
	ambient_motes.clear()
	for _i in range(42):
		ambient_motes.append({
			"nx": randf(),
			"ny": randf(),
			"size": randf_range(1.6, 4.2),
			"speed": randf_range(0.03, 0.14),
			"phase": randf() * TAU,
		})
	weather_drops.clear()
	for _w in range(68):
		weather_drops.append({
			"nx": randf(),
			"ny": randf(),
			"len": randf_range(9.0, 22.0),
			"spd": randf_range(0.55, 1.15),
			"phase": randf() * TAU,
		})
	sky_stars.clear()
	for _s in range(55):
		sky_stars.append({
			"nx": randf(),
			"ny": randf_range(0.03, 0.44),
			"r": randf_range(0.8, 2.0),
			"p": randf() * TAU,
		})
	ground_props.clear()
	for _g in range(22):
		ground_props.append({
			"x": randf() * 1400.0,
			"ny": randf_range(0.70, 0.95),
			"w": randf_range(10.0, 28.0),
			"h": randf_range(4.0, 11.0),
			"kind": randi() % 3,
		})


func show_era_banner(era_idx: int) -> void:
	var era_data: Dictionary = GameDatabase.get_era(era_idx)
	era_banner_title = String(era_data["name"])
	era_banner_subtitle = String(era_data["subtitle"])
	era_banner_timer = 3.2
	shake_intensity = 5.5
	queue_redraw()


func setup_wave(wave: int, era_idx: int, squad: Array[CombatUnit], active_relics: Dictionary, atk_bonus_mult: float, hp_bonus_mult: float, full_heal: bool = true, respite_heal_ratio: float = 0.28) -> void:
	current_wave = wave
	var era_changed: bool = (era_idx != current_era)
	if era_changed:
		prev_era = current_era
		era_crossfade = 0.0
	elif wave == 1:
		world_scroll_x = 0.0
		world_scroll_target = 0.0
	current_era = era_idx

	# Pick dynamic background variant (rotates every 3 waves; Stormfront on Champions; Blood Eclipse on Bosses!)
	var next_env: int = 0
	if GameDatabase.is_boss_wave(wave, era_idx):
		next_env = 5
	elif GameDatabase.is_champion_wave(wave, era_idx):
		next_env = 4
	else:
		var rel_w: int = maxi(0, GameDatabase.get_wave_in_era(wave, era_idx) - 1)
		var cycle_idx: int = int(rel_w / 3)
		next_env = (cycle_idx + era_idx) % 5
	if next_env != current_env or era_changed:
		prev_env = current_env
		current_env = next_env
		env_crossfade = 0.0
	player_units = squad
	relics = active_relics
	run_atk_mult = atk_bonus_mult
	run_hp_mult = hp_bonus_mult

	projectiles.clear()
	beams.clear()
	shockwaves.clear()
	slash_arcs.clear()
	hp_trails.clear()
	reinforcement_queue.clear()
	reinforcement_timer = 0.0
	wave_total_enemies = 0
	wave_enemies_slain = 0
	wave_elapsed = 0.0
	_frenzy_announced = false
	_ally_attack_counter = 0
	_pending_next_wave = false
	_pending_wipe_taunt = false
	_wipe_taunt_timer = 0.0
	wave_delay_timer = 0.0

	_recompute_traits()
	_refresh_skill_cooldown_cap()

	var bounds: Vector2 = _get_bounds()
	var area_w: float = bounds.x
	var area_h: float = bounds.y
	var band: Vector2 = _get_ground_band(area_h)
	var ground_top: float = band.x
	var ground_bot: float = band.y

	var atk_mult: float = _get_total_player_atk_mult()
	var hp_mult: float = _get_total_player_hp_mult()
	var spd_mult: float = _get_total_player_spd_mult()
	var shield_ratio: float = _get_starting_shield_ratio()

	var front_list: Array[CombatUnit] = []
	var mid_list: Array[CombatUnit] = []
	var back_list: Array[CombatUnit] = []
	for u in player_units:
		if u.role == "front" or u.role == "rogue":
			front_list.append(u)
		elif u.role == "mid":
			mid_list.append(u)
		else:
			back_list.append(u)

	_place_column(front_list, area_w * 0.36, ground_top, ground_bot, full_heal)
	_place_column(mid_list, area_w * 0.23, ground_top, ground_bot, full_heal)
	_place_column(back_list, area_w * 0.11, ground_top, ground_bot, full_heal)

	for u in player_units:
		var g_b: Dictionary = GameState.get_slot_gear_bonuses(u.squad_slot)
		var u_atk_mult: float = atk_mult * (1.0 + float(g_b["atk_pct"]) + (GameState.get_mage_atk_bonus() if u.role == "mage" else 0.0))
		var role_hp_mult: float = hp_mult * (1.0 + float(g_b["hp_pct"]))
		var u_spd_mult: float = spd_mult * (1.0 + float(g_b["spd_pct"]) + (GameState.get_rogue_speed_bonus() if u.role == "rogue" else 0.0))
		var u_shield_r: float = shield_ratio + float(g_b["shield_pct"])
		if u.role == "front":
			role_hp_mult *= 1.0 + 0.25 * float(_relic_stacks("ancestral_dna")) + 0.30 * float(_relic_stacks("phalanx_formation"))
		u.recalculate_stats(u_atk_mult, role_hp_mult, u_spd_mult, u_shield_r, full_heal, -1.0 if full_heal else respite_heal_ratio)
		u.attack_timer = randf_range(0.05, 0.35)
		hp_trails[u.uid] = clampf(u.hp / maxf(u.max_hp, 1.0), 0.0, 1.0)

	_spawn_enemies(wave, era_idx, area_w, ground_top, ground_bot)
	for e in enemy_units:
		hp_trails[e.uid] = 1.0

	battle_active = true
	AudioManager.play_era_music(era_idx)
	if era_changed and wave > 1:
		AudioManager.play_sfx("era_up", -7.0, 0.2, 0.0)
	if era_changed or wave == 1:
		show_era_banner(era_idx)
	queue_redraw()


func _place_column(units: Array[CombatUnit], col_x: float, top_y: float, bot_y: float, snap_pos: bool = true) -> void:
	var count: int = units.size()
	if count == 0:
		return
	for i in range(count):
		var t: float = 0.5 if count == 1 else float(i) / float(count - 1)
		var y: float = lerpf(top_y + 4.0, bot_y - 4.0, t)
		var x_jitter: float = ((i % 2) * 2.0 - 1.0) * 18.0 if count > 1 else 0.0
		var target_pt: Vector2 = Vector2(col_x + x_jitter, y)
		units[i].home_pos = target_pt
		if snap_pos or units[i].pos == Vector2.ZERO:
			units[i].pos = target_pt
		else:
			units[i].pos.y = clampf(units[i].pos.y, top_y, bot_y)


func _pick_open_lane_y(existing: Array[CombatUnit], ref_x: float, band: Vector2) -> float:
	# Sample 5 vertical depth lanes across the floor and pick the least crowded one near ref_x!
	var best_y: float = lerpf(band.x + 5.0, band.y - 5.0, 0.5)
	var best_score: float = -1.0
	for li in range(5):
		var frac: float = float(li) / 4.0
		var cand_y: float = lerpf(band.x + 5.0, band.y - 5.0, frac)
		var min_d: float = 9999.0
		for u in existing:
			if not u.alive:
				continue
			var dx: float = (u.pos.x - ref_x) * 0.55
			var dy: float = (u.pos.y - cand_y) * 1.8
			var d: float = sqrt(dx * dx + dy * dy)
			if d < min_d:
				min_d = d
		var score: float = min_d + randf_range(-4.0, 4.0)
		if score > best_score:
			best_score = score
			best_y = cand_y
	return best_y


func _spawn_enemies(wave: int, era_idx: int, area_w: float, ground_top: float, ground_bot: float) -> void:
	enemy_units.clear()
	reinforcement_queue.clear()
	wave_enemies_slain = 0

	var is_boss_wave: bool = GameDatabase.is_boss_wave(wave, era_idx)
	var is_champion_wave: bool = GameDatabase.is_champion_wave(wave, era_idx)
	var era_len: int = GameDatabase.get_era_wave_count(era_idx)
	var rel_idx: int = maxi(0, GameDatabase.get_wave_in_era(wave, era_idx) - 1)
	var progress: float = float(rel_idx) / maxf(1.0, float(era_len - 1))
	var overtime: int = maxi(0, rel_idx - (era_len - 1))

	var e_clamp: int = clampi(era_idx, 0, ERA_HP_SPANS.size() - 1)
	var base_hp_m: float = ERA_BASE_HP_MULT[e_clamp]
	var base_atk_m: float = ERA_BASE_ATK_MULT[e_clamp]
	var hp_span: float = ERA_HP_SPANS[e_clamp]
	var atk_span: float = ERA_ATK_SPANS[e_clamp]
	# Crisp Wave 1-2 ramp: W1 is winnable with unit powers, W2+ punishes not upgrading!
	var opener_hp: float = 0.65 if wave == 1 else (0.84 if wave == 2 else 1.0)
	var opener_atk: float = 0.68 if wave == 1 else (0.86 if wave == 2 else 1.0)

	var hp_scale: float = base_hp_m * pow(hp_span, minf(progress, 1.0)) * pow(1.38, float(overtime)) * opener_hp
	var atk_scale: float = base_atk_m * pow(atk_span, minf(progress, 1.0)) * pow(1.25, float(overtime)) * opener_atk

	var pool: Array = GameDatabase.ENEMY_POOLS.get(era_idx, GameDatabase.ENEMY_POOLS[0])
	if is_boss_wave:
		# Fight through vanguard packs as you march up to the climactic Epoch Boss!
		var initial_vanguard: int = 2
		for i in range(initial_vanguard):
			var def: Dictionary = pool[i % pool.size()]
			var minion: CombatUnit = CombatUnit.create_from_def(def, 1, hp_scale * 0.72, atk_scale * 0.74)
			var y: float = lerpf(ground_top + 6.0, ground_bot - 6.0, 0.30 if i == 0 else 0.72)
			minion.pos = Vector2(area_w + 18.0 + float(i) * 28.0, y)
			minion.home_pos = minion.pos
			minion.attack_timer = randf_range(0.3, 0.7)
			enemy_units.append(minion)

		var pre_boss_count: int = clampi(2 + era_idx, 2, 5)
		for _p in range(pre_boss_count):
			reinforcement_queue.append({
				"def": pool[randi() % pool.size()],
				"hp_scale": hp_scale * 0.72,
				"atk_scale": atk_scale * 0.74,
				"is_alpha": false,
				"is_boss": false,
			})

		# Epoch Boss stomps in for the climax (true upgrade-check boss!)
		var boss_def: Dictionary = GameDatabase.BOSSES.get(era_idx, GameDatabase.BOSSES[0])
		reinforcement_queue.append({
			"def": boss_def,
			"hp_scale": hp_scale * 1.65,
			"atk_scale": atk_scale * 1.30,
			"is_alpha": false,
			"is_boss": true,
		})
		var boss_escorts: int = clampi(2 + era_idx, 2, 5)
		for _e in range(boss_escorts):
			reinforcement_queue.append({
				"def": pool[randi() % pool.size()],
				"hp_scale": hp_scale * 0.68,
				"atk_scale": atk_scale * 0.72,
				"is_alpha": false,
				"is_boss": false,
			})
		reinforcement_timer = 2.6
	else:
		# Escalating marching wave packs: 5 foes on W1 -> 18 max (Alpha Champions pack extra punch!)
		var total_count: int = clampi(5 + int(float(rel_idx) * 0.65) + era_idx + (2 if is_champion_wave else 0), 5, 18)
		var vanguard_count: int = mini(total_count, 2 if wave <= 2 else 3)
		for i in range(vanguard_count):
			var def: Dictionary = pool[randi() % pool.size()]
			var enemy: CombatUnit = CombatUnit.create_from_def(def, 1, hp_scale, atk_scale)
			var t: float = 0.5 if vanguard_count == 1 else float(i) / float(vanguard_count - 1)
			var y: float = lerpf(ground_top + 6.0, ground_bot - 4.0, t)
			# First pack marches in from the right edge in a clean staggered formation
			var start_x: float = (area_w * 0.80 if wave == 1 else area_w + 18.0) + float(i) * 48.0
			enemy.pos = Vector2(start_x, y)
			enemy.home_pos = enemy.pos
			enemy.attack_timer = randf_range(0.25, 0.75)
			enemy_units.append(enemy)

		var reinf_count: int = maxi(0, total_count - vanguard_count)
		var alpha_slot: int = maxi(0, reinf_count - 3) if is_champion_wave else -1
		for r_idx in range(reinf_count):
			var is_a: bool = (r_idx == alpha_slot)
			reinforcement_queue.append({
				"def": pool[randi() % pool.size()],
				"hp_scale": hp_scale * (2.10 if is_a else 1.0),
				"atk_scale": atk_scale * (1.45 if is_a else 1.0),
				"is_alpha": is_a,
				"is_boss": false,
			})
		reinforcement_timer = 2.8

	wave_total_enemies = enemy_units.size() + reinforcement_queue.size()


func _spawn_reinforcement_surge(batch_size: int) -> void:
	var bounds: Vector2 = _get_bounds()
	var band: Vector2 = _get_ground_band(bounds.y)
	for k in range(batch_size):
		if reinforcement_queue.is_empty():
			break
		var spec: Dictionary = reinforcement_queue.pop_front()
		var enemy: CombatUnit = CombatUnit.create_from_def(spec["def"], 1, float(spec["hp_scale"]), float(spec["atk_scale"]))
		var is_a: bool = bool(spec.get("is_alpha", false))
		var is_b: bool = bool(spec.get("is_boss", false))
		if is_a:
			enemy.unit_name = "Alpha " + enemy.unit_name
			shake_intensity = maxf(shake_intensity, 4.5)
			_spawn_floating_text(Vector2(bounds.x * 0.68, band.x - 14.0), "ALPHA CHAMPION!", Color(1.0, 0.62, 0.22), true)
		elif is_b:
			shake_intensity = maxf(shake_intensity, 9.5)
			AudioManager.play_sfx("era_up", -7.5, 0.2, 0.0)
			_spawn_floating_text(Vector2(bounds.x * 0.62, band.x - 16.0), "EPOCH BOSS: " + enemy.unit_name.to_upper() + "!", Color(1.0, 0.34, 0.30), true)
		var sx: float = bounds.x + 24.0 + float(k) * 48.0
		var sy: float = lerpf(band.x + 6.0, band.y - 4.0, 0.50) if is_b else _pick_open_lane_y(enemy_units, sx, band)
		enemy.pos = Vector2(sx, sy)
		enemy.home_pos = enemy.pos
		enemy.attack_timer = randf_range(0.25, 0.65)
		enemy_units.append(enemy)
		hp_trails[enemy.uid] = 1.0
		_spawn_burst(Vector2(bounds.x - 12.0, sy), enemy.accent, 12 if is_b else 6)


func _recompute_traits() -> void:
	trait_counts.clear()
	for u in player_units:
		for t in u.traits:
			trait_counts[t] = int(trait_counts.get(t, 0)) + 1


func get_trait_counts() -> Dictionary:
	_recompute_traits()
	return trait_counts


func _trait_level(trait_id: String) -> int:
	return int(trait_counts.get(trait_id, 0))


func _relic_stacks(relic_id: String) -> int:
	return int(relics.get(relic_id, 0))


func _get_active_synergy_count() -> int:
	var active: int = 0
	for tid in trait_counts:
		if int(trait_counts[tid]) >= 2:
			active += 1
	return active


func _get_total_player_atk_mult() -> float:
	var base: float = GameState.get_atk_multiplier(current_era) * run_atk_mult
	var relic_bonus: float = 0.0
	relic_bonus += 0.20 * float(current_era + 1) * float(_relic_stacks("first_club"))
	relic_bonus += 0.08 * float(player_units.size()) * float(_relic_stacks("pack_mentality"))
	relic_bonus += 0.22 * float(_relic_stacks("obsidian_edge"))
	relic_bonus += 0.14 * float(_relic_stacks("sun_chariot_wheels"))
	relic_bonus += 0.22 * float(_relic_stacks("crusader_oath"))
	relic_bonus += 0.32 * float(_relic_stacks("atomic_reactor"))
	relic_bonus += 0.18 * float(_relic_stacks("nanite_infusion"))
	relic_bonus += 0.18 * float(_relic_stacks("psionic_singularity"))
	relic_bonus += 0.14 * float(_relic_stacks("wolf_pack_howl"))
	relic_bonus += 0.14 * float(_relic_stacks("fire_hardened_tips"))
	relic_bonus += 0.16 * float(_relic_stacks("grav_well"))
	relic_bonus += 0.15 * float(_get_active_synergy_count()) * float(_relic_stacks("starfleet_doctrine"))
	relic_bonus += 0.14 * float(_get_active_synergy_count()) * float(_relic_stacks("cave_paintings"))
	return base * (1.0 + relic_bonus)


func _get_total_player_hp_mult() -> float:
	var base: float = GameState.get_hp_multiplier(current_era) * run_hp_mult
	var relic_bonus: float = 0.0
	relic_bonus += 0.08 * float(player_units.size()) * float(_relic_stacks("pack_mentality"))
	relic_bonus += 0.10 * float(_relic_stacks("expand_warband"))
	relic_bonus += 0.28 * float(_relic_stacks("bronze_bulwark"))
	relic_bonus += 0.22 * float(_relic_stacks("mammoth_hide"))
	relic_bonus += 0.22 * float(_relic_stacks("crusader_oath"))
	relic_bonus += 0.25 * float(_relic_stacks("cryo_stasis_cells"))
	relic_bonus += 0.26 * float(_relic_stacks("stone_cairn"))
	relic_bonus += 0.15 * float(_relic_stacks("thorns_carapace"))
	relic_bonus += 0.18 * float(_relic_stacks("nanite_infusion"))
	relic_bonus += 0.15 * float(_get_active_synergy_count()) * float(_relic_stacks("starfleet_doctrine"))
	relic_bonus += 0.14 * float(_get_active_synergy_count()) * float(_relic_stacks("cave_paintings"))
	return base * (1.0 + relic_bonus)


func _get_total_player_spd_mult() -> float:
	var mult: float = 1.0 + GameState.get_chrono_atk_speed_bonus()
	var swarm_lvl: int = _trait_level("swarm")
	if swarm_lvl >= 4:
		mult += 0.45
	elif swarm_lvl >= 2:
		mult += 0.20
	var adrenal: int = _relic_stacks("adrenal_surge")
	if adrenal > 0:
		mult += 0.18 * float(adrenal)
	var frenzy: int = _relic_stacks("alchemical_frenzy")
	if frenzy > 0:
		mult += 0.18 * float(frenzy)
	var apex: int = _relic_stacks("apex_swarm")
	if apex > 0:
		mult += 0.16 * float(apex)
	var chariot_spd: int = _relic_stacks("sun_chariot_wheels")
	if chariot_spd > 0:
		mult += 0.20 * float(chariot_spd)
	var steam_spd: int = _relic_stacks("steam_overpressure")
	if steam_spd > 0:
		mult += 0.22 * float(steam_spd)
	var banner_spd: int = _relic_stacks("warband_banner")
	if banner_spd > 0:
		mult += 0.10 * float(banner_spd)
	var wolf_spd: int = _relic_stacks("wolf_pack_howl")
	if wolf_spd > 0:
		mult += 0.18 * float(wolf_spd)
	var snare_spd: int = _relic_stacks("hunter_snare")
	if snare_spd > 0:
		mult += 0.12 * float(snare_spd)
	return mult


func _get_starting_shield_ratio() -> float:
	var ratio: float = GameState.get_meta_shield_ratio()
	var shield_lvl: int = _trait_level("shield")
	if shield_lvl >= 4:
		ratio += 0.60
	elif shield_lvl >= 2:
		ratio += 0.28
	var deflector: int = _relic_stacks("deflector_harmonics")
	if deflector > 0:
		ratio += 0.25 * float(deflector)
	var hide: int = _relic_stacks("mammoth_hide")
	if hide > 0:
		ratio += 0.20 * float(hide)
	var phal: int = _relic_stacks("phalanx_formation")
	if phal > 0:
		ratio += 0.18 * float(phal)
	var vstd: int = _relic_stacks("vanguard_standard")
	if vstd > 0:
		ratio += 0.15 * float(vstd)
	var nano: int = _relic_stacks("nanite_infusion")
	if nano > 0:
		ratio += 0.20 * float(nano)
	return ratio


func _refresh_skill_cooldown_cap() -> void:
	var era_data: Dictionary = GameDatabase.get_era(current_era)
	var base_cd: float = float(era_data["skill_cooldown"])
	var oc: int = _relic_stacks("warp_overclock")
	if oc > 0:
		base_cd *= pow(0.60, float(oc))
	var drums: int = _relic_stacks("shamanic_drums")
	if drums > 0:
		base_cd *= pow(0.70, float(drums))
	var siege: int = _relic_stacks("siege_engineering")
	if siege > 0:
		base_cd *= pow(0.70, float(siege))
	skill_cooldown_total = maxf(3.0, base_cd)
	skill_cooldown_left = minf(skill_cooldown_left, skill_cooldown_total)


func deploy_mid_wave_unit(u: CombatUnit) -> void:
	if u == null:
		return
	if not player_units.has(u):
		player_units.append(u)
	_recompute_traits()
	var bounds: Vector2 = _get_bounds()
	var area_w: float = bounds.x
	var band: Vector2 = _get_ground_band(bounds.y)
	var col_x: float = area_w * (0.36 if (u.role == "front" or u.role == "rogue") else (0.23 if u.role == "mid" else 0.11))
	var spawn_x: float = clampf(col_x + randf_range(-18.0, 18.0), 42.0, area_w * 0.46)
	var spawn_pt: Vector2 = Vector2(spawn_x, _pick_open_lane_y(player_units, spawn_x, band))
	u.pos = spawn_pt
	u.home_pos = spawn_pt
	var atk_mult: float = _get_total_player_atk_mult()
	var hp_mult: float = _get_total_player_hp_mult()
	var spd_mult: float = _get_total_player_spd_mult()
	var shield_ratio: float = _get_starting_shield_ratio()
	var g_b: Dictionary = GameState.get_slot_gear_bonuses(u.squad_slot)
	var u_atk_mult: float = atk_mult * (1.0 + float(g_b["atk_pct"]) + (GameState.get_mage_atk_bonus() if u.role == "mage" else 0.0))
	var role_hp_mult: float = hp_mult * (1.0 + float(g_b["hp_pct"]))
	var u_spd_mult: float = spd_mult * (1.0 + float(g_b["spd_pct"]) + (GameState.get_rogue_speed_bonus() if u.role == "rogue" else 0.0))
	var u_shield_r: float = shield_ratio + float(g_b["shield_pct"])
	if u.role == "front":
		role_hp_mult *= 1.0 + 0.25 * float(_relic_stacks("ancestral_dna")) + 0.30 * float(_relic_stacks("phalanx_formation"))
	u.recalculate_stats(u_atk_mult, role_hp_mult, u_spd_mult, u_shield_r, true)
	_spawn_burst(u.pos, Color(1.0, 0.90, 0.42), 16)
	_spawn_floating_text(u.pos + Vector2(0, -40), "REINFORCEMENT!", Color(1.0, 0.90, 0.42), true)
	queue_redraw()


func apply_live_stat_refresh(atk_bonus_mult: float, hp_bonus_mult: float) -> void:
	run_atk_mult = atk_bonus_mult
	run_hp_mult = hp_bonus_mult
	_recompute_traits()
	_refresh_skill_cooldown_cap()
	var atk_mult: float = _get_total_player_atk_mult()
	var hp_mult: float = _get_total_player_hp_mult()
	var spd_mult: float = _get_total_player_spd_mult()
	var shield_ratio: float = _get_starting_shield_ratio()
	for u in player_units:
		var g_b: Dictionary = GameState.get_slot_gear_bonuses(u.squad_slot)
		var u_atk_mult: float = atk_mult * (1.0 + float(g_b["atk_pct"]) + (GameState.get_mage_atk_bonus() if u.role == "mage" else 0.0))
		var role_hp_mult: float = hp_mult * (1.0 + float(g_b["hp_pct"]))
		var u_spd_mult: float = spd_mult * (1.0 + float(g_b["spd_pct"]) + (GameState.get_rogue_speed_bonus() if u.role == "rogue" else 0.0))
		var u_shield_r: float = shield_ratio + float(g_b["shield_pct"])
		if u.role == "front":
			role_hp_mult *= 1.0 + 0.25 * float(_relic_stacks("ancestral_dna")) + 0.30 * float(_relic_stacks("phalanx_formation"))
		u.recalculate_stats(u_atk_mult, role_hp_mult, u_spd_mult, u_shield_r, false)


func heal_squad_now(ratio: float = 0.45) -> void:
	for u in player_units:
		if u.alive:
			var amount: float = u.max_hp * ratio
			u.hp = minf(u.max_hp, u.hp + amount)
			_spawn_floating_text(u.pos + Vector2(0, -32), "+" + FormatUtil.format_num(amount), Color(0.35, 0.98, 0.50), false)
			_spawn_burst(u.pos, Color(0.35, 0.98, 0.50), 10)


func can_use_commander_skill() -> bool:
	return battle_active and not is_paused and skill_cooldown_left <= 0.0


func trigger_commander_skill() -> bool:
	if not can_use_commander_skill():
		return false
	var era_data: Dictionary = GameDatabase.get_era(current_era)
	var skill_type: String = String(era_data["skill_type"])
	var power_mult: float = 1.0 + 0.60 * float(_relic_stacks("warp_overclock")) + 0.45 * float(_relic_stacks("shamanic_drums"))

	var total_atk: float = 0.0
	for u in player_units:
		if u.alive:
			total_atk += u.atk
	total_atk = maxf(total_atk, 20.0)

	skill_cooldown_left = skill_cooldown_total
	shake_intensity = 10.5
	var bounds: Vector2 = _get_bounds()
	var area_w: float = bounds.x
	var area_h: float = bounds.y

	match skill_type:
		"warcry":
			warcry_timer = 5.0
			for u in player_units:
				if u.alive:
					var h: float = u.max_hp * 0.22 * power_mult
					u.hp = minf(u.max_hp, u.hp + h)
					_spawn_floating_text(u.pos + Vector2(0, -34), "+" + FormatUtil.format_num(h), Color(0.4, 1.0, 0.5), false)
					shockwaves.append({"pos": u.pos, "radius": 8.0, "max_radius": 88.0, "color": Color(0.98, 0.72, 0.22), "life": 0.48, "max_life": 0.48})
		"volley":
			for e in enemy_units:
				if e.alive:
					var dmg: float = total_atk * 1.45 * power_mult
					_apply_damage(null, e, dmg, false, Color(0.98, 0.78, 0.28))
					beams.append({"from": Vector2(e.pos.x - 130.0, 14.0), "to": e.pos, "color": Color(0.98, 0.80, 0.30), "width": 3.2, "life": 0.38, "max_life": 0.38})
			for u in player_units:
				if u.alive:
					u.shield += u.max_hp * 0.20 * power_mult
					u.max_shield = maxf(u.max_shield, u.shield)
		"trebuchet":
			for e in enemy_units:
				if e.alive:
					var dmg: float = total_atk * 1.85 * power_mult
					_apply_damage(null, e, dmg, true, Color(0.98, 0.46, 0.16))
					e.burn_timer = maxf(e.burn_timer, 4.0)
					e.burn_dps = maxf(e.burn_dps, total_atk * 0.22)
					shockwaves.append({"pos": e.pos, "radius": 10.0, "max_radius": 98.0, "color": Color(0.98, 0.45, 0.14), "life": 0.52, "max_life": 0.52})
					_spawn_burst(e.pos, Color(0.98, 0.54, 0.18), 16)
		"artillery":
			warcry_timer = 4.0
			for e in enemy_units:
				if e.alive:
					var dmg: float = total_atk * 2.0 * power_mult
					_apply_damage(null, e, dmg, true, Color(0.98, 0.68, 0.20))
					shockwaves.append({"pos": e.pos, "radius": 12.0, "max_radius": 112.0, "color": Color(0.98, 0.62, 0.18), "life": 0.52, "max_life": 0.52})
					_spawn_burst(e.pos, Color(0.98, 0.78, 0.26), 18)
		"orbital":
			beams.append({"from": Vector2(area_w * 0.74, 0.0), "to": Vector2(area_w * 0.74, area_h * 0.90), "color": Color(0.28, 0.90, 1.0), "width": 48.0, "life": 0.68, "max_life": 0.68})
			for e in enemy_units:
				if e.alive:
					var dmg: float = total_atk * 2.35 * power_mult
					_apply_damage(null, e, dmg, true, Color(0.32, 0.94, 1.0))
					e.stun_timer = maxf(e.stun_timer, 0.9)
					_spawn_burst(e.pos, Color(0.32, 0.92, 1.0), 18)
		"phaser_salvo":
			var ship_origin: Vector2 = Vector2(area_w * 0.42, area_h * 0.16)
			for e in enemy_units:
				if e.alive:
					var dmg: float = total_atk * 2.75 * power_mult
					_apply_damage(null, e, dmg, true, Color(1.0, 0.82, 0.24))
					beams.append({"from": ship_origin, "to": e.pos, "color": Color(1.0, 0.74, 0.22), "width": 8.0, "life": 0.58, "max_life": 0.58})
					shockwaves.append({"pos": e.pos, "radius": 10.0, "max_radius": 118.0, "color": Color(0.40, 0.92, 1.0), "life": 0.58, "max_life": 0.58})
					_spawn_burst(e.pos, Color(0.42, 0.94, 1.0), 20)
			for u in player_units:
				if u.alive:
					u.shield = maxf(u.shield, u.max_hp * 0.45 * power_mult)
					u.max_shield = maxf(u.max_shield, u.shield)

	skill_state_changed.emit(skill_cooldown_left, skill_cooldown_total)
	queue_redraw()
	return true


func get_power_cooldown_scale() -> float:
	var cd_scale: float = 1.0 - GameState.get_power_cooldown_reduction()
	cd_scale *= pow(0.65, float(_relic_stacks("warp_overclock")))
	cd_scale *= pow(0.75, float(_relic_stacks("shamanic_drums")))
	cd_scale *= pow(0.75, float(_relic_stacks("siege_engineering")))
	cd_scale *= pow(0.85, float(_relic_stacks("ancestral_echo")))
	cd_scale *= pow(0.78, float(_relic_stacks("subspace_beacon")))
	return maxf(0.24, cd_scale)


func get_power_damage_scale() -> float:
	return 1.0 + GameState.get_power_damage_bonus() + 0.50 * float(_relic_stacks("warp_overclock")) + 0.40 * float(_relic_stacks("shamanic_drums")) + 0.25 * float(_relic_stacks("ancestral_echo"))


func trigger_unit_power(unit: CombatUnit, power_id: String) -> bool:
	if not battle_active or is_paused or unit == null or not unit.alive:
		return false
	if not unit.is_power_ready(power_id):
		return false
	var pdef: Dictionary = GameDatabase.get_power(power_id)
	if pdef.is_empty():
		return false

	var base_cd: float = float(pdef["cooldown"])
	var u_gb: Dictionary = GameState.get_slot_gear_bonuses(unit.squad_slot)
	var gear_cdr: float = clampf(1.0 - float(u_gb["cdr_pct"]), 0.45, 1.0)
	unit.power_cooldowns[power_id] = maxf(2.0, base_cd * get_power_cooldown_scale() * gear_cdr)
	unit.attack_anim = 1.0
	unit.cast_power_flash = 1.0

	var p_kind: String = String(pdef["kind"])
	var mult: float = float(pdef["mult"]) * get_power_damage_scale()
	var col: Color = pdef["color"]
	var sfx: String = String(pdef.get("sfx", "skill"))
	AudioManager.play_sfx(sfx, -6.5, 0.04, 0.06)
	shake_intensity = maxf(shake_intensity, 6.5)

	_spawn_floating_text(unit.pos + Vector2(0, -48), String(pdef["name"]) + "!", col.lightened(0.2), true)
	shockwaves.append({"pos": unit.pos + Vector2(0, -8), "radius": 8.0, "max_radius": 68.0, "color": col, "life": 0.36, "max_life": 0.36})

	var alive_foes: Array[CombatUnit] = []
	for e in enemy_units:
		if e.alive:
			alive_foes.append(e)

	match p_kind:
		"aoe_stun":
			var anchor: CombatUnit = _find_nearest_alive(unit, enemy_units)
			var center: Vector2 = anchor.pos if anchor != null else (unit.pos + Vector2(85.0, 0.0))
			shockwaves.append({"pos": center, "radius": 10.0, "max_radius": 135.0, "color": col, "life": 0.45, "max_life": 0.45})
			for e in alive_foes:
				if e.pos.distance_to(center) <= 145.0 or pdef["id"] == "mind_shatter":
					_apply_damage(unit, e, unit.atk * mult, true, col)
					e.stun_timer = maxf(e.stun_timer, 1.15)
					_spawn_burst(e.pos, col, 10)
			if pdef["id"] == "batleth_fury":
				unit.hp = minf(unit.max_hp, unit.hp + unit.max_hp * 0.25)
		"buff_heal":
			warcry_timer = maxf(warcry_timer, 4.5)
			for ally in player_units:
				if ally.alive:
					var h: float = ally.max_hp * minf(0.65, mult)
					ally.hp = minf(ally.max_hp, ally.hp + h)
					_spawn_floating_text(ally.pos + Vector2(0, -30), "+" + FormatUtil.format_num(h), Color(0.40, 0.98, 0.54), false)
					shockwaves.append({"pos": ally.pos, "radius": 6.0, "max_radius": 58.0, "color": col, "life": 0.4, "max_life": 0.4})
		"multi_shot":
			for _k in range(3):
				if alive_foes.is_empty():
					break
				var t: CombatUnit = alive_foes[randi() % alive_foes.size()]
				if t.alive:
					beams.append({"from": unit.pos + Vector2(14, -12), "to": t.pos, "color": col, "width": 3.5, "life": 0.24, "max_life": 0.24})
					_apply_damage(unit, t, unit.atk * mult, true, col)
		"snipe_stun":
			var strongest: CombatUnit = null
			var best_hp: float = -1.0
			for e in alive_foes:
				if e.hp > best_hp:
					best_hp = e.hp
					strongest = e
			if strongest != null:
				beams.append({"from": unit.pos + Vector2(14, -12), "to": strongest.pos, "color": col, "width": 5.5, "life": 0.30, "max_life": 0.30})
				_apply_damage(unit, strongest, unit.atk * mult, true, col)
				strongest.stun_timer = maxf(strongest.stun_timer, 1.4)
				_spawn_burst(strongest.pos, col, 16)
		"burn_all":
			for e in alive_foes:
				_apply_damage(unit, e, unit.atk * mult, false, col)
				e.burn_timer = maxf(e.burn_timer, 4.5)
				e.burn_dps = maxf(e.burn_dps, unit.atk * 0.45)
				shockwaves.append({"pos": e.pos, "radius": 8.0, "max_radius": 72.0, "color": col, "life": 0.4, "max_life": 0.4})
		"squad_heal":
			for ally in player_units:
				if ally.alive:
					var h: float = ally.max_hp * minf(0.75, mult)
					ally.hp = minf(ally.max_hp, ally.hp + h)
					_spawn_floating_text(ally.pos + Vector2(0, -30), "+" + FormatUtil.format_num(h), Color(0.36, 0.98, 0.56), false)
					_spawn_burst(ally.pos, col, 10)
		"aoe_shield":
			var anchor2: CombatUnit = _find_nearest_alive(unit, enemy_units)
			var center2: Vector2 = anchor2.pos if anchor2 != null else (unit.pos + Vector2(80.0, 0.0))
			slash_arcs.append({"pos": unit.pos + Vector2(22.0, -10.0), "radius": 44.0, "facing": 1.0, "color": col, "life": 0.25, "max_life": 0.25})
			for e in alive_foes:
				if e.pos.distance_to(center2) <= 130.0:
					_apply_damage(unit, e, unit.atk * mult, true, col)
			unit.shield += unit.max_hp * 0.45
			unit.max_shield = maxf(unit.max_shield, unit.shield)
		"squad_shield":
			for ally in player_units:
				if ally.alive:
					var sh: float = ally.max_hp * minf(0.85, mult)
					ally.shield += sh
					ally.max_shield = maxf(ally.max_shield, ally.shield)
					if pdef["id"] == "nano_barrier":
						ally.hp = minf(ally.max_hp, ally.hp + ally.max_hp * 0.24)
					shockwaves.append({"pos": ally.pos, "radius": 8.0, "max_radius": 60.0, "color": col, "life": 0.42, "max_life": 0.42})
		"rain_all":
			for e in alive_foes:
				beams.append({"from": Vector2(e.pos.x - 90.0, 12.0), "to": e.pos, "color": col, "width": 5.0, "life": 0.36, "max_life": 0.36})
				_apply_damage(unit, e, unit.atk * mult, true, col)
				_spawn_burst(e.pos, col, 12)
		"beam_heal":
			for e in alive_foes:
				beams.append({"from": unit.pos + Vector2(14, -14), "to": e.pos, "color": col, "width": 6.0, "life": 0.38, "max_life": 0.38})
				_apply_damage(unit, e, unit.atk * mult, true, col)
			for ally in player_units:
				if ally.alive:
					ally.hp = minf(ally.max_hp, ally.hp + ally.max_hp * 0.22)
					ally.shield += ally.max_hp * 0.20
					ally.max_shield = maxf(ally.max_shield, ally.shield)
		"chain_all":
			var prev_pt: Vector2 = unit.pos + Vector2(14, -12)
			for e in alive_foes:
				beams.append({"from": prev_pt, "to": e.pos, "color": col, "width": 5.5, "life": 0.38, "max_life": 0.38})
				_apply_damage(unit, e, unit.atk * mult, true, col)
				prev_pt = e.pos
			if pdef["id"] == "tesla_arc":
				for ally in player_units:
					if ally.alive:
						ally.hp = minf(ally.max_hp, ally.hp + ally.max_hp * 0.20)

	var sub_stacks: int = _relic_stacks("subspace_beacon")
	if sub_stacks > 0:
		shockwaves.append({"pos": unit.pos, "radius": 10.0, "max_radius": 165.0, "color": Color(0.32, 0.94, 1.0), "life": 0.42, "max_life": 0.42})
		for e in alive_foes:
			if e.alive:
				_apply_damage(unit, e, unit.atk * 0.85 * float(sub_stacks), false, Color(0.36, 0.94, 1.0))

	powers_changed.emit()
	queue_redraw()
	return true


func _process(delta: float) -> void:
	var visual_dt: float = minf(delta, 0.05)
	elapsed_time += visual_dt
	if era_crossfade < 1.0:
		era_crossfade = minf(1.0, era_crossfade + visual_dt * 1.4)
	if env_crossfade < 1.0:
		env_crossfade = minf(1.0, env_crossfade + visual_dt * 0.75)
	if lightning_flash > 0.0:
		lightning_flash = maxf(0.0, lightning_flash - visual_dt * 3.8)
	if current_env == 4 and current_era <= 3:
		_lightning_cd -= visual_dt
		if _lightning_cd <= 0.0:
			lightning_flash = randf_range(0.45, 0.85)
			_lightning_cd = randf_range(4.0, 9.5)
	if era_banner_timer > 0.0:
		era_banner_timer = maxf(0.0, era_banner_timer - visual_dt)
	if shake_intensity > 0.0:
		shake_intensity = maxf(0.0, shake_intensity - visual_dt * 24.0)

	_update_ambient_motes(visual_dt)

	if is_paused:
		queue_redraw()
		return

	var sim_dt: float = visual_dt * GameState.get_speed_multiplier()

	# Continuous endless-march scrolling: brisk when advancing between packs/waves, steady forward push during combat!
	var any_engaged: bool = false
	if battle_active:
		wave_elapsed += sim_dt
		if wave_elapsed >= 24.0 and not _frenzy_announced:
			_frenzy_announced = true
			var fb: Vector2 = _get_bounds()
			var fband: Vector2 = _get_ground_band(fb.y)
			shake_intensity = maxf(shake_intensity, 5.5)
			_spawn_floating_text(Vector2(fb.x * 0.60, fband.x - 16.0), "ONSLAUGHT FRENZY! (UPGRADE OR DIE!)", Color(1.0, 0.28, 0.24), true)
		for u in player_units:
			if not u.alive:
				continue
			var foe: CombatUnit = _find_nearest_alive(u, enemy_units)
			if foe != null and u.pos.distance_to(foe.pos) <= maxf(u.attack_range + 28.0, 110.0):
				any_engaged = true
				break
	var scroll_speed: float = 0.0
	if _pending_next_wave:
		scroll_speed = 128.0 * minf(GameState.get_speed_multiplier(), 2.5)
	elif battle_active:
		scroll_speed = (32.0 if any_engaged else 108.0) * minf(GameState.get_speed_multiplier(), 2.5)
	if scroll_speed > 0.0:
		var pan_step: float = visual_dt * scroll_speed
		world_scroll_x += pan_step
		world_scroll_target = world_scroll_x
		_scroll_ground_props(pan_step * 1.55)

	# Smoothly drain HP catch-up trails
	for u in player_units:
		var target_r: float = clampf(u.hp / maxf(u.max_hp, 1.0), 0.0, 1.0)
		var cur_r: float = float(hp_trails.get(u.uid, target_r))
		hp_trails[u.uid] = target_r if target_r > cur_r else lerpf(cur_r, target_r, minf(1.0, visual_dt * 5.5))
	for e in enemy_units:
		var target_r: float = clampf(e.hp / maxf(e.max_hp, 1.0), 0.0, 1.0)
		var cur_r: float = float(hp_trails.get(e.uid, target_r))
		hp_trails[e.uid] = target_r if target_r > cur_r else lerpf(cur_r, target_r, minf(1.0, visual_dt * 5.5))

	if _pending_wipe_taunt:
		_wipe_taunt_timer -= visual_dt
		for e in enemy_units:
			if e.alive:
				e.is_moving = false
				e.laugh_timer = maxf(0.0, e.laugh_timer - visual_dt)
				e.anim_phase += visual_dt * 12.0
				e.attack_anim = maxf(0.0, e.attack_anim - visual_dt * 5.0)
				e.hit_flash = maxf(0.0, e.hit_flash - visual_dt * 5.5)
		_update_vfx(visual_dt)
		if _wipe_taunt_timer <= 0.0:
			_pending_wipe_taunt = false
			squad_wiped.emit(current_wave)
		queue_redraw()
		return

	if _pending_next_wave:
		wave_delay_timer -= visual_dt
		var nb: Vector2 = _get_bounds()
		var nband: Vector2 = _get_ground_band(nb.y)
		var nhalf_x: float = nb.x * 0.48
		# Surviving warband continually marches forward in formation while the world scrolls onward!
		for u in player_units:
			if u.alive:
				u.is_moving = true
				u.move_cycle += visual_dt * 12.0
				u.anim_phase += visual_dt * 6.0
				if u.home_pos.x < 20.0 or u.home_pos.y < nband.x - 20.0:
					u.home_pos = Vector2(clampf(u.pos.x, 38.0, nhalf_x), clampf(u.pos.y, nband.x, nband.y))
				u.home_pos.x = clampf(u.home_pos.x, 38.0, nhalf_x)
				u.home_pos.y = clampf(u.home_pos.y, nband.x, nband.y)
				u.pos = u.pos.lerp(u.home_pos, minf(1.0, visual_dt * 3.2))
				u.pos.x = clampf(u.pos.x, 38.0, nhalf_x)
				u.pos.y = clampf(u.pos.y, nband.x, nband.y)
				u.attack_anim = maxf(0.0, u.attack_anim - visual_dt * 5.0)
				u.hit_flash = maxf(0.0, u.hit_flash - visual_dt * 5.5)
				u.dust_timer -= visual_dt
				if u.dust_timer <= 0.0:
					u.dust_timer = randf_range(0.15, 0.26)
					_spawn_footstep_dust(u.pos + Vector2(-10.0, 16.0), false)
		_update_vfx(sim_dt)
		if wave_delay_timer <= 0.0:
			_pending_next_wave = false
			var was_boss: bool = GameDatabase.is_boss_wave(current_wave, current_era)
			wave_cleared.emit(current_wave, was_boss)
		queue_redraw()
		return

	if not battle_active:
		_update_vfx(sim_dt)
		queue_redraw()
		return

	# Tick individual unit active powers & Auto-Skill AI
	for u in player_units:
		if u.alive:
			u.tick_powers(sim_dt)
	if GameState.has_auto_skill() and GameState.auto_skill_enabled:
		_auto_power_tick += sim_dt
		if _auto_power_tick >= 0.45:
			_auto_power_tick = 0.0
			for u in player_units:
				if not u.alive:
					continue
				for pid in u.power_ids:
					if u.is_power_ready(pid):
						trigger_unit_power(u, pid)
						break

	if warcry_timer > 0.0:
		warcry_timer = maxf(0.0, warcry_timer - sim_dt)

	# Shield 4+ regeneration & Bronze Bulwark HP regeneration
	if _trait_level("shield") >= 4:
		for u in player_units:
			if u.alive and u.max_shield > 0.0:
				u.shield = minf(u.max_shield, u.shield + u.max_hp * 0.04 * sim_dt)
	var regen_rate: float = 0.025 * float(_relic_stacks("bronze_bulwark")) + 0.03 * float(_relic_stacks("cryo_stasis_cells")) + 0.02 * float(_relic_stacks("stone_cairn"))
	if regen_rate > 0.0:
		for u in player_units:
			if u.alive and u.hp < u.max_hp:
				u.hp = minf(u.max_hp, u.hp + u.max_hp * regen_rate * sim_dt)

	_update_team(player_units, enemy_units, sim_dt)
	_update_team(enemy_units, player_units, sim_dt)
	_apply_unit_separation(sim_dt)
	_update_projectiles(sim_dt)
	_update_vfx(sim_dt)

	var any_player: bool = false
	for u in player_units:
		if u.alive:
			any_player = true
			break
	var alive_enemies: int = 0
	for e in enemy_units:
		if e.alive:
			alive_enemies += 1

	# Rolling multi-stage skirmish packs stream in from ahead as your warband marches!
	if any_player and not reinforcement_queue.is_empty():
		reinforcement_timer -= sim_dt
		if alive_enemies == 0:
			# Brief cinematic march breather between packs, then next rolling pack arrives!
			if reinforcement_timer > 0.95:
				reinforcement_timer = 0.95
			if reinforcement_timer <= 0.0:
				var next_is_boss: bool = bool(reinforcement_queue[0].get("is_boss", false))
				var pack_sz: int = 3 if next_is_boss else (2 if current_wave <= 2 else clampi(2 + int(current_wave / 6), 2, 4))
				_spawn_reinforcement_surge(pack_sz)
				alive_enemies += pack_sz
				reinforcement_timer = 3.4
		elif reinforcement_timer <= 0.0 and alive_enemies < 6:
			var next_is_boss2: bool = bool(reinforcement_queue[0].get("is_boss", false))
			var batch: int = 2 if (next_is_boss2 or (reinforcement_queue.size() >= 2 and alive_enemies <= 2)) else 1
			_spawn_reinforcement_surge(batch)
			alive_enemies += batch
			reinforcement_timer = 3.2

	if alive_enemies <= 0 and reinforcement_queue.is_empty():
		battle_active = false
		_pending_next_wave = true
		wave_delay_timer = 1.35
	elif not any_player:
		battle_active = false
		_pending_wipe_taunt = true
		_wipe_taunt_timer = 1.95
		# Surviving enemies stop in their tracks and laugh over your fallen warband!
		var laugh_pool: Array = ENEMY_LAUGH_LINES.get(current_era, ENEMY_LAUGH_LINES[0])
		var idx_l: int = 0
		for e in enemy_units:
			if e.alive:
				e.is_moving = false
				e.laugh_timer = 2.0
				e.laugh_text = String(laugh_pool[idx_l % laugh_pool.size()])
				idx_l += 1
				_spawn_floating_text(e.pos + Vector2(randf_range(-10.0, 10.0), -86.0 if not e.is_boss else -155.0), e.laugh_text, Color(1.0, 0.86, 0.30), true)
		AudioManager.play_sfx("bonk", -10.0, 0.04, 0.25)

	queue_redraw()


func _update_ambient_motes(dt: float) -> void:
	for m in ambient_motes:
		var spd: float = float(m["speed"])
		if current_era == 0 or current_era == 3:
			# Rising embers / furnace sparks
			m["ny"] = fmod(float(m["ny"]) - spd * dt + 1.0, 1.0)
			m["nx"] = fmod(float(m["nx"]) + sin(elapsed_time + float(m["phase"])) * 0.015 * dt + 1.0, 1.0)
		elif current_era == 5:
			# Horizontal warp-streaking cosmic dust
			m["nx"] = fmod(float(m["nx"]) - spd * 2.2 * dt + 1.0, 1.0)
		else:
			# Gentle drifting atmosphere motes
			m["nx"] = fmod(float(m["nx"]) + spd * 0.35 * dt, 1.0)
			m["ny"] = fmod(float(m["ny"]) + sin(elapsed_time * 1.2 + float(m["phase"])) * 0.02 * dt + 1.0, 1.0)
	if current_env == 4 or current_env == 5:
		for d in weather_drops:
			var ws: float = float(d["spd"])
			if current_era == 0 or current_era == 2:
				# Swirling snow / embers
				d["ny"] = fmod(float(d["ny"]) + ws * 0.24 * dt, 1.0)
				d["nx"] = fmod(float(d["nx"]) - ws * 0.14 * dt + sin(elapsed_time * 2.5 + float(d["phase"])) * 0.04 * dt + 1.0, 1.0)
			elif current_era >= 4:
				# Fast diagonal meteor / subspace streaks
				d["nx"] = fmod(float(d["nx"]) - ws * 0.95 * dt + 1.0, 1.0)
				d["ny"] = fmod(float(d["ny"]) + ws * 0.38 * dt, 1.0)
			else:
				# Slanting heavy storm rain / industrial ashfall
				d["ny"] = fmod(float(d["ny"]) + ws * 0.95 * dt, 1.0)
				d["nx"] = fmod(float(d["nx"]) - ws * 0.28 * dt + 1.0, 1.0)


func _update_team(allies: Array[CombatUnit], foes: Array[CombatUnit], dt: float) -> void:
	for u in allies:
		if not u.alive:
			continue
		u.anim_phase += dt * 5.2
		if u.hit_flash > 0.0:
			u.hit_flash = maxf(0.0, u.hit_flash - dt * 5.5)
		if u.attack_anim > 0.0:
			u.attack_anim = maxf(0.0, u.attack_anim - dt * 4.2)
		if u.cast_power_flash > 0.0:
			u.cast_power_flash = maxf(0.0, u.cast_power_flash - dt * 2.4)
		if u.burn_timer > 0.0:
			u.burn_timer = maxf(0.0, u.burn_timer - dt)
			_apply_burn_tick(u, u.burn_dps * dt)
			if not u.alive:
				continue
		if u.stun_timer > 0.0:
			u.stun_timer = maxf(0.0, u.stun_timer - dt)
			continue

		var target: CombatUnit = _find_nearest_alive(u, foes)
		var bounds: Vector2 = _get_bounds()
		var band: Vector2 = _get_ground_band(bounds.y)
		var half_x: float = bounds.x * 0.48
		if target == null:
			u.in_combat_range = false
			if u.team == 0:
				# Warband keeps marching smoothly in formation while next enemy pack approaches!
				u.is_moving = true
				u.move_cycle += dt * 11.5
				if u.home_pos.x < 20.0 or u.home_pos.y < band.x - 20.0:
					u.home_pos = Vector2(clampf(u.pos.x, 38.0, half_x), clampf(u.pos.y, band.x, band.y))
				u.home_pos.x = clampf(u.home_pos.x, 38.0, half_x)
				u.home_pos.y = clampf(u.home_pos.y, band.x, band.y)
				u.pos = u.pos.lerp(u.home_pos, minf(1.0, dt * 3.0))
				u.pos.x = clampf(u.pos.x, 38.0, half_x)
				u.pos.y = clampf(u.pos.y, band.x, band.y)
				u.dust_timer -= dt
				if u.dust_timer <= 0.0:
					u.dust_timer = randf_range(0.18, 0.30)
					_spawn_footstep_dust(u.pos + Vector2(-10.0, 16.0), false)
			else:
				u.is_moving = false
				u.pos.y = clampf(u.pos.y, band.x, band.y)
			continue

		var dist: float = u.pos.distance_to(target.pos)
		if dist > u.attack_range:
			u.in_combat_range = false
			u.is_moving = true
			u.move_cycle += dt * (8.2 if u.is_boss else 11.5)
			var delta_v: Vector2 = target.pos - u.pos
			var dir: Vector2 = delta_v.normalized() if delta_v.length_squared() > 0.001 else Vector2(1.0 if u.team == 0 else -1.0, 0.0)
			if u.team == 0:
				# Friendly pieces NEVER cross the halfway mark of the screen!
				if u.pos.x < half_x - 2.0 or dir.x < 0.0:
					u.pos += dir * (u.move_speed * 0.90) * dt
				else:
					# Preserve each warrior's assigned depth lane instead of collapsing onto one Y pixel!
					var desired_y: float = lerpf(u.home_pos.y, target.pos.y, 0.35)
					u.pos.y = lerpf(u.pos.y, desired_y, minf(1.0, dt * 2.4))
				u.pos.x = clampf(u.pos.x, 38.0, half_x)
			else:
				# Enemies stride briskly in from the right edge of the scrolling world!
				u.pos += dir * (u.move_speed * 1.18) * dt
				u.pos.x = clampf(u.pos.x, 38.0, bounds.x + 120.0)
			u.pos.y = clampf(u.pos.y, band.x, band.y)
			u.dust_timer -= dt
			if u.dust_timer <= 0.0:
				u.dust_timer = 0.24 if u.is_boss else randf_range(0.20, 0.34)
				_spawn_footstep_dust(u.pos + Vector2(-dir.x * 12.0, 16.0), u.is_boss)
		else:
			u.in_combat_range = true
			# Subtle continuous marching footwork for player units even during combat!
			if u.team == 0:
				u.is_moving = true
				u.move_cycle += dt * 6.5
				if u.home_pos.x < 20.0 or u.home_pos.y < band.x - 20.0:
					u.home_pos = Vector2(clampf(u.pos.x, 38.0, half_x), clampf(u.pos.y, band.x, band.y))
				u.pos.x = clampf(lerpf(u.pos.x, clampf(u.home_pos.x, 38.0, half_x), minf(1.0, dt * 0.45)), 38.0, half_x)
				u.pos.y = clampf(u.pos.y, band.x, band.y)
			else:
				# While our warband marches forward at the halfway line, distant ranged foes are smoothly carried closer into clash range!
				if u.pos.x > half_x + 48.0:
					u.pos.x = maxf(half_x + 42.0, u.pos.x - 42.0 * dt)
					u.is_moving = true
					u.move_cycle += dt * 7.5
				else:
					u.is_moving = false
				u.pos.y = clampf(u.pos.y, band.x, band.y)
			var speed_factor: float = u.atk_speed
			if u.team == 0:
				if warcry_timer > 0.0:
					speed_factor *= 1.65
				var primal_lvl: int = _trait_level("primal")
				if primal_lvl >= 2 and (u.hp / maxf(u.max_hp, 1.0)) < 0.60:
					speed_factor *= (1.55 if primal_lvl >= 4 else 1.25)
			u.attack_timer -= dt * speed_factor
			if u.attack_timer <= 0.0:
				u.attack_timer = 1.0
				_perform_attack(u, target, allies, foes)


func _apply_unit_separation(dt: float) -> void:
	# Soft elliptical personal-space separation so allies and foes fan out into readable battle lines instead of clumping!
	var bounds: Vector2 = _get_bounds()
	var band: Vector2 = _get_ground_band(bounds.y)
	var half_x: float = bounds.x * 0.48
	var sep_dt: float = minf(dt, 0.05)

	# 1. Same-team separation for player warband & enemy hordes
	for team_idx in range(2):
		var grp: Array[CombatUnit] = player_units if team_idx == 0 else enemy_units
		var n: int = grp.size()
		for i in range(n):
			var a: CombatUnit = grp[i]
			if not a.alive:
				continue
			for j in range(i + 1, n):
				var b: CombatUnit = grp[j]
				if not b.alive:
					continue
				var rx: float = 82.0 if (a.is_boss or b.is_boss) else 52.0
				var ry: float = 34.0 if (a.is_boss or b.is_boss) else 24.0
				var diff: Vector2 = b.pos - a.pos
				var nx: float = diff.x / rx
				var ny: float = diff.y / ry
				var ell_d2: float = nx * nx + ny * ny
				if ell_d2 < 1.0:
					var ell_d: float = sqrt(ell_d2)
					var overlap: float = 1.0 - ell_d
					var push_dir: Vector2
					if ell_d > 0.001:
						push_dir = Vector2(nx / ell_d, ny / ell_d)
					else:
						var tie: float = 1.0 if ((a.uid + b.uid) % 2 == 0) else -1.0
						push_dir = Vector2(0.35 * tie, 0.94 * tie)
					var push_v: Vector2 = Vector2(push_dir.x * rx * 0.55, push_dir.y * ry * 0.85) * overlap * 3.4 * sep_dt
					if not a.is_boss:
						a.pos -= push_v
					if not b.is_boss:
						b.pos += push_v

	# 2. Cross-team melee stand-off so opposing fighters swing face-to-face instead of merging into one sprite
	for a in player_units:
		if not a.alive:
			continue
		for e in enemy_units:
			if not e.alive:
				continue
			var min_dx: float = 68.0 if e.is_boss else 44.0
			var min_dy: float = 30.0 if e.is_boss else 22.0
			var dy: float = absf(e.pos.y - a.pos.y)
			var dx: float = e.pos.x - a.pos.x
			if dy < min_dy and absf(dx) < min_dx:
				var need: float = (min_dx - absf(dx)) * minf(1.0, sep_dt * 6.5)
				var sgn: float = 1.0 if dx >= 0.0 else -1.0
				e.pos.x += sgn * need * 0.65
				a.pos.x -= sgn * need * 0.35

	# 3. Re-clamp every unit strictly inside its valid walkable floor bounds
	for u in player_units:
		if u.alive:
			u.pos.x = clampf(u.pos.x, 38.0, half_x)
			u.pos.y = clampf(u.pos.y, band.x, band.y)
	for e in enemy_units:
		if e.alive:
			e.pos.x = clampf(e.pos.x, 38.0, bounds.x + 140.0)
			e.pos.y = clampf(e.pos.y, band.x, band.y)


func _find_nearest_alive(source: CombatUnit, candidates: Array[CombatUnit]) -> CombatUnit:
	var best: CombatUnit = null
	var best_d: float = INF
	for c in candidates:
		if not c.alive:
			continue
		var d: float = source.pos.distance_squared_to(c.pos)
		if d < best_d:
			best_d = d
			best = c
	return best


func _perform_attack(attacker: CombatUnit, target: CombatUnit, allies: Array[CombatUnit], foes: Array[CombatUnit]) -> void:
	attacker.attack_anim = 1.0
	var attacks_count: int = 1
	if attacker.team == 0:
		var double_chance: float = (0.22 if _trait_level("swarm") >= 4 else 0.0) + 0.15 * float(_relic_stacks("apex_swarm")) + 0.12 * float(_relic_stacks("orbital_targeting"))
		if double_chance > 0.0 and randf() < minf(double_chance, 0.75):
			attacks_count = 2

	for _strike in range(attacks_count):
		if not target.alive:
			target = _find_nearest_alive(attacker, foes)
			if target == null:
				return
		_execute_single_attack(attacker, target, allies, foes)


func _execute_single_attack(attacker: CombatUnit, target: CombatUnit, allies: Array[CombatUnit], foes: Array[CombatUnit]) -> void:
	var dmg: float = attacker.atk * randf_range(0.92, 1.08)
	var is_crit: bool = false
	if attacker.team == 1 and wave_elapsed > 24.0:
		# Onslaught Frenzy: enemies ramp +8% damage per second if a wave drags past 24s!
		dmg *= 1.0 + (wave_elapsed - 24.0) * 0.08

	if attacker.team == 0:
		var a_gb: Dictionary = GameState.get_slot_gear_bonuses(attacker.squad_slot)
		var rogue_crit: float = (0.14 + GameState.get_rogue_crit_bonus()) if attacker.role == "rogue" else 0.0
		var crit_chance: float = 0.08 + GameState.get_luck_crit_bonus() + float(a_gb["crit_pct"]) + rogue_crit
		var crit_mult: float = 1.6 + GameState.get_meta_crit_damage_bonus() + float(a_gb["crit_dmg"]) + (0.35 if attacker.role == "rogue" else 0.0)
		var tech_lvl: int = _trait_level("tech")
		if tech_lvl >= 4:
			crit_chance += 0.40
			crit_mult += 1.15
		elif tech_lvl >= 2:
			crit_chance += 0.20
			crit_mult += 0.55
		var phaser_cal: int = _relic_stacks("phaser_calibration")
		if phaser_cal > 0 and attacker.role != "front":
			crit_chance += 0.25 * float(phaser_cal)
			crit_mult += 0.45 * float(phaser_cal)
		var flint_v: int = _relic_stacks("keen_flint")
		if flint_v > 0 and attacker.role != "front":
			crit_chance += 0.20 * float(flint_v)
			crit_mult += 0.40 * float(flint_v)
		var siege_c: int = _relic_stacks("siege_engineering")
		if siege_c > 0 and attacker.role != "front":
			crit_mult += 0.35 * float(siege_c)
		var oracle_c: int = _relic_stacks("oracle_prophecy")
		if oracle_c > 0:
			crit_chance += 0.18 * float(oracle_c)
		var orb_t: int = _relic_stacks("orbital_targeting")
		if orb_t > 0:
			crit_chance += 0.22 * float(orb_t)
			crit_mult += 0.40 * float(orb_t)
		var tesla_c: int = _relic_stacks("tesla_conduit")
		if tesla_c > 0:
			crit_chance += 0.20 * float(tesla_c)
		var fang_c: int = _relic_stacks("sabretooth_fang")
		if fang_c > 0:
			crit_chance += 0.16 * float(fang_c)
			crit_mult += 0.35 * float(fang_c)
		var snare_r: int = _relic_stacks("hunter_snare")
		if snare_r > 0 and attacker.role != "front":
			dmg *= 1.0 + 0.18 * float(snare_r)
		var vstd_a: int = _relic_stacks("vanguard_standard")
		if vstd_a > 0 and attacker.shield > 0.0:
			dmg *= 1.0 + 0.18 * float(vstd_a)
		var mead_s: int = _relic_stacks("berserker_mead")
		if mead_s > 0:
			var missing_r: float = clampf(1.0 - attacker.hp / maxf(attacker.max_hp, 1.0), 0.0, 1.0)
			dmg *= 1.0 + 0.45 * missing_r * float(mead_s)
		if target.is_boss:
			var boss_bonus: float = 0.40 * float(_relic_stacks("psionic_singularity")) + 0.25 * float(_relic_stacks("runic_grimoire")) + 0.22 * float(_relic_stacks("atomic_reactor")) + 0.32 * float(_relic_stacks("fire_hardened_tips"))
			if boss_bonus > 0.0:
				dmg *= 1.0 + boss_bonus
		var cap_stacks: int = _relic_stacks("clockwork_capacitor")
		var forced_crit: bool = false
		if cap_stacks > 0:
			_ally_attack_counter += 1
			if _ally_attack_counter % 5 == 0:
				forced_crit = true
				crit_mult += 0.60 * float(cap_stacks)
		if forced_crit or randf() < crit_chance:
			is_crit = true
			dmg *= crit_mult

	if attacker.projectile_type == "melee":
		if attacker.team == 0:
			var melee_sfx: String = "bonk" if attacker.visual == "neanderthal" else "slash"
			AudioManager.play_sfx(melee_sfx, -13.0, 0.08, 0.12)
		# Spawn juicy weapon slash smear arc at chest/weapon height
		var facing: float = 1.0 if attacker.team == 0 else -1.0
		var slash_y: float = -66.0 if attacker.is_boss else -34.0
		var slash_style: String = "boss" if attacker.is_boss else ("rogue" if attacker.role == "rogue" else ("cleave" if attacker.cleave else "normal"))
		slash_arcs.append({
			"pos": attacker.pos + Vector2(facing * (34.0 if attacker.is_boss else 24.0), slash_y),
			"radius": 56.0 if attacker.is_boss else (34.0 if attacker.cleave else 28.0),
			"facing": facing,
			"style": slash_style,
			"color": Color(1.0, 0.88, 0.35) if is_crit else attacker.accent.lightened(0.28),
			"life": 0.22,
			"max_life": 0.22,
		})
		if attacker.role == "rogue":
			# Twin assassin cross-flurry slash!
			slash_arcs.append({
				"pos": attacker.pos + Vector2(facing * 26.0, slash_y + 4.0),
				"radius": 26.0,
				"facing": facing,
				"style": "rogue_rev",
				"color": Color(1.0, 0.42, 0.68) if not is_crit else Color(1.0, 0.92, 0.42),
				"life": 0.20,
				"max_life": 0.20,
			})
		_resolve_hit(attacker, target, dmg, is_crit, allies, foes)
		var does_cleave: bool = attacker.cleave or (attacker.team == 0 and attacker.role == "front" and (_relic_stacks("ancestral_dna") > 0 or _relic_stacks("crusader_oath") > 0))
		if does_cleave:
			for other in foes:
				if other != target and other.alive and other.pos.distance_to(target.pos) <= 78.0:
					_resolve_hit(attacker, other, dmg * 0.55, false, allies, foes)
	elif attacker.projectile_type == "phaser" or attacker.projectile_type == "lightning":
		if attacker.team == 0:
			AudioManager.play_sfx("phaser" if attacker.projectile_type == "phaser" else "psionic", -12.0, 0.09, 0.08)
		var beam_col: Color = Color(1.0, 0.78, 0.24) if attacker.projectile_type == "phaser" else Color(0.42, 0.88, 1.0)
		var f_dir: float = 1.0 if attacker.team == 0 else -1.0
		var cast_origin: Vector2 = attacker.pos + Vector2(f_dir * 22.0, -48.0 if attacker.is_boss else -34.0)
		beams.append({
			"from": cast_origin,
			"to": target.pos + Vector2(0.0, -32.0 if not target.is_boss else -58.0),
			"color": beam_col,
			"width": 5.5 if attacker.projectile_type == "phaser" else 3.2,
			"life": 0.24,
			"max_life": 0.24,
		})
		if _is_caster_unit(attacker):
			_spawn_burst(cast_origin, beam_col, 7)
		_resolve_hit(attacker, target, dmg, is_crit, allies, foes)
	else:
		if attacker.team == 0:
			var p_sfx: String = "arrow"
			if attacker.projectile_type in ["fireball", "flask"]:
				p_sfx = "fireball"
			elif attacker.projectile_type == "bullet":
				p_sfx = "gun"
			elif attacker.projectile_type == "laser":
				p_sfx = "laser"
			elif attacker.projectile_type in ["psionic", "quantum", "solar"]:
				p_sfx = "psionic"
			AudioManager.play_sfx(p_sfx, -13.5, 0.08, 0.12)
		var f_dir2: float = 1.0 if attacker.team == 0 else -1.0
		var proj_origin: Vector2 = attacker.pos + Vector2(f_dir2 * 24.0, -52.0 if attacker.is_boss else -36.0)
		if _is_caster_unit(attacker):
			_spawn_burst(proj_origin, attacker.accent.lightened(0.2), 7)
		projectiles.append({
			"attacker": attacker,
			"target": target,
			"pos": proj_origin,
			"prev_pos": proj_origin,
			"speed": 500.0 if attacker.projectile_type in ["laser", "bullet", "quantum"] else 350.0,
			"dmg": dmg,
			"is_crit": is_crit,
			"kind": attacker.projectile_type,
			"color": attacker.accent,
			"splash": attacker.splash,
			"team": attacker.team,
		})

	if attacker.heal_ratio > 0.0:
		var wounded: CombatUnit = _find_most_wounded(allies)
		if wounded != null:
			var heal_amt: float = attacker.atk * attacker.heal_ratio * 1.4
			wounded.hp = minf(wounded.max_hp, wounded.hp + heal_amt)
			_spawn_floating_text(wounded.pos + Vector2(0, -30), "+" + FormatUtil.format_num(heal_amt), Color(0.35, 0.98, 0.52), false)
	if attacker.shield_grant > 0.0:
		var front_ally: CombatUnit = _find_most_wounded(allies)
		if front_ally != null:
			var s_amt: float = front_ally.max_hp * attacker.shield_grant * 0.45
			front_ally.shield = minf(maxf(front_ally.max_shield, front_ally.max_hp * 0.6), front_ally.shield + s_amt)
			front_ally.max_shield = maxf(front_ally.max_shield, front_ally.shield)

	var hive_heal_chance: float = 0.16 * float(_relic_stacks("telepathic_hive")) + 0.14 * float(_relic_stacks("oracle_prophecy")) + 0.14 * float(_relic_stacks("nomad_foragers"))
	if attacker.team == 0 and hive_heal_chance > 0.0:
		if randf() < minf(hive_heal_chance, 0.70):
			var wounded: CombatUnit = _find_most_wounded(allies)
			if wounded != null:
				var h: float = wounded.max_hp * 0.08
				wounded.hp = minf(wounded.max_hp, wounded.hp + h)
				_spawn_floating_text(wounded.pos + Vector2(0, -28), "+" + FormatUtil.format_num(h), Color(0.86, 0.48, 1.0), false)

	var echo_chance: float = 0.20 * float(_relic_stacks("quantum_echo")) + 0.18 * float(_relic_stacks("runic_grimoire"))
	if attacker.team == 0 and echo_chance > 0.0:
		if randf() < minf(echo_chance, 0.70):
			var alive_foes: Array[CombatUnit] = []
			for f in foes:
				if f.alive:
					alive_foes.append(f)
			if not alive_foes.is_empty():
				var echo_target: CombatUnit = alive_foes[randi() % alive_foes.size()]
				beams.append({"from": attacker.pos + Vector2(0, -16), "to": echo_target.pos, "color": Color(0.76, 0.52, 1.0), "width": 3.2, "life": 0.22, "max_life": 0.22})
				_apply_damage(attacker, echo_target, attacker.atk * 0.70, false, Color(0.80, 0.58, 1.0))


func _find_most_wounded(units: Array[CombatUnit]) -> CombatUnit:
	var best: CombatUnit = null
	var lowest_ratio: float = 1.01
	for u in units:
		if not u.alive:
			continue
		var r: float = u.hp / maxf(u.max_hp, 1.0)
		if r < lowest_ratio:
			lowest_ratio = r
			best = u
	return best


func _update_projectiles(dt: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var p: Dictionary = projectiles[i]
		var target: CombatUnit = p["target"]
		var foes: Array[CombatUnit] = enemy_units if int(p["team"]) == 0 else player_units
		var allies: Array[CombatUnit] = player_units if int(p["team"]) == 0 else enemy_units
		if target == null or not target.alive:
			var fallback: CombatUnit = _find_nearest_alive(p["attacker"], foes)
			if fallback == null:
				projectiles.remove_at(i)
				continue
			p["target"] = fallback
			target = fallback

		var cur: Vector2 = p["pos"]
		p["prev_pos"] = cur
		var dest: Vector2 = target.pos + Vector2(0.0, -10.0)
		var step: float = float(p["speed"]) * dt
		if cur.distance_to(dest) <= step + 10.0:
			var attacker: CombatUnit = p["attacker"]
			var dmg: float = float(p["dmg"])
			var is_crit: bool = bool(p["is_crit"])
			var splash_r: float = float(p["splash"])
			_resolve_hit(attacker, target, dmg, is_crit, allies, foes)
			if splash_r > 0.0:
				shockwaves.append({"pos": dest, "radius": 6.0, "max_radius": splash_r, "color": p["color"], "life": 0.30, "max_life": 0.30})
				for other in foes:
					if other != target and other.alive and other.pos.distance_to(dest) <= splash_r:
						_apply_damage(attacker, other, dmg * 0.50, false, p["color"])
			projectiles.remove_at(i)
		else:
			p["pos"] = cur + (dest - cur).normalized() * step


func _resolve_hit(attacker: CombatUnit, target: CombatUnit, dmg: float, is_crit: bool, allies: Array[CombatUnit], foes: Array[CombatUnit]) -> void:
	if not target.alive:
		return
	var text_col: Color = Color(1.0, 0.88, 0.28) if is_crit else (Color(1.0, 1.0, 1.0) if (attacker != null and attacker.team == 0) else Color(1.0, 0.48, 0.48))
	_apply_damage(attacker, target, dmg, is_crit, text_col)

	if attacker != null and attacker.team == 0:
		var primal_lvl: int = _trait_level("primal")
		var hit_gb: Dictionary = GameState.get_slot_gear_bonuses(attacker.squad_slot)
		var ls: float = (0.35 if primal_lvl >= 4 else (0.18 if primal_lvl >= 2 else 0.0)) + 0.10 * float(_relic_stacks("obsidian_edge")) + GameState.get_meta_lifesteal() + float(hit_gb["lifesteal"])
		if ls > 0.0 and attacker.alive:
			attacker.hp = minf(attacker.max_hp, attacker.hp + dmg * ls)

		var frenzy_stacks: int = _relic_stacks("alchemical_frenzy")
		if frenzy_stacks > 0 and target.alive and randf() < minf(0.14 * float(frenzy_stacks), 0.55):
			target.stun_timer = maxf(target.stun_timer, 0.7)

		var grav_stacks: int = _relic_stacks("grav_well")
		if grav_stacks > 0 and target.alive and randf() < minf(0.22 * float(grav_stacks), 0.65):
			target.stun_timer = maxf(target.stun_timer, 0.8)
			shockwaves.append({"pos": target.pos, "radius": 6.0, "max_radius": 52.0, "color": Color(0.62, 0.44, 1.0), "life": 0.26, "max_life": 0.26})

		var spark_stacks: int = _relic_stacks("flint_sparks")
		if spark_stacks > 0 and randf() < minf(0.20 * float(spark_stacks), 0.65):
			shockwaves.append({"pos": target.pos, "radius": 8.0, "max_radius": 92.0, "color": Color(1.0, 0.58, 0.18), "life": 0.28, "max_life": 0.28})
			for other_f in foes:
				if other_f != target and other_f.alive and other_f.pos.distance_to(target.pos) <= 92.0:
					_apply_damage(null, other_f, attacker.atk * 0.45 * float(spark_stacks), false, Color(1.0, 0.66, 0.24))

		var fire_stacks: int = _relic_stacks("discovery_of_fire") + _relic_stacks("steam_overpressure")
		if fire_stacks > 0 and target.alive:
			target.burn_timer = 3.0
			target.burn_dps = maxf(target.burn_dps, attacker.atk * 0.18 * float(fire_stacks))

		if is_crit and (_trait_level("tech") >= 4 or _relic_stacks("tesla_conduit") > 0):
			for other in foes:
				if other != target and other.alive and other.pos.distance_to(target.pos) <= 135.0:
					beams.append({"from": target.pos, "to": other.pos, "color": Color(0.28, 0.90, 1.0), "width": 2.8, "life": 0.18, "max_life": 0.18})
					_apply_damage(attacker, other, dmg * 0.42, false, Color(0.32, 0.92, 1.0))
					break

		var psi_lvl: int = _trait_level("psionic")
		if psi_lvl >= 2:
			var chance: float = 0.55 if psi_lvl >= 4 else 0.28
			if randf() < chance:
				var max_chains: int = 2 if psi_lvl >= 4 else 1
				var chained: int = 0
				for other in foes:
					if other != target and other.alive:
						beams.append({"from": target.pos, "to": other.pos, "color": Color(0.90, 0.42, 1.0), "width": 3.2, "life": 0.22, "max_life": 0.22})
						_apply_damage(attacker, other, dmg * 0.55, false, Color(0.90, 0.46, 1.0))
						if psi_lvl >= 4:
							other.stun_timer = maxf(other.stun_timer, 0.6)
						chained += 1
						if chained >= max_chains:
							break


func _apply_burn_tick(target: CombatUnit, amount: float) -> void:
	if amount <= 0.0 or not target.alive:
		return
	target.hp -= amount
	if target.hp <= 0.0:
		_kill_unit(target)


func _apply_damage(attacker: CombatUnit, target: CombatUnit, amount: float, is_crit: bool, text_col: Color) -> void:
	if not target.alive:
		return
	var remaining: float = maxf(1.0, amount)
	var had_shield: bool = target.shield > 0.0
	if target.shield > 0.0:
		var absorbed: float = minf(target.shield, remaining)
		target.shield -= absorbed
		remaining -= absorbed
		if had_shield and target.shield <= 0.0 and target.team == 0 and _relic_stacks("deflector_harmonics") > 0:
			shockwaves.append({"pos": target.pos, "radius": 8.0, "max_radius": 115.0, "color": Color(0.38, 0.72, 1.0), "life": 0.35, "max_life": 0.35})
			for e in enemy_units:
				if e.alive and e.pos.distance_to(target.pos) <= 120.0:
					_apply_damage(target, e, target.max_hp * 0.35 * float(_relic_stacks("deflector_harmonics")), false, Color(0.45, 0.78, 1.0))
	if remaining > 0.0:
		target.hp -= remaining
	# Spiked Bone Plates: frontline reflects incoming damage back at enemy attackers
	if target.team == 0 and target.role == "front" and attacker != null and attacker.team == 1 and attacker.alive:
		var thorns_s: int = _relic_stacks("thorns_carapace")
		if thorns_s > 0:
			var refl: float = maxf(1.0, amount * 0.28 * float(thorns_s))
			_apply_damage(null, attacker, refl, false, Color(0.92, 0.84, 0.64))
	target.hit_flash = 1.0
	if is_crit:
		shake_intensity = maxf(shake_intensity, 4.5 if target.is_boss else 2.2)
		AudioManager.play_sfx("crit", -11.5, 0.08, 0.10)

	var label: String = FormatUtil.format_num(amount) + ("!" if is_crit else "")
	_spawn_floating_text(target.pos + Vector2(randf_range(-12.0, 12.0), -34.0), label, text_col, is_crit)
	_spawn_burst(target.pos + Vector2(0, -10), target.accent if is_crit else Color(0.98, 0.94, 0.85), 8 if is_crit else 4)

	if target.hp <= 0.0:
		_kill_unit(target)


func _kill_unit(unit: CombatUnit) -> void:
	if not unit.alive:
		return
	unit.alive = false
	unit.hp = 0.0
	_spawn_burst(unit.pos, unit.color, 24 if unit.is_boss else 12)
	_spawn_burst(unit.pos, unit.accent, 14 if unit.is_boss else 6)
	if unit.is_boss:
		shake_intensity = 12.0
		shockwaves.append({"pos": unit.pos, "radius": 12.0, "max_radius": 165.0, "color": unit.accent, "life": 0.65, "max_life": 0.65})
	if unit.team == 1:
		wave_enemies_slain += 1
		var is_champ: bool = (not unit.is_boss and unit.unit_name.begins_with("Alpha "))
		AudioManager.play_sfx("kill", -11.0 if not unit.is_boss else -6.0, 0.07, 0.10)
		var base_bio: float = (4.5 + float(current_wave) * 2.0) * pow(1.24, float(current_era))
		if unit.is_boss:
			base_bio *= 5.0
		var salvage_mult: float = 1.0 + 0.45 * float(_relic_stacks("chrono_salvage")) + 0.40 * float(_relic_stacks("bone_totem"))
		var econ_gear: Dictionary = GameState.get_team_economy_gear_bonuses(player_units.size())
		enemy_killed.emit(floorf(base_bio * salvage_mult * (1.0 + float(econ_gear["bio_pct"]))), unit.is_boss)

		# Gold, Craft Materials, Equipment Loot, Gems & Visual Flair drops!
		var base_gold: float = (4.0 + float(current_wave) * 1.6) * pow(1.42, float(current_era))
		if unit.is_boss:
			base_gold *= 6.0
		elif is_champ:
			base_gold *= 2.8
		var gold_amt: float = maxf(2.0, floorf(base_gold * (1.0 + float(econ_gear["gold_pct"]))))
		GameState.add_gold(gold_amt)
		_spawn_floating_text(unit.pos + Vector2(10.0, -24.0), "+%sG" % FormatUtil.format_num(gold_amt), Color(1.0, 0.86, 0.28), false)

		var luck_add: float = minf(0.18, float(GameState.get_luck_level()) * 0.015)
		var mat_chance: float = 1.0 if (unit.is_boss or is_champ) else 0.44
		if randf() < mat_chance:
			var mdef: Dictionary = GameDatabase.get_material_for_era(current_era)
			var mcnt: int = 4 if unit.is_boss else (2 if is_champ else 1)
			GameState.add_material(String(mdef["id"]), mcnt)
			_spawn_floating_text(unit.pos + Vector2(-10.0, -40.0), "+%d %s" % [mcnt, String(mdef["name"])], mdef["color"], false)

		var gear_chance: float = 1.0 if unit.is_boss else (0.48 if is_champ else (0.08 + luck_add * 0.4))
		if randf() < gear_chance:
			var min_r: String = "rare" if unit.is_boss else ("common" if is_champ else "trash")
			var loot: Dictionary = GameState.roll_gear_item(current_era, "", min_r)
			if not loot.is_empty():
				GameState.grant_loot_item(loot)
				var rdef: Dictionary = GameDatabase.get_rarity(String(loot["rarity"]))
				var tpl: Dictionary = GameDatabase.get_gear_template(String(loot["tpl_id"]))
				_spawn_burst(unit.pos, rdef["color"], 18)
				_spawn_floating_text(unit.pos + Vector2(0.0, -56.0), "★ LOOT: %s!" % String(tpl.get("name", "Gear")), rdef["color"], true)

		var gem_chance: float = 0.68 if unit.is_boss else (0.25 if is_champ else (0.035 + luck_add * 0.25))
		if randf() < gem_chance:
			var gkeys: Array = GameDatabase.GEMS.keys()
			var gid: String = String(gkeys[randi() % gkeys.size()])
			var gdef: Dictionary = GameDatabase.get_gem(gid)
			GameState.grant_gem(gid)
			_spawn_burst(unit.pos, gdef["color"], 14)
			_spawn_floating_text(unit.pos + Vector2(0.0, -72.0), "◆ GEM: %s!" % String(gdef["name"]), gdef["color"], true)

		var flair_chance: float = 0.45 if unit.is_boss else (0.14 if is_champ else (0.018 + luck_add * 0.15))
		if randf() < flair_chance:
			var fkeys: Array = GameDatabase.FLAIRS.keys()
			var fid: String = String(fkeys[randi() % fkeys.size()])
			var fdef: Dictionary = GameDatabase.get_flair(fid)
			GameState.grant_flair(fid)
			_spawn_burst(unit.pos, fdef["color"], 16)
			_spawn_floating_text(unit.pos + Vector2(0.0, -86.0), "✦ FLAIR: %s!" % String(fdef["name"]), fdef["color"], true)

		loot_dropped.emit(gold_amt)
	else:
		# Fallen ally feeds permanent Bloodline / Extinction Grit!
		AudioManager.play_sfx("kill", -10.5, 0.08, 0.06)
		_spawn_floating_text(unit.pos + Vector2(0, -40), "+1 BLOODLINE", Color(0.45, 0.92, 1.0), false)
		var ritual_s: int = _relic_stacks("blood_ritual")
		if ritual_s > 0:
			warcry_timer = maxf(warcry_timer, 4.0)
			var heal_r: float = minf(0.75, 0.25 * float(ritual_s))
			for ally in player_units:
				if ally.alive:
					var h_amt: float = ally.max_hp * heal_r
					ally.hp = minf(ally.max_hp, ally.hp + h_amt)
					shockwaves.append({"pos": ally.pos, "radius": 6.0, "max_radius": 66.0, "color": Color(0.96, 0.28, 0.32), "life": 0.42, "max_life": 0.42})
					_spawn_floating_text(ally.pos + Vector2(0, -32), "BLOOD FRENZY!", Color(1.0, 0.40, 0.42), true)
		ally_died.emit(unit)


func trigger_epoch_ascension_fx(banner_msg: String) -> void:
	var bounds: Vector2 = _get_bounds()
	var band: Vector2 = _get_ground_band(bounds.y)
	shake_intensity = maxf(shake_intensity, 9.0)
	AudioManager.play_sfx("era_up", -6.0, 0.1, 0.0)
	for u in player_units:
		if u.alive:
			u.hp = u.max_hp
			var bonus_sh: float = u.max_hp * 0.40
			u.shield = maxf(u.shield, bonus_sh)
			u.max_shield = maxf(u.max_shield, u.shield)
			_spawn_burst(u.pos, Color(1.0, 0.88, 0.34), 16)
	_spawn_floating_text(Vector2(bounds.x * 0.46, band.x - 18.0), banner_msg, Color(1.0, 0.90, 0.38), true)
	queue_redraw()


func _spawn_floating_text(pos: Vector2, text: String, col: Color, big: bool) -> void:
	if floating_texts.size() > 55:
		floating_texts.pop_front()
	floating_texts.append({
		"pos": pos,
		"vel": Vector2(randf_range(-18.0, 18.0), -52.0),
		"text": text,
		"color": col,
		"big": big,
		"life": 0.76,
		"max_life": 0.76,
	})


func _scroll_ground_props(dx: float) -> void:
	var span: float = maxf(size.x, 1200.0) + 120.0
	for gp in ground_props:
		var nx: float = float(gp["x"]) - dx
		while nx < -60.0:
			nx += span
		while nx > span - 60.0:
			nx -= span
		gp["x"] = nx


func _spawn_footstep_dust(pos: Vector2, heavy: bool) -> void:
	var cnt: int = 4 if heavy else 2
	var col: Color = GameDatabase.get_era(current_era)["ground_top"].lightened(0.28)
	for _i in range(cnt):
		if particles.size() > 210:
			particles.pop_front()
		particles.append({
			"pos": pos + Vector2(randf_range(-8.0, 8.0), randf_range(-3.0, 3.0)),
			"vel": Vector2(randf_range(-36.0, -8.0), randf_range(-28.0, -8.0)),
			"size": randf_range(3.5, 7.0) if heavy else randf_range(2.2, 4.4),
			"color": Color(col.r, col.g, col.b, 0.58),
			"life": randf_range(0.22, 0.42),
			"max_life": 0.42,
		})


func _spawn_burst(pos: Vector2, col: Color, count: int) -> void:
	for _i in range(count):
		if particles.size() > 180:
			particles.pop_front()
		var ang: float = randf() * TAU
		var spd: float = randf_range(40.0, 165.0)
		particles.append({
			"pos": pos,
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"size": randf_range(2.4, 5.8),
			"color": col,
			"life": randf_range(0.24, 0.58),
			"max_life": 0.58,
		})


func _update_vfx(dt: float) -> void:
	for i in range(beams.size() - 1, -1, -1):
		beams[i]["life"] = float(beams[i]["life"]) - dt
		if float(beams[i]["life"]) <= 0.0:
			beams.remove_at(i)

	for i in range(slash_arcs.size() - 1, -1, -1):
		slash_arcs[i]["life"] = float(slash_arcs[i]["life"]) - dt
		if float(slash_arcs[i]["life"]) <= 0.0:
			slash_arcs.remove_at(i)

	for i in range(shockwaves.size() - 1, -1, -1):
		var sw: Dictionary = shockwaves[i]
		sw["life"] = float(sw["life"]) - dt
		var t: float = 1.0 - clampf(float(sw["life"]) / float(sw["max_life"]), 0.0, 1.0)
		sw["radius"] = lerpf(8.0, float(sw["max_radius"]), t)
		if float(sw["life"]) <= 0.0:
			shockwaves.remove_at(i)

	for i in range(particles.size() - 1, -1, -1):
		var pt: Dictionary = particles[i]
		pt["life"] = float(pt["life"]) - dt
		pt["pos"] = Vector2(pt["pos"]) + Vector2(pt["vel"]) * dt
		pt["vel"] = Vector2(pt["vel"]) * (1.0 - minf(dt * 3.0, 0.9))
		if float(pt["life"]) <= 0.0:
			particles.remove_at(i)

	for i in range(floating_texts.size() - 1, -1, -1):
		var ft: Dictionary = floating_texts[i]
		ft["life"] = float(ft["life"]) - dt
		ft["pos"] = Vector2(ft["pos"]) + Vector2(ft["vel"]) * dt
		if float(ft["life"]) <= 0.0:
			floating_texts.remove_at(i)


# ==============================================================================
# ENHANCED 2D RENDERING (PAINTED BACKDROPS + CEL-SHADED ARTICULATED UNITS + VFX)
# ==============================================================================

func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 10.0 or h <= 10.0:
		return

	var shake_off: Vector2 = Vector2.ZERO
	if shake_intensity > 0.1:
		shake_off = Vector2(randf_range(-shake_intensity, shake_intensity), randf_range(-shake_intensity, shake_intensity))
	draw_set_transform(shake_off, 0.0, Vector2.ONE)

	_draw_era_backdrop(w, h, shake_off)
	_draw_ambient_motes(w, h)

	# Depth-sort alive units by Y
	var draw_list: Array[CombatUnit] = []
	for u in player_units:
		if u.alive:
			draw_list.append(u)
	for e in enemy_units:
		if e.alive:
			draw_list.append(e)
	draw_list.sort_custom(func(a: CombatUnit, b: CombatUnit) -> bool: return a.pos.y < b.pos.y)

	for u in draw_list:
		_draw_unit(u, shake_off)

	_draw_projectiles_and_vfx()
	_draw_foreground_weather(w, h)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_env_badge()
	_draw_boss_bar(w)
	_draw_onslaught_hud(w)
	_draw_era_banner(w, h)
	_draw_hover_tooltip(w, h)


func _draw_cover_texture(tex: Texture2D, w: float, h: float, alpha: float, env_idx: int = 0, base_offset: Vector2 = Vector2.ZERO) -> void:
	if tex == null:
		return
	var ts: Vector2 = tex.get_size()
	if ts.x <= 0.0 or ts.y <= 0.0:
		return
	var ev: Dictionary = ENV_VARIANTS[clampi(env_idx, 0, ENV_VARIANTS.size() - 1)]
	var zoom: float = float(ev["zoom"]) + sin(elapsed_time * 0.20) * 0.006
	var pan: Vector2 = Vector2(ev["pan"])
	# Anchor vertically to arena height so BOTH the full sky/landmarks AND the entire walkable floor (67%..96%) stay aligned!
	var draw_h: float = h * 1.06 * zoom
	var natural_w: float = ts.x * (draw_h / ts.y)
	var draw_w: float = clampf(maxf(natural_w, w * 0.72), natural_w, natural_w * 1.18)
	var oy: float = (h - draw_h) * 0.65
	var tint: Color = ev["tint"]
	var mod: Color = Color(tint.r, tint.g, tint.b, alpha)

	# Seamless mirror-tiled horizontal scrolling as you progress through waves!
	var period: float = draw_w * 2.0
	var env_shift: float = draw_w if bool(ev["flip"]) else 0.0
	var sx: float = fposmod(world_scroll_x + env_shift + pan.x * draw_w, period)
	var first_tile: int = int(floorf(sx / draw_w))
	var start_x: float = -(sx - float(first_tile) * draw_w)

	for ti in range(5):
		var tx: float = start_x + float(ti) * draw_w
		if tx > w + 2.0:
			break
		if tx + draw_w < -2.0:
			continue
		var is_mirrored: bool = ((first_tile + ti) % 2 != 0)
		if is_mirrored:
			draw_set_transform(base_offset + Vector2(tx + draw_w, oy), 0.0, Vector2(-1.0, 1.0))
			draw_texture_rect(tex, Rect2(0.0, 0.0, draw_w, draw_h), false, mod)
		else:
			draw_set_transform(base_offset + Vector2(tx, oy), 0.0, Vector2.ONE)
			draw_texture_rect(tex, Rect2(0.0, 0.0, draw_w, draw_h), false, mod)
	draw_set_transform(base_offset, 0.0, Vector2.ONE)


func _draw_ground_parallax(w: float, h: float) -> void:
	var gcol: Color = GameDatabase.get_era(current_era)["ground_bottom"].darkened(0.18)
	var ev: Dictionary = ENV_VARIANTS[clampi(current_env, 0, ENV_VARIANTS.size() - 1)]
	var lit: Color = ev["unit_light"]
	var prop_col: Color = gcol.lerp(lit, 0.14)
	for gp in ground_props:
		var px: float = float(gp["x"])
		if px < -40.0 or px > w + 40.0:
			continue
		var py: float = float(gp["ny"]) * h
		var pw: float = float(gp["w"])
		var ph: float = float(gp["h"])
		var k: int = int(gp["kind"])
		if k == 0:
			# Ground boulder / rubble ridge
			draw_colored_polygon(PackedVector2Array([
				Vector2(px - pw * 0.5, py),
				Vector2(px - pw * 0.25, py - ph),
				Vector2(px + pw * 0.30, py - ph * 0.78),
				Vector2(px + pw * 0.5, py),
			]), Color(prop_col.r, prop_col.g, prop_col.b, 0.42))
		elif k == 1:
			# Soft parallax shadow patch / track rut
			draw_rect(Rect2(px - pw * 0.6, py - 2.0, pw * 1.2, 3.5), Color(0.02, 0.02, 0.04, 0.22))
		else:
			# Subtle grass tuft / glowing crystal / floor panel seam
			draw_line(Vector2(px, py), Vector2(px - 3.0, py - ph), Color(prop_col.r * 1.2, prop_col.g * 1.2, prop_col.b * 1.1, 0.36), 1.6)
			draw_line(Vector2(px + 3.0, py), Vector2(px + 6.0, py - ph * 0.85), Color(prop_col.r * 1.2, prop_col.g * 1.2, prop_col.b * 1.1, 0.32), 1.4)


func _draw_era_backdrop(w: float, h: float, base_offset: Vector2 = Vector2.ZERO) -> void:
	var cur_tex: Texture2D = era_textures[current_era] if current_era < era_textures.size() else null
	var prev_tex: Texture2D = era_textures[prev_era] if prev_era < era_textures.size() else null

	if cur_tex != null:
		if era_crossfade < 1.0 and prev_tex != null:
			_draw_cover_texture(prev_tex, w, h, 1.0, prev_env, base_offset)
			_draw_cover_texture(cur_tex, w, h, era_crossfade, current_env, base_offset)
		elif env_crossfade < 1.0:
			_draw_cover_texture(cur_tex, w, h, 1.0, prev_env, base_offset)
			_draw_cover_texture(cur_tex, w, h, env_crossfade, current_env, base_offset)
		else:
			_draw_cover_texture(cur_tex, w, h, 1.0, current_env, base_offset)

		var ev: Dictionary = ENV_VARIANTS[clampi(current_env, 0, ENV_VARIANTS.size() - 1)]
		var wash: Color = ev["sky_wash"]
		draw_rect(Rect2(0.0, 0.0, w, h * 0.58), wash)
		_draw_celestial_sky(w, h)
		if lightning_flash > 0.02:
			draw_rect(Rect2(0.0, 0.0, w, h), Color(0.84, 0.92, 1.0, lightning_flash * 0.28))

		# Subtle atmospheric depth gradient blending horizon and grounding the battle plane
		draw_rect(Rect2(0.0, h * 0.58, w, h * 0.10), Color(0.05, 0.05, 0.08, 0.12))
		draw_rect(Rect2(0.0, h * 0.67, w, h * 0.33), Color(0.02, 0.03, 0.06, 0.20))
		_draw_ground_parallax(w, h)
	else:
		# Clean gradient fallback if texture hasn't loaded
		var era_data: Dictionary = GameDatabase.get_era(current_era)
		var sky_top: Color = era_data["sky_top"]
		var sky_bot: Color = era_data["sky_bottom"]
		var gnd_top: Color = era_data["ground_top"]
		var gnd_bot: Color = era_data["ground_bottom"]
		var horizon_y: float = h * 0.54
		draw_rect(Rect2(0, 0, w, horizon_y), sky_top.lerp(sky_bot, 0.5))
		draw_rect(Rect2(0, horizon_y, w, h - horizon_y), gnd_top.lerp(gnd_bot, 0.5))


func _draw_celestial_sky(w: float, h: float) -> void:
	var a: float = env_crossfade
	if current_env == 0 or current_env == 1:
		# Soft diagonal sunlit god-rays streaming across the upper valley
		var sun_x: float = w * (0.20 if current_env == 0 else 0.78)
		var ray_col: Color = Color(1.0, 0.90, 0.62, 0.055 * a)
		for ri in range(3):
			var spread: float = float(ri - 1) * 110.0
			draw_colored_polygon(PackedVector2Array([
				Vector2(sun_x + spread * 0.35, 0.0),
				Vector2(sun_x + spread * 0.35 + 72.0, 0.0),
				Vector2(sun_x + spread + 210.0, h * 0.72),
				Vector2(sun_x + spread + 70.0, h * 0.72),
			]), ray_col)
	elif current_env == 3:
		# Twinkling night stars + glowing crescent moon (or ringed gas giant in Era 4/5)
		for st in sky_stars:
			var tw: float = (0.35 + 0.55 * sin(elapsed_time * 2.4 + float(st["p"]))) * a
			draw_circle(Vector2(float(st["nx"]) * w, float(st["ny"]) * h), float(st["r"]), Color(0.86, 0.92, 1.0, tw))
		var mp: Vector2 = Vector2(w * 0.76, h * 0.17)
		draw_circle(mp, 42.0, Color(0.60, 0.76, 1.0, 0.14 * a))
		draw_circle(mp, 20.0, Color(0.92, 0.95, 1.0, 0.85 * a))
		if current_era >= 4:
			draw_arc(mp, 34.0, -0.4, PI + 0.4, 24, Color(0.42, 0.86, 1.0, 0.55 * a), 2.5)
		else:
			draw_circle(mp + Vector2(-7.0, -3.0), 17.0, Color(0.08, 0.12, 0.24, 0.86 * a))
	elif current_env == 5:
		# Dramatic Total Solar Eclipse / Blood Moon hanging over Epoch Boss waves!
		var ep: Vector2 = Vector2(w * 0.50, h * 0.18)
		var pulse: float = 1.0 + sin(elapsed_time * 3.0) * 0.06
		draw_circle(ep, 54.0 * pulse, Color(0.98, 0.22, 0.14, 0.18 * a))
		draw_circle(ep, 34.0 * pulse, Color(1.0, 0.48, 0.18, 0.34 * a))
		draw_circle(ep, 22.0, Color(0.04, 0.02, 0.05, 0.94 * a))
		draw_arc(ep, 23.0, 0.0, TAU, 32, Color(1.0, 0.64, 0.24, 0.92 * a), 3.0)


func _draw_foreground_weather(w: float, h: float) -> void:
	if current_env != 4 and current_env != 5:
		return
	var a: float = env_crossfade
	for d in weather_drops:
		var dx: float = float(d["nx"]) * w
		var dy: float = float(d["ny"]) * h
		var dl: float = float(d["len"])
		if current_env == 5:
			# Swirling crimson-gold boss ash & embers
			draw_circle(Vector2(dx, dy), 2.1, Color(1.0, 0.44, 0.18, 0.55 * a))
		elif current_era == 0 or current_era == 2:
			# Drifting blizzard snow / frosty flurries
			draw_circle(Vector2(dx, dy), 2.3, Color(0.92, 0.96, 1.0, 0.62 * a))
		elif current_era >= 4:
			# High-speed cosmic meteor / subspace streaks
			draw_line(Vector2(dx, dy), Vector2(dx + dl * 1.4, dy - dl * 0.55), Color(0.48, 0.90, 1.0, 0.42 * a), 1.5)
		else:
			# Slanting heavy storm rain
			draw_line(Vector2(dx, dy), Vector2(dx + dl * 0.32, dy - dl), Color(0.76, 0.88, 1.0, 0.38 * a), 1.3)


func _draw_env_badge() -> void:
	var ev: Dictionary = ENV_VARIANTS[clampi(current_env, 0, ENV_VARIANTS.size() - 1)]
	var era_short: String = String(GameDatabase.get_era(current_era)["short_name"])
	var txt: String = "%s • %s" % [era_short.to_upper(), String(ev["name"]).to_upper()]
	var font: Font = get_theme_default_font()
	var bw: float = 260.0
	draw_rect(Rect2(12.0, 12.0, bw, 26.0), Color(0.04, 0.05, 0.09, 0.84))
	var accent: Color = ev["unit_light"]
	draw_rect(Rect2(12.0, 12.0, bw, 26.0), Color(accent.r, accent.g, accent.b, 0.60), false, 1.4)
	draw_string(font, Vector2(21.0, 30.0), txt, HORIZONTAL_ALIGNMENT_LEFT, bw - 16.0, 13, Color(0.0, 0.0, 0.0, 0.9))
	draw_string(font, Vector2(20.0, 29.0), txt, HORIZONTAL_ALIGNMENT_LEFT, bw - 16.0, 13, accent.lightened(0.18))


func _draw_ambient_motes(w: float, h: float) -> void:
	var col: Color = GameDatabase.get_era(current_era)["accent"]
	for m in ambient_motes:
		var mx: float = float(m["nx"]) * w
		var my: float = float(m["ny"]) * h
		var sz: float = float(m["size"])
		var pulse: float = 0.45 + 0.45 * sin(elapsed_time * 3.0 + float(m["phase"]))
		if current_era == 5:
			draw_line(Vector2(mx, my), Vector2(mx + sz * 5.0, my), Color(col.r, col.g, col.b, 0.40 * pulse), 1.6)
		elif current_era == 0 or current_era == 3:
			draw_circle(Vector2(mx, my), sz * 0.7, Color(1.0, 0.56, 0.18, 0.55 * pulse))
		else:
			draw_circle(Vector2(mx, my), sz * 0.65, Color(col.r, col.g, col.b, 0.35 * pulse))


func _draw_outlined_circle(center: Vector2, radius: float, fill: Color, outline: Color = Color(0.05, 0.06, 0.09, 0.92), width: float = 2.0) -> void:
	draw_circle(center, radius, fill)
	draw_arc(center, radius, 0.0, TAU, 18, outline, width)


func _draw_outlined_rect(rect: Rect2, fill: Color, outline: Color = Color(0.05, 0.06, 0.09, 0.92), width: float = 2.0) -> void:
	draw_rect(rect, fill)
	draw_rect(rect, outline, false, width)


func _draw_capsule_limb(a: Vector2, b: Vector2, width: float, col: Color, outline: Color = Color(0.05, 0.06, 0.09, 0.92)) -> void:
	draw_line(a, b, outline, width + 3.0)
	draw_line(a, b, col, width)


func _is_caster_unit(u: CombatUnit) -> bool:
	if u.role == "mage":
		return true
	return u.def_id in [
		"fire_shaman", "oracle_priest", "cave_totemist", "alchemist",
		"warp_weaver", "psionic_squid", "tesla_medic",
		"ash_mystic", "sun_pyromancer", "archmage", "aether_arcanist", "nova_psion", "subspace_magus",
	]


func _draw_articulated_sprite(
	tex: Texture2D, h: float, mod: Color,
	is_moving: bool, is_floating: bool, move_cycle: float, anim_phase: float,
	windup: float, attack_anim: float, hit_flash: float,
	is_boss: bool, is_caster: bool, proj_type: String, laugh_timer: float
) -> void:
	# Seamless 3x4 shared-vertex articulated skeletal mesh (6 strictly convex textured quads):
	# Independently scissors left/right legs with planted stance feet + coils/whips torso & arms on swings/casts!
	var half_w: float = h * 0.5
	var base_x: Array[float] = [-half_w, 0.0, half_w]
	var base_y: Array[float] = [-h, -h * 0.66, -h * 0.37, 0.0]
	var u_coords: Array[float] = [0.0, 0.5, 1.0]
	var v_coords: Array[float] = [0.0, 0.34, 0.63, 1.0]

	var stride_amp: float = h * (0.082 if is_boss else 0.122)
	var lift_amp: float = h * (0.042 if is_boss else 0.068)
	var s_walk: float = sin(move_cycle) if (is_moving and not is_floating) else 0.0
	var c_walk: float = cos(move_cycle) if (is_moving and not is_floating) else 0.0
	var walk_on: float = 1.0 if (is_moving and not is_floating) else 0.0

	var snap: float = pow(sin(attack_anim * PI), 0.55) if attack_anim > 0.0 else 0.0
	var cleave_wave: float = sin(attack_anim * PI) if attack_anim > 0.0 else 0.0
	var breath: float = sin(anim_phase * 1.1)
	var hip_bob: float = -absf(s_walk) * h * (0.018 if is_boss else 0.028)
	var is_melee: bool = (proj_type == "melee")
	var is_gun: bool = proj_type in ["bullet", "laser", "phaser"]

	# Build 4x3 deformed vertex grid (local space: +X = forward, -Y = up, Y=0 = ground line)
	var grid: Array = []
	for r in range(4):
		var row_pts: Array[Vector2] = []
		for c in range(3):
			var px: float = base_x[c]
			var py: float = base_y[r]
			if r == 3:
				# FEET ROW: genuine alternating scissor stride — swinging foot lifts while stance foot stays planted flat!
				if c == 0:
					px += s_walk * stride_amp
					py -= maxf(0.0, c_walk) * lift_amp * walk_on
					if is_melee and snap > 0.0:
						px -= h * 0.030 * snap
				elif c == 2:
					px -= s_walk * stride_amp
					py -= maxf(0.0, -c_walk) * lift_amp * walk_on
					if is_melee and snap > 0.0:
						px += h * 0.048 * snap
				else:
					px += s_walk * stride_amp * 0.14
					py -= absf(s_walk) * h * 0.012
			elif r == 2:
				# HIPS / WAIST ROW: knee-bend weight transfer + billowing caster robes
				py += hip_bob - breath * h * 0.008
				px += c_walk * h * 0.020 * walk_on - hit_flash * h * 0.04
				if is_caster:
					var robe_w: float = (windup * 0.042 + snap * 0.036) * h
					if c == 0:
						px -= robe_w
					elif c == 2:
						px += robe_w * 0.65
				elif is_melee:
					px += (snap * 0.04 - windup * 0.03) * h
			elif r == 1:
				# CHEST / SHOULDERS / ARMS ROW: counter-sway + attack coil/whip/cast thrust/recoil
				py += hip_bob - breath * h * 0.018
				px -= c_walk * h * 0.026 * walk_on + hit_flash * h * 0.065
				if is_caster:
					px += (snap * 0.115 - windup * 0.035) * h
					py -= windup * h * 0.038
					if c == 2:
						# Raised casting hand / staff surges upward on charge, then thrusts toward target!
						px += snap * h * 0.068
						py += (-windup * 0.055 - snap * 0.015) * h + sin(elapsed_time * 26.0) * 1.1 * windup
					elif c == 0:
						px -= snap * h * 0.025
				elif is_melee:
					px += (snap * 0.105 - windup * 0.080) * h
					py += (cleave_wave * 0.032 - windup * 0.026) * h
					if c == 2:
						# Front weapon shoulder pulls high back on windup, then whips forward & down on swing!
						px += (snap * 0.070 - windup * 0.045) * h
						py += (cleave_wave * 0.065 - windup * 0.060) * h
				elif is_gun:
					# Aim crouch -> sharp backward kickback recoil on shot
					px += (-snap * 0.085 + windup * 0.020) * h
					py += (windup * 0.022 - snap * 0.015) * h
				else:
					# Bow / spear / sling draw -> brisk forward release
					px += (snap * 0.088 - windup * 0.060) * h
					if c == 0:
						px -= windup * h * 0.045
			else:
				# HEAD / TOP ROW: follows torso arc cleanly
				py += hip_bob - breath * h * 0.024
				px -= c_walk * h * 0.032 * walk_on + hit_flash * h * 0.085
				if is_caster:
					px += (snap * 0.125 - windup * 0.052) * h
					py -= (windup * 0.055 + snap * 0.015) * h
					if c == 2:
						py -= windup * h * 0.042
				elif is_melee:
					px += (snap * 0.135 - windup * 0.105) * h
					py += (cleave_wave * 0.042 - windup * 0.032) * h
				elif is_gun:
					px += (-snap * 0.105 + windup * 0.015) * h
					py -= snap * h * 0.020
				else:
					px += (snap * 0.105 - windup * 0.075) * h
				if laugh_timer > 0.0:
					var lw: float = absf(sin(elapsed_time * 14.0 + anim_phase))
					px -= h * (0.06 + lw * 0.05)
					py -= h * lw * 0.03
			row_pts.append(Vector2(px, py))
		grid.append(row_pts)

	var quad_cols: PackedColorArray = PackedColorArray([mod, mod, mod, mod])
	for r in range(3):
		for c in range(2):
			var p00: Vector2 = grid[r][c]
			var p10: Vector2 = grid[r][c + 1]
			var p11: Vector2 = grid[r + 1][c + 1]
			var p01: Vector2 = grid[r + 1][c]
			var pts: PackedVector2Array = PackedVector2Array([p00, p10, p11, p01])
			var uvs: PackedVector2Array = PackedVector2Array([
				Vector2(u_coords[c], v_coords[r]),
				Vector2(u_coords[c + 1], v_coords[r]),
				Vector2(u_coords[c + 1], v_coords[r + 1]),
				Vector2(u_coords[c], v_coords[r + 1]),
			])
			draw_polygon(pts, quad_cols, uvs, tex)


func _draw_mage_ground_sigil(foot_pos: Vector2, base_offset: Vector2, rx: float, col: Color, intensity: float) -> void:
	if intensity <= 0.02:
		return
	var r: float = rx * (1.28 + intensity * 0.22)
	draw_set_transform(base_offset + foot_pos, 0.0, Vector2(1.0, 0.34))
	draw_circle(Vector2.ZERO, r * 1.08, Color(col.r, col.g, col.b, 0.16 * intensity))
	var spin: float = elapsed_time * 2.4
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(col.r, col.g, col.b, 0.82 * intensity), 2.4)
	draw_arc(Vector2.ZERO, r * 0.72, spin, spin + TAU * 0.85, 24, Color(1.0, 0.96, 0.88, 0.72 * intensity), 1.6)
	# Counter-rotating 6-point inscribed arcane rune star
	var tri1: PackedVector2Array = PackedVector2Array()
	var tri2: PackedVector2Array = PackedVector2Array()
	for i in range(4):
		var a1: float = spin + float(i % 3) * (TAU / 3.0)
		var a2: float = -spin + PI / 3.0 + float(i % 3) * (TAU / 3.0)
		tri1.append(Vector2(cos(a1), sin(a1)) * (r * 0.92))
		tri2.append(Vector2(cos(a2), sin(a2)) * (r * 0.92))
	draw_polyline(tri1, Color(col.r, col.g, col.b, 0.65 * intensity), 1.4)
	draw_polyline(tri2, Color(1.0, 0.95, 0.85, 0.52 * intensity), 1.2)
	draw_set_transform(base_offset, 0.0, Vector2.ONE)


func _draw_mage_cast_hand_fx(foot_pos: Vector2, facing: float, sprite_h: float, col: Color, windup: float, attack_anim: float, power_flash: float, base_offset: Vector2) -> void:
	var charge: float = maxf(windup, power_flash * 0.85)
	var cast_pt: Vector2 = foot_pos + Vector2(facing * sprite_h * (0.28 + attack_anim * 0.10), -sprite_h * (0.64 + windup * 0.06))
	# 1. Channeling: swirling inward-converging mana wisps + swelling glowing spell orb!
	if charge > 0.04:
		var orb_r: float = (4.0 + charge * 9.5) * (sprite_h / 84.0)
		draw_circle(cast_pt, orb_r * 2.1, Color(col.r, col.g, col.b, 0.24 * charge))
		draw_circle(cast_pt, orb_r * 1.15, Color(col.r, col.g, col.b, 0.72 * charge))
		draw_circle(cast_pt, orb_r * 0.52, Color(1.0, 1.0, 1.0, 0.92 * charge))
		for i in range(5):
			var phase: float = fmod(elapsed_time * 3.4 + float(i) * 0.20, 1.0)
			var dist_r: float = lerpf(28.0, 3.0, phase) * (sprite_h / 84.0)
			var ang: float = elapsed_time * 5.2 + float(i) * (TAU / 5.0) + phase * 1.8
			var mp: Vector2 = cast_pt + Vector2(cos(ang), sin(ang)) * dist_r
			draw_circle(mp, (2.2 + (1.0 - phase) * 1.8), Color(col.r, col.g, col.b, 0.80 * charge * (1.0 - phase * 0.4)))
			draw_circle(mp, 1.2, Color(1.0, 1.0, 1.0, 0.90 * charge))
	# 2. Spell Release: directional vertical arcane casting ring expanding in front of the caster!
	if attack_anim > 0.05 or power_flash > 0.05:
		var rel: float = maxf(attack_anim, power_flash)
		var expand: float = 1.0 - rel
		var ring_r: float = (10.0 + expand * 22.0) * (sprite_h / 84.0)
		draw_set_transform(base_offset + cast_pt + Vector2(facing * expand * 12.0, 0.0), 0.0, Vector2(0.42, 1.0))
		draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 24, Color(col.r, col.g, col.b, 0.88 * rel), 3.2)
		draw_arc(Vector2.ZERO, ring_r * 0.72, 0.0, TAU, 20, Color(1.0, 1.0, 1.0, 0.85 * rel), 1.8)
		draw_set_transform(base_offset, 0.0, Vector2.ONE)


func _draw_unit(u: CombatUnit, base_offset: Vector2 = Vector2.ZERO) -> void:
	var facing: float = 1.0 if u.team == 0 else -1.0
	var is_floating: bool = u.def_id in ["boss_orbital", "boss_leviathan", "boss_wyrm", "warp_weaver", "psionic_squid", "repair_drone", "turret_pod", "rift_stalker", "quantum_wraith"]
	var is_caster: bool = _is_caster_unit(u)
	var is_alpha: bool = (not u.is_boss and u.unit_name.begins_with("Alpha "))
	var hover_y: float = (sin(elapsed_time * 3.4 + float(u.uid)) * 7.5 - 12.0) if is_floating else 0.0

	# Pre-attack windup anticipation (casters get a longer visible spell-channeling windup!)
	var windup_dur: float = 0.48 if is_caster else 0.26
	var windup: float = 0.0
	if u.in_combat_range and battle_active and u.attack_timer > 0.0 and u.attack_timer < windup_dur and u.attack_anim <= 0.08:
		windup = clampf((windup_dur - u.attack_timer) / windup_dur, 0.0, 1.0)

	# Weighty grounded strike lunge curve (feet slide firmly along the floor with their shadow)
	var strike_snap: float = pow(sin(u.attack_anim * PI), 0.65) if u.attack_anim > 0.0 else 0.0
	var lunge_amt: float = (14.0 if u.is_boss else 11.0) if u.projectile_type == "melee" else (4.0 if is_caster else 2.5)
	var lunge: float = (strike_snap * lunge_amt - windup * (4.0 if u.projectile_type == "melee" else 1.5)) * facing
	var recoil: float = -u.hit_flash * 5.0 * facing

	# Subtle perspective depth scale based on Y position within the ground band
	var bounds: Vector2 = _get_bounds()
	var band: Vector2 = _get_ground_band(bounds.y)
	var depth_t: float = clampf((u.pos.y - band.x) / maxf(1.0, band.y - band.x), 0.0, 1.0)
	var depth_scale: float = lerpf(0.92, 1.08, depth_t)

	var foot_pos: Vector2 = u.pos + Vector2(lunge + recoil, 16.0)
	var ink: Color = Color(0.04, 0.05, 0.08, 0.95)

	# 1. Grounded contact shadow right under boots (dark ambient occlusion core + soft outer ellipse)
	var shadow_rx: float = (56.0 if u.is_boss else (33.0 if is_alpha else 25.0)) * depth_scale
	draw_set_transform(base_offset + foot_pos, 0.0, Vector2(1.0, 0.32))
	draw_circle(Vector2.ZERO, shadow_rx * 1.04, Color(0.0, 0.0, 0.0, 0.28))
	draw_circle(Vector2.ZERO, shadow_rx * 0.76, Color(0.0, 0.0, 0.0, 0.56))
	draw_circle(Vector2.ZERO, shadow_rx * 0.45, Color(0.0, 0.0, 0.0, 0.36))
	var team_ring: Color = Color(0.28, 0.88, 1.0, 0.62) if u.team == 0 else (Color(1.0, 0.26, 0.34, 0.78) if u.is_boss else (Color(1.0, 0.56, 0.20, 0.70) if is_alpha else Color(0.96, 0.30, 0.32, 0.46)))
	draw_arc(Vector2.ZERO, shadow_rx, 0.0, TAU, 28, team_ring, 3.0 if u.is_boss else 2.2)
	if u.team == 0:
		if u.has_any_ready_power():
			var pulse_r: float = shadow_rx + 5.0 + sin(elapsed_time * 6.0) * 3.0
			draw_arc(Vector2.ZERO, pulse_r, 0.0, TAU, 28, Color(1.0, 0.86, 0.28, 0.68), 2.4)
		if u == selected_unit:
			draw_arc(Vector2.ZERO, shadow_rx + 10.0, 0.0, TAU, 32, Color(1.0, 0.96, 0.46, 0.96), 3.4)
	if u == hovered_unit:
		draw_arc(Vector2.ZERO, shadow_rx + 7.0, 0.0, TAU, 28, Color(1.0, 1.0, 1.0, 0.88), 2.4)
	draw_set_transform(base_offset, 0.0, Vector2.ONE)

	# Rotating Arcane Ground Rune Sigil under casting mages!
	if is_caster:
		var sigil_power: float = maxf(maxf(windup, u.attack_anim * 0.9), u.cast_power_flash)
		if sigil_power > 0.05:
			_draw_mage_ground_sigil(foot_pos, base_offset, shadow_rx, u.accent, sigil_power)

	# 2. Render Realistic Painted Character / Boss Sprite with Articulated Scissor Legs & Swing/Cast Deformation
	var sp_info: Dictionary = _resolve_unit_sprite(u)
	var tex: Texture2D = sp_info["tex"]
	var base_sprite_h: float = (168.0 if u.is_boss else (98.0 if is_alpha else (94.0 if u.def_id == "war_chariot" else 84.0))) * float(sp_info["scale_mod"]) * depth_scale
	var step_hop: float = 0.0

	# Warcry golden back-aura
	if u.team == 0 and warcry_timer > 0.0:
		var aura_c: Vector2 = foot_pos + Vector2(0.0, -base_sprite_h * 0.48 + hover_y)
		draw_circle(aura_c, base_sprite_h * 0.44, Color(1.0, 0.82, 0.24, 0.14))
		draw_arc(aura_c, base_sprite_h * 0.46, 0.0, TAU, 24, Color(1.0, 0.86, 0.28, 0.65), 2.5)

	if tex != null:
		# Subtle environment + time-of-day ambient light grade so characters look physically lit by the sky
		var ev_cur: Dictionary = ENV_VARIANTS[clampi(current_env, 0, ENV_VARIANTS.size() - 1)]
		var env_light: Color = ev_cur["unit_light"]
		var mod: Color = Color(sp_info["tint"]).lerp(env_light, 0.20)
		if lightning_flash > 0.05:
			mod = mod.lerp(Color(1.25, 1.30, 1.40), lightning_flash * 0.35)
		if u.team == 1 and not u.is_boss and u.def_id not in ["cave_wolf", "rival_hunter", "dark_knight", "void_raider", "assimilator"]:
			mod = mod.lerp(Color(1.0, 0.78, 0.78), 0.14)
		if u.stun_timer > 0.0:
			mod = mod.lerp(Color(0.70, 0.85, 1.0), 0.35)
		if u.burn_timer > 0.0:
			mod = mod.lerp(Color(1.0, 0.56, 0.30), 0.28)
		if is_caster and (windup > 0.2 or u.cast_power_flash > 0.1):
			mod = mod.lerp(u.accent.lightened(0.45), maxf(windup * 0.22, u.cast_power_flash * 0.30))
		if u.hit_flash > 0.0:
			mod = mod.lerp(Color(1.85, 1.85, 1.85, 1.0), u.hit_flash * 0.75)

		var laugh_hop: float = 0.0
		if u.laugh_timer > 0.0:
			laugh_hop = -absf(sin(elapsed_time * 14.0 + float(u.uid))) * (4.2 if u.is_boss else 3.4)
		# Sink sprite bottom slightly into the contact shadow so boots sit firmly on the floor
		var foot_sink: float = base_sprite_h * 0.045
		var pivot: Vector2 = base_offset + foot_pos + Vector2(0.0, hover_y + laugh_hop + foot_sink)
		var xform: Transform2D = Transform2D(Vector2(facing, 0.0), Vector2(0.0, 1.0), pivot)
		draw_set_transform_matrix(xform)
		if u.team == 0 and u.squad_slot >= 0:
			GearRenderer.draw_back_gear(self, u.squad_slot, base_sprite_h, elapsed_time, u.move_cycle)
		_draw_articulated_sprite(
			tex, base_sprite_h, mod,
			u.is_moving, is_floating, u.move_cycle, u.anim_phase,
			windup, u.attack_anim, u.hit_flash,
			u.is_boss, is_caster, u.projectile_type, u.laugh_timer
		)
		if u.team == 0 and u.squad_slot >= 0:
			GearRenderer.draw_front_gear(self, u.squad_slot, base_sprite_h, elapsed_time, u.attack_anim, windup, is_caster)
		draw_set_transform(base_offset, 0.0, Vector2.ONE)

		# Crisp mocking speech bubble over laughing victorious enemies after a wipe!
		if u.laugh_timer > 0.0 and not u.laugh_text.is_empty():
			var font_l: Font = get_theme_default_font()
			var bw_l: float = maxf(108.0, float(u.laugh_text.length()) * 9.0 + 22.0)
			var bx_l: float = foot_pos.x - bw_l * 0.5
			var by_l: float = foot_pos.y - base_sprite_h + hover_y + laugh_hop - 42.0
			draw_rect(Rect2(bx_l, by_l, bw_l, 26.0), Color(0.98, 0.96, 0.90, 0.97))
			draw_rect(Rect2(bx_l, by_l, bw_l, 26.0), Color(0.10, 0.08, 0.12, 0.96), false, 2.0)
			draw_colored_polygon(PackedVector2Array([
				Vector2(foot_pos.x - 5.0, by_l + 26.0),
				Vector2(foot_pos.x + 5.0, by_l + 26.0),
				Vector2(foot_pos.x, by_l + 33.0),
			]), Color(0.98, 0.96, 0.90, 0.97))
			draw_string(font_l, Vector2(bx_l, by_l + 18.0), u.laugh_text, HORIZONTAL_ALIGNMENT_CENTER, bw_l, 13, Color(0.10, 0.05, 0.05))

		# Dedicated Mage Spellcasting VFX (converging mana wisps, growing spell orb, directional casting ring!)
		if is_caster:
			_draw_mage_cast_hand_fx(foot_pos, facing, base_sprite_h, u.accent, windup, u.attack_anim, u.cast_power_flash, base_offset)
		# Living ambient weapon/energy shimmer on elemental & futuristic units
		var mid_c: Vector2 = foot_pos + Vector2(facing * base_sprite_h * 0.22, -base_sprite_h * 0.56 + hover_y)
		if u.def_id == "fire_shaman":
			var fl: float = 0.7 + 0.3 * sin(elapsed_time * 15.0 + float(u.uid))
			draw_circle(mid_c + Vector2(facing * 6.0, -14.0), 14.0 * fl, Color(1.0, 0.52, 0.14, 0.26 * fl))
		elif is_caster:
			var gl: float = 0.65 + 0.35 * sin(elapsed_time * 5.0 + float(u.uid))
			draw_circle(mid_c, 14.0 * gl, Color(u.accent.r, u.accent.g, u.accent.b, 0.20 * gl))
		elif u.attack_anim > 0.45 and u.projectile_type != "melee":
			# Bright directional muzzle / bow release flash on ranged attacks!
			var muzzle_p: Vector2 = mid_c + Vector2(facing * 14.0, 2.0)
			draw_circle(muzzle_p, 14.0 * u.attack_anim, Color(u.accent.r, u.accent.g, u.accent.b, 0.68 * u.attack_anim))
			draw_circle(muzzle_p, 5.5 * u.attack_anim, Color(1.0, 1.0, 1.0, 0.90 * u.attack_anim))
			draw_line(muzzle_p, muzzle_p + Vector2(facing * 18.0 * u.attack_anim, 0.0), Color(1.0, 0.96, 0.78, 0.85 * u.attack_anim), 2.8)
	else:
		_draw_outlined_circle(foot_pos + Vector2(0, -34.0), 18.0, u.color)

	# 3. Energy Shield Translucent Dome & Status VFX
	var top_y: float = foot_pos.y - base_sprite_h + hover_y + step_hop
	if u.shield > 0.0:
		var sc: Vector2 = foot_pos + Vector2(0.0, -base_sprite_h * 0.48 + hover_y)
		var sr: float = base_sprite_h * 0.48
		draw_circle(sc, sr, Color(0.24, 0.76, 1.0, 0.13))
		draw_arc(sc, sr, 0.0, TAU, 28, Color(0.45, 0.90, 1.0, 0.68), 2.2)
	if u.burn_timer > 0.0:
		var fp: Vector2 = foot_pos + Vector2(sin(elapsed_time * 14.0) * 8.0, -base_sprite_h * 0.62 + hover_y)
		draw_circle(fp, 6.5, Color(1.0, 0.46, 0.12, 0.85))
		draw_circle(fp + Vector2(0, -1.5), 3.2, Color(1.0, 0.92, 0.35, 0.95))
	if u.stun_timer > 0.0:
		draw_arc(Vector2(foot_pos.x, top_y - 2.0), 12.0, elapsed_time * 6.0, elapsed_time * 6.0 + 4.2, 14, Color(1.0, 0.90, 0.25), 2.6)

	# 4. Evolution Star Pips & Crisp HP / Trailing Damage / Shield Bar
	if u.team == 0 and u.evolution_tier > 0:
		var pip_y: float = top_y - 16.0
		var pips: int = mini(u.evolution_tier, 5)
		for idx in range(pips):
			var px: float = foot_pos.x + (float(idx) - float(pips - 1) * 0.5) * 9.0
			_draw_outlined_circle(Vector2(px, pip_y), 3.2, Color(1.0, 0.88, 0.25), ink, 1.2)

	var bar_w: float = 82.0 if u.is_boss else (48.0 if is_alpha else 42.0)
	var bar_h: float = 7.5 if u.is_boss else 5.5
	var bar_y: float = top_y - 9.0
	var hp_ratio: float = clampf(u.hp / maxf(u.max_hp, 1.0), 0.0, 1.0)
	var trail_ratio: float = clampf(float(hp_trails.get(u.uid, hp_ratio)), hp_ratio, 1.0)
	draw_rect(Rect2(foot_pos.x - bar_w * 0.5 - 1.5, bar_y - 1.5, bar_w + 3.0, bar_h + 3.0), Color(0.03, 0.04, 0.07, 0.90))
	if trail_ratio > hp_ratio:
		draw_rect(Rect2(foot_pos.x - bar_w * 0.5, bar_y, bar_w * trail_ratio, bar_h), Color(1.0, 0.96, 0.88, 0.85))
	var fill_col: Color = Color(0.28, 0.94, 0.48) if u.team == 0 else Color(0.96, 0.28, 0.34)
	draw_rect(Rect2(foot_pos.x - bar_w * 0.5, bar_y, bar_w * hp_ratio, bar_h), fill_col)
	if u.shield > 0.0:
		var s_ratio: float = clampf(u.shield / maxf(u.max_hp, 1.0), 0.0, 1.0)
		draw_rect(Rect2(foot_pos.x - bar_w * 0.5, bar_y - 4.0, bar_w * s_ratio, 3.0), Color(0.38, 0.86, 1.0))


func _draw_projectiles_and_vfx() -> void:
	# Dynamic tapered crescent weapon slash smears (sweep smoothly through the cleave arc!)
	for sl in slash_arcs:
		var alpha: float = clampf(float(sl["life"]) / float(sl["max_life"]), 0.0, 1.0)
		var progress: float = 1.0 - alpha
		var col: Color = sl["color"]
		var facing: float = float(sl["facing"])
		var style: String = String(sl.get("style", "normal"))
		var center: Vector2 = sl["pos"]
		var rad: float = float(sl["radius"]) * (0.92 + progress * 0.22)
		var base_dir: float = 0.0 if facing > 0.0 else PI
		var sweep_sign: float = -facing if style == "rogue_rev" else facing
		var head_a: float = base_dir + sweep_sign * lerpf(-1.28, 1.18, minf(1.0, progress * 1.45))
		var tail_a: float = base_dir + sweep_sign * lerpf(-1.38, 0.35, progress)
		var segs: int = 10
		var outer_pts: PackedVector2Array = PackedVector2Array()
		var inner_pts: PackedVector2Array = PackedVector2Array()
		var max_thick: float = (18.0 if style == "boss" else (13.0 if style == "cleave" else 10.5)) * alpha
		for si in range(segs + 1):
			var frac: float = float(si) / float(segs)
			var ang: float = lerpf(tail_a, head_a, frac)
			var taper: float = sin(frac * PI) * (0.35 + 0.65 * frac)
			var nvec: Vector2 = Vector2(cos(ang), sin(ang))
			outer_pts.append(center + nvec * (rad + max_thick * 0.45 * taper))
			inner_pts.append(center + nvec * maxf(4.0, rad - max_thick * taper))
		var crescent: PackedVector2Array = PackedVector2Array()
		for p_out in outer_pts:
			crescent.append(p_out)
		for si in range(inner_pts.size() - 1, -1, -1):
			crescent.append(inner_pts[si])
		if crescent.size() >= 6:
			draw_colored_polygon(crescent, Color(col.r, col.g, col.b, alpha * 0.72))
			draw_polyline(outer_pts, Color(1.0, 0.98, 0.90, alpha * 0.95), 2.4 * alpha)

	# Beams (Phasers, Lightning, Orbital Strikes)
	for b in beams:
		var alpha: float = clampf(float(b["life"]) / float(b["max_life"]), 0.0, 1.0)
		var col: Color = b["color"]
		draw_line(b["from"], b["to"], Color(col.r, col.g, col.b, alpha * 0.42), float(b["width"]) * 2.6)
		draw_line(b["from"], b["to"], Color(col.r, col.g, col.b, alpha), float(b["width"]))
		draw_line(b["from"], b["to"], Color(1.0, 1.0, 1.0, alpha), maxf(1.6, float(b["width"]) * 0.38))

	# Projectiles with motion trails
	for p in projectiles:
		var pos: Vector2 = p["pos"]
		var prev: Vector2 = p.get("prev_pos", pos)
		var col: Color = p["color"]
		var kind: String = String(p["kind"])
		var trail_dir: Vector2 = (pos - prev).normalized()
		if trail_dir.length_squared() > 0.01:
			draw_line(pos - trail_dir * 16.0, pos, Color(col.r, col.g, col.b, 0.42), 3.0)
		match kind:
			"rock":
				_draw_outlined_circle(pos, 5.0, Color(0.72, 0.72, 0.76))
			"fireball":
				draw_circle(pos, 10.0, Color(1.0, 0.45, 0.12, 0.35))
				draw_circle(pos, 6.5, Color(1.0, 0.50, 0.14))
				draw_circle(pos, 3.4, Color(1.0, 0.95, 0.45))
			"arrow", "bolt":
				var dir: float = 1.0 if int(p["team"]) == 0 else -1.0
				draw_line(pos - Vector2(dir * 11.0, 0), pos + Vector2(dir * 8.0, 0), col, 3.0)
			"laser":
				var dir: float = 1.0 if int(p["team"]) == 0 else -1.0
				draw_line(pos - Vector2(dir * 15.0, 0), pos + Vector2(dir * 12.0, 0), Color(0.28, 0.94, 1.0, 0.45), 7.5)
				draw_line(pos - Vector2(dir * 13.0, 0), pos + Vector2(dir * 10.0, 0), Color(0.90, 1.0, 1.0), 3.2)
			"psionic", "quantum":
				draw_circle(pos, 11.0, Color(col.r, col.g, col.b, 0.30))
				draw_circle(pos, 6.2, col)
				draw_arc(pos, 10.5, 0.0, TAU, 16, Color(1.0, 1.0, 1.0, 0.85), 2.0)
			_:
				_draw_outlined_circle(pos, 4.8, col)

	# Shockwaves
	for sw in shockwaves:
		var alpha: float = clampf(float(sw["life"]) / float(sw["max_life"]), 0.0, 1.0)
		var col: Color = sw["color"]
		draw_arc(sw["pos"], float(sw["radius"]), 0.0, TAU, 28, Color(col.r, col.g, col.b, alpha * 0.88), 4.0)

	# Particles
	for pt in particles:
		var alpha: float = clampf(float(pt["life"]) / float(pt["max_life"]), 0.0, 1.0)
		var col: Color = pt["color"]
		draw_circle(pt["pos"], float(pt["size"]) * alpha, Color(col.r, col.g, col.b, alpha))

	# Floating Damage / Heal Numbers
	var font: Font = get_theme_default_font()
	for ft in floating_texts:
		var alpha: float = clampf(float(ft["life"]) / float(ft["max_life"]), 0.0, 1.0)
		var col: Color = ft["color"]
		var fsize: int = 21 if bool(ft["big"]) else 16
		var ft_pos: Vector2 = Vector2(ft["pos"]) - Vector2(80.0, 0.0)
		draw_string(font, ft_pos + Vector2(1.8, 1.8), String(ft["text"]), HORIZONTAL_ALIGNMENT_CENTER, 160.0, fsize, Color(0, 0, 0, alpha * 0.95))
		draw_string(font, ft_pos, String(ft["text"]), HORIZONTAL_ALIGNMENT_CENTER, 160.0, fsize, Color(col.r, col.g, col.b, alpha))


func _draw_onslaught_hud(w: float) -> void:
	if not battle_active or wave_total_enemies <= 0:
		return
	var bw: float = 296.0
	var bx: float = w - bw - 12.0
	var by: float = 12.0
	var rem_total: int = maxi(0, wave_total_enemies - wave_enemies_slain)
	var ratio: float = clampf(float(wave_enemies_slain) / float(maxi(1, wave_total_enemies)), 0.0, 1.0)
	draw_rect(Rect2(bx, by, bw, 28), Color(0.05, 0.04, 0.08, 0.90))
	draw_rect(Rect2(bx + 2, by + 2, (bw - 4.0) * ratio, 24), Color(0.76, 0.22, 0.26, 0.80))
	var border_col: Color = Color(0.98, 0.42, 0.34) if not reinforcement_queue.is_empty() else Color(0.45, 0.84, 1.0)
	draw_rect(Rect2(bx, by, bw, 28), border_col, false, 1.6)
	var font: Font = get_theme_default_font()
	var reinf_tag: String = ("  • +%d SURGING" % reinforcement_queue.size()) if not reinforcement_queue.is_empty() else "  • FINAL LINE"
	var txt: String = "ONSLAUGHT: %d LEFT%s" % [rem_total, reinf_tag]
	draw_string(font, Vector2(bx + 11.0, by + 20.0), txt, HORIZONTAL_ALIGNMENT_LEFT, bw - 16.0, 13, Color(0.0, 0.0, 0.0, 0.90))
	draw_string(font, Vector2(bx + 10.0, by + 19.0), txt, HORIZONTAL_ALIGNMENT_LEFT, bw - 16.0, 13, Color(1.0, 0.98, 0.94))


func _draw_boss_bar(w: float) -> void:
	var boss: CombatUnit = null
	for e in enemy_units:
		if e.is_boss and e.alive:
			boss = e
			break
	if boss == null:
		return
	var bw: float = minf(520.0, w * 0.56)
	var bx: float = (w - bw) * 0.5
	var by: float = 12.0
	var ratio: float = clampf(boss.hp / maxf(boss.max_hp, 1.0), 0.0, 1.0)
	var trail: float = clampf(float(hp_trails.get(boss.uid, ratio)), ratio, 1.0)
	draw_rect(Rect2(bx - 3, by - 3, bw + 6, 32), Color(0.05, 0.04, 0.08, 0.94))
	if trail > ratio:
		draw_rect(Rect2(bx, by, bw * trail, 26), Color(1.0, 0.92, 0.80, 0.85))
	draw_rect(Rect2(bx, by, bw * ratio, 26), Color(0.90, 0.20, 0.28))
	draw_rect(Rect2(bx - 3, by - 3, bw + 6, 32), GameDatabase.get_era(current_era)["accent"], false, 2.0)
	var font: Font = get_theme_default_font()
	var label: String = "EPOCH BOSS: %s  (%s / %s)" % [boss.unit_name, FormatUtil.format_num(boss.hp), FormatUtil.format_num(boss.max_hp)]
	draw_string(font, Vector2(bx + 13.0, by + 20.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.0, 0.0, 0.0, 0.92))
	draw_string(font, Vector2(bx + 12.0, by + 19.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.98, 0.94))


func _draw_era_banner(w: float, h: float) -> void:
	if era_banner_timer <= 0.0:
		return
	var alpha: float = clampf(era_banner_timer / 0.65, 0.0, 1.0)
	var font: Font = get_theme_default_font()
	var box_h: float = 84.0
	var by: float = h * 0.18
	draw_rect(Rect2(0, by, w, box_h), Color(0.03, 0.05, 0.10, 0.88 * alpha))
	var accent: Color = GameDatabase.get_era(current_era)["accent"]
	draw_line(Vector2(0, by), Vector2(w, by), Color(accent.r, accent.g, accent.b, alpha), 3.0)
	draw_line(Vector2(0, by + box_h), Vector2(w, by + box_h), Color(accent.r, accent.g, accent.b, alpha), 3.0)
	draw_string(font, Vector2(0, by + 39.0), era_banner_title, HORIZONTAL_ALIGNMENT_CENTER, w, 27, Color(1.0, 0.98, 0.92, alpha))
	draw_string(font, Vector2(0, by + 66.0), era_banner_subtitle, HORIZONTAL_ALIGNMENT_CENTER, w, 16, Color(accent.r, accent.g, accent.b, alpha))


func _draw_hover_tooltip(w: float, h: float) -> void:
	if hovered_unit == null or not hovered_unit.alive:
		return
	var u: CombatUnit = hovered_unit
	var font: Font = get_theme_default_font()
	var lines: Array[String] = []
	var header: String = ("BOSS: " + u.unit_name) if u.is_boss else u.get_display_title()
	var era_short: String = String(GameDatabase.get_era(u.era)["short_name"])
	var team_str: String = "ALLY" if u.team == 0 else ("EPOCH BOSS" if u.is_boss else "ENEMY")
	var combat_style: String = GameDatabase.get_combat_style(u.projectile_type)
	var role_lbl: String = GameDatabase.get_role_label(u.role)
	lines.append("%s • %s • %s • %s" % [team_str, era_short, combat_style, role_lbl])
	if not u.traits.is_empty():
		lines.append("Traits: " + ", ".join(PackedStringArray(u.traits)).to_upper())
	var sh_txt: String = (" (+%s SH)" % FormatUtil.format_num(u.shield)) if u.shield >= 1.0 else ""
	var extra_style: String = " • Cleave" if u.cleave else (" • AoE Splash" if u.splash > 0.0 else "")
	lines.append("HP: %s / %s%s  |  ATK: %s (%s%s)" % [FormatUtil.format_num(u.hp), FormatUtil.format_num(u.max_hp), sh_txt, FormatUtil.format_num(u.atk), combat_style, extra_style])
	if u.team == 0 and not u.power_ids.is_empty():
		var p_parts: Array[String] = []
		for pid in u.power_ids:
			var pd: Dictionary = GameDatabase.get_power(pid)
			if not pd.is_empty():
				var cd: float = u.get_power_cd(pid)
				var st: String = "READY" if cd <= 0.0 else ("%.1fs" % cd)
				p_parts.append("%s (%s)" % [String(pd["name"]), st])
		lines.append("Powers: " + "  •  ".join(PackedStringArray(p_parts)))
		lines.append("Click to select — click again to cast ready power!")
	elif not u.desc.is_empty():
		lines.append(u.desc)

	var box_w: float = 440.0
	var line_h: float = 21.0
	var box_h: float = 40.0 + float(lines.size()) * line_h
	var bx: float = clampf(u.pos.x + 28.0, 10.0, w - box_w - 10.0)
	if u.pos.x > w * 0.58:
		bx = clampf(u.pos.x - box_w - 28.0, 10.0, w - box_w - 10.0)
	var by: float = clampf(u.pos.y - box_h - 32.0, 10.0, h - box_h - 10.0)

	var border_col: Color = Color(1.0, 0.88, 0.34) if u == selected_unit else (Color(0.36, 0.90, 1.0) if u.team == 0 else Color(1.0, 0.36, 0.42))
	draw_rect(Rect2(bx, by, box_w, box_h), Color(0.04, 0.06, 0.11, 0.96))
	draw_rect(Rect2(bx, by, box_w, box_h), border_col, false, 2.2)
	draw_string(font, Vector2(bx + 12.0, by + 24.0), header, HORIZONTAL_ALIGNMENT_LEFT, box_w - 24.0, 17, border_col.lightened(0.24))
	for i in range(lines.size()):
		var l_col: Color = Color(1.0, 0.93, 0.58) if i == lines.size() - 1 and u.team == 0 else Color(0.93, 0.96, 1.0)
		draw_string(font, Vector2(bx + 12.0, by + 46.0 + float(i) * line_h), lines[i], HORIZONTAL_ALIGNMENT_LEFT, box_w - 24.0, 14, l_col)

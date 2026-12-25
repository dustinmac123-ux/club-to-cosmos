class_name ArmoryPreview
extends Control

## Live animated character preview widget for the Armory & Forge screen.
## Displays the selected Warband warrior wearing their equipped Weapon, Armor/Helm,
## Trinket, socketed Gem glints, and animated Visual Flair in real time!

var slot_idx: int = 0
var unit_def_id: String = "neanderthal_club"
var unit_title: String = "Club Neanderthal"
var _time: float = 0.0
var _swing_timer: float = 0.0
var _sprite_cache: Dictionary = {}


func _ready() -> void:
	clip_contents = true
	custom_minimum_size = Vector2(220, 165)


func set_preview_unit(p_slot: int, p_def_id: String, p_title: String) -> void:
	slot_idx = p_slot
	unit_def_id = p_def_id
	unit_title = p_title
	queue_redraw()


func trigger_preview_swing() -> void:
	_swing_timer = 1.0


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var dt: float = minf(delta, 0.05)
	_time += dt
	if _swing_timer > 0.0:
		_swing_timer = maxf(0.0, _swing_timer - dt * 2.4)
	queue_redraw()


func _get_unit_tex(def_id: String) -> Texture2D:
	var fallback_map: Dictionary = {
		"flint_stalker": "bone_hunter",
		"bronze_assassin": "phalanx_guard",
		"nightblade_rogue": "dark_knight",
		"clockwork_cutthroat": "arbalest",
		"phase_assassin": "void_raider",
		"cloak_operative": "void_raider",
		"ash_mystic": "fire_shaman",
		"sun_pyromancer": "oracle_priest",
		"archmage": "alchemist",
		"aether_arcanist": "alchemist",
		"nova_psion": "psionic_squid",
		"subspace_magus": "warp_weaver",
		"steam_walker": "boss_colossus",
		"trench_gunner": "arbalest",
		"tesla_medic": "alchemist",
		"exo_vanguard": "void_raider",
		"laser_marine": "void_raider",
		"repair_drone": "boss_orbital",
		"bio_vanguard": "dark_knight",
		"phaser_captain": "void_raider",
	}
	var key: String = String(fallback_map.get(def_id, def_id))
	if not ResourceLoader.exists("res://assets/sprites/" + key + ".png"):
		key = "neanderthal_club"
	if _sprite_cache.has(key):
		return _sprite_cache[key]
	if ResourceLoader.exists("res://assets/sprites/" + key + ".png"):
		var loaded: Variant = load("res://assets/sprites/" + key + ".png")
		if loaded is Texture2D:
			_sprite_cache[key] = loaded
			return loaded
	return null


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 40.0 or h < 40.0:
		return

	# Subtle RPG pedestal backdrop
	draw_rect(Rect2(0, 0, w, h), Color(0.05, 0.06, 0.11))
	var foot: Vector2 = Vector2(w * 0.50, h * 0.84)
	draw_set_transform(foot, 0.0, Vector2(1.0, 0.32))
	draw_circle(Vector2.ZERO, 62.0, Color(0.26, 0.52, 0.86, 0.16))
	draw_arc(Vector2.ZERO, 52.0, 0.0, TAU, 32, Color(0.45, 0.84, 1.0, 0.45), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var sprite_h: float = minf(118.0, h * 0.72)
	var breath: float = sin(_time * 3.0)
	var sy: float = 1.0 + breath * 0.024
	var sx: float = 1.0 - breath * 0.016
	var lean: float = clampf(sin(_time * 1.8) * 0.025 + sin(_swing_timer * PI) * 0.12, -0.14, 0.14)
	var foot_sink: float = sprite_h * 0.045
	var xform: Transform2D = Transform2D(Vector2(sx, 0.0), Vector2(-lean, sy), foot + Vector2(0.0, foot_sink))
	draw_set_transform_matrix(xform)

	# 1. Back Flair (cape, wings, frost)
	GearRenderer.draw_back_gear(self, slot_idx, sprite_h, _time, _time * 3.0)

	# 2. Warrior Sprite
	var tex: Texture2D = _get_unit_tex(unit_def_id)
	if tex != null:
		draw_texture_rect(tex, Rect2(-sprite_h * 0.5, -sprite_h, sprite_h, sprite_h), false, Color.WHITE)
	else:
		draw_circle(Vector2(0, -sprite_h * 0.5), 24.0, Color(0.85, 0.62, 0.34))

	# 3. Front Equipped Gear (Helm, Weapon, Trinket, Gem pips, Front Flair)
	GearRenderer.draw_front_gear(self, slot_idx, sprite_h, _time, _swing_timer)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var font: Font = get_theme_default_font()
	var title_txt: String = "SLOT %d — %s" % [slot_idx + 1, unit_title.to_upper()]
	draw_string(font, Vector2(1.0, 21.0), title_txt, HORIZONTAL_ALIGNMENT_CENTER, w, 14, Color(0.0, 0.0, 0.0, 0.85))
	draw_string(font, Vector2(0.0, 20.0), title_txt, HORIZONTAL_ALIGNMENT_CENTER, w, 14, Color(1.0, 0.92, 0.48))

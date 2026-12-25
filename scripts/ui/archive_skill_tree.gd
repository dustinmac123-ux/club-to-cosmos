class_name ArchiveSkillTree
extends Control

## Interactive visual Constellation Skill Tree for the Temporal Archive.
## Renders connected nodes radiating from the central Temporal Core, with
## animated energy pulses, custom node icons, hover inspection, click-to-upgrade,
## and celebratory particle bursts.

signal node_selected(upgrade_id: String)
signal node_purchased(upgrade_id: String)

const NODE_RADIUS: float = 20.0
const CORE_POS: Vector2 = Vector2(0.50, 0.39)

var hovered_id: String = ""
var selected_id: String = "ancestral_might"
var _time: float = 0.0
var _stars: Array[Dictionary] = []
var _bursts: Array[Dictionary] = []


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_exited.connect(func() -> void: hovered_id = ""; queue_redraw())
	for _i in range(70):
		_stars.append({
			"nx": randf(),
			"ny": randf(),
			"r": randf_range(0.9, 2.2),
			"p": randf() * TAU,
		})


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var dt: float = minf(delta, 0.05)
	_time += dt
	for i in range(_bursts.size() - 1, -1, -1):
		var b: Dictionary = _bursts[i]
		b["life"] = float(b["life"]) - dt
		b["pos"] = Vector2(b["pos"]) + Vector2(b["vel"]) * dt
		if float(b["life"]) <= 0.0:
			_bursts.remove_at(i)
	queue_redraw()


func _node_screen_pos(norm_pos: Vector2) -> Vector2:
	var pad_x: float = 54.0
	var pad_y: float = 42.0
	var uw: float = maxf(120.0, size.x - pad_x * 2.0)
	var uh: float = maxf(120.0, size.y - pad_y * 2.0)
	return Vector2(pad_x + norm_pos.x * uw, pad_y + norm_pos.y * uh)


func _find_node_at(pt: Vector2) -> String:
	for m in GameDatabase.META_UPGRADES:
		var np: Vector2 = _node_screen_pos(m["tree_pos"])
		if pt.distance_to(np) <= NODE_RADIUS + 8.0:
			return String(m["id"])
	return ""


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		var hit: String = _find_node_at(mm.position)
		if hit != hovered_id:
			hovered_id = hit
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not hit.is_empty() else Control.CURSOR_ARROW
			if not hit.is_empty():
				selected_id = hit
				node_selected.emit(hit)
			queue_redraw()
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var hit: String = _find_node_at(mb.position)
			if not hit.is_empty():
				selected_id = hit
				node_selected.emit(hit)
				if GameState.can_buy_meta(hit):
					if GameState.buy_meta(hit):
						var def: Dictionary = GameDatabase.get_meta_upgrade(hit)
						var np: Vector2 = _node_screen_pos(def["tree_pos"])
						_spawn_purchase_burst(np, def.get("color", Color(0.4, 0.9, 1.0)))
						AudioManager.play_sfx("heal", -8.0, 0.04, 0.08)
						node_purchased.emit(hit)
				else:
					AudioManager.play_sfx("ui_click", -11.0, 0.04, 0.04)
				queue_redraw()


func trigger_burst_for_node(upgrade_id: String) -> void:
	var def: Dictionary = GameDatabase.get_meta_upgrade(upgrade_id)
	if def.is_empty():
		return
	var np: Vector2 = _node_screen_pos(def["tree_pos"])
	_spawn_purchase_burst(np, def.get("color", Color(0.4, 0.9, 1.0)))


func _spawn_purchase_burst(origin: Vector2, col: Color) -> void:
	for _i in range(20):
		var a: float = randf() * TAU
		var s: float = randf_range(50.0, 175.0)
		_bursts.append({
			"pos": origin,
			"vel": Vector2(cos(a), sin(a)) * s,
			"col": col.lightened(0.25),
			"size": randf_range(2.5, 5.5),
			"life": randf_range(0.30, 0.60),
			"max_life": 0.60,
		})


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 40.0 or h < 40.0:
		return

	# Deep cosmic star-chart background
	draw_rect(Rect2(0, 0, w, h), Color(0.04, 0.05, 0.10))
	for s in _stars:
		var tw: float = 0.35 + 0.45 * sin(_time * 2.0 + float(s["p"]))
		draw_circle(Vector2(float(s["nx"]) * w, float(s["ny"]) * h), float(s["r"]), Color(0.75, 0.86, 1.0, tw))

	var core_pt: Vector2 = _node_screen_pos(CORE_POS)
	# Subtle concentric star-chart rings around Temporal Core
	draw_arc(core_pt, minf(w, h) * 0.24, 0.0, TAU, 48, Color(0.22, 0.34, 0.56, 0.22), 1.2)
	draw_arc(core_pt, minf(w, h) * 0.44, 0.0, TAU, 64, Color(0.22, 0.34, 0.56, 0.16), 1.2)

	# Branch headings + top-center purchasable upgrade banner
	var font: Font = get_theme_default_font()
	var affordable_count: int = 0
	for m_chk in GameDatabase.META_UPGRADES:
		if GameState.can_buy_meta(String(m_chk["id"])):
			affordable_count += 1
	_draw_crisp_text(font, Vector2(16, 22), "EVOLUTIONARY POWER & WARBAND", HORIZONTAL_ALIGNMENT_LEFT, 340, 13, Color(1.0, 0.82, 0.42, 0.95))
	_draw_crisp_text(font, Vector2(w - 356, 22), "CHRONO AUTOMATION & WARP TECH", HORIZONTAL_ALIGNMENT_RIGHT, 340, 13, Color(0.76, 0.66, 1.0, 0.95))
	if affordable_count > 0:
		var bw: float = 470.0
		var bx: float = (w - bw) * 0.5
		var pulse_a: float = 0.78 + 0.22 * sin(_time * 4.5)
		draw_rect(Rect2(bx, 5.0, bw, 24.0), Color(0.06, 0.26, 0.14, 0.95))
		draw_rect(Rect2(bx, 5.0, bw, 24.0), Color(0.32, 1.0, 0.56, pulse_a), false, 1.8)
		var btxt: String = "★ %d UPGRADE%s READY — CLICK ANY GREEN [BUY!] NODE ★" % [affordable_count, "S" if affordable_count != 1 else ""]
		_draw_crisp_text(font, Vector2(bx, 22.0), btxt, HORIZONTAL_ALIGNMENT_CENTER, bw, 13, Color(0.62, 1.0, 0.76))
	else:
		_draw_crisp_text(font, Vector2(0, 22.0), "Earn Chronons in battle to light up purchasable nodes", HORIZONTAL_ALIGNMENT_CENTER, w, 13, Color(0.74, 0.80, 0.92, 0.92))
	_draw_crisp_text(font, Vector2(0, h - 9), "EPOCH BREAKTHROUGHS (CONQUER BOSSES: W15 • W40 • W80 • W140 • W225)", HORIZONTAL_ALIGNMENT_CENTER, w, 13, Color(1.0, 0.90, 0.46, 0.95))

	# 1. Draw connecting constellation edges first
	for m in GameDatabase.META_UPGRADES:
		var uid: String = String(m["id"])
		var child_pt: Vector2 = _node_screen_pos(m["tree_pos"])
		var parent_id: String = String(m.get("parent", ""))
		# Keep the bottom Epoch Breakthrough track as a clean horizontal spine (no line crossing Row 3)
		if String(m.get("category", "")) == "epoch" and parent_id.is_empty():
			continue
		var parent_pt: Vector2 = core_pt
		if not parent_id.is_empty():
			var pdef: Dictionary = GameDatabase.get_meta_upgrade(parent_id)
			if not pdef.is_empty():
				parent_pt = _node_screen_pos(pdef["tree_pos"])

		var unlocked: bool = GameState.is_meta_unlocked(uid)
		var owned: bool = GameState.get_meta_level(uid) > 0
		var col: Color = m.get("color", Color(0.4, 0.8, 1.0))
		if owned:
			draw_line(parent_pt, child_pt, Color(col.r, col.g, col.b, 0.35), 7.0)
			draw_line(parent_pt, child_pt, col, 2.8)
			# Animated traveling energy spark along active edge
			var pulse_t: float = fmod(_time * 0.65 + float(uid.hash() % 100) * 0.01, 1.0)
			var spark_pt: Vector2 = parent_pt.lerp(child_pt, pulse_t)
			draw_circle(spark_pt, 3.6, Color(1.0, 1.0, 1.0, 0.90))
		elif unlocked:
			draw_line(parent_pt, child_pt, Color(col.r, col.g, col.b, 0.45), 2.2)
		else:
			draw_line(parent_pt, child_pt, Color(0.24, 0.28, 0.38, 0.45), 1.6)

	# 2. Draw Central Temporal Core Hub
	var core_r: float = 28.0
	draw_circle(core_pt, core_r + 12.0, Color(0.28, 0.72, 1.0, 0.14 + 0.06 * sin(_time * 3.0)))
	draw_arc(core_pt, core_r + 6.0, _time * 0.8, _time * 0.8 + 4.8, 28, Color(0.40, 0.86, 1.0, 0.72), 2.0)
	draw_circle(core_pt, core_r, Color(0.08, 0.12, 0.22))
	draw_arc(core_pt, core_r, 0.0, TAU, 32, Color(0.45, 0.90, 1.0), 2.6)
	_draw_crisp_text(font, core_pt + Vector2(-40, -2), "TEMPORAL", HORIZONTAL_ALIGNMENT_CENTER, 80, 10, Color(0.76, 0.95, 1.0))
	_draw_crisp_text(font, core_pt + Vector2(-40, 12), "GEN %d" % GameState.generation, HORIZONTAL_ALIGNMENT_CENTER, 80, 12, Color(1.0, 0.92, 0.48))
	var grit_atk: int = int(roundf(GameState.get_death_atk_bonus() * 100.0))
	var grit_hp: int = int(roundf(GameState.get_death_hp_bonus() * 100.0))
	_draw_crisp_text(font, core_pt + Vector2(-140, -core_r - 12), "Bloodline: +%d%% ATK / +%d%% HP (%d fallen)" % [grit_atk, grit_hp, GameState.total_unit_deaths], HORIZONTAL_ALIGNMENT_CENTER, 280, 12, Color(0.72, 0.94, 1.0, 0.98))

	# 3. Draw every Skill Tree Node
	for m in GameDatabase.META_UPGRADES:
		var uid: String = String(m["id"])
		var pt: Vector2 = _node_screen_pos(m["tree_pos"])
		var lvl: int = GameState.get_meta_level(uid)
		var max_lvl: int = int(m["max_level"])
		var cost: float = GameState.get_meta_cost(uid)
		var unlocked: bool = GameState.is_meta_unlocked(uid)
		var maxed: bool = GameState.is_meta_maxed(uid)
		var can_buy: bool = GameState.can_buy_meta(uid)
		var col: Color = m.get("color", Color(0.4, 0.8, 1.0))
		var is_sel: bool = (uid == selected_id)
		var is_hov: bool = (uid == hovered_id)

		# Unmistakable neon-emerald pulsing beacon halo + orbiting arcs when affordable!
		if can_buy:
			var pr: float = NODE_RADIUS + 7.5 + sin(_time * 5.2) * 3.5
			draw_circle(pt, pr + 5.0, Color(0.22, 0.98, 0.50, 0.16))
			draw_circle(pt, pr, Color(0.28, 1.0, 0.56, 0.26))
			draw_arc(pt, pr, 0.0, TAU, 28, Color(0.36, 1.0, 0.60, 0.95), 2.8)
			var spin: float = _time * 2.2
			draw_arc(pt, NODE_RADIUS + 13.0, spin, spin + 1.35, 16, Color(1.0, 0.94, 0.42, 0.92), 2.2)
			draw_arc(pt, NODE_RADIUS + 13.0, spin + PI, spin + PI + 1.35, 16, Color(1.0, 0.94, 0.42, 0.92), 2.2)
		if is_sel or is_hov:
			draw_arc(pt, NODE_RADIUS + 4.5, 0.0, TAU, 28, Color(1.0, 0.95, 0.55, 0.95), 2.8)

		# Node body fill & border (strong contrast between affordable BUY nodes vs dimmed unaffordable nodes)
		var fill: Color
		var rim: Color
		if can_buy:
			fill = col.lerp(Color(0.12, 0.44, 0.24), 0.52).darkened(0.22)
			rim = Color(0.38, 1.0, 0.62)
		elif maxed:
			fill = col.darkened(0.55)
			rim = col.lightened(0.28)
		elif unlocked:
			fill = col.darkened(0.76) if lvl > 0 else Color(0.09, 0.10, 0.16)
			rim = col.darkened(0.28) if lvl > 0 else Color(0.34, 0.40, 0.52)
		else:
			fill = Color(0.06, 0.07, 0.10)
			rim = Color(0.22, 0.25, 0.34)
		draw_circle(pt, NODE_RADIUS, fill)
		draw_arc(pt, NODE_RADIUS, 0.0, TAU, 26, rim, 3.6 if can_buy else (2.4 if lvl > 0 else 1.8))

		# Custom procedural icon inside the node
		var icon_col: Color = Color(0.96, 1.0, 0.96) if can_buy else (rim if unlocked else Color(0.34, 0.38, 0.46))
		_draw_node_icon(pt, String(m.get("icon", "star")), icon_col)

		# Crisp floating [BUY!] pill badge on top-right corner of every affordable node
		if can_buy:
			var badge_rect: Rect2 = Rect2(pt.x + 5.0, pt.y - NODE_RADIUS - 10.0, 40.0, 16.0)
			draw_rect(badge_rect, Color(0.22, 0.96, 0.50))
			draw_rect(badge_rect, Color(0.95, 1.0, 0.85), false, 1.2)
			draw_string(font, Vector2(badge_rect.position.x, badge_rect.position.y + 12.5), "BUY!", HORIZONTAL_ALIGNMENT_CENTER, badge_rect.size.x, 11, Color(0.02, 0.08, 0.04))

		# Node name below + rank/cost pill (crisp high-contrast with dark drop-shadow for handheld screens!)
		var label_col: Color = Color(0.76, 1.0, 0.84) if can_buy else (Color(0.96, 0.98, 1.0) if unlocked else Color(0.64, 0.68, 0.78))
		_draw_crisp_text(font, pt + Vector2(-72, NODE_RADIUS + 13), String(m["name"]), HORIZONTAL_ALIGNMENT_CENTER, 144, 12, label_col)
		var sub_txt: String
		var sub_col: Color
		if maxed:
			sub_txt = "UNLOCKED" if max_lvl == 1 else "MAX (%d/%d)" % [lvl, max_lvl]
			sub_col = Color(1.0, 0.90, 0.40)
		elif not unlocked:
			sub_txt = "LOCKED"
			sub_col = Color(0.66, 0.64, 0.74)
		elif max_lvl <= 0:
			sub_txt = ("▲ Lv.%d • %s Chr" if can_buy else "Lv.%d • %s Chr") % [lvl, FormatUtil.format_num(cost)]
			sub_col = Color(0.46, 1.0, 0.66) if can_buy else Color(0.76, 0.82, 0.92)
		else:
			sub_txt = ("▲ %d/%d • %s Chr" if can_buy else "%d/%d • %s Chr") % [lvl, max_lvl, FormatUtil.format_num(cost)]
			sub_col = Color(0.46, 1.0, 0.66) if can_buy else Color(0.76, 0.82, 0.92)
		_draw_crisp_text(font, pt + Vector2(-72, NODE_RADIUS + 26), sub_txt, HORIZONTAL_ALIGNMENT_CENTER, 144, 11, sub_col)

	# 4. Celebratory purchase bursts
	for b in _bursts:
		var alpha: float = clampf(float(b["life"]) / float(b["max_life"]), 0.0, 1.0)
		var col: Color = b["col"]
		draw_circle(b["pos"], float(b["size"]) * alpha, Color(col.r, col.g, col.b, alpha))


func _draw_crisp_text(font: Font, pos: Vector2, txt: String, align: HorizontalAlignment, max_w: float, fsize: int, col: Color) -> void:
	draw_string(font, pos + Vector2(1.2, 1.2), txt, align, max_w, fsize, Color(0.0, 0.0, 0.0, 0.92))
	draw_string(font, pos, txt, align, max_w, fsize, col)


func _draw_node_icon(c: Vector2, kind: String, col: Color) -> void:
	match kind:
		"sword":
			draw_line(c + Vector2(-9, 9), c + Vector2(9, -9), col, 3.2)
			draw_line(c + Vector2(-5, 1), c + Vector2(1, 7), col, 2.6)
		"heart":
			draw_circle(c + Vector2(-4.5, -3), 5.5, col)
			draw_circle(c + Vector2(4.5, -3), 5.5, col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-9.5, -1), c + Vector2(9.5, -1), c + Vector2(0, 10)]), col)
		"squad":
			draw_circle(c + Vector2(0, -5), 4.2, col)
			draw_circle(c + Vector2(-8, -1), 3.4, col.darkened(0.15))
			draw_circle(c + Vector2(8, -1), 3.4, col.darkened(0.15))
			draw_rect(Rect2(c.x - 5, c.y + 1, 10, 8), col)
		"banner":
			draw_line(c + Vector2(-6, -11), c + Vector2(-6, 11), col, 2.6)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-5, -10), c + Vector2(10, -5), c + Vector2(-5, 2)]), col)
		"dna":
			draw_arc(c + Vector2(0, -5), 6.0, 0.0, PI, 10, col, 2.4)
			draw_arc(c + Vector2(0, 5), 6.0, PI, TAU, 10, col, 2.4)
			draw_line(c + Vector2(-5, -5), c + Vector2(5, 5), col, 2.0)
			draw_line(c + Vector2(5, -5), c + Vector2(-5, 5), col, 2.0)
		"fossil":
			draw_arc(c, 9.0, 0.0, TAU * 0.82, 16, col, 2.6)
			draw_arc(c, 4.5, 0.5, TAU * 0.85, 12, col, 2.2)
		"speed":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-9, -7), c + Vector2(0, 0), c + Vector2(-9, 7)]), col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -7), c + Vector2(9, 0), c + Vector2(0, 7)]), col)
		"ai":
			draw_rect(Rect2(c.x - 7, c.y - 7, 14, 14), col, false, 2.4)
			draw_circle(c, 3.5, col)
		"brain":
			draw_arc(c + Vector2(-3.5, 0), 6.5, 0.0, TAU, 14, col, 2.2)
			draw_arc(c + Vector2(3.5, 0), 6.5, 0.0, TAU, 14, col, 2.2)
		"loop":
			draw_arc(c + Vector2(-5, 0), 5.5, 0.0, TAU, 14, col, 2.4)
			draw_arc(c + Vector2(5, 0), 5.5, 0.0, TAU, 14, col, 2.4)
		"warp":
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(0, -11), c + Vector2(3, -3), c + Vector2(11, 0), c + Vector2(3, 3),
				c + Vector2(0, 11), c + Vector2(-3, 3), c + Vector2(-11, 0), c + Vector2(-3, -3)
			]), col)
		"epoch":
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(0, -10), c + Vector2(9, -3), c + Vector2(6, 8), c + Vector2(-6, 8), c + Vector2(-9, -3)
			]), col)
			draw_circle(c, 3.2, Color(0.06, 0.08, 0.14))
		"luck":
			# Four-leaf clover icon
			draw_circle(c + Vector2(0, -4.5), 4.0, col)
			draw_circle(c + Vector2(0, 4.5), 4.0, col)
			draw_circle(c + Vector2(-4.5, 0), 4.0, col)
			draw_circle(c + Vector2(4.5, 0), 4.0, col)
			draw_circle(c, 2.0, Color(1.0, 0.96, 0.60))
		"bolt":
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(2, -9), c + Vector2(-6, 1), c + Vector2(0, 1),
				c + Vector2(-2, 9), c + Vector2(6, -1), c + Vector2(0, -1)
			]), col)
		"market":
			draw_circle(c, 7.5, col.darkened(0.25))
			draw_arc(c, 7.5, 0.0, TAU, 18, col, 2.0)
			draw_line(c + Vector2(0, -5), c + Vector2(0, 5), col, 2.0)
			draw_line(c + Vector2(-3.5, -2.5), c + Vector2(3.5, -2.5), col, 1.8)
			draw_line(c + Vector2(-3.5, 2.5), c + Vector2(3.5, 2.5), col, 1.8)
		"bio":
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(0, -9), c + Vector2(7, 1), c + Vector2(4, 8), c + Vector2(-4, 8), c + Vector2(-7, 1)
			]), col)
			draw_line(c + Vector2(0, -4), c + Vector2(0, 7), Color(0.06, 0.14, 0.08), 1.8)
		"shield":
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(-7, -7), c + Vector2(7, -7), c + Vector2(7, 1), c + Vector2(0, 9), c + Vector2(-7, 1)
			]), col)
			draw_line(c + Vector2(0, -5), c + Vector2(0, 6), Color(0.06, 0.10, 0.18), 1.8)
		"fang":
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(-6, -7), c + Vector2(-1, -7), c + Vector2(-4, 8)
			]), col)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(1, -7), c + Vector2(6, -7), c + Vector2(4, 8)
			]), col)
		"skull":
			draw_circle(c + Vector2(0, -2), 6.5, col)
			draw_rect(Rect2(c.x - 4.0, c.y + 3.0, 8.0, 4.5), col)
			draw_circle(c + Vector2(-2.4, -2), 1.8, Color(0.06, 0.05, 0.10))
			draw_circle(c + Vector2(2.4, -2), 1.8, Color(0.06, 0.05, 0.10))
		"vault":
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(-6, -8), c + Vector2(6, -8), c + Vector2(0, 0)
			]), col)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(-6, 8), c + Vector2(6, 8), c + Vector2(0, 0)
			]), col)
		"dagger":
			# Twin crossed assassin daggers
			draw_line(c + Vector2(-7, 7), c + Vector2(7, -7), col, 2.4)
			draw_line(c + Vector2(7, 7), c + Vector2(-7, -7), col, 2.4)
			draw_line(c + Vector2(-6, 2), c + Vector2(-2, 6), Color(1.0, 0.88, 0.42), 2.0)
			draw_line(c + Vector2(6, 2), c + Vector2(2, 6), Color(1.0, 0.88, 0.42), 2.0)
		"staff":
			# Arcane wizard staff with glowing orb
			draw_line(c + Vector2(-6, 8), c + Vector2(3, -3), col, 2.4)
			draw_circle(c + Vector2(4.5, -5.0), 5.0, col.lightened(0.25))
			draw_circle(c + Vector2(4.5, -5.0), 2.2, Color(1.0, 1.0, 1.0))
		_:
			draw_circle(c, 6.0, col)

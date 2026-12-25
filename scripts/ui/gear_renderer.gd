class_name GearRenderer
extends RefCounted

## Shared visual renderer that draws equipped Weapons, Armor/Helms, Trinkets,
## socketed Gem glints, and animated Visual Flair directly onto a character
## in local planted-foot sprite space (origin = feet, +X = front, -Y = up).


static func _collect_flairs(slot_idx: int) -> Array[String]:
	var out: Array[String] = []
	if slot_idx < 0:
		return out
	for eq_slot in ["weapon", "armor", "trinket"]:
		var item: Dictionary = GameState.get_equipped_gear(slot_idx, eq_slot)
		var fid: String = String(item.get("flair", ""))
		if not fid.is_empty() and not out.has(fid):
			out.append(fid)
	return out


static func _collect_gem_colors(item: Dictionary) -> Array[Color]:
	var cols: Array[Color] = []
	for raw_g in item.get("gems", []):
		var gdef: Dictionary = GameDatabase.get_gem(String(raw_g))
		if not gdef.is_empty():
			cols.append(gdef["color"])
	return cols


static func draw_back_gear(canvas: CanvasItem, slot_idx: int, sprite_h: float, t: float, move_cycle: float = 0.0) -> void:
	if slot_idx < 0:
		return
	var s: float = sprite_h / 84.0
	var flairs: Array[String] = _collect_flairs(slot_idx)
	var ink: Color = Color(0.05, 0.05, 0.08, 0.90)

	# 1. Warlord's Cape (billowing animated crimson & gold cape behind shoulders)
	if flairs.has("royal_cape"):
		var wave1: float = sin(t * 7.0 + move_cycle) * 5.0 * s
		var wave2: float = cos(t * 5.5 + move_cycle) * 6.0 * s
		var cape_pts: PackedVector2Array = PackedVector2Array([
			Vector2(-6.0 * s, -62.0 * s),
			Vector2(4.0 * s, -60.0 * s),
			Vector2(-26.0 * s + wave2, -16.0 * s + wave1 * 0.4),
			Vector2(-38.0 * s + wave1, -24.0 * s),
		])
		canvas.draw_colored_polygon(cape_pts, Color(0.84, 0.14, 0.22, 0.94))
		# Gold hem trim
		canvas.draw_line(cape_pts[2], cape_pts[3], Color(1.0, 0.84, 0.28, 0.95), 2.4 * s)
		canvas.draw_polyline(PackedVector2Array([cape_pts[0], cape_pts[3], cape_pts[2], cape_pts[1]]), ink, 1.4 * s)

	# 2. Warp Wings (shimmering violet-cyan energy wings)
	if flairs.has("void_wings"):
		var flap: float = sin(t * 5.5) * 6.0 * s
		var base_p: Vector2 = Vector2(-8.0 * s, -54.0 * s)
		var upper_wing: PackedVector2Array = PackedVector2Array([
			base_p,
			Vector2(-36.0 * s, -84.0 * s + flap),
			Vector2(-44.0 * s, -64.0 * s + flap * 0.7),
			Vector2(-24.0 * s, -50.0 * s),
		])
		var lower_wing: PackedVector2Array = PackedVector2Array([
			base_p + Vector2(0, 6.0 * s),
			Vector2(-38.0 * s, -52.0 * s - flap * 0.4),
			Vector2(-30.0 * s, -32.0 * s - flap * 0.6),
			Vector2(-12.0 * s, -40.0 * s),
		])
		canvas.draw_colored_polygon(upper_wing, Color(0.68, 0.30, 1.0, 0.56))
		canvas.draw_colored_polygon(lower_wing, Color(0.32, 0.88, 1.0, 0.48))
		canvas.draw_line(upper_wing[0], upper_wing[1], Color(0.90, 0.74, 1.0, 0.92), 2.0 * s)
		canvas.draw_line(lower_wing[0], lower_wing[1], Color(0.62, 0.96, 1.0, 0.85), 1.6 * s)

	# 3. Glacial Mist (swirling frost rings behind body)
	if flairs.has("frost_trail"):
		for i in range(4):
			var ang: float = t * 2.8 + float(i) * (TAU * 0.25)
			var mp: Vector2 = Vector2(-14.0 * s + cos(ang) * 18.0 * s, -22.0 * s - float(i) * 11.0 * s + sin(ang) * 4.0 * s)
			canvas.draw_circle(mp, (5.5 - float(i) * 0.7) * s, Color(0.56, 0.94, 1.0, 0.26))
			canvas.draw_circle(mp, 2.0 * s, Color(0.92, 0.98, 1.0, 0.72))


static func draw_front_gear(canvas: CanvasItem, slot_idx: int, sprite_h: float, t: float, attack_anim: float = 0.0, windup: float = 0.0, is_caster: bool = false) -> void:
	if slot_idx < 0:
		return
	var s: float = sprite_h / 84.0
	var ink: Color = Color(0.05, 0.05, 0.08, 0.92)

	# --- 1. EQUIPPED ARMOR / HELM (on top of head) ---
	var armor: Dictionary = GameState.get_equipped_gear(slot_idx, "armor")
	if not armor.is_empty():
		var tpl_a: Dictionary = GameDatabase.get_gear_template(String(armor.get("tpl_id", "")))
		if not tpl_a.is_empty():
			var vis_a: String = String(tpl_a.get("visual", "skull_helm"))
			var col_a: Color = tpl_a.get("color", Color.WHITE)
			var head_p: Vector2 = Vector2(2.0 * s, -69.0 * s)
			_draw_armor_visual(canvas, vis_a, head_p, s, col_a, ink, t)
			_draw_gem_pips(canvas, _collect_gem_colors(armor), head_p + Vector2(0.0, -4.0 * s), s, t)

	# --- 2. EQUIPPED WEAPON (held on front weapon hand, coils back on windup & whips through a full cleave arc!) ---
	var weapon: Dictionary = GameState.get_equipped_gear(slot_idx, "weapon")
	if not weapon.is_empty():
		var tpl_w: Dictionary = GameDatabase.get_gear_template(String(weapon.get("tpl_id", "")))
		if not tpl_w.is_empty():
			var vis_w: String = String(tpl_w.get("visual", "spiked_club"))
			var col_w: Color = tpl_w.get("color", Color.WHITE)
			var swing_snap: float = pow(sin(attack_anim * PI), 0.65) if attack_anim > 0.0 else 0.0
			var hand_p: Vector2
			if is_caster:
				hand_p = Vector2((20.0 + swing_snap * 11.0 - windup * 3.0) * s, (-44.0 - windup * 10.0 - swing_snap * 4.0) * s)
			else:
				hand_p = Vector2((21.0 + swing_snap * 13.0 - windup * 9.0) * s, (-42.0 - windup * 11.0 + swing_snap * 9.0) * s)
			var w_upg: int = int(weapon.get("upgrade_lvl", 0))
			if w_upg >= 2:
				var sheen_r: float = (11.0 + minf(8.0, float(w_upg) * 1.4)) * s
				var sheen_a: float = 0.22 + 0.10 * sin(t * 6.0)
				canvas.draw_circle(hand_p + Vector2(12.0 * s, -12.0 * s), sheen_r, Color(1.0, 0.88, 0.38, sheen_a))
			_draw_weapon_visual(canvas, vis_w, hand_p, s, col_w, ink, t, swing_snap, windup, is_caster)
			_draw_gem_pips(canvas, _collect_gem_colors(weapon), hand_p + Vector2(6.0 * s, -12.0 * s), s, t)

	# --- 3. EQUIPPED TRINKET (floating/orbiting charm near shoulder/hip) ---
	var trinket: Dictionary = GameState.get_equipped_gear(slot_idx, "trinket")
	if not trinket.is_empty():
		var tpl_t: Dictionary = GameDatabase.get_gear_template(String(trinket.get("tpl_id", "")))
		if not tpl_t.is_empty():
			var col_t: Color = tpl_t.get("color", Color.GOLD)
			var bob: float = sin(t * 4.2 + float(slot_idx)) * 3.5 * s
			var tr_p: Vector2 = Vector2(-22.0 * s, -54.0 * s + bob)
			canvas.draw_circle(tr_p, 9.0 * s, Color(col_t.r, col_t.g, col_t.b, 0.24))
			canvas.draw_colored_polygon(PackedVector2Array([
				tr_p + Vector2(0, -6.5 * s),
				tr_p + Vector2(5.5 * s, 0),
				tr_p + Vector2(0, 6.5 * s),
				tr_p + Vector2(-5.5 * s, 0),
			]), col_t)
			canvas.draw_polyline(PackedVector2Array([
				tr_p + Vector2(0, -6.5 * s),
				tr_p + Vector2(5.5 * s, 0),
				tr_p + Vector2(0, 6.5 * s),
				tr_p + Vector2(-5.5 * s, 0),
				tr_p + Vector2(0, -6.5 * s),
			]), ink, 1.3 * s)
			_draw_gem_pips(canvas, _collect_gem_colors(trinket), tr_p, s * 0.85, t)

	# --- 4. FRONT VISUAL FLAIR ---
	var flairs: Array[String] = _collect_flairs(slot_idx)
	if flairs.has("star_crown"):
		var cp: Vector2 = Vector2(2.0 * s, -84.0 * s + sin(t * 4.0) * 2.5 * s)
		canvas.draw_circle(cp, 14.0 * s, Color(1.0, 0.88, 0.28, 0.22))
		var crown_pts: PackedVector2Array = PackedVector2Array([
			cp + Vector2(-10.0 * s, 4.0 * s),
			cp + Vector2(-11.0 * s, -5.0 * s),
			cp + Vector2(-4.0 * s, 0.0),
			cp + Vector2(0.0, -9.0 * s),
			cp + Vector2(4.0 * s, 0.0),
			cp + Vector2(11.0 * s, -5.0 * s),
			cp + Vector2(10.0 * s, 4.0 * s),
		])
		canvas.draw_colored_polygon(crown_pts, Color(1.0, 0.88, 0.28))
		canvas.draw_polyline(crown_pts, ink, 1.3 * s)

	if flairs.has("flame_aura"):
		for i in range(6):
			var p: float = fmod(t * 1.4 + float(i) * 0.17, 1.0)
			var ex: float = sin(float(i) * 2.3 + t * 5.0) * 22.0 * s
			var ey: float = (-10.0 - p * 68.0) * s
			var er: float = (1.0 - p) * 4.2 * s
			canvas.draw_circle(Vector2(ex, ey), er * 1.6, Color(1.0, 0.36, 0.08, (1.0 - p) * 0.38))
			canvas.draw_circle(Vector2(ex, ey), er, Color(1.0, 0.82, 0.24, (1.0 - p) * 0.86))

	if flairs.has("lightning_sparks"):
		for i in range(3):
			var phase: float = fmod(t * 4.5 + float(i) * 0.33, 1.0)
			if phase < 0.55:
				var a1: float = float(i) * 2.1 + floorf(t * 8.0) * 0.9
				var p0: Vector2 = Vector2(cos(a1) * 20.0 * s, -44.0 * s + sin(a1) * 24.0 * s)
				var p1: Vector2 = p0 + Vector2(cos(a1 + 1.2) * 12.0 * s, -8.0 * s)
				var p2: Vector2 = p1 + Vector2(cos(a1 - 0.8) * 10.0 * s, 10.0 * s)
				canvas.draw_line(p0, p1, Color(0.32, 0.90, 1.0, 0.92), 2.1 * s)
				canvas.draw_line(p1, p2, Color(0.88, 0.98, 1.0, 0.92), 1.6 * s)


static func _draw_armor_visual(canvas: CanvasItem, vis: String, p: Vector2, s: float, col: Color, ink: Color, t: float) -> void:
	match vis:
		"skull_helm":
			# Prehistoric horned mammoth skull cap
			canvas.draw_circle(p, 11.5 * s, col)
			canvas.draw_arc(p, 11.5 * s, PI * 0.95, TAU + 0.15, 16, ink, 1.6 * s)
			# Curved ivory horns
			canvas.draw_line(p + Vector2(-9.0 * s, -2.0 * s), p + Vector2(-17.0 * s, -12.0 * s), Color(0.98, 0.94, 0.82), 3.4 * s)
			canvas.draw_line(p + Vector2(9.0 * s, -2.0 * s), p + Vector2(17.0 * s, -12.0 * s), Color(0.98, 0.94, 0.82), 3.4 * s)
			canvas.draw_circle(p + Vector2(3.5 * s, 1.0 * s), 2.2 * s, Color(0.10, 0.08, 0.08))
		"bronze_crest":
			# Plumed Corinthian Bronze Helm
			canvas.draw_arc(p + Vector2(-2.0 * s, -8.0 * s), 13.0 * s, PI * 0.95, TAU - 0.1, 14, Color(0.92, 0.18, 0.22), 5.5 * s)
			canvas.draw_circle(p, 11.0 * s, col)
			canvas.draw_arc(p, 11.0 * s, PI * 0.9, TAU + 0.2, 16, ink, 1.6 * s)
			canvas.draw_rect(Rect2(p.x + 2.0 * s, p.y - 2.0 * s, 7.0 * s, 3.0 * s), ink)
		"knight_visor":
			# Crowned Steel Knight Helm
			canvas.draw_rect(Rect2(p.x - 10.5 * s, p.y - 10.0 * s, 21.0 * s, 16.0 * s), col)
			canvas.draw_rect(Rect2(p.x - 10.5 * s, p.y - 10.0 * s, 21.0 * s, 16.0 * s), ink, false, 1.6 * s)
			canvas.draw_line(p + Vector2(-3.0 * s, -2.0 * s), p + Vector2(9.5 * s, -2.0 * s), ink, 2.8 * s)
			# Golden coronet spikes on top
			canvas.draw_line(p + Vector2(-8.0 * s, -10.0 * s), p + Vector2(8.0 * s, -10.0 * s), Color(1.0, 0.84, 0.28), 3.0 * s)
		"goggles_pack":
			# Brass Steampunk Aether Goggles
			canvas.draw_line(p + Vector2(-11.0 * s, -2.0 * s), p + Vector2(11.0 * s, -2.0 * s), Color(0.45, 0.28, 0.14), 3.5 * s)
			canvas.draw_circle(p + Vector2(1.0 * s, -2.0 * s), 5.0 * s, Color(0.32, 0.92, 1.0))
			canvas.draw_arc(p + Vector2(1.0 * s, -2.0 * s), 5.0 * s, 0.0, TAU, 14, col, 2.2 * s)
			canvas.draw_circle(p + Vector2(9.0 * s, -2.0 * s), 4.5 * s, Color(0.32, 0.92, 1.0))
			canvas.draw_arc(p + Vector2(9.0 * s, -2.0 * s), 4.5 * s, 0.0, TAU, 14, col, 2.2 * s)
		"holo_visor":
			# Glowing Cyan Exo-Visor
			var pulse: float = 0.82 + 0.18 * sin(t * 6.0)
			canvas.draw_rect(Rect2(p.x - 4.0 * s, p.y - 6.0 * s, 17.0 * s, 7.0 * s), Color(0.18, 0.94, 1.0, 0.88 * pulse))
			canvas.draw_rect(Rect2(p.x - 4.0 * s, p.y - 6.0 * s, 17.0 * s, 7.0 * s), Color(0.90, 0.99, 1.0), false, 1.3 * s)
			canvas.draw_line(p + Vector2(-10.0 * s, -4.0 * s), p + Vector2(-4.0 * s, -4.0 * s), Color(0.36, 0.44, 0.56), 3.0 * s)
		"star_crest":
			# Golden Starfleet Admiral Crest Halo
			var gl: float = 0.80 + 0.20 * sin(t * 4.5)
			canvas.draw_arc(p + Vector2(0.0, -6.0 * s), 13.0 * s, PI * 1.05, TAU - 0.05, 18, Color(1.0, 0.86, 0.30, gl), 3.2 * s)
			canvas.draw_colored_polygon(PackedVector2Array([
				p + Vector2(2.0 * s, -18.0 * s),
				p + Vector2(6.5 * s, -7.0 * s),
				p + Vector2(2.0 * s, -10.0 * s),
				p + Vector2(-2.5 * s, -7.0 * s),
			]), Color(1.0, 0.92, 0.42))
		_:
			canvas.draw_circle(p, 10.0 * s, col)


static func _draw_weapon_visual(canvas: CanvasItem, vis: String, p: Vector2, s: float, col: Color, ink: Color, t: float, swing: float, windup: float = 0.0, is_caster: bool = false) -> void:
	var tilt: float = (swing * 0.55 - windup * 0.32) if is_caster else (swing * 1.55 - windup * 0.85)
	var base_ang: float = -0.78 + tilt
	var dir: Vector2 = Vector2(cos(base_ang), sin(base_ang))
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	# Crisp motion-blur weapon swoosh trail during melee cleave swing
	if swing > 0.18 and not is_caster and vis != "aether_rifle":
		var trail_r: float = 28.0 * s
		canvas.draw_arc(p, trail_r, base_ang - 1.15 * swing, base_ang, 10, Color(col.r, col.g, col.b, 0.36 * swing), 7.5 * s * swing)
		canvas.draw_arc(p, trail_r * 0.92, base_ang - 0.85 * swing, base_ang, 10, Color(1.0, 0.98, 0.90, 0.58 * swing), 2.8 * s * swing)
	match vis:
		"spiked_club":
			# Tapered heavy prehistoric war-club with jagged staggered flint teeth (no cross silhouette)
			var base_p: Vector2 = p - dir * 5.0 * s
			var mid_p: Vector2 = p + dir * 12.0 * s
			var head_p: Vector2 = p + dir * 24.0 * s
			var tip_p: Vector2 = p + dir * 30.0 * s
			var club_poly: PackedVector2Array = PackedVector2Array([
				base_p - perp * 2.4 * s,
				mid_p - perp * 4.2 * s,
				head_p - perp * 7.2 * s,
				tip_p - perp * 4.2 * s,
				tip_p + dir * 2.0 * s,
				tip_p + perp * 4.2 * s,
				head_p + perp * 7.0 * s,
				mid_p + perp * 4.0 * s,
				base_p + perp * 2.4 * s,
			])
			canvas.draw_colored_polygon(club_poly, col)
			# Wood-grain highlight on upper face
			canvas.draw_line(mid_p - perp * 1.5 * s, head_p - perp * 2.6 * s, col.lightened(0.24), 2.4 * s)
			# Dark leather grip wraps near hand
			canvas.draw_line(p - dir * 2.0 * s - perp * 2.8 * s, p - dir * 2.0 * s + perp * 2.8 * s, Color(0.28, 0.16, 0.10), 2.2 * s)
			canvas.draw_line(p + dir * 2.5 * s - perp * 3.1 * s, p + dir * 2.5 * s + perp * 3.1 * s, Color(0.28, 0.16, 0.10), 2.2 * s)
			# Outline around club body
			var club_outline: PackedVector2Array = club_poly.duplicate()
			club_outline.append(club_poly[0])
			canvas.draw_polyline(club_outline, ink, 1.6 * s)
			# Staggered jagged bone/flint tooth studs along the heavy club head
			var tooth_col: Color = Color(0.95, 0.90, 0.76)
			var studs: Array = [
				[p + dir * 18.0 * s - perp * 5.4 * s, p + dir * 23.0 * s - perp * 6.5 * s, p + dir * 22.5 * s - perp * 11.2 * s],
				[p + dir * 24.5 * s - perp * 6.2 * s, p + dir * 29.0 * s - perp * 4.0 * s, p + dir * 29.5 * s - perp * 9.5 * s],
				[p + dir * 20.5 * s + perp * 5.6 * s, p + dir * 26.0 * s + perp * 6.2 * s, p + dir * 25.5 * s + perp * 10.8 * s],
			]
			for st in studs:
				var tri: PackedVector2Array = PackedVector2Array([st[0], st[1], st[2]])
				canvas.draw_colored_polygon(tri, tooth_col)
				canvas.draw_polyline(PackedVector2Array([st[0], st[2], st[1]]), ink, 1.2 * s)
		"bronze_blade":
			# Curved Egyptian Sun-Forged Khopesh sickle blade (no crossguard)
			var grip_b: Vector2 = p - dir * 6.0 * s
			var neck: Vector2 = p + dir * 10.0 * s
			var belly: Vector2 = p + dir * 21.0 * s + perp * 6.5 * s
			var hook_tip: Vector2 = p + dir * 32.0 * s + perp * 1.5 * s
			canvas.draw_line(grip_b, neck, ink, 5.2 * s)
			canvas.draw_line(grip_b, neck, Color(0.42, 0.24, 0.12), 2.8 * s)
			canvas.draw_circle(grip_b, 3.0 * s, Color(1.0, 0.86, 0.34))
			var khopesh_poly: PackedVector2Array = PackedVector2Array([
				neck - perp * 2.2 * s,
				p + dir * 18.0 * s + perp * 2.0 * s,
				hook_tip,
				belly + perp * 2.8 * s,
				p + dir * 15.0 * s + perp * 5.0 * s,
				neck + perp * 2.4 * s,
			])
			canvas.draw_colored_polygon(khopesh_poly, col)
			canvas.draw_line(p + dir * 15.0 * s + perp * 4.5 * s, hook_tip, col.lightened(0.32), 2.2 * s)
			var k_out: PackedVector2Array = khopesh_poly.duplicate()
			k_out.append(khopesh_poly[0])
			canvas.draw_polyline(k_out, ink, 1.5 * s)
		"runic_greatsword":
			# Broad fantasy runeblade with forward-swept V-chevron wing guard (not a flat cross)
			var pommel: Vector2 = p - dir * 7.0 * s
			var tip: Vector2 = p + dir * 35.0 * s
			canvas.draw_line(p + dir * 4.0 * s, tip, Color(col.r, col.g, col.b, 0.34), 12.0 * s)
			# Grip + pommel gem
			canvas.draw_line(pommel, p + dir * 2.0 * s, ink, 5.4 * s)
			canvas.draw_line(pommel, p + dir * 2.0 * s, Color(0.30, 0.22, 0.38), 3.0 * s)
			canvas.draw_circle(pommel, 3.0 * s, col)
			# Broad tapered diamond-point blade polygon
			var blade_poly: PackedVector2Array = PackedVector2Array([
				p + dir * 2.0 * s - perp * 4.2 * s,
				p + dir * 27.0 * s - perp * 3.0 * s,
				tip,
				p + dir * 27.0 * s + perp * 3.0 * s,
				p + dir * 2.0 * s + perp * 4.2 * s,
			])
			canvas.draw_colored_polygon(blade_poly, Color(0.84, 0.90, 1.0))
			canvas.draw_line(p + dir * 5.0 * s, tip - dir * 4.0 * s, col, 2.2 * s)
			var b_out: PackedVector2Array = blade_poly.duplicate()
			b_out.append(blade_poly[0])
			canvas.draw_polyline(b_out, ink, 1.5 * s)
			# Forward-swept golden chevron wing guard
			var chevron: PackedVector2Array = PackedVector2Array([
				p + dir * 6.5 * s - perp * 8.0 * s,
				p + dir * 1.0 * s,
				p + dir * 6.5 * s + perp * 8.0 * s,
			])
			canvas.draw_polyline(chevron, ink, 5.0 * s)
			canvas.draw_polyline(chevron, Color(1.0, 0.86, 0.32), 2.8 * s)
		"aether_rifle":
			var fdir: Vector2 = Vector2(cos(-0.12 + tilt * 0.4), sin(-0.12 + tilt * 0.4))
			var muzzle: Vector2 = p + fdir * 26.0 * s
			canvas.draw_line(p - fdir * 6.0 * s, muzzle, ink, 8.0 * s)
			canvas.draw_line(p - fdir * 5.0 * s, muzzle, col, 5.2 * s)
			canvas.draw_circle(p + fdir * 10.0 * s, 4.5 * s, Color(0.32, 0.94, 1.0, 0.90))
			canvas.draw_circle(muzzle, 3.5 * s, Color(1.0, 0.72, 0.24))
		"plasma_saber":
			var tip: Vector2 = p + dir * 34.0 * s
			var glow_p: float = 0.85 + 0.15 * sin(t * 14.0)
			canvas.draw_line(p + dir * 4.0 * s, tip, Color(col.r, col.g, col.b, 0.42 * glow_p), 12.0 * s)
			canvas.draw_line(p + dir * 4.0 * s, tip, col, 5.2 * s)
			canvas.draw_line(p + dir * 5.0 * s, tip, Color(0.95, 1.0, 1.0), 2.2 * s)
			canvas.draw_line(p - dir * 6.0 * s, p + dir * 4.0 * s, Color(0.32, 0.38, 0.46), 4.6 * s)
		"quantum_staff":
			var tip: Vector2 = p + dir * 32.0 * s
			canvas.draw_line(p - dir * 8.0 * s, tip, ink, 5.5 * s)
			canvas.draw_line(p - dir * 7.0 * s, tip, col, 3.2 * s)
			var orb_r: float = (6.5 + sin(t * 6.0) * 1.2) * s
			canvas.draw_circle(tip, orb_r * 1.65, Color(0.38, 0.94, 1.0, 0.28))
			canvas.draw_circle(tip, orb_r, Color(0.76, 0.42, 1.0, 0.92))
			canvas.draw_circle(tip, orb_r * 0.45, Color(1.0, 1.0, 1.0, 0.95))
		_:
			canvas.draw_line(p, p + dir * 26.0 * s, col, 4.5 * s)


static func _draw_gem_pips(canvas: CanvasItem, cols: Array[Color], anchor: Vector2, s: float, t: float) -> void:
	if cols.is_empty():
		return
	for i in range(cols.size()):
		var gcol: Color = cols[i]
		var ox: float = (float(i) - float(cols.size() - 1) * 0.5) * 8.5 * s
		var gp: Vector2 = anchor + Vector2(ox, 0.0)
		var pulse: float = 0.8 + 0.2 * sin(t * 7.0 + float(i) * 1.7)
		canvas.draw_circle(gp, 5.2 * s * pulse, Color(gcol.r, gcol.g, gcol.b, 0.40))
		canvas.draw_colored_polygon(PackedVector2Array([
			gp + Vector2(0, -3.8 * s),
			gp + Vector2(3.2 * s, 0),
			gp + Vector2(0, 3.8 * s),
			gp + Vector2(-3.2 * s, 0),
		]), gcol)
		canvas.draw_circle(gp + Vector2(-0.8 * s, -1.0 * s), 1.2 * s, Color(1.0, 1.0, 1.0, 0.90))

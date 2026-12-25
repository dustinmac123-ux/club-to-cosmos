class_name ArmoryOverlay
extends ColorRect

## Full-featured Warband Armory & Forge overlay.
## Manage equipped Weapons, Armor/Helms, and Trinkets per Warband slot with a
## live animated character preview, socket Gems & Visual Flair, salvage loot,
## and craft new gear/gems/flair with Gold + Era Crafting Materials.

signal closed
signal equipment_changed

var selected_slot: int = 0
var forge_era: int = 0
var active_bag_tab: int = 0 # 0 = Gear, 1 = Gems, 2 = Flair
var gear_sort_mode: int = 0 # 0=Power, 1=Tier High, 2=Tier Low, 3=Slot, 4=Era, 5=Newest
var _squad_ref: Array[CombatUnit] = []
var _toast_text: String = "Defeat enemies & bosses for Gold, Craft Materials, Gear, Gems & Flair!"
var _toast_color: Color = Color(0.76, 0.84, 0.94)

var lbl_gold: Label
var mats_row: HBoxContainer
var slot_buttons_row: HFlowContainer
var preview_widget: ArmoryPreview
var btn_equip_best_slot: Button
var btn_equip_best_all: Button
var equipped_box: VBoxContainer
var lbl_slot_bonuses: Label

var btn_tab_gear: Button
var btn_tab_gems: Button
var btn_tab_flair: Button
var gear_toolbar: HBoxContainer
var opt_gear_sort: OptionButton
var btn_salvage_trash: Button
var bag_list_box: VBoxContainer

var opt_forge_era: OptionButton
var lbl_forge_mats: Label
var btn_craft_weapon: Button
var btn_craft_armor: Button
var btn_craft_trinket: Button
var btn_craft_gem: Button
var btn_craft_flair: Button
var lbl_forge_toast: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	color = Color(0.02, 0.03, 0.06, 0.88)
	visible = false
	_build_ui()


func open_armory(squad: Array[CombatUnit], current_era: int, initial_slot: int = 0) -> void:
	_squad_ref = squad
	selected_slot = clampi(initial_slot, 0, maxi(0, maxi(squad.size(), GameState.get_base_max_squad()) - 1))
	forge_era = clampi(current_era, 0, GameState.highest_era_unlocked)
	GameState.unseen_loot_count = 0
	visible = true
	refresh_all()


func close_armory() -> void:
	visible = false
	closed.emit()


func _make_style(bg: Color, border: Color, border_w: int = 1, radius: int = 8, pad: int = 8) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	return sb


func _build_ui() -> void:
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(1080, 610)
	panel.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.07, 0.12, 0.99), Color(0.98, 0.78, 0.28), 2, 14, 12))
	center.add_child(panel)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 8)
	panel.add_child(root_vb)

	# --- HEADER ---
	var hdr: HBoxContainer = HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	root_vb.add_child(hdr)

	var title: Label = Label.new()
	title.text = "WARBAND ARMORY & FORGE"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34))
	hdr.add_child(title)

	lbl_gold = Label.new()
	lbl_gold.add_theme_font_size_override("font_size", 18)
	lbl_gold.add_theme_color_override("font_color", Color(1.0, 0.88, 0.32))
	hdr.add_child(lbl_gold)

	var hsp: Control = Control.new()
	hsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(hsp)

	var close_btn: Button = Button.new()
	close_btn.text = "Close Armory [G / Esc]"
	close_btn.custom_minimum_size = Vector2(170, 34)
	close_btn.pressed.connect(close_armory)
	hdr.add_child(close_btn)

	# Material pills bar
	mats_row = HBoxContainer.new()
	mats_row.add_theme_constant_override("separation", 6)
	root_vb.add_child(mats_row)

	# --- 3-COLUMN BODY ---
	var body_hb: HBoxContainer = HBoxContainer.new()
	body_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_theme_constant_override("separation", 10)
	root_vb.add_child(body_hb)

	# === COL 1: WARRIOR PREVIEW & EQUIPPED LOADOUT ===
	var col1: PanelContainer = PanelContainer.new()
	col1.custom_minimum_size = Vector2(345, 0)
	col1.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col1.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.09, 0.15), Color(0.26, 0.36, 0.54), 1, 10, 8))
	body_hb.add_child(col1)

	var c1_vb: VBoxContainer = VBoxContainer.new()
	c1_vb.add_theme_constant_override("separation", 6)
	col1.add_child(c1_vb)

	var s_lbl: Label = Label.new()
	s_lbl.text = "SELECT WARBAND SLOT (GEAR PERSISTS ACROSS RUNS)"
	s_lbl.add_theme_font_size_override("font_size", 13)
	s_lbl.add_theme_color_override("font_color", Color(0.66, 0.78, 0.94))
	c1_vb.add_child(s_lbl)

	slot_buttons_row = HFlowContainer.new()
	slot_buttons_row.add_theme_constant_override("h_separation", 4)
	slot_buttons_row.add_theme_constant_override("v_separation", 4)
	c1_vb.add_child(slot_buttons_row)

	var prev_frame: PanelContainer = PanelContainer.new()
	prev_frame.add_theme_stylebox_override("panel", _make_style(Color(0.04, 0.05, 0.09), Color(0.32, 0.52, 0.76), 1, 8, 2))
	c1_vb.add_child(prev_frame)

	preview_widget = ArmoryPreview.new()
	preview_widget.custom_minimum_size = Vector2(0, 142)
	preview_widget.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_widget.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			preview_widget.trigger_preview_swing()
			AudioManager.play_sfx("slash", -11.0, 0.08, 0.06)
	)
	prev_frame.add_child(preview_widget)

	lbl_slot_bonuses = Label.new()
	lbl_slot_bonuses.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_slot_bonuses.add_theme_font_size_override("font_size", 13)
	lbl_slot_bonuses.add_theme_color_override("font_color", Color(0.54, 0.96, 0.68))
	c1_vb.add_child(lbl_slot_bonuses)

	var quick_hb: HBoxContainer = HBoxContainer.new()
	quick_hb.add_theme_constant_override("separation", 6)
	c1_vb.add_child(quick_hb)

	btn_equip_best_slot = Button.new()
	btn_equip_best_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_equip_best_slot.custom_minimum_size = Vector2(0, 28)
	btn_equip_best_slot.clip_text = true
	btn_equip_best_slot.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	btn_equip_best_slot.add_theme_font_size_override("font_size", 13)
	btn_equip_best_slot.pressed.connect(_on_equip_best_slot)
	quick_hb.add_child(btn_equip_best_slot)

	btn_equip_best_all = Button.new()
	btn_equip_best_all.text = "Equip Best (All)"
	btn_equip_best_all.custom_minimum_size = Vector2(116, 28)
	btn_equip_best_all.clip_text = true
	btn_equip_best_all.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	btn_equip_best_all.add_theme_font_size_override("font_size", 13)
	btn_equip_best_all.pressed.connect(_on_equip_best_all)
	quick_hb.add_child(btn_equip_best_all)

	var eq_scroll: ScrollContainer = ScrollContainer.new()
	eq_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	eq_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	eq_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	c1_vb.add_child(eq_scroll)

	equipped_box = VBoxContainer.new()
	equipped_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	equipped_box.add_theme_constant_override("separation", 6)
	eq_scroll.add_child(equipped_box)

	# === COL 2: LOOT BAG (GEAR / GEMS / FLAIR) ===
	var col2: PanelContainer = PanelContainer.new()
	col2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col2.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.09, 0.15), Color(0.26, 0.36, 0.54), 1, 10, 8))
	body_hb.add_child(col2)

	var c2_vb: VBoxContainer = VBoxContainer.new()
	c2_vb.add_theme_constant_override("separation", 6)
	col2.add_child(c2_vb)

	var tab_row: HBoxContainer = HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 6)
	c2_vb.add_child(tab_row)

	btn_tab_gear = Button.new()
	btn_tab_gear.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_tab_gear.custom_minimum_size = Vector2(0, 30)
	btn_tab_gear.pressed.connect(func() -> void: active_bag_tab = 0; _refresh_bag())
	tab_row.add_child(btn_tab_gear)

	btn_tab_gems = Button.new()
	btn_tab_gems.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_tab_gems.custom_minimum_size = Vector2(0, 30)
	btn_tab_gems.pressed.connect(func() -> void: active_bag_tab = 1; _refresh_bag())
	tab_row.add_child(btn_tab_gems)

	btn_tab_flair = Button.new()
	btn_tab_flair.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_tab_flair.custom_minimum_size = Vector2(0, 30)
	btn_tab_flair.pressed.connect(func() -> void: active_bag_tab = 2; _refresh_bag())
	tab_row.add_child(btn_tab_flair)

	# Gear Sort By & Salvage Trash toolbar
	gear_toolbar = HBoxContainer.new()
	gear_toolbar.add_theme_constant_override("separation", 6)
	c2_vb.add_child(gear_toolbar)

	var sort_lbl: Label = Label.new()
	sort_lbl.text = "Sort by:"
	sort_lbl.add_theme_font_size_override("font_size", 13)
	sort_lbl.add_theme_color_override("font_color", Color(0.74, 0.80, 0.90))
	gear_toolbar.add_child(sort_lbl)

	opt_gear_sort = OptionButton.new()
	opt_gear_sort.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opt_gear_sort.custom_minimum_size = Vector2(0, 26)
	opt_gear_sort.add_theme_font_size_override("font_size", 13)
	opt_gear_sort.add_item("Power (Best First)")
	opt_gear_sort.add_item("Tier (Mythic → Trash)")
	opt_gear_sort.add_item("Tier (Trash → Mythic)")
	opt_gear_sort.add_item("Slot (Weapon / Armor / Trinket)")
	opt_gear_sort.add_item("Era (Highest First)")
	opt_gear_sort.add_item("Newest First")
	opt_gear_sort.item_selected.connect(func(idx: int) -> void:
		gear_sort_mode = idx
		AudioManager.play_sfx("ui_click", -12.0, 0.04, 0.05)
		_refresh_bag()
	)
	gear_toolbar.add_child(opt_gear_sort)

	btn_salvage_trash = Button.new()
	btn_salvage_trash.text = "Salvage Trash"
	btn_salvage_trash.custom_minimum_size = Vector2(110, 26)
	btn_salvage_trash.add_theme_font_size_override("font_size", 13)
	btn_salvage_trash.pressed.connect(_on_salvage_all_trash)
	gear_toolbar.add_child(btn_salvage_trash)

	var bag_scroll: ScrollContainer = ScrollContainer.new()
	bag_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bag_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bag_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	c2_vb.add_child(bag_scroll)

	bag_list_box = VBoxContainer.new()
	bag_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bag_list_box.add_theme_constant_override("separation", 6)
	bag_scroll.add_child(bag_list_box)

	# === COL 3: THE FORGE (CRAFT WITH GOLD + MATERIALS) ===
	var col3: PanelContainer = PanelContainer.new()
	col3.custom_minimum_size = Vector2(295, 0)
	col3.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col3.add_theme_stylebox_override("panel", _make_style(Color(0.09, 0.08, 0.13), Color(0.86, 0.56, 0.24), 1, 10, 8))
	body_hb.add_child(col3)

	var c3_vb: VBoxContainer = VBoxContainer.new()
	c3_vb.add_theme_constant_override("separation", 8)
	col3.add_child(c3_vb)

	var f_title: Label = Label.new()
	f_title.text = "ERA FORGE (GOLD + MATERIALS)"
	f_title.add_theme_font_size_override("font_size", 15)
	f_title.add_theme_color_override("font_color", Color(1.0, 0.78, 0.34))
	c3_vb.add_child(f_title)

	var era_hb: HBoxContainer = HBoxContainer.new()
	era_hb.add_theme_constant_override("separation", 6)
	var el: Label = Label.new()
	el.text = "Craft Era:"
	el.add_theme_font_size_override("font_size", 14)
	era_hb.add_child(el)
	opt_forge_era = OptionButton.new()
	opt_forge_era.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for e in GameDatabase.ERAS:
		opt_forge_era.add_item(String(e["short_name"]))
	opt_forge_era.item_selected.connect(func(idx: int) -> void: forge_era = idx; _refresh_forge())
	era_hb.add_child(opt_forge_era)
	c3_vb.add_child(era_hb)

	lbl_forge_mats = Label.new()
	lbl_forge_mats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_forge_mats.add_theme_font_size_override("font_size", 13)
	lbl_forge_mats.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96))
	c3_vb.add_child(lbl_forge_mats)

	btn_craft_weapon = _make_forge_button(c3_vb, func() -> void: _do_craft_gear("weapon"))
	btn_craft_armor = _make_forge_button(c3_vb, func() -> void: _do_craft_gear("armor"))
	btn_craft_trinket = _make_forge_button(c3_vb, func() -> void: _do_craft_gear("trinket"))
	btn_craft_gem = _make_forge_button(c3_vb, _do_craft_gem)
	btn_craft_flair = _make_forge_button(c3_vb, _do_craft_flair)

	var tip_lbl: Label = Label.new()
	tip_lbl.text = "Tip: Higher rarity gear rolls Gem (◆) and Visual Flair (★) sockets. Equip gear, then use the Gems/Flair tabs to socket them!"
	tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_lbl.add_theme_font_size_override("font_size", 13)
	tip_lbl.add_theme_color_override("font_color", Color(0.64, 0.70, 0.80))
	c3_vb.add_child(tip_lbl)

	var f_sp: Control = Control.new()
	f_sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c3_vb.add_child(f_sp)

	var toast_panel: PanelContainer = PanelContainer.new()
	toast_panel.add_theme_stylebox_override("panel", _make_style(Color(0.05, 0.06, 0.10), Color(0.32, 0.42, 0.58), 1, 8, 8))
	c3_vb.add_child(toast_panel)

	lbl_forge_toast = Label.new()
	lbl_forge_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_forge_toast.add_theme_font_size_override("font_size", 13)
	toast_panel.add_child(lbl_forge_toast)


func _make_forge_button(parent: Control, cb: Callable) -> Button:
	var b: Button = Button.new()
	b.custom_minimum_size = Vector2(0, 38)
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.add_theme_font_size_override("font_size", 13)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _set_toast(msg: String, col: Color) -> void:
	_toast_text = msg
	_toast_color = col
	if lbl_forge_toast != null:
		lbl_forge_toast.text = _toast_text
		lbl_forge_toast.add_theme_color_override("font_color", _toast_color)


func refresh_all() -> void:
	if not visible:
		return
	lbl_gold.text = "Gold: %s G" % FormatUtil.format_num(GameState.gold)
	_refresh_materials_bar()
	_refresh_slots_and_preview()
	_refresh_equipped_cards()
	_refresh_bag()
	_refresh_forge()
	_set_toast(_toast_text, _toast_color)


func _refresh_materials_bar() -> void:
	for c in mats_row.get_children():
		c.queue_free()
	for m in GameDatabase.CRAFT_MATERIALS:
		var mid: String = String(m["id"])
		var cnt: int = GameState.get_material_count(mid)
		var era_i: int = int(m["era"])
		if era_i > GameState.highest_era_unlocked and cnt <= 0:
			continue
		var col: Color = m["color"]
		var pill: Label = Label.new()
		pill.text = " %s: %d " % [String(m["name"]), cnt]
		pill.add_theme_font_size_override("font_size", 13)
		pill.add_theme_color_override("font_color", col.lightened(0.25) if cnt > 0 else Color(0.50, 0.54, 0.62))
		pill.add_theme_stylebox_override("normal", _make_style(col.darkened(0.76) if cnt > 0 else Color(0.08, 0.09, 0.13), col if cnt > 0 else Color(0.22, 0.25, 0.32), 1, 5, 3))
		mats_row.add_child(pill)


func _refresh_slots_and_preview() -> void:
	for c in slot_buttons_row.get_children():
		c.queue_free()
	var total_slots: int = clampi(maxi(_squad_ref.size(), GameState.get_base_max_squad()), 1, 8)
	for i in range(total_slots):
		var b: Button = Button.new()
		var uname: String = "Slot %d" % (i + 1)
		if i < _squad_ref.size():
			uname = "#%d %s" % [i + 1, _squad_ref[i].unit_name.split(" ")[0]]
		b.text = uname
		b.custom_minimum_size = Vector2(74, 26)
		b.add_theme_font_size_override("font_size", 13)
		var is_sel: bool = (i == selected_slot)
		var col: Color = Color(1.0, 0.84, 0.32) if is_sel else Color(0.30, 0.42, 0.60)
		b.add_theme_stylebox_override("normal", _make_style(col.darkened(0.65) if is_sel else Color(0.09, 0.10, 0.16), col, 2 if is_sel else 1, 6, 3))
		b.pressed.connect(func() -> void:
			selected_slot = i
			AudioManager.play_sfx("ui_click", -11.0, 0.04, 0.05)
			refresh_all()
		)
		slot_buttons_row.add_child(b)

	var p_def: String = "neanderthal_club"
	var p_title: String = "Unfilled Slot"
	if selected_slot < _squad_ref.size():
		p_def = _squad_ref[selected_slot].def_id
		p_title = _squad_ref[selected_slot].get_display_title()
	preview_widget.set_preview_unit(selected_slot, p_def, p_title)

	var gb: Dictionary = GameState.get_slot_gear_bonuses(selected_slot)
	var bparts: Array[String] = []
	if float(gb["atk_pct"]) > 0.001:
		bparts.append("+%d%% ATK" % int(roundf(float(gb["atk_pct"]) * 100.0)))
	if float(gb["hp_pct"]) > 0.001:
		bparts.append("+%d%% HP" % int(roundf(float(gb["hp_pct"]) * 100.0)))
	if float(gb["spd_pct"]) > 0.001:
		bparts.append("+%d%% SPD" % int(roundf(float(gb["spd_pct"]) * 100.0)))
	if float(gb["shield_pct"]) > 0.001:
		bparts.append("+%d%% Shield" % int(roundf(float(gb["shield_pct"]) * 100.0)))
	if float(gb["crit_pct"]) > 0.001:
		bparts.append("+%d%% Crit" % int(roundf(float(gb["crit_pct"]) * 100.0)))
	if float(gb["gold_pct"]) > 0.001:
		bparts.append("+%d%% Gold" % int(roundf(float(gb["gold_pct"]) * 100.0)))
	if float(gb["bio_pct"]) > 0.001:
		bparts.append("+%d%% Bio" % int(roundf(float(gb["bio_pct"]) * 100.0)))
	lbl_slot_bonuses.text = ("Slot %d Gear Total: " % (selected_slot + 1)) + (", ".join(PackedStringArray(bparts)) if not bparts.is_empty() else "No gear equipped yet.")

	var has_upg_slot: bool = GameState.has_better_gear_for_slot(selected_slot)
	if btn_equip_best_slot != null:
		btn_equip_best_slot.text = ("★ Equip Best (Slot %d)" if has_upg_slot else "Equip Best (Slot %d)") % (selected_slot + 1)
		btn_equip_best_slot.disabled = not has_upg_slot
		if has_upg_slot:
			btn_equip_best_slot.add_theme_stylebox_override("normal", _make_style(Color(0.08, 0.36, 0.18), Color(0.36, 1.0, 0.58), 2, 6, 3))
			btn_equip_best_slot.add_theme_stylebox_override("hover", _make_style(Color(0.12, 0.48, 0.24), Color(0.56, 1.0, 0.72), 2, 6, 3))
		else:
			btn_equip_best_slot.add_theme_stylebox_override("disabled", _make_style(Color(0.08, 0.09, 0.13), Color(0.24, 0.28, 0.36), 1, 6, 3))

	var has_upg_any: bool = false
	for si in range(total_slots):
		if GameState.has_better_gear_for_slot(si):
			has_upg_any = true
			break
	if btn_equip_best_all != null:
		btn_equip_best_all.text = "★ Equip Best All" if has_upg_any else "Equip Best All"
		btn_equip_best_all.disabled = not has_upg_any
		if has_upg_any:
			btn_equip_best_all.add_theme_stylebox_override("normal", _make_style(Color(0.24, 0.18, 0.06), Color(1.0, 0.84, 0.30), 2, 6, 3))
			btn_equip_best_all.add_theme_stylebox_override("hover", _make_style(Color(0.36, 0.27, 0.09), Color(1.0, 0.94, 0.52), 2, 6, 3))
		else:
			btn_equip_best_all.add_theme_stylebox_override("disabled", _make_style(Color(0.08, 0.09, 0.13), Color(0.24, 0.28, 0.36), 1, 6, 3))


func _refresh_equipped_cards() -> void:
	for c in equipped_box.get_children():
		c.queue_free()
	var labels: Dictionary = {"weapon": "WEAPON", "armor": "ARMOR / HELM", "trinket": "TRINKET"}
	for eq_slot in ["weapon", "armor", "trinket"]:
		var item: Dictionary = GameState.get_equipped_gear(selected_slot, eq_slot)
		var card: PanelContainer = PanelContainer.new()
		var vb: VBoxContainer = VBoxContainer.new()
		vb.add_theme_constant_override("separation", 3)
		card.add_child(vb)

		if item.is_empty():
			card.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.07, 0.11), Color(0.22, 0.26, 0.36), 1, 7, 6))
			var elbl: Label = Label.new()
			elbl.text = "%s — Empty (Equip from Bag →)" % String(labels[eq_slot])
			elbl.add_theme_font_size_override("font_size", 13)
			elbl.add_theme_color_override("font_color", Color(0.50, 0.55, 0.65))
			vb.add_child(elbl)
		else:
			var rdef: Dictionary = GameDatabase.get_rarity(String(item.get("rarity", "common")))
			var tpl: Dictionary = GameDatabase.get_gear_template(String(item.get("tpl_id", "")))
			var rcol: Color = rdef["color"]
			card.add_theme_stylebox_override("panel", _make_style(rcol.darkened(0.82), rcol, 2, 7, 6))

			var top_r: HBoxContainer = HBoxContainer.new()
			top_r.add_theme_constant_override("separation", 4)
			var upg_lvl: int = int(item.get("upgrade_lvl", 0))
			var upg_tag: String = (" +%d" % upg_lvl) if upg_lvl > 0 else ""
			var nlbl: Label = Label.new()
			nlbl.text = "%s: %s%s (%s)" % [String(labels[eq_slot]), String(tpl.get("name", "Gear")), upg_tag, String(rdef["name"])]
			nlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nlbl.clip_text = true
			nlbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			nlbl.add_theme_font_size_override("font_size", 13)
			nlbl.add_theme_color_override("font_color", rcol.lightened(0.22))
			top_r.add_child(nlbl)

			var upg_cost: float = GameState.get_gear_upgrade_cost(item)
			var can_upg: bool = GameState.gold >= upg_cost
			var upg_btn: Button = Button.new()
			upg_btn.text = "▲ +%d (%sG)" % [upg_lvl + 1, FormatUtil.format_num(upg_cost)]
			upg_btn.tooltip_text = "Upgrade %s with Gold (+15%% base gear stats per level!)" % String(tpl.get("name", "Gear"))
			upg_btn.custom_minimum_size = Vector2(106, 26)
			upg_btn.disabled = not can_upg
			upg_btn.add_theme_font_size_override("font_size", 13)
			if can_upg:
				upg_btn.add_theme_stylebox_override("normal", _make_style(Color(0.26, 0.20, 0.05), Color(1.0, 0.84, 0.28), 1, 5, 3))
				upg_btn.add_theme_stylebox_override("hover", _make_style(Color(0.38, 0.29, 0.08), Color(1.0, 0.94, 0.50), 1, 5, 3))
			else:
				upg_btn.add_theme_stylebox_override("disabled", _make_style(Color(0.08, 0.09, 0.12), Color(0.26, 0.28, 0.34), 1, 5, 3))
			upg_btn.pressed.connect(func() -> void:
				if GameState.upgrade_equipped_gear(selected_slot, eq_slot):
					preview_widget.trigger_preview_swing()
					AudioManager.play_sfx("heal", -8.0, 0.04, 0.08)
					var new_lvl: int = int(GameState.get_equipped_gear(selected_slot, eq_slot).get("upgrade_lvl", 1))
					_set_toast("Upgraded %s to +%d! (+%d%% base stats)" % [String(tpl.get("name", "Gear")), new_lvl, new_lvl * 15], Color(1.0, 0.88, 0.34))
					equipment_changed.emit()
					refresh_all()
			)
			top_r.add_child(upg_btn)

			var ubtn: Button = Button.new()
			ubtn.text = "Unequip"
			ubtn.custom_minimum_size = Vector2(74, 26)
			ubtn.add_theme_font_size_override("font_size", 13)
			ubtn.pressed.connect(func() -> void:
				if GameState.unequip_item(selected_slot, eq_slot):
					AudioManager.play_sfx("ui_click", -10.0, 0.04, 0.05)
					equipment_changed.emit()
					refresh_all()
			)
			top_r.add_child(ubtn)
			vb.add_child(top_r)

			var slbl: Label = Label.new()
			slbl.text = GameState.format_item_stats(item)
			slbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			slbl.add_theme_font_size_override("font_size", 13)
			slbl.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96))
			vb.add_child(slbl)

			# Socket chips (Gems + Flair)
			var g_slots: int = int(item.get("gem_slots", 0))
			var f_slots: int = int(item.get("flair_slots", 0))
			if g_slots > 0 or f_slots > 0:
				var sock_row: HFlowContainer = HFlowContainer.new()
				sock_row.add_theme_constant_override("h_separation", 4)
				sock_row.add_theme_constant_override("v_separation", 4)
				var gems_arr: Array = item.get("gems", [])
				for gi in range(g_slots):
					var gb_btn: Button = Button.new()
					gb_btn.add_theme_font_size_override("font_size", 13)
					gb_btn.custom_minimum_size = Vector2(0, 26)
					if gi < gems_arr.size():
						var gdef: Dictionary = GameDatabase.get_gem(String(gems_arr[gi]))
						var gc: Color = gdef.get("color", Color.CYAN)
						gb_btn.text = "◆ %s [x]" % String(gdef.get("name", "Gem"))
						gb_btn.tooltip_text = "Click to unsocket Gem back to inventory."
						gb_btn.add_theme_stylebox_override("normal", _make_style(gc.darkened(0.68), gc, 1, 5, 3))
						gb_btn.pressed.connect(func() -> void:
							if GameState.unsocket_gem_from_equipped(selected_slot, eq_slot, gi):
								_set_toast("Unsocketed %s back to inventory." % String(gdef.get("name", "Gem")), gc)
								equipment_changed.emit()
								refresh_all()
						)
					else:
						gb_btn.text = "◇ Empty Gem"
						gb_btn.tooltip_text = "Open the GEMS tab to socket a Gem here (15G)."
						gb_btn.add_theme_stylebox_override("normal", _make_style(Color(0.08, 0.10, 0.14), Color(0.36, 0.44, 0.56), 1, 5, 3))
						gb_btn.pressed.connect(func() -> void: active_bag_tab = 1; _refresh_bag())
					sock_row.add_child(gb_btn)

				if f_slots > 0:
					var fid: String = String(item.get("flair", ""))
					var fb_btn: Button = Button.new()
					fb_btn.add_theme_font_size_override("font_size", 13)
					fb_btn.custom_minimum_size = Vector2(0, 26)
					if not fid.is_empty():
						var fdef: Dictionary = GameDatabase.get_flair(fid)
						var fc: Color = fdef.get("color", Color.GOLD)
						fb_btn.text = "★ %s [x]" % String(fdef.get("name", "Flair"))
						fb_btn.tooltip_text = "Click to remove Flair back to inventory."
						fb_btn.add_theme_stylebox_override("normal", _make_style(fc.darkened(0.68), fc, 1, 5, 3))
						fb_btn.pressed.connect(func() -> void:
							if GameState.unsocket_flair_from_equipped(selected_slot, eq_slot):
								_set_toast("Removed %s back to inventory." % String(fdef.get("name", "Flair")), fc)
								equipment_changed.emit()
								refresh_all()
						)
					else:
						fb_btn.text = "☆ Empty Flair"
						fb_btn.tooltip_text = "Open the FLAIR tab to apply a visual cosmetic here (20G)."
						fb_btn.add_theme_stylebox_override("normal", _make_style(Color(0.10, 0.08, 0.14), Color(0.52, 0.42, 0.66), 1, 5, 3))
						fb_btn.pressed.connect(func() -> void: active_bag_tab = 2; _refresh_bag())
					sock_row.add_child(fb_btn)
				vb.add_child(sock_row)
		equipped_box.add_child(card)


func _refresh_bag() -> void:
	btn_tab_gear.text = "GEAR (%d)" % GameState.inventory_gear.size()
	btn_tab_gems.text = "GEMS (%d)" % GameState.inventory_gems.size()
	btn_tab_flair.text = "FLAIR (%d)" % GameState.inventory_flair.size()
	var tabs: Array[Button] = [btn_tab_gear, btn_tab_gems, btn_tab_flair]
	var tcols: Array[Color] = [Color(1.0, 0.82, 0.30), Color(0.36, 0.88, 1.0), Color(0.92, 0.46, 1.0)]
	for i in range(tabs.size()):
		var act: bool = (i == active_bag_tab)
		var col: Color = tcols[i]
		tabs[i].add_theme_stylebox_override("normal", _make_style(col.darkened(0.66) if act else Color(0.08, 0.09, 0.14), col if act else Color(0.24, 0.28, 0.38), 2 if act else 1, 6, 4))

	for c in bag_list_box.get_children():
		c.queue_free()

	if gear_toolbar != null:
		gear_toolbar.visible = (active_bag_tab == 0)

	if active_bag_tab == 0:
		var trash_cnt: int = 0
		for it_chk in GameState.inventory_gear:
			if String(it_chk.get("rarity", "common")) == "trash":
				trash_cnt += 1
		if btn_salvage_trash != null:
			btn_salvage_trash.text = "Salvage Trash (%d)" % trash_cnt if trash_cnt > 0 else "No Trash"
			btn_salvage_trash.disabled = trash_cnt <= 0
		if opt_gear_sort != null:
			opt_gear_sort.selected = gear_sort_mode

		if GameState.inventory_gear.is_empty():
			_add_empty_bag_msg("No unequipped gear yet.\nDefeat enemies/bosses for loot drops, or Forge new gear on the right →")
			return

		var sorted_gear: Array[Dictionary] = _get_sorted_gear()
		for item in sorted_gear:
			var item_uid: int = int(item.get("uid", -1))
			var rdef: Dictionary = GameDatabase.get_rarity(String(item.get("rarity", "common")))
			var tpl: Dictionary = GameDatabase.get_gear_template(String(item.get("tpl_id", "")))
			var rcol: Color = rdef["color"]

			var row_p: PanelContainer = PanelContainer.new()
			row_p.add_theme_stylebox_override("panel", _make_style(rcol.darkened(0.84), rcol, 1, 7, 6))
			var vb: VBoxContainer = VBoxContainer.new()
			vb.add_theme_constant_override("separation", 3)
			row_p.add_child(vb)

			var top_hb: HBoxContainer = HBoxContainer.new()
			top_hb.add_theme_constant_override("separation", 6)
			var title_l: Label = Label.new()
			var sock_str: String = ""
			if int(item.get("gem_slots", 0)) > 0:
				sock_str += "  ◆×%d" % int(item.get("gem_slots", 0))
			if int(item.get("flair_slots", 0)) > 0:
				sock_str += "  ★×%d" % int(item.get("flair_slots", 0))
			var b_upg: int = int(item.get("upgrade_lvl", 0))
			var b_upg_str: String = (" +%d" % b_upg) if b_upg > 0 else ""
			title_l.text = "[%s] %s%s (%s)%s" % [String(item.get("slot", "weapon")).to_upper(), String(tpl.get("name", "Gear")), b_upg_str, String(rdef["name"]), sock_str]
			title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			title_l.clip_text = true
			title_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			title_l.add_theme_font_size_override("font_size", 13)
			title_l.add_theme_color_override("font_color", rcol.lightened(0.20))
			top_hb.add_child(title_l)

			var eq_btn: Button = Button.new()
			eq_btn.text = "Equip #%d" % (selected_slot + 1)
			eq_btn.custom_minimum_size = Vector2(88, 28)
			eq_btn.add_theme_font_size_override("font_size", 13)
			eq_btn.add_theme_stylebox_override("normal", _make_style(Color(0.10, 0.34, 0.18), Color(0.36, 0.96, 0.56), 1, 5, 3))
			eq_btn.pressed.connect(func() -> void:
				if GameState.equip_item(selected_slot, item_uid):
					preview_widget.trigger_preview_swing()
					AudioManager.play_sfx("heal", -9.0, 0.04, 0.06)
					_set_toast("Equipped %s onto Slot %d!" % [String(tpl.get("name", "Gear")), selected_slot + 1], rcol)
					equipment_changed.emit()
					refresh_all()
			)
			top_hb.add_child(eq_btn)

			var sal_btn: Button = Button.new()
			sal_btn.text = "Salvage"
			sal_btn.custom_minimum_size = Vector2(76, 28)
			sal_btn.add_theme_font_size_override("font_size", 13)
			sal_btn.pressed.connect(func() -> void:
				var res: Dictionary = GameState.salvage_item(item_uid)
				if not res.is_empty():
					AudioManager.play_sfx("ui_click", -9.0, 0.04, 0.05)
					_set_toast("Salvaged for +%sG & +%d %s!" % [FormatUtil.format_num(float(res["gold"])), int(res["mat_count"]), String(res["mat_name"])], Color(1.0, 0.86, 0.34))
					refresh_all()
			)
			top_hb.add_child(sal_btn)
			vb.add_child(top_hb)

			var st_l: Label = Label.new()
			st_l.text = "%s  •  %s" % [GameState.format_item_stats(item), String(tpl.get("flavor", ""))]
			st_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			st_l.add_theme_font_size_override("font_size", 13)
			st_l.add_theme_color_override("font_color", Color(0.88, 0.92, 0.98))
			vb.add_child(st_l)
			bag_list_box.add_child(row_p)

	elif active_bag_tab == 1:
		if GameState.inventory_gems.is_empty():
			_add_empty_bag_msg("No Gems in bag.\nDefeat Champions/Bosses or click 'Cut Random Gem' in the Forge!")
			return
		var counts: Dictionary = {}
		for g in GameState.inventory_gems:
			counts[g] = int(counts.get(g, 0)) + 1
		for gid in counts.keys():
			var gdef: Dictionary = GameDatabase.get_gem(String(gid))
			if gdef.is_empty():
				continue
			var gc: Color = gdef["color"]
			var row_p: PanelContainer = PanelContainer.new()
			row_p.add_theme_stylebox_override("panel", _make_style(gc.darkened(0.84), gc, 1, 7, 6))
			var vb: VBoxContainer = VBoxContainer.new()
			vb.add_theme_constant_override("separation", 4)
			row_p.add_child(vb)

			var gl: Label = Label.new()
			gl.text = "◆ %s  x%d  —  %s" % [String(gdef["name"]), int(counts[gid]), String(gdef["desc"])]
			gl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			gl.add_theme_font_size_override("font_size", 13)
			gl.add_theme_color_override("font_color", gc.lightened(0.24))
			vb.add_child(gl)

			var btn_row: HBoxContainer = HBoxContainer.new()
			btn_row.add_theme_constant_override("separation", 6)
			var any_open: bool = false
			for eq_slot in ["weapon", "armor", "trinket"]:
				var eq: Dictionary = GameState.get_equipped_gear(selected_slot, eq_slot)
				if not eq.is_empty() and (eq.get("gems", []) as Array).size() < int(eq.get("gem_slots", 0)):
					any_open = true
					var sb: Button = Button.new()
					sb.text = "Socket → %s (15G)" % eq_slot.capitalize()
					sb.disabled = GameState.gold < 15.0
					sb.add_theme_font_size_override("font_size", 13)
					sb.pressed.connect(func() -> void:
						if GameState.socket_gem_into_equipped(selected_slot, eq_slot, String(gid)):
							preview_widget.trigger_preview_swing()
							AudioManager.play_sfx("heal", -8.0, 0.04, 0.08)
							_set_toast("Socketed %s into Slot %d %s!" % [String(gdef["name"]), selected_slot + 1, eq_slot.capitalize()], gc)
							equipment_changed.emit()
							refresh_all()
					)
					btn_row.add_child(sb)
			if not any_open:
				var hl: Label = Label.new()
				hl.text = "Equip Rare+ gear with an open Gem socket (◇) on Slot %d to socket." % (selected_slot + 1)
				hl.add_theme_font_size_override("font_size", 13)
				hl.add_theme_color_override("font_color", Color(0.58, 0.64, 0.74))
				btn_row.add_child(hl)
			vb.add_child(btn_row)
			bag_list_box.add_child(row_p)

	else:
		if GameState.inventory_flair.is_empty():
			_add_empty_bag_msg("No Visual Flair in bag.\nDefeat Champions/Bosses or click 'Craft Visual Flair' in the Forge!")
			return
		var fcounts: Dictionary = {}
		for fl in GameState.inventory_flair:
			fcounts[fl] = int(fcounts.get(fl, 0)) + 1
		for fid in fcounts.keys():
			var fdef: Dictionary = GameDatabase.get_flair(String(fid))
			if fdef.is_empty():
				continue
			var fc: Color = fdef["color"]
			var row_p: PanelContainer = PanelContainer.new()
			row_p.add_theme_stylebox_override("panel", _make_style(fc.darkened(0.84), fc, 1, 7, 6))
			var vb: VBoxContainer = VBoxContainer.new()
			vb.add_theme_constant_override("separation", 4)
			row_p.add_child(vb)

			var fl_lbl: Label = Label.new()
			fl_lbl.text = "★ %s  x%d  —  %s" % [String(fdef["name"]), int(fcounts[fid]), String(fdef["desc"])]
			fl_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			fl_lbl.add_theme_font_size_override("font_size", 13)
			fl_lbl.add_theme_color_override("font_color", fc.lightened(0.24))
			vb.add_child(fl_lbl)

			var btn_row: HBoxContainer = HBoxContainer.new()
			btn_row.add_theme_constant_override("separation", 6)
			var any_f_open: bool = false
			for eq_slot in ["weapon", "armor", "trinket"]:
				var eq: Dictionary = GameState.get_equipped_gear(selected_slot, eq_slot)
				if not eq.is_empty() and int(eq.get("flair_slots", 0)) > 0:
					any_f_open = true
					var sb: Button = Button.new()
					sb.text = "Apply → %s (20G)" % eq_slot.capitalize()
					sb.disabled = GameState.gold < 20.0
					sb.add_theme_font_size_override("font_size", 13)
					sb.pressed.connect(func() -> void:
						if GameState.socket_flair_into_equipped(selected_slot, eq_slot, String(fid)):
							preview_widget.trigger_preview_swing()
							AudioManager.play_sfx("era_up", -10.0, 0.08, 0.04)
							_set_toast("Applied %s Flair onto Slot %d!" % [String(fdef["name"]), selected_slot + 1], fc)
							equipment_changed.emit()
							refresh_all()
					)
					btn_row.add_child(sb)
			if not any_f_open:
				var hl: Label = Label.new()
				hl.text = "Equip gear with a Flair socket (☆) on Slot %d to apply cosmetics." % (selected_slot + 1)
				hl.add_theme_font_size_override("font_size", 13)
				hl.add_theme_color_override("font_color", Color(0.58, 0.64, 0.74))
				btn_row.add_child(hl)
			vb.add_child(btn_row)
			bag_list_box.add_child(row_p)


func _add_empty_bag_msg(txt: String) -> void:
	var l: Label = Label.new()
	l.text = txt
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", Color(0.58, 0.64, 0.74))
	bag_list_box.add_child(l)


func _refresh_forge() -> void:
	for i in range(GameDatabase.ERAS.size()):
		opt_forge_era.set_item_disabled(i, i > GameState.highest_era_unlocked)
	forge_era = clampi(forge_era, 0, GameState.highest_era_unlocked)
	opt_forge_era.selected = forge_era

	var gc: Dictionary = GameState.get_craft_gear_cost(forge_era)
	var gem_c: Dictionary = GameState.get_craft_gem_cost(forge_era)
	var fl_c: Dictionary = GameState.get_craft_flair_cost(forge_era)
	var have_mat: int = GameState.get_material_count(String(gc["mat_id"]))
	lbl_forge_mats.text = "Available: %s G  |  %s: %d" % [FormatUtil.format_num(GameState.gold), String(gc["mat_name"]), have_mat]

	var can_g: bool = GameState.can_craft_gear(forge_era)
	var gear_cost_str: String = "%sG + %d %s" % [FormatUtil.format_num(float(gc["gold"])), int(gc["mat_count"]), String(gc["mat_name"])]
	_style_forge_btn(btn_craft_weapon, "Forge Weapon (%s)" % gear_cost_str, can_g)
	_style_forge_btn(btn_craft_armor, "Forge Armor/Helm (%s)" % gear_cost_str, can_g)
	_style_forge_btn(btn_craft_trinket, "Forge Trinket (%s)" % gear_cost_str, can_g)

	var can_gem: bool = GameState.can_craft_gem(forge_era)
	_style_forge_btn(btn_craft_gem, "Cut Random Gem (%sG + %d %s)" % [FormatUtil.format_num(float(gem_c["gold"])), int(gem_c["mat_count"]), String(gem_c["mat_name"])], can_gem)

	var can_fl: bool = GameState.can_craft_flair(forge_era)
	_style_forge_btn(btn_craft_flair, "Craft Visual Flair (%sG + %d %s)" % [FormatUtil.format_num(float(fl_c["gold"])), int(fl_c["mat_count"]), String(fl_c["mat_name"])], can_fl)


func _style_forge_btn(btn: Button, txt: String, affordable: bool) -> void:
	btn.text = ("★ " + txt) if affordable else txt
	btn.disabled = not affordable
	if affordable:
		btn.add_theme_stylebox_override("normal", _make_style(Color(0.08, 0.34, 0.18), Color(0.36, 1.0, 0.58), 2, 7, 4))
		btn.add_theme_stylebox_override("hover", _make_style(Color(0.12, 0.46, 0.24), Color(0.56, 1.0, 0.72), 2, 7, 4))
	else:
		btn.add_theme_stylebox_override("disabled", _make_style(Color(0.08, 0.09, 0.13), Color(0.24, 0.26, 0.34), 1, 7, 4))


func _get_sorted_gear() -> Array[Dictionary]:
	var arr: Array[Dictionary] = GameState.inventory_gear.duplicate()
	var mode: int = gear_sort_mode
	arr.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ra: int = int(GameDatabase.get_rarity(String(a.get("rarity", "common"))).get("rank", 1))
		var rb: int = int(GameDatabase.get_rarity(String(b.get("rarity", "common"))).get("rank", 1))
		var pa: float = GameState.get_gear_power_score(a)
		var pb: float = GameState.get_gear_power_score(b)
		match mode:
			0: # Power (Best First)
				if not is_equal_approx(pa, pb):
					return pa > pb
				return ra > rb
			1: # Tier (Mythic -> Trash)
				if ra != rb:
					return ra > rb
				return pa > pb
			2: # Tier (Trash -> Mythic)
				if ra != rb:
					return ra < rb
				return pa < pb
			3: # Slot (Weapon / Armor / Trinket)
				var s_ord: Dictionary = {"weapon": 0, "armor": 1, "trinket": 2}
				var sa: int = int(s_ord.get(String(a.get("slot", "weapon")), 9))
				var sb: int = int(s_ord.get(String(b.get("slot", "weapon")), 9))
				if sa != sb:
					return sa < sb
				return pa > pb
			4: # Era (Highest First)
				var ea: int = int(a.get("era", 0))
				var eb: int = int(b.get("era", 0))
				if ea != eb:
					return ea > eb
				return pa > pb
			_: # Newest First
				return int(a.get("uid", 0)) > int(b.get("uid", 0))
	)
	return arr


func _on_salvage_all_trash() -> void:
	var res: Dictionary = GameState.salvage_all_trash()
	var cnt: int = int(res.get("count", 0))
	if cnt > 0:
		AudioManager.play_sfx("ui_click", -8.5, 0.04, 0.06)
		_set_toast("Salvaged %d Trash item%s for +%sG & +%d Materials!" % [cnt, "s" if cnt != 1 else "", FormatUtil.format_num(float(res["gold"])), int(res["mats"])], Color(1.0, 0.86, 0.34))
		refresh_all()


func _on_equip_best_slot() -> void:
	var changed: int = GameState.equip_best_for_slot(selected_slot)
	if changed > 0:
		preview_widget.trigger_preview_swing()
		AudioManager.play_sfx("heal", -8.0, 0.04, 0.08)
		_set_toast("Equipped %d best gear upgrade%s onto Slot %d!" % [changed, "s" if changed != 1 else "", selected_slot + 1], Color(0.42, 1.0, 0.62))
		equipment_changed.emit()
		refresh_all()
	else:
		_set_toast("Slot %d is already wearing your strongest available gear." % (selected_slot + 1), Color(0.76, 0.82, 0.92))


func _on_equip_best_all() -> void:
	var total_slots: int = clampi(maxi(_squad_ref.size(), GameState.get_base_max_squad()), 1, 8)
	var changed: int = GameState.equip_best_all_slots(total_slots)
	if changed > 0:
		preview_widget.trigger_preview_swing()
		AudioManager.play_sfx("era_up", -9.0, 0.08, 0.04)
		_set_toast("Auto-equipped %d gear upgrade%s across your Warband!" % [changed, "s" if changed != 1 else ""], Color(1.0, 0.88, 0.36))
		equipment_changed.emit()
		refresh_all()
	else:
		_set_toast("Your entire Warband is already wearing your strongest gear!", Color(0.76, 0.82, 0.92))


func _do_craft_gear(slot: String) -> void:
	var item: Dictionary = GameState.craft_gear(slot, forge_era)
	if item.is_empty():
		return
	active_bag_tab = 0
	var rdef: Dictionary = GameDatabase.get_rarity(String(item["rarity"]))
	var tpl: Dictionary = GameDatabase.get_gear_template(String(item["tpl_id"]))
	AudioManager.play_sfx("heal", -8.0, 0.04, 0.08)
	_set_toast("FORGED %s %s!" % [String(rdef["name"]).to_upper(), String(tpl.get("name", "Gear"))], rdef["color"])
	refresh_all()


func _do_craft_gem() -> void:
	var gid: String = GameState.craft_random_gem(forge_era)
	if gid.is_empty():
		return
	active_bag_tab = 1
	var gdef: Dictionary = GameDatabase.get_gem(gid)
	AudioManager.play_sfx("heal", -8.0, 0.04, 0.08)
	_set_toast("CUT GEM: ◆ %s (%s)!" % [String(gdef["name"]), String(gdef["desc"])], gdef["color"])
	refresh_all()


func _do_craft_flair() -> void:
	var fid: String = GameState.craft_random_flair(forge_era)
	if fid.is_empty():
		return
	active_bag_tab = 2
	var fdef: Dictionary = GameDatabase.get_flair(fid)
	AudioManager.play_sfx("era_up", -9.0, 0.08, 0.05)
	_set_toast("CRAFTED FLAIR: ★ %s!" % String(fdef["name"]), fdef["color"])
	refresh_all()

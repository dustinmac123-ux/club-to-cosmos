extends Control

## Main game controller & UI for Club to Cosmos.
## Orchestrates runs, waves, era transitions, 3-card roguelike drafts,
## in-run Biomass upgrades, idle automation, and the Temporal Archive prestige modal.

const DRAFT_PRIORITIES: Array[String] = ["balanced", "primal", "tech", "shield", "psionic", "swarm", "relic"]
const POPUP_DELAY_OPTIONS: Array[float] = [3.0, 8.0, 12.0, 20.0]

const ERA_UI_THEMES: Array[Dictionary] = [
	{
		"bg": Color(0.09, 0.06, 0.04),
		"panel": Color(0.14, 0.09, 0.06),
		"border": Color(0.84, 0.46, 0.16),
		"accent": Color(0.98, 0.66, 0.26),
		"radius": 4,
		"border_w": 2,
	},
	{
		"bg": Color(0.07, 0.08, 0.12),
		"panel": Color(0.12, 0.11, 0.16),
		"border": Color(0.88, 0.70, 0.26),
		"accent": Color(0.98, 0.84, 0.36),
		"radius": 5,
		"border_w": 2,
	},
	{
		"bg": Color(0.06, 0.05, 0.11),
		"panel": Color(0.11, 0.09, 0.18),
		"border": Color(0.68, 0.44, 0.96),
		"accent": Color(0.84, 0.62, 1.0),
		"radius": 6,
		"border_w": 2,
	},
	{
		"bg": Color(0.06, 0.08, 0.09),
		"panel": Color(0.11, 0.12, 0.13),
		"border": Color(0.86, 0.44, 0.18),
		"accent": Color(0.98, 0.62, 0.24),
		"radius": 3,
		"border_w": 2,
	},
	{
		"bg": Color(0.03, 0.05, 0.10),
		"panel": Color(0.06, 0.10, 0.17),
		"border": Color(0.18, 0.78, 0.96),
		"accent": Color(0.32, 0.92, 1.0),
		"radius": 8,
		"border_w": 2,
	},
	{
		"bg": Color(0.04, 0.03, 0.10),
		"panel": Color(0.08, 0.08, 0.18),
		"border": Color(0.96, 0.78, 0.26),
		"accent": Color(0.36, 0.90, 1.0),
		"radius": 14,
		"border_w": 2,
	},
]

# Run state
var current_wave: int = 1
var current_era: int = 0
var run_duration: float = 0.0
var run_ally_deaths: int = 0
var _is_run_first_wave: bool = true
var _last_wave_was_boss: bool = false
var _draft_extra_heal: float = 0.0
var biomass: float = 0.0
var run_bio_drop_bonus: float = 0.0
var drafts_purchased: int = 0
var _last_draft_paid_cost: float = 0.0
var _auto_draft_tick: float = 0.0
var atk_upgrade_lvl: int = 0
var hp_upgrade_lvl: int = 0
var rerolls_left: int = 0
var squad: Array[CombatUnit] = []
var relics: Dictionary = {} # relic_id -> stacks
var selected_unit_uid: int = -1
var hotbar_slots: Array[Dictionary] = [] # 6 slots: {"unit_uid": int, "power_id": String}
var pending_bind: Dictionary = {} # {"unit_uid": int, "power_id": String} when binding a key 1-6

# Modal / auto timers
var draft_open: bool = false
var draft_is_boss: bool = false
var draft_rerolls_used: int = 0
var draft_timer_held: bool = false
var current_draft_cards: Array[Dictionary] = []
var auto_draft_timer: float = 0.0

var collapse_open: bool = false
var collapse_timer_held: bool = false
var auto_restart_timer: float = 0.0
var pause_open: bool = false
var archive_open: bool = false
var archive_post_run: bool = false
var armory_open: bool = false
var _auto_upgrade_tick: float = 0.0
var _squad_hp_tick: float = 0.0
var _squad_stat_labels: Dictionary = {}
var _confirm_reset: bool = false

# UI references
var arena: BattleArena
var root_bg: ColorRect
var top_panel: PanelContainer
var arena_frame: PanelContainer
var squad_panel: PanelContainer
var cmd_panel: PanelContainer
var auto_panel: PanelContainer
var deck_margin: MarginContainer
var btn_toggle_deck: Button
var shader_overlay: ColorRect
var era_shader_mat: ShaderMaterial
var _applied_theme_era: int = -1

var lbl_era_wave: Label
var lbl_biomass: Label
var lbl_gold: Label
var lbl_chronons: Label
var lbl_best: Label
var btn_speed: Button
var btn_armory: Button
var btn_pause: Button
var btn_music: Button
var btn_sfx: Button
var slider_music_vol: HSlider
var lbl_music_vol: Label
var slider_sfx_vol: HSlider
var lbl_sfx_vol: Label
var btn_archive: Button
var btn_collapse: Button

var traits_bar: HBoxContainer
var hotbar_box: HBoxContainer
var hotbar_buttons: Array[Button] = []
var lbl_bind_hint: Label
var squad_list_box: VBoxContainer
var relics_wrap: HFlowContainer
var squad_tab_scroll: ScrollContainer
var relics_tab_scroll: ScrollContainer
var btn_tab_warband: Button
var btn_tab_relics: Button
var _showing_relics_tab: bool = false
var lbl_squad_header: Label

var lbl_selected_unit: Label
var selected_powers_box: VBoxContainer
var btn_skill: Button
var btn_upg_atk: Button
var btn_upg_hp: Button
var btn_rally: Button
var btn_buy_draft: Button

var chk_auto_skill: CheckButton
var chk_auto_draft: CheckButton
var chk_auto_upg: CheckButton
var chk_auto_restart: CheckButton
var opt_priority: OptionButton
var opt_start_era: OptionButton
var opt_popup_delay: OptionButton

# Overlays
var draft_overlay: ColorRect
var draft_panel: PanelContainer
var draft_cards_box: HBoxContainer
var lbl_draft_subtitle: Label
var btn_draft_reroll: Button
var btn_draft_hold: Button
var btn_draft_skip: Button
var lbl_draft_quip: Label

var collapse_overlay: ColorRect
var lbl_collapse_title: Label
var lbl_collapse_body: Label
var lbl_collapse_auto: Label
var lbl_collapse_quip: Label
var btn_collapse_archive: Button
var btn_collapse_hold: Button

var archive_overlay: ColorRect
var archive_summary_panel: PanelContainer
var lbl_archive_summary: Label
var lbl_archive_chronons: Label
var lbl_archive_auto: Label
var lbl_archive_quip: Label
var archive_tree: ArchiveSkillTree
var lbl_node_title: Label
var lbl_node_desc: Label
var btn_node_buy: Button
var btn_archive_hold: Button
var btn_archive_close: Button
var btn_archive_restart: Button
var btn_reset_save: Button

var offline_overlay: ColorRect
var lbl_offline_body: Label

var pause_overlay: ColorRect
var lbl_pause_quip: Label
var armory_overlay: ArmoryOverlay


func _ready() -> void:
	_build_ui()
	call_deferred("_place_window_on_deck_screen")
	GameState.meta_changed.connect(_refresh_all_ui)
	GameState.armory_changed.connect(_on_armory_changed)
	call_deferred("_start_new_run")
	if GameState.offline_chronons_earned > 0.0:
		_show_offline_banner()


func _place_window_on_deck_screen() -> void:
	if DisplayServer.get_name() == "headless" or OS.has_feature("web"):
		return
	var count: int = DisplayServer.get_screen_count()
	if count <= 1:
		return
	var target_idx: int = -1
	# Prefer the Steam Deck's built-in 1280x800 display when an external TV/monitor is attached
	for i in range(count):
		var sz: Vector2i = DisplayServer.screen_get_size(i)
		if (sz.x == 1280 and sz.y == 800) or (sz.x == 800 and sz.y == 1280):
			target_idx = i
			break
	if target_idx < 0:
		var smallest_area: int = 999999999
		for i in range(count):
			var sz: Vector2i = DisplayServer.screen_get_size(i)
			var area: int = sz.x * sz.y
			if area > 0 and area < smallest_area:
				smallest_area = area
				target_idx = i
	if target_idx >= 0:
		DisplayServer.window_set_current_screen(target_idx)
		var usable: Rect2i = DisplayServer.screen_get_usable_rect(target_idx)
		var win_sz: Vector2i = DisplayServer.window_get_size()
		var fit_w: int = mini(win_sz.x, maxi(800, usable.size.x - 16))
		var fit_h: int = mini(win_sz.y, maxi(520, usable.size.y - 36))
		if fit_w != win_sz.x or fit_h != win_sz.y:
			DisplayServer.window_set_size(Vector2i(fit_w, fit_h))
			win_sz = Vector2i(fit_w, fit_h)
		var centered_pos: Vector2i = usable.position + Vector2i(
			maxi(0, int((usable.size.x - win_sz.x) / 2)),
			maxi(0, int((usable.size.y - win_sz.y) / 2))
		)
		DisplayServer.window_set_position(centered_pos)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key_ev: InputEventKey = event
		if draft_open:
			if key_ev.keycode == KEY_1 and current_draft_cards.size() >= 1:
				_pick_draft_card(current_draft_cards[0])
			elif key_ev.keycode == KEY_2 and current_draft_cards.size() >= 2:
				_pick_draft_card(current_draft_cards[1])
			elif key_ev.keycode == KEY_3 and current_draft_cards.size() >= 3:
				_pick_draft_card(current_draft_cards[2])
			elif key_ev.keycode == KEY_4 and current_draft_cards.size() >= 4:
				_pick_draft_card(current_draft_cards[3])
			elif key_ev.keycode == KEY_5 and current_draft_cards.size() >= 5:
				_pick_draft_card(current_draft_cards[4])
			elif key_ev.keycode == KEY_6 and current_draft_cards.size() >= 6:
				_pick_draft_card(current_draft_cards[5])
			elif key_ev.keycode == KEY_R:
				_on_draft_reroll()
			elif key_ev.keycode == KEY_H:
				_toggle_draft_hold()
			elif key_ev.keycode == KEY_S:
				_on_draft_skip()
		elif armory_open:
			if key_ev.keycode == KEY_G or key_ev.keycode == KEY_ESCAPE:
				_close_armory()
		elif archive_open:
			if archive_post_run and (key_ev.keycode == KEY_ENTER or key_ev.keycode == KEY_KP_ENTER):
				_start_new_run()
			elif archive_post_run and key_ev.keycode == KEY_H:
				_toggle_collapse_hold()
			elif key_ev.keycode == KEY_G:
				_open_armory()
			elif not archive_post_run and key_ev.keycode == KEY_ESCAPE:
				_close_archive()
		elif not collapse_open and not archive_open:
			var slot_idx: int = -1
			if key_ev.keycode == KEY_1:
				slot_idx = 0
			elif key_ev.keycode == KEY_2:
				slot_idx = 1
			elif key_ev.keycode == KEY_3:
				slot_idx = 2
			elif key_ev.keycode == KEY_4:
				slot_idx = 3
			elif key_ev.keycode == KEY_5:
				slot_idx = 4
			elif key_ev.keycode == KEY_6:
				slot_idx = 5
			if slot_idx >= 0:
				_on_hotbar_slot_activated(slot_idx)
			elif key_ev.keycode == KEY_ESCAPE and not pending_bind.is_empty():
				pending_bind.clear()
				_refresh_hotbar_and_selected_powers()
			elif key_ev.keycode == KEY_D and not pause_open:
				_on_buy_draft()
			elif key_ev.keycode == KEY_G:
				_open_armory()
			elif key_ev.keycode == KEY_P or (key_ev.keycode == KEY_ESCAPE and pause_open):
				_toggle_pause()


func _process(delta: float) -> void:
	if not draft_open and not collapse_open and not archive_open and not armory_open and not arena.is_paused:
		run_duration += delta
		# Update live current HP / max HP in the Active Warband panel smoothly
		_squad_hp_tick += delta
		if _squad_hp_tick >= 0.12:
			_squad_hp_tick = 0.0
			_update_live_squad_hp()
			_refresh_hotbar_and_selected_powers()
		# Auto-buy Biomass upgrades & Auto-Draft purchases if unlocked & enabled
		if GameState.has_auto_draft() and GameState.auto_draft_enabled and arena.battle_active:
			_auto_draft_tick += delta
			if _auto_draft_tick >= 0.85:
				_auto_draft_tick = 0.0
				if biomass >= _get_buy_draft_cost():
					_on_buy_draft()
		if GameState.has_auto_draft() and GameState.auto_upgrade_enabled:
			_auto_upgrade_tick += delta
			if _auto_upgrade_tick >= 0.8:
				_auto_upgrade_tick = 0.0
				_try_auto_buy_biomass()

	# Auto-draft countdown
	if draft_open and GameState.has_auto_draft() and GameState.auto_draft_enabled:
		if draft_timer_held:
			lbl_draft_subtitle.text = "Auto-Draft PAUSED — take your time claiming 1 card (keys 1–%d, [H] to resume)" % current_draft_cards.size()
		else:
			auto_draft_timer -= delta
			lbl_draft_subtitle.text = "Auto-Draft (%s) claiming in %.1fs... (Press 1–%d to claim, or [H] to hold timer)" % [GameState.draft_priority.capitalize(), maxf(0.0, auto_draft_timer), current_draft_cards.size()]
			if auto_draft_timer <= 0.0:
				var chosen: Dictionary = _choose_auto_draft_card(current_draft_cards)
				if chosen.is_empty():
					_on_draft_skip()
				else:
					_pick_draft_card(chosen)

	# Auto-restart countdown inside post-death Skill Tree
	if archive_open and archive_post_run and not armory_open and GameState.has_auto_restart() and GameState.auto_restart_enabled:
		if lbl_archive_auto != null:
			lbl_archive_auto.visible = true
		if collapse_timer_held:
			if lbl_archive_auto != null:
				lbl_archive_auto.text = "Auto-Loop PAUSED — upgrade freely, then Begin Next Timeline"
		else:
			auto_restart_timer -= delta
			if lbl_archive_auto != null:
				lbl_archive_auto.text = "Auto-Loop: next timeline in %.1fs..." % maxf(0.0, auto_restart_timer)
			if auto_restart_timer <= 0.0:
				_start_new_run()


# ==============================================================================
# RUN & WAVE FLOW
# ==============================================================================

func _get_max_squad_size() -> int:
	return GameState.get_base_max_squad() + int(relics.get("expand_warband", 0))


func _get_run_atk_mult() -> float:
	return 1.0 + float(atk_upgrade_lvl) * 0.12


func _get_run_hp_mult() -> float:
	return 1.0 + float(hp_upgrade_lvl) * 0.12


func _get_atk_upgrade_cost() -> float:
	var disc: float = 1.0 - GameState.get_draft_discount_ratio()
	return maxf(12.0, floorf(24.0 * pow(1.42, float(atk_upgrade_lvl)) * disc))


func _get_hp_upgrade_cost() -> float:
	var disc: float = 1.0 - GameState.get_draft_discount_ratio()
	return maxf(12.0, floorf(24.0 * pow(1.42, float(hp_upgrade_lvl)) * disc))


func _get_rally_cost() -> float:
	return floorf(25.0 * pow(1.20, float(current_wave - 1)))


func _get_buy_draft_cost() -> float:
	# First Draft is cheap (45 Bio), then doubles+ each purchase so Biomass stays precious!
	var raw: float = 45.0 * pow(2.05, float(drafts_purchased)) * (1.0 + 0.25 * float(current_era))
	var disc: float = 1.0 - GameState.get_draft_discount_ratio()
	return maxf(25.0, floorf(raw * disc))


func _start_new_run() -> void:
	var chosen_era: int = 0
	if GameState.has_warp_shortcut():
		chosen_era = clampi(GameState.start_era, 0, GameState.highest_era_unlocked)

	current_era = chosen_era
	current_wave = GameDatabase.get_era_start_wave(chosen_era)
	run_duration = 0.0
	run_ally_deaths = 0
	_is_run_first_wave = true
	_last_wave_was_boss = false
	_draft_extra_heal = 0.0
	var era_start_bio: float = 10.0 if chosen_era == 0 else floorf(45.0 * pow(1.85, float(chosen_era)))
	biomass = era_start_bio + GameState.get_starting_biomass()
	run_bio_drop_bonus = 0.0
	drafts_purchased = 0
	_last_draft_paid_cost = 0.0
	_auto_draft_tick = 0.0
	atk_upgrade_lvl = 0
	hp_upgrade_lvl = 0
	rerolls_left = GameState.get_starting_rerolls()
	relics.clear()
	squad.clear()
	pending_bind.clear()
	hotbar_slots.clear()
	for _s in range(6):
		hotbar_slots.append({"unit_uid": -1, "power_id": ""})

	# Starter squad: begins with Club Neanderthal (plus Founding Warband bonus units!)
	if chosen_era == 0:
		squad.append(CombatUnit.create_from_def(GameDatabase.PLAYER_UNITS["neanderthal_club"], 0))
	else:
		var front_def: Dictionary = GameDatabase.get_evolution_target("front", chosen_era)
		var mid_def: Dictionary = GameDatabase.get_evolution_target("mid", chosen_era)
		var u1: CombatUnit = CombatUnit.create_from_def(front_def, 0)
		u1.evolution_tier = chosen_era
		if not u1.traits.has("primal"):
			u1.traits.append("primal")
		var u2: CombatUnit = CombatUnit.create_from_def(mid_def, 0)
		u2.evolution_tier = maxi(0, chosen_era - 1)
		squad.append(u1)
		squad.append(u2)

	var extra_starters: int = GameState.get_starting_bonus_units()
	var raw_era_pool: Array[Dictionary] = GameDatabase.get_units_for_era(chosen_era)
	var era_units_pool: Array[Dictionary] = []
	for eu in raw_era_pool:
		if GameState.is_unit_unlocked(eu):
			era_units_pool.append(eu)
	for idx_s in range(extra_starters):
		if squad.size() < _get_max_squad_size() and not era_units_pool.is_empty():
			var extra_def: Dictionary = era_units_pool[(idx_s + 1) % era_units_pool.size()]
			var extra_u: CombatUnit = CombatUnit.create_from_def(extra_def, 0)
			extra_u.evolution_tier = chosen_era
			squad.append(extra_u)

	# Grant free starter relics from Genetic Memory (era-appropriate only!)
	var free_relics: int = GameState.get_starting_free_relics()
	var era_relic_pool: Array[Dictionary] = []
	for r in GameDatabase.RELICS:
		if int(r.get("min_era", 0)) <= current_era:
			era_relic_pool.append(r)
	if not era_relic_pool.is_empty():
		for _i in range(free_relics):
			var r: Dictionary = era_relic_pool[randi() % era_relic_pool.size()]
			var rid: String = String(r["id"])
			relics[rid] = int(relics.get(rid, 0)) + 1

	draft_open = false
	collapse_open = false
	archive_open = false
	archive_post_run = false
	armory_open = false
	draft_overlay.visible = false
	collapse_overlay.visible = false
	archive_overlay.visible = false
	if armory_overlay != null:
		armory_overlay.visible = false
	arena.is_paused = false
	_assign_squad_slots()
	if not squad.is_empty():
		selected_unit_uid = squad[0].uid
		arena.selected_unit = squad[0]
		for u in squad:
			_auto_bind_unit_powers(u)
	_launch_current_wave()


func _assign_squad_slots() -> void:
	for i in range(squad.size()):
		squad[i].squad_slot = i


func _launch_current_wave() -> void:
	var wave_era: int = GameDatabase.get_era_for_wave(current_wave)
	current_era = mini(wave_era, GameState.get_max_researched_era())
	_apply_era_ui_theme(current_era)
	var do_full_heal: bool = _is_run_first_wave
	var respite_heal: float = (0.45 if _last_wave_was_boss else 0.18) + GameState.get_meta_respite_heal_bonus() + _draft_extra_heal
	_is_run_first_wave = false
	_last_wave_was_boss = false
	_draft_extra_heal = 0.0
	arena.setup_wave(current_wave, current_era, squad, relics, _get_run_atk_mult(), _get_run_hp_mult(), do_full_heal, respite_heal)
	if lbl_collapse_quip != null:
		lbl_collapse_quip.text = GameDatabase.FLAVOR_QUIPS_COLLAPSE[randi() % GameDatabase.FLAVOR_QUIPS_COLLAPSE.size()]
	_refresh_all_ui()


func _on_enemy_killed(biomass_drop: float, _was_boss: bool) -> void:
	biomass += floorf(biomass_drop * GameState.get_biomass_drop_multiplier() * (1.0 + run_bio_drop_bonus))
	_refresh_hud_numbers()


func _on_ally_died(_unit: CombatUnit) -> void:
	run_ally_deaths += 1
	GameState.record_ally_death()
	_refresh_hud_numbers()


func _on_wave_cleared(cleared_wave: int, was_boss: bool) -> void:
	if cleared_wave > GameState.best_wave:
		GameState.best_wave = cleared_wave
	if was_boss:
		GameState.record_boss_defeated(current_era)
	_last_wave_was_boss = was_boss
	var prev_e: int = current_era
	current_wave = cleared_wave + 1
	current_era = mini(GameDatabase.get_era_for_wave(current_wave), GameState.get_max_researched_era())

	# EPOCH ASCENSION SURGE when crossing from one Age into the next!
	var ascended_msg: String = ""
	if current_era > prev_e:
		ascended_msg = _trigger_epoch_ascension(current_era)
	# Drafts are purchased on-demand with Biomass via the Command Deck — no free pop-ups!
	_launch_current_wave()
	if not ascended_msg.is_empty():
		arena.trigger_epoch_ascension_fx(ascended_msg)


func _trigger_epoch_ascension(new_era: int) -> String:
	# 1. Free Cross-Era Evolution for your lowest-era warrior so your squad visibly enters the new Age!
	var target: CombatUnit = null
	for u in squad:
		if u.era < new_era and (target == null or u.era < target.era):
			target = u
	var evo_note: String = "WARBAND ASCENDED!"
	if target != null:
		var old_name: String = target.unit_name
		var old_powers: Array[String] = target.power_ids.duplicate()
		var new_def: Dictionary = GameDatabase.get_evolution_target(target.role, new_era)
		target.evolve_into(new_def)
		for slot in hotbar_slots:
			if int(slot["unit_uid"]) == target.uid:
				var old_idx: int = old_powers.find(String(slot["power_id"]))
				if old_idx >= 0 and old_idx < target.power_ids.size():
					slot["power_id"] = target.power_ids[old_idx]
				elif not target.power_ids.is_empty():
					slot["power_id"] = target.power_ids[0]
		evo_note = "EPOCH ASCENSION! %s → %s!" % [old_name, target.unit_name]
	# 2. Grant celebratory Era Craft Materials & Gold bounty so you can immediately Forge new-Era gear!
	var mat_def: Dictionary = GameDatabase.get_material_for_era(new_era)
	GameState.add_material(String(mat_def["id"]), 2)
	var era_gold: float = floorf(30.0 * pow(2.0, float(new_era)))
	GameState.add_gold(era_gold)
	_draft_extra_heal = 1.0
	return "%s (+2 %s, +%sG)" % [evo_note, String(mat_def["name"]), FormatUtil.format_num(era_gold)]


func _on_squad_wiped(failed_wave: int) -> void:
	_trigger_timeline_collapse(failed_wave, true)


func _trigger_timeline_collapse(reached_wave: int, was_combat_wipe: bool = false) -> void:
	if collapse_open:
		return
	draft_open = false
	draft_overlay.visible = false
	collapse_overlay.visible = false
	arena.battle_active = false
	var salvage_bonus: float = 0.35 * float(relics.get("chrono_salvage", 0)) + 0.28 * float(relics.get("bone_totem", 0))
	var prev_best: int = GameState.best_wave
	var run_res: Dictionary = GameState.record_run_end(reached_wave, current_era, run_duration, salvage_bonus, was_combat_wipe)
	var earned: float = float(run_res["chronons"])

	collapse_open = true
	archive_post_run = true
	collapse_timer_held = false
	auto_restart_timer = GameState.popup_auto_delay

	var era_short: String = String(GameDatabase.get_era(current_era)["short_name"])
	var record_line: String = "  ★ NEW RECORD!" if reached_wave > prev_best else ""
	var adapt_tot: int = int(roundf(float(run_res["era_adapt_total"]) * 100.0))
	var adapt_gain: float = float(run_res["era_adapt_gain"]) * 100.0

	if lbl_archive_summary != null and archive_summary_panel != null:
		if was_combat_wipe:
			archive_summary_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.20, 0.11, 0.06, 0.96), Color(1.0, 0.62, 0.24), 2, 8))
			lbl_archive_summary.add_theme_color_override("font_color", Color(1.0, 0.86, 0.56))
			lbl_archive_summary.text = "OVERWHELMED AT WAVE %d (%s)%s  •  GEN %d → %d  •  +%s Chronons (+30%% Last-Stand!)  •  %s Adaptation: +%d%% (+%.1f%%)" % [
				reached_wave,
				era_short,
				record_line,
				int(run_res["prev_gen"]),
				int(run_res["new_gen"]),
				FormatUtil.format_num(earned),
				era_short,
				adapt_tot,
				adapt_gain,
			]
		else:
			archive_summary_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.14, 0.22, 0.96), Color(0.38, 0.84, 1.0), 2, 8))
			lbl_archive_summary.add_theme_color_override("font_color", Color(0.76, 0.94, 1.0))
			lbl_archive_summary.text = "TIMELINE COLLAPSED AT WAVE %d (%s)%s  •  +%s Chronons Harvested  •  Spend Chronons below or Begin Next Timeline!" % [
				reached_wave,
				era_short,
				record_line,
				FormatUtil.format_num(earned),
			]

	# Go straight into the Skill Tree after the enemies finish laughing so you can upgrade or restart!
	_open_archive()
	_refresh_all_ui()


# ==============================================================================
# ROGUELIKE 4-CARD DRAFT SYSTEM (ZERO DUPLICATES + REROLL)
# ==============================================================================

func _get_draft_reroll_cost() -> float:
	if draft_rerolls_used == 0:
		return 0.0
	return floorf(20.0 * pow(1.35, float(current_wave - 1)) * float(draft_rerolls_used))


func _open_draft_modal(is_boss_reward: bool) -> void:
	draft_open = true
	draft_is_boss = is_boss_reward
	draft_rerolls_used = 0
	draft_timer_held = false
	draft_overlay.visible = true
	auto_draft_timer = GameState.popup_auto_delay
	if btn_draft_hold != null:
		btn_draft_hold.visible = GameState.has_auto_draft() and GameState.auto_draft_enabled
		btn_draft_hold.text = "[H] Hold Timer"
	if lbl_draft_quip != null:
		lbl_draft_quip.text = GameDatabase.FLAVOR_QUIPS_DRAFT[randi() % GameDatabase.FLAVOR_QUIPS_DRAFT.size()]
	_populate_draft_cards()
	if lbl_collapse_quip != null:
		lbl_collapse_quip.text = GameDatabase.FLAVOR_QUIPS_COLLAPSE[randi() % GameDatabase.FLAVOR_QUIPS_COLLAPSE.size()]
	_refresh_all_ui()


func _toggle_draft_hold() -> void:
	if not draft_open:
		return
	draft_timer_held = not draft_timer_held
	if btn_draft_hold != null:
		btn_draft_hold.text = "[H] Resume Timer" if draft_timer_held else "[H] Hold Timer"


func _toggle_collapse_hold() -> void:
	if not collapse_open:
		return
	collapse_timer_held = not collapse_timer_held
	if btn_collapse_hold != null:
		btn_collapse_hold.text = "Resume Auto-Restart" if collapse_timer_held else "Hold Auto-Restart"
	if btn_archive_hold != null:
		btn_archive_hold.text = "[H] Resume Auto-Loop" if collapse_timer_held else "[H] Hold Auto-Loop"


func _on_buy_draft() -> void:
	if draft_open or collapse_open or archive_open or armory_open or pause_open or not arena.battle_active:
		return
	var cost: float = _get_buy_draft_cost()
	if biomass < cost:
		return
	biomass -= cost
	_last_draft_paid_cost = cost
	drafts_purchased += 1
	arena.is_paused = true
	AudioManager.play_sfx("heal", -8.5, 0.04, 0.06)
	_open_draft_modal(false)


func _populate_draft_cards() -> void:
	current_draft_cards = _generate_draft_cards(draft_is_boss)
	var cnt: int = current_draft_cards.size()
	if draft_panel != null:
		var target_w: float = clampf(float(cnt) * 215.0 + 90.0, 760.0, 1120.0)
		draft_panel.custom_minimum_size = Vector2(target_w, 435)

	for child in draft_cards_box.get_children():
		child.queue_free()

	lbl_draft_subtitle.text = "Draft #%d Purchased (%s Bio)  •  Claim 1 of %d choices (keys 1–%d, or [S] Refund 50%%):" % [
		drafts_purchased,
		FormatUtil.format_num(_last_draft_paid_cost),
		cnt,
		cnt,
	]

	for i in range(cnt):
		var card: Dictionary = current_draft_cards[i]
		draft_cards_box.add_child(_create_draft_card_widget(card, i + 1))

	_refresh_reroll_button()


func _on_draft_skip() -> void:
	if not draft_open:
		return
	AudioManager.play_sfx("ui_click", -9.0, 0.04, 0.05)
	var refund: float = floorf(_last_draft_paid_cost * 0.50)
	biomass += refund
	drafts_purchased = maxi(0, drafts_purchased - 1)
	_last_draft_paid_cost = 0.0
	draft_open = false
	draft_overlay.visible = false
	arena.is_paused = false
	_refresh_all_ui()


func _refresh_reroll_button() -> void:
	if btn_draft_skip != null:
		var refund: float = floorf(_last_draft_paid_cost * 0.50)
		btn_draft_skip.text = "[S] Refund 50%% (+%s Bio)" % FormatUtil.format_num(refund)
	if btn_draft_reroll == null:
		return
	if rerolls_left > 0:
		btn_draft_reroll.text = "[R] Reroll Choices (%d left)" % rerolls_left
		btn_draft_reroll.disabled = false
	else:
		btn_draft_reroll.text = "[R] No Rerolls (0 left)"
		btn_draft_reroll.tooltip_text = "Level 'Temporal Luck' in the Skill Tree or draft 'Fatespinner's Cache' for Rerolls."
		btn_draft_reroll.disabled = true


func _on_draft_reroll() -> void:
	if not draft_open or rerolls_left <= 0:
		return
	rerolls_left -= 1
	draft_rerolls_used += 1
	auto_draft_timer = GameState.popup_auto_delay
	AudioManager.play_sfx("ui_click", -9.0, 0.04, 0.08)
	if lbl_draft_quip != null:
		lbl_draft_quip.text = GameDatabase.FLAVOR_QUIPS_DRAFT[randi() % GameDatabase.FLAVOR_QUIPS_DRAFT.size()]
	_populate_draft_cards()
	_refresh_hud_numbers()


func _generate_draft_cards(is_boss_reward: bool) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	var used_keys: Dictionary = {}
	var used_relic_ids: Array[String] = []
	var used_evolve_uids: Array[int] = []
	var used_recruit_ids: Array[String] = []
	var used_mutation_ids: Array[String] = []

	var has_room: bool = squad.size() < _get_max_squad_size()
	var evolvable: Array[CombatUnit] = []
	for u in squad:
		if u.era < current_era or u.def_id == "neanderthal_club" or is_boss_reward:
			evolvable.append(u)

	# Build a varied 3-card pool so every draft feels fresh & unpredictable
	var slot_types: Array[String] = []
	if has_room:
		slot_types.append("recruit")
	elif not evolvable.is_empty():
		slot_types.append("evolve")
	else:
		slot_types.append("evolve" if randf() < 0.65 else "relic")

	# Slot 2: dynamic mix across Evolution, Relic, Mutation, or 2nd Recruit
	var r2: float = randf()
	if not evolvable.is_empty() and r2 < 0.50:
		slot_types.append("evolve")
	elif r2 < 0.72:
		slot_types.append("relic")
	elif r2 < 0.90:
		slot_types.append("mutation")
	elif has_room:
		slot_types.append("recruit")
	else:
		slot_types.append("relic")

	# Slot 3: Relic or Tactical Boost (favoring variety)
	slot_types.append("mutation" if (slot_types.has("relic") and randf() < 0.50) else "relic")

	for stype in slot_types:
		var cand: Dictionary = {}
		if stype == "recruit":
			cand = _make_recruit_card(used_recruit_ids)
		elif stype == "evolve":
			cand = _make_evolve_or_promote_card(evolvable, used_evolve_uids)
		elif stype == "mutation":
			cand = _make_mutation_card(used_mutation_ids)
		else:
			cand = _make_relic_card(used_relic_ids)

		var k: String = String(cand.get("dedup_key", ""))
		if not cand.is_empty() and not used_keys.has(k):
			used_keys[k] = true
			if stype == "recruit":
				used_recruit_ids.append(String(cand["unit_def"]["id"]))
			elif stype == "evolve":
				used_evolve_uids.append(int(cand["target_uid"]))
			elif stype == "mutation":
				used_mutation_ids.append(String(cand["mutation_id"]))
			else:
				used_relic_ids.append(String(cand["relic_id"]))
			cards.append(cand)

	# Fill cleanly up to target card count (3 base + Temporal Luck ranks, up to 5)
	var target_count: int = GameState.get_draft_card_count()
	var safety: int = 0
	while cards.size() < target_count and safety < 24:
		safety += 1
		var pick_mut: bool = (safety % 2 == 0)
		var fallback: Dictionary = _make_mutation_card(used_mutation_ids) if pick_mut else _make_relic_card(used_relic_ids)
		var fkey: String = String(fallback.get("dedup_key", ""))
		if not fallback.is_empty() and not used_keys.has(fkey):
			used_keys[fkey] = true
			if pick_mut:
				used_mutation_ids.append(String(fallback["mutation_id"]))
			else:
				used_relic_ids.append(String(fallback["relic_id"]))
			cards.append(fallback)

	return cards


func _make_recruit_card(exclude_unit_ids: Array[String]) -> Dictionary:
	var raw_pool: Array[Dictionary] = GameDatabase.get_units_for_era(current_era)
	if current_era > 0:
		raw_pool.append_array(GameDatabase.get_units_for_era(current_era - 1))
	var pool: Array[Dictionary] = []
	for u in raw_pool:
		if not exclude_unit_ids.has(String(u["id"])) and GameState.is_unit_unlocked(u):
			pool.append(u)
			# Give unlocked Rogue & Mage classes slightly boosted appearance odds so unlocking them feels great!
			if String(u.get("role", "")) in ["rogue", "mage"]:
				pool.append(u)
	if pool.is_empty():
		return {}
	var udef: Dictionary = pool[randi() % pool.size()]
	var uid_str: String = String(udef["id"])
	var style: String = GameDatabase.get_combat_style(String(udef.get("projectile", "melee")))
	var role_lbl: String = GameDatabase.get_role_label(String(udef.get("role", "front")))
	return {
		"kind": "recruit",
		"dedup_key": "recruit:" + uid_str,
		"title": "Recruit: " + String(udef["name"]),
		"badge": "RECRUIT • %s • %s" % [style, role_lbl],
		"color": udef["color"],
		"traits": udef["traits"],
		"desc": "[%s • %s] %s\nHP: %s  |  ATK: %s" % [style, role_lbl, String(udef["desc"]), FormatUtil.format_num(float(udef["hp"])), FormatUtil.format_num(float(udef["atk"]))],
		"unit_def": udef,
	}


func _make_evolve_or_promote_card(evolvable: Array[CombatUnit], exclude_uids: Array[int]) -> Dictionary:
	var candidates: Array[CombatUnit] = []
	for u in evolvable:
		if not exclude_uids.has(u.uid):
			candidates.append(u)
	if candidates.is_empty():
		for u in squad:
			if not exclude_uids.has(u.uid):
				candidates.append(u)
	if candidates.is_empty():
		return {}
	var target: CombatUnit = candidates[randi() % candidates.size()]
	var new_def: Dictionary
	if target.def_id == "neanderthal_club" and current_era == 0:
		# Club Neanderthal is the bottom of the ladder -> evolves forward into Bone-Spear Hunter!
		new_def = GameDatabase.PLAYER_UNITS["bone_hunter"]
	elif target.era < current_era:
		# Cross-Era Evolution strictly forward into current_era
		new_def = GameDatabase.get_evolution_target(target.role, current_era)
	else:
		# Already at top form for current era -> Promote in-place (never sideways or backwards!)
		new_def = GameDatabase.PLAYER_UNITS.get(target.def_id, GameDatabase.get_evolution_target(target.role, current_era))
	var combined_traits: Array[String] = []
	for t in new_def["traits"]:
		if not combined_traits.has(String(t)):
			combined_traits.append(String(t))
	for old_t in target.traits:
		if not combined_traits.has(old_t) and combined_traits.size() < 3:
			combined_traits.append(old_t)

	var is_same: bool = (String(new_def["id"]) == target.def_id)
	var next_rank: int = target.evolution_tier + 1
	var evo_style: String = GameDatabase.get_combat_style(String(new_def.get("projectile", "melee")))
	var evo_role: String = GameDatabase.get_role_label(String(new_def.get("role", target.role)))
	var title: String = ("Promote: %s → +%d" % [target.unit_name, next_rank]) if is_same else ("Evolve → " + String(new_def["name"]))
	var badge: String = ("PROMOTE • %s • %s" % [evo_style, evo_role]) if is_same else ("EVOLVE • %s • %s" % [evo_style, evo_role])
	var card_col: Color = Color(0.38, 0.90, 1.0) if is_same else Color(0.98, 0.78, 0.24)
	var desc: String
	if is_same:
		desc = "[%s • %s] Promote %s to Rank +%d!\nPermanently boosts Base HP & ATK by +25%% for this timeline." % [
			evo_style,
			evo_role,
			target.get_display_title(),
			next_rank,
		]
	else:
		desc = "[%s • %s] Evolve %s into %s!\nKeeps Ancestral Traits (%s) & gains +25%% Evolution Tier power!" % [
			evo_style,
			evo_role,
			target.get_display_title(),
			String(new_def["name"]),
			", ".join(PackedStringArray(combined_traits)).to_upper(),
		]
	return {
		"kind": "evolve",
		"dedup_key": "evolve:%d" % target.uid,
		"title": title,
		"badge": badge,
		"color": card_col,
		"traits": combined_traits,
		"desc": desc,
		"target_uid": target.uid,
		"new_def": new_def,
	}


func _make_relic_card(exclude_ids: Array[String]) -> Dictionary:
	var pool: Array[Dictionary] = []
	var banner_stacks: int = int(relics.get("warband_banner", 0))
	for r in GameDatabase.RELICS:
		var rid_check: String = String(r["id"])
		var min_e: int = int(r.get("min_era", 0))
		if min_e <= current_era and not exclude_ids.has(rid_check):
			pool.append(r)
			# Double-weight signature relics from the current epoch so new eras feel distinct!
			if min_e == current_era and current_era > 0:
				pool.append(r)
			# Warband Banner drastically increases Expand Warband draft odds (+4x weight per stack)
			if rid_check == "expand_warband" and banner_stacks > 0:
				for _b in range(banner_stacks * 4):
					pool.append(r)
	if pool.is_empty():
		return {}
	var relic: Dictionary = pool[randi() % pool.size()]
	var rid: String = String(relic["id"])
	var owned: int = int(relics.get(rid, 0))
	var stack_txt: String = (" (Rank %d → %d)" % [owned, owned + 1]) if owned > 0 else " (NEW)"
	return {
		"kind": "relic",
		"dedup_key": "relic:" + rid,
		"title": String(relic["name"]) + stack_txt,
		"badge": "RELIC • " + String(relic["tag"]).to_upper(),
		"color": relic["color"],
		"traits": [String(relic["tag"])],
		"desc": String(relic["desc"]),
		"relic_id": rid,
	}


func _make_mutation_card(exclude_ids: Array[String]) -> Dictionary:
	var pool: Array[Dictionary] = []
	for m in GameDatabase.MUTATIONS:
		if int(m.get("min_era", 0)) <= current_era and not exclude_ids.has(String(m["id"])):
			pool.append(m)
	if pool.is_empty():
		return {}
	var mut: Dictionary = pool[randi() % pool.size()]
	var mid: String = String(mut["id"])
	return {
		"kind": "mutation",
		"dedup_key": "mutation:" + mid,
		"title": String(mut["name"]),
		"badge": "TACTICAL BOOST",
		"color": mut["color"],
		"traits": [String(mut["tag"])],
		"desc": String(mut["desc"]),
		"mutation_id": mid,
	}


func _create_draft_card_widget(card: Dictionary, hotkey: int) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	var cnt: int = current_draft_cards.size()
	var card_w: float = 166.0 if cnt >= 6 else (196.0 if cnt >= 5 else 224.0)
	panel.custom_minimum_size = Vector2(card_w, 280)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var accent: Color = card["color"]
	panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.10, 0.12, 0.18, 0.98), accent, 2, 12))

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 9)
	panel.add_child(vb)

	var badge: Label = Label.new()
	badge.text = "[%d]  %s" % [hotkey, String(card["badge"])]
	badge.add_theme_color_override("font_color", accent.lightened(0.20))
	badge.add_theme_font_size_override("font_size", 13)
	vb.add_child(badge)

	var title: Label = Label.new()
	title.text = String(card["title"])
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(0.99, 0.99, 1.0))
	vb.add_child(title)

	# Trait pills
	var t_row: HBoxContainer = HBoxContainer.new()
	t_row.add_theme_constant_override("separation", 6)
	for raw_t in card["traits"]:
		var tid: String = String(raw_t)
		var tinfo: Dictionary = GameDatabase.TRAITS.get(tid, {})
		if not tinfo.is_empty():
			var pill: Label = Label.new()
			pill.text = " %s " % String(tinfo["name"]).to_upper()
			pill.add_theme_font_size_override("font_size", 13)
			pill.add_theme_color_override("font_color", Color(0.04, 0.06, 0.10))
			var pstyle: StyleBoxFlat = _make_panel_style(tinfo["color"], tinfo["color"], 0, 5)
			pstyle.set_content_margin_all(3)
			pill.add_theme_stylebox_override("normal", pstyle)
			t_row.add_child(pill)
	vb.add_child(t_row)

	var desc: Label = Label.new()
	desc.text = String(card["desc"])
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc.add_theme_font_size_override("font_size", 14)
	desc.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
	vb.add_child(desc)

	var flv_key: String = ""
	var c_kind: String = String(card["kind"])
	if c_kind == "relic":
		flv_key = String(card.get("relic_id", ""))
	elif c_kind == "mutation":
		flv_key = String(card.get("mutation_id", ""))
	elif c_kind == "recruit":
		flv_key = String(card.get("unit_def", {}).get("id", ""))
	var flavor: Label = Label.new()
	flavor.text = GameDatabase.get_card_flavor(flv_key, c_kind)
	flavor.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	flavor.add_theme_font_size_override("font_size", 13)
	flavor.add_theme_color_override("font_color", Color(0.84, 0.87, 0.94))
	vb.add_child(flavor)

	var pick_btn: Button = Button.new()
	pick_btn.text = "CLAIM [%d]" % hotkey
	pick_btn.custom_minimum_size = Vector2(0, 40)
	pick_btn.add_theme_font_size_override("font_size", 15)
	pick_btn.add_theme_stylebox_override("normal", _make_panel_style(accent.darkened(0.45), accent, 2, 8))
	pick_btn.add_theme_stylebox_override("hover", _make_panel_style(accent.darkened(0.25), accent.lightened(0.2), 2, 8))
	pick_btn.pressed.connect(_pick_draft_card.bind(card))
	vb.add_child(pick_btn)

	return panel


func _pick_draft_card(card: Dictionary) -> void:
	if not draft_open:
		return
	_last_draft_paid_cost = 0.0
	var kind: String = String(card["kind"])
	AudioManager.play_sfx("ui_click", -9.0, 0.04, 0.06)
	if kind == "recruit":
		var u: CombatUnit = CombatUnit.create_from_def(card["unit_def"], 0)
		squad.append(u)
		_assign_squad_slots()
		_auto_bind_unit_powers(u)
		selected_unit_uid = u.uid
		arena.selected_unit = u
		arena.deploy_mid_wave_unit(u)
	elif kind == "evolve":
		var uid: int = int(card["target_uid"])
		for u in squad:
			if u.uid == uid:
				var old_powers: Array[String] = u.power_ids.duplicate()
				u.evolve_into(card["new_def"])
				# Keep hotbar slots bound to this evolved unit mapped to its new era powers
				for slot in hotbar_slots:
					if int(slot["unit_uid"]) == u.uid:
						var old_idx: int = old_powers.find(String(slot["power_id"]))
						if old_idx >= 0 and old_idx < u.power_ids.size():
							slot["power_id"] = u.power_ids[old_idx]
						elif not u.power_ids.is_empty():
							slot["power_id"] = u.power_ids[0]
				break
	elif kind == "relic":
		var rid: String = String(card["relic_id"])
		relics[rid] = int(relics.get(rid, 0)) + 1
	elif kind == "mutation":
		var mid: String = String(card["mutation_id"])
		match mid:
			"bio_cache":
				run_bio_drop_bonus += 0.25
			"arms_drill":
				atk_upgrade_lvl += 2
			"armor_drill":
				hp_upgrade_lvl += 2
			"chrono_rift":
				var instant_chr: float = maxf(3.0, floorf(float(current_wave) * 1.4 * GameState.get_chronon_multiplier()))
				GameState.chronons += instant_chr
				GameState.total_chronons_earned += instant_chr
				GameState.save_game()
				atk_upgrade_lvl += 1
			"field_surge":
				atk_upgrade_lvl += 1
				hp_upgrade_lvl += 1
				_draft_extra_heal += 0.50
			"reroll_cache":
				rerolls_left += 2
				run_bio_drop_bonus += 0.15
			"battle_trance":
				atk_upgrade_lvl += 1
				rerolls_left += 1
			"war_paint":
				atk_upgrade_lvl += 2
				_draft_extra_heal += 0.30
			"totem_blessing":
				hp_upgrade_lvl += 2
				_draft_extra_heal += 0.30
			"elders_wisdom":
				var lore_chr: float = maxf(4.0, floorf(float(current_wave) * 1.5 * GameState.get_chronon_multiplier()))
				GameState.chronons += lore_chr
				GameState.total_chronons_earned += lore_chr
				GameState.save_game()
				rerolls_left += 1
			"ambush_tactics":
				run_bio_drop_bonus += 0.20
				for u_cd in squad:
					for pid_cd in u_cd.power_cooldowns.keys():
						u_cd.power_cooldowns[pid_cd] = 0.0
			"blood_oath":
				atk_upgrade_lvl += 2
				GameState.total_unit_deaths += 3
				GameState.save_game()
			"medic_poultice":
				hp_upgrade_lvl += 1
				_draft_extra_heal += 1.0
				for u_rev in squad:
					u_rev.alive = true
					u_rev.hp = u_rev.max_hp
			"chrono_catalyst":
				var cat_chr: float = maxf(6.0, floorf(float(current_wave) * 1.8 * GameState.get_chronon_multiplier()))
				GameState.chronons += cat_chr
				GameState.total_chronons_earned += cat_chr
				GameState.save_game()
				rerolls_left += 1
				atk_upgrade_lvl += 1

	draft_open = false
	draft_overlay.visible = false
	arena.is_paused = false
	arena.apply_live_stat_refresh(_get_run_atk_mult(), _get_run_hp_mult())
	if _draft_extra_heal > 0.0:
		arena.heal_squad_now(_draft_extra_heal)
		_draft_extra_heal = 0.0
	_refresh_all_ui()


func _choose_auto_draft_card(cards: Array[Dictionary]) -> Dictionary:
	var prio: String = GameState.draft_priority
	var best_card: Dictionary = {}
	var best_score: float = -999.0
	for c in cards:
		var score: float = 0.0
		var kind: String = String(c["kind"])
		if kind == "recruit" and squad.size() < _get_max_squad_size():
			score += 18.0
		elif kind == "evolve":
			score += 22.0
		elif kind == "relic":
			score += 15.0

		if prio == "relic" and kind == "relic":
			score += 35.0
		elif prio != "balanced" and prio != "relic":
			for t in c["traits"]:
				if String(t) == prio:
					score += 32.0
		score += randf() * 2.0
		if score > best_score:
			best_score = score
			best_card = c
	return best_card


# ==============================================================================
# IN-RUN BIOMASS UPGRADES & BUTTON HANDLERS
# ==============================================================================

func _on_buy_atk() -> void:
	var cost: float = _get_atk_upgrade_cost()
	if biomass < cost:
		return
	biomass -= cost
	atk_upgrade_lvl += 1
	arena.apply_live_stat_refresh(_get_run_atk_mult(), _get_run_hp_mult())
	if lbl_collapse_quip != null:
		lbl_collapse_quip.text = GameDatabase.FLAVOR_QUIPS_COLLAPSE[randi() % GameDatabase.FLAVOR_QUIPS_COLLAPSE.size()]
	_refresh_all_ui()


func _on_buy_hp() -> void:
	var cost: float = _get_hp_upgrade_cost()
	if biomass < cost:
		return
	biomass -= cost
	hp_upgrade_lvl += 1
	arena.apply_live_stat_refresh(_get_run_atk_mult(), _get_run_hp_mult())
	if lbl_collapse_quip != null:
		lbl_collapse_quip.text = GameDatabase.FLAVOR_QUIPS_COLLAPSE[randi() % GameDatabase.FLAVOR_QUIPS_COLLAPSE.size()]
	_refresh_all_ui()


func _on_buy_rally() -> void:
	var cost: float = _get_rally_cost()
	if biomass < cost or not arena.battle_active:
		return
	biomass -= cost
	arena.heal_squad_now(0.45)
	if lbl_collapse_quip != null:
		lbl_collapse_quip.text = GameDatabase.FLAVOR_QUIPS_COLLAPSE[randi() % GameDatabase.FLAVOR_QUIPS_COLLAPSE.size()]
	_refresh_all_ui()


func _try_auto_buy_biomass() -> void:
	var atk_cost: float = _get_atk_upgrade_cost()
	var hp_cost: float = _get_hp_upgrade_cost()
	# When Auto-Draft is enabled, keep a Biomass reserve so Auto-Draft can buy upcoming Drafts
	var reserve: float = _get_buy_draft_cost() * 1.05 if GameState.auto_draft_enabled else 0.0
	if atk_cost <= hp_cost and biomass >= atk_cost + reserve:
		_on_buy_atk()
	elif biomass >= hp_cost + reserve:
		_on_buy_hp()


func _toggle_pause() -> void:
	if draft_open or collapse_open or archive_open or armory_open:
		return
	pause_open = not pause_open
	arena.is_paused = pause_open
	if pause_overlay != null:
		pause_overlay.visible = pause_open
	if pause_open and lbl_pause_quip != null:
		lbl_pause_quip.text = GameDatabase.FLAVOR_QUIPS_ARCHIVE[randi() % GameDatabase.FLAVOR_QUIPS_ARCHIVE.size()]
	_refresh_hud_numbers()


func _open_armory() -> void:
	if draft_open:
		return
	pause_open = false
	if pause_overlay != null:
		pause_overlay.visible = false
	if archive_post_run:
		collapse_timer_held = true
	armory_open = true
	arena.is_paused = true
	var init_slot: int = 0
	var sel_u: CombatUnit = _find_squad_unit(selected_unit_uid)
	if sel_u != null and sel_u.squad_slot >= 0:
		init_slot = sel_u.squad_slot
	if armory_overlay != null:
		armory_overlay.open_armory(squad, current_era, init_slot)
	_refresh_hud_numbers()


func _close_armory() -> void:
	armory_open = false
	if armory_overlay != null and armory_overlay.visible:
		armory_overlay.visible = false
	if not draft_open and not collapse_open and not archive_open and not pause_open:
		arena.is_paused = false
	arena.apply_live_stat_refresh(_get_run_atk_mult(), _get_run_hp_mult())
	arena.queue_redraw()
	_refresh_all_ui()


func _on_armory_changed() -> void:
	if armory_open and armory_overlay != null:
		armory_overlay.refresh_all()
	_refresh_hud_numbers()


func _open_archive() -> void:
	pause_open = false
	if pause_overlay != null:
		pause_overlay.visible = false
	archive_open = true
	_confirm_reset = false
	archive_overlay.visible = true
	arena.is_paused = true
	if lbl_archive_quip != null:
		lbl_archive_quip.text = GameDatabase.FLAVOR_QUIPS_ARCHIVE[randi() % GameDatabase.FLAVOR_QUIPS_ARCHIVE.size()]
	_rebuild_archive_ui()


func _close_archive() -> void:
	archive_open = false
	archive_overlay.visible = false
	if not draft_open and not collapse_open:
		arena.is_paused = false
	if lbl_collapse_quip != null:
		lbl_collapse_quip.text = GameDatabase.FLAVOR_QUIPS_COLLAPSE[randi() % GameDatabase.FLAVOR_QUIPS_COLLAPSE.size()]
	_refresh_all_ui()


func _show_offline_banner() -> void:
	offline_overlay.visible = true
	var mins: int = int(GameState.offline_seconds / 60)
	lbl_offline_body.text = "While you were away (%d min), your autonomous timelines harvested:\n\n+%s Chronons!" % [
		mins,
		FormatUtil.format_num(GameState.offline_chronons_earned),
	]
	GameState.offline_chronons_earned = 0.0
	GameState.offline_seconds = 0


# ==============================================================================
# UI CONSTRUCTION
# ==============================================================================

func _make_panel_style(bg: Color, border: Color, border_w: int = 1, radius: int = 8) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(10)
	return sb


func _apply_era_ui_theme(era_idx: int) -> void:
	var idx: int = clampi(era_idx, 0, ERA_UI_THEMES.size() - 1)
	if era_shader_mat != null:
		era_shader_mat.set_shader_parameter("era_index", idx)
	if _applied_theme_era == idx:
		return
	_applied_theme_era = idx
	var th: Dictionary = ERA_UI_THEMES[idx]
	var bg_col: Color = th["bg"]
	var panel_col: Color = th["panel"]
	var border_col: Color = th["border"]
	var accent_col: Color = th["accent"]
	var rad: int = int(th["radius"])
	var bw: int = int(th["border_w"])

	if root_bg != null:
		root_bg.color = bg_col
	if top_panel != null:
		top_panel.add_theme_stylebox_override("panel", _make_panel_style(panel_col, border_col, bw, 0))
	if arena_frame != null:
		var af_style: StyleBoxFlat = _make_panel_style(Color(0.02, 0.03, 0.06), border_col, bw, rad)
		af_style.set_content_margin_all(2)
		arena_frame.add_theme_stylebox_override("panel", af_style)
	if squad_panel != null:
		squad_panel.add_theme_stylebox_override("panel", _make_panel_style(panel_col, border_col.darkened(0.2), 1, rad))
	if cmd_panel != null:
		cmd_panel.add_theme_stylebox_override("panel", _make_panel_style(panel_col, border_col.darkened(0.2), 1, rad))
	if auto_panel != null:
		auto_panel.add_theme_stylebox_override("panel", _make_panel_style(panel_col, border_col.darkened(0.2), 1, rad))
	if btn_skill != null:
		btn_skill.add_theme_stylebox_override("normal", _make_panel_style(border_col.darkened(0.55), accent_col, 2, rad))
		btn_skill.add_theme_stylebox_override("hover", _make_panel_style(border_col.darkened(0.35), accent_col.lightened(0.2), 2, rad))
		btn_skill.add_theme_stylebox_override("disabled", _make_panel_style(panel_col.darkened(0.15), border_col.darkened(0.55), 1, rad))


func _build_ui() -> void:
	root_bg = ColorRect.new()
	root_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_bg.color = Color(0.05, 0.06, 0.10)
	add_child(root_bg)

	var main_vbox: VBoxContainer = VBoxContainer.new()
	main_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	main_vbox.add_theme_constant_override("separation", 6)
	add_child(main_vbox)

	# --- 1. TOP HUD BAR (COMPACT & RESPONSIVE — NEVER OVERFLOWS SCREEN WIDTH) ---
	top_panel = PanelContainer.new()
	top_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.10, 0.16), Color(0.20, 0.26, 0.40), 1, 0))
	main_vbox.add_child(top_panel)

	var top_hb: HBoxContainer = HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 6)
	top_panel.add_child(top_hb)

	lbl_era_wave = Label.new()
	lbl_era_wave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_era_wave.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lbl_era_wave.clip_text = true
	lbl_era_wave.add_theme_font_size_override("font_size", 16)
	lbl_era_wave.add_theme_color_override("font_color", Color(0.99, 0.97, 0.92))
	top_hb.add_child(lbl_era_wave)

	lbl_best = Label.new()
	lbl_best.add_theme_font_size_override("font_size", 13)
	lbl_best.add_theme_color_override("font_color", Color(0.76, 0.83, 0.94))
	top_hb.add_child(lbl_best)

	lbl_biomass = Label.new()
	lbl_biomass.add_theme_font_size_override("font_size", 14)
	lbl_biomass.add_theme_color_override("font_color", Color(0.46, 0.98, 0.60))
	top_hb.add_child(lbl_biomass)

	lbl_gold = Label.new()
	lbl_gold.add_theme_font_size_override("font_size", 14)
	lbl_gold.add_theme_color_override("font_color", Color(1.0, 0.88, 0.34))
	top_hb.add_child(lbl_gold)

	lbl_chronons = Label.new()
	lbl_chronons.add_theme_font_size_override("font_size", 14)
	lbl_chronons.add_theme_color_override("font_color", Color(0.48, 0.90, 1.0))
	top_hb.add_child(lbl_chronons)

	btn_speed = Button.new()
	btn_speed.text = "1x"
	btn_speed.custom_minimum_size = Vector2(44, 32)
	btn_speed.add_theme_font_size_override("font_size", 13)
	btn_speed.pressed.connect(func() -> void: GameState.cycle_speed())
	top_hb.add_child(btn_speed)

	btn_armory = Button.new()
	btn_armory.text = "Armory [G]"
	btn_armory.custom_minimum_size = Vector2(108, 32)
	btn_armory.clip_text = true
	btn_armory.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	btn_armory.add_theme_font_size_override("font_size", 13)
	btn_armory.pressed.connect(_open_armory)
	top_hb.add_child(btn_armory)

	btn_collapse = Button.new()
	btn_collapse.text = "Collapse"
	btn_collapse.custom_minimum_size = Vector2(102, 32)
	btn_collapse.clip_text = true
	btn_collapse.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	btn_collapse.add_theme_font_size_override("font_size", 13)
	btn_collapse.pressed.connect(func() -> void: _trigger_timeline_collapse(current_wave, false))
	top_hb.add_child(btn_collapse)

	btn_pause = Button.new()
	btn_pause.text = "Menu [P]"
	btn_pause.custom_minimum_size = Vector2(104, 32)
	btn_pause.clip_text = true
	btn_pause.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	btn_pause.add_theme_font_size_override("font_size", 13)
	btn_pause.pressed.connect(_toggle_pause)
	top_hb.add_child(btn_pause)

	# --- 2. SYNERGY TRAITS BAR ---
	var traits_margin: MarginContainer = MarginContainer.new()
	traits_margin.add_theme_constant_override("margin_left", 10)
	traits_margin.add_theme_constant_override("margin_right", 10)
	main_vbox.add_child(traits_margin)

	traits_bar = HBoxContainer.new()
	traits_bar.add_theme_constant_override("separation", 8)
	traits_margin.add_child(traits_bar)

	# --- 3. BATTLE ARENA VIEWPORT ---
	arena_frame = PanelContainer.new()
	arena_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	arena_frame.add_theme_stylebox_override("panel", _make_panel_style(Color(0.03, 0.04, 0.08), Color(0.24, 0.30, 0.44), 2, 6))
	var arena_margin: MarginContainer = MarginContainer.new()
	arena_margin.add_theme_constant_override("margin_left", 8)
	arena_margin.add_theme_constant_override("margin_right", 8)
	arena_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	arena_margin.custom_minimum_size = Vector2(0, 280)
	arena_margin.add_child(arena_frame)
	main_vbox.add_child(arena_margin)

	arena = BattleArena.new()
	arena.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arena.size_flags_vertical = Control.SIZE_EXPAND_FILL
	arena.wave_cleared.connect(_on_wave_cleared)
	arena.squad_wiped.connect(_on_squad_wiped)
	arena.enemy_killed.connect(_on_enemy_killed)
	arena.loot_dropped.connect(func(_g: float) -> void: _refresh_hud_numbers())
	arena.ally_died.connect(_on_ally_died)
	arena.skill_state_changed.connect(_on_skill_state_changed)
	arena.unit_clicked.connect(_on_arena_unit_clicked)
	arena.powers_changed.connect(_refresh_hotbar_and_selected_powers)
	arena_frame.add_child(arena)

	# Era Atmosphere Post-Process Shader Layer over BattleArena
	shader_overlay = ColorRect.new()
	shader_overlay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shader_overlay.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shader_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shader_overlay.color = Color(1, 1, 1, 1)
	if ResourceLoader.exists("res://shaders/era_atmosphere.gdshader"):
		var sh: Variant = load("res://shaders/era_atmosphere.gdshader")
		if sh is Shader:
			era_shader_mat = ShaderMaterial.new()
			era_shader_mat.shader = sh
			era_shader_mat.set_shader_parameter("era_index", 0)
			era_shader_mat.set_shader_parameter("intensity", 0.85)
			shader_overlay.material = era_shader_mat
		else:
			shader_overlay.visible = false
	else:
		shader_overlay.visible = false
	arena_frame.add_child(shader_overlay)

	# --- 3B. KEYBINDABLE 1-6 UNIT POWER HOTBAR ---
	var hotbar_margin: MarginContainer = MarginContainer.new()
	hotbar_margin.add_theme_constant_override("margin_left", 8)
	hotbar_margin.add_theme_constant_override("margin_right", 8)
	main_vbox.add_child(hotbar_margin)

	var hotbar_vb: VBoxContainer = VBoxContainer.new()
	hotbar_vb.add_theme_constant_override("separation", 2)
	hotbar_margin.add_child(hotbar_vb)

	lbl_bind_hint = Label.new()
	lbl_bind_hint.visible = false
	lbl_bind_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_bind_hint.add_theme_font_size_override("font_size", 14)
	lbl_bind_hint.add_theme_color_override("font_color", Color(1.0, 0.92, 0.38))
	hotbar_vb.add_child(lbl_bind_hint)

	hotbar_box = HBoxContainer.new()
	hotbar_box.add_theme_constant_override("separation", 6)
	hotbar_vb.add_child(hotbar_box)
	hotbar_buttons.clear()
	for slot_i in range(6):
		var hb_btn: Button = Button.new()
		hb_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb_btn.custom_minimum_size = Vector2(0, 35)
		hb_btn.clip_text = true
		hb_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		hb_btn.add_theme_font_size_override("font_size", 13)
		hb_btn.pressed.connect(_on_hotbar_slot_activated.bind(slot_i))
		hotbar_box.add_child(hb_btn)
		hotbar_buttons.append(hb_btn)

	# --- 4. BOTTOM COMMAND DECK (COMPACT 3 COLUMNS — STEAM DECK READABLE, NEVER GROWS OVER ARENA) ---
	deck_margin = MarginContainer.new()
	deck_margin.add_theme_constant_override("margin_left", 8)
	deck_margin.add_theme_constant_override("margin_right", 8)
	deck_margin.add_theme_constant_override("margin_bottom", 6)
	deck_margin.custom_minimum_size = Vector2(0, 202)
	deck_margin.size_flags_vertical = Control.SIZE_SHRINK_END
	main_vbox.add_child(deck_margin)

	var deck_hb: HBoxContainer = HBoxContainer.new()
	deck_hb.add_theme_constant_override("separation", 8)
	deck_hb.custom_minimum_size = Vector2(0, 196)
	deck_margin.add_child(deck_hb)

	# Col 1: Tabbed Squad Roster & Relics (Zero visible scrollbars!)
	squad_panel = PanelContainer.new()
	squad_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	squad_panel.size_flags_stretch_ratio = 1.28
	squad_panel.custom_minimum_size = Vector2(0, 196)
	squad_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.10, 0.15), Color(0.20, 0.25, 0.38), 1, 8))
	deck_hb.add_child(squad_panel)

	var squad_vb: VBoxContainer = VBoxContainer.new()
	squad_vb.add_theme_constant_override("separation", 4)
	squad_panel.add_child(squad_vb)

	var tab_hb: HBoxContainer = HBoxContainer.new()
	tab_hb.add_theme_constant_override("separation", 6)
	squad_vb.add_child(tab_hb)

	btn_tab_warband = Button.new()
	btn_tab_warband.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_tab_warband.custom_minimum_size = Vector2(0, 28)
	btn_tab_warband.add_theme_font_size_override("font_size", 13)
	btn_tab_warband.pressed.connect(func() -> void: _set_squad_tab(false))
	tab_hb.add_child(btn_tab_warband)

	btn_tab_relics = Button.new()
	btn_tab_relics.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_tab_relics.custom_minimum_size = Vector2(0, 28)
	btn_tab_relics.add_theme_font_size_override("font_size", 13)
	btn_tab_relics.pressed.connect(func() -> void: _set_squad_tab(true))
	tab_hb.add_child(btn_tab_relics)

	squad_tab_scroll = ScrollContainer.new()
	squad_tab_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	squad_tab_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	squad_tab_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	squad_vb.add_child(squad_tab_scroll)

	squad_list_box = VBoxContainer.new()
	squad_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	squad_list_box.add_theme_constant_override("separation", 2)
	squad_tab_scroll.add_child(squad_list_box)

	relics_tab_scroll = ScrollContainer.new()
	relics_tab_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	relics_tab_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	relics_tab_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	relics_tab_scroll.visible = false
	squad_vb.add_child(relics_tab_scroll)

	relics_wrap = HFlowContainer.new()
	relics_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	relics_wrap.add_theme_constant_override("h_separation", 5)
	relics_wrap.add_theme_constant_override("v_separation", 5)
	relics_tab_scroll.add_child(relics_wrap)

	# Col 2: Selected Unit Powers & In-Run Incremental Upgrades
	cmd_panel = PanelContainer.new()
	cmd_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cmd_panel.size_flags_stretch_ratio = 1.15
	cmd_panel.custom_minimum_size = Vector2(0, 196)
	cmd_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.10, 0.15), Color(0.20, 0.25, 0.38), 1, 8))
	deck_hb.add_child(cmd_panel)

	var cmd_vb: VBoxContainer = VBoxContainer.new()
	cmd_vb.add_theme_constant_override("separation", 4)
	cmd_panel.add_child(cmd_vb)

	lbl_selected_unit = Label.new()
	lbl_selected_unit.text = "UNIT POWERS (CLICK A CHARACTER)"
	lbl_selected_unit.clip_text = true
	lbl_selected_unit.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lbl_selected_unit.add_theme_font_size_override("font_size", 13)
	lbl_selected_unit.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
	cmd_vb.add_child(lbl_selected_unit)

	selected_powers_box = VBoxContainer.new()
	selected_powers_box.add_theme_constant_override("separation", 3)
	cmd_vb.add_child(selected_powers_box)

	var upg_grid: HBoxContainer = HBoxContainer.new()
	upg_grid.add_theme_constant_override("separation", 4)
	cmd_vb.add_child(upg_grid)

	btn_upg_atk = Button.new()
	btn_upg_atk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_upg_atk.custom_minimum_size = Vector2(0, 30)
	btn_upg_atk.clip_text = true
	btn_upg_atk.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	btn_upg_atk.add_theme_font_size_override("font_size", 13)
	btn_upg_atk.pressed.connect(_on_buy_atk)
	upg_grid.add_child(btn_upg_atk)

	btn_upg_hp = Button.new()
	btn_upg_hp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_upg_hp.custom_minimum_size = Vector2(0, 30)
	btn_upg_hp.clip_text = true
	btn_upg_hp.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	btn_upg_hp.add_theme_font_size_override("font_size", 13)
	btn_upg_hp.pressed.connect(_on_buy_hp)
	upg_grid.add_child(btn_upg_hp)

	btn_rally = Button.new()
	btn_rally.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_rally.custom_minimum_size = Vector2(0, 30)
	btn_rally.clip_text = true
	btn_rally.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	btn_rally.add_theme_font_size_override("font_size", 13)
	btn_rally.pressed.connect(_on_buy_rally)
	upg_grid.add_child(btn_rally)

	btn_buy_draft = Button.new()
	btn_buy_draft.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_buy_draft.custom_minimum_size = Vector2(0, 34)
	btn_buy_draft.clip_text = true
	btn_buy_draft.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	btn_buy_draft.add_theme_font_size_override("font_size", 14)
	btn_buy_draft.pressed.connect(_on_buy_draft)
	cmd_vb.add_child(btn_buy_draft)

	# Col 3: Idle Automation Controls (clean direct layout — zero scrollbars!)
	auto_panel = PanelContainer.new()
	auto_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	auto_panel.size_flags_stretch_ratio = 1.0
	auto_panel.custom_minimum_size = Vector2(0, 196)
	auto_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.10, 0.15), Color(0.20, 0.25, 0.38), 1, 8))
	deck_hb.add_child(auto_panel)

	var auto_vb: VBoxContainer = VBoxContainer.new()
	auto_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	auto_vb.add_theme_constant_override("separation", 3)
	auto_panel.add_child(auto_vb)

	var auto_title: Label = Label.new()
	auto_title.text = "IDLE AUTOMATION"
	auto_title.add_theme_font_size_override("font_size", 14)
	auto_title.add_theme_color_override("font_color", Color(0.88, 0.64, 1.0))
	auto_vb.add_child(auto_title)

	var chk_grid: GridContainer = GridContainer.new()
	chk_grid.columns = 2
	chk_grid.add_theme_constant_override("h_separation", 6)
	chk_grid.add_theme_constant_override("v_separation", 1)
	auto_vb.add_child(chk_grid)

	chk_auto_skill = CheckButton.new()
	chk_auto_skill.text = "Auto-Skill"
	chk_auto_skill.add_theme_font_size_override("font_size", 13)
	chk_auto_skill.toggled.connect(func(v: bool) -> void: GameState.auto_skill_enabled = v; GameState.save_game())
	chk_grid.add_child(chk_auto_skill)

	chk_auto_draft = CheckButton.new()
	chk_auto_draft.text = "Auto-Draft"
	chk_auto_draft.add_theme_font_size_override("font_size", 13)
	chk_auto_draft.toggled.connect(func(v: bool) -> void: GameState.auto_draft_enabled = v; GameState.save_game())
	chk_grid.add_child(chk_auto_draft)

	chk_auto_upg = CheckButton.new()
	chk_auto_upg.text = "Auto-Bio"
	chk_auto_upg.add_theme_font_size_override("font_size", 13)
	chk_auto_upg.toggled.connect(func(v: bool) -> void: GameState.auto_upgrade_enabled = v; GameState.save_game())
	chk_grid.add_child(chk_auto_upg)

	chk_auto_restart = CheckButton.new()
	chk_auto_restart.text = "Auto-Loop"
	chk_auto_restart.add_theme_font_size_override("font_size", 13)
	chk_auto_restart.toggled.connect(func(v: bool) -> void: GameState.auto_restart_enabled = v; GameState.save_game())
	chk_grid.add_child(chk_auto_restart)

	var prio_hb: HBoxContainer = HBoxContainer.new()
	prio_hb.add_theme_constant_override("separation", 6)
	var prio_lbl: Label = Label.new()
	prio_lbl.text = "Prio:"
	prio_lbl.add_theme_font_size_override("font_size", 13)
	prio_hb.add_child(prio_lbl)
	opt_priority = OptionButton.new()
	opt_priority.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for p in DRAFT_PRIORITIES:
		opt_priority.add_item(p.capitalize())
	opt_priority.item_selected.connect(func(idx: int) -> void: GameState.draft_priority = DRAFT_PRIORITIES[idx]; GameState.save_game())
	prio_hb.add_child(opt_priority)

	var delay_lbl: Label = Label.new()
	delay_lbl.text = "Wait:"
	delay_lbl.add_theme_font_size_override("font_size", 13)
	prio_hb.add_child(delay_lbl)
	opt_popup_delay = OptionButton.new()
	for sec in POPUP_DELAY_OPTIONS:
		opt_popup_delay.add_item("%ds" % int(sec))
	opt_popup_delay.item_selected.connect(func(idx: int) -> void: GameState.popup_auto_delay = POPUP_DELAY_OPTIONS[idx]; GameState.save_game())
	prio_hb.add_child(opt_popup_delay)
	auto_vb.add_child(prio_hb)

	var era_hb: HBoxContainer = HBoxContainer.new()
	var era_lbl: Label = Label.new()
	era_lbl.text = "Start Era:"
	era_lbl.add_theme_font_size_override("font_size", 13)
	era_hb.add_child(era_lbl)
	opt_start_era = OptionButton.new()
	opt_start_era.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for e in GameDatabase.ERAS:
		opt_start_era.add_item(String(e["short_name"]))
	opt_start_era.item_selected.connect(func(idx: int) -> void: GameState.start_era = idx; GameState.save_game())
	era_hb.add_child(opt_start_era)
	auto_vb.add_child(era_hb)

	# --- OVERLAYS ---
	_build_draft_overlay()
	_build_collapse_overlay()
	_build_archive_overlay()
	_build_pause_overlay()
	_build_offline_overlay()
	armory_overlay = ArmoryOverlay.new()
	armory_overlay.closed.connect(_close_armory)
	armory_overlay.equipment_changed.connect(func() -> void:
		arena.apply_live_stat_refresh(_get_run_atk_mult(), _get_run_hp_mult())
		arena.queue_redraw()
		_refresh_all_ui()
	)
	add_child(armory_overlay)


func _build_draft_overlay() -> void:
	draft_overlay = ColorRect.new()
	draft_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	draft_overlay.color = Color(0.02, 0.03, 0.06, 0.80)
	draft_overlay.visible = false
	add_child(draft_overlay)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	draft_overlay.add_child(center)

	draft_panel = PanelContainer.new()
	draft_panel.custom_minimum_size = Vector2(880, 445)
	draft_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.07, 0.09, 0.14, 0.98), Color(0.95, 0.76, 0.28), 2, 14))
	center.add_child(draft_panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	draft_panel.add_child(vb)

	var title: Label = Label.new()
	title.text = "EVOLUTIONARY DRAFT"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.40))
	vb.add_child(title)

	lbl_draft_subtitle = Label.new()
	lbl_draft_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_draft_subtitle.add_theme_font_size_override("font_size", 14)
	lbl_draft_subtitle.add_theme_color_override("font_color", Color(0.80, 0.86, 0.95))
	vb.add_child(lbl_draft_subtitle)

	draft_cards_box = HBoxContainer.new()
	draft_cards_box.add_theme_constant_override("separation", 12)
	draft_cards_box.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(draft_cards_box)

	var footer_hb: HBoxContainer = HBoxContainer.new()
	footer_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	footer_hb.add_theme_constant_override("separation", 14)
	vb.add_child(footer_hb)

	btn_draft_reroll = Button.new()
	btn_draft_reroll.text = "[R] Reroll Choices (FREE)"
	btn_draft_reroll.custom_minimum_size = Vector2(250, 34)
	btn_draft_reroll.pressed.connect(_on_draft_reroll)
	footer_hb.add_child(btn_draft_reroll)

	btn_draft_hold = Button.new()
	btn_draft_hold.text = "[H] Hold Timer"
	btn_draft_hold.custom_minimum_size = Vector2(180, 34)
	btn_draft_hold.visible = false
	btn_draft_hold.pressed.connect(_toggle_draft_hold)
	footer_hb.add_child(btn_draft_hold)

	btn_draft_skip = Button.new()
	btn_draft_skip.text = "[S] Skip Draft"
	btn_draft_skip.custom_minimum_size = Vector2(210, 34)
	btn_draft_skip.pressed.connect(_on_draft_skip)
	footer_hb.add_child(btn_draft_skip)

	lbl_draft_quip = Label.new()
	lbl_draft_quip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_draft_quip.add_theme_font_size_override("font_size", 13)
	lbl_draft_quip.add_theme_color_override("font_color", Color(0.64, 0.70, 0.80))
	vb.add_child(lbl_draft_quip)


func _build_collapse_overlay() -> void:
	collapse_overlay = ColorRect.new()
	collapse_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	collapse_overlay.color = Color(0.04, 0.02, 0.06, 0.84)
	collapse_overlay.visible = false
	add_child(collapse_overlay)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	collapse_overlay.add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(590, 340)
	panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.09, 0.08, 0.15, 0.98), Color(0.40, 0.82, 1.0), 2, 14))
	center.add_child(panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)

	lbl_collapse_title = Label.new()
	lbl_collapse_title.text = "TIMELINE COLLAPSED"
	lbl_collapse_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_collapse_title.add_theme_font_size_override("font_size", 22)
	lbl_collapse_title.add_theme_color_override("font_color", Color(0.45, 0.88, 1.0))
	vb.add_child(lbl_collapse_title)

	lbl_collapse_body = Label.new()
	lbl_collapse_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_collapse_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_collapse_body.add_theme_font_size_override("font_size", 15)
	vb.add_child(lbl_collapse_body)

	lbl_collapse_auto = Label.new()
	lbl_collapse_auto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_collapse_auto.add_theme_font_size_override("font_size", 13)
	lbl_collapse_auto.add_theme_color_override("font_color", Color(0.86, 0.56, 1.0))
	lbl_collapse_auto.visible = false
	vb.add_child(lbl_collapse_auto)

	var btns: HBoxContainer = HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 16)
	vb.add_child(btns)

	btn_collapse_archive = Button.new()
	btn_collapse_archive.text = "Open Temporal Archive"
	btn_collapse_archive.custom_minimum_size = Vector2(215, 42)
	btn_collapse_archive.pressed.connect(_open_archive)
	btns.add_child(btn_collapse_archive)

	var restart_btn: Button = Button.new()
	restart_btn.text = "Begin Next Timeline"
	restart_btn.custom_minimum_size = Vector2(185, 42)
	restart_btn.pressed.connect(func() -> void: _start_new_run())
	btns.add_child(restart_btn)

	btn_collapse_hold = Button.new()
	btn_collapse_hold.text = "Hold Auto-Restart"
	btn_collapse_hold.custom_minimum_size = Vector2(160, 42)
	btn_collapse_hold.visible = false
	btn_collapse_hold.pressed.connect(_toggle_collapse_hold)
	btns.add_child(btn_collapse_hold)

	lbl_collapse_quip = Label.new()
	lbl_collapse_quip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_collapse_quip.add_theme_font_size_override("font_size", 13)
	lbl_collapse_quip.add_theme_color_override("font_color", Color(0.64, 0.70, 0.80))
	vb.add_child(lbl_collapse_quip)


func _build_archive_overlay() -> void:
	archive_overlay = ColorRect.new()
	archive_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	archive_overlay.color = Color(0.02, 0.03, 0.07, 0.88)
	archive_overlay.visible = false
	add_child(archive_overlay)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	archive_overlay.add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(1080, 610)
	panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.08, 0.14, 0.99), Color(0.36, 0.80, 1.0), 2, 14))
	center.add_child(panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var hdr: HBoxContainer = HBoxContainer.new()
	vb.add_child(hdr)

	var title: Label = Label.new()
	title.text = "TEMPORAL ARCHIVE — EVOLUTIONARY SKILL TREE"
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", Color(0.45, 0.88, 1.0))
	hdr.add_child(title)

	var sp: Control = Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(sp)

	lbl_archive_chronons = Label.new()
	lbl_archive_chronons.add_theme_font_size_override("font_size", 17)
	lbl_archive_chronons.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	hdr.add_child(lbl_archive_chronons)

	# Post-death / post-collapse summary banner (shown when arriving from a wipe or collapse)
	archive_summary_panel = PanelContainer.new()
	archive_summary_panel.visible = false
	var sum_style: StyleBoxFlat = _make_panel_style(Color(0.20, 0.11, 0.06, 0.96), Color(1.0, 0.62, 0.24), 2, 8)
	sum_style.set_content_margin_all(7)
	archive_summary_panel.add_theme_stylebox_override("panel", sum_style)
	vb.add_child(archive_summary_panel)

	lbl_archive_summary = Label.new()
	lbl_archive_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_archive_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_archive_summary.add_theme_font_size_override("font_size", 14)
	lbl_archive_summary.add_theme_color_override("font_color", Color(1.0, 0.90, 0.62))
	archive_summary_panel.add_child(lbl_archive_summary)

	# Interactive Constellation Skill Tree Canvas
	var tree_frame: PanelContainer = PanelContainer.new()
	tree_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var tf_style: StyleBoxFlat = _make_panel_style(Color(0.03, 0.04, 0.09), Color(0.24, 0.42, 0.68), 2, 10)
	tf_style.set_content_margin_all(2)
	tree_frame.add_theme_stylebox_override("panel", tf_style)
	vb.add_child(tree_frame)

	archive_tree = ArchiveSkillTree.new()
	archive_tree.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	archive_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	archive_tree.node_selected.connect(func(_uid: String) -> void: _rebuild_archive_ui())
	archive_tree.node_purchased.connect(func(_uid: String) -> void:
		if archive_post_run:
			collapse_timer_held = true
			if btn_archive_hold != null:
				btn_archive_hold.text = "[H] Resume Auto-Loop"
		arena.apply_live_stat_refresh(_get_run_atk_mult(), _get_run_hp_mult())
		_rebuild_archive_ui()
	)
	tree_frame.add_child(archive_tree)

	# Selected Node Inspector & Upgrade Bar
	var insp_panel: PanelContainer = PanelContainer.new()
	insp_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.09, 0.11, 0.18), Color(0.32, 0.48, 0.72), 1, 8))
	vb.add_child(insp_panel)

	var insp_hb: HBoxContainer = HBoxContainer.new()
	insp_hb.add_theme_constant_override("separation", 14)
	insp_panel.add_child(insp_hb)

	var insp_vb: VBoxContainer = VBoxContainer.new()
	insp_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	insp_vb.add_theme_constant_override("separation", 3)
	insp_hb.add_child(insp_vb)

	lbl_node_title = Label.new()
	lbl_node_title.add_theme_font_size_override("font_size", 18)
	lbl_node_title.add_theme_color_override("font_color", Color(1.0, 0.94, 0.50))
	insp_vb.add_child(lbl_node_title)

	lbl_node_desc = Label.new()
	lbl_node_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_node_desc.add_theme_font_size_override("font_size", 14)
	lbl_node_desc.add_theme_color_override("font_color", Color(0.90, 0.94, 1.0))
	insp_vb.add_child(lbl_node_desc)

	btn_node_buy = Button.new()
	btn_node_buy.custom_minimum_size = Vector2(180, 44)
	btn_node_buy.pressed.connect(func() -> void:
		var uid: String = archive_tree.selected_id
		if GameState.buy_meta(uid):
			if archive_post_run:
				collapse_timer_held = true
				if btn_archive_hold != null:
					btn_archive_hold.text = "[H] Resume Auto-Loop"
			archive_tree.trigger_burst_for_node(uid)
			AudioManager.play_sfx("heal", -8.0, 0.04, 0.08)
			arena.apply_live_stat_refresh(_get_run_atk_mult(), _get_run_hp_mult())
			_rebuild_archive_ui()
	)
	insp_hb.add_child(btn_node_buy)

	var footer: HBoxContainer = HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	vb.add_child(footer)

	btn_reset_save = Button.new()
	btn_reset_save.text = "Reset Save Data"
	btn_reset_save.pressed.connect(_on_reset_save_pressed)
	footer.add_child(btn_reset_save)

	var arch_armory_btn: Button = Button.new()
	arch_armory_btn.text = "Armory & Forge [G]"
	arch_armory_btn.custom_minimum_size = Vector2(150, 36)
	arch_armory_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.24, 0.18, 0.06), Color(0.98, 0.78, 0.28), 2, 8))
	arch_armory_btn.add_theme_stylebox_override("hover", _make_panel_style(Color(0.36, 0.26, 0.09), Color(1.0, 0.90, 0.48), 2, 8))
	arch_armory_btn.pressed.connect(_open_armory)
	footer.add_child(arch_armory_btn)

	lbl_archive_auto = Label.new()
	lbl_archive_auto.visible = false
	lbl_archive_auto.add_theme_font_size_override("font_size", 14)
	lbl_archive_auto.add_theme_color_override("font_color", Color(0.86, 0.56, 1.0))
	footer.add_child(lbl_archive_auto)

	btn_archive_hold = Button.new()
	btn_archive_hold.text = "[H] Hold Auto-Loop"
	btn_archive_hold.custom_minimum_size = Vector2(150, 36)
	btn_archive_hold.visible = false
	btn_archive_hold.pressed.connect(_toggle_collapse_hold)
	footer.add_child(btn_archive_hold)

	var fsp: Control = Control.new()
	fsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(fsp)

	btn_archive_close = Button.new()
	btn_archive_close.text = "Close Archive"
	btn_archive_close.custom_minimum_size = Vector2(160, 38)
	btn_archive_close.pressed.connect(_close_archive)
	footer.add_child(btn_archive_close)

	btn_archive_restart = Button.new()
	btn_archive_restart.text = "★ Begin Next Timeline [Enter]"
	btn_archive_restart.custom_minimum_size = Vector2(230, 40)
	btn_archive_restart.visible = false
	btn_archive_restart.add_theme_stylebox_override("normal", _make_panel_style(Color(0.08, 0.30, 0.42), Color(0.42, 0.90, 1.0), 2, 8))
	btn_archive_restart.add_theme_stylebox_override("hover", _make_panel_style(Color(0.12, 0.42, 0.56), Color(0.65, 0.96, 1.0), 2, 8))
	btn_archive_restart.pressed.connect(func() -> void: _start_new_run())
	footer.add_child(btn_archive_restart)

	lbl_archive_quip = Label.new()
	lbl_archive_quip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_archive_quip.add_theme_font_size_override("font_size", 13)
	lbl_archive_quip.add_theme_color_override("font_color", Color(0.82, 0.86, 0.94))
	vb.add_child(lbl_archive_quip)


func _build_pause_overlay() -> void:
	pause_overlay = ColorRect.new()
	pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_overlay.color = Color(0.02, 0.03, 0.06, 0.82)
	pause_overlay.visible = false
	add_child(pause_overlay)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_overlay.add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(450, 445)
	panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.07, 0.09, 0.15, 0.98), Color(0.40, 0.84, 1.0), 2, 14))
	center.add_child(panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var title: Label = Label.new()
	title.text = "PAUSED — COMMAND MENU"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.45, 0.88, 1.0))
	vb.add_child(title)

	var resume_btn: Button = Button.new()
	resume_btn.text = "Resume Battle [P]"
	resume_btn.custom_minimum_size = Vector2(0, 38)
	resume_btn.pressed.connect(_toggle_pause)
	vb.add_child(resume_btn)

	btn_archive = Button.new()
	btn_archive.text = "Temporal Archive (Skill Tree)"
	btn_archive.custom_minimum_size = Vector2(0, 40)
	btn_archive.add_theme_stylebox_override("normal", _make_panel_style(Color(0.14, 0.22, 0.36), Color(0.42, 0.86, 1.0), 2, 8))
	btn_archive.pressed.connect(_open_archive)
	vb.add_child(btn_archive)

	# Audio Volume & Mute Mixer Panel
	var audio_panel: PanelContainer = PanelContainer.new()
	audio_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.07, 0.12, 0.95), Color(0.24, 0.36, 0.56), 1, 8))
	vb.add_child(audio_panel)

	var audio_vb: VBoxContainer = VBoxContainer.new()
	audio_vb.add_theme_constant_override("separation", 8)
	audio_panel.add_child(audio_vb)

	var audio_hdr: Label = Label.new()
	audio_hdr.text = "AUDIO MIXER (MUSIC & SFX)"
	audio_hdr.add_theme_font_size_override("font_size", 13)
	audio_hdr.add_theme_color_override("font_color", Color(0.68, 0.84, 1.0))
	audio_vb.add_child(audio_hdr)

	var music_row: HBoxContainer = HBoxContainer.new()
	music_row.add_theme_constant_override("separation", 8)
	audio_vb.add_child(music_row)

	btn_music = Button.new()
	btn_music.text = "Music: ON"
	btn_music.custom_minimum_size = Vector2(108, 32)
	btn_music.add_theme_font_size_override("font_size", 14)
	btn_music.pressed.connect(func() -> void:
		var is_on: bool = GameState.music_enabled and GameState.music_volume > 0.001
		if is_on:
			GameState.music_enabled = false
		else:
			GameState.music_enabled = true
			if GameState.music_volume <= 0.001:
				GameState.music_volume = 0.50
		GameState.save_game()
		AudioManager.refresh_music_mute()
		_refresh_hud_numbers()
	)
	music_row.add_child(btn_music)

	slider_music_vol = HSlider.new()
	slider_music_vol.min_value = 0.0
	slider_music_vol.max_value = 1.0
	slider_music_vol.step = 0.05
	slider_music_vol.value = GameState.music_volume
	slider_music_vol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider_music_vol.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider_music_vol.tooltip_text = "Adjust background music volume"
	slider_music_vol.value_changed.connect(func(v: float) -> void:
		GameState.music_volume = clampf(v, 0.0, 1.0)
		if GameState.music_volume > 0.001 and not GameState.music_enabled:
			GameState.music_enabled = true
		AudioManager.refresh_music_mute()
		_refresh_hud_numbers()
	)
	slider_music_vol.drag_ended.connect(func(_changed: bool) -> void: GameState.save_game())
	music_row.add_child(slider_music_vol)

	lbl_music_vol = Label.new()
	lbl_music_vol.custom_minimum_size = Vector2(44, 0)
	lbl_music_vol.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_music_vol.add_theme_font_size_override("font_size", 14)
	lbl_music_vol.add_theme_color_override("font_color", Color(0.88, 0.94, 1.0))
	music_row.add_child(lbl_music_vol)

	var sfx_row: HBoxContainer = HBoxContainer.new()
	sfx_row.add_theme_constant_override("separation", 8)
	audio_vb.add_child(sfx_row)

	btn_sfx = Button.new()
	btn_sfx.text = "SFX: ON"
	btn_sfx.custom_minimum_size = Vector2(108, 32)
	btn_sfx.add_theme_font_size_override("font_size", 14)
	btn_sfx.pressed.connect(func() -> void:
		var is_on: bool = GameState.sfx_enabled and GameState.sfx_volume > 0.001
		if is_on:
			GameState.sfx_enabled = false
		else:
			GameState.sfx_enabled = true
			if GameState.sfx_volume <= 0.001:
				GameState.sfx_volume = 0.50
		GameState.save_game()
		if GameState.sfx_enabled:
			AudioManager.play_sfx("ui_click", -8.0, 0.05, 0.04)
		_refresh_hud_numbers()
	)
	sfx_row.add_child(btn_sfx)

	slider_sfx_vol = HSlider.new()
	slider_sfx_vol.min_value = 0.0
	slider_sfx_vol.max_value = 1.0
	slider_sfx_vol.step = 0.05
	slider_sfx_vol.value = GameState.sfx_volume
	slider_sfx_vol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider_sfx_vol.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider_sfx_vol.tooltip_text = "Adjust combat & UI sound effects volume"
	slider_sfx_vol.value_changed.connect(func(v: float) -> void:
		GameState.sfx_volume = clampf(v, 0.0, 1.0)
		if GameState.sfx_volume > 0.001 and not GameState.sfx_enabled:
			GameState.sfx_enabled = true
		AudioManager.play_sfx("ui_click", -8.0, 0.14, 0.04)
		_refresh_hud_numbers()
	)
	slider_sfx_vol.drag_ended.connect(func(_changed: bool) -> void: GameState.save_game())
	sfx_row.add_child(slider_sfx_vol)

	lbl_sfx_vol = Label.new()
	lbl_sfx_vol.custom_minimum_size = Vector2(44, 0)
	lbl_sfx_vol.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_sfx_vol.add_theme_font_size_override("font_size", 14)
	lbl_sfx_vol.add_theme_color_override("font_color", Color(0.88, 0.94, 1.0))
	sfx_row.add_child(lbl_sfx_vol)

	btn_toggle_deck = Button.new()
	btn_toggle_deck.text = "Hide Bottom Command Deck"
	btn_toggle_deck.custom_minimum_size = Vector2(0, 36)
	btn_toggle_deck.pressed.connect(func() -> void:
		deck_margin.visible = not deck_margin.visible
		btn_toggle_deck.text = "Show Bottom Command Deck" if not deck_margin.visible else "Hide Bottom Command Deck"
	)
	vb.add_child(btn_toggle_deck)

	lbl_pause_quip = Label.new()
	lbl_pause_quip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_pause_quip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_pause_quip.add_theme_font_size_override("font_size", 13)
	lbl_pause_quip.add_theme_color_override("font_color", Color(0.64, 0.70, 0.80))
	vb.add_child(lbl_pause_quip)


func _build_offline_overlay() -> void:
	offline_overlay = ColorRect.new()
	offline_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	offline_overlay.color = Color(0.02, 0.03, 0.06, 0.80)
	offline_overlay.visible = false
	add_child(offline_overlay)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	offline_overlay.add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(460, 220)
	panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.11, 0.18, 0.98), Color(0.36, 0.94, 0.62), 2, 12))
	center.add_child(panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)

	var title: Label = Label.new()
	title.text = "WELCOME BACK, COMMANDER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.42, 0.96, 0.64))
	vb.add_child(title)

	lbl_offline_body = Label.new()
	lbl_offline_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_offline_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(lbl_offline_body)

	var ok_btn: Button = Button.new()
	ok_btn.text = "Claim & Continue"
	ok_btn.custom_minimum_size = Vector2(180, 38)
	ok_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok_btn.pressed.connect(func() -> void: offline_overlay.visible = false)
	vb.add_child(ok_btn)


# ==============================================================================
# LIVE UI REFRESH
# ==============================================================================

func _refresh_all_ui() -> void:
	_refresh_hud_numbers()
	_refresh_traits_bar()
	_refresh_squad_and_relics()
	_refresh_automation_controls()
	_refresh_hotbar_and_selected_powers()
	if archive_open:
		_rebuild_archive_ui()


func _find_squad_unit(uid: int) -> CombatUnit:
	for u in squad:
		if u.uid == uid:
			return u
	return null


func _auto_bind_unit_powers(u: CombatUnit) -> void:
	for pid in u.power_ids:
		# Don't duplicate an already-bound (unit, power) pair
		var exists: bool = false
		for s in hotbar_slots:
			if int(s["unit_uid"]) == u.uid and String(s["power_id"]) == pid:
				exists = true
				break
		if exists:
			continue
		for s in hotbar_slots:
			if int(s["unit_uid"]) == -1 or _find_squad_unit(int(s["unit_uid"])) == null:
				s["unit_uid"] = u.uid
				s["power_id"] = pid
				break


func _on_arena_unit_clicked(u: CombatUnit) -> void:
	selected_unit_uid = u.uid
	arena.selected_unit = u
	pending_bind.clear()
	_refresh_squad_and_relics()
	_refresh_hotbar_and_selected_powers()


func _select_unit_from_list(u: CombatUnit) -> void:
	selected_unit_uid = u.uid
	arena.selected_unit = u
	pending_bind.clear()
	AudioManager.play_sfx("ui_click", -10.0, 0.04, 0.05)
	arena.queue_redraw()
	_refresh_squad_and_relics()
	_refresh_hotbar_and_selected_powers()


func _start_bind_power(unit_uid: int, power_id: String) -> void:
	pending_bind = {"unit_uid": unit_uid, "power_id": power_id}
	AudioManager.play_sfx("ui_click", -10.0, 0.04, 0.06)
	_refresh_hotbar_and_selected_powers()


func _on_hotbar_slot_activated(slot_idx: int) -> void:
	if slot_idx < 0 or slot_idx >= hotbar_slots.size():
		return
	if not pending_bind.is_empty():
		hotbar_slots[slot_idx]["unit_uid"] = int(pending_bind["unit_uid"])
		hotbar_slots[slot_idx]["power_id"] = String(pending_bind["power_id"])
		pending_bind.clear()
		AudioManager.play_sfx("ui_click", -8.0, 0.04, 0.08)
		_refresh_hotbar_and_selected_powers()
		return
	var slot: Dictionary = hotbar_slots[slot_idx]
	var u: CombatUnit = _find_squad_unit(int(slot["unit_uid"]))
	var pid: String = String(slot["power_id"])
	if u != null and not pid.is_empty():
		arena.trigger_unit_power(u, pid)
		_refresh_hotbar_and_selected_powers()


func _refresh_hotbar_and_selected_powers() -> void:
	if lbl_bind_hint != null:
		if not pending_bind.is_empty():
			var bp: Dictionary = GameDatabase.get_power(String(pending_bind["power_id"]))
			lbl_bind_hint.text = "PRESS KEY 1–6 (or click a slot below) to assign '%s' — [ESC] cancel" % String(bp.get("name", "Power"))
			lbl_bind_hint.visible = true
		else:
			lbl_bind_hint.visible = false

	# Update 1-6 Hotbar buttons
	for i in range(hotbar_buttons.size()):
		var btn: Button = hotbar_buttons[i]
		var slot: Dictionary = hotbar_slots[i] if i < hotbar_slots.size() else {"unit_uid": -1, "power_id": ""}
		var u: CombatUnit = _find_squad_unit(int(slot["unit_uid"]))
		var pid: String = String(slot["power_id"])
		var pdef: Dictionary = GameDatabase.get_power(pid) if not pid.is_empty() else {}
		if not pending_bind.is_empty():
			btn.disabled = false
			btn.text = "[%d] Assign Here" % (i + 1)
			btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.24, 0.20, 0.08), Color(1.0, 0.88, 0.30), 2, 6))
			continue
		if u == null or pdef.is_empty():
			btn.text = "[%d] Empty" % (i + 1)
			btn.tooltip_text = "Click a character, then click Bind to assign a power to key %d." % (i + 1)
			btn.disabled = true
			btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.08, 0.09, 0.14), Color(0.20, 0.24, 0.34), 1, 6))
		else:
			var col: Color = pdef["color"]
			var cd: float = u.get_power_cd(pid)
			var ready: bool = u.is_power_ready(pid) and arena.battle_active and not arena.is_paused
			var st_txt: String = "READY" if (u.alive and cd <= 0.0) else ("KO" if not u.alive else ("%.1fs" % cd))
			btn.text = "[%d] %s (%s)" % [i + 1, String(pdef["name"]), st_txt]
			btn.tooltip_text = "%s — %s\n%s" % [u.get_display_title(), String(pdef["name"]), String(pdef["desc"])]
			btn.disabled = not ready
			if ready:
				btn.add_theme_stylebox_override("normal", _make_panel_style(col.darkened(0.58), col, 2, 6))
				btn.add_theme_stylebox_override("hover", _make_panel_style(col.darkened(0.35), col.lightened(0.2), 2, 6))
			else:
				btn.add_theme_stylebox_override("disabled", _make_panel_style(Color(0.09, 0.10, 0.14), col.darkened(0.55), 1, 6))

	# Update Selected Unit Powers list in Col 2
	if selected_powers_box == null:
		return
	var sel: CombatUnit = _find_squad_unit(selected_unit_uid)
	if sel == null and not squad.is_empty():
		sel = squad[0]
		selected_unit_uid = sel.uid
		arena.selected_unit = sel
	for c in selected_powers_box.get_children():
		c.queue_free()
	if sel == null:
		lbl_selected_unit.text = "UNIT POWERS (CLICK A CHARACTER)"
		return
	lbl_selected_unit.text = "SELECTED: %s (CLICK UNIT OR PRESS 1–6)" % sel.get_display_title().to_upper()
	for pid in sel.power_ids:
		var pd: Dictionary = GameDatabase.get_power(pid)
		if pd.is_empty():
			continue
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)

		var cast_btn: Button = Button.new()
		cast_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cast_btn.custom_minimum_size = Vector2(0, 28)
		cast_btn.clip_text = true
		cast_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		cast_btn.add_theme_font_size_override("font_size", 13)
		var cd: float = sel.get_power_cd(pid)
		var ready: bool = sel.is_power_ready(pid) and arena.battle_active and not arena.is_paused
		var col: Color = pd["color"]
		cast_btn.text = "%s — %s" % [String(pd["name"]), "CAST!" if (sel.alive and cd <= 0.0) else ("KO" if not sel.alive else "%.1fs" % cd)]
		cast_btn.tooltip_text = String(pd["desc"])
		cast_btn.disabled = not ready
		cast_btn.add_theme_stylebox_override("normal", _make_panel_style(col.darkened(0.55), col, 2, 6))
		cast_btn.pressed.connect(func() -> void: arena.trigger_unit_power(sel, pid); _refresh_hotbar_and_selected_powers())
		row.add_child(cast_btn)

		var bind_btn: Button = Button.new()
		var bound_keys: Array[String] = []
		for si in range(hotbar_slots.size()):
			if int(hotbar_slots[si]["unit_uid"]) == sel.uid and String(hotbar_slots[si]["power_id"]) == pid:
				bound_keys.append(str(si + 1))
		bind_btn.text = ("Key [%s]" % ",".join(PackedStringArray(bound_keys))) if not bound_keys.is_empty() else "Bind 1-6"
		bind_btn.custom_minimum_size = Vector2(88, 28)
		bind_btn.add_theme_font_size_override("font_size", 13)
		bind_btn.tooltip_text = "Click, then press 1–6 (or click a hotbar slot) to bind this power."
		bind_btn.pressed.connect(_start_bind_power.bind(sel.uid, pid))
		row.add_child(bind_btn)

		selected_powers_box.add_child(row)


func _refresh_hud_numbers() -> void:
	var era_data: Dictionary = GameDatabase.get_era(current_era)
	var era_len: int = GameDatabase.get_era_wave_count(current_era)
	var wave_in_era: int = GameDatabase.get_wave_in_era(current_wave, current_era)
	var wave_tag: String = ""
	if GameDatabase.is_boss_wave(current_wave, current_era):
		wave_tag = " [EPOCH BOSS!]"
	elif GameDatabase.is_champion_wave(current_wave, current_era):
		wave_tag = " [CHAMPION]"
	elif current_era < GameDatabase.ERAS.size() - 1 and GameState.highest_boss_era_beaten >= current_era and GameState.get_max_researched_era() <= current_era:
		wave_tag = " [Next Era Ready!]"
	var prog_str: String = ("OT +%d" % (wave_in_era - era_len)) if wave_in_era > era_len else ("%d/%d" % [wave_in_era, era_len])
	lbl_era_wave.text = "%s • W%d (%s)%s" % [String(era_data["short_name"]), current_wave, prog_str, wave_tag]
	var grit_atk: int = int(roundf(GameState.get_death_atk_bonus() * 100.0))
	var grit_hp: int = int(roundf(GameState.get_death_hp_bonus() * 100.0))
	var era_adapt: int = int(roundf(GameState.get_era_adaptation_bonus(current_era) * 100.0))
	lbl_best.text = "Gen%d • Best:W%d" % [GameState.generation, GameState.best_wave]
	lbl_best.mouse_filter = Control.MOUSE_FILTER_STOP
	lbl_best.tooltip_text = "Generation %d (%d Fallen Warriors)\nBloodline Grit: +%d%% ATK / +%d%% HP\n%s Extinction Adaptation: +%d%% ATK & HP (from %d wipes here)" % [
		GameState.generation,
		GameState.total_unit_deaths,
		grit_atk,
		grit_hp,
		String(era_data["short_name"]),
		era_adapt,
		GameState.get_era_wipes(current_era),
	]
	lbl_biomass.text = "Bio:%s" % FormatUtil.format_num(biomass)
	if lbl_gold != null:
		lbl_gold.text = "Gold:%s" % FormatUtil.format_num(GameState.gold)
	lbl_chronons.text = "Chr:%s" % FormatUtil.format_num(GameState.chronons)

	if btn_armory != null:
		if GameState.unseen_loot_count > 0:
			btn_armory.text = "Armory +%d!" % GameState.unseen_loot_count
			btn_armory.add_theme_stylebox_override("normal", _make_panel_style(Color(0.30, 0.22, 0.06), Color(1.0, 0.84, 0.28), 2, 6))
			btn_armory.add_theme_stylebox_override("hover", _make_panel_style(Color(0.42, 0.31, 0.09), Color(1.0, 0.94, 0.50), 2, 6))
		else:
			btn_armory.text = "Armory [G]"
			btn_armory.remove_theme_stylebox_override("normal")
			btn_armory.remove_theme_stylebox_override("hover")

	var spd: int = int(GameState.get_speed_multiplier())
	btn_speed.text = "%dx" % spd
	btn_speed.disabled = GameState.get_max_speed_index() == 0
	btn_speed.tooltip_text = "Unlock 2x/4x speed in Skill Tree" if btn_speed.disabled else "Click to cycle game speed"
	var music_active: bool = GameState.music_enabled and GameState.music_volume > 0.001
	var sfx_active: bool = GameState.sfx_enabled and GameState.sfx_volume > 0.001
	if btn_music != null:
		btn_music.text = "Music: ON" if music_active else "Music: OFF"
	if slider_music_vol != null:
		slider_music_vol.set_value_no_signal(GameState.music_volume)
	if lbl_music_vol != null:
		lbl_music_vol.text = ("%d%%" % int(roundf(GameState.music_volume * 100.0))) if music_active else "MUTE"
	if btn_sfx != null:
		btn_sfx.text = "SFX: ON" if sfx_active else "SFX: OFF"
	if slider_sfx_vol != null:
		slider_sfx_vol.set_value_no_signal(GameState.sfx_volume)
	if lbl_sfx_vol != null:
		lbl_sfx_vol.text = ("%d%%" % int(roundf(GameState.sfx_volume * 100.0))) if sfx_active else "MUTE"

	# Unmistakable green purchase indicators when Chronons can buy Skill Tree upgrades!
	var affordable_count: int = 0
	for m in GameDatabase.META_UPGRADES:
		if GameState.can_buy_meta(String(m["id"])):
			affordable_count += 1
	var can_afford_any: bool = affordable_count > 0
	if btn_archive != null:
		if can_afford_any:
			btn_archive.text = "Temporal Archive — %d READY TO BUY!" % affordable_count
			btn_archive.add_theme_stylebox_override("normal", _make_panel_style(Color(0.08, 0.34, 0.18), Color(0.36, 1.0, 0.58), 2, 8))
			btn_archive.add_theme_stylebox_override("hover", _make_panel_style(Color(0.12, 0.46, 0.24), Color(0.56, 1.0, 0.72), 2, 8))
		else:
			btn_archive.text = "Temporal Archive (Skill Tree)"
			btn_archive.add_theme_stylebox_override("normal", _make_panel_style(Color(0.14, 0.22, 0.36), Color(0.42, 0.86, 1.0), 2, 8))
			btn_archive.add_theme_stylebox_override("hover", _make_panel_style(Color(0.18, 0.28, 0.44), Color(0.58, 0.92, 1.0), 2, 8))
	if btn_collapse_archive != null:
		if can_afford_any:
			btn_collapse_archive.text = "Open Skill Tree (%d READY!)" % affordable_count
			btn_collapse_archive.add_theme_stylebox_override("normal", _make_panel_style(Color(0.08, 0.34, 0.18), Color(0.36, 1.0, 0.58), 2, 8))
			btn_collapse_archive.add_theme_stylebox_override("hover", _make_panel_style(Color(0.12, 0.46, 0.24), Color(0.56, 1.0, 0.72), 2, 8))
		else:
			btn_collapse_archive.text = "Open Temporal Archive"
			btn_collapse_archive.remove_theme_stylebox_override("normal")
			btn_collapse_archive.remove_theme_stylebox_override("hover")
	if btn_pause != null:
		if pause_open:
			btn_pause.text = "Resume [P]"
			btn_pause.remove_theme_stylebox_override("normal")
			btn_pause.remove_theme_stylebox_override("hover")
		elif can_afford_any:
			btn_pause.text = "Menu • %d BUY! [P]" % affordable_count
			btn_pause.add_theme_stylebox_override("normal", _make_panel_style(Color(0.08, 0.32, 0.18), Color(0.36, 1.0, 0.58), 2, 6))
			btn_pause.add_theme_stylebox_override("hover", _make_panel_style(Color(0.12, 0.44, 0.24), Color(0.58, 1.0, 0.74), 2, 6))
		else:
			btn_pause.text = "Menu [P]"
			btn_pause.remove_theme_stylebox_override("normal")
			btn_pause.remove_theme_stylebox_override("hover")

	var salvage_bonus: float = 0.35 * float(relics.get("chrono_salvage", 0)) + 0.28 * float(relics.get("bone_totem", 0))
	var preview_chronons: float = GameState.calculate_chronon_reward(current_wave, current_era, salvage_bonus, false)
	btn_collapse.text = "Collapse (+%s)" % FormatUtil.format_num(preview_chronons)
	btn_collapse.tooltip_text = "Tactical retreat for +%s Chronons. Fighting until wiped awards +30%% Last-Stand Chronons & permanent Extinction Adaptation!" % FormatUtil.format_num(preview_chronons)

	# Biomass upgrade buttons (clear in-run Biomass spending row)
	var atk_c: float = _get_atk_upgrade_cost()
	var hp_c: float = _get_hp_upgrade_cost()
	var rally_c: float = _get_rally_cost()
	btn_upg_atk.text = "ATK +%d (%s Bio)" % [atk_upgrade_lvl + 1, FormatUtil.format_num(atk_c)]
	btn_upg_atk.tooltip_text = "Spend Biomass: Sharpen Arms (+12%% Squad ATK for this run) — Cost: %s Bio" % FormatUtil.format_num(atk_c)
	btn_upg_atk.disabled = biomass < atk_c
	btn_upg_hp.text = "HP +%d (%s Bio)" % [hp_upgrade_lvl + 1, FormatUtil.format_num(hp_c)]
	btn_upg_hp.tooltip_text = "Spend Biomass: Reinforce Plating (+12%% Squad HP for this run) — Cost: %s Bio" % FormatUtil.format_num(hp_c)
	btn_upg_hp.disabled = biomass < hp_c
	btn_rally.text = "Heal 45%% (%s Bio)" % FormatUtil.format_num(rally_c)
	btn_rally.tooltip_text = "Spend Biomass: Emergency Rally (Heal squad 45%% HP now) — Cost: %s Bio" % FormatUtil.format_num(rally_c)
	btn_rally.disabled = biomass < rally_c or not arena.battle_active

	if btn_buy_draft != null:
		var draft_c: float = _get_buy_draft_cost()
		var can_draft: bool = biomass >= draft_c and arena.battle_active and not draft_open and not collapse_open and not archive_open and not pause_open
		btn_buy_draft.disabled = not can_draft
		if can_draft:
			btn_buy_draft.text = "★ BUY DRAFT #%d — %s Bio [D]" % [drafts_purchased + 1, FormatUtil.format_num(draft_c)]
			btn_buy_draft.add_theme_stylebox_override("normal", _make_panel_style(Color(0.28, 0.21, 0.06), Color(1.0, 0.84, 0.30), 2, 6))
			btn_buy_draft.add_theme_stylebox_override("hover", _make_panel_style(Color(0.40, 0.30, 0.09), Color(1.0, 0.94, 0.52), 2, 6))
		else:
			btn_buy_draft.text = "Buy Draft #%d (%s Bio) [D]" % [drafts_purchased + 1, FormatUtil.format_num(draft_c)]
			btn_buy_draft.add_theme_stylebox_override("disabled", _make_panel_style(Color(0.08, 0.09, 0.13), Color(0.26, 0.28, 0.36), 1, 6))
		btn_buy_draft.tooltip_text = "Spend %s Biomass to purchase an Evolutionary Draft (Recruit, Evolve, Relic, or Boost). Press [D] anytime!" % FormatUtil.format_num(draft_c)


func _on_skill_state_changed(_cd_left: float, _cd_total: float) -> void:
	_refresh_hotbar_and_selected_powers()


func _refresh_traits_bar() -> void:
	for c in traits_bar.get_children():
		c.queue_free()
	var counts: Dictionary = arena.get_trait_counts()
	for tid in ["primal", "tech", "shield", "psionic", "swarm"]:
		var tinfo: Dictionary = GameDatabase.TRAITS[tid]
		var cnt: int = int(counts.get(tid, 0))
		var col: Color = tinfo["color"]
		var active: bool = cnt >= 2
		var tier_max: bool = cnt >= 4
		var bg: Color = col.darkened(0.45 if tier_max else 0.65) if active else Color(0.10, 0.11, 0.16)
		var border: Color = col if active else Color(0.22, 0.25, 0.34)
		var pill: PanelContainer = PanelContainer.new()
		pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var st: StyleBoxFlat = _make_panel_style(bg, border, 2 if tier_max else 1, 6)
		st.set_content_margin_all(5)
		pill.add_theme_stylebox_override("panel", st)
		pill.tooltip_text = "%s\n%s\n%s" % [String(tinfo["name"]), String(tinfo["desc_2"]), String(tinfo["desc_4"])]

		var lbl: Label = Label.new()
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var tier_tag: String = " [MAX]" if tier_max else (" [ON]" if active else "")
		lbl.text = "%s  %d/4%s" % [String(tinfo["name"]), cnt, tier_tag]
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", col.lightened(0.28) if active else Color(0.74, 0.80, 0.90))
		pill.add_child(lbl)
		traits_bar.add_child(pill)


func _set_squad_tab(show_relics: bool) -> void:
	_showing_relics_tab = show_relics
	if squad_tab_scroll != null:
		squad_tab_scroll.visible = not show_relics
	if relics_tab_scroll != null:
		relics_tab_scroll.visible = show_relics
	AudioManager.play_sfx("ui_click", -12.0, 0.04, 0.05)
	_refresh_squad_tab_buttons()


func _refresh_squad_tab_buttons() -> void:
	var total_relic_stacks: int = 0
	for rid in relics:
		total_relic_stacks += int(relics[rid])
	if btn_tab_warband != null:
		btn_tab_warband.text = "WARBAND (%d/%d)" % [squad.size(), _get_max_squad_size()]
		var act_col: Color = Color(0.98, 0.80, 0.32)
		var st_w: StyleBoxFlat = _make_panel_style(act_col.darkened(0.62) if not _showing_relics_tab else Color(0.08, 0.09, 0.14), act_col if not _showing_relics_tab else Color(0.22, 0.26, 0.36), 2 if not _showing_relics_tab else 1, 6)
		st_w.set_content_margin_all(3)
		btn_tab_warband.add_theme_stylebox_override("normal", st_w)
	if btn_tab_relics != null:
		btn_tab_relics.text = "RELICS (%d)" % total_relic_stacks
		var rel_col: Color = Color(0.42, 0.86, 1.0)
		var st_r: StyleBoxFlat = _make_panel_style(rel_col.darkened(0.62) if _showing_relics_tab else Color(0.08, 0.09, 0.14), rel_col if _showing_relics_tab else Color(0.22, 0.26, 0.36), 2 if _showing_relics_tab else 1, 6)
		st_r.set_content_margin_all(3)
		btn_tab_relics.add_theme_stylebox_override("normal", st_r)


func _refresh_squad_and_relics() -> void:
	_refresh_squad_tab_buttons()
	_squad_stat_labels.clear()
	for c in squad_list_box.get_children():
		c.queue_free()
	for u in squad:
		var row: HBoxContainer = HBoxContainer.new()
		var name_btn: Button = Button.new()
		var era_short: String = String(GameDatabase.get_era(u.era)["short_name"])
		var style_tag: String = "M" if u.projectile_type == "melee" else "R"
		var sel_mark: String = "▶ " if u.uid == selected_unit_uid else "• "
		name_btn.text = "%s%s [%s] (%s)" % [sel_mark, u.get_display_title(), style_tag, era_short]
		name_btn.tooltip_text = "%s — %s %s (%s) • Traits: %s" % [
			u.get_display_title(),
			GameDatabase.get_combat_style(u.projectile_type),
			GameDatabase.get_role_label(u.role),
			era_short,
			", ".join(PackedStringArray(u.traits)).to_upper(),
		]
		name_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		name_btn.flat = true
		name_btn.clip_text = true
		name_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_btn.add_theme_font_size_override("font_size", 13)
		name_btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.46) if u.uid == selected_unit_uid else u.color.lightened(0.32))
		name_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_btn.pressed.connect(_select_unit_from_list.bind(u))
		row.add_child(name_btn)

		var stat_lbl: Label = Label.new()
		stat_lbl.add_theme_font_size_override("font_size", 13)
		row.add_child(stat_lbl)
		_squad_stat_labels[u.uid] = stat_lbl
		squad_list_box.add_child(row)
	_update_live_squad_hp()

	for c in relics_wrap.get_children():
		c.queue_free()
	if relics.is_empty():
		var none_lbl: Label = Label.new()
		none_lbl.text = "None yet — spend Biomass on Buy Draft [D]!"
		none_lbl.add_theme_font_size_override("font_size", 13)
		none_lbl.add_theme_color_override("font_color", Color(0.74, 0.80, 0.88))
		relics_wrap.add_child(none_lbl)
	else:
		for rid in relics:
			var rdef: Dictionary = GameDatabase.get_relic(String(rid))
			if rdef.is_empty():
				continue
			var cnt: int = int(relics[rid])
			var chip: Label = Label.new()
			chip.text = " %s x%d " % [String(rdef["name"]), cnt]
			chip.tooltip_text = String(rdef["desc"])
			chip.mouse_filter = Control.MOUSE_FILTER_STOP
			chip.add_theme_font_size_override("font_size", 13)
			var col: Color = rdef["color"]
			chip.add_theme_color_override("font_color", col.lightened(0.3))
			var st: StyleBoxFlat = _make_panel_style(col.darkened(0.72), col, 1, 5)
			st.set_content_margin_all(3)
			chip.add_theme_stylebox_override("normal", st)
			relics_wrap.add_child(chip)


func _update_live_squad_hp() -> void:
	for u in squad:
		if not _squad_stat_labels.has(u.uid):
			continue
		var lbl: Label = _squad_stat_labels[u.uid]
		if not is_instance_valid(lbl):
			continue
		var cur_hp: float = maxf(0.0, u.hp) if u.alive else 0.0
		var sh_part: String = (" (+%s SH)" % FormatUtil.format_num(u.shield)) if (u.alive and u.shield >= 1.0) else ""
		if not u.alive:
			lbl.text = "KO  0/%s  | ATK %s" % [FormatUtil.format_num(u.max_hp), FormatUtil.format_num(u.atk)]
			lbl.add_theme_color_override("font_color", Color(0.55, 0.52, 0.58))
		else:
			lbl.text = "HP %s/%s%s | ATK %s" % [FormatUtil.format_num(cur_hp), FormatUtil.format_num(u.max_hp), sh_part, FormatUtil.format_num(u.atk)]
			var ratio: float = cur_hp / maxf(u.max_hp, 1.0)
			if ratio > 0.60:
				lbl.add_theme_color_override("font_color", Color(0.45, 0.96, 0.60))
			elif ratio > 0.30:
				lbl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.34))
			else:
				lbl.add_theme_color_override("font_color", Color(0.98, 0.42, 0.42))


func _refresh_automation_controls() -> void:
	chk_auto_skill.disabled = not GameState.has_auto_skill()
	chk_auto_skill.set_pressed_no_signal(GameState.auto_skill_enabled)
	chk_auto_skill.text = "Auto-Skill" if GameState.has_auto_skill() else "Auto-Skill [Lock]"

	chk_auto_draft.disabled = not GameState.has_auto_draft()
	chk_auto_draft.set_pressed_no_signal(GameState.auto_draft_enabled)
	chk_auto_draft.text = "Auto-Draft" if GameState.has_auto_draft() else "Auto-Draft [Lock]"

	opt_priority.disabled = not GameState.has_auto_draft()
	var p_idx: int = DRAFT_PRIORITIES.find(GameState.draft_priority)
	opt_priority.selected = maxi(0, p_idx)

	chk_auto_upg.disabled = not GameState.has_auto_draft()
	chk_auto_upg.set_pressed_no_signal(GameState.auto_upgrade_enabled)
	chk_auto_upg.text = "Auto-Bio" if GameState.has_auto_draft() else "Auto-Bio [Lock]"

	chk_auto_restart.disabled = not GameState.has_auto_restart()
	chk_auto_restart.set_pressed_no_signal(GameState.auto_restart_enabled)
	chk_auto_restart.text = "Auto-Loop" if GameState.has_auto_restart() else "Auto-Loop [Lock]"

	opt_start_era.disabled = not GameState.has_warp_shortcut()
	for i in range(GameDatabase.ERAS.size()):
		opt_start_era.set_item_disabled(i, i > GameState.highest_era_unlocked)
	opt_start_era.selected = clampi(GameState.start_era, 0, GameState.highest_era_unlocked)

	if opt_popup_delay != null:
		var best_idx: int = 1
		for i in range(POPUP_DELAY_OPTIONS.size()):
			if is_equal_approx(POPUP_DELAY_OPTIONS[i], GameState.popup_auto_delay):
				best_idx = i
				break
		opt_popup_delay.selected = best_idx


func _rebuild_archive_ui() -> void:
	lbl_archive_chronons.text = "Chronons: %s  (Gen %d | Best: W%d)" % [
		FormatUtil.format_num(GameState.chronons),
		GameState.generation,
		GameState.best_wave,
	]
	if archive_summary_panel != null:
		archive_summary_panel.visible = archive_post_run
	if btn_archive_restart != null:
		btn_archive_restart.visible = archive_post_run
	if btn_archive_close != null:
		btn_archive_close.visible = not archive_post_run
	var show_loop: bool = archive_post_run and GameState.has_auto_restart() and GameState.auto_restart_enabled
	if lbl_archive_auto != null:
		lbl_archive_auto.visible = show_loop
	if btn_archive_hold != null:
		btn_archive_hold.visible = show_loop
		btn_archive_hold.text = "[H] Resume Auto-Loop" if collapse_timer_held else "[H] Hold Auto-Loop"
	if archive_tree == null:
		return
	archive_tree.queue_redraw()
	var uid: String = archive_tree.selected_id
	var m: Dictionary = GameDatabase.get_meta_upgrade(uid)
	if m.is_empty():
		return
	var lvl: int = GameState.get_meta_level(uid)
	var max_lvl: int = int(m["max_level"])
	var cost: float = GameState.get_meta_cost(uid)
	var unlocked: bool = GameState.is_meta_unlocked(uid)
	var maxed: bool = GameState.is_meta_maxed(uid)
	var can_buy: bool = GameState.can_buy_meta(uid)
	var col: Color = m.get("color", Color(0.45, 0.88, 1.0))

	if max_lvl <= 0:
		lbl_node_title.text = "%s  —  Rank %d  (Uncapped • Sliding Scale)" % [String(m["name"]), lvl]
	else:
		lbl_node_title.text = "%s  —  Rank %d / %d" % [String(m["name"]), lvl, max_lvl]
	lbl_node_title.add_theme_color_override("font_color", col.lightened(0.2))

	var req_line: String = ""
	if not unlocked:
		var req_parts: Array[String] = []
		if m.has("req_boss_era"):
			var req_e: int = int(m["req_boss_era"])
			if GameState.highest_boss_era_beaten < req_e:
				var boss_w: int = GameDatabase.get_era_boss_wave(req_e)
				var b_name: String = String(GameDatabase.BOSSES.get(req_e, {}).get("name", "Epoch Boss"))
				req_parts.append("Beat Wave %d %s" % [boss_w, b_name])
		var pid: String = String(m.get("parent", ""))
		if not pid.is_empty() and GameState.get_meta_level(pid) <= 0:
			var pdef: Dictionary = GameDatabase.get_meta_upgrade(pid)
			req_parts.append("Unlock %s" % String(pdef.get("name", "Parent Node")))
		if not req_parts.is_empty():
			req_line = "  [Requires: %s]" % " + ".join(PackedStringArray(req_parts))
	var summary_line: String = GameState.get_meta_summary(uid)
	var extra_summary: String = ("  |  " + summary_line) if not summary_line.is_empty() else ""
	lbl_node_desc.text = "%s%s%s" % [String(m["desc"]), extra_summary, req_line]

	btn_node_buy.disabled = not can_buy
	if maxed:
		btn_node_buy.text = "UNLOCKED" if max_lvl == 1 else "MAXED"
		btn_node_buy.add_theme_stylebox_override("disabled", _make_panel_style(Color(0.16, 0.14, 0.08), Color(0.88, 0.74, 0.28), 1, 8))
	elif not unlocked:
		btn_node_buy.text = "LOCKED"
		btn_node_buy.add_theme_stylebox_override("disabled", _make_panel_style(Color(0.08, 0.09, 0.13), Color(0.28, 0.30, 0.38), 1, 8))
	elif can_buy:
		btn_node_buy.text = "BUY UPGRADE (%s Chr)" % FormatUtil.format_num(cost)
		btn_node_buy.add_theme_stylebox_override("normal", _make_panel_style(Color(0.09, 0.38, 0.20), Color(0.38, 1.0, 0.62), 2, 8))
		btn_node_buy.add_theme_stylebox_override("hover", _make_panel_style(Color(0.14, 0.50, 0.28), Color(0.58, 1.0, 0.76), 2, 8))
	else:
		var deficit: float = maxf(1.0, ceilf(cost - GameState.chronons))
		btn_node_buy.text = "Need %s more Chr" % FormatUtil.format_num(deficit)
		btn_node_buy.add_theme_stylebox_override("disabled", _make_panel_style(Color(0.11, 0.09, 0.12), Color(0.42, 0.26, 0.30), 1, 8))


func _on_reset_save_pressed() -> void:
	if not _confirm_reset:
		_confirm_reset = true
		btn_reset_save.text = "Click Again to Confirm Reset!"
		return
	_confirm_reset = false
	btn_reset_save.text = "Reset Save Data"
	GameState.reset_all_progress()
	_close_archive()
	_start_new_run()

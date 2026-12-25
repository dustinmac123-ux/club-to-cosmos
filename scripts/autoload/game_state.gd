extends Node

## Autoload singleton managing persistent meta-progression, idle automation settings,
## offline progress calculation, and JSON save/load at user://club_to_cosmos_save.json.

signal meta_changed
signal armory_changed

const SAVE_PATH: String = "user://club_to_cosmos_save.json"

var chronons: float = 0.0
var total_chronons_earned: float = 0.0
var gold: float = 0.0
var materials: Dictionary = {} # mat_id -> int
var inventory_gear: Array[Dictionary] = []
var inventory_gems: Array[String] = []
var inventory_flair: Array[String] = []
var equipped_loadouts: Dictionary = {} # str(slot_idx) -> {"weapon": Dict, "armor": Dict, "trinket": Dict}
var next_gear_uid: int = 1
var unseen_loot_count: int = 0
var total_runs: int = 0
var generation: int = 1
var total_unit_deaths: int = 0
var era_wipes: Dictionary = {} # str(era_idx) -> int combat wipes in that era
var best_wave: int = 1
var highest_era_unlocked: int = 0
var highest_boss_era_beaten: int = -1
var best_chronons_per_min: float = 0.0

var meta_levels: Dictionary = {}

# Player automation & speed preferences
var speed_index: int = 0 # 0 = 1x, 1 = 2x, 2 = 4x
var auto_skill_enabled: bool = false
var auto_draft_enabled: bool = false
var auto_upgrade_enabled: bool = false
var auto_restart_enabled: bool = false
var draft_priority: String = "balanced"
var start_era: int = 0
var popup_auto_delay: float = 8.0
var music_enabled: bool = true
var sfx_enabled: bool = true
var music_volume: float = 0.75
var sfx_volume: float = 0.80

# Offline reward summary shown once on launch
var offline_seconds: int = 0
var offline_chronons_earned: float = 0.0

var _last_saved_unix: int = 0
var _autosave_timer: float = 0.0


func _ready() -> void:
	load_game()


func _process(delta: float) -> void:
	_autosave_timer += delta
	if _autosave_timer >= 20.0:
		_autosave_timer = 0.0
		save_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		save_game()


func get_meta_level(upgrade_id: String) -> int:
	return int(meta_levels.get(upgrade_id, 0))


func get_meta_cost(upgrade_id: String) -> float:
	return GameDatabase.get_meta_cost(upgrade_id, get_meta_level(upgrade_id))


func is_meta_maxed(upgrade_id: String) -> bool:
	var def: Dictionary = GameDatabase.get_meta_upgrade(upgrade_id)
	if def.is_empty():
		return true
	var max_lvl: int = int(def["max_level"])
	if max_lvl <= 0:
		return false # Uncapped skill!
	return get_meta_level(upgrade_id) >= max_lvl


func is_meta_unlocked(upgrade_id: String) -> bool:
	if get_meta_level(upgrade_id) > 0:
		return true
	var def: Dictionary = GameDatabase.get_meta_upgrade(upgrade_id)
	if def.is_empty():
		return false
	if def.has("req_boss_era"):
		if highest_boss_era_beaten < int(def["req_boss_era"]):
			return false
	var parent_id: String = String(def.get("parent", ""))
	if parent_id.is_empty():
		return true
	return get_meta_level(parent_id) > 0


func get_max_researched_era() -> int:
	var max_e: int = 0
	for m in GameDatabase.META_UPGRADES:
		if m.has("unlocks_era") and get_meta_level(String(m["id"])) > 0:
			max_e = maxi(max_e, int(m["unlocks_era"]))
	return max_e


func record_boss_defeated(era_idx: int) -> void:
	if era_idx > highest_boss_era_beaten:
		highest_boss_era_beaten = era_idx
		save_game()
		meta_changed.emit()


func can_buy_meta(upgrade_id: String) -> bool:
	if is_meta_maxed(upgrade_id):
		return false
	if not is_meta_unlocked(upgrade_id):
		return false
	return chronons >= get_meta_cost(upgrade_id)


func buy_meta(upgrade_id: String) -> bool:
	if not can_buy_meta(upgrade_id):
		return false
	var cost: float = get_meta_cost(upgrade_id)
	chronons -= cost
	meta_levels[upgrade_id] = get_meta_level(upgrade_id) + 1
	# Auto-enable newly unlocked conveniences
	if upgrade_id == "auto_skill":
		auto_skill_enabled = true
	elif upgrade_id == "auto_draft":
		auto_draft_enabled = true
		auto_upgrade_enabled = true
	elif upgrade_id == "auto_restart":
		auto_restart_enabled = true
	var def: Dictionary = GameDatabase.get_meta_upgrade(upgrade_id)
	if def.has("unlocks_era"):
		var new_era: int = int(def["unlocks_era"])
		if new_era > highest_era_unlocked:
			highest_era_unlocked = new_era
	save_game()
	meta_changed.emit()
	return true


# --- SLIDING-SCALE DIMINISHING-RETURN HELPERS (UNCAPPED SKILLS) ---

func _diminishing_sum(level: int, base_step: float, decay: float) -> float:
	var total: float = 0.0
	for k in range(level):
		total += base_step / (1.0 + decay * float(k))
	return total


func _triangular_tiers(level: int) -> int:
	# Grants tiers at Lv 1, 3, 6, 10, 15, 21... (sliding integer steps: +1, +2, +3, +4...)
	if level <= 0:
		return 0
	return int(floorf((sqrt(1.0 + 8.0 * float(level)) - 1.0) * 0.5))


func get_era_wipes(era_idx: int) -> int:
	return int(era_wipes.get(str(era_idx), 0))


func record_ally_death() -> void:
	total_unit_deaths += 1


func get_bloodline_resonance_mult() -> float:
	return 1.0 + _diminishing_sum(get_meta_level("bloodline_resonance"), 0.25, 0.14)


func get_death_atk_bonus() -> float:
	# Permanent Evolutionary Grit from dying to the onslaught (Generations + Fallen Warriors)
	var gen_bonus: float = _diminishing_sum(maxi(0, generation - 1), 0.06, 0.08)
	var fallen_bonus: float = 0.012 * sqrt(float(maxi(0, total_unit_deaths)))
	return (gen_bonus + fallen_bonus) * get_bloodline_resonance_mult()


func get_death_hp_bonus() -> float:
	var gen_bonus: float = _diminishing_sum(maxi(0, generation - 1), 0.08, 0.08)
	var fallen_bonus: float = 0.015 * sqrt(float(maxi(0, total_unit_deaths)))
	return (gen_bonus + fallen_bonus) * get_bloodline_resonance_mult()


func get_era_adaptation_bonus(era_idx: int) -> float:
	if era_idx < 0:
		return 0.0
	return _diminishing_sum(get_era_wipes(era_idx), 0.12, 0.10) * get_bloodline_resonance_mult()


func get_epoch_mastery_multiplier() -> float:
	return pow(1.25, float(get_max_researched_era()))


func get_atk_multiplier(era_idx: int = -1) -> float:
	var might_bonus: float = _diminishing_sum(get_meta_level("ancestral_might"), 0.25, 0.12)
	var warband_bonus: float = _diminishing_sum(get_meta_level("founding_warband"), 0.12, 0.18)
	var base_mult: float = 1.0 + might_bonus + warband_bonus
	var death_mult: float = 1.0 + get_death_atk_bonus()
	var adapt_mult: float = 1.0 + get_era_adaptation_bonus(era_idx)
	return base_mult * death_mult * adapt_mult * get_epoch_mastery_multiplier()


func get_hp_multiplier(era_idx: int = -1) -> float:
	var vigor_bonus: float = _diminishing_sum(get_meta_level("evolutionary_vigor"), 0.25, 0.12)
	var cap_bonus: float = _diminishing_sum(get_meta_level("tribe_capacity"), 0.10, 0.16)
	var base_mult: float = 1.0 + vigor_bonus + cap_bonus
	var death_mult: float = 1.0 + get_death_hp_bonus()
	var adapt_mult: float = 1.0 + get_era_adaptation_bonus(era_idx)
	return base_mult * death_mult * adapt_mult * get_epoch_mastery_multiplier()


func get_chronon_multiplier() -> float:
	return 1.0 + _diminishing_sum(get_meta_level("fossil_record"), 0.30, 0.14) + get_vault_chronon_bonus()


func get_biomass_drop_multiplier() -> float:
	return 1.0 + _diminishing_sum(get_meta_level("biomass_harvest"), 0.22, 0.14)


func get_draft_discount_ratio() -> float:
	var lvl: int = get_meta_level("draft_broker")
	return 0.45 * (1.0 - 1.0 / (1.0 + 0.16 * float(lvl)))


func get_power_damage_bonus() -> float:
	return _diminishing_sum(get_meta_level("power_mastery"), 0.20, 0.14)


func get_power_cooldown_reduction() -> float:
	var lvl: int = get_meta_level("power_mastery")
	return 0.35 * (1.0 - 1.0 / (1.0 + 0.16 * float(lvl)))


func get_meta_shield_ratio() -> float:
	return _diminishing_sum(get_meta_level("aegis_protocol"), 0.12, 0.18)


func get_meta_respite_heal_bonus() -> float:
	return _diminishing_sum(get_meta_level("aegis_protocol"), 0.06, 0.20)


func get_meta_lifesteal() -> float:
	var lvl: int = get_meta_level("vampiric_instinct")
	return 0.22 * (1.0 - 1.0 / (1.0 + 0.18 * float(lvl)))


func get_meta_crit_damage_bonus() -> float:
	return _diminishing_sum(get_meta_level("vampiric_instinct"), 0.15, 0.16)


func get_offline_efficiency() -> float:
	var lvl: int = get_meta_level("chrono_vault")
	return 0.45 + 0.45 * (1.0 - 1.0 / (1.0 + 0.22 * float(lvl)))


func get_vault_chronon_bonus() -> float:
	return _diminishing_sum(get_meta_level("chrono_vault"), 0.15, 0.16)


func has_rogue_class() -> bool:
	return get_meta_level("unlock_rogue") > 0


func has_mage_class() -> bool:
	return get_meta_level("unlock_mage") > 0


func is_unit_unlocked(unit_def: Dictionary) -> bool:
	var req: String = String(unit_def.get("req_meta", ""))
	if req.is_empty():
		return true
	return get_meta_level(req) > 0


func get_rogue_crit_bonus() -> float:
	return _diminishing_sum(get_meta_level("unlock_rogue"), 0.10, 0.16)


func get_rogue_speed_bonus() -> float:
	return _diminishing_sum(get_meta_level("unlock_rogue"), 0.14, 0.15)


func get_mage_atk_bonus() -> float:
	return _diminishing_sum(get_meta_level("unlock_mage"), 0.18, 0.14)


func get_base_max_squad() -> int:
	var lvl: int = get_meta_level("tribe_capacity")
	# Lv1:+1, Lv2:+2, Lv3:+3, then triangular sliding scale (Lv5:+4, Lv8:+5, Lv12:+6...)
	var bonus_slots: int = lvl if lvl <= 2 else (2 + _triangular_tiers(lvl - 2))
	return 3 + bonus_slots


func get_starting_bonus_units() -> int:
	return _triangular_tiers(get_meta_level("founding_warband"))


func get_starting_biomass() -> float:
	return floorf(_diminishing_sum(get_meta_level("genetic_memory"), 45.0, 0.10))


func get_starting_free_relics() -> int:
	var lvl: int = get_meta_level("genetic_memory")
	return _triangular_tiers(maxi(0, lvl - 1))


func get_luck_level() -> int:
	return get_meta_level("temporal_luck")


func get_luck_crit_bonus() -> float:
	var lvl: int = get_luck_level()
	return 0.55 * (1.0 - 1.0 / (1.0 + 0.22 * float(lvl)))


func get_draft_card_count() -> int:
	# Base 3 cards; Lv1 -> 4, Lv3 -> 5, Lv6 -> 6 (sliding scale, capped at 6 cards visually)
	return mini(6, 3 + _triangular_tiers(get_luck_level()))


func get_starting_rerolls() -> int:
	var lvl: int = get_luck_level()
	return _triangular_tiers(maxi(0, lvl - 1))


func get_chrono_atk_speed_bonus() -> float:
	return _diminishing_sum(get_meta_level("chrono_speed"), 0.05, 0.16)


func get_max_speed_index() -> int:
	var lvl: int = get_meta_level("chrono_speed")
	if lvl >= 7:
		return 4
	elif lvl >= 4:
		return 3
	elif lvl >= 2:
		return 2
	elif lvl >= 1:
		return 1
	return 0


func get_speed_multiplier() -> float:
	var idx: int = clampi(speed_index, 0, get_max_speed_index())
	match idx:
		1:
			return 2.0
		2:
			return 4.0
		3:
			return 6.0
		4:
			return 8.0
		_:
			return 1.0


func get_meta_summary(upgrade_id: String) -> String:
	var lvl: int = get_meta_level(upgrade_id)
	match upgrade_id:
		"ancestral_might":
			var cur: float = _diminishing_sum(lvl, 0.25, 0.12)
			var nxt: float = 0.25 / (1.0 + 0.12 * float(lvl))
			return "Current: +%d%% ATK  (Next rank: +%.1f%%)" % [int(roundf(cur * 100.0)), nxt * 100.0]
		"evolutionary_vigor":
			var cur: float = _diminishing_sum(lvl, 0.25, 0.12)
			var nxt: float = 0.25 / (1.0 + 0.12 * float(lvl))
			return "Current: +%d%% HP  (Next rank: +%.1f%%)" % [int(roundf(cur * 100.0)), nxt * 100.0]
		"fossil_record":
			var cur: float = _diminishing_sum(lvl, 0.30, 0.14)
			var nxt: float = 0.30 / (1.0 + 0.14 * float(lvl))
			return "Current: +%d%% Chronons  (Next rank: +%.1f%%)" % [int(roundf(cur * 100.0)), nxt * 100.0]
		"tribe_capacity":
			var cur_hp: float = _diminishing_sum(lvl, 0.10, 0.16)
			return "Current: %d Max Slots & +%d%% HP" % [get_base_max_squad(), int(roundf(cur_hp * 100.0))]
		"founding_warband":
			var cur_atk: float = _diminishing_sum(lvl, 0.12, 0.18)
			return "Current: +%d Starter Units & +%d%% ATK" % [get_starting_bonus_units(), int(roundf(cur_atk * 100.0))]
		"genetic_memory":
			return "Current: +%s Start Bio & +%d Free Relics" % [FormatUtil.format_num(get_starting_biomass()), get_starting_free_relics()]
		"temporal_luck":
			return "Current: %d Draft Cards, +%.1f%% Crit & %d Start Rerolls" % [get_draft_card_count(), get_luck_crit_bonus() * 100.0, get_starting_rerolls()]
		"chrono_speed":
			var spd_cap: Array[int] = [1, 2, 4, 6, 8]
			return "Current: Up to %dx Speed & +%d%% Squad ATK Speed" % [spd_cap[get_max_speed_index()], int(roundf(get_chrono_atk_speed_bonus() * 100.0))]
		"biomass_harvest":
			var cur_b: float = _diminishing_sum(lvl, 0.22, 0.14)
			var nxt_b: float = 0.22 / (1.0 + 0.14 * float(lvl))
			return "Current: +%d%% Enemy Biomass  (Next: +%.1f%%)" % [int(roundf(cur_b * 100.0)), nxt_b * 100.0]
		"draft_broker":
			return "Current: -%.1f%% Draft & Biomass Upgrade Costs" % [get_draft_discount_ratio() * 100.0]
		"power_mastery":
			return "Current: +%d%% Power DMG & -%.1f%% Cooldowns" % [int(roundf(get_power_damage_bonus() * 100.0)), get_power_cooldown_reduction() * 100.0]
		"aegis_protocol":
			return "Current: +%d%% Start Shield & +%d%% Wave Heal" % [int(roundf(get_meta_shield_ratio() * 100.0)), int(roundf(get_meta_respite_heal_bonus() * 100.0))]
		"vampiric_instinct":
			return "Current: +%.1f%% Lifesteal & +%d%% Crit DMG" % [get_meta_lifesteal() * 100.0, int(roundf(get_meta_crit_damage_bonus() * 100.0))]
		"bloodline_resonance":
			var cur_r: float = _diminishing_sum(lvl, 0.25, 0.14)
			var nxt_r: float = 0.25 / (1.0 + 0.14 * float(lvl))
			return "Current: +%d%% Bloodline & Adaptation Power  (Next: +%.1f%%)" % [int(roundf(cur_r * 100.0)), nxt_r * 100.0]
		"chrono_vault":
			return "Current: %d%% Offline Efficiency & +%d%% Chronons" % [int(roundf(get_offline_efficiency() * 100.0)), int(roundf(get_vault_chronon_bonus() * 100.0))]
		"unlock_rogue":
			if lvl <= 0:
				return "Locked — Buy Rank 1 to unlock MELEE Rogues in Drafts!"
			return "UNLOCKED! Rogues gain +%d%% Crit & +%d%% ATK Speed" % [int(roundf(get_rogue_crit_bonus() * 100.0)), int(roundf(get_rogue_speed_bonus() * 100.0))]
		"unlock_mage":
			if lvl <= 0:
				return "Locked — Buy Rank 1 to unlock RANGED AoE Mages in Drafts!"
			return "UNLOCKED! Mages gain +%d%% Spell ATK & Splash DMG" % [int(roundf(get_mage_atk_bonus() * 100.0))]
		"epoch_bronze", "epoch_medieval", "epoch_industrial", "epoch_space", "epoch_startrek":
			return "Epoch Mastery Total: x%.2f ATK & HP across all timelines" % get_epoch_mastery_multiplier()
		_:
			return ""


func cycle_speed() -> void:
	var max_idx: int = get_max_speed_index()
	if max_idx <= 0:
		speed_index = 0
		return
	speed_index = (speed_index + 1) % (max_idx + 1)
	meta_changed.emit()


func has_auto_skill() -> bool:
	return get_meta_level("auto_skill") > 0


func has_auto_draft() -> bool:
	return get_meta_level("auto_draft") > 0


func has_auto_restart() -> bool:
	return get_meta_level("auto_restart") > 0


func has_warp_shortcut() -> bool:
	return get_meta_level("warp_shortcut") > 0


func calculate_chronon_reward(wave_reached: int, era_reached: int, relic_bonus: float = 0.0, was_combat_wipe: bool = false) -> float:
	if wave_reached <= 1:
		return 4.0 if was_combat_wipe else 2.0
	var base: float = pow(float(wave_reached), 1.38) * 1.15 + float(era_reached) * 45.0
	var wipe_mult: float = 1.30 if was_combat_wipe else 1.0
	var total_mult: float = get_chronon_multiplier() * (1.0 + relic_bonus) * wipe_mult
	return maxf(5.0 if was_combat_wipe else 2.0, floorf(base * total_mult))


func record_run_end(wave_reached: int, era_reached: int, duration_seconds: float, relic_bonus: float = 0.0, was_combat_wipe: bool = false) -> Dictionary:
	var reward: float = calculate_chronon_reward(wave_reached, era_reached, relic_bonus, was_combat_wipe)
	chronons += reward
	total_chronons_earned += reward
	total_runs += 1
	var prev_adapt: float = get_era_adaptation_bonus(era_reached)
	var prev_gen: int = generation
	if was_combat_wipe:
		generation += 1
		var ekey: String = str(era_reached)
		era_wipes[ekey] = int(era_wipes.get(ekey, 0)) + 1
	var new_adapt: float = get_era_adaptation_bonus(era_reached)
	if wave_reached > best_wave:
		best_wave = wave_reached
	if era_reached > highest_era_unlocked:
		highest_era_unlocked = era_reached
	var mins: float = maxf(duration_seconds / 60.0, 0.25)
	var cpm: float = reward / mins
	if cpm > best_chronons_per_min:
		best_chronons_per_min = cpm
	save_game()
	meta_changed.emit()
	return {
		"chronons": reward,
		"was_combat_wipe": was_combat_wipe,
		"prev_gen": prev_gen,
		"new_gen": generation,
		"era_adapt_gain": new_adapt - prev_adapt,
		"era_adapt_total": new_adapt,
	}


func unlock_era(era_idx: int) -> void:
	if era_idx > highest_era_unlocked:
		highest_era_unlocked = clampi(era_idx, 0, GameDatabase.ERAS.size() - 1)
		save_game()
		meta_changed.emit()


func reset_all_progress() -> void:
	chronons = 0.0
	total_chronons_earned = 0.0
	gold = 0.0
	materials.clear()
	inventory_gear.clear()
	inventory_gems.clear()
	inventory_flair.clear()
	equipped_loadouts.clear()
	next_gear_uid = 1
	unseen_loot_count = 0
	total_runs = 0
	generation = 1
	total_unit_deaths = 0
	era_wipes.clear()
	best_wave = 1
	highest_era_unlocked = 0
	highest_boss_era_beaten = -1
	best_chronons_per_min = 0.0
	meta_levels.clear()
	speed_index = 0
	auto_skill_enabled = false
	auto_draft_enabled = false
	auto_upgrade_enabled = false
	auto_restart_enabled = false
	draft_priority = "balanced"
	start_era = 0
	save_game()
	meta_changed.emit()
	armory_changed.emit()


# ==============================================================================
# GOLD, CRAFTING MATERIALS, EQUIPMENT LOOT, SOCKETS & FORGE
# ==============================================================================

func add_gold(amount: float) -> void:
	if amount <= 0.0:
		return
	gold += floorf(amount)


func get_material_count(mat_id: String) -> int:
	return int(materials.get(mat_id, 0))


func add_material(mat_id: String, count: int = 1) -> void:
	if count <= 0 or mat_id.is_empty():
		return
	materials[mat_id] = get_material_count(mat_id) + count


func roll_gear_item(era_idx: int, forced_slot: String = "", min_rarity: String = "trash") -> Dictionary:
	var slots: Array[String] = ["weapon", "armor", "trinket"]
	var slot: String = forced_slot if not forced_slot.is_empty() else slots[randi() % slots.size()]
	var pool: Array[Dictionary] = GameDatabase.get_gear_templates_for(slot, clampi(era_idx, 0, GameDatabase.ERAS.size() - 1))
	if pool.is_empty():
		return {}
	var tpl: Dictionary = pool[randi() % pool.size()]
	var luck_boost: float = minf(0.28, float(get_luck_level()) * 0.025)
	var r: float = randf()
	var rarity: String = "trash"
	if r < 0.015 + luck_boost * 0.14:
		rarity = "mythic"
	elif r < 0.055 + luck_boost * 0.28:
		rarity = "legendary"
	elif r < 0.15 + luck_boost * 0.50:
		rarity = "epic"
	elif r < 0.34 + luck_boost * 0.72:
		rarity = "rare"
	elif r < 0.60 + luck_boost * 0.80:
		rarity = "uncommon"
	elif r < 0.84 + luck_boost * 0.40:
		rarity = "common"
	else:
		rarity = "trash"
	var order: Array[String] = GameDatabase.GEAR_RARITY_ORDER
	if order.find(rarity) < order.find(min_rarity):
		rarity = min_rarity
	var rdef: Dictionary = GameDatabase.get_rarity(rarity)
	var gem_slots: int = int(rdef["gem_slots"])
	var flair_slots: int = int(rdef["flair_slots"])
	# Give Rare gear a 45% chance to include a Flair socket so players enjoy cosmetics early
	if rarity == "rare" and flair_slots == 0 and randf() < 0.45:
		flair_slots = 1
	var uid: int = next_gear_uid
	next_gear_uid += 1
	return {
		"uid": uid,
		"tpl_id": String(tpl["id"]),
		"slot": slot,
		"era": int(tpl["era"]),
		"rarity": rarity,
		"gem_slots": gem_slots,
		"flair_slots": flair_slots,
		"gems": [],
		"flair": "",
		"upgrade_lvl": 0,
	}


func grant_loot_item(item: Dictionary) -> void:
	if item.is_empty():
		return
	inventory_gear.append(item)
	unseen_loot_count += 1
	armory_changed.emit()


func grant_gem(gem_id: String) -> void:
	if GameDatabase.get_gem(gem_id).is_empty():
		return
	inventory_gems.append(gem_id)
	unseen_loot_count += 1
	armory_changed.emit()


func grant_flair(flair_id: String) -> void:
	if GameDatabase.get_flair(flair_id).is_empty():
		return
	inventory_flair.append(flair_id)
	unseen_loot_count += 1
	armory_changed.emit()


func get_slot_loadout(slot_idx: int) -> Dictionary:
	var key: String = str(slot_idx)
	if not equipped_loadouts.has(key) or typeof(equipped_loadouts[key]) != TYPE_DICTIONARY:
		equipped_loadouts[key] = {}
	return equipped_loadouts[key]


func get_equipped_gear(slot_idx: int, equip_slot: String) -> Dictionary:
	var ld: Dictionary = get_slot_loadout(slot_idx)
	var v: Variant = ld.get(equip_slot, {})
	return v if typeof(v) == TYPE_DICTIONARY else {}


func equip_item(slot_idx: int, item_uid: int) -> bool:
	var found_idx: int = -1
	for i in range(inventory_gear.size()):
		if int(inventory_gear[i].get("uid", -1)) == item_uid:
			found_idx = i
			break
	if found_idx < 0:
		return false
	var item: Dictionary = inventory_gear[found_idx]
	inventory_gear.remove_at(found_idx)
	var eq_slot: String = String(item.get("slot", "weapon"))
	var ld: Dictionary = get_slot_loadout(slot_idx)
	var prev: Variant = ld.get(eq_slot, {})
	if typeof(prev) == TYPE_DICTIONARY and not (prev as Dictionary).is_empty():
		inventory_gear.append(prev)
	ld[eq_slot] = item
	save_game()
	armory_changed.emit()
	return true


func unequip_item(slot_idx: int, equip_slot: String) -> bool:
	var ld: Dictionary = get_slot_loadout(slot_idx)
	var prev: Variant = ld.get(equip_slot, {})
	if typeof(prev) != TYPE_DICTIONARY or (prev as Dictionary).is_empty():
		return false
	inventory_gear.append(prev)
	ld.erase(equip_slot)
	save_game()
	armory_changed.emit()
	return true


func salvage_item(item_uid: int) -> Dictionary:
	var found_idx: int = -1
	for i in range(inventory_gear.size()):
		if int(inventory_gear[i].get("uid", -1)) == item_uid:
			found_idx = i
			break
	if found_idx < 0:
		return {}
	var item: Dictionary = inventory_gear[found_idx]
	inventory_gear.remove_at(found_idx)
	# Return any socketed gems & flair safely to inventory
	for g in item.get("gems", []):
		inventory_gems.append(String(g))
	var fl: String = String(item.get("flair", ""))
	if not fl.is_empty():
		inventory_flair.append(fl)
	var rdef: Dictionary = GameDatabase.get_rarity(String(item.get("rarity", "common")))
	var era_i: int = int(item.get("era", 0))
	var upg_l: int = int(item.get("upgrade_lvl", 0))
	var g_gain: float = floorf(float(rdef.get("salvage_gold", 12.0)) * pow(1.65, float(era_i)) * (1.0 + 0.35 * float(upg_l)))
	var mat_def: Dictionary = GameDatabase.get_material_for_era(era_i)
	var r_rank: int = int(rdef.get("rank", 1))
	var mat_cnt: int = 1 if r_rank <= 2 else (2 if r_rank <= 4 else 3)
	add_gold(g_gain)
	add_material(String(mat_def["id"]), mat_cnt)
	save_game()
	armory_changed.emit()
	return {"gold": g_gain, "mat_name": String(mat_def["name"]), "mat_count": mat_cnt}


func salvage_all_trash() -> Dictionary:
	var count: int = 0
	var total_gold: float = 0.0
	var total_mats: int = 0
	for i in range(inventory_gear.size() - 1, -1, -1):
		if String(inventory_gear[i].get("rarity", "common")) == "trash":
			var res: Dictionary = salvage_item(int(inventory_gear[i].get("uid", -1)))
			if not res.is_empty():
				count += 1
				total_gold += float(res["gold"])
				total_mats += int(res["mat_count"])
	return {"count": count, "gold": total_gold, "mats": total_mats}


func socket_gem_into_equipped(slot_idx: int, equip_slot: String, gem_id: String) -> bool:
	var item: Dictionary = get_equipped_gear(slot_idx, equip_slot)
	if item.is_empty():
		return false
	var g_idx: int = inventory_gems.find(gem_id)
	if g_idx < 0:
		return false
	var gems_arr: Array = item.get("gems", [])
	var max_slots: int = int(item.get("gem_slots", 0))
	if gems_arr.size() >= max_slots:
		return false
	var cost: float = 15.0
	if gold < cost:
		return false
	gold -= cost
	inventory_gems.remove_at(g_idx)
	gems_arr.append(gem_id)
	item["gems"] = gems_arr
	save_game()
	armory_changed.emit()
	return true


func unsocket_gem_from_equipped(slot_idx: int, equip_slot: String, gem_idx: int) -> bool:
	var item: Dictionary = get_equipped_gear(slot_idx, equip_slot)
	if item.is_empty():
		return false
	var gems_arr: Array = item.get("gems", [])
	if gem_idx < 0 or gem_idx >= gems_arr.size():
		return false
	var gid: String = String(gems_arr[gem_idx])
	gems_arr.remove_at(gem_idx)
	item["gems"] = gems_arr
	inventory_gems.append(gid)
	save_game()
	armory_changed.emit()
	return true


func socket_flair_into_equipped(slot_idx: int, equip_slot: String, flair_id: String) -> bool:
	var item: Dictionary = get_equipped_gear(slot_idx, equip_slot)
	if item.is_empty() or int(item.get("flair_slots", 0)) <= 0:
		return false
	var f_idx: int = inventory_flair.find(flair_id)
	if f_idx < 0:
		return false
	var cost: float = 20.0
	if gold < cost:
		return false
	gold -= cost
	inventory_flair.remove_at(f_idx)
	var prev_fl: String = String(item.get("flair", ""))
	if not prev_fl.is_empty():
		inventory_flair.append(prev_fl)
	item["flair"] = flair_id
	save_game()
	armory_changed.emit()
	return true


func unsocket_flair_from_equipped(slot_idx: int, equip_slot: String) -> bool:
	var item: Dictionary = get_equipped_gear(slot_idx, equip_slot)
	if item.is_empty():
		return false
	var prev_fl: String = String(item.get("flair", ""))
	if prev_fl.is_empty():
		return false
	item["flair"] = ""
	inventory_flair.append(prev_fl)
	save_game()
	armory_changed.emit()
	return true


func get_craft_gear_cost(era_idx: int) -> Dictionary:
	var e: int = clampi(era_idx, 0, GameDatabase.ERAS.size() - 1)
	var mat_def: Dictionary = GameDatabase.get_material_for_era(e)
	return {
		"gold": floorf(35.0 * pow(2.1, float(e))),
		"mat_id": String(mat_def["id"]),
		"mat_name": String(mat_def["name"]),
		"mat_count": 3 + e,
	}


func can_craft_gear(era_idx: int) -> bool:
	var c: Dictionary = get_craft_gear_cost(era_idx)
	return gold >= float(c["gold"]) and get_material_count(String(c["mat_id"])) >= int(c["mat_count"])


func craft_gear(slot: String, era_idx: int) -> Dictionary:
	if not can_craft_gear(era_idx):
		return {}
	var c: Dictionary = get_craft_gear_cost(era_idx)
	gold -= float(c["gold"])
	materials[String(c["mat_id"])] = maxi(0, get_material_count(String(c["mat_id"])) - int(c["mat_count"]))
	var min_r: String = "uncommon" if randf() < 0.55 else "common"
	var item: Dictionary = roll_gear_item(era_idx, slot, min_r)
	inventory_gear.append(item)
	save_game()
	armory_changed.emit()
	return item


func get_craft_gem_cost(era_idx: int) -> Dictionary:
	var e: int = clampi(era_idx, 0, GameDatabase.ERAS.size() - 1)
	var mat_def: Dictionary = GameDatabase.get_material_for_era(e)
	return {
		"gold": floorf(45.0 * pow(1.7, float(e))),
		"mat_id": String(mat_def["id"]),
		"mat_name": String(mat_def["name"]),
		"mat_count": 2,
	}


func can_craft_gem(era_idx: int) -> bool:
	var c: Dictionary = get_craft_gem_cost(era_idx)
	return gold >= float(c["gold"]) and get_material_count(String(c["mat_id"])) >= int(c["mat_count"])


func craft_random_gem(era_idx: int) -> String:
	if not can_craft_gem(era_idx):
		return ""
	var c: Dictionary = get_craft_gem_cost(era_idx)
	gold -= float(c["gold"])
	materials[String(c["mat_id"])] = maxi(0, get_material_count(String(c["mat_id"])) - int(c["mat_count"]))
	var keys: Array = GameDatabase.GEMS.keys()
	var gid: String = String(keys[randi() % keys.size()])
	inventory_gems.append(gid)
	save_game()
	armory_changed.emit()
	return gid


func get_craft_flair_cost(era_idx: int) -> Dictionary:
	var e: int = clampi(era_idx, 0, GameDatabase.ERAS.size() - 1)
	var mat_def: Dictionary = GameDatabase.get_material_for_era(e)
	return {
		"gold": floorf(65.0 * pow(1.7, float(e))),
		"mat_id": String(mat_def["id"]),
		"mat_name": String(mat_def["name"]),
		"mat_count": 3,
	}


func can_craft_flair(era_idx: int) -> bool:
	var c: Dictionary = get_craft_flair_cost(era_idx)
	return gold >= float(c["gold"]) and get_material_count(String(c["mat_id"])) >= int(c["mat_count"])


func craft_random_flair(era_idx: int) -> String:
	if not can_craft_flair(era_idx):
		return ""
	var c: Dictionary = get_craft_flair_cost(era_idx)
	gold -= float(c["gold"])
	materials[String(c["mat_id"])] = maxi(0, get_material_count(String(c["mat_id"])) - int(c["mat_count"]))
	var keys: Array = GameDatabase.FLAIRS.keys()
	var fid: String = String(keys[randi() % keys.size()])
	inventory_flair.append(fid)
	save_game()
	armory_changed.emit()
	return fid


func get_gear_upgrade_cost(item: Dictionary) -> float:
	if item.is_empty():
		return 999999.0
	var era_i: int = int(item.get("era", 0))
	var rdef: Dictionary = GameDatabase.get_rarity(String(item.get("rarity", "common")))
	var r_rank: int = int(rdef.get("rank", 1))
	var lvl: int = int(item.get("upgrade_lvl", 0))
	return maxf(15.0, floorf(20.0 * pow(1.55, float(era_i)) * (1.0 + 0.22 * float(r_rank)) * pow(1.48, float(lvl))))


func can_upgrade_equipped(slot_idx: int, equip_slot: String) -> bool:
	var item: Dictionary = get_equipped_gear(slot_idx, equip_slot)
	if item.is_empty():
		return false
	return gold >= get_gear_upgrade_cost(item)


func upgrade_equipped_gear(slot_idx: int, equip_slot: String) -> bool:
	var item: Dictionary = get_equipped_gear(slot_idx, equip_slot)
	if item.is_empty():
		return false
	var cost: float = get_gear_upgrade_cost(item)
	if gold < cost:
		return false
	gold -= cost
	item["upgrade_lvl"] = int(item.get("upgrade_lvl", 0)) + 1
	save_game()
	armory_changed.emit()
	return true


func get_item_stats(item: Dictionary) -> Dictionary:
	var out: Dictionary = {
		"atk_pct": 0.0, "hp_pct": 0.0, "spd_pct": 0.0,
		"crit_pct": 0.0, "crit_dmg": 0.0, "shield_pct": 0.0,
		"lifesteal": 0.0, "gold_pct": 0.0, "bio_pct": 0.0, "cdr_pct": 0.0,
	}
	if item.is_empty():
		return out
	var tpl: Dictionary = GameDatabase.get_gear_template(String(item.get("tpl_id", "")))
	if tpl.is_empty():
		return out
	var rdef: Dictionary = GameDatabase.get_rarity(String(item.get("rarity", "common")))
	var upg_lvl: int = int(item.get("upgrade_lvl", 0))
	var mult: float = float(rdef.get("stat_mult", 1.0)) * (1.0 + 0.15 * float(upg_lvl))
	for k in out.keys():
		if tpl.has(k):
			out[k] = float(out[k]) + float(tpl[k]) * mult
	for raw_g in item.get("gems", []):
		var gdef: Dictionary = GameDatabase.get_gem(String(raw_g))
		for k in out.keys():
			if gdef.has(k):
				out[k] = float(out[k]) + float(gdef[k])
	var fid: String = String(item.get("flair", ""))
	if not fid.is_empty():
		var fdef: Dictionary = GameDatabase.get_flair(fid)
		for k in out.keys():
			if fdef.has(k):
				out[k] = float(out[k]) + float(fdef[k])
	return out


func format_item_stats(item: Dictionary) -> String:
	var st: Dictionary = get_item_stats(item)
	var parts: Array[String] = []
	if float(st["atk_pct"]) > 0.001:
		parts.append("+%d%% ATK" % int(roundf(float(st["atk_pct"]) * 100.0)))
	if float(st["hp_pct"]) > 0.001:
		parts.append("+%d%% HP" % int(roundf(float(st["hp_pct"]) * 100.0)))
	if float(st["spd_pct"]) > 0.001:
		parts.append("+%d%% SPD" % int(roundf(float(st["spd_pct"]) * 100.0)))
	if float(st["shield_pct"]) > 0.001:
		parts.append("+%d%% Shield" % int(roundf(float(st["shield_pct"]) * 100.0)))
	if float(st["crit_pct"]) > 0.001:
		parts.append("+%d%% Crit" % int(roundf(float(st["crit_pct"]) * 100.0)))
	if float(st["crit_dmg"]) > 0.001:
		parts.append("+%d%% CritDMG" % int(roundf(float(st["crit_dmg"]) * 100.0)))
	if float(st["lifesteal"]) > 0.001:
		parts.append("+%d%% LS" % int(roundf(float(st["lifesteal"]) * 100.0)))
	if float(st["gold_pct"]) > 0.001:
		parts.append("+%d%% Gold" % int(roundf(float(st["gold_pct"]) * 100.0)))
	if float(st["bio_pct"]) > 0.001:
		parts.append("+%d%% Bio" % int(roundf(float(st["bio_pct"]) * 100.0)))
	if float(st["cdr_pct"]) > 0.001:
		parts.append("-%d%% CD" % int(roundf(float(st["cdr_pct"]) * 100.0)))
	return ", ".join(PackedStringArray(parts))


func get_slot_gear_bonuses(slot_idx: int) -> Dictionary:
	var total: Dictionary = {
		"atk_pct": 0.0, "hp_pct": 0.0, "spd_pct": 0.0,
		"crit_pct": 0.0, "crit_dmg": 0.0, "shield_pct": 0.0,
		"lifesteal": 0.0, "gold_pct": 0.0, "bio_pct": 0.0, "cdr_pct": 0.0,
	}
	if slot_idx < 0:
		return total
	for eq_slot in ["weapon", "armor", "trinket"]:
		var item: Dictionary = get_equipped_gear(slot_idx, eq_slot)
		if item.is_empty():
			continue
		var st: Dictionary = get_item_stats(item)
		for k in total.keys():
			total[k] = float(total[k]) + float(st[k])
	return total


func get_team_economy_gear_bonuses(active_slots: int) -> Dictionary:
	var gold_b: float = 0.0
	var bio_b: float = 0.0
	for i in range(maxi(1, active_slots)):
		var b: Dictionary = get_slot_gear_bonuses(i)
		gold_b += float(b["gold_pct"])
		bio_b += float(b["bio_pct"])
	return {"gold_pct": gold_b, "bio_pct": bio_b}


func get_gear_power_score(item: Dictionary) -> float:
	if item.is_empty():
		return -1.0
	var st: Dictionary = get_item_stats(item)
	var score: float = 0.0
	score += float(st["atk_pct"]) * 120.0
	score += float(st["hp_pct"]) * 100.0
	score += float(st["spd_pct"]) * 110.0
	score += float(st["crit_pct"]) * 180.0
	score += float(st["crit_dmg"]) * 60.0
	score += float(st["shield_pct"]) * 95.0
	score += float(st["lifesteal"]) * 180.0
	score += float(st["cdr_pct"]) * 130.0
	score += float(st["gold_pct"]) * 45.0
	score += float(st["bio_pct"]) * 45.0
	var open_gems: int = maxi(0, int(item.get("gem_slots", 0)) - (item.get("gems", []) as Array).size())
	var open_flair: int = 1 if (int(item.get("flair_slots", 0)) > 0 and String(item.get("flair", "")).is_empty()) else 0
	score += float(open_gems) * 12.0 + float(open_flair) * 10.0
	return score


func has_better_gear_for_slot(slot_idx: int) -> bool:
	for eq_slot in ["weapon", "armor", "trinket"]:
		var cur_score: float = get_gear_power_score(get_equipped_gear(slot_idx, eq_slot))
		for item in inventory_gear:
			if String(item.get("slot", "")) == eq_slot and get_gear_power_score(item) > cur_score + 0.01:
				return true
	return false


func equip_best_for_slot(slot_idx: int) -> int:
	var changed: int = 0
	for eq_slot in ["weapon", "armor", "trinket"]:
		var cur_item: Dictionary = get_equipped_gear(slot_idx, eq_slot)
		var best_score: float = get_gear_power_score(cur_item)
		var best_uid: int = -1
		for item in inventory_gear:
			if String(item.get("slot", "")) != eq_slot:
				continue
			var sc: float = get_gear_power_score(item)
			if sc > best_score + 0.01:
				best_score = sc
				best_uid = int(item.get("uid", -1))
		if best_uid >= 0:
			if equip_item(slot_idx, best_uid):
				changed += 1
	return changed


func equip_best_all_slots(slot_count: int) -> int:
	var total_changed: int = 0
	var count: int = clampi(slot_count, 1, 8)
	for i in range(count):
		total_changed += equip_best_for_slot(i)
	return total_changed


func save_game() -> void:
	_last_saved_unix = int(Time.get_unix_time_from_system())
	var payload: Dictionary = {
		"version": 1,
		"chronons": chronons,
		"total_chronons_earned": total_chronons_earned,
		"gold": gold,
		"materials": materials,
		"inventory_gear": inventory_gear,
		"inventory_gems": inventory_gems,
		"inventory_flair": inventory_flair,
		"equipped_loadouts": equipped_loadouts,
		"next_gear_uid": next_gear_uid,
		"total_runs": total_runs,
		"generation": generation,
		"total_unit_deaths": total_unit_deaths,
		"era_wipes": era_wipes,
		"best_wave": best_wave,
		"highest_era_unlocked": highest_era_unlocked,
		"highest_boss_era_beaten": highest_boss_era_beaten,
		"best_chronons_per_min": best_chronons_per_min,
		"meta_levels": meta_levels,
		"speed_index": speed_index,
		"auto_skill_enabled": auto_skill_enabled,
		"auto_draft_enabled": auto_draft_enabled,
		"auto_upgrade_enabled": auto_upgrade_enabled,
		"auto_restart_enabled": auto_restart_enabled,
		"draft_priority": draft_priority,
		"start_era": start_era,
		"popup_auto_delay": popup_auto_delay,
		"music_enabled": music_enabled,
		"sfx_enabled": sfx_enabled,
		"music_volume": music_volume,
		"sfx_volume": sfx_volume,
		"last_saved_unix": _last_saved_unix,
	}
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload, "\t"))
		f.close()


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var text: String = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed
	chronons = float(data.get("chronons", 0.0))
	total_chronons_earned = float(data.get("total_chronons_earned", 0.0))
	gold = float(data.get("gold", 0.0))
	var saved_mats: Variant = data.get("materials", {})
	if typeof(saved_mats) == TYPE_DICTIONARY:
		materials = saved_mats
	inventory_gear.clear()
	var saved_gear: Variant = data.get("inventory_gear", [])
	if typeof(saved_gear) == TYPE_ARRAY:
		for g in saved_gear:
			if typeof(g) == TYPE_DICTIONARY:
				inventory_gear.append(g)
	inventory_gems.clear()
	var saved_gems: Variant = data.get("inventory_gems", [])
	if typeof(saved_gems) == TYPE_ARRAY:
		for gm in saved_gems:
			inventory_gems.append(String(gm))
	inventory_flair.clear()
	var saved_flair: Variant = data.get("inventory_flair", [])
	if typeof(saved_flair) == TYPE_ARRAY:
		for fl in saved_flair:
			inventory_flair.append(String(fl))
	var saved_eq: Variant = data.get("equipped_loadouts", {})
	if typeof(saved_eq) == TYPE_DICTIONARY:
		equipped_loadouts = saved_eq
	next_gear_uid = maxi(1, int(data.get("next_gear_uid", 1)))
	total_runs = int(data.get("total_runs", 0))
	generation = maxi(1, int(data.get("generation", 1)))
	total_unit_deaths = maxi(0, int(data.get("total_unit_deaths", 0)))
	var saved_wipes: Variant = data.get("era_wipes", {})
	if typeof(saved_wipes) == TYPE_DICTIONARY:
		era_wipes = saved_wipes
	best_wave = int(data.get("best_wave", 1))
	highest_era_unlocked = clampi(int(data.get("highest_era_unlocked", 0)), 0, GameDatabase.ERAS.size() - 1)
	highest_boss_era_beaten = int(data.get("highest_boss_era_beaten", -1))
	# Keep highest_era_unlocked synchronized with researched Epoch Breakthrough nodes
	highest_era_unlocked = get_max_researched_era()
	best_chronons_per_min = float(data.get("best_chronons_per_min", 0.0))
	var saved_meta: Variant = data.get("meta_levels", {})
	if typeof(saved_meta) == TYPE_DICTIONARY:
		meta_levels = saved_meta
	speed_index = clampi(int(data.get("speed_index", 0)), 0, get_max_speed_index())
	auto_skill_enabled = bool(data.get("auto_skill_enabled", false))
	auto_draft_enabled = bool(data.get("auto_draft_enabled", false))
	auto_upgrade_enabled = bool(data.get("auto_upgrade_enabled", false))
	auto_restart_enabled = bool(data.get("auto_restart_enabled", false))
	draft_priority = String(data.get("draft_priority", "balanced"))
	start_era = clampi(int(data.get("start_era", 0)), 0, highest_era_unlocked)
	popup_auto_delay = clampf(float(data.get("popup_auto_delay", 8.0)), 3.0, 20.0)
	music_enabled = bool(data.get("music_enabled", true))
	sfx_enabled = bool(data.get("sfx_enabled", true))
	music_volume = clampf(float(data.get("music_volume", 0.75)), 0.0, 1.0)
	sfx_volume = clampf(float(data.get("sfx_volume", 0.80)), 0.0, 1.0)

	# Compute offline earnings (capped at 8 hours, scaled by Chrono Vault efficiency)
	var saved_unix: int = int(data.get("last_saved_unix", 0))
	var now_unix: int = int(Time.get_unix_time_from_system())
	if saved_unix > 0 and best_chronons_per_min > 0.0 and now_unix > saved_unix:
		var elapsed: int = mini(now_unix - saved_unix, 8 * 3600)
		if elapsed >= 60:
			var earned: float = floorf((float(elapsed) / 60.0) * best_chronons_per_min * get_offline_efficiency())
			if earned >= 1.0:
				offline_seconds = elapsed
				offline_chronons_earned = earned
				chronons += earned
				total_chronons_earned += earned
				save_game()

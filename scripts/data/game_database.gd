class_name GameDatabase
extends RefCounted

## Central data registry for all 6 Eras, Player Units, Enemies, Bosses,
## Synergy Traits, Roguelike Relics, and Temporal Archive Meta-Upgrades.

const ERA_WAVE_COUNTS: Array[int] = [15, 25, 40, 60, 85, 120]

const TRAITS: Dictionary = {
	"primal": {
		"name": "Primal",
		"color": Color(0.95, 0.56, 0.22),
		"desc_2": "2+: +18% Lifesteal & +25% Berserk Speed (<60% HP)",
		"desc_4": "4+: +35% Lifesteal & +55% Berserk Speed (<60% HP)",
	},
	"tech": {
		"name": "Tech",
		"color": Color(0.22, 0.82, 0.96),
		"desc_2": "2+: +20% Crit Chance & +55% Crit Damage",
		"desc_4": "4+: +40% Crit Chance, +115% Crit DMG & Spark Crits",
	},
	"shield": {
		"name": "Shield",
		"color": Color(0.35, 0.62, 1.0),
		"desc_2": "2+: Start wave with 28% Max HP Energy Shield",
		"desc_4": "4+: 60% Max HP Shield + 4%/s Shield Regen",
	},
	"psionic": {
		"name": "Psionic",
		"color": Color(0.86, 0.42, 0.98),
		"desc_2": "2+: 28% chance to Chain-Zap another foe (55% DMG)",
		"desc_4": "4+: 55% Chain-Zap to 2 foes + 0.6s Stun",
	},
	"swarm": {
		"name": "Swarm",
		"color": Color(0.36, 0.90, 0.48),
		"desc_2": "2+: +20% Attack Speed to entire squad",
		"desc_4": "4+: +45% Attack Speed & 22% Double-Strike",
	},
}

const ERAS: Array[Dictionary] = [
	{
		"index": 0,
		"id": "paleolithic",
		"name": "Era I: Paleolithic Dawn",
		"short_name": "Paleolithic",
		"subtitle": "Club, Flint & First Fire",
		"sky_top": Color(0.22, 0.12, 0.08),
		"sky_bottom": Color(0.55, 0.30, 0.16),
		"ground_top": Color(0.28, 0.34, 0.18),
		"ground_bottom": Color(0.18, 0.14, 0.09),
		"accent": Color(0.96, 0.62, 0.24),
		"skill_name": "Primal Warcry",
		"skill_desc": "Squad gains +65% ATK Speed for 5s and heals 22% HP.",
		"skill_cooldown": 14.0,
		"skill_type": "warcry",
	},
	{
		"index": 1,
		"id": "bronze_iron",
		"name": "Era II: Bronze & Iron",
		"short_name": "Bronze Age",
		"subtitle": "Shield Walls & Solar Oracles",
		"sky_top": Color(0.16, 0.22, 0.34),
		"sky_bottom": Color(0.76, 0.56, 0.30),
		"ground_top": Color(0.56, 0.46, 0.28),
		"ground_bottom": Color(0.34, 0.26, 0.16),
		"accent": Color(0.95, 0.78, 0.32),
		"skill_name": "Arrow Volley",
		"skill_desc": "Rain flaming arrows across all enemies & shield allies.",
		"skill_cooldown": 13.0,
		"skill_type": "volley",
	},
	{
		"index": 2,
		"id": "medieval",
		"name": "Era III: Arcane Medieval",
		"short_name": "Medieval",
		"subtitle": "Steel Knights & Alchemical Fire",
		"sky_top": Color(0.12, 0.11, 0.24),
		"sky_bottom": Color(0.34, 0.24, 0.44),
		"ground_top": Color(0.26, 0.28, 0.30),
		"ground_bottom": Color(0.15, 0.16, 0.19),
		"accent": Color(0.78, 0.58, 0.98),
		"skill_name": "Trebuchet Barrage",
		"skill_desc": "Hurl massive flaming boulders to crush & ignite enemies.",
		"skill_cooldown": 13.0,
		"skill_type": "trebuchet",
	},
	{
		"index": 3,
		"id": "industrial",
		"name": "Era IV: Industrial Atomic",
		"short_name": "Industrial",
		"subtitle": "Steam Walkers & Tesla Coils",
		"sky_top": Color(0.10, 0.16, 0.18),
		"sky_bottom": Color(0.38, 0.30, 0.22),
		"ground_top": Color(0.24, 0.25, 0.27),
		"ground_bottom": Color(0.12, 0.13, 0.15),
		"accent": Color(0.95, 0.50, 0.22),
		"skill_name": "Artillery Overdrive",
		"skill_desc": "Explosive artillery shells + 4s squad overdrive.",
		"skill_cooldown": 12.0,
		"skill_type": "artillery",
	},
	{
		"index": 4,
		"id": "spacefaring",
		"name": "Era V: Orbital Frontier",
		"short_name": "Space Age",
		"subtitle": "Exo-Suits & Pulse Lasers",
		"sky_top": Color(0.03, 0.05, 0.12),
		"sky_bottom": Color(0.08, 0.16, 0.30),
		"ground_top": Color(0.20, 0.24, 0.32),
		"ground_bottom": Color(0.10, 0.12, 0.18),
		"accent": Color(0.24, 0.84, 0.98),
		"skill_name": "Orbital Ion Beam",
		"skill_desc": "Sweep a high-energy orbital ion beam across all foes.",
		"skill_cooldown": 11.0,
		"skill_type": "orbital",
	},
	{
		"index": 5,
		"id": "star_trek",
		"name": "Era VI: Galactic Federation",
		"short_name": "Far Future",
		"subtitle": "Phasers, Psionics & Warp Entities",
		"sky_top": Color(0.04, 0.02, 0.14),
		"sky_bottom": Color(0.16, 0.08, 0.32),
		"ground_top": Color(0.14, 0.18, 0.32),
		"ground_bottom": Color(0.07, 0.09, 0.18),
		"accent": Color(0.96, 0.80, 0.34),
		"skill_name": "Starship Phaser Salvo",
		"skill_desc": "Overhead starship fires phasers & quantum torpedoes + full shields!",
		"skill_cooldown": 10.0,
		"skill_type": "phaser_salvo",
	},
]

const PLAYER_UNITS: Dictionary = {
	# --- ERA 0: PALEOLITHIC ---
	"neanderthal_club": {
		"id": "neanderthal_club",
		"name": "Club Neanderthal",
		"era": 0,
		"role": "front",
		"traits": ["primal"],
		"hp": 120.0,
		"atk": 16.0,
		"atk_speed": 1.05,
		"range": 62.0,
		"move_speed": 95.0,
		"projectile": "melee",
		"color": Color(0.84, 0.56, 0.38),
		"accent": Color(0.55, 0.32, 0.14),
		"visual": "neanderthal",
		"desc": "Sturdy caveman swinging a heavy oak club.",
	},
	"rock_slinger": {
		"id": "rock_slinger",
		"name": "Flint Slinger",
		"era": 0,
		"role": "mid",
		"traits": ["primal", "swarm"],
		"hp": 76.0,
		"atk": 14.0,
		"atk_speed": 1.25,
		"range": 230.0,
		"move_speed": 100.0,
		"projectile": "rock",
		"color": Color(0.80, 0.54, 0.36),
		"accent": Color(0.62, 0.64, 0.68),
		"visual": "slinger",
		"desc": "Hurls sharp flint stones rapidly from mid-range.",
	},
	"fire_shaman": {
		"id": "fire_shaman",
		"name": "Ember Shaman",
		"era": 0,
		"role": "back",
		"traits": ["primal", "psionic"],
		"hp": 72.0,
		"atk": 15.0,
		"atk_speed": 0.95,
		"range": 280.0,
		"move_speed": 90.0,
		"projectile": "fireball",
		"heal_ratio": 0.22,
		"color": Color(0.92, 0.44, 0.20),
		"accent": Color(1.0, 0.80, 0.25),
		"visual": "shaman",
		"desc": "Throws sacred embers and mends wounded tribe mates.",
	},
	"bone_hunter": {
		"id": "bone_hunter",
		"name": "Bone-Spear Hunter",
		"era": 0,
		"role": "front",
		"traits": ["primal", "swarm"],
		"hp": 138.0,
		"atk": 22.0,
		"atk_speed": 1.30,
		"range": 74.0,
		"move_speed": 112.0,
		"projectile": "melee",
		"color": Color(0.76, 0.48, 0.30),
		"accent": Color(0.92, 0.88, 0.74),
		"visual": "phalanx",
		"desc": "Advanced Paleolithic hunter wielding a sharp bone-tipped spear.",
	},
	"cave_totemist": {
		"id": "cave_totemist",
		"name": "Stone Totemist",
		"era": 0,
		"role": "back",
		"traits": ["shield", "psionic"],
		"hp": 84.0,
		"atk": 13.0,
		"atk_speed": 1.0,
		"range": 270.0,
		"move_speed": 88.0,
		"projectile": "solar",
		"shield_grant": 0.18,
		"color": Color(0.60, 0.66, 0.72),
		"accent": Color(0.42, 0.84, 0.92),
		"visual": "oracle",
		"desc": "Tribal mystic projecting ancestral stone wards and spirit bolts.",
	},
	# --- ERA 1: BRONZE & IRON ---
	"phalanx_guard": {
		"id": "phalanx_guard",
		"name": "Bronze Phalanx",
		"era": 1,
		"role": "front",
		"traits": ["shield", "primal"],
		"hp": 250.0,
		"atk": 28.0,
		"atk_speed": 1.0,
		"range": 68.0,
		"move_speed": 90.0,
		"projectile": "melee",
		"color": Color(0.82, 0.64, 0.28),
		"accent": Color(0.82, 0.20, 0.20),
		"visual": "phalanx",
		"desc": "Armored spearman with a gleaming bronze tower shield.",
	},
	"war_chariot": {
		"id": "war_chariot",
		"name": "Chariot Archer",
		"era": 1,
		"role": "mid",
		"traits": ["tech", "swarm"],
		"hp": 165.0,
		"atk": 25.0,
		"atk_speed": 1.45,
		"range": 265.0,
		"move_speed": 120.0,
		"projectile": "arrow",
		"color": Color(0.86, 0.72, 0.36),
		"accent": Color(0.52, 0.34, 0.16),
		"visual": "chariot",
		"desc": "Swift bronze-wheeled archer loosing rapid volleys.",
	},
	"oracle_priest": {
		"id": "oracle_priest",
		"name": "Sun Oracle",
		"era": 1,
		"role": "back",
		"traits": ["psionic", "shield"],
		"hp": 150.0,
		"atk": 30.0,
		"atk_speed": 1.0,
		"range": 305.0,
		"move_speed": 92.0,
		"projectile": "solar",
		"heal_ratio": 0.25,
		"color": Color(0.98, 0.88, 0.46),
		"accent": Color(0.36, 0.78, 0.98),
		"visual": "oracle",
		"desc": "Channels focused solar beams and restores allies.",
	},
	# --- ERA 2: MEDIEVAL ---
	"iron_paladin": {
		"id": "iron_paladin",
		"name": "Iron Paladin",
		"era": 2,
		"role": "front",
		"traits": ["shield"],
		"hp": 520.0,
		"atk": 56.0,
		"atk_speed": 1.0,
		"range": 72.0,
		"move_speed": 92.0,
		"projectile": "melee",
		"cleave": true,
		"color": Color(0.74, 0.78, 0.86),
		"accent": Color(0.32, 0.56, 0.98),
		"visual": "paladin",
		"desc": "Plate-armored knight with sweeping greatsword cleave.",
	},
	"arbalest": {
		"id": "arbalest",
		"name": "Heavy Arbalest",
		"era": 2,
		"role": "mid",
		"traits": ["tech"],
		"hp": 310.0,
		"atk": 68.0,
		"atk_speed": 1.15,
		"range": 295.0,
		"move_speed": 96.0,
		"projectile": "bolt",
		"color": Color(0.45, 0.50, 0.62),
		"accent": Color(0.95, 0.72, 0.24),
		"visual": "arbalest",
		"desc": "High-impact steel crossbow bolts with deadly precision.",
	},
	"alchemist": {
		"id": "alchemist",
		"name": "Arcane Alchemist",
		"era": 2,
		"role": "back",
		"traits": ["tech", "psionic"],
		"hp": 295.0,
		"atk": 58.0,
		"atk_speed": 1.05,
		"range": 310.0,
		"move_speed": 94.0,
		"projectile": "flask",
		"splash": 72.0,
		"color": Color(0.32, 0.88, 0.52),
		"accent": Color(0.76, 0.42, 0.96),
		"visual": "alchemist",
		"desc": "Lobs volatile arcane flasks dealing splash damage.",
	},
	# --- ERA 3: INDUSTRIAL / ATOMIC ---
	"steam_walker": {
		"id": "steam_walker",
		"name": "Steam Juggernaut",
		"era": 3,
		"role": "front",
		"traits": ["tech", "shield"],
		"hp": 1120.0,
		"atk": 112.0,
		"atk_speed": 0.95,
		"range": 76.0,
		"move_speed": 84.0,
		"projectile": "melee",
		"cleave": true,
		"color": Color(0.76, 0.56, 0.30),
		"accent": Color(0.98, 0.48, 0.16),
		"visual": "steam_walker",
		"desc": "Brass-plated steam mech delivering seismic piston slams.",
	},
	"trench_gunner": {
		"id": "trench_gunner",
		"name": "Gatling Trooper",
		"era": 3,
		"role": "mid",
		"traits": ["tech", "swarm"],
		"hp": 640.0,
		"atk": 64.0,
		"atk_speed": 2.15,
		"range": 310.0,
		"move_speed": 98.0,
		"projectile": "bullet",
		"color": Color(0.42, 0.48, 0.38),
		"accent": Color(0.98, 0.84, 0.32),
		"visual": "gunner",
		"desc": "Unleashes a relentless hail of brass-jacketed rounds.",
	},
	"tesla_medic": {
		"id": "tesla_medic",
		"name": "Tesla Field Medic",
		"era": 3,
		"role": "back",
		"traits": ["tech", "psionic"],
		"hp": 610.0,
		"atk": 110.0,
		"atk_speed": 1.1,
		"range": 325.0,
		"move_speed": 96.0,
		"projectile": "lightning",
		"heal_ratio": 0.30,
		"color": Color(0.32, 0.78, 0.96),
		"accent": Color(0.92, 0.96, 1.0),
		"visual": "tesla",
		"desc": "Arcs high-voltage coils at foes while revitalizing allies.",
	},
	# --- ERA 4: SPACEFARING ---
	"exo_vanguard": {
		"id": "exo_vanguard",
		"name": "Exo-Armor Vanguard",
		"era": 4,
		"role": "front",
		"traits": ["tech", "shield"],
		"hp": 2450.0,
		"atk": 245.0,
		"atk_speed": 1.1,
		"range": 80.0,
		"move_speed": 106.0,
		"projectile": "melee",
		"cleave": true,
		"color": Color(0.34, 0.74, 0.96),
		"accent": Color(0.94, 0.98, 1.0),
		"visual": "exo_vanguard",
		"desc": "Powered orbital exo-suit wielding a plasma edge.",
	},
	"laser_marine": {
		"id": "laser_marine",
		"name": "Pulse Laser Marine",
		"era": 4,
		"role": "mid",
		"traits": ["tech", "swarm"],
		"hp": 1350.0,
		"atk": 175.0,
		"atk_speed": 1.75,
		"range": 345.0,
		"move_speed": 108.0,
		"projectile": "laser",
		"color": Color(0.24, 0.88, 0.98),
		"accent": Color(0.18, 0.34, 0.58),
		"visual": "laser_marine",
		"desc": "Precision pulse rifle firing rapid cyan laser bolts.",
	},
	"repair_drone": {
		"id": "repair_drone",
		"name": "Aegis Repair Drone",
		"era": 4,
		"role": "back",
		"traits": ["tech", "shield"],
		"hp": 1280.0,
		"atk": 200.0,
		"atk_speed": 1.2,
		"range": 340.0,
		"move_speed": 115.0,
		"projectile": "laser",
		"heal_ratio": 0.34,
		"shield_grant": 0.16,
		"color": Color(0.45, 0.92, 0.84),
		"accent": Color(0.20, 0.56, 0.96),
		"visual": "drone",
		"desc": "Autonomous orb projecting shields & nano-repairs.",
	},
	# --- ERA 5: STAR TREK FAR FUTURE ---
	"bio_vanguard": {
		"id": "bio_vanguard",
		"name": "Krellian Vanguard",
		"era": 5,
		"role": "front",
		"traits": ["primal", "shield"],
		"hp": 5600.0,
		"atk": 560.0,
		"atk_speed": 1.2,
		"range": 86.0,
		"move_speed": 116.0,
		"projectile": "melee",
		"cleave": true,
		"color": Color(0.78, 0.28, 0.34),
		"accent": Color(0.32, 0.92, 1.0),
		"visual": "krellian",
		"desc": "Ridged-brow alien warrior with a glowing plasma crescent blade.",
	},
	"phaser_captain": {
		"id": "phaser_captain",
		"name": "Starfleet Tactician",
		"era": 5,
		"role": "mid",
		"traits": ["tech", "shield"],
		"hp": 3200.0,
		"atk": 470.0,
		"atk_speed": 1.65,
		"range": 370.0,
		"move_speed": 114.0,
		"projectile": "phaser",
		"color": Color(0.96, 0.78, 0.22),
		"accent": Color(0.14, 0.16, 0.24),
		"visual": "starfleet",
		"desc": "Federation officer firing searing continuous phaser beams.",
	},
	"psionic_squid": {
		"id": "psionic_squid",
		"name": "Telepathic Cephalopod",
		"era": 5,
		"role": "back",
		"traits": ["psionic", "swarm"],
		"hp": 2950.0,
		"atk": 440.0,
		"atk_speed": 1.45,
		"range": 380.0,
		"move_speed": 116.0,
		"projectile": "psionic",
		"splash": 88.0,
		"color": Color(0.76, 0.40, 0.98),
		"accent": Color(0.32, 0.96, 0.88),
		"visual": "cephalopod",
		"desc": "Bioluminescent star-being unleashing psychic shockwaves.",
	},
	"warp_weaver": {
		"id": "warp_weaver",
		"name": "Ascended Warp-Entity",
		"era": 5,
		"role": "back",
		"traits": ["psionic", "tech"],
		"hp": 3300.0,
		"atk": 520.0,
		"atk_speed": 1.35,
		"range": 395.0,
		"move_speed": 122.0,
		"projectile": "quantum",
		"heal_ratio": 0.36,
		"shield_grant": 0.20,
		"splash": 75.0,
		"color": Color(0.56, 0.88, 1.0),
		"accent": Color(0.98, 0.86, 0.42),
		"visual": "warp_entity",
		"desc": "Transcendent being weaving quantum rifts and deflector shields.",
	},
	# --- UNLOCKABLE ROGUE CLASS (MELEE ASSASSINS — UNLOCK VIA SKILL TREE) ---
	"flint_stalker": {
		"id": "flint_stalker",
		"name": "Flint Stalker",
		"era": 0,
		"role": "rogue",
		"req_meta": "unlock_rogue",
		"traits": ["primal", "swarm"],
		"hp": 96.0,
		"atk": 24.0,
		"atk_speed": 1.55,
		"range": 66.0,
		"move_speed": 128.0,
		"projectile": "melee",
		"color": Color(0.74, 0.30, 0.32),
		"accent": Color(0.98, 0.72, 0.28),
		"visual": "rogue",
		"desc": "MELEE Rogue. Fast ambush hunter slashing with twin jagged flint blades.",
	},
	"bronze_assassin": {
		"id": "bronze_assassin",
		"name": "Bronze Shadowblade",
		"era": 1,
		"role": "rogue",
		"req_meta": "unlock_rogue",
		"traits": ["primal", "swarm"],
		"hp": 205.0,
		"atk": 44.0,
		"atk_speed": 1.65,
		"range": 70.0,
		"move_speed": 132.0,
		"projectile": "melee",
		"color": Color(0.84, 0.46, 0.24),
		"accent": Color(1.0, 0.80, 0.30),
		"visual": "rogue",
		"desc": "MELEE Rogue. Twin curved bronze daggers built for lethal high-crit flurries.",
	},
	"nightblade_rogue": {
		"id": "nightblade_rogue",
		"name": "Guild Nightblade",
		"era": 2,
		"role": "rogue",
		"req_meta": "unlock_rogue",
		"traits": ["swarm", "tech"],
		"hp": 410.0,
		"atk": 92.0,
		"atk_speed": 1.75,
		"range": 74.0,
		"move_speed": 138.0,
		"projectile": "melee",
		"color": Color(0.32, 0.24, 0.46),
		"accent": Color(0.96, 0.30, 0.44),
		"visual": "rogue",
		"desc": "MELEE Rogue. Cloaked assassin darting into combat with wicked twin stilettos.",
	},
	"clockwork_cutthroat": {
		"id": "clockwork_cutthroat",
		"name": "Clockwork Cutthroat",
		"era": 3,
		"role": "rogue",
		"req_meta": "unlock_rogue",
		"traits": ["tech", "swarm"],
		"hp": 860.0,
		"atk": 182.0,
		"atk_speed": 1.85,
		"range": 76.0,
		"move_speed": 140.0,
		"projectile": "melee",
		"color": Color(0.62, 0.42, 0.24),
		"accent": Color(1.0, 0.56, 0.20),
		"visual": "rogue",
		"desc": "MELEE Rogue. Spring-loaded brass wrist blades spinning at terrifying speed.",
	},
	"phase_assassin": {
		"id": "phase_assassin",
		"name": "Phase-Blink Assassin",
		"era": 4,
		"role": "rogue",
		"req_meta": "unlock_rogue",
		"traits": ["tech", "psionic"],
		"hp": 1850.0,
		"atk": 385.0,
		"atk_speed": 1.95,
		"range": 82.0,
		"move_speed": 146.0,
		"projectile": "melee",
		"color": Color(0.24, 0.72, 0.96),
		"accent": Color(0.98, 0.32, 0.62),
		"visual": "rogue",
		"desc": "MELEE Rogue. Phased stealth operative slicing straight through enemy lines.",
	},
	"cloak_operative": {
		"id": "cloak_operative",
		"name": "Section-9 Operative",
		"era": 5,
		"role": "rogue",
		"req_meta": "unlock_rogue",
		"traits": ["psionic", "swarm"],
		"hp": 4200.0,
		"atk": 840.0,
		"atk_speed": 2.05,
		"range": 88.0,
		"move_speed": 152.0,
		"projectile": "melee",
		"color": Color(0.86, 0.28, 0.52),
		"accent": Color(0.32, 0.96, 1.0),
		"visual": "rogue",
		"desc": "MELEE Rogue. Cloaked far-future spy wielding resonant plasma daggers.",
	},
	# --- UNLOCKABLE MAGE CLASS (RANGED AOE CASTERS — UNLOCK VIA SKILL TREE) ---
	"ash_mystic": {
		"id": "ash_mystic",
		"name": "Ash-Fire Mystic",
		"era": 0,
		"role": "mage",
		"req_meta": "unlock_mage",
		"traits": ["primal", "psionic"],
		"hp": 74.0,
		"atk": 20.0,
		"atk_speed": 1.05,
		"range": 295.0,
		"move_speed": 90.0,
		"projectile": "fireball",
		"splash": 68.0,
		"color": Color(0.86, 0.36, 0.88),
		"accent": Color(1.0, 0.56, 0.18),
		"visual": "mage",
		"desc": "RANGED Mage. Conjures splashing volcanic ash fireballs from the backline.",
	},
	"sun_pyromancer": {
		"id": "sun_pyromancer",
		"name": "Helios Pyromancer",
		"era": 1,
		"role": "mage",
		"req_meta": "unlock_mage",
		"traits": ["psionic", "shield"],
		"hp": 155.0,
		"atk": 38.0,
		"atk_speed": 1.12,
		"range": 315.0,
		"move_speed": 92.0,
		"projectile": "solar",
		"splash": 76.0,
		"color": Color(0.98, 0.70, 0.22),
		"accent": Color(0.84, 0.44, 1.0),
		"visual": "mage",
		"desc": "RANGED Mage. Calls down blazing bronze-age solar flares that scorch packs.",
	},
	"archmage": {
		"id": "archmage",
		"name": "High Archmage",
		"era": 2,
		"role": "mage",
		"req_meta": "unlock_mage",
		"traits": ["psionic", "tech"],
		"hp": 315.0,
		"atk": 82.0,
		"atk_speed": 1.18,
		"range": 335.0,
		"move_speed": 94.0,
		"projectile": "psionic",
		"splash": 86.0,
		"color": Color(0.56, 0.32, 0.98),
		"accent": Color(0.36, 0.92, 1.0),
		"visual": "mage",
		"desc": "RANGED Mage. Master spellcaster bombarding whole waves with arcane meteors.",
	},
	"aether_arcanist": {
		"id": "aether_arcanist",
		"name": "Aether Stormweaver",
		"era": 3,
		"role": "mage",
		"req_meta": "unlock_mage",
		"traits": ["tech", "psionic"],
		"hp": 660.0,
		"atk": 168.0,
		"atk_speed": 1.24,
		"range": 350.0,
		"move_speed": 96.0,
		"projectile": "lightning",
		"splash": 94.0,
		"color": Color(0.32, 0.84, 1.0),
		"accent": Color(0.92, 0.46, 1.0),
		"visual": "mage",
		"desc": "RANGED Mage. Channels industrial Tesla-arcane lightning storms across foes.",
	},
	"nova_psion": {
		"id": "nova_psion",
		"name": "Supernova Psion",
		"era": 4,
		"role": "mage",
		"req_meta": "unlock_mage",
		"traits": ["psionic", "tech"],
		"hp": 1420.0,
		"atk": 355.0,
		"atk_speed": 1.30,
		"range": 370.0,
		"move_speed": 106.0,
		"projectile": "quantum",
		"splash": 102.0,
		"color": Color(0.76, 0.42, 1.0),
		"accent": Color(0.32, 0.98, 0.92),
		"visual": "mage",
		"desc": "RANGED Mage. Detonates miniature star-flares inside enemy squads.",
	},
	"subspace_magus": {
		"id": "subspace_magus",
		"name": "Subspace Arch-Magus",
		"era": 5,
		"role": "mage",
		"req_meta": "unlock_mage",
		"traits": ["psionic", "shield"],
		"hp": 3250.0,
		"atk": 760.0,
		"atk_speed": 1.36,
		"range": 395.0,
		"move_speed": 116.0,
		"projectile": "quantum",
		"splash": 112.0,
		"color": Color(0.46, 0.86, 1.0),
		"accent": Color(1.0, 0.82, 0.30),
		"visual": "mage",
		"desc": "RANGED Mage. Far-future arcane savant collapsing waves in quantum rifts.",
	},
}

const ENEMY_POOLS: Dictionary = {
	0: [
		{"id": "cave_wolf", "name": "Cave Wolf", "era": 0, "role": "front", "hp": 58.0, "atk": 9.0, "atk_speed": 1.2, "range": 56.0, "move_speed": 115.0, "projectile": "melee", "color": Color(0.58, 0.50, 0.44), "accent": Color(0.95, 0.90, 0.82), "visual": "beast", "desc": "Fast prehistoric predator. Technically a very bad boy—do not pet."},
		{"id": "rival_hunter", "name": "Rival Clubber", "era": 0, "role": "front", "hp": 78.0, "atk": 11.0, "atk_speed": 0.95, "range": 60.0, "move_speed": 94.0, "projectile": "melee", "color": Color(0.70, 0.42, 0.32), "accent": Color(0.45, 0.25, 0.14), "visual": "neanderthal", "desc": "Heavy melee brawler. Insists his clan invented 'big stick' first."},
		{"id": "bone_thrower", "name": "Bone Thrower", "era": 0, "role": "mid", "hp": 52.0, "atk": 10.0, "atk_speed": 1.05, "range": 210.0, "move_speed": 92.0, "projectile": "rock", "color": Color(0.68, 0.44, 0.34), "accent": Color(0.92, 0.90, 0.82), "visual": "slinger", "desc": "Ranged skirmisher. Enthusiastic about recycling yesterday's dinner."},
	],
	1: [
		{"id": "bronze_raider", "name": "Bronze Raider", "era": 1, "role": "front", "hp": 145.0, "atk": 20.0, "atk_speed": 1.05, "range": 64.0, "move_speed": 96.0, "projectile": "melee", "color": Color(0.74, 0.48, 0.24), "accent": Color(0.86, 0.26, 0.22), "visual": "phalanx", "desc": "Armored spearman. Paid in goats and surprisingly motivated."},
		{"id": "desert_archer", "name": "Raider Archer", "era": 1, "role": "mid", "hp": 105.0, "atk": 19.0, "atk_speed": 1.15, "range": 240.0, "move_speed": 95.0, "projectile": "arrow", "color": Color(0.78, 0.58, 0.32), "accent": Color(0.42, 0.22, 0.14), "visual": "chariot", "desc": "Mobile chariot marksman. Never yields in roundabout traffic."},
		{"id": "war_hound", "name": "Armored Hound", "era": 1, "role": "front", "hp": 120.0, "atk": 22.0, "atk_speed": 1.35, "range": 58.0, "move_speed": 122.0, "projectile": "melee", "color": Color(0.62, 0.46, 0.28), "accent": Color(0.92, 0.72, 0.32), "visual": "beast", "desc": "Bronze-plated war beast. Still chases chariots when off duty."},
	],
	2: [
		{"id": "dark_knight", "name": "Black Knight", "era": 2, "role": "front", "hp": 320.0, "atk": 42.0, "atk_speed": 0.95, "range": 70.0, "move_speed": 90.0, "projectile": "melee", "color": Color(0.32, 0.30, 0.38), "accent": Color(0.88, 0.24, 0.32), "visual": "paladin", "desc": "Heavy steel juggernaut. Insists any wound is 'merely a flesh wound.'"},
		{"id": "rogue_crossbow", "name": "Dread Arbalest", "era": 2, "role": "mid", "hp": 220.0, "atk": 44.0, "atk_speed": 1.1, "range": 265.0, "move_speed": 94.0, "projectile": "bolt", "color": Color(0.42, 0.34, 0.48), "accent": Color(0.90, 0.42, 0.26), "visual": "arbalest", "desc": "High-impact crossbowman. Takes 10 minutes to crank, worth every second."},
		{"id": "hex_mage", "name": "Plague Hexer", "era": 2, "role": "back", "hp": 210.0, "atk": 40.0, "atk_speed": 1.0, "range": 285.0, "move_speed": 90.0, "projectile": "flask", "color": Color(0.44, 0.22, 0.54), "accent": Color(0.40, 0.92, 0.36), "visual": "alchemist", "desc": "Ranged alchemist. Failed potions class, passed explosions with honors."},
	],
	3: [
		{"id": "ironclad_trooper", "name": "Ironclad Trooper", "era": 3, "role": "front", "hp": 690.0, "atk": 84.0, "atk_speed": 1.0, "range": 72.0, "move_speed": 88.0, "projectile": "melee", "color": Color(0.44, 0.38, 0.34), "accent": Color(0.92, 0.34, 0.20), "visual": "steam_walker", "desc": "Riveted steam brawler. Smells faintly of coal and Victorian hubris."},
		{"id": "steam_rifleman", "name": "Boiler Rifleman", "era": 3, "role": "mid", "hp": 470.0, "atk": 76.0, "atk_speed": 1.45, "range": 285.0, "move_speed": 96.0, "projectile": "bullet", "color": Color(0.38, 0.40, 0.44), "accent": Color(0.96, 0.68, 0.24), "visual": "gunner", "desc": "Rapid-fire rifleman. Earplugs sold separately."},
		{"id": "arc_drone", "name": "Rogue Coil", "era": 3, "role": "back", "hp": 440.0, "atk": 88.0, "atk_speed": 1.1, "range": 295.0, "move_speed": 104.0, "projectile": "lightning", "color": Color(0.46, 0.50, 0.56), "accent": Color(0.98, 0.42, 0.22), "visual": "tesla", "desc": "Crackling Tesla automaton. Voided its warranty five waves ago."},
	],
	4: [
		{"id": "void_raider", "name": "Void Corsair", "era": 4, "role": "front", "hp": 1520.0, "atk": 182.0, "atk_speed": 1.1, "range": 78.0, "move_speed": 106.0, "projectile": "melee", "color": Color(0.56, 0.24, 0.44), "accent": Color(0.98, 0.32, 0.42), "visual": "exo_vanguard", "desc": "Space-suited pirate bruiser. Zero gravity, maximum attitude."},
		{"id": "pirate_gunner", "name": "Plasma Pirate", "era": 4, "role": "mid", "hp": 1040.0, "atk": 156.0, "atk_speed": 1.5, "range": 315.0, "move_speed": 104.0, "projectile": "laser", "color": Color(0.44, 0.26, 0.52), "accent": Color(0.98, 0.46, 0.24), "visual": "laser_marine", "desc": "Laser sharpshooter. Stole this blaster from an orbital gift shop."},
		{"id": "turret_pod", "name": "Sentinel Pod", "era": 4, "role": "back", "hp": 1120.0, "atk": 175.0, "atk_speed": 1.25, "range": 330.0, "move_speed": 98.0, "projectile": "laser", "color": Color(0.36, 0.38, 0.48), "accent": Color(0.98, 0.24, 0.36), "visual": "drone", "desc": "Autonomous turret orb. Friendly beep, unfriendly laser."},
	],
	5: [
		{"id": "assimilator", "name": "Assimilator Drone", "era": 5, "role": "front", "hp": 3600.0, "atk": 410.0, "atk_speed": 1.15, "range": 82.0, "move_speed": 108.0, "projectile": "melee", "color": Color(0.20, 0.34, 0.26), "accent": Color(0.24, 0.98, 0.46), "visual": "krellian", "desc": "Cybernetic hive bruiser. Claims resistance is futile—citation needed."},
		{"id": "rift_stalker", "name": "Rift Disruptor", "era": 5, "role": "mid", "hp": 2500.0, "atk": 380.0, "atk_speed": 1.45, "range": 345.0, "move_speed": 114.0, "projectile": "phaser", "color": Color(0.36, 0.16, 0.48), "accent": Color(0.98, 0.28, 0.72), "visual": "cephalopod", "desc": "Phaser-wielding alien stalker. Set phasers to 'mild inconvenience.'"},
		{"id": "quantum_wraith", "name": "Quantum Anomaly", "era": 5, "role": "back", "hp": 2650.0, "atk": 430.0, "atk_speed": 1.3, "range": 360.0, "move_speed": 118.0, "projectile": "quantum", "color": Color(0.24, 0.18, 0.46), "accent": Color(0.96, 0.34, 0.58), "visual": "warp_entity", "desc": "Subspace entity. Exists in two lanes until observed by a crit."},
	],
}

const BOSSES: Dictionary = {
	0: {
		"id": "boss_mammoth", "name": "Woolly Mammoth", "era": 0, "role": "front",
		"hp": 520.0, "atk": 24.0, "atk_speed": 0.72, "range": 86.0, "move_speed": 68.0,
		"projectile": "melee", "cleave": true, "is_boss": true,
		"color": Color(0.48, 0.30, 0.18), "accent": Color(0.96, 0.92, 0.80), "visual": "boss_mammoth",
		"desc": "Cleaving Epoch Boss. Twelve tons of fluff, tusks, and bad morning mood.",
	},
	1: {
		"id": "boss_colossus", "name": "Bronze Colossus", "era": 1, "role": "front",
		"hp": 1450.0, "atk": 56.0, "atk_speed": 0.78, "range": 92.0, "move_speed": 68.0,
		"projectile": "melee", "cleave": true, "is_boss": true,
		"color": Color(0.76, 0.56, 0.24), "accent": Color(0.98, 0.38, 0.16), "visual": "boss_colossus",
		"desc": "Towering gilded titan. Zero workplace safety compliance since 1200 BC.",
	},
	2: {
		"id": "boss_wyrm", "name": "Dread Siege Wyrm", "era": 2, "role": "mid",
		"hp": 3600.0, "atk": 126.0, "atk_speed": 0.88, "range": 230.0, "move_speed": 80.0,
		"projectile": "fireball", "splash": 95.0, "is_boss": true,
		"color": Color(0.42, 0.16, 0.32), "accent": Color(0.98, 0.52, 0.18), "visual": "boss_wyrm",
		"desc": "Fire-breathing splash boss. Castle insurance explicitly excludes this guy.",
	},
	3: {
		"id": "boss_dreadnought", "name": "Atomic Dreadnought", "era": 3, "role": "mid",
		"hp": 8400.0, "atk": 235.0, "atk_speed": 1.02, "range": 270.0, "move_speed": 66.0,
		"projectile": "bullet", "splash": 90.0, "is_boss": true,
		"color": Color(0.38, 0.42, 0.38), "accent": Color(0.62, 0.98, 0.24), "visual": "boss_dreadnought",
		"desc": "Armored splash juggernaut. Runs on steam, spite, and glowing isotopes.",
	},
	4: {
		"id": "boss_orbital", "name": "Orbital War-Station", "era": 4, "role": "mid",
		"hp": 19500.0, "atk": 490.0, "atk_speed": 1.12, "range": 320.0, "move_speed": 62.0,
		"projectile": "laser", "splash": 100.0, "is_boss": true,
		"color": Color(0.32, 0.38, 0.52), "accent": Color(0.98, 0.26, 0.38), "visual": "boss_orbital",
		"desc": "Heavy orbital laser fortress. Definitely NOT a small moon.",
	},
	5: {
		"id": "boss_leviathan", "name": "Transcendent Leviathan", "era": 5, "role": "mid",
		"hp": 46000.0, "atk": 1020.0, "atk_speed": 1.18, "range": 350.0, "move_speed": 74.0,
		"projectile": "quantum", "splash": 115.0, "is_boss": true,
		"color": Color(0.34, 0.14, 0.58), "accent": Color(0.32, 0.98, 0.92), "visual": "boss_leviathan",
		"desc": "Cosmic splash entity. Violated the Prime Directive before breakfast.",
	},
}

const FLAVOR_QUIPS_DRAFT: Array[String] = [
	"\"Every warp drive started as somebody hitting a rock with a stick.\"",
	"\"Disclaimer: Splicing caveman DNA into Starfleet officers is totally peer-reviewed.\"",
	"\"Evolution isn't a straight line—it's mostly hoarding shiny relics.\"",
	"\"Tip: Big club hits harder than small club. Science agrees.\"",
	"\"Side effects of rapid evolution may include opposable thumbs and warp sickness.\"",
	"\"No mammoths were permanently inconvenienced in the making of this timeline.\"",
	"\"When in doubt, recruit another Neanderthal and hand them a laser later.\"",
]

const FLAVOR_QUIPS_ARCHIVE: Array[String] = [
	"\"Please refrain from stepping on prehistoric butterflies while spending Chronons.\"",
	"\"Temporal Physics 101: Uncapped stats make the universe mildly nervous.\"",
	"\"Your Paleolithic ancestors would be thrilled—and deeply confused by the phasers.\"",
	"\"Chronons: Like frequent-flier miles, except across 100,000 years of history.\"",
	"\"Warning: Excessive Temporal Luck may cause statistically suspicious crits.\"",
]

const FLAVOR_QUIPS_COLLAPSE: Array[String] = [
	"\"Good news: Your warband's fossil record looks fabulous in a museum.\"",
	"\"Extinction is just aggressive evolutionary refactoring.\"",
	"\"Chronons safely extracted! Next timeline's Neanderthals will be slightly smarter.\"",
	"\"The dinosaurs didn't have a Temporal Archive. Look how that turned out.\"",
]

const CARD_FLAVOR_MAP: Dictionary = {
	"first_club": "\"Passed down through 400 generations. Still smells faintly of mammoth.\"",
	"discovery_of_fire": "\"Step 1: Make fire. Step 2: Point it at wolf. Step 3: Spaceflight.\"",
	"pack_mentality": "\"Turns out friendship really was the deadliest weapon all along.\"",
	"ancestral_dna": "\"Thick skull, thicker plot armor.\"",
	"adrenal_surge": "\"Like espresso, if espresso hadn't been invented for 30,000 years.\"",
	"expand_warband": "\"Cave real estate is getting tight, but morale is sky-high.\"",
	"warband_banner": "\"Just a mammoth hide on a stick, yet everyone wants to sign up.\"",
	"obsidian_edge": "\"Surprisingly sharper than most 24th-century cutlery.\"",
	"mammoth_hide": "\"Double-insulated for Ice Ages and orbital reentry.\"",
	"shamanic_drums": "\"Neighbors in the next valley filed a noise complaint.\"",
	"bone_totem": "\"Zero waste, maximum intimidation.\"",
	"keen_flint": "\"Pointy rock technology reaches its glorious peak.\"",
	"apex_swarm": "\"If one bonk doesn't solve it, try two bonks immediately.\"",
	"sabretooth_fang": "\"The sharp end goes toward the bad guy. Usually.\"",
	"wolf_pack_howl": "\"Awooo! (Roughly translates to '+18% attack speed.')\"",
	"cave_paintings": "\"Early reviews called it 'derivative,' yet the buffs speak for themselves.\"",
	"stone_cairn": "\"Stacked rocks: nature's original bunker.\"",
	"fire_hardened_tips": "\"Toasty on the outside, devastating on Epoch Bosses.\"",
	"nomad_foragers": "\"Found berries! Probably non-toxic!\"",
	"bronze_bulwark": "\"Shines bright enough to blind rival charioteers.\"",
	"sun_chariot_wheels": "\"Zero suspension, maximum style.\"",
	"phalanx_formation": "\"Personal space is strictly discouraged in the shield wall.\"",
	"oracle_prophecy": "\"Predicted you'd pick this card three waves ago.\"",
	"alchemical_frenzy": "\"Glows neon green, which means it's working.\"",
	"crusader_oath": "\"Sworn to defend the squad and look heroic doing it.\"",
	"runic_grimoire": "\"Half arcane secrets, half soup recipes.\"",
	"siege_engineering": "\"Why knock on a gate when you have a counterweight?\"",
	"tesla_conduit": "\"Hair standing on end means the crit buff is active.\"",
	"chrono_salvage": "\"One era's scrap is another era's quantum drive.\"",
	"steam_overpressure": "\"The gauge is in the red. That's the fun zone.\"",
	"atomic_reactor": "\"Do not lick the glowing green cylinders.\"",
	"nanite_infusion": "\"Millions of tiny robots, zero union dues.\"",
	"deflector_harmonics": "\"Rerouting auxiliary power to the dramatic shockwaves!\"",
	"warp_overclock": "\"Chief Engineer says she can't take much more of this.\"",
	"orbital_targeting": "\"Aiming manually is so 21st century.\"",
	"cryo_stasis_cells": "\"Minty fresh cellular regeneration.\"",
	"phaser_calibration": "\"Set from 'mild tingle' to 'unscheduled disassembly.'\"",
	"telepathic_hive": "\"Everyone agrees you should heal the tank.\"",
	"quantum_echo": "\"Why fire once when spacetime can echo it for free?\"",
	"starfleet_doctrine": "\"Diplomacy works best backed by four active synergies.\"",
	"psionic_singularity": "\"Bends gravity, light, and boss health bars.\"",
	"reroll_cache": "\"Never tell a prehistoric strategist the odds.\"",
	"bio_cache": "\"Found a suspiciously well-preserved stash of snacks.\"",
	"arms_drill": "\"Hit rock with stick until rock apologizes.\"",
	"armor_drill": "\"Ducking is optional when your pelts are this thick.\"",
	"field_surge": "\"Nothing unites a warband like an oversized campfire barbecue.\"",
	"battle_trance": "\"Vibes so strong they bend draft probabilities.\"",
	"war_paint": "\"Scientifically proven to make clubs swing 48% angrier.\"",
	"totem_blessing": "\"Heavy stone sculpture, unexpectedly uplifting.\"",
	"elders_wisdom": "\"Back in my day, we walked uphill both ways through a glacier!\"",
	"chrono_rift": "\"Borrowed some Chronons from next Tuesday.\"",
	"blood_ritual": "\"Nothing motivates a caveman quite like avenging Dave.\"",
	"thorns_carapace": "\"Hugs are strongly discouraged during this epoch.\"",
	"hunter_snare": "\"Dig hole, add vines, enjoy complimentary mammoth delivery.\"",
	"flint_sparks": "\"Technically the world's earliest unlicensed fireworks.\"",
	"ancestral_echo": "\"Grandpa's war drum still slaps at 200 decibels.\"",
	"vanguard_standard": "\"Shiny pole, morale boost, questionable aerodynamics.\"",
	"berserker_mead": "\"Brewed with honey, herbs, and terrible tactical judgment.\"",
	"clockwork_capacitor": "\"Ticks four times politely, then explodes on the fifth.\"",
	"grav_well": "\"Physics called—it wants its momentum back.\"",
	"subspace_beacon": "\"Warning: May arrive before you pressed the hotkey.\"",
	"ambush_tactics": "\"Step 1: Hide behind fern. Step 2: Profit.\"",
	"blood_oath": "\"Signed in ochre and legally binding across timelines.\"",
	"medic_poultice": "\"Smells awful, heals everything short of extinction.\"",
	"chrono_catalyst": "\"Distilled paradoxes—smooth finish, bright Chronon aftertaste.\"",
	"neanderthal_club": "\"Holds an honorary PhD in Percussive Maintenance.\"",
	"rock_slinger": "\"Aerodynamics? Never heard of her. Catch!\"",
	"fire_shaman": "\"Part tribal healer, part reckless pyromancer.\"",
	"bone_hunter": "\"Cardio is easy when everything wants to eat you.\"",
	"cave_totemist": "\"Carved this ward out of granite and pure stubbornness.\"",
	"phalanx_guard": "\"Bronze never goes out of fashion.\"",
	"war_chariot": "\"Parallel parking this thing is a nightmare.\"",
	"oracle_priest": "\"Sees the future; mostly sees big crits.\"",
	"iron_paladin": "\"Clanks loudly enough to announce arrival two waves early.\"",
	"arbalest": "\"Slow reload, unforgettable first impression.\"",
	"alchemist": "\"Safety goggles: strictly decorative.\"",
	"steam_walker": "\"Powered by boiling water and Victorian confidence.\"",
	"trench_gunner": "\"Prefers solving problems at 1,200 rounds per minute.\"",
	"tesla_medic": "\"Zap first, ask how the patient feels later.\"",
	"exo_vanguard": "\"Built-in cupholder and plasma saber.\"",
	"laser_marine": "\"Pew pew pew—now in tactical cyan!\"",
	"repair_drone": "\"Beeps affectionately while welding your armor shut.\"",
	"bio_vanguard": "\"Today IS a good day to auto-battle!\"",
	"phaser_captain": "\"Boldly auto-battling where no caveman has gone before.\"",
	"psionic_squid": "\"Read your mind. You were thinking about more relics.\"",
	"warp_weaver": "\"Exists in three dimensions and complains about the fourth.\"",
	"flint_stalker": "\"Sneaking in Mammoth territory is easy—just don't step on a twig.\"",
	"bronze_assassin": "\"Voted 'Most Likely to Appear Behind You' in 1100 BC.\"",
	"nightblade_rogue": "\"Technically has a guild license for all those critical hits.\"",
	"clockwork_cutthroat": "\"Winds up the blades, winds down the enemy health bar.\"",
	"phase_assassin": "\"Was over there a millisecond ago. Check your rear shields.\"",
	"cloak_operative": "\"Officially does not exist in Federation HR records.\"",
	"ash_mystic": "\"Started with campfire sparks, escalated to volcanic artillery.\"",
	"sun_pyromancer": "\"Brings SPF 9000 to every bronze-age skirmish.\"",
	"archmage": "\"Pointy hat mandatory; blast radius negotiable.\"",
	"aether_arcanist": "\"Half wizard, half power plant, 100% splash damage.\"",
	"nova_psion": "\"Turns enemy formations into scenic stellar nebulae.\"",
	"subspace_magus": "\"Reads spellbooks written backwards in warp space.\"",
}


static func get_card_flavor(key: String, kind: String) -> String:
	if CARD_FLAVOR_MAP.has(key):
		return String(CARD_FLAVOR_MAP[key])
	if kind == "evolve":
		return "\"From 'ooga booga' to warp signatures in record time.\""
	return FLAVOR_QUIPS_DRAFT[absi(key.hash()) % FLAVOR_QUIPS_DRAFT.size()]

const RELICS: Array[Dictionary] = [
	# --- ERA 0: PALEOLITHIC ---
	{
		"id": "first_club",
		"name": "The First Club",
		"tag": "primal",
		"min_era": 0,
		"color": Color(0.95, 0.58, 0.22),
		"desc": "+20% Squad ATK for every Era reached in this timeline.",
	},
	{
		"id": "discovery_of_fire",
		"name": "Discovery of Fire",
		"tag": "primal",
		"min_era": 0,
		"color": Color(0.98, 0.42, 0.16),
		"desc": "All attacks ignite foes, burning for 18% ATK per second.",
	},
	{
		"id": "pack_mentality",
		"name": "Pack Mentality",
		"tag": "swarm",
		"min_era": 0,
		"color": Color(0.36, 0.90, 0.48),
		"desc": "+8% ATK and +8% Max HP per unit in your squad.",
	},
	{
		"id": "ancestral_dna",
		"name": "Thick Skull Heritage",
		"tag": "primal",
		"min_era": 0,
		"color": Color(0.92, 0.50, 0.26),
		"desc": "Frontline units gain +25% Max HP and cleave nearby enemies.",
	},
	{
		"id": "adrenal_surge",
		"name": "Primal Frenzy",
		"tag": "swarm",
		"min_era": 0,
		"color": Color(0.42, 0.96, 0.56),
		"desc": "All units gain +18% Attack Speed.",
	},
	{
		"id": "expand_warband",
		"name": "Expand Warband",
		"tag": "swarm",
		"min_era": 0,
		"color": Color(0.96, 0.84, 0.34),
		"desc": "+1 Max Squad Slot for this timeline & +10% Squad HP.",
	},
	{
		"id": "warband_banner",
		"name": "Warband Banner",
		"tag": "swarm",
		"min_era": 0,
		"color": Color(0.98, 0.72, 0.24),
		"desc": "Makes 'Expand Warband' appear much more often in drafts & +10% Attack Speed.",
	},
	{
		"id": "obsidian_edge",
		"name": "Obsidian Edge",
		"tag": "primal",
		"min_era": 0,
		"color": Color(0.94, 0.44, 0.24),
		"desc": "+22% Squad ATK and +10% Lifesteal on all hits.",
	},
	{
		"id": "mammoth_hide",
		"name": "Mammoth Hide",
		"tag": "shield",
		"min_era": 0,
		"color": Color(0.76, 0.54, 0.32),
		"desc": "+22% Squad Max HP & start waves with a 20% Max HP Primal Barrier.",
	},
	{
		"id": "shamanic_drums",
		"name": "Tribal War Drums",
		"tag": "psionic",
		"min_era": 0,
		"color": Color(0.96, 0.68, 0.28),
		"desc": "Commander Skill recharges 30% faster & hits 45% harder.",
	},
	{
		"id": "bone_totem",
		"name": "Bone Harvest Totem",
		"tag": "primal",
		"min_era": 0,
		"color": Color(0.88, 0.84, 0.68),
		"desc": "+40% Biomass drops and +28% Chronon harvest.",
	},
	{
		"id": "keen_flint",
		"name": "Flint-Tipped Volley",
		"tag": "swarm",
		"min_era": 0,
		"color": Color(0.74, 0.78, 0.84),
		"desc": "Midline & Backline units gain +20% Crit Chance & +40% Crit DMG.",
	},
	{
		"id": "apex_swarm",
		"name": "Apex Pack Hunt",
		"tag": "swarm",
		"min_era": 0,
		"color": Color(0.40, 0.96, 0.46),
		"desc": "+16% Attack Speed & 15% chance for any unit to Double-Strike.",
	},
	{
		"id": "sabretooth_fang",
		"name": "Sabretooth Fang",
		"tag": "primal",
		"min_era": 0,
		"color": Color(0.96, 0.76, 0.56),
		"desc": "+16% Crit Chance & +35% Crit Damage for every unit.",
	},
	{
		"id": "wolf_pack_howl",
		"name": "Dire Wolf Howl",
		"tag": "swarm",
		"min_era": 0,
		"color": Color(0.56, 0.86, 0.62),
		"desc": "+18% Attack Speed & +14% Squad ATK.",
	},
	{
		"id": "cave_paintings",
		"name": "Sacred Cave Art",
		"tag": "psionic",
		"min_era": 0,
		"color": Color(0.92, 0.54, 0.36),
		"desc": "+14% Squad ATK & HP for every active Synergy Trait (2+).",
	},
	{
		"id": "stone_cairn",
		"name": "Stone Cairn Fort",
		"tag": "shield",
		"min_era": 0,
		"color": Color(0.68, 0.72, 0.78),
		"desc": "+26% Squad Max HP & regenerate 2% Max HP/sec in combat.",
	},
	{
		"id": "fire_hardened_tips",
		"name": "Charred Spear Tips",
		"tag": "primal",
		"min_era": 0,
		"color": Color(0.98, 0.48, 0.22),
		"desc": "+32% damage against Epoch Bosses & +14% Squad ATK.",
	},
	{
		"id": "nomad_foragers",
		"name": "Nomad Foragers",
		"tag": "swarm",
		"min_era": 0,
		"color": Color(0.44, 0.92, 0.54),
		"desc": "14% chance on any ally attack to heal the most wounded ally.",
	},
	{
		"id": "blood_ritual",
		"name": "Blood Moon Rite",
		"tag": "primal",
		"min_era": 0,
		"color": Color(0.96, 0.28, 0.32),
		"desc": "When an ally falls, survivors heal 25% HP and surge in Frenzy (+40% ATK Speed for 4s).",
	},
	{
		"id": "thorns_carapace",
		"name": "Spiked Bone Plates",
		"tag": "shield",
		"min_era": 0,
		"color": Color(0.84, 0.78, 0.64),
		"desc": "+15% Squad Max HP & Frontline reflects 28% of incoming damage back at attackers.",
	},
	{
		"id": "hunter_snare",
		"name": "Vine & Pitfall Traps",
		"tag": "swarm",
		"min_era": 0,
		"color": Color(0.38, 0.86, 0.44),
		"desc": "Ranged units deal +18% damage to foes & +12% Squad Attack Speed.",
	},
	{
		"id": "flint_sparks",
		"name": "Spark-Stone Volley",
		"tag": "primal",
		"min_era": 0,
		"color": Color(1.0, 0.58, 0.18),
		"desc": "20% chance on any ally hit to erupt in a fiery AoE blast (45% ATK) around the target.",
	},
	{
		"id": "ancestral_echo",
		"name": "Ancestral Spirit Drum",
		"tag": "psionic",
		"min_era": 0,
		"color": Color(0.86, 0.54, 0.98),
		"desc": "Unit active powers deal +25% damage/healing and recharge 15% faster.",
	},
	# --- ERA 1: BRONZE & IRON ---
	{
		"id": "vanguard_standard",
		"name": "Ironclad War Standard",
		"tag": "shield",
		"min_era": 1,
		"color": Color(0.94, 0.74, 0.34),
		"desc": "Start waves with +15% Shield & gain +18% Squad ATK while holding a Shield.",
	},
	{
		"id": "bronze_bulwark",
		"name": "Bronze Bulwark",
		"tag": "shield",
		"min_era": 1,
		"color": Color(0.88, 0.68, 0.30),
		"desc": "+28% Squad Max HP and regenerate 2.5% Max HP/sec in battle.",
	},
	{
		"id": "sun_chariot_wheels",
		"name": "Gilded Chariot Wheels",
		"tag": "swarm",
		"min_era": 1,
		"color": Color(0.96, 0.78, 0.30),
		"desc": "+20% Attack Speed & +14% Squad ATK.",
	},
	{
		"id": "phalanx_formation",
		"name": "Bronze Phalanx Wall",
		"tag": "shield",
		"min_era": 1,
		"color": Color(0.82, 0.58, 0.24),
		"desc": "Frontline gains +30% Max HP & squad starts with +18% Shield.",
	},
	{
		"id": "oracle_prophecy",
		"name": "Sun Oracle Prophecy",
		"tag": "psionic",
		"min_era": 1,
		"color": Color(0.98, 0.88, 0.44),
		"desc": "+18% Crit Chance & 14% chance on hit to heal the most wounded ally.",
	},
	# --- ERA 2: MEDIEVAL ---
	{
		"id": "berserker_mead",
		"name": "Alchemist's Mead",
		"tag": "primal",
		"min_era": 2,
		"color": Color(0.96, 0.62, 0.24),
		"desc": "All units gain up to +45% bonus ATK as their HP drops lower in combat.",
	},
	{
		"id": "alchemical_frenzy",
		"name": "Alchemical Frenzy",
		"tag": "psionic",
		"min_era": 2,
		"color": Color(0.36, 0.92, 0.58),
		"desc": "+18% Attack Speed & 14% chance on hit to stun foes for 0.7s.",
	},
	{
		"id": "crusader_oath",
		"name": "Paladin's Oath",
		"tag": "shield",
		"min_era": 2,
		"color": Color(0.68, 0.76, 0.96),
		"desc": "+22% Squad ATK, +22% Max HP & Frontline melee attacks cleave.",
	},
	{
		"id": "runic_grimoire",
		"name": "Arcane Grimoire",
		"tag": "psionic",
		"min_era": 2,
		"color": Color(0.76, 0.46, 0.98),
		"desc": "+25% Boss DMG & 18% chance on hit to fire an arcane bolt at a random foe.",
	},
	{
		"id": "siege_engineering",
		"name": "Siege Workshop",
		"tag": "tech",
		"min_era": 2,
		"color": Color(0.86, 0.54, 0.28),
		"desc": "Commander Skill recharges 30% faster & ranged units gain +35% Crit DMG.",
	},
	# --- ERA 3: INDUSTRIAL ATOMIC ---
	{
		"id": "clockwork_capacitor",
		"name": "Clockwork Capacitor",
		"tag": "tech",
		"min_era": 3,
		"color": Color(0.96, 0.76, 0.32),
		"desc": "Every 5th attack by any ally guarantees a Critical Surge (+60% Crit DMG).",
	},
	{
		"id": "tesla_conduit",
		"name": "Tesla Conduit",
		"tag": "tech",
		"min_era": 3,
		"color": Color(0.30, 0.86, 1.0),
		"desc": "+20% Crit Chance & crits arc bonus chain lightning to nearby foes.",
	},
	{
		"id": "chrono_salvage",
		"name": "Industrial Salvage",
		"tag": "tech",
		"min_era": 3,
		"color": Color(0.46, 0.96, 0.82),
		"desc": "+45% Biomass drops and +35% Chronon (prestige) harvest.",
	},
	{
		"id": "steam_overpressure",
		"name": "Boiler Overpressure",
		"tag": "tech",
		"min_era": 3,
		"color": Color(0.98, 0.50, 0.20),
		"desc": "+22% Attack Speed & attacks scald foes with burning steam.",
	},
	{
		"id": "atomic_reactor",
		"name": "Micro-Fission Core",
		"tag": "tech",
		"min_era": 3,
		"color": Color(0.62, 0.98, 0.28),
		"desc": "+32% Squad ATK & +22% Epoch Boss Damage.",
	},
	# --- ERA 4: ORBITAL FRONTIER ---
	{
		"id": "grav_well",
		"name": "Gravity Well Emitter",
		"tag": "psionic",
		"min_era": 4,
		"color": Color(0.62, 0.44, 1.0),
		"desc": "+16% Squad ATK & 22% chance on hit to crush-stun enemies for 0.8s.",
	},
	{
		"id": "nanite_infusion",
		"name": "Nanite Infusion",
		"tag": "tech",
		"min_era": 4,
		"color": Color(0.42, 0.94, 0.86),
		"desc": "+18% Squad ATK, +18% Max HP, and +20% starting Energy Shield.",
	},
	{
		"id": "deflector_harmonics",
		"name": "Deflector Harmonics",
		"tag": "shield",
		"min_era": 4,
		"color": Color(0.35, 0.62, 1.0),
		"desc": "Start waves with +25% Max HP Shield; shield breaks blast nearby foes.",
	},
	{
		"id": "warp_overclock",
		"name": "Warp Overclock",
		"tag": "tech",
		"min_era": 4,
		"color": Color(0.24, 0.84, 0.98),
		"desc": "Commander Skill recharges 40% faster & hits 60% harder.",
	},
	{
		"id": "orbital_targeting",
		"name": "Orbital Targeting AI",
		"tag": "tech",
		"min_era": 4,
		"color": Color(0.32, 0.90, 1.0),
		"desc": "+22% Crit Chance, +40% Crit DMG & 12% Double-Strike chance.",
	},
	{
		"id": "cryo_stasis_cells",
		"name": "Cryo-Regen Pods",
		"tag": "shield",
		"min_era": 4,
		"color": Color(0.46, 0.86, 1.0),
		"desc": "+25% Squad Max HP & regenerate 3% Max HP/sec.",
	},
	# --- ERA 5: GALACTIC FEDERATION (STAR TREK) ---
	{
		"id": "subspace_beacon",
		"name": "Subspace Tachyon Array",
		"tag": "tech",
		"min_era": 5,
		"color": Color(0.32, 0.94, 1.0),
		"desc": "Unit active powers recharge 22% faster and unleash a bonus quantum shockwave.",
	},
	{
		"id": "phaser_calibration",
		"name": "Phaser Calibration",
		"tag": "tech",
		"min_era": 5,
		"color": Color(0.96, 0.80, 0.28),
		"desc": "Midline & Backline units gain +25% Crit Chance & +45% Crit DMG.",
	},
	{
		"id": "telepathic_hive",
		"name": "Telepathic Hive",
		"tag": "psionic",
		"min_era": 5,
		"color": Color(0.86, 0.42, 0.98),
		"desc": "Every ally attack has a 16% chance to heal the most wounded ally.",
	},
	{
		"id": "quantum_echo",
		"name": "Quantum Echo",
		"tag": "psionic",
		"min_era": 5,
		"color": Color(0.76, 0.56, 1.0),
		"desc": "20% chance on any attack to fire an extra quantum bolt at a random foe.",
	},
	{
		"id": "starfleet_doctrine",
		"name": "Federation Doctrine",
		"tag": "shield",
		"min_era": 5,
		"color": Color(0.98, 0.82, 0.30),
		"desc": "+15% Squad ATK & HP for every active Synergy Trait (2+).",
	},
	{
		"id": "psionic_singularity",
		"name": "Psionic Singularity",
		"tag": "psionic",
		"min_era": 5,
		"color": Color(0.84, 0.38, 1.0),
		"desc": "+40% damage against Epoch Bosses & +18% Squad ATK.",
	},
]

const MUTATIONS: Array[Dictionary] = [
	{
		"id": "bio_cache",
		"name": "Scavenger's Instinct",
		"tag": "primal",
		"min_era": 0,
		"color": Color(0.38, 0.96, 0.58),
		"desc": "+25% Biomass drops from all enemies for the rest of this timeline.",
	},
	{
		"id": "arms_drill",
		"name": "Weapon Craft Drill",
		"tag": "primal",
		"min_era": 0,
		"color": Color(0.98, 0.56, 0.24),
		"desc": "Instantly gain +2 Sharpen Arms levels (+24% Squad ATK).",
	},
	{
		"id": "armor_drill",
		"name": "Tough Hide Training",
		"tag": "shield",
		"min_era": 0,
		"color": Color(0.78, 0.58, 0.32),
		"desc": "Instantly gain +2 Reinforce Plating levels (+24% Squad HP).",
	},
	{
		"id": "field_surge",
		"name": "Tribal War Feast",
		"tag": "swarm",
		"min_era": 0,
		"color": Color(0.42, 0.92, 0.64),
		"desc": "Gain +1 Sharpen Arms level, +1 Reinforce Plating level, and heal squad 50%.",
	},
	{
		"id": "reroll_cache",
		"name": "Fatespinner's Cache",
		"tag": "psionic",
		"min_era": 0,
		"color": Color(0.44, 0.88, 1.0),
		"desc": "Gain +2 Draft Reroll charges for this timeline & +15% Biomass drops!",
	},
	{
		"id": "battle_trance",
		"name": "Shamanic Trance",
		"tag": "psionic",
		"min_era": 0,
		"color": Color(0.82, 0.48, 0.98),
		"desc": "Gain +1 Sharpen Arms level & +1 Draft Reroll charge!",
	},
	{
		"id": "war_paint",
		"name": "Crimson War Paint",
		"tag": "primal",
		"min_era": 0,
		"color": Color(0.96, 0.34, 0.28),
		"desc": "Instantly gain +2 Sharpen Arms levels (+24% ATK) & heal squad 30%!",
	},
	{
		"id": "totem_blessing",
		"name": "Stone Totem Blessing",
		"tag": "shield",
		"min_era": 0,
		"color": Color(0.48, 0.78, 0.96),
		"desc": "Instantly gain +2 Reinforce Plating levels (+24% HP) & heal squad 30%!",
	},
	{
		"id": "elders_wisdom",
		"name": "Elders' Ancestral Lore",
		"tag": "primal",
		"min_era": 0,
		"color": Color(0.98, 0.82, 0.36),
		"desc": "Harvest instant Chronons right now for your Skill Tree & +1 Reroll!",
	},
	{
		"id": "chrono_rift",
		"name": "Chronon Micro-Rift",
		"tag": "psionic",
		"min_era": 4,
		"color": Color(0.84, 0.48, 1.0),
		"desc": "Harvest instant Chronons right now for your Temporal Archive & +1 ATK level.",
	},
	{
		"id": "ambush_tactics",
		"name": "Ambush Formation",
		"tag": "swarm",
		"min_era": 0,
		"color": Color(0.40, 0.94, 0.56),
		"desc": "Instantly resets all unit power cooldowns & +20% Biomass drops for this timeline!",
	},
	{
		"id": "blood_oath",
		"name": "Bloodline Vow",
		"tag": "primal",
		"min_era": 0,
		"color": Color(0.96, 0.38, 0.32),
		"desc": "Gain +2 Sharpen Arms levels (+24% ATK) & +3 permanent Fallen Spirit memories for Bloodline Grit!",
	},
	{
		"id": "medic_poultice",
		"name": "Herbal Poultice Cache",
		"tag": "shield",
		"min_era": 0,
		"color": Color(0.38, 0.96, 0.72),
		"desc": "Fully heals & revives your entire warband (100% HP) for the next wave & +1 HP level!",
	},
	{
		"id": "chrono_catalyst",
		"name": "Temporal Catalyst",
		"tag": "psionic",
		"min_era": 1,
		"color": Color(0.44, 0.88, 1.0),
		"desc": "Harvest instant bonus Chronons + gain +1 Draft Reroll & +1 Sharpen Arms level!",
	},
]

const META_UPGRADES: Array[Dictionary] = [
	# --- LEFT-UPPER WING: POWER, WARBAND & DRAFT MARKET ---
	{
		"id": "ancestral_might",
		"name": "Ancestral Might",
		"desc": "Uncapped sliding-scale permanent Squad ATK (+25% base, diminishing per rank).",
		"base_cost": 10.0,
		"cost_scale": 1.50,
		"max_level": 0,
		"category": "power",
		"parent": "",
		"tree_pos": Vector2(0.36, 0.38),
		"icon": "sword",
		"color": Color(0.98, 0.56, 0.24),
	},
	{
		"id": "power_mastery",
		"name": "Tactical Overdrive",
		"desc": "Uncapped! Boosts Unit Power damage (+20% base) & reduces Power Cooldowns on a sliding scale.",
		"base_cost": 22.0,
		"cost_scale": 1.65,
		"max_level": 0,
		"category": "power",
		"parent": "ancestral_might",
		"tree_pos": Vector2(0.31, 0.14),
		"icon": "bolt",
		"color": Color(1.0, 0.78, 0.26),
	},
	{
		"id": "unlock_rogue",
		"name": "Rogue Guild",
		"desc": "Unlocks MELEE Rogue assassins in Drafts across all Eras! Uncapped: boosts Rogue Crit (+10% base) & ATK Speed (+14% base).",
		"base_cost": 28.0,
		"cost_scale": 1.72,
		"max_level": 0,
		"category": "power",
		"parent": "",
		"tree_pos": Vector2(0.435, 0.14),
		"icon": "dagger",
		"color": Color(0.98, 0.32, 0.44),
	},
	{
		"id": "unlock_mage",
		"name": "Mage Conclave",
		"desc": "Unlocks RANGED AoE Mages in Drafts across all Eras! Uncapped: boosts Mage Spell ATK (+18% base) & Splash Power.",
		"base_cost": 28.0,
		"cost_scale": 1.72,
		"max_level": 0,
		"category": "power",
		"parent": "",
		"tree_pos": Vector2(0.565, 0.14),
		"icon": "staff",
		"color": Color(0.76, 0.42, 1.0),
	},
	{
		"id": "tribe_capacity",
		"name": "Tribe Capacity",
		"desc": "Uncapped sliding-scale Max Squad Slots (Lv 1,2,3,5,8,12...) + sliding Squad HP!",
		"base_cost": 25.0,
		"cost_scale": 1.85,
		"max_level": 0,
		"category": "power",
		"parent": "ancestral_might",
		"tree_pos": Vector2(0.185, 0.14),
		"icon": "squad",
		"color": Color(0.98, 0.82, 0.30),
	},
	{
		"id": "founding_warband",
		"name": "Founding Warband",
		"desc": "Uncapped sliding-scale extra Wave 1 starting units (Lv 1,3,6,10...) + starter power!",
		"base_cost": 40.0,
		"cost_scale": 1.90,
		"max_level": 0,
		"category": "power",
		"parent": "tribe_capacity",
		"tree_pos": Vector2(0.06, 0.14),
		"icon": "banner",
		"color": Color(1.0, 0.70, 0.24),
	},
	{
		"id": "genetic_memory",
		"name": "Genetic Memory",
		"desc": "Uncapped sliding-scale starting Biomass + bonus free starter Relics (Lv 2,5,9,14...).",
		"base_cost": 20.0,
		"cost_scale": 1.65,
		"max_level": 0,
		"category": "power",
		"parent": "ancestral_might",
		"tree_pos": Vector2(0.21, 0.38),
		"icon": "dna",
		"color": Color(0.92, 0.46, 0.86),
	},
	{
		"id": "draft_broker",
		"name": "Evolutionary Market",
		"desc": "Uncapped! Permanently discounts Biomass cost of buying Drafts & in-run upgrades (up to -45%).",
		"base_cost": 24.0,
		"cost_scale": 1.72,
		"max_level": 0,
		"category": "power",
		"parent": "genetic_memory",
		"tree_pos": Vector2(0.06, 0.38),
		"icon": "market",
		"color": Color(0.98, 0.86, 0.34),
	},
	{
		"id": "temporal_luck",
		"name": "Temporal Luck",
		"desc": "Uncapped! Adds Draft Cards (Lv 1→4, Lv 3→5, Lv 6→6), sliding Crit Chance & starting Rerolls (Lv 2,5,9...).",
		"base_cost": 30.0,
		"cost_scale": 1.80,
		"max_level": 0,
		"category": "power",
		"parent": "genetic_memory",
		"tree_pos": Vector2(0.06, 0.63),
		"icon": "luck",
		"color": Color(0.32, 0.98, 0.66),
	},
	# --- LOWER WING: SURVIVAL, ECONOMY, AEGIS & BLOODLINE ---
	{
		"id": "evolutionary_vigor",
		"name": "Evolutionary Vigor",
		"desc": "Uncapped sliding-scale permanent Squad HP (+25% base, diminishing per rank).",
		"base_cost": 10.0,
		"cost_scale": 1.50,
		"max_level": 0,
		"category": "power",
		"parent": "",
		"tree_pos": Vector2(0.50, 0.63),
		"icon": "heart",
		"color": Color(0.36, 0.94, 0.56),
	},
	{
		"id": "fossil_record",
		"name": "Fossil Record",
		"desc": "Uncapped sliding-scale Chronon harvest bonus (+30% base, diminishing per rank).",
		"base_cost": 15.0,
		"cost_scale": 1.55,
		"max_level": 0,
		"category": "power",
		"parent": "evolutionary_vigor",
		"tree_pos": Vector2(0.36, 0.63),
		"icon": "fossil",
		"color": Color(0.42, 0.94, 0.84),
	},
	{
		"id": "biomass_harvest",
		"name": "Apex Foraging",
		"desc": "Uncapped! Increases Biomass dropped by all enemies (+22% base, sliding scale) to fund more Drafts.",
		"base_cost": 18.0,
		"cost_scale": 1.60,
		"max_level": 0,
		"category": "power",
		"parent": "fossil_record",
		"tree_pos": Vector2(0.21, 0.63),
		"icon": "bio",
		"color": Color(0.42, 0.98, 0.44),
	},
	{
		"id": "aegis_protocol",
		"name": "Primordial Aegis",
		"desc": "Uncapped! Grants Wave-Start Shield (+12% Max HP base) & boosts between-wave respite healing.",
		"base_cost": 20.0,
		"cost_scale": 1.62,
		"max_level": 0,
		"category": "power",
		"parent": "evolutionary_vigor",
		"tree_pos": Vector2(0.64, 0.63),
		"icon": "shield",
		"color": Color(0.36, 0.78, 1.0),
	},
	{
		"id": "vampiric_instinct",
		"name": "Predator's Hunger",
		"desc": "Uncapped! Grants permanent Squad Lifesteal (up to 22%) & sliding Crit Damage bonus (+15% base).",
		"base_cost": 28.0,
		"cost_scale": 1.72,
		"max_level": 0,
		"category": "power",
		"parent": "aegis_protocol",
		"tree_pos": Vector2(0.79, 0.63),
		"icon": "fang",
		"color": Color(0.98, 0.34, 0.40),
	},
	{
		"id": "bloodline_resonance",
		"name": "Ancestral Echoes",
		"desc": "Uncapped! Amplifies Bloodline Grit (Gen/Fallen) & Extinction Adaptation bonuses (+25% base).",
		"base_cost": 35.0,
		"cost_scale": 1.75,
		"max_level": 0,
		"category": "power",
		"parent": "vampiric_instinct",
		"tree_pos": Vector2(0.94, 0.63),
		"icon": "skull",
		"color": Color(0.92, 0.42, 1.0),
	},
	# --- RIGHT-UPPER WING: CHRONO SPEED, VAULT & AUTOMATION ---
	{
		"id": "chrono_speed",
		"name": "Chrono-Accelerator",
		"desc": "Uncapped! Unlocks 2x (Lv1), 4x (Lv2), 6x (Lv4), 8x (Lv7) Speed + sliding Squad ATK Speed!",
		"base_cost": 12.0,
		"cost_scale": 1.85,
		"max_level": 0,
		"category": "automation",
		"parent": "",
		"tree_pos": Vector2(0.64, 0.38),
		"icon": "speed",
		"color": Color(0.32, 0.86, 1.0),
	},
	{
		"id": "chrono_vault",
		"name": "Chrono Vault",
		"desc": "Uncapped! Boosts Offline Farming efficiency (45%→90%) & grants bonus Boss/Wave Chronons.",
		"base_cost": 26.0,
		"cost_scale": 1.70,
		"max_level": 0,
		"category": "automation",
		"parent": "chrono_speed",
		"tree_pos": Vector2(0.69, 0.14),
		"icon": "vault",
		"color": Color(0.46, 0.92, 1.0),
	},
	{
		"id": "auto_skill",
		"name": "Tactical AI Core",
		"desc": "Unlocks Auto-Cast for your squad's Unit Powers.",
		"base_cost": 18.0,
		"cost_scale": 1.0,
		"max_level": 1,
		"category": "automation",
		"parent": "chrono_speed",
		"tree_pos": Vector2(0.815, 0.14),
		"icon": "ai",
		"color": Color(0.78, 0.50, 1.0),
	},
	{
		"id": "auto_draft",
		"name": "Autonomous Evolution",
		"desc": "Unlocks Auto-Draft (auto-buys & picks Drafts with Biomass) & Auto-Buy Biomass upgrades.",
		"base_cost": 35.0,
		"cost_scale": 1.0,
		"max_level": 1,
		"category": "automation",
		"parent": "auto_skill",
		"tree_pos": Vector2(0.94, 0.14),
		"icon": "brain",
		"color": Color(0.88, 0.44, 1.0),
	},
	{
		"id": "auto_restart",
		"name": "Temporal Loop Engine",
		"desc": "Unlocks Auto-Restart Timeline after wipe for true hands-off idle farming.",
		"base_cost": 45.0,
		"cost_scale": 1.0,
		"max_level": 1,
		"category": "automation",
		"parent": "auto_draft",
		"tree_pos": Vector2(0.94, 0.38),
		"icon": "loop",
		"color": Color(0.46, 0.96, 0.72),
	},
	{
		"id": "warp_shortcut",
		"name": "Warp Epoch Beacon",
		"desc": "Allows starting new timelines directly in any Era you have researched.",
		"base_cost": 60.0,
		"cost_scale": 1.0,
		"max_level": 1,
		"category": "automation",
		"parent": "chrono_speed",
		"tree_pos": Vector2(0.79, 0.38),
		"icon": "warp",
		"color": Color(1.0, 0.84, 0.34),
	},
	# --- EPOCH BREAKTHROUGH MILESTONES (BOTTOM HORIZONTAL SPINE) ---
	{
		"id": "epoch_bronze",
		"name": "Era II: Bronze Age",
		"desc": "Unlock Era II (25-wave Epoch), Bronze Forge Gear, Free Era Ascension Evolution, & permanent +25% Epoch Mastery ATK & HP! Requires beating Wave 15 Woolly Mammoth.",
		"base_cost": 150.0,
		"cost_scale": 1.0,
		"max_level": 1,
		"category": "epoch",
		"parent": "",
		"req_boss_era": 0,
		"unlocks_era": 1,
		"tree_pos": Vector2(0.18, 0.89),
		"icon": "epoch",
		"color": Color(0.95, 0.78, 0.32),
	},
	{
		"id": "epoch_medieval",
		"name": "Era III: Medieval",
		"desc": "Unlock Era III (40-wave Epoch), Steel Forge Gear, Free Era Ascension Evolution, & permanent +25% Epoch Mastery ATK & HP! Requires beating Wave 40 Bronze Colossus.",
		"base_cost": 900.0,
		"cost_scale": 1.0,
		"max_level": 1,
		"category": "epoch",
		"parent": "epoch_bronze",
		"req_boss_era": 1,
		"unlocks_era": 2,
		"tree_pos": Vector2(0.34, 0.89),
		"icon": "epoch",
		"color": Color(0.78, 0.54, 0.98),
	},
	{
		"id": "epoch_industrial",
		"name": "Era IV: Industrial",
		"desc": "Unlock Era IV (60-wave Epoch), Aether Forge Gear, Free Era Ascension Evolution, & permanent +25% Epoch Mastery ATK & HP! Requires beating Wave 80 Dread Siege Wyrm.",
		"base_cost": 5000.0,
		"cost_scale": 1.0,
		"max_level": 1,
		"category": "epoch",
		"parent": "epoch_medieval",
		"req_boss_era": 2,
		"unlocks_era": 3,
		"tree_pos": Vector2(0.50, 0.89),
		"icon": "epoch",
		"color": Color(0.96, 0.50, 0.22),
	},
	{
		"id": "epoch_space",
		"name": "Era V: Space Age",
		"desc": "Unlock Era V (85-wave Epoch), Titanium Forge Gear, Free Era Ascension Evolution, & permanent +25% Epoch Mastery ATK & HP! Requires beating Wave 140 Atomic Dreadnought.",
		"base_cost": 28000.0,
		"cost_scale": 1.0,
		"max_level": 1,
		"category": "epoch",
		"parent": "epoch_industrial",
		"req_boss_era": 3,
		"unlocks_era": 4,
		"tree_pos": Vector2(0.66, 0.89),
		"icon": "epoch",
		"color": Color(0.24, 0.86, 1.0),
	},
	{
		"id": "epoch_startrek",
		"name": "Era VI: Far Future",
		"desc": "Unlock Era VI (120-wave Epoch), Quantum Forge Gear, Free Era Ascension Evolution, & permanent +25% Epoch Mastery ATK & HP! Requires beating Wave 225 Orbital War-Station.",
		"base_cost": 160000.0,
		"cost_scale": 1.0,
		"max_level": 1,
		"category": "epoch",
		"parent": "epoch_space",
		"req_boss_era": 4,
		"unlocks_era": 5,
		"tree_pos": Vector2(0.82, 0.89),
		"icon": "warp",
		"color": Color(1.0, 0.84, 0.30),
	},
]

const UNIT_POWERS: Dictionary = {
	# --- ERA 0: PALEOLITHIC ---
	"club_smash": {
		"id": "club_smash", "name": "Crushing Bonk", "cooldown": 8.0, "kind": "aoe_stun",
		"mult": 2.8, "color": Color(0.95, 0.56, 0.22), "sfx": "bonk",
		"desc": "Heavy club slam dealing 280% ATK to nearby foes and stunning them 1.0s.",
	},
	"primal_roar": {
		"id": "primal_roar", "name": "Primal Roar", "cooldown": 11.0, "kind": "buff_heal",
		"mult": 0.28, "color": Color(0.98, 0.72, 0.24), "sfx": "skill",
		"desc": "Heals squad 28% HP and grants +55% Attack Speed for 4.5s.",
	},
	"flint_volley": {
		"id": "flint_volley", "name": "Flint Barrage", "cooldown": 7.5, "kind": "multi_shot",
		"mult": 1.85, "color": Color(0.76, 0.78, 0.84), "sfx": "arrow",
		"desc": "Hurls 3 sharp flint stones at enemy targets for 185% ATK each.",
	},
	"cripple_stone": {
		"id": "cripple_stone", "name": "Concussion Throw", "cooldown": 9.5, "kind": "snipe_stun",
		"mult": 3.4, "color": Color(0.92, 0.62, 0.34), "sfx": "crit",
		"desc": "Precise stone strike on the strongest foe for 340% ATK + 1.4s stun.",
	},
	"ember_nova": {
		"id": "ember_nova", "name": "Ember Nova", "cooldown": 9.0, "kind": "burn_all",
		"mult": 2.1, "color": Color(1.0, 0.46, 0.16), "sfx": "fireball",
		"desc": "Unleashes sacred fire across all enemies for 210% ATK + burn.",
	},
	"ancestral_mend": {
		"id": "ancestral_mend", "name": "Tribal Mend", "cooldown": 10.0, "kind": "squad_heal",
		"mult": 0.34, "color": Color(0.36, 0.96, 0.54), "sfx": "heal",
		"desc": "Mends every living ally for 34% of their Max HP.",
	},
	# --- ERA 1: BRONZE & IRON ---
	"shield_bash": {
		"id": "shield_bash", "name": "Phalanx Bash", "cooldown": 8.0, "kind": "aoe_shield",
		"mult": 2.6, "color": Color(0.92, 0.74, 0.30), "sfx": "slash",
		"desc": "Smashes foes for 260% ATK and raises a 45% Max HP personal Shield.",
	},
	"aegis_wall": {
		"id": "aegis_wall", "name": "Bronze Wall", "cooldown": 11.0, "kind": "squad_shield",
		"mult": 0.32, "color": Color(0.38, 0.70, 1.0), "sfx": "skill",
		"desc": "Projects a 32% Max HP protective Shield across the entire squad.",
	},
	"chariot_rain": {
		"id": "chariot_rain", "name": "Arrow Storm", "cooldown": 8.5, "kind": "rain_all",
		"mult": 2.25, "color": Color(0.98, 0.80, 0.30), "sfx": "arrow",
		"desc": "Looses a volley of bronze arrows hitting every enemy for 225% ATK.",
	},
	"solar_flare": {
		"id": "solar_flare", "name": "Solar Flare", "cooldown": 9.5, "kind": "beam_heal",
		"mult": 2.4, "color": Color(1.0, 0.90, 0.42), "sfx": "psionic",
		"desc": "Calls down solar radiance for 240% ATK and heals allies 22% HP.",
	},
	# --- ERA 2: MEDIEVAL ---
	"holy_cleave": {
		"id": "holy_cleave", "name": "Paladin Cleave", "cooldown": 8.0, "kind": "aoe_shield",
		"mult": 3.0, "color": Color(0.54, 0.76, 1.0), "sfx": "slash",
		"desc": "Sweeping radiant greatsword strike (300% ATK) + 45% Shield.",
	},
	"bolt_snipe": {
		"id": "bolt_snipe", "name": "Heartseeker Bolt", "cooldown": 7.0, "kind": "snipe_stun",
		"mult": 4.0, "color": Color(0.96, 0.76, 0.28), "sfx": "crit",
		"desc": "Armor-piercing steel bolt dealing 400% ATK critical damage.",
	},
	"acid_bomb": {
		"id": "acid_bomb", "name": "Alchemical Nova", "cooldown": 8.5, "kind": "burn_all",
		"mult": 2.4, "color": Color(0.34, 0.94, 0.56), "sfx": "fireball",
		"desc": "Shatters volatile flasks over all foes for 240% ATK + burn.",
	},
	# --- ERA 3: INDUSTRIAL ATOMIC ---
	"piston_quake": {
		"id": "piston_quake", "name": "Seismic Slam", "cooldown": 8.5, "kind": "aoe_stun",
		"mult": 3.1, "color": Color(0.98, 0.52, 0.20), "sfx": "bonk",
		"desc": "Steam-driven shockwave dealing 310% ATK and stunning foes 1.2s.",
	},
	"gatling_overdrive": {
		"id": "gatling_overdrive", "name": "Lead Storm", "cooldown": 8.0, "kind": "rain_all",
		"mult": 2.5, "color": Color(0.98, 0.84, 0.34), "sfx": "gun",
		"desc": "Sweeps the field with rapid fire hitting all foes for 250% ATK.",
	},
	"tesla_arc": {
		"id": "tesla_arc", "name": "Tesla Surge", "cooldown": 8.5, "kind": "chain_all",
		"mult": 2.55, "color": Color(0.32, 0.88, 1.0), "sfx": "psionic",
		"desc": "Arcs high-voltage lightning through all foes (255% ATK) & heals 20%.",
	},
	# --- ERA 4: ORBITAL FRONTIER ---
	"plasma_rush": {
		"id": "plasma_rush", "name": "Plasma Cleave", "cooldown": 7.5, "kind": "aoe_shield",
		"mult": 3.2, "color": Color(0.28, 0.92, 1.0), "sfx": "laser",
		"desc": "Plasma blade burst for 320% ATK + 50% Exo-Shield.",
	},
	"ion_salvo": {
		"id": "ion_salvo", "name": "Orbital Ion Sweep", "cooldown": 8.5, "kind": "rain_all",
		"mult": 2.75, "color": Color(0.24, 0.88, 1.0), "sfx": "laser",
		"desc": "Calls down an orbital laser sweep hitting all foes for 275% ATK.",
	},
	"nano_barrier": {
		"id": "nano_barrier", "name": "Aegis Nano-Dome", "cooldown": 9.5, "kind": "squad_shield",
		"mult": 0.42, "color": Color(0.45, 0.96, 0.86), "sfx": "heal",
		"desc": "Shields entire squad for 42% Max HP & heals 24% HP.",
	},
	# --- ERA 5: GALACTIC FEDERATION (STAR TREK) ---
	"batleth_fury": {
		"id": "batleth_fury", "name": "Krellian Fury", "cooldown": 7.5, "kind": "aoe_stun",
		"mult": 3.5, "color": Color(0.92, 0.32, 0.42), "sfx": "slash",
		"desc": "Plasma bat'leth arc dealing 350% ATK, stunning foes & healing self.",
	},
	"phaser_overload": {
		"id": "phaser_overload", "name": "Phaser Overload", "cooldown": 8.0, "kind": "chain_all",
		"mult": 3.0, "color": Color(1.0, 0.80, 0.24), "sfx": "phaser",
		"desc": "Sustained golden phaser sweep burning all enemies for 300% ATK.",
	},
	"mind_shatter": {
		"id": "mind_shatter", "name": "Mind Shatter", "cooldown": 8.5, "kind": "aoe_stun",
		"mult": 2.8, "color": Color(0.84, 0.40, 1.0), "sfx": "psionic",
		"desc": "Telepathic pulse blasting every foe for 280% ATK + 1.3s stun.",
	},
	"quantum_rift": {
		"id": "quantum_rift", "name": "Quantum Singularity", "cooldown": 9.0, "kind": "beam_heal",
		"mult": 3.3, "color": Color(0.46, 0.92, 1.0), "sfx": "phaser",
		"desc": "Opens a quantum rift dealing 330% ATK & shielding/healing squad.",
	},
	"shadow_flurry": {
		"id": "shadow_flurry", "name": "Shadow Flurry", "cooldown": 6.5, "kind": "multi_shot",
		"mult": 2.35, "color": Color(0.98, 0.30, 0.46), "sfx": "crit",
		"desc": "Blinding 3-hit assassin flurry dealing 235% ATK per strike.",
	},
	"smoke_vanish": {
		"id": "smoke_vanish", "name": "Smoke & Ambush", "cooldown": 9.5, "kind": "buff_heal",
		"mult": 0.24, "color": Color(0.76, 0.40, 0.96), "sfx": "skill",
		"desc": "Cloaks the warband, healing 24% HP & granting +55% Attack Speed.",
	},
	"meteor_burst": {
		"id": "meteor_burst", "name": "Arcane Meteor", "cooldown": 8.0, "kind": "burn_all",
		"mult": 2.65, "color": Color(1.0, 0.48, 0.18), "sfx": "fireball",
		"desc": "Calls down an explosive arcane meteor blasting all foes for 265% ATK + burn.",
	},
	"mana_tempest": {
		"id": "mana_tempest", "name": "Mana Tempest", "cooldown": 8.5, "kind": "aoe_stun",
		"mult": 2.50, "color": Color(0.68, 0.42, 1.0), "sfx": "psionic",
		"desc": "Unleashes a shockwave of raw mana hitting all foes for 250% ATK + stun.",
	},
}

const UNIT_POWER_MAP: Dictionary = {
	"neanderthal_club": ["club_smash", "primal_roar"],
	"rock_slinger": ["flint_volley", "cripple_stone"],
	"fire_shaman": ["ember_nova", "ancestral_mend"],
	"bone_hunter": ["cripple_stone", "primal_roar"],
	"cave_totemist": ["aegis_wall", "solar_flare"],
	"phalanx_guard": ["shield_bash", "aegis_wall"],
	"war_chariot": ["chariot_rain", "cripple_stone"],
	"oracle_priest": ["solar_flare", "aegis_wall"],
	"iron_paladin": ["holy_cleave", "aegis_wall"],
	"arbalest": ["bolt_snipe", "chariot_rain"],
	"alchemist": ["acid_bomb", "ancestral_mend"],
	"steam_walker": ["piston_quake", "aegis_wall"],
	"trench_gunner": ["gatling_overdrive", "bolt_snipe"],
	"tesla_medic": ["tesla_arc", "ancestral_mend"],
	"exo_vanguard": ["plasma_rush", "nano_barrier"],
	"laser_marine": ["ion_salvo", "bolt_snipe"],
	"repair_drone": ["nano_barrier", "ion_salvo"],
	"bio_vanguard": ["batleth_fury", "primal_roar"],
	"phaser_captain": ["phaser_overload", "nano_barrier"],
	"psionic_squid": ["mind_shatter", "tesla_arc"],
	"warp_weaver": ["quantum_rift", "nano_barrier"],
	"flint_stalker": ["shadow_flurry", "smoke_vanish"],
	"bronze_assassin": ["shadow_flurry", "smoke_vanish"],
	"nightblade_rogue": ["shadow_flurry", "smoke_vanish"],
	"clockwork_cutthroat": ["shadow_flurry", "smoke_vanish"],
	"phase_assassin": ["shadow_flurry", "smoke_vanish"],
	"cloak_operative": ["shadow_flurry", "smoke_vanish"],
	"ash_mystic": ["meteor_burst", "mana_tempest"],
	"sun_pyromancer": ["meteor_burst", "solar_flare"],
	"archmage": ["meteor_burst", "mana_tempest"],
	"aether_arcanist": ["mana_tempest", "tesla_arc"],
	"nova_psion": ["meteor_burst", "mana_tempest"],
	"subspace_magus": ["quantum_rift", "mana_tempest"],
}


static func get_combat_style(projectile_type: String) -> String:
	return "MELEE" if projectile_type == "melee" else "RANGED"


static func get_role_label(role: String) -> String:
	match role:
		"rogue":
			return "ROGUE"
		"mage":
			return "MAGE"
		"front":
			return "VANGUARD"
		"mid":
			return "SKIRMISHER"
		"back":
			return "SUPPORT"
		_:
			return role.to_upper()


static func get_unit_power_ids(unit_id: String) -> Array[String]:
	var result: Array[String] = []
	var raw: Array = UNIT_POWER_MAP.get(unit_id, ["club_smash", "primal_roar"])
	for p in raw:
		result.append(String(p))
	return result


static func get_power(power_id: String) -> Dictionary:
	return UNIT_POWERS.get(power_id, {})


static func get_era(index: int) -> Dictionary:
	var clamped: int = clampi(index, 0, ERAS.size() - 1)
	return ERAS[clamped]


static func get_era_wave_count(era_idx: int) -> int:
	return ERA_WAVE_COUNTS[clampi(era_idx, 0, ERA_WAVE_COUNTS.size() - 1)]


static func get_era_start_wave(era_idx: int) -> int:
	var clamped: int = clampi(era_idx, 0, ERA_WAVE_COUNTS.size() - 1)
	var start_w: int = 1
	for i in range(clamped):
		start_w += ERA_WAVE_COUNTS[i]
	return start_w


static func get_era_boss_wave(era_idx: int) -> int:
	return get_era_start_wave(era_idx) + get_era_wave_count(era_idx) - 1


static func get_era_for_wave(wave: int) -> int:
	var acc: int = 0
	for i in range(ERA_WAVE_COUNTS.size()):
		acc += ERA_WAVE_COUNTS[i]
		if wave <= acc:
			return i
	return ERAS.size() - 1


static func get_wave_in_era(wave: int, era_idx: int) -> int:
	return maxi(1, wave - get_era_start_wave(era_idx) + 1)


static func is_boss_wave(wave: int, era_idx: int) -> bool:
	var rel: int = get_wave_in_era(wave, era_idx)
	var era_len: int = get_era_wave_count(era_idx)
	return rel > 0 and (rel % era_len == 0)


static func is_champion_wave(wave: int, era_idx: int) -> bool:
	if is_boss_wave(wave, era_idx):
		return false
	var rel: int = get_wave_in_era(wave, era_idx)
	return rel % 5 == 0


static func get_units_for_era(era_idx: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for key in PLAYER_UNITS:
		var u: Dictionary = PLAYER_UNITS[key]
		if int(u["era"]) == era_idx:
			result.append(u)
	return result


static func get_units_up_to_era(era_idx: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for key in PLAYER_UNITS:
		var u: Dictionary = PLAYER_UNITS[key]
		if int(u["era"]) <= era_idx:
			result.append(u)
	return result


static func get_evolution_target(unit_role: String, target_era: int) -> Dictionary:
	var candidates: Array[Dictionary] = []
	for key in PLAYER_UNITS:
		var u: Dictionary = PLAYER_UNITS[key]
		if int(u["era"]) == target_era and String(u["role"]) == unit_role:
			candidates.append(u)
	if candidates.is_empty():
		candidates = get_units_for_era(target_era)
	if candidates.is_empty():
		return PLAYER_UNITS["neanderthal_club"]
	return candidates[randi() % candidates.size()]


static func get_relic(relic_id: String) -> Dictionary:
	for r in RELICS:
		if String(r["id"]) == relic_id:
			return r
	return {}


static func get_meta_upgrade(upgrade_id: String) -> Dictionary:
	for m in META_UPGRADES:
		if String(m["id"]) == upgrade_id:
			return m
	return {}


static func get_meta_cost(upgrade_id: String, current_level: int) -> float:
	var m: Dictionary = get_meta_upgrade(upgrade_id)
	if m.is_empty():
		return 999999.0
	return floorf(float(m["base_cost"]) * pow(float(m["cost_scale"]), float(current_level)))


# ==============================================================================
# GOLD, CRAFTING MATERIALS, EQUIPMENT LOOT, GEMS & VISUAL FLAIR
# ==============================================================================

const CRAFT_MATERIALS: Array[Dictionary] = [
	{"id": "flint_bone", "name": "Flint & Bone", "era": 0, "color": Color(0.92, 0.80, 0.58)},
	{"id": "bronze_ingot", "name": "Bronze Ingot", "era": 1, "color": Color(0.95, 0.72, 0.28)},
	{"id": "forged_steel", "name": "Tempered Steel", "era": 2, "color": Color(0.76, 0.84, 0.96)},
	{"id": "aether_coil", "name": "Aether Coil", "era": 3, "color": Color(0.98, 0.56, 0.22)},
	{"id": "titan_alloy", "name": "Titanium Alloy", "era": 4, "color": Color(0.32, 0.90, 1.0)},
	{"id": "quantum_core", "name": "Quantum Core", "era": 5, "color": Color(0.84, 0.48, 1.0)},
]

const GEAR_RARITY_ORDER: Array[String] = ["trash", "common", "uncommon", "rare", "epic", "legendary", "mythic"]

const GEAR_RARITIES: Dictionary = {
	"trash": {
		"id": "trash", "name": "Trash", "rank": 0, "color": Color(0.56, 0.50, 0.45),
		"stat_mult": 0.72, "gem_slots": 0, "flair_slots": 0, "salvage_gold": 6.0,
	},
	"common": {
		"id": "common", "name": "Common", "rank": 1, "color": Color(0.84, 0.87, 0.92),
		"stat_mult": 1.0, "gem_slots": 0, "flair_slots": 0, "salvage_gold": 12.0,
	},
	"uncommon": {
		"id": "uncommon", "name": "Uncommon", "rank": 2, "color": Color(0.30, 0.94, 0.48),
		"stat_mult": 1.22, "gem_slots": 1, "flair_slots": 0, "salvage_gold": 20.0,
	},
	"rare": {
		"id": "rare", "name": "Rare", "rank": 3, "color": Color(0.30, 0.70, 1.0),
		"stat_mult": 1.50, "gem_slots": 1, "flair_slots": 0, "salvage_gold": 34.0,
	},
	"epic": {
		"id": "epic", "name": "Epic", "rank": 4, "color": Color(0.82, 0.40, 1.0),
		"stat_mult": 1.90, "gem_slots": 2, "flair_slots": 1, "salvage_gold": 65.0,
	},
	"legendary": {
		"id": "legendary", "name": "Legendary", "rank": 5, "color": Color(1.0, 0.74, 0.18),
		"stat_mult": 2.45, "gem_slots": 2, "flair_slots": 1, "salvage_gold": 135.0,
	},
	"mythic": {
		"id": "mythic", "name": "Mythic", "rank": 6, "color": Color(1.0, 0.28, 0.58),
		"stat_mult": 3.20, "gem_slots": 3, "flair_slots": 1, "salvage_gold": 280.0,
	},
}

const GEAR_TEMPLATES: Array[Dictionary] = [
	# --- ERA 0: PALEOLITHIC ---
	{
		"id": "spiked_club", "name": "Spiked Bone Club", "slot": "weapon", "era": 0,
		"visual": "spiked_club", "color": Color(0.86, 0.62, 0.34),
		"atk_pct": 0.18, "crit_pct": 0.03,
		"flavor": "\"Studded with genuine mammoth molars for extra bonk.\"",
	},
	{
		"id": "skull_helm", "name": "Horned Skull Helm", "slot": "armor", "era": 0,
		"visual": "skull_helm", "color": Color(0.92, 0.86, 0.74),
		"hp_pct": 0.22, "shield_pct": 0.08,
		"flavor": "\"Surprisingly ergonomic for a prehistoric predator skull.\"",
	},
	{
		"id": "fang_totem", "name": "Sabretooth Talisman", "slot": "trinket", "era": 0,
		"visual": "fang_totem", "color": Color(0.96, 0.56, 0.24),
		"spd_pct": 0.12, "gold_pct": 0.15,
		"flavor": "\"Rattles menacingly whenever loot is nearby.\"",
	},
	# --- ERA 1: BRONZE & IRON ---
	{
		"id": "bronze_khopesh", "name": "Sun-Forged Khopesh", "slot": "weapon", "era": 1,
		"visual": "bronze_blade", "color": Color(0.98, 0.76, 0.26),
		"atk_pct": 0.30, "crit_pct": 0.05,
		"flavor": "\"Curved to catch sunlight and enemy morale.\"",
	},
	{
		"id": "bronze_crest", "name": "Corinthian Plume Helm", "slot": "armor", "era": 1,
		"visual": "bronze_crest", "color": Color(0.94, 0.72, 0.28),
		"hp_pct": 0.34, "shield_pct": 0.14,
		"flavor": "\"The horsehair plume adds +40% intimidation.\"",
	},
	{
		"id": "sun_scarab", "name": "Gilded Sun Scarab", "slot": "trinket", "era": 1,
		"visual": "sun_scarab", "color": Color(1.0, 0.86, 0.32),
		"spd_pct": 0.16, "gold_pct": 0.24, "bio_pct": 0.12,
		"flavor": "\"Polished daily by temple scribes.\"",
	},
	# --- ERA 2: MEDIEVAL ---
	{
		"id": "runic_claymore", "name": "Runic Greatsword", "slot": "weapon", "era": 2,
		"visual": "runic_greatsword", "color": Color(0.76, 0.56, 1.0),
		"atk_pct": 0.44, "crit_pct": 0.07, "lifesteal": 0.04,
		"flavor": "\"Glows violet when foes are within smiting distance.\"",
	},
	{
		"id": "knight_visor", "name": "Crowned Steel Helm", "slot": "armor", "era": 2,
		"visual": "knight_visor", "color": Color(0.74, 0.82, 0.94),
		"hp_pct": 0.48, "shield_pct": 0.18,
		"flavor": "\"Vision slit is tiny, swagger is limitless.\"",
	},
	{
		"id": "grimoire_seal", "name": "Arcane Signet", "slot": "trinket", "era": 2,
		"visual": "grimoire_seal", "color": Color(0.84, 0.44, 1.0),
		"spd_pct": 0.20, "cdr_pct": 0.10, "gold_pct": 0.28,
		"flavor": "\"Hums with forbidden medieval math.\"",
	},
	# --- ERA 3: INDUSTRIAL ATOMIC ---
	{
		"id": "aether_cannon", "name": "Aether-Coil Blunderbuss", "slot": "weapon", "era": 3,
		"visual": "aether_rifle", "color": Color(0.98, 0.56, 0.20),
		"atk_pct": 0.62, "crit_pct": 0.09, "spd_pct": 0.10,
		"flavor": "\"Powered by coal, lightning, and mild disregard for OSHA.\"",
	},
	{
		"id": "steam_goggles", "name": "Brass Aether Visor", "slot": "armor", "era": 3,
		"visual": "goggles_pack", "color": Color(0.90, 0.62, 0.26),
		"hp_pct": 0.66, "shield_pct": 0.22,
		"flavor": "\"Comes with twin pressure gauges and zero warranty.\"",
	},
	{
		"id": "tesla_charm", "name": "Pocket Dynamo Core", "slot": "trinket", "era": 3,
		"visual": "tesla_charm", "color": Color(0.32, 0.90, 1.0),
		"spd_pct": 0.24, "cdr_pct": 0.14, "bio_pct": 0.22,
		"flavor": "\"Keeps your hair standing straight up all battle.\"",
	},
	# --- ERA 4: ORBITAL FRONTIER ---
	{
		"id": "plasma_saber", "name": "Plasma Edge Saber", "slot": "weapon", "era": 4,
		"visual": "plasma_saber", "color": Color(0.24, 0.92, 1.0),
		"atk_pct": 0.85, "crit_pct": 0.12, "crit_dmg": 0.25,
		"flavor": "\"Cuts through hull plating and awkward silences.\"",
	},
	{
		"id": "holo_visor", "name": "Exo-Tactical Visor", "slot": "armor", "era": 4,
		"visual": "holo_visor", "color": Color(0.28, 0.88, 1.0),
		"hp_pct": 0.88, "shield_pct": 0.30,
		"flavor": "\"Displays real-time enemy regret metrics.\"",
	},
	{
		"id": "orbital_drone_charm", "name": "Micro-Aegis Drone", "slot": "trinket", "era": 4,
		"visual": "orbital_charm", "color": Color(0.42, 0.96, 0.86),
		"spd_pct": 0.28, "shield_pct": 0.16, "gold_pct": 0.36,
		"flavor": "\"Orbits loyally and chirps when gold drops.\"",
	},
	# --- ERA 5: GALACTIC FEDERATION ---
	{
		"id": "quantum_staff", "name": "Quantum Singularity Glaive", "slot": "weapon", "era": 5,
		"visual": "quantum_staff", "color": Color(0.98, 0.80, 0.28),
		"atk_pct": 1.15, "crit_pct": 0.15, "crit_dmg": 0.40,
		"flavor": "\"Technically violates three galactic treaties.\"",
	},
	{
		"id": "star_crest", "name": "Fleet Admiral Crown", "slot": "armor", "era": 5,
		"visual": "star_crest", "color": Color(1.0, 0.84, 0.30),
		"hp_pct": 1.15, "shield_pct": 0.38, "lifesteal": 0.06,
		"flavor": "\"Polished with starlight and warp plasma.\"",
	},
	{
		"id": "warp_medallion", "name": "Chrono-Warp Medallion", "slot": "trinket", "era": 5,
		"visual": "warp_charm", "color": Color(0.84, 0.48, 1.0),
		"spd_pct": 0.34, "cdr_pct": 0.18, "gold_pct": 0.45, "bio_pct": 0.30,
		"flavor": "\"Ticks backwards on alternate Tuesdays.\"",
	},
]

const GEMS: Dictionary = {
	"ruby": {
		"id": "ruby", "name": "Blood Ruby", "color": Color(1.0, 0.24, 0.30),
		"atk_pct": 0.18, "desc": "+18% ATK & crimson weapon glint",
	},
	"emerald": {
		"id": "emerald", "name": "Verdant Emerald", "color": Color(0.24, 0.96, 0.48),
		"hp_pct": 0.22, "desc": "+22% Max HP & emerald shimmer",
	},
	"sapphire": {
		"id": "sapphire", "name": "Frost Sapphire", "color": Color(0.26, 0.78, 1.0),
		"spd_pct": 0.14, "desc": "+14% ATK Speed & cyan gleam",
	},
	"topaz": {
		"id": "topaz", "name": "Gilded Topaz", "color": Color(1.0, 0.84, 0.22),
		"gold_pct": 0.25, "bio_pct": 0.15, "desc": "+25% Gold & +15% Biomass drops",
	},
	"amethyst": {
		"id": "amethyst", "name": "Void Amethyst", "color": Color(0.82, 0.36, 1.0),
		"crit_pct": 0.10, "crit_dmg": 0.25, "desc": "+10% Crit Chance & +25% Crit DMG",
	},
	"diamond": {
		"id": "diamond", "name": "Chrono Diamond", "color": Color(0.88, 0.98, 1.0),
		"shield_pct": 0.16, "cdr_pct": 0.12, "desc": "+16% Start Shield & -12% Power CD",
	},
}

const FLAIRS: Dictionary = {
	"flame_aura": {
		"id": "flame_aura", "name": "Ember Halo", "color": Color(1.0, 0.48, 0.14),
		"atk_pct": 0.08, "desc": "Rising fire embers around your warrior (+8% ATK)",
	},
	"lightning_sparks": {
		"id": "lightning_sparks", "name": "Storm Crackle", "color": Color(0.32, 0.88, 1.0),
		"spd_pct": 0.08, "desc": "Crackling electric arcs around your warrior (+8% ATK Speed)",
	},
	"royal_cape": {
		"id": "royal_cape", "name": "Warlord's Cape", "color": Color(0.92, 0.18, 0.28),
		"hp_pct": 0.10, "desc": "Billowing crimson & gold war-cape (+10% Max HP)",
	},
	"star_crown": {
		"id": "star_crown", "name": "Cosmic Crown", "color": Color(1.0, 0.88, 0.26),
		"gold_pct": 0.14, "desc": "Floating radiant golden crown (+14% Gold Find)",
	},
	"void_wings": {
		"id": "void_wings", "name": "Warp Wings", "color": Color(0.78, 0.36, 1.0),
		"crit_pct": 0.08, "desc": "Shimmering violet-cyan energy wings (+8% Crit)",
	},
	"frost_trail": {
		"id": "frost_trail", "name": "Glacial Mist", "color": Color(0.56, 0.94, 1.0),
		"shield_pct": 0.12, "desc": "Swirling frost motes & icy halo (+12% Start Shield)",
	},
}


static func get_material_for_era(era_idx: int) -> Dictionary:
	return CRAFT_MATERIALS[clampi(era_idx, 0, CRAFT_MATERIALS.size() - 1)]


static func get_material(mat_id: String) -> Dictionary:
	for m in CRAFT_MATERIALS:
		if String(m["id"]) == mat_id:
			return m
	return {}


static func get_rarity(rarity_id: String) -> Dictionary:
	return GEAR_RARITIES.get(rarity_id, GEAR_RARITIES["common"])


static func get_gear_template(tpl_id: String) -> Dictionary:
	for t in GEAR_TEMPLATES:
		if String(t["id"]) == tpl_id:
			return t
	return {}


static func get_gear_templates_for(slot: String, max_era: int) -> Array[Dictionary]:
	var exact: Array[Dictionary] = []
	var fallback: Array[Dictionary] = []
	for t in GEAR_TEMPLATES:
		if String(t["slot"]) == slot:
			if int(t["era"]) == max_era:
				exact.append(t)
			if int(t["era"]) <= max_era:
				fallback.append(t)
	return exact if not exact.is_empty() else fallback


static func get_gem(gem_id: String) -> Dictionary:
	return GEMS.get(gem_id, {})


static func get_flair(flair_id: String) -> Dictionary:
	return FLAIRS.get(flair_id, {})

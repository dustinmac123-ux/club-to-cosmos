# Club to Cosmos

An **incremental idle roguelike auto-battler** built in **Godot 4 (GDScript)** where your squad evolves from club-wielding Neanderthals to *Star Trek*-esque futuristic aliens, Starfleet officers, and ascended warp entities.

## Features in this Vertical Slice
- **6 Distinct Eras (Waves 1–30 + Endless Scaling):**
  1. **Paleolithic Dawn** — Club Neanderthal, Flint Slinger, Ember Shaman vs. Cave Wolves & **Woolly Mammoth**
  2. **Bronze & Iron** — Bronze Phalanx, Chariot Archer, Sun Oracle vs. Raiders & **Bronze Colossus**
  3. **Arcane Medieval** — Iron Paladin, Heavy Arbalest, Arcane Alchemist vs. Dark Knights & **Dread Siege Wyrm**
  4. **Industrial Atomic** — Steam Juggernaut, Gatling Trooper, Tesla Field Medic vs. Ironclads & **Atomic Dreadnought**
  5. **Orbital Frontier** — Exo-Armor Vanguard, Pulse Laser Marine, Aegis Repair Drone vs. Void Corsairs & **Orbital War-Station**
  6. **Galactic Federation** — Krellian Vanguard, Starfleet Tactician, Telepathic Cephalopod, Ascended Warp-Entity vs. Assimilators & **Transcendent Leviathan**
- **Cross-Era Evolution:** Evolve units into higher-era archetypes while **preserving their Ancestral Traits** (e.g., a 24th-century `[Primal, Shield]` Krellian Vanguard!) plus `+25%` Evolution Tier power per evolution.
- **5 Auto-Battler Synergy Traits (`2/4` & `4/4`):** `Primal`, `Tech`, `Shield`, `Psionic`, and `Swarm`.
- **12 Multiplicative Roguelike Relics** (*The First Club*, *Discovery of Fire*, *Deflector Harmonics*, *Warp Overclock*, *Telepathic Hive*, etc.).
- **Era Commander Skills:** *Primal Warcry* → *Arrow Volley* → *Trebuchet Barrage* → *Artillery Overdrive* → *Orbital Ion Beam* → *Starship Phaser Salvo*.
- **Temporal Archive (Prestige & Idle Automation):** Earn **Chronons** on Timeline Collapse and unlock permanent stats, extra squad slots, `2x`/`4x` speed, Auto-Cast Skill, Auto-Draft with trait priorities, Auto-Buy Biomass, Auto-Restart Loop, Warp Epoch shortcuts, and Offline Progress.

## How to Open & Play
1. Install **Godot 4** (4.2, 4.3, 4.4, or 4.5 — available free via Steam, Discover/Flatpak `org.godotengine.Godot`, or https://godotengine.org).
2. Open Godot 4 → **Import** → select `project.godot` inside `club-to-cosmos/`.
3. Press **F5** (or click **Play**) to launch immediately — zero external asset setup required!

## Controls
- **`Space`**: Trigger Era Commander Skill
- **`1` / `2` / `3`**: Pick Roguelike Draft Card
- **`P`**: Pause / Resume

## Project Structure
- `project.godot` — Godot 4 configuration & `GameState` autoload
- `scenes/main.tscn` — Entry scene
- `scripts/data/game_database.gd` — All 6 Eras, Units, Enemies, Bosses, Traits, Relics, and Meta-Upgrades
- `scripts/data/format_util.gd` — Big-number formatting (`K`, `M`, `B`, `T`, scientific)
- `scripts/autoload/game_state.gd` — Persistent meta-progression, JSON save/load, offline progress
- `scripts/battle/combat_unit.gd` — Unit stats, shields, statuses, and Cross-Era Evolution logic
- `scripts/battle/battle_arena.gd` — Procedural 2D Canvas renderer + real-time auto-battler engine
- `scripts/ui/main.gd` — Full HUD, Synergy Bar, 3-Card Draft modal, and Temporal Archive UI

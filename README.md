# Last Sickening

A 2D pixel-simulation roguelite made in **Godot 4.3** (GDScript only, no plugins).
You are a plague doctor descending into caves infested with plague monsters.
Every pixel of the world is simulated: rock breaks, sand falls, water flows,
oil burns, acid eats walls and plague ichor gives off poison gas.

Between depths you rest at **the Apothecary**: you brew potions from ingredients
you collected and rebuild your gun by linking attachments together.

## Running

1. Install [Godot 4.3+](https://godotengine.org/download) (standard build, not .NET).
2. Open Godot → **Import** → select this folder's `project.godot`.
3. Press **F5**.

## Controls

| Key | Action |
| --- | --- |
| A / D | Move |
| W / Space | Jump, hold in the air to cloak-glide (uses the Wings bar) |
| S | Fall faster |
| Mouse / LMB | Aim / fire |
| 1–4 | Pick a potion on your belt |
| Q | Drink the selected potion |
| F | Throw the selected potion (it shatters and spills its contents) |
| Esc | Pause |

Find the green glowing hatch in each level to go down to the next one.

## How the systems work

### The pixel world (`scripts/world/pixel_world.gd`)
- Each level is 768×512 cells; one cell is one screen pixel (shown at 3× zoom).
- Cells are stored as `[material, shade]` byte pairs, uploaded straight into an
  RG8 texture each frame; a shader turns material IDs into colours, adds lit
  edges to terrain and makes lava and ichor shimmer.
- The world is split into 32×32 chunks. Only chunks where something changed
  are simulated, so still rock costs nothing.
- Material behaviours: powders (sand, gravel, black powder, bone meal),
  liquids with densities (water, oil, lava, acid, plague ichor, blood, vinegar),
  gases (smoke, steam, miasma) and fire.
- Reactions: fire spreads to wood, moss and oil; black powder explodes; lava
  plus water makes rock and steam; acid dissolves terrain; vinegar cleanses
  plague ichor; ichor gives off miasma.
- Materials are defined in one table in `scripts/data/mat.gd`.

### The gun and its attachments (`scripts/entities/gun.gd`, `scripts/data/attachments.gd`)
The gun reads its slots from left to right, like a chain:
- **Round**: fires a projectile (Iron Shot, Brimstone Ball, Vinegar Atomizer,
  Greek Fire Siphon, Aqua Fortis Glob, Silver Needle, Quarry Chisel, Leech Dart).
- **Fitting**: changes the next round (Rifled Barrel, Powder Charge, Ricochet
  Spring, Lodestone Sight, Ember Coil, Scatter Choke, Clockwork Hastener, Heavy Slug).
- **Barrel**: the next 2 or 3 rounds fire at the same time.
- **Coupler**: the next round carries the round after it and releases it where it hits.

When the chain reaches the end, the gun reloads. Each attachment costs
*ether* (the green bar). The gun body ("frame") sets how many slots you have,
the cast delay, the reload time and the ether pool. You can buy better frames
from the Peddler.

### Alchemy (`scripts/data/alchemy.gd`)
Put 2–3 ingredients into the cauldron. Known combinations make potions
(Theriac, Four Thieves Vinegar, Quicksilver Tonic, Salamander Draught,
Featherfall, Wrath, Mandrake Vigor, Ether Draught, Greek Fire Flask,
Aqua Fortis Flask, Blessed Vinegar, Blast Powder). Any other combination
makes Murky Sludge. Recipes you discover go into the recipe book, and the
Apothecary shows rumours that hint at more of them.

Every potion can be **drunk** for its effect or **thrown** to spill its
material into the world. For example, a thrown Greek Fire Flask spills
burning oil.

### Plague monsters (`scripts/entities/enemy.gd`)
| Monster | Behaviour | Drops |
| --- | --- | --- |
| Plague Rat | Fast, comes in packs | Rat Tail |
| The Afflicted | Shambling melee, jumps ledges | Bone Dust, Garlic |
| Bloated Corpse | Walks up and bursts into ichor and miasma | Bloat Gland |
| Carrion Bat | Flies and swoops | Bat Wing |
| Pox Toad (depth 2+) | Lobs plague globs | Toad Eye, Quicksilver |

Monsters are immune to plague but take extra damage from vinegar and fire.

## Project layout
```
scenes/main.tscn            entry scene (everything else is built in code)
scripts/main.gd             title → level → apothecary → death flow
scripts/autoload/game_state.gd   run state (hp, gold, satchel, belt, gun)
scripts/data/               materials, attachments, alchemy, ASCII sprites
scripts/world/              pixel sim, particles, cave generator, lighting
scripts/entities/           player, enemies, projectiles, pickups, props
scripts/game/level.gd       one depth: spawns everything, explosions, camera
scripts/ui/                 HUD and Apothecary screens
scripts/debug/smoke_test.gd automated playthrough (see below)
```

All character art is ASCII pixel grids in `scripts/data/sprites.gd`. Edit the
letters to change the sprites; the letters map to colours in `PAL`.

## Automated smoke test
```bash
godot --path . -- --smoke /tmp/shots
```
This starts a run, moves, shoots, throws a potion, finishes the level, brews a
potion, changes the gun and goes down one depth. It saves a screenshot at each
step and prints the simulation timing.

## Ideas for next steps
- Sound effects and music
- A boss at every fourth depth (e.g. a "Plague Mother")
- More biomes (flooded catacombs, burning charnel pits)
- Hand-drawn sprites to replace the ASCII art
- Move the cell simulation to C# or GDExtension for larger worlds

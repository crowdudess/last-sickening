# Last Sickening

A 2D pixel-simulation roguelite made in **Godot 4.3** (GDScript only, no plugins).

*Anno Domini 1348. The Black Death has come to the city.* You are a plague
doctor. Your black carriage brings you through the rain to a street at
night, and you climb down a manhole into the sewers. From there you go
deeper, through the catacombs and on to the plague pits where the sickness
breeds.

Every pixel of the world is simulated: masonry breaks, bones crumble, sewage
flows, oil burns, acid eats walls and plague ichor gives off poison gas.

## The descent
| Depth | Area | What it looks like |
| --- | --- | --- |
| 1 | **The Street → The Sewers** | You start on a cobbled street at night, with rain, a moon, the town and a church spire against the sky, and a gibbet. The carriage arrives and you climb down a manhole. |
| 1–2 | **The Sewers** | Brick tunnels with vaulted ceilings, sewage channels, wall torches, and shafts between levels that sewage pours down. |
| 3–4 | **The Catacombs** | Corridors and halls with walls of stacked skulls, coffins full of bones, candles, and staircases going down. |
| 5+ | **The Plague Pits** | Raw caves with lava, ichor pools, crypt rooms and rotten scaffolding. |

Each level is 1280×1920 pixels (about 7 screens tall). You start at the top and
the exit hatch is at the bottom. Only the area around the camera is simulated, and
monsters far away sleep, so big levels stay fast.

### The Sanctuary (between every level)
Walk up to anything and press **E**. A panel shows a picture of the item, what
it is, and exactly what it does.
- **Shop pedestals.** Four gun attachments, one random gun and one potion. Prices are shown in gold above each one.
- **Relic shrine.** Three random relics float above an altar of skulls. Take one and keep it for the whole run; the other two crumble. Relics: Iron Lungs, Salamander Blood, Great Boiler, Leech Beak, Waxed Leather Coat, Quick Hands, Ether Well, Ricochet Faith, Exploding Corpses, Reinforced Beak, Grave Robber's Luck, Alchemist's Thrift, Swift Feet and Extra Vial.
- **Healing font.** Drink once for a full heal.
- **Cauldron and Gunsmith's Bench.** Open the brewing and gun-editing screen. Every attachment has a pixel-art icon. Hovering over one explains exactly how it changes the gun: damage, speed, explosions, bounces, ether cost and cast delay.
- **The portal** on the right takes you to the next depth.

### Armouries and looted guns
Every level has gun vaults: red-brick halls with three guns on pedestals under a
crimson banner. A few more guns lie around the level, and the Peddler sells two.
Looted guns are random: the gun body depends on depth, the stats (cast delay,
reload, ether, spread, number of slots) vary, the attachments are random, and
sometimes a potion is already in the orb.

### Potions as ammunition
Every gun has a glass orb. Press **R** (or click a potion at the Apothecary bench)
to pour a potion in. For the next 30 casts, every shot carries it:

| Potion in the orb | Your shots... |
| --- | --- |
| Greek Fire Flask | splash burning naphtha |
| Aqua Fortis Flask | splash acid that eats walls |
| Blessed Vinegar / Four Thieves | drench plague monsters (×2–2.5 damage) |
| Salamander Draught | trail fire and set monsters alight |
| Blast Powder | explode |
| Theriac / Mandrake Vigor | heal you when they hit |
| Wrath Tincture | deal +60% damage |
| Quicksilver Tonic | fly faster, and the trigger cycles faster |
| Phlogiston Draught | ignore gravity |
| Ether Draught | cost no ether |

### Steam jetpack
The doctor wears a brass boiler. Holding jump in the air burns steam for thrust.
The exhaust puffs real steam into the world, which rises and condenses into water.
The boiler refills when you stand on the ground. Phlogiston Draught keeps it from
running dry.

After every level's portal you arrive at **the Sanctuary**, a candlelit chapel
you walk around in, before you go down to the next depth.

## Running

1. Install [Godot 4.3+](https://godotengine.org/download) (standard build, not .NET).
2. Open Godot → **Import** → select this folder's `project.godot`.
3. Press **F5**.

**If the game looks zoomed in or cut off** (Godot 4.4+ runs games inside the
editor's *Game* tab): open the **Game** tab at the top of the editor, open the
⋮ / options menu and choose **Keep Aspect** or **Stretch**, or turn off
**Embed Game on Next Play** so the game opens in its own window. You can also
press F11 for fullscreen.

## Controls

| Key | Action |
| --- | --- |
| A / D | Move |
| W / Space | Jump; hold in the air to fire the **steam jetpack** (uses the Steam bar, refills on the ground) |
| S | Fall faster |
| Mouse / LMB | Aim / fire |
| 1–4 or mouse wheel | Switch gun (you carry up to 4) |
| G | Throw a bomb (you start each run with 3; more are sold in the Sanctuary). Bombs break any terrain |
| E | Take a gun lying on the floor (swaps with the one in hand if you have 4) |
| Tab | Pick a potion on your belt |
| Q | Drink the selected potion |
| R | Pour the selected potion into your gun's glass orb |
| Esc | Pause |
| F11 | Fullscreen on/off |
| LMB / Space during the carriage intro | Skip the intro |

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

Every potion can be **drunk** for its effect or **poured into a gun** so
that its shots carry the potion.

### Plague monsters (`scripts/entities/enemy.gd`)
| Monster | Where | Behaviour | Drops |
| --- | --- | --- | --- |
| Plague Rat | Everywhere, especially the sewers | Fast, comes in packs | Rat Tail |
| Plague Victim | Everywhere | Shambles toward you in rags, covered in black buboes | Bone Dust, Garlic |
| Bloated Corpse | Everywhere | Walks up and bursts into ichor and miasma | Bloat Gland |
| Carrion Crow | The street, the catacombs and the pits | Perches until it notices you, then swoops | Crow Feather |
| Sewer Toad | The sewers and the pits | Lobs plague globs | Toad Eye, Quicksilver |
| Flagellant | From depth 2 | Hooded zealot with a scourge who lunges at you | Wormwood, Vinegar Salts |
| Risen Dead | The catacombs and the pits | Skeleton that collapses into a pile of bone meal | Bone Dust |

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

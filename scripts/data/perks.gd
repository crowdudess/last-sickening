class_name Perks
extends RefCounted
## Relics offered at the Sanctuary shrine. Each is permanent for the run.

const DEFS := {
	"iron_lungs": {"name": "Iron Lungs", "desc": "You no longer take damage from plague ichor or miasma."},
	"salamander_blood": {"name": "Salamander Blood", "desc": "Fire and lava can no longer hurt you."},
	"big_boiler": {"name": "Great Boiler", "desc": "Your steam jetpack burns half as much steam."},
	"leech_beak": {"name": "Leech Beak", "desc": "Heal 4 health every time you slay a monster."},
	"thick_hide": {"name": "Waxed Leather Coat", "desc": "+30 max health, and heals 30 now."},
	"quick_hands": {"name": "Quick Hands", "desc": "All your guns cycle 20% faster (shorter cast delay and reload)."},
	"ether_well": {"name": "Ether Well", "desc": "All your guns regain ether 50% faster."},
	"ricochet_faith": {"name": "Ricochet Faith", "desc": "Every shot bounces off walls one extra time."},
	"exploding_corpses": {"name": "Exploding Corpses", "desc": "Slain monsters burst in a small explosion."},
	"plague_mask": {"name": "Reinforced Beak", "desc": "Monster bites and blows do half damage."},
	"greed": {"name": "Grave Robber's Luck", "desc": "Monsters drop 50% more gold."},
	"thrift": {"name": "Alchemist's Thrift", "desc": "A potion poured into a gun's orb lasts 60 shots instead of 30."},
	"swift_feet": {"name": "Swift Feet", "desc": "You walk 25% faster."},
	"extra_vial": {"name": "Extra Vial", "desc": "+1 slot on your potion belt."},
}


static func random_choices(rng: RandomNumberGenerator, owned: Array, n: int) -> Array:
	var pool: Array = []
	for id in DEFS:
		if not owned.has(id):
			pool.append(id)
	var out: Array = []
	while out.size() < n and not pool.is_empty():
		var id: String = pool[rng.randi() % pool.size()]
		pool.erase(id)
		out.append(id)
	return out

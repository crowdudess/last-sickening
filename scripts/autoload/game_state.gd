extends Node
## Persistent data for the current run: health, gold, satchel, potion belt, guns.

signal changed
signal toast(text: String, color: Color)

const BELT_SIZE := 4
const MAX_GUNS := 4

var depth := 1
var gold := 0
var max_hp := 100.0
var hp := 100.0
var kills := 0
var seed_base := 0
var ingredients := {}          # id -> count
var potions: Array = []        # potion ids or "" for empty
var selected_potion := 0
var known_recipes := {}        # recipe key -> potion id
var guns: Array = []           # gun dictionaries, see Attachments.new_gun()
var current_gun := 0
var bag: Array = []            # spare attachments
var perks: Array = []          # relic ids taken at Sanctuary shrines
var bombs := 3


func reset_run() -> void:
	randomize()
	seed_base = randi()
	depth = 1
	gold = 40
	max_hp = 100.0
	hp = 100.0
	kills = 0
	ingredients = {"garlic": 1, "wormwood": 1, "sulfur": 1}
	potions = ["theriac", "", "", ""]
	selected_potion = 0
	known_recipes = {}
	perks = []
	bombs = 3
	bag = ["brimstone", "twin_barrel", "quarry_chisel"]
	var g := Attachments.new_gun("pepperbox")
	g["name"] = "Your Rusty Pepperbox"
	g["slots"] = ["iron_shot", "iron_shot", "vinegar_spray", ""]
	guns = [g]
	current_gun = 0
	changed.emit()


func has_perk(id: String) -> bool:
	return perks.has(id)


func add_perk(id: String) -> void:
	perks.append(id)
	match id:
		"thick_hide":
			max_hp += 30.0
			hp = minf(max_hp, hp + 30.0)
		"extra_vial":
			potions.append("")
	changed.emit()


func orb_charges() -> int:
	return Alchemy.ORB_CHARGES * (2 if has_perk("thrift") else 1)


func gun() -> Dictionary:
	return guns[current_gun]


func add_gun(g: Dictionary) -> bool:
	if guns.size() >= MAX_GUNS:
		return false
	guns.append(g)
	changed.emit()
	return true


func select_gun(i: int) -> void:
	if i >= 0 and i < guns.size() and i != current_gun:
		current_gun = i
		changed.emit()


func add_gold(n: int) -> void:
	gold += n
	changed.emit()


func add_ingredient(id: String, n: int = 1) -> void:
	ingredients[id] = ingredients.get(id, 0) + n
	changed.emit()


func take_ingredient(id: String) -> bool:
	if ingredients.get(id, 0) <= 0:
		return false
	ingredients[id] -= 1
	if ingredients[id] <= 0:
		ingredients.erase(id)
	changed.emit()
	return true


func add_potion(id: String) -> bool:
	for i in potions.size():
		if potions[i] == "":
			potions[i] = id
			changed.emit()
			return true
	return false


func take_selected_potion() -> String:
	var id: String = potions[selected_potion]
	if id != "":
		potions[selected_potion] = ""
		changed.emit()
	return id


func add_attachment(id: String) -> void:
	bag.append(id)
	changed.emit()


func say(text: String, color: Color = Color(0.9, 0.85, 0.7)) -> void:
	toast.emit(text, color)

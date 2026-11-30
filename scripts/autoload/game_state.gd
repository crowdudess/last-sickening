extends Node
## Persistent data for the current run: health, gold, satchel, potion belt, gun.

signal changed
signal toast(text: String, color: Color)

const BELT_SIZE := 4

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
var gun_frame := "pepperbox"
var gun_slots: Array = []      # attachment ids or ""
var bag: Array = []            # spare attachments
var deck_index := 0            # shared with Gun so the HUD can show the next slot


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
	gun_slots = []
	bag = ["brimstone", "twin_barrel", "quarry_chisel"]
	set_frame("pepperbox")
	gun_slots[0] = "iron_shot"
	gun_slots[1] = "iron_shot"
	gun_slots[2] = "vinegar_spray"
	changed.emit()


func frame_def() -> Dictionary:
	return Attachments.FRAMES[gun_frame]


func set_frame(id: String) -> void:
	gun_frame = id
	var n: int = Attachments.FRAMES[id]["slots"]
	while gun_slots.size() > n:
		var a: String = gun_slots.pop_back()
		if a != "":
			bag.append(a)
	while gun_slots.size() < n:
		gun_slots.append("")
	deck_index = 0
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

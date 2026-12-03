extends RefCounted

const GROUPS = {"philodendron":"Filodendros", "monstera":"Monsteras", "adenium":"Adenios", "zz":"Zamioculcas", "cactus":"Cactus", "anthurium":"Anturios", "coleus":"Coleus"}
const METHODS = {"philodendron":"Esqueje con nudo", "monstera":"Esqueje con nudo", "adenium":"Semilla", "zz":"División de rizoma", "cactus":"Hijuelo", "anthurium":"División de mata", "coleus":"Esqueje"}
const LEVELS = ["Principiante", "Jardinero", "Viverista", "Especialista en genética", "Empresario botánico"]
const XP = [0, 30, 100, 280, 650]
const CAPACITY = [4, 8, 12, 16, 16]
const MUTATION_ROLLS := 10000
const MUTATION_START := 9500
const VERY_RARE_START := 9900
const FESTIVAL_VERY_RARE_START := 9873
const LEGENDARY_START := 9990
const TRAIT_ORDERS := {"variegated": "Follaje variegado", "double": "Adenio de flor doble"}
const WATER_PACK := "Paquete de riego"
const WATER_PACK_PRICE := 15
const DRY_WATER := 25.0
const GUARD_PRICE := 8
const THIEVES := ["Mara", "Nico"]
const FERTILIZERS = {"Crecimiento":10, "Revitalizante":15, "Floración":25, "Premium":50}
const POTS = {"Plástico":5, "Barro":15, "Cerámica":30, "Inteligente":100}
const SOILS = {"Tierra orgánica":5, "Fibra de coco":8, "Perlita":10, "Arena gruesa":5, "Corteza de pino":12, "Humus":15}
const EXTRAORDINARY_NAMES := {"monstera":"Constelación Fantasma", "zz":"Luna Variegada", "philodendron":"Neón Espectral", "cactus":"Cristata Aurora"}
const NO_DISCOVERY := "sin_descubrimiento"
const OFFLINE_CAP = 28800.0

var catalog: Dictionary = {}
var cross_rules: Dictionary = {}
var data: Dictionary
var rng := RandomNumberGenerator.new()
var path: String
var last_save_ok := true

func _init(save_path := "user://nursery.json") -> void:
	path = save_path
	var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://catalog.json"))
	var expansion: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://expansion_v2.json"))
	cross_rules = expansion.crosses
	for item in source.plants + expansion.base:
		item.buy = int(item.buy)
		item.sell = int(item.sell)
		catalog[item.id] = item
	rng.randomize()
	data = {"version":1, "coins":int(source.initial_coins), "xp":0, "plants":[], "stock":{}, "seen":{}, "showcase":[], "discoveries":{}, "sold":0, "order":false, "day":0, "watered":false, "mission":false, "ad":false, "wall":0, "gems":0, "daily":new_daily(), "animations":true}
	data.plants.resize(int(source.initial_slots))

func level() -> int:
	for index in range(XP.size() - 1, -1, -1):
		if int(data.xp) >= XP[index]:
			return index
	return 0

func sync_slots() -> void:
	var current: int = data.plants.size()
	data.plants.resize(maxi(current + current % 2, CAPACITY[level()]))

func info(id: String) -> Dictionary:
	return data.discoveries.get(id, catalog.get(id, {}))

func unlocked(id: String) -> bool:
	var item := info(id)
	if item.is_empty():
		return false
	return level() >= ["common","uncommon","rare","legendary"].find(item.proposed_rarity)

func count(item: String) -> int:
	return int(data.stock.get(item, 0))

func add(item: String, amount: int) -> void:
	data.stock[item] = count(item) + amount

func buy(item: String) -> bool:
	var price: int = FERTILIZERS.get(item, POTS.get(item, SOILS.get(item, 0)))
	if item == WATER_PACK:
		price = WATER_PACK_PRICE
	if catalog.has(item) and unlocked(item):
		price = info(item).buy
	if price <= 0 or data.coins < price:
		return false
	data.coins -= price
	add(item, 1)
	return true

func plant_order_total(order: Dictionary) -> int:
	var total := 0
	for id in order:
		if not catalog.has(id) or not unlocked(id) or not order[id] is int or order[id] <= 0:
			return -1
		total += int(catalog[id].buy) * order[id]
	return total

func buy_plants(order: Dictionary) -> bool:
	var total := plant_order_total(order)
	if total <= 0 or data.coins < total:
		return false
	data.coins -= total
	for id in order:
		add(id, order[id])
	return true

func plant(slot: int, id: String) -> bool:
	if slot < 0 or slot >= data.plants.size() or data.plants[slot] != null or count(id) < 1 or info(id).is_empty():
		return false
	add(id, -1)
	var item := info(id)
	data.plants[slot] = {"id":id, "left":float(item.growth_minutes) * 60, "total":float(item.growth_minutes) * 60, "water":70.0, "health":100.0, "light":75, "nutrients":50, "fed":-1, "pot":"Básica", "size":0, "soil":"Mezcla básica", "cloned":false, "crossed":false, "bloom":false}
	data.seen[id] = true
	data.xp += 2
	sync_slots()
	return true

func stage(plant_data: Dictionary) -> int:
	if plant_data.left <= 0:
		return 3
	var fraction: float = 1.0 - plant_data.left / plant_data.total
	if plant_data.id == "philodendron_1" and fraction >= 0.15 and fraction < 1.0 / 3.0:
		return 1
	return mini(2, floori(3.0 * fraction))

func advance(seconds: float) -> void:
	for p in data.plants:
		if p == null:
			continue
		p.left = maxf(0, p.left - seconds)
		if p.pot == "Inteligente":
			p.water = 75.0
		else:
			var dry_rate: float = {"Bandeja":0.09, "Plástico":0.06, "Cerámica":0.04, "Barro":0.13}.get(p.pot, 0.09)
			var dry_seconds := maxf(0, seconds - maxf(0, (p.water - 15.0) / dry_rate))
			p.water = maxf(0, p.water - seconds * dry_rate)
			p.health = maxf(50, p.health - dry_seconds * 0.007)

func water(slot: int) -> void:
	var p: Dictionary = data.plants[slot]
	p.water = 100.0
	p.health = minf(100, p.health + 8)
	data.watered = true
	if slot not in data.daily.waters:
		data.daily.waters.append(slot)

func water_table(slot: int) -> bool:
	var first := slot - slot % 2
	var watered := false
	for index in range(first, mini(first + 2, data.plants.size())):
		if data.plants[index] != null and data.plants[index].water < 100.0:
			water(index)
			watered = true
	return watered

func dry_slots() -> Array[int]:
	var slots: Array[int] = []
	for slot in range(data.plants.size()):
		var plant = data.plants[slot]
		if plant != null and plant.pot != "Inteligente" and plant.water < DRY_WATER:
			slots.append(slot)
	return slots

func use_water_pack() -> int:
	if count(WATER_PACK) <= 0:
		return 0
	var slots := dry_slots()
	if slots.is_empty():
		return 0
	add(WATER_PACK, -1)
	for slot in slots:
		water(slot)
	return slots.size()

func rewarded_water() -> int:
	if data.daily.get("ad_water", false):
		return 0
	var slots := dry_slots()
	if slots.is_empty():
		return 0
	for slot in slots:
		water(slot)
	data.daily.ad_water = true
	return slots.size()

func security_event_today() -> bool:
	return level() >= 1 and int(data.day) % 3 == 0

func security_event_pending() -> bool:
	return security_event_today() and not data.daily.get("shipment_protected", false)

func shipment_suspect() -> String:
	return THIEVES[(int(data.day) / 3) % THIEVES.size()]

func identify_thief(name: String) -> bool:
	if not security_event_pending() or name != shipment_suspect():
		return false
	data.daily.shipment_protected = true
	return true

func hire_guard(rewarded: bool) -> bool:
	if not security_event_pending() or (not rewarded and data.coins < GUARD_PRICE):
		return false
	if not rewarded:
		data.coins -= GUARD_PRICE
	data.daily.shipment_protected = true
	return true

func trait_order_bonus() -> int:
	return 0 if security_event_pending() else 12

func trait_order_slot(trait_id: String) -> int:
	for slot in range(data.plants.size()):
		var plant = data.plants[slot]
		if plant == null or stage(plant) != 3:
			continue
		var item := info(plant.id)
		if trait_id == "variegated" and item.get("variegated", false):
			return slot
		if trait_id == "double" and item.group == "adenium" and item.get("shape", "") == "Doble":
			return slot
	return -1

func fill_trait_order(trait_id: String) -> bool:
	if not TRAIT_ORDERS.has(trait_id) or trait_id in data.daily.trait_orders:
		return false
	var slot := trait_order_slot(trait_id)
	if slot < 0 or not sell(slot):
		return false
	data.coins += trait_order_bonus()
	data.daily.trait_orders.append(trait_id)
	return true

func fertilize(slot: int, name: String) -> bool:
	var p: Dictionary = data.plants[slot]
	if not FERTILIZERS.has(name) or count(name) < 1 or p.fed == stage(p):
		return false
	p.fed = stage(p)
	add(name, -1)
	match name:
		"Crecimiento": p.left *= 0.8
		"Revitalizante": p.health = minf(100, p.health + 25)
		"Floración": p.bloom = true
		"Premium":
			p.left *= 0.6
			p.health = minf(100, p.health + 15)
	p.nutrients = mini(100, p.nutrients + 20)
	return true

func repot(slot: int, pot: String, size: int, mix: Array[String]) -> bool:
	if slot < 0 or slot >= data.plants.size() or data.plants[slot] == null:
		return false
	var p: Dictionary = data.plants[slot]
	if not POTS.has(pot) or count(pot) < 1 or size < 0 or size > 2:
		return false
	var used := {}
	for soil in mix:
		used[soil] = used.get(soil, 0) + 1
		if not SOILS.has(soil) or used[soil] > count(soil):
			return false
	add(pot, -1)
	if POTS.has(p.pot):
		add(p.pot, 1)
	for soil in used:
		add(soil, -int(used[soil]))
	p.pot = pot
	p.size = size
	if not mix.is_empty():
		var group: String = info(p.id).group
		var drainage: float = (used.get("Perlita",0) + used.get("Arena gruesa",0) + used.get("Corteza de pino",0)) / float(mix.size())
		var ideal := 0.75 if group in ["cactus","adenium"] else 0.40
		p.soil = " / ".join(mix)
		p.nutrients = roundi(100 - 100 * absf(drainage - ideal))
	return true

static func pot_name(pot: String) -> String:
	return "Básica" if pot == "Bandeja" else pot

func value(p: Dictionary, with_pot := false) -> int:
	var price: int = info(p.id).sell
	if not with_pot or not POTS.has(p.pot):
		return price
	var recovered := roundi(POTS[p.pot] * 0.75)
	return roundi(price * (1.1 if p.pot == "Cerámica" else 1.0)) + recovered

func sell(slot: int, with_pot := false, order := false) -> bool:
	var p = data.plants[slot]
	if p == null or stage(p) != 3:
		return false
	if order and (data.order or p.id != "philodendron_1"):
		return false
	data.coins += value(p, with_pot) + (8 if order else 0)
	if not with_pot and POTS.has(p.pot):
		add(p.pot, 1)
	data.plants[slot] = null
	data.sold += 1
	data.daily.sales += 1
	data.order = data.order or order
	data.xp += 8
	sync_slots()
	return true

func clone_plant(slot: int) -> bool:
	var p = data.plants[slot]
	if p == null or stage(p) != 3 or p.cloned or info(p.id).group == "adenium":
		return false
	var cost := clone_cost(p.id)
	if data.coins < cost:
		return false
	data.coins -= cost
	p.cloned = true
	var original := info(p.id)
	var result: String = p.id
	if catalog.has(result) and EXTRAORDINARY_NAMES.has(original.group) and mutation(rng.randi_range(0, 9999)) == 3:
		result = register_extraordinary(original)
	add(result, 1)
	data.xp += 5
	sync_slots()
	return true

func register_extraordinary(parent: Dictionary) -> String:
	var group: String = parent.group
	var id := "legend_" + group
	if not data.discoveries.has(id):
		data.discoveries[id] = {
			"id":id, "name":EXTRAORDINARY_NAMES[group], "group":group, "species":parent.species,
			"art_key":id, "parents":[parent.id, parent.id], "proposed_rarity":"legendary",
			"color":"Espectral", "shape":"Hereda la forma de la planta madre", "size":100,
			"speed":100, "resistance":70, "fertility":70, "variegated":true,
			"sell":catalog[catalog.keys().filter(func(key): return catalog[key].group == group)[0]].sell * 8,
			"growth_minutes":parent.growth_minutes,
		}
	return id

func mutation(roll: int, festival := false) -> int:
	if roll < MUTATION_START: return 0
	if roll < very_rare_start(festival): return 1
	if roll < LEGENDARY_START: return 2
	return 3

func very_rare_start(festival: bool) -> int:
	return FESTIVAL_VERY_RARE_START if festival else VERY_RARE_START

func cross_mutation_odds(first: int, second: int) -> Array[float]:
	if not valid_pair(first, second):
		return []
	var left := info(data.plants[first].id)
	var right := info(data.plants[second].id)
	var boundary := very_rare_start(left.group == "adenium" and festival_active())
	var rare := boundary - MUTATION_START
	if left.group == "anthurium" and recipe_for(left.group, left.id, right.id).is_empty():
		rare = 0
	return [100.0 * rare / MUTATION_ROLLS, 100.0 * (LEGENDARY_START - boundary) / MUTATION_ROLLS, 100.0 * (MUTATION_ROLLS - LEGENDARY_START) / MUTATION_ROLLS]

func clone_cost(id: String) -> int:
	return maxi(4, roundi(info(id).sell * 0.55))

func cross_cost(first: int, second: int) -> int:
	if not valid_pair(first, second):
		return 0
	var left := info(data.plants[first].id)
	var right := info(data.plants[second].id)
	if left.group == "adenium":
		return maxi(12, roundi((left.sell + right.sell) * 0.45))
	var rules: Dictionary = cross_rules[left.group]
	return maxi(int(rules.minimum_cost), roundi((left.sell + right.sell) * rules.cost_rate))

func valid_pair(first: int, second: int) -> bool:
	if first == second or mini(first, second) < 0 or maxi(first, second) >= data.plants.size():
		return false
	var a = data.plants[first]
	var b = data.plants[second]
	if a == null or b == null or stage(a) != 3 or stage(b) != 3 or a.crossed or b.crossed:
		return false
	var group: String = info(a.id).group
	if group != info(b.id).group:
		return false
	if group == "adenium":
		return true
	if not cross_rules.has(group) or not catalog.has(a.id) or not catalog.has(b.id) or a.id == b.id:
		return false
	return group == "anthurium" or not recipe_for(group, a.id, b.id).is_empty()

func recipe_for(group: String, first: String, second: String) -> Dictionary:
	for recipe in cross_rules[group].discoveries:
		if first in recipe.parents and second in recipe.parents:
			return recipe
	return {}

func cross(first: int, second: int, variety := "") -> String:
	var cost := cross_cost(first, second)
	if cost == 0 or data.coins < cost:
		return ""
	var a: Dictionary = data.plants[first]
	var b: Dictionary = data.plants[second]
	var group: String = info(a.id).group
	if group == "adenium":
		return cross_adenium(first, second, variety)
	var left := info(a.id)
	var right := info(b.id)
	var rules: Dictionary = cross_rules[group]
	var rarity := mutation(rng.randi_range(0, MUTATION_ROLLS - 1))
	var recipe := recipe_for(group, a.id, b.id)
	if group == "anthurium" and rarity >= 2:
		recipe = rules.discoveries.back()
	data.coins -= cost
	a.crossed = true
	b.crossed = true
	data.daily.crosses += 1
	if recipe.is_empty() or (rarity == 0 and rng.randf() >= float(rules.ordinary_chance)):
		return NO_DISCOVERY
	var id: String = recipe.id
	if not data.discoveries.has(id):
		var speed := inherit_number(left, right, "speed", 100, rarity, 75, 130)
		var color: String = left.color if rng.randi_range(0, 1) == 0 else right.color
		if rarity > 0:
			color = "%s / %s" % [left.color, right.color]
		data.discoveries[id] = {
			"id":id, "name":recipe.name, "group":group, "species":left.species, "parents":[a.id,b.id],
			"color":color, "shape":"Espata" if group == "anthurium" else "Hoja dentada",
			"size":inherit_number(left, right, "size", 100, rarity, 65, 145), "speed":speed,
			"resistance":inherit_number(left, right, "resistance", 70, rarity, 30, 100),
			"fertility":inherit_number(left, right, "fertility", 70, rarity, 30, 100), "variegated":rarity >= 2,
			"proposed_rarity":["common","uncommon","rare","legendary"][rarity],
			"sell":roundi(rules.base_value * [1.0,1.5,3.0,8.0][rarity]),
			"growth_minutes":hybrid_minutes(left, right, speed, rarity),
		}
		data.xp += 15
		sync_slots()
	add(id, 1)
	return id

func inherit_number(left: Dictionary, right: Dictionary, characteristic: String, baseline: int, mutation_level: int, minimum: int, maximum: int) -> int:
	var a: int = left.get(characteristic, baseline)
	var b: int = right.get(characteristic, baseline)
	var range_size := 10 + 5 * mutation_level
	return clampi(roundi((a + b) * 0.5) + rng.randi_range(-range_size, range_size), minimum, maximum)

func hybrid_minutes(left: Dictionary, right: Dictionary, speed: int, rarity: int) -> float:
	var inherited: float = (left.growth_minutes + right.growth_minutes) * 50.0 / speed
	return clampf(inherited, 20.0, 180.0 if rarity == 3 else 60.0)

func cross_adenium(first: int, second: int, variety: String) -> String:
	if first == second or variety.strip_edges().is_empty():
		return ""
	var a = data.plants[first]
	var b = data.plants[second]
	if a == null or b == null or stage(a) != 3 or stage(b) != 3 or a.crossed or b.crossed:
		return ""
	var left := info(a.id)
	var right := info(b.id)
	if left.group != "adenium" or right.group != "adenium":
		return ""
	var cost := maxi(12, roundi((left.sell + right.sell) * 0.45))
	if data.coins < cost:
		return ""
	var colors := {"adenium_1":"Rosado","adenium_2":"Blanco","adenium_3":"Rojo","adenium_4":"Púrpura"}
	var a_color: String = left.get("color", colors.get(a.id, "Rosado"))
	var b_color: String = right.get("color", colors.get(b.id, "Rosado"))
	var color: String = [a_color,b_color,"Rosado",a_color + " / " + b_color][rng.randi_range(0, 3)]
	var rarity := mutation(rng.randi_range(0, MUTATION_ROLLS - 1), festival_active())
	var speed := rng.randi_range(85, 115)
	var flower_roll := rng.randi_range(0, 99)
	var double_chance := 40 if a.bloom or b.bloom else 20
	var shape := "Doble" if flower_roll < double_chance else ("Estrellada" if flower_roll < 65 else "Simple")
	var id := "hybrid_%d" % (data.discoveries.size() + 1)
	data.discoveries[id] = {"id":id, "name":variety.strip_edges().left(32), "group":"adenium", "species":"Adenium obesum", "sell":roundi(50.0 * [1.0,1.5,3.0,8.0][rarity]), "growth_minutes":hybrid_minutes(left, right, speed, rarity), "proposed_rarity":["common","uncommon","rare","legendary"][rarity], "parents":[a.id,b.id], "color":color, "size":rng.randi_range(80,120), "shape":shape, "variegated":rarity >= 2, "speed":speed, "resistance":rng.randi_range(45,95), "fertility":rng.randi_range(45,95)}
	data.coins -= cost
	a.crossed = true
	b.crossed = true
	add(id, 1)
	data.xp += 15
	data.daily.crosses += 1
	sync_slots()
	return id

func refresh_day(now: int) -> void:
	var day := floori((now - 21600) / 86400.0)
	if day > int(data.day):
		data.day = day
		data.watered = false
		data.mission = false
		data.ad = false
		data.daily = new_daily()

func new_daily() -> Dictionary:
	return {"waters":[], "sales":0, "crosses":0, "board":false, "gift":false, "trait_orders":[]}

func festival_active() -> bool:
	return int(data.day) % 2 == 0

func board_ready() -> bool:
	return data.daily.waters.size() >= 3 and data.daily.sales >= 2 and data.daily.crosses >= 1

func claim_board() -> bool:
	if not board_ready() or data.daily.board:
		return false
	data.daily.board = true
	data.coins += 500
	data.gems += 10
	return true

func claim_daily_gift() -> bool:
	if data.daily.gift:
		return false
	data.daily.gift = true
	data.gems += 1
	return true

func accelerate(slot: int) -> bool:
	var p = data.plants[slot]
	if p == null or p.left <= 0 or data.gems < 1:
		return false
	data.gems -= 1
	p.left = maxf(0, p.left - 600)
	return true

func rewarded_acceleration(slot: int) -> bool:
	if slot < 0 or slot >= data.plants.size() or data.daily.get("ad_acceleration", false):
		return false
	var plant = data.plants[slot]
	if plant == null or plant.left <= 0:
		return false
	plant.left = maxf(0, plant.left - 600)
	data.daily.ad_acceleration = true
	return true

func claim_mission() -> bool:
	if not data.watered or data.mission:
		return false
	data.mission = true
	data.coins += 5
	return true

func simulated_reward() -> bool:
	if data.ad:
		return false
	data.ad = true
	add("Crecimiento", 1)
	return true

func save(now := int(Time.get_unix_time_from_system())) -> bool:
	data.wall = maxi(now, int(data.wall))
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		last_save_ok = false
		return false
	file.store_string(JSON.stringify(data))
	file.flush()
	file.close()
	if FileAccess.file_exists(path):
		var current = JSON.parse_string(FileAccess.get_file_as_string(path))
		if usable(current):
			var staged_backup := path + ".bak.tmp"
			if DirAccess.copy_absolute(path, staged_backup) != OK or DirAccess.rename_absolute(staged_backup, path + ".bak") != OK:
				last_save_ok = false
				return false
	last_save_ok = DirAccess.rename_absolute(temp, path) == OK
	return last_save_ok

func usable(candidate: Variant) -> bool:
	if not candidate is Dictionary or candidate.get("version") != 1:
		return false
	for key in data:
		if key in ["gems", "daily", "animations", "showcase"] and not candidate.has(key):
			continue
		if not candidate.has(key) or (typeof(candidate[key]) != typeof(data[key]) and not (typeof(data[key]) == TYPE_INT and candidate[key] is float)):
			return false
	if candidate.has("gems") and candidate.gems < 0:
		return false
	for id in candidate.get("showcase", []):
		if not id is String or not candidate.seen.has(id):
			return false
	if candidate.has("daily"):
		var daily: Dictionary = candidate.daily
		if not daily.get("waters") is Array or not daily.get("board") is bool or not daily.get("gift") is bool:
			return false
		if not daily.get("trait_orders", []) is Array:
			return false
		for key in ["ad_water", "ad_acceleration", "shipment_protected"]:
			if not daily.get(key, false) is bool:
				return false
		for key in ["sales", "crosses"]:
			var count: Variant = daily.get(key)
			if not (count is int or count is float) or count < 0:
				return false
	if candidate.coins < 0 or candidate.xp < 0 or candidate.plants.size() < 4 or candidate.plants.size() > 64:
		return false
	for amount in candidate.stock.values():
		if not (amount is int or amount is float) or amount < 0:
			return false
	for p in candidate.plants:
		if p != null:
			if not p is Dictionary:
				return false
			for key in ["id","left","total","water","health","light","nutrients","fed","pot","size","soil","cloned","crossed","bloom"]:
				if not p.has(key):
					return false
			if not (p.total is float or p.total is int) or p.total <= 0:
				return false
			if not catalog.has(p.id) and not candidate.discoveries.has(p.id):
				return false
	return true

func add_starter_plants() -> void:
	var starters := ["philodendron_1", "adenium_1"]
	var starting_xp: int = data.xp
	for index in range(starters.size()):
		var id: String = starters[index]
		var slot := index + 2
		if data.plants[slot] != null:
			continue
		add(id, 1)
		if plant(slot, id):
			var seedling: Dictionary = data.plants[slot]
			seedling.left = seedling.total * 0.62
	data.xp = starting_xp

func load_game(now := int(Time.get_unix_time_from_system())) -> void:
	if not FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".bak"):
		add_starter_plants()
	for candidate in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(candidate))
		if usable(parsed):
			data = parsed
			if not data.has("gems"):
				data.gems = 0
			if not data.has("daily"):
				data.daily = new_daily()
			if not data.daily.has("trait_orders"):
				data.daily.trait_orders = []
			if not data.has("animations"):
				data.animations = true
			if not data.has("showcase"):
				data.showcase = []
			advance(clampf(now - float(data.wall), 0, OFFLINE_CAP))
			data.wall = maxi(now, int(data.wall))
			sync_slots()
			break
	refresh_day(now)

extends SceneTree

const State = preload("res://game/state.gd")
const PATH = "user://test-expansion-v2.json"
var errors := 0

func check(condition: bool, message: String) -> void:
	if not condition:
		errors += 1
		push_error(message)

func set_parents(game, first: String, second: String) -> void:
	game.data.plants[0] = null
	game.data.plants[1] = null
	game.add(first, 1)
	game.add(second, 1)
	check(game.plant(0, first) and game.plant(1, second), "Plantar progenitores")
	game.advance(86400.0)

func seed_for(game, special: bool, succeed := true) -> int:
	for seed in range(20000):
		game.rng.seed = seed
		var roll: int = game.rng.randi_range(0, 9999)
		if special and roll >= 9900 and roll < 9990:
			return seed
		if not special and roll < 9500 and (game.rng.randf() < 0.70) == succeed:
			return seed
	return -1

func _initialize() -> void:
	var game := State.new(PATH)
	check(game.catalog.size() == 28, "28 variedades base")
	check(game.unlocked("anthurium_rojo") and game.unlocked("coleus_verde") and not game.unlocked("coleus_lima"), "Desbloqueos nuevos")
	check(game.buy("coleus_verde") and game.data.coins == 88, "Precio de coleus")
	game.data.coins = 9000
	set_parents(game, "anthurium_rojo", "coleus_verde")
	var before: int = game.data.coins
	check(game.cross(0, 1).is_empty() and game.data.coins == before, "Cruce entre grupos incompatible")
	set_parents(game, "anthurium_blanco", "anthurium_rosado")
	game.rng.seed = seed_for(game, false, false)
	check(game.cross(0, 1) == State.NO_DISCOVERY and game.data.discoveries.is_empty(), "Cruce compatible sin resultado garantizado")
	for group in game.cross_rules:
		for recipe in game.cross_rules[group].discoveries:
			var special: bool = recipe.parents.is_empty()
			var first: String = "anthurium_rojo" if special else recipe.parents[0]
			var second: String = "anthurium_blanco" if special else recipe.parents[1]
			set_parents(game, first, second)
			var clone_method: String = State.METHODS[group]
			check(clone_method == ("Esqueje" if group == "coleus" else "División de mata"), "Método de reproducción")
			check(game.clone_plant(0), "Propagación asexual")
			game.rng.seed = seed_for(game, special)
			var id := game.cross(0, 1)
			check(id == recipe.id and game.count(id) == 1, "Descubrimiento " + str(recipe.id))
			var result := game.info(id)
			if result.is_empty():
				continue
			check(result.parents == [first, second] and result.name == recipe.name, "Linaje y nombre")
			check(result.color in [game.info(first).color, game.info(second).color, "%s / %s" % [game.info(first).color, game.info(second).color]], "Herencia de color")
			check(result.sell == roundi(game.cross_rules[group].base_value * (3.0 if special else 1.0)), "Rareza aplicada una vez")
			check(game.cross(0, 1).is_empty(), "Progenitores usados")
	check(game.data.discoveries.size() == 8, "Ocho descubrimientos registrados")
	check(game.plant(2, "coleus_aurora"), "Plantar un híbrido")
	game.advance(86400.0)
	check(game.clone_plant(2), "Propagación de un híbrido")
	var stock := game.count("coleus_aurora")
	var sale := game.value(game.data.plants[2])
	before = int(game.data.coins)
	check(game.sell(2) and game.data.coins == before + sale, "Venta de híbrido")
	check(game.save(200000), "Guardar expansión")
	var restored := State.new(PATH)
	restored.load_game(200000)
	check(restored.data.discoveries.size() == 8 and restored.count("coleus_aurora") == stock, "Persistencia de descubrimientos")
	for suffix in ["", ".bak", ".tmp", ".bak.tmp"]:
		if FileAccess.file_exists(PATH + suffix):
			DirAccess.remove_absolute(PATH + suffix)
	print("Pruebas de expansión V2: %d errores" % errors)
	quit(1 if errors else 0)

extends SceneTree

const State = preload("res://game/state.gd")
const PATH = "user://test-sheet-art.json"

func _initialize() -> void:
	var game := State.new(PATH)
	var failures := 0
	var ids := game.catalog.keys()
	for rules in game.cross_rules.values():
		for cultivar in rules.discoveries:
			ids.append(cultivar.id)
	for id in ids:
		for stage in ["propagule", "sprout", "young", "adult"]:
			var texture: Texture2D = load("res://art/sheets/%s_%s.png" % [id, stage])
			if texture == null or texture.get_width() < 10 or texture.get_height() < 10:
				failures += 1
	for index in range(8):
		if not ResourceLoader.exists("res://art/sheets/adenium_visual_%d_adult.png" % index):
			failures += 1
	var seed_found := false
	for seed in range(30000):
		game.rng.seed = seed
		if game.rng.randi_range(0, 9999) >= 9990:
			game.rng.seed = seed
			seed_found = true
			break
	game.data.coins = 1000
	game.add("monstera_1", 1)
	game.plant(0, "monstera_1")
	game.advance(36000.0)
	if not seed_found or not game.clone_plant(0) or game.count("legend_monstera") != 1 or game.catalog.has("legend_monstera"):
		failures += 1
	if not game.plant(1, "legend_monstera") or not game.save(100000):
		failures += 1
	var restored := State.new(PATH)
	restored.load_game(100000)
	if restored.info("legend_monstera").get("art_key") != "legend_monstera" or restored.data.plants[1] == null:
		failures += 1
	if not ResourceLoader.exists("res://art/sheets/legend_monstera_adult.png"):
		failures += 1
	for suffix in ["", ".bak", ".tmp", ".bak.tmp"]:
		if FileAccess.file_exists(PATH + suffix):
			DirAccess.remove_absolute(PATH + suffix)
	print("Láminas: %d etapas verificadas, %d errores" % [ids.size() * 4, failures])
	quit(1 if failures else 0)

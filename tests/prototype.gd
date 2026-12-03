extends SceneTree

const State = preload("res://game/state.gd")
const PATH = "user://test-prototype.json"
var failures := 0

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _initialize() -> void:
	var game := State.new(PATH)
	check(game.catalog.size() == 28 and State.GROUPS.size() == 7, "Catálogo completo")
	check(game.data.coins == 100 and game.data.plants.size() == 4, "Saldo y espacios iniciales")
	check(not game.buy("monstera_4"), "Bloqueo de rareza")
	check(not game.plant(0,"philodendron_1"), "No se planta sin inventario")
	check(game.buy("philodendron_1") and game.plant(0,"philodendron_1"), "Comprar y plantar")
	var seedling: Dictionary = game.data.plants[0].duplicate()
	seedling.left -= 46.0
	check(game.stage(seedling) == 1 and seedling.total == 300.0, "Primer brote en aproximadamente 45 segundos y adulta en cinco minutos")
	check(not game.plant(0,"philodendron_1") and game.count("philodendron_1") == 0, "Consumo de un esqueje")
	check(not game.sell(0) and game.data.coins == 90, "Una planta inmadura no se vende")
	game.water(0)
	check(game.claim_mission() and not game.claim_mission(), "Misión sin duplicación")
	check(game.simulated_reward() and not game.simulated_reward(), "Recompensa sin duplicación")
	check(game.fertilize(0,"Crecimiento") and is_equal_approx(game.data.plants[0].left, 240.0), "Anticipo del 20 %")
	check(not game.fertilize(0,"Crecimiento"), "Sin consumo de inventario inexistente")
	check(game.save(100000), "Escritura de partida")
	var resumed := State.new(PATH)
	resumed.load_game(99990)
	check(is_equal_approx(resumed.data.plants[0].left, 240.0), "Reloj hacia atrás")
	resumed = State.new(PATH)
	resumed.load_game(100240)
	check(resumed.stage(resumed.data.plants[0]) == 3, "Crecimiento offline")
	check(resumed.sell(0,false,true) and resumed.data.coins == 128, "Entrega de pedido")
	check(not resumed.sell(0,false,true), "No se duplica la venta")
	check(resumed.save(100240), "Segundo guardado")
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("null")
	file.close()
	resumed = State.new(PATH)
	resumed.load_game(100000)
	check(resumed.data.plants[0] != null and resumed.data.coins == 95, "Recuperación desde respaldo")
	resumed.data.coins = 200
	resumed.buy("adenium_1")
	resumed.buy("adenium_1")
	resumed.plant(1,"adenium_1")
	resumed.plant(2,"adenium_1")
	resumed.advance(1200)
	var saved_day: int = resumed.data.day
	resumed.data.day = 1
	check(resumed.cross_mutation_odds(1, 2) == [4.0, 0.9, 0.1], "Probabilidades mostradas antes del cruce")
	resumed.data.day = 2
	check(resumed.cross_mutation_odds(1, 2) == [3.73, 1.17, 0.1], "Probabilidades durante el festival")
	resumed.data.day = saved_day
	check(resumed.cross(0,1,"Incompatible").is_empty(), "Cruce incompatible")
	resumed.rng.seed = 170
	var id := resumed.cross(1,2,"Turrialba")
	check(not id.is_empty() and resumed.count(id) == 1 and resumed.info(id).parents.size() == 2, "Descubrimiento reproducible")
	check(resumed.cross(1,2,"Duplicado").is_empty(), "Límite por progenitor")
	check(resumed.clone_plant(0) and not resumed.clone_plant(0), "Límite de reproducción asexual")
	var rolls := [0, 0, 0, 0]
	for roll in range(10000):
		rolls[resumed.mutation(roll)] += 1
	check(rolls == [9500, 400, 90, 10], "Distribución exacta de las mutaciones")
	check(resumed.buy("Cerámica") and resumed.buy("Arena gruesa") and resumed.buy("Tierra orgánica"), "Compra de insumos")
	var mix: Array[String] = ["Arena gruesa","Tierra orgánica"]
	check(resumed.repot(0,"Cerámica",1,mix), "Trasplante con mezcla")
	check(resumed.count("Tierra orgánica") == 0 and resumed.value(resumed.data.plants[0],true) == 51, "Inventario y prima de cerámica")
	check(resumed.sell(0) and resumed.count("Cerámica") == 1, "Reutilización de maceta")
	check(resumed.data.plants.size() == 8, "Ampliación por nivel")
	resumed.data.coins = 0
	check(not resumed.buy("Tierra orgánica") and resumed.data.coins == 0, "Saldo no negativo")
	resumed.data.coins = 500
	resumed.data.xp = 280
	resumed.sync_slots()
	resumed.buy("monstera_4")
	resumed.plant(7,"monstera_4")
	# Simular un ejemplar de doce horas guardado antes del ajuste de catálogo.
	resumed.data.plants[7].left = 43200.0
	resumed.data.plants[7].total = 43200.0
	resumed.data.plants.resize(64)
	resumed.data.plants[63] = resumed.data.plants[7].duplicate()
	check(resumed.save(100240), "Guardar híbrido y cultivo de larga duración")
	var later := State.new(PATH)
	later.load_game(200000)
	check(later.info(id).name == "Turrialba" and later.count(id) == 1, "Persistencia genética")
	check(is_equal_approx(later.data.plants[7].left, 14400.0), "Tope de ocho horas offline")
	check(later.data.plants.size() == 64 and later.data.plants[63].id == "monstera_4", "Capacidad anterior y ejemplares en las últimas mesas se conservan")
	check(resumed.mutation(9873, true) == 2 and resumed.mutation(9873) == 1, "Festival aplica el aumento relativo")
	resumed.water(1)
	resumed.water(1)
	resumed.water(2)
	check(resumed.data.daily.waters.size() == 3, "Tres espacios de riego distintos")
	check(resumed.sell(1) and resumed.board_ready(), "El tablero registra ventas y cruces")
	check(resumed.claim_board() and not resumed.claim_board(), "La misión completa se cobra una sola vez")
	check(resumed.claim_daily_gift() and not resumed.claim_daily_gift() and resumed.data.gems == 11, "Saldo y regalo diario")
	check(resumed.accelerate(7) and resumed.data.gems == 10 and is_equal_approx(resumed.data.plants[7].left, 42600.0), "Acelerar gasta una gema y resta diez minutos")
	check(resumed.save(100240), "Guardar gemas y tablero")
	var reward_save := State.new(PATH)
	reward_save.load_game(100240)
	check(reward_save.data.gems == 10 and reward_save.data.daily.board, "Persistencia de gemas y recompensa")
	reward_save.refresh_day(200000)
	check(not reward_save.data.daily.board and reward_save.data.daily.waters.is_empty() and reward_save.data.gems == 10, "Reinicio diario conserva gemas")
	var legacy: Dictionary = resumed.data.duplicate(true)
	for key in ["gems", "daily", "animations"]:
		legacy.erase(key)
	file = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	var migrated := State.new(PATH)
	migrated.load_game(100240)
	check(migrated.data.gems == 0 and migrated.data.plants[7] != null and migrated.data.coins == resumed.data.coins, "Migración de partida anterior")
	migrated.data.coins = 100
	migrated.data.plants[2].pot = "Inteligente"
	migrated.data.plants[2].water = 0.0
	migrated.data.plants[7].water = 20.0
	migrated.data.plants[63].water = 5.0
	var dry := migrated.dry_slots()
	check(7 in dry and 63 in dry and 2 not in dry, "El paquete identifica plantas sedientas en todas las zonas y excluye macetas inteligentes")
	check(migrated.buy(State.WATER_PACK) and migrated.data.coins == 100 - State.WATER_PACK_PRICE, "Compra del paquete de riego con monedas")
	check(migrated.use_water_pack() == dry.size() and migrated.data.plants[63].water == 100.0, "Un paquete riega todas las plantas elegibles")
	check(migrated.buy(State.WATER_PACK) and migrated.use_water_pack() == 0 and migrated.count(State.WATER_PACK) == 1, "El paquete se conserva si nadie necesita riego")
	migrated.data.plants[63].water = 0.0
	check(migrated.rewarded_water() == 1 and migrated.rewarded_water() == 0 and migrated.count(State.WATER_PACK) == 1, "Riego por anuncio una vez al día sin consumir el paquete")
	migrated.data.plants[63].left = 900.0
	check(migrated.rewarded_acceleration(63) and not migrated.rewarded_acceleration(63) and migrated.data.plants[63].left == 300.0, "Aceleración por anuncio una vez al día")
	migrated.data.day = 3
	check(migrated.security_event_pending() and migrated.trait_order_bonus() == 0 and migrated.shipment_suspect() == "Nico", "El evento solo afecta la bonificación")
	check(not migrated.identify_thief("Mara") and migrated.identify_thief("Nico") and migrated.trait_order_bonus() == 12, "Resolver la pista protege el pedido")
	migrated.refresh_day(6 * 86400 + 21600)
	check(migrated.shipment_suspect() == "Mara" and migrated.hire_guard(false) and migrated.trait_order_bonus() == 12, "El segundo personaje rota y se puede contratar vigilancia")
	migrated.refresh_day(9 * 86400 + 21600)
	var coins_before: int = migrated.data.coins
	check(migrated.hire_guard(true) and migrated.data.coins == coins_before and migrated.data.plants[63] != null, "La guardia por anuncio no cuesta monedas y se conservan las plantas")
	for suffix in ["", ".bak", ".tmp", ".bak.tmp"]:
		if FileAccess.file_exists(PATH + suffix):
			DirAccess.remove_absolute(PATH + suffix)
	print("Pruebas del prototipo: %d errores" % failures)
	quit(1 if failures else 0)

extends SceneTree

const SCENE = preload("res://game/main.tscn")
const TEST_SAVE = "user://test-interface.json"

func _initialize() -> void:
	call_deferred("verify")

func button(node: Node, caption: String) -> Button:
	for child in node.get_children():
		if child is Button and child.text.begins_with(caption):
			return child
		var nested := button(child, caption)
		if nested != null:
			return nested
	return null

func press(node: Node, caption: String) -> bool:
	var control := button(node, caption)
	if control == null or control.disabled:
		push_error("Botón no disponible: " + caption)
		return false
	control.pressed.emit()
	return true

func pointer(position: Vector2, pressed: bool) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.position = position
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.pressed = pressed
	return event

func swipe_over(control: Button, screen: Control) -> bool:
	var start_scroll: int = screen.scroll.scroll_vertical
	# The headless display exposes native ScrollContainer touch handling via emulation.
	Input.emulate_touch_from_mouse = true
	var start := control.get_global_rect().get_center()
	root.push_input(pointer(start, true), true)
	var drag := InputEventMouseMotion.new()
	drag.position = start - Vector2(0, 105)
	drag.relative = Vector2(0, -105)
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(drag, true)
	root.push_input(pointer(drag.position, false), true)
	Input.emulate_touch_from_mouse = false
	return screen.scroll.scroll_vertical > start_scroll

func verify() -> void:
	var screen = SCENE.instantiate()
	screen.game.path = TEST_SAVE
	root.add_child(screen)
	await process_frame
	var ok: bool = screen.hero != null and screen.game.data.coins == 100
	ok = screen.game.data.xp == 0 and screen.game.data.plants[0] == null and ok
	for slot in [2, 3]:
		var starter: Node = screen.body.find_child("Bench%d" % slot, true, false)
		ok = starter != null and starter.get_node("Plant").texture != null and ok
	screen.plant_shortcut.pressed.emit()
	ok = screen.tab == 1 and ok
	await process_frame
	await process_frame
	var buy_button := button(screen.body, "+")
	ok = buy_button != null and swipe_over(buy_button, screen) and screen.game.data.coins == 100 and ok
	ok = not screen.scroll.get_v_scroll_bar().visible and ok
	ok = press(screen.body, "+") and ok
	ok = press(screen.body, "Monsteras") and ok
	ok = press(screen.body, "+") and ok
	ok = screen.shop_order.size() == 2 and screen.shop_checkout.text.begins_with("Comprar 2") and ok
	ok = press(screen.body, "−") and press(screen.body, "Filodendros") and ok
	ok = screen.shop_checkout.text == "Comprar 1 · 10 monedas" and ok
	ok = press(screen.root, "Comprar 1 · 10 monedas") and ok
	var plot: Button = screen.body.find_child("Bench0", true, false)
	ok = screen.tab == 0 and screen.game.count("philodendron_1") == 0 and plot != null and ok
	var initial_texture: Texture2D = plot.get_node("Plant").texture
	ok = initial_texture != null and initial_texture == screen.planted_texture(screen.game.info("philodendron_1"), 0, "Básica") and ok
	for child in plot.get_children():
		ok = not child is PanelContainer and ok
	screen.selected = 1
	plot.pressed.emit()
	ok = screen.selected == 0 and ok
	ok = press(screen.body, "Regar") and ok
	screen.game.add("Crecimiento", 1)
	ok = press(screen.body, "Fertilizar") and ok
	var fertilizer_popup: Node = screen.get_child(screen.get_child_count() - 1)
	ok = fertilizer_popup is ConfirmationDialog and fertilizer_popup.visible and ok
	fertilizer_popup.hide()
	fertilizer_popup.confirmed.emit()
	ok = screen.game.count("Crecimiento") == 0 and ok
	ok = screen.game.data.plants[0].pot == "Básica" and ok
	ok = press(screen.body, "Trasplantar") and ok
	var empty_dialog: Node = screen.get_node("RepotDialog")
	ok = button(empty_dialog, "Ir a Macetas") != null and ok
	ok = press(empty_dialog, "Cerrar") and ok
	await process_frame
	screen.game.add("Cerámica", 1)
	ok = press(screen.body, "Trasplantar") and ok
	var repot: Node = screen.get_node("RepotDialog")
	await process_frame
	await process_frame
	var confirm := button(repot, "Confirmar")
	ok = confirm != null and confirm.get_global_rect().end.y <= root.get_visible_rect().end.y and ok
	ok = press(repot, "Confirmar") and screen.game.data.plants[0].pot == "Cerámica" and ok
	ok = screen.game.count("Cerámica") == 0 and screen.game.data.plants[0].soil == "Mezcla básica" and ok
	plot = screen.body.find_child("Bench0", true, false)
	ok = plot.get_node("Plant").texture != initial_texture and plot.get_node("Plant").texture == screen.planted_texture(screen.game.info("philodendron_1"), screen.game.stage(screen.game.data.plants[0]), "Cerámica") and ok
	screen.open_tab(2)
	screen.open_tab(3)
	var found_miniature: bool = screen.body.get_child(3).find_children("*", "TextureRect", true, false).size() == 1
	ok = found_miniature and ok
	screen.open_tab(4)
	ok = press(screen.body, "Reclamar · 5 monedas") and ok
	ok = press(screen.body, "Simular recompensa") and ok
	ok = not screen.game.data.ad and press(screen.get_node("RewardOffer"), "Simular anuncio") and screen.game.data.ad and ok
	screen.open_tab(0)
	ok = button(screen.body, "Vender · 25").disabled and ok
	screen.game.advance(301.0)
	screen.tick()
	var adult: Node = screen.body.find_child("Bench0", true, false)
	ok = adult.get_node("Plant").texture == screen.planted_texture(screen.game.info("philodendron_1"), 3, "Cerámica") and adult.get_node("Plant").texture != initial_texture and ok
	ok = press(screen.body, "Vender con maceta · 51") and ok
	ok = screen.game.data.coins == 146 and screen.game.count("Cerámica") == 0 and screen.game.data.plants[0] == null and ok
	for level in [[30,8], [100,12], [280,16], [650,16]]:
		screen.game.data.xp = level[0]
		screen.game.sync_slots()
		screen.render(true)
		ok = screen.game.data.plants.size() == level[1] and screen.body.find_child("Bench0", true, false) != null and ok
	var normal_plot: Control = screen.body.find_child("Bench0", true, false)
	var normal_height := normal_plot.custom_minimum_size.y
	screen.change_zoom(-1)
	var zoomed_plot: Control = screen.body.find_child("Bench0", true, false)
	ok = zoomed_plot.custom_minimum_size.y < normal_height and ok
	screen.change_zoom(1)
	screen.game.data.plants.resize(64)
	screen.game.add("adenium_1", 1)
	ok = screen.game.plant(63, "adenium_1") and ok
	screen.render(true)
	await process_frame
	await process_frame
	var first_plot: Button = screen.body.find_child("Bench0", true, false)
	ok = swipe_over(first_plot, screen) and screen.selected == 0 and ok
	screen.open_nursery_zone(7)
	await process_frame
	await process_frame
	var last_plot: Button = screen.body.find_child("Bench63", true, false)
	ok = last_plot != null and last_plot.get_node("Plant").texture != null and ok
	screen.scroll.ensure_control_visible(last_plot)
	ok = screen.scroll.scroll_vertical > 0 and ok
	last_plot.pressed.emit()
	ok = screen.selected == 63 and press(screen.body, "Regar") and ok
	screen.selected = 0
	for slot in range(2, 64):
		screen.game.data.plants[slot] = screen.game.data.plants[63].duplicate()
	screen.game.data.coins = 1
	screen.open_tab(1)
	ok = press(screen.body, "+") and press(screen.body, "+") and press(screen.body, "Monsteras") and press(screen.body, "+") and ok
	ok = screen.shop_checkout.disabled and not screen.game.buy_plants(screen.shop_order) and screen.game.data.coins == 1 and ok
	screen.game.data.coins = 100
	screen.render()
	var charge: int = screen.game.plant_order_total(screen.shop_order)
	ok = press(screen.root, "Comprar 3") and ok
	ok = screen.game.data.coins == 100 - charge and screen.shop_order.is_empty() and not screen.game.data.plants.has(null) and ok
	ok = screen.game.count("monstera_1") == 1 and screen.game.count("philodendron_1") == 0 and ok
	screen.open_tab(2)
	var balance: int = screen.game.data.coins
	ok = press(screen.body, "Probar un cruce guiado") and ok
	var demo_dialog := screen.get_child(screen.get_child_count() - 1) as AcceptDialog
	ok = demo_dialog != null and press(demo_dialog, "Polinizar en la demostración") and ok
	var demo_result := screen.get_child(screen.get_child_count() - 1) as AcceptDialog
	ok = demo_result != null and demo_result.title == "Resultado del cruce" and screen.game.data.discoveries.is_empty() and screen.game.data.coins == balance and ok
	demo_result.queue_free()
	screen.open_tab(3)
	ok = press(screen.body, "Exhibir") and screen.game.data.showcase.size() == 1 and ok
	screen.group_filter = "showcase"
	screen.render()
	ok = press(screen.body, "Quitar de exhibición") and screen.game.data.showcase.is_empty() and ok
	screen.queue_free()
	await process_frame
	for suffix in ["", ".bak", ".tmp", ".bak.tmp"]:
		if FileAccess.file_exists(TEST_SAVE + suffix):
			DirAccess.remove_absolute(TEST_SAVE + suffix)
	print("Flujo de interfaz: %s" % ("correcto" if ok else "falló"))
	quit(0 if ok else 1)

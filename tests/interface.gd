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

func verify() -> void:
	var screen = SCENE.instantiate()
	screen.game.path = TEST_SAVE
	root.add_child(screen)
	await process_frame
	var ok: bool = screen.hero != null and screen.game.data.coins == 100
	ok = press(screen.body, "Ir a la tienda") and ok
	ok = press(screen.body, "Comprar · 10 monedas") and ok
	screen.open_tab(0)
	ok = press(screen.body, "Plantar Verde") and ok
	ok = press(screen.body, "Regar") and ok
	ok = press(screen.body, "Trasplantar") and ok
	var popup := screen.get_child(screen.get_child_count() - 1)
	ok = popup is ConfirmationDialog and popup.visible and ok
	popup.hide()
	popup.queue_free()
	screen.open_tab(2)
	screen.open_tab(3)
	screen.open_tab(4)
	ok = press(screen.body, "Reclamar · 5 monedas") and ok
	ok = press(screen.body, "Simular recompensa") and ok
	screen.open_tab(0)
	ok = button(screen.body, "Vender · 25").disabled and ok
	screen.game.advance(301.0)
	screen.tick()
	ok = press(screen.body, "Vender · 25") and ok
	ok = screen.game.data.coins == 120 and screen.game.data.plants[0] == null and ok
	screen.queue_free()
	await process_frame
	for suffix in ["", ".bak", ".tmp", ".bak.tmp"]:
		if FileAccess.file_exists(TEST_SAVE + suffix):
			DirAccess.remove_absolute(TEST_SAVE + suffix)
	print("Flujo de interfaz: %s" % ("correcto" if ok else "falló"))
	quit(0 if ok else 1)

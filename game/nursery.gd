extends Control

const State = preload("res://game/state.gd")
const CREAM := Color("#f5e8cd")
const MUTED := Color("#abc4ae")
const GOLD := Color("#e9ba66")
const INK := Color("#382a1b")
const GROUP_ICONS := {"philodendron":"♥","monstera":"✿","adenium":"❀","zz":"❧","cactus":"♠"}
const BENCHES := [Vector2(0.27, 0.43), Vector2(0.72, 0.43), Vector2(0.24, 0.73), Vector2(0.75, 0.73)]
const RARITIES := {"common":"Común","uncommon":"Poco común","rare":"Rara","legendary":"Legendaria"}

var game := State.new()
var root: VBoxContainer
var body: VBoxContainer
var scroll: ScrollContainer
var coins: Label
var progress: Label
var xp_bar: ProgressBar
var notice: Label
var live: Array[Dictionary] = []
var nav: Array[Button] = []
var tab := 0
var selected := 0
var shop_mode := 0
var group_filter := ""
var notice_text := ""
var last_tick := 0
var checkpoint := 0
var stages: Array[int] = []
var hero: Texture2D
var plant_art: Dictionary = {}
var water_markers: Dictionary = {}
var paused := false

func _ready() -> void:
	game.load_game()
	game.save()
	last_tick = Time.get_ticks_msec()
	if ResourceLoader.exists("res://art/greenhouse.jpg"):
		hero = load("res://art/greenhouse.jpg")
	for group in State.GROUPS:
		plant_art[group] = load("res://art/plants/%s.png" % group)
	build_shell()
	render()
	var ticker := Timer.new()
	ticker.wait_time = 1
	ticker.timeout.connect(tick)
	add_child(ticker)
	ticker.start()

func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what == NOTIFICATION_APPLICATION_PAUSED:
		tick()
		game.save()
		paused = true
	elif what == NOTIFICATION_APPLICATION_RESUMED and paused:
		var now := int(Time.get_unix_time_from_system())
		game.advance(clampf(now - float(game.data.wall), 0, State.OFFLINE_CAP))
		game.refresh_day(now)
		game.save(now)
		last_tick = Time.get_ticks_msec()
		paused = false
		render()

func flat(color: Color, radius: int, border := Color.TRANSPARENT) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.set_border_width_all(1)
	box.border_color = border
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	return box

func stack(parent: Node, vertical := true) -> BoxContainer:
	var box: BoxContainer = VBoxContainer.new() if vertical else HBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_theme_constant_override("separation", 8)
	parent.add_child(box)
	return box

func label(parent: Node, value: String, font_size := 17, color := CREAM) -> Label:
	var item := Label.new()
	item.text = value
	item.add_theme_font_size_override("font_size", font_size)
	item.add_theme_color_override("font_color", color)
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(item)
	return item

func action(parent: Node, title: String, callback: Callable, enabled := true, strong := false) -> Button:
	var button := Button.new()
	button.text = title
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.custom_minimum_size.y = 44
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_stylebox_override("normal", flat(Color("#d7ad62") if strong else Color("#254a39"), 10, Color("#52775d")))
	button.add_theme_stylebox_override("hover", flat(Color("#ebc47e") if strong else Color("#35634a"), 10, GOLD))
	button.add_theme_stylebox_override("pressed", flat(Color("#567f5b"), 10, GOLD))
	button.add_theme_stylebox_override("disabled", flat(Color("#21352e"), 10))
	button.add_theme_stylebox_override("focus", flat(Color.TRANSPARENT, 10, GOLD))
	button.add_theme_color_override("font_color", Color("#142519") if strong else CREAM)
	button.add_theme_color_override("font_hover_color", Color("#142519") if strong else CREAM)
	button.add_theme_color_override("font_disabled_color", Color("#9aaea1"))
	button.disabled = not enabled
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func card(parent: Node, light := false) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_theme_stylebox_override("panel", flat(Color("#f5e3ba"), 16, Color("#ba873b")) if light else flat(Color("#162d25"), 14, Color("#355345")))
	parent.add_child(panel)
	return stack(panel)

func build_shell() -> void:
	var back := Panel.new()
	back.add_theme_stylebox_override("panel", flat(Color("#0b1c17"), 0))
	add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margins := MarginContainer.new()
	add_child(margins)
	margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]:
		margins.add_theme_constant_override("margin_" + side, 12)
	root = stack(margins)
	var header := card(root)
	var line := stack(header, false)
	var brand := label(line, "❧  Plant Genetics Tycoon", 22)
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brand.autowrap_mode = TextServer.AUTOWRAP_OFF
	brand.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	coins = label(line, "", 21, GOLD)
	coins.autowrap_mode = TextServer.AUTOWRAP_OFF
	coins.custom_minimum_size.x = 94
	coins.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	progress = label(header, "", 14, MUTED)
	xp_bar = meter(header, Color("#0c2116"), Color("#88bc50"), 6)
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.scroll_deadzone = 12
	root.add_child(scroll)
	body = stack(scroll)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	notice = label(root, "", 14, GOLD)
	var footer := stack(root, false)
	var tabs := ["⌂\nVivero", "▣\nTienda", "✿\nGenética", "▤\nColección", "◆\nMercado"]
	for index in range(tabs.size()):
		var button := action(footer, tabs[index], open_tab.bind(index))
		button.add_theme_font_size_override("font_size", 13)
		button.custom_minimum_size.y = 54
		for state in ["normal","hover","pressed","disabled","focus"]:
			var style := button.get_theme_stylebox(state).duplicate()
			style.content_margin_left = 4
			style.content_margin_right = 4
			button.add_theme_stylebox_override(state, style)
		nav.append(button)

func open_tab(index: int) -> void:
	tab = index
	notice_text = ""
	render(true)

func commit(ok: bool, success: String, failure := "No se pudo completar. Revisá los requisitos.") -> void:
	notice_text = success if ok else failure
	if ok and not game.save():
		notice_text += " Hay un problema de guardado."
	render()

func tick() -> void:
	if paused:
		return
	var now := Time.get_ticks_msec()
	game.advance(maxf(0, (now - last_tick) / 1000.0))
	last_tick = now
	var previous_day = game.data.day
	game.refresh_day(int(Time.get_unix_time_from_system()))
	if now - checkpoint >= 10000:
		game.save()
		checkpoint = now
	if game.data.day != previous_day or (tab in [0, 2, 4] and stages != plant_stages()):
		render()
		return
	for slot in water_markers:
		water_markers[slot].visible = game.data.plants[slot].water < 25
	for watch in live:
		var p: Dictionary = game.data.plants[watch.slot]
		if game.stage(p) != watch.stage:
			render()
			break
		watch.label.text = plant_status(p)
		watch.bar.value = growth(p)

func plant_stages() -> Array[int]:
	var result: Array[int] = []
	for p in game.data.plants:
		result.append(-1 if p == null else game.stage(p))
	return result

func render(reset_scroll := false) -> void:
	var y := 0 if reset_scroll else scroll.scroll_vertical
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	live.clear()
	water_markers.clear()
	stages = plant_stages()
	coins.text = "● %s" % int(game.data.coins)
	coins.tooltip_text = "Monedas virtuales"
	var level := game.level()
	var target: int = State.XP[mini(level + 1, State.XP.size() - 1)]
	progress.text = "Nivel %d · %s     /     %d de %d XP" % [level + 1, State.LEVELS[level], int(game.data.xp), target]
	xp_bar.value = 100.0 if level == State.XP.size() - 1 else 100.0 * (game.data.xp - State.XP[level]) / (target - State.XP[level])
	notice.text = notice_text
	notice.visible = not notice_text.is_empty()
	for i in range(nav.size()):
		var nav_style := flat(Color("#436e29") if tab == i else Color("#3b291e"), 10, GOLD if tab == i else Color("#855c36"))
		nav_style.content_margin_left = 4
		nav_style.content_margin_right = 4
		nav[i].add_theme_stylebox_override("normal", nav_style)
	match tab:
		0: nursery()
		1: store()
		2: genetics()
		3: collection()
		4: market()
	scroll.set_deferred("scroll_vertical", y)

func heading(title: String, subtitle: String) -> void:
	label(body, title, 30)
	label(body, subtitle, 15, MUTED)

func stage_name(p: Dictionary) -> String:
	if game.stage(p) == 0:
		return State.METHODS[game.info(p.id).group]
	return ["","Brote","Joven","Adulta"][game.stage(p)]

func plant_status(p: Dictionary) -> String:
	var time := ceili(p.left)
	var remaining := "Lista" if time == 0 else "%d:%02d" % [time / 60, time % 60]
	return "%s · %s\nHumedad %d%% · Salud %d%% · Luz %d%% · Nutrientes %d%%" % [stage_name(p), remaining, int(p.water), int(p.health), p.light, p.nutrients]

func growth(p: Dictionary) -> float:
	return clampf(100.0 * (1.0 - p.left / p.total), 0.0, 100.0)

func meter(parent: Node, track: Color, fill: Color, height: int) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size.y = height
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for style_name in ["background", "fill"]:
		var style := flat(track if style_name == "background" else fill, 6)
		style.content_margin_top = 0
		style.content_margin_bottom = 0
		bar.add_theme_stylebox_override(style_name, style)
	parent.add_child(bar)
	return bar

func watch_plant(parent: Node, slot: int, p: Dictionary) -> void:
	var status := label(parent, plant_status(p), 13, INK)
	var bar := meter(parent, Color("#dac49a"), Color("#537e2d"), 9)
	bar.value = growth(p)
	live.append({"slot":slot,"label":status,"stage":game.stage(p),"bar":bar})

func picture(parent: Control, texture: Texture2D) -> TextureRect:
	var view := TextureRect.new()
	view.texture = texture
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(view)
	return view

func bench_plot(frame: Control, slot: int, anchor: Vector2) -> void:
	var p = game.data.plants[slot]
	var title := "+  Espacio %d" % (slot + 1)
	var item: Dictionary
	var size_px := 0
	if p != null:
		item = game.info(p.id)
		title = item.name
		size_px = [58, 87, 117, 150][game.stage(p)]
	var hit := Button.new()
	hit.name = "Bench%d" % slot
	hit.mouse_filter = Control.MOUSE_FILTER_PASS
	hit.tooltip_text = title
	hit.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	hit.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	hit.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	hit.add_theme_stylebox_override("focus", flat(Color.TRANSPARENT, 14, GOLD))
	hit.pressed.connect(func(): selected = slot; render())
	frame.add_child(hit)
	hit.anchor_left = anchor.x
	hit.anchor_right = anchor.x
	hit.anchor_top = anchor.y
	hit.anchor_bottom = anchor.y
	hit.offset_left = -58
	hit.offset_right = 58
	hit.offset_top = -maxi(20, size_px)
	hit.offset_bottom = 32
	if p != null:
		if slot == selected:
			var ring := Panel.new()
			ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var rim := flat(Color("#f7ce512f"), 17, Color("#ffe39b"))
			rim.set_border_width_all(2)
			rim.shadow_color = Color("#ffba43ad")
			rim.shadow_size = 5
			ring.add_theme_stylebox_override("panel", rim)
			ring.position = Vector2(17, size_px - 23)
			ring.size = Vector2(82, 24)
			hit.add_child(ring)
		var sprite := picture(hit, plant_art[item.group])
		sprite.name = "Plant"
		sprite.position = Vector2((116 - size_px) / 2.0, 0)
		sprite.size = Vector2(size_px, size_px)
		var dry_marker := label(hit, "Falta agua", 12, CREAM)
		dry_marker.position = Vector2(52, 8)
		dry_marker.add_theme_color_override("font_outline_color", Color("#18314a"))
		dry_marker.add_theme_constant_override("outline_size", 5)
		dry_marker.visible = p.water < 25
		water_markers[slot] = dry_marker
		if slot != selected:
			return
	var badge := Label.new()
	badge.text = title
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_color_override("font_color", GOLD if selected == slot else CREAM)
	badge.add_theme_font_size_override("font_size", 13)
	var background := PanelContainer.new()
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.add_theme_stylebox_override("panel", flat(Color("#15271de9"), 12, GOLD if selected == slot else Color("#ac8a57")))
	hit.add_child(background)
	background.anchor_top = 1.0
	background.anchor_bottom = 1.0
	background.anchor_right = 1.0
	background.offset_top = -30
	background.add_child(badge)

func nursery() -> void:
	var heading_row := stack(body, false)
	var title := label(heading_row, "Mi vivero", 27)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var occupied: int = game.data.plants.filter(func(p): return p != null).size()
	var count_label := label(heading_row, "%d/%d espacios" % [occupied, game.data.plants.size()], 14, MUTED)
	count_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var frame := Control.new()
	frame.custom_minimum_size.y = 358
	frame.clip_contents = true
	frame.mouse_filter = Control.MOUSE_FILTER_PASS
	body.add_child(frame)
	var art := picture(frame, hero)
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var first := selected - selected % 4
	for slot in range(first, mini(first + 4, game.data.plants.size())):
		bench_plot(frame, slot, BENCHES[slot - first])
	if game.data.plants.size() > 4:
		var pages := stack(body, false)
		action(pages, "← Espacios", func(): selected = first - 4; render(), first > 0)
		action(pages, "Espacios →", func(): selected = first + 4; render(), first + 4 < game.data.plants.size())
	var chosen = game.data.plants[selected]
	var detail := card(body, chosen != null)
	if chosen == null:
		label(detail, "Espacio %02d" % (selected + 1), 22)
		var available := false
		for id in game.data.stock:
			if game.count(id) > 0 and not game.info(id).is_empty():
				available = true
				action(detail, "Plantar %s · %d disponibles" % [game.info(id).name, game.count(id)], func(): commit(game.plant(selected, id), "Plantaste una variedad."), true, true)
		if not available:
			label(detail, "Comprá un esqueje de filodendro verde para empezar.", 16, MUTED)
			action(detail, "Ir a la tienda", open_tab.bind(1), true, true)
		return
	var item := game.info(chosen.id)
	var summary := stack(detail, false)
	var thumbnail := picture(summary, plant_art[item.group])
	thumbnail.custom_minimum_size = Vector2(74, 74)
	var facts := stack(summary) as VBoxContainer
	facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	facts.add_theme_constant_override("separation", 3)
	label(facts, str(item.name), 23, INK)
	label(facts, "%s · %s" % [item.species, RARITIES[item.proposed_rarity]], 13, Color("#70502b"))
	watch_plant(facts, selected, chosen)
	var actions := stack(detail, false)
	actions.add_theme_constant_override("separation", 5)
	care_action(actions, "Regar", water_selected, Color("#176485"))
	care_action(actions, "Fertilizar", show_fertilizer, Color("#456c26"))
	care_action(actions, "Trasplantar", show_repot, Color("#7c502b"))
	var ready := game.stage(chosen) == 3
	care_action(actions, "Reproducir", open_tab.bind(2), Color("#714593"), ready)
	care_action(actions, "Vender · %d" % game.value(chosen), func(): commit(game.sell(selected), "Vendiste la planta."), Color("#8a5711"), ready)
	if ready and chosen.pot == "Cerámica":
		action(detail, "Vender con maceta · %d" % game.value(chosen, true), func(): commit(game.sell(selected, true), "Vendiste la planta con su maceta."))

func care_action(parent: Node, title: String, callback: Callable, color: Color, enabled := true) -> void:
	var button := action(parent, title, callback, enabled)
	button.add_theme_font_size_override("font_size", 13)
	for style_name in ["normal", "hover", "pressed", "disabled"]:
		var tone := color
		match style_name:
			"hover": tone = color.lightened(0.14)
			"pressed": tone = color.darkened(0.15)
			"disabled": tone = Color("#725f49")
		var style := flat(tone, 9, Color("#b99154"))
		style.content_margin_left = 5
		style.content_margin_right = 5
		button.add_theme_stylebox_override(style_name, style)

func show_fertilizer() -> void:
	var chosen: Dictionary = game.data.plants[selected]
	var group: String = game.info(chosen.id).group
	var available: Array[String] = []
	for name in State.FERTILIZERS:
		if game.count(name) > 0 and (name != "Floración" or group == "adenium"):
			available.append(name)
	if chosen.fed == game.stage(chosen):
		commit(false, "", "Esta planta ya recibió fertilizante en esta etapa.")
		return
	if available.is_empty():
		shop_mode = 1
		open_tab(1)
		return
	var popup := ConfirmationDialog.new()
	popup.title = "Fertilizar"
	var menu := dropdown(popup, available)
	popup.confirmed.connect(func():
		commit(game.fertilize(selected, available[menu.selected]), "Aplicaste fertilizante.")
		popup.queue_free())
	popup.canceled.connect(popup.queue_free)
	add_child(popup)
	popup.popup_centered(Vector2i(260, 115))

func water_selected() -> void:
	game.water(selected)
	commit(true, "Regaste la planta.")
	var plot := body.find_child("Bench%d" % selected, true, false)
	if plot == null:
		return
	var drops := Label.new()
	drops.text = "💧"
	drops.add_theme_font_size_override("font_size", 25)
	drops.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drops.position = Vector2(73, 8)
	plot.add_child(drops)
	var animation := drops.create_tween().set_parallel()
	animation.tween_property(drops, "position:y", 35.0, 0.65)
	animation.tween_property(drops, "modulate:a", 0.0, 0.65)
	animation.chain().tween_callback(drops.queue_free)

func dropdown(parent: Node, entries: Array) -> OptionButton:
	var menu := OptionButton.new()
	menu.mouse_filter = Control.MOUSE_FILTER_PASS
	menu.custom_minimum_size.y = 44
	for entry in entries:
		menu.add_item(str(entry))
	parent.add_child(menu)
	return menu

func show_repot() -> void:
	var popup := ConfirmationDialog.new()
	popup.title = "Trasplantar"
	var form := stack(popup)
	form.custom_minimum_size.x = 300
	var pots := State.POTS.keys()
	var soils := State.SOILS.keys()
	label(form, "Maceta")
	var pot_list: Array = pots.map(func(p): return "%s · %d disponibles" % [p, game.count(p)])
	var pot := dropdown(form, pot_list)
	label(form, "Tamaño")
	var size_menu := dropdown(form, ["Pequeña","Mediana","Grande"])
	label(form, "Mezcla de sustrato")
	var soil_list: Array = soils.map(func(s): return "%s · %d disponibles" % [s, game.count(s)])
	var first := dropdown(form, soil_list)
	var second := dropdown(form, ["Sin segunda porción"] + soil_list)
	popup.confirmed.connect(func():
		var mix: Array[String] = [soils[first.selected]]
		if second.selected > 0:
			mix.append(soils[second.selected - 1])
		commit(game.repot(selected, pots[pot.selected], size_menu.selected, mix), "Trasplantaste la planta.", "Te faltan insumos. Revisá la tienda.")
		popup.queue_free())
	popup.canceled.connect(popup.queue_free)
	add_child(popup)
	popup.popup_centered()

func store() -> void:
	heading("Tienda", "Material vegetal e insumos para tu vivero")
	var bar := stack(body, false)
	var tabs := ["Plantas","Abonos","Macetas","Sustratos"]
	for index in range(tabs.size()):
		action(bar, tabs[index], func(): shop_mode = index; render(true), true, index == shop_mode)
	if shop_mode == 0:
		var order := ["philodendron_1"]
		for id in game.catalog:
			if id != "philodendron_1":
				order.append(id)
		for id in order:
			var item := game.info(id)
			shop_row(id, item.name, "%s · %s · %d min" % [item.species, State.METHODS[item.group], int(item.growth_minutes)], item.buy, game.unlocked(id))
		return
	var stock: Dictionary = [State.FERTILIZERS, State.POTS, State.SOILS][shop_mode - 1]
	for item in stock:
		shop_row(item, item, "", stock[item], true)

func buy_from_shop(id: String, title: String) -> void:
	if not game.buy(id):
		commit(false, "")
		return
	if game.catalog.has(id):
		var space: int = selected if game.data.plants[selected] == null else game.data.plants.find(null)
		if space >= 0 and game.plant(space, id):
			selected = space
			tab = 0
			scroll.scroll_vertical = 0
			commit(true, "Compraste y plantaste %s." % title)
			return
		commit(true, "%s quedó en inventario. Liberá un espacio para plantar." % title)
		return
	commit(true, "Compraste " + title + ".")

func shop_row(id: String, title: String, description: String, price: int, unlocked: bool) -> void:
	var slot := card(body)
	var item := game.info(id)
	var details := slot
	if not item.is_empty():
		var row := stack(slot, false)
		var thumb := picture(row, plant_art[item.group])
		thumb.custom_minimum_size = Vector2(68, 68)
		details = stack(row) as VBoxContainer
		details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label(details, title, 20)
	if not description.is_empty():
		label(details, description, 14, MUTED)
	var caption := "Comprar · %d monedas" % price
	if not item.is_empty() and game.data.plants.has(null):
		caption = "Comprar y plantar · %d monedas" % price
	action(slot, caption if unlocked else "Se desbloquea al subir de nivel", buy_from_shop.bind(id, title), unlocked and game.data.coins >= price)

func genetics() -> void:
	heading("Genética", "Reproducí plantas adultas y registrá nuevas variedades.")
	var adults: Array[int] = []
	for slot in range(game.data.plants.size()):
		var p = game.data.plants[slot]
		if p == null or game.stage(p) != 3:
			continue
		var item := game.info(p.id)
		var panel := card(body)
		label(panel, "%s · Espacio %d" % [item.name,slot + 1], 20)
		if item.group == "adenium":
			if not p.crossed:
				adults.append(slot)
			label(panel, "Polinización agotada" if p.crossed else ("Disponible · floración mejorada" if p.bloom else "Disponible para cruce"), 15, MUTED)
		else:
			var price := maxi(4, roundi(item.sell * 0.55))
			action(panel, "%s · %d monedas" % [State.METHODS[item.group],price], func(): commit(game.clone_plant(slot),"Recibiste material para plantar."), not p.cloned and game.data.coins >= price)
	var cross_box := card(body)
	label(cross_box, "Cruce de adenios", 22)
	if adults.size() < 2:
		label(cross_box, "Necesitás dos adenios adultos disponibles para polinizar.", 16, MUTED)
		return
	var choices := adults.map(func(slot): return "%s · Espacio %d" % [game.info(game.data.plants[slot].id).name,slot + 1])
	var a := dropdown(cross_box, choices)
	var b := dropdown(cross_box, choices)
	b.select(1)
	var variety := LineEdit.new()
	variety.placeholder_text = "Nombre de la nueva variedad"
	variety.max_length = 32
	variety.custom_minimum_size.y = 44
	cross_box.add_child(variety)
	var button := action(cross_box, "Polinizar", func():
		var id := game.cross(adults[a.selected], adults[b.selected], variety.text)
		commit(not id.is_empty(), "Descubriste una variedad. Su semilla está en inventario.", "Elegí dos plantas distintas, escribí un nombre y revisá el saldo."), true, true)
	var update := func():
		var total: int = game.info(game.data.plants[adults[a.selected]].id).sell + game.info(game.data.plants[adults[b.selected]].id).sell
		button.text = "Polinizar · %d monedas" % maxi(12, roundi(total * 0.45))
	a.item_selected.connect(func(_index): update.call())
	b.item_selected.connect(func(_index): update.call())
	update.call()

func collection() -> void:
	heading("Colección", "%d variedades cultivadas · %d descubrimientos" % [game.data.seen.size(),game.data.discoveries.size()])
	var filters := [""]
	filters.append_array(State.GROUPS.keys())
	var options := ["Todas las familias"]
	for id in State.GROUPS:
		options.append(State.GROUPS[id])
	var menu := dropdown(body, options)
	menu.select(filters.find(group_filter))
	menu.item_selected.connect(func(index): group_filter = filters[index]; render(true))
	var entries: Array = game.catalog.keys() + game.data.discoveries.keys()
	for id in entries:
		var item := game.info(id)
		if not group_filter.is_empty() and item.group != group_filter:
			continue
		var panel := card(body)
		label(panel, "%s  %s" % [GROUP_ICONS[item.group],item.name], 20)
		label(panel, "%s · %s · %s" % [item.species,RARITIES[item.proposed_rarity],"Cultivada" if game.data.seen.has(id) else "Por cultivar"], 14, MUTED)
		if item.has("parents"):
			label(panel, "%s × %s\nColor: %s · Forma: %s · Tamaño: %d\nVelocidad: %d · Resistencia: %d · Fertilidad: %d · %s" % [game.info(item.parents[0]).name, game.info(item.parents[1]).name,item.color,item.shape,item.size,item.speed,item.resistance,item.fertility,"Variegada" if item.variegated else "Sin variegación"], 14, GOLD)

func market() -> void:
	heading("Mercado", "%d plantas vendidas" % int(game.data.sold))
	var order := card(body)
	label(order, "Pedido · Filodendro verde", 21)
	label(order, "Entregá una planta adulta por 33 monedas. Recuperás la maceta.", 15, MUTED)
	var found := -1
	for slot in range(game.data.plants.size()):
		var p = game.data.plants[slot]
		if p != null and p.id == "philodendron_1" and game.stage(p) == 3:
			found = slot
			break
	action(order, "Pedido entregado" if game.data.order else "Entregar pedido", func(): commit(game.sell(found,false,true),"Entregaste el pedido."), found >= 0 and not game.data.order, true)
	var mission := card(body)
	label(mission, "Misión diaria · Regá una planta", 21)
	action(mission, "Recompensa cobrada" if game.data.mission else "Reclamar · 5 monedas", func(): commit(game.claim_mission(),"Cobraste la misión diaria."), game.data.watered and not game.data.mission)
	var reward := card(body)
	label(reward, "Anuncio simulado", 21)
	label(reward, "Demostración offline · Un abono de crecimiento al día.", 15, MUTED)
	action(reward, "Abono recibido" if game.data.ad else "Simular recompensa", func(): commit(game.simulated_reward(),"Recibiste un abono de crecimiento."), not game.data.ad)

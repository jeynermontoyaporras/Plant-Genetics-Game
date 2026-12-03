extends Control

const State = preload("res://game/state.gd")
const CREAM := Color("#f5e8cd")
const MUTED := Color("#abc4ae")
const GOLD := Color("#e9ba66")
const INK := Color("#382a1b")
const GROUP_ICONS := {"philodendron":"♥","monstera":"✿","adenium":"❀","zz":"❧","cactus":"♠"}
const RARITIES := {"common":"Común","uncommon":"Poco común","rare":"Rara","legendary":"Legendaria"}

var game := State.new()
var root: VBoxContainer
var body: VBoxContainer
var scroll: ScrollContainer
var coins: Label
var gems: Label
var icons: Dictionary = {}
var plant_shortcut: Button
var progress: Label
var xp_bar: ProgressBar
var notice: Label
var live: Array[Dictionary] = []
var nav: Array[Button] = []
var tab := 0
var selected := 0
var shop_mode := 0
var shop_family := "philodendron"
var shop_order := {}
var shop_checkout: Button
var group_filter := ""
var notice_text := ""
var last_tick := 0
var checkpoint := 0
var stages: Array[int] = []
var hero: Texture2D
const SHEET_ART := "res://art/sheets/"
const PRODUCTION_ART := "res://art/production/"
const PACK := "res://art/pack-v2/"
const POT_ART := {"Plástico":"plastic", "Barro":"clay", "Cerámica":"ceramic", "Inteligente":"smart"}
const STAGE_ART := ["propagule", "sprout", "young", "adult"]
const ZOOM_LEVELS := [0.78, 1.0, 1.18]
const ZONE_SIZE := 8
var zoom_level := 1
var plant_art: Dictionary = {}
var potted_sprites: Dictionary = {}
var mission_art: Texture2D
var dark_art: Texture2D
var table_art: Texture2D
var greenhouse: TextureRect
var detail_visible := false
var care_panel: Control
var plot_status: Array[Dictionary] = []
var paused := false

func _ready() -> void:
	game.load_game()
	game.save()
	last_tick = Time.get_ticks_msec()
	hero = load(PACK + "greenhouse.png")
	mission_art = load(PACK + "ui/mission.png")
	dark_art = load(PACK + "ui/dark.png")
	for id in ["missions", "events", "awards", "settings"]:
		icons[id] = load("res://art/hud/%s.png" % id)
	for id in ["logo", "water", "coins", "sprout", "gift", "plant", "water_action", "fertilize", "breed"]:
		icons[id] = load(PACK + "ui/%s.png" % id)
	for id in ["nursery", "shop", "genetics", "collection", "market"]:
		icons[id] = load(PACK + "ui/nav_%s.png" % id)
	table_art = load(PACK + "table.png")
	for group in ["monstera", "adenium", "zz", "philodendron", "cactus"]:
		var textures: Array[Texture2D] = []
		for stage in STAGE_ART:
			textures.append(load(PACK + "stages/%s_%s.png" % [group, stage]))
		plant_art[group] = textures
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
	var skin := StyleBoxTexture.new()
	skin.texture = mission_art if light else dark_art
	for side_index in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		skin.set_texture_margin(side_index, 10)
		skin.set_content_margin(side_index, 10)
	panel.add_theme_stylebox_override("panel", skin)
	parent.add_child(panel)
	return stack(panel)

func build_shell() -> void:
	var back := Panel.new()
	back.add_theme_stylebox_override("panel", flat(Color("#0b1c17"), 0))
	add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	greenhouse = picture(self, hero)
	greenhouse.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	greenhouse.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.10, 0.08, 0.07)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	greenhouse.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margins := MarginContainer.new()
	add_child(margins)
	margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]:
		margins.add_theme_constant_override("margin_" + side, 12)
	root = stack(margins)
	var header := stack(root, false)
	var logo := picture(header, icons.logo)
	logo.custom_minimum_size = Vector2(104, 78)
	var level_panel := card(header)
	level_panel.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	decorate(level_panel, Color("#30251f"), Color("#ad8150"))
	level_panel.alignment = BoxContainer.ALIGNMENT_CENTER
	level_panel.add_theme_constant_override("separation", 4)
	progress = label(level_panel, "", 14, Color.WHITE)
	progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	xp_bar = meter(level_panel, Color("#1d1816"), Color("#e2b56a"), 10)
	var balances := card(header)
	decorate(balances, Color("#30251f"), GOLD)
	balances.alignment = BoxContainer.ALIGNMENT_CENTER
	balances.add_theme_constant_override("separation", 2)
	coins = currency_label(balances, GOLD)
	gems = currency_label(balances, Color("#f1b0ff"))
	var gear := icon_button(header, "settings", "", show_settings, 34, 50)
	gear.size_flags_horizontal = Control.SIZE_SHRINK_END
	gear.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gear.custom_minimum_size.x = 46
	gear.tooltip_text = "Ajustes"
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.scroll_deadzone = 12
	root.add_child(scroll)
	body = stack(scroll)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_checkout = action(root, "", checkout_plants, false, true)
	notice = label(root, "", 14, GOLD)
	var footer := stack(root, false)
	footer.add_theme_constant_override("separation", 4)
	var tabs := ["Vivero", "Tienda", "Genética", "Colección", "Mercado"]
	var tab_icons := ["nursery", "shop", "genetics", "collection", "market"]
	for index in range(tabs.size()):
		var button := action(footer, "", open_tab.bind(index))
		button.tooltip_text = tabs[index]
		button.custom_minimum_size.y = 73
		var graphic := picture(button, icons[tab_icons[index]])
		graphic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		nav.append(button)
	plant_shortcut = action(self, "+\nPlantar", begin_planting, true, true)
	plant_shortcut.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	plant_shortcut.offset_left = -83
	plant_shortcut.offset_right = -10
	plant_shortcut.offset_top = -168
	plant_shortcut.offset_bottom = -95
	plant_shortcut.tooltip_text = "Plantar"
	plant_shortcut.add_theme_font_size_override("font_size", 15)
	var plant_artwork := picture(plant_shortcut, icons.plant)
	plant_artwork.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for style_name in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color", "font_focus_color"]:
		plant_shortcut.add_theme_color_override(style_name, Color.TRANSPARENT)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style := flat(Color("#16612c") if state != "disabled" else Color("#364e3b"), 36, Color("#d3f06e"))
		style.set_border_width_all(2)
		style.content_margin_left = 0
		style.content_margin_right = 0
		plant_shortcut.add_theme_stylebox_override(state, style)

func currency_label(parent: Node, color: Color) -> Label:
	var line := label(parent, "", 16, color)
	line.custom_minimum_size.x = 70
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.autowrap_mode = TextServer.AUTOWRAP_OFF
	return line

func decorate(panel: VBoxContainer, color: Color, edge: Color) -> void:
	var style := flat(color, 13, edge)
	style.set_border_width_all(2)
	style.shadow_color = Color("#100802a8")
	style.shadow_size = 4
	panel.get_parent().add_theme_stylebox_override("panel", style)

func icon_button(parent: Node, id: String, title: String, callback: Callable, icon_size: int, height: int) -> Button:
	var button := action(parent, "", callback)
	button.custom_minimum_size.y = height
	button.tooltip_text = title
	for state in ["normal", "hover", "pressed"]:
		var style := flat(Color("#16282c") if state == "normal" else Color("#355145"), 12, Color("#b18550"))
		style.set_border_width_all(2)
		button.add_theme_stylebox_override(state, style)
	var content := stack(button) as VBoxContainer
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 0)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var icon := picture(content, icons[id])
	icon.custom_minimum_size = Vector2(0, icon_size)
	if not title.is_empty():
		plot_label(content, title, 12, Color.WHITE)
	return button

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
	var dry_before := game.dry_slots().size() if tab == 0 else 0
	var now := Time.get_ticks_msec()
	game.advance(maxf(0, (now - last_tick) / 1000.0))
	last_tick = now
	var previous_day = game.data.day
	game.refresh_day(int(Time.get_unix_time_from_system()))
	if now - checkpoint >= 10000:
		game.save()
		checkpoint = now
	if game.data.day != previous_day or (tab in [0, 2, 4] and stages != plant_stages()) or (tab == 0 and dry_before != game.dry_slots().size()):
		render()
		return
	for entry in plot_status:
		var plant: Dictionary = game.data.plants[entry.slot]
		entry.badge.texture = plot_badge(plant)
		entry.badge.visible = entry.badge.texture != null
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
	plot_status.clear()
	care_panel = null
	greenhouse.visible = tab == 0
	stages = plant_stages()
	coins.text = "●  %s" % int(game.data.coins)
	gems.text = "◆  %s" % int(game.data.gems)
	gems.tooltip_text = "Gemas de juego"
	plant_shortcut.visible = tab == 0
	plant_shortcut.disabled = not game.data.plants.has(null)
	plant_shortcut.modulate.a = 0.45 if plant_shortcut.disabled else 1.0
	coins.tooltip_text = "Monedas virtuales"
	var level := game.level()
	var target: int = State.XP[mini(level + 1, State.XP.size() - 1)]
	progress.text = "Nivel %d · %s\nXP %d / %d" % [level + 1, State.LEVELS[level], int(game.data.xp), target]
	xp_bar.value = 100.0 if level == State.XP.size() - 1 else 100.0 * (game.data.xp - State.XP[level]) / (target - State.XP[level])
	notice.text = notice_text
	notice.visible = not notice_text.is_empty()
	shop_checkout.visible = tab == 1 and shop_mode == 0
	if shop_checkout.visible:
		var quantity := 0
		for count in shop_order.values():
			quantity += int(count)
		var total := game.plant_order_total(shop_order)
		shop_checkout.text = "Elegí las plantas que querés comprar" if quantity == 0 else "Comprar %d · %d monedas" % [quantity, total]
		if total > game.data.coins:
			shop_checkout.text = "%d monedas · Saldo insuficiente" % total
		shop_checkout.disabled = total <= 0 or total > game.data.coins
	for i in range(nav.size()):
		var nav_style := flat(Color("#196a29") if tab == i else Color("#31251c"), 13, Color("#d9ff90") if tab == i else Color("#b18a54"))
		nav_style.set_border_width_all(2)
		nav_style.shadow_color = Color("#b7ea6080") if tab == i else Color("#231208ae")
		nav_style.shadow_size = 4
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

func meter(parent: Node, track: Color, fill: Color, height: int, textured := false) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size.y = height
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for style_name in ["background", "fill"]:
		if textured:
			var skin := StyleBoxTexture.new()
			skin.texture = load(PACK + ("ui/progress_bg.png" if style_name == "background" else "ui/progress_fill.png"))
			skin.set_texture_margin(SIDE_LEFT, 6)
			skin.set_texture_margin(SIDE_RIGHT, 6)
			bar.add_theme_stylebox_override(style_name, skin)
			continue
		var style := flat(track if style_name == "background" else fill, 6)
		style.content_margin_top = 0
		style.content_margin_bottom = 0
		bar.add_theme_stylebox_override(style_name, style)
	parent.add_child(bar)
	return bar

func watch_plant(parent: Node, slot: int, p: Dictionary) -> void:
	var status := label(parent, plant_status(p), 13, INK)
	var bar := meter(parent, Color("#dac49a"), Color("#537e2d"), 9, true)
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

func painted_variety(item: Dictionary, stage: int) -> String:
	if item.has("art_key"):
		return str(item.art_key) if stage == 3 else str(item.parents[0])
	if item.group == "adenium" and item.has("parents"):
		if stage < 3:
			return str(item.parents[0])
		if item.proposed_rarity == "legendary":
			return "legend_adenium"
		var color := str(item.color)
		if color.contains(" / "):
			return "adenium_visual_5"
		match color:
			"Blanco": return "adenium_visual_1" if item.shape == "Doble" else "adenium_visual_3"
			"Rojo": return "adenium_visual_2"
			"Púrpura": return "adenium_visual_7" if item.shape == "Doble" else "adenium_visual_6"
		return "adenium_visual_4" if item.shape == "Doble" else "adenium_visual_0"
	return str(item.id)

func production_art_path(item: Dictionary, stage: int) -> String:
	# A descendant keeps one production identity across all growth stages.
	return PRODUCTION_ART + "%s/%s/%s.png" % [item.group, painted_variety(item, 3), STAGE_ART[stage]]

func planted_texture(item: Dictionary, stage: int, pot: String) -> Texture2D:
	var pot_key: String = POT_ART.get(pot, "basic")
	var sprite_path := production_art_path(item, stage)
	if not ResourceLoader.exists(sprite_path):
		sprite_path = SHEET_ART + "%s_%s.png" % [painted_variety(item, stage), STAGE_ART[stage]]
	if ResourceLoader.exists(sprite_path):
		var cache_key := sprite_path + ":" + pot_key
		if not potted_sprites.has(cache_key):
			if potted_sprites.size() >= 128:
				potted_sprites.clear()
			var plant: Texture2D = load(sprite_path)
			var jar: Texture2D = load(SHEET_ART + "pots/%s.png" % pot_key)
			potted_sprites[cache_key] = mount_plant(plant.get_image(), jar.get_image())
		return potted_sprites[cache_key]
	if game.cross_rules.has(item.group):
		var folder := "varieties" if not POT_ART.has(pot) else "upgrades/" + pot_key
		return load(PACK + "%s/%s.png" % [folder, item.id])
	if POT_ART.has(pot):
		return load(PACK + "upgrades/%s/%s_%s.png" % [pot_key, item.group, STAGE_ART[stage]])
	return plant_art[item.group][stage]

func mount_plant(plant: Image, pot: Image) -> ImageTexture:
	plant.convert(Image.FORMAT_RGBA8)
	pot.convert(Image.FORMAT_RGBA8)
	plant = plant.get_region(plant.get_used_rect())
	pot = pot.get_region(pot.get_used_rect())
	var pot_width := maxi(20, roundi(plant.get_width() * 0.6))
	pot.resize(pot_width, roundi(pot.get_height() * pot_width / float(pot.get_width())), Image.INTERPOLATE_LANCZOS)
	var lip := roundi(pot.get_height() * 0.19)
	var width := maxi(plant.get_width(), pot.get_width())
	var fit := Image.create_empty(width, plant.get_height() + pot.get_height() - lip, false, Image.FORMAT_RGBA8)
	fit.blit_rect(pot, Rect2i(Vector2i.ZERO, pot.get_size()), Vector2i((width - pot.get_width()) / 2, plant.get_height() - lip))
	fit.blend_rect(plant, Rect2i(Vector2i.ZERO, plant.get_size()), Vector2i((width - plant.get_width()) / 2, 0))
	return ImageTexture.create_from_image(fit)

func plot_badge(plant: Dictionary) -> Texture2D:
	if plant.water < State.DRY_WATER:
		return icons.water
	if game.stage(plant) == 3:
		return icons.coins
	return null

func show_plot(slot: int) -> void:
	var changed_zone := slot / ZONE_SIZE != selected / ZONE_SIZE
	selected = slot
	detail_visible = true
	render(changed_zone)
	reveal_care_panel()

func reveal_care_panel() -> void:
	if care_panel != null:
		var panel := care_panel
		await get_tree().process_frame
		if is_instance_valid(panel) and panel == care_panel and tab == 0:
			scroll.ensure_control_visible(panel)

func begin_planting() -> void:
	var first_empty: int = game.data.plants.find(null)
	if first_empty < 0:
		return
	for id in game.data.stock:
		if game.count(id) > 0 and not game.info(id).is_empty():
			show_plot(first_empty)
			return
	shop_mode = 0
	open_tab(1)

func bench_plot(row: BoxContainer, slot: int, zoom: float, height: int, surface: int) -> void:
	var plant = game.data.plants[slot]
	var occupied: bool = plant != null
	var hit := Button.new()
	hit.name = "Bench%d" % slot
	hit.mouse_filter = Control.MOUSE_FILTER_PASS
	hit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hit.custom_minimum_size.y = height
	hit.tooltip_text = game.info(plant.id).name if occupied else "Plantar en el espacio %d" % (slot + 1)
	for style_name in ["normal", "hover", "pressed"]:
		hit.add_theme_stylebox_override(style_name, StyleBoxEmpty.new())
	hit.add_theme_stylebox_override("focus", flat(Color.TRANSPARENT, 14, GOLD))
	hit.pressed.connect(show_plot.bind(slot))
	row.add_child(hit)

	if not occupied:
		var marker := picture(hit, icons.sprout)
		marker.anchor_left = 0.5
		marker.anchor_right = 0.5
		marker.offset_left = -19
		marker.offset_right = 19
		marker.offset_top = surface - 38
		marker.offset_bottom = surface
		marker.modulate.a = 0.8
		return

	var item := game.info(plant.id)
	var stage := game.stage(plant)
	var size_px := roundi([80, 114, 142, 172][stage] * zoom)
	var sprite := picture(hit, planted_texture(item, stage, plant.pot))
	sprite.name = "Plant"
	sprite.anchor_left = 0.5
	sprite.anchor_right = 0.5
	sprite.offset_left = -size_px / 2.0
	sprite.offset_right = size_px / 2.0
	sprite.offset_top = surface - size_px
	sprite.offset_bottom = surface
	# Contain and align the visible art to the tabletop for each aspect ratio.
	sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var texture_size := sprite.texture.get_size()
	var aspect_height := minf(float(size_px), size_px * texture_size.y / texture_size.x)
	sprite.offset_top = surface - aspect_height

	var badge := picture(hit, plot_badge(plant))
	badge.anchor_left = 1.0
	badge.anchor_right = 1.0
	badge.offset_left = -38
	badge.offset_right = -8
	badge.offset_top = surface - 56
	badge.offset_bottom = surface - 26
	badge.visible = badge.texture != null
	plot_status.append({"slot":slot, "badge":badge})

func plot_label(parent: Node, message: String, font_size: int, color: Color) -> Label:
	var line := label(parent, message, font_size, color)
	line.autowrap_mode = TextServer.AUTOWRAP_OFF
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return line

func nursery_overview() -> void:
	var overview := stack(body, false)
	var rail := stack(overview)
	rail.custom_minimum_size.x = 67
	rail.add_theme_constant_override("separation", 4)
	icon_button(rail, "missions", "Misiones", show_board, 22, 39)
	icon_button(rail, "events", "Eventos", show_events, 22, 39)
	icon_button(rail, "gift", "Regalo", show_gift, 22, 39)
	icon_button(rail, "awards", "Logros", show_awards, 22, 39)

	var middle := stack(overview)
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.alignment = BoxContainer.ALIGNMENT_CENTER
	var sign := card(middle)
	decorate(sign, Color("#62411fee"), Color("#d0a572"))
	plot_label(sign, "Vivero Botánico", 20, CREAM)
	var occupied: int = game.data.plants.filter(func(p): return p != null).size()
	plot_label(sign, "%d de %d espacios" % [occupied, game.data.plants.size()], 12, CREAM)
	var zoom_controls := stack(sign, false)
	var zoom_out := action(zoom_controls, "−", change_zoom.bind(-1), zoom_level > 0)
	zoom_out.tooltip_text = "Alejar el vivero"
	var zoom_in := action(zoom_controls, "+", change_zoom.bind(1), zoom_level < ZOOM_LEVELS.size() - 1)
	zoom_in.tooltip_text = "Acercar el vivero"

	var side := stack(overview)
	side.custom_minimum_size.x = 149
	var mission := card(side, true)
	mission.add_theme_constant_override("separation", 3)
	plot_label(mission, "Misión del día", 16, INK)
	for entry in mission_lines():
		label(mission, entry, 12, INK)
	var claim := action(mission, "500 monedas · 10 gemas", show_board, true, true)
	claim.add_theme_font_size_override("font_size", 11)
	claim.custom_minimum_size.y = 30
	for state in ["normal", "hover", "pressed"]:
		var style := flat(Color("#b37628"), 9, Color("#e4c480"))
		style.content_margin_left = 2
		style.content_margin_right = 2
		claim.add_theme_stylebox_override(state, style)
	var event := action(side, "Pedido en peligro\nRevisar el envío" if game.security_event_pending() else ("Evento especial\nMutaciones muy raras +30%" if game.festival_active() else "Evento especial\nPróximo festival"), show_events)
	event.custom_minimum_size.y = 53
	event.add_theme_font_size_override("font_size", 13)
	event.add_theme_stylebox_override("normal", flat(Color("#3a105b"), 12, Color("#d78fff")))

func change_zoom(direction: int) -> void:
	var next := clampi(zoom_level + direction, 0, ZOOM_LEVELS.size() - 1)
	if next != zoom_level:
		zoom_level = next
		render()

func nursery() -> void:
	nursery_overview()
	var supplies := game.count(State.WATER_PACK)
	var thirsty := game.dry_slots().size()
	if supplies > 0:
		action(body, "Riego general · %d plantas sedientas · %d paquetes" % [thirsty, supplies], water_with_pack, thirsty > 0, true)
	elif thirsty > 0:
		action(body, "Paquetes de riego · %d plantas sedientas" % thirsty, open_water_shop)
	if thirsty > 0 and not game.data.daily.get("ad_water", false):
		action(body, "Riego general · Anuncio de prueba", func():
			show_reward_offer("Regar todas las plantas sedientas", func():
				var watered := game.rewarded_water()
				commit(watered > 0, "Regaste %d plantas." % watered)))
	if game.data.xp < 4:
		label(body, "Primer cultivo · Comprá un filodendro verde y observá su primer brote." if game.data.xp == 0 else "Tu vivero ya está creciendo. Tocá una planta para ver su etapa y cuidarla.", 14, CREAM)
	var start := (selected / ZONE_SIZE) * ZONE_SIZE
	if game.data.plants.size() > ZONE_SIZE:
		var zones: Array[String] = []
		for first in range(0, game.data.plants.size(), ZONE_SIZE):
			zones.append("Zona %d · espacios %d–%d" % [first / ZONE_SIZE + 1, first + 1, mini(first + ZONE_SIZE, game.data.plants.size())])
		var zone_picker := dropdown(body, zones)
		zone_picker.select(start / ZONE_SIZE)
		zone_picker.item_selected.connect(open_nursery_zone)
	for first in range(start, mini(start + ZONE_SIZE, game.data.plants.size()), 2):
		cultivation_table(first, ZOOM_LEVELS[zoom_level])
		if detail_visible and selected in [first, first + 1]:
			plant_details()

func open_nursery_zone(index: int) -> void:
	selected = index * ZONE_SIZE
	detail_visible = false
	render(true)

func open_water_shop() -> void:
	shop_mode = 1
	open_tab(1)

func water_with_pack() -> void:
	var watered := game.use_water_pack()
	commit(watered > 0, "Regaste %d plantas con un paquete." % watered)

func cultivation_table(first: int, zoom: float) -> void:
	var surface := roundi(171 * zoom)
	var table_width := roundi(356 * zoom)
	var table_height := roundi(table_width * table_art.get_size().y / table_art.get_size().x)
	var table_top := surface - roundi(37 * zoom)
	var height := table_top + table_height
	var platform := Control.new()
	platform.custom_minimum_size.y = height
	platform.mouse_filter = Control.MOUSE_FILTER_PASS
	body.add_child(platform)
	var table := picture(platform, table_art)
	table.anchor_left = 0.5
	table.anchor_right = 0.5
	table.offset_left = -table_width / 2.0
	table.offset_right = table_width / 2.0
	table.offset_top = table_top
	table.offset_bottom = height
	var row := stack(platform, false)
	row.anchor_left = 0.5
	row.anchor_right = 0.5
	row.anchor_bottom = 1.0
	row.offset_left = -table_width * 0.46
	row.offset_right = table_width * 0.46
	bench_plot(row, first, zoom, height, surface)
	bench_plot(row, first + 1, zoom, height, surface)

func mission_lines() -> Array[String]:
	var daily: Dictionary = game.data.daily
	return [
		"Regá 3 plantas  %d/3" % mini(3, daily.waters.size()),
		"Hacé 1 cruce  %d/1" % mini(1, int(daily.crosses)),
		"Vendé 2 plantas  %d/2" % mini(2, int(daily.sales)),
	]

func dashboard_dialog(title: String) -> VBoxContainer:
	var popup := AcceptDialog.new()
	popup.title = title
	popup.min_size = Vector2i(300, 0)
	popup.ok_button_text = "Cerrar"
	popup.confirmed.connect(popup.queue_free)
	popup.canceled.connect(popup.queue_free)
	var form := stack(popup)
	add_child(popup)
	return form as VBoxContainer

func show_board() -> void:
	var form := dashboard_dialog("Misión del día")
	for line in mission_lines():
		label(form, line)
	var popup := form.get_parent() as AcceptDialog
	action(form, "Cobrada" if game.data.daily.board else "Cobrar 500 monedas y 10 gemas", func():
		popup.hide()
		popup.queue_free()
		commit(game.claim_board(), "Recibiste la recompensa de la misión."),
		game.board_ready() and not game.data.daily.board, true)
	popup.popup_centered()

func show_gift() -> void:
	var form := dashboard_dialog("Recompensa diaria")
	label(form, "Recibí una gema de juego cada día.")
	var popup := form.get_parent() as AcceptDialog
	action(form, "Cobrada" if game.data.daily.gift else "Recibir 1 gema", func():
		popup.hide()
		popup.queue_free()
		commit(game.claim_daily_gift(), "Recibiste una gema."),
		not game.data.daily.gift, true)
	popup.popup_centered()

func show_events() -> void:
	var form := dashboard_dialog("Eventos del vivero")
	label(form, "Festival de mutaciones raras", 21, GOLD)
	var transition := (int(game.data.day) + 1) * 86400 + 21600
	var remaining := clampi(transition - int(Time.get_unix_time_from_system()), 0, 86400)
	var schedule := "%d h %02d min" % [remaining / 3600, (remaining % 3600) / 60]
	if game.festival_active():
		label(form, "+30% de probabilidad relativa de mutación muy rara en cruces de adenios.
Termina en " + schedule)
	else:
		label(form, "El próximo festival empieza en " + schedule + ".")
	var popup := form.get_parent() as AcceptDialog
	if game.security_event_pending():
		action(form, "Dos sospechosos en el vivero", func():
			popup.hide()
			popup.queue_free()
			show_security_event(), true, true)
	popup.popup_centered()

func show_security_event() -> void:
	var form := overlay_form("ShipmentEvent")
	var layer := form.get_parent().get_parent().get_parent()
	label(form, "Dos sospechosos en el vivero", 22, GOLD)
	var portraits := picture(form, preload("res://art/events/mara-nico.jpg"))
	portraits.custom_minimum_size.y = 152
	label(form, "Mara dice que vino a ver la exhibición. Nico dice que vino por un envío.", 15)
	var culprit := game.shipment_suspect()
	label(form, "Pista del jardinero · %s intentó llevarse el pedido de muestra." % ("La visitante de sombrero lila" if culprit == "Mara" else "El visitante con gorra de reparto"), 15, MUTED)
	label(form, "Mara lleva sombrero lila. Nico lleva gorra de reparto.", 14, MUTED)
	var response := label(form, "", 14, GOLD)
	var suspects := stack(form, false)
	for suspect in State.THIEVES:
		action(suspects, suspect, func():
			if not game.identify_thief(suspect):
				response.text = "Revisá la pista del jardinero."
				return
			layer.queue_free()
			commit(true, "Protegiste el envío. Conservás la bonificación del pedido."))
	action(form, "Contratar guardia · %d monedas" % State.GUARD_PRICE, func():
		layer.queue_free()
		commit(game.hire_guard(false), "La guardia protegió el envío."), game.data.coins >= State.GUARD_PRICE)
	action(form, "Activar guardia · Anuncio de prueba", func():
		layer.queue_free()
		show_reward_offer("Activar la guardia para el pedido de hoy", func():
			commit(game.hire_guard(true), "La guardia protegió el envío.")))
	action(form, "Cerrar", layer.queue_free)

func show_reward_offer(reward: String, grant: Callable) -> void:
	var form := overlay_form("RewardOffer")
	var layer := form.get_parent().get_parent().get_parent()
	label(form, "Anuncio de prueba", 22, GOLD)
	label(form, reward, 17)
	label(form, "Esta versión simula la recompensa.", 14, MUTED)
	var buttons := stack(form, false)
	action(buttons, "Cancelar", layer.queue_free)
	action(buttons, "Simular anuncio", func():
		buttons.hide()
		layer.queue_free()
		grant.call(), true, true)

func show_awards() -> void:
	var form := dashboard_dialog("Logros")
	label(form, "Variedades cultivadas · %d / 8" % mini(8, game.data.seen.size()))
	label(form, "Plantas vendidas · %d / 20" % mini(20, int(game.data.sold)))
	label(form, "Cruces descubiertos · %d / 5" % mini(5, game.data.discoveries.size()))
	(form.get_parent() as AcceptDialog).popup_centered()

func show_settings() -> void:
	var form := dashboard_dialog("Ajustes")
	var animation_toggle := CheckButton.new()
	animation_toggle.text = "Animación de riego"
	animation_toggle.button_pressed = game.data.animations
	animation_toggle.toggled.connect(func(enabled):
		game.data.animations = enabled
		commit(true, "Guardaste los ajustes."))
	form.add_child(animation_toggle)
	(form.get_parent() as AcceptDialog).popup_centered()

func plant_details() -> void:
	var chosen = game.data.plants[selected]
	var detail := card(body, chosen != null)
	care_panel = detail.get_parent() as Control
	if chosen == null:
		label(detail, "Espacio %02d" % (selected + 1), 22)
		var available := false
		for id in game.data.stock:
			var item := game.info(id)
			if game.count(id) > 0 and not item.is_empty():
				available = true
				var row := stack(detail, false)
				var thumbnail := picture(row, planted_texture(item, 0, "Básica"))
				thumbnail.custom_minimum_size = Vector2(48, 48)
				var plant_button := action(row, "Plantar %s · %d disponibles" % [item.name, game.count(id)], func(): commit(game.plant(selected, id), "Plantaste una variedad."), true, true)
				plant_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if not available:
			label(detail, "Comprá un esqueje de filodendro verde para empezar.", 16, MUTED)
			action(detail, "Ir a la tienda", open_tab.bind(1), true, true)
		return
	var item := game.info(chosen.id)
	var summary := stack(detail, false)
	var thumbnail := picture(summary, planted_texture(item, game.stage(chosen), chosen.pot))
	thumbnail.custom_minimum_size = Vector2(74, 74)
	var facts := stack(summary) as VBoxContainer
	facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	facts.add_theme_constant_override("separation", 3)
	var title_row := stack(facts, false)
	var title := label(title_row, str(item.name), 23, INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close := action(title_row, "×", func(): detail_visible = false; render())
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	close.tooltip_text = "Cerrar ficha"
	label(facts, "%s · %s" % [item.species, RARITIES[item.proposed_rarity]], 13, Color("#70502b"))
	watch_plant(facts, selected, chosen)
	label(facts, "Maceta · %s" % State.pot_name(chosen.pot), 13, INK)
	var actions := stack(detail, false)
	actions.add_theme_constant_override("separation", 5)
	care_action(actions, "Regar", water_selected, Color("#176485"))
	care_action(actions, "Fertilizar", show_fertilizer, Color("#456c26"))
	care_action(actions, "Trasplantar", show_repot, Color("#7c502b"))
	var ready := game.stage(chosen) == 3
	care_action(actions, "Reproducir", open_tab.bind(2), Color("#714593"), ready)
	care_action(actions, "Vender · %d" % game.value(chosen), func(): commit(game.sell(selected), "Vendiste la planta."), Color("#8a5711"), ready)
	var neighbor = game.data.plants[selected ^ 1]
	if neighbor != null:
		action(detail, "Regar toda la mesa", func(): commit(game.water_table(selected), "Regaste la mesa.", "La mesa ya tiene suficiente agua."))
	if not ready and game.data.gems > 0:
		action(detail, "Acelerar 10 min · 1 gema", func(): commit(game.accelerate(selected), "Aceleraste el crecimiento."))
	if not ready and not game.data.daily.get("ad_acceleration", false):
		var slot := selected
		var day: int = game.data.day
		action(detail, "Acelerar 10 min · Anuncio de prueba", func():
			show_reward_offer("Restar 10 minutos a este cultivo", func():
				commit(game.data.day == day and game.data.plants[slot] == chosen and game.rewarded_acceleration(slot), "Aceleraste el crecimiento.")))
	if ready and State.POTS.has(chosen.pot):
		action(detail, "Vender con maceta · %d" % game.value(chosen, true), func(): commit(game.sell(selected, true), "Vendiste la planta con su maceta."))

func care_action(parent: Node, title: String, callback: Callable, color: Color, enabled := true) -> void:
	var button := action(parent, title, callback, enabled)
	button.add_theme_font_size_override("font_size", 13)
	var illustrated: String = {"Regar":"water_action", "Fertilizar":"fertilize", "Reproducir":"breed"}.get(title, "")
	if not illustrated.is_empty():
		button.custom_minimum_size.y = 59
		var artwork := picture(button, icons[illustrated])
		artwork.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		artwork.modulate.a = 1.0 if enabled else 0.42
		for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color", "font_focus_color"]:
			button.add_theme_color_override(color_name, Color.TRANSPARENT)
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
	if not game.data.animations:
		return
	var plot := body.find_child("Bench%d" % selected, true, false)
	if plot == null:
		return
	var drops := picture(plot, icons.water)
	drops.position = Vector2(73, 8)
	drops.size = Vector2(28, 28)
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

func overlay_form(dialog_name: String) -> VBoxContainer:
	var layer := ColorRect.new()
	layer.name = dialog_name
	layer.color = Color(0.02, 0.09, 0.07, 0.76)
	add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	layer.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
	var form := card(center)
	form.custom_minimum_size.x = minf(340.0, size.x - 56.0)
	return form

func show_repot() -> void:
	var slot := selected
	var chosen: Dictionary = game.data.plants[slot]
	var form := overlay_form("RepotDialog")
	var layer := form.get_parent().get_parent().get_parent()
	label(form, "Trasplantar", 24)
	var pots: Array = State.POTS.keys().filter(func(pot): return game.count(pot) > 0)
	var soils: Array = State.SOILS.keys().filter(func(soil): return game.count(soil) > 0)
	if pots.is_empty():
		label(form, "Comprá una maceta en la tienda para trasplantar.", 16, MUTED)
		action(form, "Ir a Macetas", func():
			layer.queue_free()
			shop_mode = 2
			open_tab(1), true, true)
		action(form, "Cerrar", layer.queue_free)
		return

	label(form, "Maceta actual · " + State.pot_name(chosen.pot), 15, MUTED)
	var pot_list: Array = pots.map(func(p): return "%s · %d disponibles" % [p, game.count(p)])
	var pot := dropdown(form, pot_list)
	label(form, "Tamaño", 15, MUTED)
	var size_menu := dropdown(form, ["Pequeña", "Mediana", "Grande"])
	size_menu.select(int(chosen.size))
	label(form, "Sustrato", 15, MUTED)
	var first := dropdown(form, ["Conservar sustrato actual"] + soils)
	var second := dropdown(form, ["Sin segunda porción"] + soils)
	second.disabled = true
	var quote := label(form, "", 15, GOLD)
	var buttons := stack(form, false)
	action(buttons, "Cancelar", layer.queue_free)
	var confirm := action(buttons, "Confirmar", func():
		var mix: Array[String] = []
		if first.selected > 0:
			mix.append(soils[first.selected - 1])
			if second.selected > 0:
				mix.append(soils[second.selected - 1])
		if game.repot(slot, pots[pot.selected], size_menu.selected, mix):
			layer.queue_free()
			commit(true, "Cambiaste la maceta por " + str(pots[pot.selected]) + ".")
		else:
			quote.text = "Revisá las porciones disponibles.",
		true, true)
	var update := func():
		second.disabled = first.selected == 0
		if second.disabled:
			second.select(0)
		var repeated := first.selected > 0 and first.selected == second.selected
		confirm.disabled = repeated and game.count(soils[first.selected - 1]) < 2
		var preview := chosen.duplicate()
		preview.pot = pots[pot.selected]
		quote.text = "Valor con maceta: %d monedas (+%d)" % [game.value(preview, true), game.value(preview, true) - game.value(preview)]
		if confirm.disabled:
			quote.text = "Te hace falta otra porción de ese sustrato."
	for field in [pot, first, second]:
		field.item_selected.connect(func(_index): update.call())
	update.call()

func store() -> void:
	heading("Tienda", "Material vegetal e insumos para tu vivero")
	var bar := stack(body, false)
	var tabs := ["Plantas","Insumos","Macetas","Sustratos"]
	for index in range(tabs.size()):
		var category := action(bar, tabs[index], func(): shop_mode = index; render(true), true, index == shop_mode)
		style_shop_category(category, index == shop_mode)
	if shop_mode == 0:
		var families := {}
		for id in game.catalog:
			var group: String = game.catalog[id].group
			if not families.has(group):
				families[group] = []
			families[group].append(id)
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 6)
		body.add_child(grid)
		for group in State.GROUPS:
			if not families.has(group):
				continue
			var exemplar := game.info(families[group][0])
			var tile := action(grid, State.GROUPS[group], open_shop_family.bind(group), true, group == shop_family)
			style_shop_category(tile, group == shop_family)
			tile.icon = planted_texture(exemplar, 3, "Básica")
			tile.expand_icon = true
			tile.custom_minimum_size.y = 50
			tile.add_theme_constant_override("icon_max_width", 34)
		label(body, State.GROUPS[shop_family], 20, GOLD)
		for id in families[shop_family]:
			plant_shop_row(id)
		return
	if shop_mode == 1:
		var irrigation := card(body)
		label(irrigation, "Paquete de riego · %d disponibles" % game.count(State.WATER_PACK), 20)
		label(irrigation, "Un uso riega todas las plantas sedientas del vivero.", 14, MUTED)
		action(irrigation, "Comprar paquete · %d monedas" % State.WATER_PACK_PRICE, buy_from_shop.bind(State.WATER_PACK, State.WATER_PACK), game.data.coins >= State.WATER_PACK_PRICE)
	var stock: Dictionary = [State.FERTILIZERS, State.POTS, State.SOILS][shop_mode - 1]
	for item in stock:
		var slot := card(body)
		label(slot, item, 20)
		action(slot, "Comprar · %d monedas" % stock[item], buy_from_shop.bind(item, item), game.data.coins >= stock[item])

func open_shop_family(group: String) -> void:
	shop_family = group
	render(true)

func style_shop_category(button: Button, active: bool) -> void:
	button.add_theme_stylebox_override("normal", flat(Color("#d7ad62") if active else Color("#342820"), 10, Color("#a0784e")))
	button.add_theme_stylebox_override("hover", flat(Color("#ebc47e") if active else Color("#503929"), 10, GOLD))
	button.add_theme_stylebox_override("pressed", flat(Color("#8d653b"), 10, GOLD))

func plant_shop_row(id: String) -> void:
	var item := game.info(id)
	var row := stack(card(body), false)
	var thumb := picture(row, planted_texture(item, 3, "Básica"))
	thumb.custom_minimum_size = Vector2(62, 66)
	var details := stack(row)
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label(details, item.name, 17)
	label(details, "%d monedas · %d min" % [item.buy, int(item.growth_minutes)] if game.unlocked(id) else "Se desbloquea al subir de nivel", 14, MUTED)
	if game.unlocked(id):
		var controls := stack(row, false)
		controls.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var quantity := int(shop_order.get(id, 0))
		var remove := action(controls, "−", change_shop_order.bind(id, -1), quantity > 0)
		remove.tooltip_text = "Quitar " + item.name
		label(controls, str(quantity), 16).size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var add_one := action(controls, "+", change_shop_order.bind(id, 1), quantity < 99)
		add_one.tooltip_text = "Agregar " + item.name

func change_shop_order(id: String, change: int) -> void:
	var quantity := clampi(int(shop_order.get(id, 0)) + change, 0, 99)
	if quantity == 0:
		shop_order.erase(id)
	else:
		shop_order[id] = quantity
	render()

func checkout_plants() -> void:
	if not game.buy_plants(shop_order):
		commit(false, "")
		return
	var planted := 0
	var stored := 0
	var first_space := -1
	for id in shop_order:
		for unit in range(shop_order[id]):
			var space: int = selected if game.data.plants[selected] == null else game.data.plants.find(null)
			if space >= 0 and game.plant(space, id):
				if first_space < 0:
					first_space = space
				planted += 1
			else:
				stored += 1
	shop_order.clear()
	if first_space >= 0:
		tab = 0
		selected = first_space
		detail_visible = planted == 1
	var summary := "%d plantadas" % planted
	if stored > 0:
		summary = "%d en inventario" % stored if planted == 0 else "%s · %d en inventario" % [summary, stored]
	commit(true, summary)
	if planted == 1:
		reveal_care_panel()

func buy_from_shop(id: String, title: String) -> void:
	if not game.buy(id):
		commit(false, "")
		return
	if game.catalog.has(id):
		var space: int = selected if game.data.plants[selected] == null else game.data.plants.find(null)
		if space >= 0 and game.plant(space, id):
			tab = 0
			selected = space
			detail_visible = true
			commit(true, "Compraste y plantaste %s." % title)
			reveal_care_panel()
			return
		commit(true, "%s quedó en inventario. Liberá un espacio para plantar." % title)
		return
	commit(true, "Compraste " + title + ".")

func genetics() -> void:
	heading("Genética", "Reproducí plantas adultas y registrá nuevas variedades.")
	if game.data.discoveries.is_empty():
		action(body, "Probar un cruce guiado", demo_cross, true, true)
	var adults := {"adenium":[], "anthurium":[], "coleus":[]}
	for slot in range(game.data.plants.size()):
		var plant = game.data.plants[slot]
		if plant == null or game.stage(plant) != 3:
			continue
		var item := game.info(plant.id)
		var panel := card(body)
		var cultivar := stack(panel, false)
		var thumbnail := picture(cultivar, planted_texture(item, 3, plant.pot))
		thumbnail.custom_minimum_size = Vector2(56, 56)
		var cultivar_name := label(cultivar, "%s · Espacio %d" % [item.name, slot + 1], 20)
		cultivar_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if adults.has(item.group):
			if not plant.crossed:
				adults[item.group].append(slot)
			label(panel, "Ya participó en un cruce" if plant.crossed else ("Disponible · floración mejorada" if plant.bloom else "Disponible para cruces compatibles"), 15, MUTED)
		if item.group != "adenium":
			var price := game.clone_cost(plant.id)
			action(panel, "%s · %d monedas" % [State.METHODS[item.group], price], func(): commit(game.clone_plant(slot), "Recibiste material para plantar."), not plant.cloned and game.data.coins >= price)
	for group in adults:
		cross_panel(group, adults[group])

func parent_label(slot: int) -> String:
	return "%s · Espacio %d" % [game.info(game.data.plants[slot].id).name, slot + 1]

func cross_panel(group: String, adults: Array) -> void:
	var box := card(body)
	label(box, "Cruce · " + str(State.GROUPS[group]), 22)
	var pairs: Dictionary = {}
	for first in adults:
		var compatible := adults.filter(func(second): return game.valid_pair(first, second))
		if not compatible.is_empty():
			pairs[first] = compatible
	if pairs.is_empty():
		label(box, "Necesitás dos plantas adultas compatibles y disponibles.", 16, MUTED)
		return
	var first_slots := pairs.keys()
	var a := dropdown(box, first_slots.map(parent_label))
	var b := dropdown(box, [])
	var variety: LineEdit
	if group == "adenium":
		variety = LineEdit.new()
		variety.placeholder_text = "Nombre de la nueva variedad"
		variety.max_length = 32
		variety.custom_minimum_size.y = 44
		box.add_child(variety)
	else:
		label(box, "El cruce puede descubrir una variedad. El resultado depende de la herencia y la mutación.", 14, MUTED)
	var odds := label(box, "", 15, GOLD)
	var button := action(box, "Polinizar", func():
		var first: int = first_slots[a.selected]
		var second: int = pairs[first][b.selected]
		var result := game.cross(first, second, variety.text if group == "adenium" else "")
		var message := "El cruce se realizó sin un descubrimiento."
		if not result.is_empty() and result != State.NO_DISCOVERY:
			message = "Recibiste material de %s." % game.info(result).name
		commit(not result.is_empty(), message, "Revisá los progenitores, el nombre y el saldo.")
		if not result.is_empty() and result != State.NO_DISCOVERY:
			show_cross_result(result),
		true, true)
	var update_price := func():
		var first: int = first_slots[a.selected]
		var second: int = pairs[first][b.selected]
		var price := game.cross_cost(first, second)
		var chances := game.cross_mutation_odds(first, second)
		odds.text = "Mutación por cruce\nRara %s %% · Muy rara %s %% · Legendaria %s %%" % [
			("%.2f" % chances[0]).replace(".", ","), ("%.2f" % chances[1]).replace(".", ","), ("%.2f" % chances[2]).replace(".", ",")]
		if group == "adenium":
			var double_odds := 40 if game.data.plants[first].bloom or game.data.plants[second].bloom else 20
			odds.text += "\nPosible flor doble · %d %%" % double_odds
		button.text = "Polinizar · %d monedas" % price
		button.disabled = game.data.coins < price
	var update_second := func():
		b.clear()
		for slot in pairs[first_slots[a.selected]]:
			b.add_item(parent_label(slot))
		b.select(0)
		update_price.call()
	a.item_selected.connect(func(_index): update_second.call())
	b.item_selected.connect(func(_index): update_price.call())
	update_second.call()

func demo_cross() -> void:
	var demo := State.new()
	demo.data.coins = 500
	for slot in range(2):
		var id: String = ["adenium_1", "adenium_2"][slot]
		demo.add(id, 1)
		demo.plant(slot, id)
	demo.advance(1200.0)
	var form := dashboard_dialog("Cruce guiado")
	label(form, "Adenio rosado × adenio blanco", 20, GOLD)
	label(form, "Un cruce puede combinar colores y formas. Tocá Polinizar para ver un resultado de prueba.", 16)
	var popup := form.get_parent() as AcceptDialog
	action(form, "Polinizar en la demostración", func():
		var id := demo.cross(0, 1, "Adenio de demostración")
		if not id.is_empty():
			popup.hide()
			popup.queue_free()
			show_cross_result(id, demo),
		true, true)
	popup.popup_centered(Vector2i(330, 240))

func show_cross_result(id: String, demo: State = null) -> void:
	var source := game if demo == null else demo
	var item := source.info(id)
	var form := dashboard_dialog("Resultado del cruce")
	label(form, item.name, 22, GOLD)
	var preview := picture(form, planted_texture(item, 3, "Básica"))
	preview.custom_minimum_size.y = 120
	label(form, "Aspecto al madurar", 14, MUTED)
	label(form, "%s × %s" % [source.info(item.parents[0]).name, source.info(item.parents[1]).name], 16)
	label(form, "%s · %s" % [item.color, item.shape], 16)
	label(form, "Material recibido en el inventario" if demo == null else "Cruce de demostración", 14, MUTED)
	(form.get_parent() as AcceptDialog).popup_centered(Vector2i(330, 350))

func collection() -> void:
	heading("Colección", "%d variedades cultivadas · %d descubrimientos" % [game.data.seen.size(),game.data.discoveries.size()])
	var filters := ["", "showcase"]
	filters.append_array(State.GROUPS.keys())
	var options := ["Todas las familias", "Mi exhibición"]
	for id in State.GROUPS:
		options.append(State.GROUPS[id])
	var menu := dropdown(body, options)
	menu.select(filters.find(group_filter))
	menu.item_selected.connect(func(index): group_filter = filters[index]; render(true))
	var entries: Array = game.catalog.keys() + game.data.discoveries.keys()
	for id in entries:
		var item := game.info(id)
		if group_filter == "showcase" and id not in game.data.showcase:
			continue
		if group_filter not in ["", "showcase"] and item.group != group_filter:
			continue
		var panel := card(body)
		var row := stack(panel, false)
		var miniature := picture(row, planted_texture(item, 3, "Básica"))
		miniature.custom_minimum_size = Vector2(66, 66)
		var facts := stack(row) as VBoxContainer
		facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label(facts, item.name, 20)
		label(facts, "%s · %s · %s" % [item.species,RARITIES[item.proposed_rarity],"Cultivada" if game.data.seen.has(id) else "Por cultivar"], 14, MUTED)
		if item.has("parents"):
			label(panel, "%s × %s\nColor: %s · Forma: %s · Tamaño: %d\nVelocidad: %d · Resistencia: %d · Fertilidad: %d · %s" % [game.info(item.parents[0]).name, game.info(item.parents[1]).name,item.color,item.shape,item.size,item.speed,item.resistance,item.fertility,"Variegada" if item.variegated else "Sin variegación"], 14, GOLD)
		if game.data.seen.has(id):
			var exhibited: bool = id in game.data.showcase
			action(panel, "Quitar de exhibición" if exhibited else "Exhibir", toggle_exhibit.bind(id))
	if group_filter == "showcase" and game.data.showcase.is_empty():
		label(body, "Marcá una variedad cultivada con Exhibir para verla acá.", 16, MUTED)

func toggle_exhibit(id: String) -> void:
	if id in game.data.showcase:
		game.data.showcase.erase(id)
	else:
		game.data.showcase.append(id)
	commit(true, "")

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
	if found >= 0:
		var exhibit := picture(order, planted_texture(game.info(game.data.plants[found].id), 3, "Básica"))
		exhibit.custom_minimum_size.y = 76
	action(order, "Pedido entregado" if game.data.order else "Entregar pedido", func(): commit(game.sell(found,false,true),"Entregaste el pedido."), found >= 0 and not game.data.order, true)
	for trait_id in State.TRAIT_ORDERS:
		var request := card(body)
		var candidate := game.trait_order_slot(trait_id)
		var fulfilled: bool = trait_id in game.data.daily.trait_orders
		label(request, "Pedido del día · " + State.TRAIT_ORDERS[trait_id], 19)
		var bonus := game.trait_order_bonus()
		label(request, "Entregá un ejemplar adulto. Recuperás la maceta." if bonus == 0 else "Entregá un ejemplar adulto. Recibís %d monedas extra y recuperás la maceta." % bonus, 14, MUTED)
		if game.security_event_pending() and not fulfilled:
			action(request, "Protegé la bonificación del pedido", show_security_event)
		var caption: String = "Entregar " + game.info(game.data.plants[candidate].id).name if candidate >= 0 else "Buscá una planta compatible"
		action(request, "Pedido entregado" if fulfilled else caption, func(): commit(game.fill_trait_order(trait_id), "Entregaste el pedido del día."), not fulfilled and candidate >= 0)
	var mission := card(body)
	label(mission, "Misión diaria · Regá una planta", 21)
	action(mission, "Recompensa cobrada" if game.data.mission else "Reclamar · 5 monedas", func(): commit(game.claim_mission(),"Cobraste la misión diaria."), game.data.watered and not game.data.mission)
	var reward := card(body)
	label(reward, "Anuncio simulado", 21)
	label(reward, "Demostración offline · Un abono de crecimiento al día.", 15, MUTED)
	action(reward, "Abono recibido" if game.data.ad else "Simular recompensa", func():
		show_reward_offer("Recibir un abono de crecimiento", func():
			commit(game.simulated_reward(), "Recibiste un abono de crecimiento.")), not game.data.ad)

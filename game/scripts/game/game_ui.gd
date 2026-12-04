class_name GameUI
extends CanvasLayer
## L'interface du jeu, en portrait, la plus légère possible : des icônes et des chiffres
## posés sur la cité (une ombre douce les rend lisibles), et des panneaux en verre fumé
## seulement quand on ouvre un menu. Elle lit la simulation et appelle le jeu (game.gd).

const CREAM := Color("#f6eedf")
const DIM := Color("#d9ccb6")
const GOLD := Color("#f2c46b")
const GOOD := Color("#a8dc84")
const BAD := Color("#ff8f73")
const GLASS := Color(0.08, 0.06, 0.05, 0.7)
const ICONS := "res://ui/icons/%s.png"
const NAV_H := 150.0     ## hauteur réservée en bas aux trois boutons

var game: Node
var sim: Sim
var theme_ui := Theme.new()
var font_bold: FontVariation
var root: Control
var _icons := {}

# Haut de l'écran
var res_amount := {}
var res_rate := {}
var stat := {}           ## population, étage, solidité, menace, vitesse
var hud_items: Array[Control] = []

# Présage
var banner: PanelContainer
var banner_title: Label
var banner_sub: Label
var evac_btn: Button
var evac_label: Label
var reinforce_btn: Button
var reinforce_label: Label

var toasts: VBoxContainer
var nav: HBoxContainer

# Construire
var drawer: PanelContainer
var drawer_title: Label
var drawer_info: Label
var cards := {}          ## type -> Button
var parcel_box: VBoxContainer
var parcel_price := {}

# Peuple et Tour
var sheet: PanelContainer
var sheet_box: VBoxContainer
var sheet_kind := ""
var live := {}           ## éléments des panneaux mis à jour en direct
var cost_labels: Array = []   ## [Label, ressource, quantité] : rouge si on ne peut pas payer

# Bulle d'un bâtiment
var bubble: PanelContainer
var bubble_icon: TextureRect
var bubble_title: Label
var bubble_text: Label
var bubble_demolish: Button
var bubble_demolish_label: Label
var bubble_id := -1
var _confirm_demolish := false

# Fenêtre centrale
var dialog: PanelContainer
var dialog_label: Label
var dialog_btn: Button
var dialog_cancel: Button
var _dialog_cb := Callable()

var _refresh := 0.0
var _seen_events := 0


func setup(p_game: Node, p_sim: Sim) -> void:
	game = p_game
	sim = p_sim
	layer = 10
	_theme()
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = theme_ui
	add_child(root)
	_shades()
	_hud()
	_banner()
	_toasts()
	_nav()
	_drawer()
	_sheet()
	_bubble()
	_dialog()
	_seen_events = sim.events.size()
	refresh()


# --- Style -----------------------------------------------------------------------------------

func _theme() -> void:
	var regular := FontVariation.new()
	regular.base_font = ThemeDB.fallback_font
	regular.variation_embolden = 0.3
	font_bold = FontVariation.new()
	font_bold.base_font = ThemeDB.fallback_font
	font_bold.variation_embolden = 0.9
	theme_ui.default_font = regular
	theme_ui.default_font_size = 22
	var outline := Color(0.06, 0.04, 0.02, 0.6)
	for t in ["Label", "Button"]:
		theme_ui.set_color("font_color", t, CREAM)
		theme_ui.set_color("font_outline_color", t, outline)
		theme_ui.set_constant("outline_size", t, 6)
	theme_ui.set_color("font_hover_color", "Button", CREAM)
	theme_ui.set_color("font_pressed_color", "Button", CREAM)
	theme_ui.set_color("font_focus_color", "Button", CREAM)
	theme_ui.set_color("font_disabled_color", "Button", Color(CREAM, 0.45))
	# Bouton plein (dans les panneaux) : une pastille claire sur le verre.
	theme_ui.set_stylebox("normal", "Button", _box(Color(1, 0.95, 0.85, 0.13), 22))
	theme_ui.set_stylebox("hover", "Button", _box(Color(1, 0.95, 0.85, 0.18), 22))
	theme_ui.set_stylebox("pressed", "Button", _box(Color(1, 0.9, 0.7, 0.3), 22))
	theme_ui.set_stylebox("disabled", "Button", _box(Color(1, 0.95, 0.85, 0.05), 22))
	theme_ui.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	# Bouton icône (sur la cité) : rien autour, un halo quand on appuie.
	theme_ui.set_type_variation("IconButton", "Button")
	var empty := StyleBoxEmpty.new()
	theme_ui.set_stylebox("normal", "IconButton", empty)
	theme_ui.set_stylebox("hover", "IconButton", empty)
	theme_ui.set_stylebox("disabled", "IconButton", empty)
	theme_ui.set_stylebox("pressed", "IconButton", _box(Color(1, 0.92, 0.75, 0.16), 40))
	theme_ui.set_stylebox("focus", "IconButton", StyleBoxEmpty.new())
	# Bouton doré (l'action principale d'un panneau).
	theme_ui.set_type_variation("GoldButton", "Button")
	theme_ui.set_stylebox("normal", "GoldButton", _box(Color(0.85, 0.62, 0.25, 0.85), 22))
	theme_ui.set_stylebox("hover", "GoldButton", _box(Color(0.9, 0.67, 0.3, 0.9), 22))
	theme_ui.set_stylebox("pressed", "GoldButton", _box(Color(0.98, 0.76, 0.38, 0.95), 22))
	theme_ui.set_stylebox("disabled", "GoldButton", _box(Color(0.6, 0.5, 0.35, 0.25), 22))
	theme_ui.set_stylebox("focus", "GoldButton", StyleBoxEmpty.new())
	var bar_bg := _box(Color(1, 1, 1, 0.12), 8)
	bar_bg.content_margin_top = 0
	bar_bg.content_margin_bottom = 0
	theme_ui.set_stylebox("background", "ProgressBar", bar_bg)
	theme_ui.set_stylebox("fill", "ProgressBar", _box(GOLD, 8))


func _box(bg: Color, radius := 22, border := Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	s.anti_aliasing = true
	if border.a > 0.0:
		s.set_border_width_all(2)
		s.border_color = border
	return s


func _glass(tint := GLASS, radius := 28) -> StyleBoxFlat:
	var s := _box(tint, radius, Color(1, 0.92, 0.78, 0.14))
	s.set_border_width_all(1)
	s.content_margin_left = 20
	s.content_margin_right = 20
	s.content_margin_top = 16
	s.content_margin_bottom = 16
	s.shadow_color = Color(0, 0, 0, 0.25)
	s.shadow_size = 14
	return s


func tex(name: String) -> Texture2D:
	if not _icons.has(name):
		_icons[name] = load(ICONS % name)
	return _icons[name]


func _icon(name: String, size: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex(name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(size, size)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _text(text: String, size := 22, color := CREAM, bold := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if bold:
		l.add_theme_font_override("font", font_bold)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _wrap(l: Label) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## Un bouton qui contient d'autres éléments (icône, textes) : ils ne captent pas le toucher.
func _holder(cb: Callable, variation := "IconButton", min_size := Vector2(0, 0)) -> Button:
	var b := Button.new()
	b.theme_type_variation = variation
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	return b


func _fill(parent: Button, child: Control) -> void:
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(child)
	parent.add_child(c)


func _button(text: String, cb: Callable, variation := "", min_h := 60.0) -> Button:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = variation
	b.custom_minimum_size = Vector2(0, min_h)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_constant_override("outline_size", 0)
	b.pressed.connect(cb)
	return b


## Une petite ligne de coût : icône et quantité pour chaque ressource.
func _cost(cost: Dictionary, size := 24) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if cost.is_empty():
		h.add_child(_text("gratuit", size - 4, DIM))
		return h
	for r: String in cost:
		h.add_child(_icon(r, size + 6))
		var l := _text(str(roundi(cost[r])), size - 2, CREAM, true)
		h.add_child(l)
		cost_labels.append([l, r, float(cost[r])])
	return h


func _vbox(sep := 6) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


func _hbox(sep := 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


# --- Ombres douces en haut et en bas (lisibilité sans panneau) ---------------------------------

func _shades() -> void:
	for top in [true, false]:
		var g := Gradient.new()
		g.set_color(0, Color(0.05, 0.03, 0.02, 0.42))
		g.set_color(1, Color(0.05, 0.03, 0.02, 0.0))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.width = 4
		gt.height = 64
		gt.fill_from = Vector2(0, 0) if top else Vector2(0, 1)
		gt.fill_to = Vector2(0, 1) if top else Vector2(0, 0)
		var r := TextureRect.new()
		r.texture = gt
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_SCALE
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		if top:
			r.offset_bottom = 210
		else:
			r.offset_top = -230
		root.add_child(r)


# --- Haut de l'écran : ressources et état --------------------------------------------------------

func _hud() -> void:
	var v := _vbox(2)
	v.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	v.offset_left = 10
	v.offset_right = -10
	v.offset_top = 14
	root.add_child(v)
	var row := _hbox(0)
	v.add_child(row)
	for r in Defs.RES:
		var res: String = r
		var b := _holder(func() -> void: _res_tip(res), "IconButton", Vector2(0, 70))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var h := _hbox(6)
		h.add_child(_icon(res, 50))
		var col := _vbox(-6)
		var amount := _text("0", 28, CREAM, true)
		var rate := _text("", 17, DIM)
		col.add_child(amount)
		col.add_child(rate)
		h.add_child(col)
		_fill(b, h)
		row.add_child(b)
		hud_items.append(b)
		res_amount[res] = amount
		res_rate[res] = rate
	var row2 := _hbox(0)
	v.add_child(row2)
	for k in [["population", "population", "people"], ["etage", "etage", "tower"], ["solidite", "solidite", "tower"],
			["menace", "menace", "people"], ["vitesse", "temps", "speed"]]:
		var key: String = k[0]
		var action: String = k[2]
		var b := _holder(func() -> void: _stat_tap(action), "IconButton", Vector2(0, 54))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var h := _hbox(4)
		h.add_child(_icon(k[1], 40))
		var l := _text("", 23, CREAM, true)
		h.add_child(l)
		_fill(b, h)
		row2.add_child(b)
		hud_items.append(b)
		stat[key] = l


func _res_tip(r: String) -> void:
	var rate: float = sim.rates.get(r, 0.0)
	var name: String = Defs.RES_NAMES.get(r, r)
	toast("%s : %d sur %d en réserve, %s%s par heure" % [name, floori(sim.res[r]), roundi(sim.cap[r]), "+" if rate >= 0.0 else "", _n(rate)])


func _stat_tap(action: String) -> void:
	if action == "speed":
		game.cycle_speed()
	else:
		toggle_panel(action)


# --- Présage ------------------------------------------------------------------------------------

func _banner() -> void:
	banner = PanelContainer.new()
	banner.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	banner.offset_left = 12
	banner.offset_right = -12
	banner.offset_top = 156
	banner.add_theme_stylebox_override("panel", _glass(Color(0.36, 0.09, 0.06, 0.78), 30))
	banner.visible = false
	root.add_child(banner)
	var h := _hbox(6)
	banner.add_child(h)
	var look := _holder(func() -> void: game.show_omen(), "IconButton", Vector2(0, 76))
	look.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lh := _hbox(10)
	lh.add_child(_icon("menace", 58))
	var col := _vbox(-2)
	banner_title = _text("", 25, CREAM, true)
	banner_sub = _text("", 17, DIM)
	col.add_child(banner_title)
	col.add_child(banner_sub)
	lh.add_child(col)
	_fill(look, lh)
	h.add_child(look)
	var e := _action("evacuer", "Évacuer", func() -> void: game.do_evacuate())
	evac_btn = e[0]
	evac_label = e[1]
	h.add_child(evac_btn)
	var r := _action("renforcer", "Renforcer", func() -> void: game.do_reinforce())
	reinforce_btn = r[0]
	reinforce_label = r[1]
	h.add_child(reinforce_btn)


## Bouton avec une icône et un petit mot dessous.
func _action(icon: String, label: String, cb: Callable, size := 56.0) -> Array:
	var b := _holder(cb, "IconButton", Vector2(size + 46, size + 30))
	var v := _vbox(0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var i := _icon(icon, size)
	i.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(i)
	var l := _text(label, 16, CREAM)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	_fill(b, v)
	return [b, l]


# --- Messages -----------------------------------------------------------------------------------

func _toasts() -> void:
	toasts = _vbox(6)
	toasts.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	toasts.offset_left = -300
	toasts.offset_right = 300
	toasts.offset_top = 160
	root.add_child(toasts)


## Une petite pastille qui s'efface toute seule.
func toast(text: String, kind := "info") -> void:
	var p := PanelContainer.new()
	var col := Color(0.08, 0.06, 0.05, 0.66)
	match kind:
		"quake", "danger", "end":
			col = Color(0.42, 0.1, 0.06, 0.8)
		"floor", "good":
			col = Color(0.14, 0.28, 0.1, 0.75)
	var s := _box(col, 24)
	s.content_margin_left = 18
	s.content_margin_right = 18
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var l := _text(text, 19)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = mini(text.length() * 10 + 10, 540)
	p.add_child(l)
	toasts.add_child(p)
	while toasts.get_child_count() > 2:
		toasts.get_child(0).free()
	var tw := create_tween()
	tw.tween_interval(3.0)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)


# --- Les trois boutons du bas -------------------------------------------------------------------

func _nav() -> void:
	nav = _hbox(0)
	nav.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	nav.offset_left = 30
	nav.offset_right = -30
	nav.offset_top = -NAV_H
	nav.offset_bottom = -10
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(nav)
	for k in [["batir", "Bâtir", "build"], ["peuple", "Peuple", "people"], ["tour", "Tour", "tower"]]:
		var kind: String = k[2]
		var a := _action(k[0], k[1], func() -> void: toggle_panel(kind), 92.0)
		var b: Button = a[0]
		(a[1] as Label).add_theme_font_size_override("font_size", 22)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nav.add_child(b)


# --- Construire : un tiroir d'icônes en bas ------------------------------------------------------

func _drawer() -> void:
	drawer = PanelContainer.new()
	drawer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	drawer.offset_left = 8
	drawer.offset_right = -8
	drawer.offset_bottom = -8
	drawer.grow_vertical = Control.GROW_DIRECTION_BEGIN
	drawer.add_theme_stylebox_override("panel", _glass())
	drawer.visible = false
	root.add_child(drawer)
	var v := _vbox(8)
	drawer.add_child(v)
	var head := _hbox(8)
	v.add_child(head)
	var col := _vbox(0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	drawer_title = _text("Bâtir", 26, CREAM, true)
	drawer_info = _wrap(_text("", 19, DIM))
	col.add_child(drawer_title)
	col.add_child(drawer_info)
	head.add_child(col)
	head.add_child(_close(close_drawer))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	v.add_child(grid)
	for t in Defs.BUILD_MENU + ["parcelle"]:
		var type: String = t
		var b := _holder(func() -> void: _pick(type), "IconButton", Vector2(126, 128))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cv := _vbox(0)
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		var i := _icon(type, 86)
		i.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cv.add_child(i)
		if type == "parcelle":
			parcel_box = cv
			parcel_price = sim.parcel_price()
		var cr := _cost(sim.parcel_price() if type == "parcelle" else Defs.B[type]["cost"], 18)
		cr.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_child(cr)
		_fill(b, cv)
		grid.add_child(b)
		cards[type] = b


func _close(cb: Callable) -> Button:
	var b := _button("×", cb, "IconButton", 56)
	b.custom_minimum_size = Vector2(56, 56)
	b.add_theme_font_size_override("font_size", 40)
	b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return b


func _pick(type: String) -> void:
	if game.build_type == type:
		game.cancel_build()
	else:
		game.start_build(type)
	drawer_text()


## Titre et conseil du tiroir, et l'icône choisie entourée d'or.
func drawer_text() -> void:
	var type: String = game.build_type
	for t: String in cards:
		var b: Button = cards[t]
		if t == type:
			b.add_theme_stylebox_override("normal", _box(Color(0.95, 0.75, 0.35, 0.28), 24, GOLD))
		else:
			b.remove_theme_stylebox_override("normal")
	if type == "":
		drawer_title.text = "Bâtir"
		drawer_info.text = "Choisis un bâtiment, puis touche la carte pour le poser."
	elif type == "parcelle":
		drawer_title.text = "Ouvrir une parcelle"
		drawer_info.text = "Touche une zone sombre de la carte pour l'ouvrir."
	else:
		var d: Dictionary = Defs.B[type]
		drawer_title.text = d["name"]
		drawer_info.text = "%s. Touche la carte pour poser, autant de fois que tu veux." % d["info"]


func open_drawer() -> void:
	close_panel()
	_hide_bubble()
	drawer.visible = true
	nav.visible = false
	drawer_text()
	refresh()


func close_drawer() -> void:
	drawer.visible = false
	nav.visible = true
	game.cancel_build()


# --- Peuple et Tour : un panneau en verre fumé ---------------------------------------------------

func _sheet() -> void:
	sheet = PanelContainer.new()
	sheet.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	sheet.offset_left = 8
	sheet.offset_right = -8
	sheet.offset_bottom = -8
	sheet.grow_vertical = Control.GROW_DIRECTION_BEGIN
	sheet.add_theme_stylebox_override("panel", _glass())
	sheet.visible = false
	root.add_child(sheet)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sheet.add_child(scroll)
	sheet_box = _vbox(12)
	sheet_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(sheet_box)


func toggle_panel(kind: String) -> void:
	if kind == "build":
		if drawer.visible:
			close_drawer()
		else:
			open_drawer()
		return
	if sheet.visible and sheet_kind == kind:
		close_panel()
		return
	if drawer.visible:
		close_drawer()
	_hide_bubble()
	sheet_kind = kind
	for c in sheet_box.get_children():
		c.free()
	live.clear()
	match kind:
		"people":
			_fill_people()
		"tower":
			_fill_tower()
	sheet.visible = true
	nav.visible = false
	refresh()
	_fit_sheet.call_deferred()


## Le panneau prend la hauteur de son contenu, aux deux tiers de l'écran au plus.
## Les textes qui passent à la ligne ne connaissent leur hauteur qu'une fois la largeur posée :
## on mesure deux fois, une image d'écart.
func _fit_sheet() -> void:
	for pass_n in 2:
		var max_h := root.get_rect().size.y * 0.66
		var h := minf(sheet_box.get_combined_minimum_size().y + 36.0, max_h)
		sheet.offset_top = -8.0 - h
		await get_tree().process_frame


func close_panel() -> void:
	if sheet.visible:
		sheet.visible = false
		sheet_kind = ""
		nav.visible = not drawer.visible


## Si un panneau ou une bulle est ouvert, le referme et renvoie vrai (le toucher s'arrête là).
func dismiss() -> bool:
	if sheet.visible:
		close_panel()
		return true
	if bubble.visible:
		_hide_bubble()
		return true
	return false


func _head(title: String, icon: String) -> void:
	var h := _hbox(10)
	h.add_child(_icon(icon, 56))
	var t := _text(title, 30, CREAM, true)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	h.add_child(_close(close_panel))
	sheet_box.add_child(h)


func _live_text(key: String, size := 20, color := CREAM, bold := false) -> Label:
	var l := _wrap(_text("", size, color, bold))
	live[key] = l
	return l


func _fill_people() -> void:
	_head("Peuple", "peuple")
	sheet_box.add_child(_live_text("pop", 20, DIM))
	# La Menace et ce qui la compose, en icônes.
	var m := _hbox(4)
	m.alignment = BoxContainer.ALIGNMENT_CENTER
	for part in [["menace", "total", ""], ["etage", "hauteur", "="], ["batisseur", "élan", "+"], ["pretre", "ferveur", "−"], ["temps", "usure", "+"]]:
		if part[2] != "":
			m.add_child(_text(part[2], 26, DIM, true))
		m.add_child(_icon(part[0], 40))
		var l := _text("", 24, GOLD if part[1] == "total" else CREAM, true)
		live["m_" + part[1]] = l
		m.add_child(l)
	sheet_box.add_child(m)
	sheet_box.add_child(_wrap(_text("La Menace rend les calamités plus fréquentes et plus fortes. Les bâtisseurs la font monter, les prêtres la font baisser, et elle grimpe avec la hauteur et le temps.", 17, DIM)))
	for kind in ["builder", "priest"]:
		_people_card(kind)
	sheet_box.add_child(_live_text("work", 18, DIM))


func _people_card(kind: String) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _box(Color(1, 0.95, 0.85, 0.07), 22))
	sheet_box.add_child(card)
	var v := _vbox(8)
	card.add_child(v)
	var h := _hbox(10)
	v.add_child(h)
	h.add_child(_icon("batisseur" if kind == "builder" else "pretre", 70))
	var col := _vbox(0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(_text("Bâtisseurs" if kind == "builder" else "Prêtres", 25, CREAM, true))
	col.add_child(_live_text(kind, 18, DIM))
	h.add_child(col)
	var k := kind
	for n in [["−1", -1], ["+1", 1], ["+5", 5]]:
		var count: int = n[1]
		var b := _button(n[0], func() -> void: _train(k, count), "", 56)
		b.custom_minimum_size = Vector2(66, 56)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
	var up := _hbox(8)
	v.add_child(up)
	up.add_child(_live_text("up_" + kind, 17, DIM))
	var cost_box := _hbox(0)
	cost_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	live["upcost_" + kind] = cost_box
	up.add_child(cost_box)
	var ub := _button("Améliorer", func() -> void: game.do_upgrade(k), "GoldButton", 52)
	ub.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	live["upbtn_" + kind] = ub
	up.add_child(ub)


func _train(kind: String, n: int) -> void:
	if n < 0:
		game.do_dismiss(kind)
	else:
		game.do_train(kind, n)


func _bar(key: String, max_value: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 14)
	bar.max_value = max_value
	live[key] = bar
	return bar


func _fill_tower() -> void:
	_head("La tour", "tour")
	var h := _hbox(10)
	h.add_child(_icon("etage", 48))
	var col := _vbox(4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(_live_text("floor", 22, CREAM, true))
	col.add_child(_bar("floor_bar", 1.0))
	h.add_child(col)
	sheet_box.add_child(h)
	var ch := _hbox(8)
	ch.add_child(_text("Il coûte", 18, DIM))
	live["floor_cost"] = ch
	sheet_box.add_child(ch)
	sheet_box.add_child(_live_text("site", 19, DIM))
	var s := _hbox(10)
	s.add_child(_icon("solidite", 48))
	var scol := _vbox(4)
	scol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scol.add_child(_live_text("solid", 22, CREAM, true))
	scol.add_child(_bar("solid_bar", Defs.SOLIDITY))
	s.add_child(scol)
	sheet_box.add_child(s)
	sheet_box.add_child(_wrap(_text("Les séismes abîment la tour. À 0, elle chancelle : si une autre calamité la frappe avant qu'elle remonte à 15, elle s'effondre. Les maçons la réparent.", 17, DIM)))
	var b := _hbox(8)
	var pause := _button("", func() -> void: game.do_toggle_site(), "", 60)
	pause.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	live["pause"] = pause
	b.add_child(pause)
	var top := _button("Voir le sommet", func() -> void: game.focus_top(), "GoldButton", 60)
	top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_child(top)
	sheet_box.add_child(b)
	var o := _hbox(8)
	if OS.get_name() == "Android":
		var w := _button("Fond d'écran", func() -> void: game.set_wallpaper(), "", 48)
		w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		w.add_theme_font_size_override("font_size", 18)
		o.add_child(w)
	var r := _button("Recommencer", _ask_restart, "", 48)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_theme_font_size_override("font_size", 18)
	o.add_child(r)
	sheet_box.add_child(o)


func _ask_restart() -> void:
	close_panel()
	show_dialog("Recommencer une nouvelle cité ? La partie en cours sera perdue.", "Recommencer", game.new_game, true)


# --- Bulle au-dessus d'un bâtiment ----------------------------------------------------------------

func _bubble() -> void:
	bubble = PanelContainer.new()
	bubble.add_theme_stylebox_override("panel", _glass(GLASS, 24))
	bubble.visible = false
	root.add_child(bubble)
	var h := _hbox(10)
	bubble.add_child(h)
	bubble_icon = _icon("maison", 64)
	h.add_child(bubble_icon)
	var col := _vbox(0)
	bubble_title = _text("", 23, CREAM, true)
	bubble_text = _text("", 17, DIM)
	col.add_child(bubble_title)
	col.add_child(bubble_text)
	h.add_child(col)
	var d := _action("demolir", "Démolir", _on_demolish, 44.0)
	bubble_demolish = d[0]
	bubble_demolish_label = d[1]
	h.add_child(bubble_demolish)


func show_info(b: Dictionary) -> void:
	close_panel()
	bubble_id = b["id"]
	_confirm_demolish = false
	bubble_icon.texture = tex(b["type"])
	bubble.visible = true
	_bubble_text()
	_place_bubble()


func _hide_bubble() -> void:
	bubble.visible = false
	bubble_id = -1


func _bubble_building() -> Dictionary:
	for b: Dictionary in sim.buildings:
		if b["id"] == bubble_id:
			return b
	return {}


func _bubble_text() -> void:
	var b := _bubble_building()
	if b.is_empty():
		_hide_bubble()
		return
	var d: Dictionary = Defs.B[b["type"]]
	bubble_title.text = d["name"]
	var lines: Array[String] = []
	if not Sim.ready(b):
		lines.append("En construction : %s" % duration(b["ready_at"] - sim.t))
	if d.has("makes"):
		var bonus: bool = d.has("bonus") and sim.map.footprint_has(b["i"], b["j"], d["size"], d["bonus"])
		lines.append("%s ouvriers sur %d" % [_n(b["workers"]), d["jobs"]])
		lines.append("+%s %s par heure%s" % [_n(d["rate"] * b["workers"] * (1.5 if bonus else 1.0)), d["makes"], ", bonus +50 %" if bonus else ""])
	elif d.has("jobs"):
		lines.append("%s maçons sur %d" % [_n(b["workers"]), d["jobs"]])
	elif b["type"] == "temple":
		lines.append("Niveau %d" % sim.temple_level)
	lines.append(d["info"])
	bubble_text.text = "\n".join(lines)
	bubble_demolish.visible = not d.get("fixed", false)
	bubble_demolish_label.text = "Sûr ?" if _confirm_demolish else "Démolir"


func _place_bubble() -> void:
	var b := _bubble_building()
	if b.is_empty():
		_hide_bubble()
		return
	var size: int = Defs.B[b["type"]]["size"]
	var p := WorldMap.footprint_center(b["i"], b["j"], size) + Vector3(0, 2.6, 0)
	var cam: Camera3D = game.cam.cam
	if cam.is_position_behind(p):
		bubble.modulate.a = 0.0
		return
	bubble.modulate.a = 1.0
	var sp := cam.unproject_position(p)
	var s := bubble.get_combined_minimum_size()
	var area := root.get_rect().size
	bubble.size = s
	bubble.position = Vector2(clampf(sp.x - s.x * 0.5, 8, area.x - s.x - 8), clampf(sp.y - s.y - 16, 230, area.y - s.y - NAV_H))


func _on_demolish() -> void:
	if not _confirm_demolish:
		_confirm_demolish = true
		_bubble_text()
		return
	game.do_demolish(bubble_id)
	_hide_bubble()


# --- Fenêtre centrale ----------------------------------------------------------------------------

func _dialog() -> void:
	dialog = PanelContainer.new()
	dialog.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	dialog.offset_left = -310
	dialog.offset_right = 310
	dialog.visible = false
	dialog.add_theme_stylebox_override("panel", _glass(Color(0.08, 0.06, 0.05, 0.9), 30))
	root.add_child(dialog)
	var v := _vbox(18)
	dialog.add_child(v)
	dialog_label = _wrap(_text("", 21))
	dialog_label.add_theme_constant_override("outline_size", 0)
	v.add_child(dialog_label)
	var h := _hbox(10)
	v.add_child(h)
	dialog_cancel = _button("Annuler", func() -> void: dialog.visible = false, "", 64)
	dialog_cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(dialog_cancel)
	dialog_btn = _button("Continuer", _on_dialog, "GoldButton", 64)
	dialog_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(dialog_btn)


## Une fenêtre au centre. Si `cb` est donné, le bouton l'appelle.
func show_dialog(text: String, button := "Continuer", cb := Callable(), cancel := false) -> void:
	dialog_label.text = text
	dialog_btn.text = button
	dialog_cancel.visible = cancel
	_dialog_cb = cb
	dialog.visible = true
	_center_dialog.call_deferred()


func _center_dialog() -> void:
	var h := dialog.get_combined_minimum_size().y
	dialog.offset_top = -h * 0.5
	dialog.offset_bottom = h * 0.5


func _on_dialog() -> void:
	dialog.visible = false
	if _dialog_cb.is_valid():
		_dialog_cb.call()


## Vrai si ce point de l'écran est sur l'interface (la carte doit l'ignorer).
func blocks(pos: Vector2) -> bool:
	if dialog.visible:
		return true
	var all: Array[Control] = [banner, nav, drawer, sheet, bubble]
	all.append_array(hud_items)
	for c: Control in all:
		if c.is_visible_in_tree() and c.get_global_rect().has_point(pos):
			return true
	return false


# --- Textes utiles ---------------------------------------------------------------------------------

static func _n(x: float) -> String:
	if absf(x) >= 100.0 or absf(x - roundf(x)) < 0.05:
		return str(roundi(x))
	return ("%.1f" % x).replace(".", ",")


static func duration(s: float) -> String:
	s = maxf(s, 0.0)
	if s < 60.0:
		return "%d s" % ceili(s)
	if s < 3600.0:
		return "%d min" % ceili(s / 60.0)
	var h := floori(s / 3600.0)
	var m := floori(fmod(s, 3600.0) / 60.0)
	return "%d h %02d" % [h, m]


static func cost_text(cost: Dictionary) -> String:
	if cost.is_empty():
		return "gratuit"
	var parts: Array[String] = []
	for r: String in cost:
		parts.append("%d %s" % [roundi(cost[r]), r])
	return ", ".join(parts)


# --- Mise à jour -------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if bubble.visible:
		_place_bubble()
	_refresh -= delta
	if _refresh <= 0.0:
		_refresh = 0.25
		refresh()


func refresh() -> void:
	for r in Defs.RES:
		var amount: float = sim.res[r]
		var full: bool = amount >= sim.cap[r] - 0.5
		res_amount[r].text = str(floori(amount))
		res_amount[r].add_theme_color_override("font_color", GOLD if full else CREAM)
		var rate: float = sim.rates.get(r, 0.0)
		res_rate[r].text = "plein" if full and rate >= 0.0 else "%s%s/h" % ["+" if rate >= 0.0 else "", _n(rate)]
		res_rate[r].add_theme_color_override("font_color", GOLD if full else (GOOD if rate > 0.05 else (BAD if rate < -0.05 else DIM)))
	stat["population"].text = "%d/%d" % [sim.pop, sim.housing]
	stat["etage"].text = "%d · %d %%" % [sim.floors, floori(sim.progress * 100.0)]
	stat["solidite"].text = str(ceili(sim.solidity))
	stat["solidite"].add_theme_color_override("font_color", BAD if sim.solidity < 10.0 or sim.wavering else (GOLD if sim.solidity < 20.0 else CREAM))
	stat["menace"].text = str(roundi(sim.menace))
	stat["menace"].add_theme_color_override("font_color", CREAM.lerp(BAD, clampf(sim.menace / 80.0, 0.0, 1.0)))
	stat["vitesse"].text = "×%d" % game.speed

	banner.visible = not sim.omen.is_empty() and not sim.collapsed
	if banner.visible:
		var o := sim.omen
		banner_title.text = "Séisme dans %s" % duration(o["at"] - sim.t)
		banner_sub.text = "Force ×%s · touche pour voir la zone" % Sim._num(o["force"])
		evac_btn.disabled = o["evacuate"]
		evac_label.text = "Évacué" if o["evacuate"] else "Évacuer"
		reinforce_btn.disabled = o["reinforce"] or not sim.can_pay({Defs.BRICKS: sim.reinforce_cost()})
		reinforce_label.text = "Renforcé" if o["reinforce"] else "Renforcer %d" % roundi(sim.reinforce_cost())
		evac_btn.modulate.a = 0.5 if evac_btn.disabled else 1.0
		reinforce_btn.modulate.a = 0.5 if reinforce_btn.disabled else 1.0
	toasts.offset_top = 160.0 + (banner.size.y + 10.0 if banner.visible else 0.0)

	if drawer.visible:
		var price := sim.parcel_price()
		if price != parcel_price:
			parcel_price = price
			parcel_box.get_child(1).free()
			var cr := _cost(price, 18)
			cr.alignment = BoxContainer.ALIGNMENT_CENTER
			parcel_box.add_child(cr)
		for t: String in cards:
			var cost: Dictionary = price if t == "parcelle" else Defs.B[t]["cost"]
			(cards[t] as Button).modulate.a = 1.0 if sim.can_pay(cost) else 0.45
	var kept: Array = []
	for c: Array in cost_labels:
		if is_instance_valid(c[0]):
			(c[0] as Label).add_theme_color_override("font_color", CREAM if sim.res[c[1]] >= c[2] - 0.01 else BAD)
			kept.append(c)
	cost_labels = kept
	if sheet.visible:
		_refresh_sheet()
	if bubble.visible:
		_bubble_text()

	# Nouveaux événements : une pastille chacun (les plus récents seulement).
	var n := sim.events.size()
	if n < _seen_events:
		_seen_events = 0
	for k in range(maxi(_seen_events, n - 2), n):
		var e: Dictionary = sim.events[k]
		if e["kind"] != "omen":
			toast(e["text"], e["kind"])
	_seen_events = n


func _refresh_sheet() -> void:
	match sheet_kind:
		"people":
			var grow := "La population grandit."
			if sim.pop >= sim.housing:
				grow = "Bâtis des maisons pour grandir."
			elif sim.rates[Defs.FOOD] <= 0.0:
				grow = "Il faut plus de nourriture pour grandir."
			live["pop"].text = "%d habitants, %d places. %s" % [sim.pop, sim.housing, grow]
			var m := sim.menace_parts
			live["m_total"].text = str(roundi(sim.menace))
			live["m_hauteur"].text = str(roundi(m["hauteur"]))
			live["m_élan"].text = str(roundi(m["élan"]))
			live["m_ferveur"].text = str(roundi(m["ferveur"]))
			live["m_usure"].text = str(roundi(m["usure"]))
			for kind in ["builder", "priest"]:
				_refresh_card(kind)
			live["work"].text = "%d ouvriers : %s au travail sur %d postes, %s porteurs. Former un bâtisseur ou un prêtre prend un ouvrier libre." % [sim.workers, _n(sim.employed), sim.jobs, _n(sim.idle)]
		"tower":
			live["floor"].text = "Étage %d en chantier · %d %%" % [sim.floors + 1, floori(sim.progress * 100.0)]
			(live["floor_bar"] as ProgressBar).value = sim.progress
			var ch: HBoxContainer = live["floor_cost"]
			if ch.get_meta("floor", 0) != sim.floors:
				while ch.get_child_count() > 1:
					ch.get_child(1).free()
				ch.add_child(_cost(Defs.floor_cost(sim.floors + 1), 20))
				ch.set_meta("floor", sim.floors)
			var site := ""
			if sim.wavering:
				site = "Chantier arrêté : la tour chancelle."
			elif sim.site_paused:
				site = "Chantier suspendu."
			elif sim.site_heads == 0:
				site = "Aucun bâtisseur au chantier : forme-les dans Peuple."
			else:
				site = "%d bâtisseurs au chantier" % sim.site_heads
				if sim.waiting > 0.5:
					site += ", dont %d attendent des matériaux" % roundi(sim.waiting)
				site += "."
			live["site"].text = site
			live["solid"].text = "Solidité %d sur %d · %s maçons" % [ceili(sim.solidity), roundi(Defs.SOLIDITY), _n(sim.masons)]
			(live["solid_bar"] as ProgressBar).value = sim.solidity
			(live["pause"] as Button).text = "Reprendre le chantier" if sim.site_paused else "Suspendre le chantier"


func _refresh_card(kind: String) -> void:
	var arr: Array = sim.builders if kind == "builder" else sim.priests
	var lv := sim.site_level if kind == "builder" else sim.temple_level
	var parts: Array[String] = []
	for i in 3:
		if arr[i] > 0:
			var names: String = Defs.LEVELS[i]["builders"] if kind == "builder" else Defs.LEVELS[i]["priests"]
			parts.append("%d %s" % [arr[i], names.to_lower()])
	var line := ", ".join(parts) if not parts.is_empty() else "Aucun"
	var tr := sim.trainees(kind)
	if tr > 0:
		var left := 0.0
		for t: Dictionary in sim.training:
			if t["kind"] == kind:
				left = maxf(left, t["left"])
		line += " · %d en formation (%s)" % [tr, duration(left)]
	else:
		line += " · formation %s" % duration(Defs.LEVELS[lv - 1]["time"])
	live[kind].text = line
	var cost := sim.upgrade_cost(kind)
	var box: HBoxContainer = live["upcost_" + kind]
	var ub: Button = live["upbtn_" + kind]
	var place := "Chantier" if kind == "builder" else "Temple"
	if cost.is_empty():
		live["up_" + kind].text = "%s au niveau maximal" % place
		ub.visible = false
		box.visible = false
		return
	var who: String = Defs.LEVELS[lv]["builders"] if kind == "builder" else Defs.LEVELS[lv]["priests"]
	live["up_" + kind].text = "%s niv. %d → %d : forme des %s" % [place, lv, lv + 1, who.to_lower()]
	if box.get_child_count() == 0 or box.get_meta("lv", 0) != lv:
		for c in box.get_children():
			c.free()
		box.add_child(_cost(cost, 20))
		box.set_meta("lv", lv)
	ub.disabled = not sim.can_pay(cost)

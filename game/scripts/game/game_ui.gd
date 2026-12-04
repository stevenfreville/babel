class_name GameUI
extends CanvasLayer
## L'interface du jeu, en portrait : ressources en haut, Construire / Peuple / Tour en bas,
## le bandeau du présage, les messages, la fiche d'un bâtiment et les écrans de fin.
## Elle lit la simulation et appelle le jeu (game.gd) pour agir.

const CREAM := Color("#f4ead8")
const DIM := Color("#c9b9a0")
const GOOD := Color("#9fd17a")
const BAD := Color("#ff8a70")
const RES_COLORS := {"nourriture": "#8fbf5a", "briques": "#c8683f", "bitume": "#2b2420", "cuivre": "#d9833f"}

var game: Node
var sim: Sim
var theme_ui := Theme.new()

var top: PanelContainer
var res_labels := {}
var rate_labels := {}
var status: Label
var speed_btn: Button
var banner: PanelContainer
var banner_label: Label
var evac_btn: Button
var reinforce_btn: Button
var toasts: VBoxContainer
var bottom: HBoxContainer
var panel: PanelContainer
var panel_box: VBoxContainer
var panel_kind := ""
var build_strip: PanelContainer
var build_label: Label
var info: PanelContainer
var info_label: Label
var info_demolish: Button
var info_id := -1
var dialog: PanelContainer
var dialog_label: Label
var dialog_btn: Button
var dialog_cancel: Button

var _refresh := 0.0
var _seen_events := 0
var _labels := {}    ## libellés des panneaux, mis à jour en direct
var _dialog_cb := Callable()


func setup(p_game: Node, p_sim: Sim) -> void:
	game = p_game
	sim = p_sim
	layer = 10
	_theme()
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = theme_ui
	add_child(root)
	_top(root)
	_banner(root)
	_toasts(root)
	_bottom(root)
	_panel(root)
	_build_strip(root)
	_info(root)
	_dialog(root)
	_seen_events = sim.events.size()
	refresh()


# --- Style ---------------------------------------------------------------------------------

func _box(bg: Color, radius := 16, border := Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	if border.a > 0.0:
		s.set_border_width_all(2)
		s.border_color = border
	return s


func _theme() -> void:
	theme_ui.default_font_size = 24
	theme_ui.set_color("font_color", "Label", CREAM)
	theme_ui.set_color("font_color", "Button", CREAM)
	theme_ui.set_color("font_hover_color", "Button", CREAM)
	theme_ui.set_color("font_pressed_color", "Button", CREAM)
	theme_ui.set_color("font_disabled_color", "Button", Color(CREAM, 0.4))
	theme_ui.set_stylebox("panel", "PanelContainer", _box(Color(0.13, 0.09, 0.07, 0.84)))
	theme_ui.set_stylebox("normal", "Button", _box(Color("#5a4232"), 14))
	theme_ui.set_stylebox("hover", "Button", _box(Color("#6b4f3b"), 14))
	theme_ui.set_stylebox("pressed", "Button", _box(Color("#8a6446"), 14))
	theme_ui.set_stylebox("disabled", "Button", _box(Color("#3a2c22"), 14))
	theme_ui.set_stylebox("focus", "Button", StyleBoxEmpty.new())


func _label(text: String, size := 24, color := CREAM) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _button(text: String, cb: Callable, min_h := 64) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, min_h)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size.x = 60
	b.pressed.connect(cb)
	return b


# --- Barre du haut -------------------------------------------------------------------------

func _top(root: Control) -> void:
	top = PanelContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 10
	top.offset_right = -10
	top.offset_top = 10
	root.add_child(top)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	top.add_child(v)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	for r in Defs.RES:
		var chip := HBoxContainer.new()
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.add_theme_constant_override("separation", 6)
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(22, 22)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.add_theme_stylebox_override("panel", _box(Color(RES_COLORS[r]), 11, Color(CREAM, 0.5)))
		chip.add_child(dot)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", -4)
		var amount := _label("0", 26)
		amount.autowrap_mode = TextServer.AUTOWRAP_OFF
		var rate := _label("", 17, DIM)
		rate.autowrap_mode = TextServer.AUTOWRAP_OFF
		col.add_child(amount)
		col.add_child(rate)
		chip.add_child(col)
		row.add_child(chip)
		res_labels[r] = amount
		rate_labels[r] = rate
	var row2 := HBoxContainer.new()
	v.add_child(row2)
	status = _label("", 21, CREAM)
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row2.add_child(status)
	speed_btn = _button("×1", func() -> void: game.cycle_speed(), 44)
	speed_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	speed_btn.custom_minimum_size = Vector2(86, 44)
	speed_btn.add_theme_font_size_override("font_size", 20)
	row2.add_child(speed_btn)


func _banner(root: Control) -> void:
	banner = PanelContainer.new()
	banner.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	banner.offset_left = 10
	banner.offset_right = -10
	banner.offset_top = 150
	banner.add_theme_stylebox_override("panel", _box(Color(0.38, 0.12, 0.08, 0.9), 16, Color("#ffb070")))
	banner.visible = false
	root.add_child(banner)
	var v := VBoxContainer.new()
	banner.add_child(v)
	banner_label = _label("", 22)
	v.add_child(banner_label)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	var look := _button("Voir", func() -> void: game.show_omen(), 54)
	look.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	look.custom_minimum_size.x = 110
	h.add_child(look)
	evac_btn = _button("Évacuer", func() -> void: game.do_evacuate(), 54)
	reinforce_btn = _button("Renforcer", func() -> void: game.do_reinforce(), 54)
	h.add_child(evac_btn)
	h.add_child(reinforce_btn)


func _toasts(root: Control) -> void:
	toasts = VBoxContainer.new()
	toasts.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	toasts.offset_left = -330
	toasts.offset_right = 330
	toasts.offset_top = 156
	toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toasts.add_theme_constant_override("separation", 8)
	root.add_child(toasts)


## Un message qui s'efface tout seul.
func toast(text: String, kind := "info") -> void:
	var p := PanelContainer.new()
	var col := Color(0.13, 0.09, 0.07, 0.86)
	match kind:
		"quake", "danger", "end":
			col = Color(0.42, 0.12, 0.08, 0.92)
		"omen":
			col = Color(0.36, 0.2, 0.08, 0.92)
		"floor", "good":
			col = Color(0.18, 0.3, 0.12, 0.9)
	p.add_theme_stylebox_override("panel", _box(col, 14))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := _label(text, 20)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	toasts.add_child(p)
	while toasts.get_child_count() > 2:
		toasts.get_child(0).free()
	var tw := create_tween()
	tw.tween_interval(3.5)
	tw.tween_property(p, "modulate:a", 0.0, 0.6)
	tw.tween_callback(p.queue_free)


# --- Barre du bas et panneaux ----------------------------------------------------------------

func _bottom(root: Control) -> void:
	bottom = HBoxContainer.new()
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 10
	bottom.offset_right = -10
	bottom.offset_top = -96
	bottom.offset_bottom = -14
	bottom.add_theme_constant_override("separation", 10)
	root.add_child(bottom)
	for k in [["Construire", "build"], ["Peuple", "people"], ["Tour", "tower"]]:
		var key: String = k[1]
		var b := _button(k[0], func() -> void: toggle_panel(key), 82)
		b.add_theme_font_size_override("font_size", 28)
		bottom.add_child(b)


func _panel(root: Control) -> void:
	panel = PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 10
	panel.offset_right = -10
	panel.offset_bottom = -108
	panel.offset_top = -108 - 560
	panel.visible = false
	root.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	panel_box = VBoxContainer.new()
	panel_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel_box.add_theme_constant_override("separation", 10)
	scroll.add_child(panel_box)


func toggle_panel(kind: String) -> void:
	game.cancel_build()
	info.visible = false
	if panel.visible and panel_kind == kind:
		panel.visible = false
		panel_kind = ""
		return
	panel_kind = kind
	for c in panel_box.get_children():
		c.free()
	_labels.clear()
	match kind:
		"build":
			_fill_build()
		"people":
			_fill_people()
		"tower":
			_fill_tower()
	panel.visible = true
	refresh()
	_fit_panel.call_deferred()


## Le panneau prend la hauteur de son contenu (au plus 560 pixels).
func _fit_panel() -> void:
	var h := minf(panel_box.get_combined_minimum_size().y + 24.0, 560.0)
	panel.offset_top = -108.0 - h


func close_panel() -> void:
	panel.visible = false
	panel_kind = ""


func _title(text: String) -> void:
	var l := _label(text, 30)
	panel_box.add_child(l)


func _live(key: String, size := 22, color := CREAM) -> Label:
	var l := _label("", size, color)
	panel_box.add_child(l)
	_labels[key] = l
	return l


static func cost_text(cost: Dictionary) -> String:
	if cost.is_empty():
		return "gratuit"
	var parts: Array[String] = []
	for r: String in cost:
		parts.append("%d %s" % [roundi(cost[r]), r])
	return ", ".join(parts)


func _fill_build() -> void:
	_title("Construire")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	panel_box.add_child(grid)
	for type in Defs.BUILD_MENU:
		var d: Dictionary = Defs.B[type]
		var b := _button("%s\n%s" % [d["name"], cost_text(d["cost"])], func() -> void: game.start_build(type), 92)
		b.add_theme_font_size_override("font_size", 21)
		b.tooltip_text = d["info"]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(b)
		_labels["card_" + type] = b
	var p := _button("Ouvrir une parcelle\n%s" % cost_text(sim.parcel_price()), func() -> void: game.start_build("parcelle"), 92)
	p.add_theme_font_size_override("font_size", 21)
	grid.add_child(p)
	_labels["card_parcelle"] = p


func _fill_people() -> void:
	_title("Peuple")
	_live("pop", 22)
	_live("menace", 22)
	panel_box.add_child(HSeparator.new())
	for kind in ["builder", "priest"]:
		var k: String = kind
		_live(k, 23)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		panel_box.add_child(h)
		h.add_child(_button("Former 1", func() -> void: game.do_train(k, 1), 60))
		h.add_child(_button("Former 5", func() -> void: game.do_train(k, 5), 60))
		h.add_child(_button("Renvoyer", func() -> void: game.do_dismiss(k), 60))
		var up := _button("", func() -> void: game.do_upgrade(k), 60)
		panel_box.add_child(up)
		_labels["up_" + k] = up
		panel_box.add_child(HSeparator.new())
	_live("work", 21, DIM)


func _fill_tower() -> void:
	_title("La tour")
	_live("floor", 23)
	_live("site", 22)
	_live("solid", 22)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	panel_box.add_child(h)
	var pause := _button("", func() -> void: game.do_toggle_site(), 64)
	h.add_child(pause)
	_labels["pause"] = pause
	h.add_child(_button("Voir le sommet", func() -> void: game.focus_top(), 64))
	_live("help", 19, DIM)
	panel_box.add_child(HSeparator.new())
	var opts := HBoxContainer.new()
	opts.add_theme_constant_override("separation", 8)
	panel_box.add_child(opts)
	if OS.get_name() == "Android":
		opts.add_child(_button("Mettre en fond d'écran", func() -> void: game.set_wallpaper(), 56))
	opts.add_child(_button("Recommencer", _ask_restart, 56))


func _ask_restart() -> void:
	close_panel()
	show_dialog("Recommencer une nouvelle cité ? La partie en cours sera perdue.", "Recommencer", game.new_game, true)


func _build_strip(root: Control) -> void:
	build_strip = PanelContainer.new()
	build_strip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	build_strip.offset_left = 10
	build_strip.offset_right = -10
	build_strip.offset_bottom = -108
	build_strip.offset_top = -108 - 120
	build_strip.visible = false
	root.add_child(build_strip)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	build_strip.add_child(h)
	build_label = _label("", 22)
	build_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(build_label)
	var done := _button("Terminé", func() -> void: game.cancel_build(), 64)
	done.size_flags_horizontal = Control.SIZE_SHRINK_END
	done.custom_minimum_size = Vector2(150, 64)
	h.add_child(done)


func show_build_strip(text: String) -> void:
	close_panel()
	build_label.text = text
	build_strip.visible = true


func hide_build_strip() -> void:
	build_strip.visible = false


func _info(root: Control) -> void:
	info = PanelContainer.new()
	info.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	info.offset_left = 10
	info.offset_right = -10
	info.offset_bottom = -108
	info.offset_top = -108 - 220
	info.visible = false
	root.add_child(info)
	var v := VBoxContainer.new()
	info.add_child(v)
	info_label = _label("", 22)
	v.add_child(info_label)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	info_demolish = _button("Démolir", _on_demolish, 58)
	h.add_child(info_demolish)
	h.add_child(_button("Fermer", func() -> void: info.visible = false, 58))


func _on_demolish() -> void:
	game.do_demolish(info_id)
	info.visible = false


func show_info(b: Dictionary) -> void:
	close_panel()
	info_id = b["id"]
	var d: Dictionary = Defs.B[b["type"]]
	var lines: Array[String] = [d["name"]]
	if not Sim.ready(b):
		lines.append("En construction : %s" % duration(b["ready_at"] - sim.t))
	if d.has("jobs"):
		lines.append("Ouvriers : %s sur %d" % [_n(b["workers"]), d["jobs"]])
	if d.has("makes"):
		var bonus := d.has("bonus") and sim.map.footprint_has(b["i"], b["j"], d["size"], d["bonus"])
		lines.append("Produit %s %s par heure%s" % [_n(d["rate"] * b["workers"] * (1.5 if bonus else 1.0)), d["makes"], " (bonus +50 %)" if bonus else ""])
	if b["type"] == "maison":
		lines.append("Loge 5 habitants")
	if b["type"] == "temple":
		lines.append("Niveau %d : on y forme des %s" % [sim.temple_level, Defs.LEVELS[sim.temple_level - 1]["priests"].to_lower()])
	lines.append(d["info"])
	info_label.text = "\n".join(lines)
	info_demolish.visible = not d.get("fixed", false)
	info.visible = true


func _dialog(root: Control) -> void:
	dialog = PanelContainer.new()
	dialog.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	dialog.offset_left = -320
	dialog.offset_right = 320
	dialog.offset_top = -260
	dialog.offset_bottom = 260
	dialog.visible = false
	dialog.add_theme_stylebox_override("panel", _box(Color(0.13, 0.09, 0.07, 0.95), 20, Color("#e3b54d")))
	root.add_child(dialog)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	dialog.add_child(v)
	dialog_label = _label("", 23)
	dialog_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(dialog_label)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	dialog_cancel = _button("Annuler", func() -> void: dialog.visible = false, 70)
	h.add_child(dialog_cancel)
	dialog_btn = _button("Continuer", _on_dialog, 70)
	h.add_child(dialog_btn)


## Une fenêtre au centre. Si `cb` est donné, le bouton l'appelle.
func show_dialog(text: String, button := "Continuer", cb := Callable(), cancel := false) -> void:
	dialog_label.text = text
	dialog_btn.text = button
	dialog_cancel.visible = cancel
	_dialog_cb = cb
	dialog.visible = true


func _on_dialog() -> void:
	dialog.visible = false
	if _dialog_cb.is_valid():
		_dialog_cb.call()


## Vrai si ce point de l'écran est sur l'interface (la carte doit l'ignorer).
func blocks(pos: Vector2) -> bool:
	for c: Control in [top, banner, bottom, panel, build_strip, info, dialog]:
		if c.visible and c.get_global_rect().has_point(pos):
			return true
	return false


# --- Mise à jour ---------------------------------------------------------------------------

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


func _process(delta: float) -> void:
	_refresh -= delta
	if _refresh <= 0.0:
		_refresh = 0.25
		refresh()


func refresh() -> void:
	for r in Defs.RES:
		var amount: float = sim.res[r]
		var full: bool = amount >= sim.cap[r] - 0.5
		res_labels[r].text = str(floori(amount))
		res_labels[r].add_theme_color_override("font_color", Color("#ffd27a") if full else CREAM)
		var rate: float = sim.rates.get(r, 0.0)
		rate_labels[r].text = ("plein" if full and rate >= 0.0 else ("%s%s/h" % ["+" if rate >= 0.0 else "", _n(rate)]))
		rate_labels[r].add_theme_color_override("font_color", GOOD if rate > 0.05 else (BAD if rate < -0.05 else DIM))
	var tower_state := "Étage %d · %d %%" % [sim.floors, floori(sim.progress * 100.0)]
	if sim.wavering:
		tower_state = "La tour chancelle !"
	status.text = "Habitants %d/%d   %s   Solidité %d   Menace %d" % [sim.pop, sim.housing, tower_state, ceili(sim.solidity), roundi(sim.menace)]
	speed_btn.text = "×%d" % game.speed

	banner.visible = not sim.omen.is_empty() and not sim.collapsed
	toasts.offset_top = 156 + (banner.size.y + 8 if banner.visible else 0)
	if banner.visible:
		var o := sim.omen
		banner_label.text = "Présage : séisme dans %s, force ×%s. La zone menacée est cerclée de rouge." % [duration(o["at"] - sim.t), Sim._num(o["force"])]
		evac_btn.disabled = o["evacuate"]
		evac_btn.text = "Zone évacuée" if o["evacuate"] else "Évacuer"
		reinforce_btn.disabled = o["reinforce"]
		reinforce_btn.text = "Tour renforcée" if o["reinforce"] else "Renforcer (%d briques)" % roundi(sim.reinforce_cost())

	if panel.visible:
		_refresh_panel()

	# Nouveaux événements : un message chacun (les plus récents seulement).
	var n := sim.events.size()
	if n < _seen_events:
		_seen_events = 0
	var start := maxi(_seen_events, n - 3)
	for k in range(start, n):
		var e: Dictionary = sim.events[k]
		if e["kind"] != "omen":
			toast(e["text"], e["kind"])
	_seen_events = n


func _refresh_panel() -> void:
	match panel_kind:
		"build":
			for type in Defs.BUILD_MENU:
				(_labels["card_" + type] as Button).disabled = not sim.can_pay(Defs.B[type]["cost"])
			var p: Button = _labels["card_parcelle"]
			p.text = "Ouvrir une parcelle\n%s" % cost_text(sim.parcel_price())
			p.disabled = not sim.can_pay(sim.parcel_price())
		"people":
			var free := sim.workers
			_labels["pop"].text = "%d habitants, %d places. %s" % [sim.pop, sim.housing,
				"La population grandit." if sim.pop < sim.housing and sim.rates[Defs.FOOD] > 0.0 else ("Construisez des maisons pour grandir." if sim.pop >= sim.housing else "Il faut plus de nourriture pour grandir.")]
			var m := sim.menace_parts
			_labels["menace"].text = "Menace %d = hauteur %d + élan %d − ferveur %d + usure %d" % [roundi(sim.menace), roundi(m["hauteur"]), roundi(m["élan"]), roundi(m["ferveur"]), roundi(m["usure"])]
			for kind in ["builder", "priest"]:
				var arr: Array = sim.builders if kind == "builder" else sim.priests
				var lv := sim.site_level if kind == "builder" else sim.temple_level
				var names := ""
				var parts: Array[String] = []
				for i in 3:
					if arr[i] > 0:
						parts.append("%d %s" % [arr[i], (Defs.LEVELS[i]["builders"] if kind == "builder" else Defs.LEVELS[i]["priests"]).to_lower()])
				names = ", ".join(parts) if not parts.is_empty() else "aucun"
				var tr := sim.trainees(kind)
				var left := 0.0
				for t: Dictionary in sim.training:
					if t["kind"] == kind:
						left = maxf(left, t["left"])
				var head := "Bâtisseurs (chantier niv. %d)" % lv if kind == "builder" else "Prêtres (temple niv. %d)" % lv
				var line := "%s : %s" % [head, names]
				if tr > 0:
					line += ". %d en formation (%s)" % [tr, duration(left)]
				line += ". Formation : %s" % duration(Defs.LEVELS[lv - 1]["time"])
				_labels[kind].text = line
				var up: Button = _labels["up_" + kind]
				var cost := sim.upgrade_cost(kind)
				if cost.is_empty():
					up.text = "Niveau maximal"
					up.disabled = true
				else:
					var who: String = Defs.LEVELS[lv]["builders"] if kind == "builder" else Defs.LEVELS[lv]["priests"]
					up.text = "Améliorer %s (%s) : forme des %s" % ["le chantier" if kind == "builder" else "le temple", cost_text(cost), who.to_lower()]
					up.disabled = not sim.can_pay(cost)
			_labels["work"].text = "Ouvriers : %d. %s au travail sur %d postes, %s manœuvres (porteurs). %d libres pour former." % [sim.workers, _n(sim.employed), sim.jobs, _n(sim.idle), free]
		"tower":
			var cost := Defs.floor_cost(sim.floors + 1)
			_labels["floor"].text = "Étage %d en chantier : %d %%. Il coûte %d briques et %d de bitume." % [sim.floors + 1, floori(sim.progress * 100.0), roundi(cost[Defs.BRICKS]), roundi(cost[Defs.BITUMEN])]
			var site := ""
			if sim.wavering:
				site = "Chantier arrêté : la tour chancelle."
			elif sim.site_paused:
				site = "Chantier suspendu."
			elif sim.site_heads == 0:
				site = "Aucun bâtisseur : formez-en dans Peuple."
			else:
				site = "%d bâtisseurs au chantier" % sim.site_heads
				if sim.waiting > 0.5:
					site += ", dont %d attendent des matériaux" % roundi(sim.waiting)
				site += "."
			_labels["site"].text = site
			_labels["solid"].text = "Solidité %s sur %d. Maçons : %s." % [_n(sim.solidity), roundi(Defs.SOLIDITY), _n(sim.masons)]
			(_labels["pause"] as Button).text = "Reprendre le chantier" if sim.site_paused else "Suspendre le chantier"
			_labels["help"].text = "Les séismes abîment la tour. À 0, elle chancelle : si une autre calamité la frappe avant 15 points, elle s'effondre. Les maçons (loge des maçons) la réparent."

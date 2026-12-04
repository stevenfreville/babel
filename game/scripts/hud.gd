class_name Hud
extends CanvasLayer
## Mesures de performance et boutons pour couper chaque effet pendant les tests.

signal option_changed(key: String, value: Variant)

var main: Node
var label: Label
var opts := {"ombres": true, "flou": true, "lueur": true, "gens": true, "res": 1.0, "cadence": 60, "temps": 1.0, "mesure": false, "fond": false}
var result := ""   ## dernier résultat du bouton Mesurer
var _buttons := {}
var _acc := 0.0
var _frames := 0
var _worst := 0.0
var _shown_worst := 0.0
var _start := 0


func _ready() -> void:
	layer = 10
	_start = Time.get_ticks_msec()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	label = Label.new()
	label.position = Vector2(20, 70)
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", 6)
	add_child(label)

	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	box.offset_left = 12
	box.offset_right = -12
	box.offset_top = -240
	box.offset_bottom = -24
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	var row1 := HBoxContainer.new()
	var row2 := HBoxContainer.new()
	box.add_child(row1)
	box.add_child(row2)
	var row3 := HBoxContainer.new()
	box.add_child(row3)
	_add_button(row3, "fond")
	for key in ["ombres", "flou", "lueur", "gens"]:
		_add_button(row1, key)
	for key in ["res", "cadence", "temps", "mesure"]:
		_add_button(row2, key)


func _add_button(row: HBoxContainer, key: String) -> void:
	var b := Button.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 62)
	b.add_theme_font_size_override("font_size", 20)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(_on_press.bind(key))
	row.add_child(b)
	_buttons[key] = b
	_refresh(key)


func _on_press(key: String) -> void:
	var v: Variant = opts[key]
	match key:
		"res":
			v = {1.0: 0.75, 0.75: 0.5, 0.5: 1.0}[v]
		"cadence":
			v = 30 if v == 60 else 60
		"temps":
			v = {1.0: 6.0, 6.0: 0.0, 0.0: 1.0}[v]
		"mesure":
			if v:
				return
			v = true
		"fond":
			option_changed.emit(key, true)
			return
		_:
			v = not v
	opts[key] = v
	_refresh(key)
	option_changed.emit(key, v)


func _refresh(key: String) -> void:
	var v: Variant = opts[key]
	var names := {"ombres": "Ombres", "flou": "Flou", "lueur": "Lueur", "gens": "Habitants"}
	var text := ""
	match key:
		"res":
			text = "Rés. %d %%" % int(v * 100)
		"cadence":
			text = "%d i/s max" % v
		"temps":
			text = "Pause" if v == 0.0 else "Temps ×%d" % int(v)
		"mesure":
			text = "Mesure…" if v else "Mesurer"
		"fond":
			text = "Mettre en fond d'écran"
		_:
			text = names[key] + (" ✓" if v else " ✗")
	(_buttons[key] as Button).text = text


func _process(delta: float) -> void:
	_acc += delta
	_frames += 1
	_worst = maxf(_worst, delta)
	if _acc < 0.5:
		return
	_shown_worst = _worst
	var fps := _frames / _acc
	_acc = 0.0
	_frames = 0
	_worst = 0.0
	var calls := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var prims := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	var cpu: float = main.people.cost_ms if main and main.people else 0.0
	var win := DisplayServer.window_get_size()
	var vp := get_viewport().get_viewport_rid()
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(vp)
	var rcpu := RenderingServer.viewport_get_measured_render_time_cpu(vp)
	var minutes := (Time.get_ticks_msec() - _start) / 60000.0
	var clock := ""
	if main and main.cycle:
		clock = main.cycle.clock()
	label.text = "%d i/s · pire image %.0f ms\nhabitants %.1f ms · rendu CPU %.1f ms · GPU %.1f ms\n%d appels · %d k tri · %s · %d×%d\n%s · lancé depuis %.1f min%s" % [
		roundi(fps), _shown_worst * 1000.0, cpu, rcpu, gpu, calls, prims / 1000, OS.get_model_name(), win.x, win.y, clock, minutes, result]


## Appelé par main à la fin d'une mesure.
func measure_done(text: String) -> void:
	result = "
" + text
	opts["mesure"] = false
	_refresh("mesure")

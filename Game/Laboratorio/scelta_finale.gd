extends CanvasLayer
## La scelta al Pendolo, sopra la scena ferma (il tempo quasi fermo, le due creature a mezz'aria).
## Due colonne, una per gesto: [1] lanciare la shard, [2] toccare il Pendolo. Si sceglie con 1 / 2 o
## con il mouse; la scelta va confermata (un secondo clic o di nuovo il tasto), così non parte per
## sbaglio. Tutto in tempo reale: Engine.time_scale qui non conta.

signal scelta(indice: int)

const TESTI := preload("res://Game/Laboratorio/testi_lab.gd")
const FONT := preload("res://Game/UI/font/BarlowCondensed-SemiBold.ttf")
const FONT_TESTO := preload("res://Game/UI/font/BarlowCondensed-Regular.ttf")
const COLORI := [Color("#e8c47c"), Color("#9fe3c4")]

var _velo: ColorRect
var _colonne: Array[PanelContainer] = []
var _stili: Array[StyleBoxFlat] = []
var _evidenziata := -1
var _confermata := false
var _radice: Control


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_radice = Control.new()
	_radice.set_anchors_preset(Control.PRESET_FULL_RECT)
	_radice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radice.modulate.a = 0.0
	add_child(_radice)
	_velo = ColorRect.new()
	_velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_velo.color = Color(0.02, 0.03, 0.03, .55)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radice.add_child(_velo)
	var centro := VBoxContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	centro.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.add_theme_constant_override("separation", 26)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radice.add_child(centro)
	centro.add_child(_etichetta(TESTI.SCELTA_TITOLO, FONT, 46, Color("#f1ece0"), true))
	centro.add_child(_etichetta(TESTI.SCELTA_SOTTO, FONT_TESTO, 24, Color(0.93, 0.9, 0.84, .7), true))
	var riga := HBoxContainer.new()
	riga.alignment = BoxContainer.ALIGNMENT_CENTER
	riga.add_theme_constant_override("separation", 40)
	riga.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centro.add_child(riga)
	for i in 2:
		riga.add_child(_colonna(i))
	var aiuto := _etichetta("[1] or [2] to choose   ·   press again to confirm", FONT_TESTO, 20,
			Color(0.93, 0.9, 0.84, .55), true)
	centro.add_child(aiuto)


func _etichetta(testo: String, font: Font, dim: int, colore: Color, centrata := false) -> Label:
	var l := Label.new()
	l.text = testo
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", dim)
	l.add_theme_color_override("font_color", colore)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, .7))
	l.add_theme_constant_override("shadow_offset_y", 2)
	if centrata:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _colonna(i: int) -> PanelContainer:
	var dati: Dictionary = TESTI.SCELTE[i]
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(430, 0)
	var stile := StyleBoxFlat.new()
	stile.bg_color = Color(0.04, 0.05, 0.05, .72)
	stile.border_color = Color(COLORI[i], .35)
	stile.set_border_width_all(2)
	stile.set_corner_radius_all(4)
	stile.content_margin_left = 28
	stile.content_margin_right = 28
	stile.content_margin_top = 22
	stile.content_margin_bottom = 24
	p.add_theme_stylebox_override("panel", stile)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.mouse_entered.connect(func() -> void: _evidenzia(i))
	p.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_premi(i))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	v.add_child(_etichetta("[" + dati.tasto + "]", FONT, 26, Color(COLORI[i], .8)))
	v.add_child(_etichetta(dati.nome, FONT, 38, COLORI[i]))
	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 2)
	sep.color = Color(COLORI[i], .3)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(sep)
	for r: String in dati.righe:
		var l := _etichetta(r, FONT_TESTO, 23, Color("#e9e3d6"))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(370, 0)
		v.add_child(l)
	_colonne.append(p)
	_stili.append(stile)
	return p


func mostra() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var t := create_tween().set_ignore_time_scale(true)
	t.tween_property(_radice, "modulate:a", 1.0, 1.2)


func _evidenzia(i: int) -> void:
	if _confermata:
		return
	_evidenziata = i
	for k in 2:
		var su := k == i
		_stili[k].border_color = Color(COLORI[k], .95 if su else .35)
		_stili[k].bg_color = Color(0.07, 0.08, 0.08, .86) if su else Color(0.04, 0.05, 0.05, .72)
		_colonne[k].modulate = Color(1, 1, 1, 1.0 if su else .62)


func _premi(i: int) -> void:
	if _confermata or _radice.modulate.a < .6:
		return
	if _evidenziata != i:
		_evidenzia(i)
		return
	_confermata = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var t := create_tween().set_ignore_time_scale(true)
	t.tween_property(_radice, "modulate:a", 0.0, .8)
	t.tween_callback(func() -> void: scelta.emit(i))


func _unhandled_input(e: InputEvent) -> void:
	if not visible or _confermata:
		return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_1, KEY_KP_1:
				_premi(0)
			KEY_2, KEY_KP_2:
				_premi(1)
			KEY_ENTER, KEY_SPACE:
				if _evidenziata >= 0:
					_premi(_evidenziata)
		get_viewport().set_input_as_handled()

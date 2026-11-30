extends CanvasLayer
## Sottotitoli (pensieri del protagonista, radio) e obiettivo corrente.
##
##   di(testo, durata := -1)           una riga; durata automatica dalla lunghezza del testo
##   sequenza([[testo, durata], ...])  righe in fila; `await sottotitoli.sequenza(...)` attende la fine
##   obiettivo(testo)                  riga dell'obiettivo in alto a sinistra ("" la nasconde)
##   interrompi()                      svuota la coda
## Le righe in coda passano una alla volta: chiamare di() mentre un'altra è a schermo la accoda.

const UI := preload("res://Game/UI/interfaccia.gd")
const IMPOSTAZIONI := preload("res://Game/UI/impostazioni.gd")
const TEMA := preload("res://Game/UI/tema.tres")
const FONT := preload("res://Game/UI/font/BarlowCondensed-Medium.ttf")
const FONT_TITOLO := preload("res://Game/UI/font/BarlowCondensed-SemiBold.ttf")

signal finito
signal riga_mostrata(testo: String)

var _coda: Array = []
var _in_corso := false
var _tw: Tween
var _tw_obiettivo: Tween
var _riga: Label
var _fondo: PanelContainer
var _obiettivo: PanelContainer
var _testo_obiettivo: Label
## L'ultimo obiettivo mostrato (il menu degli obiettivi lo usa come suggerimento del momento).
var ultimo_obiettivo := ""


func _ready() -> void:
	layer = 6
	var radice := Control.new()
	radice.theme = TEMA
	radice.set_anchors_preset(Control.PRESET_FULL_RECT)
	radice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(radice)
	# Riga dei sottotitoli: in basso al centro, sopra la riga dei comandi. Un CenterContainer largo
	# quanto lo schermo tiene il riquadro centrato e della misura del testo.
	var basso := CenterContainer.new()
	basso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	basso.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	basso.offset_top = -230
	basso.offset_bottom = -88
	radice.add_child(basso)
	_fondo = PanelContainer.new()
	_fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var stile := StyleBoxFlat.new()
	stile.bg_color = Color(0.03, 0.04, 0.04, .55)
	stile.set_corner_radius_all(3)
	stile.content_margin_left = 18
	stile.content_margin_right = 18
	stile.content_margin_top = 8
	stile.content_margin_bottom = 9
	_fondo.add_theme_stylebox_override("panel", stile)
	_fondo.modulate.a = 0.0
	basso.add_child(_fondo)
	_riga = Label.new()
	_riga.add_theme_font_override("font", FONT)
	_riga.add_theme_font_size_override("font_size", 25)
	_riga.add_theme_color_override("font_color", UI.AVORIO)
	_riga.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_riga.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_riga.custom_minimum_size.x = 120
	_fondo.add_child(_riga)
	# Obiettivo: sotto l'emblema dell'epoca dell'HUD.
	# Su una piastra scura sfumata: resta leggibile anche davanti alla nebbia chiara delle finestre.
	_obiettivo = PanelContainer.new()
	_obiettivo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_obiettivo.position = Vector2(18, 98)
	_obiettivo.modulate.a = 0.0
	var piastra := StyleBoxFlat.new()
	piastra.bg_color = Color(0.03, 0.035, 0.035, .62)
	piastra.border_width_left = 3
	piastra.border_color = Color(UI.SALVIA, .85)
	piastra.content_margin_left = 12
	piastra.content_margin_right = 16
	piastra.content_margin_top = 6
	piastra.content_margin_bottom = 8
	piastra.shadow_color = Color(0, 0, 0, .35)
	piastra.shadow_size = 10
	_obiettivo.add_theme_stylebox_override("panel", piastra)
	radice.add_child(_obiettivo)
	var colonna := VBoxContainer.new()
	colonna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	colonna.add_theme_constant_override("separation", 0)
	_obiettivo.add_child(colonna)
	var etichetta := Label.new()
	etichetta.text = "OBJECTIVE"
	etichetta.add_theme_font_override("font", FONT_TITOLO)
	etichetta.add_theme_font_size_override("font_size", 14)
	etichetta.add_theme_color_override("font_color", Color(UI.SALVIA, .9))
	colonna.add_child(etichetta)
	_testo_obiettivo = Label.new()
	_testo_obiettivo.add_theme_font_override("font", FONT)
	_testo_obiettivo.add_theme_font_size_override("font_size", 21)
	_testo_obiettivo.add_theme_color_override("font_color", UI.AVORIO)
	_testo_obiettivo.add_theme_color_override("font_shadow_color", Color(0, 0, 0, .6))
	_testo_obiettivo.add_theme_constant_override("shadow_offset_y", 2)
	_testo_obiettivo.add_theme_color_override("font_outline_color", Color(0, 0, 0, .7))
	_testo_obiettivo.add_theme_constant_override("outline_size", 4)
	colonna.add_child(_testo_obiettivo)
	get_viewport().size_changed.connect(_adatta)
	_adatta()


func _adatta() -> void:
	# Le righe lunghe vanno a capo entro il 60% dello schermo.
	_riga.set_meta("massimo", get_viewport().get_visible_rect().size.x * .6)


## Una riga di sottotitolo. `durata` < 0: tempo di lettura dalla lunghezza (min 2,2 s).
func di(testo: String, durata := -1.0) -> void:
	_coda.append([testo, durata])
	if not _in_corso:
		_prossima()


## Righe in fila: ogni elemento è una stringa o [testo, durata]. Si può attendere con await.
func sequenza(righe: Array) -> Signal:
	for r in righe:
		if r is String:
			_coda.append([r, -1.0])
		else:
			_coda.append([r[0], float(r[1])])
	if not _in_corso:
		_prossima.call_deferred()
	return finito


func interrompi() -> void:
	_coda.clear()
	if _tw:
		_tw.kill()
	_fondo.modulate.a = 0.0
	if _in_corso:
		_in_corso = false
		finito.emit()


func in_corso() -> bool:
	return _in_corso


func obiettivo(testo: String) -> void:
	ultimo_obiettivo = testo
	if _tw_obiettivo:
		_tw_obiettivo.kill()
	_tw_obiettivo = create_tween()
	if testo == "":
		_tw_obiettivo.tween_property(_obiettivo, "modulate:a", 0.0, .5)
		return
	if _obiettivo.modulate.a > .05 and _testo_obiettivo.text != testo:
		_tw_obiettivo.tween_property(_obiettivo, "modulate:a", 0.0, .35)
	_tw_obiettivo.tween_callback(func() -> void: _testo_obiettivo.text = IMPOSTAZIONI.testo_tasti(testo))
	_tw_obiettivo.tween_property(_obiettivo, "modulate:a", 1.0, .6)
	# Un breve lampo color salvia segnala il cambio.
	_tw_obiettivo.tween_property(_testo_obiettivo, "modulate", Color(UI.SALVIA_CHIARA, 1), .15)
	_tw_obiettivo.tween_property(_testo_obiettivo, "modulate", Color.WHITE, .6)


func _prossima() -> void:
	if _coda.is_empty():
		if _in_corso:
			_in_corso = false
			if _tw:
				_tw.kill()
			_tw = create_tween()
			_tw.tween_property(_fondo, "modulate:a", 0.0, .4)
			finito.emit()
		return
	_in_corso = true
	var voce: Array = _coda.pop_front()
	var testo: String = IMPOSTAZIONI.testo_tasti(voce[0])
	var durata: float = voce[1]
	if durata < 0.0:
		durata = clampf(1.2 + testo.length() * .055, 2.2, 7.0)
	_riga.text = testo
	var massimo: float = _riga.get_meta("massimo", 700.0)
	var naturale := FONT.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
	# Riga corta: una sola linea della sua misura. Riga lunga: va a capo alla larghezza massima.
	var lunga := naturale > massimo
	_riga.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if lunga else TextServer.AUTOWRAP_OFF
	_riga.custom_minimum_size.x = massimo if lunga else 0.0
	_riga.reset_size()
	_fondo.reset_size()
	riga_mostrata.emit(testo)
	if _tw:
		_tw.kill()
	_tw = create_tween()
	_tw.tween_property(_fondo, "modulate:a", 1.0, .25)
	_tw.tween_interval(durata)
	_tw.tween_callback(_prossima)

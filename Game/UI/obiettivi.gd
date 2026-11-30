extends CanvasLayer
## Menu degli obiettivi (tasto g_obiettivi, di base J): mette in pausa e mostra le tappe del capitolo,
## quelle fatte con la spunta e quella in corso in evidenza, con sotto il suggerimento del momento
## (la riga OBJECTIVE dei sottotitoli). Le tappe dopo quella in corso restano nascoste.
## Le tappe le dà il livello: `livello.tappe()` -> [[testo, fatta], ...] in ordine, `livello.nome_capitolo()`.
## Se il livello ha un fascicolo (`livello.fascicolo()` -> [titolo, testo]) c'è il pulsante per leggerlo.
## J, Esc o "Back" chiudono.

const UI := preload("res://Game/UI/interfaccia.gd")
const TEMA := preload("res://Game/UI/tema.tres")
const IMPOSTAZIONI := preload("res://Game/UI/impostazioni.gd")

var livello: Node
var e_aperto := false
var _mouse_prima := Input.MOUSE_MODE_CAPTURED
var _radice: Control
var _pannello: PanelContainer
var _capitolo: Label
var _lista: VBoxContainer
var _fascicolo: Button
var _chiudi: Button
var _piede: Label


func _ready() -> void:
	layer = 26
	process_mode = Node.PROCESS_MODE_ALWAYS
	_radice = Control.new()
	_radice.theme = TEMA
	_radice.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_radice)
	_radice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var velo := ColorRect.new()
	velo.color = Color(0, 0, 0, .62)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radice.add_child(velo)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centro := CenterContainer.new()
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radice.add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pannello = PanelContainer.new()
	_pannello.custom_minimum_size.x = 640
	centro.add_child(_pannello)
	var colonna := VBoxContainer.new()
	colonna.add_theme_constant_override("separation", 10)
	_pannello.add_child(colonna)
	var titolo := Label.new()
	titolo.text = "OBJECTIVES"
	titolo.theme_type_variation = "Intestazione"
	colonna.add_child(titolo)
	_capitolo = Label.new()
	_capitolo.theme_type_variation = "Sezione"
	colonna.add_child(_capitolo)
	colonna.add_child(HSeparator.new())
	_lista = VBoxContainer.new()
	_lista.add_theme_constant_override("separation", 9)
	colonna.add_child(_lista)
	colonna.add_child(HSeparator.new())
	var pulsanti := HBoxContainer.new()
	colonna.add_child(pulsanti)
	_fascicolo = Button.new()
	_fascicolo.text = "Case file"
	_fascicolo.theme_type_variation = "PulsanteBordo"
	_fascicolo.pressed.connect(_leggi_fascicolo)
	pulsanti.add_child(_fascicolo)
	var spazio := Control.new()
	spazio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pulsanti.add_child(spazio)
	_piede = Label.new()
	_piede.theme_type_variation = "Tenue"
	_piede.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pulsanti.add_child(_piede)
	_chiudi = Button.new()
	_chiudi.text = "Back"
	_chiudi.theme_type_variation = "PulsanteBordo"
	_chiudi.pressed.connect(chiudi)
	pulsanti.add_child(_chiudi)
	for b: Button in [_fascicolo, _chiudi]:
		b.mouse_entered.connect(b.grab_focus)
	_radice.hide()


func _input(event: InputEvent) -> void:
	if not e_aperto:
		return
	var tasto: bool = event is InputEventKey and event.pressed and not event.echo
	if tasto and ((event as InputEventKey).keycode == KEY_ESCAPE or event.is_action("g_obiettivi")):
		get_viewport().set_input_as_handled()
		chiudi()


func _unhandled_input(event: InputEvent) -> void:
	if e_aperto or not InputMap.has_action("g_obiettivi"):
		return
	if event.is_action_pressed("g_obiettivi") and not event.is_echo() and _si_puo_aprire():
		get_viewport().set_input_as_handled()
		apri()


func _si_puo_aprire() -> bool:
	if livello == null or livello.get("attivo") == false or get_tree().paused:
		return false
	return not UI.modale_aperto(get_tree())


func apri() -> void:
	if e_aperto:
		return
	e_aperto = true
	add_to_group(UI.GRUPPO_MODALE)
	_mouse_prima = Input.mouse_mode
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_riempi()
	_radice.show()
	_pannello.modulate.a = 0.0
	create_tween().tween_property(_pannello, "modulate:a", 1.0, .18)
	_chiudi.grab_focus()


func chiudi() -> void:
	if not e_aperto:
		return
	e_aperto = false
	remove_from_group(UI.GRUPPO_MODALE)
	_radice.hide()
	get_tree().paused = false
	Input.mouse_mode = _mouse_prima


## Le tappe: fatte (spunta), la prima non fatta (in corso, col suggerimento), le altre nascoste.
func _riempi() -> void:
	for figlio in _lista.get_children():
		figlio.queue_free()
	var nome: String = livello.nome_capitolo() if livello and livello.has_method("nome_capitolo") else ""
	_capitolo.text = nome.to_upper()
	_capitolo.visible = nome != ""
	var tappe: Array = livello.tappe() if livello and livello.has_method("tappe") else []
	var suggerimento := ""
	var sottotitoli: Node = livello.get("sottotitoli") if livello else null
	if sottotitoli and sottotitoli.get("ultimo_obiettivo") != null:
		suggerimento = sottotitoli.ultimo_obiettivo
	var in_corso := false
	for t: Array in tappe:
		if t[1]:
			_riga(t[0], "fatta")
	for t: Array in tappe:
		if not t[1]:
			_riga(t[0], "ora")
			in_corso = true
			if suggerimento != "" and suggerimento != t[0]:
				_nota(suggerimento)
			break
	if not in_corso:
		if suggerimento != "":
			_riga(suggerimento, "ora")
		elif tappe.is_empty():
			_nota("Nothing to do right now.")
	var fascicolo: Array = livello.fascicolo() if livello and livello.has_method("fascicolo") else []
	_fascicolo.visible = fascicolo.size() >= 2 and String(fascicolo[1]) != ""
	_piede.text = IMPOSTAZIONI.testo_tasti("[J] close   ")


func _riga(testo: String, tipo: String) -> void:
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 14)
	var casella := Casella.new()
	casella.fatta = tipo == "fatta"
	casella.custom_minimum_size = Vector2(18, 18)
	casella.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	riga.add_child(casella)
	var l := Label.new()
	l.text = IMPOSTAZIONI.testo_tasti(testo)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 520
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_color_override("font_color", UI.AVORIO_TENUE if tipo == "fatta" else UI.AMBRA_CHIARA)
	riga.add_child(l)
	_lista.add_child(riga)


func _nota(testo: String) -> void:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 32)
	var l := Label.new()
	l.text = IMPOSTAZIONI.testo_tasti(testo)
	l.theme_type_variation = "Tenue"
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 500
	m.add_child(l)
	_lista.add_child(m)


func _leggi_fascicolo() -> void:
	var f: Array = livello.fascicolo()
	chiudi()
	livello.documento.mostra_documento(f[0], f[1])


## La casella della tappa: vuota (in corso, color ambra) o con la spunta (fatta).
class Casella extends Control:
	var fatta := false

	func _draw() -> void:
		var r := Rect2(Vector2(1, 1), size - Vector2(2, 2))
		var colore: Color = UI.AVORIO_TENUE if fatta else UI.AMBRA_CHIARA
		draw_rect(r, colore, false, 1.5)
		if fatta:
			var a := r.position + r.size * Vector2(.2, .52)
			var b := r.position + r.size * Vector2(.42, .76)
			var c := r.position + r.size * Vector2(.82, .24)
			draw_polyline(PackedVector2Array([a, b, c]), UI.SALVIA_CHIARA, 2.0, true)

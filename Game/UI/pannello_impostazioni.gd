extends PanelContainer
## Pannello delle impostazioni, usato dal titolo e dalla pausa.
## `apri()` lo mostra e dà il fuoco al primo controllo; Esc, il pulsante B o "Indietro" lo chiudono.
## KEYS: ogni comando ha il suo tasto; clic sul tasto, poi il tasto (o il pulsante del mouse) nuovo.
## Esc annulla. Le righe scorrono se non stanno nello schermo.

signal chiuso

const UI := preload("res://Game/UI/interfaccia.gd")
const IMPOSTAZIONI := preload("res://Game/UI/impostazioni.gd")

## [tipo, chiave, etichetta, minimo, massimo, passo, passo da tastiera, formato]
const RIGHE := [
	["sezione", "CONTROLS"],
	["cursore", "sensibilita", "Mouse sensitivity", 0.3, 2.5, 0.05, 0.1, "×%.2f"],
	["cursore", "fov", "Field of view", 60.0, 100.0, 1.0, 2.0, "%d°"],
	["sezione", "AUDIO"],
	["cursore", "volume_generale", "Master volume", 0.0, 1.0, 0.01, 0.05, "%"],
	["cursore", "volume_musica", "Music", 0.0, 1.0, 0.01, 0.05, "%"],
	["cursore", "volume_effetti", "Effects", 0.0, 1.0, 0.01, 0.05, "%"],
	["cursore", "volume_ambiente", "Ambience", 0.0, 1.0, 0.01, 0.05, "%"],
	["sezione", "DISPLAY"],
	["cursore", "luminosita", "Brightness", 0.6, 1.8, 0.02, 0.05, "%"],
	["interruttore", "schermo_intero", "Fullscreen"],
	["sezione", "GRAPHICS"],
	["cursore", "qualita_ombre", "Shadows", 0.0, 3.0, 1.0, 1.0, "livelli"],
	["cursore", "scala_3d", "3D resolution", 0.5, 1.0, 0.05, 0.05, "%"],
	["interruttore", "luce_globale", "Global illumination"],
	["interruttore", "nebbia_volumetrica", "Volumetric fog"],
	["interruttore", "effetti_schermo", "Ambient occlusion and reflections"],
	["sezione", "KEYS"],
	["tasti"],
]
const LIVELLI := ["Off", "Low", "Medium", "High"]

var _controlli := {}
var _valori := {}
var _primo: Control
var _fuoco_precedente: Control
## azione -> pulsante col nome del tasto
var _tasti := {}
## Il comando che aspetta il tasto nuovo ("" = nessuno).
var _in_ascolto := ""
var _scorri: ScrollContainer

@onready var righe: VBoxContainer = %Righe
@onready var ripristina: Button = %Ripristina
@onready var indietro: Button = %Indietro


func _ready() -> void:
	IMPOSTAZIONI.carica()
	# Le righe dentro una zona che scorre: con i comandi il pannello è più alto dello schermo.
	_scorri = ScrollContainer.new()
	_scorri.name = "Scorri"
	_scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scorri.follow_focus = true
	var colonna := righe.get_parent()
	var posto := righe.get_index()
	colonna.remove_child(righe)
	var margine := MarginContainer.new()
	margine.add_theme_constant_override("margin_right", 20)
	margine.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margine.add_child(righe)
	_scorri.add_child(margine)
	righe.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colonna.add_child(_scorri)
	colonna.move_child(_scorri, posto)
	_costruisci()
	ripristina.pressed.connect(_ripristina)
	indietro.pressed.connect(chiudi)
	for b: Button in [ripristina, indietro]:
		b.mouse_entered.connect(b.grab_focus)
	hide()


func apri() -> void:
	_fuoco_precedente = get_viewport().gui_get_focus_owner()
	_aggiorna()
	show()
	_centra()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, .18)
	if _primo:
		_primo.grab_focus()


func chiudi() -> void:
	if not visible:
		return
	_smetti_ascolto()
	IMPOSTAZIONI.salva()
	hide()
	chiuso.emit()
	if is_instance_valid(_fuoco_precedente) and _fuoco_precedente.is_visible_in_tree():
		_fuoco_precedente.grab_focus()


## Alto quanto il contenuto (al massimo l'88% dello schermo: il resto scorre), largo almeno 620, al centro.
func _centra() -> void:
	var contenuto := righe.get_combined_minimum_size()
	_scorri.custom_minimum_size = Vector2(contenuto.x + 20.0, 0)
	var resto := get_combined_minimum_size().y
	var schermo := get_viewport_rect().size.y
	_scorri.custom_minimum_size.y = minf(contenuto.y, maxf(schermo * .88 - resto, 160.0))
	var m := get_combined_minimum_size()
	m.x = maxf(m.x, 620.0)
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -m.x * .5
	offset_right = m.x * .5
	offset_top = -m.y * .5
	offset_bottom = m.y * .5


func _input(event: InputEvent) -> void:
	if visible and _in_ascolto != "":
		_ascolta_tasto(event)
		return
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		chiudi()


func _costruisci() -> void:
	for riga: Array in RIGHE:
		match riga[0]:
			"sezione":
				var l := Label.new()
				l.text = riga[1]
				l.theme_type_variation = "Sezione"
				if righe.get_child_count() > 0:
					var spazio := Control.new()
					spazio.custom_minimum_size.y = 10
					righe.add_child(spazio)
				righe.add_child(l)
			"cursore":
				_riga_cursore(riga)
			"interruttore":
				_riga_interruttore(riga)
			"tasti":
				for c: Array in IMPOSTAZIONI.COMANDI:
					_riga_tasto(c[0], c[1])


func _riga_cursore(d: Array) -> void:
	var chiave: String = d[1]
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 18)
	var nome := _nome(d[2])
	riga.add_child(nome)
	var s := HSlider.new()
	s.min_value = d[3]
	s.max_value = d[4]
	s.step = d[5]
	s.set("custom_step", d[6])
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.custom_minimum_size = Vector2(220, 24)
	s.focus_mode = Control.FOCUS_ALL
	riga.add_child(s)
	var valore := Label.new()
	valore.theme_type_variation = "Tenue"
	valore.custom_minimum_size.x = 58
	valore.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	riga.add_child(valore)
	righe.add_child(riga)
	var formato: String = d[7]
	s.value_changed.connect(func(v: float) -> void:
		valore.text = _testo_valore(formato, v)
		IMPOSTAZIONI.imposta(chiave, v))
	s.drag_ended.connect(func(_cambiato: bool) -> void: IMPOSTAZIONI.salva())
	_evidenzia(s, nome)
	_controlli[chiave] = s
	_valori[chiave] = valore
	if _primo == null:
		_primo = s


func _riga_interruttore(d: Array) -> void:
	var chiave: String = d[1]
	var riga := HBoxContainer.new()
	var nome := _nome(d[2])
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.add_child(nome)
	var c := CheckButton.new()
	c.focus_mode = Control.FOCUS_ALL
	riga.add_child(c)
	righe.add_child(riga)
	c.toggled.connect(func(acceso: bool) -> void: IMPOSTAZIONI.imposta(chiave, acceso, true))
	_evidenzia(c, nome)
	_controlli[chiave] = c


func _riga_tasto(azione: String, etichetta: String) -> void:
	var riga := HBoxContainer.new()
	var nome := _nome(etichetta)
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.add_child(nome)
	var b := Button.new()
	b.theme_type_variation = "PulsanteBordo"
	b.custom_minimum_size = Vector2(170, 0)
	b.focus_mode = Control.FOCUS_ALL
	b.text = IMPOSTAZIONI.nome_tasto(azione)
	riga.add_child(b)
	righe.add_child(riga)
	b.pressed.connect(func() -> void: _ascolta(azione))
	_evidenzia(b, nome)
	_tasti[azione] = b


## Il pulsante aspetta il tasto nuovo: il prossimo tasto o clic premuto è quello giusto.
func _ascolta(azione: String) -> void:
	_smetti_ascolto()
	_in_ascolto = azione
	(_tasti[azione] as Button).text = "Press a key…"


func _ascolta_tasto(event: InputEvent) -> void:
	var premuto: bool = (event is InputEventKey and event.pressed and not event.echo) \
			or (event is InputEventMouseButton and event.pressed)
	if not premuto:
		return
	get_viewport().set_input_as_handled()
	if event is InputEventKey and (event as InputEventKey).keycode == KEY_ESCAPE:
		_smetti_ascolto()
		return
	var codice := IMPOSTAZIONI.codice_evento(event)
	if codice == 0:
		return
	var azione := _in_ascolto
	_in_ascolto = ""
	IMPOSTAZIONI.imposta_tasto(azione, codice)
	_aggiorna_tasti()
	(_tasti[azione] as Button).grab_focus()


func _smetti_ascolto() -> void:
	_in_ascolto = ""
	_aggiorna_tasti()


func _aggiorna_tasti() -> void:
	for azione: String in _tasti:
		(_tasti[azione] as Button).text = IMPOSTAZIONI.nome_tasto(azione)


func _nome(testo: String) -> Label:
	var l := Label.new()
	l.text = testo
	l.custom_minimum_size.x = 210
	l.add_theme_color_override("font_color", UI.AVORIO_TENUE)
	return l


## La riga col fuoco (da tastiera, pad o mouse) si accende.
func _evidenzia(controllo: Control, nome: Label) -> void:
	controllo.mouse_entered.connect(controllo.grab_focus)
	controllo.focus_entered.connect(func() -> void: nome.add_theme_color_override("font_color", UI.AMBRA_CHIARA))
	controllo.focus_exited.connect(func() -> void: nome.add_theme_color_override("font_color", UI.AVORIO_TENUE))


func _aggiorna() -> void:
	_aggiorna_tasti()
	for chiave: String in _controlli:
		var c: Control = _controlli[chiave]
		var v: Variant = IMPOSTAZIONI.valore(chiave)
		if c is Range:
			(c as Range).set_value_no_signal(float(v))
			# il testo del valore va scritto a mano: set_value_no_signal non avvisa
			for riga: Array in RIGHE:
				if riga.size() > 7 and riga[1] == chiave:
					var formato: String = riga[7]
					(_valori[chiave] as Label).text = _testo_valore(formato, float(v))
		elif c is BaseButton:
			(c as BaseButton).set_pressed_no_signal(bool(v))


func _testo_valore(formato: String, v: float) -> String:
	if formato == "%":
		return "%d%%" % roundi(v * 100.0)
	if formato == "livelli":
		return LIVELLI[clampi(roundi(v), 0, LIVELLI.size() - 1)]
	return formato % v


func _ripristina() -> void:
	IMPOSTAZIONI.ripristina()
	_aggiorna()

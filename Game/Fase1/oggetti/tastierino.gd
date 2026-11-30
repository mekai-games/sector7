extends CanvasLayer
## Tastierino a codice in sovrimpressione: quattro cifre dai tasti numerici, Backspace cancella,
## Esc chiude. Mentre è aperto il giocatore è fermo (livello.attivo falso) e la pausa è spenta.
##
##   var t := TASTIERINO.apri(livello, "0317")
##   var giusto: bool = await t.chiuso

signal chiuso(giusto: bool)

const UI := preload("res://Game/UI/interfaccia.gd")
const FONT := preload("res://Game/UI/font/BarlowCondensed-Medium.ttf")
const FONT_CIFRE := preload("res://Game/UI/font/CourierPrime-Bold.ttf")
const TESTI := preload("res://Game/Fase1/testi.gd")

var livello: Node
var codice := ""
var _scritto := ""
var _cifre: Label
var _finito := false


static func apri(liv: Node, codice_giusto: String) -> CanvasLayer:
	var t: CanvasLayer = load("res://Game/Fase1/oggetti/tastierino.gd").new()
	t.livello = liv
	t.codice = codice_giusto
	liv.add_child(t)
	return t


func _ready() -> void:
	layer = 40
	livello.attivo = false
	if livello.pausa:
		livello.pausa.abilitata = false
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, .55)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)
	var colonna := VBoxContainer.new()
	colonna.set_anchors_preset(Control.PRESET_CENTER)
	colonna.grow_horizontal = Control.GROW_DIRECTION_BOTH
	colonna.grow_vertical = Control.GROW_DIRECTION_BOTH
	colonna.alignment = BoxContainer.ALIGNMENT_CENTER
	colonna.add_theme_constant_override("separation", 18)
	fondo.add_child(colonna)
	var titolo := Label.new()
	titolo.text = "LAB A-07  ·  ENTER ACCESS CODE"
	titolo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titolo.add_theme_font_override("font", FONT)
	titolo.add_theme_font_size_override("font_size", 28)
	titolo.add_theme_color_override("font_color", UI.AVORIO)
	colonna.add_child(titolo)
	_cifre = Label.new()
	_cifre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cifre.add_theme_font_override("font", FONT_CIFRE)
	_cifre.add_theme_font_size_override("font_size", 72)
	_cifre.add_theme_color_override("font_color", Color("#ff5a3c"))
	colonna.add_child(_cifre)
	var aiuto := Label.new()
	aiuto.text = TESTI.TASTIERINO_AIUTO
	aiuto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aiuto.add_theme_font_override("font", FONT)
	aiuto.add_theme_font_size_override("font_size", 20)
	aiuto.add_theme_color_override("font_color", UI.AVORIO_TENUE)
	colonna.add_child(aiuto)
	_mostra()


func _mostra() -> void:
	var s := ""
	for i in codice.length():
		s += (_scritto[i] if i < _scritto.length() else "_") + (" " if i < codice.length() - 1 else "")
	_cifre.text = s


func _unhandled_input(event: InputEvent) -> void:
	if _finito or not (event is InputEventKey and event.pressed and not event.echo):
		return
	get_viewport().set_input_as_handled()
	var k: int = event.keycode
	if k == KEY_ESCAPE:
		_chiudi(false)
		return
	if k == KEY_BACKSPACE and _scritto.length() > 0:
		_scritto = _scritto.substr(0, _scritto.length() - 1)
		_bip()
	var cifra := -1
	if k >= KEY_0 and k <= KEY_9:
		cifra = k - KEY_0
	elif k >= KEY_KP_0 and k <= KEY_KP_9:
		cifra = k - KEY_KP_0
	if cifra >= 0 and _scritto.length() < codice.length():
		_scritto += str(cifra)
		_bip()
	_mostra()
	if _scritto.length() == codice.length():
		_verifica()


## Per la prova automatica: scrive il codice come da tastiera.
func digita(testo: String) -> void:
	for ch in testo:
		_scritto += ch
	_mostra()
	_verifica()


func _verifica() -> void:
	_finito = true
	var giusto := _scritto == codice
	_cifre.add_theme_color_override("font_color", Color("#5dff8a") if giusto else Color("#ff2a14"))
	if livello.suoni:
		livello.suoni.suona("codice_ok" if giusto else "codice_no", null)
	await get_tree().create_timer(.7).timeout
	if not giusto:
		_scritto = ""
		_finito = false
		_cifre.add_theme_color_override("font_color", Color("#ff5a3c"))
		_mostra()
		livello.messaggio(TESTI.TASTIERINO_SBAGLIATO)
		return
	_chiudi(true)


func _bip() -> void:
	if livello.suoni:
		livello.suoni.suona("tasto", null)


func _chiudi(giusto: bool) -> void:
	_finito = true
	livello.attivo = true
	if livello.pausa:
		livello.pausa.abilitata = true
	chiuso.emit(giusto)
	queue_free()

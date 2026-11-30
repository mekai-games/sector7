extends CanvasLayer
## Il banco di fortuna: crafting veloce, senza fermare il gioco. [B] apre il pannello in basso a sinistra
## con i materiali raccolti (livello.stato["materiali"]: alcol, stracci, nastro) e le ricette; [1] / [2]
## fabbrica (qualche secondo, il mondo intanto va avanti: le creature non aspettano). [B] o [Esc] chiude.
##   MOLOTOV   alcol + straccio + la bottiglia vuota che si ha in mano (lanciabili.gd): si lancia con [G]
##   MEDKIT    alcol + straccio + nastro: un kit in più per [H]
## Alcol e stracci servono a tutte e due: si sceglie.

const UI := preload("res://Game/UI/interfaccia.gd")
const FONT := preload("res://Game/UI/font/BarlowCondensed-SemiBold.ttf")
const FONT_LEGGERO := preload("res://Game/UI/font/BarlowCondensed-Medium.ttf")
const NOMI := {"alcol": "ALCOHOL", "straccio": "RAGS", "nastro": "TAPE"}
const RICETTE := [
	{"id": "molotov", "nome": "MOLOTOV", "serve": {"alcol": 1, "straccio": 1}, "bottiglia": true, "tempo": 1.8,
			"come": "alcohol + rag + an empty bottle in hand"},
	{"id": "kit", "nome": "MEDKIT", "serve": {"alcol": 1, "straccio": 1, "nastro": 1}, "bottiglia": false, "tempo": 2.4,
			"come": "alcohol + rag + tape"},
]

var livello: Node
var aperto := false
var _radice: Control
var _materiali: Label
var _righe: Array[Label] = []
var _barra: ColorRect
var _fondo_barra: ColorRect
var _lavoro := -1
var _t := 0.0


func _ready() -> void:
	layer = 6
	_radice = Control.new()
	_radice.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_radice.offset_left = 28
	_radice.offset_top = -250
	_radice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_radice)
	var fondo := ColorRect.new()
	fondo.color = Color(0.04, 0.035, 0.03, .78)
	fondo.size = Vector2(380, 172)
	fondo.position = Vector2(0, 0)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radice.add_child(fondo)
	var filo := ColorRect.new()
	filo.color = Color(UI.AMBRA, .7)
	filo.size = Vector2(3, 172)
	_radice.add_child(filo)
	var titolo := _etichetta("IMPROVISE   [B] close", 17, Color(UI.AMBRA, .95), FONT)
	titolo.position = Vector2(16, 8)
	_radice.add_child(titolo)
	_materiali = _etichetta("", 16, Color(UI.AVORIO, .8), FONT_LEGGERO)
	_materiali.position = Vector2(16, 34)
	_radice.add_child(_materiali)
	for i in RICETTE.size():
		var r := _etichetta("", 19, UI.AVORIO, FONT)
		r.position = Vector2(16, 66 + i * 40)
		_radice.add_child(r)
		_righe.append(r)
		var come := _etichetta("      " + str(RICETTE[i].come), 14, Color(UI.AVORIO, .5), FONT_LEGGERO)
		come.position = Vector2(16, 87 + i * 40)
		_radice.add_child(come)
	_fondo_barra = ColorRect.new()
	_fondo_barra.color = Color(1, 1, 1, .12)
	_fondo_barra.position = Vector2(16, 154)
	_fondo_barra.size = Vector2(348, 5)
	_radice.add_child(_fondo_barra)
	_barra = ColorRect.new()
	_barra.color = UI.AMBRA
	_barra.position = Vector2(16, 154)
	_barra.size = Vector2(0, 5)
	_radice.add_child(_barra)
	_radice.hide()


func _etichetta(testo: String, dim: int, colore: Color, font: Font) -> Label:
	var l := Label.new()
	l.text = testo
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", dim)
	l.add_theme_color_override("font_color", colore)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, .6))
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _input(event: InputEvent) -> void:
	if livello == null or not livello.attivo:
		return
	if event.is_action_pressed("g_banco") and not event.is_echo():
		apri(not aperto)
		get_viewport().set_input_as_handled()
		return
	if not aperto:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			apri(false)
			get_viewport().set_input_as_handled()
			return
		var i := -1
		if event.physical_keycode == KEY_1:
			i = 0
		elif event.physical_keycode == KEY_2:
			i = 1
		if i >= 0:
			# Nel banco i numeri scelgono la ricetta, non l'arma.
			get_viewport().set_input_as_handled()
			fabbrica(i)


func apri(si: bool) -> void:
	aperto = si
	_radice.visible = si
	if not si and _lavoro >= 0:
		_lavoro = -1
		_barra.size.x = 0.0
	aggiorna()
	var s: Node = livello.get("suoni") if livello else null
	if s:
		s.suona("ui_clic", null, -8.0)


func materiali() -> Dictionary:
	return livello.materiali()


func bottiglia_in_mano() -> bool:
	var l: Node = livello.get("lanciabili")
	return l != null and l.mano == "bottiglia"


func si_puo(i: int) -> bool:
	var r: Dictionary = RICETTE[i]
	var m := materiali()
	for k in r.serve:
		if int(m.get(k, 0)) < int(r.serve[k]):
			return false
	if r.bottiglia and not bottiglia_in_mano():
		return false
	return true


func aggiorna() -> void:
	if _materiali == null or livello == null:
		return
	var m := materiali()
	var parti: Array[String] = []
	for k in NOMI:
		parti.append("%s %d" % [NOMI[k], int(m.get(k, 0))])
	parti.append("BOTTLE %s" % ("in hand" if bottiglia_in_mano() else "—"))
	_materiali.text = "   ".join(parti)
	for i in RICETTE.size():
		var ok := si_puo(i)
		_righe[i].text = "[%d]  %s" % [i + 1, RICETTE[i].nome]
		_righe[i].add_theme_color_override("font_color", UI.AVORIO if ok else Color(UI.AVORIO, .32))


func fabbrica(i: int) -> void:
	if _lavoro >= 0 or not si_puo(i):
		var s0: Node = livello.get("suoni")
		if s0 and _lavoro < 0:
			s0.suona("ui_indietro", null, -6.0)
		return
	_lavoro = i
	_t = 0.0
	var s: Node = livello.get("suoni")
	if s:
		s.suona("craft", null, -2.0)


func _process(dt: float) -> void:
	if _lavoro < 0:
		return
	# Si fabbrica solo da vivi e attivi, con il pannello aperto.
	if not livello.attivo or (livello.get("vita") and livello.vita.e_morto):
		_lavoro = -1
		_barra.size.x = 0.0
		return
	_t += dt
	var r: Dictionary = RICETTE[_lavoro]
	_barra.size.x = 348.0 * clampf(_t / float(r.tempo), 0.0, 1.0)
	if _t < float(r.tempo):
		return
	var fatto := _lavoro
	_lavoro = -1
	_barra.size.x = 0.0
	if not si_puo(fatto):
		aggiorna()
		return
	var m := materiali()
	for k in r.serve:
		m[k] = int(m.get(k, 0)) - int(r.serve[k])
	match r.id:
		"molotov":
			livello.lanciabili.trasforma_in_mano("molotov")
			livello.messaggio("Molotov ready.  Hold [G] to aim, release to throw.")
		"kit":
			livello.vita.aggiungi_kit(1)
			livello.messaggio("Medkit ready.  [H] to use.")
	var s: Node = livello.get("suoni")
	if s:
		s.suona("raccogli")
	aggiorna()

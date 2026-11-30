extends CanvasLayer
## HUD di gioco: epoca, inventario, azione sotto il mirino, messaggi, comandi e lente.
## API: imposta_epoca(e), aggiungi_oggetto(id, nome), rimuovi_oggetto(id), ha_oggetto(id),
## mostra_azione(testo, icona), messaggio(testo, durata), mostra_aiuto(testo), mostra_lente(attiva).
## Un oggetto nuovo nell'inventario (il «Got it» di Lucius, Game/Nucleo/versi.gd).
signal oggetto_aggiunto(id: String)
## Ogni messaggio a schermo (dopo aver usato qualcosa sceglie il verso di Lucius: chiuso, rotto).
signal messaggio_mostrato(testo: String)

const UI := preload("res://Game/UI/interfaccia.gd")
const IMPOSTAZIONI := preload("res://Game/UI/impostazioni.gd")
const ICONE := "res://Game/UI/icone/%s.svg"
## Nomi degli oggetti dell'inventario. Per un oggetto nuovo basta un'icona
## Game/UI/icone/<id>.svg e una voce qui (oppure il nome passato ad aggiungi_oggetto).
const OGGETTI := {
	"seme": "Seed sample B7",
	"badge": "Sector 7 badge",
	"chiave": "Key",
	"fusibile": "Fuse",
}
## Icona del suggerimento in base alle parole dell'azione (la prima che corrisponde).
## Parole inglesi e italiane: i testi del bunker sono ancora in italiano.
const ICONE_AZIONE := [
	["take", "mano"], ["pick up", "mano"], ["grab", "mano"], ["plant the", "foglia"],
	["recording", "nastro"], ["listen", "nastro"], ["tape", "nastro"],
	["read", "documento"], ["note", "documento"], ["log", "documento"], ["letter", "documento"],
	["force", "forza"], ["pry", "forza"], ["widen", "forza"], ["release", "forza"],
	["prendi", "mano"], ["raccogli", "mano"], ["pianta", "foglia"],
	["registrazion", "nastro"], ["ascolta", "nastro"], ["nastro", "nastro"],
	["leggi", "documento"], ["appunto", "documento"], ["registro", "documento"], ["nota", "documento"],
	["forza", "forza"], ["allarga", "forza"], ["ante", "forza"], ["sblocc", "forza"],
]
## Testo dei comandi con i tasti tra parentesi quadre.
## Emblema e nome dell'epoca in alto a sinistra, e la didascalia sotto la lente: tolti mentre si gioca
## (Fabio, 26/11). L'epoca si capisce dal mondo; i nodi restano per le prove e i filmati.
const MOSTRA_EPOCA := false
const AIUTO := "[WASD] move   [Shift] run   [Space] jump   [Tab] shift epoch   [Click] shoot   [Right mouse] aim   [R] reload   [Q] look into the other epoch   [E] use   [F] torch   [J] objectives   [Esc] pause"

## Se impostato (di solito il livello), la didascalia della lente segue da sola il tasto
## "g_lente" finché `livello.attivo` è vero. Senza livello si usa mostra_lente().
@export var livello: Node
@export var ora_localizzata := PackedStringArray()

var epoca := -1
var _azione := ""
var _oggetti := {}
var _tw_epoca: Tween
var _tw_azione: Tween
var _tw_messaggio: Tween
var _tw_nome: Tween
var _mirino_attivo := 0.0
## La riga dei comandi com'è scritta (con i tasti di base): si rifà quando il giocatore cambia un tasto.
var _aiuto := ""

@onready var emblema: Control = %Emblema
@onready var anello_prima: TextureRect = %AnelloPrima
@onready var anello_dopo: TextureRect = %AnelloDopo
@onready var barra: TextureRect = %Barra
@onready var foglia: TextureRect = %Foglia
@onready var nome_epoca: Label = %NomeEpoca
@onready var ora_epoca: Label = %OraEpoca
@onready var filo: ColorRect = %Filo
@onready var mirino: Control = %Mirino
@onready var azione: HBoxContainer = %Azione
@onready var tasto_azione: Label = %TastoAzione
@onready var casella_tasto: Control = %CasellaTasto
@onready var icona_azione: TextureRect = %IconaAzione
@onready var testo_azione: Label = %TestoAzione
@onready var testo_messaggio: Label = %Messaggio
@onready var aiuto: HFlowContainer = %Aiuto
@onready var caselle: HBoxContainer = %Caselle
@onready var nome_oggetto: Label = %NomeOggetto
@onready var lente: Label = %Lente


func _ready() -> void:
	mirino.draw.connect(_disegna_mirino)
	azione.modulate.a = 0.0
	testo_messaggio.modulate.a = 0.0
	nome_oggetto.modulate.a = 0.0
	lente.hide()
	$Radice/Epoca.visible = MOSTRA_EPOCA
	imposta_epoca(UI.DOPO, false)
	mostra_aiuto(AIUTO)
	IMPOSTAZIONI.avvisi().cambiata.connect(_tasti_cambiati)


func _exit_tree() -> void:
	if IMPOSTAZIONI.avvisi().cambiata.is_connected(_tasti_cambiati):
		IMPOSTAZIONI.avvisi().cambiata.disconnect(_tasti_cambiati)


func _tasti_cambiati(chiave: String, _v: Variant) -> void:
	if chiave == "tasti" and aiuto.visible:
		mostra_aiuto(_aiuto)


func _process(dt: float) -> void:
	var obiettivo := 1.0 if _azione != "" else 0.0
	if not is_equal_approx(_mirino_attivo, obiettivo):
		_mirino_attivo = move_toward(_mirino_attivo, obiettivo, dt * 6.0)
		mirino.queue_redraw()
	if livello and InputMap.has_action("g_lente"):
		var attivo: bool = livello.get("attivo") != false
		mostra_lente(attivo and Input.is_action_pressed("g_lente") and not get_tree().paused)
	if lente.visible:
		_posiziona_lente()


# --- Epoca ------------------------------------------------------------------------

## Cambia l'indicatore. L'emblema oscilla come un pendolo e la parte dell'epoca attiva
## (la barra per il Prima, la foglia per il Dopo) si accende.
func imposta_epoca(e: int, animato := true) -> void:
	if e == epoca:
		return
	epoca = e
	var colore := UI.colore_epoca(e)
	var spento := Color(UI.AVORIO, .3)
	var colori := {
		anello_prima: colore if e == UI.PRIMA else spento,
		anello_dopo: colore if e == UI.DOPO else spento,
		barra: Color(UI.AVORIO, .95) if e == UI.PRIMA else Color(UI.AVORIO, .3),
		foglia: UI.colore_epoca(UI.DOPO, true) if e == UI.DOPO else Color(UI.AVORIO, .3),
	}
	nome_epoca.text = UI.NOMI_EPOCA[e]
	ora_epoca.text = _ora_epoca(e)
	nome_epoca.add_theme_color_override("font_color", UI.colore_epoca(e, true))
	filo.color = Color(colore, .55)
	if _tw_epoca:
		_tw_epoca.kill()
	if not animato:
		# riporta tutto a riposo, anche se un cambio animato era a metà
		for parte: TextureRect in colori:
			parte.modulate = colori[parte]
		for l: Label in [nome_epoca, ora_epoca]:
			l.modulate.a = 1.0
			l.position.x = 62.0
		emblema.rotation = 0.0
		filo.size.x = 150
		return
	emblema.pivot_offset = Vector2(emblema.size.x * .5, 0)
	_tw_epoca = create_tween().set_parallel()
	for parte: TextureRect in colori:
		_tw_epoca.tween_property(parte, "modulate", colori[parte], .5)
	# oscillazione smorzata
	emblema.rotation = .42 if e == UI.DOPO else -.42
	_tw_epoca.tween_property(emblema, "rotation", 0.0, 1.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	for i in range(2):
		var l: Label = [nome_epoca, ora_epoca][i]
		l.modulate.a = 0.0
		l.position.x = 72.0
		_tw_epoca.tween_property(l, "modulate:a", 1.0, .45).set_delay(.08 + i * .1)
		_tw_epoca.tween_property(l, "position:x", 62.0, .55).set_delay(.08 + i * .1) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	filo.size.x = 0
	_tw_epoca.tween_property(filo, "size:x", 150.0, .7).set_delay(.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


# --- Inventario ---------------------------------------------------------------------

func aggiungi_oggetto(id: String, nome := "", icona_id := "") -> void:
	if _oggetti.has(id):
		return
	oggetto_aggiunto.emit(id)
	var casella := PanelContainer.new()
	casella.theme_type_variation = "Casella"
	casella.mouse_filter = Control.MOUSE_FILTER_IGNORE
	casella.custom_minimum_size = Vector2(48, 48)
	var icona := TextureRect.new()
	icona.texture = _icona(icona_id if icona_id != "" else _icona_oggetto(id))
	icona.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icona.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icona.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icona.custom_minimum_size = Vector2(30, 30)
	icona.modulate = UI.AVORIO
	icona.mouse_filter = Control.MOUSE_FILTER_IGNORE
	casella.add_child(icona)
	caselle.add_child(casella)
	_oggetti[id] = casella
	casella.pivot_offset = Vector2(24, 24)
	casella.scale = Vector2.ONE * .6
	casella.modulate = Color(UI.AMBRA_CHIARA, 0.0)
	var tw := create_tween().set_parallel()
	tw.tween_property(casella, "scale", Vector2.ONE, .45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(casella, "modulate", Color(1, 1, 1, 1), .9).set_trans(Tween.TRANS_SINE)
	_mostra_nome(nome if nome != "" else OGGETTI.get(id, id.capitalize()))


func rimuovi_oggetto(id: String) -> void:
	if not _oggetti.has(id):
		return
	var casella: Control = _oggetti[id]
	_oggetti.erase(id)
	var tw := create_tween().set_parallel()
	tw.tween_property(casella, "modulate:a", 0.0, .35)
	tw.tween_property(casella, "scale", Vector2.ONE * .7, .35)
	tw.chain().tween_callback(casella.queue_free)


func ha_oggetto(id: String) -> bool:
	return _oggetti.has(id)


func _mostra_nome(testo: String) -> void:
	nome_oggetto.text = testo
	if _tw_nome:
		_tw_nome.kill()
	_tw_nome = create_tween()
	_tw_nome.tween_property(nome_oggetto, "modulate:a", 1.0, .3)
	_tw_nome.tween_interval(3.2)
	_tw_nome.tween_property(nome_oggetto, "modulate:a", 0.0, .8)


## Icona di un oggetto: Game/UI/icone/<id>.svg, altrimenti dalle parole del nome
## ("Chiave del tetto" usa la chiave).
func _icona_oggetto(id: String) -> String:
	if ResourceLoader.exists(ICONE % id):
		return id
	var t := id.to_lower()
	for coppia: Array in [["chiave", "chiave"], ["fusibil", "fusibile"], ["tesserin", "badge"], ["badge", "badge"],
			["sem", "seme"], ["pianta", "documento"], ["mappa", "documento"], ["nastro", "nastro"], ["torcia", "torcia"]]:
		if coppia[0] in t:
			return coppia[1]
	return "documento"


func _icona(id: String) -> Texture2D:
	var percorso := ICONE % ("nastro" if id == "bobina" else id)
	if ResourceLoader.exists(percorso):
		return load(percorso)
	return load(ICONE % "documento")


# --- Azione sotto il mirino -----------------------------------------------------------

## Accetta il testo del livello così com'è: "[E] Prendi il campione" mostra il tasto E,
## l'icona giusta e il resto del testo. Una stringa vuota nasconde il suggerimento.
## Si può chiamare a ogni frame: si aggiorna solo quando il testo cambia.
func mostra_azione(testo: String, icona := "") -> void:
	if testo == _azione:
		return
	_azione = testo
	if _tw_azione:
		_tw_azione.kill()
	_tw_azione = create_tween()
	if testo == "":
		_tw_azione.tween_property(azione, "modulate:a", 0.0, .15)
		return
	var tasto := ""
	var resto := IMPOSTAZIONI.testo_tasti(testo.strip_edges())
	if resto.begins_with("["):
		var fine := resto.find("]")
		if fine > 0:
			tasto = resto.substr(1, fine - 1)
			resto = resto.substr(fine + 1).strip_edges()
	casella_tasto.visible = tasto != ""
	tasto_azione.text = tasto.to_upper()
	testo_azione.text = resto
	icona_azione.texture = _icona(icona if icona != "" else _icona_per(resto))
	azione.modulate.a = minf(azione.modulate.a, .3)
	_tw_azione.tween_property(azione, "modulate:a", 1.0, .18)


func _icona_per(testo: String) -> String:
	var t := testo.to_lower()
	for coppia: Array in ICONE_AZIONE:
		if coppia[0] in t:
			return coppia[1]
	return "usa"


func _disegna_mirino() -> void:
	var c := mirino.size * .5
	var a := _mirino_attivo
	mirino.draw_circle(c, 2.1, Color(UI.AVORIO, .85))
	if a > 0.01:
		mirino.draw_arc(c, lerpf(14.0, 9.0, a), 0.0, TAU, 40, Color(UI.AVORIO, .55 * a), 1.4, true)


# --- Messaggi e comandi ---------------------------------------------------------------

func messaggio(testo: String, durata := 3.5) -> void:
	messaggio_mostrato.emit(testo)
	if _tw_messaggio:
		_tw_messaggio.kill()
	_tw_messaggio = create_tween()
	if testo == "":
		_tw_messaggio.tween_property(testo_messaggio, "modulate:a", 0.0, .3)
		return
	testo_messaggio.text = IMPOSTAZIONI.testo_tasti(testo)
	testo_messaggio.modulate.a = minf(testo_messaggio.modulate.a, .2)
	_tw_messaggio.tween_property(testo_messaggio, "modulate:a", 1.0, .3)
	_tw_messaggio.tween_interval(durata)
	_tw_messaggio.tween_property(testo_messaggio, "modulate:a", 0.0, .7)


## Riga dei comandi. I tasti vanno tra parentesi quadre: "[Tab] cambia epoca   [E] usa".
## "[Click]" e "[Right mouse]" (o "[Clic]" e "[Tasto destro]") diventano l'icona del mouse. Testo vuoto: nasconde la riga.
func mostra_aiuto(testo: String) -> void:
	_aiuto = testo
	testo = IMPOSTAZIONI.testo_tasti(testo)
	for figlio in aiuto.get_children():
		figlio.queue_free()
	aiuto.visible = testo != ""
	var re := RegEx.create_from_string("\\[([^\\]]+)\\]")
	var i := 0
	for m in re.search_all(testo):
		_testo_aiuto(testo.substr(i, m.get_start() - i))
		aiuto.add_child(_tasto(m.get_string(1)))
		i = m.get_end()
	_testo_aiuto(testo.substr(i))


func _testo_aiuto(parte: String) -> void:
	parte = parte.strip_edges()
	if parte == "":
		return
	var l := Label.new()
	l.text = parte
	l.theme_type_variation = "Didascalia"
	l.add_theme_color_override("font_color", Color(UI.AVORIO, .82))
	_alone(l)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# spazio dopo la descrizione, prima del tasto successivo
	var margine := MarginContainer.new()
	margine.add_theme_constant_override("margin_right", 14)
	margine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margine.add_child(l)
	aiuto.add_child(margine)


## Cappuccio di un tasto (o icona del mouse), riusabile anche fuori dall'HUD.
static func _tasto(nome: String) -> Control:
	var minuscolo := nome.to_lower()
	if minuscolo in ["clic", "click", "left mouse", "mouse sinistro", "tasto sinistro",
			"right mouse", "right click", "tasto destro", "mouse destro"]:
		var icona := TextureRect.new()
		var destro := "destro" in minuscolo or "right" in minuscolo
		icona.texture = load(ICONE % ("mouse_destro" if destro else "mouse_sinistro"))
		icona.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icona.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icona.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		icona.custom_minimum_size = Vector2(22, 22)
		icona.modulate = UI.AVORIO
		icona.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icona.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		return icona
	var casella := PanelContainer.new()
	casella.theme_type_variation = "Tasto"
	casella.mouse_filter = Control.MOUSE_FILTER_IGNORE
	casella.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := Label.new()
	l.text = nome.to_upper()
	l.theme_type_variation = "EtichettaTasto"
	_alone(l)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = 12
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	casella.add_child(l)
	return casella


## Alone scuro attorno al testo: resta leggibile anche sul cielo chiaro del Prima.
static func _alone(l: Label) -> void:
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, .6))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.add_theme_constant_override("shadow_outline_size", 6)


# --- Lente --------------------------------------------------------------------------

## Mentre il giocatore tiene premuto Q: sotto il cerchio della lente compare l'epoca che si vede.
func mostra_lente(attiva: bool) -> void:
	attiva = attiva and MOSTRA_EPOCA
	if attiva == lente.visible:
		return
	lente.visible = attiva
	if not attiva:
		return
	var altra := 1 - maxi(epoca, 0)
	lente.text = "%s  ·  %s" % [UI.NOMI_EPOCA[altra], _ora_epoca(altra)]
	lente.add_theme_color_override("font_color", UI.colore_epoca(altra, true))
	_posiziona_lente()
	lente.modulate.a = 0.0
	create_tween().tween_property(lente, "modulate:a", 1.0, .2)


func _posiziona_lente() -> void:
	# stesso calcolo di giocatore.gd: lato della lente = 56% dell'altezza dello schermo
	var schermo := lente.get_viewport_rect().size
	var lato := schermo.y * .56
	lente.size = Vector2(lato * 1.4, 22)
	lente.position = Vector2((schermo.x - lente.size.x) * .5, (schermo.y + lato) * .5 + 12)


func _ora_epoca(e: int) -> String:
	return ora_localizzata[e] if e < ora_localizzata.size() else UI.ORE_EPOCA[e]

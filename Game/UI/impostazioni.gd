extends RefCounted
## Impostazioni di gioco con accesso globale, senza autoload.
## Uso: `const IMPOSTAZIONI := preload("res://Game/UI/impostazioni.gd")`
##   IMPOSTAZIONI.carica()                         # una volta all'avvio (idempotente)
##   IMPOSTAZIONI.sensibilita_mouse()              # radianti per pixel, al posto di MOUSE
##   IMPOSTAZIONI.fov()                            # gradi
##   IMPOSTAZIONI.avvisi().cambiata.connect(f)     # f(chiave: String, valore: Variant)
##   IMPOSTAZIONI.registra_tasti()                 # azioni g_* con i tasti scelti (o quelli di base)
##   IMPOSTAZIONI.imposta_tasto(azione, evento)    # nuovo tasto (scambia con chi lo aveva)
##   IMPOSTAZIONI.testo_tasti("[E] Open")          # i tasti tra parentesi quadre come li ha scelti il giocatore
## Salva in user://impostazioni.cfg (sezione "tasti" per i comandi). I bus "Musica", "Effetti" e "Ambiente" vengono creati
## al volo se il progetto non li ha.

const FILE := "user://impostazioni.cfg"
const SEZIONE := "impostazioni"
## Sensibilità di partenza del giocatore (giocatore.gd: MOUSE).
const MOUSE_BASE := 0.0023
const PREDEFINITE := {
	"sensibilita": 1.0,
	"fov": 72.0,
	"volume_generale": 0.9,
	"volume_musica": 0.8,
	"volume_effetti": 0.9,
	"volume_ambiente": 0.85,
	"schermo_intero": false,
	# Luminosità: curva gamma a tutto schermo sotto l'HUD (Game/Nucleo/resa/qualita.gd). 1 = com'è.
	"luminosita": 1.0,
	# Grafica (applicata dai livelli: Game/Nucleo/resa/qualita.gd).
	"qualita_ombre": 3.0,
	"scala_3d": 1.0,
	"luce_globale": true,
	"nebbia_volumetrica": true,
	"effetti_schermo": true,
}
## Chiavi della grafica: le applica il livello in corso, non questo file.
const GRAFICA := ["qualita_ombre", "scala_3d", "luce_globale", "nebbia_volumetrica", "effetti_schermo", "luminosita"]
const LIMITI := {
	"sensibilita": Vector2(0.3, 2.5),
	"fov": Vector2(60.0, 100.0),
	"volume_generale": Vector2(0.0, 1.0),
	"volume_musica": Vector2(0.0, 1.0),
	"volume_effetti": Vector2(0.0, 1.0),
	"volume_ambiente": Vector2(0.0, 1.0),
	"qualita_ombre": Vector2(0.0, 3.0),
	"scala_3d": Vector2(0.5, 1.0),
	"luminosita": Vector2(0.6, 1.8),
}
const BUS := {
	"volume_generale": "Master",
	"volume_musica": "Musica",
	"volume_effetti": "Effetti",
	"volume_ambiente": "Ambiente",
}


## I comandi del gioco: [azione, nome nel menu, tasto di base]. Il tasto è un `Key` (fisico) oppure,
## col segno meno, un tasto del mouse (-MOUSE_BUTTON_LEFT).
const COMANDI := [
	["g_avanti", "Move forward", KEY_W],
	["g_indietro", "Move back", KEY_S],
	["g_sinistra", "Move left", KEY_A],
	["g_destra", "Move right", KEY_D],
	["g_corri", "Run", KEY_SHIFT],
	["g_salto", "Jump", KEY_SPACE],
	["g_accovaccia", "Crouch (hold)", KEY_CTRL],
	["g_accovaccia_fisso", "Crouch (toggle)", KEY_C],
	["g_usa", "Use / interact", KEY_E],
	["g_torcia", "Flashlight", KEY_F],
	["g_spara", "Shoot", -MOUSE_BUTTON_LEFT],
	["g_mira", "Aim", -MOUSE_BUTTON_RIGHT],
	["g_ricarica", "Reload", KEY_R],
	["g_colpo", "Melee strike", KEY_V],
	["g_lancia", "Throw", KEY_G],
	["g_arma_1", "Pistol", KEY_1],
	["g_arma_2", "Shotgun", KEY_2],
	["g_cambia_arma", "Switch weapon", KEY_X],
	["g_ispeziona", "Inspect weapon", KEY_I],
	["g_cura", "Heal", KEY_H],
	["g_cambia", "Shift epoch", KEY_TAB],
	["g_lente", "Look into the other epoch", KEY_Q],
	["g_banco", "Workbench", KEY_B],
	["g_obiettivi", "Objectives", KEY_J],
]
const SEZIONE_TASTI := "tasti"


## Notifica i cambi: una sola istanza condivisa.
class Avvisi extends RefCounted:
	signal cambiata(chiave: String, valore: Variant)


static var _valori := {}
static var _caricate := false
static var _avvisi: Avvisi
## azione -> tasto scelto dal giocatore (stesso formato di COMANDI: Key o -MouseButton).
static var _tasti := {}


static func avvisi() -> Avvisi:
	if _avvisi == null:
		_avvisi = Avvisi.new()
	return _avvisi


## Legge il file (una volta sola), crea i bus mancanti e applica audio e finestra.
static func carica() -> void:
	if _caricate:
		return
	_caricate = true
	_valori = PREDEFINITE.duplicate()
	# Nel browser (Compatibility, un solo thread) si parte leggeri: ombre solo del sole e 3D più piccolo.
	if OS.has_feature("web"):
		_valori["qualita_ombre"] = 1.0
		_valori["scala_3d"] = 0.75
	var cfg := ConfigFile.new()
	if cfg.load(FILE) == OK:
		for chiave: String in PREDEFINITE:
			if cfg.has_section_key(SEZIONE, chiave):
				_valori[chiave] = _valida(chiave, cfg.get_value(SEZIONE, chiave))
		if cfg.has_section(SEZIONE_TASTI):
			for azione: String in cfg.get_section_keys(SEZIONE_TASTI):
				_tasti[azione] = int(cfg.get_value(SEZIONE_TASTI, azione))
	assicura_bus()
	for chiave: String in _valori:
		_applica(chiave)
	registra_tasti()


static func valore(chiave: String) -> Variant:
	carica()
	return _valori.get(chiave, PREDEFINITE.get(chiave))


## Cambia un valore, lo applica e avvisa. Con `salva_subito` scrive anche il file
## (i cursori lo fanno solo a fine trascinamento).
static func imposta(chiave: String, v: Variant, salva_subito := false) -> void:
	carica()
	if not PREDEFINITE.has(chiave):
		push_warning("Impostazione sconosciuta: " + chiave)
		return
	v = _valida(chiave, v)
	if _valori.get(chiave) == v:
		if salva_subito:
			salva()
		return
	_valori[chiave] = v
	_applica(chiave)
	avvisi().cambiata.emit(chiave, v)
	if salva_subito:
		salva()


static func salva() -> void:
	var cfg := ConfigFile.new()
	for chiave: String in _valori:
		cfg.set_value(SEZIONE, chiave, _valori[chiave])
	for azione: String in _tasti:
		cfg.set_value(SEZIONE_TASTI, azione, _tasti[azione])
	cfg.save(FILE)


static func ripristina() -> void:
	carica()
	for chiave: String in PREDEFINITE:
		imposta(chiave, PREDEFINITE[chiave])
	_tasti.clear()
	registra_tasti()
	avvisi().cambiata.emit("tasti", null)
	salva()


## Radianti di rotazione per pixel di movimento del mouse.
static func sensibilita_mouse() -> float:
	return MOUSE_BASE * float(valore("sensibilita"))


static func fov() -> float:
	return float(valore("fov"))


## Comodità per il giocatore: applica il FOV e lo tiene aggiornato finché la camera esiste.
static func segui_camera(cam: Camera3D) -> void:
	cam.fov = fov()
	var aggiorna := func(chiave: String, v: Variant) -> void:
		if chiave == "fov" and is_instance_valid(cam):
			cam.fov = float(v)
	avvisi().cambiata.connect(aggiorna)
	cam.tree_exiting.connect(func() -> void:
		if avvisi().cambiata.is_connected(aggiorna):
			avvisi().cambiata.disconnect(aggiorna))


## Manda sul bus indicato ("Musica", "Effetti", "Ambiente") tutti i lettori audio sotto `radice`.
static func assegna_bus(radice: Node, bus: String) -> void:
	assicura_bus()
	var lettori := radice.find_children("*", "AudioStreamPlayer", true, false)
	lettori += radice.find_children("*", "AudioStreamPlayer2D", true, false)
	lettori += radice.find_children("*", "AudioStreamPlayer3D", true, false)
	if radice is AudioStreamPlayer or radice is AudioStreamPlayer2D or radice is AudioStreamPlayer3D:
		lettori.append(radice)
	for l in lettori:
		l.set("bus", bus)


## Crea i bus di mixaggio che mancano, tutti instradati su Master.
static func assicura_bus() -> void:
	for nome: String in ["Musica", "Effetti", "Ambiente"]:
		if AudioServer.get_bus_index(nome) >= 0:
			continue
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, nome)
		AudioServer.set_bus_send(i, "Master")


static func _valida(chiave: String, v: Variant) -> Variant:
	var base: Variant = PREDEFINITE[chiave]
	if base is bool:
		return bool(v)
	var f := float(v)
	if LIMITI.has(chiave):
		var l: Vector2 = LIMITI[chiave]
		f = clampf(f, l.x, l.y)
	if chiave == "qualita_ombre":
		f = roundf(f)
	return f


static func _applica(chiave: String) -> void:
	var v: Variant = _valori[chiave]
	if BUS.has(chiave):
		var i := AudioServer.get_bus_index(BUS[chiave])
		if i >= 0:
			var lineare := float(v)
			AudioServer.set_bus_mute(i, lineare <= 0.001)
			AudioServer.set_bus_volume_db(i, linear_to_db(maxf(lineare, 0.0001)))
	elif chiave == "schermo_intero":
		if DisplayServer.get_name() == "headless":
			return
		var modo := DisplayServer.window_get_mode()
		var intero := modo == DisplayServer.WINDOW_MODE_FULLSCREEN or modo == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
		if bool(v) and not intero:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif not bool(v) and intero:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


# --- Comandi -------------------------------------------------------------------------------

## Crea le azioni che mancano e mette a ognuna il tasto scelto (o quello di base). Idempotente.
static func registra_tasti() -> void:
	for c: Array in COMANDI:
		var azione: String = c[0]
		if not InputMap.has_action(azione):
			InputMap.add_action(azione)
		InputMap.action_erase_events(azione)
		InputMap.action_add_event(azione, _evento(_tasti.get(azione, c[2])))


static func _evento(codice: int) -> InputEvent:
	if codice < 0:
		var m := InputEventMouseButton.new()
		m.button_index = -codice as MouseButton
		m.pressed = true
		return m
	var k := InputEventKey.new()
	k.physical_keycode = codice as Key
	return k


## Il codice (formato COMANDI) di un evento, o 0 se non va bene come tasto di un comando.
static func codice_evento(ev: InputEvent) -> int:
	if ev is InputEventKey:
		var k := ev as InputEventKey
		var fisico := k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
		if fisico in [KEY_NONE, KEY_ESCAPE]:
			return 0
		return fisico
	if ev is InputEventMouseButton:
		var b := (ev as InputEventMouseButton).button_index
		if b in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
			return 0
		return -b
	return 0


static func codice_tasto(azione: String) -> int:
	carica()
	for c: Array in COMANDI:
		if c[0] == azione:
			return _tasti.get(azione, c[2])
	return 0


## Un tasto nuovo per `azione`: se un altro comando lo usava, prende il vecchio tasto di questa.
static func imposta_tasto(azione: String, codice: int) -> void:
	carica()
	if codice == 0:
		return
	var vecchio := codice_tasto(azione)
	if vecchio == codice:
		return
	for c: Array in COMANDI:
		if c[0] != azione and codice_tasto(c[0]) == codice:
			_tasti[c[0]] = vecchio
	_tasti[azione] = codice
	registra_tasti()
	avvisi().cambiata.emit("tasti", azione)
	salva()


## Come si chiama un tasto a schermo: "E", "Space", "Click", "Right mouse". Con `locale` il nome segue la
## tastiera del giocatore (sulla AZERTY il tasto fisico Q si chiama A).
static func nome_codice(codice: int, locale := true) -> String:
	if codice < 0:
		match -codice:
			MOUSE_BUTTON_LEFT: return "Click"
			MOUSE_BUTTON_RIGHT: return "Right mouse"
			MOUSE_BUTTON_MIDDLE: return "Middle mouse"
			MOUSE_BUTTON_XBUTTON1: return "Mouse 4"
			MOUSE_BUTTON_XBUTTON2: return "Mouse 5"
		return "Mouse %d" % -codice
	var tasto := codice as Key
	if locale and DisplayServer.get_name() != "headless":
		var sulla_tastiera := DisplayServer.keyboard_get_keycode_from_physical(tasto)
		if sulla_tastiera != KEY_NONE:
			tasto = sulla_tastiera
	var nome := OS.get_keycode_string(tasto)
	match nome:
		"Control": return "Ctrl"
		"Escape": return "Esc"
	return nome


static func nome_tasto(azione: String) -> String:
	return nome_codice(codice_tasto(azione))


## Nei testi i tasti stanno tra parentesi quadre con il nome di base ("[E] Take", "[WASD] move"):
## qui diventano quelli che il giocatore ha davvero (cambiati nel menu, o un'altra tastiera).
static func testo_tasti(testo: String) -> String:
	if not "[" in testo:
		return testo
	carica()
	if "[WASD]" in testo:
		var nomi: Array[String] = []
		for a in ["g_avanti", "g_sinistra", "g_indietro", "g_destra"]:
			nomi.append(nome_tasto(a))
		var corti := nomi.all(func(n: String) -> bool: return n.length() == 1)
		testo = testo.replace("[WASD]", "[" + ("".join(nomi) if corti else "/".join(nomi)) + "]")
	# In due passate: con i tasti scambiati (E <-> F) la seconda sostituzione non disfa la prima.
	var nuovi := {}
	for i in COMANDI.size():
		var c: Array = COMANDI[i]
		var base := "[" + nome_codice(c[2], false) + "]"
		if not base in testo:
			continue
		var ora := "[" + nome_tasto(c[0]) + "]"
		if ora != base:
			var segno := "\u0001%d\u0002" % i
			testo = testo.replace(base, segno)
			nuovi[segno] = ora
	for segno: String in nuovi:
		testo = testo.replace(segno, nuovi[segno])
	return testo

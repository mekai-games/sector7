extends Node
## Gestore dei suoni di Shift Jam: effetti, passi, ambientazioni delle due epoche, musica.
##
## Uso minimo (nel livello, dopo aver creato il giocatore):
##     suoni = preload("res://Game/Audio/suoni.gd").new()
##     add_child(suoni)
##     suoni.collega(self, giocatore)
##
## Con `collega` il gestore fa da solo: passi in base alla velocità e alla superficie,
## atterraggi, suono del cambio d'epoca (legge `giocatore.in_cambio`), dissolvenza delle
## ambientazioni quando cambia `livello.epoca`, silenzio della strada dentro il bunker,
## ronzio della lente finché è premuto `g_lente`. Restano da chiamare a mano solo gli eventi
## di gioco: sparo(), a_vuoto(), ricarica(), suona("raccogli"), suona("documento_apri"),
## musica(), finale(). Il nodo entra nel gruppo "suoni":
##     get_tree().get_first_node_in_group("suoni")
##
## Bus: "Musica", "Effetti", "Ambiente" (creati qui se mancano). Per un menu delle opzioni:
## imposta_volume("Musica", 0.8) e volume("Musica"), valori lineari da 0 a 1.

const PRIMA := 0
const DOPO := 1
const BASE := "res://Game/Audio/"
const BUS := ["Musica", "Effetti", "Ambiente"]
const DISSOLVENZA_EPOCA := 0.6
const CELLA := 4.0

## Catalogo degli effetti: cartella, numero di varianti, bus, variazione d'altezza (±),
## variazione di volume in dB (±), volume di base in dB, unit_size per il 3D.
const CATALOGO := {
	"sparo": {"dir": "Armi", "n": 4, "bus": "Effetti", "tono": .03, "vol": .8},
	"sparo_interno": {"dir": "Armi", "n": 4, "bus": "Effetti", "tono": .03, "vol": .8},
	"pompa_sparo": {"dir": "Armi", "n": 3, "bus": "Effetti", "tono": .03, "vol": .8},
	"pompa_carrello": {"dir": "Armi", "n": 2, "bus": "Effetti", "tono": .03},
	"pompa_cartuccia": {"dir": "Armi", "n": 2, "bus": "Effetti", "tono": .05},
	"vuoto": {"dir": "Armi", "n": 3, "bus": "Effetti", "tono": .04},
	"carrello": {"dir": "Armi", "n": 3, "bus": "Effetti", "tono": .03},
	"carrello_rilascio": {"dir": "Armi", "n": 1, "bus": "Effetti", "tono": .04},
	"caricatore_fuori": {"dir": "Armi", "n": 2, "bus": "Effetti", "tono": .03},
	"caricatore_dentro": {"dir": "Armi", "n": 2, "bus": "Effetti", "tono": .03},
	"bossolo": {"dir": "Armi", "n": 4, "bus": "Effetti", "tono": .08, "vol": 2.0, "unit": 1.6},
	"bossolo_acqua": {"dir": "Armi", "n": 2, "bus": "Effetti", "tono": .08, "vol": 2.0, "unit": 1.6},
	"cambio_prima": {"dir": "Epoca", "n": 0, "bus": "Effetti"},
	"cambio_dopo": {"dir": "Epoca", "n": 0, "bus": "Effetti"},
	"lente_apri": {"dir": "Epoca", "n": 0, "bus": "Effetti", "tono": .01},
	"lente_chiudi": {"dir": "Epoca", "n": 0, "bus": "Effetti", "tono": .01},
	"ui_sopra": {"dir": "Interfaccia", "n": 2, "bus": "Effetti", "tono": .03},
	"ui_clic": {"dir": "Interfaccia", "n": 2, "bus": "Effetti", "tono": .02},
	"ui_indietro": {"dir": "Interfaccia", "n": 2, "bus": "Effetti", "tono": .02},
	"documento_apri": {"dir": "Interfaccia", "n": 2, "bus": "Effetti", "tono": .04},
	"documento_chiudi": {"dir": "Interfaccia", "n": 2, "bus": "Effetti", "tono": .04},
	"raccogli": {"dir": "Interfaccia", "n": 2, "bus": "Effetti", "tono": .03},
	# Fase 1: creature e carne da registrazioni CC0 rielaborate (Game/Fase1/strumenti/elabora_suoni_mostri.py);
	# porte e tuoni sintetici (genera_suoni.py).
	"mostro_urlo": {"dir": "Mostri", "n": 3, "bus": "Effetti", "tono": .08, "vol": 1.5, "unit": 9.0},
	"mostro_ringhio": {"dir": "Mostri", "n": 3, "bus": "Effetti", "tono": .1, "vol": 2.0, "unit": 5.0},
	"mostro_attacco": {"dir": "Mostri", "n": 2, "bus": "Effetti", "tono": .1, "unit": 5.0},
	"mostro_ferito": {"dir": "Mostri", "n": 3, "bus": "Effetti", "tono": .1, "unit": 6.0},
	"mostro_morte": {"dir": "Mostri", "n": 2, "bus": "Effetti", "tono": .06, "unit": 7.0},
	"mostro_colpo": {"dir": "Mostri", "n": 2, "bus": "Effetti", "tono": .08, "unit": 4.0},
	"mostro_scricchiolio": {"dir": "Mostri", "n": 4, "bus": "Effetti", "tono": .12, "vol": 2.0, "unit": 3.5},
	"mostro_artigli": {"dir": "Mostri", "n": 3, "bus": "Effetti", "tono": .1, "vol": 2.0, "unit": 3.0},
	"carne_colpo": {"dir": "Mostri", "n": 3, "bus": "Effetti", "tono": .1, "unit": 4.0},
	"carne_strappo": {"dir": "Mostri", "n": 2, "bus": "Effetti", "tono": .08, "unit": 5.0},
	"carne_caduta": {"dir": "Mostri", "n": 3, "bus": "Effetti", "tono": .15, "vol": 2.0, "unit": 2.5},
	"porta_sbatti": {"dir": "Porte", "n": 0, "bus": "Effetti", "tono": .03, "unit": 8.0},
	"porta_urto": {"dir": "Porte", "n": 3, "bus": "Effetti", "tono": .06, "vol": 1.5, "unit": 8.0},
	"porta_chiudi": {"dir": "Porte", "n": 0, "bus": "Effetti", "tono": .05, "unit": 4.0},
	"porta_apri": {"dir": "Porte", "n": 0, "bus": "Effetti", "tono": .08, "unit": 3.0},
	"porta_maniglia": {"dir": "Porte", "n": 0, "bus": "Effetti", "tono": .08, "unit": 3.0},
	"legno_strappo": {"dir": "Porte", "n": 3, "bus": "Effetti", "tono": .08, "unit": 4.0},
	"tuono": {"dir": "Ambienti", "n": 3, "bus": "Ambiente", "tono": .1, "vol": 2.0},
	"scintilla": {"dir": "Ambienti", "n": 3, "bus": "Effetti", "tono": .1, "vol": 2.0, "unit": 3.0},
	"goccia": {"dir": "Ambienti", "n": 3, "bus": "Effetti", "tono": .15, "vol": 3.0, "unit": 1.5},
	"calcinacci": {"dir": "Ambienti", "n": 2, "bus": "Effetti", "tono": .08, "vol": 2.0, "unit": 4.0},
	"graffi": {"dir": "Ambienti", "n": 3, "bus": "Effetti", "tono": .1, "vol": 2.0, "unit": 4.0},
	"battito": {"dir": "Ambienti", "n": 0, "bus": "Effetti", "tono": .02},
	"respiro": {"dir": "Ambienti", "n": 2, "bus": "Effetti", "tono": .06, "vol": 1.5},
	# Colpo degli agguati (Game/Fase1/strumenti/genera_spavento.py): non posizionale, addosso al giocatore.
	"spavento": {"dir": "Ambienti", "n": 3, "bus": "Effetti", "tono": .03, "vol": 1.0},
	# Il fucile a pompa M07, il banco di fortuna e la molotov (Game/Fase1/strumenti/genera_fucile_crafting.py).
	"fucile_sparo": {"dir": "Armi", "n": 3, "bus": "Effetti", "tono": .03, "vol": 1.0},
	"fucile_pompa": {"dir": "Armi", "n": 0, "bus": "Effetti", "tono": .03, "vol": .8},
	"fucile_cartuccia": {"dir": "Armi", "n": 0, "bus": "Effetti", "tono": .05, "vol": .7},
	"fucile_vuoto": {"dir": "Armi", "n": 0, "bus": "Effetti", "tono": .04, "vol": .6},
	"craft": {"dir": "Ambienti", "n": 2, "bus": "Effetti", "tono": .04, "vol": .7},
	"molotov": {"dir": "Ambienti", "n": 0, "bus": "Effetti", "tono": .04, "vol": 1.0, "unit": 8.0},
	# Il camion del convoglio (Game/Fase1/strumenti/genera_camion.py; il motore è un ciclo a parte, camion.gd).
	"camion_freno": {"dir": "Ambienti", "n": 0, "bus": "Effetti", "tono": .02},
	"camion_buca": {"dir": "Ambienti", "n": 0, "bus": "Effetti", "tono": .06, "vol": 1.0},
	"serranda": {"dir": "Ambienti", "n": 0, "bus": "Effetti", "tono": .03, "unit": 4.0},
	"leva": {"dir": "Ambienti", "n": 0, "bus": "Effetti", "tono": .02, "unit": 5.0},
	# Il generatore della sala quadri al 29H (suono sintetizzato).
	"generatore_avvio": {"dir": "Ambienti", "n": 0, "bus": "Effetti", "tono": .01, "unit": 5.0},
	"telefono": {"dir": "Ambienti", "n": 0, "bus": "Effetti", "tono": .02, "unit": 9.0},
	"tasto": {"dir": "Interfaccia", "n": 0, "bus": "Effetti", "tono": .02},
	"codice_ok": {"dir": "Interfaccia", "n": 0, "bus": "Effetti"},
	"codice_no": {"dir": "Interfaccia", "n": 0, "bus": "Effetti"},
	"ascensore_motore": {"dir": "Ascensore", "n": 0, "bus": "Effetti", "tono": .02, "unit": 6.0},
	"ascensore_porte": {"dir": "Ascensore", "n": 0, "bus": "Effetti", "tono": .04, "unit": 5.0},
	"ascensore_scossa": {"dir": "Ascensore", "n": 0, "bus": "Effetti", "tono": .03, "unit": 8.0},
	"ascensore_arrivo": {"dir": "Ascensore", "n": 0, "bus": "Effetti", "tono": .01, "unit": 5.0},
	# Oggetti da lanciare e corpo a corpo (Game/Nucleo/lanciabili.gd, giocatore.colpisci).
	"bottiglia_rotta": {"dir": "Oggetti", "n": 3, "bus": "Effetti", "tono": .06, "vol": 1.5, "unit": 9.0},
	"mattone_urto": {"dir": "Oggetti", "n": 3, "bus": "Effetti", "tono": .08, "vol": 1.5, "unit": 6.0},
	"lancio": {"dir": "Oggetti", "n": 2, "bus": "Effetti", "tono": .08, "vol": 1.5},
	"mischia_aria": {"dir": "Oggetti", "n": 2, "bus": "Effetti", "tono": .1, "vol": 1.5},
	"calcio_colpo": {"dir": "Oggetti", "n": 3, "bus": "Effetti", "tono": .08, "vol": 1.0, "unit": 4.0},
	"calcio_muro": {"dir": "Oggetti", "n": 2, "bus": "Effetti", "tono": .08, "vol": 1.5, "unit": 3.0},
}

## Superfici dei passi (6 varianti ciascuna) e sinonimi accettati da passo().
const SUPERFICI := ["cemento", "erba", "legno", "metallo", "acqua", "detriti", "moquette"]
const SINONIMI := {
	"asfalto": "cemento", "pietra": "cemento", "piastrelle": "cemento", "vernice": "cemento",
	"marmo": "cemento", "graniglia": "cemento", "linoleum": "cemento",
	"vegetazione": "erba", "terra": "erba", "muschio": "erba", "foglie": "erba",
	"corteccia": "legno", "radici": "legno", "tavole": "legno", "parquet": "legno",
	"ferro": "metallo", "grata": "metallo", "lamiera": "metallo",
	"pozzanghera": "acqua", "allagato": "acqua", "macerie": "detriti", "tappeto": "moquette",
}
## Parole chiave per riconoscere la superficie da nomi di nodi, materiali e texture (in ordine di priorità).
const PAROLE := [
	["acqua", ["water", "acqua", "puddle", "pozza"]],
	["moquette", ["moquette", "carpet", "rug", "tappeto"]],
	["metallo", ["metal", "steel", "iron", "grate", "grata", "vehicle", "sedan", "taxi", "bus_", "citybus",
			"patrol", "ambulance", "_car", "car_", "bulkhead", "hatch", "jerrycan", "hydrant", "trash", "container",
			"locker", "rail", "barrier_metal", "gate", "ruggine", "rust", "tank", "transformer", "watchtower",
			"toolbox", "barrel", "generator", "scaffold", "shoppingcart", "gondola", "dumpster", "bollard", "kiosk"]],
	["legno", ["wood", "legno", "plank", "crate", "pallet", "bark", "corteccia", "root", "radic", "banyan",
			"parquet", "bench", "panchina"]],
	["erba", ["grass", "erba", "moss", "fern", "ivy", "vegetation", "leaf", "terra", "soil", "dirt", "nettle",
			"sandbag", "sacchi", "tent"]],
	["detriti", ["overgrown", "broken", "rubble", "ruined", "debris", "macerie", "_dopo", "collapsed", "damaged"]],
	["cemento", ["asphalt", "asfalto", "street", "road", "concrete", "cement", "stone", "pietra", "tile",
			"piastrelle", "graniglia", "marmo", "linoleum", "floor", "kerb"]],
]
## Texture con nome cifrato (mappe condivise di Overgrown) usate dai moduli: nome leggibile.
const TEXTURE_NOTE := {"9bd00c0d82ada32d7a64": "parquet_dopo"}
const DATI_QUARTIERE := "res://Game/Mappa/quartiere/dati.gd"
## Zone della pianta del Quartiere: superficie [PRIMA, DOPO] ("" = decide il collider).
const ZONE := {
	"strada": ["cemento", "detriti"], "vicolo": ["cemento", "detriti"], "banchina": ["cemento", "detriti"],
	"sottopasso": ["cemento", "detriti"], "militare": ["cemento", "detriti"], "cortile": ["cemento", "erba"],
	"crollo": ["detriti", "detriti"], "breccia": ["detriti", "detriti"],
	"fosso": ["", "acqua"], "acqua": ["acqua", "acqua"],
}
## Brani: file, loop.
const BRANI := {
	"titolo": ["Musica/titolo.ogg", true],
	"ripara": ["Musica/finale_ripara.ogg", false],
	"lascia_crescere": ["Musica/finale_lascia_crescere.ogg", false],
}

## Passi automatici dal movimento del giocatore collegato.
@export var passi_automatici := true
## Silenzia la strada quando il giocatore entra nella zona del bunker (stessa scatola di prototipo.gd).
@export var rileva_interno := true
## Segue livello.epoca e giocatore.in_cambio per ambientazione e suono del cambio.
@export var segui_epoca := true
## Ronzio della lente mentre è premuta l'azione g_lente.
@export var segui_lente := true
@export var zona_bunker := AABB(Vector3(-6.15, 4.6, -139.4), Vector3(12.3, 3.85, 31.3))
## Metri percorsi tra due passi: camminata (4,2 m/s → un passo ogni 0,49 s) e corsa (6,2 m/s → 0,38 s).
@export var falcata_camminata := 2.05
@export var falcata_corsa := 2.35

var livello: Node
## Rumori delle creature: il livello li può attenuare o zittire secondo dove sta il giocatore (la Fase 1:
## al 31 non si sentono, arrivano scendendo la scala). Callable(posizione: Vector3) -> dB in più; -60 o meno = muto.
var filtro_mostri: Callable
const RUMORI_MOSTRI := ["graffi", "carne_strappo", "carne_colpo", "carne_caduta"]
var giocatore: CharacterBody3D
var epoca := DOPO
var interno := false
var piove := false

var _cache := {}
var _ultimo := {}
var _pool_2d: Array[AudioStreamPlayer] = []
var _pool_3d: Array[AudioStreamPlayer3D] = []
var _ambienti := {}
var _guadagni := {}
var _tween_amb := {}
var _musica: Array[AudioStreamPlayer] = []
var _musica_attiva := -1
var _brano := ""
var _ronzio: AudioStreamPlayer
var _lente_aperta := false
var _sorgenti: Array = []
var _materiali := {}
var _superfici := {}
var _pozze: Array = []
var _lastre: Array = []
var _griglia := {}
var _zone: Array = []
var _mappe := {}
var _lente_input := false
## Le sorgenti posizionali si ricontrollano ogni 0,2 s: lontane non si decodificano.
var _attesa_sorgenti := 0.0
var _strada := 0.0
var _in_aria := 0.0
var _caduta := 0.0
var _era_in_cambio := false
var _att_db := 0.0
var _tween_att: Tween
var _rng := RandomNumberGenerator.new()
var _in_attesa: Array = []


func _enter_tree() -> void:
	add_to_group("suoni")
	_crea_bus()


func _ready() -> void:
	_rng.randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 14:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool_2d.append(p)
	for i in 10:
		var p := AudioStreamPlayer3D.new()
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.max_distance = 30.0
		add_child(p)
		_pool_3d.append(p)
	for nome in ["prima", "dopo", "pioggia"]:
		var p := AudioStreamPlayer.new()
		p.bus = "Ambiente"
		p.stream = _loop(BASE + "Ambienti/%s.ogg" % ("ambiente_prima" if nome == "prima" else "ambiente_dopo" if nome == "dopo" else "pioggia_dopo"))
		p.volume_db = -80.0
		add_child(p)
		_ambienti[nome] = p
		_guadagni[nome] = 0.0
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Musica"
		p.volume_db = -80.0
		add_child(p)
		_musica.append(p)
	_ronzio = AudioStreamPlayer.new()
	_ronzio.bus = "Effetti"
	_ronzio.stream = _loop(BASE + "Epoca/lente_ronzio.wav")
	_ronzio.volume_db = -80.0
	add_child(_ronzio)
	if not _in_attesa.is_empty():
		musica.call_deferred(_in_attesa[0], _in_attesa[1])


# --- Collegamento al livello ---------------------------------------------------

## Collega il gestore al livello (prototipo.gd) e al giocatore: da qui in poi passi, interno,
## cambio d'epoca e lente sono automatici. Avvia l'ambientazione dell'epoca corrente.
func collega(nuovo_livello: Node, nuovo_giocatore: CharacterBody3D = null) -> void:
	livello = nuovo_livello
	giocatore = nuovo_giocatore
	_classi_dei_materiali()
	_trova_pozze()
	_indicizza_lastre()
	_indicizza_zone()
	var e: Variant = livello.get("epoca") if livello else null
	ambiente(int(e) if e != null else DOPO, 1.5)


## Per un livello costruito di nascosto (il Lab A-07 nel viaggio in treno, laboratorio.gd): legge prima i vertici
## delle lastre, che poi `collega` trova pronti (`_scatole`). Basta un gestore fuori dall'albero, da liberare dopo.
func prepara_lastre(nuovo_livello: Node) -> void:
	livello = nuovo_livello
	_classi_dei_materiali()
	_indicizza_lastre()
	livello = null


func _classi_dei_materiali() -> void:
	_materiali.clear()
	_superfici.clear()
	for coppia in [["asfalto", "cemento"], ["cemento", "cemento"], ["cemento_vecchio", "detriti"],
			["metallo", "metallo"], ["terra", "erba"], ["corteccia", "legno"], ["vernice", "cemento"]]:
		var m: Variant = livello.get(coppia[0]) if livello else null
		if m is Material:
			_materiali[m] = coppia[1]
	_indicizza_materiali()


## Ambientazione dell'epoca (0 = PRIMA, 1 = DOPO) con dissolvenza incrociata (0,6 s di norma).
func ambiente(nuova_epoca: int, dissolvenza := DISSOLVENZA_EPOCA) -> void:
	epoca = nuova_epoca
	_aggiorna_ambienti(dissolvenza)
	for s in _sorgenti:
		_aggiorna_sorgente(s, dissolvenza)


## Dentro il bunker la strada tace (il bunker ha i suoi letti sonori) e lo sparo prende la coda del cemento.
func imposta_interno(dentro: bool) -> void:
	if dentro == interno:
		return
	interno = dentro
	_aggiorna_ambienti(DISSOLVENZA_EPOCA)


## Pioggia nel Dopo (facoltativa): sostituisce l'ambientazione del Dopo finché è attiva.
func pioggia(attiva: bool, dissolvenza := 2.0) -> void:
	piove = attiva
	_aggiorna_ambienti(dissolvenza)


## Abbassa (o ripristina con 0) ambientazioni e sorgenti, per esempio sotto la schermata della scelta.
## Agisce su un guadagno interno: il volume del bus "Ambiente" resta quello del menu delle opzioni.
func attenua_ambiente(db: float, dissolvenza := 1.0) -> void:
	if _tween_att and _tween_att.is_valid():
		_tween_att.kill()
	if dissolvenza <= 0.0:
		_att_db = db
		_rinfresca_volumi()
		return
	_tween_att = create_tween()
	_tween_att.tween_method(_imposta_attenuazione, _att_db, db, dissolvenza)


func _imposta_attenuazione(db: float) -> void:
	_att_db = db
	_rinfresca_volumi()


# --- Effetti -------------------------------------------------------------------

## Suona un effetto del catalogo con variante casuale (mai la stessa due volte di fila) e
## leggera variazione d'altezza. Con `posizione` (Vector3) il suono è nello spazio 3D.
func suona(nome: String, posizione: Variant = null, volume_db := 0.0) -> Node:
	if not is_node_ready() or not is_inside_tree():
		return null
	if nome == "sparo" and interno:
		nome = "sparo_interno"
	if not CATALOGO.has(nome):
		push_warning("suoni: effetto sconosciuto «%s»" % nome)
		return null
	if posizione is Vector3 and filtro_mostri.is_valid() and (nome.begins_with("mostro_") or nome in RUMORI_MOSTRI):
		var extra: float = filtro_mostri.call(posizione)
		if extra <= -60.0:
			return null
		volume_db += extra
	var info: Dictionary = CATALOGO[nome]
	var stream := _variante(nome, info.dir, info.n)
	if stream == null:
		return null
	var tono: float = info.get("tono", 0.0)
	var vol: float = info.get("vol", 0.0)
	var db := volume_db + _rng.randf_range(-vol, vol)
	var altezza := 1.0 + _rng.randf_range(-tono, tono)
	return _riproduci(stream, info.bus, db, altezza, posizione, info.get("unit", 3.0))


## Un passo sulla superficie data (cemento, erba, legno, metallo, acqua, detriti o un sinonimo).
func passo(superficie: String, posizione: Variant = null, volume_db := 0.0) -> void:
	if not is_node_ready() or not is_inside_tree():
		return
	var s := SINONIMI.get(superficie, superficie) as String
	if not s in SUPERFICI:
		s = "cemento"
	var stream := _variante("passo_" + s, "Passi", 6, s)
	if stream:
		_riproduci(stream, "Effetti", volume_db + _rng.randf_range(-1.5, 1.0), _rng.randf_range(.94, 1.06),
				posizione, 2.5)


## Sparo della Makarov, con il bossolo che cade ai piedi del giocatore mezzo secondo dopo.
func sparo(posizione_bossolo: Variant = null) -> void:
	suona("sparo")
	var dove: Variant = posizione_bossolo
	if dove == null and giocatore:
		dove = giocatore.global_position + giocatore.global_basis.x * .45 + Vector3.UP * .05
	if dove == null:
		return
	var in_acqua := giocatore != null and superficie_sotto(giocatore) == "acqua"
	_dopo(_rng.randf_range(.42, .62), func(): suona("bossolo_acqua" if in_acqua else "bossolo", dove))


## Sparo del fucile a pompa M-07 (Produzione/Fucile/suoni_pompa.py).
func sparo_pompa() -> void:
	suona("pompa_sparo")


## Pompata: carrello indietro e avanti; il bossolo cade a metà corsa.
func pompata() -> void:
	suona("pompa_carrello")
	if giocatore:
		var dove := giocatore.global_position + giocatore.global_basis.x * .4 + Vector3.UP * .05
		_dopo(_rng.randf_range(.4, .55), func(): suona("bossolo", dove, -3.0))


## Una cartuccia spinta nel tubo.
func cartuccia() -> void:
	suona("pompa_cartuccia")


## Grilletto a vuoto (caricatore finito).
func a_vuoto() -> void:
	suona("vuoto")


## Ricarica: caricatore fuori, caricatore dentro e, se l'arma era scarica, il carrello torna avanti.
## Restituisce la durata in secondi, per bloccare lo sparo fino alla fine.
func ricarica(vuota := true) -> float:
	suona("caricatore_fuori")
	_dopo(.62, func(): suona("caricatore_dentro"))
	if vuota:
		_dopo(1.02, func(): suona("carrello_rilascio"))
		return 1.3
	return .95


## Cambio d'epoca: suona all'inizio della tendina (il picco arriva a 0,16 s, quando cambia l'epoca).
func cambio_epoca(verso: int) -> void:
	suona("cambio_prima" if verso == PRIMA else "cambio_dopo")


## Lente sull'altra epoca: apertura, ronzio continuo, chiusura.
func lente(aperta: bool) -> void:
	if aperta == _lente_aperta:
		return
	_lente_aperta = aperta
	suona("lente_apri" if aperta else "lente_chiudi")
	var tw := create_tween()
	if aperta:
		if not _ronzio.playing:
			_avvia(_ronzio, _rng.randf_range(0.0, 3.5))
		tw.tween_property(_ronzio, "volume_db", 0.0, .25).from(-40.0)
	else:
		tw.tween_property(_ronzio, "volume_db", -60.0, .2)
		tw.tween_callback(_ronzio.stop)


## Sorgente posizionale in loop (es. "acqua_canale"). Con `solo_epoca` >= 0 si sente solo in quell'epoca.
func sorgente(nome: String, posizione: Vector3, solo_epoca := -1, volume_db := 0.0,
		unit_size := 6.0, max_distance := 32.0) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = _loop(BASE + "Ambienti/%s.ogg" % nome)
	p.bus = "Ambiente"
	p.unit_size = unit_size
	p.max_distance = max_distance
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	p.position = posizione
	add_child(p)
	var s := {"p": p, "epoca": solo_epoca, "db": volume_db, "g": 0.0, "tw": null, "attiva": false,
			"origine_ms": Time.get_ticks_msec(), "fase": _rng.randf_range(0.0, 40.0)}
	_sorgenti.append(s)
	p.volume_db = -80.0
	_aggiorna_sorgente(s, 0.0)
	return p


## Collega i suoni dell'interfaccia (passaggio e clic) a tutti i pulsanti sotto `radice`.
## I pulsanti con nome che contiene "indietro" o "back" usano il suono di ritorno.
func collega_interfaccia(radice: Node) -> void:
	var tutti := radice.find_children("*", "BaseButton", true, false)
	if radice is BaseButton:
		tutti.append(radice)
	for b in tutti:
		var pulsante := b as BaseButton
		var indietro := "indietro" in pulsante.name.to_lower() or "back" in pulsante.name.to_lower()
		pulsante.mouse_entered.connect(func(): suona("ui_sopra"))
		pulsante.focus_entered.connect(func(): suona("ui_sopra"))
		pulsante.pressed.connect(func(): suona("ui_indietro" if indietro else "ui_clic"))


# --- Musica ----------------------------------------------------------------------

## Brani: "titolo" (in loop), "ripara", "lascia_crescere". Dissolvenza incrociata col brano attuale.
func musica(nome: String, dissolvenza := 2.0) -> void:
	if not is_node_ready():
		# chiamata prima di add_child: il brano parte appena il gestore è pronto
		_in_attesa = [nome, dissolvenza]
		return
	if nome.begins_with("finale_"):
		nome = nome.substr(7)
	if not BRANI.has(nome):
		push_warning("suoni: brano sconosciuto «%s»" % nome)
		return
	if nome == _brano and _musica_attiva >= 0 and _musica[_musica_attiva].playing:
		return
	_brano = nome
	var vecchio := _musica_attiva
	_musica_attiva = 1 - maxi(_musica_attiva, 0) if vecchio >= 0 else 0
	var p := _musica[_musica_attiva]
	var dati: Array = BRANI[nome]
	p.stream = _loop(BASE + dati[0]) if dati[1] else _carica(BASE + dati[0])
	p.volume_db = -60.0
	_avvia(p)
	create_tween().tween_property(p, "volume_db", 0.0, dissolvenza)
	if vecchio >= 0:
		_sfuma_e_ferma(_musica[vecchio], dissolvenza)


func ferma_musica(dissolvenza := 2.0) -> void:
	_brano = ""
	for p in _musica:
		if p.playing:
			_sfuma_e_ferma(p, dissolvenza)


## Finale: 0 = «Ripara» (tace la strada, musica calda), 1 = «Lascia crescere» (pioggia sulle foglie).
func finale(scelta: int) -> void:
	lente(false)
	if scelta == PRIMA:
		pioggia(false, 1.5)
		attenua_ambiente(-80.0, 2.5)
		musica("ripara", 1.5)
	else:
		interno = false
		epoca = DOPO
		pioggia(true, 3.0)
		attenua_ambiente(-9.0, 3.0)
		musica("lascia_crescere", 2.5)


# --- Volumi per il menu delle opzioni -----------------------------------------

func imposta_volume(bus: String, lineare: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i < 0:
		return
	AudioServer.set_bus_mute(i, lineare <= .001)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(lineare, .001)))


func volume(bus: String) -> float:
	var i := AudioServer.get_bus_index(bus)
	if i < 0 or AudioServer.is_bus_mute(i):
		return 0.0
	return db_to_linear(AudioServer.get_bus_volume_db(i))


# --- Superficie sotto i piedi --------------------------------------------------

## Superficie sotto `corpo` (raggio verso il basso con la maschera di collisione del corpo):
## acqua nelle pozze del bunker nel Dopo, poi materiali del livello, poi parole chiave nei nomi.
func superficie_sotto(corpo: Node3D) -> String:
	var piedi := corpo.global_position
	if epoca == DOPO:
		for z in _pozze:
			var r: Rect2 = z.rect
			if r.has_point(Vector2(piedi.x, piedi.z)) and piedi.y < float(z.y) + .08 and piedi.y > float(z.y) - .8:
				return "acqua"
	var spazio := corpo.get_world_3d().direct_space_state
	var maschera := (corpo as CollisionObject3D).collision_mask if corpo is CollisionObject3D else 0xFFFFFFFF
	var q := PhysicsRayQueryParameters3D.create(piedi + Vector3.UP * .3, piedi + Vector3.DOWN * .6, maschera)
	if corpo is CollisionObject3D:
		q.exclude = [(corpo as CollisionObject3D).get_rid()]
	var colpo := spazio.intersect_ray(q)
	if colpo.is_empty():
		return "cemento"
	return superficie_in(colpo.position, colpo.collider)


## Superficie nel punto `p` appena colpito su `collider`: lastre degli interni, poi collider, poi zone.
func superficie_in(p: Vector3, collider: Object) -> String:
	# pavimenti degli interni fusi in un'unica mesh (Mappa/edifici): lastre sottili indicizzate
	var bit := 1 | (2 << epoca)
	for l in _griglia.get(Vector2i(floori(p.x / CELLA), floori(p.z / CELLA)), []):
		if (int(l.strati) & bit) != 0 and absf(float(l.y) - p.y) < .07 and (l.rect as Rect2).has_point(Vector2(p.x, p.z)):
			return l.s
	var chiave := collider.get_instance_id()
	if not _superfici.has(chiave):
		_superfici[chiave] = _classifica(collider as Node)
	var s: String = _superfici[chiave]
	if s == "":
		# pavimenti senza materiale (collisioni del Quartiere): la pianta dice che zona è
		s = _da_zona(p)
	return s if s != "" else "cemento"


## Superficie dalle zone segnate nella pianta del Quartiere (strada, vicolo, cortile, fosso...).
func _da_zona(p: Vector3) -> String:
	for z in _zone:
		if int(z.ep) >= 0 and int(z.ep) != epoca:
			continue
		if p.y < float(z.y) - 1.0 or p.y > float(z.y) + 1.2 or not (z.rect as Rect2).has_point(Vector2(p.x, p.z)):
			continue
		var s: String = ZONE[z.tipo][epoca]
		if s == "acqua" and p.y > float(z.y) + .15:
			continue
		if s != "":
			return s
	return ""


func _indicizza_zone() -> void:
	_zone.clear()
	var q := livello.find_child("Quartiere", true, false) if livello else null
	var pianta: Variant = q.get("pianta") if q else null
	if not pianta is Array:
		return
	for voce in pianta:
		var d := voce as Dictionary
		if d == null or not d.has("x0") or not ZONE.has(d.get("tipo", "")):
			continue
		var r := Rect2(float(d.x0), float(d.z0), float(d.x1) - float(d.x0), float(d.z1) - float(d.z0))
		# acqua e fossi prima: vincono sulle strade che li attraversano
		var z := {"rect": r, "tipo": d.tipo, "ep": int(d.get("ep", -1)), "y": float(d.get("y", 0.0))}
		if d.tipo in ["acqua", "fosso"]:
			_zone.push_front(z)
		else:
			_zone.append(z)


func _classifica(n: Node) -> String:
	if n == null:
		return ""
	# blocchi del prototipo e scatole del quartiere: il materiale della mesh figlia dice tutto
	for figlio in n.get_children():
		if figlio is MeshInstance3D:
			var s := _da_materiale((figlio as MeshInstance3D).material_override)
			if s != "":
				return s
	# collisioni generate dalle mesh (create_trimesh_collision) e modelli importati: nomi
	var testo := ""
	var nodo := n
	for i in 5:
		if nodo == null or nodo == livello:
			break
		testo += " " + String(nodo.name).to_lower()
		if nodo is MeshInstance3D:
			var mi := nodo as MeshInstance3D
			var s := _da_materiale(mi.material_override)
			if s != "":
				return s
			if mi.mesh:
				for k in mi.mesh.get_surface_count():
					var sm := mi.mesh.surface_get_material(k)
					if sm:
						testo += " " + sm.resource_name.to_lower()
		nodo = nodo.get_parent()
	# Le strade del Dopo hanno "_overgrown" nel nome: detriti, non asfalto pulito.
	if ("street" in testo or "crossroads" in testo) and "overgrown" in testo:
		return "detriti"
	return _da_testo(testo, "")


func _da_testo(testo: String, altrimenti: String) -> String:
	for voce in PAROLE:
		for parola in voce[1]:
			if parola in testo:
				return voce[0]
	return altrimenti


## Superficie dal materiale: materiali noti del livello, poi nome della texture d'albedo
## (anche le mappe cifrate del quartiere, tramite la tabella MAPPE). "" se non dice nulla.
func _da_materiale(m: Material) -> String:
	if m == null:
		return ""
	if _materiali.has(m):
		return _materiali[m]
	var b := m as BaseMaterial3D
	if b == null or b.albedo_texture == null:
		return ""
	var nome := _nome_texture(b.albedo_texture.resource_path)
	var s := _da_testo(nome + " " + m.resource_name.to_lower(), "")
	_materiali[m] = s
	return s


func _nome_texture(percorso: String) -> String:
	var base := percorso.get_file().get_basename().to_lower()
	if TEXTURE_NOTE.has(base):
		return TEXTURE_NOTE[base]
	return _mappe.get(percorso, base)


func _indicizza_materiali() -> void:
	_mappe.clear()
	if ResourceLoader.exists(DATI_QUARTIERE):
		var dati: Variant = load(DATI_QUARTIERE)
		var tabella: Variant = (dati as Script).get_script_constant_map().get("MAPPE") if dati is Script else null
		if tabella is Dictionary:
			for nome in tabella:
				var voce: Array = tabella[nome]
				if voce.size() > 0:
					_mappe[voce[0]] = String(nome)


## Le lastre dei pavimenti fusi (Mappa/edifici): per ogni superficie con un materiale che non
## suona come cemento, i cubi sottili (24 vertici l'uno) diventano rettangoli con la quota di calpestio.
func _indicizza_lastre() -> void:
	_lastre.clear()
	_griglia.clear()
	if livello == null:
		return
	for nodo in livello.find_children("*", "MeshInstance3D", true, false):
		var mi := nodo as MeshInstance3D
		var am := mi.mesh as ArrayMesh
		if am == null or mi.get_parent() is CollisionObject3D:
			continue
		for k in am.get_surface_count():
			var mat := mi.get_active_material(k)
			var s := _da_materiale(mat)
			# solo i pavimenti che non suonano come il resto: cemento e detriti li danno già i corpi
			# (il metallo resta ai corpi: nelle mesh fuse sono quasi solo scaffali e mensole)
			if not s in ["legno", "moquette"]:
				continue
			var area_minima := .05
			var g := mi.global_transform
			for scatola: AABB in _scatole(am, k):
				var box := g * scatola
				if box.size.y < .2 and box.size.x * box.size.z > area_minima:
					var l := {"rect": Rect2(box.position.x, box.position.z, box.size.x, box.size.z),
							"y": box.end.y, "s": s, "strati": mi.layers}
					_lastre.append(l)
					for cx in range(floori(box.position.x / CELLA), floori(box.end.x / CELLA) + 1):
						for cz in range(floori(box.position.z / CELLA), floori(box.end.z / CELLA) + 1):
							var k2 := Vector2i(cx, cz)
							if not _griglia.has(k2):
								_griglia[k2] = []
							(_griglia[k2] as Array).append(l)


## Le scatole dei cubi sottili di una superficie, nello spazio della mesh. Leggere i vertici torna dalla scheda
## video e costa (con la finestra, un quarto di secondo per il Lab A-07): si leggono una volta per mesh.
static var _scatole_lette := {}


static func _scatole(am: ArrayMesh, k: int) -> Array:
	var chiave := "%d:%d" % [am.get_instance_id(), k]
	if _scatole_lette.has(chiave):
		return _scatole_lette[chiave]
	var scatole: Array = []
	var vv: PackedVector3Array = am.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]
	if vv.size() > 0 and vv.size() % 24 == 0 and vv.size() <= 24 * 4000:
		for c in range(0, vv.size(), 24):
			var lo := vv[c]
			var hi := vv[c]
			for i in range(1, 24):
				lo = lo.min(vv[c + i])
				hi = hi.max(vv[c + i])
			scatole.append(AABB(lo, hi - lo))
	_scatole_lette[chiave] = scatole
	return scatole


func _trova_pozze() -> void:
	_pozze.clear()
	if livello == null:
		return
	for nodo in livello.find_children("*", "MeshInstance3D", true, false):
		var mi := nodo as MeshInstance3D
		var sm := mi.material_override as ShaderMaterial
		if sm == null or sm.shader == null or not "acqua_stagnante" in sm.shader.resource_path:
			continue
		var piano := mi.mesh as PlaneMesh
		if piano == null:
			continue
		var g := mi.global_transform
		var lato := Vector2(piano.size.x * g.basis.x.length(), piano.size.y * g.basis.z.length())
		var c := g.origin
		_pozze.append({"rect": Rect2(Vector2(c.x, c.z) - lato * .5, lato), "y": c.y})


# --- Automatismi -----------------------------------------------------------------

func _process(dt: float) -> void:
	_attesa_sorgenti -= dt
	if _attesa_sorgenti <= 0.0 and not _sorgenti.is_empty():
		_attesa_sorgenti = .2
		for s in _sorgenti:
			_aggiorna_sorgente(s, 0.0)
	if livello == null or not is_instance_valid(livello):
		return
	if segui_epoca:
		var e: Variant = livello.get("epoca")
		if e != null and int(e) != epoca:
			ambiente(int(e))
		if giocatore and is_instance_valid(giocatore):
			var in_cambio: Variant = giocatore.get("in_cambio")
			if in_cambio != null:
				if in_cambio and not _era_in_cambio:
					cambio_epoca(1 - epoca)
				_era_in_cambio = bool(in_cambio)
	if rileva_interno and giocatore and is_instance_valid(giocatore):
		imposta_interno(zona_bunker.has_point(giocatore.global_position))
	if segui_lente and InputMap.has_action("g_lente"):
		# solo sui fronti dell'input: una chiamata manuale a lente() non viene annullata al frame dopo
		var attivo: Variant = livello.get("attivo")
		var premuta := bool(attivo if attivo != null else true) and Input.is_action_pressed("g_lente")
		if premuta != _lente_input:
			_lente_input = premuta
			lente(premuta)


func _physics_process(dt: float) -> void:
	if not passi_automatici or giocatore == null or not is_instance_valid(giocatore):
		return
	var v := Vector2(giocatore.velocity.x, giocatore.velocity.z).length()
	var corsa := clampf((v - 4.2) / 2.0, 0.0, 1.0)
	var falcata := lerpf(falcata_camminata, falcata_corsa, corsa)
	if giocatore.is_on_floor():
		if _in_aria > .28 and _caduta > 4.0:
			var s := superficie_sotto(giocatore)
			passo(s, null, 3.5)
			_dopo(.07, func(): passo(s, null, 1.0))
			_strada = 0.0
		_in_aria = 0.0
		_caduta = 0.0
		if v > .6:
			_strada += v * dt
			if _strada >= falcata:
				_strada -= falcata
				passo(superficie_sotto(giocatore), null, lerpf(0.0, 1.5, corsa))
		else:
			# da fermi il primo passo arriva presto
			_strada = falcata * .7
	else:
		_in_aria += dt
		_caduta = maxf(_caduta, -giocatore.velocity.y)


# --- Interni ---------------------------------------------------------------------

func _crea_bus() -> void:
	for nome in BUS:
		if AudioServer.get_bus_index(nome) >= 0:
			continue
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, nome)
		AudioServer.set_bus_send(i, "Master")


func _carica(percorso: String) -> AudioStream:
	if _cache.has(percorso):
		return _cache[percorso]
	var s: AudioStream = null
	if ResourceLoader.exists(percorso):
		s = load(percorso) as AudioStream
	if s == null:
		push_warning("suoni: manca %s" % percorso)
	_cache[percorso] = s
	return s


func _loop(percorso: String) -> AudioStream:
	var s := _carica(percorso)
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	elif s is AudioStreamWAV:
		var w := s as AudioStreamWAV
		if w.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_begin = 0
			w.loop_end = int(w.get_length() * w.mix_rate)
	return s


func _variante(chiave: String, cartella: String, n: int, prefisso := "") -> AudioStream:
	var base := prefisso if prefisso != "" else chiave
	if n <= 0:
		return _carica(BASE + "%s/%s.wav" % [cartella, base])
	var i := _rng.randi_range(1, n)
	if n > 1 and _ultimo.get(chiave, 0) == i:
		i = i % n + 1
	_ultimo[chiave] = i
	return _carica(BASE + "%s/%s_%d.wav" % [cartella, base, i])


func _riproduci(stream: AudioStream, bus: String, db: float, altezza: float, posizione: Variant,
		unit_size: float) -> Node:
	if posizione is Vector3:
		var p3 := _libero_3d()
		p3.stream = stream
		p3.bus = bus
		p3.volume_db = db
		p3.pitch_scale = altezza
		p3.unit_size = unit_size
		p3.global_position = posizione
		_avvia(p3)
		return p3
	var p := _libero_2d()
	p.stream = stream
	p.bus = bus
	p.volume_db = db
	p.pitch_scale = altezza
	_avvia(p)
	return p


func _libero_2d() -> AudioStreamPlayer:
	for p in _pool_2d:
		if not p.playing:
			return p
	var p := _pool_2d.pop_front() as AudioStreamPlayer
	_pool_2d.append(p)
	return p


func _libero_3d() -> AudioStreamPlayer3D:
	for p in _pool_3d:
		if not p.playing:
			return p
	var p := _pool_3d.pop_front() as AudioStreamPlayer3D
	_pool_3d.append(p)
	return p


func _aggiorna_ambienti(dissolvenza: float) -> void:
	var fuori := not interno
	var obiettivi := {
		"prima": 1.0 if fuori and epoca == PRIMA else 0.0,
		"dopo": 1.0 if fuori and epoca == DOPO and not piove else 0.0,
		"pioggia": 1.0 if fuori and epoca == DOPO and piove else 0.0,
	}
	for nome in obiettivi:
		_sfuma_ambiente(nome, obiettivi[nome], dissolvenza)


func _sfuma_ambiente(nome: String, obiettivo: float, dissolvenza: float) -> void:
	var p: AudioStreamPlayer = _ambienti[nome]
	if p.stream == null:
		return
	if _tween_amb.has(nome) and (_tween_amb[nome] as Tween).is_valid():
		(_tween_amb[nome] as Tween).kill()
	if obiettivo > 0.0 and not p.playing:
		_avvia(p, _rng.randf_range(0.0, 60.0))
	var da: float = _guadagni[nome]
	if dissolvenza <= 0.0:
		_imposta_guadagno(nome, obiettivo)
		if obiettivo <= 0.0:
			p.stop()
		return
	var tw := create_tween()
	tw.tween_method(func(g: float): _imposta_guadagno(nome, g), da, obiettivo, dissolvenza)
	if obiettivo <= 0.0:
		tw.tween_callback(p.stop)
	_tween_amb[nome] = tw


func _imposta_guadagno(nome: String, g: float) -> void:
	_guadagni[nome] = g
	_rinfresca_volumi()


## Volumi di ambientazioni e sorgenti: guadagno di dissolvenza (seno: potenza costante) più attenuazione.
func _rinfresca_volumi() -> void:
	for nome in _ambienti:
		var g: float = _guadagni[nome]
		(_ambienti[nome] as AudioStreamPlayer).volume_db = linear_to_db(maxf(sin(g * PI * .5), .0001)) + _att_db
	for s in _sorgenti:
		var p: AudioStreamPlayer3D = s.p
		p.volume_db = float(s.db) + _att_db + linear_to_db(maxf(sin(float(s.g) * PI * .5), .0001))


func _aggiorna_sorgente(s: Dictionary, dissolvenza: float) -> void:
	var p: AudioStreamPlayer3D = s.p
	if p.stream == null:
		return
	var vicina := true
	var ascoltatore: Node3D = giocatore if is_instance_valid(giocatore) else get_viewport().get_camera_3d()
	if ascoltatore and p.max_distance > 0.0:
		# Inizia a decodificare prima della soglia udibile e si ferma qualche metro dopo.
		var distanza := p.max_distance + (7.0 if s.attiva else 3.0)
		vicina = p.global_position.distance_squared_to(ascoltatore.global_position) < distanza * distanza
	var udibile: bool = vicina and (s.epoca < 0 or s.epoca == epoca)
	if udibile == s.attiva:
		return
	s.attiva = udibile
	if s.tw and (s.tw as Tween).is_valid():
		(s.tw as Tween).kill()
	if udibile and not p.playing and p.is_inside_tree():
		var durata := p.stream.get_length()
		var fase: float = s.fase + (Time.get_ticks_msec() - s.origine_ms) * .001
		p.play(fposmod(fase, durata) if durata > 0.0 else 0.0)
	var obiettivo := 1.0 if udibile else 0.0
	if dissolvenza <= 0.0:
		s.g = obiettivo
		_rinfresca_volumi()
		if not udibile:
			p.stop()
		return
	var tw := create_tween()
	tw.tween_method(func(g: float) -> void:
		s.g = g
		_rinfresca_volumi(), float(s.g), obiettivo, dissolvenza)
	if not udibile:
		tw.tween_callback(p.stop)
	s.tw = tw


func _sfuma_e_ferma(p: AudioStreamPlayer, dissolvenza: float) -> void:
	var tw := create_tween()
	tw.tween_property(p, "volume_db", -60.0, dissolvenza)
	tw.tween_callback(p.stop)


## Avvia un lettore solo se è nella scena: durante un cambio di scena i lettori escono prima del
## gestore e i segnali dei pulsanti (focus, mouse) possono ancora chiedere suoni.
func _avvia(p: Node, da := 0.0) -> void:
	if p.is_inside_tree():
		p.call("play", da)


func _dopo(secondi: float, azione: Callable) -> void:
	if not is_inside_tree():
		return
	get_tree().create_timer(secondi, false).timeout.connect(azione)

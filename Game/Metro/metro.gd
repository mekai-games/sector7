extends "res://Game/capitolo.gd"
## Fase 4 · Halden Cross, Linea S. Si scende dalla strada, si attraversa la stazione cambiando
## epoca, si apre la saracinesca di scarico nel Prima, si raggiunge la cabina segnali 4 nel Dopo,
## vi si imposta l'itinerario del treno speciale sulla console nel Prima (sblocca il cancello del
## binario 2) e si sale sul treno nel Prima.
## Contratto come il deposito: marker Ingresso e Uscita, configura_ingresso(), completato.
## Lo scenario è montato dai gusci dei settori (stazione_metro.gd); tutti i punti di gioco
## vengono dagli empty dei modelli, con le coordinate di Produzione/Metro/DIRETTIVE_SCENARIO.md.

signal completato(stato: Dictionary)

const STAZIONE := preload("res://Game/Metro/stazione_metro.gd")
const ARCHIVIO := preload("res://Game/Metro/archivio_metro.gd")
const SOLDATI := preload("res://Game/Metro/soldati.gd")
const VIAGGIO := preload("res://Game/Metro/viaggio.gd")
const ALLESTIMENTO := preload("res://Game/Metro/allestimento_metro.gd")
const VISSUTO := preload("res://Game/Metro/vissuto_metro.gd")
const ANNEX := "res://Game/Metro/Annex.tscn"
const RACCORDO := preload("res://Game/Metro/raccordo_citta.gd")
## La testa delle scale della Line 2 nella Città (pianta_citta.gd, METRO_INGRESSO): coincide con la bocca della
## scala di Halden Cross, l'origine del Metro. Dalla Città al Metro si sposta di questo.
const DALLA_CITTA := Vector3(0, 0, 124)
## Sotto la Città si riprende in fondo alla scala coperta, nell'atrio biglietti.
const RIPRESA_SOTTO := Vector3(0, -4.95, -12.2)
## Costruito sotto Calder Square mentre si gioca la Città (citta.gd): niente fermi oltre questi millisecondi
## per fotogramma, salvo i pezzi che da soli costano di più.
const FETTA_MS := 4.0
## Le prove leggono i tempi dei pezzi (Game/Prove/prova_metro_sotto.gd).
static var misura_pezzi := false
static var riaccendi_ombre := true
var pezzo_in_corso := ""
const RISORSE_LAB := preload("res://Game/Laboratorio/risorse_lab.gd")
const PROSSIMO_OBIETTIVO := "Temporal Operations, Sector 7 Service Annex"
## Riprese, nell'ordine del percorso: nome → checkpoint del guscio.
const PUNTI_RIPRESA := {
	&"atrio": "C_atrio",
	&"scale": "C_scale",
	&"corridoio": "C_corridoio",
	&"galleria": "C_galleria",
	&"cabina": "C_cabina",
}
## Volumi di caduta → dove si riemerge.
const CADUTE := {
	"K_hole": "C_atrio",
	"K_escalator_gap": "C_scale",
	"K_sump": "C_corridoio",
}
const CREATURE := {
	&"base": "res://Catalogo/Creatura/creatura.glb",
	&"custode": "res://Catalogo/Creatura/creatura_custode.glb",
	&"eco": "res://Catalogo/Creatura/creatura_eco.glb",
}
## Nemici che compaiono solo quando il corridoio est è all'asciutto.
const DOPO_SCARICO := ["E_base_2", "E_base_3"]

var archivio := ARCHIVIO.new()
var st: STAZIONE
var viaggio: Node
var in_viaggio := false
var metro_terminata := false
var punto_saracinesca: Area3D
var punto_cancello: Area3D
var avviso := 0.0
## Infestazione, luci della banchina 1, lanciabili, materiali e pioggia (vissuto_metro.gd).
var vissuto: RefCounted
## La pioggia della città sulla strada (Game/Atmosfera/pioggia.gd la chiede: vero al coperto).
var pioggia: Node3D
var nel_bunker: bool:
	get:
		return giocatore == null or giocatore.position.z < -6.2 or giocatore.position.y < -1.5
var _piove_qui := false
var _detto_torcia := false
## Sotto la Città (Game/Citta/citta.gd): senza strada né scala d'ingresso, con il raccordo alla trincea di Calder
## Square (raccordo_citta.gd). Si costruisce a fette mentre si gioca e, quando la saracinesca crolla alle spalle
## di chi scende, prende il posto della Città (`prendi_il_posto_della_citta`).
var sotto_la_citta := false
## Costruito e arredato, pronto allo scambio.
var pronto := false
var raccordo: RACCORDO
var _sotto_da_disco := false


func _init() -> void:
	super()
	titolo_capitolo = "HALDEN CROSS"
	ore_capitolo = PackedStringArray(["05:58 / LINE S CLOSED", "YEARS LATER"])


## "Continue" su un checkpoint del Metro sotto la Città: lo si sa prima di costruire (il raccordo al posto della strada).
func _ready() -> void:
	var da: Dictionary = SALVATAGGIO.da_caricare
	if da.get("scena", "") == scene_file_path:
		var livello: Variant = (da.get("checkpoint", {}) as Dictionary).get("livello", {})
		_sotto_da_disco = livello is Dictionary and bool((livello as Dictionary).get("sotto_la_citta", false))
	super()


## Scenario dai gusci dei settori, puzzle, soldati del Prima e creature del Dopo. Il giocatore non c'è ancora.
func _costruisci() -> void:
	_prepara_costruzione()
	for pezzo: Callable in _pezzi_costruzione():
		pezzo.call()
	_arreda.call_deferred()


func _prepara_costruzione() -> void:
	sotto_la_citta = bool(ingresso.get("sotto_la_citta", false)) or _sotto_da_disco
	_materiali()
	_ambienti()
	# Sottoterra: luce ambiente fredda e nebbia; il cielo si vede solo dalla strada.
	for e in [PRIMA, DOPO]:
		var amb := ambienti[e]
		amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		amb.fog_sky_affect = 0.0
		# Sottoterra il cielo non si riflette sulle superfici lucide (gradini, metalli, acqua).
		amb.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	# Nel Prima il lockdown: luci a mezza potenza, l'ambiente basso, le ombre lunghe.
	ambienti[PRIMA].ambient_light_color = Color("#c2c9bf")
	ambienti[PRIMA].ambient_light_energy = .2
	ambienti[PRIMA].fog_density = .008
	ambienti[PRIMA].fog_light_color = Color("#2c302c")
	# Nel Dopo (Fabio, 25/11: macabra e nell'ombra) si va con la torcia: fuori dal suo fascio quasi niente,
	# solo le sagome vicine; le poche luci rimaste (emergenza dell'atrio, la crepa sopra il nido, il bivacco)
	# sono isole. La nebbia quasi nera mangia la profondità.
	ambienti[DOPO].ambient_light_color = Color("#5d6d63")
	ambienti[DOPO].ambient_light_energy = .045
	ambienti[DOPO].fog_density = .024
	ambienti[DOPO].fog_light_color = Color("#070908")
	ambienti[DOPO].adjustment_saturation = .78
	# Poca luce rimbalzata nel Dopo: con la GI piena il cielo della strada e le poche lampade schiarivano
	# tutta la stazione.
	ambienti[DOPO].sdfgi_energy = .3
	sole.directional_shadow_max_distance = 30.0
	st = STAZIONE.new(self)
	a = st


func _pezzi_costruzione() -> Array[Callable]:
	var pezzi := st.pezzi_halden(sotto_la_citta)
	pezzi.append(func() -> void:
		riprese = {&"ingresso": RIPRESA_SOTTO if sotto_la_citta else $Ingresso.position}
		for k: StringName in PUNTI_RIPRESA:
			riprese[k] = st.punto(PUNTI_RIPRESA[k]) + Vector3(0, .05, 0)
		_allestisci_puzzle()
		var soldati := SOLDATI.new()
		soldati.name = "Soldati"
		soldati.posti = [st.trasformazione("P_soldier_1", PRIMA), st.trasformazione("P_soldier_2", PRIMA),
				st.trasformazione("P_soldier_3", PRIMA)]
		add_child(soldati))
	pezzi.append(_popola)
	pezzi.append(func() -> void: cache.clear())
	return pezzi


## Sotto la Città, a fette mentre si gioca: i file in un thread, poi un pezzo dopo l'altro senza superare FETTA_MS
## per fotogramma. Le collisioni restano attive (il livello è spento): l'arredo si appoggia su quello che c'è sotto
## (`_tieni_collisione`).
## Sopra c'è la Città, ma i gusci di strada e scala (gli unici in superficie) se ne vanno appena letti.
func _costruisci_a_tappe() -> void:
	var albero := get_tree()
	albero.node_added.connect(_tieni_collisione)
	var caricati := {}
	await _a_goccia(Array(STAZIONE.file_da_caricare()), 3, caricati)
	_prepara_costruzione()
	for f: String in caricati:
		st.scene[f] = caricati[f]
	await albero.process_frame
	await _a_fette(_pezzi_costruzione())
	await albero.physics_frame
	await _a_fette(_pezzi_arredo())
	albero.node_added.disconnect(_tieni_collisione)
	pezzo_in_corso = "fine"
	_spegni_ombre()
	pronto = true


func _chiedi_il_lab() -> void:
	if not sotto_la_citta:
		RISORSE_LAB.chiedi()
		ResourceLoader.load_threaded_request(UI.SCENA_FASE5)
		return
	# Sotto la Città, a goccia, giù nel Metro: molto prima del treno.
	var tenute := {}
	await _a_goccia(Array(RISORSE_LAB.ELENCO) + [UI.SCENA_FASE5], 2, tenute)
	for f: String in tenute:
		RISORSE_LAB._tenute.append(tenute[f])


## Carica `file` in un thread pochi alla volta (`in_volo`), e mette in `caricati` percorso → risorsa. Chiederli tutti
## insieme (507 file del Lab, 80 della stazione) saturava i thread del motore: il fotogramma di chi gioca restava
## fermo ad aspettarli, fino a mezzo secondo. Con la costruzione immediata smette di aspettare: il resto si carica
## quando serve.
func _a_goccia(file: Array, in_volo: int, caricati: Dictionary) -> void:
	var coda := file.filter(func(f: String) -> bool:
		return not ResourceLoader.has_cached(f) and ResourceLoader.exists(f))
	var attivi: Array[String] = []
	var albero := get_tree()
	while (not coda.is_empty() or not attivi.is_empty()) and is_inside_tree():
		while attivi.size() < in_volo and not coda.is_empty() and not costruzione_immediata:
			var f: String = coda.pop_front()
			ResourceLoader.load_threaded_request(f)
			attivi.append(f)
		for f in attivi.duplicate():
			var stato := ResourceLoader.load_threaded_get_status(f)
			if stato == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				continue
			attivi.erase(f)
			if stato == ResourceLoader.THREAD_LOAD_LOADED:
				var r := ResourceLoader.load_threaded_get(f)
				if r:
					caricati[f] = r
		if costruzione_immediata and attivi.is_empty():
			return
		await albero.process_frame


## Corpi, aree e oggetti fisici entrano nella fisica man mano che si costruiscono (sotto la piazza non c'è niente
## della Città): allo scambio accenderli tutti insieme era un terzo di secondo di fermo.
func _tieni_collisione(n: Node) -> void:
	if n is CollisionObject3D and is_ancestor_of(n):
		(n as CollisionObject3D).disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE


## Un pezzo dopo l'altro: si passa al fotogramma dopo quando quello di adesso ha già speso FETTA_MS. Un Callable
## vuoto nella lista aspetta un passo della fisica (le collisioni appena create, per appoggiarci sopra).
func _a_fette(pezzi: Array[Callable]) -> void:
	var albero := get_tree()
	var inizio := Time.get_ticks_usec()
	for pezzo in pezzi:
		if not pezzo.is_valid():
			await albero.physics_frame
			inizio = Time.get_ticks_usec()
			continue
		if not costruzione_immediata and Time.get_ticks_usec() - inizio > FETTA_MS * 1000.0:
			await albero.process_frame
			inizio = Time.get_ticks_usec()
		var t := Time.get_ticks_usec()
		pezzo_in_corso = pezzo.get_method()
		await pezzo.call()
		if misura_pezzi:
			print("PEZZO_METRO %.1f ms %s" % [(Time.get_ticks_usec() - t) / 1000.0, pezzo.get_method()])


func _prepara_giocatore(g: CharacterBody3D) -> void:
	super(g)
	g.rotation.y = st.trasformazione("P_start").basis.get_euler().y


func _dopo_costruzione() -> void:
	super()
	# I file del Lab A-07 si caricano in un thread mentre si gioca: nel viaggio verso l'Annex resta solo da costruire.
	# Sotto la Città li si chiede a goccia qualche secondo dopo lo scambio (`prendi_il_posto_della_citta`): tutti
	# insieme, allo scambio, erano mezzo secondo di fermo proprio mentre si scende.
	if not sotto_la_citta:
		_chiedi_il_lab()
	# Il binario 2 (fondo a −15,25, banchina a −14 da x 8,3): senza rampa, si risale saltando al bordo.
	fosse = [{"x0": 4.3, "x1": 8.28, "z0": -128.0, "z1": -67.0, "sopra": -14.5, "bordo": 8.3, "verso": 1.0, "y": -14.0}]
	# L'occhio non si abitua al buio: sottoterra senza torcia non si vede. Esposizione fissa (niente
	# adattamento automatico, che schiariva le zone buie fino a renderle leggibili).
	var occhio_fisso := CameraAttributesPractical.new()
	occhio_fisso.auto_exposure_enabled = false
	occhio_fisso.exposure_multiplier = 1.0
	giocatore.occhio.attributes = occhio_fisso
	# La torcia arriva un poco più lontano, il fascio più stretto e più caldo al centro.
	giocatore.torcia.spot_range = 13.0
	giocatore.torcia.light_energy = 1.9
	viaggio = VIAGGIO.new(self, st.carrozze)
	viaggio.name = "Viaggio"
	add_child(viaggio)
	viaggio.finito.connect(_fine_viaggio)
	_aggiorna_ui()
	if caricando:
		return
	# Dalla città (Calder Square) si arriva dal nero della fuga giù per le scale della Line 2.
	if sotto_la_citta:
		return
	if ingresso.get("dalla_citta", false):
		hud_vita.nero_subito()
		hud_vita.dissolvi_da_nero(1.8)
		sottotitoli.sequenza([
			["Halden Cross. The E-07 flickers back to life down here: whatever drank the charge stayed up on the square.", 5.2],
			["Line S runs from here to the Annex. Temporal Operations. That's where the orders came from.", 4.6],
		])
	else:
		hud.messaggio("HALDEN CROSS · LINE S. The service line runs down to the Annex.", 5.0)


func _finito() -> bool:
	return metro_terminata or in_viaggio


func _taccuino() -> Array:
	return ["Halden Cross / case file", archivio.taccuino()]


# --- Puzzle ---------------------------------------------------------------------------------

func _allestisci_puzzle() -> void:
	# Sala pompe: la saracinesca di scarico si apre solo nel Prima, e resta aperta per sempre.
	punto_saracinesca = usabile(st.punto("I_handwheel"), st.misura("I_handwheel"), COMUNE,
			func():
				if archivio.scarico:
					return ""
				return "Open sluice 3" if epoca == PRIMA else "Turn the seized handwheel",
			_apri_saracinesca)
	# Il cancello del binario 2 è bloccato dalla cabina segnali 4: si sblocca impostando
	# l'itinerario del treno speciale sulla console (vedi `_console()`).
	punto_cancello = usabile(st.punto("I_key_switch"), st.misura("I_key_switch") + Vector3(.2, .2, .3), COMUNE,
			func():
				if archivio.cancello:
					return ""
				return "Check the rusted gate" if epoca == DOPO else "Check the gate interlock",
			_usa_cancello)


func _apri_saracinesca() -> void:
	if archivio.scarico:
		return
	if epoca == DOPO:
		messaggio("Sluice 3 is rusted solid. Shut, years ago. In BEFORE it still turns.")
		return
	archivio.scarico = true
	punto_saracinesca.collision_layer = 0
	attivo = false
	var t := create_tween()
	t.tween_property(st.volantino, "rotation:z", st.volantino.rotation.z + TAU * 3.0, 3.0).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(st.paratoia, "position:y", st.paratoia.position.y + 1.0, 3.0)
	mixer.suona("carrello_rilascio", st.punto("A_sluice_valve_1"), -2)
	await t.finished
	attivo = true
	messaggio("Sluice 3 open: the sump drains into the deep collector. Nobody will close it again.")
	_aggiorna_acqua()
	_salva_progresso()


func _aggiorna_acqua() -> void:
	if archivio.scarico and st.allagamento:
		st.allagamento.free()
		st.allagamento = null
		var base := load(CREATURE[&"base"]) as PackedScene
		for nome in DOPO_SCARICO:
			_nemico(base, nome, 3.1)


func _usa_cancello() -> void:
	if archivio.cancello:
		return
	archivio.ordine = true
	if epoca == DOPO:
		messaggio("The gate has rusted into its track. In BEFORE it is still interlocked from the signal cabin.")
	else:
		messaggio("PLATFORM 2 · INTERLOCKED. Released by Signal Cabin 4 once the route is set — down the service gallery.")


func _apri_cancello() -> void:
	archivio.cancello = true
	punto_cancello.collision_layer = 0
	mixer.suona("ui_clic", st.punto("A_track_gate_1"), -2)
	# L'anta scorre verso ovest, dietro il montante; la sua collisione la segue.
	create_tween().tween_property(st.anta_cancello, "position:x", st.anta_cancello.position.x - 2.3, 1.4) \
			.set_trans(Tween.TRANS_SINE)


# --- La console della cabina segnali 4 ---------------------------------------------------------

## Itinerario del treno speciale sul quadro sinottico (Produzione/Metro/diagramma.py): dalla
## banchina 2 alla Linea S ci sono due strade, la diretta (6, 3, 8, 2) e l'anello basso
## (6, 4, 7, 2). Lo scambio 8 è guasto e bloccato: si passa dall'anello. Prima di tutto serve la
## corrente dei relè (il fusibile principale, vedi `_fusibili()`).
const ITINERARIO := [6, 4, 7, 2]
const SCAMBIO_GUASTO := 8
var _premuti: Array[int] = []
var _sinottico: StandardMaterial3D
var _lampade: Dictionary = {}
var _tasti: Dictionary = {}


func _console() -> void:
	var banco: Node3D
	for c: Node in get_children():
		if String(c.name).begins_with("signal_desk_before"):
			banco = c
	if banco == null:
		push_error("Banco della cabina segnali mancante")
		return
	# Il quadro sinottico: acceso nel Prima, spento e crepato nel Dopo.
	_sinottico = StandardMaterial3D.new()
	_sinottico.albedo_texture = load("res://Game/Metro/manifesti/sinottico_prima.png")
	_sinottico.emission_enabled = true
	_sinottico.emission_texture = _sinottico.albedo_texture
	_sinottico.emission_energy_multiplier = .6 if archivio.corrente else .08
	var quadro := banco.find_child("Diagram", true, false) as MeshInstance3D
	if quadro:
		quadro.material_override = _sinottico
	for c: Node in get_children():
		if String(c.name).begins_with("signal_desk_after"):
			var spento := c.find_child("Diagram", true, false) as MeshInstance3D
			if spento:
				var m := StandardMaterial3D.new()
				m.albedo_texture = load("res://Game/Metro/manifesti/sinottico_dopo.png")
				spento.material_override = m
	# La fila di tasti davanti sul banco (nodi Key1..Key10 del modello): 1–8 sono gli scambi,
	# 9 annulla, 10 è RELEASE. Premuti si abbassano; gli scambi impostati restano accesi.
	for k in range(1, 11):
		var tasto := banco.find_child("Key%d" % k, true, false) as MeshInstance3D
		if tasto == null:
			push_error("Tasto Key%d mancante nel banco" % k)
			continue
		var numero := k if k <= 8 else (-1 if k == 9 else 0)
		var etichetta := Label3D.new()
		etichetta.text = str(k) if k <= 8 else ("C" if k == 9 else "R")
		etichetta.font_size = 48
		etichetta.pixel_size = .0005
		etichetta.modulate = Color("#efe6cf")
		etichetta.position = Vector3(0, .0475, 0)
		etichetta.rotation_degrees.x = -90
		tasto.add_child(etichetta)
		SCRITTE.dopo(etichetta, "stampa")
		var luce := StandardMaterial3D.new()
		luce.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		luce.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		luce.albedo_color = Color("#ff7a4a") if numero == 0 else Color("#ffd36a")
		luce.albedo_color.a = 0.0
		luce.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tasto.material_overlay = luce
		_lampade[numero] = luce
		_tasti[numero] = tasto
		var invito := "Press RELEASE" if numero == 0 else ("Press CANCEL" if numero == -1 else "Press point %d" % numero)
		usabile(tasto.global_position + Vector3(0, .03, 0), Vector3(.17, .1, .17), PRIMA,
				func():
					if archivio.cancello:
						return ""
					return invito,
				func(): _premi(numero))
	# Nel Dopo la console è morta.
	var centro := banco.global_position
	usabile(centro + Vector3(0, 1.0, -.4), Vector3(1.9, .4, .5), DOPO,
			func(): return "Try the dead console",
			func(): messaggio("No power. In BEFORE the cabin is lit and the console still answers."))


func _abbassa(numero: int) -> void:
	var tasto: Node3D = _tasti.get(numero)
	if tasto == null:
		return
	var y0: float = tasto.get_meta("y0", tasto.position.y)
	tasto.set_meta("y0", y0)
	var t := create_tween()
	t.tween_property(tasto, "position:y", y0 - .014, .06)
	t.tween_property(tasto, "position:y", y0, .12)


func _accendi(numero: int, acceso: bool) -> void:
	var m: StandardMaterial3D = _lampade.get(numero)
	if m:
		m.albedo_color.a = .55 if acceso else 0.0


func _premi(numero: int) -> void:
	if archivio.cancello:
		return
	mixer.suona("ui_clic", null, -6)
	_abbassa(numero)
	if not archivio.corrente:
		archivio.senza_corrente = true
		messaggio("The key goes down and comes back up. Nothing answers: the relay cabinets have no supply. The fuse board beside them is empty.")
		return
	if numero == 4 and not archivio.scambio4:
		mixer.suona("codice_no", null, -6)
		archivio.scambio4_visto = true
		messaggio("Point 4 won't prove: out of correspondence. Crank it by hand at its location cabinet — the grey cabinet in the corridor just outside this cabin.")
		_azzera()
		return
	if numero == SCAMBIO_GUASTO:
		mixer.suona("codice_no", null, -6)
		messaggio("Point 8 won't throw: it's clamped out of use. The route has to go round another way.")
		_azzera()
		return
	if numero == -1:
		messaggio("The points drop back to normal.")
		_azzera()
		return
	if numero == 0:
		if _premuti == ITINERARIO:
			_itinerario_fatto()
		else:
			mixer.suona("codice_no", null, -6)
			messaggio("The route will not lock. Set every point between platform 2 and Line S, in order along the line.")
			_azzera()
		return
	_premuti.append(numero)
	_accendi(numero, true)
	if _premuti.size() > ITINERARIO.size() or _premuti[_premuti.size() - 1] != ITINERARIO[_premuti.size() - 1]:
		messaggio("A point drops back with a buzz. The route has to follow the line from platform 2 to Line S.")
		_azzera()


func _azzera() -> void:
	_premuti.clear()
	for n: int in _lampade:
		_accendi(n, false)


func _itinerario_fatto() -> void:
	mixer.suona("codice_ok", null, -4)
	_accendi(0, true)
	_sinottico.albedo_texture = load("res://Game/Metro/manifesti/sinottico_fatto.png")
	_sinottico.emission_texture = _sinottico.albedo_texture
	_apri_cancello()
	if st.segnale_p2:
		st.segnale_p2.light_color = Color("#4dff7a")
	messaggio("ROUTE SET · RELEASED. Somewhere behind you the platform 2 gate rolls open.")
	_salva_progresso()
	await get_tree().create_timer(4.0).timeout
	hud.messaggio("A tannoy, far off: «Line S special, platform 2. The starter is green.»", 5.0)


# --- La corrente dei relè: il fusibile principale ---------------------------------------------
#
# Nel Prima i fusibili principali dei relè della cabina 4 sono stati tolti per ordine T.O. e
# chiusi nel magazzino della galleria (porta sigillata). Nel Dopo il magazzino è stato
# saccheggiato: un portafusibili è rimasto sul banco. Lo si prende nel Dopo e lo si monta sul
# quadro nel Prima: i relè hanno corrente e la console risponde. Per sempre.

const MAGAZZINO_PORTA := Vector3(35.05, -14.0, -101.53)
var porta_magazzino: StaticBody3D
var punto_fusibile: Area3D
var punto_quadro: Area3D
var _portafusibili: Node3D
var _luci_rele: Array[OmniLight3D] = []


func _modello_portafusibili() -> Node3D:
	var n := Node3D.new()
	var corpo := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(.07, .055, .15)
	corpo.mesh = b
	corpo.material_override = _mat(Color("#ece6d6"), .35)
	n.add_child(corpo)
	for z in [-.085, .085]:
		var lama := MeshInstance3D.new()
		var lb := BoxMesh.new()
		lb.size = Vector3(.03, .012, .03)
		lama.mesh = lb
		lama.position = Vector3(0, -.01, z)
		lama.material_override = _mat(Color("#c89a4a"), .3, .9)
		n.add_child(lama)
	var maniglia := MeshInstance3D.new()
	var mb := BoxMesh.new()
	mb.size = Vector3(.035, .03, .08)
	maniglia.mesh = mb
	maniglia.position = Vector3(0, .04, 0)
	maniglia.material_override = _mat(Color("#7a1f1a"), .5)
	n.add_child(maniglia)
	return n


func _fusibili() -> void:
	# Porta del magazzino (modello store_door): nel Prima chiusa, con lucchetto e sigillo; il gioco
	# scrive il cartello sul pannello. Nel Dopo l'anta è strappata dal cardine alto.
	var cartello := Label3D.new()
	cartello.text = "STORE · GALLERY 4\nRELAY MAIN FUSES · CABIN 4\nWITHDRAWN BY T.O. ORDER 7-S\nSEALED"
	cartello.font_size = 44
	cartello.pixel_size = .0011
	cartello.modulate = Color("#e9dcb8")
	cartello.outline_size = 0
	cartello.position = MAGAZZINO_PORTA + Vector3(-.27, 1.5, 0)
	cartello.rotation_degrees.y = -90
	cartello.layers = _bit(PRIMA)
	add_child(cartello)
	SCRITTE.dopo(cartello, "stampa")
	usabile(MAGAZZINO_PORTA + Vector3(-.3, 1.1, 0), Vector3(.5, 1.2, 1.2), PRIMA,
			func(): return "Try the store door",
			func():
				archivio.magazzino_visto = true
				messaggio("Sealed with a T.O. tag. The relay fuses for cabin 4 are locked in there. In AFTER, nothing down here is locked any more."))
	# La cassa dei fusibili, chiusa e sigillata, sul banco da lavoro nel Prima (dopo l'arredo:
	# si appoggia sul banco).
	st.parte("fuse_case", "FuseCase", st.posa(_appoggia(Vector3(38.45, -12.4, -100.55), PRIMA), -90), PRIMA)
	# Il portafusibili rimasto, nel Dopo, sul banco da lavoro.
	if not archivio.fusibile:
		var p := _appoggia(Vector3(38.42, -12.6, -101.2), DOPO)
		_portafusibili = st.parte("fuse_case", "FuseCarrier", st.posa(p, 25), DOPO)
		preload("res://Game/Nucleo/resa/evidenza.gd").applica(_portafusibili)
		punto_fusibile = usabile(p + Vector3(0, .1, 0), Vector3(.5, .4, .5), DOPO,
				func(): return "" if archivio.fusibile else "Take the fuse carrier",
				func():
					if archivio.fusibile:
						return
					archivio.fusibile = true
					mixer.suona("raccogli", null, -3)
					_portafusibili.get_owner().queue_free() if _portafusibili.get_owner() else _portafusibili.queue_free()
					messaggio("Main fuse carrier, 60 A — cabin 4 relays. The only one the looters left. The fuse board is in the cabin, in BEFORE.")
					_salva_progresso())
	# Il quadro dei fusibili nella cabina, nel Prima.
	var quadro: Node3D = st.quadro_fusibili[PRIMA]
	if quadro == null:
		return
	var centro := quadro.global_position + Vector3(0, .4, .1)
	punto_quadro = usabile(centro, Vector3(.8, .9, .5), PRIMA,
			func():
				if archivio.corrente:
					return ""
				return "Fit the fuse carrier" if archivio.fusibile else "Check the fuse board",
			_monta_fusibile)
	usabile(st.quadro_fusibili[DOPO].global_position + Vector3(0, .4, .1), Vector3(.8, .9, .5), DOPO,
			func(): return "Check the fuse board",
			func(): messaggio("Empty sockets, green with corrosion. Whatever powered this cabin went years ago."))
	for armadio: Node3D in st.armadi_rele:
		var luce := OmniLight3D.new()
		luce.light_color = Color("#8cff9a")
		luce.light_energy = .35
		luce.omni_range = 1.6
		luce.position = armadio.global_position + Vector3(0, 1.75, .5)
		luce.layers = _bit(PRIMA)
		luce.light_cull_mask = L_COMUNE | _bit(PRIMA)
		luce.visible = archivio.corrente
		add_child(luce)
		_luci_rele.append(luce)


func _monta_fusibile() -> void:
	if archivio.corrente:
		return
	if not archivio.fusibile:
		archivio.senza_corrente = true
		messaggio("Main fuses: three empty sockets. A tag on the door: «Withdrawn 05:20 — T.O. order 7-S. To gallery store.» Without them the relays can't hold a route.")
		return
	archivio.corrente = true
	_fusibile_montato = true
	var quadro: Node3D = st.quadro_fusibili[PRIMA]
	var f := st.parte("fuse_case", "FuseCarrier", Transform3D(Basis.from_euler(Vector3(PI / 2, 0, 0)),
			quadro.global_position + Vector3(0, .38, .07)), PRIMA)
	mixer.suona("leva", quadro.global_position, -2)
	attivo = false
	await get_tree().create_timer(.4).timeout
	for i in _luci_rele.size():
		_luci_rele[i].visible = true
		mixer.suona("ui_clic", _luci_rele[i].global_position, -10)
		await get_tree().create_timer(.18).timeout
	create_tween().tween_property(_sinottico, "emission_energy_multiplier", .6, .8)
	attivo = true
	messaggio("The relays pull in one after another, a long rattle down the row. The board lights up.")
	_salva_progresso()


# --- Lo scambio 4 --------------------------------------------------------------------------
#
# Nel Prima lo scambio 4 «non controlla» dalla console: va girato a mano con la manovella
# dell'armadio di linea, nel corridoio fuori dalla cabina (track_furniture/TrackCabinet).

const ARMADIO_LINEA := Vector3(25.0, -14.0, -130.75)
var punto_armadio: Area3D


func _armadio_linea() -> void:
	var anta: Node3D = st.anta_armadio_linea
	punto_armadio = usabile(ARMADIO_LINEA + Vector3(0, .9, .45), Vector3(.9, 1.2, .6), COMUNE,
			func():
				if archivio.scambio4:
					return ""
				return "Crank point 4 by hand" if epoca == PRIMA else "Force the rusted cabinet",
			func():
				if archivio.scambio4:
					return
				if epoca == DOPO:
					messaggio("Rusted solid, the crank handle snapped off years ago. In BEFORE the cabinet is in service.")
					return
				archivio.scambio4 = true
				attivo = false
				if anta:
					create_tween().tween_property(anta, "rotation:y", deg_to_rad(-105.0), .6)
				for i in 4:
					mixer.suona("leva", ARMADIO_LINEA + Vector3(0, 1, .3), -4)
					await get_tree().create_timer(.55).timeout
				attivo = true
				messaggio("Forty turns of the crank. Point 4 thumps over and locks; a lamp in the cabinet shows it proved.")
				_salva_progresso())


# --- Nicchie di rifugio e vuoti ------------------------------------------------------------------

func _nicchie_e_vuoti() -> void:
	# Ogni nicchia di rifugio ha la sua targa verde sopra il vano, leggibile dalla galleria.
	var verde := _mat(Color("#1f5a3c"), .5)
	for k in 3:
		var zn: float = [-80.0, -95.0, -110.0][k]
		for ep in [PRIMA, DOPO]:
			blocco(Vector3(34.985, -11.86, zn), Vector3(.02, .2, .9), verde, ep, false)
			var t := Label3D.new()
			t.text = "REFUGE %d" % (k + 1)
			t.font_size = 40
			t.pixel_size = .0013
			t.modulate = Color("#f0efe6") if ep == PRIMA else Color("#a9a99a")
			t.outline_size = 0
			t.position = Vector3(34.97, -11.86, zn)
			t.rotation_degrees.y = -90
			t.layers = _bit(ep)
			add_child(t)
			SCRITTE.dopo(t, "stampa")
	# Nel Dopo il fondo del crollo dell'atrio riflette una luce fredda: si capisce quanto è profondo.
	for p: Vector3 in [Vector3(-6.0, -8.6, -23.5), Vector3(6.0, -8.6, -23.5)]:
		var luce := OmniLight3D.new()
		luce.position = p
		luce.light_color = Color("#9fb7b0")
		luce.light_energy = .45
		luce.omni_range = 7.5
		luce.layers = _bit(DOPO)
		luce.light_cull_mask = L_COMUNE | _bit(DOPO)
		add_child(luce)


# --- Atrio: distributore e telefono pubblico ---------------------------------------------------

func _atrio_macchine() -> void:
	# Nel Dopo il distributore è stato sfondato; dentro è rimasta una scatola di garze.
	_risorsa(_appoggia(Vector3(14.05, -4.6, -21.0), DOPO), DOPO, 0, 25)
	usabile(Vector3(-14.8, -3.65, -25.2), Vector3(.5, .6, .5), COMUNE,
			func(): return "Lift the payphone" if epoca == PRIMA else "",
			func(): messaggio("No dial tone. A looped recording: «All city lines are suspended by order of Temporal Operations.»"))


# --- I telefoni a magnete della galleria -------------------------------------------------------
#
# Nel Prima il telefono della nicchia chiama la cabina 4: risponde il messaggio registrato del
# turno (lo scambio guasto). Nel Dopo funziona ancora (a magnete, senza corrente): girando la
# manovella squilla il telefono di un'altra nicchia, lontana, e le Eco vanno a cercarlo.

var _squillo_pronto := 0


func _telefoni() -> void:
	for p: Vector3 in st.telefoni:
		var qui := p
		usabile(qui, Vector3(.55, .7, .6), COMUNE,
				func(): return "Lift the field telephone" if epoca == PRIMA else "Crank the field telephone",
				func(): _telefono(qui))


func _telefono(qui: Vector3) -> void:
	if epoca == PRIMA:
		archivio.telefono = true
		mixer.suona("ui_clic", qui, -6)
		documento.mostra_documento("Field telephone / Cabin 4", ARCHIVIO.TELEFONO)
		return
	if Time.get_ticks_msec() < _squillo_pronto:
		messaggio("The magneto is still spinning down.")
		return
	_squillo_pronto = Time.get_ticks_msec() + 12000
	var lontano := qui
	for p: Vector3 in st.telefoni:
		if p.distance_to(qui) > lontano.distance_to(qui):
			lontano = p
	mixer.suona("leva", qui, -8)
	for i in 3:
		mixer.suona("telefono", lontano, 6)
		for n in nemici:
			if n.viva and n.global_position.distance_to(lontano) < 45.0:
				n.senti(lontano)
		if i < 2:
			await get_tree().create_timer(2.6).timeout
	archivio.squillo = true
	messaggio("Far down the gallery, the bell in another niche starts ringing. Things in the dark turn toward it.")


# --- Documenti e scorte ------------------------------------------------------------------------

func _documento(nome: String, ep: int, invito: String, titolo: String, testo: String, flag := "") -> void:
	var p := _appoggia(st.punto(nome, ep), ep)
	usabile(p + Vector3(0, .15, 0), Vector3(.7, .5, .7), ep,
			func(): return invito,
			func():
				if flag != "":
					archivio.set(flag, true)
				documento.mostra_documento(titolo, testo))
	# Un foglio dove il guscio indica il documento, se non è su un tabellone o a parete.
	var foglio := blocco(p + Vector3(0, .004, 0), Vector3(.21, .004, .29), _mat(Color("#e8e0c8"), .9), ep, false)
	foglio.rotation_degrees.y = p.x * 23.0


func _allestisci_documenti() -> void:
	_documento("R_doc_avviso", PRIMA, "Read the lockdown notice", "Halden Cross / notice", ARCHIVIO.AVVISO, "avviso")
	_documento("R_doc_turni", PRIMA, "Read the staff roster", "Halden Cross / staff roster", ARCHIVIO.TURNI, "turni")
	_documento("R_doc_pompe", PRIMA, "Read the pump log", "Pump room / log", ARCHIVIO.POMPE, "pompe")
	_documento("R_doc_02a", DOPO, "Read the torn page", "Attempt 02 / torn page", ARCHIVIO.NOTA_02A, "nota_02a")
	_documento("R_doc_02b", DOPO, "Read the note on the shelf", "Attempt 02 / store room", ARCHIVIO.NOTA_02B, "nota_02b")
	_documento("R_doc_02c", DOPO, "Read the note by the map", "Attempt 02 / signal cabin", ARCHIVIO.NOTA_02, "nota_02")
	# L'ordine del cordone è appeso al cordone stesso; il registro dei segnali al banco.
	var cordone := st.trasformazione("A_cordon_gate_1", PRIMA)
	usabile(cordone.origin + cordone.basis.orthonormalized() * Vector3(1.9, 1.2, .5), Vector3(.8, .8, .6), PRIMA,
			func(): return "Read the cordon order",
			func():
				archivio.ordine = true
				documento.mostra_documento("Temporal Operations / cordon order 7-S", ARCHIVIO.ORDINE))
	usabile(Vector3(17.75, -12.54, -127.15), Vector3(.5, .7, 1.1), PRIMA,
			func(): return "Read the train register",
			func():
				archivio.bacheca = true
				documento.mostra_documento("Signal cabin 4 / Line S", ARCHIVIO.BACHECA))
	usabile(st.punto("A_departure_board_1", PRIMA) + Vector3(0, -1.3, .3), Vector3(2.4, .7, .6), PRIMA,
			func(): return "Read the departure board",
			func(): documento.mostra_documento("Halden Cross / departures", ARCHIVIO.PARTENZE))


## Scorte dagli empty `R_<tipo>_<n>`: se il punto c'è in tutte e due le epoche è una scorta
## sola, comune; altrimenti esiste solo nella sua epoca.
func _allestisci_risorse() -> void:
	var fatti := {}
	var messi: Array[Vector3] = []
	for ep in [PRIMA, DOPO]:
		for nome in st.nomi("R_", ep):
			if nome.begins_with("R_doc") or fatti.has(nome):
				continue
			fatti[nome] = true
			var quando: int = COMUNE if st.ha(nome, 1 - ep) else ep
			var punto: Vector3 = st.punto(nome, ep)
			# Due scorte nello stesso punto (la cabina segnali): una accanto all'altra, non una sopra l'altra.
			for altro in messi:
				if Vector2(altro.x - punto.x, altro.z - punto.z).length() < .5:
					punto.x += .55
			messi.append(punto)
			var p := _appoggia(punto, quando)
			if nome.begins_with("R_9mm"):
				_risorsa(p, quando, 9, 0)
			elif nome.begins_with("R_shells"):
				_risorsa(p, quando, 0, 0, false, Callable(), 5)
			elif nome.begins_with("R_med"):
				_risorsa(p, quando, 0, 30)


# --- Creature ----------------------------------------------------------------------------------

func _popola() -> void:
	var scene := {}
	for k: StringName in CREATURE:
		scene[k] = load(CREATURE[k])
	for nome in st.nomi("E_", DOPO):
		if nome in DOPO_SCARICO:
			continue
		var tipo := StringName(nome.split("_")[1])
		var n := _nemico(scene[tipo], nome, {&"base": 3.0, &"eco": 3.5, &"custode": 2.2}[tipo])
		if tipo == &"eco":
			n.rendi_eco()
		elif tipo == &"custode":
			n.rendi_custode()


func _nemico(scena: PackedScene, nome: String, velocita: float) -> CharacterBody3D:
	var giro: Array = st.ronde[DOPO].get(nome, [])
	if giro.is_empty():
		giro = [st.punto(nome, DOPO)]
	if giro.size() == 1:
		giro.append(giro[0] + Vector3(.5, 0, 0))
	var confini := Rect2(Vector2(giro[0].x, giro[0].z), Vector2.ZERO)
	for q: Vector3 in giro:
		confini = confini.expand(Vector2(q.x, q.z))
	confini = confini.grow(5.0)
	var punti: Array = []
	for q: Vector3 in giro:
		punti.append(q + Vector3(0, .05, 0))
	return _crea_nemico(scena, punti, confini, velocita)


# --- Ciclo ------------------------------------------------------------------------------------

func _process(dt: float) -> void:
	st.scorri_gradini(dt)
	if giocatore == null:
		return
	# Il cielo si vede solo dalla strada e dalla prima rampa della scala d'ingresso.
	# Il cielo si vede dalla strada, dalla scala d'ingresso e dal fondo della scala, nell'atrio
	# (guardando su): più in là, sottoterra, lo sfondo è buio.
	st.sfondo(giocatore.position.y < -6.0 or giocatore.position.z < -16.0)
	# Sotto, nel Dopo, senza torcia: lo si dice una volta.
	if not _detto_torcia and epoca == DOPO and giocatore.position.y < -4.0 and not giocatore.torcia.visible \
			and giocatore.torcia_disponibile and attivo:
		_detto_torcia = true
		hud.messaggio("Pitch black down here. [F] torch.", 5.0)
	# Il rumore della pioggia solo in strada, nel Dopo.
	var piove := not nel_bunker and epoca == DOPO
	if piove != _piove_qui and suoni:
		_piove_qui = piove
		suoni.pioggia(piove, 1.2)
	if in_viaggio:
		return
	avviso = maxf(avviso - dt, 0.0)
	var p := giocatore.position
	for k: StringName in PUNTI_RIPRESA:
		if p.distance_to(riprese[k]) < 3.0:
			_segna_ripresa(k)
	_cadute(p)
	_risalite()
	_avvisi(p)
	_udito_eco()
	_treno(p)
	# Partito il treno, l'obiettivo resta spento per tutto il viaggio (viaggio.gd lo nasconde).
	if in_viaggio:
		return
	_aggiorna_ui()


func _cadute(p: Vector3) -> void:
	if vita.e_morto:
		return
	for k: String in CADUTE:
		for ep in [PRIMA, DOPO]:
			if st.ha(k, ep) and epoca == ep and st.dentro(k, p, ep):
				if k == "K_hole":
					archivio.buca_vista = true
					hud.messaggio("You climb back out of the flooded basement. Cross this stretch in BEFORE.", 5.0)
				elif k == "K_escalator_gap":
					archivio.vuoto_visto = true
					hud.messaggio("The run is broken here in AFTER. In BEFORE the steps are still there.", 5.0)
				else:
					hud.messaggio("You haul yourself out of the sump.", 4.0)
				invulnerabile = 0.0
				ferisci_giocatore(15)
				# Se la caduta uccide, decide la morte (checkpoint): niente rinascita che la annulla.
				if not vita.e_morto:
					giocatore.rinasci(to_global(st.punto(CADUTE[k]) + Vector3(0, .05, 0)))
				return
	if p.y < -22.0:
		_riparti()


func _avvisi(p: Vector3) -> void:
	if avviso > 0.0 or epoca != DOPO:
		return
	var buca := st.rettangolo("K_hole", DOPO)
	var vuoto := st.rettangolo("K_escalator_gap", DOPO)
	if p.y > -5.5 and p.y < -4.0 and p.z < buca.end.y + 1.6 and p.z > buca.end.y - .2:
		archivio.buca_vista = true
		avviso = 6.0
		hud.messaggio("The floor has caved in. Hold [Q]: in BEFORE it is still there.", 5.0)
	elif p.x > vuoto.position.x - .4 and p.x < vuoto.end.x + .4 and p.z < vuoto.end.y + 2.0 and p.z > vuoto.end.y - .2 and p.y > -9.0:
		archivio.vuoto_visto = true
		avviso = 6.0
		hud.messaggio("The escalator is broken ahead. Shift on the edge, cross in BEFORE, shift back before the cordon.", 6.0)
	elif st.allagamento and p.distance_to(st.punto("P_hint_water")) < 2.2:
		archivio.acqua_vista = true
		avviso = 6.0
		hud.messaggio("Too deep to wade. The pump room is at the west end of the corridor.", 5.0)


## Le Eco cacciano dai rumori: la corsa le attira da più lontano di un passo.
func _udito_eco() -> void:
	if epoca != DOPO:
		return
	var corsa := Vector2(giocatore.velocity.x, giocatore.velocity.z).length() > 5.0
	var raggio_udito := 16.0 if corsa else 6.5
	for n in nemici:
		if n.viva and n.has_meta("eco") and n.global_position.distance_to(giocatore.global_position) < raggio_udito:
			n.senti(giocatore.global_position)


## Nel Prima si sale da qualunque porta di qualunque carrozza: il viaggio parte appena si è
## oltre la soglia (dentro la cassa), dalla porta più vicina.
func _treno(p: Vector3) -> void:
	if epoca != PRIMA:
		return
	var carrozza: Node3D = null
	for c: Node3D in st.carrozze:
		var q := c.transform.affine_inverse() * p
		# La cassa: larga 2,56 m (le porte sul fianco a x 1,278), lunga 17 m, pavimento a 1 m.
		if absf(q.x) < 1.05 and absf(q.z) < 8.2 and q.y > .6 and q.y < 2.4:
			carrozza = c
			break
	if carrozza == null:
		return
	if not archivio.cancello:
		if avviso <= 0.0:
			avviso = 6.0
			hud.messaggio("The special won't leave: its route isn't set. Signal Cabin 4, down the service gallery.", 5.0)
		return
	var migliore := Vector3.ZERO
	var lato := "East"
	var distanza := INF
	for fianco in ["East", "West"]:
		for vano: Vector3 in VIAGGIO.vani(carrozza, fianco):
			var d := Vector2(p.x - vano.x, p.z - vano.z).length()
			if d < distanza:
				distanza = d
				migliore = vano
				lato = fianco
	in_viaggio = true
	hud.messaggio("", 0.1)
	for n in nemici:
		n.set_physics_process(false)
	_laboratorio_nel_viaggio()
	viaggio.parti(carrozza, migliore, lato)


## Il Lab A-07 si costruisce di nascosto durante il viaggio verso l'Annex, lontano sotto il mondo: prima di ogni pezzo
## pesante le luci del treno saltano (viaggio.buio), e la galleria dura finché non è pronto. All'Annex lo si posa
## oltre il cancello del cortile e in cima alla scala prende il posto dell'Annex senza nero (annex.gd).
func _laboratorio_nel_viaggio() -> void:
	if get_tree().get_first_node_in_group("laboratorio_in_attesa"):
		return
	var scena: PackedScene
	if ResourceLoader.load_threaded_get_status(UI.SCENA_FASE5) == ResourceLoader.THREAD_LOAD_LOADED:
		scena = ResourceLoader.load_threaded_get(UI.SCENA_FASE5)
	else:
		scena = load(UI.SCENA_FASE5)
	var lab: Node3D = scena.instantiate()
	lab.name = "LaboratorioInAttesa"
	lab.add_to_group("laboratorio_in_attesa")
	lab.graduale = true
	lab.configura_ingresso({"dall_annex": true, "dall_annex_continuo": true, "epoca": DOPO})
	lab.position = Vector3(0, -3000.0, 0)
	lab.tappa.connect(viaggio.buio)
	get_tree().root.add_child(lab)
	lab.prepara_per_annex()


## Lo scambio con la Città, appena la saracinesca è crollata alle spalle di chi scende (citta.gd): il Metro si
## accende dov'è (già nell'origine) e il giocatore riprende nello stesso punto della scala coperta, spostato di
## DALLA_CITTA, con lo stesso sguardo, lo stesso passo e l'arma in pugno. Fuori, il branco sbatte sulla lamiera.
func prendi_il_posto_della_citta(stato: Dictionary, dove: Vector3, yaw: float, pitch: float, velocita: Vector3,
		torcia: bool) -> void:
	var t0 := Time.get_ticks_msec()
	remove_from_group("metro_in_attesa")
	name = "Metro"
	configura_ingresso(stato)
	epoca = epoca_iniziale
	riscalda_lanciabili = false
	visible = true
	_riaggancia_luci()
	attiva()
	giocatore.global_position = dove + DALLA_CITTA
	_arma_gia_in_mano(velocita)
	giocatore.rotation.y = yaw
	giocatore.occhio.rotation.x = pitch
	giocatore.velocity = velocita
	if giocatore.torcia and giocatore.torcia_disponibile:
		giocatore.torcia.visible = torcia
	salva_checkpoint("inizio")
	print("SCAMBIO citta -> metro: %d ms" % (Time.get_ticks_msec() - t0))
	_ombre_a_poco_a_poco()
	_dietro_la_saracinesca()
	_torna_alla_scala()
	get_tree().create_timer(4.0).timeout.connect(func() -> void:
		if is_inside_tree():
			_chiedi_il_lab())


## Le ombre delle lampade si disegnano la prima volta che si vedono: tutte insieme, allo scambio, erano quasi
## mezzo secondo. Si spengono a costruzione finita (il Metro è nascosto) e allo scambio si riaccendono una per
## fotogramma, dalla più vicina (nel buio del Dopo non si nota).
var _luci_in_ombra: Array[Light3D] = []
func _spegni_ombre() -> void:
	for n in find_children("*", "Light3D", true, false):
		var luce := n as Light3D
		if luce.shadow_enabled and not luce is DirectionalLight3D:
			luce.shadow_enabled = false
			_luci_in_ombra.append(luce)


func _ombre_a_poco_a_poco() -> void:
	var luci := _luci_in_ombra
	_luci_in_ombra = []
	if not riaccendi_ombre:
		return
	var qui := giocatore.global_position
	luci.sort_custom(func(a: Light3D, b: Light3D) -> bool:
		return a.global_position.distance_squared_to(qui) < b.global_position.distance_squared_to(qui))
	for luce in luci:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		if is_instance_valid(luce):
			luce.shadow_enabled = true


## Nato nascosto, il Metro diventa visibile allo scambio: le sue luci però restavano staccate dagli oggetti (il
## motore non le riabbinava, «indexing did not unpair geometries from light») e il Prima era buio. Spente e
## riaccese, il motore le riabbina.
func _riaggancia_luci() -> void:
	var accese: Array[Light3D] = []
	for n in find_children("*", "Light3D", true, false):
		var luce := n as Light3D
		if luce.visible:
			luce.visible = false
			accese.append(luce)
	await get_tree().process_frame
	for luce in accese:
		if is_instance_valid(luce):
			luce.visible = true


## La fine della scena della saracinesca (citta.gd, `_scendi_nella_metro`): si arriva fermi, girati verso la lamiera
## che ha appena tremato. Un attimo ad ascoltare il branco che sbatte, poi lo sguardo torna giù per la scala e
## il controllo riprende.
func _torna_alla_scala() -> void:
	attivo = false
	giocatore.velocity = Vector3.ZERO
	giocatore.scuoti(.8)
	var albero := get_tree()
	await albero.create_timer(1.1).timeout
	if not is_inside_tree():
		return
	var g := giocatore
	var yaw0 := g.rotation.y
	var tw := create_tween().set_parallel()
	tw.tween_method(func(a: float) -> void: g.rotation.y = a, yaw0, yaw0 + wrapf(0.0 - yaw0, -PI, PI), .9) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(g.occhio, "rotation:x", deg_to_rad(-12.0), .9).set_trans(Tween.TRANS_SINE) \
			.set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	if is_inside_tree():
		attivo = true


func _dietro_la_saracinesca() -> void:
	var lamiera := Vector3(0, -1.2, RACCORDO.SERRANDA_Z)
	suoni.suona("porta_urto", lamiera, 4.0)
	suoni.suona("serranda", lamiera, -4.0)
	var albero := get_tree()
	for colpo: Array in [[.9, "porta_urto", -2.0], [1.5, "porta_urto", -5.0], [1.8, "mostro_urlo", -14.0],
			[2.6, "porta_urto", -8.0], [4.2, "porta_urto", -13.0]]:
		albero.create_timer(colpo[0]).timeout.connect(func() -> void:
			if is_inside_tree() and suoni:
				suoni.suona(colpo[1], lamiera, colpo[2]))
	await albero.create_timer(2.4).timeout
	if not is_inside_tree():
		return
	sottotitoli.sequenza([
		["Halden Cross. The E-07 flickers back to life down here: whatever drank the charge stayed up on the square.", 5.2],
		["Line S runs from here to the Annex. Temporal Operations. That's where the orders came from.", 4.6],
	])


func _fine_viaggio() -> void:
	if metro_terminata:
		return
	metro_terminata = true
	var stato := stato_uscita()
	stato["epoca"] = PRIMA
	stato["next_objective"] = PROSSIMO_OBIETTIVO
	stato["note"] = {"nota_02": archivio.nota_02}
	if completato.get_connections().is_empty():
		# Prova autonoma: si passa direttamente alla stazione di arrivo.
		var arrivo: Node3D = (load(ANNEX) as PackedScene).instantiate()
		arrivo.configura_ingresso(stato)
		var albero := get_tree()
		var vecchia := albero.current_scene
		albero.root.add_child(arrivo)
		albero.current_scene = arrivo
		if vecchia == self:
			queue_free()
	else:
		completato.emit(stato)


# --- Checkpoint su disco ----------------------------------------------------------------------
#
# Il mondo resta com'è quando si riparte da un checkpoint nella stessa partita; da "Continue" il livello
# si ricostruisce da capo: i flag dell'archivio dicono che cosa è già stato fatto (saracinesca, fusibile,
# corrente, scambio 4, cancello) e `_applica_mondo()` rimette il mondo in quello stato.

func _salva_stato() -> Variant:
	var dati: Dictionary = super()
	var flag := {}
	for p in archivio.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and typeof(archivio.get(p.name)) == TYPE_BOOL:
			flag[p.name] = archivio.get(p.name)
	dati["archivio"] = flag
	dati["sotto_la_citta"] = sotto_la_citta
	return dati


func _ripristina_stato(dati: Variant) -> void:
	# La ripresa della cabina è a 4 m dal giro del Custode, che esiste solo nel Dopo: lì si riparte nel Prima
	# (gli enigmi della cabina sono nel Prima), se no si rischia di morire a ogni ripartenza.
	if dati is Dictionary and id_checkpoint() == "cabina" and int(dati.get("epoca", PRIMA)) == DOPO:
		dati = (dati as Dictionary).duplicate()
		dati["epoca"] = PRIMA
	# I flag vanno solo da falso a vero (un puzzle fatto resta fatto): si uniscono, non si sovrascrivono.
	# Ripartendo da un checkpoint nella stessa partita il mondo è già cambiato e non torna indietro.
	if dati is Dictionary and dati.get("archivio") is Dictionary:
		for k: String in dati.archivio:
			archivio.set(k, bool(archivio.get(k)) or bool(dati.archivio[k]))
	super(dati)
	_applica_mondo()


var _fusibile_montato := false


## Idempotente: la chiamano il ripristino e la fine dell'arredo (console, quadro e armadio nascono lì).
func _applica_mondo() -> void:
	if st == null:
		return
	if archivio.scarico:
		if punto_saracinesca:
			punto_saracinesca.collision_layer = 0
		if st.allagamento:
			if st.paratoia:
				st.paratoia.position.y += 1.0
			if st.volantino:
				st.volantino.rotation.z += TAU * 3.0
			_aggiorna_acqua()
	if archivio.fusibile and is_instance_valid(_portafusibili):
		if _portafusibili.get_owner():
			_portafusibili.get_owner().queue_free()
		else:
			_portafusibili.queue_free()
		if punto_fusibile:
			punto_fusibile.collision_layer = 0
	if archivio.corrente and not _luci_rele.is_empty() and not _fusibile_montato:
		_fusibile_montato = true
		for luce in _luci_rele:
			luce.visible = true
		if _sinottico:
			_sinottico.emission_energy_multiplier = .6
		var quadro: Node3D = st.quadro_fusibili[PRIMA]
		if quadro:
			st.parte("fuse_case", "FuseCarrier", Transform3D(Basis.from_euler(Vector3(PI / 2, 0, 0)),
					quadro.global_position + Vector3(0, .38, .07)), PRIMA)
		if punto_quadro:
			punto_quadro.collision_layer = 0
	if archivio.scambio4 and st.anta_armadio_linea:
		st.anta_armadio_linea.rotation.y = deg_to_rad(-105.0)
	if archivio.cancello:
		if punto_cancello and punto_cancello.collision_layer != 0:
			punto_cancello.collision_layer = 0
			st.anta_cancello.position.x -= 2.3
		if st.segnale_p2:
			st.segnale_p2.light_color = Color("#4dff7a")
		# Il quadro e la lampada del RELEASE nascono con la console, a arredo posato: si rimettono ogni volta.
		if _sinottico:
			_sinottico.albedo_texture = load("res://Game/Metro/manifesti/sinottico_fatto.png")
			_sinottico.emission_texture = _sinottico.albedo_texture
		_accendi(0, true)


# --- Obiettivi ---------------------------------------------------------------------------------

## Le tappe di Halden Cross per il menu degli obiettivi (J). La manovella dello scambio 4 compare solo
## quando si scopre che serve.
func tappe() -> Array:
	var giu: bool = archivio.scarico or giocatore.position.y < -6.0
	var lista := [
		["Get down into Halden Cross", giu],
		["Open sluice 3 in the pump room", archivio.scarico],
		["Get power back to the relays of Signal Cabin 4", archivio.corrente],
	]
	if archivio.scambio4_visto or archivio.scambio4:
		lista.append(["Crank point 4 by hand at the location cabinet", archivio.scambio4 or archivio.cancello])
	lista.append(["Set the special's route on the cabin console", archivio.cancello])
	lista.append(["Board the Line S special on platform 2", in_viaggio or metro_terminata])
	return lista


func _prossimo_obiettivo() -> String:
	var p := giocatore.position
	if in_viaggio:
		return "Line S · to the Service Annex."
	if archivio.cancello:
		if p.x > 9.0 and p.x < 19.0 and p.z < -125.0:
			return "Route set. Back through the service gallery (in AFTER) to platform 2: the gate is open."
		return "Board the Line S special on platform 2, in BEFORE."
	if p.x > 9.0 and p.x < 19.0 and p.z < -126.0:
		if not archivio.corrente:
			if archivio.fusibile:
				return "Fit the fuse carrier in the cabin's fuse board, in BEFORE."
			if archivio.senza_corrente:
				return "The relays have no fuses. They were locked in the gallery store in BEFORE: in AFTER the store has been looted."
			if epoca == DOPO:
				return "The console is dead in AFTER. Shift to BEFORE: the cabin still has its lights."
			return "Try the console of Signal Cabin 4."
		if archivio.scambio4_visto and not archivio.scambio4:
			return "Point 4 won't prove: crank it by hand at the grey location cabinet in the corridor outside the cabin, in BEFORE."
		return "Set the special's route on the console: the points from platform 2 to Line S, in order along the track, then RELEASE."
	if p.y > -2.4:
		if epoca == PRIMA:
			return "The station is shuttered in BEFORE. Shift to AFTER [Tab] to go down."
		return "Go down into Halden Cross."
	if p.y > -6.0:
		var buca := st.rettangolo("K_hole", DOPO)
		if p.z > -18.0:
			return "Get past the ticket barriers. In AFTER some of them have been torn out."
		if p.z > buca.position.y and epoca == DOPO:
			return "The floor has caved in. Cross it in BEFORE."
		if epoca == PRIMA:
			return "The escalators are grilled shut in BEFORE. Take the left run in AFTER."
		return "Take the left escalator down."
	if p.z > -55.0 and p.x > -4.0 and p.x < 4.0:
		if epoca == PRIMA:
			return "The cordon closes the foot of the escalators in BEFORE. Shift to AFTER to get past."
		return "The left run is broken halfway down: cross the gap in BEFORE, then shift back."
	if not archivio.scarico:
		if epoca == DOPO:
			return "The east corridor is flooded. Open sluice 3 in the pump room, west end, in BEFORE."
		return "Open sluice 3 in the pump room at the west end of the corridor."
	if epoca == PRIMA:
		return "The watertight door is sealed in BEFORE. In AFTER the drained corridor leads to it."
	return "Through the watertight door to signal cabin 4: the platform 2 gate is released from its console."


## L'arredo si posa con i raggi sulla collisione dei gusci: va fatto dopo il primo passo della
## fisica, quando i gusci sono già nello spazio fisico.
func _arreda() -> void:
	for pezzo in _pezzi_arredo():
		if pezzo.is_valid():
			await pezzo.call()
		else:
			await get_tree().physics_frame
	pronto = true


## L'arredo a pezzi; un Callable vuoto aspetta un passo della fisica.
func _pezzi_arredo() -> Array[Callable]:
	var pezzi: Array[Callable] = [Callable()]
	pezzi.append_array(ALLESTIMENTO.new(self).pezzi_halden(sotto_la_citta))
	# Scorte, documenti e chiave si appoggiano su quello che c'è sotto (arredo compreso).
	pezzi.append_array([Callable(), Callable(), _allestisci_documenti, _allestisci_risorse, _console, _fusibili,
			_telefoni, _armadio_linea, _atrio_macchine, _nicchie_e_vuoti,
			func() -> void: st.sole_fuori(-1.5, ["hc_s0_street", "hc_s1_entrance_stair"]),
			st.neon_prima, _applica_mondo])
	var v: RefCounted = VISSUTO.new(self)
	pezzi.append_array(v.pezzi_halden(sotto_la_citta))
	pezzi.append(func() -> void: vissuto = v)
	if sotto_la_citta:
		pezzi.append(_sgombra_strada)
		pezzi.append(_raccordo_con_la_citta)
	pezzi.append(st.libera_stampi)
	return pezzi


## Sotto la Città la strada e la scala d'ingresso di Halden Cross non ci sono: via quello che ci stava sopra
## (lampioni, scorte, rami, transenne). Ciò che sta nell'origine (contenitori, gusci) si guarda dentro.
const STRADA_SOPRA := -10.45
func _sgombra_strada() -> void:
	_sgombra(self)


func _sgombra(n: Node) -> void:
	for c in n.get_children():
		# Il giocatore c'è già quando si riparte da disco su un checkpoint della scala coperta: resta.
		if not c is Node3D or c is Marker3D or String(c.name).begins_with("hc_") or c == giocatore or c is CharacterBody3D:
			continue
		var q := (c as Node3D).global_position
		if q.is_zero_approx():
			_sgombra(c)
		elif q.z > STRADA_SOPRA and q.y > -5.6:
			c.free()


func _raccordo_con_la_citta() -> void:
	raccordo = RACCORDO.new(self, Vector3.ZERO, true)
	raccordo.costruisci(false)


## Il punto `p` portato sulla superficie sotto di sé (pavimento, banco, tavolo, cassa), entro 1,5 m.
func _appoggia(p: Vector3, ep: int) -> Vector3:
	var maschera: int = L_COMUNE | (L_EPOCA[0] | L_EPOCA[1] if ep == COMUNE else L_EPOCA[ep])
	var r := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(p + Vector3(0, .35, 0), p + Vector3(0, -1.5, 0), maschera))
	return r.position if r else p

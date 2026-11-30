extends "res://Game/Nucleo/livello_base.gd"
## Calder Square, la Fase 3: la città dove si esce dal deposito North Transfer. Stessa base dei livelli
## della Fase 1 e della Fase 2 (Game/Nucleo/livello_base.gd): HUD, sottotitoli, vita e kit, documenti,
## pausa, menu GRAPHICS, checkpoint, corpo in prima persona, filtro PSX (camera_viva.gd), creature
## della Fase 1 che vivono nel Dopo (Game/Deposito/creatura_deposito.gd).
##
## Percorso (vedi LEGGIMI.md):
##   cortile di North Transfer → Calder Road (furtività tra i mezzi del convoglio) → Station Avenue →
##   posto della Transit Police (scontro nell'atrio, corridoio crollato, chiavi, barriera antiallagamento
##   abbassata nel Prima) → Calder Square nel Dopo: l'E-07 si scarica, urlo, fuga → ingresso della Line 2.
## I marker Ingresso e Uscita sono il contratto spaziale: dall'esterno si chiama configura_ingresso()
## prima di add_child e si ascolta `completato`.

signal completato(stato: Dictionary)

const KIT := preload("res://Game/Citta/kit_citta.gd")
const STRADE := preload("res://Game/Citta/strade_citta.gd")
const PALAZZI := preload("res://Game/Citta/palazzi_citta.gd")
const PRESIDIO := preload("res://Game/Citta/presidio.gd")
const METRO := preload("res://Game/Citta/metro_citta.gd")
const RACCORDO_CITTA := preload("res://Game/Metro/raccordo_citta.gd")
const TESTI := preload("res://Game/Citta/testi_citta.gd")
const DETTAGLI := preload("res://Game/Citta/dettagli_citta.gd")
const RACCONTO := preload("res://Game/Citta/racconto_citta.gd")
const FOLLA := preload("res://Game/Citta/folla_prima.gd")
const ANIMALE := preload("res://Game/Citta/animale.gd")
const NEMICO := preload("res://Game/Deposito/creatura_deposito.gd")
const AGGUATO := preload("res://Game/Fase1/mostri/agguato.gd")
const INFEZIONE := preload("res://Game/Nucleo/infezione/infezione.gd")
const CIELO := preload("res://Game/Atmosfera/cielo.gd")
const PIOGGIA := preload("res://Game/Atmosfera/pioggia.gd")
const INTERNI := preload("res://Game/Nucleo/resa/interni.gd")
const CAMERA_VIVA := preload("res://Game/Fase1/effetti/camera_viva.gd")
const PROSSIMO_OBIETTIVO := "Sector 7 Service Annex — Line S from Halden Cross"
const COMANDI := "[WASD] move   [Shift] run   [Ctrl] crouch   [Q] lens   [Tab] shift   [E] interact   [G] throw   [V] strike   [R] reload   [F] light   [H] medkit   [J] objectives   [Esc] pause"

# --- Pianta ---------------------------------------------------------------------------------------
const P := preload("res://Game/Citta/pianta_citta.gd")
const CORTILE := P.CORTILE
const STRADA := P.STRADA
const VIALE := P.VIALE
const PRESIDIO_RECT := P.PRESIDIO
const RETRO_PRESIDIO := P.RETRO_PRESIDIO

## Punti di ripresa in ordine di avanzamento.
const RIPRESE := {
	&"cortile": Vector3(-34, .04, 9.0),
	&"strada": Vector3(-34, .04, -15.0),
	&"presidio": Vector3(33.2, .04, -44.0),
	&"corridoio": Vector3(43.5, .04, -41.5),
	&"barriera": Vector3(50.0, .04, -66.0),
}
const LIMITI_NAVIGAZIONE := AABB(Vector3(-64, -3.0, -142), Vector3(126, 8.0, 160))

var ingresso := {}
var k: KIT
var presidio: PRESIDIO
var metro: METRO
## La gente del Prima (civili, militari, agenti).
var folla: Node3D
var archivio := TESTI.new()
var nemici: Array[CharacterBody3D] = []
## Cervi e lupi del Dopo (animale.gd).
var animali: Array[CharacterBody3D] = []
## Le cacce delle creature agli animali: creatura -> {"animale", "punto"}.
var _prede := {}
## Il branco di Calder Square (l'inseguimento finale).
var branco: Array[CharacterBody3D] = []
## La creatura che urla dal relitto dell'elicottero.
var urlatrice: CharacterBody3D
var pioggia: Node3D
## La pioggia di pioggia.gd la chiede: vero sotto un tetto (posto di polizia, metro).
var nel_bunker := false
var lanciabili_per_epoca := true
var ripresa: StringName = &"cortile"
## 0 nulla, 1 cancello visto, 2 lente usata, 3 primo shift fatto.
var tutorial := 0
var chiavi := false
var barriera := false
var inseguimento := false
var fine := false
var _obiettivo := ""
var _detto := {}
var punto_cancello: Area3D


func _init() -> void:
	epoca_iniziale = DOPO
	cambio_sbloccato = true


## Stato in arrivo dalla Fase 2: epoca, salute, kit, colpi, riserva. Prima di add_child.
func configura_ingresso(stato_ingresso: Dictionary) -> void:
	ingresso = stato_ingresso.duplicate()
	epoca_iniziale = clampi(int(ingresso.get("epoca", DOPO)), PRIMA, DOPO)


func _interfaccia() -> void:
	super()
	pausa.sottotitolo_personalizzato = "CALDER SQUARE"
	var sotto := pausa.get_node_or_null("%Sottotitolo") as Label
	if sotto:
		sotto.text = "CALDER SQUARE"
	if "ora_localizzata" in hud:
		hud.ora_localizzata = PackedStringArray(["05:58 / TRANSFER DAY", "YEARS LATER"])


# --- Costruzione --------------------------------------------------------------------------------

func _costruisci() -> void:
	# Il Metro (Fase 4) si carica in un thread mentre la Città si costruisce: poi lo si costruisce sotto la piazza.
	ResourceLoader.load_threaded_request(UI.SCENA_FASE4, "", true)
	_foglie()
	_ambiente()
	k = KIT.new(self)
	STRADE.costruisci(self)
	PALAZZI.costruisci(self)
	DETTAGLI.costruisci(self)
	presidio = PRESIDIO.new(self)
	presidio.costruisci()
	metro = METRO.new(self)
	metro.costruisci()
	RACCONTO.costruisci(self)
	folla = FOLLA.new()
	add_child(folla)
	folla.costruisci(self)
	k.chiudi_lotti()
	k.libera_sorgenti()
	_semina_lanciabili()
	_allestisci_risorse()
	pioggia = PIOGGIA.new()
	pioggia.name = "Pioggia"
	add_child(pioggia)
	pioggia.costruisci(self)
	_ripari_pioggia()
	_raccogli_luci_vive()


func _foglie() -> void:
	for variante in ["Leaf", "Leaf_Overgrown", "LeafBroad", "LeafBroad_Overgrown"]:
		var foglia := ShaderMaterial.new()
		foglia.shader = preload("res://Overgrown/runtime/leaf_wind.gdshader")
		for canale in ["BaseColor", "Normal", "Roughness", "AO"]:
			var nome: String = "albedo" if canale == "BaseColor" else canale.to_lower()
			foglia.set_shader_parameter("leaf_" + nome,
					load("res://Overgrown/runtime/%s_%s.png" % [variante, canale]))
		foglie[variante] = foglia


## Cielo e luce delle due epoche. PRIMA: l'alba delle 05:58 del giorno del trasferimento, la città in
## evacuazione. DOPO: anni dopo, cielo coperto, pioggia, nebbia verdastra.
func _ambiente() -> void:
	for e in [PRIMA, DOPO]:
		var env := CIELO.ambiente(e)
		env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
		# Nebbia che si deposita in basso (altezza) e nebbia volumetrica: foschia dell'alba nel Prima,
		# bruma fitta e cupa tra i palazzi nel Dopo.
		env.volumetric_fog_enabled = true
		env.volumetric_fog_anisotropy = .35
		env.volumetric_fog_length = 90.0
		if e == PRIMA:
			env.fog_density = .0045
			env.fog_height = 1.0
			env.fog_height_density = .012
			env.volumetric_fog_density = .0035
			env.volumetric_fog_albedo = Color("#e9dccb")
			env.tonemap_exposure = 1.05
		else:
			env.fog_density = .0095
			env.fog_light_color = Color("#5f6d66")
			env.fog_height = .8
			env.fog_height_density = .045
			env.volumetric_fog_density = .016
			env.volumetric_fog_albedo = Color("#9aa69f")
			env.ambient_light_energy = maxf(env.ambient_light_energy * .7, .2)
			env.tonemap_exposure = 1.08
			env.adjustment_saturation = .78
			env.adjustment_contrast = 1.14
		ambienti.append(env)
	sole = DirectionalLight3D.new()
	sole.name = "Sole"
	sole.shadow_enabled = true
	sole.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sole.directional_shadow_max_distance = 90.0
	sole.shadow_bias = .04
	sole.shadow_normal_bias = 1.2
	add_child(sole)
	CIELO.imposta_sole(sole, epoca_iniziale)


## Dove non piove: dentro il posto di polizia, la farmacia e le scale della metro.
func _ripari_pioggia() -> void:
	var ripari: Array[AABB] = [
		AABB(Vector3(30.6, -.5, -75.6), Vector3(29.0, 5.2, 43.0)),
		AABB(Vector3(-27.0, -.5, -41.5), Vector3(6.0, 4.0, 9.4)),
		AABB(Vector3(-2.6, -3.0, -142.0), Vector3(5.2, 3.2, 18.6)),
	]
	pioggia.ripari = ripari
	var mat := (pioggia.gocce.mesh as QuadMesh).material as ShaderMaterial
	var minimi := PackedVector3Array()
	var massimi := PackedVector3Array()
	for v in ripari:
		minimi.append(v.position)
		massimi.append(v.end)
	mat.set_shader_parameter("ripari", ripari.size())
	mat.set_shader_parameter("ripari_min", minimi)
	mat.set_shader_parameter("ripari_max", massimi)


## Solo per provare: `-- --partenza=piazza` (o un'altra chiave) fa partire il giocatore lì invece che nel cortile.
const PARTENZE := {
	"piazza": [Vector3(0, .04, -81.0), 0.0],
	"viale": [Vector3(20, .04, -30.0), 0.0],
	"presidio": [Vector3(24, .04, -44.0), -90.0],
}


func _prepara_giocatore(g: CharacterBody3D) -> void:
	g.position = ($Ingresso as Marker3D).position
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--partenza=") and PARTENZE.has(a.trim_prefix("--partenza=")):
			var partenza: Array = PARTENZE[a.trim_prefix("--partenza=")]
			g.position = partenza[0]
			g.rotation.y = deg_to_rad(partenza[1])
	g.pistola_iniziale = true
	g.torcia_disponibile = true


func _dopo_costruzione() -> void:
	suoni.pioggia(true, .5)
	var arma: Node = giocatore.arma
	arma.colpi = clampi(int(ingresso.get("colpi", 8)), 0, 8)
	arma.riserva = maxi(0, int(ingresso.get("riserva", 16)))
	arma.munizioni_cambiate.emit(arma.colpi, arma.riserva)
	arma.colpo_esploso.connect(_sparo)
	vita.punti = clampf(float(ingresso.get("salute", vita.MASSIMO)), 1.0, vita.MASSIMO)
	vita.kit = maxi(0, int(ingresso.get("kit", 1)))
	hud_vita.imposta_vita(vita.punti / vita.MASSIMO, vita.kit)
	applica_ingresso_extra(ingresso)
	_popola()
	_popola_animali()
	lanciabili.posa_tutti()
	_cuoci_navigazione()
	_semina_infezione()
	INTERNI.occhio_adattivo(giocatore.occhio)
	INTERNI.contrasto(ambienti)
	INTERNI.qualita_interna(ambienti)
	var camera_viva: Node = CAMERA_VIVA.new()
	camera_viva.livello = self
	camera_viva.name = "CameraViva"
	add_child(camera_viva)
	imposta_epoca(epoca)
	hud.mostra_aiuto("[Click] capture mouse   [J] notes")
	_aggiorna_ui()
	# Arrivo dal deposito: si entra dal nero della porta antincendio.
	if ingresso.get("dal_deposito", false):
		hud_vita.nero_subito()
		hud_vita.dissolvi_da_nero(1.8)
	if not caricando:
		sottotitoli.sequenza(TESTI.ARRIVO)
	_metro_sotto_la_piazza.call_deferred()


## Halden Cross (la Fase 4, Game/Metro) sta davvero sotto Calder Square: la scala della Line 2 scende nel suo atrio
## biglietti. Lo si costruisce spento e nascosto, a fette di pochi millisecondi mentre si gioca (metro.gd,
## `_costruisci_a_tappe`); quando si scende sotto la saracinesca, il Metro prende il posto della Città
## (`_scendi_nella_metro`). Se si lascia la Città in un altro modo (titolo, prove), il Metro in attesa se ne va.
var metro_sotto: Node3D
## Le prove lo spengono per misurare la Città da sola (Game/Prove/prova_metro_sotto.gd).
static var con_metro_sotto := true
func _metro_sotto_la_piazza() -> void:
	if not is_inside_tree() or metro_sotto or not con_metro_sotto:
		return
	var albero := get_tree()
	while ResourceLoader.load_threaded_get_status(UI.SCENA_FASE4) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await albero.process_frame
	if not is_inside_tree() or fine:
		return
	var scena: PackedScene
	if ResourceLoader.load_threaded_get_status(UI.SCENA_FASE4) == ResourceLoader.THREAD_LOAD_LOADED:
		scena = ResourceLoader.load_threaded_get(UI.SCENA_FASE4)
	else:
		scena = load(UI.SCENA_FASE4)
	var m: Node3D = scena.instantiate()
	m.name = "MetroInAttesa"
	m.add_to_group("metro_in_attesa")
	m.graduale = true
	m.configura_ingresso({"dalla_citta": true, "sotto_la_citta": true, "epoca": DOPO})
	metro_sotto = m
	tree_exiting.connect(func() -> void:
		if is_instance_valid(m) and m.is_in_group("metro_in_attesa"):
			m.queue_free())
	albero.root.add_child(m)


## Navigazione delle creature sulla geometria comune e del Dopo (celle da 0,25 m: la zona è grande).
## Calder Square nel Dopo (Game/Nucleo/infezione/infezione.gd): la tana del branco attorno al relitto
## dell'elicottero ha preso il salice accanto. Carne a terra, uova tra le radici, la carne che sale sul
## tronco a spirale, le foglie malate. Fuori dalla via della fuga finale.
var infezione: RefCounted
func _semina_infezione() -> void:
	for i in 2:
		await get_tree().physics_frame
	var inf := INFEZIONE.new(self, self, DOPO, 11201)
	var salice := to_global(Vector3(46, 0, -100))
	inf.contagia(self, salice + Vector3(0, 2.0, 0), 7.0, [salice], .55)
	inf.nido(to_global(Vector3(43.4, 0, -102.2)), 1.0, 4)
	inf.tana(to_global(Vector3(46.0, 0, -104.4)), Vector3.UP, 2.4, true, false)
	inf.chiazza(to_global(Vector3(45.0, 0, -105.5)), Vector3.UP, 3.0)
	inf.chiazza(to_global(Vector3(47.6, 0, -108.0)), Vector3.UP, 2.4)
	for k in 4:
		var a := k * 1.7
		inf.vena(salice + Vector3(cos(a), 0, sin(a)) * .7, Vector3.UP, Vector3(cos(a), 0, sin(a)), 2.6, .045)
	# La diffusione: dentro il posto della Transit Police la tana, fuori segni sui muri e a terra (poco: la
	# città si vede tutta insieme).
	var o := to_global(Vector3.ZERO)
	var pulito := [[salice, 3.0], [to_global(($Ingresso as Marker3D).position), 5.0]]
	inf.diffondi(AABB(o + Vector3(P.PRESIDIO.position.x, 0, P.PRESIDIO.position.y), Vector3(P.PRESIDIO.size.x, 3.6, P.PRESIDIO.size.y)), .05, pulito)
	inf.diffondi(AABB(o + Vector3(P.PIAZZA.position.x, 0, P.PIAZZA.position.y), Vector3(P.PIAZZA.size.x, 4.0, P.PIAZZA.size.y)), .006, pulito)
	inf.diffondi(AABB(o + Vector3(P.STRADA_X.x, 0, P.STRADA.y), Vector3(P.STRADA_X.y - P.STRADA_X.x, 4.0, P.STRADA.x - P.STRADA.y)), .008, pulito)
	infezione = inf


func _cuoci_navigazione() -> void:
	var mappa := get_world_3d().navigation_map
	NavigationServer3D.map_set_cell_size(mappa, .25)
	NavigationServer3D.map_set_cell_height(mappa, .1)
	var nav := NavigationMesh.new()
	nav.cell_size = .25
	nav.cell_height = .1
	nav.agent_radius = .25
	nav.agent_height = 1.5
	nav.agent_max_climb = .4
	nav.agent_max_slope = 42.0
	nav.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav.geometry_collision_mask = L_COMUNE | L_EPOCA[DOPO]
	nav.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	nav.filter_baking_aabb = LIMITI_NAVIGAZIONE
	var regione := NavigationRegion3D.new()
	regione.name = "Navigazione"
	add_child(regione)
	var dati := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nav, dati, self)
	var riferimento: WeakRef = weakref(regione)
	NavigationServer3D.bake_from_source_geometry_data_async(nav, dati, func() -> void:
		var viva: NavigationRegion3D = riferimento.get_ref()
		if viva:
			viva.set_deferred("navigation_mesh", nav))


func imposta_epoca(e: int) -> void:
	super(e)
	CIELO.imposta_sole(sole, e)
	for n in nemici:
		if is_instance_valid(n):
			n.presente(e == DOPO)
	for a in animali:
		if is_instance_valid(a):
			a.presente(e == DOPO)
	if metro:
		metro.imposta_epoca(e)


## Le creature vivono nel Dopo: il giocatore nel Prima è fuori dalla loro portata (mostro.gd).
func fuori_portata(_creatura: Node) -> bool:
	return epoca != DOPO


func rumore(punto: Vector3, raggio: float) -> int:
	if epoca != DOPO:
		return 0
	return super(punto, raggio)


func ostacoli_epoca(e: int) -> int:
	return L_NEMICI if e == DOPO else 0


func puo_cambiare() -> bool:
	return cambio_sbloccato and not fine


func cambio_negato() -> void:
	if inseguimento:
		messaggio("The E-07 is dead. Something under the square is drinking the charge.")
	else:
		super()


func inizia() -> void:
	if not iniziato:
		iniziato = true
		hud.mostra_aiuto(COMANDI)


func mostra_azione(azione: String) -> void:
	hud.mostra_azione("" if azione.is_empty() else ("[E] " + azione if not azione.begins_with("[") else azione))


func messaggio(testo: String) -> void:
	if testo.begins_with("Nell'altra"):
		testo = "A solid object blocks the shift here."
	hud.messaggio(testo)


# --- Ogni fotogramma ------------------------------------------------------------------------------

func _process(_dt: float) -> void:
	if giocatore == null or fine:
		return
	var p := giocatore.position
	nel_bunker = PRESIDIO_RECT.has_point(Vector2(p.x, p.z)) and p.x > 30.6 or p.y < -.8
	_aggiorna_tutorial(p)
	if p.z < -9.0 and p.z > -32.0 and epoca == DOPO:
		_segna_ripresa(&"strada")
	if presidio.dentro(p):
		_segna_ripresa(&"presidio")
		_di_una_volta("presidio", TESTI.ATRIO)
	if p.x > 42.0 and p.x < 45.2 and p.z < -38.0 and epoca == PRIMA and p.z > -56.0:
		_segna_ripresa(&"corridoio")
	if epoca == DOPO and p.x > VIALE.x and p.x < VIALE.y and p.z < -42.0 and p.z > -50.0:
		_di_una_volta("voragine", TESTI.VORAGINE)
	if epoca == DOPO and p.z < -86.0 and not barriera:
		_di_una_volta("piazza_senza_barriera", TESTI.PIAZZA_ALLAGATA)
	# L'inseguimento: barriera abbassata, nel Dopo, fuori dal retro del posto di polizia.
	if barriera and not inseguimento and epoca == DOPO and p.z < RETRO_PRESIDIO.z - .8:
		_avvia_inseguimento()
	metro.processa(_dt)
	_predazione()
	_sorveglia_ronde(_dt)
	_nascondigli(_dt)
	_vita_racconto(_dt)
	var al_coperto := nel_bunker
	if suoni and suoni.interno != al_coperto:
		suoni.imposta_interno(al_coperto)
	if metro.arrivato(p):
		_fine_fase()
		return
	if p.y < -3.4 and not metro.sulle_scale(p):
		_riparti()
	_aggiorna_ui()


func _aggiorna_tutorial(p: Vector3) -> void:
	var nel_cortile := CORTILE.has_point(Vector2(p.x, p.z))
	match tutorial:
		0:
			if epoca == PRIMA:
				tutorial = 3
			elif nel_cortile and p.z < -2.0:
				tutorial = 1
				hud.messaggio("The yard gate is crushed under a truck. Hold [Q] to look into BEFORE.", 6.0)
		1:
			if epoca == PRIMA:
				tutorial = 3
			elif giocatore.lente_rect.visible:
				tutorial = 2
				hud.messaggio("In BEFORE the gate stands open. Press [Tab] to shift.", 6.0)
		2:
			if epoca == PRIMA:
				tutorial = 3
				hud.messaggio("BEFORE · 05:58, transfer day. The city is being evacuated.", 5.0)


func _di_una_volta(chiave: String, righe: Array) -> void:
	if _detto.has(chiave):
		return
	_detto[chiave] = true
	sottotitoli.sequenza(righe)


func _aggiorna_ui() -> void:
	var testo := _prossimo_obiettivo()
	if testo != _obiettivo:
		_obiettivo = testo
		sottotitoli.obiettivo(testo)


func _prossimo_obiettivo() -> String:
	var p := giocatore.position
	if fine:
		return ""
	if inseguimento:
		return "RUN. Halden Cross station — the Line 2 entrance — is on the north side of the square."
	if barriera:
		if presidio.dentro(p):
			return "Leave by the rear door onto Calder Square and reach Halden Cross station (Line 2)."
		if epoca == PRIMA:
			return "The square is fenced off in BEFORE. Shift to AFTER [Tab]."
		return "Reach Halden Cross station (Line 2) on the north side of Calder Square."
	if CORTILE.has_point(Vector2(p.x, p.z)):
		if epoca == DOPO:
			return "The yard gate is blocked. Hold [Q] to see BEFORE, then [Tab] to shift."
		return "Go out through the open gate onto Calder Road."
	if p.z > STRADA.y and p.z < STRADA.x:
		if epoca == PRIMA:
			return "The evacuation pens close Calder Road in BEFORE. Shift back to AFTER [Tab] to cross it."
		return "Cross Calder Road east to Station Avenue. Stay low [Ctrl] between the buses; [G] throws a bottle."
	if p.x > VIALE.x and p.x < VIALE.y and p.z < STRADA.y and p.z > -76.0:
		if epoca == PRIMA:
			return "The checkpoint closes the avenue in BEFORE. Shift to AFTER."
		return "Get into the Line 2 Transit Police post, east side of Station Avenue."
	if presidio.dentro(p):
		if not presidio.corridoio_superato(p):
			if epoca == DOPO and presidio.nel_corridoio_sud(p):
				return "The corridor has caved in. Hold [Q] to look into BEFORE, then shift."
			if epoca == PRIMA and not presidio.nel_corridoio(p):
				return "The staff door is locked in BEFORE. Shift to AFTER to get through."
			return "Find a way through the post. The staff corridor is behind the east door of the lobby."
		if not chiavi:
			return "Find the Line 2 keys in the duty sergeant's office."
		return "Drop the Calder Square flood barrier from the flood control room, at the north end of the corridor."
	if p.z < -76.0 and not barriera:
		return "Line 2 is flooded in AFTER. The barrier control is inside the Transit Police post."
	return "Head for Halden Cross station (Line 2), north of Calder Square."


# --- Riprese e checkpoint -------------------------------------------------------------------------

## Avanza il punto di ripresa (solo in avanti) e salva lì il checkpoint.
func _segna_ripresa(nome: StringName) -> void:
	var ordine := RIPRESE.keys()
	if ordine.find(nome) <= ordine.find(ripresa):
		return
	ripresa = nome
	salva_checkpoint(String(nome))
	if not _checkpoint.is_empty():
		_checkpoint.posizione = to_global(RIPRESE[nome])
		if nome == &"barriera" or nome == &"corridoio":
			_checkpoint.livello = _salva_stato()
			_checkpoint.livello.epoca = PRIMA


func _salva_stato() -> Variant:
	return {"epoca": epoca, "chiavi": chiavi, "barriera": barriera, "presidio": presidio.salva(),
			"metro": metro.salva(), "detto": _detto.duplicate()}


## Si riparte dall'ultimo punto: il mondo resta com'è, le creature vive tornano al loro giro,
## l'inseguimento ricomincia da capo (l'E-07 ha di nuovo carica).
func _ripristina_stato(dati: Variant) -> void:
	inseguimento = false
	cambio_sbloccato = true
	for n in branco:
		if is_instance_valid(n):
			n.ostinata = false
	if dati is Dictionary:
		chiavi = dati.get("chiavi", chiavi)
		barriera = dati.get("barriera", barriera)
		presidio.ripristina(dati.get("presidio", {}))
		metro.ripristina(dati.get("metro", {}))
		_detto = (dati.get("detto", _detto) as Dictionary).duplicate()
		if dati.has("epoca"):
			imposta_epoca(int(dati.epoca))
	for n in nemici:
		if is_instance_valid(n):
			n.rimetti()
	for a in animali:
		if is_instance_valid(a):
			a.rimetti()
	_prede.clear()
	var arma: Node = giocatore.arma
	arma.colpi = maxi(arma.colpi, 4)
	arma.riserva = maxi(arma.riserva, 8)
	arma.munizioni_cambiate.emit(arma.colpi, arma.riserva)


## Caduta nella voragine o fuori dal mondo: si torna all'ultimo punto di ripresa.
func _riparti() -> void:
	if _checkpoint.is_empty():
		salva_checkpoint("cortile")
		_checkpoint.posizione = to_global(RIPRESE[&"cortile"])
	ripristina_checkpoint()
	hud.messaggio("You come to again.", 4.0)


# --- Oggetti chiave (dal presidio) -----------------------------------------------------------------

func prendi_chiavi() -> void:
	if chiavi:
		return
	chiavi = true
	hud.aggiungi_oggetto("chiavi", "Line 2 key ring")
	suoni.suona("raccogli")
	sottotitoli.sequenza(TESTI.CHIAVI)


func abbassa_barriera() -> void:
	if barriera:
		return
	barriera = true
	metro.barriera_abbassata()
	suoni.suona("leva")
	sottotitoli.sequenza(TESTI.BARRIERA)
	_segna_ripresa(&"barriera")


# --- Inseguimento e fine --------------------------------------------------------------------------

## L'E-07 si scarica appena si torna nel Dopo in piazza; il suo lamento sveglia il branco.
func _avvia_inseguimento() -> void:
	inseguimento = true
	cambio_sbloccato = false
	if giocatore.arma:
		giocatore.arma.dispositivo_scarico()
	hud.messaggio("The E-07 screen gutters out. No charge — no way back to BEFORE.", 5.0)
	sottotitoli.sequenza(TESTI.INSEGUIMENTO)
	# Il branco si sveglia: «Run, run, run».
	get_tree().create_timer(3.0).timeout.connect(func() -> void:
		if versi and inseguimento:
			versi.di("run", 1.0, true))
	# Il branco caccia a copione fino alla metro: sa sempre dov'è (le altre creature no: mostro.ostinata).
	for n in branco:
		if is_instance_valid(n):
			n.ostinata = true
	if urlatrice and is_instance_valid(urlatrice) and urlatrice.e_viva():
		urlatrice.risveglia(true)
	get_tree().create_timer(1.1).timeout.connect(func() -> void:
		if not inseguimento:
			return
		for n in branco:
			if is_instance_valid(n) and n.e_viva() and n != urlatrice:
				n.vista = maxf(n.vista, 40.0)
				n.risveglia(randf() < .5))


func _fine_fase() -> void:
	if fine:
		return
	fine = true
	attivo = false
	pausa.abilitata = false
	sottotitoli.obiettivo("")
	sottotitoli.interrompi()
	for n in nemici:
		if is_instance_valid(n):
			n.set_physics_process(false)
	if suoni:
		suoni.attenua_ambiente(-14.0, 1.6)
	var uscita := {"epoca": epoca, "salute": vita.punti, "kit": vita.kit,
			"colpi": giocatore.arma.colpi, "riserva": giocatore.arma.riserva,
			"next_objective": PROSSIMO_OBIETTIVO}
	uscita.merge(stato_extra())
	completato.emit(uscita)
	if not completato.get_connections().is_empty():
		return
	if is_instance_valid(metro_sotto):
		_scendi_nella_metro(uscita)
		return
	# Senza un raccordo che ascolta (il gioco di oggi): nero e giù nella metro, la Fase 4 (Halden Cross, di
	# Pietro: Game/Metro), con vita, kit, armi e materiali di adesso, senza schermate in mezzo.
	hud_vita.nero(1.6)
	await get_tree().create_timer(1.7).timeout
	await sottotitoli.sequenza(TESTI.FINE)
	if not is_inside_tree():
		return
	uscita["dalla_citta"] = true
	uscita["epoca"] = DOPO
	var metro_fase4: Node = load(UI.SCENA_FASE4).instantiate()
	metro_fase4.configura_ingresso(uscita)
	var albero := get_tree()
	albero.root.add_child(metro_fase4)
	albero.current_scene = metro_fase4
	queue_free()


## Oltre la soglia del portale la saracinesca arrugginita del Dopo crolla alle spalle di chi scende; appena è
## giù, il Metro costruito sotto la piazza prende il posto della Città: stesso punto della scala, stesso passo.
## La luce del giorno se ne va con la lamiera, il branco resta fuori. Se il Metro non ha ancora finito di
## costruirsi (si è corsi giù appena arrivati), lo finisce subito, nel buio della saracinesca chiusa.
func _scendi_nella_metro(uscita: Dictionary) -> void:
	var lamiera: Vector3 = metro.testa + Vector3(0, -1.2, RACCORDO_CITTA.SERRANDA_Z)
	var g0 := giocatore
	# Una scena breve (il controllo è fermo da `_fine_fase`): lo stridio della lamiera, ci si gira di scatto
	# verso il portale e la saracinesca crolla davanti agli occhi; la camera trema all'urto.
	suoni.suona("serranda", lamiera, 2.0)
	var gira := create_tween().set_parallel()
	var yaw0 := g0.rotation.y
	var verso_portale := yaw0 + wrapf(PI - yaw0, -PI, PI)
	gira.tween_method(func(a: float) -> void: g0.rotation.y = a, yaw0, verso_portale, .42) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	gira.tween_property(g0.occhio, "rotation:x", deg_to_rad(6.0), .42).set_trans(Tween.TRANS_CUBIC) \
			.set_ease(Tween.EASE_OUT)
	var albero := get_tree()
	await albero.create_timer(.24).timeout
	var chiusa := [false]
	metro.raccordo.cala(.32, func() -> void:
		chiusa[0] = true
		g0.scuoti(1.0))
	while not chiusa[0]:
		await albero.process_frame
	await albero.create_timer(.1).timeout
	var al_buio := false
	if not metro_sotto.pronto:
		al_buio = true
		hud_vita.nero(.2)
		metro_sotto.costruzione_immediata = true
		while is_instance_valid(metro_sotto) and not metro_sotto.pronto:
			await albero.process_frame
	if not is_inside_tree() or not is_instance_valid(metro_sotto):
		return
	uscita["dalla_citta"] = true
	uscita["sotto_la_citta"] = true
	uscita["epoca"] = DOPO
	var m := metro_sotto
	metro_sotto = null
	var g := giocatore
	m.prendi_il_posto_della_citta(uscita, g.global_position, g.rotation.y, g.occhio.rotation.x, g.velocity,
			g.torcia.visible)
	if al_buio:
		m.hud_vita.nero_subito()
		m.hud_vita.dissolvi_da_nero(1.2)
	albero.current_scene = m
	_smonta_a_fette()


## Dopo lo scambio la Città se ne va: nascosta e spenta subito, liberata a pezzi nei fotogrammi seguenti (tutta
## in un colpo erano più di mezzo secondo di fermo, proprio mentre si scende nella metro).
func _smonta_a_fette() -> void:
	visible = false
	# I corpi escono dalla fisica man mano che si liberano: tutti insieme era un terzo di secondo di fermo.
	# Si spengono anche i nodi che girano sempre (interfaccia, camera, folla): cercherebbero il giocatore che se ne
	# va a pezzi.
	for n in find_children("*", "", true, false):
		if n is CollisionObject3D:
			(n as CollisionObject3D).disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
		if n.process_mode != Node.PROCESS_MODE_INHERIT:
			n.process_mode = Node.PROCESS_MODE_DISABLED
	process_mode = Node.PROCESS_MODE_DISABLED
	for strato in find_children("*", "CanvasLayer", true, false):
		(strato as CanvasLayer).visible = false
	var albero := get_tree()
	await albero.process_frame
	# Solo il mondo 3D, dal fondo dell'elenco (in ordine d'albero): ogni nodo se ne va dopo i suoi figli 3D, con i
	# suoi figli d'altro tipo. L'interfaccia (contenitori, liste) se ne va alla fine, tutta insieme.
	var tutti: Array = find_children("*", "Node3D", true, false)
	var i := tutti.size() - 1
	while i >= 0:
		var inizio := Time.get_ticks_usec()
		while i >= 0 and Time.get_ticks_usec() - inizio < 2500:
			var n = tutti[i]
			i -= 1
			if is_instance_valid(n):
				(n as Node).free()
		await albero.process_frame
	queue_free()


# --- Creature, risorse, lanciabili ----------------------------------------------------------------

func _popola() -> void:
	# Tappe controllate dalla prova (Game/Prove/prova_creature_citta.gd): mai dentro un mezzo o un mobile.
	# 1. Calder Road: tre creature che girano larghe tra i mezzi del convoglio, furtive (vedono davanti).
	_crea([Vector3(-40, .05, -17), Vector3(-26, .05, -16), Vector3(-14, .05, -25.5), Vector3(-4, .05, -28.5),
			Vector3(-20, .05, -29), Vector3(-36, .05, -29.5)], 2.6, true)
	_crea([Vector3(-2, .05, -23.5), Vector3(8, .05, -29.5), Vector3(22, .05, -30.5), Vector3(34, .05, -22),
			Vector3(24, .05, -17)], 2.8, true)
	_crea([Vector3(20, .05, -34.5), Vector3(24, .05, -41), Vector3(21, .05, -47.5), Vector3(12, .05, -44),
			Vector3(19, .05, -40)], 2.5, true)
	# 2. Farmacia: due che si nutrono tra gli scaffali (facoltativa, con le scorte).
	_crea([Vector3(-23.2, .05, -38.6)], 2.4).rendi_quieta()
	_crea([Vector3(-24.0, .05, -35.0), Vector3(-24.0, .05, -38.8)], 2.6)
	# 3. Atrio del posto di polizia: lo scontro. Una si nutre al banco, due girano tra le panche.
	_crea([Vector3(37.2, .05, -52.6)], 2.4).rendi_quieta()
	_crea([Vector3(33.5, .05, -36.5), Vector3(37.2, .05, -40.5), Vector3(33.2, .05, -46.5)], 2.8)
	_crea([Vector3(40.6, .05, -48.5), Vector3(33.2, .05, -55.5), Vector3(37.8, .05, -56.5)], 2.7)
	# La Nidiata: tre piccoli girano attorno a quella che si nutre al banco.
	# Lontano dalla roccia e dalla pozza sotto il buco del soffitto (35, -49.4).
	for punti in [[Vector3(34.0, .05, -53.6), Vector3(36.4, .05, -55.4)], [Vector3(38.8, .05, -50.4),
			Vector3(37.6, .05, -45.4)], [Vector3(36.6, .05, -47.2), Vector3(32.4, .05, -47.0)]]:
		_crea(punti, 2.4, false, "nidiata").rendi_nidiata()
	# L'agguato (Fase1/mostri/agguato.gd): appena dentro dalla porta sfondata, rannicchiata sul corpo
	# dell'uomo a terra, di spalle. Si gira e salta addosso a chi entra.
	var sul_corpo := _crea([Vector3(31.9, .05, -42.0)], 2.6)
	var agguato := AGGUATO.crea(self, sul_corpo, "tana", Vector3(30.4, 1.2, -44.0), Vector3(2.2, 2.5, 2.2))
	agguato.verso = 90.0
	agguato.condizione = func() -> bool: return epoca == DOPO
	add_child(agguato)
	# 4. Calder Square: il branco attorno al relitto dell'elicottero (l'inseguimento finale).
	for punti in [[Vector3(55, .05, -100), Vector3(50, .05, -96)], [Vector3(55, .05, -124), Vector3(46, .05, -126)],
			[Vector3(38, .05, -104), Vector3(38, .05, -116)], [Vector3(57, .05, -108), Vector3(56, .05, -118)]]:
		var c := _crea(punti, 3.4, true)
		branco.append(c)
	urlatrice = branco[0]


## Creatura della Fase 1 che vive nel Dopo. Con `furtiva` vede solo davanti e si insospettisce piano.
## In strada aperta il giro è più svelto che nel deposito: in piedi ~1 m/s, a quattro zampe ~0,55 m/s.
func _crea(punti: Array, ritmo: float, furtiva := false, variante := "base") -> CharacterBody3D:
	var c: CharacterBody3D = NEMICO.new()
	c.prepara_deposito(self, variante, punti, Rect2(), ritmo)
	c.sospettosa = furtiva
	var caso := RandomNumberGenerator.new()
	caso.seed = int(absf(punti[0].x * 31.0 + punti[0].z * 7.0))
	c.passo_giro = caso.randf_range(.9, 1.1) if c.clip_giro == &"Walk" else caso.randf_range(.5, .6)
	add_child(c)
	c.collega(self, giocatore)
	c.presente(epoca == DOPO)
	nemici.append(c)
	_guardia[c] = [c.global_position, 0.0]
	return c


## Erba alta (pianta_citta.gd, ERBA): nel Dopo, accovacciati dentro, le creature che non ti stanno già
## cacciando non ti vedono (vista ridotta a un passo). Camminando dentro l'erba fruscia.
var nascosto_erba := false
var _base_vista := {}
var _fruscio := 0.0
func nell_erba(p: Vector3) -> bool:
	for r: Rect2 in P.ERBA:
		if r.grow(.3).has_point(Vector2(p.x, p.z)):
			return true
	return false


func _nascondigli(dt: float) -> void:
	var p := giocatore.global_position
	var dentro := epoca == DOPO and nell_erba(p)
	var prima := nascosto_erba
	nascosto_erba = dentro and giocatore.accovacciato
	if dentro and not _detto.has("erba"):
		_detto["erba"] = true
		hud.messaggio("Tall grass. Crouch [Ctrl] and they won't see you — unless they already have.", 5.0)
	if nascosto_erba and not prima:
		hud.messaggio("Hidden in the grass.", 1.6)
	for c in nemici:
		if not is_instance_valid(c) or not c.e_viva():
			continue
		var caccia: bool = c.stato in [c.INSEGUE, c.ATTACCA, c.ALLERTA]
		if nascosto_erba and not caccia:
			if not _base_vista.has(c):
				_base_vista[c] = c.vista
			c.vista = 1.6
		elif _base_vista.has(c):
			c.vista = _base_vista[c]
			_base_vista.erase(c)
	# Il fruscio dei passi nell'erba (più piano da accovacciati).
	if dentro and Vector2(giocatore.velocity.x, giocatore.velocity.z).length() > .6:
		_fruscio -= dt
		if _fruscio <= 0.0:
			_fruscio = .45 if not giocatore.accovacciato else .7
			suoni.passo("vegetazione", p, -14.0 if giocatore.accovacciato else -6.0)


## Anti-blocco delle ronde: chi cammina ma da 3 s non si è spostato di 30 cm passa alla tappa dopo.
var _guardia := {}
var _orologio_guardia := 0.0
func _sorveglia_ronde(dt: float) -> void:
	_orologio_guardia += dt
	if _orologio_guardia < .5:
		return
	for c in nemici:
		if not is_instance_valid(c) or not c.e_viva() or c.quieta or c.stato != c.VAGA or c._giro.size() < 2:
			continue
		var dati: Array = _guardia.get(c, [c.global_position, 0.0])
		if c._pausa > 0.0 or (dati[0] as Vector3).distance_to(c.global_position) > .3:
			_guardia[c] = [c.global_position, 0.0]
			continue
		dati[1] += _orologio_guardia
		if dati[1] > 3.0:
			c._meta_giro = (c._meta_giro + 1) % c._giro.size()
			c._pausa = .4
			_guardia[c] = [c.global_position, 0.0]
		else:
			_guardia[c] = dati
	_orologio_guardia = 0.0


## Gli animali del Dopo: un cervo nell'erba di Calder Road, una cerva nell'erba del viale (vicino alla
## creatura che fa la ronda lì), due lupi che mangiano un cervo al capo est, cervo e cerva in piazza.
func _popola_animali() -> void:
	_crea_animale("cervo", [Vector3(-37, .05, -25), Vector3(-42, .05, -21), Vector3(-38, .05, -28)])
	_crea_animale("cerva", [Vector3(25, .05, -38), Vector3(27, .05, -36.5), Vector3(23, .05, -39.5)])
	var carcassa := _crea_animale("cervo", [Vector3(50, .05, -25)])
	carcassa.muori()
	_crea_animale("lupo", [Vector3(49, .05, -23.6), Vector3(46, .05, -28)], true)
	_crea_animale("lupo", [Vector3(51.6, .05, -26.4), Vector3(47, .05, -29.5)], true)
	_crea_animale("cervo", [Vector3(-42, .05, -124), Vector3(-36, .05, -130), Vector3(-44, .05, -134)])
	_crea_animale("cerva", [Vector3(-38, .05, -127), Vector3(-40, .05, -132), Vector3(-34, .05, -125)])


func _crea_animale(tipo: String, punti: Array, mangia := false) -> CharacterBody3D:
	var a: CharacterBody3D = ANIMALE.new()
	a.prepara(self, tipo, punti, mangia)
	add_child(a)
	a.collega(giocatore)
	a.presente(epoca == DOPO)
	animali.append(a)
	return a


## Le creature che non stanno cacciando il giocatore cacciano gli animali vicini: corrono verso la preda,
## e quando la raggiungono la sbranano e restano lì a mangiare. Solo con il giocatore nei paraggi (così si vede).
func _predazione() -> void:
	for c in nemici:
		if not is_instance_valid(c) or not c.e_viva() or c in branco and inseguimento:
			continue
		if c.stato in [c.INSEGUE, c.ATTACCA, c.ALLERTA, c.SFONDA]:
			_prede.erase(c)
			continue
		var caccia: Dictionary = _prede.get(c, {})
		var preda: CharacterBody3D = caccia.get("animale")
		if preda == null or not is_instance_valid(preda) or not preda.e_vivo():
			_prede.erase(c)
			if c.quieta:
				continue
			preda = null
			var vicina := 12.0
			for a in animali:
				if not a.e_vivo() or a.global_position.distance_to(giocatore.global_position) > 45.0:
					continue
				var d: float = a.global_position.distance_to(c.global_position)
				if d < vicina and absf(a.global_position.y - c.global_position.y) < 2.0:
					vicina = d
					preda = a
			if preda == null:
				continue
			caccia = {"animale": preda, "punto": preda.global_position}
			_prede[c] = caccia
			preda.minaccia = c
			c.indaga(preda.global_position, true)
		var d2: float = preda.global_position.distance_to(c.global_position)
		if d2 < 2.4:
			# Raggiunta: affondo, la preda cade, la creatura resta a mangiare lì.
			c.suona_clip(&"Lunge" if c.anim.has_animation(&"Lunge") else &"Pounce", .1)
			preda.sbranato(c)
			_prede.erase(c)
			c.partenza = c.global_position
			c.rendi_quieta()
			c.suona_clip(&"Idle_Quadruped", .6)
			if suoni:
				suoni.suona("carne_strappo", c.global_position, -2.0)
		elif (caccia.punto as Vector3).distance_to(preda.global_position) > 2.5 or c.stato != c.CERCA:
			caccia.punto = preda.global_position
			c.indaga(preda.global_position, true)


## Lo sparo si sente: le creature vicine (nel Dopo) si svegliano e vengono a vedere.
func _sparo() -> void:
	if epoca != DOPO:
		return
	var da: Vector3 = giocatore.occhio.global_position
	for c in nemici:
		if is_instance_valid(c) and c.e_viva():
			c.senti(da)
	for a in animali:
		if is_instance_valid(a):
			a.senti_sparo(da)


func ferisci_giocatore(punti: int) -> void:
	if not fine:
		vita.ferisci(float(punti))


## Bottiglie e mattoni del Dopo lungo Calder Road, sul viale e nell'atrio: servono a spostare le creature.
func _semina_lanciabili() -> void:
	for voce in [["bottiglia", Vector3(-34, 0, -22)], ["mattone", Vector3(-26, 0, -12)],
			["bottiglia", Vector3(-12, 0, -11)], ["mattone", Vector3(-4, 0, -29)],
			["bottiglia", Vector3(4, 0, -12)], ["mattone", Vector3(12, 0, -29.5)],
			["bottiglia", Vector3(28, 0, -11)], ["mattone", Vector3(12, 0, -40)],
			["bottiglia", Vector3(31.5, 0, -36)], ["mattone", Vector3(32, 0, -56)],
			["bottiglia", Vector3(-38, 0, -2)], ["mattone", Vector3(40, 0, -88)],
			["bottiglia", Vector3(20, 0, -94)]]:
		lanciabili.semina(voce[0], voce[1], 1.4, null, DOPO)
	# Il banco di fortuna: alcol, stracci e nastro lungo la strada.
	for voce in [["cit_alcol_1", "alcol", Vector3(-11, 0, -12)], ["cit_straccio_1", "straccio", Vector3(4.5, 0, -13)],
			["cit_nastro_1", "nastro", Vector3(-25, 0, -12.5)], ["cit_alcol_2", "alcol", Vector3(28.5, 0, -12.5)],
			["cit_straccio_2", "straccio", Vector3(31, 0, -37.5)], ["cit_straccio_3", "straccio", Vector3(19.5, 0, -95)],
			["cit_alcol_3", "alcol", Vector3(40.5, 0, -89.5)], ["cit_nastro_2", "nastro", Vector3(12.5, 0, -41)]]:
		semina_materiale(voce[0], voce[1], voce[2], 1.4, DOPO)


func _allestisci_risorse() -> void:
	# Cortile: la cassetta sul molo di carico.
	risorsa(Vector3(-27.6, 1.1, 4.0), COMUNE, 6, 0)
	# Calder Road: bagagliaio della volante e ambulanza.
	risorsa(Vector3(-11.0, 0, -14.4), DOPO, 6, 0)
	risorsa(Vector3(4.4, 0, -16.8), DOPO, 0, 30)
	# Farmacia (facoltativa, sorvegliata): strade_citta.gd le mette sopra i mobili.
	# Piazza: il bivacco di chi è passato prima (vicino al branco).
	risorsa(Vector3(48.0, 0, -88.5), DOPO, 10, 30)
	# Cartucce del fucile: la volante e il bivacco della piazza.
	risorsa(Vector3(-10.0, 0, -15.2), DOPO, 0, 0, 5)
	risorsa(Vector3(47.0, 0, -89.6), DOPO, 0, 0, 6)


## Scorta raccoglibile: munizioni (cassetta) o medicazioni (valigetta), con la base appoggiata in `p`.
func risorsa(p: Vector3, ep: int, munizioni: int, cura: int, cartucce := 0) -> Area3D:
	# Un poco più grandi del vero: tra i mezzi e l'erba alta si devono riconoscere.
	var oggetto: Node3D = k.ph("medical_box" if cura > 0 else "ammo_box", p, p.x * 37.0, ep, false,
			.5 if cura > 0 else .42)
	var presa := [false]
	var area := [null]
	area[0] = usabile(p + Vector3.UP * .2, Vector3(.6, .55, .6), ep,
			func(): return "" if presa[0] else ("Take shells" if cartucce > 0 else "Take supplies"),
			func():
				presa[0] = true
				(area[0] as Area3D).collision_layer = 0
				oggetto.hide()
				FISICA_OGGETTI.spegni(oggetto)
				var arma: Node = giocatore.arma
				if munizioni > 0:
					arma.riserva += munizioni
					arma.munizioni_cambiate.emit(arma.colpi, arma.riserva)
				if cura > 0:
					vita.aggiungi_kit(1)
				if cartucce > 0:
					arma.aggiungi_cartucce(cartucce)
					messaggio("+%d shells" % cartucce)
				suoni.suona("raccogli"))
	FISICA_OGGETTI.rendi_fisico(self, oggetto, area[0], ep, .9)
	return area[0]


# --- Taccuino ---------------------------------------------------------------------------------------

## Le tappe di Calder Square per il menu degli obiettivi (J); gli appunti si leggono da lì.
func tappe() -> Array:
	var fatta := func(nome: StringName) -> bool: return RIPRESE.keys().find(ripresa) >= RIPRESE.keys().find(nome)
	return [
		["Get out of the depot yard onto Calder Road", fatta.call(&"strada")],
		["Cross Calder Road and get into the Line 2 Transit Police post", fatta.call(&"presidio")],
		["Get through the post's staff corridor", fatta.call(&"corridoio")],
		["Find the Line 2 keys in the duty sergeant's office", chiavi],
		["Drop the Calder Square flood barrier", barriera],
		["Reach Halden Cross station (Line 2)", fine],
	]


func nome_capitolo() -> String:
	return "Calder Square"


func fascicolo() -> Array:
	return ["Calder Square / notes", archivio.taccuino(self)]


## Documento da leggere (E) in un punto, in una o in tutte e due le epoche; `chiave` lo segna nel taccuino.
func documento_in(p: Vector3, ep: int, azione: String, titolo: String, testo: String, chiave: String, tipo := "") -> Area3D:
	return usabile(p, Vector3(.7, .6, .7), ep, func(): return azione,
			func():
				archivio.letto[chiave] = true
				mostra_nota(titolo, testo, tipo))


# --- Luci vive e suoni puntuali (racconto_citta.gd) -------------------------------------------------

var _luci_vive: Array[OmniLight3D] = []
var _tempo_vivo := 0.0
var _prossima_goccia := 2.0
var _prossimo_crollo := 18.0


func _raccogli_luci_vive() -> void:
	for n in find_children("*", "OmniLight3D", true, false):
		if n.has_meta("tremola") or n.has_meta("fuoco"):
			n.set_meta("energia", (n as OmniLight3D).light_energy)
			_luci_vive.append(n)


## Le braci respirano, il faro guasto del relitto si spegne a scatti; nel Dopo gocciola sotto i ripari
## vicini e ogni tanto, lontano, cade qualcosa tra le rovine.
func _vita_racconto(dt: float) -> void:
	_tempo_vivo += dt
	for o in _luci_vive:
		var e: float = o.get_meta("energia")
		if o.has_meta("fuoco"):
			o.light_energy = e * (.75 + .25 * sin(_tempo_vivo * 7.3 + o.position.x) * sin(_tempo_vivo * 3.1))
		else:
			var t := fmod(_tempo_vivo, 5.3)
			var buio := (t > 4.6 and t < 4.75) or (t > 4.85 and t < 5.05)
			o.light_energy = 0.0 if buio else e * (.92 + .08 * sin(_tempo_vivo * 40.0))
	if epoca != DOPO or suoni == null:
		return
	var p := giocatore.position
	_prossima_goccia -= dt
	if _prossima_goccia <= 0.0:
		_prossima_goccia = randf_range(1.6, 4.5)
		var vicine := RACCONTO.GOCCE.filter(func(g: Vector3) -> bool: return g.distance_to(p) < 16.0)
		if not vicine.is_empty():
			suoni.suona("goccia", vicine.pick_random(), -8.0)
	_prossimo_crollo -= dt
	if _prossimo_crollo <= 0.0:
		_prossimo_crollo = randf_range(22.0, 45.0)
		var lontani := RACCONTO.CROLLI.filter(func(c: Vector3) -> bool:
				return c.distance_to(p) > 10.0 and c.distance_to(p) < 45.0)
		if not lontani.is_empty():
			suoni.suona("calcinacci", lontani.pick_random(), -6.0)

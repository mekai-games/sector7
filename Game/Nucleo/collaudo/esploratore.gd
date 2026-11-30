extends Node
## Bot collaudatore in tempo reale (`-- --esploratore <cartella>`): gioca la Fase 1 senza pause con
## gli stessi comandi del giocatore (tasti di movimento, sguardo, E, sparo, cura) seguendo una
## navigazione propria di tutta la torre. Fa la missione nell'ordine previsto, esplora i piani
## visitabili e intanto le sentinelle registrano ciò che non va.
##
## Uscita nella cartella:
##   eventi.jsonl     un evento per riga (tipo, tempo, posizione, dettagli, screenshot)
##   riassunto.json   passi della missione riusciti o falliti, tempi, morti, scatti
##   evento_NNN.jpg   lo schermo al momento di ogni evento
##   video/f_NNNNN.jpg  fotogrammi a 5 al secondo per il video della partita
##
## Sentinelle: giocatore fermo mentre dovrebbe camminare (incastro), caduta fuori dai piani,
## fotogrammi lenti, morti (con la creatura più vicina), creature ferme mentre inseguono, creature
## dentro i muri, arredi sospesi sopra il pavimento (controllo all'avvio).

const M := preload("res://Game/Fase1/torre/misure.gd")
const PORTA := preload("res://Game/Nucleo/porta.gd")
const ASC := preload("res://Game/Fase1/torre/ascensore.gd")
const PASSO_VIDEO := .2
const SOGLIA_SCATTO_MS := 40.0

var livello: Node
var cartella := ""
var g: CharacterBody3D
var mappa: RID
var regione: RID
var pronta := false
var eventi_scritti := 0
var passi: Array = []
var morti := 0
var scatti := 0
var _t0 := 0
var _video := 0.0
var _n_video := 0
var _percorso: PackedVector3Array = []
var _indice := 0
var _corsa := false
var _guida := false
var _ultima_pos := Vector3.ZERO
var _fermo := 0.0
var _incastri_qui := 0
var _combatti := false
var _ultimo_colpo := 0.0
var _mostri_pos := {}
var _mostri_fermi := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 77
	DirAccess.make_dir_recursive_absolute(cartella.path_join("video"))
	for f in ["eventi.jsonl", "riassunto.json"]:
		if FileAccess.file_exists(cartella.path_join(f)):
			DirAccess.remove_absolute(cartella.path_join(f))
	_t0 = Time.get_ticks_msec()
	_avvia.call_deferred()


func _avvia() -> void:
	g = livello.giocatore
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_cuoci_navigazione()
	_controlla_arredi()
	await _missione()


func secondi() -> float:
	return (Time.get_ticks_msec() - _t0) / 1000.0


# --- Navigazione propria ----------------------------------------------------------------

func _cuoci_navigazione() -> void:
	mappa = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(mappa, .1)
	NavigationServer3D.map_set_cell_height(mappa, .1)
	NavigationServer3D.map_set_active(mappa, true)
	# Due zone: 29-31 (scale, servizio) e il 22 (laboratorio), una regione ciascuna.
	var zone := [AABB(Vector3(M.X0 - 1, M.y(29) - .6, M.Z0 - 1), Vector3(M.X1 - M.X0 + 2, M.y(31) - M.y(29) + 3.0, M.Z1 - M.Z0 + 2)),
			AABB(Vector3(M.X0 - 1, M.y(22) - .6, M.Z0 - 1), Vector3(M.X1 - M.X0 + 2, 3.0, M.Z1 - M.Z0 + 2))]
	var cotte := 0
	for zona: AABB in zone:
		var nav := NavigationMesh.new()
		nav.cell_size = .1
		nav.cell_height = .1
		nav.agent_radius = .3
		nav.agent_height = 1.8
		nav.agent_max_climb = .3
		nav.agent_max_slope = 50.0
		nav.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
		nav.geometry_collision_mask = 1
		nav.filter_baking_aabb = zona
		var dati := NavigationMeshSourceGeometryData3D.new()
		NavigationServer3D.parse_source_geometry_data(nav, dati, livello.torre)
		var r := NavigationServer3D.region_create()
		NavigationServer3D.region_set_map(r, mappa)
		regione = r
		NavigationServer3D.bake_from_source_geometry_data_async(nav, dati, func() -> void:
			NavigationServer3D.region_set_navigation_mesh(r, nav)
			cotte += 1)
	while cotte < zone.size():
		await get_tree().process_frame
	pronta = true
	# La mappa va sincronizzata prima di poterla interrogare.
	var prima := NavigationServer3D.map_get_iteration_id(mappa)
	while NavigationServer3D.map_get_iteration_id(mappa) == prima:
		NavigationServer3D.map_force_update(mappa)
		await get_tree().physics_frame


# --- Guida -----------------------------------------------------------------------------------

func _physics_process(dt: float) -> void:
	if g == null:
		return
	_sentinelle(dt)
	if _combatti:
		_combatti_ora(dt)
	if not _guida or not livello.attivo:
		_rilascia()
		return
	if _indice >= _percorso.size():
		_guida = false
		_rilascia()
		return
	var meta := _percorso[_indice]
	var verso := meta - g.global_position
	verso.y = 0.0
	if verso.length() < .3:
		_indice += 1
		return
	# Sguardo come col mouse: ruota verso il prossimo punto a velocità limitata.
	var voluto := atan2(-verso.x, -verso.z)
	g.rotation.y = lerp_angle(g.rotation.y, voluto, clampf(dt * 9.0, 0.0, 1.0))
	g.occhio.rotation.x = lerpf(g.occhio.rotation.x, -.05, dt * 3.0)
	var allineato := absf(angle_difference(g.rotation.y, voluto)) < .6
	if allineato:
		Input.action_press("g_avanti")
	else:
		Input.action_release("g_avanti")
	if _corsa:
		Input.action_press("g_corri")
	else:
		Input.action_release("g_corri")


func _rilascia() -> void:
	for a in ["g_avanti", "g_indietro", "g_sinistra", "g_destra", "g_corri"]:
		Input.action_release(a)


## Cammina fino a `punto` (in tempo reale). Vero se arrivato entro `tolleranza`.
func vai_a(punto: Vector3, corsa := false, tolleranza := .6, limite := 60.0) -> bool:
	var meta := NavigationServer3D.map_get_closest_point(mappa, punto)
	if meta.distance_to(punto) > 1.5:
		evento("destinazione_fuori_navigazione", {"punto": punto, "piu_vicino": meta})
	_percorso = NavigationServer3D.map_get_path(mappa, NavigationServer3D.map_get_closest_point(mappa, g.global_position),
			meta, true)
	if _percorso.is_empty():
		evento("percorso_assente", {"da": g.global_position, "a": punto})
		return false
	_indice = 1
	_corsa = corsa
	_guida = true
	_fermo = 0.0
	_incastri_qui = 0
	var fine := secondi() + limite
	while _guida and secondi() < fine:
		await get_tree().physics_frame
		if livello.vita.e_morto:
			_guida = false
			return false
		if _fermo > 2.0 and livello.attivo:
			_incastri_qui += 1
			evento("incastro", {"verso": _percorso[mini(_indice, _percorso.size() - 1)], "tentativo": _incastri_qui})
			_fermo = 0.0
			# Come farebbe un giocatore: salta, poi prova un passo di lato.
			_tasto("g_salto")
			Input.action_press("g_destra" if _incastri_qui % 2 else "g_sinistra")
			await get_tree().create_timer(.35).timeout
			_rilascia()
			if _incastri_qui >= 4:
				_guida = false
				evento("rinuncia_percorso", {"a": punto})
				return false
	_guida = false
	_rilascia()
	return g.global_position.distance_to(meta) < tolleranza + .4


func guarda(punto: Vector3, durata := .5) -> void:
	var occhio: Camera3D = g.occhio
	var verso: Vector3 = punto - occhio.global_position
	var yaw := atan2(-verso.x, -verso.z)
	var pitch := atan2(verso.y, Vector2(verso.x, verso.z).length())
	var passi_n := maxi(1, int(durata * 60.0))
	var yaw0 := g.rotation.y
	var pitch0: float = occhio.rotation.x
	for i in passi_n:
		var t := float(i + 1) / passi_n
		g.rotation.y = yaw0 + angle_difference(yaw0, yaw) * t
		g.occhio.rotation.x = lerpf(pitch0, clampf(pitch, -1.3, 1.3), t)
		await get_tree().physics_frame


func _tasto(azione: String) -> void:
	var ev := InputEventAction.new()
	ev.action = azione
	ev.pressed = true
	Input.parse_input_event(ev)
	Input.action_press(azione)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(azione)


## Guarda `punto` e preme E se c'è qualcosa da usare. Restituisce il testo dell'azione trovata.
func usa(punto: Vector3, nome := "") -> String:
	await guarda(punto, .4)
	for i in 6:
		await get_tree().physics_frame
	var testo: String = livello.hud._azione
	if g.bersaglio == null or testo == "":
		evento("niente_da_usare", {"cosa": nome, "punto": punto})
		return ""
	livello.usa(g.bersaglio)
	for i in 20:
		await get_tree().physics_frame
	if livello.documento.e_aperto:
		evento("documento_letto", {"cosa": nome}, false)
		await get_tree().create_timer(1.2).timeout
		livello.documento.chiudi()
		await get_tree().create_timer(.5).timeout
	return testo


## Si avvicina a un oggetto (a ~1,1 m) e lo usa.
func prendi(nome_punto: String, h := 0.0) -> bool:
	var p: Variant = livello.torre.punto(nome_punto)
	if not p is Vector3:
		evento("punto_sconosciuto", {"punto": nome_punto})
		return false
	var obiettivo: Vector3 = p
	var arrivo := await vai_a(obiettivo, false, 1.1)
	if not arrivo:
		evento("oggetto_non_raggiunto", {"cosa": nome_punto})
	var testo := await usa(obiettivo + Vector3(0, h + .05, 0), nome_punto)
	return testo != ""


func attendi_controllo(limite := 30.0) -> void:
	var fine := secondi() + limite
	while (not livello.attivo or livello.vita.e_morto) and secondi() < fine:
		await get_tree().physics_frame


# --- Combattimento ------------------------------------------------------------------------

func _creature() -> Array:
	var tutte: Array = []
	for s in [livello.fuga, livello.scontro, livello.get("laboratorio")]:
		if s == null:
			continue
		var gruppo: Variant = s.mostri
		var lista: Array = gruppo.values() if gruppo is Dictionary else gruppo
		for m in lista:
			if is_instance_valid(m) and m.visible and m.e_viva() and m.process_mode != Node.PROCESS_MODE_DISABLED:
				tutte.append(m)
	return tutte


func _combatti_ora(_dt: float) -> void:
	if not livello.attivo or not g.arma.pistola_presente:
		return
	var vicina: Node3D = null
	var d_min := 16.0
	for m in _creature():
		var d := g.global_position.distance_to(m.global_position)
		if d < d_min and m.stato in [m.ALLERTA, m.INSEGUE, m.ATTACCA] and _a_vista(m):
			d_min = d
			vicina = m
	if vicina == null:
		return
	_guida = false
	_rilascia()
	var occhio: Camera3D = g.occhio
	var verso: Vector3 = vicina.global_position + Vector3(0, .8, 0) - occhio.global_position
	g.rotation.y = lerp_angle(g.rotation.y, atan2(-verso.x, -verso.z), .35)
	g.occhio.rotation.x = lerpf(g.occhio.rotation.x, atan2(verso.y, Vector2(verso.x, verso.z).length()), .35)
	if secondi() - _ultimo_colpo > .45:
		_ultimo_colpo = secondi()
		if g.arma.colpi == 0:
			g.arma.ricarica()
		elif g.arma.spara():
			g._colpo()
	if livello.vita.punti < 45 and livello.vita.kit > 0:
		livello.vita.usa_kit()


func _a_vista(m: Node3D) -> bool:
	var q := PhysicsRayQueryParameters3D.create((g.occhio as Camera3D).global_position, m.global_position + Vector3(0, .9, 0), 1 | 1024)
	q.exclude = [g.get_rid()]
	return g.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Resta sul posto finché ci sono creature sveglie nei paraggi (le combatte), al massimo `limite` s.
func ripulisci(limite := 25.0) -> void:
	var fine := secondi() + limite
	while secondi() < fine:
		var sveglie := 0
		for m in _creature():
			if m.stato in [m.ALLERTA, m.INSEGUE, m.ATTACCA] and g.global_position.distance_to(m.global_position) < 20.0:
				sveglie += 1
		if sveglie == 0:
			return
		await get_tree().physics_frame


# --- Missione -----------------------------------------------------------------------------

func passo(nome: String, riuscito: bool, dettagli := {}) -> void:
	passi.append({"passo": nome, "riuscito": riuscito, "tempo": snappedf(secondi(), .1), "dettagli": dettagli})
	print("ESPLORATORE ", "ok  " if riuscito else "NO  ", nome, " ", snappedf(secondi(), .1), "s")
	_scrivi_riassunto()


func _missione() -> void:
	var t: Node3D = livello.torre
	await attendi_controllo(40.0)
	passo("intro finita, controllo al giocatore", livello.attivo)
	# 31C: torcia, kit, diario, piede di porco, porta sbarrata.
	passo("torcia", await prendi("torcia"))
	_tasto("g_torcia")
	await get_tree().create_timer(.3).timeout
	if not g.torcia.visible:
		_tasto("g_torcia")
	passo("diario", await prendi("diario"))
	passo("kit medico del bagno", await prendi("kit_casa"))
	passo("piede di porco", await prendi("piede_di_porco"))
	var casa: Node3D = t.punto("porta_casa")
	var centro_casa: Vector3 = casa.global_position + Vector3(.46, 1.1, 0)
	await vai_a(centro_casa + Vector3(0, -1.1, -.9), false, .5)
	await usa(centro_casa, "assi della porta")
	await get_tree().create_timer(1.6).timeout
	await usa(centro_casa, "porta di casa")
	await get_tree().create_timer(1.0).timeout
	passo("porta di casa aperta", casa.stato == PORTA.APERTA)
	# 31B: porta chiusa da aprire, biglietto del vicino.
	var b: Node3D = t.porta(31, "B")
	var centro_b: Vector3 = b.global_position + Vector3(.46, 1.1, 0)
	await vai_a(centro_b + Vector3(0, -1.1, .9), false, .5)
	await usa(centro_b, "porta 31B")
	await get_tree().create_timer(1.0).timeout
	passo("biglietto del vicino (31B)", await prendi("biglietto_vicino"))
	# 31G e il resto del piano.
	passo("vista dal 31G", await vai_a(t.punto("vista_nord") - Vector3(0, 1.6, .8), false, 1.0))
	await esplora(31, 10)
	# Scala verso il 30.
	passo("scala fino al 30", await vai_a(t.punto("arrivo_scala_30"), false, 1.0))
	# La fuga: si cammina fino alla scena, poi si corre oltre la tagliafuoco e la si chiude.
	var fuga: Node = livello.fuga
	var tentativi := 0
	while fuga.stato != "superata" and tentativi < 4:
		tentativi += 1
		await vai_a(t.punto("innesco_fuga") - Vector3(0, 1.2, 0), false, .8, 30.0)
		var attesa := secondi() + 12.0
		while fuga.stato == "attesa" and secondi() < attesa:
			await get_tree().physics_frame
		await attendi_controllo(15.0)
		var t_fuga := secondi()
		var dentro := await vai_a(t.punto("oltre_porta") + Vector3(0, 0, .4), true, .5, 12.0)
		var tagliafuoco: Node3D = t.porta(30, "tagliafuoco")
		if dentro and not livello.vita.e_morto:
			await usa(tagliafuoco.global_position + Vector3(.6, 1.1, 0), "porta tagliafuoco")
			await get_tree().create_timer(1.0).timeout
		passo("fuga tentativo %d" % tentativi, fuga.stato == "superata",
				{"secondi_dalla_scena_alla_porta": snappedf(secondi() - t_fuga, .1)})
		if livello.vita.e_morto or fuga.stato != "superata":
			await attendi_controllo(20.0)
	# Scala di servizio e pistola.
	passo("scala di servizio fino al 29", await vai_a(t.punto("arrivo_servizio"), false, 1.0))
	passo("munizioni", await prendi("munizioni"))
	passo("kit medico del servizio", await prendi("kit_servizio"))
	passo("pistola", await prendi("pistola"))
	_combatti = true
	var porta_servizio: Node3D = t.porta(29, "servizio")
	var centro_s: Vector3 = porta_servizio.global_position + Vector3(.46, 1.1, 0)
	await vai_a(centro_s + Vector3(0, -1.1, .9), false, .5)
	await usa(centro_s, "porta di servizio 29")
	await get_tree().create_timer(1.0).timeout
	passo("porta di servizio aperta", porta_servizio.stato == PORTA.APERTA)
	# Corridoio del 29 fino al 29B, combattendo chi si sveglia.
	for meta in [Vector3(0, M.y(29), 0), Vector3(-5.0, M.y(29), 0), Vector3(-9.0, M.y(29), 0), Vector3(-10.94, M.y(29), -.3)]:
		await vai_a(meta, false, .6, 25.0)
		await ripulisci(20.0)
		if livello.vita.e_morto:
			await attendi_controllo(20.0)
	await vai_a(t.punto("dentro_b"), false, .8)
	await ripulisci(25.0)
	passo("creature del 29 abbattute (%d vive)" % livello.scontro.vive(), livello.scontro.vive() == 0)
	await esplora(29, 6)
	await _discesa()
	await _laboratorio()
	var fine := secondi() + 25.0
	while not livello.fine_fase.finita and secondi() < fine:
		await get_tree().physics_frame
	await get_tree().create_timer(14.0).timeout
	passo("fine della fase", livello.fine_fase.finita)
	_combatti = false
	_scrivi_riassunto()
	print("ESPLORATORE FINITO")
	get_tree().quit()


## Dal 29B al tetto della cabina bloccata e dentro il 22.
func _discesa() -> void:
	var t: Node3D = livello.torre
	var d: Node = livello.discesa
	var y29 := M.y(29)
	var y22 := M.y(22)
	await vai_a(t.punto("valigetta") - Vector3(0, t.punto("valigetta").y - y29, 0) + Vector3(.9, 0, .6), false, .6)
	await usa(t.punto("valigetta") + Vector3(0, .1, 0), "valigetta vuota")
	await get_tree().create_timer(4.0).timeout
	if livello.documento.e_aperto:
		livello.documento.chiudi()
	passo("valigetta del 29B: vuota, ricevuta letta", livello.stato.get("valigetta_vuota", false))
	passo("porta della sicurezza 29D forzata", await apri_porta(29, "D"))
	passo("registro della sicurezza", await prendi("registro_sicurezza"))
	passo("chiave della sala quadri", await prendi("chiave_quadri"))
	passo("munizioni del 29D", await prendi("munizioni_29d"))
	await ripulisci(15.0)
	passo("sala quadri 29H aperta con la chiave", await apri_porta(29, "H"))
	await usa_da_vicino(t.punto("leva_punto"), "leva del quadro")
	var fine := secondi() + 8.0
	while d.stato == "spento" and secondi() < fine:
		await get_tree().physics_frame
	await get_tree().create_timer(4.0).timeout
	passo("leva del quadro: corrente", d.stato == "corrente")
	await usa_da_vicino(t.punto("chiama_ascensore"), "pulsante dell'ascensore")
	fine = secondi() + 20.0
	while d.stato != "al_29" and secondi() < fine:
		await get_tree().physics_frame
	passo("ascensore arrivato al 29", d.stato == "al_29")
	await get_tree().create_timer(1.6).timeout
	await cammina_dritto(Vector3(12.8, y29, 1.0), 4.0)
	await cammina_dritto(Vector3(14.0, y29, 3.0), 3.0)
	var asc: Node3D = t.ascensore
	await usa(Vector3(ASC.PULSANTIERA.x, asc.quota() + ASC.PULSANTIERA.y, ASC.PULSANTIERA.z), "pulsantiera")
	fine = secondi() + 60.0
	while d.stato != "bloccato" and secondi() < fine:
		await get_tree().physics_frame
	passo("discesa: cabina piantata sotto il 22", d.stato == "bloccato")
	await get_tree().create_timer(2.5).timeout
	await usa(Vector3(14.45, asc.quota() + 2.3, 3.0), "botola")
	await get_tree().create_timer(2.0).timeout
	passo("fuori dalla botola, sul tetto", d.stato == "sul_tetto")
	await usa(Vector3(12.8, y22 + 1.1, 1.3), "porte di piano del 22")
	await get_tree().create_timer(2.5).timeout
	passo("porte del 22 forzate", d.stato == "al_22")
	await cammina_dritto(Vector3(12.8, y22, 1.0), 3.0)
	await cammina_dritto(Vector3(12.8, y22, -.2), 2.0)
	await get_tree().create_timer(1.0).timeout
	passo("arrivo al 22 (laboratorio sveglio)", livello.laboratorio.attivo)


## Il 22: stanze, documenti, lavagna, tastierino, caveau, guardiano, shard.
func _laboratorio() -> void:
	var t: Node3D = livello.torre
	var lab: Node = livello.laboratorio
	var y22 := M.y(22)
	passo("memo del lockdown (accoglienza)", await prendi("memo_lockdown"))
	passo("munizioni dell'accoglienza", await prendi("munizioni_22"))
	passo("kit dell'accoglienza", await prendi("kit_22"))
	await ripulisci(20.0)
	for meta in [Vector3(4.0, y22, 0), Vector3(0.0, y22, 0), Vector3(-3.0, y22, 0)]:
		await vai_a(meta, false, .6, 20.0)
		await ripulisci(20.0)
	passo("porta degli uffici 22G", await apri_porta(22, "G"))
	await ripulisci(20.0)
	passo("lavagna con il codice", await prendi("lavagna"))
	passo("sala del personale 22F", await apri_porta(22, "F"))
	passo("biglietto della ricercatrice", await prendi("biglietto_vale"))
	passo("munizioni della sala del personale", await prendi("munizioni_22f", .1))
	passo("sala server 22H", await apri_porta(22, "H"))
	passo("kit della sala server", await prendi("kit_server"))
	await ripulisci(20.0)
	await esplora(22, 5)
	await ripulisci(20.0)
	# Tastierino: il codice si digita come da tastiera.
	await vai_a(t.punto("tastierino") - Vector3(0, 1.35, -.9), false, .5)
	await usa(t.punto("tastierino"), "tastierino del caveau")
	await get_tree().create_timer(.5).timeout
	for c in "0317":
		var ev := InputEventKey.new()
		ev.keycode = KEY_0 + int(c)
		ev.pressed = true
		Input.parse_input_event(ev)
		await get_tree().create_timer(.25).timeout
	await get_tree().create_timer(4.5).timeout
	passo("caveau aperto con il codice della lavagna", lab.caveau_aperto)
	await vai_a(t.punto("dentro_caveau"), false, .6, 20.0)
	await ripulisci(40.0)
	passo("guardiano abbattuto", not lab.mostri.guardiano.e_viva())
	if livello.vita.e_morto:
		await attendi_controllo(20.0)
	passo("shard prese dalla teca", await prendi("teca", 1.25))


## Va davanti alla porta (lato corridoio) e la usa finché è aperta (forzare, chiave, aprire).
func apri_porta(piano: int, lettera: String) -> bool:
	var porta: Node3D = livello.torre.porta(piano, lettera)
	if porta == null:
		return false
	var centro: Vector3 = porta.global_position + Vector3(.46, 1.1, 0)
	var fuori := -signf(porta.global_position.z) * .9
	await vai_a(centro + Vector3(0, -1.1, fuori), false, .5)
	for i in 3:
		if porta.stato == PORTA.APERTA:
			break
		await usa(centro, "porta %d%s" % [piano, lettera])
		await get_tree().create_timer(1.2).timeout
	return porta.stato == PORTA.APERTA


## Si avvicina a un punto a muro (a ~0,9 m, dalla parte del corridoio o della stanza) e lo usa.
func usa_da_vicino(p: Vector3, nome: String) -> String:
	var y := float(M.y(M.piano_di(p.y)))
	await vai_a(Vector3(p.x, y, p.z) + Vector3(0, 0, -.9 if p.z > 0 else .9), false, .5)
	return await usa(p, nome)


## Cammina dritto verso un punto (dove la navigazione cotta all'avvio non arriva: cabina, tetto).
func cammina_dritto(punto: Vector3, limite: float) -> void:
	var fine := secondi() + limite
	while secondi() < fine:
		var verso := punto - g.global_position
		verso.y = 0.0
		if verso.length() < .3:
			break
		g.rotation.y = atan2(-verso.x, -verso.z)
		Input.action_press("g_avanti")
		await get_tree().physics_frame
	_rilascia()


## Visita punti a caso del piano raggiungibili dalla navigazione: trova angoli dove ci si incastra.
func esplora(piano: int, quanti: int) -> void:
	var y := M.y(piano)
	var visitati := 0
	for i in quanti * 3:
		if visitati >= quanti:
			break
		var p := Vector3(_rng.randf_range(M.X0 + 1, M.FINE_CORRIDOIO), y, _rng.randf_range(M.Z0 + 1, M.Z1 - 1))
		var vicino := NavigationServer3D.map_get_closest_point(mappa, p)
		if absf(vicino.y - y) > .5 or vicino.distance_to(p) > 2.5:
			continue
		var esito := await vai_a(vicino, false, .6, 20.0)
		visitati += 1
		if not esito:
			evento("esplorazione_non_raggiunto", {"punto": vicino})
	passo("esplorazione del %d (%d punti)" % [piano, visitati], true)


# --- Sentinelle ------------------------------------------------------------------------------

func _sentinelle(dt: float) -> void:
	# Fotogrammi lenti.
	if Engine.get_frames_drawn() > 600 and Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0 > SOGLIA_SCATTO_MS:
		scatti += 1
		if scatti % 10 == 1:
			evento("scatto", {"ms_process": snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, .1)})
	# Fermo mentre dovrebbe camminare.
	var mosso := g.global_position.distance_to(_ultima_pos)
	_ultima_pos = g.global_position
	if _guida and Input.is_action_pressed("g_avanti") and livello.attivo:
		_fermo = _fermo + dt if mosso < .4 * dt * 4.2 else maxf(_fermo - dt, 0.0)
	# Caduta fuori dai piani.
	if g.global_position.y < M.y(29) - 2.0 or absf(g.global_position.x) > 24 or absf(g.global_position.z) > 14:
		evento("caduta_fuori", {})
		g.rinasci(livello.torre.punto("arrivo_servizio") if livello.stato.get("pistola", false) else livello.torre.punto("spawn"))
	# Morte.
	if livello.vita.e_morto and not get_meta("contata", false):
		set_meta("contata", true)
		morti += 1
		var piu_vicina := INF
		for m in _creature():
			piu_vicina = minf(piu_vicina, m.global_position.distance_to(g.global_position))
		evento("morte", {"creatura_piu_vicina_m": snappedf(piu_vicina, .1)})
	elif not livello.vita.e_morto and get_meta("contata", false):
		set_meta("contata", false)
	# Creature: ferme mentre inseguono, o dentro i muri.
	for m in _creature():
		var id: int = m.get_instance_id()
		var prima: Vector3 = _mostri_pos.get(id, m.global_position)
		_mostri_pos[id] = m.global_position
		if m.stato == m.INSEGUE and livello.attivo and m.global_position.distance_to(g.global_position) > 2.5:
			_mostri_fermi[id] = float(_mostri_fermi.get(id, 0.0)) + dt if m.global_position.distance_to(prima) < .02 else 0.0
			if _mostri_fermi[id] > 1.5:
				_mostri_fermi[id] = -6.0
				evento("creatura_ferma_mentre_insegue", {"creatura": m.name, "posizione": m.global_position})
		if Engine.get_physics_frames() % 30 == 0 and _dentro_muro(m):
			evento("creatura_nel_muro", {"creatura": m.name, "posizione": m.global_position})
	# Video.
	_video += dt
	if _video >= PASSO_VIDEO:
		_video = 0.0
		_fotogramma()


func _dentro_muro(m: Node3D) -> bool:
	var q := PhysicsPointQueryParameters3D.new()
	q.position = m.global_position + Vector3(0, .9, 0)
	q.collision_mask = 1
	return not g.get_world_3d().direct_space_state.intersect_point(q, 1).is_empty()


func _fotogramma() -> void:
	var img := get_viewport().get_texture().get_image()
	if img == null:
		return
	img.resize(640, roundi(640.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_BILINEAR)
	img.save_jpg(cartella.path_join("video/f_%05d.jpg" % _n_video), .7)
	_n_video += 1


## Arredi sospesi: un raggio dal fondo della sagoma verso il basso deve trovare subito qualcosa.
func _controlla_arredi() -> void:
	var base := preload("res://Game/Nucleo/livello_base.gd")
	for n in livello.torre.radici:
		for figlio in livello.torre.radici[n].get_children():
			if not figlio is Node3D or figlio is CollisionObject3D or figlio is Light3D or figlio is GPUParticles3D \
					or figlio is Decal or figlio is FogVolume or figlio.get_class() == "Node3D" and figlio.get_child_count() == 0:
				continue
			if figlio is MeshInstance3D and String(figlio.name).begins_with("Unito"):
				continue
			var box: AABB = base.aabb_locale(figlio)
			if box.size.length() < .2:
				continue
			var fondo: Vector3 = figlio.global_transform * Vector3(box.get_center().x, box.position.y, box.get_center().z)
			var q := PhysicsRayQueryParameters3D.create(fondo + Vector3(0, .05, 0), fondo - Vector3(0, .6, 0), 1)
			var colpo: Dictionary = g.get_world_3d().direct_space_state.intersect_ray(q)
			var vuoto: float = fondo.y - (colpo.position.y if not colpo.is_empty() else fondo.y - .6)
			if vuoto > .08:
				evento("arredo_sospeso", {"nodo": str(figlio.name), "piano": n, "posizione": fondo, "vuoto_m": snappedf(vuoto, .01)}, false)


# --- Registro ------------------------------------------------------------------------------

func evento(tipo: String, dettagli := {}, foto := true) -> void:
	var nome_foto := ""
	if foto:
		eventi_scritti += 1
		nome_foto = "evento_%03d.jpg" % eventi_scritti
		var img := get_viewport().get_texture().get_image()
		if img:
			img.resize(960, roundi(960.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_BILINEAR)
			img.save_jpg(cartella.path_join(nome_foto), .8)
	var riga := {"tipo": tipo, "tempo": snappedf(secondi(), .1), "posizione": str(g.global_position.snapped(Vector3.ONE * .1)) if g else "",
			"piano": M.piano_di(g.global_position.y) if g else 0, "foto": nome_foto}
	for k in dettagli:
		riga[k] = str(dettagli[k]) if dettagli[k] is Vector3 else dettagli[k]
	var f := FileAccess.open(cartella.path_join("eventi.jsonl"), FileAccess.READ_WRITE if FileAccess.file_exists(cartella.path_join("eventi.jsonl")) else FileAccess.WRITE)
	f.seek_end()
	f.store_line(JSON.stringify(riga))
	f.close()


func _scrivi_riassunto() -> void:
	var f := FileAccess.open(cartella.path_join("riassunto.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"durata_s": snappedf(secondi(), .1), "morti": morti, "scatti": scatti, "passi": passi,
			"fotogrammi_video": _n_video}, "  "))
	f.close()

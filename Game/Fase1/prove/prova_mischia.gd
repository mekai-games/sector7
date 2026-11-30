extends Node
## Prova del corpo a corpo e degli oggetti da lanciare (il giocatore sta fermo, niente bot che gioca).
##   godot --headless --path . res://Game/Fase1/Fase1.tscn -- --mischia
## Casi: il calcio della pistola ferma l'affondo e poi la creatura riprende; subito dopo un secondo colpo
## non la ferma; la spinta a mani vuote; un rumore richiama una creatura che dorme e la porta lì; da un
## altro piano non si sente; bottiglie e mattoni posati nella torre; la bottiglia lanciata si rompe e
## richiama; il mattone resta a terra e si riprende; il checkpoint rimette tutto com'era.
## Stampa una riga per caso e alla fine "MISCHIA OK" o "MISCHIA FALLITO".
## Con finestra e `-- --mischia --foto <cartella>` salva anche le foto dei momenti (calcio, traiettoria,
## bottiglia sul tavolo, mattone, cocci).

const M := preload("res://Game/Fase1/torre/misure.gd")
const MOSTRO := preload("res://Game/Fase1/mostri/mostro.gd")

var liv: Node3D
var g: CharacterBody3D
var esiti: Array[bool] = []
var cartella := ""


func _init(livello: Node3D) -> void:
	liv = livello


func _ready() -> void:
	g = liv.giocatore
	var args := OS.get_cmdline_user_args()
	if "--foto" in args:
		cartella = args[args.find("--foto") + 1]
		DirAccess.make_dir_recursive_absolute(cartella)
	_esegui.call_deferred()


func _esito(titolo: String, ok: bool, nota := "") -> void:
	print("  ", "ok  " if ok else "NO  ", titolo, ("  " + nota) if nota != "" else "")
	esiti.append(ok)


func _aspetta(secondi: float) -> void:
	var t := 0.0
	while t < secondi:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		liv.vita.punti = liv.vita.MASSIMO


func _foto(nome: String) -> void:
	if cartella == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(cartella.path_join(nome + ".jpg"), .9)


## Guarda da vicino l'oggetto `id` dei lanciabili.
func _guarda_oggetto(lan: Node, id: int, nome: String) -> void:
	if cartella == "" or id < 0:
		return
	var p: Vector3 = lan.oggetti[id].nodo.global_position
	var da := p + Vector3(.9, 0, .6)
	da.y = p.y - .4 if p.y - M.y(M.piano_di(p.y)) > .5 else M.y(M.piano_di(p.y))
	_metti_giocatore(Vector3(da.x, M.y(M.piano_di(p.y)), da.z), Vector3(-.9, 0, -.6))
	await _aspetta(.1)
	g.guarda_verso(p, .01)
	await _aspetta(.6)
	await _foto(nome)


## Giocatore a `p`, che guarda verso `verso` (inclinato di `giu` radianti).
func _metti_giocatore(p: Vector3, verso: Vector3, giu := 0.0) -> void:
	g.global_position = p
	g.velocity = Vector3.ZERO
	g.rotation.y = atan2(-verso.x, -verso.z)
	g.occhio.rotation.x = -giu
	liv.torre.aggiorna_visibili(p.y)


func _creatura(p: Vector3, verso_giocatore: Vector3) -> CharacterBody3D:
	var m: CharacterBody3D = MOSTRO.new()
	liv.torre.radici[M.piano_di(p.y)].add_child(m)
	m.global_position = p
	m.rotation.y = atan2(verso_giocatore.x, verso_giocatore.z)
	m.collega(liv, g)
	return m


func _esegui() -> void:
	while not liv.assestamento.finito:
		await get_tree().physics_frame
	var t: Node3D = liv.torre
	for n in [30, 29, 22]:
		var regione := t.radici[n].get_node_or_null("Navigazione") as NavigationRegion3D
		while regione == null or regione.navigation_mesh == null or regione.navigation_mesh.get_polygon_count() == 0:
			await get_tree().create_timer(.2).timeout
			regione = t.radici[n].get_node_or_null("Navigazione") as NavigationRegion3D
	await get_tree().create_timer(.6).timeout
	liv.inizia()
	var y29 := M.y(29)
	var lan: Node = liv.lanciabili
	# Le creature delle scene del 29 dormono nelle stanze: per la prova si mettono da parte.
	for m in get_tree().get_nodes_in_group("creature"):
		m.process_mode = Node.PROCESS_MODE_DISABLED
	if not g.arma.pistola_presente:
		g.equipaggia_pistola(0, 0)
	g.arma.colpi = 0
	while g.arma.stato != &"Pronta":
		await get_tree().physics_frame

	# 1. Calcio della pistola contro l'affondo già partito.
	var da := Vector3(-8.0, y29, 0)
	_metti_giocatore(da, Vector3.LEFT)
	var m := _creatura(da + Vector3.LEFT * 1.35, Vector3.RIGHT)
	await _aspetta(.1)
	m.stato = m.ATTACCA
	m._tempo = 0.0
	m._colpo_dato = false
	m.suona_clip(&"Lunge", .1, 1.15)
	await _aspetta(.15)
	var vita_prima: float = m.vita
	g.colpisci()
	await _aspetta(.1)
	await _foto("calcio")
	await _aspetta(.15)
	_esito("calcio: l'affondo si ferma", m.stato == m.STORDITA and m.vita < vita_prima,
			"stato %d  vita %.0f → %.0f" % [m.stato, vita_prima, m.vita])
	await _aspetta(1.3)
	_esito("calcio: poi riprende a inseguire", m.stato in [m.INSEGUE, m.ATTACCA], "stato %d" % m.stato)
	g._attesa_calcio = 0.0
	m.global_position = da + Vector3.LEFT * 1.3
	await _aspetta(.05)
	var fermata: bool = m.stordisci(Vector3.LEFT, 1.0)
	_esito("calcio: subito dopo solo un sussulto", not fermata and m.stato != m.STORDITA, "stato %d" % m.stato)
	m.queue_free()

	# 2. Spinta a mani vuote: stordisce, nessun danno.
	g.arma.riponi()
	await _aspetta(.1)
	m = _creatura(da + Vector3.LEFT * 1.3, Vector3.RIGHT)
	await _aspetta(.1)
	m.insegui()
	g._attesa_calcio = 0.0
	vita_prima = m.vita
	g.colpisci()
	await _aspetta(.25)
	_esito("spinta senza pistola", m.stato == m.STORDITA and is_equal_approx(m.vita, vita_prima), "stato %d" % m.stato)
	m.queue_free()
	g.equipaggia_pistola(0, 0)
	await _aspetta(.8)

	# 3. Un rumore richiama una creatura che dorme: si alza e ci va.
	_metti_giocatore(Vector3(-16.0, M.y(22), 0), Vector3.RIGHT)
	var dorme := _creatura(Vector3(-3.0, y29, 0), Vector3.LEFT)
	await _aspetta(.3)
	var punto := Vector3(-12.0, y29, .2)
	var sentite: int = liv.rumore(punto, 18.0)
	var partita: bool = dorme.stato == dorme.CERCA
	var tempo := 0.0
	while tempo < 10.0 and dorme.global_position.distance_to(punto) > 2.6:
		await _aspetta(.1)
		tempo += .1
	var arrivata: bool = dorme.global_position.distance_to(punto) <= 2.6
	_esito("rumore: la creatura va a vedere", sentite >= 1 and partita and arrivata,
			"sentita %s  arrivo %s  a %.1f m" % [partita, ("%.1fs" % tempo) if arrivata else "NO", dorme.global_position.distance_to(punto)])
	# 4. Da un altro piano non si sente.
	var altra := _creatura(Vector3(-6.0, M.y(30), 0), Vector3.LEFT)
	await _aspetta(.2)
	liv.rumore(Vector3(-6.0, y29, 0), 18.0)
	_esito("rumore: da un altro piano no", altra.stato == altra.DORME, "stato %d" % altra.stato)
	dorme.queue_free()
	altra.queue_free()

	# 5. Bottiglie e mattoni messi e posati.
	var bottiglie := 0
	var mattoni := 0
	var sospesi := 0
	var spazio := g.get_world_3d().direct_space_state
	for id in lan.oggetti:
		var o: Dictionary = lan.oggetti[id]
		if o.tipo == "bottiglia":
			bottiglie += 1
		else:
			mattoni += 1
		var p: Vector3 = o.nodo.global_position
		var q := PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * .5, 1)
		if spazio.intersect_ray(q).is_empty():
			sospesi += 1
	var una_b := -1
	var un_m := -1
	for id in lan.oggetti:
		var o: Dictionary = lan.oggetti[id]
		if M.piano_di(o.nodo.global_position.y) in [29, 30]:
			if o.tipo == "bottiglia" and una_b < 0 and o.nodo.global_position.y - M.y(M.piano_di(o.nodo.global_position.y)) > .4:
				una_b = id
			if o.tipo == "mattone" and un_m < 0:
				un_m = id
	await _guarda_oggetto(lan, una_b, "bottiglia_tavolo")
	await _guarda_oggetto(lan, un_m, "mattone_macerie")
	_esito("oggetti posati nella torre", bottiglie >= 3 and mattoni >= 5 and sospesi <= 2,
			"bottiglie %d  mattoni %d  senza appoggio %d" % [bottiglie, mattoni, sospesi])

	# 6. La bottiglia lanciata lungo il corridoio si rompe e richiama la creatura che dorme più in là.
	liv.salva_checkpoint("prova_mischia")
	var id_b := _primo(lan, "bottiglia")
	lan._prendi(id_b)
	var presa: bool = lan.mano == "bottiglia"
	_metti_giocatore(Vector3(-14.0, y29, 0), Vector3.RIGHT, .12)
	var lontana := _creatura(Vector3(-2.0, y29, 0), Vector3.LEFT)
	await _aspetta(.3)
	if cartella != "":
		Input.action_press("g_lancia")
		lan.mirando = true
		await _aspetta(.3)
		await _foto("traiettoria")
		Input.action_release("g_lancia")
		lan.mirando = false
		lan._mostra_arco(false)
	lan.lancia()
	tempo = 0.0
	while tempo < 4.0 and not lan._voli.is_empty():
		await _aspetta(.05)
		tempo += .05
	var rotta: bool = id_b in lan.via and lan._voli.is_empty() and lan.mano == ""
	await _aspetta(.2)
	_esito("bottiglia: si rompe e richiama", presa and rotta and lontana.stato == lontana.CERCA,
			"presa %s  rotta %s  creatura %d  cocci %d" % [presa, rotta, lontana.stato, lan._cocci.size()])
	lontana.queue_free()
	if cartella != "" and not lan._cocci.is_empty():
		var cp: Vector3 = lan._cocci[0].global_position
		_metti_giocatore(Vector3(cp.x - 1.2, y29, cp.z), Vector3.RIGHT)
		g.occhio.rotation.x = -.75
		await _aspetta(.3)
		await _foto("cocci")

	# 7. Il mattone resta a terra, si riprende.
	var id_m := _primo(lan, "mattone")
	lan._prendi(id_m)
	_metti_giocatore(Vector3(-14.0, y29, 0), Vector3.RIGHT, .25)
	await _aspetta(.1)
	lan.lancia()
	tempo = 0.0
	while tempo < 8.0 and not lan._voli.is_empty():
		await _aspetta(.1)
		tempo += .1
	var nodo: Node3D = lan.oggetti[id_m].nodo
	var a_terra: bool = absf(nodo.global_position.y - y29) < .35 and nodo.visible and not id_m in lan.via
	var lontano: bool = nodo.global_position.x > -12.5
	_esito("mattone: resta a terra lontano", a_terra and lontano, "%s in %.1fs" % [nodo.global_position.snapped(Vector3.ONE * .01), tempo])
	var testo: String = lan._testo(id_m)
	lan._prendi(id_m)
	_esito("mattone: si riprende", testo.begins_with("[E] Take") and lan.mano == "mattone", testo)

	# 8. Ripartenza dal checkpoint: niente in mano, la bottiglia rotta torna al suo posto.
	liv.ripristina_checkpoint()
	await _aspetta(.1)
	var b: Dictionary = lan.oggetti[id_b]
	_esito("checkpoint: tutto com'era", lan.mano == "" and not id_b in lan.via and b.nodo.visible \
			# (La bottiglia ha la fisica: si assesta di qualche millimetro sul suo piano.)
			and b.nodo.global_transform.origin.distance_to(b.inizio.origin) < .05 and lan._cocci.is_empty(),
			"mano «%s» via %s visibile %s scarto %.3f cocci %d" % [lan.mano, id_b in lan.via, b.nodo.visible,
				b.nodo.global_transform.origin.distance_to(b.inizio.origin), lan._cocci.size()])

	# 9. Morte: in mezzo al corridoio la clip la stende e resta così; contro il muro le ossa fisiche la
	# posano. In tutti e due i casi il corpo resta sopra il pavimento e disteso (non si rimpicciolisce).
	for caso in [["morte in mezzo al corridoio", Vector3(-8.0, y29, 0), false], ["morte contro il muro", Vector3(-8.0, y29, -.85), true]]:
		_metti_giocatore(Vector3(-14.0, y29, 0), Vector3.RIGHT)
		var c := _creatura(caso[1], Vector3.LEFT)
		await _aspetta(.3)
		c.muori()
		await _aspetta(2.6)
		var afflosciata := c.find_children("Ossa", "PhysicalBoneSimulator3D", true, false).size() == 1
		var sk: Skeleton3D = c.modello.find_children("*", "Skeleton3D", true, false)[0]
		var piu_basso := INF
		var disteso := 0.0
		var bacino: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("pelvis")).origin
		for i in sk.get_bone_count():
			var p: Vector3 = sk.global_transform * sk.get_bone_global_pose(i).origin
			piu_basso = minf(piu_basso, p.y)
			disteso = maxf(disteso, p.distance_to(bacino))
		_esito(caso[0], afflosciata == caso[2] and piu_basso > y29 - .08 and disteso > .6,
				"%s  osso più basso %.2f  dal bacino %.2f m" % ["ossa fisiche" if afflosciata else "clip", piu_basso - y29, disteso])
		c.queue_free()

	# Il giocatore cammina dentro una creatura che lo attacca: lei resta a un braccio e si vede (prima la
	# testa del modello entrava nella telecamera e la creatura spariva mentre colpiva).
	var verso_c := Vector3(-8.0, y29, 0)
	_metti_giocatore(verso_c, Vector3.LEFT)
	var addosso := _creatura(verso_c + Vector3.LEFT * 1.6, Vector3.RIGHT)
	await _aspetta(.1)
	addosso.insegui()
	var minima := INF
	var sempre_in_vista := true
	for i in 90:
		g.global_position += Vector3.LEFT * .035
		liv.vita.punti = liv.vita.MASSIMO
		await get_tree().physics_frame
		var dist := Vector2(addosso.global_position.x - g.global_position.x, addosso.global_position.z - g.global_position.z).length()
		minima = minf(minima, dist)
		var cam := get_viewport().get_camera_3d()
		var petto: Vector3 = addosso.modello.global_position + Vector3(0, 1.0, 0)
		if cam and (not cam.is_position_in_frustum(petto) or cam.global_position.distance_to(petto) < .6):
			sempre_in_vista = false
	_esito("addosso: il giocatore non le entra dentro, la creatura resta in vista", minima > 1.0 and sempre_in_vista,
			"più vicina %.2f m" % minima)
	addosso.queue_free()

	# Da un piano all'altro non si sente né si vede: corre al 30, sopra una creatura del 29.
	var sotto := _creatura(Vector3(-6.0, y29, 0), Vector3.RIGHT)
	sotto.vista = 12.0
	_metti_giocatore(Vector3(-5.0, M.y(30), 0), Vector3.LEFT)
	await _aspetta(.3)
	g.velocity = Vector3(6.2, 0, 0)
	var attraverso: bool = sotto._sente_passi() or sotto._vede_giocatore()
	_metti_giocatore(Vector3(-1.5, y29, 0), Vector3.LEFT)
	await _aspetta(.3)
	g.velocity = Vector3(6.2, 0, 0)
	var stesso: bool = sotto._sente_passi()
	_esito("piani: correndo al piano di sopra non si sente né si vede; sullo stesso piano sì",
			not attraverso and stesso, "sopra %s, stesso piano %s" % [attraverso, stesso])
	sotto.queue_free()

	# Nidiata: il nido del 30 c'è; una sveglia corre (Run sotto il nome Gallop), morde o balza; uccisa,
	# niente clip: cade libera con le ossa fisiche e si posa sul pavimento, stesa.
	var nido := 0
	for f in liv.fuga.mostri:
		if f.piccola and absf(f.global_position.y - M.y(30)) < .3:
			nido += 1
	_esito("nidiata: tre nel nido del 30", nido == 3, "%d" % nido)
	_metti_giocatore(Vector3(-14.0, y29, 0), Vector3.RIGHT)
	var n: CharacterBody3D = MOSTRO.new()
	n.rendi_nidiata()
	liv.torre.radici[29].add_child(n)
	n.global_position = Vector3(-6.5, y29, 0)
	n.rotation.y = atan2(-1.0, 0.0)
	n.collega(liv, g)
	await _aspetta(.2)
	var nomi_ok: bool = not n.anim.has_animation(&"Death_Quadruped")
	for c in [&"Gallop", &"Idle_Quadruped", &"Lunge", &"Roar_Quadruped", &"Drop", &"Volo"]:
		nomi_ok = nomi_ok and n.anim.has_animation(c)
	n.insegui()
	var clip_viste := {}
	var piu_vicina := INF
	# Le lambda copiano le variabili: il conteggio sta in un array.
	var morsi := [0]
	liv.vita.ferito.connect(func(_rimasti: float) -> void: morsi[0] += 1)
	for i in 150:
		await _aspetta(1.0 / 30.0)
		clip_viste[n.anim.current_animation] = true
		piu_vicina = minf(piu_vicina, Vector2(n.global_position.x - g.global_position.x, n.global_position.z - g.global_position.z).length())
	var attacca := clip_viste.has(&"Lunge") or clip_viste.has(&"Volo") or clip_viste.has(&"Swipe_Standing")
	_esito("nidiata: insegue di corsa, attacca e morde", nomi_ok and clip_viste.has(&"Gallop") and attacca
			and piu_vicina < 1.6 and morsi[0] >= 2,
			"clip %s  più vicina %.2f m  morsi %d" % [", ".join(clip_viste.keys()), piu_vicina, morsi[0]])
	n.stordisci(Vector3.LEFT, 1.0, 100.0)
	await _aspetta(2.6)
	var libera := n.find_children("Ossa", "PhysicalBoneSimulator3D", true, false).size() == 1
	var sk_n: Skeleton3D = n.modello.find_children("*", "Skeleton3D", true, false)[0]
	var basso_n := INF
	var alto_n := -INF
	for i in sk_n.get_bone_count():
		var p: Vector3 = sk_n.global_transform * sk_n.get_bone_global_pose(i).origin
		basso_n = minf(basso_n, p.y)
		alto_n = maxf(alto_n, p.y)
	_esito("nidiata: uccisa cade libera (ossa fisiche) e resta sul pavimento", not n.e_viva() and libera
			and basso_n > y29 - .06 and alto_n < y29 + .45,
			"osso più basso %.2f  più alto %.2f" % [basso_n - y29, alto_n - y29])
	n.queue_free()

	var ok := not false in esiti
	print("MISCHIA ", "OK" if ok else "FALLITO", " (%d casi)" % esiti.size())
	get_tree().quit(0 if ok else 1)


func _primo(lan: Node, tipo: String) -> int:
	for id in lan.oggetti:
		if lan.oggetti[id].tipo == tipo and not id in lan.via:
			return id
	return -1

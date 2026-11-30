extends Node
## Prova degli agguati della torre (sequenze/agguati.gd, mostri/agguato.gd) e del bilancio dei colpi:
##   godot --headless --path . res://Game/Fase1/Fase1.tscn -- --agguati
## Casi: bussano alla porta di casa dopo il piede di porco; nel 31B la creatura esce dalla camera, urla,
## sparisce fuori dalla finestra e non ferisce; al 29H appare alle spalle, vicina, e attacca; al 22H è
## rannicchiata e ferma finché non si va al kit, poi scatta; il checkpoint la rimette nascosta; una
## creatura comune vuole quattro colpi al corpo; colpita mentre carica a volte scarta di lato.
## Alla fine "AGGUATI OK" o "AGGUATI FALLITO".

const M := preload("res://Game/Fase1/torre/misure.gd")
const MOSTRO := preload("res://Game/Fase1/mostri/mostro.gd")
const PORTA := preload("res://Game/Nucleo/porta.gd")

var liv: Node3D
var g: CharacterBody3D
var esiti: Array[bool] = []
var _immortale := true


func _init(livello: Node3D) -> void:
	liv = livello


func _ready() -> void:
	g = liv.giocatore
	# Se un caso si pianta (errore di script) la prova non resta appesa.
	get_tree().create_timer(300.0).timeout.connect(func() -> void:
		print("AGGUATI FALLITO (tempo scaduto)")
		get_tree().quit(1))
	_esegui.call_deferred()


func _esito(titolo: String, ok: bool, nota := "") -> void:
	print("  ", "ok  " if ok else "NO  ", titolo, ("  " + nota) if nota != "" else "")
	esiti.append(ok)


func _aspetta(secondi: float) -> void:
	var t := 0.0
	while t < secondi:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if _immortale:
			liv.vita.punti = liv.vita.MASSIMO


func _metti_giocatore(p: Vector3, verso: Vector3) -> void:
	g.global_position = p
	g.velocity = Vector3.ZERO
	g.rotation.y = atan2(-verso.x, -verso.z)
	g.occhio.rotation.x = 0.0
	liv.torre.aggiorna_visibili(p.y)


func _piatta(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _esegui() -> void:
	while not liv.assestamento.finito:
		await get_tree().physics_frame
	var t: Node3D = liv.torre
	for n in [29, 22]:
		var regione := t.radici[n].get_node_or_null("Navigazione") as NavigationRegion3D
		while regione == null or regione.navigation_mesh == null or regione.navigation_mesh.get_polygon_count() == 0:
			await get_tree().create_timer(.2).timeout
			regione = t.radici[n].get_node_or_null("Navigazione") as NavigationRegion3D
	await get_tree().create_timer(.6).timeout
	liv.inizia()
	var ag: Node = liv.agguati
	var p31 = t.piani[31]
	var p22 = t.piani[22]
	_esito("agguati: 31C, 31B, 22H (al 29H niente creatura)", ag.agguati.size() == 2 and not ag.agguati.has("quadri") and ag.has_method("scatta"))
	var cp: Dictionary = liv._checkpoint.duplicate(true)

	# 31C: bussano, la porta sbarrata regge.
	var porta: Node3D = t.punto("porta_casa")
	_metti_giocatore(p31.pt("C", 4.0, 3.0), Vector3(0, 0, 1))
	liv.stato["piede_di_porco"] = true
	await _aspetta(7.0)
	_esito("31C: preso il piede di porco nessuno bussa (al 31 niente rumori di creature)", not ag._bussato
			and porta.stato == PORTA.SBARRATA)

	# 31B: dalla camera, urla, fuori dalla finestra. Non ferisce.
	var vicino: Node = ag.agguati.vicino
	var mv: CharacterBody3D = vicino.m
	_esito("31B: prima di scattare la creatura non si vede", not mv.visible)
	_metti_giocatore(p31.pt("B", 6.6, 1.0), Vector3(1, 0, 0))
	var vita_prima: float = liv.vita.punti
	_immortale = false
	var vista := false
	var piu_vicina := INF
	for i in 120:
		await get_tree().physics_frame
		if mv.visible:
			vista = true
			piu_vicina = minf(piu_vicina, _piatta(mv.global_position, g.global_position))
	await _aspetta(3.5)
	_immortale = true
	_esito("31B: esce, si fa vedere e sparisce", vista and vicino.scattato and not mv.visible,
			"più vicina %.1f m" % piu_vicina)
	_esito("31B: solo spavento, nessuna ferita", liv.vita.punti >= vita_prima and piu_vicina > 1.5)

	# 22H: rannicchiata, ferma, finché non si va al kit.
	var server: Node = ag.agguati.server
	var ms: CharacterBody3D = server.m
	_metti_giocatore(p22.pt("H", 2.4, .8), Vector3(1, 0, 0))
	await _aspetta(2.0)
	_esito("22H: dalla porta non si accorge di nulla", ms.stato == ms.DORME and ms.visible)
	_metti_giocatore(p22.pt("H", 7.3, 1.3), Vector3(1, 0, 0))
	var scatta := false
	for i in 180:
		await get_tree().physics_frame
		liv.vita.punti = liv.vita.MASSIMO
		if ms.stato in [ms.ALLERTA, ms.INSEGUE, ms.ATTACCA]:
			scatta = true
	_esito("22H: al kit scatta", scatta and server.scattato)

	# Checkpoint: tornano nascoste e l'agguato si riarma.
	liv._checkpoint = cp
	liv.ripristina_checkpoint()
	await _aspetta(.5)
	_esito("checkpoint: 22H di nuovo rannicchiata",
			ms.stato == ms.DORME and not server.scattato and _piatta(ms.global_position, server.dove) < .2)

	# Bilancio: quattro colpi al corpo per una creatura comune; colpita mentre carica a volte scarta.
	var c: CharacterBody3D = MOSTRO.new()
	c.variante = "base"
	t.radici[29].add_child(c)
	c.global_position = Vector3(-8.0, M.y(29), 0)
	c.collega(liv, g)
	_metti_giocatore(Vector3(-14.0, M.y(29), 0), Vector3(1, 0, 0))
	await _aspetta(.3)
	var colpi := 0
	var danno: float = g.DANNO_COLPO
	while c.e_viva() and colpi < 8:
		c.colpito(danno, c.global_position + Vector3(0, .5, 0), Vector3.ZERO, Vector3(1, 0, 0))
		colpi += 1
	_esito("una creatura comune vuole quattro colpi al corpo", colpi == 4, "%d" % colpi)
	c.queue_free()
	var scarti := 0
	for k in 12:
		var s: CharacterBody3D = MOSTRO.new()
		s.variante = "base"
		s.vita_massima = 150.0
		t.radici[29].add_child(s)
		s.global_position = Vector3(-6.0, M.y(29), 0)
		s.collega(liv, g)
		await _aspetta(.1)
		s.insegui()
		await _aspetta(.3)
		s.colpito(5.0, s.global_position + Vector3(0, .5, 0), Vector3.ZERO, Vector3(1, 0, 0))
		if s._scarto.length() > 1.0:
			scarti += 1
		s.queue_free()
	_esito("colpita mentre carica a volte scarta di lato", scarti >= 2 and scarti <= 11, "%d su 12" % scarti)

	# Intelligenza: vista vera (cono, muri), spari che danno solo la zona, caccia con memoria.
	var y29 := M.y(29)
	for m in get_tree().get_nodes_in_group("creature"):
		if m.get_parent() == t.radici[29]:
			m.process_mode = Node.PROCESS_MODE_DISABLED
	var v: CharacterBody3D = MOSTRO.new()
	v.variante = "base"
	t.radici[29].add_child(v)
	v.global_position = Vector3(-4.0, y29, 0)
	v.collega(liv, g)
	_metti_giocatore(Vector3(-10.0, y29, 0), Vector3(1, 0, 0))
	g.torcia.visible = true
	await _aspetta(.4)
	v.rotation.y = atan2(1.0, 0.0)
	var di_spalle: bool = v._vede_giocatore()
	v.rotation.y = atan2(-1.0, 0.0)
	var davanti: bool = v._vede_giocatore()
	_esito("vista: di spalle a 6 m non lo vede, davanti sì", not di_spalle and davanti)
	v.rotation.y = atan2(1.0, 0.0)
	v.stato = v.DORME
	v.senti(g.global_position)
	_esito("sparo senza vederlo: va a vedere la zona, non insegue", v.stato == v.CERCA)
	v.insegui()
	await _aspetta(.6)
	var dove_era := g.global_position
	_metti_giocatore(Vector3(10.0, M.y(22), -.2), Vector3(1, 0, 0))
	var scala := false
	var cerca := false
	for i in 900:
		await get_tree().physics_frame
		liv.vita.punti = liv.vita.MASSIMO
		if v.stato == v.SCALA:
			scala = true
		if v.stato == v.CERCA:
			cerca = true
			break
	_esito("perso di vista: va dov'era e cerca lì, non lo segue", cerca and not scala
			and _piatta(v.global_position, dove_era) < 4.0 and absf(v.global_position.y - y29) < 1.0,
			"a %.1f m da dov'era" % _piatta(v.global_position, dove_era))
	var calma := false
	for i in 1500:
		await get_tree().physics_frame
		liv.vita.punti = liv.vita.MASSIMO
		if v.stato in [v.DORME, v.VAGA]:
			calma = true
			break
	_esito("finita la ricerca smette di cacciare", calma)
	v.queue_free()

	# Infezione: le uova ci sono, stanno sul pavimento e un colpo di pistola le rompe.
	var uova: Array = liv.uova()
	_esito("infezione: uova nella torre (30B, caveau)", uova.size() >= 6, "%d" % uova.size())
	var a_terra := 0
	for u: Node3D in uova:
		var piano := M.piano_di(u.global_position.y)
		if absf(u.global_position.y - M.y(piano)) < .12:
			a_terra += 1
	_esito("infezione: tutte le uova poggiano sul pavimento", a_terra == uova.size(), "%d su %d" % [a_terra, uova.size()])
	if not uova.is_empty():
		var u: Node = uova[0]
		u.colpito(g.DANNO_COLPO, u.global_position + Vector3(0, .3, 0), Vector3.UP, Vector3(1, 0, 0))
		_esito("infezione: un colpo rompe l'uovo", u.e_rotto)

	var ok := not false in esiti
	print("AGGUATI ", "OK" if ok else "FALLITO", " (%d casi)" % esiti.size())
	get_tree().quit(0 if ok else 1)

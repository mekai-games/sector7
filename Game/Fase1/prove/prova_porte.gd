extends Node
## Prova delle creature sulle porte (niente giocatore che gioca: il giocatore sta fermo in un punto).
##   godot --headless --path . res://Game/Fase1/Fase1.tscn -- --porte
## Per ogni caso una o più creature inseguono il giocatore attraverso una porta: il caso passa se
## arrivano a portata entro il tempo e non restano piantate (ferme mentre inseguono) per più di 1,5 s.
## Stampa una riga per caso e alla fine "PORTE OK" o "PORTE FALLITO".

const M := preload("res://Game/Fase1/torre/misure.gd")
const PORTA := preload("res://Game/Nucleo/porta.gd")
const MOSTRO := preload("res://Game/Fase1/mostri/mostro.gd")
const LIMITE := 16.0
const ARRIVO := 2.3

var liv: Node3D
var g: CharacterBody3D
var esiti: Array[bool] = []
var ossa_dentro := {}
## Tutti gli inseguimenti: campioni e campioni con un osso nei muri.
var campioni_tot := 0
var nei_muri_tot := 0


func _init(livello: Node3D) -> void:
	liv = livello


func _ready() -> void:
	g = liv.giocatore
	_esegui.call_deferred()


func _esegui() -> void:
	while not liv.assestamento.finito:
		await get_tree().physics_frame
	# La navigazione si cuoce in un thread dopo l'assestamento: si aspettano le tre regioni.
	var t: Node3D = liv.torre
	for n in [30, 29, 22]:
		var regione := t.radici[n].get_node_or_null("Navigazione") as NavigationRegion3D
		while regione == null or regione.navigation_mesh == null or regione.navigation_mesh.get_polygon_count() == 0:
			await get_tree().create_timer(.2).timeout
			regione = t.radici[n].get_node_or_null("Navigazione") as NavigationRegion3D
	await get_tree().create_timer(.5).timeout
	Engine.time_scale = 2.0
	var y30 := M.y(30)
	var y29 := M.y(29)
	var y22 := M.y(22)
	var p30 = t.piani[30]
	var p29 = t.piani[29]
	var p22 = t.piani[22]
	# Le creature del 30 in giro tra stanze, brecce e mobili (giocatore lontano): il modello non entra nei muri.
	g.global_position = Vector3(-14.0, y22, 0)
	var furtive: Array = liv.fuga.mostri
	var campioni := 0
	var nei_muri := 0
	var t0 := 0.0
	while t0 < 24.0:
		await get_tree().physics_frame
		t0 += get_physics_process_delta_time()
		for m in furtive:
			if m.e_viva() and m.stato == m.VAGA and Engine.get_physics_frames() % 4 == 0:
				campioni += 1
				if _ossa_nei_muri(m):
					nei_muri += 1
	var ok_giro := campioni > 50 and nei_muri <= campioni * .05
	print("  ", "ok  " if ok_giro else "NO  ", "30: creature in giro tra le stanze  nei muri %d%% (%d campioni)" % [
			roundi(100.0 * nei_muri / maxi(campioni, 1)), campioni])
	esiti.append(ok_giro)
	# Il 30 sventrato: dalle stanze, per le brecce, fino al corridoio di servizio e alla camera del 30B.
	await _caso("30: cucina → corridoio di servizio, per le brecce", [p30.pt("C", 3.0, 2.0)], t.punto("dentro_servizio"))
	await _caso("30: soggiorno → camera del 30B", [p30.pt("D", 6.0, 2.0)], p30.pt("B", 6.0, 2.0))
	await _caso("30: corridoio ovest → ufficio 30F", [Vector3(-12.0, y30, 0)], p30.pt("F", 6.0, 2.0))
	# Porta aperta, dalla stanza al corridoio (29B, la mutata).
	t.porta(29, "B").imposta(PORTA.APERTA)
	await _caso("29B stanza → corridoio", [t.punto("mostro_b")], Vector3(p29.x0("B") + 3.6, y29, .2))
	# Porta chiusa: la sfonda (29F).
	t.porta(29, "F").imposta(PORTA.CHIUSA)
	await _caso("29F porta chiusa → corridoio", [t.punto("mostro_f")], Vector3(p29.x0("F") + 4.0, y29, -.3))
	# Dal corridoio dentro la stanza.
	t.porta(29, "B").imposta(PORTA.APERTA)
	await _caso("corridoio 29 → dentro 29B", [Vector3(-16.0, y29, 0)], t.punto("dentro_b"))
	# Due creature dalla stessa porta.
	await _caso("29B due creature → corridoio", [t.punto("mostro_b"), t.punto("mostro_b") + Vector3(-1.2, 0, -.6)],
			Vector3(p29.x0("B") - 1.0, y29, .3))
	# Due creature dal corridoio nella stanza 29D (porta a est del vano).
	t.porta(29, "D").imposta(PORTA.APERTA)
	await _caso("corridoio 29 → dentro 29D, due", [Vector3(-2.0, y29, .4), Vector3(-3.0, y29, -.4)],
			p29.pt("D", 5.5, 3.0))
	# Piano 22: laboratorio 22C e uffici 22G.
	t.porta(22, "C").imposta(PORTA.CHIUSA)
	await _caso("22C laboratorio → corridoio", [p22.pt("C", 3.0, 4.0)], Vector3(p22.x0("C") + 4.0, y22, .3))
	t.porta(22, "G").imposta(PORTA.APERTA)
	await _caso("corridoio 22 → dentro 22G", [Vector3(6.0, y22, 0)], p22.pt("G", 3.0, 5.0))
	# Sala quadri 29H e stanza di servizio del 29 (porta chiusa: la sfonda).
	t.porta(29, "H").imposta(PORTA.APERTA)
	await _caso("corridoio 29 → dentro 29H", [Vector3(-4.0, y29, 0)], p29.pt("H", 4.0, 6.0))
	var servizio: Node3D = t.porta(29, "servizio")
	if servizio:
		servizio.imposta(PORTA.CHIUSA)
		await _caso("corridoio 29 → servizio (porta chiusa)", [Vector3(-6.0, y29, 0)], t.punto("arrivo_servizio"))
	# La porta chiusa in faccia a una creatura nel vano: non deve restarci incastrata.
	t.porta(29, "B").imposta(PORTA.APERTA)
	await _caso("29B porta chiusa con la creatura nel vano", [p29.pt("B", 1.06, .9)], Vector3(p29.x0("B") + 3.0, y29, .3),
			func() -> void: t.porta(29, "B").chiudi())
	# Sbattuta alle spalle: il giocatore passa la porta del 29D, senza girarsi preme E; la creatura che
	# lo insegue deve sfondarla a spallate, e questo gli dà qualche secondo.
	var porta_d: Node3D = t.porta(29, "D")
	porta_d.imposta(PORTA.APERTA)
	var c: Vector3 = porta_d.centro_vano()
	var n: Vector3 = porta_d.normale_chiusa()
	var verso_stanza := n if absf((c + n).z) > absf(c.z) else -n
	g.global_position = c + verso_stanza * 1.4
	g.velocity = Vector3.ZERO
	g.rotation.y = atan2(-verso_stanza.x, -verso_stanza.z)
	liv.torre.aggiorna_visibili(y29)
	await get_tree().physics_frame
	g._cerca_porta = 0.0
	g._cerca_bersaglio()
	var vista: bool = g.porta_alle_spalle == porta_d
	var e := InputEventAction.new()
	e.action = "g_usa"
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().physics_frame
	e = InputEventAction.new()
	e.action = "g_usa"
	e.pressed = false
	Input.parse_input_event(e)
	await get_tree().create_timer(.3 * Engine.time_scale).timeout
	var chiusa: bool = porta_d.stato == PORTA.CHIUSA
	var m: CharacterBody3D = MOSTRO.new()
	m.vista = 30.0
	t.radici[29].add_child(m)
	m.global_position = c - verso_stanza * 3.0
	m.collega(liv, g)
	await get_tree().physics_frame
	m.insegui()
	var tempo := 0.0
	var rotta_a := -1.0
	while tempo < 12.0:
		await get_tree().physics_frame
		tempo += get_physics_process_delta_time()
		liv.vita.punti = liv.vita.MASSIMO
		if rotta_a < 0.0 and porta_d.e_rotta:
			rotta_a = tempo
		if m.global_position.distance_to(g.global_position) < 2.0:
			break
	var esito := vista and chiusa and rotta_a >= 2.0 and tempo < 12.0
	print("  ", "ok  " if esito else "NO  ", "29D sbattuta alle spalle  vista %s  chiusa %s  sfondata a %.1fs  arrivo %.1fs" % [vista, chiusa, rotta_a, tempo])
	esiti.append(esito)
	m.queue_free()
	# Le scale non sono un rifugio: il giocatore scende al 29 per la scala di servizio (tagliafuoco
	# aperta), la creatura del 30 va all'imbocco, fa le rampe e lo raggiunge di sotto.
	for caso in [["30 → 29 per la scala di servizio", Vector3(0, y30, 2.6), t.punto("pistola") - Vector3(0, .02, 0), 29],
			["29 → 30 per la scala di servizio", Vector3(1.0, y29, 6.0), Vector3(0, y30, 2.0), 30],
			["30 → 31 per la scala principale", Vector3(11.5, y30, 0), Vector3(14.0, M.y(31), -4.7), 31]]:
		var porta_s: Node3D = t.porte_piano(30).get("tagliafuoco") if t.has_method("porte_piano") else p30.porte.get("tagliafuoco")
		if porta_s:
			porta_s.imposta(PORTA.APERTA)
		g.global_position = caso[2]
		g.velocity = Vector3.ZERO
		liv.torre.aggiorna_visibili(caso[2].y)
		var sc: CharacterBody3D = MOSTRO.new()
		sc.vista = 30.0
		t.radici[M.piano_di(caso[1].y)].add_child(sc)
		sc.global_position = caso[1]
		sc.collega(liv, g)
		await get_tree().physics_frame
		sc.insegui()
		var tt := 0.0
		var scala_fatta := false
		while tt < 20.0:
			await get_tree().physics_frame
			tt += get_physics_process_delta_time()
			liv.vita.punti = liv.vita.MASSIMO
			g.global_position = caso[2]
			if sc.stato == sc.SCALA:
				scala_fatta = true
			if Vector2(sc.global_position.x - g.global_position.x, sc.global_position.z - g.global_position.z).length() < 2.3 \
					and absf(sc.global_position.y - g.global_position.y) < 1.0:
				break
		# Arrivata: o lo prende sull'ultima rampa, o è già passata sotto il piano d'arrivo.
		var arrivata: bool = tt < 20.0 and (sc.stato == sc.SCALA or sc.get_parent() == t.radici[caso[3]])
		print("  ", "ok  " if arrivata and scala_fatta else "NO  ", caso[0], "  scala %s  arrivo %s  %s" % [scala_fatta,
				("%.1fs" % tt) if tt < 20.0 else "NO", _v(sc.global_position)])
		esiti.append(arrivata and scala_fatta)
		sc.queue_free()
		await get_tree().physics_frame
	var quota := float(nei_muri_tot) / maxi(campioni_tot, 1)
	print("  ", "ok  " if quota <= .15 else "NO  ", "inseguimenti: qualche osso nei muri nel %d%% dei campioni (%d)" % [
			roundi(quota * 100.0), campioni_tot])
	esiti.append(quota <= .15)
	if "--dettaglio" in OS.get_cmdline_user_args():
		var voci := ossa_dentro.keys()
		voci.sort_custom(func(a, b): return ossa_dentro[a] > ossa_dentro[b])
		for k in voci.slice(0, 14):
			print("    dentro: ", k, " ", ossa_dentro[k])
	var ok := not false in esiti
	print("PORTE ", "OK" if ok else "FALLITO", " (%d casi)" % esiti.size())
	Engine.time_scale = 1.0
	get_tree().quit(0 if ok else 1)


func _caso(titolo: String, partenze: Array, meta: Vector3, dopo_un_attimo := Callable()) -> void:
	g.global_position = meta
	g.velocity = Vector3.ZERO
	liv.torre.aggiorna_visibili(meta.y)
	var radice: Node3D = liv.torre.radici[M.piano_di(meta.y)]
	var mostri: Array[CharacterBody3D] = []
	for p in partenze:
		var m: CharacterBody3D = MOSTRO.new()
		m.vista = 30.0
		radice.add_child(m)
		m.global_position = p
		m.collega(liv, g)
		mostri.append(m)
	await get_tree().physics_frame
	for m in mostri:
		m.insegui()
	var tempo := 0.0
	var arrivati := {}
	var fermo := {}
	var peggio := 0.0
	var dove := {}
	var campioni := 0
	var nei_muri := 0
	var conta := 0
	while tempo < LIMITE and arrivati.size() < mostri.size():
		await get_tree().physics_frame
		var dt := get_physics_process_delta_time()
		var prima := tempo
		tempo += dt
		if dopo_un_attimo.is_valid() and prima < .15 and tempo >= .15:
			dopo_un_attimo.call()
		liv.vita.punti = liv.vita.MASSIMO
		for m in mostri:
			if arrivati.has(m):
				continue
			var d := Vector2(m.global_position.x - meta.x, m.global_position.z - meta.z).length()
			if d < ARRIVO:
				arrivati[m] = tempo
				continue
			if m.stato == m.INSEGUE and m.get_real_velocity().length() < .3:
				fermo[m] = fermo.get(m, 0.0) + dt
				if fermo[m] > peggio:
					peggio = fermo[m]
					dove[m] = m.global_position
			else:
				fermo[m] = 0.0
		conta += 1
		if conta % 4 == 0:
			for m in mostri:
				if arrivati.has(m):
					continue
				campioni += 1
				if _ossa_nei_muri(m):
					nei_muri += 1
	# La porta chiusa su una creatura nel vano: lì dentro c'è per forza, la misura non conta.
	if not dopo_un_attimo.is_valid():
		campioni_tot += campioni
		nei_muri_tot += nei_muri
	var esito := arrivati.size() == mostri.size() and peggio < 1.5
	var tempi := []
	for m in mostri:
		tempi.append("%.1fs" % arrivati[m] if arrivati.has(m) else "NO (%s)" % _v(m.global_position))
	print("  ", "ok  " if esito else "NO  ", titolo, "  arrivo ", ", ".join(tempi), "  fermo max %.2fs" % peggio,
			"  nei muri %d%%" % roundi(100.0 * nei_muri / maxi(campioni, 1)),
			("  a " + _v(dove.values()[0])) if peggio >= 1.5 and not dove.is_empty() else "")
	esiti.append(esito)
	for m in mostri:
		m.queue_free()
	await get_tree().physics_frame


## Un osso del modello (non le dita) dentro un muro, un mobile o una porta chiusa.
func _ossa_nei_muri(m: CharacterBody3D) -> bool:
	var sk: Skeleton3D = m.modello.find_children("*", "Skeleton3D", true, false)[0]
	var q := PhysicsPointQueryParameters3D.new()
	q.collision_mask = 1 | 1024
	# Tutte le ossa tranne le dita (punte di artigli contro il muro non si vedono).
	for i in sk.get_bone_count():
		var nome := sk.get_bone_name(i).to_lower()
		if nome.contains("finger") or nome.contains("toe") or nome.contains("jaw") or nome.contains("tip") \
				or nome.contains("digit") or nome == "root":
			continue
		q.position = sk.global_transform * sk.get_bone_global_pose(i).origin
		if not g.get_world_3d().direct_space_state.intersect_point(q, 1).is_empty():
			var chiave := "%s %s" % [nome, m.anim.current_animation]
			ossa_dentro[chiave] = ossa_dentro.get(chiave, 0) + 1
			return true
	return false


func _v(p: Vector3) -> String:
	return "%.2f, %.2f, %.2f" % [p.x, p.y, p.z]

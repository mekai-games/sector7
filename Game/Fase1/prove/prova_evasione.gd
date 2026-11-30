extends Node
## Collaudo della fuga finale (sequenze/evasione.gd):
##   godot --headless --path . res://Game/Fase1/Fase1.tscn -- --evasione
## Dal caveau: shard, impulso, la grata aperta col piede di porco, giù nel cunicolo
## del 21, la scena (versi, torcia, l'orda che esce), chi si ferma viene preso e riparte dal cunicolo, la
## corsa fino alla crepa, il salto guidato, il palazzo di fronte, l'orologio, il Prima, la fine della fase.
## Con finestra:
##   -- --evasione --misura_impulso [--foto <cartella>]   durata dei fotogrammi dall'impulso alla scena
##   -- --evasione_cattura <cartella>                      foto dei momenti della fuga

const M := preload("res://Game/Fase1/torre/misure.gd")

var liv: Node3D
var g: CharacterBody3D
var esiti: Array[bool] = []
## Con una cartella (`-- --evasione_cattura <cartella>`) fotografa i momenti della fuga invece di collaudarla.
var cartella := ""
## Creature che inseguono o colpiscono senza che il giocatore possa vederle (piano spento, nascoste, in
## un'altra epoca, sopra il soffitto): nome -> descrizione della prima volta.
var invisibili := {}
var _sonda := 0
## Orda nel cunicolo, dall'inizio della scena al salto: cambi di superficie per creatura e passaggi in
## volo (salto o caduta invece di girare attorno allo spigolo). Contati nell'ultima corsa fino al salto.
var _cambi := {}
var _voli := 0
var _stato_prec := ""
var cambi_corsa := -1
var voli_corsa := -1
## Distanza minima (in piano) tra il giocatore e una creatura sveglia e libera.
var piu_vicina := INF


func _init(livello: Node3D, cartella_foto := "") -> void:
	liv = livello
	cartella = cartella_foto


func _ready() -> void:
	g = liv.giocatore
	# Si resta nella torre a fine fuga: il passaggio al deposito lo prova Game/Prove/prova_raccordo_fasi.gd.
	liv.fine_fase.prosegui = false
	if "--misura_impulso" in OS.get_cmdline_user_args():
		_misura_impulso.call_deferred()
	elif cartella != "":
		_fotografa.call_deferred()
	else:
		_esegui.call_deferred()


func _physics_process(dt: float) -> void:
	_sonda += 1
	if liv == null:
		return
	_conta_superfici(dt)
	for m in get_tree().get_nodes_in_group("creature"):
		var c := m as CharacterBody3D
		if c and c.can_process() and c.is_visible_in_tree() and c.stato in [c.ALLERTA, c.INSEGUE, c.ATTACCA] \
				and absf(c.global_position.y - g.global_position.y) < 1.5:
			piu_vicina = minf(piu_vicina, Vector2(c.global_position.x - g.global_position.x,
					c.global_position.z - g.global_position.z).length())
	if _sonda % 6 != 0:
		return
	for m in get_tree().get_nodes_in_group("creature"):
		var c := m as CharacterBody3D
		if c == null or not c.can_process() or invisibili.has(c.name):
			continue
		if not c.stato in [c.ALLERTA, c.INSEGUE, c.ATTACCA, c.CERCA, c.SFONDA, c.SCALA]:
			continue
		var perche := ""
		if not c.is_visible_in_tree():
			perche = "nascosta"
		elif c.strato_modello and liv.epoca != liv.DOPO:
			perche = "nell'altra epoca"
		elif c.modello and not c.modello.is_visible_in_tree():
			perche = "modello spento"
		if perche != "":
			invisibili[c.name] = "%s (stato %d, %s, a %.1f m)" % [perche, c.stato, c.global_position,
					c.global_position.distance_to(g.global_position)]


func _conta_superfici(dt: float) -> void:
	var ev: Node = liv.evasione
	if ev == null or ev.orda == null:
		return
	if ev.stato != _stato_prec:
		if ev.stato == "scena":
			_cambi.clear()
			_voli = 0
		elif ev.stato == "salto":
			cambi_corsa = 0
			for n in _cambi:
				cambi_corsa = maxi(cambi_corsa, int(_cambi[n][1]))
			voli_corsa = _voli
		_stato_prec = ev.stato
	if not ev.stato in ["scena", "caccia"]:
		return
	for d in ev.orda.membri:
		var m: CharacterBody3D = d.m
		if not d.dentro or not is_instance_valid(m) or not m.e_viva():
			continue
		var voce: Array = _cambi.get(m.name, [m.superficie, 0])
		if voce[0] != m.superficie:
			voce = [m.superficie, int(voce[1]) + 1]
		_cambi[m.name] = voce
		var pas: Dictionary = m._passaggio
		if pas.has("modo") and float(pas.t) <= dt * 1.5 and pas.modo != "spigolo":
			_voli += 1


func _verifica(titolo: String, esito: bool) -> bool:
	print("  ", "ok  " if esito else "NO  ", titolo)
	esiti.append(esito)
	return esito


func _frame(n := 1) -> void:
	for i in n:
		await get_tree().physics_frame


## Al 22 con il caveau aperto; presa la shard, fino all'impulso.
func _fino_all_impulso() -> void:
	var t: Node3D = liv.torre
	var lab: Node = liv.laboratorio
	var ev: Node = liv.evasione
	liv.discesa.stato = "al_22"
	# Come in una partita vera: la porta tagliafuoco del 30 è già passata (i checkpoint dopo la
	# ricordano superata; ripartendo non si deve tornare al 30).
	liv.fuga.stato = "superata"
	g.torcia_disponibile = true
	g.torcia.visible = true
	liv.stato["piede_di_porco"] = true
	g.rinasci(t.punto("dentro_caveau"))
	await _frame(2)
	lab.attiva()
	lab.apri_caveau(true)
	await _frame(2)
	g.rinasci(t.punto("teca") + Vector3(.9, 0, 1.2))
	await _frame(3)
	liv.oggetti.shard._prendi()
	for i in 900:
		await _frame(1)
		if ev.stato == "pronta":
			break


## Alla grata, la si apre e ci si cala; si aspetta di essere nel cunicolo.
func _giu_dalla_grata() -> void:
	var ev: Node = liv.evasione
	var grata: Node3D = liv.torre.piani[22].punti.grata
	g.rinasci(grata.global_position + Vector3(0, 0, -.9))
	await _frame(3)
	ev._usa_grata()
	await _frame(40)
	ev._usa_grata()
	await _fino_a(func() -> bool: return ev.stato == "scena", 8.0)
	await _frame(2)


func _esegui() -> void:
	await _frame(10)
	while not liv.assestamento.finito:
		await _frame(1)
	await _frame(10)
	var t: Node3D = liv.torre
	var lab: Node = liv.laboratorio
	var ev: Node = liv.evasione
	var y := M.y(22)
	var y21 := M.y(21)
	var p22: Dictionary = t.piani[22].punti
	var crepa: Vector3 = t.punto("crepa")
	await _fino_all_impulso()
	_verifica("cristallo: parte la fuga (impulso)", ev.stato == "pronta")
	_verifica("impulso: salta la vetrata, la grata resta al suo posto, il muro del 22E regge",
			not p22.vetrata.visible and p22.grata.visible and p22.muro_22e.visible)
	_verifica("impulso: checkpoint della fuga", liv.id_checkpoint() == "evasione")
	_verifica("impulso: l'E-07 si calibra, niente cambio d'epoca", not liv.puo_cambiare())
	_verifica("impulso: le creature del laboratorio rimaste sono sparite",
			lab.mostri.values().all(func(m): return not m.e_viva() or not m.visible))
	_verifica("impulso: l'obiettivo è la grata", ev._obiettivo == ev.TESTI.OBIETTIVO_GRATA)
	# Fuori dalla sagoma della torre non c'è niente su cui stare (niente pontile).
	var fuori := PhysicsRayQueryParameters3D.create(Vector3(M.X0 - 2.0, y + 1.0, crepa.z), Vector3(M.X0 - 2.0, y21 - 2.0, crepa.z), 1 | 2 | 4)
	_verifica("fuori dalla torre: niente pontile né solaio sporgente",
			g.get_world_3d().direct_space_state.intersect_ray(fuori).is_empty())
	# La grata: col piede di porco, poi giù.
	var grata: Node3D = p22.grata
	g.rinasci(grata.global_position + Vector3(0, 0, -.9))
	await _frame(3)
	_verifica("grata: si fa leva col piede di porco", ev._testo_grata().begins_with("[E] Pry"))
	ev._usa_grata()
	await _frame(40)
	_verifica("grata: aperta, ci si lascia cadere", ev.stato == "aperta" and ev._testo_grata() == "[E] Drop down")
	ev._usa_grata()
	# La caduta è vera: si scende con la gravità, senza nero, e la scena parte solo a terra.
	var nero_max := 0.0
	var scena_in_aria := false
	var quote: Array[float] = []
	for i in 240:
		await get_tree().physics_frame
		nero_max = maxf(nero_max, liv.hud_vita._nero.modulate.a)
		quote.append(g.global_position.y)
		if ev.stato == "scena" and not g.is_on_floor() and g.global_position.y > y21 + .3:
			scena_in_aria = true
		if ev.stato == "scena":
			break
	var scesa_piano := true
	for k in range(1, quote.size()):
		if quote[k - 1] - quote[k] > .6:
			scesa_piano = false
	_verifica("grata: caduta vera fino al 21 (niente nero né salti di posizione), la scena parte a terra",
			ev.stato == "scena" and nero_max < .05 and scesa_piano and not scena_in_aria)
	await _frame(20)
	_verifica("cunicolo: a terra al 21, checkpoint (%.2f)" % g.global_position.y,
			absf(g.global_position.y - y21) < .3 and liv.id_checkpoint() == "cunicolo")
	# Appena atterrati: la scena, con l'orda già nel cunicolo che arriva, a distanza; le ultime ancora oltre
	# l'angolo in fondo (non si vede da dove vengono).
	var nel_corridoio := 0
	var oltre_angolo := 0
	var piu_vicina := INF
	for d in ev.orda.membri:
		var p: Vector3 = d.m.global_position
		if not d.dentro:
			continue
		if p.z > -1.3:
			nel_corridoio += 1
		else:
			oltre_angolo += 1
		piu_vicina = minf(piu_vicina, p.distance_to(g.global_position))
	_verifica("scena: subito all'atterraggio, l'orda è già lì (%d nel corridoio, %d oltre l'angolo)" % [nel_corridoio, oltre_angolo],
			ev.stato == "scena" and not liv.attivo and nel_corridoio >= 4 and oltre_angolo >= 1)
	_verifica("scena: nessuna sbuca vicino (la più vicina a %.1f m)" % piu_vicina, piu_vicina > 9.0)
	await _fino_a(func() -> bool: return ev.stato == "caccia" and liv.attivo, 8.0)
	var sguardo: Vector3 = -g.occhio.global_basis.z
	var uscite: int = ev.orda.membri.filter(func(d): return d.dentro).size()
	_verifica("scena: l'orda viene avanti (%d)" % uscite, uscite >= 6 and ev.orda.attiva)
	_verifica("scena: la camera si gira verso la crepa, a ovest (%.2f)" % sguardo.x, sguardo.x < -.5)
	_verifica("scena: la torcia torna normale (%.0f°)" % g.torcia.spot_angle, g.torcia.spot_angle > 30.0)
	# A. Fermo: preso, si riparte dal cunicolo.
	await _attendi_morte()
	_verifica("fermo davanti all'orda: preso", liv.vita.e_morto)
	await _attendi_ripresa()
	_verifica("preso: si riparte nel cunicolo (grata aperta) e la scena si rifà subito",
			ev.stato in ["sotto", "scena", "caccia"] and absf(g.global_position.y - y21) < .3
			and (p22.grata.get_child(0) as CollisionShape3D).disabled)
	# B. La seconda volta la scena è più corta; si corre fino alla crepa e si salta.
	var t0 := Time.get_ticks_msec()
	await _fino_a(func() -> bool: return ev.stato == "caccia" and liv.attivo, 12.0)
	var durata := (Time.get_ticks_msec() - t0) / 1000.0
	_verifica("seconda volta: scena più corta (%.1f s)" % durata, ev.stato == "caccia" and durata < 7.0)
	var esito := await _corri([Vector3(-9.5, y21, 0.0), Vector3(crepa.x + 1.2, y21, crepa.z)], 6.2)
	_verifica("corsa: chi scatta non viene preso", esito and not liv.vita.e_morto)
	_verifica("corsa: è caccia", ev.orda.caccia)
	_verifica("corsa: \"I have to jump\" e obiettivo del salto", ev._fatti.has("devo_saltare") and ev._fatti.has("spazio"))
	Input.action_press("g_salto")
	await _frame(2)
	Input.action_release("g_salto")
	_verifica("salto: Spazio davanti alla crepa fa partire il salto guidato", ev.stato == "salto")
	var vuoto: float = (liv.torre.punto("crepa") as Vector3).x - liv.palazzo.bordo_solaio()
	var di_lato: float = absf((liv.torre.punto("crepa") as Vector3).z - liv.palazzo.centro_campata())
	_verifica("salto: dritto (%.2f m di lato), un vuoto di %.1f m, tre piani più in basso" % [di_lato, vuoto],
			di_lato < .2 and vuoto > 6.5 and vuoto < 10.0 and liv.palazzo.quota() < M.y(21) - 9.0)
	for i in 900:
		await _frame(1)
		if ev.stato in ["orologio", "atterrato"] and liv.id_checkpoint() == "atterraggio":
			break
	_verifica("salto: si atterra nel palazzo di fronte, nel Dopo",
			ev._fatti.has("atterrato") and liv.epoca == liv.DOPO and absf(g.global_position.y - liv.palazzo.quota()) < .15
			and g.global_position.x < liv.palazzo.bordo_solaio())
	_verifica("salto: checkpoint all'atterraggio", liv.id_checkpoint() == "atterraggio")
	# Senza l'orologio: la creatura che salta il vuoto lo prende.
	for i in 900:
		await get_tree().process_frame
		if ev.stato == "orologio":
			break
	_verifica("salto: l'orda nella crepa, una salta il vuoto, l'E-07 è pronto (rallentatore)",
			ev.stato == "orologio" and ev.orda.radunata and liv.puo_cambiare() and Engine.time_scale < .5)
	var in_vista: Array = ev.orda.membri.filter(func(d: Dictionary) -> bool: return (d.m as Node3D).is_visible_in_tree())
	_verifica("dal palazzo, tre piani sotto, la crepa e l'orda si vedono (%d creature)" % in_vista.size(),
			liv.torre.radici[21].visible and in_vista.size() >= 3)
	await _attendi_morte()
	_verifica("senza l'orologio la creatura lo prende", liv.vita.e_morto and is_equal_approx(Engine.time_scale, 1.0))
	await _attendi_ripresa()
	_verifica("si riparte dall'atterraggio, nel Dopo, l'orda nella crepa (%s)" % str(g.global_position.snapped(Vector3.ONE * .1)),
			liv.epoca == liv.DOPO and ev.orda.radunata and g.global_position.x < liv.palazzo.bordo_solaio()
			and absf(g.global_position.y - liv.palazzo.quota()) < .3)
	# Con l'orologio, mentre la creatura è in volo.
	for i in 900:
		await get_tree().process_frame
		if ev.stato == "orologio":
			break
	await _frame(4)
	var tab := InputEventAction.new()
	tab.action = "g_cambia"
	tab.pressed = true
	Input.parse_input_event(tab)
	await _frame(2)
	tab = InputEventAction.new()
	tab.action = "g_cambia"
	tab.pressed = false
	Input.parse_input_event(tab)
	await _fino_a(func() -> bool: return ev.stato == "finita", 40.0)
	_verifica("orologio in volo: si torna nel Prima, la creatura sparisce, nessuno muore",
			ev._fatti.has("salvo") and liv.epoca == liv.PRIMA and not liv.vita.e_morto)
	# Tornati nel Prima dopo il salto: nel resto della torre non si torna più nel Dopo (Fabio, 25/11).
	_verifica("dopo il salto, nel Prima: niente più cambio d'epoca fino al magazzino", not liv.puo_cambiare() and liv.epoca == liv.PRIMA)
	# Niente nero: il montacarichi, il garage, il camion del convoglio (fine_fase.gd; il deposito lo prova
	# Game/Prove/prova_raccordo_camion.gd).
	await _fino_a(func() -> bool: return liv.fine_fase.uscita_aperta, 10.0)
	_verifica("fine: niente nero, si apre il montacarichi", liv.fine_fase.uscita_aperta and liv.attivo
			and liv.hud_vita._nero.modulate.a < .1)
	var pv: Node3D = liv.palazzo
	g.rinasci(pv.to_global(Vector3(pv.CABINA.get_center().x, pv.y, pv.CABINA.get_center().y + .2)))
	await _fino_a(func() -> bool: return liv.fine_fase._nel_garage, 20.0)
	_verifica("montacarichi: si scende al garage del convoglio", liv.fine_fase._nel_garage
			and absf(g.global_position.y - pv.y_garage) < .6 and liv.attivo)
	liv.fine_fase._sali()
	await _fino_a(func() -> bool: return pv.camion.in_marcia, 8.0)
	_verifica("camion: nel cassone, serranda chiusa, in marcia", pv.camion.in_marcia and pv.camion.serranda.scale.y > .9
			and g.global_position.distance_to(pv.camion.posto_globale()) < .6)
	await _fino_a(func() -> bool: return liv.fine_fase.chiusa, 30.0)
	_verifica("fine: il viaggio arriva in fondo (nelle prove si resta nella torre)", liv.fine_fase.chiusa)
	_verifica("fine: il tempo scorre normale", is_equal_approx(Engine.time_scale, 1.0))
	for nome in invisibili:
		print("    invisibile: ", nome, " ", invisibili[nome])
	_verifica("nessuna creatura insegue o colpisce senza farsi vedere", invisibili.is_empty())
	_verifica("orda nel cunicolo: al massimo 4 cambi di superficie a testa (%d), nessun passaggio in volo (%d)" % [
			cambi_corsa, voli_corsa], cambi_corsa >= 0 and cambi_corsa <= 4 and voli_corsa == 0)
	_verifica("nessuna creatura sveglia arriva addosso al giocatore (più vicina %.2f m)" % piu_vicina, piu_vicina > 1.0)
	var ok := not false in esiti
	print("TEST EVASIONE ", "OK" if ok else "FALLITO", " (%d controlli)" % esiti.size())
	get_tree().quit(0 if ok else 1)


## Con finestra (`-- --evasione --misura_impulso`): durata dei fotogrammi dalla presa della shard fino alla
## corsa nel cunicolo. Con `--foto <cartella>` anche le foto del cunicolo.
func _misura_impulso() -> void:
	await _frame(10)
	while not liv.assestamento.finito:
		await _frame(1)
	await _frame(60)
	var ev: Node = liv.evasione
	var tempi: Array[float] = []
	var prima := Time.get_ticks_usec()
	var segni := {}
	var fase := ""
	_fino_all_impulso()
	for i in 2400:
		await get_tree().process_frame
		var ora := Time.get_ticks_usec()
		tempi.append((ora - prima) / 1000.0)
		prima = ora
		if ev.stato != fase:
			fase = ev.stato
			segni[i] = fase
			if fase == "pronta":
				_giu_dalla_grata()
		if fase == "caccia":
			break
	var lunghi: Array = []
	for i in tempi.size():
		if tempi[i] > 30.0:
			lunghi.append("%d:%.0f" % [i, tempi[i]])
	print("FASI %s; fotogrammi oltre 30 ms: %s" % [str(segni), ", ".join(lunghi)])
	var args := OS.get_cmdline_user_args()
	if "--foto" in args:
		var dir: String = args[args.find("--foto") + 1]
		DirAccess.make_dir_recursive_absolute(dir)
		await _scatto_in(dir, "1_corsa_verso_la_luce")
		ev.orda.distacco = 40.0
		var crepa: Vector3 = liv.torre.punto("crepa")
		g.rinasci(Vector3(crepa.x + 3.5, M.y(21), crepa.z))
		await g.guarda_verso(crepa + Vector3(-4.0, .9, 2.0), .01)
		for k in 20:
			await get_tree().process_frame
		await _scatto_in(dir, "2_la_crepa")
		await g.guarda_verso(Vector3(10.0, M.y(21) + 1.2, 0), .01)
		for k in 20:
			await get_tree().process_frame
		await _scatto_in(dir, "3_orda_alle_spalle")
	get_tree().quit(0)


func _scatto_in(dir: String, nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(dir.path_join(nome + ".jpg"), .9)


func _fino_a(condizione: Callable, secondi: float) -> void:
	var fine := Time.get_ticks_msec() + int(secondi * 1000.0)
	while Time.get_ticks_msec() < fine and not condizione.call():
		await get_tree().process_frame


func _attendi_morte() -> void:
	for i in 1200:
		await get_tree().process_frame
		if liv.vita.e_morto:
			return


func _attendi_ripresa() -> void:
	for i in 1200:
		await get_tree().process_frame
		if liv.attivo and not liv.vita.e_morto:
			break
	await _frame(8)


## Sposta il giocatore lungo i punti a `velocita` m/s (come se corresse). Falso se muore per strada.
func _corri(punti: Array, velocita: float) -> bool:
	for meta: Vector3 in punti:
		while true:
			if liv.vita.e_morto or not liv.attivo:
				return not liv.vita.e_morto
			var d := meta - g.global_position
			d.y = 0.0
			if d.length() < .15:
				break
			var passo := d.normalized() * minf(d.length(), velocita / 60.0)
			g.global_position += passo
			g.rotation.y = atan2(-d.x, -d.z)
			await get_tree().physics_frame
	return not liv.vita.e_morto


# --- Fotografie della fuga ---------------------------------------------------------------------

func _fotografa() -> void:
	DirAccess.make_dir_recursive_absolute(cartella)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true)
	await _frame(10)
	while not liv.assestamento.finito:
		await _frame(1)
	await _frame(30)
	var ev: Node = liv.evasione
	liv.hud.hide()
	await _fino_all_impulso()
	await _scatta("01_impulso", 20)
	var grata: Node3D = liv.torre.piani[22].punti.grata
	g.rinasci(grata.global_position + Vector3(0, 0, -.9))
	g.rotation.y = 0.0
	g.occhio.rotation.x = -.5
	await _frame(3)
	ev._usa_grata()
	await _frame(40)
	await _scatta("02a_grata_aperta", 2)
	ev._usa_grata()
	await _fino_a(func() -> bool: return ev.stato == "giu", 4.0)
	await _scatta("02b_in_caduta", 1)
	await _fino_a(func() -> bool: return ev.stato == "scena", 6.0)
	await _scatta("02_nel_cunicolo", 10)
	await _fino_a(func() -> bool: return ev.stato == "scena", 6.0)
	await _scatta("03_la_torcia_sull_orda", 150)
	await _fino_a(func() -> bool: return ev.stato == "caccia", 8.0)
	await _scatta("04_verso_la_luce", 4)
	ev.orda.distacco = 7.5
	var crepa: Vector3 = liv.torre.punto("crepa")
	await _corri([Vector3(crepa.x + 1.2, M.y(21), crepa.z)], 6.2)
	await _scatta("05_davanti_alla_crepa", 4)
	Input.action_press("g_salto")
	await _frame(2)
	Input.action_release("g_salto")
	if "--raffica" in OS.get_cmdline_user_args():
		await _raffica(ev)
		get_tree().quit()
		return
	await _scatta("06_in_volo", 30)
	await _fino_a(func() -> bool: return ev._fatti.has("atterrato"), 20.0)
	await _scatta("07_atterraggio", 30)
	await _fino_a(func() -> bool: return ev.stato == "orologio", 20.0)
	await _scatta("08_in_volo_tab", 12)
	await _scatta("09_la_creatura_salta", 150)
	get_tree().quit()


## Dal salto alla fine della fuga, una foto ogni 6 fotogrammi (`-- --evasione_cattura <cartella> --raffica`):
## il Tab arriva 20 fotogrammi dopo che la creatura salta il vuoto.
func _raffica(ev: Node) -> void:
	var n := 0
	var orologio := -1
	var fine := -1
	for i in 3000:
		await get_tree().process_frame
		if ev.stato == "orologio" and orologio < 0:
			orologio = i
		if orologio >= 0 and i == orologio + 20:
			var tab := InputEventAction.new()
			tab.action = "g_cambia"
			tab.pressed = true
			Input.parse_input_event(tab)
		if orologio >= 0 and i == orologio + 22:
			var su := InputEventAction.new()
			su.action = "g_cambia"
			Input.parse_input_event(su)
		if i % 6 == 0:
			var img := get_viewport().get_texture().get_image()
			img.save_jpg(cartella.path_join("r%03d_%s.jpg" % [n, ev.stato]), .7)
			print("RAFFICA %d %s epoca=%d ts=%.2f pos=%s attivo=%s yaw=%.2f pitch=%.2f" % [n, ev.stato, liv.epoca,
					Engine.time_scale, str(g.global_position), str(liv.attivo), g.rotation.y, g.occhio.rotation.x])
			n += 1
		if ev.stato == "finita" and fine < 0:
			fine = i
		if fine >= 0 and i > fine + 120:
			break


func _scatta(nome: String, attesa: int) -> void:
	for i in attesa:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_jpg(cartella.path_join(nome + ".jpg"), .85)
	print("CATTURA ", nome)

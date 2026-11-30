extends Node
## Prova headless del gestore dei suoni sul livello vero (PrototipoUI.tscn).
## Uso: godot --headless --path . res://Game/Audio/Prova/prova_suoni.tscn
## Opzioni: -- --superfici  stampa la mappa delle superfici riconosciute sotto i piedi.

const SCENA := "res://Game/UI/PrototipoUI.tscn"

var livello: Node
var suoni: Node
var esiti: Array[bool] = []


func _ready() -> void:
	livello = (load(SCENA) as PackedScene).instantiate()
	add_child(livello)
	for i in 4:
		await get_tree().physics_frame
	suoni = get_tree().get_first_node_in_group("suoni")
	_verifica("gestore nel gruppo \"suoni\"", suoni != null)
	if suoni == null:
		_fine()
		return
	_bus()
	_file()
	await _ambienti()
	await _effetti()
	await _musica()
	_bunker()
	await _fuori_scena()
	_superfici()
	if "--superfici" in OS.get_cmdline_user_args():
		_mappa_superfici()
	_fine()


func _bus() -> void:
	for nome in ["Musica", "Effetti", "Ambiente"]:
		var i := AudioServer.get_bus_index(nome)
		_verifica("bus %s presente e su Master" % nome, i >= 0 and AudioServer.get_bus_send(i) == &"Master")


func _file() -> void:
	var mancanti := []
	for nome: String in suoni.CATALOGO:
		var info: Dictionary = suoni.CATALOGO[nome]
		var n: int = info.n
		for k in range(1, maxi(n, 1) + 1):
			var p := "%s%s/%s.wav" % [suoni.BASE, info.dir, nome if n == 0 else "%s_%d" % [nome, k]]
			if not ResourceLoader.exists(p) or not load(p) is AudioStream:
				mancanti.append(p)
	for s: String in suoni.SUPERFICI:
		for k in range(1, 7):
			var p := "%sPassi/%s_%d.wav" % [suoni.BASE, s, k]
			if not ResourceLoader.exists(p):
				mancanti.append(p)
	for b: String in suoni.BRANI:
		if not ResourceLoader.exists(suoni.BASE + suoni.BRANI[b][0]):
			mancanti.append(b)
	_verifica("tutti i file del catalogo si caricano (%s)" % str(mancanti), mancanti.is_empty())


func _ambienti() -> void:
	var amb: Dictionary = suoni._ambienti
	for nome in amb:
		var s := (amb[nome] as AudioStreamPlayer).stream as AudioStreamOggVorbis
		_verifica("ambiente %s: OGG in loop, %.1f s" % [nome, s.get_length() if s else 0.0],
				s != null and s.loop and s.get_length() >= 45.0)
	var ronzio := suoni._ronzio.stream as AudioStreamWAV
	_verifica("ronzio della lente in loop", ronzio != null and ronzio.loop_mode == AudioStreamWAV.LOOP_FORWARD)
	_verifica("due sorgenti del canale", suoni._sorgenti.size() == 2)
	# cambio d'epoca: la dissolvenza segue livello.epoca
	livello.imposta_epoca(0)
	await get_tree().create_timer(.9).timeout
	_verifica("PRIMA: suona solo l'ambiente del Prima", _g("prima") > .99 and _g("dopo") < .01 and amb.prima.playing)
	livello.imposta_epoca(1)
	await get_tree().create_timer(.9).timeout
	_verifica("DOPO: suona solo l'ambiente del Dopo", _g("dopo") > .99 and _g("prima") < .01 and not amb.prima.playing)
	# interno del bunker
	var g: CharacterBody3D = suoni.giocatore
	var fuori := g.global_position
	g.global_position = Vector3(0, 5.1, -116)
	await get_tree().create_timer(.9).timeout
	_verifica("bunker: la strada tace", suoni.interno and _g("dopo") < .01)
	_verifica("bunker: lo sparo usa la coda interna", _stream_di(suoni.suona("sparo")).begins_with("sparo_interno"))
	g.global_position = fuori
	await get_tree().create_timer(.9).timeout
	_verifica("fuori: la strada torna", not suoni.interno and _g("dopo") > .99)
	# attenuazione interna: il bus resta dov'è
	var bus := AudioServer.get_bus_index("Ambiente")
	var prima_bus := AudioServer.get_bus_volume_db(bus)
	suoni.attenua_ambiente(-12.0, .1)
	await get_tree().create_timer(.3).timeout
	var v: float = (amb.dopo as AudioStreamPlayer).volume_db
	_verifica("attenua_ambiente -12 dB (%.1f) senza toccare il bus" % v,
			absf(v + 12.0) < .5 and is_equal_approx(AudioServer.get_bus_volume_db(bus), prima_bus))
	suoni.attenua_ambiente(0.0, 0.0)
	_verifica("attenuazione tolta", absf((amb.dopo as AudioStreamPlayer).volume_db) < .1)
	suoni.pioggia(true, .1)
	await get_tree().create_timer(.3).timeout
	_verifica("pioggia nel Dopo al posto dell'ambiente", _g("pioggia") > .99 and _g("dopo") < .01)
	suoni.pioggia(false, .1)
	await get_tree().create_timer(.3).timeout


func _effetti() -> void:
	var sbagliati := []
	for nome: String in suoni.CATALOGO:
		var p: Node = suoni.suona(nome)
		if p == null or not p.playing or p.bus != suoni.CATALOGO[nome].bus:
			sbagliati.append(nome)
	_verifica("ogni effetto suona sul suo bus (%s)" % str(sbagliati), sbagliati.is_empty())
	var p3: Node = suoni.suona("bossolo", Vector3(1, 0, 2))
	_verifica("effetto posizionale con AudioStreamPlayer3D", p3 is AudioStreamPlayer3D and p3.playing)
	for s: String in suoni.SUPERFICI + ["asfalto", "vegetazione", "radici", "sconosciuta"]:
		suoni.passo(s)
	_verifica("ricarica a vuoto dura 1,3 s", is_equal_approx(suoni.ricarica(true), 1.3))
	suoni.sparo()
	suoni.a_vuoto()
	suoni.lente(true)
	await get_tree().create_timer(.4).timeout
	_verifica("lente: ronzio acceso", suoni._ronzio.playing and suoni._ronzio.volume_db > -1.0)
	suoni.lente(false)
	await get_tree().create_timer(.4).timeout
	_verifica("lente: ronzio spento", not suoni._ronzio.playing)
	# cambio automatico: basta che il giocatore avvii la tendina
	var g: CharacterBody3D = suoni.giocatore
	g.attesa = 0.0
	g.prova_cambio()
	# Il cambio vero parte quando il dispositivo al polso è alzato (~0,6 s dopo il tasto).
	var limite := Time.get_ticks_msec() + 2000
	while not g.in_cambio and Time.get_ticks_msec() < limite:
		await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	var trovato := false
	for p in suoni._pool_2d:
		if p.playing and _stream_di(p).begins_with("cambio_"):
			trovato = true
	_verifica("prova_cambio fa partire il suono del cambio", trovato)
	await get_tree().create_timer(1.0).timeout


func _musica() -> void:
	suoni.musica("titolo", .1)
	await get_tree().create_timer(.3).timeout
	var p: AudioStreamPlayer = suoni._musica[suoni._musica_attiva]
	_verifica("musica del titolo in loop sul bus Musica",
			p.playing and p.bus == &"Musica" and (p.stream as AudioStreamOggVorbis).loop)
	suoni.finale(1)
	await get_tree().create_timer(.4).timeout
	p = suoni._musica[suoni._musica_attiva]
	_verifica("finale Lascia crescere: brano e pioggia", suoni._brano == "lascia_crescere" and suoni.piove
			and not (p.stream as AudioStreamOggVorbis).loop)
	suoni.finale(0)
	await get_tree().create_timer(.3).timeout
	_verifica("finale Ripara", suoni._brano == "ripara" and not suoni.piove)
	suoni.ferma_musica(.1)
	suoni.attenua_ambiente(0.0, 0.0)


func _bunker() -> void:
	var bunker: Node = livello.get("bunker")
	if bunker == null:
		_verifica("bunker presente", false)
		return
	var lettori := bunker.find_children("*", "AudioStreamPlayer", true, false)
	lettori += bunker.find_children("*", "AudioStreamPlayer3D", true, false)
	var fuori_bus := []
	for l in lettori:
		if l.bus != &"Ambiente":
			fuori_bus.append(l.name)
	_verifica("bunker: %d lettori, tutti sul bus Ambiente %s" % [lettori.size(), str(fuori_bus)], fuori_bus.is_empty())


## Come nel titolo: musica() chiamata a ridosso di add_child, poi suoni chiesti mentre il nodo esce.
func _fuori_scena() -> void:
	var altro: Node = (load("res://Game/Audio/suoni.gd") as Script).new()
	altro.musica("titolo", .1)
	add_child(altro)
	await get_tree().create_timer(.3).timeout
	var p: AudioStreamPlayer = altro._musica[altro._musica_attiva] if altro._musica_attiva >= 0 else null
	_verifica("musica chiesta prima di add_child: parte appena il nodo è pronto", p != null and p.playing)
	remove_child(altro)
	var r: Variant = altro.suona("ui_sopra")
	altro.passo("cemento")
	_verifica("suoni chiesti fuori scena: ignorati senza errori", r == null)
	altro.free()


func _superfici() -> void:
	var g: CharacterBody3D = suoni.giocatore
	var casi := [
		[Vector3(0, .1, 8), 0, "cemento"], [Vector3(0, .1, 8), 1, "detriti"],
		[Vector3(0, .1, -69), 0, "cemento"], [Vector3(0, 5.0, -121.2), 1, "acqua"],
		[Vector3(0, 5.0, -116), 0, "cemento"],
	]
	for c in casi:
		livello.imposta_epoca(c[1])
		suoni.epoca = c[1]
		var punto := _suolo(c[0], c[1])
		g.global_position = punto
		g.force_update_transform()
		var s: String = suoni.superficie_sotto(g)
		_verifica("superficie a %s in %s: %s (attesa %s)" % [str(punto), ["PRIMA", "DOPO"][c[1]], s, c[2]], s == c[2])
	_verifica("pozze del bunker trovate: %d" % suoni._pozze.size(), suoni._pozze.size() >= 4)
	var t0 := Time.get_ticks_usec()
	suoni._indicizza_lastre()
	suoni._indicizza_zone()
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	_verifica("indice dei pavimenti: %d lastre, %d zone in %.0f ms" % [suoni._lastre.size(), suoni._zone.size(), ms],
			suoni._lastre.size() > 0 and suoni._zone.size() > 0 and ms < 1500.0)
	# un pavimento non di cemento negli interni (parquet, moquette...) deve uscire dall'indice
	var non_cemento := 0
	for l in suoni._lastre:
		if l.s in ["legno", "moquette"]:
			non_cemento += 1
	_verifica("interni: %d lastre di legno o moquette" % non_cemento, non_cemento > 0)


## Riepilogo delle superfici su una griglia dell'area giocabile, per epoca, superficie e modulo.
## Sonde dall'alto (strade, cortili, tetti) e dall'interno di ogni piano (pavimenti degli edifici).
func _mappa_superfici() -> void:
	var conteggio := {}
	var spazio := (livello as Node3D).get_world_3d().direct_space_state
	for e in [0, 1]:
		livello.imposta_epoca(e)
		suoni.epoca = e
		for quota in [14.0, 2.0, 5.2, 8.4]:
			for x in range(-40, 41, 2):
				for z in range(24, -145, -2):
					var q := PhysicsRayQueryParameters3D.create(Vector3(x, quota, z), Vector3(x, quota - 3.5, z), 1 | (2 << e))
					var colpo := spazio.intersect_ray(q)
					if colpo.is_empty() or (colpo.normal as Vector3).y < .7:
						continue
					var c: Node = colpo.collider
					var s: String = suoni.superficie_in(colpo.position, c)
					var modulo := _modulo(c)
					var chiave := "%s  %-8s %s" % [["P", "D"][e], s, modulo]
					conteggio[chiave] = int(conteggio.get(chiave, 0)) + 1
	var chiavi := conteggio.keys()
	chiavi.sort()
	for k in chiavi:
		print("    %5d  %s" % [conteggio[k], k])
	print("    lastre degli interni indicizzate: %d, zone del quartiere: %d" % [suoni._lastre.size(), suoni._zone.size()])


func _modulo(n: Node) -> String:
	var nodo := n
	var ultimo := String(n.name)
	while nodo and nodo.get_parent() and nodo.get_parent() != livello:
		nodo = nodo.get_parent()
		if not String(nodo.name).begins_with("@"):
			ultimo = String(nodo.name)
	return String(nodo.name) if nodo and not String(nodo.name).begins_with("@") else ultimo


func _suolo(p: Vector3, e: int) -> Vector3:
	var spazio := (livello as Node3D).get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.5, p + Vector3.DOWN * 3.0, 1 | (2 << e))
	var colpo := spazio.intersect_ray(q)
	return colpo.position if not colpo.is_empty() else p


func _g(nome: String) -> float:
	return float(suoni._guadagni[nome])


func _stream_di(p: Node) -> String:
	if p == null or p.get("stream") == null:
		return ""
	return (p.stream as AudioStream).resource_path.get_file()


func _verifica(titolo: String, esito: bool) -> void:
	print(("  ok   " if esito else "  NO   ") + titolo)
	esiti.append(esito)


func _fine() -> void:
	var ok := not false in esiti
	print("SUONI ", "OK" if ok else "FALLITO")
	get_tree().quit(0 if ok else 1)

extends Node
## Catture fisse delle creature (niente giocatore che gioca: il giocatore sta fermo e guarda).
##   godot --path . --resolution 1200x800 res://Game/Fase1/Fase1.tscn -- --creature <cartella>
## 1. soffitto: una creatura corre sul soffitto del corridoio del 29 verso il giocatore e scende
## 2. parete: lo stesso lungo il muro del corridoio
## 3. ferite: colpi al petto, all'avambraccio e allo stinco (due volte: si staccano), poi la morte
## 4. porta: inseguendo trova la porta chiusa della stanza di servizio, la prende a spallate e la sfonda
## 5. giro: da calma cammina in piedi, si ferma e urla
## Con `-- --creature <cartella> --solo_passaggi`: solo i passaggi da vicino (su per il muro, spigolo,
## caduta dal soffitto), fotogramma per fotogramma.
## Stampa anche, per ogni caso, se il modello è salito (quota massima) e se è sceso per attaccare.

const M := preload("res://Game/Fase1/torre/misure.gd")
const MOSTRO := preload("res://Game/Fase1/mostri/mostro.gd")

var liv: Node3D
var g: CharacterBody3D
var cartella := ""


func _init(livello: Node3D, dove: String) -> void:
	liv = livello
	cartella = dove


func _ready() -> void:
	_esegui.call_deferred()


func _esegui() -> void:
	g = liv.giocatore
	DirAccess.make_dir_recursive_absolute(cartella)
	liv.hud.hide()
	while not liv.assestamento.finito:
		await get_tree().physics_frame
	await get_tree().create_timer(4.0).timeout
	var y := M.y(29)
	liv.torre.aggiorna_visibili(y)
	g.torcia.visible = true
	var radice: Node3D = liv.torre.radici[29]
	if "--solo_passaggi" in OS.get_cmdline_user_args():
		await _passaggi(radice, y)
		get_tree().quit()
		return
	# 1 e 2: soffitto e parete.
	for caso in ["soffitto", "parete"]:
		var m := _creatura(radice, Vector3(-13.0, y, 0), true)
		_guarda(Vector3(7.0, y, 0), Vector3(-10.0, y + 1.8, 0))
		liv.attivo = true
		m.insegui()
		m._voluta = m.SOFFITTO if caso == "soffitto" else m.PARETE
		m._prossima_scelta = 99.0
		var quota := 0.0
		var t := 0.0
		var foto := [.5, .8, 1.1, 1.4, 1.8, 2.4, 3.2, 4.2]
		var sceso := false
		while t < 6.0:
			await get_tree().process_frame
			t += get_process_delta_time()
			liv.vita.punti = liv.vita.MASSIMO
			quota = maxf(quota, m.supporto.position.length())
			if m.stato == m.ATTACCA:
				sceso = m._a_terra()
			if not foto.is_empty() and t >= foto[0]:
				await _salva("%s_%.1f" % [caso, foto.pop_front()])
		print("CREATURA %s  salita %.2f m  scesa per attaccare %s  superficie finale %d" % [caso, quota, sceso, m.superficie])
		liv.attivo = false
		m.queue_free()
		await get_tree().process_frame
	# 3: ferite.
	var f := _creatura(radice, Vector3(4.2, y, .1), false)
	f.rotation.y = deg_to_rad(-60.0)
	f.suona_clip(&"Idle_Quadruped", 0.0)
	_guarda(Vector3(7.2, y, -.3), Vector3(4.2, y + .5, .1))
	await get_tree().create_timer(.5).timeout
	var sk := f.modello.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var colpi := [["chest", "neck"], ["forearm.L", "hand.L"], ["forearm.L", "hand.L"], ["shin.R", "foot.R"],
			["shin.R", "foot.R"], ["spine", "chest"]]
	for k in colpi.size():
		# A metà del segmento dell'osso, come un colpo vero (sulle articolazioni vince l'osso padre).
		var a := sk.global_transform * sk.get_bone_global_pose(sk.find_bone(colpi[k][0])).origin
		var b := sk.global_transform * sk.get_bone_global_pose(sk.find_bone(colpi[k][1])).origin
		var p := (a + b) * .5
		var dir: Vector3 = (p - (g.occhio as Camera3D).global_position).normalized()
		f.colpito(12.0, p, -dir, dir)
		await get_tree().create_timer(.35).timeout
		if k in [0, 2, 4]:
			await _salva("ferite_%d" % k)
	print("CREATURA ferite  vita %.0f  arti staccati %d  ferite sulla pelle %.2f" % [f.vita, f.ferite._mutila.staccati.size(),
			f.ferite.livello_ferite])
	while f.e_viva():
		var p := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("chest")).origin
		var dir: Vector3 = (p - (g.occhio as Camera3D).global_position).normalized()
		f.colpito(40.0, p, -dir, dir)
	await get_tree().create_timer(.4).timeout
	await _salva("ferite_morte_a")
	await get_tree().create_timer(2.0).timeout
	await _salva("ferite_morte_b")
	# 4: porta chiusa sfondata a spallate.
	var servizio: Node3D = liv.torre.porta(29, "servizio")
	if servizio:
		servizio.imposta(servizio.CHIUSA)
		var meta: Vector3 = liv.torre.punto("arrivo_servizio")
		var b := _creatura(radice, Vector3(-6.0, y, 0), false)
		_guarda(meta, servizio.global_position + Vector3(.45, 1.2, 0))
		liv.attivo = true
		b.insegui()
		var t4 := 0.0
		var foto4 := [1.5, 2.3, 3.1, 3.9, 4.6]
		var spallate := 0.0
		while t4 < 6.0:
			await get_tree().process_frame
			t4 += get_process_delta_time()
			liv.vita.punti = liv.vita.MASSIMO
			if b.stato == b.SFONDA:
				spallate += get_process_delta_time()
			if not foto4.is_empty() and t4 >= foto4[0]:
				await _salva("porta_%.1f" % foto4.pop_front())
		print("CREATURA porta  spallate per %.1f s  rotta %s" % [spallate, servizio.e_rotta])
		liv.attivo = false
		b.queue_free()
	# 5: giro in piedi.
	var w := _creatura(radice, Vector3(2.0, y, .1), false)
	w.vista = 0.0
	w.udito = 0.0
	w.vaga([Vector3(2.0, y, .1), Vector3(-4.0, y, -.1)], .3)
	_guarda(Vector3(5.5, y, -.4), Vector3(0.0, y + 1.2, 0))
	liv.attivo = true
	for k in 4:
		await get_tree().create_timer(1.4).timeout
		await _salva("giro_%d" % k)
	liv.attivo = false
	w.queue_free()
	await get_tree().create_timer(.3).timeout
	print("CREATURE FINITO")
	get_tree().quit()


## Passaggi da vicino: la creatura corre verso un punto lontano (non verso il giocatore, che sta di
## lato e la guarda) e a comando balza sul muro, gira sullo spigolo, si lascia cadere. Fotogrammi fitti.
func _passaggi(radice: Node3D, y: float) -> void:
	var lontano := Node3D.new()
	radice.add_child(lontano)
	lontano.global_position = Vector3(14.0, y, 0)
	var m := _creatura(radice, Vector3(-13.0, y, 0), true)
	m.bersaglio = lontano
	_guarda(Vector3(-1.2, y, -.75), Vector3(-7.0, y + 1.3, .3))
	(g.occhio as Camera3D).fov = 34.0
	liv.attivo = true
	m.insegui()
	m._prossima_scelta = 99.0
	m._voluta = m.PAVIMENTO
	var fasi := [[-10.5, m.PARETE, "a_muro"], [-8.2, m.SOFFITTO, "b_spigolo"], [-5.6, m.PAVIMENTO, "c_caduta"]]
	for f in fasi:
		while m.global_position.x < f[0]:
			await get_tree().process_frame
			_insegui_con_occhio(m)
		m._voluta = f[1]
		for k in 12:
			_insegui_con_occhio(m)
			await _salva("passaggio_%s_%02d" % [f[2], k])
			await get_tree().create_timer(.035).timeout
	print("CREATURA passaggi  superficie finale %d" % m.superficie)
	liv.attivo = false


func _insegui_con_occhio(m: CharacterBody3D) -> void:
	var v: Vector3 = m._centro() - (g.global_position + Vector3(0, 1.65, 0))
	g.rotation.y = atan2(-v.x, -v.z)
	g.occhio.rotation.x = atan2(v.y, Vector2(v.x, v.z).length())


func _creatura(radice: Node3D, p: Vector3, rampicante: bool) -> CharacterBody3D:
	var m: CharacterBody3D = MOSTRO.new()
	m.rampicante = rampicante
	m.vista = 30.0
	radice.add_child(m)
	m.global_position = p
	m.collega(liv, g)
	return m


func _guarda(da: Vector3, verso: Vector3) -> void:
	g.global_position = da
	g.velocity = Vector3.ZERO
	var v := verso - (da + Vector3(0, 1.65, 0))
	g.rotation.y = atan2(-v.x, -v.z)
	g.occhio.rotation.x = atan2(v.y, Vector2(v.x, v.z).length())


func _salva(nome: String) -> void:
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_jpg(cartella.path_join(nome + ".jpg"), .85)

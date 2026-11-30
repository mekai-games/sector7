extends "res://Game/Intro/clip_apertura.gd"
## Finale 2 · «La mano» (vedi FINALI.md). Lucius ha toccato il Pendolo ed è passato in un mondo nuovo,
## dove vive ma dove nessuno di quelli che ama esiste. Lo stesso appartamento 31C, la stessa ora
## dell'apertura, con i suoi occhi: il divano vuoto, una tazza sola, il ciondolo di Isabelle.
## Si siede accanto al posto di lei, poi va in camera, alla vetrata: fuori la città è rinata.
## Riusa camera, corpo, sottotitoli e suono della clip d'apertura. Il braccio destro di Lucius si muove in
## cinematica diretta (fk_braccio.gd): pose fatte di angoli anatomici, studiate e verificate da fuori con
## Game/Prove/studio_posa.gd; fra una posa e l'altra si interpolano gli angoli, così anche i passaggi
## restano anatomici. Qui cambiano il mondo (`_mondo_nuovo`), il ciondolo (una collana simulata,
## `_collana_*`) e la regia (`_recita`).

const MUSICA_FINALE := preload("res://Game/Audio/Musica/finale_lascia_crescere.ogg")
const FK := preload("res://Game/Intro/fk_braccio.gd")
## Pollice e indice chiusi sul filo, le altre dita raccolte (gradi locali, come la presa di Isabelle).
const PIZZICO_LUCIUS := {"Bip01 R Finger0": Vector3(15, 0, 25), "Bip01 R Finger01": Vector3(0, 0, 25),
		"Bip01 R Finger02": Vector3(0, 0, 20), "Bip01 R Finger1": Vector3(0, 0, 35),
		"Bip01 R Finger11": Vector3(0, 0, 40), "Bip01 R Finger12": Vector3(0, 0, 25),
		"Bip01 R Finger2": Vector3(0, 0, 55), "Bip01 R Finger21": Vector3(0, 0, 60),
		"Bip01 R Finger3": Vector3(0, 0, 60), "Bip01 R Finger31": Vector3(0, 0, 65),
		"Bip01 R Finger4": Vector3(0, 0, 60), "Bip01 R Finger41": Vector3(0, 0, 65)}
## Le pose del braccio destro (gradi X, Y, Z sopra la clip `idle`; vedi fk_braccio.gd per gli assi).
const OMERO := "Bip01 R UpperArm"
const AVAMBRACCIO := "Bip01 R Forearm"
const POLSO := "Bip01 R Hand"
## La collana davanti agli occhi: spalla flessa e ruotata in dentro, gomito piegato, avambraccio pronato,
## polso appena flesso. Il dorso verso gli occhi, il filo che cade dai polpastrelli.
const POSA_TENUTA := {OMERO: Vector3(-40, 15, -60), AVAMBRACCIO: Vector3(-30, 0, -80), POLSO: Vector3(0, 0, -20)}
## Il cuscino di lei: il braccio in avanti e in giù, quasi disteso, la spalla ruotata verso il centro.
## La presa arriva 38 cm avanti e 54 cm sotto gli occhi (Lucius si sporge per arrivarci).
const POSA_CUSCINO := {OMERO: Vector3(-60, 0, -60), AVAMBRACCIO: Vector3(-45, 0, -10), POLSO: Vector3(0, 0, 0)}
const CUSCINO_AVANTI := 0.38
const CUSCINO_SOTTO := 0.54
## Il palmo sul vetro: braccio in avanti all'altezza della spalla, palmo in avanti, dita in su.
## Il palmo sta circa 43 cm davanti agli occhi, 10 cm a destra e 10 cm sotto.
const POSA_VETRO := {OMERO: Vector3(-10, 0, -90), AVAMBRACCIO: Vector3(-60, 0, -20), POLSO: Vector3(0, 0, -60)}
const VETRO_DAVANTI := 0.43
## Seduto, la mano in grembo: l'omero quasi verticale, il gomito a ~90°, l'avambraccio sulla coscia (sopra
## il cuscino: il braccio non passa mai dentro il divano).
const POSA_GREMBO := {OMERO: Vector3(0, 5, -10), AVAMBRACCIO: Vector3(-60, 0, -85), POLSO: Vector3(0, 0, 10)}
## Il divano guarda verso -X. Isabelle sedeva sul posto nord; Lucius si siede su quello sud.
const POSTO_DI_LEI := Vector3(3.30, 0.62, -3.42)
const SEDUTO := Vector3(3.24, 1.20, -4.10)
const DAVANTI_DIVANO := Vector3(2.55, ALTEZZA_OCCHI, -4.05)
## Dal divano alla vetrata della camera. Il primo tratto passa davanti all'anta aperta della camera
## (sporge nel soggiorno fino a z -4,73), poi il vano della porta, poi la camera.
const PERCORSO_CAMERA := [Vector3(2.05, ALTEZZA_OCCHI, -4.42), Vector3(1.12, ALTEZZA_OCCHI, -4.55),
		Vector3(1.10, ALTEZZA_OCCHI, -5.35), Vector3(1.18, ALTEZZA_OCCHI, -6.45),
		Vector3(1.50, ALTEZZA_OCCHI, -8.50), Vector3(1.82, ALTEZZA_OCCHI - 0.03, -10.02 + 0.43)]
## Dove guarda verso il posto di lei, seduto: il davanti del cuscino, a 55° sulla sinistra.
const SGUARDO_POSTO := Vector3(2.72, 0.62, -3.38)
## Il cuscino della seduta di lei (nel mondo): dove si posa la collana.
const CUSCINO_MIN := Vector2(2.975, -3.77)
const CUSCINO_MAX := Vector2(3.615, -3.08)
const CUSCINO_Y := 0.505
const VETRO_Z := -10.02

## La collana: un anello di filo (circonferenza `GIRO`) chiuso fra pollice e indice; il ciondolo
## d'ottone sta nel punto opposto e pende in fondo alla V. Verlet con vincoli di lunghezza.
const NODI := 26
const META := 13
const GIRO := 0.56
var _nodi: PackedVector3Array = []
var _prima: PackedVector3Array = []
var _tratti: Array[MeshInstance3D] = []
var _collana := false
## Lasciata: niente più dita, la collana cade e si posa sul cuscino di lei.
var _libera := false
var _piatto := 0.0

## Il braccio destro: gli angoli della posa attuale, più un'oscillazione appena (il polso che dondola).
var braccio: SkeletonModifier3D
var pinza: SkeletonModifier3D
var _posa := {}
var _dondolo := 0.0
var bianco: ColorRect
## Per le prove (Game/Prove/prova_mano_finale.gd): la scena si prepara ma la regia non parte.
var prova := false


func _ready() -> void:
	_mondo_nuovo()
	super._ready()


## Lo stesso 31C, ma non è più casa: luce fredda, colori spenti, un posto solo a tavola.
func _mondo_nuovo() -> void:
	var env := _ambiente()
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.6
	env.adjustment_brightness = 0.93
	env.adjustment_contrast = 1.06
	env.ambient_light_energy *= 0.85
	var alba := set_31c.get_node("Alba") as DirectionalLight3D
	alba.light_color = Color(0.86, 0.89, 0.96)
	alba.light_energy = 0.9
	(set_31c.get_node("RimbalzoFinestra") as OmniLight3D).light_color = Color(0.72, 0.8, 0.95)
	# Il secondo coperto del tavolo (tovaglietta, piatto, tazza) non c'è.
	var cucina := set_31c.get_node("Interni/ZonaGiorno/Cucina")
	for n: Node in cucina.get_children():
		if n is Node3D:
			var p := (n as Node3D).global_position
			if Vector2(p.x + 1.30, p.z + 3.36).length() < 0.2 and p.y > 0.76 and p.y < 0.8:
				(n as Node3D).hide()


func _ambiente() -> Environment:
	return (set_31c.get_node("WorldEnvironment") as WorldEnvironment).environment


func _crea_audio() -> void:
	super._crea_audio()
	musica.stream = MUSICA_FINALE
	battito.volume_db = -12.0
	# I passi di Lucius più bassi che nell'apertura: la casa è vuota, il suono resta sotto la musica.
	passi.volume_db = -22.0


func _crea_interfaccia() -> void:
	super._crea_interfaccia()
	bianco = ColorRect.new()
	bianco.color = Color(0.98, 0.97, 0.94, 0.0)
	bianco.set_anchors_preset(Control.PRESET_FULL_RECT)
	bianco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nero.get_parent().add_child(bianco)
	nero.get_parent().move_child(bianco, nero.get_index())


## Non c'è nessuno: Marta e Isabelle non esistono in questo mondo.
func _prepara_famiglia() -> void:
	for p: Node in [marta, isabelle]:
		if is_instance_valid(p):
			p.queue_free()
	marta = null
	isabelle = null
	stato_ciondolo = Ciondolo.NASCOSTO
	# Il braccio in cinematica diretta, poi la presa delle dita (dopo, perché il punto di presa tenga
	# conto della posa finale).
	braccio = FK.new()
	scheletro_lucius.add_child(braccio)
	pinza = PRESA.new()
	pinza.giri = PIZZICO_LUCIUS
	pinza.pollice = "Bip01 R Finger02"
	pinza.indice = "Bip01 R Finger12"
	pinza.influence = 0.0
	scheletro_lucius.add_child(pinza)
	var rosso := filo.material_override
	for i in NODI:
		var t := MeshInstance3D.new()
		t.mesh = filo.mesh
		t.material_override = rosso
		t.top_level = true
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(t)
		t.hide()
		_tratti.append(t)


func _process(delta: float) -> void:
	super._process(delta)
	var angoli := _posa.duplicate()
	if angoli.has(AVAMBRACCIO):
		angoli[AVAMBRACCIO] = (angoli[AVAMBRACCIO] as Vector3) + Vector3(_dondolo, 0, 0)
	braccio.angoli = angoli
	# Il braccio si vede quando è alzato (lo shader mostra solo il braccio destro del corpo).
	var alzato := 0.0
	for v: Vector3 in _posa.values():
		alzato = maxf(alzato, absf(v.z))
	lucius.visible = alzato > 4.0 or mano_lucius.influence > 0.04


## Porta il braccio verso `posa` interpolando gli angoli di ogni articolazione.
func _verso_posa(posa: Dictionary, durata: float) -> void:
	var da := _posa.duplicate()
	var ossa := {}
	for k in da:
		ossa[k] = true
	for k in posa:
		ossa[k] = true
	var passo := func(t: float) -> void:
		var nuova := {}
		for k in ossa:
			var a: Vector3 = da.get(k, Vector3.ZERO)
			var b: Vector3 = posa.get(k, Vector3.ZERO)
			nuova[k] = a.lerp(b, t)
		_posa = nuova
	await create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT) \
			.tween_method(passo, 0.0, 1.0, durata).finished


## Dove pollice e indice stringono il filo, nel mondo.
func _punto_presa() -> Vector3:
	return pinza.punto_presa if pinza else Vector3.ZERO


## Il ciondolo dell'apertura qui non serve: c'è la collana.
func _aggiorna_ciondolo(delta: float) -> void:
	filo.hide()
	filo_collo.hide()
	if not _collana:
		anello.hide()
		for t in _tratti:
			t.hide()
		return
	_collana_passo(minf(delta, 1.0 / 30.0))
	for i in NODI:
		_tendi(_tratti[i], _nodi[i], _nodi[(i + 1) % NODI])
	anello.show()
	var fondo := _nodi[META]
	var su := (_nodi[META - 1] + _nodi[META + 1]) * 0.5 - fondo
	var verso := _avanti_piano()
	var base := Basis.looking_at(verso, su.normalized() if su.length() > 0.001 else Vector3.UP)
	# Posato sul cuscino, l'anello si stende piatto.
	# Appoggiato: il contatto lo tiene all'altezza del suo raggio (CUSCINO_Y + 0,03), quindi la soglia
	# sta sopra quell'altezza; appena tocca, si corica.
	var a_terra := fondo.y < CUSCINO_Y + 0.045
	_piatto = move_toward(_piatto, 1.0 if a_terra else 0.0, delta * 3.5)
	if _piatto > 0.0:
		var steso := Basis.looking_at(Vector3.DOWN, verso)
		base = Basis(base.get_rotation_quaternion().slerp(steso.get_rotation_quaternion(), _piatto))
	var alzato := Vector3.DOWN * 0.004 * (1.0 - _piatto)
	anello.global_transform = Transform3D(base, fondo + alzato)


## Mette la collana appesa sotto la presa, ferma.
func _collana_appendi() -> void:
	var cima := _punto_presa()
	var tratto := GIRO / NODI
	var lato := camera.global_basis.x
	_nodi.resize(NODI)
	for i in NODI:
		# Due rami quasi paralleli che scendono e si incontrano al ciondolo.
		var k := float(i) / META if i <= META else float(NODI - i) / META
		var segno := -1.0 if i <= META else 1.0
		_nodi[i] = cima + Vector3.DOWN * k * tratto * NODI * 0.5 * 0.97 + lato * segno * sin(k * PI) * 0.012
	_prima = _nodi.duplicate()
	_collana = true


func _collana_passo(dt: float) -> void:
	var cima := _punto_presa()
	if not _libera and cima == Vector3.ZERO:
		return
	var g := Vector3.DOWN * 9.81 * dt * dt
	var attrito := 0.94 if _libera else 0.985
	for i in NODI:
		var p := _nodi[i]
		var v := (p - _prima[i]) * attrito
		_prima[i] = p
		_nodi[i] = p + v + g
	var tratto := GIRO / NODI
	# Il nodo 0 è nelle dita finché lui lo tiene; il ciondolo pesa: si sposta meno del filo.
	var peso_presa := 1.0 if _libera else 0.0
	for _iter in 14:
		if not _libera:
			_nodi[0] = cima
		for i in NODI:
			var j := (i + 1) % NODI
			var d := _nodi[j] - _nodi[i]
			var l := d.length()
			if l < 0.00001:
				continue
			var corr := d * (1.0 - tratto / l)
			var wi := peso_presa if i == 0 else (0.25 if i == META else 1.0)
			var wj := peso_presa if j == 0 else (0.25 if j == META else 1.0)
			var somma := wi + wj
			if somma <= 0.0:
				continue
			_nodi[i] += corr * (wi / somma)
			_nodi[j] -= corr * (wj / somma)
		_appoggia()
	if not _libera:
		_nodi[0] = cima


## Il cuscino di lei e il pavimento: il filo ci si posa e smette di scivolare.
func _appoggia() -> void:
	for i in NODI:
		var p := _nodi[i]
		var sul_cuscino := p.x > CUSCINO_MIN.x and p.x < CUSCINO_MAX.x and p.z > CUSCINO_MIN.y and p.z < CUSCINO_MAX.y
		var piano := CUSCINO_Y if sul_cuscino else 0.002
		# Il filo ha il suo spessore; l'anello, finché non è steso, il suo raggio.
		piano += 0.026 * (1.0 - _piatto) + 0.004 if i == META else 0.002
		if p.y < piano:
			p.y = piano
			_nodi[i] = p
			# Attrito: al contatto la velocità orizzontale cala, ma non si spegne del tutto, così un
			# tratto di filo rimasto in piedi ricade di lato invece di restare una colonnina.
			var q := _prima[i]
			_prima[i] = Vector3(lerpf(q.x, p.x, 0.18), p.y, lerpf(q.z, p.z, 0.18))


func _audio(nome: String) -> AudioStream:
	var percorso := "res://Game/Intro/Battute/%s.wav" % nome
	return load(percorso) as AudioStream if ResourceLoader.exists(percorso) else null


## Un punto davanti agli occhi, nel riferimento della camera (avanti, destra, su).
func _davanti(avanti: float, destra: float, su: float) -> Vector3:
	var f := _avanti_piano()
	var r := f.cross(Vector3.UP)
	return camera.global_position + f * avanti + r * destra + Vector3.UP * su


## Una carrellata lungo `punti` a passo costante: la posizione scorre sulla spezzata, lo sguardo
## guarda un tratto più avanti sullo stesso percorso (non si gira a ogni tappa) e negli ultimi
## due metri va verso `guarda_fine`.
func _percorso(punti: Array, velocita: float, guarda_fine: Vector3) -> void:
	var tappe: Array[Vector3] = [occhio]
	for p: Vector3 in punti:
		tappe.append(p)
	var lunghezze: Array[float] = [0.0]
	for i in range(1, tappe.size()):
		lunghezze.append(lunghezze[i - 1] + tappe[i - 1].distance_to(tappe[i]))
	var totale: float = lunghezze[-1]
	var sul_percorso := func(d: float) -> Vector3:
		d = clampf(d, 0.0, totale)
		for i in range(1, tappe.size()):
			if d <= lunghezze[i]:
				var tratto := lunghezze[i] - lunghezze[i - 1]
				return tappe[i - 1].lerp(tappe[i], (d - lunghezze[i - 1]) / maxf(tratto, 0.001))
		return tappe[-1]
	var mira_da := mira
	create_tween().tween_property(self, "in_cammino", 1.0, 0.5)
	var muovi := func(d: float) -> void:
		occhio = sul_percorso.call(d)
		var avanti: Vector3 = sul_percorso.call(d + 1.6) + Vector3.DOWN * 0.12
		if d + 1.6 > totale:
			avanti += (avanti - occhio).normalized() * (d + 1.6 - totale)
		var verso_fine := smoothstep(totale - 2.2, totale, d)
		var partenza := smoothstep(0.0, 0.8, d)
		mira = mira_da.lerp(avanti, partenza).lerp(guarda_fine, verso_fine)
	var durata := totale / velocita
	create_tween().tween_property(self, "in_cammino", 0.0, 1.2).set_delay(durata - 1.2)
	await create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT) \
			.tween_method(muovi, 0.0, totale, durata).finished


# --- Regia -------------------------------------------------------------------------------

func _recita() -> void:
	if prova:
		return
	# 1 · Buio. La città c'è ancora, lontana e attutita; gli uccelli dell'apertura no.
	_volume(ambiente, -33.0, 4.0)
	await _attendi(0.8)
	didascalia.text = ""
	create_tween().tween_property(didascalia, "modulate:a", 1.0, 0.6)
	var titolo := "APARTMENT 31C — THE MORNING OF MARCH 18"
	for i in titolo.length():
		didascalia.text = titolo.substr(0, i + 1)
		await _attendi(0.05)
	await _attendi(1.0)
	create_tween().tween_property(didascalia, "modulate:a", 0.0, 1.0)

	# 2 · La soglia: la stessa inquadratura dell'apertura. Il divano è vuoto, e ci si resta.
	await _dissolvi(0.0, 2.8)
	await _attendi(0.8)

	# 3 · Il divano. Ci va con lo sguardo fermo sul posto di lei, poi si volta piano e si siede.
	await _cammina_lucius(DAVANTI_DIVANO, POSTO_DI_LEI + Vector3(0, 0.25, -0.35), 3.4)
	var indietro := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	indietro.tween_property(self, "occhio", Vector3(2.80, ALTEZZA_OCCHI, -4.08), 2.0)
	await _gira_verso(Vector3(0.0, 1.15, -4.2), 2.0)
	var siedi := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	siedi.tween_property(self, "occhio", SEDUTO, 1.5)
	siedi.tween_property(self, "mira", Vector3(0.0, 0.95, -4.2), 1.5)
	_verso_posa(POSA_GREMBO, 1.6)
	# La musica entra piano quando si siede (come nell'apertura quando si accovaccia davanti a lei).
	_volume(musica, -25.0, 6.0)
	await siedi.finished
	await _attendi(0.5)
	# Un solo movimento di testa: verso il posto di lei. Da qui la camera non si muove più.
	await _guarda_verso(SGUARDO_POSTO, 2.0)
	_volume(ambiente, -38.0, 3.0)
	await _attendi(0.6)

	# 4 · La collana. Resta sul posto vuoto; poi la destra sale dal fianco con la collana fra pollice e
	# indice e la porta davanti agli occhi, all'altezza del mento. La testa si china a guardarla.
	await _attendi(1.4)
	create_tween().tween_property(pinza, "influence", 1.0, 0.6)
	await _attendi(0.1)
	_collana_appendi()
	_verso_posa(POSA_TENUTA, 2.4)
	await _attendi(0.5)
	await _guarda_verso(camera.global_position + _avanti_piano() * 0.32 + Vector3.DOWN * 0.36, 2.0)
	# La guarda oscillare: l'avambraccio ruota appena avanti e indietro, la collana non smette.
	var dondola := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	dondola.tween_property(self, "_dondolo", 5.0, 0.55)
	dondola.tween_property(self, "_dondolo", -4.0, 0.55)
	await _attendi(1.6)
	_volume(musica, -34.0, 1.5)
	await _attendi(0.8)
	_battuta("LUCIUS", "It doesn't stop.", 2.6, _audio("f2_lucius_doesnt_stop"))
	await _attendi(3.6)
	dondola.kill()
	create_tween().tween_property(self, "_dondolo", 0.0, 0.5)
	# Si sporge verso il posto di lei: il braccio va avanti e in giù finché il ciondolo sfiora il cuscino.
	var punto := Vector3(3.20, CUSCINO_Y + 0.24, -3.52)
	var verso_lei := Vector3(punto.x - SEDUTO.x, 0, punto.z - SEDUTO.z).normalized()
	var sporto := punto - verso_lei * CUSCINO_AVANTI + Vector3.UP * CUSCINO_SOTTO
	create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_property(self, "occhio", sporto, 3.0)
	_guarda_verso(Vector3(3.22, CUSCINO_Y, -3.44), 3.0)
	# Il momento centrale, come l'abbraccio dell'apertura: la musica cresce, il battito, l'ambiente sparisce,
	# lo schermo si scurisce appena.
	_volume(musica, -18.0, 2.5)
	_battito_attivo = true
	battito.play()
	create_tween().tween_property(nero, "color:a", 0.35, 2.0)
	await _verso_posa(POSA_CUSCINO, 3.2)
	await _attendi(0.6)
	# La stende: la mano arretra e scende, il filo si distende sul cuscino dietro al ciondolo.
	await create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT) \
			.tween_property(self, "occhio", sporto - verso_lei * 0.14 + Vector3.DOWN * 0.2, 1.8).finished
	await _attendi(0.4)
	# Apre le dita: la collana resta sul cuscino.
	create_tween().tween_property(pinza, "influence", 0.0, 0.6)
	await _attendi(0.2)
	_libera = true
	# Un filo vero non cade dritto: un soffio di asimmetria e si affloscia sul cuscino.
	for i in NODI:
		_prima[i] -= Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.0015
	await _attendi(0.8)
	# La mano torna in grembo, lui torna seduto; resta a guardarla. Il battito si ferma, tutto torna.
	_battito_attivo = false
	create_tween().tween_property(nero, "color:a", 0.0, 1.6)
	_volume(musica, -28.0, 3.0)
	_volume(ambiente, -33.0, 2.0)
	create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_property(self, "occhio", SEDUTO, 2.4)
	await _verso_posa(POSA_GREMBO, 2.2)
	await _attendi(2.4)

	# 5 · La camera. Si alza voltandosi verso la camera da letto, poi una sola carrellata fino alla vetrata.
	var alzati := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	alzati.tween_property(self, "occhio", Vector3(2.70, ALTEZZA_OCCHI, -4.25), 1.6)
	_verso_posa({}, 1.4)
	await _guarda_verso(Vector3(1.0, 1.45, -5.4), 1.8)
	var fuori := Vector3(2.2, 1.5, -60.0)
	await _percorso(PERCORSO_CAMERA, 1.15, fuori)

	# 6 · La città rinata. La luce torna calda, i colori tornano, tornano gli uccelli.
	var env := _ambiente()
	env.glow_enabled = true
	env.glow_intensity = 0.0
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.0
	var alba := set_31c.get_node("Alba") as DirectionalLight3D
	var luce := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	luce.tween_property(env, "adjustment_saturation", 1.08, 4.5)
	luce.tween_property(env, "adjustment_brightness", 1.04, 4.5)
	luce.tween_property(env, "glow_intensity", 0.7, 4.5)
	luce.tween_property(env, "glow_bloom", 0.08, 4.5)
	luce.tween_property(alba, "light_color", Color(1, 0.818, 0.66), 4.5)
	luce.tween_property(alba, "light_energy", 1.7, 4.5)
	# La foschia si dirada: la città si vede fino in fondo.
	luce.tween_property(env, "fog_density", env.fog_density * 0.2, 4.5)
	# Fuori la città è viva: tornano gli uccelli, la musica cresce con la luce.
	_volume(ambiente, -19.0, 4.0)
	_volume(musica, -16.0, 4.0)
	await _attendi(0.3)
	# La mano si posa sul vetro: il palmo aperto, le dita in su.
	create_tween().tween_property(dita_lucius, "influence", 1.0, 1.2)
	await _verso_posa(POSA_VETRO, 2.4)
	await _attendi(3.2)
	# La fine come nell'apertura: musica e ambiente si spengono piano, l'immagine prima di loro.
	_volume(musica, -80.0, 5.0)
	_volume(ambiente, -80.0, 5.5)
	await _dissolvi(1.0, 3.2)
	await _attendi(2.2)
	_chiudi()

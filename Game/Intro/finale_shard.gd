extends "res://Game/Intro/clip_apertura.gd"
## Finale 1 · «La shard» (vedi FINALI.md). Il mondo è salvo: Marta e Isabelle vivono. Lucius quella mattina
## è uscito per il test e non è più tornato; loro non sanno che fine abbia fatto. La mattina dopo, alla
## stessa ora dell'apertura, nello stesso 31C: nessuna delle due ha dormito, e aspettano.
## La camera è oggettiva (una camera di regia, inquadrature ferme e carrelli lenti), non gli occhi di
## nessuno; la scena si apre e si chiude sul tavolo, sulla sua tazza. Riusa set, Marta, Isabelle, volti,
## sguardi e sottotitoli della clip d'apertura; l'espressione triste è in espressione.gd.
## Le inquadrature si provano ferme con Game/Prove/prova_inquadrature.gd.

const MUSICA_FINALE := preload("res://Game/Audio/Musica/finale_ripara.ogg")
const TAZZA := preload("res://Catalogo/GLB/enamel_mess_mug.glb")
const ESPRESSIONE := preload("res://Game/Intro/espressione.gd")
## La sua tazza: la terza, a capotavola.
const TAZZA_SUA := Vector3(-0.93, 0.772, -3.08)
## Isabelle seduta un poco girata verso la porta d'ingresso (che le sta a sinistra).
const GIRO_VERSO_PORTA := 0.35
## Marta si accovaccia davanti al divano, di fronte a Isabelle (dove nell'apertura si accovacciava Lucius).
const DAVANTI_A_LEI := Vector3(2.45, 0, -3.10)
## Dal bancone al divano girando dietro al tavolo da pranzo e al mobile della TV.
const DAL_BANCONE := [Vector3(-2.35, 0, -2.0), Vector3(0.4, 0, -2.0), Vector3(2.45, 0, -2.45), DAVANTI_A_LEI]
const PORTA := Vector3(2.86, 1.05, -1.32)

## Le inquadrature: [posizione, punto guardato, fov]. Provate ferme con prova_inquadrature.gd.
const TAVOLO := [Vector3(-0.30, 1.08, -3.22), Vector3(-1.5, 0.92, -3.06), 46.0]
const TAVOLO_FINE := [Vector3(-0.36, 1.10, -3.22), Vector3(-1.6, 0.94, -3.06), 44.0]
## Dal lato della porta: quando lei la guarda, guarda appena di lato all'obiettivo.
const ISABELLE_VICINO := [Vector3(2.62, 1.02, -2.30), Vector3(3.22, 0.98, -3.40), 34.0]
const SOGGIORNO := [Vector3(0.55, 1.22, -4.55), Vector3(2.4, 0.75, -3.0), 48.0]
const SOGGIORNO_FINE := [Vector3(0.95, 1.15, -4.45), Vector3(2.7, 0.8, -3.2), 48.0]
const CAMPO := [Vector3(1.95, 0.92, -3.45), Vector3(3.2, 0.85, -3.30), 36.0]
const CONTROCAMPO := [Vector3(3.0, 0.95, -3.75), Vector3(2.45, 0.95, -3.10), 34.0]
## Il ritorno al tavolo: la sua tazza in primo piano, sullo sfondo loro due, girate verso la porta.
const RITORNO := [Vector3(-1.55, 1.0, -2.86), Vector3(2.6, 0.74, -3.2), 40.0]
const RITORNO_FINE := [Vector3(-1.48, 0.99, -2.90), Vector3(2.6, 0.74, -3.2), 37.0]

var regista: Camera3D
var attributi: CameraAttributesPractical
## La messa a fuoco: il soggetto attuale (una funzione che dà il punto) e, durante un passaggio di fuoco,
## quello di prima; `_fuoco_k` va da 0 (il precedente) a 1 (l'attuale). Poi il fuoco resta lì.
var _fuoco_prima: Callable
var _fuoco_ora: Callable
var _fuoco_k := 1.0
var _tw_fuoco: Tween
var _tw_camera: Tween
var tazza_sua: Node3D
var passi_marta: AudioStreamPlayer3D
var _strada_marta := 0.0
var _ultima_marta := Vector3.ZERO
## Dove guardano Marta e Isabelle (gli sguardi dell'apertura puntano agli occhi di Lucius: qui no).
var verso_porta: Node3D
var verso_isabelle: Node3D
var verso_marta: Node3D
## Per le prove: la scena si prepara ma la regia non parte.
var prova := false


func _crea_audio() -> void:
	super._crea_audio()
	musica.stream = MUSICA_FINALE
	battito.volume_db = -12.0
	# I passi di Marta sul parquet, dal punto in cui è lei (li sente la camera di regia).
	passi_marta = AudioStreamPlayer3D.new()
	passi_marta.volume_db = -15.0
	passi_marta.unit_size = 1.6
	passi_marta.max_db = 0.0
	add_child(passi_marta)


func _prepara_famiglia() -> void:
	await super._prepara_famiglia()
	# Niente ciondolo: è andato via con lui.
	stato_ciondolo = Ciondolo.NASCOSTO
	_presa.influence = 0.0
	# La sua tazza: la terza, a capotavola. Marta l'ha preparata lo stesso.
	var cucina := set_31c.get_node("Interni/ZonaGiorno/Cucina") as Node3D
	tazza_sua = TAZZA.instantiate() as Node3D
	cucina.add_child(tazza_sua)
	tazza_sua.global_position = TAZZA_SUA
	tazza_sua.rotation_degrees.y = 110.0
	tazza_sua.scale = Vector3.ONE * 0.92
	# I bersagli degli sguardi.
	verso_porta = Node3D.new()
	add_child(verso_porta)
	verso_porta.global_position = PORTA
	verso_isabelle = Node3D.new()
	add_child(verso_isabelle)
	verso_marta = Node3D.new()
	add_child(verso_marta)
	_mira_a(sguardo_isabelle, verso_porta)
	_mira_a(sguardo_marta, verso_isabelle)
	# Isabelle seduta un poco girata verso la porta; tutte e due con il viso di chi non ha dormito.
	isabelle.rotation.y += GIRO_VERSO_PORTA
	for coppia in [[isabelle, "Bip02", 0.6, volto_isabelle], [marta, "Bip01", 0.45, volto_marta]]:
		var e: SkeletonModifier3D = ESPRESSIONE.new()
		e.prefisso = coppia[1]
		e.tristezza = coppia[2]
		(coppia[0] as Node3D).find_child("Skeleton3D", true, false).add_child(e)
		coppia[3].occhi_chiusi = 0.22
	# L'alba dopo una notte d'attesa: più grigia e più fioca.
	var env: Environment = (set_31c.get_node("WorldEnvironment") as WorldEnvironment).environment
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.82
	env.adjustment_brightness = 0.95
	var alba := set_31c.get_node("Alba") as DirectionalLight3D
	alba.light_color = Color(0.96, 0.89, 0.82)
	alba.light_energy = 1.15
	# La camera di regia, con la profondità di campo: il soggetto a fuoco, il resto morbido.
	regista = Camera3D.new()
	regista.fov = 45.0
	regista.near = 0.05
	regista.far = 650.0
	attributi = CameraAttributesPractical.new()
	attributi.dof_blur_far_enabled = true
	attributi.dof_blur_near_enabled = true
	attributi.dof_blur_amount = 0.07
	regista.attributes = attributi
	add_child(regista)
	regista.make_current()
	_fuoco_ora = _sulla_tazza
	_fuoco_prima = _sulla_tazza


func _process(delta: float) -> void:
	super._process(delta)
	if verso_isabelle:
		verso_isabelle.global_position = _testa_isabelle() + Vector3.DOWN * 0.05
		verso_marta.global_position = _osso(marta, "Bip01 Head")
	# Un passo ogni 62 cm di strada di Marta, sul legno, come i passi dell'apertura.
	if marta and passi_marta:
		var qui := marta.global_position
		var fatto := Vector2(qui.x - _ultima_marta.x, qui.z - _ultima_marta.z).length()
		_ultima_marta = qui
		if fatto > 0.0005 and fatto < 0.2:
			_strada_marta += fatto
			if _strada_marta > 0.62:
				_strada_marta = 0.0
				passi_marta.global_position = qui + Vector3.UP * 0.05
				passi_marta.stream = PASSI[randi() % PASSI.size()]
				passi_marta.pitch_scale = randf_range(0.95, 1.08)
				passi_marta.play()
	if attributi:
		var d := lerpf(_profondita(_fuoco_prima.call()), _profondita(_fuoco_ora.call()), _fuoco_k)
		attributi.dof_blur_far_distance = d + 0.3 + d * 0.08
		attributi.dof_blur_far_transition = maxf(0.6, d * 0.8)
		attributi.dof_blur_near_distance = maxf(0.05, d - 0.25 - d * 0.05)
		attributi.dof_blur_near_transition = clampf(d * 0.35, 0.05, 0.5)


## La distanza di un punto lungo l'asse della camera (quella che usa la profondità di campo).
func _profondita(p: Vector3) -> float:
	return maxf(0.1, (p - regista.global_position).dot(-regista.global_basis.z))


# I soggetti della messa a fuoco.
func _sulla_tazza() -> Vector3:
	return TAZZA_SUA + Vector3.UP * 0.05


func _su_marta() -> Vector3:
	return _osso(marta, "Bip01 Head")


func _su_isabelle() -> Vector3:
	return _testa_isabelle()


## Mette a fuoco `soggetto`: subito, o con un passaggio di fuoco lungo `durata` secondi.
func _metti_a_fuoco(soggetto: Callable, durata := 0.0) -> void:
	if _tw_fuoco and _tw_fuoco.is_valid():
		_tw_fuoco.kill()
	_fuoco_prima = _fuoco_ora if durata > 0.0 else soggetto
	_fuoco_ora = soggetto
	_fuoco_k = 0.0 if durata > 0.0 else 1.0
	if durata > 0.0:
		_tw_fuoco = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_tw_fuoco.tween_property(self, "_fuoco_k", 1.0, durata)
		await _tw_fuoco.finished


func _mira_a(m: LookAtModifier3D, bersaglio: Node3D) -> void:
	m.target_node = m.get_path_to(bersaglio)


func _audio(nome: String) -> AudioStream:
	var percorso := "res://Game/Intro/Battute/%s.wav" % nome
	return load(percorso) as AudioStream if ResourceLoader.exists(percorso) else null


## Un'inquadratura ferma: [posizione, punto guardato, fov]. Un taglio ferma il carrello di prima.
func _inquadra(q: Array) -> void:
	if _tw_camera and _tw_camera.is_valid():
		_tw_camera.kill()
	regista.global_position = q[0]
	regista.look_at(q[1], Vector3.UP)
	regista.fov = q[2]


## Un carrello lento verso l'inquadratura `q`.
func _carrello(q: Array, durata: float) -> void:
	var p0 := regista.global_position
	var m0 := p0 - regista.global_basis.z * (p0.distance_to(q[1]))
	var f0 := regista.fov
	if _tw_camera and _tw_camera.is_valid():
		_tw_camera.kill()
	_tw_camera = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tw_camera.tween_method(func(t: float) -> void:
		regista.global_position = p0.lerp(q[0], t)
		regista.look_at(m0.lerp(q[1], t), Vector3.UP)
		regista.fov = lerpf(f0, q[2], t), 0.0, 1.0, durata)
	await _tw_camera.finished


func _scrivi(testo: String) -> void:
	didascalia.text = ""
	create_tween().tween_property(didascalia, "modulate:a", 1.0, 0.6)
	for i in testo.length():
		didascalia.text = testo.substr(0, i + 1)
		await _attendi(0.05)


## Le posizioni per le prove delle inquadrature: Marta al bancone, oppure accovacciata davanti a lei.
func posa_prova(fase: String) -> void:
	if fase == "bancone":
		marta.interpreta(&"listen_sad", 0.0)
	else:
		marta.position = DAVANTI_A_LEI
		marta.rotation.y = atan2(isabelle.position.x - DAVANTI_A_LEI.x, isabelle.position.z - DAVANTI_A_LEI.z)
		marta.interpreta(&"crouch", 0.0)
		_mira_a(sguardo_isabelle, verso_marta if fase == "dialogo" else verso_porta)
		_mira_a(sguardo_marta, verso_isabelle if fase == "dialogo" else verso_porta)
		_guarda(sguardo_marta, 1.0, 0.1)
	_guarda(sguardo_isabelle, 1.0, 0.1)


# --- Regia -------------------------------------------------------------------------------

func _recita() -> void:
	if prova:
		return
	# Marta al bancone, il capo chino; Isabelle sul divano, sveglia, che guarda la porta.
	marta.interpreta(&"listen_sad", 0.0)
	_guarda(sguardo_isabelle, 1.0, 0.1)

	# 1 · Buio. Lo stesso cartello del finale della mano: la stessa mattina, l'altro mondo.
	_volume(ambiente, -21.0, 4.0)
	await _attendi(1.0)
	await _scrivi("APARTMENT 31C — THE MORNING OF MARCH 18")
	await _attendi(1.4)
	create_tween().tween_property(didascalia, "modulate:a", 0.0, 1.0)

	# 2 · Il tavolo. A fuoco la sua tazza, a capotavola, intatta; poi il fuoco passa a Marta, in fondo,
	# di spalle al bancone, e resta su di lei.
	_inquadra(TAVOLO)
	_metti_a_fuoco(_sulla_tazza)
	_dissolvi(0.0, 2.6)
	_carrello(TAVOLO_FINE, 9.0)
	await _attendi(3.8)
	_metti_a_fuoco(_su_marta, 2.4)
	# La musica entra piano, come nell'apertura.
	_volume(musica, -25.0, 6.0)
	await _attendi(4.6)

	# 3 · Isabelle sul divano, all'altezza dei suoi occhi: guarda la porta d'ingresso.
	_inquadra(ISABELLE_VICINO)
	_metti_a_fuoco(_su_isabelle)
	_volume(ambiente, -27.0, 3.0)
	await _attendi(2.8)
	await _battuta("ISABELLE", "He promised.", 2.2, _audio("f1_isabelle_he_promised"))
	await _attendi(0.8)

	# 4 · Marta lascia il bancone e va da lei: si accovaccia davanti al divano, dove si accovacciava lui.
	_inquadra(SOGGIORNO)
	_metti_a_fuoco(_su_isabelle)
	marta.interpreta(&"idle", 0.6)
	await _volta(marta, DAL_BANCONE[0], 0.9)
	_cammina(marta, DAL_BANCONE, &"walk_slow", &"idle")
	_carrello(SOGGIORNO_FINE, 9.0)
	# Il fuoco passa a Marta quando entra in campo, non prima.
	get_tree().create_timer(4.6).timeout.connect(func() -> void: _metti_a_fuoco(_su_marta, 1.4))
	var attesa := 0
	while marta.global_position.distance_to(DAVANTI_A_LEI) > 0.05 and attesa < 900:
		attesa += 1
		await get_tree().process_frame
	await _volta(marta, isabelle.global_position, 0.7)
	marta.interpreta(&"crouch_in", 0.4)
	_mira_a(sguardo_isabelle, verso_marta)
	_guarda(sguardo_marta, 1.0, 1.0)
	await _attendi(1.0)
	marta.interpreta(&"crouch", 0.5)
	await _attendi(0.6)

	# 5 · Il dialogo. Campo: Isabelle sopra la spalla di Marta. Controcampo: Marta, che prima di
	# rispondere abbassa gli occhi.
	_inquadra(CAMPO)
	_metti_a_fuoco(_su_isabelle)
	_volume(musica, -32.0, 1.5)
	await _attendi(0.9)
	await _battuta("ISABELLE", "Is he coming home?", 2.2, _audio("f1_isabelle_coming_home"))
	await _attendi(0.6)
	_inquadra(CONTROCAMPO)
	_metti_a_fuoco(_su_marta)
	_volume(musica, -40.0, 2.0)
	_guarda(sguardo_marta, 0.3, 0.8)
	await _attendi(1.4)
	_guarda(sguardo_marta, 1.0, 0.6)
	await _battuta("MARTA", "...I don't know.", 2.6, _audio("f1_marta_dont_know"))
	await _attendi(1.0)

	# 6 · Isabelle smette di guardare la madre e torna alla porta. Un silenzio.
	_inquadra(ISABELLE_VICINO)
	_metti_a_fuoco(_su_isabelle)
	await _attendi(1.0)
	_mira_a(sguardo_isabelle, verso_porta)
	# Il momento centrale, come l'abbraccio dell'apertura: la musica cresce, il battito, l'ambiente sparisce,
	# lo schermo si scurisce appena.
	_volume(musica, -18.0, 2.5)
	_volume(ambiente, -38.0, 1.0)
	_battito_attivo = true
	battito.play()
	create_tween().tween_property(nero, "color:a", 0.3, 1.6)
	await _attendi(2.6)
	# Marta segue il suo sguardo.
	_mira_a(sguardo_marta, verso_porta)
	await _attendi(1.6)
	_battito_attivo = false
	create_tween().tween_property(nero, "color:a", 0.0, 1.2)
	_volume(ambiente, -21.0, 2.0)

	# 7 · Di nuovo il tavolo: a fuoco la sua tazza; sullo sfondo, morbide, loro due girate verso la porta.
	_inquadra(RITORNO)
	_metti_a_fuoco(_sulla_tazza)
	_volume(musica, -28.0, 3.0)
	_carrello(RITORNO_FINE, 8.0)
	await _attendi(5.0)
	# La fine come nell'apertura: musica e ambiente si spengono piano, l'immagine prima di loro.
	_volume(musica, -80.0, 5.0)
	_volume(ambiente, -80.0, 5.5)
	await _dissolvi(1.0, 3.2)
	await _attendi(2.2)
	_chiudi()

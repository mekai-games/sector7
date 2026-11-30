extends CharacterBody3D
## Giocatore in prima persona: movimento, cambio di epoca (Tab / tasto destro),
## lente sull'altra epoca (Q), interazione (E), pistola con colpi a segno, colpo col calcio (V; senza
## pistola è una spinta). Bottiglie e mattoni da lanciare (G) li gestisce Game/Nucleo/lanciabili.gd.
## Il livello può partire senza pistola (`pistola_iniziale`) e senza torcia (`torcia_disponibile`)
## e negare il cambio d'epoca con `puo_cambiare()` / `cambio_negato()`.

signal sparato(punto: Vector3, collider: Object)

const ALTEZZA := 1.65
## Occhio da accovacciati: giù ma pronti a muoversi, come nei giochi (prima 1,02, uno squat sui talloni).
const ALTEZZA_GIU := 1.12
const MOUSE := .0023
const PORTATA := 2.7
const L_GIOCATORE := 32
const L_USABILE := 16
const L_ARMA := 256
## Strato visivo del corpo in prima persona (corpo.gd): la torcia non lo illumina.
const L_CORPO := 1 << 12
const IMPOSTAZIONI := preload("res://Game/UI/impostazioni.gd")
const L_NEMICI := 512
## Ante delle porte (Game/Nucleo/porta.gd): fermano giocatore e proiettili, non entrano nella navigazione.
const L_PORTE := 1024
## Barriere invisibili (bordo di uno squarcio, finestra senza collisione): fermano solo il giocatore, non
## i proiettili né la vista.
const L_BARRIERA := 1 << 13
## Gli oggetti da raccogliere con la gravità (Game/Nucleo/fisica_oggetti.gd): si spostano camminandoci contro.
const FISICA_OGGETTI := preload("res://Game/Nucleo/fisica_oggetti.gd")
## Danno di un colpo di pistola (alla testa vale il doppio: mostro.colpito). Una creatura comune (100) vuole
## quattro colpi al corpo o due alla testa; prima (45) ne bastavano due o tre e le munizioni avanzavano.
const DANNO_COLPO := 30.0
const GITTATA := 70.0
## Colpo col calcio della pistola: danno, portata dall'occhio, secondi tra un colpo e l'altro, e dopo
## quanto dal tasto arriva l'impatto (la pistola è a metà del gesto).
const DANNO_CALCIO := 14.0
const PORTATA_CALCIO := 1.9
const PAUSA_CALCIO := .8
const IMPATTO_CALCIO := .09
## La colluttazione si sente a qualche metro.
const RUMORE_CALCIO := 7.0

var livello
var occhio: Camera3D
var torcia: SpotLight3D
var epoca := 1
var bersaglio: Area3D
## Porta aperta appena passata (dietro le spalle) che si può sbattere con E senza guardarla.
var porta_alle_spalle: Node3D
## Accovacciato (C lo accende e lo spegne, Ctrl tenuto): più lento, più basso, passi muti; le creature
## lo vedono da metà distanza e lo notano più piano, ancora meno se sta fermo. Correre o saltare rialza.
var accovacciato := false
## C premuto: resta giù finché non si ripreme C (o si corre, o si salta).
var accovacciato_fisso := false
## Altezza dell'occhio da terra (la usa anche la camera viva): scende accovacciandosi.
var altezza_occhio := ALTEZZA
## Velocità dell'occhio che sale e scende (molla dell'accovacciarsi).
var _vel_occhio := 0.0
var _cerca_porta := 0.0
var attesa := 0.0
var in_cambio := false
var transizione: ColorRect
var lente_vp: SubViewport
var lente_cam: Camera3D
var lente_rect: TextureRect
var arma: Node3D
## Corpo visto in prima persona (Game/Nucleo/corpo.gd): gambe, piedi e braccia.
var corpo: Node3D
var preparo_cambio := false
var _raggio_uso := PhysicsRayQueryParameters3D.new()
var _misura_lente := Vector2.ZERO
var _fov_lente := -1.0
## Impostati dal livello prima di add_child.
var pistola_iniziale := true
var torcia_disponibile := true
var _raggio_colpo := PhysicsRayQueryParameters3D.new()
var _scossa := 0.0
var _verso_scossa := 0.0
var _caduto := false
## Dentro un nascondiglio (armadietto): le creature non lo vedono. Con `visto_nascondersi` sì.
var nascosto := false
## Dentro un nascondiglio (oggetti/armadietto.gd) lo sguardo resta verso l'anta:
## {"yaw": centro, "lato": radianti a destra e sinistra, "su": radianti, "giu": radianti}.
var limite_sguardo: Dictionary = {}
var visto_nascondersi := false
var _attesa_calcio := 0.0
## Velocità orizzontale imposta in volo (lo slancio del salto della fuga finale): finché non atterra
## l'input non la cambia. Zero = niente.
var spinta_aria := Vector3.ZERO
## Il primo colpo a vuoto (caricatore vuoto) ricorda il calcio della pistola.
var _detto_calcio := false
## Nome di Pietro per `solo_sguardo` (viaggio in treno della metro).
var sguardo_libero: bool:
	get:
		return solo_sguardo
	set(v):
		solo_sguardo = v


func _ready() -> void:
	# I comandi esistono anche quando il giocatore vive fuori da un livello (le prove dell'arma).
	IMPOSTAZIONI.registra_tasti()
	collision_layer = L_GIOCATORE
	floor_snap_length = .3
	floor_max_angle = deg_to_rad(50.0)
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = .27
	capsula.height = 1.72
	forma.shape = capsula
	forma.position.y = .86
	add_child(forma)
	_raggio_uso.collide_with_areas = true
	_raggio_uso.exclude = [get_rid()]
	occhio = Camera3D.new()
	occhio.position.y = ALTEZZA
	occhio.fov = 72.0
	occhio.near = .06
	occhio.far = 320.0
	add_child(occhio)
	occhio.make_current()
	arma = preload("res://Game/arma.gd").new()
	arma.pistola_presente = pistola_iniziale
	occhio.add_child(arma)
	_raggio_colpo.exclude = [get_rid()]
	corpo = preload("res://Game/Nucleo/corpo.gd").new()
	corpo.name = "Corpo"
	add_child(corpo)

	torcia = SpotLight3D.new()
	torcia.position = Vector3(.12, -.12, 0)
	torcia.light_color = Color("#e5eddb")
	torcia.light_energy = 1.6
	torcia.spot_range = 10.0
	torcia.spot_angle = 24.0
	torcia.spot_attenuation = 1.0
	torcia.hide()
	occhio.add_child(torcia)

	var strato := CanvasLayer.new()
	strato.layer = 4
	add_child(strato)
	transizione = ColorRect.new()
	transizione.set_anchors_preset(Control.PRESET_FULL_RECT)
	transizione.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fx := ShaderMaterial.new()
	fx.shader = preload("res://Game/Shader/transizione.gdshader")
	transizione.material = fx
	transizione.hide()
	strato.add_child(transizione)

	lente_vp = SubViewport.new()
	lente_vp.size = Vector2i(360, 360)
	lente_vp.mesh_lod_threshold = 2.0
	lente_vp.positional_shadow_atlas_size = 0
	lente_vp.use_occlusion_culling = true
	lente_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(lente_vp)
	lente_cam = Camera3D.new()
	lente_cam.near = .06
	lente_cam.far = 320.0
	lente_vp.add_child(lente_cam)
	lente_rect = TextureRect.new()
	lente_rect.texture = lente_vp.get_texture()
	lente_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lente_rect.stretch_mode = TextureRect.STRETCH_SCALE
	lente_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vetro := ShaderMaterial.new()
	vetro.shader = preload("res://Game/Shader/lente.gdshader")
	lente_rect.material = vetro
	lente_rect.hide()
	strato.add_child(lente_rect)


func imposta_epoca(e: int) -> void:
	epoca = e
	var mia: int = livello.L_EPOCA[e]
	var altra: int = livello.L_EPOCA[1 - e]
	# Gli oggetti da raccogliere non fermano chi cammina (si spostano a calci, sotto): fuori dalla maschera.
	collision_mask = 1 | mia | L_PORTE | L_BARRIERA
	occhio.cull_mask = 1 | mia | L_ARMA | L_CORPO
	torcia.layers = mia
	torcia.light_cull_mask = 1 | mia
	lente_cam.cull_mask = 1 | altra | L_CORPO
	(lente_rect.material as ShaderMaterial).set_shader_parameter(
		"bordo", Color("#ffd28a") if e == 1 else Color("#9dffc8"))


func aggiorna_ambienti(profili: Array[Environment]) -> void:
	occhio.environment = profili[epoca]
	lente_cam.environment = profili[1 - epoca]
	if arma:
		arma.imposta_luce(epoca, profili == livello.ambienti_bunker)


## Fermi ma con lo sguardo libero (il montacarichi, il viaggio nel cassone del camion): il livello non è
## attivo, il mouse gira la testa.
var solo_sguardo := false
## Tane dell'infezione in cui si sta camminando: area -> epoca della tana.
var _tane := {}
const RALLENTA_TANA := .45


func entra_tana(area: Area3D, ep: int) -> void:
	_tane[area] = ep


func esce_tana(area: Area3D) -> void:
	_tane.erase(area)


func _in_tana() -> bool:
	for a in _tane:
		if not is_instance_valid(a):
			continue
		var e: int = _tane[a]
		if e < 0 or e == epoca:
			return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if not livello.attivo:
		if solo_sguardo and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			var sens_ferma: float = IMPOSTAZIONI.sensibilita_mouse()
			rotate_y(-event.relative.x * sens_ferma)
			occhio.rotation.x = clampf(occhio.rotation.x - event.relative.y * sens_ferma, -1.45, 1.45)
		return
	# Sparo: il comando g_spara (di base il clic). Un clic sinistro cattura comunque il mouse.
	var spara: bool = event.is_action_pressed("g_spara") and not event.is_echo()
	var clic: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if spara or clic:
		var catturato := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		if spara and catturato and arma and arma.spara():
			if arma.attiva == &"fucile":
				_colpo_fucile()
			else:
				_colpo()
		elif spara and catturato and arma and arma.attiva == &"pistola" and arma.pistola_presente and arma.colpi == 0 \
				and not _detto_calcio and livello.get("iniziato") == true:
			_detto_calcio = true
			livello.messaggio("Empty.  [V] Strike with the grip.")
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		livello.inizia()
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sens: float = IMPOSTAZIONI.sensibilita_mouse()
		rotate_y(-event.relative.x * sens)
		occhio.rotation.x = clampf(occhio.rotation.x - event.relative.y * sens, -1.45, 1.45)
		if not limite_sguardo.is_empty():
			_limita_sguardo()
	if event.is_action_pressed("g_ricarica") and not event.is_echo() and arma:
		arma.ricarica()
	if event.is_action_pressed("g_ispeziona") and not event.is_echo() and arma:
		arma.ispeziona()
	# Cambio arma: il comando (di base X) o i tasti laterali del mouse (come nel deposito di Pietro).
	var laterale: bool = event is InputEventMouseButton and event.pressed \
			and event.button_index in [MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2] and not event.is_action("g_spara")
	if arma and arma.fucile_presente() and ((event.is_action_pressed("g_cambia_arma") and not event.is_echo()) or laterale):
		arma.cambia_arma(&"pistola" if arma.attiva == &"fucile" else &"fucile")
	if event.is_action_pressed("g_torcia") and not event.is_echo() and torcia_disponibile:
		torcia.visible = not torcia.visible
	if event.is_action_pressed("g_cambia"):
		prova_cambio()
	# Le armi: 1 pistola, 2 fucile, la rotella passa dall'una all'altra.
	if arma and event.is_action_pressed("g_arma_1") and not event.is_echo():
		arma.cambia_arma(&"pistola")
	if arma and event.is_action_pressed("g_arma_2") and not event.is_echo():
		arma.cambia_arma(&"fucile")
	if arma and event is InputEventMouseButton and event.pressed \
			and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and arma.fucile_presente():
		arma.cambia_arma(&"pistola" if arma.attiva == &"fucile" else &"fucile")
	if event.is_action_pressed("g_colpo") and not event.is_echo():
		colpisci()
	if event.is_action_pressed("g_accovaccia_fisso") and not event.is_echo():
		accovacciato_fisso = not accovacciato_fisso
	if event.is_action_pressed("g_usa"):
		if bersaglio:
			livello.usa(bersaglio)
		elif porta_alle_spalle and is_instance_valid(porta_alle_spalle):
			porta_alle_spalle.sbatti()
			porta_alle_spalle = null


func _physics_process(dt: float) -> void:
	# In tempo vero: nel rallentatore del finale (time_scale .22) un Tab premuto un attimo prima bloccava il
	# cambio per più di 5 s, quasi tutto il volo della creatura.
	attesa = maxf(attesa - dt / maxf(Engine.time_scale, .05), 0.0)
	if not livello.attivo:
		# Scene, documenti, morte: fermi. Passi, oscillazione della camera, corpo e udito delle creature
		# leggono `velocity`: restava quella dell'ultimo passo e nelle scene si continuava a "camminare".
		velocity.x = 0.0
		velocity.z = 0.0
		# Niente scritte "[E] ..." rimaste a schermo (il cartello si aggiorna solo da attivi).
		if bersaglio or porta_alle_spalle:
			bersaglio = null
			porta_alle_spalle = null
			livello.mostra_azione("")
		return
	var asse := Input.get_vector("g_sinistra", "g_destra", "g_avanti", "g_indietro")
	var direzione := transform.basis * Vector3(asse.x, 0.0, asse.y)
	if accovacciato_fisso and (Input.is_action_just_pressed("g_corri") or Input.is_action_just_pressed("g_salto")):
		accovacciato_fisso = false
	accovacciato = (accovacciato_fisso or Input.is_action_pressed("g_accovaccia")) and is_on_floor()
	_molla_occhio(dt)
	var velocita := 2.1 if accovacciato else (6.2 if Input.is_action_pressed("g_corri") else 4.2)
	# Nella tana (infezione.gd) si affonda nella carne e nei fili: si va piano.
	if _in_tana():
		velocita *= RALLENTA_TANA
	velocity.x = direzione.x * velocita
	velocity.z = direzione.z * velocita
	if spinta_aria != Vector3.ZERO:
		if is_on_floor() and velocity.y <= 0.0:
			spinta_aria = Vector3.ZERO
		else:
			velocity.x = spinta_aria.x
			velocity.z = spinta_aria.z
	if not is_on_floor():
		velocity.y -= 20.0 * dt
	elif Input.is_action_just_pressed("g_salto") and not accovacciato:
		velocity.y = 6.0
	var in_volo := not is_on_floor()
	var cadeva := velocity.y
	move_and_slide()
	# Atterrato da più di un salto (circa 2 m): il fiato che esce («Oof», Game/Nucleo/versi.gd).
	if in_volo and is_on_floor() and cadeva < -8.5 and livello.get("versi"):
		livello.versi.di("oof")
	_calcia_oggetti()
	_cerca_bersaglio()


## Kit, scatole, bottiglie e mattoni (Game/Nucleo/fisica_oggetti.gd) non fermano chi cammina: passandoci sopra
## si spostano con un calcio leggero, in avanti e un poco di lato, più forte se si corre.
var _q_calcio: PhysicsShapeQueryParameters3D


func _calcia_oggetti() -> void:
	var veloce := Vector2(velocity.x, velocity.z).length()
	if veloce < .4:
		return
	if _q_calcio == null:
		_q_calcio = PhysicsShapeQueryParameters3D.new()
		var piedi := SphereShape3D.new()
		piedi.radius = .42
		_q_calcio.shape = piedi
	_q_calcio.transform = Transform3D(Basis(), global_position + Vector3(0, .22, 0))
	_q_calcio.collision_mask = FISICA_OGGETTI.maschera_giocatore(epoca)
	var avanti := Vector3(velocity.x, 0, velocity.z).normalized()
	for h in get_world_3d().direct_space_state.intersect_shape(_q_calcio, 8):
		var o := h.collider as RigidBody3D
		if o == null or o.freeze:
			continue
		var via := o.global_position - global_position
		via.y = 0.0
		if via.dot(avanti) < -.05:
			continue
		var verso := (avanti * .7 + via.normalized() * .3).normalized()
		o.apply_central_impulse((verso * clampf(veloce, .8, 5.0) * .09 + Vector3.UP * .04) * o.mass)


func _process(dt: float) -> void:
	_attesa_calcio = maxf(_attesa_calcio - dt, 0.0)
	_aggiorna_scossa(dt)
	var guarda: bool = livello.attivo and Input.is_action_pressed("g_lente") and _cambio_concesso()
	if arma:
		arma.mira_richiesta = livello.attivo and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED \
				and InputMap.has_action("g_mira") and Input.is_action_pressed("g_mira")
	if guarda != lente_rect.visible:
		lente_rect.visible = guarda
		lente_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if guarda else SubViewport.UPDATE_DISABLED
		livello.aggiorna_ombre(guarda)
	if guarda:
		lente_cam.global_transform = occhio.global_transform
		var schermo := get_viewport().get_visible_rect().size
		if schermo != _misura_lente or not is_equal_approx(occhio.fov, _fov_lente):
			_misura_lente = schermo
			_fov_lente = occhio.fov
			var lato := schermo.y * .56
			lente_rect.size = Vector2(lato, lato)
			lente_rect.position = (schermo - lente_rect.size) * .5
			lente_cam.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(occhio.fov * .5)) * .56))


## Il dispositivo al polso si alza; quando il suo schermo cambia epoca parte la tendina e cambia il mondo.
func prova_cambio() -> void:
	if in_cambio or preparo_cambio or attesa > 0.0:
		return
	if not _cambio_concesso():
		if arma:
			arma.dispositivo_scarico()
		if livello.has_method("cambio_negato"):
			livello.cambio_negato()
			if livello.get("versi"):
				livello.versi.di("doesnt_work")
		attesa = 1.2
		return
	var nuova := 1 - epoca
	if occupato(nuova):
		livello.messaggio("Something solid stands here in the other era.")
		return
	preparo_cambio = true
	# La tendina tocca il massimo (0,16 s) quando lo schermo del dispositivo cambia.
	var ritardo := maxf(arma.alza_dispositivo(nuova) - .16, 0.0) if arma else 0.0
	get_tree().create_timer(ritardo).timeout.connect(_cambio_differito.bind(nuova))


## Il cambio scatta ~0,6 s dopo il tasto: nel frattempo il livello può averlo tolto (si è entrati nella
## carrozza dell'Annex, è partito il treno a Halden, è cominciata una scena). Allora non scatta.
func _cambio_differito(nuova: int) -> void:
	if not livello.attivo or not _cambio_concesso():
		preparo_cambio = false
		if livello.attivo and livello.has_method("cambio_negato"):
			livello.cambio_negato()
			if livello.get("versi"):
				livello.versi.di("doesnt_work")
		return
	_esegui_cambio(nuova)


func _esegui_cambio(nuova: int) -> void:
	preparo_cambio = false
	# Nel frattempo ci si può essere spostati: si ricontrolla lo spazio nell'altra epoca.
	if occupato(nuova):
		livello.messaggio("Something solid stands here in the other era.")
		return
	in_cambio = true
	var effetto: Node = livello.get_node_or_null("EffettoCambio")
	if effetto:
		effetto.avvia(global_position, nuova)
	var fx := transizione.material as ShaderMaterial
	fx.set_shader_parameter("tinta", Color("#ffd9a0") if nuova == 0 else Color("#a8f0c0"))
	transizione.show()
	var tw := create_tween()
	tw.tween_method(func(v: float): fx.set_shader_parameter("forza", v), 0.0, 1.0, .16)
	tw.tween_callback(func(): livello.imposta_epoca(nuova))
	tw.tween_method(func(v: float): fx.set_shader_parameter("forza", v), 1.0, 0.0, .34)
	tw.tween_callback(func():
		transizione.hide()
		in_cambio = false
		attesa = .3)


func occupato(e: int) -> bool:
	var spazio := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = .25
	capsula.height = 1.4
	q.shape = capsula
	q.transform = Transform3D(Basis(), global_position + Vector3(0, .95, 0))
	q.collision_mask = livello.L_EPOCA[e]
	if livello.has_method("ostacoli_epoca"):
		q.collision_mask |= livello.ostacoli_epoca(e)
	return not spazio.intersect_shape(q, 1).is_empty()


func rinasci(punto: Vector3) -> void:
	global_position = punto
	velocity = Vector3.ZERO
	accovacciato_fisso = false
	if _caduto:
		_caduto = false
		occhio.position = Vector3(0, ALTEZZA, 0)
		occhio.rotation.z = 0.0
		if arma:
			arma.show()


func _limita_sguardo() -> void:
	var centro: float = limite_sguardo.yaw
	var lato: float = limite_sguardo.lato
	rotation.y = centro + clampf(angle_difference(centro, rotation.y), -lato, lato)
	occhio.rotation.x = clampf(occhio.rotation.x, -float(limite_sguardo.giu), float(limite_sguardo.su))


func _cambio_concesso() -> bool:
	return not livello.has_method("puo_cambiare") or livello.puo_cambiare()


# --- Pistola --------------------------------------------------------------------

## Proiettile istantaneo dal centro dello schermo; da fianco si allarga un poco.
func _colpo() -> void:
	var dispersione := deg_to_rad(.25 if arma.in_mira else 1.6)
	var dir := -occhio.global_basis.z
	dir = dir.rotated(occhio.global_basis.x, randf_range(-dispersione, dispersione))
	dir = dir.rotated(occhio.global_basis.y, randf_range(-dispersione, dispersione))
	_raggio_colpo.from = occhio.global_position
	_raggio_colpo.to = occhio.global_position + dir * GITTATA
	_raggio_colpo.collision_mask = 1 | livello.L_EPOCA[epoca] | L_NEMICI | L_PORTE
	_raggio_colpo.exclude = [get_rid()]
	var colpo := get_world_3d().direct_space_state.intersect_ray(_raggio_colpo)
	# Le collisioni "trasparenti" (scaffali, gabbie, reti, ringhiere: meta `trasparente`) fermano il
	# passo ma non i colpi, che passano tra i montanti.
	for i in 8:
		if colpo.is_empty() or not (colpo.collider as Object).has_meta("trasparente"):
			break
		_raggio_colpo.exclude = _raggio_colpo.exclude + [colpo.rid]
		colpo = get_world_3d().direct_space_state.intersect_ray(_raggio_colpo)
	var effetti: Node = livello.get_node_or_null("Effetti")
	if colpo.is_empty():
		sparato.emit(_raggio_colpo.to, null)
		return
	var bersaglio: Object = colpo.collider
	if bersaglio and bersaglio.has_method("colpito"):
		bersaglio.colpito(DANNO_COLPO, colpo.position, colpo.normal, dir)
		# Il sangue solo da chi sanguina (il lucchetto del 29 fa scintille da sé).
		if effetti and bersaglio.get("sanguina") != false:
			effetti.sangue(colpo.position, colpo.normal)
	elif effetti:
		effetti.impatto(colpo.position, colpo.normal)
	sparato.emit(colpo.position, bersaglio)


## Il fucile: nove pallini in una rosata (più stretta in mira). Ogni pallino è un colpo vero (stessi muri,
## stesse reti trasparenti della pistola), il danno cala con la distanza. Una creatura presa da quasi tutta
## la rosata barcolla indietro.
const PALLINI := 9
const DANNO_PALLINO := 15.0
func _colpo_fucile() -> void:
	var rosa := deg_to_rad(2.6 if arma.fucile.in_mira else 4.2)
	var spazio := get_world_3d().direct_space_state
	var effetti: Node = livello.get_node_or_null("Effetti")
	var presi := {}
	var segni := 0
	var primo := Vector3.ZERO
	var primo_bersaglio: Object = null
	for k in PALLINI:
		var dir := -occhio.global_basis.z
		var a := randf() * TAU
		var r := sqrt(randf()) * rosa
		dir = dir.rotated(occhio.global_basis.x, sin(a) * r)
		dir = dir.rotated(occhio.global_basis.y, cos(a) * r)
		_raggio_colpo.from = occhio.global_position
		_raggio_colpo.to = occhio.global_position + dir * 45.0
		_raggio_colpo.collision_mask = 1 | livello.L_EPOCA[epoca] | L_NEMICI | L_PORTE
		_raggio_colpo.exclude = [get_rid()]
		var colpo := spazio.intersect_ray(_raggio_colpo)
		for i in 8:
			if colpo.is_empty() or not (colpo.collider as Object).has_meta("trasparente"):
				break
			_raggio_colpo.exclude = _raggio_colpo.exclude + [colpo.rid]
			colpo = spazio.intersect_ray(_raggio_colpo)
		if colpo.is_empty():
			continue
		var p: Vector3 = colpo.position
		var d := occhio.global_position.distance_to(p)
		var danno := DANNO_PALLINO * clampf(1.0 - (d - 7.0) / 22.0, .25, 1.0)
		var bersaglio: Object = colpo.collider
		if primo_bersaglio == null:
			primo = p
			primo_bersaglio = bersaglio
		if bersaglio and bersaglio.has_method("colpito"):
			bersaglio.colpito(danno, p, colpo.normal, dir)
			presi[bersaglio] = int(presi.get(bersaglio, 0)) + 1
			if effetti and segni < 4 and bersaglio.get("sanguina") != false:
				effetti.sangue(p, colpo.normal)
				segni += 1
		elif effetti and segni < 5:
			effetti.impatto(p, colpo.normal)
			segni += 1
	for b: Object in presi:
		if presi[b] >= 5 and is_instance_valid(b) and b.has_method("stordisci") and b.has_method("e_viva") and b.e_viva():
			b.stordisci(-occhio.global_basis.z, 1.0, 0.0)
	scuoti(.55, 0.0)
	sparato.emit(primo if primo_bersaglio else occhio.global_position - occhio.global_basis.z * 30.0, primo_bersaglio)


# --- Corpo a corpo --------------------------------------------------------------------

## Colpo col calcio della pistola (senza pistola: una spinta). Stordisce la creatura davanti per un
## attimo (mostro.stordisci): non uccide, serve a staccarsela di dosso e scappare.
func colpisci() -> void:
	if _attesa_calcio > 0.0 or in_cambio or preparo_cambio or nascosto or _caduto or not livello.attivo:
		return
	var con_pistola: bool = arma != null and arma.pistola_presente
	if con_pistola and not arma.colpo_calcio():
		return
	_attesa_calcio = PAUSA_CALCIO
	var suoni: Node = livello.get("suoni")
	if suoni:
		suoni.suona("mischia_aria", occhio.global_position)
	scuoti(.18, -.4)
	get_tree().create_timer(IMPATTO_CALCIO, false, true).timeout.connect(_impatto_calcio.bind(con_pistola))


func _impatto_calcio(con_pistola: bool) -> void:
	if not livello.attivo or _caduto:
		return
	var da := occhio.global_position
	var avanti := -occhio.global_basis.z
	var creatura := creatura_davanti(da, avanti)
	var suoni: Node = livello.get("suoni")
	if creatura:
		var punto: Vector3 = creatura._centro()
		creatura.stordisci(avanti, 1.0 if con_pistola else .75, DANNO_CALCIO if con_pistola else 0.0)
		if suoni:
			suoni.suona("calcio_colpo", punto)
		var effetti: Node = livello.get_node_or_null("Effetti")
		if effetti and con_pistola:
			effetti.sangue(punto, -avanti)
		scuoti(.45)
		if livello.has_method("rumore"):
			livello.rumore(punto, RUMORE_CALCIO)
		return
	# Niente creature: contro il muro (o la porta) si sente il colpo.
	_raggio_colpo.from = da
	_raggio_colpo.to = da + avanti * 1.25
	_raggio_colpo.collision_mask = 1 | livello.L_EPOCA[epoca] | L_PORTE
	_raggio_colpo.exclude = [get_rid()]
	var colpo := get_world_3d().direct_space_state.intersect_ray(_raggio_colpo)
	if not colpo.is_empty() and suoni:
		suoni.suona("calcio_muro" if con_pistola else "porta_maniglia", colpo.position, 0.0 if con_pistola else -8.0)
		scuoti(.3)


## La creatura viva più vicina a portata di braccio davanti a `da` (cono di ~55°), senza muri in mezzo.
func creatura_davanti(da: Vector3, avanti: Vector3) -> Node:
	var piatto := Vector3(avanti.x, 0, avanti.z).normalized()
	var migliore: Node = null
	var minima := PORTATA_CALCIO
	var spazio := get_world_3d().direct_space_state
	for m in get_tree().get_nodes_in_group("creature"):
		if not is_instance_valid(m) or not m.visible or not m.e_viva() or m.process_mode == Node.PROCESS_MODE_DISABLED:
			continue
		if m.has_method("_irraggiungibile") and m._irraggiungibile():
			continue
		var c: Vector3 = m._centro()
		var verso := c - da
		if absf(verso.y) > 1.4:
			continue
		var piano := Vector3(verso.x, 0, verso.z)
		# Il corpo è largo: conta dal suo fianco, non dal centro.
		var d := maxf(piano.length() - .35, 0.0)
		if d > minima or (piano.length() > .3 and piano.normalized().dot(piatto) < .55):
			continue
		_raggio_colpo.from = da
		_raggio_colpo.to = c
		_raggio_colpo.collision_mask = 1 | livello.L_EPOCA[epoca] | L_PORTE
		_raggio_colpo.exclude = [get_rid()]
		if not spazio.intersect_ray(_raggio_colpo).is_empty():
			continue
		minima = d
		migliore = m
	return migliore


func equipaggia_pistola(colpi := 8, riserva := 0) -> void:
	arma.equipaggia(colpi, riserva)


func stato_arma() -> Dictionary:
	return {"pistola": arma.pistola_presente, "colpi": arma.colpi, "riserva": arma.riserva,
			"fucile": arma.stato_fucile()}


func ripristina_arma(dati: Dictionary) -> void:
	if dati.get("pistola", false):
		if not arma.pistola_presente:
			arma.equipaggia(dati.colpi, dati.riserva)
		else:
			arma.colpi = dati.colpi
			arma.riserva = dati.riserva
			arma.munizioni_cambiate.emit(arma.colpi, arma.riserva)
	elif arma.pistola_presente:
		arma.riponi()
	arma.ripristina_fucile(dati.get("fucile", {}))


# --- Scossa, caduta, sguardo guidato -------------------------------------------

## Scossa della camera quando si viene colpiti. `verso` -1..1: da che lato arriva il colpo.
func scuoti(forza := 1.0, verso := 0.0) -> void:
	_scossa = clampf(_scossa + forza, 0.0, 1.2)
	_verso_scossa = verso


## Giù e su come un corpo vero, non a velocità costante: una molla smorzata. Scendendo le ginocchia
## assorbono (un affondo di due o tre centimetri e si assesta, 0,4 s); risalendo si spinge, più piano e
## senza rimbalzo. Il corpo (corpo.gd) si accovaccia seguendo questa altezza.
func _molla_occhio(dt: float) -> void:
	var voluta := ALTEZZA_GIU if accovacciato else ALTEZZA
	var scende := voluta < altezza_occhio
	var k := 95.0 if scende else 60.0
	var smorza := 2.0 * sqrt(k) * (.7 if scende else .95)
	_vel_occhio += ((voluta - altezza_occhio) * k - _vel_occhio * smorza) * dt
	altezza_occhio = clampf(altezza_occhio + _vel_occhio * dt, .96, ALTEZZA + .01)


func _aggiorna_scossa(dt: float) -> void:
	if _caduto:
		return
	if _scossa <= 0.0:
		if occhio.h_offset != 0.0 or occhio.v_offset != 0.0:
			occhio.h_offset = 0.0
			occhio.v_offset = 0.0
			occhio.rotation.z = 0.0
		return
	_scossa = maxf(_scossa - dt * 2.4, 0.0)
	var t := Time.get_ticks_msec() * .001
	var a := _scossa * _scossa
	occhio.h_offset = sin(t * 47.0) * .035 * a
	occhio.v_offset = cos(t * 39.0) * .03 * a
	occhio.rotation.z = (sin(t * 31.0) * .03 - _verso_scossa * .06) * a


## Morte: la camera cade di lato fino a terra.
func cadi() -> void:
	_caduto = true
	velocity = Vector3.ZERO
	torcia.hide()
	if arma:
		arma.hide()
	var tw := create_tween().set_parallel()
	tw.tween_property(occhio, "position:y", .32, .9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(occhio, "rotation:z", deg_to_rad(68.0), 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(occhio, "rotation:x", -.35, 1.0)


## Gira corpo e sguardo verso `punto` in `durata` secondi (scene guidate). Si può attendere.
func guarda_verso(punto: Vector3, durata := .8) -> Signal:
	var verso := punto - occhio.global_position
	var yaw := atan2(-verso.x, -verso.z)
	var pitch := atan2(verso.y, Vector2(verso.x, verso.z).length())
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "rotation:y", rotation.y + angle_difference(rotation.y, yaw), durata)
	tw.tween_property(occhio, "rotation:x", clampf(pitch, -1.2, 1.2), durata)
	return tw.finished


func _cerca_bersaglio() -> void:
	var spazio := get_world_3d().direct_space_state
	var da := occhio.global_position
	_raggio_uso.from = da
	_raggio_uso.to = da - occhio.global_basis.z * PORTATA
	_raggio_uso.collision_mask = L_USABILE | (64 << epoca) | 1 | livello.L_EPOCA[epoca] | L_PORTE
	var colpo := spazio.intersect_ray(_raggio_uso)
	var area: Area3D = colpo.collider as Area3D if colpo else null
	var testo: String = livello.info_usabile(area) if area else ""
	bersaglio = area if not testo.is_empty() else null
	# Niente davanti agli occhi: la porta appena passata si sbatte con E, senza girarsi.
	_cerca_porta -= get_physics_process_delta_time()
	if _cerca_porta <= 0.0:
		_cerca_porta = .1
		porta_alle_spalle = _porta_alle_spalle()
	if bersaglio == null and porta_alle_spalle:
		testo = "[E] Slam the door"
	livello.mostra_azione(testo)


## Porta aperta a meno di 2,6 m, che il giocatore ha appena passato (è fuori dal vano, non dentro).
func _porta_alle_spalle() -> Node3D:
	var migliore: Node3D = null
	var minima := 2.6
	var gp := global_position
	for p in get_tree().get_nodes_in_group("porte"):
		if not p.has_method("puo_sbattere") or not p.puo_sbattere():
			continue
		var c: Vector3 = p.centro_vano()
		if absf(c.y - gp.y) > 1.0:
			continue
		var d := Vector2(c.x - gp.x, c.z - gp.z).length()
		if d > minima:
			continue
		# Dentro il vano l'anta lo colpirebbe: solo da fuori, di qua o di là.
		if absf((gp - c).dot(p.normale_chiusa())) < .6:
			continue
		# Alle spalle davvero: non quella verso cui si sta andando.
		var verso := Vector3(c.x - gp.x, 0, c.z - gp.z)
		if verso.length() > .1 and verso.normalized().dot(-global_basis.z) > .2:
			continue
		minima = d
		migliore = p
	return migliore

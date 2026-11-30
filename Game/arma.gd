extends Node3D
## Braccia in prima persona: Makarov nella destra (la sinistra entra nella ricarica) e il dispositivo
## d'epoca E-07 al polso sinistro, che si alza a ogni cambio. Va aggiunto come figlio della camera.
## Tutto vive in un SubViewport sovrapposto alla scena: non entra nei muri e ha luci proprie per epoca.
## Clip della pistola: Idle, Walk, Fire, Equip, Lower, AimIn, AimOut, AimIdle, AimWalk, AimFire,
## Reload, AimReload, Inspect. Clip del dispositivo: SwitchToAfter, SwitchToBefore, InspectBefore,
## InspectAfter (2,4 s; lo schermo cambia epoca a 40/30 s).

signal colpo_esploso
## Grilletto a caricatore vuoto (il verso di Lucius, Game/Nucleo/versi.gd).
signal a_vuoto

const MODELLO := preload("res://Game/Modelli/Makarov_FPS/Makarov_FPS_Ricarica.glb")
const DISPOSITIVO := preload("res://Game/Modelli/Dispositivo_E07/Epoch_Device_FPS.glb")
## Il fucile a pompa M07 (Game/fucile.gd), nella stessa vista: si sceglie con 1 / 2 o la rotella.
const FUCILE := preload("res://Game/fucile.gd")
## Il braccio del dispositivo: il modello ha solo avambraccio e guanto, tagliati al gomito (a sinistra
## dello schermo si vedeva il moncone). L'omero va dal gomito alla spalla sinistra, fuori inquadratura,
## e uno snodo copre la giunta (Fabio, 26/11). Spazio della camera della vista; gomito nell'avambraccio.
const GOMITO := Vector3(0, -.01, .236)
const SPALLA := Vector3(-.2, -.24, .1)
const COLPI := 8
const TAGLIO := 40.0 / 30.0
const FOV_FIANCO := 52.0
const FOV_MIRA := 43.0
## Quanto si stringe la camera di gioco in mira (frazione del FOV).
const ZOOM_MIRA := .82

## Posa a riposo: rotazione attorno all'occhio (gradi, spazio camera: x in giù, y a destra) per
## togliere la pistola dal centro dello schermo. In mira si torna all'inquadratura del modello.
@export var rotazione_fianco := Vector3(-9.0, -7.0, 0.0)
## Velocità della clip del dispositivo: 1.8 porta il cambio d'epoca a ~0,74 s dal tasto.
@export var velocita_dispositivo := 1.8
## Falso: si parte a mani vuote (resta il dispositivo al polso) finché `equipaggia()` non dà la pistola.
@export var pistola_presente := true

## Colpi nel caricatore e di riserva cambiati (riserva < 0: infinita).
signal munizioni_cambiate(colpi: int, riserva: int)

var vista: SubViewport
var camera_vista: Camera3D
var schermo: TextureRect
var modello: Node3D
var supporto: Node3D
var animazioni: AnimationPlayer
var dispositivo: Node3D
var animazioni_dispositivo: AnimationPlayer
var ambiente_vista := Environment.new()
var luce_chiave: DirectionalLight3D
var luce_riempimento: OmniLight3D
var lampo: OmniLight3D
var stato := &"Estrazione"
var colpi := COLPI
## Colpi di riserva per le ricariche; -1 = infiniti (comportamento del prototipo).
var riserva := -1
var in_mira := false
## Impostata dal giocatore a ogni frame (tasto destro tenuto premuto).
var mira_richiesta := false
var _fov_base := 0.0
var fucile: Node3D
## L'arma in mano: &"pistola" o &"fucile".
var attiva := &"pistola"
var _cambiando := false
## Gesto senza clip (colpo col calcio, lancio con la sinistra): {t, durata, picco, giro (gradi), sposta}.
var _gesto := {}
## Il colpo col calcio: la pistola scatta di traverso verso il centro, di piatto, e torna.
const GESTO_CALCIO := {"durata": .46, "picco": .09, "giro": Vector3(7.0, 9.0, 32.0), "sposta": Vector3(-.035, .015, -.1)}
## Lancio con la sinistra: la destra si abbassa un attimo per fare spazio.
const GESTO_LANCIO := {"durata": .55, "picco": .14, "giro": Vector3(-16.0, -8.0, -6.0), "sposta": Vector3(.02, -.05, .02)}


func _ready() -> void:
	vista = SubViewport.new()
	vista.own_world_3d = true
	vista.transparent_bg = true
	vista.msaa_3d = Viewport.MSAA_DISABLED
	vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vista)
	# Inquadratura di riferimento del modello: con questa la mira cade al centro dello schermo.
	camera_vista = Camera3D.new()
	camera_vista.near = .005
	camera_vista.far = 5.0
	camera_vista.fov = FOV_FIANCO
	camera_vista.environment = ambiente_vista
	vista.add_child(camera_vista)
	camera_vista.look_at_from_position(Vector3(.004, .014, .035), Vector3(.079, -.134, -.402))
	ambiente_vista.background_mode = Environment.BG_CLEAR_COLOR
	ambiente_vista.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente_vista.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	luce_chiave = DirectionalLight3D.new()
	luce_chiave.rotation_degrees = Vector3(-38, 32, 0)
	vista.add_child(luce_chiave)
	luce_riempimento = OmniLight3D.new()
	luce_riempimento.position = Vector3(-.32, .29, -.62)
	luce_riempimento.omni_range = 1.9
	vista.add_child(luce_riempimento)
	supporto = Node3D.new()
	vista.add_child(supporto)
	modello = MODELLO.instantiate()
	supporto.add_child(modello)
	animazioni = modello.find_child("AnimationPlayer", true, false) as AnimationPlayer
	for nome in [&"Idle", &"Walk", &"AimIdle", &"AimWalk"]:
		animazioni.get_animation(nome).loop_mode = Animation.LOOP_LINEAR
	animazioni.animation_finished.connect(_finita)
	# Il dispositivo segue la camera della vista, come nella sua demo (camera nell'origine del modello).
	dispositivo = DISPOSITIVO.instantiate()
	camera_vista.add_child(dispositivo)
	animazioni_dispositivo = dispositivo.find_child("AnimationPlayer", true, false) as AnimationPlayer
	animazioni_dispositivo.animation_finished.connect(func(_c: StringName) -> void: dispositivo.hide())
	dispositivo.hide()
	_maniche_come_la_giacca(modello)
	_maniche_come_la_giacca(dispositivo)
	_braccio_del_dispositivo()
	var strato := CanvasLayer.new()
	strato.layer = 3
	add_child(strato)
	schermo = TextureRect.new()
	schermo.texture = vista.get_texture()
	schermo.set_anchors_preset(Control.PRESET_FULL_RECT)
	schermo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	schermo.stretch_mode = TextureRect.STRETCH_SCALE
	schermo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strato.add_child(schermo)
	# Il lampo illumina la scena vera, non la vista del braccio.
	lampo = OmniLight3D.new()
	lampo.light_color = Color("#ffd08a")
	lampo.omni_range = 5.0
	lampo.light_energy = 0.0
	lampo.position = Vector3(.07, -.09, -.5)
	add_child(lampo)
	imposta_luce(1, false)
	fucile = FUCILE.new()
	fucile.name = "FucilePompa"
	add_child(fucile)
	fucile.costruisci(self, vista)
	if pistola_presente:
		estrai()
	else:
		supporto.hide()
		stato = &"Assente"


var _avambraccio: MeshInstance3D
var _omero: MeshInstance3D
var _snodo: MeshInstance3D


func _braccio_del_dispositivo() -> void:
	_avambraccio = dispositivo.find_child("LeftForearm", true, false) as MeshInstance3D
	if _avambraccio == null:
		return
	var manica := _avambraccio.get_active_material(0)
	var cilindro := CylinderMesh.new()
	cilindro.height = 1.0
	# In basso il gomito (stretto come la manica dell'avambraccio), in alto la spalla.
	cilindro.bottom_radius = .05
	cilindro.top_radius = .064
	cilindro.radial_segments = 20
	cilindro.rings = 1
	cilindro.cap_top = false
	cilindro.cap_bottom = false
	_omero = MeshInstance3D.new()
	_omero.name = "Omero"
	_omero.mesh = cilindro
	_omero.material_override = manica
	var palla := SphereMesh.new()
	palla.radius = .053
	palla.height = .106
	palla.radial_segments = 20
	palla.rings = 10
	_snodo = MeshInstance3D.new()
	_snodo.name = "Gomito"
	_snodo.mesh = palla
	_snodo.material_override = manica
	for mi in [_omero, _snodo]:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.hide()
		camera_vista.add_child(mi)
	# Subito prima del disegno, quando l'animazione del frame ha già mosso l'avambraccio (dal _process
	# l'omero restava indietro di un frame e alla giunta si apriva un buco).
	RenderingServer.frame_pre_draw.connect(_segui_braccio)
	tree_exiting.connect(func() -> void:
		if RenderingServer.frame_pre_draw.is_connected(_segui_braccio):
			RenderingServer.frame_pre_draw.disconnect(_segui_braccio))


## L'omero segue il gomito dell'animazione: un cilindro dal gomito alla spalla, ricalcolato a ogni frame.
func _segui_braccio() -> void:
	if _omero == null or not is_inside_tree():
		return
	var su := dispositivo.visible
	_omero.visible = su
	_snodo.visible = su
	if not su:
		return
	var gomito := _avambraccio.global_transform * GOMITO
	var spalla := camera_vista.global_transform * SPALLA
	var asse := spalla - gomito
	var lungo := asse.length()
	if lungo < .01:
		return
	var y := asse / lungo
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < .95 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	_omero.global_transform = Transform3D(Basis(x, y * lungo, z), gomito + asse * .5)
	_snodo.global_transform = Transform3D(Basis(x, y, z), gomito)


## Le maniche delle braccia in prima persona prendono il grigio scuro della giacca del corpo
## (Game/Nucleo/corpo.gd), che si vede guardando in basso e correndo: prima erano verde oliva.
func _maniche_come_la_giacca(radice: Node) -> void:
	var scura: StandardMaterial3D
	for nodo in radice.find_children("*", "MeshInstance3D", true, false):
		var mi := nodo as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if mat == null or mat.resource_name != "JacketWornTwill":
				continue
			if scura == null:
				scura = mat.duplicate() as StandardMaterial3D
				scura.albedo_color = Color(.3, .29, .3)
			mi.set_surface_override_material(i, scura)


## Luce della vista sulle braccia, coerente con l'epoca (0 Prima, 1 Dopo) e con gli interni.
func imposta_luce(epoca: int, interno: bool) -> void:
	if epoca == 0:
		luce_chiave.light_color = Color("#fff1dc") if not interno else Color("#eef4f2")
		luce_chiave.light_energy = 1.25 if not interno else .9
		ambiente_vista.ambient_light_color = Color("#c9c6bd") if not interno else Color("#b9c8c4")
		ambiente_vista.ambient_light_energy = .55
		luce_riempimento.light_color = Color("#cfe0ff")
		luce_riempimento.light_energy = .35
	else:
		luce_chiave.light_color = Color("#d8e6dc") if not interno else Color("#9fb3a6")
		luce_chiave.light_energy = .8 if not interno else .22
		ambiente_vista.ambient_light_color = Color("#8fa597") if not interno else Color("#3e4a44")
		ambiente_vista.ambient_light_energy = .5 if not interno else .3
		luce_riempimento.light_color = Color("#a8c8b0")
		luce_riempimento.light_energy = .25 if not interno else .1


## Alza il dispositivo e anima il cambio verso `nuova` (0 Prima, 1 Dopo).
## Restituisce i secondi che mancano al momento in cui lo schermo del dispositivo cambia epoca.
func alza_dispositivo(nuova: int) -> float:
	dispositivo.show()
	animazioni_dispositivo.speed_scale = velocita_dispositivo
	animazioni_dispositivo.play(&"SwitchToAfter" if nuova == 1 else &"SwitchToBefore")
	return TAGLIO / velocita_dispositivo


func estrai() -> void:
	_avvia(&"Estrazione", &"Equip")


## Dà la pistola al giocatore (raccolta da terra): appare con la clip di estrazione.
func equipaggia(nuovi_colpi := COLPI, nuova_riserva := 0) -> void:
	pistola_presente = true
	colpi = nuovi_colpi
	riserva = nuova_riserva
	supporto.show()
	in_mira = false
	estrai()
	munizioni_cambiate.emit(colpi, riserva)


## Toglie la pistola (checkpoint precedenti alla raccolta).
func riponi() -> void:
	pistola_presente = false
	supporto.hide()
	in_mira = false
	stato = &"Assente"
	munizioni_cambiate.emit(colpi, riserva)


func aggiungi_riserva(n: int) -> void:
	if riserva < 0:
		return
	riserva += n
	if attiva == &"pistola":
		munizioni_cambiate.emit(colpi, riserva)


func fucile_presente() -> bool:
	return fucile != null and fucile.presente


## Il fucile raccolto: va subito in mano.
func prendi_fucile(cartucce: int, riserva_fucile: int) -> void:
	fucile.presente = true
	fucile.cartucce = cartucce
	fucile.riserva = riserva_fucile
	cambia_arma(&"fucile")


# --- Nomi del fucile di Pietro (Game/capitolo.gd, metro, collaudi): stesso fucile, Game/fucile.gd -------

## Cartucce nel tubo a pieno carico.
const TUBO := FUCILE.CARTUCCE
var pompa_presente: bool:
	get:
		return fucile_presente()
var colpi_pompa: int:
	get:
		return fucile.cartucce if fucile else 0
	set(v):
		if fucile:
			fucile.cartucce = v
			emetti_munizioni()
var riserva_pompa: int:
	get:
		return fucile.riserva if fucile else 0
	set(v):
		if fucile:
			fucile.riserva = v
			emetti_munizioni()
## &"pompa" con il fucile in mano, se no &"pistola".
var corrente: StringName:
	get:
		return &"pompa" if attiva == &"fucile" else &"pistola"


## Il fucile con `nel_tubo` cartucce, più `scorta` di riserva (si sommano a quelle già raccolte).
func dai_pompa(nel_tubo := TUBO, scorta := 0) -> void:
	prendi_fucile(clampi(nel_tubo, 0, TUBO), (fucile.riserva if fucile_presente() else 0) + scorta)


func aggiungi_cartucce(n: int) -> void:
	fucile.riserva += n
	if attiva == &"fucile":
		munizioni_cambiate.emit(fucile.cartucce, fucile.riserva)


## Per i checkpoint e per il passaggio da un livello all'altro.
func stato_fucile() -> Dictionary:
	return {"presente": fucile.presente, "cartucce": fucile.cartucce, "riserva": fucile.riserva, "attiva": attiva}


func ripristina_fucile(d: Dictionary) -> void:
	# Preso una volta, il fucile resta (nel deposito il mondo non torna indietro: la cassa resta aperta).
	var nel_checkpoint := bool(d.get("presente", false))
	fucile.presente = fucile.presente or nel_checkpoint
	if nel_checkpoint:
		fucile.cartucce = int(d.get("cartucce", 0))
		fucile.riserva = int(d.get("riserva", 0))
	var voluta: StringName = &"fucile" if fucile.presente and StringName(d.get("attiva", "pistola")) == &"fucile" else &"pistola"
	if voluta == attiva:
		emetti_munizioni()
		return
	# Senza animazioni: subito com'era.
	attiva = voluta
	if attiva == &"fucile":
		supporto.hide()
		fucile.estrai()
	else:
		fucile.stato = &"Assente"
		fucile.supporto.hide()
		if pistola_presente:
			supporto.show()
			estrai()
	emetti_munizioni()


func emetti_munizioni() -> void:
	if attiva == &"fucile":
		munizioni_cambiate.emit(fucile.cartucce, fucile.riserva)
	else:
		munizioni_cambiate.emit(colpi, riserva)


## Da una all'altra: la pistola scende (clip Lower), il fucile sale; o al contrario. Senza nome: l'altra.
func cambia_arma(nome: StringName = &"") -> void:
	if nome == &"":
		nome = &"pistola" if attiva == &"fucile" else &"fucile"
	if nome == attiva or _cambiando:
		return
	if nome == &"fucile" and not fucile.presente:
		return
	if nome == &"pistola" and not pistola_presente:
		return
	if stato in [&"Ricarica", &"Sparo", &"Mira"] or fucile.stato in [&"Ricarica", &"Sparo", &"Pompa", &"Calcio"]:
		return
	_cambiando = true
	if attiva == &"pistola":
		if pistola_presente:
			in_mira = false
			_avvia(&"Riposta", &"Lower", .05)
			await get_tree().create_timer(.22).timeout
			supporto.hide()
		attiva = &"fucile"
		fucile.estrai()
	else:
		fucile.riponi()
		await fucile.finito_riponi
		attiva = &"pistola"
		if pistola_presente:
			supporto.show()
			estrai()
	_cambiando = false
	emetti_munizioni()


## Vero se è partito un colpo (non a vuoto): il giocatore traccia allora il proiettile.
func spara() -> bool:
	if attiva == &"fucile":
		if _cambiando:
			return false
		var partito: bool = fucile.spara()
		if partito:
			colpo_esploso.emit()
			lampo.light_energy = 6.0
		return partito
	if not pistola_presente or stato != &"Pronta":
		return false
	var clip := &"AimFire" if in_mira else &"Fire"
	if colpi <= 0:
		# A vuoto: niente lampo, clip più rapida.
		_nascondi_lampo()
		_avvia(&"Sparo", clip, 0.0, 2.2)
		if _suoni():
			_suoni().a_vuoto()
		a_vuoto.emit()
		return false
	colpi -= 1
	colpo_esploso.emit()
	_avvia(&"Sparo", clip)
	lampo.light_energy = 3.0
	if _suoni():
		_suoni().sparo()
	munizioni_cambiate.emit(colpi, riserva)
	return true


func ricarica() -> void:
	if attiva == &"fucile":
		fucile.ricarica()
		return
	if not pistola_presente or stato != &"Pronta" or colpi == COLPI or riserva == 0:
		return
	_avvia(&"Ricarica", &"AimReload" if in_mira else &"Reload", .035)
	if _suoni():
		_suoni().ricarica(colpi == 0)


## Colpo col calcio della pistola (tasto V). Falso se la pistola è impegnata (estrazione, ricarica).
func colpo_calcio() -> bool:
	if attiva == &"fucile":
		return fucile.colpo_calcio()
	if not pistola_presente or stato in [&"Estrazione", &"Ricarica", &"Assente", &"Calcio"]:
		return false
	in_mira = false
	stato = &"Calcio"
	animazioni.play(&"Idle", .05)
	_gesto = GESTO_CALCIO.duplicate()
	_gesto.t = 0.0
	return true


## La destra si abbassa mentre la sinistra lancia (non cambia lo stato della pistola).
func gesto_lancio() -> void:
	if attiva == &"fucile" or not pistola_presente or not _gesto.is_empty():
		return
	_gesto = GESTO_LANCIO.duplicate()
	_gesto.t = 0.0


## 0..1 del gesto in corso: sale in fretta fino al picco, poi torna morbido.
func _quanto_gesto() -> float:
	if _gesto.is_empty():
		return 0.0
	var t: float = _gesto.t
	if t < _gesto.picco:
		return smoothstep(0.0, 1.0, t / _gesto.picco)
	return 1.0 - smoothstep(0.0, 1.0, (t - _gesto.picco) / (_gesto.durata - _gesto.picco))


## Il dispositivo si alza ma non ha carica: lo schermo resta sull'epoca attuale.
func dispositivo_scarico() -> void:
	if animazioni_dispositivo.is_playing():
		return
	dispositivo.show()
	animazioni_dispositivo.speed_scale = 1.6
	animazioni_dispositivo.play(&"InspectAfter")


func ispeziona() -> void:
	if attiva == &"pistola" and stato == &"Pronta" and not in_mira:
		_avvia(&"Ispezione", &"Inspect", .04)


func _avvia(nuovo_stato: StringName, clip: StringName, fusione := 0.0, velocita := 1.0) -> void:
	stato = nuovo_stato
	animazioni.speed_scale = 1.0
	animazioni.play(clip, fusione, velocita)


func _finita(clip: StringName) -> void:
	match clip:
		&"AimIn":
			in_mira = true
			stato = &"Pronta"
		&"AimOut":
			in_mira = false
			stato = &"Pronta"
		&"Reload", &"AimReload":
			if riserva < 0:
				colpi = COLPI
			else:
				var presi := mini(COLPI - colpi, riserva)
				colpi += presi
				riserva -= presi
			stato = &"Pronta"
			munizioni_cambiate.emit(colpi, riserva)
		&"Equip", &"Fire", &"AimFire", &"Inspect":
			stato = &"Pronta"


func _suoni() -> Node:
	return get_tree().get_first_node_in_group("suoni")


func _nascondi_lampo() -> void:
	var fiamma := modello.find_child("MuzzleFlash", true, false) as Node3D
	if fiamma:
		fiamma.visible = false
		fiamma.create_tween().tween_callback(fiamma.show).set_delay(.4)


## Quanto si è in mira (0..1), anche a metà delle clip di entrata, uscita e ricarica in mira.
func _quanto_in_mira() -> float:
	var t := animazioni.current_animation_position
	match animazioni.current_animation:
		&"AimIn":
			return smoothstep(0.0, 1.0, t / animazioni.current_animation_length)
		&"AimOut":
			return 1.0 - smoothstep(0.0, 1.0, t / animazioni.current_animation_length)
		&"AimReload":
			return 1.0 - smoothstep(0.0, .22, t) if t < .22 else smoothstep(1.85, 2.095, t)
	return 1.0 if in_mira else 0.0


func _process(dt: float) -> void:
	if lampo == null or vista == null:
		return
	lampo.light_energy = move_toward(lampo.light_energy, 0.0, dt * 40.0)
	var finestra := get_viewport().get_visible_rect().size
	var risoluzione := Vector2i(finestra * .75)
	if risoluzione != vista.size:
		vista.size = risoluzione
	# Senza pistola e con il dispositivo abbassato la vista sovrapposta non disegna nulla.
	var mostra := (pistola_presente or fucile_presente() or dispositivo.visible) and visible
	if mostra != schermo.visible:
		schermo.visible = mostra
		vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS if mostra else SubViewport.UPDATE_DISABLED
	if attiva == &"fucile":
		camera_vista.fov = lerpf(FOV_FIANCO, FOV_FIANCO - 6.0, fucile._mira)
		_zoom_occhio(fucile._mira, .88)
		return
	if not pistola_presente:
		return
	if not _gesto.is_empty():
		_gesto.t += dt
		if _gesto.t >= _gesto.durata:
			_gesto = {}
			if stato == &"Calcio":
				stato = &"Pronta"
	_aggiorna_zoom()
	if stato != &"Pronta":
		return
	if mira_richiesta != in_mira:
		_avvia(&"Mira", &"AimIn" if mira_richiesta else &"AimOut", .035)
		return
	var corpo := get_parent().get_parent() as CharacterBody3D
	var velocita := 0.0
	if corpo:
		velocita = Vector2(corpo.velocity.x, corpo.velocity.z).length()
	var cammina := corpo != null and velocita > .6 and corpo.is_on_floor()
	var clip: StringName
	if in_mira:
		clip = &"AimWalk" if cammina else &"AimIdle"
	else:
		clip = &"Walk" if cammina else &"Idle"
	if animazioni.current_animation != clip:
		animazioni.play(clip, .11)
	animazioni.speed_scale = clampf(velocita / 4.2, .8, 1.5) if cammina else 1.0


## Stringe la camera della vista e quella di gioco mentre si mira.
func _aggiorna_zoom() -> void:
	var quanto := _quanto_in_mira()
	camera_vista.fov = lerpf(FOV_FIANCO, FOV_MIRA, quanto)
	# Ruota la pistola attorno all'occhio della vista: a riposo in basso a destra, in mira al centro.
	var c := camera_vista.transform
	var r := rotazione_fianco * (1.0 - quanto)
	var sposta := Vector3.ZERO
	var k := _quanto_gesto()
	if k > 0.0:
		r += (_gesto.giro as Vector3) * k
		sposta = (_gesto.sposta as Vector3) * k
	var giro := Basis.from_euler(Vector3(deg_to_rad(r.x), deg_to_rad(r.y), deg_to_rad(r.z)))
	supporto.transform = c * Transform3D(giro, c.basis * sposta) * c.affine_inverse()
	_zoom_occhio(quanto, ZOOM_MIRA)


## La camera di gioco si stringe mentre si mira (`quanto` 0..1, fino a `zoom` del FOV).
func _zoom_occhio(quanto: float, zoom: float) -> void:
	var occhio := get_parent() as Camera3D
	if occhio == null:
		return
	if quanto <= .001:
		if _fov_base > 0.0:
			occhio.fov = _fov_base
			_fov_base = 0.0
		return
	if _fov_base <= 0.0:
		_fov_base = occhio.fov
	occhio.fov = _fov_base * lerpf(1.0, zoom, quanto)

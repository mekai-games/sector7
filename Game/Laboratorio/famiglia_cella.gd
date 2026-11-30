extends Node3D
## Marta e Isabelle nella cella C-1, trasformate. Vivono solo nel Dopo, dietro le sbarre.
## Non sono creature di gioco (niente IA, niente colpi): la regia le muove e le anima.
##   - A riposo Marta sta accucciata in fondo; Isabelle va avanti e indietro lungo il muro.
##   - Con Lucius vicino (o con `agita()`) corrono alle sbarre, ruggiscono e graffiano.
##   - `libera(verso)`: con le sbarre spezzate escono e balzano su un punto (il risveglio).
## I modelli sono provvisori: la creatura della famiglia (Catalogo/Creatura/creatura.glb), adulta per
## Marta e in scala da bambina per Isabelle. Prompt dei modelli definitivi:
## Produzione/Creatura/PROMPT_FAMIGLIA_TRASFORMATA.md.

const MODELLO := preload("res://Catalogo/Creatura/creatura.glb")
const DOPO := 1
## Dentro la cella (x, z): le sbarre sono sulla x 6,4.
const MIN_X := 6.85
const MAX_X := 9.05
const MIN_Z := -150.9
const MAX_Z := -145.6

var L: Node3D
var marta: Node3D
var isabelle: Node3D
var _anim := {}
var _meta := {}
var _velocita := {}
var _riposo := {}
var _clip := {}
var agitate := 0.0
var libere := false
var _t := 0.0
## Velocità delle clip di cammino in m/s (Catalogo/Creatura/animazioni.json): l'animazione va al passo vero.
const PASSO := {&"Walk": .7, &"Run": 2.76, &"Crawl": .28, &"Gallop": 4.25}
var _sbarra_colpita := {}


func costruisci(livello: Node3D) -> void:
	L = livello
	name = "Famiglia"
	marta = _creatura("Marta", 1.0, Vector3(8.6, 5.0, -150.2))
	isabelle = _creatura("Isabelle", .6, Vector3(8.7, 5.0, -146.4))
	_riposo[marta] = [&"Idle_Quadruped", Vector3(8.6, 5.0, -150.2)]
	_riposo[isabelle] = [&"Crawl", Vector3(8.7, 5.0, -146.4)]
	_portachiavi()


func _creatura(nome: String, scala: float, p: Vector3) -> Node3D:
	var c: Node3D = MODELLO.instantiate()
	c.name = nome
	c.scale = Vector3.ONE * scala
	c.position = p
	add_child(c)
	var ap := c.find_child("AnimationPlayer", true, false) as AnimationPlayer
	for clip in [&"Idle", &"Idle_Quadruped", &"Walk", &"Crawl", &"Run", &"Gallop"]:
		if ap.has_animation(clip):
			ap.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	ap.play(&"Idle_Quadruped")
	_anim[c] = ap
	_meta[c] = p
	_velocita[c] = .5
	_clip[c] = &"Idle_Quadruped"
	for mi: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	L._strato(c, DOPO)
	return c


## Il portachiavi rosso a maglia di Isabelle (quello della valigetta blu del convoglio), legato a una
## sbarra all'altezza di una bambina.
func _portachiavi() -> void:
	var nodo := Node3D.new()
	nodo.position = Vector3(6.36, 6.12, -146.9)
	add_child(nodo)
	# Il cordino annodato alla sbarra, e il portachiavi del gioco (lo stesso del presidio) che pende.
	var cordino := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = .003
	c.bottom_radius = .003
	c.height = .09
	cordino.mesh = c
	cordino.position = Vector3(-.03, -.045, 0)
	var lana := StandardMaterial3D.new()
	lana.albedo_color = Color("#8e1f22")
	lana.roughness = 1.0
	cordino.material_override = lana
	nodo.add_child(cordino)
	var nodo_cordino := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = .016
	t.outer_radius = .022
	nodo_cordino.mesh = t
	nodo_cordino.material_override = lana
	nodo_cordino.rotation_degrees.z = 90
	nodo.add_child(nodo_cordino)
	var portachiavi: Node3D = (load("res://Game/Mondo/pacchetto/SM_OC_Pickup_Keyring_Dopo.glb") as PackedScene).instantiate()
	portachiavi.scale = Vector3.ONE * 1.4
	portachiavi.rotation_degrees = Vector3(90, 0, 90)
	portachiavi.position = Vector3(-.04, -.1, 0)
	nodo.add_child(portachiavi)
	L._strato(nodo, DOPO)


func suona(clip: StringName, c: Node3D, fusione := .15) -> void:
	var ap: AnimationPlayer = _anim[c]
	if ap.has_animation(clip):
		ap.play(clip, fusione)
		_clip[c] = clip


func vai(c: Node3D, p: Vector3, velocita: float, clip: StringName) -> void:
	_meta[c] = Vector3(clampf(p.x, MIN_X, MAX_X), 5.0, clampf(p.z, MIN_Z, MAX_Z)) if not libere else p
	_velocita[c] = velocita
	if _clip[c] != clip:
		suona(clip, c)


## Le due alle sbarre: ruggito e graffi. `durata` secondi di agitazione.
func agita(durata := 3.0) -> void:
	agitate = maxf(agitate, durata)


func _process(dt: float) -> void:
	_t += dt
	if not visible:
		return
	var g: Node3D = L.giocatore
	if not libere and g and L.epoca == DOPO and g.global_position.distance_to(Vector3(6.4, 5.0, -148.2)) < 6.5:
		agitate = maxf(agitate, .6)
	for c: Node3D in [marta, isabelle]:
		if not libere:
			if agitate > 0.0:
				_alle_sbarre(c, g)
			else:
				_a_riposo(c)
		_muovi(c, dt)
	agitate = maxf(0.0, agitate - dt)


func _alle_sbarre(c: Node3D, g: Node3D) -> void:
	# Due posti distinti alle sbarre, davanti a Lucius: Marta più avanti, Isabelle accanto.
	var verso_z := g.global_position.z if g else -148.2
	var base := clampf(verso_z, MIN_Z + .6, MAX_Z - .6)
	var z := base + (.55 if c == marta else -.55)
	var meta := Vector3(MIN_X + (0.0 if c == marta else .1), 5.0, z)
	if c.position.distance_to(meta) > .5:
		vai(c, meta, 2.4 if c == marta else 2.8, &"Gallop" if c == marta else &"Run")
	else:
		_meta[c] = c.position
		if not _clip[c] in [&"Roar_Standing", &"Swipe_Standing"] or not (_anim[c] as AnimationPlayer).is_playing():
			var clip: StringName = &"Swipe_Standing" if randf() < .55 else &"Roar_Standing"
			suona(clip, c, .1)
			if clip == &"Roar_Standing" and L.suoni:
				L.suoni.suona("mostro_urlo" if c == marta else "mostro_ringhio", c.global_position + Vector3.UP, -4.0)
			elif L.suoni:
				L.suoni.suona("mostro_artigli", c.global_position + Vector3.UP, -6.0)
			_scuoti_sbarre(c.position.z, .5 if c == marta else .3)
		_guarda(c, Vector3(5.0, 5.0, c.position.z))


func _a_riposo(c: Node3D) -> void:
	var riposo: Array = _riposo[c]
	if c == isabelle:
		# Avanti e indietro lungo il muro di fondo, come il ciondolo.
		var z := MAX_Z - .2 if fmod(_t, 9.0) < 4.5 else MIN_Z + .2
		vai(c, Vector3(8.9, 5.0, z), .3, &"Crawl")
	else:
		if c.position.distance_to(riposo[1]) > .3:
			vai(c, riposo[1], .7, &"Walk")
		else:
			_meta[c] = c.position
			if _clip[c] != riposo[0]:
				suona(riposo[0], c, .5)


func _muovi(c: Node3D, dt: float) -> void:
	var meta: Vector3 = _meta[c]
	var d := meta - c.position
	d.y = 0.0
	var ap: AnimationPlayer = _anim[c]
	var clip: StringName = _clip[c]
	if d.length() > .05:
		var passo := minf(d.length(), float(_velocita[c]) * dt)
		c.position += d.normalized() * passo
		_guarda(c, c.position + d)
		if PASSO.has(clip):
			# I piedi non scivolano: la clip va alla velocità vera (in scala con il corpo).
			ap.speed_scale = clampf(float(_velocita[c]) / (PASSO[clip] * c.scale.x), .4, 2.2)
	elif PASSO.has(clip):
		ap.speed_scale = 1.0
	if not PASSO.has(clip):
		ap.speed_scale = 1.0
	# Non si compenetrano: si scostano l'una dall'altra.
	if not libere:
		var altra: Node3D = isabelle if c == marta else marta
		var tra := c.position - altra.position
		tra.y = 0.0
		if tra.length() < .85 and tra.length() > .001:
			c.position += tra.normalized() * (.85 - tra.length()) * .5


func _guarda(c: Node3D, p: Vector3, rapidita := 8.0) -> void:
	var d := p - c.position
	d.y = 0.0
	if d.length() < .01:
		return
	var voluto := atan2(d.x, d.z)
	c.rotation.y = lerp_angle(c.rotation.y, voluto, minf(1.0, get_process_delta_time() * rapidita))


## Con le sbarre spezzate: escono e balzano su Lucius a terra (`punto`), dritte verso la sua faccia
## (`cam`): un arco vero, alto a metà. Il balzo va nel tempo del mondo: il rallentatore lo ferma a mezz'aria.
func libera(punto: Vector3, cam: Camera3D = null) -> float:
	libere = true
	agitate = 0.0
	var occhi := cam.global_position if cam else punto + Vector3.UP * .3
	for c: Node3D in [marta, isabelle]:
		var lato := Vector3(0, 0, .22 if c == marta else -.25)
		# Il balzo punta agli occhi; il tempo si ferma a metà volo (regia_finale), lontano dalla faccia.
		var arrivo := occhi + (c.position - occhi).normalized() * .45 + lato
		arrivo.y = occhi.y - (.25 if c == marta else .1)
		var da := c.position
		var alto := .5 if c == marta else .38
		_meta[c] = c.position
		c.rotation.y = atan2((occhi - da).x, (occhi - da).z)
		var ap: AnimationPlayer = _anim[c]
		ap.speed_scale = 1.0
		var t := create_tween()
		t.tween_interval(.05 if c == marta else .1)
		t.tween_callback(func() -> void:
			suona(&"Pounce", c, .05)
			ap.seek(.35, true))
		t.tween_method(func(k: float) -> void:
			var p := da.lerp(arrivo, k)
			p.y += sin(k * PI) * alto
			c.position = p
			_meta[c] = p, 0.0, 1.0, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	if L.suoni:
		L.suoni.suona("mostro_attacco", marta.global_position + Vector3.UP, 2.0)
		L.suoni.suona("mostro_urlo", isabelle.global_position + Vector3.UP, 0.0)
	return 1.1


## Le sbarre attorno a `z` tremano per un colpo.
func _scuoti_sbarre(z: float, forza: float) -> void:
	var bunker: Node3D = L.get("bunker")
	if bunker == null or bunker.sbarre_dopo == null:
		return
	if _t - float(_sbarra_colpita.get("t", -9.0)) < .35:
		return
	_sbarra_colpita["t"] = _t
	if L.suoni:
		L.suoni.suona("porta_urto", Vector3(6.4, 6.2, z), -8.0)
	for n: Node3D in bunker.sbarre_dopo.get_children():
		var d := absf(n.position.z - z)
		if d > .9 or n.name == "Traverso":
			continue
		var base := n.rotation
		var f := forza * (1.0 - d / .9)
		var t := create_tween()
		t.tween_property(n, "rotation:z", base.z + .05 * f, .05)
		t.tween_property(n, "rotation:z", base.z - .03 * f, .08)
		t.tween_property(n, "rotation:z", base.z, .15)


## Velocità delle animazioni (il tempo che rallenta).
func rallenta(f: float) -> void:
	for c in _anim:
		(_anim[c] as AnimationPlayer).speed_scale = f

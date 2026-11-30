extends CharacterBody3D
## Animale del Dopo a Calder Square: cervo, cerva o lupo (Quaternius, CC0: ThirdParty/Quaternius_Animali).
## Esiste solo nel Dopo (anni dopo la città è tornata ai selvatici): nel Prima non si vede e non si colpisce.
##
##   cervo / cerva  pascola e cammina tra i suoi punti; se vede il giocatore (o sente uno sparo, o una
##                  creatura gli arriva addosso) scappa al galoppo. Muore se colpito.
##   lupo           pascola o mangia; se vede il giocatore lo insegue al galoppo e morde (può uccidere).
##                  Se il giocatore passa al Prima lo perde. Ferito, guaisce e attacca subito.
## Le creature (citta.gd → _predazione) cacciano gli animali che vedono: li raggiungono e li sbranano.
## Il corpo (strato L_NEMICI) prende i colpi della pistola e non ferma il giocatore.

enum { PASCOLA, CAMMINA, FUGGE, INSEGUE, ATTACCA, MORTO }

const MODELLI := {
	"lupo": preload("res://ThirdParty/Quaternius_Animali/Lupo.glb"),
	"cervo": preload("res://ThirdParty/Quaternius_Animali/Cervo.glb"),
	"cerva": preload("res://ThirdParty/Quaternius_Animali/Cerva.glb"),
}
## Scala del modello (misurata: il lupo arriva a ~0,8 m al garrese, il cervo a ~1,3 m, la cerva a ~1 m).
const SCALA := {"lupo": .4, "cervo": .42, "cerva": .36}
## Sagoma per la fisica e per i colpi: [larghezza, altezza, lunghezza].
const SAGOMA := {"lupo": Vector3(.38, .78, 1.2), "cervo": Vector3(.5, 1.3, 1.65), "cerva": Vector3(.42, 1.05, 1.4)}
const VITA := {"lupo": 55.0, "cervo": 45.0, "cerva": 35.0}
## Velocità di riferimento delle clip (m/s a scala 1 della clip) per far combaciare zampe e strada.
const PASSO_CLIP := {"Walk": 1.15, "Gallop": 6.4}
const GRAVITA := 20.0
const L_NEMICI := 512

var tipo := "cerva"
var livello: Node3D
var bersaglio: CharacterBody3D
var stato := PASCOLA
var vita := 40.0
var punti: Array = []
var partenza := Vector3.ZERO
## Chi lo sta cacciando (una creatura): il cervo scappa da lei quando gli è vicina.
var minaccia: Node3D
## Un lupo che mangia (su una carcassa): vede poco finché non lo si disturba.
var mangia := false
var _mangia_all_inizio := false
var modello: Node3D
var anim: AnimationPlayer
var agente: NavigationAgent3D
var _sagoma: CollisionShape3D
var _meta := 0
var _pausa := 2.0
var _tempo := 0.0
var _morso := false
var _ricarica := 0.0
var _fuga := Vector3.ZERO
var _scadenza_fuga := 0.0
var _clip := StringName()
var _rng := RandomNumberGenerator.new()
var _materiali := {}


## Da chiamare prima di add_child.
func prepara(liv: Node3D, nuovo_tipo: String, giro: Array, sta_mangiando := false) -> void:
	livello = liv
	tipo = nuovo_tipo
	punti = giro
	partenza = giro[0]
	position = giro[0]
	mangia = sta_mangiando
	_mangia_all_inizio = sta_mangiando
	vita = VITA[tipo]
	_rng.seed = int(absf(partenza.x * 97.0 + partenza.z * 31.0))
	collision_layer = L_NEMICI
	collision_mask = liv.L_COMUNE | liv.L_EPOCA[liv.DOPO]


func _ready() -> void:
	modello = (MODELLI[tipo] as PackedScene).instantiate()
	modello.scale = Vector3.ONE * SCALA[tipo]
	add_child(modello)
	_pelliccia()
	livello._strato(modello, livello.DOPO)
	anim = modello.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	for clip in [&"Walk", &"Gallop", &"Idle", &"Idle_2", &"Eating", &"Idle_Headlow", &"Idle_2_HeadLow"]:
		if anim.has_animation(clip):
			anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	var s: Vector3 = SAGOMA[tipo]
	_sagoma = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(s.x, s.y * .8, s.z)
	_sagoma.shape = box
	_sagoma.position = Vector3(0, s.y * .5, 0)
	add_child(_sagoma)
	agente = NavigationAgent3D.new()
	agente.radius = .35
	agente.height = 1.0
	agente.path_desired_distance = .6
	agente.target_desired_distance = .8
	add_child(agente)
	rotation.y = _rng.randf() * TAU
	_suona_clip(&"Eating" if mangia else &"Idle", .0)
	anim.seek(_rng.randf() * 2.0, true)


func collega(giocatore: CharacterBody3D) -> void:
	bersaglio = giocatore


## Presente solo nel Dopo: nel Prima i colpi lo attraversano.
func presente(si: bool) -> void:
	if stato != MORTO:
		collision_layer = L_NEMICI if si else 0


func e_vivo() -> bool:
	return stato != MORTO


## Pelliccia: al posto dei colori piatti del modello, lo stesso colore con una trama di pelo (rumore fine)
## e un rilievo, opachi. Occhi e zoccoli restano come sono.
func _pelliccia() -> void:
	for m in modello.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if mat == null:
				continue
			var nome := mat.resource_name.to_lower()
			if "eye" in nome or "nose" in nome or "hoove" in nome:
				continue
			if not _materiali.has(mat):
				var pelo := StandardMaterial3D.new()
				var c := mat.albedo_color
				pelo.albedo_color = Color(c.r * .92, c.g * .9, c.b * .86)
				pelo.albedo_texture = _trama(false)
				pelo.normal_enabled = true
				pelo.normal_texture = _trama(true)
				pelo.normal_scale = .9
				pelo.roughness = 1.0
				pelo.uv1_triplanar = true
				pelo.uv1_scale = Vector3.ONE * 18.0
				_materiali[mat] = pelo
			mi.set_surface_override_material(i, _materiali[mat])


static var _trame := {}
static func _trama(normale: bool) -> Texture2D:
	if _trame.has(normale):
		return _trame[normale]
	var rumore := FastNoiseLite.new()
	rumore.noise_type = FastNoiseLite.TYPE_CELLULAR if normale else FastNoiseLite.TYPE_SIMPLEX
	rumore.frequency = .09
	rumore.fractal_octaves = 3
	var t := NoiseTexture2D.new()
	t.width = 256
	t.height = 256
	t.seamless = true
	t.noise = rumore
	if normale:
		t.as_normal_map = true
		t.bump_strength = 6.0
	else:
		var g := Gradient.new()
		g.set_color(0, Color(.62, .6, .57))
		g.set_color(1, Color(1.08, 1.06, 1.02))
		t.color_ramp = g
	_trame[normale] = t
	return t


# --- Comportamento ------------------------------------------------------------------------------

func _physics_process(dt: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITA * dt
	else:
		velocity.y = -.5
	_tempo += dt
	_ricarica = maxf(0.0, _ricarica - dt)
	match stato:
		PASCOLA:
			_pascola(dt)
		CAMMINA:
			_cammina(dt)
		FUGGE:
			_fugge(dt)
		INSEGUE:
			_insegue(dt)
		ATTACCA:
			_attacca(dt)
		MORTO:
			velocity.x = move_toward(velocity.x, 0.0, dt * 8.0)
			velocity.z = move_toward(velocity.z, 0.0, dt * 8.0)
	move_and_slide()


func _pascola(dt: float) -> void:
	_frena(dt, 4.0)
	if _accorto():
		return
	_pausa -= dt
	if _pausa <= 0.0 and punti.size() > 1 and not mangia:
		_meta = (_meta + 1) % punti.size()
		stato = CAMMINA
		agente.target_position = punti[_meta]


func _cammina(dt: float) -> void:
	if _accorto():
		return
	if agente.is_navigation_finished() or global_position.distance_to(punti[_meta]) < .9:
		stato = PASCOLA
		_pausa = _rng.randf_range(3.0, 8.0)
		_suona_clip(&"Eating" if _rng.randf() < .55 else &"Idle", .4)
		return
	_muovi_verso(agente.get_next_path_position(), 1.2 if tipo == "lupo" else 1.05, dt, &"Walk")


## Si accorge del giocatore (e, il cervo, delle creature vicine). Vero se ha cambiato stato.
func _accorto() -> bool:
	if minaccia and is_instance_valid(minaccia) and tipo != "lupo" \
			and minaccia.global_position.distance_to(global_position) < 5.0:
		scappa_da(minaccia.global_position)
		return true
	if not _vede_giocatore():
		return false
	if tipo == "lupo":
		_inizia_caccia()
	else:
		scappa_da(bersaglio.global_position)
	return true


func _vede_giocatore() -> bool:
	if bersaglio == null or livello.epoca != livello.DOPO or not livello.attivo:
		return false
	var d := global_position.distance_to(bersaglio.global_position)
	var portata := (7.0 if mangia else 15.0) if tipo == "lupo" else 12.0
	var nascosto: bool = livello.get("nascosto_erba") == true
	if nascosto:
		portata = 1.8
	elif bersaglio.get("accovacciato") == true:
		portata *= .6
	if d > portata:
		return false
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, .7, 0),
			bersaglio.global_position + Vector3(0, 1.2, 0), collision_mask)
	q.exclude = [get_rid(), bersaglio.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Scappa al galoppo lontano da `da` per qualche secondo.
func scappa_da(da: Vector3) -> void:
	if stato == MORTO:
		return
	if stato != FUGGE:
		_suona_clip(&"Gallop", .15)
	stato = FUGGE
	var via := global_position - da
	via.y = 0.0
	via = via.normalized() if via.length() > .1 else Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)).normalized()
	_fuga = global_position + via * 18.0
	var mappa := get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(mappa) != 0:
		_fuga = NavigationServer3D.map_get_closest_point(mappa, _fuga)
	agente.target_position = _fuga
	_scadenza_fuga = 5.0


func _fugge(dt: float) -> void:
	_scadenza_fuga -= dt
	if _scadenza_fuga <= 0.0 or agente.is_navigation_finished():
		# Ancora in vista? Scappa di nuovo; altrimenti si calma.
		if _vede_giocatore():
			scappa_da(bersaglio.global_position)
			return
		stato = PASCOLA
		_pausa = _rng.randf_range(2.0, 4.0)
		_suona_clip(&"Idle_2" if anim.has_animation(&"Idle_2") else &"Idle", .3)
		return
	_muovi_verso(agente.get_next_path_position(), 6.6 if tipo == "cervo" else 6.2, dt, &"Gallop")


func _inizia_caccia() -> void:
	if stato in [INSEGUE, ATTACCA, MORTO]:
		return
	mangia = false
	stato = INSEGUE
	if livello.suoni:
		livello.suoni.suona("mostro_ringhio", global_position, -6.0)
	_suona_clip(&"Gallop", .15)


func _insegue(dt: float) -> void:
	if bersaglio == null or livello.epoca != livello.DOPO:
		# Il giocatore è sparito nel Prima: torna al suo posto.
		stato = CAMMINA
		_meta = 0
		agente.target_position = punti[0]
		return
	var d := global_position.distance_to(bersaglio.global_position)
	if d < 1.7 and _ricarica <= 0.0:
		stato = ATTACCA
		_tempo = 0.0
		_morso = false
		_suona_clip(&"Attack", .1)
		return
	if d > 30.0:
		stato = CAMMINA
		agente.target_position = punti[_meta]
		return
	agente.target_position = bersaglio.global_position
	_muovi_verso(agente.get_next_path_position(), 5.9, dt, &"Gallop")


func _attacca(dt: float) -> void:
	_frena(dt, 10.0)
	_gira_verso(bersaglio.global_position, dt, 8.0)
	if not _morso and _tempo > .5:
		_morso = true
		var davanti := Vector3(sin(rotation.y), 0, cos(rotation.y))
		var verso := bersaglio.global_position - global_position
		verso.y = 0.0
		if verso.length() < 2.2 and davanti.dot(verso.normalized()) > .3 and livello.epoca == livello.DOPO:
			livello.vita.ferisci(20.0, global_position + Vector3(0, .6, 0))
			if livello.suoni:
				livello.suoni.suona("mostro_attacco", global_position, -4.0)
	if _tempo > anim.get_animation(&"Attack").length * .9:
		_ricarica = .8
		stato = INSEGUE
		_suona_clip(&"Gallop", .15)


func _muovi_verso(punto: Vector3, passo: float, dt: float, clip: StringName) -> void:
	var dir := punto - global_position
	dir.y = 0.0
	if dir.length() < .05:
		_frena(dt, 6.0)
		return
	dir = dir.normalized()
	velocity.x = move_toward(velocity.x, dir.x * passo, dt * 14.0)
	velocity.z = move_toward(velocity.z, dir.z * passo, dt * 14.0)
	_gira_verso(global_position + dir, dt, 6.0 if clip == &"Gallop" else 3.0)
	_suona_clip(clip, .2)
	anim.speed_scale = clampf(passo / (PASSO_CLIP[clip] * SCALA[tipo] / .4), .6, 1.8)


func _frena(dt: float, forza: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, dt * forza)
	velocity.z = move_toward(velocity.z, 0.0, dt * forza)
	anim.speed_scale = 1.0


## Il modello guarda verso +Z: si gira finché +Z punta al bersaglio.
func _gira_verso(p: Vector3, dt: float, rapidita: float) -> void:
	var v := p - global_position
	if Vector2(v.x, v.z).length() < .05:
		return
	rotation.y = lerp_angle(rotation.y, atan2(v.x, v.z), minf(1.0, dt * rapidita))


func _suona_clip(clip: StringName, fusione: float) -> void:
	if _clip == clip or not anim.has_animation(clip):
		return
	_clip = clip
	anim.play(clip, fusione)


# --- Colpi e morte ----------------------------------------------------------------------------------

func colpito(danno: float, _punto: Vector3, _normale: Vector3, dir: Vector3) -> void:
	if stato == MORTO:
		return
	vita -= danno
	if vita <= 0.0:
		muori(dir)
		return
	var reazione := &"Idle_HitReact_Left" if _rng.randf() < .5 else &"Idle_HitReact_Right"
	if anim.has_animation(reazione):
		_clip = &""
		anim.play(reazione, .05)
	if tipo == "lupo":
		mangia = false
		stato = INSEGUE
		_clip = &""
	else:
		scappa_da(global_position - dir * 4.0)


## Lo sparo si sente: i cervi scappano, i lupi vengono a vedere chi è stato.
func senti_sparo(da: Vector3) -> void:
	if stato == MORTO or global_position.distance_to(da) > 28.0:
		return
	if tipo == "lupo":
		_inizia_caccia()
	else:
		scappa_da(da)


func muori(_dir := Vector3.ZERO) -> void:
	if stato == MORTO:
		return
	stato = MORTO
	collision_layer = 0
	_clip = &""
	anim.speed_scale = 1.0
	anim.play(&"Death", .1)
	# Fermo sull'ultimo fotogramma: il corpo resta a terra.
	anim.animation_finished.connect(func(_c: StringName) -> void:
		anim.pause(), CONNECT_ONE_SHOT)
	if livello.effetti and livello.effetti.has_method("sangue"):
		livello.effetti.sangue(global_position + Vector3(0, .4, 0), Vector3.UP)


## Una creatura lo raggiunge e lo sbrana.
func sbranato(da: Node3D) -> void:
	muori((global_position - da.global_position).normalized())


## Si riparte da un punto di ripresa: i vivi tornano al loro posto, calmi.
func rimetti() -> void:
	if stato == MORTO:
		return
	global_position = partenza
	velocity = Vector3.ZERO
	stato = PASCOLA
	_pausa = _rng.randf_range(1.0, 4.0)
	minaccia = null
	mangia = _mangia_all_inizio
	_clip = &""
	_suona_clip(&"Eating" if mangia else &"Idle", .0)

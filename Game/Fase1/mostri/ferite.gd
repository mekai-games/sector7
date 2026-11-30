extends Node
## Il corpo della creatura che si rovina sotto i colpi:
##   - dove entra il colpo, una ferita che segue l'osso colpito: sangue dipinto sulla pelle
##     (decalcomania che tocca solo le creature) e un foro lucido di sangue;
##   - pezzi di carne che volano via, rimbalzano e restano a terra con una macchia;
##   - la pelle che si riempie di chiazze di sangue e poi di carne viva man mano che la vita scende
##     (carne_viva.gdshader, parametro per istanza);
##   - avambracci e stinchi colpiti più volte si staccano (mutilazioni.gd), con il moncone che cola;
##   - ferita grave, lascia una scia di sangue sul pavimento.
## Figlio della creatura: `prepara(creatura, modello)`, poi `ferisci()` a ogni colpo e `morte()`.

const L_CREATURA := 1 << 14
const MAX_FERITE := 9
const MAX_PEZZI := 44
const MAX_SCIA := 34
const SHADER := preload("res://Game/Fase1/mostri/carne_viva.gdshader")
const MUTILAZIONI := preload("res://Game/Fase1/mostri/mutilazioni.gd")
const TEX_SCHIZZO := preload("res://Game/Fase1/texture/sangue_schizzo.png")
const TEX_POZZA := preload("res://Game/Fase1/texture/sangue.png")
const TEX_SCHIZZO_N := preload("res://Game/Fase1/texture/sangue_schizzo_n.png")
const TEX_POZZA_N := preload("res://Game/Fase1/texture/sangue_n.png")
const TEX_SCHIZZO_ORM := preload("res://Game/Fase1/texture/sangue_schizzo_orm.png")
const TEX_POZZA_ORM := preload("res://Game/Fase1/texture/sangue_orm.png")
## Ossa che si possono colpire (con il figlio verso cui va il segmento) e quelle che si staccano.
const COLPIBILI := {
	"pelvis": "spine", "spine": "chest", "chest": "neck", "neck": "head", "head": "",
	"upper_arm.L": "forearm.L", "forearm.L": "hand.L", "hand.L": "",
	"upper_arm.R": "forearm.R", "forearm.R": "hand.R", "hand.R": "",
	"thigh.L": "shin.L", "shin.L": "foot.L", "foot.L": "",
	"thigh.R": "shin.R", "shin.R": "foot.R", "foot.R": "",
}
const STACCABILI := {"forearm.L": "upper_arm.L", "forearm.R": "upper_arm.R", "shin.L": "thigh.L", "shin.R": "thigh.R"}

static var _materiali := {}
static var _rumore: Texture2D
static var _mesh_pezzi: Array[Mesh] = []
static var _mat_carne: StandardMaterial3D
static var _mat_foro: StandardMaterial3D
static var _pezzi: Array[Node3D] = []
static var _scia: Array[Decal] = []
static var _i_scia := 0

var creatura: CharacterBody3D
## Strato visivo di tutto ciò che nasce dalle ferite (1 = sempre; nel deposito solo il Dopo).
var strato := 1
var sk: Skeleton3D
var maglie: Array[MeshInstance3D] = []
var livello_ferite := 0.0
var _attacchi := {}
var _ferite: Array[Node3D] = []
var _colpi := {}
var _mutila: Node
var _ultima_scia := Vector3.INF
var _rng := RandomNumberGenerator.new()


func prepara(nuova: CharacterBody3D, modello: Node3D) -> void:
	creatura = nuova
	add_to_group("pulizia_checkpoint")
	_rng.randomize()
	_risorse()
	sk = modello.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var seme := _rng.randf() * 10.0
	for nodo in modello.find_children("*", "MeshInstance3D", true, false):
		var mi := nodo as MeshInstance3D
		maglie.append(mi)
		mi.layers |= L_CREATURA
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if m:
				mi.set_surface_override_material(i, _pelle(m))
		mi.set_instance_shader_parameter("ferite", 0.0)
		mi.set_instance_shader_parameter("seme", seme)
	_mutila = MUTILAZIONI.new()
	_mutila.name = "Mutilazioni"
	sk.add_child(_mutila)


## Un colpo a segno. `frazione` = vita rimasta (0..1).
func ferisci(punto: Vector3, dir: Vector3, frazione: float, mortale := false) -> void:
	var d := dir.normalized() if dir.length() > .01 else -creatura.global_basis.z
	_alza_ferite(clampf(1.0 - frazione, 0.0, 1.0) * .85 + .1)
	var osso := _osso_vicino(punto)
	if osso >= 0:
		_ferita(osso, punto, d)
		var nome := sk.get_bone_name(osso)
		_colpi[nome] = int(_colpi.get(nome, 0)) + 1
		if STACCABILI.has(nome) and (_colpi[nome] >= 2 or mortale):
			_stacca(osso, d)
	_spruzza(punto, d, 1 + _rng.randi() % 2 + (2 if mortale else 0), .5 + (.4 if mortale else 0.0))
	_suona("carne_colpo", punto, -2.0)


func morte(dir: Vector3) -> void:
	_alza_ferite(1.0)
	var petto := sk.find_bone("chest")
	var p := _pos_osso(petto) if petto >= 0 else creatura.global_position + Vector3(0, .8, 0)
	_spruzza(p, dir.normalized() if dir.length() > .01 else Vector3.UP, 3, .9)
	# Il corpo morto resta l'ultimo dei modificatori dello scheletro (dopo le ossa fisiche).
	if _mutila and _mutila.get_parent() == sk:
		sk.move_child(_mutila, -1)


## Da chiamare mentre si muove: ferita grave, gocce di sangue sul pavimento a ogni metro e mezzo.
## Ripartenza dal checkpoint (gruppo "pulizia_checkpoint"): via i pezzi di carne a terra e le scie
## di sangue di tutte le creature (sono condivisi, statici).
func pulisci_checkpoint() -> void:
	for p in _pezzi:
		if is_instance_valid(p):
			p.queue_free()
	_pezzi.clear()
	for d in _scia:
		if is_instance_valid(d):
			d.visible = false


func scia(pos_a_terra: Vector3) -> void:
	if livello_ferite < .45:
		return
	if _ultima_scia != Vector3.INF and _ultima_scia.distance_to(pos_a_terra) < 1.4:
		return
	_ultima_scia = pos_a_terra
	var d := _decal_scia()
	d.global_transform = Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), pos_a_terra + Vector3(0, .05, 0))
	var lato := _rng.randf_range(.25, .5)
	d.size = Vector3(lato, .3, lato * _rng.randf_range(.8, 1.4))
	d.layers = strato
	d.visible = true


func sposta_in_fondo() -> void:
	if _mutila and _mutila.get_parent() == sk:
		sk.move_child(_mutila, -1)


# --- Interno ----------------------------------------------------------------------------------

func _alza_ferite(valore: float) -> void:
	if valore <= livello_ferite:
		return
	var da := livello_ferite
	livello_ferite = valore
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void:
		for mi in maglie:
			if is_instance_valid(mi):
				mi.set_instance_shader_parameter("ferite", v), da, valore, .35)


func _osso_vicino(punto: Vector3) -> int:
	var migliore := -1
	var meglio := INF
	for nome in COLPIBILI:
		var i := sk.find_bone(nome)
		if i < 0 or _staccato(i):
			continue
		var a := _pos_osso(i)
		var b := a
		var figlio: String = COLPIBILI[nome]
		if figlio != "":
			var f := sk.find_bone(figlio)
			if f >= 0:
				b = _pos_osso(f)
		var dist := _distanza_segmento(punto, a, b)
		if dist < meglio:
			meglio = dist
			migliore = i
	return migliore


func _staccato(i: int) -> bool:
	var j := i
	while j >= 0:
		if j in _mutila.staccati:
			return true
		j = sk.get_bone_parent(j)
	return false


func _pos_osso(i: int) -> Vector3:
	return sk.global_transform * sk.get_bone_global_pose(i).origin


static func _distanza_segmento(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var t := 0.0 if ab.length_squared() < 1e-6 else clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _attacco(i: int) -> BoneAttachment3D:
	if _attacchi.has(i) and is_instance_valid(_attacchi[i]):
		return _attacchi[i]
	var att := BoneAttachment3D.new()
	att.bone_name = sk.get_bone_name(i)
	sk.add_child(att)
	if _mutila:
		sk.move_child(_mutila, -1)
	_attacchi[i] = att
	return att


## Ferita sull'osso: sangue dipinto sulla pelle intorno al punto e un foro lucido.
func _ferita(osso: int, punto: Vector3, d: Vector3) -> void:
	var att := _attacco(osso)
	var dec := Decal.new()
	var schizzo := _rng.randf() < .6
	dec.texture_albedo = TEX_SCHIZZO if schizzo else TEX_POZZA
	dec.texture_normal = TEX_SCHIZZO_N if schizzo else TEX_POZZA_N
	dec.texture_orm = TEX_SCHIZZO_ORM if schizzo else TEX_POZZA_ORM
	dec.cull_mask = L_CREATURA
	var lato := _rng.randf_range(.28, .46)
	dec.size = Vector3(lato, .5, lato)
	# Sulla pelle della creatura il sangue è scuro anche dove è un velo: niente rosso chiaro.
	dec.modulate = Color(.42, .3, .3)
	dec.albedo_mix = 1.0
	dec.upper_fade = .05
	dec.lower_fade = .2
	dec.normal_fade = .2
	dec.layers = strato
	att.add_child(dec)
	var y := -d
	var x := y.cross(Vector3.UP if absf(y.y) < .9 else Vector3.RIGHT).normalized()
	var base := Basis(x, y, x.cross(y)).rotated(y, _rng.randf() * TAU)
	dec.global_transform = Transform3D(base, punto - d * .16)
	var foro := MeshInstance3D.new()
	var sfera := SphereMesh.new()
	sfera.radius = _rng.randf_range(.03, .05)
	sfera.height = sfera.radius * 2.0
	sfera.radial_segments = 8
	sfera.rings = 4
	foro.mesh = sfera
	foro.material_override = _mat_foro
	foro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	foro.layers = strato
	att.add_child(foro)
	foro.global_transform = Transform3D(base.scaled(Vector3(1, .45, 1)), punto + d * .015)
	_ferite.append(dec)
	_ferite.append(foro)
	while _ferite.size() > MAX_FERITE * 2:
		var vecchia: Node3D = _ferite.pop_front()
		if is_instance_valid(vecchia):
			vecchia.queue_free()


## Arto staccato: l'osso sparisce, un pezzo grosso vola via, il moncone cola sangue.
func _stacca(osso: int, d: Vector3) -> void:
	if osso in _mutila.staccati or _mutila.staccati.size() >= 2:
		return
	var nome := sk.get_bone_name(osso)
	var giunto := _pos_osso(osso)
	var fine := giunto
	var figlio: String = COLPIBILI.get(nome, "")
	if figlio != "":
		fine = _pos_osso(sk.find_bone(figlio))
	_mutila.staccati.append(osso)
	_pezzo((giunto + fine) * .5, d * 2.6 + Vector3(0, 2.2, 0), Vector3(1.3, maxf(giunto.distance_to(fine) / .1, 1.5), 1.3))
	var padre := sk.find_bone(STACCABILI[nome])
	if padre >= 0:
		var att := _attacco(padre)
		var moncone := MeshInstance3D.new()
		var sfera := SphereMesh.new()
		sfera.radius = .075
		sfera.height = .15
		sfera.radial_segments = 10
		sfera.rings = 5
		moncone.mesh = sfera
		moncone.material_override = _mat_carne
		moncone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		moncone.layers = strato
		att.add_child(moncone)
		moncone.global_position = giunto
		var cola := _gocciolio()
		cola.layers = strato
		att.add_child(cola)
		cola.global_position = giunto
		# Legato al nodo: se il moncone sparisce prima, sparisce anche il ritardo (niente lambda su un nodo morto).
		cola.create_tween().tween_callback(cola.set.bind("emitting", false)).set_delay(4.0)
	var effetti: Node = creatura.livello.get_node_or_null("Effetti") if creatura.livello else null
	if effetti:
		effetti.sangue(giunto, -d)
		effetti.sangue(giunto, Vector3.UP)
	_suona("carne_strappo", giunto, 2.0)


## Pezzi di carne dal punto del colpo, nella direzione del proiettile.
func _spruzza(punto: Vector3, d: Vector3, quanti: int, forza: float) -> void:
	for k in quanti:
		var v := d * _rng.randf_range(1.2, 3.2) * forza + Vector3(_rng.randf_range(-1, 1), _rng.randf_range(.6, 2.0),
				_rng.randf_range(-1, 1)) * forza
		var s := _rng.randf_range(.5, 1.25)
		_pezzo(punto - d * .05, v, Vector3(s, s * _rng.randf_range(.7, 1.3), s))


func _pezzo(p: Vector3, velocita: Vector3, scala: Vector3) -> void:
	if creatura.livello == null:
		return
	var corpo := RigidBody3D.new()
	corpo.collision_layer = 0
	corpo.collision_mask = 1 | strato
	corpo.mass = .2 * scala.x * scala.y
	corpo.continuous_cd = true
	corpo.contact_monitor = true
	corpo.max_contacts_reported = 1
	var forma := CollisionShape3D.new()
	var sfera := SphereShape3D.new()
	sfera.radius = .04 * maxf(scala.x, scala.z)
	forma.shape = sfera
	corpo.add_child(forma)
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh_pezzi[_rng.randi() % _mesh_pezzi.size()]
	mi.material_override = _mat_carne
	mi.scale = scala
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = strato
	corpo.add_child(mi)
	creatura.livello.add_child(corpo)
	corpo.global_position = p
	corpo.linear_velocity = velocita
	corpo.angular_velocity = Vector3(_rng.randf_range(-12, 12), _rng.randf_range(-12, 12), _rng.randf_range(-12, 12))
	var primo := [true]
	corpo.body_entered.connect(func(_altro: Node) -> void:
		if not primo[0] or not is_instance_valid(corpo):
			return
		primo[0] = false
		_suona("carne_caduta", corpo.global_position, -6.0)
		var dec := _decal_scia()
		dec.global_transform = Transform3D(Basis(Vector3.UP, randf() * TAU), corpo.global_position + Vector3(0, .05, 0))
		dec.size = Vector3(.3, .3, .3) * maxf(scala.x, 1.0)
		dec.layers = strato
		dec.visible = true)
	# Dopo il volo si ferma per sempre: niente fisica che continua a girare.
	# (Legato al pezzo: se viene tolto prima, MAX_PEZZI, il ritardo muore con lui.)
	corpo.create_tween().tween_callback(func() -> void:
		corpo.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
		corpo.freeze = true
		corpo.contact_monitor = false).set_delay(3.5)
	_pezzi.append(corpo)
	while _pezzi.size() > MAX_PEZZI:
		var vecchio: Node3D = _pezzi.pop_front()
		if is_instance_valid(vecchio):
			vecchio.queue_free()


func _decal_scia() -> Decal:
	# Senza tipo: una scia già cancellata (cambio di livello) non si converte in Decal e il filtro falliva.
	_scia.assign(_scia.filter(func(x: Variant) -> bool: return is_instance_valid(x)))
	if _scia.size() < MAX_SCIA:
		var d := Decal.new()
		d.texture_albedo = TEX_POZZA
		d.texture_normal = TEX_POZZA_N
		d.texture_orm = TEX_POZZA_ORM
		# Scuro anche dove è un velo: le pozze dipingono pure il corpo disteso sopra.
		d.modulate = Color(.5, .38, .38)
		d.albedo_mix = .95
		d.cull_mask = 1
		d.upper_fade = .1
		d.lower_fade = .3
		d.distance_fade_enabled = true
		d.distance_fade_begin = 18.0
		d.distance_fade_length = 6.0
		creatura.livello.add_child(d)
		_scia.append(d)
		return d
	_i_scia = (_i_scia + 1) % _scia.size()
	return _scia[_i_scia]


func _gocciolio() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 18
	p.lifetime = .7
	p.direction = Vector3(0, -1, 0)
	p.spread = 25.0
	p.initial_velocity_min = .2
	p.initial_velocity_max = .8
	p.gravity = Vector3(0, -9.8, 0)
	p.scale_amount_min = .6
	p.scale_amount_max = 1.2
	var q := QuadMesh.new()
	q.size = Vector2(.02, .03)
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = Color(.07, .004, .003)
	m.roughness = .12
	m.metallic_specular = .7
	q.material = m
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


func _suona(nome: String, p: Vector3, db := 0.0) -> void:
	if creatura.livello and creatura.livello.get("suoni"):
		creatura.livello.suoni.suona(nome, p, db)


## Pelle con lo shader delle ferite, condivisa tra le creature con lo stesso materiale di partenza.
func _pelle(m: StandardMaterial3D) -> ShaderMaterial:
	if _materiali.has(m):
		return _materiali[m]
	var s := ShaderMaterial.new()
	s.shader = SHADER
	s.set_shader_parameter("albedo_tex", m.albedo_texture)
	s.set_shader_parameter("normal_tex", m.normal_texture)
	s.set_shader_parameter("mr_tex", m.roughness_texture if m.roughness_texture else m.metallic_texture)
	s.set_shader_parameter("rumore", _rumore)
	_materiali[m] = s
	return s


static func _risorse() -> void:
	if _rumore != null:
		return
	var n := FastNoiseLite.new()
	n.seed = 714
	n.frequency = .012
	n.fractal_octaves = 4
	var img := n.get_seamless_image(256, 256)
	img.generate_mipmaps()
	_rumore = ImageTexture.create_from_image(img)
	_mat_carne = StandardMaterial3D.new()
	# Carne viva, bagnata: rosso cupo con le pieghe quasi nere, lucida.
	_mat_carne.albedo_color = Color(.08, .007, .005)
	_mat_carne.albedo_texture = _rumore
	_mat_carne.uv1_triplanar = true
	_mat_carne.uv1_scale = Vector3.ONE * 6.0
	_mat_carne.roughness = .32
	_mat_carne.metallic_specular = .45
	_mat_foro = StandardMaterial3D.new()
	_mat_foro.albedo_color = Color(.04, .002, .002)
	_mat_foro.roughness = .08
	_mat_foro.metallic_specular = .8
	for k in 4:
		_mesh_pezzi.append(_mesh_pezzo(900 + k, 1.0 + k * .25))


## Pezzo di carne: una sfera bitorzoluta (rumore sulle posizioni dei vertici).
static func _mesh_pezzo(seme: int, allungato: float) -> Mesh:
	var sfera := SphereMesh.new()
	sfera.radius = .05
	sfera.height = .1
	sfera.radial_segments = 10
	sfera.rings = 6
	var arrays := sfera.get_mesh_arrays()
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var r := FastNoiseLite.new()
	r.seed = seme
	r.frequency = 26.0
	r.fractal_octaves = 2
	for i in v.size():
		var p := v[i]
		# Bitorzoli, una faccia schiacciata (il taglio) e un lato più lungo: niente palline.
		var k := 1.0 + r.get_noise_3dv(p) * .75
		var y := p.y * k * allungato
		if y < -.012:
			y = lerpf(y, -.012, .7)
		v[i] = Vector3(p.x * k * 1.15, y, p.z * k * .7)
	arrays[Mesh.ARRAY_VERTEX] = v
	var st := SurfaceTool.new()
	st.create_from_arrays(arrays)
	st.generate_normals()
	return st.commit()

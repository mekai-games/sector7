extends Node3D
## Pioggia del DOPO, solo all'aperto: gocce che seguono il giocatore, spruzzi a terra
## (dove cadono davvero, con un raggio verso il basso) e cerchi sull'acqua (nello shader dell'acqua).
## Si ferma quando il giocatore entra nel bunker.

const SHADER_GOCCE := preload("res://Game/Atmosfera/pioggia.gdshader")
const SHADER_SPRUZZI := preload("res://Game/Atmosfera/spruzzi.gdshader")
const DOPO := 1
const SPRUZZI := 160
const RAGGI_PER_FRAME := 3
const RAGGIO_SPRUZZI := 9.0
## Ripari dove non piove: bunker e portico sotto la pedana della terrazza. Gli edifici esplorabili
## si aggiungono da Game/Mappa/edifici/edifici.gd (INTERNI), se c'è.
const RIPARI := [AABB(Vector3(-6.4, 4.5, -139.7), Vector3(12.8, 4.3, 31.8)),
		AABB(Vector3(-4.35, -.5, -104.4), Vector3(8.7, 5.4, 6.6))]
const EDIFICI := "res://Game/Mappa/edifici/edifici.gd"

var livello: Node3D
var gocce: CPUParticles3D
var spruzzi: MultiMesh
var mat_spruzzi: ShaderMaterial
var prossimo := 0
var tempo := 0.0
var attiva := false
var piano_spruzzi: MultiMeshInstance3D
var rng := RandomNumberGenerator.new()
var ripari: Array[AABB] = []


func costruisci(liv: Node3D) -> void:
	livello = liv
	gocce = CPUParticles3D.new()
	gocce.amount = 1700
	gocce.fixed_fps = 30
	gocce.emitting = false
	gocce.lifetime = .75
	gocce.preprocess = .8
	gocce.local_coords = false
	gocce.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	gocce.emission_box_extents = Vector3(13, .6, 13)
	gocce.direction = Vector3(.1, -1, .05)
	gocce.spread = 2.5
	gocce.initial_velocity_min = 13.0
	gocce.initial_velocity_max = 16.0
	gocce.gravity = Vector3(0, -6, 0)
	gocce.particle_flag_align_y = true
	gocce.scale_amount_min = .8
	gocce.scale_amount_max = 1.2
	var quad := QuadMesh.new()
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_GOCCE
	ripari.assign(RIPARI)
	if ResourceLoader.exists(EDIFICI):
		var edifici: GDScript = load(EDIFICI)
		var costanti := edifici.get_script_constant_map()
		if costanti.has("INTERNI"):
			for v in costanti.INTERNI:
				# Un filo più grande: le gocce non devono sfiorare l'interno dai muri.
				ripari.append((v as AABB).grow(.15))
	ripari.resize(mini(ripari.size(), 8))
	var minimi := PackedVector3Array()
	var massimi := PackedVector3Array()
	for v in ripari:
		minimi.append(v.position)
		massimi.append(v.end)
	mat.set_shader_parameter("ripari", ripari.size())
	mat.set_shader_parameter("ripari_min", minimi)
	mat.set_shader_parameter("ripari_max", massimi)
	quad.material = mat
	gocce.mesh = quad
	gocce.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(gocce)
	livello._strato(gocce, DOPO)
	# Spruzzi: una MultiMesh a giro, ogni istanza vive pochi decimi di secondo.
	spruzzi = MultiMesh.new()
	spruzzi.transform_format = MultiMesh.TRANSFORM_3D
	spruzzi.use_custom_data = true
	var piano := PlaneMesh.new()
	piano.size = Vector2(.28, .28)
	mat_spruzzi = ShaderMaterial.new()
	mat_spruzzi.shader = SHADER_SPRUZZI
	piano.material = mat_spruzzi
	spruzzi.mesh = piano
	spruzzi.instance_count = SPRUZZI
	for i in range(SPRUZZI):
		spruzzi.set_instance_transform(i, Transform3D(Basis(), Vector3(0, -1000, 0)))
		spruzzi.set_instance_custom_data(i, Color(-10, 0, 0, 0))
	var mi := MultiMeshInstance3D.new()
	piano_spruzzi = mi
	mi.hide()
	mi.multimesh = spruzzi
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 100, 800))
	add_child(mi)
	livello._strato(mi, DOPO)


func _fuori() -> bool:
	return not livello.nel_bunker


func _process(dt: float) -> void:
	var g: Node3D = livello.giocatore
	if g == null:
		return
	var fuori: bool = _fuori() and (livello.epoca == DOPO or g.lente_rect.visible)
	if fuori != attiva:
		attiva = fuori
		gocce.emitting = fuori
		gocce.visible = fuori
		piano_spruzzi.visible = fuori
	if not attiva:
		return
	tempo += dt
	mat_spruzzi.set_shader_parameter("ora", tempo)
	var pos := g.global_position
	var vel: Vector3 = g.velocity
	# Le gocce nascono sopra e un po' davanti al giocatore che si muove.
	gocce.global_position = pos + Vector3(vel.x, 0, vel.z) * .45 + Vector3(0, 10.5, 0)


func _physics_process(_dt: float) -> void:
	var g: Node3D = livello.giocatore
	if g == null or not attiva or livello.epoca != DOPO:
		return
	var spazio := get_world_3d().direct_space_state
	var pos := g.global_position
	var avanti := -g.global_basis.z
	for i in range(RAGGI_PER_FRAME):
		# Più spruzzi davanti, dove si guarda.
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * RAGGIO_SPRUZZI
		var p := pos + Vector3(cos(a), 0, sin(a)) * r + avanti * RAGGIO_SPRUZZI * .45
		var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 9, 0), p + Vector3(0, -12, 0),
				livello.L_COMUNE | livello.L_EPOCA[DOPO])
		var colpo := spazio.intersect_ray(q)
		if colpo.is_empty():
			continue
		var punto: Vector3 = colpo.position
		var normale: Vector3 = colpo.normal
		if normale.y < .55 or _al_coperto(punto):
			continue
		var asse := Vector3.RIGHT if absf(normale.x) < .9 else Vector3.FORWARD
		var x := asse.cross(normale).normalized()
		var base := Basis(x, normale, x.cross(normale)).rotated(normale, rng.randf() * TAU)
		spruzzi.set_instance_transform(prossimo, Transform3D(base, punto + normale * .015))
		spruzzi.set_instance_custom_data(prossimo, Color(tempo, rng.randf(), 0, 0))
		prossimo = (prossimo + 1) % SPRUZZI


func _al_coperto(p: Vector3) -> bool:
	for v in ripari:
		if v.has_point(p):
			return true
	return false

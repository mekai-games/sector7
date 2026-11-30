extends Node3D
## Effetti delle scene del Lab A-07: polvere e scaglie dal soffitto, scintille, archi elettrici attorno
## al nucleo del Pendolo, onde d'urto luminose, la scia della shard, la luce che corre sulla mano.
## Tutti nel Dopo (strato 4 + comune), senza ombre. I tempi degli effetti "di regia" (onde, archi) sono
## reali, come la regia: il tempo che rallenta frena solo le particelle, che restano a mezz'aria.

const L_DOPO := 4

var _archi: Array[Dictionary] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


# --- Particelle ----------------------------------------------------------------------------------

func _particelle(quante: int, vita: float, mesh: Mesh, proc: ParticleProcessMaterial, p: Vector3,
		una_volta := true) -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.amount = quante
	g.lifetime = vita
	g.one_shot = una_volta
	g.explosiveness = .0 if not una_volta else .85
	g.process_material = proc
	g.draw_pass_1 = mesh
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.layers = L_DOPO
	g.visibility_aabb = AABB(Vector3(-12, -12, -12), Vector3(24, 24, 24))
	g.position = p
	add_child(g)
	g.emitting = true
	if una_volta:
		get_tree().create_timer(vita + 1.0, true, false, true).timeout.connect(g.queue_free)
	return g


func _quad(dim: float, colore: Color, emissione := 0.0, morbido := true) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(dim, dim)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if emissione > 0.0 else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_color = colore
	if emissione > 0.0:
		m.emission_enabled = true
		m.emission = colore
		m.emission_energy_multiplier = emissione
	if morbido:
		m.albedo_texture = _puntino()
	q.material = m
	return q


static var _tex_puntino: GradientTexture2D
static func _puntino() -> GradientTexture2D:
	if _tex_puntino == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		_tex_puntino = GradientTexture2D.new()
		_tex_puntino.gradient = g
		_tex_puntino.fill = GradientTexture2D.FILL_RADIAL
		_tex_puntino.fill_from = Vector2(.5, .5)
		_tex_puntino.fill_to = Vector2(1.0, .5)
		_tex_puntino.width = 64
		_tex_puntino.height = 64
	return _tex_puntino


## Polvere che scende dal soffitto su un'area (x, z) per `durata` secondi, con qualche scaglia.
func polvere(centro: Vector3, area: Vector2, durata: float) -> void:
	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(area.x, .2, area.y)
	proc.direction = Vector3.DOWN
	proc.spread = 12.0
	proc.initial_velocity_min = .2
	proc.initial_velocity_max = 1.2
	proc.gravity = Vector3(0, -1.6, 0)
	proc.damping_min = .4
	proc.damping_max = 1.2
	proc.scale_min = .6
	proc.scale_max = 2.4
	var rampa := Gradient.new()
	rampa.set_color(0, Color(.62, .62, .56, 0))
	rampa.add_point(.15, Color(.62, .62, .56, .35))
	rampa.set_color(1, Color(.62, .62, .56, 0))
	var gt := GradientTexture1D.new()
	gt.gradient = rampa
	proc.color_ramp = gt
	var g := _particelle(220, 3.5, _quad(.35, Color(.7, .7, .64, .5)), proc, centro, false)
	g.explosiveness = 0.0
	var scaglie := ParticleProcessMaterial.new()
	scaglie.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	scaglie.emission_box_extents = Vector3(area.x, .1, area.y)
	scaglie.direction = Vector3.DOWN
	scaglie.initial_velocity_min = .5
	scaglie.initial_velocity_max = 2.0
	scaglie.gravity = Vector3(0, -9.8, 0)
	scaglie.angular_velocity_min = -400
	scaglie.angular_velocity_max = 400
	scaglie.scale_min = .5
	scaglie.scale_max = 1.6
	var bm := BoxMesh.new()
	bm.size = Vector3(.04, .015, .05)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#6e7066")
	mat.roughness = 1.0
	bm.material = mat
	var s := _particelle(90, 2.2, bm, scaglie, centro, false)
	s.explosiveness = 0.0
	get_tree().create_timer(durata, true, false, true).timeout.connect(func() -> void:
		if is_instance_valid(g):
			g.emitting = false
		if is_instance_valid(s):
			s.emitting = false)


## Un fiotto di scintille in `p`, verso `verso`.
func scintille(p: Vector3, verso := Vector3.UP, quante := 60) -> void:
	var proc := ParticleProcessMaterial.new()
	proc.direction = verso
	proc.spread = 55.0
	proc.initial_velocity_min = 2.0
	proc.initial_velocity_max = 6.5
	proc.gravity = Vector3(0, -9.8, 0)
	proc.scale_min = .4
	proc.scale_max = 1.0
	var rampa := Gradient.new()
	rampa.set_color(0, Color(1, .95, .8, 1))
	rampa.add_point(.4, Color(1, .6, .25, 1))
	rampa.set_color(1, Color(.8, .2, .05, 0))
	var gt := GradientTexture1D.new()
	gt.gradient = rampa
	proc.color_ramp = gt
	var linea := QuadMesh.new()
	linea.size = Vector2(.012, .08)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.emission_enabled = true
	m.emission = Color(1, .7, .35)
	m.emission_energy_multiplier = 6.0
	linea.material = m
	proc.particle_flag_align_y = true
	_particelle(quante, .9, linea, proc, p)
	var luce := OmniLight3D.new()
	luce.position = p
	luce.light_color = Color(1, .75, .45)
	luce.light_energy = 4.0
	luce.omni_range = 4.0
	luce.layers = L_DOPO
	luce.light_cull_mask = 1 | L_DOPO
	add_child(luce)
	var t := create_tween().set_ignore_time_scale(true)
	t.tween_property(luce, "light_energy", 0.0, .35)
	t.tween_callback(luce.queue_free)


# --- Archi elettrici --------------------------------------------------------------------------------

## Archi che saltano tra il nucleo e gli anelli: `centro` e `raggio` nel mondo. Restano finché non si
## chiama `ferma_archi()`. `intensita` 0..1 (quanti archi, quanto spessi).
var _nodo_archi: MeshInstance3D
var _luce_archi: OmniLight3D
var _mesh_archi: ImmediateMesh
var _centro_archi := Vector3.ZERO
var _raggio_archi := 1.0
var intensita_archi := 0.0


func archi(centro: Vector3, raggio: float) -> void:
	_centro_archi = centro
	_raggio_archi = raggio
	if _nodo_archi == null:
		_mesh_archi = ImmediateMesh.new()
		_nodo_archi = MeshInstance3D.new()
		_nodo_archi.mesh = _mesh_archi
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.emission_enabled = true
		m.emission = Color(.75, .95, 1.0)
		m.emission_energy_multiplier = 5.0
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_nodo_archi.material_override = m
		_nodo_archi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_nodo_archi.layers = L_DOPO
		add_child(_nodo_archi)
		_luce_archi = OmniLight3D.new()
		_luce_archi.light_color = Color(.7, .9, 1.0)
		_luce_archi.omni_range = 6.0
		_luce_archi.layers = L_DOPO
		_luce_archi.light_cull_mask = 1 | L_DOPO
		add_child(_luce_archi)
	_luce_archi.position = centro


func ferma_archi() -> void:
	intensita_archi = 0.0


func _process(_dt: float) -> void:
	if _mesh_archi == null:
		return
	_mesh_archi.clear_surfaces()
	if intensita_archi <= .01:
		_luce_archi.light_energy = 0.0
		return
	var cam := get_viewport().get_camera_3d()
	var quanti := int(2 + intensita_archi * 9)
	var coppie: Array = []
	for i in quanti:
		if randf() <= .55 + intensita_archi * .4:
			coppie.append([_centro_archi + _a_caso() * _raggio_archi * .18,
					_centro_archi + _a_caso() * _raggio_archi * randf_range(.7, 1.05)])
	var accesi := coppie.size()
	if accesi > 0:
		_mesh_archi.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for c: Array in coppie:
			_arco(c[0], c[1], cam, .006 + intensita_archi * .014)
		_mesh_archi.surface_end()
	_luce_archi.light_energy = accesi * .5 * intensita_archi + randf() * intensita_archi


func _a_caso() -> Vector3:
	return Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized()


## Un fulmine spezzato da `da` ad `a`: un nastro rivolto alla camera, con due rami.
func _arco(da: Vector3, a: Vector3, cam: Camera3D, spessore: float) -> void:
	var punti: Array[Vector3] = [da]
	var passi := 8
	var lungo := da.distance_to(a)
	for k in range(1, passi):
		var p := da.lerp(a, float(k) / passi)
		punti.append(p + _a_caso() * lungo * .08)
	punti.append(a)
	_nastro(punti, cam, spessore)
	if randf() < .6:
		var r: Vector3 = punti[randi_range(2, 5)]
		_nastro([r, r + _a_caso() * lungo * .25, r + _a_caso() * lungo * .4], cam, spessore * .6)


func _nastro(punti: Array, cam: Camera3D, spessore: float) -> void:
	var occhio := cam.global_position if cam else Vector3.ZERO
	for k in punti.size() - 1:
		var p0: Vector3 = punti[k]
		var p1: Vector3 = punti[k + 1]
		var lato := (p1 - p0).cross(occhio - p0).normalized() * spessore
		var c := Color(.85, .97, 1.0, .9)
		_mesh_archi.surface_set_color(c)
		_mesh_archi.surface_add_vertex(p0 - lato)
		_mesh_archi.surface_add_vertex(p0 + lato)
		_mesh_archi.surface_add_vertex(p1 + lato)
		_mesh_archi.surface_add_vertex(p0 - lato)
		_mesh_archi.surface_add_vertex(p1 + lato)
		_mesh_archi.surface_add_vertex(p1 - lato)


# --- Onde e luce -----------------------------------------------------------------------------------

## Una sfera luminosa che si gonfia da `p` fino a `raggio` metri e svanisce, in tempo reale.
func onda(p: Vector3, raggio: float, durata: float, colore: Color) -> void:
	var sfera := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 48
	sm.rings = 24
	sfera.mesh = sm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(colore, .55)
	m.rim_enabled = false
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	sfera.material_override = m
	sfera.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sfera.layers = 1 | L_DOPO
	sfera.position = p
	sfera.scale = Vector3.ONE * .05
	add_child(sfera)
	var luce := OmniLight3D.new()
	luce.position = p
	luce.light_color = colore
	luce.light_energy = 12.0
	luce.omni_range = raggio
	luce.layers = L_DOPO
	luce.light_cull_mask = 1 | L_DOPO
	add_child(luce)
	var t := create_tween().set_ignore_time_scale(true).set_parallel()
	t.tween_property(sfera, "scale", Vector3.ONE * raggio, durata).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(m, "albedo_color:a", 0.0, durata).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_property(luce, "light_energy", 0.0, durata)
	t.chain().tween_callback(func() -> void:
		sfera.queue_free()
		luce.queue_free())


## Una scia di scintille azzurre che segue `nodo` finché esiste.
func scia(nodo: Node3D) -> GPUParticles3D:
	var proc := ParticleProcessMaterial.new()
	proc.direction = Vector3.UP
	proc.spread = 180.0
	proc.initial_velocity_min = .02
	proc.initial_velocity_max = .2
	proc.gravity = Vector3.ZERO
	proc.scale_min = .3
	proc.scale_max = 1.0
	var rampa := Gradient.new()
	rampa.set_color(0, Color(.9, 1, 1, 1))
	rampa.set_color(1, Color(.4, .9, 1, 0))
	var gt := GradientTexture1D.new()
	gt.gradient = rampa
	proc.color_ramp = gt
	var g := GPUParticles3D.new()
	g.amount = 160
	g.lifetime = .7
	g.local_coords = false
	g.process_material = proc
	g.draw_pass_1 = _quad(.05, Color(.7, .95, 1.0), 6.0)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.layers = 1 | L_DOPO
	g.visibility_aabb = AABB(Vector3(-8, -8, -8), Vector3(16, 16, 16))
	nodo.add_child(g)
	g.emitting = true
	return g

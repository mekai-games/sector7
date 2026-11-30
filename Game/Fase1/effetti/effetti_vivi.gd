extends Node3D
## Effetti vivi della torre, con il loro suono. Lavorano solo sul piano del giocatore.
##   scintille   dai cavi che pendono dal soffitto: scarica di faville, lampo arancione, crepitio
##   gocce       dal soffitto fradicio: filo di gocce, pozza sotto, tic nel silenzio
##   calcinacci  quando il giocatore ci passa sotto si stacca intonaco: polvere, sassolini, scossa
##
##   var vivi := EFFETTI_VIVI.new(); add_child(vivi); vivi.costruisci(torre, livello, atmosfera)

const M := preload("res://Game/Fase1/torre/misure.gd")
## Calcinacci: distanza (orizzontale) che li fa cadere e attesa prima che lo stesso punto si riarmi.
const VICINO_CROLLO := 1.6
const RIARMO_CROLLO := 45.0

var torre: Node3D
var livello: Node
var rng := RandomNumberGenerator.new()
var _scintille: Array = []   # [piano, punto, faville, luce, attesa]
var _gocce: Array = []       # [piano, punto a terra, attesa]
var _crolli: Array = []      # [piano, punto, polvere, sassi, attesa]
var _mat_favilla: StandardMaterial3D
var _mat_goccia: StandardMaterial3D
var _mat_polvere: StandardMaterial3D


func costruisci(nuova_torre: Node3D, liv: Node, atmosfera: Node3D) -> void:
	torre = nuova_torre
	livello = liv
	name = "EffettiVivi"
	rng.seed = 9917
	for n in torre.radici:
		var y := M.y(n)
		for punta: Vector3 in torre.dettagli.cavi.get(n, []):
			_aggiungi_scintille(n, punta)
		# Gocce: due punti per corridoio, con la pozza sotto.
		for i in 2:
			var p := Vector3(rng.randf_range(M.X0 + 3.0, M.FINE_CORRIDOIO - 2.0), y, rng.randf_range(-.5, .5))
			_aggiungi_gocce(n, p)
			atmosfera.pozza(n, p, Vector2(rng.randf_range(.6, 1.0), rng.randf_range(.5, .8)), rng.randf() * 180.0)
		# Calcinacci: tre punti per corridoio.
		for i in 3:
			_aggiungi_crollo(n, Vector3(rng.randf_range(M.X0 + 2.0, M.FINE_CORRIDOIO - 1.5), y + M.LIBERA - .05,
					rng.randf_range(-.6, .6)))


func _process(dt: float) -> void:
	var g: Node3D = livello.get("giocatore")
	if g == null or not livello.get("attivo"):
		return
	var piano := M.piano_di(g.global_position.y + .5)
	for s in _scintille:
		if s[0] != piano:
			continue
		s[4] -= dt
		var luce: OmniLight3D = s[3]
		luce.light_energy = maxf(luce.light_energy - dt * 30.0, 0.0)
		if s[4] <= 0.0:
			s[4] = rng.randf_range(2.5, 9.0)
			# A volte una raffica di due o tre scariche ravvicinate.
			if rng.randf() < .35:
				s[4] = rng.randf_range(.12, .3)
			(s[2] as GPUParticles3D).restart()
			luce.light_energy = rng.randf_range(2.5, 4.0)
			_suona("scintilla", s[1], -4.0)
	for gc in _gocce:
		if gc[0] != piano:
			continue
		gc[2] -= dt
		if gc[2] <= 0.0:
			gc[2] = rng.randf_range(.9, 2.4)
			if (gc[1] as Vector3).distance_to(g.global_position) < 9.0:
				_suona("goccia", gc[1], -10.0)
	for cr in _crolli:
		if cr[0] != piano:
			continue
		if cr[4] > 0.0:
			cr[4] -= dt
			continue
		var p: Vector3 = cr[1]
		if Vector2(p.x - g.global_position.x, p.z - g.global_position.z).length() < VICINO_CROLLO:
			cr[4] = RIARMO_CROLLO
			(cr[2] as GPUParticles3D).restart()
			(cr[3] as GPUParticles3D).restart()
			_suona("calcinacci", p, -2.0)
			if g.has_method("scuoti"):
				g.scuoti(.25)


func _suona(nome: String, p: Vector3, db: float) -> void:
	var suoni: Node = livello.get("suoni")
	if suoni:
		suoni.suona(nome, p, db)


# --- Scintille ---------------------------------------------------------------------------------

func _aggiungi_scintille(n: int, punta: Vector3) -> void:
	if _mat_favilla == null:
		_mat_favilla = StandardMaterial3D.new()
		_mat_favilla.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_favilla.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_mat_favilla.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_favilla.vertex_color_use_as_albedo = true
		_mat_favilla.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_mat_favilla.albedo_color = Color(1, .75, .35)
	var f := GPUParticles3D.new()
	f.amount = 32
	f.lifetime = .65
	f.one_shot = true
	f.explosiveness = .9
	f.emitting = false
	f.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, -1, 0)
	pm.spread = 75.0
	pm.initial_velocity_min = 1.2
	pm.initial_velocity_max = 3.6
	pm.gravity = Vector3(0, -9.8, 0)
	pm.damping_min = .5
	pm.damping_max = 1.5
	pm.particle_flag_align_y = true
	var rampa := Gradient.new()
	rampa.set_color(0, Color(1.0, .95, .7, 1))
	rampa.set_color(1, Color(1.0, .25, .05, 0))
	var tex := GradientTexture1D.new()
	tex.gradient = rampa
	pm.color_ramp = tex
	f.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(.012, .07)
	q.material = _mat_favilla
	f.draw_pass_1 = q
	f.visibility_aabb = AABB(Vector3(-2, -3, -2), Vector3(4, 4, 4))
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	torre.radici[n].add_child(f)
	f.global_position = punta
	var luce := OmniLight3D.new()
	luce.light_color = Color("#ffab4a")
	luce.light_energy = 0.0
	luce.omni_range = 2.4
	luce.light_bake_mode = Light3D.BAKE_DISABLED
	luce.light_volumetric_fog_energy = 2.0
	torre.radici[n].add_child(luce)
	luce.global_position = punta + Vector3(0, -.1, 0)
	_scintille.append([n, punta, f, luce, rng.randf_range(1.0, 6.0)])


# --- Gocce ---------------------------------------------------------------------------------------

func _aggiungi_gocce(n: int, a_terra: Vector3) -> void:
	if _mat_goccia == null:
		_mat_goccia = StandardMaterial3D.new()
		_mat_goccia.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_goccia.albedo_color = Color(.75, .82, .85, .45)
		_mat_goccia.roughness = .05
		_mat_goccia.metallic_specular = 1.0
		_mat_goccia.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var f := GPUParticles3D.new()
	f.amount = 4
	f.lifetime = .75
	f.randomness = .6
	f.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.DOWN
	pm.spread = 0.0
	pm.initial_velocity_min = .2
	pm.initial_velocity_max = .4
	pm.gravity = Vector3(0, -9.8, 0)
	pm.particle_flag_align_y = true
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = .04
	f.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(.008, .05)
	q.material = _mat_goccia
	f.draw_pass_1 = q
	f.visibility_aabb = AABB(Vector3(-.5, -M.LIBERA, -.5), Vector3(1, M.LIBERA + .2, 1))
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	torre.radici[n].add_child(f)
	f.global_position = a_terra + Vector3(0, M.LIBERA - .04, 0)
	_gocce.append([n, a_terra, rng.randf_range(0.0, 2.0)])


# --- Calcinacci ----------------------------------------------------------------------------------

func _aggiungi_crollo(n: int, p: Vector3) -> void:
	if _mat_polvere == null:
		_mat_polvere = StandardMaterial3D.new()
		_mat_polvere.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_polvere.vertex_color_use_as_albedo = true
		_mat_polvere.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_mat_polvere.albedo_texture = _sbuffo()
		_mat_polvere.roughness = 1.0
	# Polvere: nuvola che scende piano e si allarga.
	var polvere := GPUParticles3D.new()
	polvere.amount = 26
	polvere.lifetime = 3.0
	polvere.one_shot = true
	polvere.explosiveness = .7
	polvere.emitting = false
	polvere.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(.4, .02, .4)
	pm.direction = Vector3.DOWN
	pm.spread = 40.0
	pm.initial_velocity_min = .3
	pm.initial_velocity_max = .9
	pm.gravity = Vector3(0, -.6, 0)
	pm.damping_min = .3
	pm.damping_max = .6
	pm.scale_min = .5
	pm.scale_max = 1.2
	var crescita := Curve.new()
	crescita.add_point(Vector2(0, .4))
	crescita.add_point(Vector2(1, 1.6))
	var curva := CurveTexture.new()
	curva.curve = crescita
	pm.scale_curve = curva
	var rampa := Gradient.new()
	rampa.set_color(0, Color(.62, .6, .55, .55))
	rampa.set_color(1, Color(.55, .53, .5, 0))
	var tex := GradientTexture1D.new()
	tex.gradient = rampa
	pm.color_ramp = tex
	polvere.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(.5, .5)
	q.material = _mat_polvere
	polvere.draw_pass_1 = q
	polvere.visibility_aabb = AABB(Vector3(-2, -M.LIBERA, -2), Vector3(4, M.LIBERA + .3, 4))
	polvere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	torre.radici[n].add_child(polvere)
	polvere.global_position = p
	# Sassolini d'intonaco: cadono veloci e rimbalzano a terra (collisione col pavimento).
	var sassi := GPUParticles3D.new()
	sassi.amount = 14
	sassi.lifetime = 1.6
	sassi.one_shot = true
	sassi.explosiveness = .6
	sassi.emitting = false
	sassi.local_coords = false
	var ps := ParticleProcessMaterial.new()
	ps.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	ps.emission_box_extents = Vector3(.3, .02, .3)
	ps.direction = Vector3.DOWN
	ps.spread = 20.0
	ps.initial_velocity_min = .2
	ps.initial_velocity_max = .8
	ps.gravity = Vector3(0, -9.8, 0)
	ps.angular_velocity_min = -360.0
	ps.angular_velocity_max = 360.0
	ps.scale_min = .5
	ps.scale_max = 1.3
	ps.collision_mode = ParticleProcessMaterial.COLLISION_RIGID
	ps.collision_bounce = .25
	ps.collision_friction = .8
	sassi.process_material = ps
	var b := BoxMesh.new()
	b.size = Vector3(.035, .02, .03)
	var mb := StandardMaterial3D.new()
	mb.albedo_color = Color("#9a958a")
	mb.roughness = 1.0
	b.material = mb
	sassi.draw_pass_1 = b
	sassi.visibility_aabb = polvere.visibility_aabb
	torre.radici[n].add_child(sassi)
	sassi.global_position = p
	# Il pavimento sotto ferma i sassolini.
	var pavimento := GPUParticlesCollisionBox3D.new()
	pavimento.size = Vector3(3, .2, 3)
	torre.radici[n].add_child(pavimento)
	pavimento.global_position = Vector3(p.x, p.y - M.LIBERA - .1 + .05, p.z)
	_crolli.append([n, p, polvere, sassi, 0.0])


## Sbuffo morbido per la polvere (texture generata una volta).
func _sbuffo() -> Texture2D:
	var lato := 64
	var img := Image.create(lato, lato, false, Image.FORMAT_RGBA8)
	for y in lato:
		for x in lato:
			var r := Vector2(x - lato * .5 + .5, y - lato * .5 + .5).length() / (lato * .5)
			var a := clampf(1.0 - r, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a * (.7 + .3 * sin(x * .7) * cos(y * .5))))
	return ImageTexture.create_from_image(img)

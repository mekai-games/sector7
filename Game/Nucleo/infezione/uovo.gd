extends StaticBody3D
## Uovo dell'infezione: una sacca alta mezzo metro su una base di carne, con dentro l'embrione di una
## Nidiata (i piccoli della specie). Respira, ogni tanto trema (più spesso se il giocatore è vicino) e
## scricchiola. Un colpo lo rompe: la parte alta si squarcia, schizza liquido, l'embrione cade fuori,
## si contorce e resta. Rotto resta rotto se si muore e si riparte da un checkpoint; ricaricando la
## partita dal titolo torna intero.
## Lo crea Game/Nucleo/infezione/infezione.gd (`uovo`): collisione sullo strato dell'epoca.

signal rotto(uovo: Node3D)

const SHADER := preload("res://Game/Nucleo/infezione/uovo.gdshader")
const EMBRIONE := preload("res://Catalogo/Creatura/creatura_nidiata.glb")
const VICINO := 5.0

var liv: Node
var altezza := .55
var vita := 20.0
var e_rotto := false
var guscio: MeshInstance3D
var _agitazione := 0.0
var _prossimo := 0.0
var _durata := 0.0
var _rng := RandomNumberGenerator.new()
var _fase := 0.0


static func materiale(cartella: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("colore", load(cartella + "membrana.png"))
	m.set_shader_parameter("normale", load(cartella + "membrana_n.png"))
	m.set_shader_parameter("orm", load(cartella + "membrana_orm.png"))
	return m


func prepara(livello: Node, mat: ShaderMaterial, alto: float, seme: int) -> void:
	liv = livello
	altezza = alto
	_rng.seed = seme
	_fase = _rng.randf() * TAU
	guscio = MeshInstance3D.new()
	guscio.name = "Guscio"
	var s := SphereMesh.new()
	s.radius = .5
	s.height = 1.0
	s.radial_segments = 28
	s.rings = 18
	guscio.mesh = s
	guscio.material_override = mat
	var larghezza := altezza * _rng.randf_range(.66, .78)
	guscio.scale = Vector3(larghezza, altezza, larghezza * _rng.randf_range(.9, 1.1))
	guscio.position.y = altezza * .5 - .03
	guscio.rotation = Vector3(_rng.randf_range(-.12, .12), _rng.randf() * TAU, _rng.randf_range(-.12, .12))
	guscio.set_instance_shader_parameter("fase", _fase)
	add_child(guscio)
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = larghezza * .45
	capsula.height = altezza
	forma.shape = capsula
	forma.position.y = altezza * .5
	add_child(forma)
	_prossimo = _rng.randf_range(1.0, 6.0)


func _process(dt: float) -> void:
	if e_rotto or not is_visible_in_tree():
		return
	# Nei livelli a due epoche le uova sono del Dopo: nel Prima tacciono.
	if liv and liv.get("epoca") != null and liv.get("DOPO") != null and liv.epoca != liv.DOPO:
		return
	var vicino := false
	var g: Node3D = liv.get("giocatore") if liv else null
	if g:
		vicino = global_position.distance_to(g.global_position) < VICINO
	if _durata > 0.0:
		_durata -= dt
		_agitazione = move_toward(_agitazione, 1.0, dt * 6.0)
	else:
		_agitazione = move_toward(_agitazione, 0.0, dt * 2.0)
		_prossimo -= dt
		if _prossimo <= 0.0:
			# Trema: più spesso e più a lungo con il giocatore vicino.
			_durata = _rng.randf_range(.5, 1.3) * (1.4 if vicino else 1.0)
			_prossimo = _rng.randf_range(1.5, 4.0) if vicino else _rng.randf_range(5.0, 12.0)
			if liv and liv.get("suoni") and (vicino or _rng.randf() < .3):
				liv.suoni.suona("mostro_scricchiolio", global_position + Vector3(0, altezza * .5, 0), -6.0 if vicino else -12.0)
	guscio.set_instance_shader_parameter("agitazione", _agitazione)


## Dal proiettile del giocatore (giocatore._colpo).
func colpito(danno: float, punto: Vector3, normale: Vector3, dir: Vector3) -> void:
	if e_rotto:
		return
	vita -= danno
	if vita > 0.0:
		_durata = 1.2
		return
	rompi(punto, dir)


func rompi(punto := Vector3.INF, dir := Vector3.ZERO) -> void:
	if e_rotto:
		return
	e_rotto = true
	_agitazione = 0.0
	guscio.set_instance_shader_parameter("agitazione", 0.0)
	guscio.set_instance_shader_parameter("aperto", 1.0)
	# Non ferma più i colpi né il passo in alto: resta solo la base squarciata.
	for f in get_children():
		if f is CollisionShape3D:
			var capsula := (f as CollisionShape3D).shape as CapsuleShape3D
			capsula.height = maxf(altezza * .45, capsula.radius * 2.0 + .01)
			(f as CollisionShape3D).position.y = capsula.height * .5
	var centro := global_position + Vector3(0, altezza * .55, 0)
	if punto == Vector3.INF:
		punto = centro
	if liv and liv.get("suoni"):
		liv.suoni.suona("carne_strappo", centro, 2.0)
		liv.suoni.suona("carne_caduta", global_position, 0.0)
	_schizzi(centro, dir)
	_pozza()
	_embrione(dir)
	rotto.emit(self)


## Liquido e brandelli di membrana che volano fuori dall'alto.
func _schizzi(centro: Vector3, dir: Vector3) -> void:
	var p := GPUParticles3D.new()
	p.amount = 48
	p.lifetime = 1.1
	p.one_shot = true
	p.explosiveness = .92
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(dir.x * .5, 1.0, dir.z * .5).normalized() if dir != Vector3.ZERO else Vector3.UP
	pm.spread = 55.0
	pm.initial_velocity_min = 1.2
	pm.initial_velocity_max = 3.4
	pm.gravity = Vector3(0, -12.0, 0)
	pm.scale_min = .5
	pm.scale_max = 1.6
	p.process_material = pm
	var goccia := SphereMesh.new()
	goccia.radius = .018
	goccia.height = .036
	goccia.radial_segments = 6
	goccia.rings = 3
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(.11, .075, .03)
	m.roughness = .08
	m.metallic_specular = .7
	goccia.material = m
	p.draw_pass_1 = goccia
	p.layers = guscio.layers
	add_child(p)
	p.global_position = centro
	p.emitting = true
	get_tree().create_timer(2.5, false).timeout.connect(p.queue_free)


## Pozza di liquido sotto l'uovo: bruna e lucida.
func _pozza() -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * altezza * _rng.randf_range(1.8, 2.4)
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://Game/Fase1/texture/sangue.png")
	m.albedo_color = Color(.55, .42, .2)
	m.normal_enabled = true
	m.normal_texture = load("res://Game/Fase1/texture/sangue_n.png")
	m.roughness = .05
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = .3
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = guscio.layers
	add_child(mi)
	mi.rotation = Vector3(-PI * .5, _rng.randf() * TAU, 0)
	mi.position.y = .012
	mi.scale = Vector3(.2, .2, .2)
	create_tween().tween_property(mi, "scale", Vector3.ONE, .9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## L'embrione: una Nidiata piccola, raggomitolata, che scivola fuori, si contorce e resta.
func _embrione(dir: Vector3) -> void:
	var e: Node3D = EMBRIONE.instantiate()
	add_child(e)
	var verso := Vector3(dir.x, 0, dir.z)
	if verso.length() < .1:
		verso = Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1))
	verso = verso.normalized()
	e.scale = Vector3.ONE * altezza * .42
	e.position = Vector3(0, altezza * .35, 0)
	e.rotation = Vector3(0, atan2(verso.x, verso.z), deg_to_rad(_rng.randf_range(70, 100)) * (1 if _rng.randf() < .5 else -1))
	for n in e.find_children("*", "VisualInstance3D", true, false):
		(n as VisualInstance3D).layers = guscio.layers
	var tw := e.create_tween()
	tw.tween_property(e, "position", verso * altezza * .55 + Vector3(0, .05, 0), .35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var anim: AnimationPlayer = e.find_child("AnimationPlayer", true, false)
	if anim and anim.has_animation(&"Bite"):
		anim.play(&"Bite", .1, .6)
		# Gli ultimi scatti, poi fermo.
		anim.create_tween().tween_callback(anim.set.bind("speed_scale", 0.0)).set_delay(2.2)

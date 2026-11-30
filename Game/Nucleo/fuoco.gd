extends Node3D
## Il fuoco della molotov (lanciabili.gd): una pozza di alcol che brucia per DURATA secondi dove la
## bottiglia si spacca. Fiamme, fumo scuro, luce arancio che trema, crepitio, il segno bruciato a terra.
## Le creature dentro bruciano (danno a colpi, barcollano, urlano) e scappano; anche il giocatore si
## scotta. Fa rumore: le altre creature sentono.

const DURATA := 7.0
const RAGGIO := 2.1
## Danno ogni COLPO secondi a chi sta dentro.
const COLPO := .25
const DANNO_CREATURA := 9.0
const DANNO_GIOCATORE := 4.0
const SUONO := preload("res://Game/Audio/Ambienti/fuoco.wav")

var livello: Node
var _t := 0.0
var _prossimo := 0.0
var _luce: OmniLight3D
var _fiamme: GPUParticles3D
var _fumo: GPUParticles3D
var _audio: AudioStreamPlayer3D
var _toccate := {}


static func accendi(liv: Node, dove: Vector3) -> Node3D:
	var f: Node3D = load("res://Game/Nucleo/fuoco.gd").new()
	f.livello = liv
	liv.add_child(f)
	f.global_position = dove
	return f


func _ready() -> void:
	name = "Fuoco"
	_luce = OmniLight3D.new()
	_luce.light_color = Color("#ff8a3a")
	_luce.omni_range = 7.5
	_luce.light_energy = 3.0
	_luce.shadow_enabled = true
	_luce.position = Vector3(0, .8, 0)
	add_child(_luce)
	_fiamme = _particelle(140, .75, Color(1.0, .3, .04, .4), Vector2(.5, .9), 1.5, false)
	add_child(_fiamme)
	# Lingue più alte al centro della pozza.
	var cuore := _particelle(50, .9, Color(1.0, .38, .06, .45), Vector2(.7, 1.2), 2.2, false)
	(cuore.process_material as ParticleProcessMaterial).emission_box_extents = Vector3(RAGGIO * .3, .02, RAGGIO * .3)
	add_child(cuore)
	_fumo = _particelle(40, 3.0, Color(.05, .045, .04, .5), Vector2(.8, 1.3), .9, true)
	_fumo.position.y = .9
	add_child(_fumo)
	_audio = AudioStreamPlayer3D.new()
	var s: AudioStreamWAV = SUONO.duplicate()
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(s.get_length() * s.mix_rate)
	_audio.stream = s
	_audio.unit_size = 6.0
	_audio.bus = "Effetti"
	add_child(_audio)
	_audio.play()
	_segno()
	if livello.has_method("rumore"):
		livello.rumore(global_position, 20.0)


func _particelle(quante: int, vita: float, colore: Color, misura: Vector2, sale: float, fumo: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = quante
	p.lifetime = vita
	p.randomness = .6
	var m := ParticleProcessMaterial.new()
	# Da terra: la pozza di alcol è piatta, le fiamme salgono da lì.
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(RAGGIO * .7, .02, RAGGIO * .7)
	m.direction = Vector3.UP
	m.spread = 12.0 if not fumo else 25.0
	m.initial_velocity_min = sale * .5
	m.initial_velocity_max = sale
	m.gravity = Vector3(0, .6 if not fumo else .25, 0)
	m.scale_min = misura.x
	m.scale_max = misura.y
	var curva := Curve.new()
	if fumo:
		curva.add_point(Vector2(0, .4))
		curva.add_point(Vector2(1, 1.6))
	else:
		curva.add_point(Vector2(0, 1.0))
		curva.add_point(Vector2(1, .15))
	var ct := CurveTexture.new()
	ct.curve = curva
	m.scale_curve = ct
	var g := Gradient.new()
	if fumo:
		g.set_color(0, Color(colore, 0))
		g.add_point(.2, colore)
		g.set_color(g.get_point_count() - 1, Color(colore, 0))
	else:
		g.set_color(0, Color(1, .7, .25, .0))
		g.add_point(.12, Color(1, .55, .14, colore.a))
		g.add_point(.5, colore)
		g.set_color(g.get_point_count() - 1, Color(.35, .05, .01, 0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	p.process_material = m
	var q := QuadMesh.new()
	# Le fiamme sono lingue (più alte che larghe), il fumo sbuffi tondi.
	q.size = Vector2(.22, .42) if not fumo else Vector2.ONE
	var mat := StandardMaterial3D.new()
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _sbuffo()
	if not fumo:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	q.material = mat
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 8, 8))
	return p


## Macchia morbida e tonda per fiamme e fumo.
func _sbuffo() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(.5, .5)
	t.fill_to = Vector2(1.0, .5)
	t.width = 64
	t.height = 64
	return t


## Il segno nero a terra (resta dopo il fuoco).
func _segno() -> void:
	var d := Decal.new()
	d.size = Vector3(RAGGIO * 2.4, 1.2, RAGGIO * 2.4)
	var g := Gradient.new()
	g.set_color(0, Color(.02, .015, .012, .9))
	g.set_color(1, Color(.02, .015, .012, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(.5, .5)
	t.fill_to = Vector2(1.0, .5)
	t.width = 128
	t.height = 128
	d.texture_albedo = t
	d.position = Vector3(0, .1, 0)
	add_child(d)
	d.reparent(livello)


func _process(dt: float) -> void:
	_t += dt
	var resta := clampf((DURATA - _t) / 1.5, 0.0, 1.0)
	_luce.light_energy = (2.6 + sin(_t * 23.0) * .5 + sin(_t * 37.0) * .35) * resta
	_audio.volume_db = linear_to_db(maxf(resta, .001))
	if _t > DURATA - 1.0:
		_fiamme.emitting = false
	if _t > DURATA + 3.5:
		queue_free()
		return
	if _t > DURATA:
		return
	_prossimo -= dt
	if _prossimo > 0.0:
		return
	_prossimo = COLPO
	_brucia()


func _brucia() -> void:
	var c := global_position
	for m in get_tree().get_nodes_in_group("creature"):
		if not is_instance_valid(m) or not m.visible or m.process_mode == Node.PROCESS_MODE_DISABLED:
			continue
		if m.has_method("e_viva") and not m.e_viva():
			continue
		var p: Vector3 = (m as Node3D).global_position
		if absf(p.y - c.y) > 1.6 or Vector2(p.x - c.x, p.z - c.z).length() > RAGGIO + .3:
			continue
		var via := Vector3(p.x - c.x, 0, p.z - c.z).normalized()
		if m.has_method("colpito"):
			m.colpito(DANNO_CREATURA, p + Vector3(0, 1.0, 0), Vector3.UP, via)
		# La prima volta barcolla e urla; poi brucia finché resta dentro.
		if not _toccate.has(m) and m.has_method("stordisci"):
			_toccate[m] = true
			m.stordisci(via, 1.0, 0.0)
			var s: Node = livello.get("suoni")
			if s:
				s.suona("mostro_urlo", p + Vector3(0, 1.2, 0), 4.0)
	var g: Node3D = livello.get("giocatore")
	if g and livello.get("vita") and not livello.vita.e_morto:
		var pg := g.global_position
		if absf(pg.y - c.y) < 1.4 and Vector2(pg.x - c.x, pg.z - c.z).length() < RAGGIO * .85:
			livello.vita.ferisci(DANNO_GIOCATORE, c)

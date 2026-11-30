extends Node3D
## Effetti dei colpi riusati a rotazione (nessuna allocazione durante il gioco):
##   impatto(p, normale)   schegge e polvere su muri e pavimenti, con un foro che resta per un po'
##   sangue(p, normale)    spruzzo scuro sulla creatura e macchia a terra

const QUANTI := 6
const FORI := 24

var _schegge: Array[CPUParticles3D] = []
var _sangue: Array[CPUParticles3D] = []
var _fori: Array[MeshInstance3D] = []
var _i_schegge := 0
var _i_sangue := 0
var _i_fori := 0


func _ready() -> void:
	for i in QUANTI:
		_schegge.append(_crea(Color(.62, .6, .55, .9), .025, 14, 3.2, 9.8))
		_sangue.append(_crea_sangue())
	var quad := QuadMesh.new()
	quad.size = Vector2(.07, .07)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = _texture_foro()
	m.albedo_color = Color(1, 1, 1, .85)
	m.roughness = 1.0
	quad.material = m
	for i in FORI:
		var f := MeshInstance3D.new()
		f.mesh = quad
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.visible = false
		add_child(f)
		_fori.append(f)


func _crea(colore: Color, lato: float, quanti: int, velocita: float, gravita: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = .95
	p.amount = quanti
	p.lifetime = .55
	p.direction = Vector3(0, 0, 1)
	p.spread = 38.0
	p.initial_velocity_min = velocita * .4
	p.initial_velocity_max = velocita
	p.gravity = Vector3(0, -gravita, 0)
	p.scale_amount_min = .5
	p.scale_amount_max = 1.2
	var q := QuadMesh.new()
	q.size = Vector2(lato, lato)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = colore
	q.material = m
	p.mesh = q
	add_child(p)
	return p


## Spruzzo di sangue: tante gocce tonde di misure diverse, quasi nere e lucide (la torcia le fa brillare).
func _crea_sangue() -> CPUParticles3D:
	var p := _crea(Color(.06, .004, .003, 1.0), .04, 28, 3.4, 9.8)
	p.lifetime = .75
	p.spread = 44.0
	p.scale_amount_min = .3
	p.scale_amount_max = 1.6
	var goccia := SphereMesh.new()
	goccia.radius = .011
	goccia.height = .022
	goccia.radial_segments = 6
	goccia.rings = 3
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(.05, .003, .002)
	m.roughness = .14
	m.metallic_specular = .75
	goccia.material = m
	p.mesh = goccia
	return p


func _texture_foro() -> Texture2D:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var d := Vector2(x - 15.5, y - 15.5).length() / 16.0
			var a := clampf(1.0 - smoothstep(.15, 1.0, d), 0.0, 1.0)
			var nucleo := 1.0 - smoothstep(.0, .3, d)
			img.set_pixel(x, y, Color(.05 * (1.0 - nucleo), .045, .04, a * (.55 + .45 * nucleo)))
	return ImageTexture.create_from_image(img)


func _orienta(nodo: Node3D, p: Vector3, normale: Vector3) -> void:
	var n := normale.normalized() if normale.length() > .01 else Vector3.UP
	var su := Vector3.FORWARD if absf(n.y) > .95 else Vector3.UP
	nodo.global_transform = Transform3D(Basis.looking_at(-n, su), p + n * .01)


## Ripartenza dal checkpoint: via fori, schegge e spruzzi rimasti.
func pulisci_checkpoint() -> void:
	for f in _fori:
		f.visible = false
	for p in _schegge + _sangue:
		p.emitting = false
		p.restart()
		p.emitting = false


func impatto(p: Vector3, normale: Vector3) -> void:
	var s := _schegge[_i_schegge]
	_i_schegge = (_i_schegge + 1) % QUANTI
	_orienta(s, p, normale)
	s.restart()
	var f := _fori[_i_fori]
	_i_fori = (_i_fori + 1) % FORI
	_orienta(f, p, normale)
	f.rotate_object_local(Vector3.BACK, randf() * TAU)
	f.visible = true


func sangue(p: Vector3, normale: Vector3) -> void:
	var s := _sangue[_i_sangue]
	_i_sangue = (_i_sangue + 1) % QUANTI
	_orienta(s, p, normale)
	s.restart()

extends RefCounted
## Il deposito racconta, come la torre (Fase 1): nel Dopo muffa, aloni d'umido e colature dove il tetto è
## crollato, sangue dove le creature si nutrono, scritte di chi è passato prima, corpi dei lavoratori del
## turno, pioggia che entra dai crolli. Nel Prima poche tracce di lavoro: macchie d'olio, gomme dei
## carrelli. Le texture sono quelle della torre (Game/Fase1/texture); i corpi li posa cadaveri.gd.
##   VISSUTO.new(livello).costruisci()

const TEX := "res://Game/Fase1/texture/%s.png"
const CADAVERI := preload("res://Game/Fase1/effetti/cadaveri.gd")
const STRISCIA := preload("res://Game/Atmosfera/pioggia.gdshader")
const PRIMA := 0
const DOPO := 1

var L: Node3D
var _texture := {}
var rng := RandomNumberGenerator.new()


func _init(livello: Node3D) -> void:
	L = livello
	rng.seed = 2265


func costruisci() -> void:
	_crolli()
	_muri()
	_sangue()
	_scritte()
	_tracce_prima()
	_corpi()


func _tex(nome: String) -> Texture2D:
	if not _texture.has(nome):
		_texture[nome] = load(TEX % nome)
	return _texture[nome]


## Decalcomania di un'epoca: `centro` sulla superficie, `normale` uscente, `lato` x `alto` metri.
## Dipinge le superfici comuni e quelle della sua epoca; si vede solo in quell'epoca.
func decal(ep: int, tipo: String, centro: Vector3, normale: Vector3, lato: float, alto := -1.0, giro := 0.0,
		forza := 1.0) -> Decal:
	var d := Decal.new()
	d.texture_albedo = _tex(tipo)
	if tipo in ["sangue", "sangue_schizzo", "sangue_scia", "impronta"]:
		# Sangue: rilievo dello spessore e lucido del bagnato (Game/Fase1/strumenti/genera_sangue.py).
		d.texture_normal = _tex(tipo + "_n")
		d.texture_orm = _tex(tipo + "_orm")
	if tipo == "crepa":
		d.texture_normal = _tex("crepa_n")
		forza *= .5
		d.modulate = Color(.55, .52, .48)
	d.size = Vector3(lato, .3, alto if alto > 0.0 else lato)
	d.albedo_mix = forza
	d.modulate = Color(d.modulate, forza)
	d.normal_fade = .35
	d.upper_fade = .2
	d.lower_fade = .2
	d.distance_fade_enabled = true
	d.distance_fade_begin = 22.0
	d.distance_fade_length = 6.0
	d.cull_mask = L.L_COMUNE | L.L_EPOCA[ep]
	d.layers = L.L_EPOCA[ep]
	L.add_child(d)
	var y := normale.normalized()
	var su := Vector3.UP if absf(y.y) < .9 else Vector3.FORWARD
	var x := su.cross(y).normalized()
	var z := x.cross(y).normalized()
	d.global_transform = Transform3D(Basis(x, y, z).rotated(y, deg_to_rad(giro)), L.to_global(centro))
	return d


func _pavimento(ep: int, tipo: String, p: Vector3, lato: float, forza := 1.0, alto := -1.0) -> void:
	decal(ep, tipo, Vector3(p.x, .02, p.z), Vector3.UP, lato, alto, rng.randf() * 360.0, forza)


# --- Dopo -------------------------------------------------------------------------------------

## Sotto i tre crolli del tetto: pioggia che cade dentro, pavimento bagnato, muschio e umido.
func _crolli() -> void:
	for c: Array in L.a.CROLLI:
		var centro := Vector3(9.1 + c[0] * (c[1] + .5) * 5.5, 0, c[2])
		_pioggia(centro + Vector3(0, 5.0, 0), Vector3(4.4, 9.5, 7.0))
		_pavimento(DOPO, "umido", centro, 6.5, .9, 8.5)
		for i in 5:
			_pavimento(DOPO, "muschio" if i % 2 == 0 else "sporco",
					centro + Vector3(rng.randf_range(-2.5, 2.5), 0, rng.randf_range(-3.5, 3.5)), rng.randf_range(1.2, 2.4), .85)
		# Una pozza vera che riflette i fasci.
		var acqua := MeshInstance3D.new()
		var piano := PlaneMesh.new()
		piano.size = Vector2(3.2, 4.6)
		acqua.mesh = piano
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(.05, .06, .055, .55)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = .04
		m.metallic = .1
		acqua.material_override = m
		acqua.position = centro + Vector3(rng.randf_range(-.6, .6), .012, rng.randf_range(-.8, .8))
		acqua.rotation.y = rng.randf() * TAU
		acqua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		acqua.layers = L.L_EPOCA[DOPO]
		L.add_child(acqua)


func _pioggia(centro: Vector3, misure: Vector3) -> void:
	var quad := QuadMesh.new()
	var m := ShaderMaterial.new()
	m.shader = STRISCIA
	m.set_shader_parameter("colore", Color(.8, .86, .88, .22))
	m.set_shader_parameter("lunghezza", .3)
	m.set_shader_parameter("larghezza", .004)
	quad.material = m
	var proc := ParticleProcessMaterial.new()
	proc.particle_flag_align_y = true
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = misure * .5
	proc.direction = Vector3(.04, -1, .02)
	proc.spread = 2.0
	proc.initial_velocity_min = 9.0
	proc.initial_velocity_max = 11.5
	proc.gravity = Vector3.ZERO
	var p := GPUParticles3D.new()
	p.process_material = proc
	p.draw_pass_1 = quad
	p.amount = 380
	p.lifetime = .9
	p.preprocess = 1.0
	p.position = centro
	p.visibility_aabb = AABB(-misure * .6, misure * 1.2)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.layers = L.L_EPOCA[DOPO]
	L.add_child(p)


## Muri del Dopo: muffa e umido dal basso, colature sotto le gronde, fuliggine, crepe.
func _muri() -> void:
	# Pareti perimetrali (facce interne) e la parete lunga tra sala e baie.
	var tratti := [
		[Vector3(-18.1, 0, 0), Vector3(1, 0, 0), Vector2(-46.0, 10.0)],
		[Vector3(36.27, 0, 0), Vector3(-1, 0, 0), Vector2(-36.0, 10.0)],
		[Vector3(0, 0, -6.47), Vector3(0, 0, 1), Vector2(-17.0, 16.0)],
		[Vector3(0, 0, -24.71), Vector3(0, 0, 1), Vector2(2.4, 17.8)],
		[Vector3(-12.02, 0, 0), Vector3(1, 0, 0), Vector2(-49.0, -26.0)],
	]
	for tratto: Array in tratti:
		var base: Vector3 = tratto[0]
		var normale: Vector3 = tratto[1]
		var da: float = tratto[2].x
		var a: float = tratto[2].y
		var s := da
		while s < a:
			var p := base
			if absf(normale.x) > .5:
				p.z = s
			else:
				p.x = s
			var tipo: String = ["muffa", "umido", "colatura", "fuliggine", "crepa", "umido"][rng.randi() % 6]
			var alto := rng.randf_range(1.2, 2.6)
			var y := alto * .5 if tipo in ["muffa", "umido"] else rng.randf_range(1.2, 2.8)
			if tipo == "colatura":
				y = rng.randf_range(2.0, 3.2)
			decal(DOPO, tipo, p + Vector3(0, y, 0), normale, rng.randf_range(1.4, 3.0), alto, 0.0, rng.randf_range(.65, .95))
			s += rng.randf_range(2.2, 4.8)


## Dove le creature si nutrono e si annidano.
func _sangue() -> void:
	# Stoccaggio E: la prima creatura, china su un corpo tra le scaffalature.
	_pavimento(DOPO, "sangue", Vector3(32.3, 0, -12.2), 2.6, .95)
	for i in 6:
		_pavimento(DOPO, "sangue_schizzo", Vector3(32.3, 0, -12.2) + Vector3(rng.randf_range(-2, 2), 0, rng.randf_range(-2, 2)), rng.randf_range(.5, 1.1), .8)
	_scia(Vector3(32.3, 0, -12.2), Vector3(26.5, 0, -16.5))
	# La baia: la scia di chi è stato trascinato verso le banchine.
	_scia(Vector3(5.6, 0, -11.6), Vector3(9.4, 0, -21.6))
	_pavimento(DOPO, "sangue", Vector3(9.4, 0, -21.9), 1.8, .85)
	# Il nido nel Bonded Store: pavimento coperto.
	for i in 9:
		_pavimento(DOPO, "sangue" if i % 3 == 0 else "sangue_schizzo",
				Vector3(rng.randf_range(27.0, 34.0), 0, rng.randf_range(-48.8, -42.5)), rng.randf_range(1.0, 2.4), .9)
	_scia(Vector3(30.5, 0, -45.0), Vector3(21.5, 0, -45.6))
	# Il guardiano dell'Archivio D2.
	_pavimento(DOPO, "sangue", Vector3(-14.6, 0, -46.8), 1.6, .8)
	# Mani insanguinate su muri e porte: qualcuno ha cercato di uscire.
	decal(DOPO, "impronta", Vector3(-12.0, 1.35, -43.4), Vector3(1, 0, 0), .45, .45, 10.0, .9)
	decal(DOPO, "impronta", Vector3(-12.0, 1.1, -43.0), Vector3(1, 0, 0), .42, .42, -15.0, .85)
	decal(DOPO, "impronta", Vector3(18.29, 1.25, -45.4), Vector3(1, 0, 0), .42, .42, 5.0, .9)


func _scia(da: Vector3, a: Vector3, passo := 1.25) -> void:
	var n := int(da.distance_to(a) / passo)
	var dir := (a - da).normalized()
	for i in n + 1:
		var p := da.lerp(a, float(i) / maxf(n, 1)) + Vector3(rng.randf_range(-.15, .15), 0, rng.randf_range(-.15, .15))
		decal(DOPO, "sangue_scia", Vector3(p.x, .02, p.z), Vector3.UP, .7, 1.3, rad_to_deg(atan2(dir.x, dir.z)) + rng.randf_range(-12, 12), .85)


## Scritte di chi è passato prima (i tentativi), come nella torre.
func _scritte() -> void:
	decal(DOPO, "scritta_sentono", Vector3(36.27, 1.75, -18.6), Vector3(-1, 0, 0), 2.2, 2.2, 0.0, .95)
	decal(DOPO, "scritta_aiuto", Vector3(-12.02, 1.8, -38.6), Vector3(1, 0, 0), 2.0, 2.0, 0.0, .95)
	decal(DOPO, "scritta_conta", Vector3(-18.1, 1.6, -30.5), Vector3(1, 0, 0), 1.7, 1.7, 0.0, .9)


# --- Prima ------------------------------------------------------------------------------------

## Il capannone in servizio: olio sotto i carrelli, segni di gomme nelle corsie.
func _tracce_prima() -> void:
	for p: Vector3 in [Vector3(-13.4, 0, -.65), Vector3(25.15, 0, -33.0), Vector3(5.6, 0, -18.0),
			Vector3(0.0, 0, -36.0), Vector3(12.5, 0, -16.1), Vector3(2.0, 0, 6.0)]:
		_pavimento(PRIMA, "sporco", p, rng.randf_range(1.3, 2.2), .55)
	for p: Vector3 in [Vector3(-8.0, 0, 3.0), Vector3(8.0, 0, -2.0), Vector3(20.0, 0, -20.0), Vector3(1.5, 0, -42.0)]:
		_pavimento(DOPO, "sporco", p, rng.randf_range(2.0, 3.0), .8)


## I corpi del turno di quella mattina, nel Dopo (anni dopo, nessuno li ha portati via).
func _corpi() -> void:
	var cadaveri := CADAVERI.new(null, null)
	cadaveri.rng.seed = 7065
	var decalca := func(tipo: String, centro: Vector3, normale: Vector3, lato: float, alto: float, giro: float, forza: float) -> void:
		decal(DOPO, tipo, L.to_local(centro), normale, lato, alto, giro, forza)
	for c: Array in [
		# Stoccaggio E: sotto la creatura che si nutre.
		["Male_Adult_17", Vector3(32.45, 0, -12.15), Vector3(-1, 0, .4), "prono"],
		# Il nido nel Bonded Store.
		["Male_Adult_04", Vector3(31.2, 0, -44.9), Vector3(.3, 0, 1), "supino"],
		["Female_Adult_13", Vector3(28.6, 0, -48.3), Vector3(1, 0, -.2), "fianco"],
		# Spedizioni: un caricatore della baia D, a metà strada verso l'uscita.
		["Male_Adult_03", Vector3(5.8, 0, -40.6), Vector3(-.5, 0, -1), "prono"],
		# Archivio D2, in fondo, dove fa la guardia la creatura.
		["Female_Adult_06", Vector3(-15.9, 0, -42.9), Vector3(1, 0, .3), "supino"],
	]:
		var corpo: Node3D = cadaveri.corpo_in(L, 0.0, c[0], c[1], c[2], c[3], {}, decalca)
		L._strato(corpo, DOPO)

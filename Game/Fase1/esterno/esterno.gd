extends "res://Game/Atmosfera/citta.gd"
## Fuori dalla torre: la città del DOPO vista da 110 m.
##   - Skyline in MultiMesh (mesh LOD2 del kit, riuso di Game/Atmosfera/citta.gd) con cime spezzate,
##     torri inclinate e due crolli vistosi davanti alle finestre principali.
##   - Banco di nebbia sotto i 55 m che inghiotte le basi; mare di nuvole animato.
##   - Pioggia: cortine lontane (shader) e gocce vicine (particelle GPU) solo fuori dalle facciate.
##   - Lampi con tuono ritardato.
## Nessuna collisione: è tutto scenografia.

const M := preload("res://Game/Fase1/torre/misure.gd")
const SKYLINE_TORRE := preload("res://Game/Fase1/esterno/skyline_torre.gdshader")
const CORTINA := preload("res://Game/Fase1/esterno/cortina_pioggia.gdshader")
const NUVOLE := preload("res://Game/Fase1/esterno/mare_nebbia.gdshader")
const BANCHI := preload("res://Game/Fase1/esterno/banchi_nuvole.gdshader")
const STRISCIA := preload("res://Game/Atmosfera/pioggia.gdshader")
const FUMO := preload("res://Game/Fase1/esterno/fumo_rovine.gdshader")
## Quota del banco di nebbia sopra il suolo.
const BANCO := 55.0
## Entro questa distanza dalla torre i palazzi hanno la mesh dettagliata (LOD1).
const VICINE := 125.0
## Le torri impilate: ogni pezzo tiene questa frazione dell'altezza del prefab.
const GIUNTA := .9

var lampo: DirectionalLight3D
## Nel browser il lampo non si spegne mai del tutto (vedi `_bagliore`).
const MINIMO_WEB := 0.001
var ambiente: Environment
var _attesa_lampo := 9.0
var _energia_cielo := 0.0
var _pioggia: Array[GPUParticles3D] = []
## Le cime che bruciano (lo shader le sceglie dal seme, `_brucia`): da qui sale il fumo.
var _incendi: Array[Vector3] = []


func costruisci(liv: Node3D) -> void:
	livello = liv
	name = "Esterno"
	rng.seed = 3112
	for tipo in TIPI:
		lod[tipo] = [_mesh_lod("Prefab_%s_Assembled" % tipo, "_LOD1"), _mesh_lod("Prefab_%s_Assembled" % tipo, "_LOD2")]
		dimensioni[tipo] = (lod[tipo][1] as Mesh).get_aabb()
	_skyline_torre()
	_mare_di_nuvole()
	_cortine()
	_gocce_vicine()
	lampo = DirectionalLight3D.new()
	lampo.light_color = Color("#dfe8ff")
	lampo.light_energy = MINIMO_WEB if OS.has_feature("web") else 0.0
	lampo.rotation_degrees = Vector3(-35, 40, 0)
	lampo.shadow_enabled = false
	lampo.light_volumetric_fog_energy = 3.0
	add_child(lampo)


## Collega l'ambiente del livello (per far brillare il cielo nei lampi).
func usa_ambiente(env: Environment) -> void:
	ambiente = env
	_energia_cielo = (env.sky.sky_material as PanoramaSkyMaterial).energy_multiplier


func _process(dt: float) -> void:
	_attesa_lampo -= dt
	if _attesa_lampo <= 0.0:
		_attesa_lampo = rng.randf_range(16.0, 42.0)
		fulmine(rng.randf_range(.5, 1.0))


## Lampo: due bagliori ravvicinati e il tuono dopo 1-3 s (più forte se il lampo è più vicino).
func fulmine(forza := 1.0) -> void:
	var tw := create_tween()
	for i in 2:
		tw.tween_callback(_bagliore.bind(forza * (1.0 if i == 0 else .6)))
		tw.tween_interval(rng.randf_range(.07, .16))
		tw.tween_callback(_bagliore.bind(0.0))
		tw.tween_interval(rng.randf_range(.06, .2))
	var ritardo := lerpf(3.0, .8, forza)
	tw.tween_interval(ritardo)
	tw.tween_callback(func() -> void:
		var s: Node = livello.suoni
		if s:
			s.suona("tuono", null, lerpf(-6.0, 2.0, forza)))


func _bagliore(forza: float) -> void:
	# Nel browser il lampo resta sempre acceso (appena appena) e senza ombre: accenderlo o dargli le ombre
	# solo al bagliore ricompila tutti i materiali della torre, e la pagina si fermava per venti secondi.
	if OS.has_feature("web"):
		lampo.light_energy = maxf(2.6 * forza, MINIMO_WEB)
	else:
		lampo.light_energy = 2.6 * forza
		# Le ombre del lampo (i montanti delle finestre sui muri) solo per l'istante del bagliore.
		lampo.shadow_enabled = forza > 0.0
	if ambiente:
		(ambiente.sky.sky_material as PanoramaSkyMaterial).energy_multiplier = _energia_cielo * (1.0 + 5.0 * forza)


# --- Skyline ------------------------------------------------------------------------------

func _shader_skyline(mat: StandardMaterial3D, e: int) -> ShaderMaterial:
	var chiave := "%s|%d" % [mat.resource_name, e]
	if skyline_mat.has(chiave):
		return skyline_mat[chiave]
	var s := ShaderMaterial.new()
	s.shader = SKYLINE_TORRE
	s.set_shader_parameter("albedo_tex", mat.albedo_texture)
	s.set_shader_parameter("albedo_colore", mat.albedo_color * (Color(.82, .84, .82) if e == DOPO else Color(.95, .95, .95)))
	s.set_shader_parameter("ruvidita", clampf(mat.roughness, .4, 1.0))
	s.set_shader_parameter("metallo", mat.metallic * .5)
	s.set_shader_parameter("finestre", e == PRIMA and mat.resource_name.begins_with("Glass"))
	s.set_shader_parameter("rovina", e == DOPO)
	s.set_shader_parameter("muschio", .0 if mat.resource_name.begins_with("Glass") or e == PRIMA else .3)
	s.set_shader_parameter("vetri_rotti", e == DOPO and mat.resource_name.begins_with("Glass"))
	s.set_shader_parameter("fuoco", 2.2 if e == DOPO else 0.0)
	var p: Dictionary = CIELO.PROFILI[e]
	s.set_shader_parameter("nebbia", Color("#7f9188") if e == DOPO else Color("#c9cfcc"))
	s.set_shader_parameter("densita", .0075 if e == DOPO else .0045)
	s.set_shader_parameter("alleggerimento", .6)
	s.set_shader_parameter("quota_limpida", 220.0)
	s.set_shader_parameter("sole_dir", CIELO.verso_sole(e))
	s.set_shader_parameter("sole_colore", p.sole_colore)
	s.set_shader_parameter("diffusione", 0.0)
	s.set_shader_parameter("suolo", M.SUOLO)
	s.set_shader_parameter("quota_banco", BANCO)
	s.set_shader_parameter("spessore_banco", 46.0)
	s.set_shader_parameter("ondulazione", 16.0)
	skyline_mat[chiave] = s
	return s


func _skyline_torre() -> void:
	var per_tipo := {}
	var alberi: Array = []
	# Tre anelli attorno alla torre: vicini (si leggono bene, molti rotti), medi, lontani.
	var anelli := [[52.0, 115.0, 12, Vector2(85, 150)], [130.0, 270.0, 26, Vector2(70, 190)],
			[300.0, 560.0, 36, Vector2(60, 230)]]
	for anello in anelli:
		var n: int = anello[2]
		for i in n:
			if rng.randf() < .12:
				continue
			var a := TAU * (i + rng.randf_range(-.4, .4)) / n
			var r := rng.randf_range(anello[0], anello[1])
			_metti_torre(per_tipo, alberi, Vector2(sin(a), cos(a)) * r, rng.randf_range(anello[3].x, anello[3].y), -1.0, -1.0)
	# Crolli scelti per le inquadrature: a sud della camera, a nord del 31G, a ovest del corridoio.
	_metti_torre(per_tipo, alberi, Vector2(-26, -78), 150.0, 17.0, .62, "GlassTower")
	_metti_torre(per_tipo, alberi, Vector2(-4, -112), 175.0, 0.0, .7, "ConcreteHabitat")
	_metti_torre(per_tipo, alberi, Vector2(34, 84), 160.0, -14.0, .55, "LimestoneExchange")
	_metti_torre(per_tipo, alberi, Vector2(-38, 120), 190.0, 6.0, 2.0, "GlassNeedle")
	_metti_torre(per_tipo, alberi, Vector2(-96, 8), 140.0, 11.0, .5, "TerracottaFoundry")
	for chiave: String in per_tipo:
		# Le torri vicine (anello interno e crolli davanti alle finestre) con la mesh più dettagliata.
		var tipo := chiave.get_slice("|", 0)
		var mesh: Mesh = lod[tipo][0 if chiave.ends_with("|vicina") else 1]
		_multi_celle(_da_skyline(mesh, DOPO), per_tipo[chiave].t, per_tipo[chiave].d, DOPO)
		# La stessa città nel PRIMA (si vede solo alla fine, dal palazzo di fronte): intera e pulita.
		if not tipo in SOLO_DOPO:
			_multi_celle(_da_skyline(mesh, PRIMA), per_tipo[chiave].tp, per_tipo[chiave].dp, PRIMA)
	_alberi(alberi)
	_fumo()


## Una torre del DOPO. `inclinazione` in gradi (< 0 dal caso), `taglio` frazione dell'altezza
## (> 1 = intatta, < 0 dal caso). Le torri non si stirano più di un terzo (le finestre diventavano alte
## tre piani): una torre più alta è fatta di due pezzi dello stesso palazzo, uno sull'altro, senza il tetto
## del primo e senza il piano terra del secondo (la giunta la taglia lo shader, INSTANCE_CUSTOM.z).
func _metti_torre(per_tipo: Dictionary, alberi: Array, p: Vector2, alta: float, inclinazione: float,
		taglio: float, tipo := "") -> void:
	if tipo == "":
		tipo = TIPI[rng.randi() % TIPI.size()]
	var vicina := p.length() < VICINE
	var box: AABB = (lod[tipo][0] as Mesh).get_aabb() if vicina else dimensioni[tipo]
	var H := maxf(box.size.y, 1.0)
	var pezzi := 1 if alta <= H * 1.33 else 2
	# Due pezzi: il primo fino a GIUNTA·H, il secondo da (1 - GIUNTA)·H, sopra il primo.
	var alto_mesh := H if pezzi == 1 else H * GIUNTA * 2.0
	var h := alta / alto_mesh
	var yaw := (rng.randi() % 4) * PI * .5 + rng.randf_range(-.08, .08)
	var base := Basis(Vector3.UP, yaw)
	var centro_locale := Vector3(box.position.x + box.size.x * .5, 0, box.position.z + box.size.z * .5)
	var origine := Vector3(p.x, M.SUOLO, p.y) - base * centro_locale
	var t := Transform3D(base.scaled(Vector3(1, h, 1)), origine)
	var dritta := t
	if inclinazione < 0.0 and tipo != "" and rng.randf() < .24:
		inclinazione = rng.randf_range(5.0, 15.0)
	if inclinazione > 0.0:
		var asse := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized()
		t = Transform3D(Basis(asse, deg_to_rad(inclinazione)) * t.basis, origine - Vector3(0, rng.randf_range(6, 18), 0))
	# Quota del crollo sull'altezza intera (in unità della mesh), poi dentro il pezzo giusto.
	var crollo := 1e5
	if taglio < 0.0:
		if rng.randf() < .6:
			crollo = alto_mesh * rng.randf_range(.4, .85)
	elif taglio <= 1.0:
		crollo = alto_mesh * taglio
	var chiave := tipo + ("|vicina" if vicina else "")
	if not per_tipo.has(chiave):
		per_tipo[chiave] = {"t": [], "d": [], "tp": [], "dp": []}
	var seme := rng.randf()
	var sopra := Transform3D(Basis(), Vector3(0, H * (2.0 * GIUNTA - 1.0), 0))
	var cima := t
	var quota_cima := crollo
	if pezzi == 1 or crollo < H * GIUNTA:
		# Un pezzo solo (anche quando una torre alta crolla già nel primo: il secondo non serve).
		per_tipo[chiave].t.append(t)
		per_tipo[chiave].d.append(Color(crollo, seme, -1e5, 1.0 if crollo < 1e4 else 0.0))
		if crollo < 1e4 and _brucia(seme):
			_incendi.append(t * Vector3(centro_locale.x, crollo, centro_locale.z))
	else:
		per_tipo[chiave].t.append(t)
		per_tipo[chiave].d.append(Color(H * GIUNTA, seme, -1e5, 0.0))
		cima = t * sopra
		quota_cima = crollo - H * (2.0 * GIUNTA - 1.0) if crollo < 1e4 else 1e5
		per_tipo[chiave].t.append(cima)
		per_tipo[chiave].d.append(Color(quota_cima, fmod(seme + .37, 1.0), H * (1.0 - GIUNTA), 1.0 if quota_cima < 1e4 else 0.0))
		if quota_cima < 1e4 and _brucia(fmod(seme + .37, 1.0)):
			_incendi.append(cima * Vector3(centro_locale.x, quota_cima, centro_locale.z))
	# Nel PRIMA la stessa torre è dritta e intera.
	per_tipo[chiave].tp.append(dritta)
	per_tipo[chiave].dp.append(Color(1e5 if pezzi == 1 else H * GIUNTA, seme, -1e5, 0.0))
	if pezzi == 2:
		per_tipo[chiave].tp.append(dritta * sopra)
		per_tipo[chiave].dp.append(Color(1e5, fmod(seme + .37, 1.0), H * (1.0 - GIUNTA), 0.0))
	if quota_cima < 1e4 and rng.randf() < .55:
		var dove := cima * Vector3(centro_locale.x, quota_cima - 4.0, centro_locale.z)
		alberi.append([ALBERI[rng.randi() % 3], Transform3D(Basis(Vector3.UP, rng.randf() * TAU)
				.scaled(Vector3.ONE * rng.randf_range(1.6, 2.8)), dove)])


## Stessa scelta dello shader (skyline_torre.gdshader): fract(seme · 7,13) ≥ 0,72.
static func _brucia(seme: float) -> bool:
	return fposmod(seme * 7.13, 1.0) >= .72


## Colonne di fumo scuro sulle cime che bruciano (le più vicine, al massimo cinque), piegate dal vento.
func _fumo() -> void:
	if _incendi.is_empty():
		return
	_incendi.sort_custom(func(a: Vector3, b: Vector3) -> bool:
		return Vector2(a.x, a.z).length() < Vector2(b.x, b.z).length())
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var m := ShaderMaterial.new()
	m.shader = FUMO
	quad.material = m
	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	proc.emission_sphere_radius = 4.0
	proc.direction = Vector3(.25, 1, .1)
	proc.spread = 12.0
	proc.initial_velocity_min = 2.6
	proc.initial_velocity_max = 4.2
	proc.gravity = Vector3(1.1, .25, .35)
	proc.damping_min = .05
	proc.damping_max = .12
	proc.angle_min = -180.0
	proc.angle_max = 180.0
	proc.scale_min = 13.0
	proc.scale_max = 19.0
	var crescita := Curve.new()
	crescita.add_point(Vector2(0, .55))
	crescita.add_point(Vector2(1, 3.4))
	var ct := CurveTexture.new()
	ct.curve = crescita
	proc.scale_curve = ct
	var svanire := Gradient.new()
	svanire.set_color(0, Color(1, 1, 1, 0))
	svanire.add_point(.12, Color(1, 1, 1, 1))
	svanire.set_color(svanire.get_point_count() - 1, Color(1, 1, 1, 0))
	var gt := GradientTexture1D.new()
	gt.gradient = svanire
	proc.color_ramp = gt
	for i in mini(_incendi.size(), 5):
		var p := GPUParticles3D.new()
		p.process_material = proc
		p.draw_pass_1 = quad
		p.amount = 70
		p.lifetime = 40.0
		p.preprocess = 40.0
		p.position = _incendi[i] + Vector3(0, 2.0, 0)
		p.visibility_aabb = AABB(Vector3(-60, -10, -60), Vector3(220, 200, 120))
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		livello._strato(p, 1)


# --- Nebbia e pioggia ----------------------------------------------------------------------

## Tre strati di nuvole sotto la torre, a quote e velocità diverse: il più basso pieno, quello in alto
## rotto e veloce (mare_nebbia.gdshader). Più i banchi che passano tra le torri (`_banchi`).
func _mare_di_nuvole() -> void:
	var piano := PlaneMesh.new()
	piano.size = Vector2(2400, 2400)
	piano.subdivide_width = 0
	# [quota sopra il banco, scala, vento, copertura, forza, seme]
	for strato in [[-16.0, .0085, Vector2(.010, .004), .40, 1.0, 0.0], [-5.0, .0115, Vector2(.016, .006), .5, .85, 1.0],
			[7.0, .016, Vector2(.026, .009), .6, .6, 2.0]]:
		var m := ShaderMaterial.new()
		m.shader = NUVOLE
		m.set_shader_parameter("scala", strato[1])
		m.set_shader_parameter("vento", strato[2])
		m.set_shader_parameter("copertura", strato[3])
		m.set_shader_parameter("forza", strato[4])
		m.set_shader_parameter("seme", strato[5])
		var mi := MeshInstance3D.new()
		mi.mesh = piano
		mi.material_override = m
		mi.position = Vector3(0, M.SUOLO + BANCO + float(strato[0]), 0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Dal basso verso l'alto: lo strato alto si disegna sopra gli altri.
		mi.sorting_offset = float(strato[0])
		add_child(mi)
		livello._strato(mi, -1)
	_banchi()


## Banchi di nuvole basse che scorrono col vento tra le torri, all'altezza delle basi spezzate
## (banchi_nuvole.gdshader: il movimento è tutto nella scheda video).
func _banchi() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var m := ShaderMaterial.new()
	m.shader = BANCHI
	quad.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = 22
	for i in mm.instance_count:
		var a := rng.randf() * TAU
		var r := rng.randf_range(90.0, 520.0)
		var alto := rng.randf_range(28.0, 55.0)
		var largo := alto * rng.randf_range(2.4, 3.6)
		var p := Vector3(sin(a) * r, M.SUOLO + BANCO + rng.randf_range(-4.0, 22.0), cos(a) * r)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(largo, alto, 1.0)), p))
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Si muovono nello shader: la scatola deve coprire tutto il giro.
	mi.custom_aabb = AABB(Vector3(-800, M.SUOLO, -600), Vector3(1600, BANCO + 120.0, 1200))
	add_child(mi)
	livello._strato(mi, -1)


## Cortine di pioggia: anelli di strisce animate a 30, 70 e 160 m (costano un quad per anello).
func _cortine() -> void:
	for anello in [[30.0, 70.0, .22], [70.0, 110.0, .16], [160.0, 220.0, .1]]:
		var cil := CylinderMesh.new()
		cil.top_radius = anello[0]
		cil.bottom_radius = anello[0]
		cil.height = anello[1]
		cil.radial_segments = 48
		cil.rings = 1
		cil.cap_top = false
		cil.cap_bottom = false
		var m := ShaderMaterial.new()
		m.shader = CORTINA
		m.set_shader_parameter("forza", anello[2])
		# Una colonna ogni ~35 cm attorno al cilindro, celle alte ~6 m (gocce di ~70 cm).
		m.set_shader_parameter("ripetizioni", Vector2(roundf(TAU * anello[0] / .35), anello[1] / 6.0))
		cil.material = m
		var mi := MeshInstance3D.new()
		mi.mesh = cil
		mi.position = Vector3(0, -6.0, 0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		livello._strato(mi, 1)  # pioggia: solo nel Dopo (nel Prima, le 05:58, non piove)


## Gocce vere a pochi metri dalle facciate dei piani giocabili: si vedono dalle finestre rotte.
## Quattro emettitori a scatola appena fuori dai quattro fronti, mai dentro la torre.
func _gocce_vicine() -> void:
	var quad := QuadMesh.new()
	var m := ShaderMaterial.new()
	m.shader = STRISCIA
	m.set_shader_parameter("colore", Color(.82, .87, .9, .16))
	m.set_shader_parameter("lunghezza", .3)
	m.set_shader_parameter("larghezza", .0035)
	quad.material = m
	var proc := ParticleProcessMaterial.new()
	proc.particle_flag_align_y = true
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.direction = Vector3(.1, -1, .04)
	proc.spread = 2.0
	proc.initial_velocity_min = 11.0
	proc.initial_velocity_max = 17.0
	proc.scale_min = .55
	proc.scale_max = 1.25
	proc.turbulence_enabled = true
	proc.turbulence_noise_strength = .15
	proc.turbulence_influence_min = .01
	proc.turbulence_influence_max = .03
	proc.gravity = Vector3.ZERO
	var quota := (M.y(31) + M.y(29)) * .5 + 1.5
	for fronte in [[Vector3(0, quota, M.Z0 - 4.2), Vector3(23, 9, 2.6)], [Vector3(0, quota, M.Z1 + 4.2), Vector3(23, 9, 2.6)],
			[Vector3(M.X0 - 4.2, quota, 0), Vector3(2.6, 9, 13)], [Vector3(M.X1 + 4.2, quota, 0), Vector3(2.6, 9, 13)]]:
		var p := GPUParticles3D.new()
		var pm := proc.duplicate() as ParticleProcessMaterial
		pm.emission_box_extents = fronte[1]
		p.process_material = pm
		p.draw_pass_1 = quad
		p.amount = 2400
		p.lifetime = 1.3
		p.preprocess = 1.3
		p.fixed_fps = 0
		p.position = fronte[0] + Vector3(0, 9, 0)
		p.visibility_aabb = AABB(-fronte[1] - Vector3(0, 22, 0), fronte[1] * 2.0 + Vector3(0, 30, 0))
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		livello._strato(p, 1)  # pioggia: solo nel Dopo (nel Prima, le 05:58, non piove)
		_pioggia.append(p)


## Pioggia spinta dal vento dentro una facciata crollata: l'emettitore sta fuori, le gocce cadono
## inclinate verso `dentro` e arrivano a terra a un paio di metri dal bordo.
func pioggia_obliqua(centro_fuori: Vector3, misure: Vector3, dentro: Vector3, quante := 220) -> void:
	var quad := QuadMesh.new()
	var m := ShaderMaterial.new()
	m.shader = STRISCIA
	m.set_shader_parameter("colore", Color(.82, .87, .9, .18))
	m.set_shader_parameter("lunghezza", .28)
	m.set_shader_parameter("larghezza", .0035)
	quad.material = m
	var proc := ParticleProcessMaterial.new()
	proc.particle_flag_align_y = true
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = misure * .5
	proc.direction = (Vector3.DOWN + dentro.normalized() * .42).normalized()
	proc.spread = 4.0
	proc.initial_velocity_min = 9.0
	proc.initial_velocity_max = 11.0
	proc.gravity = Vector3.ZERO
	var p := GPUParticles3D.new()
	p.process_material = proc
	p.draw_pass_1 = quad
	p.amount = quante
	p.lifetime = .42
	p.preprocess = .5
	p.position = centro_fuori
	p.visibility_aabb = AABB(-misure - Vector3(3, 5, 3), misure * 2.0 + Vector3(6, 8, 6))
	add_child(p)
	livello._strato(p, 1)  # pioggia: solo nel Dopo (nel Prima, le 05:58, non piove)


## Pioggia che entra da un buco nel tetto (piccolo emettitore con la stessa striscia).
func pioggia_dentro(centro: Vector3, misure: Vector3) -> void:
	var quad := QuadMesh.new()
	var m := ShaderMaterial.new()
	m.shader = STRISCIA
	m.set_shader_parameter("colore", Color(.82, .87, .9, .2))
	m.set_shader_parameter("lunghezza", .26)
	m.set_shader_parameter("larghezza", .0035)
	quad.material = m
	var proc := ParticleProcessMaterial.new()
	proc.particle_flag_align_y = true
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = misure * .5
	proc.direction = Vector3(.05, -1, 0)
	proc.spread = 2.0
	proc.initial_velocity_min = 9.0
	proc.initial_velocity_max = 11.0
	proc.gravity = Vector3.ZERO
	var p := GPUParticles3D.new()
	p.process_material = proc
	p.draw_pass_1 = quad
	p.amount = 420
	p.lifetime = .42
	p.preprocess = .5
	p.position = centro
	p.visibility_aabb = AABB(Vector3(-3, -5, -3), Vector3(6, 8, 6))
	add_child(p)
	livello._strato(p, 1)  # pioggia: solo nel Dopo (nel Prima, le 05:58, non piove)

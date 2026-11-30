extends RefCounted
## Modelli semplici costruiti in codice per gli oggetti che i pacchetti non hanno:
## piede di porco e valigetta delle shard (con i cristalli luminosi).

const SHADER_SHARD := preload("res://Game/Fase1/oggetti/shard.gdshader")


static func piede_di_porco() -> Node3D:
	var radice := Node3D.new()
	var acciaio := StandardMaterial3D.new()
	acciaio.albedo_color = Color("#6d2a20")
	acciaio.roughness = .5
	acciaio.metallic = .7
	var punta := StandardMaterial3D.new()
	punta.albedo_color = Color("#4a4b49")
	punta.roughness = .35
	punta.metallic = .9
	var asta := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = .011
	cil.bottom_radius = .011
	cil.height = .7
	cil.radial_segments = 8
	asta.mesh = cil
	asta.material_override = acciaio
	asta.rotation.z = PI * .5
	asta.position = Vector3(0, .013, 0)
	radice.add_child(asta)
	# Il gancio ricurvo a un capo, la lama piatta all'altro.
	for i in 4:
		var pezzo := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = .011
		c.bottom_radius = .011
		c.height = .05
		c.radial_segments = 8
		pezzo.mesh = c
		pezzo.material_override = acciaio
		var a := PI * .5 + i * .45
		pezzo.position = Vector3(.35 + sin(a - PI * .5) * .04, .013 + (1.0 - cos(a - PI * .5)) * .04 + i * .012, 0)
		pezzo.rotation.z = a
		radice.add_child(pezzo)
	var lama := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(.06, .006, .03)
	lama.mesh = b
	lama.material_override = punta
	lama.position = Vector3(-.37, .01, 0)
	lama.rotation.z = -.2
	radice.add_child(lama)
	return radice


## Valigetta metallica aperta con cinque cristalli che pulsano piano.
## Valigetta del corriere. `con_shard` falso: aperta e vuota (le shard le ha prese la S-Corp).
static func valigetta_shard(con_shard := true) -> Node3D:
	var radice := Node3D.new()
	var metallo := StandardMaterial3D.new()
	metallo.albedo_color = Color("#5e6365")
	metallo.roughness = .38
	metallo.metallic = .85
	var imbottitura := StandardMaterial3D.new()
	imbottitura.albedo_color = Color("#151817")
	imbottitura.roughness = 1.0
	var fondo := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(.46, .09, .32)
	fondo.mesh = b
	fondo.material_override = metallo
	fondo.position.y = .045
	radice.add_child(fondo)
	var interno := MeshInstance3D.new()
	var bi := BoxMesh.new()
	bi.size = Vector3(.42, .012, .28)
	interno.mesh = bi
	interno.material_override = imbottitura
	interno.position.y = .088
	radice.add_child(interno)
	var coperchio := MeshInstance3D.new()
	var bc := BoxMesh.new()
	bc.size = Vector3(.46, .32, .04)
	coperchio.mesh = bc
	coperchio.material_override = metallo
	coperchio.position = Vector3(0, .24, -.17)
	coperchio.rotation.x = deg_to_rad(-12)
	radice.add_child(coperchio)
	if not con_shard:
		return radice
	var cristallo := ShaderMaterial.new()
	cristallo.shader = SHADER_SHARD
	for i in 5:
		var s := MeshInstance3D.new()
		var prisma := CylinderMesh.new()
		prisma.top_radius = .0
		prisma.bottom_radius = .018
		prisma.height = .09
		prisma.radial_segments = 6
		s.mesh = prisma
		s.material_override = cristallo
		s.position = Vector3(-.16 + i * .08, .1, .02 * ((i % 2) * 2 - 1))
		s.rotation = Vector3(PI * .5, 0, .3 * (i - 2))
		radice.add_child(s)
	var luce := OmniLight3D.new()
	luce.light_color = Color("#7ff5ff")
	luce.light_energy = .6
	luce.omni_range = 1.6
	luce.position = Vector3(0, .25, 0)
	radice.add_child(luce)
	return radice


## Teca del laboratorio A-07: piedistallo, campana di vetro, cinque shard sospese su un supporto e
## luce fredda. Il vetro è un nodo a parte ("Vetro") per poterlo aprire; le shard sono "Shard".
static func teca_shard() -> Node3D:
	var radice := Node3D.new()
	var acciaio := StandardMaterial3D.new()
	acciaio.albedo_color = Color("#9aa0a2")
	acciaio.roughness = .28
	acciaio.metallic = .9
	var scuro := StandardMaterial3D.new()
	scuro.albedo_color = Color("#1b1e20")
	scuro.roughness = .45
	scuro.metallic = .7
	var luce_mat := StandardMaterial3D.new()
	luce_mat.albedo_color = Color("#6fe8ff")
	luce_mat.emission_enabled = true
	luce_mat.emission = Color("#6fe8ff")
	luce_mat.emission_energy_multiplier = 2.2
	# Piedistallo ottagonale: zoccolo scuro, colonna d'acciaio, piatto con l'anello luminoso.
	for parte in [[.44, .48, .18, .09, scuro], [.27, .3, .72, .54, acciaio], [.4, .36, .06, .93, acciaio],
			[.3, .3, .05, .985, scuro]]:
		var mi := MeshInstance3D.new()
		var cil := CylinderMesh.new()
		cil.top_radius = parte[0]
		cil.bottom_radius = parte[1]
		cil.height = parte[2]
		cil.radial_segments = 8
		mi.mesh = cil
		mi.material_override = parte[4]
		mi.position.y = parte[3]
		radice.add_child(mi)
	var anello := MeshInstance3D.new()
	var ta := TorusMesh.new()
	ta.inner_radius = .335
	ta.outer_radius = .355
	ta.rings = 32
	anello.mesh = ta
	anello.material_override = luce_mat
	anello.position.y = .965
	radice.add_child(anello)
	# Tre punte d'acciaio che reggono il cristallo.
	for k in 3:
		var a := TAU * k / 3.0
		var punta := MeshInstance3D.new()
		var bp := BoxMesh.new()
		bp.size = Vector3(.018, .2, .018)
		punta.mesh = bp
		punta.material_override = acciaio
		punta.position = Vector3(cos(a) * .09, 1.1, sin(a) * .09)
		punta.rotation = Vector3(.35 * sin(a), 0, -.35 * cos(a))
		radice.add_child(punta)
	# Campana di vetro con le ghiere d'acciaio: sale tutta insieme quando si apre il caveau.
	var vetro := MeshInstance3D.new()
	vetro.name = "Vetro"
	var cv := CylinderMesh.new()
	cv.top_radius = .3
	cv.bottom_radius = .3
	cv.height = .62
	cv.radial_segments = 24
	vetro.mesh = cv
	var mv := StandardMaterial3D.new()
	mv.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mv.albedo_color = Color(.75, .9, .95, .14)
	mv.roughness = .04
	mv.metallic_specular = 1.0
	mv.rim_enabled = true
	mv.rim = .4
	vetro.material_override = mv
	vetro.position.y = 1.3
	radice.add_child(vetro)
	for h in [-.31, .31]:
		var ghiera := MeshInstance3D.new()
		var tg := TorusMesh.new()
		tg.inner_radius = .29
		tg.outer_radius = .33
		tg.rings = 32
		ghiera.mesh = tg
		ghiera.material_override = acciaio
		ghiera.position.y = h
		vetro.add_child(ghiera)
	var coperchio := MeshInstance3D.new()
	var cc := CylinderMesh.new()
	cc.top_radius = .2
	cc.bottom_radius = .31
	cc.height = .05
	cc.radial_segments = 24
	coperchio.mesh = cc
	coperchio.material_override = scuro
	coperchio.position.y = .335
	vetro.add_child(coperchio)
	var shard := Node3D.new()
	shard.name = "Shard"
	shard.position.y = 1.22
	radice.add_child(shard)
	var cristallo := ShaderMaterial.new()
	cristallo.shader = SHADER_SHARD
	for i in 5:
		var s := MeshInstance3D.new()
		var prisma := CylinderMesh.new()
		prisma.top_radius = .0
		prisma.bottom_radius = .03
		prisma.height = .16
		prisma.radial_segments = 6
		s.mesh = prisma
		s.material_override = cristallo
		var a := TAU * i / 5.0
		s.position = Vector3(cos(a) * .1, .02 * (i % 2), sin(a) * .1)
		s.rotation = Vector3(.25 * cos(a), a, .25 * sin(a))
		shard.add_child(s)
	var luce := OmniLight3D.new()
	luce.light_color = Color("#7ff5ff")
	luce.light_energy = 1.4
	luce.omni_range = 4.5
	luce.shadow_enabled = true
	luce.position = Vector3(0, .1, 0)
	shard.add_child(luce)
	return radice


## Chiave di servizio con la medaglietta rossa della sala quadri.
static func chiave() -> Node3D:
	var radice := Node3D.new()
	var ottone := StandardMaterial3D.new()
	ottone.albedo_color = Color("#a8873e")
	ottone.metallic = .9
	ottone.roughness = .35
	var anello := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = .012
	t.outer_radius = .02
	anello.mesh = t
	anello.material_override = ottone
	anello.position = Vector3(-.03, .004, 0)
	radice.add_child(anello)
	var gambo := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(.06, .006, .01)
	gambo.mesh = b
	gambo.material_override = ottone
	gambo.position = Vector3(.015, .004, 0)
	radice.add_child(gambo)
	var targhetta := MeshInstance3D.new()
	var bt := BoxMesh.new()
	bt.size = Vector3(.05, .004, .03)
	targhetta.mesh = bt
	var rosso := StandardMaterial3D.new()
	rosso.albedo_color = Color("#9c2418")
	rosso.roughness = .6
	targhetta.material_override = rosso
	targhetta.position = Vector3(-.075, .003, .01)
	targhetta.rotation.y = .4
	radice.add_child(targhetta)
	return radice

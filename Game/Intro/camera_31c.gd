extends Node3D
## Standalone set of apartment 31C on floor 31, in the Chapter 1 coordinates.

const CIELO := preload("res://Game/Atmosfera/cielo.gd")
const CITTA := preload("res://Game/Atmosfera/citta.gd")
const PULITI := preload("res://Game/Atmosfera/materiali_prima.gd")
const LETTO := preload("res://Game/Mappa/moduli/SM_OC_Interior_BedDouble_Damp.gltf")
const BIANCHERIA := preload("res://Game/Intro/biancheria_31c.glb")
const ARMADIO := preload("res://Game/Mappa/moduli/SM_OC_Interior_Wardrobe_Damp.gltf")
const TORCIA := preload("res://ThirdParty/PolyHaven/vintage_flashlight/vintage_flashlight.gltf")
const DIARIO := preload("res://ThirdParty/PolyHaven/binder_notebook/binder_notebook.gltf")
const RADIATORE := preload("res://Catalogo/GLB/finned_radiator.glb")
const INTERNI := preload("res://Game/Intro/interni_31c.gd")
const STANZA := "res://Game/Mappa/edifici/texture/"
const TRAMA := preload("res://Game/Atmosfera/texture_prima/DampFabric_Normal.png")
const CAMERE := [&"DallaPorta", &"DalRisveglio", &"DallaFinestra", &"Cucina", &"Soggiorno", &"Bagno",
	&"BagnoVersoPorta"]

var vetro: StandardMaterial3D


func _ready() -> void:
	var ambiente := CIELO.ambiente(CIELO.PRIMA)
	$WorldEnvironment.environment = ambiente
	ambiente.ambient_light_energy = 0.49
	# La facciata del 31C guarda verso -Z.
	ambiente.sky_rotation.y += PI
	ambiente.fog_density = 0.001
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		ambiente.ssao_enabled = true
		ambiente.ssao_radius = 1.0
		ambiente.ssao_intensity = 1.4
		ambiente.ssil_enabled = true
		ambiente.ssil_intensity = 0.75
	vetro = _finitura(Color(0.88, 0.95, 1.0, 0.07), 0.17)
	vetro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vetro.cull_mode = BaseMaterial3D.CULL_DISABLED
	_involucro()
	_arreda()
	INTERNI.new(self).costruisci($Interni)
	_skyline()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var camera_index: int = event.physical_keycode - KEY_1
		if camera_index >= 0 and camera_index < CAMERE.size():
			($Camere.get_node(NodePath(CAMERE[camera_index])) as Camera3D).make_current()


func _involucro() -> void:
	var muro := _finitura(Color("#d9ceb9"), 0.92, STANZA + "carta_parati.png", 1.1)
	var soffitto := _finitura(Color("#e8e0d4"), 0.94, STANZA + "intonaco.png", 1.7)
	var parquet := _finitura(Color("#d2b89b"), 0.63, STANZA + "parquet.png", 1.4)
	parquet.normal_enabled = true
	parquet.normal_texture = load(STANZA + "parquet_n.png")
	parquet.normal_scale = 0.45
	var legno := _finitura(Color("#9d8066"), 0.65, STANZA + "legno_scuro.png", 1.0)
	var stipite := _finitura(Color("#83634b"), 0.52, STANZA + "legno_scuro.png", 1.0)
	_box($Stanza, "Parquet", Vector3(1.45, -0.115, -7.8), Vector3(5.23, 0.23, 4.5), parquet)
	_box($Stanza, "Soffitto", Vector3(1.45, 3.34, -7.8), Vector3(5.28, 0.18, 4.54), soffitto)
	_box($Stanza, "PareteBagno", Vector3(-1.1, 1.625, -7.8), Vector3(0.12, 3.25, 4.4), muro)
	_box($Stanza, "PareteEst", Vector3(4, 1.625, -7.8), Vector3(0.20, 3.25, 4.4), muro)
	# Apertura verso la zona giorno nelle coordinate del capitolo.
	_box($Stanza, "PareteIngressoOvest", Vector3(-0.25, 1.625, -5.6), Vector3(1.7, 3.25, 0.12), muro)
	_box($Stanza, "PareteIngressoEst", Vector3(2.8, 1.625, -5.6), Vector3(2.4, 3.25, 0.12), muro)
	_box($Stanza, "Sopraporta", Vector3(1.1, 2.70, -5.6), Vector3(1, 1.10, 0.12), muro)
	for x in [0.615, 1.585]:
		_box($Stanza, "Stipite", Vector3(x, 1.095, -5.677), Vector3(0.075, 2.19, 0.06), stipite)
	_box($Stanza, "Traversa", Vector3(1.1, 2.158, -5.677), Vector3(1.045, 0.076, 0.06), stipite)
	_anta($Stanza, "PortaCamera", Vector3(1.556, 0, -5.634), 0.902, 90.0, legno)
	for x in [-1.025, 3.883]:
		_box($Stanza, "BattiscopaLaterale", Vector3(x, 0.051, -7.77), Vector3(0.025, 0.102, 4.23), legno)
	for span in [Vector2(-1.02, 0.57), Vector2(1.63, 3.87)]:
		_box($Stanza, "BattiscopaIngresso", Vector3((span.x + span.y) * 0.5, 0.05, -5.676),
				Vector3(span.y - span.x, 0.1, 0.023), legno)
	_finestra(muro)


func _anta(gruppo: Node3D, nome: String, posizione: Vector3, larghezza: float, giro: float, legno: Material) -> void:
	var anta := Node3D.new()
	anta.name = nome
	anta.position = posizione
	anta.rotation_degrees.y = giro
	gruppo.add_child(anta)
	_box(anta, "Pannello", Vector3(-larghezza * 0.5, 1.065, 0), Vector3(larghezza, 2.11, 0.048), legno)
	var ottone := _finitura(Color("#b79861"), 0.4)
	ottone.metallic = 0.6
	for lato: float in [-1.0, 1.0]:
		_box(anta, "Rosetta", Vector3(-larghezza + 0.095, 1.035, lato * 0.029), Vector3(0.036, 0.082, 0.014), ottone)
		_box(anta, "Maniglia", Vector3(-larghezza + 0.133, 1.05, lato * 0.056), Vector3(0.106, 0.017, 0.049), ottone)


func _finestra(muro: Material) -> void:
	var parapetto := Node3D.new()
	parapetto.name = "FacciataVetrata"
	$Stanza.add_child(parapetto)
	# Apertura nel vano sud, con spallette in intonaco e davanzale a filo.
	_box(parapetto, "Sottofinestra", Vector3(1.45, 0.3425, -10.005), Vector3(5.11, 0.685, 0.24), muro)
	_box(parapetto, "SpallettaOvest", Vector3(-0.475, 1.8325, -10.005), Vector3(1.26, 2.295, 0.24), muro)
	_box(parapetto, "SpallettaEst", Vector3(3.9075, 1.8325, -10.005), Vector3(0.185, 2.295, 0.24), muro)
	_box(parapetto, "Architrave", Vector3(1.45, 3.119, -10.005), Vector3(5.11, 0.278, 0.24), muro)
	var pietra := _finitura(Color("#c5bcad"), 0.65)
	var telaio := _finitura(Color("#595a54"), 0.44)
	telaio.metallic = 0.52
	var guarnizione := _finitura(Color("#323331"), 0.9)
	_box(parapetto, "Davanzale", Vector3(1.985, 0.69, -9.991), Vector3(3.73, 0.044, 0.31), pietra)
	for y in [0.723, 2.488, 2.955]:
		_box(parapetto, "TraversaInfisso", Vector3(1.985, y, -10.014), Vector3(3.66, 0.058, 0.079), telaio)
	for x in [0.184, 1.365, 2.60, 3.784]:
		_box(parapetto, "Montante", Vector3(x, 1.838, -10.014), Vector3(0.055, 2.21, 0.079), telaio)
	for x in [1.394, 2.571]:
		_box(parapetto, "RosettaFinestra", Vector3(x, 1.48, -9.966), Vector3(0.034, 0.075, 0.017), telaio)
		_box(parapetto, "ManigliaFinestra", Vector3(x, 1.433, -9.942), Vector3(0.018, 0.105, 0.024), telaio)
	for bordo: Vector2 in [Vector2(0.21, 1.34), Vector2(1.39, 2.575), Vector2(2.625, 3.758)]:
		var x := (bordo.x + bordo.y) * 0.5
		var larghezza := bordo.y - bordo.x
		for fascia: Vector2 in [Vector2(0.752, 2.459), Vector2(2.517, 2.925)]:
			var y := (fascia.x + fascia.y) * 0.5
			var altezza := fascia.y - fascia.x
			_box(parapetto, "Vetro", Vector3(x, y, -10.02), Vector3(larghezza, altezza, 0.012), vetro, false)
			_box(parapetto, "Guarnizione", Vector3(bordo.x + 0.003, y, -9.989), Vector3(0.013, altezza, 0.009), guarnizione)


func _arreda() -> void:
	var legno := _finitura(Color("#a88c73"), 0.54, STANZA + "legno_scuro.png", 0.77)
	var bordo := _finitura(Color("#715a47"), 0.66, STANZA + "legno_scuro.png", 0.52)
	var trave := _finitura(Color("#a28468"), 0.68, STANZA + "legno_scuro.png", 1.15)
	var letto := _modello($Arredi, LETTO, "LettoMatrimoniale", Vector3(2.852, 0, -7.44), 270.0)
	for child in letto.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		for i in mesh.mesh.get_surface_count():
			match mesh.mesh.surface_get_material(i).resource_name:
				"OldTimber_Overgrown":
					mesh.set_surface_override_material(i, trave)
				"DampFabric_Overgrown":
					mesh.set_surface_override_material(i, PULITI.nascosto())
	var biancheria := _modello(letto, BIANCHERIA, "Biancheria", Vector3.ZERO)
	_trama_biancheria(biancheria)
	_modello($Arredi, ARMADIO, "Armadio", Vector3(-0.731, 0, -8.2), 90.0)
	_radiatore()
	var maniglia := _finitura(Color("#985f41"), 0.42)
	var comodino := Node3D.new()
	comodino.name = "Comodino"
	$Arredi.add_child(comodino)
	comodino.position = Vector3(3.665, 0, -8.60)
	for x in [-0.172, 0.172]:
		_box(comodino, "Fianco", Vector3(x, 0.254, 0), Vector3(0.038, 0.43, 0.415), bordo)
	_box(comodino, "Piano", Vector3(0, 0.482, 0), Vector3(0.43, 0.036, 0.45), legno)
	_box(comodino, "Zoccolo", Vector3(0, 0.033, 0), Vector3(0.33, 0.066, 0.36), bordo)
	_box(comodino, "Fondo", Vector3(0.164, 0.26, 0), Vector3(0.03, 0.43, 0.36), bordo)
	# Frontali sul lato rivolto verso il letto e la porta.
	for y in [0.172, 0.362]:
		_box(comodino, "Cassetto", Vector3(-0.197, y, 0), Vector3(0.035, 0.18, 0.373), legno)
		_box(comodino, "Tirante", Vector3(-0.227, y, 0), Vector3(0.022, 0.016, 0.117), maniglia)
	_modello(comodino, TORCIA, "Torcia", Vector3(-0.075, 0.501, 0.11), 77.0, 0.66)
	var diario := _modello(comodino, DIARIO, "Diario", Vector3(-0.055, 0.502, -0.106), 5.0, 0.56)
	diario.get_node("binder_notebook_closed").hide()
	_lume(comodino)

	var tappeto := _finitura(Color("#847873"), 0.98, STANZA + "moquette.png", 0.42)
	var bordo_tappeto := _finitura(Color("#5c5149"), 1.0, STANZA + "moquette.png", 0.42)
	_box($Arredi, "BordoTappeto", Vector3(1.09, 0.004, -7.39), Vector3(0.855, 0.008, 1.53), bordo_tappeto)
	_box($Arredi, "Tappeto", Vector3(1.09, 0.008, -7.39), Vector3(0.785, 0.004, 1.46), tappeto)
	var tessuto := _finitura(Color("#c2a884"), 0.97)
	tessuto.normal_enabled = true
	tessuto.normal_texture = TRAMA
	tessuto.normal_scale = 0.17
	tessuto.cull_mode = BaseMaterial3D.CULL_DISABLED
	_tenda(0.07, 0.66, tessuto, 0.0)
	_tenda(3.48, 3.91, tessuto, 0.72)
	_box($Arredi, "BinarioTende", Vector3(1.98, 3.024, -9.71), Vector3(3.88, 0.032, 0.064), bordo)
	for x in [0.075, 1.97, 3.885]:
		_box($Arredi, "StaffaBinario", Vector3(x, 3.029, -9.80), Vector3(0.045, 0.042, 0.18), bordo)


func _trama_biancheria(biancheria: Node3D) -> void:
	var materiali := {}
	for child in biancheria.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		for i in mesh.mesh.get_surface_count():
			var originale := mesh.mesh.surface_get_material(i) as StandardMaterial3D
			if not materiali.has(originale):
				var mat := originale.duplicate() as StandardMaterial3D
				mat.normal_enabled = true
				mat.normal_texture = TRAMA
				mat.normal_scale = 0.14
				mat.uv1_scale = Vector3(4.0, 4.0, 1)
				mat.metallic_specular = 0.15
				materiali[originale] = mat
			mesh.set_surface_override_material(i, materiali[originale])


func _radiatore() -> void:
	_modello($Arredi, RADIATORE, "Radiatore", Vector3(1.47, 0.105, -9.745), 0.0, 0.80)
	var smalto := _finitura(Color("#bdb8aa"), 0.57)
	var rame := _finitura(Color("#96745e"), 0.47)
	rame.metallic = 0.66
	for x in [1.145, 1.795]:
		_box($Arredi, "PiastraStaffaRadiatore", Vector3(x, 0.32, -9.875), Vector3(0.075, 0.27, 0.020), smalto)
		for y in [0.24, 0.445]:
			_box($Arredi, "BraccioStaffaRadiatore", Vector3(x, y, -9.807), Vector3(0.034, 0.031, 0.137), smalto)
	for x in [1.06, 1.89]:
		_cilindro($Arredi, "TuboRadiatore", Vector3(x, 0.079, -9.735), 0.013, 0.013, 0.158, rame)
		_cilindro($Arredi, "RaccordoRadiatore", Vector3(x, 0.157, -9.735), 0.024, 0.024, 0.031, rame)
		_cilindro($Arredi, "RosettaPavimento", Vector3(x, 0.006, -9.735), 0.036, 0.036, 0.012, smalto)


func _lume(comodino: Node3D) -> void:
	var metallo := _finitura(Color("#817059"), 0.32)
	metallo.metallic = 0.72
	var carta := _finitura(Color("#c9ad80"), 0.86)
	var base := Vector3(0.119, 0, 0.002)
	_cilindro(comodino, "BaseLume", base + Vector3.UP * 0.512, 0.068, 0.072, 0.024, metallo)
	_cilindro(comodino, "SteloLume", base + Vector3.UP * 0.61, 0.010, 0.012, 0.18, metallo)
	_cilindro(comodino, "Paralume", base + Vector3.UP * 0.756, 0.057, 0.091, 0.146, carta)
	_cilindro(comodino, "OrloParalume", base + Vector3.UP * 0.683, 0.092, 0.092, 0.005, metallo)


func _tenda(da: float, a: float, tessuto: Material, fase: float) -> void:
	var superficie := SurfaceTool.new()
	superficie.begin(Mesh.PRIMITIVE_TRIANGLES)
	const COLONNE := 40
	const RIGHE := 10
	for r in range(RIGHE + 1):
		var v := float(r) / RIGHE
		for c in range(COLONNE + 1):
			var u := float(c) / COLONNE
			var piega := u * TAU * 5.0 + fase + sin(v * PI) * 0.32 + 0.19 * sin(TAU * u * 3.0)
			superficie.set_uv(Vector2(u * 1.35, v * 2.9))
			superficie.add_vertex(Vector3(lerpf(da, a, u) - (u - 0.5) * (1.0 - v) * 0.10,
				3.017 - 2.77 * v + sin(piega) * 0.02 * v, -9.707 + sin(piega) * (0.035 + v * 0.026)))
	for r in RIGHE:
		for c in COLONNE:
			var p := r * (COLONNE + 1) + c
			for index in [p, p + 1, p + COLONNE + 1, p + 1, p + COLONNE + 2, p + COLONNE + 1]:
				superficie.add_index(index)
	superficie.generate_normals()
	var nodo := MeshInstance3D.new()
	nodo.name = "Tenda"
	nodo.mesh = superficie.commit()
	nodo.material_override = tessuto
	$Arredi.add_child(nodo, true)


func _skyline() -> void:
	# Solo il settore sud visibile dalla finestra. Le due torri più vicine
	# riprendono le posizioni e altezze di Fase1/esterno/esterno.gd.
	var citta := CITTA.new()
	var torri := {
		"GlassTower": [Vector3(-26, 150, -78), Vector3(38, 111, -159), Vector3(-117, 150, -282)],
		"ConcreteHabitat": [Vector3(-4, 175, -112), Vector3(66, 106, -110), Vector3(-76, 94, -114)],
		"LimestoneExchange": [Vector3(20, 122, -99), Vector3(-44, 116, -176), Vector3(36, 154, -289)],
		"ConcreteSwitchback": [Vector3(49, 92, -74), Vector3(-31, 94, -118), Vector3(-27, 140, -247)],
		"GlassNeedle": [Vector3(13, 116, -164), Vector3(-82, 137, -241), Vector3(105, 151, -318)],
		"TerracottaStack": [Vector3(-33, 105, -133), Vector3(58, 129, -231), Vector3(-14, 125, -205)],
	}
	for tipo: String in torri:
		var base: Mesh = citta._mesh_lod("Prefab_%s_Assembled" % tipo, "_LOD2")
		var misure := base.get_aabb()
		var mesh: Mesh = citta._da_skyline(base, CIELO.PRIMA)
		for punto: Vector3 in torri[tipo]:
			var torre := MeshInstance3D.new()
			torre.name = tipo
			torre.mesh = mesh
			torre.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			torre.scale.y = punto.y / misure.size.y
			torre.position = Vector3(punto.x, -109.5, punto.z) - misure.get_center() * Vector3(1, 0, 1)
			$VistaSud.add_child(torre, true)
	citta.free()


func _modello(gruppo: Node3D, prefab: PackedScene, nome: String, p: Vector3,
		giro := 0.0, misura := 1.0) -> Node3D:
	var prop := prefab.instantiate() as Node3D
	prop.name = nome
	prop.position = p
	prop.rotation_degrees.y = giro
	prop.scale = Vector3.ONE * misura
	gruppo.add_child(prop)
	for child in prop.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(i)
			if mat == null:
				continue
			if mat.resource_name in PULITI.FOGLIE_MUSCHIO:
				mi.set_surface_override_material(i, PULITI.nascosto())
			else:
				var pulito := PULITI.pulito(mat)
				if pulito:
					mi.set_surface_override_material(i, pulito)
	return prop


func _finitura(colore: Color, ruvidita: float, mappa := "", metri := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colore
	mat.roughness = ruvidita
	if not mappa.is_empty():
		mat.albedo_texture = load(mappa)
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if metri > 0.0:
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_scale = Vector3.ONE / metri
	return mat


func _box(gruppo: Node3D, nome: String, posizione: Vector3, misura: Vector3, mat: Material, ombra := true) -> void:
	var forma := BoxMesh.new()
	forma.size = misura
	forma.material = mat
	var nodo := MeshInstance3D.new()
	nodo.name = nome
	nodo.mesh = forma
	nodo.position = posizione
	if not ombra:
		nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gruppo.add_child(nodo, true)


func _cilindro(gruppo: Node3D, nome: String, posizione: Vector3, cima: float, fondo: float,
		altezza: float, mat: Material) -> void:
	var forma := CylinderMesh.new()
	forma.top_radius = cima
	forma.bottom_radius = fondo
	forma.height = altezza
	forma.radial_segments = 24
	forma.material = mat
	var nodo := MeshInstance3D.new()
	nodo.name = nome
	nodo.mesh = forma
	nodo.position = posizione
	gruppo.add_child(nodo, true)

extends RefCounted
## Day rooms and bathroom of apartment 31C. The bedroom walls close the adjoining sides.

const TEX := "res://Game/Mappa/edifici/texture/"
const MODULI := "res://Game/Mappa/moduli/SM_OC_Interior_%s_Damp.gltf"
const KIT := "res://Overgrown/assets/SM_OC_Interior_%s_Damp.gltf"
const PIASTRELLE := preload("res://Game/Intro/piastrelle_31c.gdshader")
const LEGNO_COLORE := preload("res://Game/Intro/texture/wood_table_diff.jpg")
const LEGNO_NORMALE := preload("res://Game/Intro/texture/wood_table_nor_gl.jpg")
const LEGNO_RUVIDITA := preload("res://Game/Intro/texture/wood_table_rough.jpg")

var set_31c: Node3D
var superfici := {}


func _init(set_principale: Node3D) -> void:
	set_31c = set_principale


func costruisci(radice: Node3D) -> void:
	superfici = {
		"muro": set_31c._finitura(Color("#ded9c6"), 0.89, TEX + "intonaco.png", 1.45),
		"soffitto": set_31c._finitura(Color("#ede8dc"), 0.94, TEX + "intonaco.png", 1.7),
		"parquet": set_31c._finitura(Color("#d2b89b"), 0.63, TEX + "parquet.png", 1.4),
		"pavimento": _piastrelle(Color("#b9b1a0"), Color("#746e60"), 0.185, 0.67),
		"piastrelle": _piastrelle(Color("#4c685c"), Color("#a39b86"), 0.147, 0.39),
		"legno": set_31c._finitura(Color("#a38970"), 0.64, TEX + "legno_scuro.png", 1.0),
		"ceramica": set_31c._finitura(Color("#dfded3"), 0.31),
		"metallo": set_31c._finitura(Color("#a1a39b"), 0.29),
		"smalto": set_31c._finitura(Color("#d1cabb"), 0.54),
		"acciaio": set_31c._finitura(Color("#777b78"), 0.43),
		"gomma": set_31c._finitura(Color("#363a36"), 0.8),
		"stoffa": set_31c._finitura(Color("#798075"), 0.95),
	}
	superfici.metallo.metallic = 0.72
	superfici.acciaio.metallic = 0.55
	superfici.smalto.normal_enabled = true
	superfici.smalto.normal_texture = preload("res://Game/Atmosfera/texture_prima/Facade_Normal.png")
	superfici.smalto.normal_scale = 0.13
	superfici.smalto.uv1_triplanar = true
	superfici.smalto.uv1_scale = Vector3.ONE * 2.4
	superfici.parquet.normal_enabled = true
	superfici.parquet.normal_texture = load(TEX + "parquet_n.png")
	superfici.parquet.normal_scale = 0.45
	superfici.noce = _legno_arredo(Color("#f3e5cf"), false)
	superfici.noce_telaio = _legno_arredo(Color("#e2d6c3"), true)
	superfici.stoffa.normal_enabled = true
	superfici.stoffa.normal_texture = set_31c.TRAMA
	superfici.stoffa.normal_scale = 0.18
	var giorno := Node3D.new()
	giorno.name = "ZonaGiorno"
	radice.add_child(giorno)
	var bagno := Node3D.new()
	bagno.name = "Bagno"
	radice.add_child(bagno)
	_involucro(giorno, bagno)
	_cucina(giorno)
	_soggiorno(giorno)
	_bagno(bagno)


func _involucro(giorno: Node3D, bagno: Node3D) -> void:
	# Meter coordinates follow the 31C shell. Floor finish changes with a flush threshold.
	_box(giorno, "Parquet", Vector3(0.86, -0.115, -3.35), Vector3(6.28, 0.23, 4.4), superfici.parquet)
	_box(giorno, "PavimentoCucina", Vector3(-3.15, -0.115, -3.35), Vector3(1.74, 0.23, 4.4), superfici.pavimento)
	_box(giorno, "SogliaCucina", Vector3(-2.28, 0.0015, -3.39), Vector3(0.035, 0.003, 4.36), superfici.metallo)
	_box(giorno, "Soffitto", Vector3(0, 3.34, -3.3635), Vector3(8.2, 0.18, 4.427), superfici.soffitto)
	_box(giorno, "PareteNord", Vector3(0, 1.625, -1.2), Vector3(8.2, 3.25, 0.16), superfici.muro)
	_box(giorno, "PareteOvest", Vector3(-4, 1.625, -3.40), Vector3(0.20, 3.25, 4.40), superfici.muro)
	_box(giorno, "PareteEst", Vector3(4, 1.625, -3.40), Vector3(0.20, 3.25, 4.40), superfici.muro)
	for x in [-3.883, 3.883]:
		_box(giorno, "Battiscopa", Vector3(x, 0.049, -3.40), Vector3(0.026, 0.098, 4.26), superfici.legno)
	_box(giorno, "BattiscopaIngresso", Vector3(-0.615, 0.049, -1.282), Vector3(6.55, 0.098, 0.024), superfici.legno)
	_box(giorno, "BattiscopaIngresso", Vector3(3.63, 0.049, -1.282), Vector3(0.51, 0.098, 0.024), superfici.legno)
	_stipite(giorno, 2.40, 3.32, -1.29)
	set_31c._anta(giorno, "PortaAppartamento", Vector3(3.304, 0, -1.315), 0.886, 0.0, superfici.legno)

	_box(bagno, "Pavimento", Vector3(-2.55, -0.115, -7.775), Vector3(2.90, 0.23, 4.45), superfici.pavimento)
	_box(bagno, "Soffitto", Vector3(-2.59, 3.34, -7.8), Vector3(3.02, 0.18, 4.54), superfici.soffitto)
	_box(bagno, "PareteOvest", Vector3(-4, 1.625, -7.8), Vector3(0.20, 3.25, 4.4), superfici.muro)
	_box(bagno, "PareteSudBassa", Vector3(-2.55, 0.875, -10.005), Vector3(2.90, 1.75, 0.24), superfici.muro)
	_box(bagno, "PareteSudAlta", Vector3(-2.55, 2.945, -10.005), Vector3(2.90, 0.61, 0.24), superfici.muro)
	for x in [-3.635, -1.465]:
		_box(bagno, "Spalletta", Vector3(x, 2.195, -10.005), Vector3(0.73, 0.89, 0.24), superfici.muro)
	for x in [-3.25, -1.85]:
		_box(bagno, "Infisso", Vector3(x, 2.195, -10.0), Vector3(0.06, 0.89, 0.08), superfici.acciaio)
	for y in [1.78, 2.61]:
		_box(bagno, "Infisso", Vector3(-2.55, y, -10.0), Vector3(1.44, 0.06, 0.08), superfici.acciaio)
	var privacy: StandardMaterial3D = set_31c._finitura(Color(0.8, 0.87, 0.865, 0.94), 0.72)
	privacy.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	privacy.emission_enabled = true
	privacy.emission = Color("#aabdbd")
	privacy.emission_energy_multiplier = 0.57
	_box(bagno, "VetroSatinato", Vector3(-2.55, 2.195, -10.005), Vector3(1.35, 0.78, 0.012), privacy, false)
	_box(bagno, "MuroPortaOvest", Vector3(-3.55, 1.625, -5.6), Vector3(0.9, 3.25, 0.12), superfici.muro)
	_box(bagno, "MuroPortaEst", Vector3(-1.675, 1.625, -5.6), Vector3(1.15, 3.25, 0.12), superfici.muro)
	_box(bagno, "Sopraporta", Vector3(-2.675, 2.685, -5.6), Vector3(0.85, 1.13, 0.12), superfici.muro)
	_stipite(bagno, -3.10, -2.25, -5.6)
	set_31c._anta(bagno, "PortaBagno", Vector3(-2.27, 0, -5.546), 0.805, 96.0, superfici.legno)
	_box(bagno, "RivestimentoOvest", Vector3(-3.892, 1.025, -7.79), Vector3(0.014, 2.05, 4.19), superfici.piastrelle)
	_box(bagno, "RivestimentoEst", Vector3(-1.168, 1.025, -7.79), Vector3(0.014, 2.05, 4.19), superfici.piastrelle)
	_box(bagno, "RivestimentoSud", Vector3(-2.53, 0.857, -9.876), Vector3(2.69, 1.714, 0.019), superfici.piastrelle)


func _stipite(gruppo: Node3D, x0: float, x1: float, z: float) -> void:
	for x in [x0, x1]:
		_box(gruppo, "Stipite", Vector3(x, 1.08, z), Vector3(0.067, 2.16, 0.11), superfici.legno)
	_box(gruppo, "Traversa", Vector3((x0 + x1) * 0.5, 2.135, z), Vector3(x1 - x0 + 0.067, 0.063, 0.11), superfici.legno)


func _cucina(stanza: Node3D) -> void:
	var cucina := Node3D.new()
	cucina.name = "Cucina"
	stanza.add_child(cucina)
	var finiture := {"Plaster_Overgrown": superfici.smalto, "Steel_Overgrown": superfici.acciaio,
		"Paper": set_31c.PULITI.nascosto()}
	_frigorifero(cucina)
	_lavello_cucina(cucina)
	_modello(cucina, "KitchenRange", "Fornelli", Vector3(-3.53, 0, -4.15), 90, finiture)
	_dettagli_elettrodomestici(cucina)
	var pentola: Node3D = set_31c._modello(cucina, preload("res://Catalogo/GLB/mess_cooking_pot.glb"),
		"PentolaSullaPiastra", Vector3(-3.71, 0.956, -4.349), 20.0, 0.70)
	var etichetta := pentola.find_child("Decals", true, false) as Node3D
	if etichetta:
		etichetta.hide()
	_box(cucina, "Paraspruzzi", Vector3(-3.893, 1.215, -3.60), Vector3(0.014, 0.63, 2.53), superfici.piastrelle)
	_pensili_e_cappa(cucina)
	_luce_pensili(cucina)
	_tavolo(cucina)
	_sedia(cucina, "SediaNord", Vector3(-1.49, 0, -2.425), 173)
	_sedia(cucina, "SediaSud", Vector3(-1.33, 0, -3.89), 5)
	_apparecchia(cucina)
	var orologio := preload("res://ThirdParty/PolyHaven/wall_clock/wall_clock.gltf")
	set_31c._modello(cucina, orologio, "Orologio", Vector3(-1.72, 1.94, -5.515), 0.0)
	_plafoniera(cucina, Vector3(-1.91, 3.25, -3.37), 1.00)


func _apparecchia(cucina: Node3D) -> void:
	var tovaglia: StandardMaterial3D = set_31c._finitura(Color("#a99275"), 0.96, TEX + "moquette.png", 0.6)
	var tazza := preload("res://Catalogo/GLB/enamel_mess_mug.glb")
	for posto: Vector3 in [Vector3(-1.49, 0.771, -2.94), Vector3(-1.33, 0.771, -3.33)]:
		_box(cucina, "Tovaglietta", posto, Vector3(0.449, 0.002, 0.296), tovaglia)
		_vasca(cucina, "Piatto", posto + Vector3(-0.044, 0.001, 0), [
			Vector3(0.061, 0, 0.061), Vector3(0.086, 0.006, 0.086), Vector3(0.108, 0.022, 0.108),
			Vector3(0.106, 0.027, 0.106), Vector3(0.070, 0.014, 0.070), Vector3(0.0005, 0.012, 0.0005),
		], 2.0, superfici.ceramica)
		set_31c._modello(cucina, tazza, "Tazza", posto + Vector3(0.128, 0.001, -0.047),
			25.0 if posto.z > -3.13 else -48.0, 0.92)


func _legno_arredo(colore: Color, verticale: bool) -> StandardMaterial3D:
	var mat: StandardMaterial3D = set_31c._finitura(colore, 0.61)
	mat.albedo_texture = LEGNO_COLORE
	mat.normal_enabled = true
	mat.normal_texture = LEGNO_NORMALE
	mat.normal_scale = 0.23
	mat.roughness_texture = LEGNO_RUVIDITA
	mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	mat.metallic_specular = 0.29
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.uv1_triplanar = true
	mat.uv1_triplanar_sharpness = 6.0
	mat.uv1_scale = Vector3(2.35, 0.71, 2.35) if verticale else Vector3(0.83, 2.15, 1.82)
	return mat


func _frigorifero(cucina: Node3D) -> void:
	var frigo := Node3D.new()
	frigo.name = "Frigorifero"
	frigo.position = Vector3(-3.55, 0, -1.87)
	cucina.add_child(frigo)
	var smalto := superfici.smalto.duplicate() as StandardMaterial3D
	smalto.albedo_color = Color("#d8d3c4")
	smalto.roughness = 0.43
	var maniglie: Material = set_31c._finitura(Color("#7a7970"), 0.51)
	_smussato(frigo, "Carcassa", Vector3(-0.066, 0.912, 0), Vector3(0.558, 1.706, 0.727), 0.038, superfici.smalto)
	_smussato(frigo, "Zoccolo", Vector3(-0.045, 0.032, 0), Vector3(0.552, 0.064, 0.689), 0.013, superfici.gomma)
	for dimensioni: Vector2 in [Vector2(0.606, 1.034), Vector2(1.447, 0.62)]:
		var y := dimensioni.x
		var h := dimensioni.y
		_smussato(frigo, "GuarnizioneAnta", Vector3(0.217, y, 0), Vector3(0.024, h, 0.69), 0.010, maniglie)
		_smussato(frigo, "PortaSmalto", Vector3(0.258, y, 0), Vector3(0.089, h - 0.012, 0.696), 0.034, smalto)
	for y in [0.839, 1.259]:
		for ay in [-0.066, 0.066]:
			_smussato(frigo, "PiedeManiglia", Vector3(0.306, y + ay, 0.239), Vector3(0.026, 0.027, 0.030), 0.009, maniglie)
		_smussato(frigo, "ManigliaSagomata", Vector3(0.329, y, 0.239), Vector3(0.026, 0.171, 0.025), 0.011, maniglie)
	_smussato(frigo, "Targhetta", Vector3(0.302, 1.641, -0.219), Vector3(0.006, 0.022, 0.115), 0.0025, superfici.metallo)


func _pensili_e_cappa(cucina: Node3D) -> void:
	var pannello: Material = set_31c._finitura(Color("#c5bdac"), 0.65)
	var controbordo: Material = set_31c._finitura(Color("#8f8778"), 0.73)
	_smussato(cucina, "ScoccaPensili", Vector3(-3.732, 1.900, -3.04), Vector3(0.315, 0.568, 1.37), 0.012, controbordo)
	for z in [-2.703, -3.377]:
		_smussato(cucina, "AntaPensile", Vector3(-3.567, 1.894, z), Vector3(0.035, 0.537, 0.660), 0.012, pannello)
		_smussato(cucina, "InsettoPensile", Vector3(-3.548, 1.894, z), Vector3(0.008, 0.451, 0.574), 0.003, superfici.smalto)
		for dz in [-0.059, 0.059]:
			_smussato(cucina, "PiedeTirantePensile", Vector3(-3.532, 1.681, z + dz), Vector3(0.024, 0.019, 0.018),
				0.008, superfici.metallo)
		_smussato(cucina, "TirantePensile", Vector3(-3.515, 1.681, z), Vector3(0.024, 0.014, 0.15), 0.006, superfici.metallo)
	_smussato(cucina, "Cappa", Vector3(-3.660, 1.611, -4.15), Vector3(0.448, 0.093, 0.70), 0.019, superfici.acciaio)
	_smussato(cucina, "RaccordoCappa", Vector3(-3.755, 1.690, -4.15), Vector3(0.258, 0.112, 0.57), 0.030, superfici.acciaio)
	_smussato(cucina, "CoperturaCondottoCappa", Vector3(-3.782, 1.960, -4.15), Vector3(0.213, 0.44, 0.326), 0.015, pannello)
	_smussato(cucina, "FiltroCappa", Vector3(-3.665, 1.561, -4.15), Vector3(0.319, 0.011, 0.55), 0.004, superfici.gomma)
	for z in [-4.35, -4.27, -4.19, -4.11, -4.03, -3.95]:
		_box(cucina, "AlettaFiltroCappa", Vector3(-3.666, 1.553, z), Vector3(0.277, 0.004, 0.009), superfici.metallo)


func _lavello_cucina(cucina: Node3D) -> void:
	var lavello := Node3D.new()
	lavello.name = "Lavello"
	lavello.position = Vector3(-3.55, 0, -3.04)
	cucina.add_child(lavello)
	var laminato: Material = set_31c._finitura(Color("#718377"), 0.56)
	var acciaio: Material = superfici.metallo
	for z in [-0.682, 0.682]:
		_smussato(lavello, "Fianco", Vector3(-0.015, 0.465, z), Vector3(0.59, 0.81, 0.028), 0.008, laminato)
	_box(lavello, "Schiena", Vector3(-0.301, 0.47, 0), Vector3(0.025, 0.79, 1.37), laminato)
	_smussato(lavello, "FasciaSottoPiano", Vector3(0.285, 0.846, 0), Vector3(0.039, 0.069, 1.379), 0.008, laminato)
	_smussato(lavello, "ZoccoloRientrante", Vector3(-0.053, 0.042, 0), Vector3(0.48, 0.084, 1.38), 0.008, superfici.gomma)
	for z in [-0.35, 0.35]:
		_smussato(lavello, "Sportello", Vector3(0.289, 0.443, z), Vector3(0.035, 0.733, 0.673), 0.009, laminato)
		for dx in [-0.082, 0.082]:
			_smussato(lavello, "PiedeManiglia", Vector3(0.315, 0.754, z + dx), Vector3(0.026, 0.017, 0.018), 0.005, acciaio)
		_smussato(lavello, "Maniglia", Vector3(0.332, 0.754, z), Vector3(0.025, 0.016, 0.201), 0.006, acciaio)
	for x in [-0.264, 0.264]:
		_smussato(lavello, "LongheronePiano", Vector3(x, 0.895, 0), Vector3(0.12, 0.042, 1.422), 0.009, acciaio)
	for z in [-0.668, 0.0, 0.668]:
		_smussato(lavello, "TraversaPiano", Vector3(0, 0.894, z), Vector3(0.43, 0.038, 0.09), 0.008, acciaio)
	for z in [-0.336, 0.336]:
		_vasca(lavello, "Bacinella", Vector3(0, 0.906, z), [
			Vector3(0.247, -0.025, 0.329), Vector3(0.249, 0.011, 0.330), Vector3(0.225, 0.018, 0.303),
			Vector3(0.206, 0.004, 0.282), Vector3(0.191, -0.050, 0.268),
			Vector3(0.164, -0.132, 0.234), Vector3(0.136, -0.156, 0.203), Vector3(0.0004, -0.159, 0.0004),
		], 5.0, acciaio)
		_cil(lavello, "Scarico", Vector3(0, 0.752, z - 0.045), 0.037, 0.037, 0.008, superfici.gomma)
		_cil(lavello, "GhieraScarico", Vector3(0, 0.756, z - 0.045), 0.025, 0.025, 0.004, acciaio)
	_rubinetto(lavello, Vector3(-0.263, 0.919, 0.0), 1.05, 90.0)


func _dettagli_elettrodomestici(cucina: Node3D) -> void:
	var acciaio: Material = superfici.metallo
	var pannello := Node3D.new()
	pannello.name = "ComandiForno"
	pannello.position = Vector3(-3.148, 0.836, -4.15)
	pannello.rotation_degrees.z = -90.0
	cucina.add_child(pannello)
	_smussato(pannello, "PiastraComandi", Vector3(0, 0.005, 0), Vector3(0.103, 0.023, 0.67), 0.009, acciaio)
	for z in [-0.254, -0.125, 0.005, 0.135, 0.264]:
		_cil(pannello, "Ghiera", Vector3(0, 0.019, z), 0.032, 0.032, 0.013, superfici.acciaio)
		_cil(pannello, "Manopola", Vector3(0, 0.034, z), 0.024, 0.026, 0.026, superfici.gomma)
		_box(pannello, "IndiceManopola", Vector3(0.013, 0.048, z), Vector3(0.013, 0.003, 0.004), superfici.smalto)
	_box(cucina, "SpiaForno", Vector3(-3.123, 0.871, -3.856), Vector3(0.008, 0.012, 0.025),
		set_31c._finitura(Color("#6f3125"), 0.32))


func _luce_pensili(cucina: Node3D) -> void:
	var diffusore: StandardMaterial3D = set_31c._finitura(Color("#d9c69f"), 0.67)
	diffusore.emission_enabled = true
	diffusore.emission = Color("#f8d493")
	diffusore.emission_energy_multiplier = 1.2
	_smussato(cucina, "AttaccoLucePensile", Vector3(-3.702, 1.606, -3.015), Vector3(0.104, 0.023, 1.20), 0.008, superfici.acciaio)
	_smussato(cucina, "DiffusoreLucePensile", Vector3(-3.696, 1.592, -3.015), Vector3(0.075, 0.01, 1.17), 0.004, diffusore)
	var luce := SpotLight3D.new()
	luce.name = "LucePensile"
	luce.position = Vector3(-3.64, 1.565, -3.015)
	luce.rotation_degrees = Vector3(-74, -73, 0)
	luce.light_color = Color("#ffe1b8")
	luce.light_energy = 0.46
	luce.spot_range = 1.7
	luce.spot_angle = 58.0
	cucina.add_child(luce)


func _tavolo(cucina: Node3D) -> void:
	var tavolo := Node3D.new()
	tavolo.name = "Tavolo"
	tavolo.position = Vector3(-1.39, 0, -3.13)
	cucina.add_child(tavolo)
	var piano := _smussato(tavolo, "PianoMassello", Vector3(0, 0.750, 0), Vector3(1.52, 0.118, 0.85), 0.057, superfici.noce)
	piano.scale.y = 0.339
	for x in [-1.0, 1.0]:
		_smussato(tavolo, "FasciaCorta", Vector3(0.597 * x, 0.691, 0), Vector3(0.031, 0.079, 0.621),
			0.007, superfici.noce)
		for z in [-1.0, 1.0]:
			var piede := Vector3(0.655 * x, 0.01, 0.354 * z)
			var innesto := Vector3(0.597 * x, 0.734, 0.307 * z)
			_stelo_legno(tavolo, "GambaRastremata", piede, innesto, Vector2(0.017, 0.030))
			_smussato(tavolo, "Feltro", piede - Vector3.UP * 0.006, Vector3(0.033, 0.008, 0.033), 0.003, superfici.gomma)
	for z in [-0.307, 0.307]:
		_smussato(tavolo, "FasciaLunga", Vector3(0, 0.691, z), Vector3(1.193, 0.079, 0.031), 0.007, superfici.noce)


func _sedia(gruppo: Node3D, nome: String, p: Vector3, yaw: float) -> void:
	var sedia := Node3D.new()
	sedia.name = nome
	sedia.position = p
	sedia.rotation_degrees.y = yaw
	gruppo.add_child(sedia)
	for x in [-1.0, 1.0]:
		var piede_fronte := Vector3(0.189 * x, 0.009, 0.198)
		var piede_retro := Vector3(0.190 * x, 0.009, -0.224)
		_stelo_legno(sedia, "GambaAnteriore", piede_fronte, Vector3(0.166 * x, 0.439, 0.167), Vector2(0.014, 0.023))
		var snodo := Vector3(0.166 * x, 0.443, -0.147)
		_stelo_legno(sedia, "GambaPosteriore", piede_retro, snodo, Vector2(0.016, 0.024))
		_stelo_legno(sedia, "MontanteInclinato", snodo - Vector3.UP * 0.014, Vector3(0.178 * x, 0.867, -0.219),
			Vector2(0.024, 0.020))
		_smussato(sedia, "TraversaLaterale", Vector3(0.173 * x, 0.209, -0.002), Vector3(0.027, 0.031, 0.369),
			0.006, superfici.noce)
		for piede: Vector3 in [piede_fronte, piede_retro]:
			_smussato(sedia, "Pattino", piede - Vector3.UP * 0.005, Vector3(0.029, 0.008, 0.030),
				0.003, superfici.gomma)
	var sedile := _smussato(sedia, "TelaioSedile", Vector3(0, 0.444, 0.005), Vector3(0.42, 0.091, 0.427),
		0.043, superfici.noce)
	sedile.scale.y = 0.47
	var imbottitura := _smussato(sedia, "SedutaTessile", Vector3(0, 0.479, 0.013), Vector3(0.382, 0.096, 0.382),
		0.046, superfici.stoffa)
	imbottitura.scale.y = 0.53
	var schiena := _smussato(sedia, "SchienaleSagomato", Vector3(0, 0.782, -0.214), Vector3(0.383, 0.179, 0.092),
		0.043, superfici.noce)
	schiena.scale.z = 0.54
	schiena.rotation_degrees.x = -10.0
	for x in [-0.148, 0.148]:
		var tappo := _cil(sedia, "TappoIncastroSchienale", Vector3(x, 0.81, -0.237), 0.010, 0.010, 0.003,
			superfici.noce_telaio)
		tappo.rotation_degrees.x = 80.0


func _stelo_legno(gruppo: Node3D, nome: String, piede: Vector3, testa: Vector3, raggi: Vector2) -> void:
	var h := piede.distance_to(testa)
	var r0 := raggi.x
	var r1 := raggi.y
	var stelo := _vasca(gruppo, nome, piede, [
		Vector3(0.0002, 0.001, 0.0002), Vector3(r0 * 0.86, 0.0, r0 * 0.86), Vector3(r0, 0.007, r0),
		Vector3(r1, h - 0.009, r1), Vector3(r1 * 0.92, h, r1 * 0.92), Vector3(0.0002, h, 0.0002),
	], 4.5, superfici.noce_telaio)
	stelo.quaternion = Quaternion(Vector3.UP, piede.direction_to(testa))


func _soggiorno(stanza: Node3D) -> void:
	var salotto := Node3D.new()
	salotto.name = "Soggiorno"
	stanza.add_child(salotto)
	_divano(salotto)
	_tavolino(salotto)
	_libreria(salotto)
	_box(salotto, "Tappeto", Vector3(2.54, 0.004, -3.79), Vector3(1.65, 0.008, 1.50),
		set_31c._finitura(Color("#937f6d"), 0.95, TEX + "moquette.png", 0.55))
	_box(salotto, "BaseMobileTV", Vector3(0.35, 0.04, -3.77), Vector3(0.515, 0.08, 1.52), superfici.acciaio)
	_box(salotto, "MobileTV", Vector3(0.35, 0.272, -3.77), Vector3(0.63, 0.385, 1.61), superfici.legno)
	_box(salotto, "PianoTV", Vector3(0.35, 0.482, -3.77), Vector3(0.69, 0.035, 1.65), superfici.legno)
	for z in [-4.10, -3.44]:
		_box(salotto, "AntaMobileTV", Vector3(0.681, 0.28, z), Vector3(0.031, 0.335, 0.625), superfici.legno)
		_box(salotto, "TiranteMobileTV", Vector3(0.709, 0.373, z), Vector3(0.027, 0.024, 0.12), superfici.metallo)
	_televisore(salotto)
	var diario := preload("res://ThirdParty/PolyHaven/binder_notebook/binder_notebook.gltf")
	var rivista: Node3D = set_31c._modello(salotto, diario, "Rivista", Vector3(2.11, 0.427, -3.84), 89.0, 0.66)
	rivista.get_node("binder_notebook_closed").hide()
	_plafoniera(salotto, Vector3(2.32, 3.25, -3.71), 0.88)


func _tavolino(stanza: Node3D) -> void:
	var tavolino := Node3D.new()
	tavolino.name = "Tavolino"
	tavolino.position = Vector3(2.11, 0.008, -3.79)
	stanza.add_child(tavolino)
	_smussato(tavolino, "PianoImpiallacciato", Vector3(0, 0.393, 0), Vector3(0.55, 0.052, 1.04), 0.024, superfici.noce)
	for x in [-0.205, 0.205]:
		for z in [-0.438, 0.438]:
			_smussato(tavolino, "Gamba", Vector3(x, 0.187, z), Vector3(0.048, 0.374, 0.048), 0.008, superfici.noce_telaio)
		_smussato(tavolino, "TraversaLunga", Vector3(x, 0.346, 0), Vector3(0.025, 0.067, 0.909), 0.008, superfici.legno)
	_smussato(tavolino, "RipianoRiviste", Vector3(0, 0.143, 0), Vector3(0.427, 0.025, 0.875), 0.009, superfici.legno)


func _televisore(stanza: Node3D) -> void:
	var tv := Node3D.new()
	tv.name = "Televisore"
	tv.position = Vector3(0.385, 0.50, -3.78)
	tv.rotation_degrees.y = 90.0
	stanza.add_child(tv)
	var involucro: Material = set_31c._finitura(Color("#494b46"), 0.71)
	var plastica: Material = set_31c._finitura(Color("#68685d"), 0.62)
	var schermo: Material = set_31c._finitura(Color("#343c3a"), 0.29)
	_smussato(tv, "Piedistallo", Vector3(0, 0.023, 0.012), Vector3(0.49, 0.046, 0.37), 0.016, superfici.gomma)
	_smussato(tv, "GuscioCRT", Vector3(0, 0.258, -0.052), Vector3(0.59, 0.438, 0.47), 0.072, involucro)
	_smussato(tv, "CorniceAnteriore", Vector3(0, 0.251, 0.177), Vector3(0.606, 0.423, 0.095), 0.037, plastica)
	_smussato(tv, "GuarnizioneSchermo", Vector3(-0.053, 0.264, 0.221), Vector3(0.474, 0.341, 0.034), 0.016, superfici.gomma)
	_smussato(tv, "VetroCRT", Vector3(-0.053, 0.264, 0.24), Vector3(0.437, 0.303, 0.035), 0.017, schermo)
	for i in 9:
		_box(tv, "FeritoiaAltoparlante", Vector3(0.234, 0.338 - i * 0.014, 0.224),
			Vector3(0.078, 0.004, 0.005), superfici.gomma)
	for x in [0.211, 0.257]:
		_smussato(tv, "TastoCRT", Vector3(x, 0.142, 0.227), Vector3(0.029, 0.022, 0.017), 0.006, superfici.gomma)
	_box(tv, "LogoCRT", Vector3(-0.055, 0.084, 0.224), Vector3(0.097, 0.012, 0.004), superfici.metallo)


func _divano(salotto: Node3D) -> void:
	var divano := Node3D.new()
	divano.name = "Divano"
	divano.position = Vector3(3.36, 0, -3.78)
	divano.rotation_degrees.y = -90
	salotto.add_child(divano)
	var cuscini: StandardMaterial3D = superfici.stoffa.duplicate()
	cuscini.albedo_color = Color("#93927f")
	_smussato(divano, "TelaioImbottito", Vector3(0, 0.239, 0), Vector3(1.84, 0.29, 0.82), 0.062, superfici.stoffa)
	_smussato(divano, "Schienale", Vector3(0, 0.57, -0.301), Vector3(1.82, 0.67, 0.207), 0.075, superfici.stoffa)
	for x in [-0.823, 0.823]:
		_smussato(divano, "Bracciolo", Vector3(x, 0.447, 0), Vector3(0.218, 0.46, 0.83), 0.077, superfici.stoffa)
		for z in [-0.28, 0.28]:
			_smussato(divano, "PiedeLegno", Vector3(x, 0.048, z), Vector3(0.084, 0.096, 0.08), 0.012, superfici.legno)
	for x in [-0.357, 0.357]:
		_smussato(divano, "Seduta", Vector3(x, 0.410, 0.065), Vector3(0.696, 0.16, 0.64), 0.067, cuscini)
		var cus := _smussato(divano, "CuscinoSchienale", Vector3(x, 0.655, -0.186), Vector3(0.67, 0.43, 0.19), 0.078, cuscini)
		cus.rotation_degrees.x = -11
	var stoffa_calda := cuscini.duplicate() as StandardMaterial3D
	stoffa_calda.albedo_color = Color("#b98f6a")
	var cuscino := _smussato(divano, "CuscinoSciolto", Vector3(0.50, 0.63, -0.037), Vector3(0.285, 0.296, 0.11), 0.052, stoffa_calda)
	cuscino.rotation_degrees = Vector3(-14, -12, -19)


func _libreria(salotto: Node3D) -> void:
	var libreria := Node3D.new()
	libreria.name = "Libreria"
	libreria.position = Vector3(3.70, 0, -1.99)
	libreria.rotation_degrees.y = -90
	salotto.add_child(libreria)
	for x in [-0.564, 0.564]:
		_smussato(libreria, "FiancoImpiallacciato", Vector3(x, 0.94, 0), Vector3(0.043, 1.88, 0.335), 0.010, superfici.noce_telaio)
	_box(libreria, "Schiena", Vector3(0, 0.98, -0.158), Vector3(1.086, 1.78, 0.022), superfici.legno)
	_smussato(libreria, "Zoccolo", Vector3(0, 0.056, 0), Vector3(1.10, 0.112, 0.27), 0.008, superfici.legno)
	for y in [0.135, 0.555, 0.975, 1.395, 1.866]:
		_smussato(libreria, "Ripiano", Vector3(0, y, 0), Vector3(1.108, 0.036, 0.335), 0.009, superfici.noce)
	var colori := [Color("#745447"), Color("#656f68"), Color("#9d8b67"), Color("#344c59"), Color("#886754")]
	var tele: Array[Material] = []
	for colore: Color in colori:
		tele.append(set_31c._finitura(colore, 0.8))
	var carta: Material = set_31c._finitura(Color("#c5b79b"), 0.93)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3103
	for ripiano in range(4):
		var cima := 0.153 + ripiano * 0.42
		var x := -0.498 if ripiano != 1 else 0.061
		var quanti := [8, 5, 9, 7]
		for i in quanti[ripiano]:
			var spessore := rng.randf_range(0.041, 0.082)
			var altezza := rng.randf_range(0.17, 0.30)
			var d := rng.randf_range(0.145, 0.23)
			var z := -0.122 + d * 0.5
			var p := Vector3(x + spessore * 0.5, cima + altezza * 0.5, z)
			var libro := _smussato(libreria, "Rilegatura", p, Vector3(spessore, altezza, d), 0.007, tele[(ripiano + i) % tele.size()])
			_box(libro, "TaglioPagine", Vector3(0, 0.002, -d * 0.488), Vector3(spessore * 0.79, altezza * 0.9, 0.006), carta)
			if i % 3 != 1:
				_box(libro, "FregioDorso", Vector3(0, altezza * 0.24, d * 0.5), Vector3(spessore * 0.50, 0.009, 0.002), carta)
			x += spessore + 0.004
		if ripiano == 0:
			_smussato(libreria, "ScatolaCartone", Vector3(0.355, cima + 0.068, 0.003),
				Vector3(0.255, 0.136, 0.265), 0.009, tele[2])
			_smussato(libreria, "CoperchioScatola", Vector3(0.355, cima + 0.135, 0.003),
				Vector3(0.265, 0.026, 0.275), 0.008, tele[4])
		elif ripiano < 3:
			var sx := -0.27 if ripiano == 1 else 0.35
			for numero in 3:
				var volume := _smussato(libreria, "VolumeInPila", Vector3(sx, cima + 0.015 + numero * 0.03, 0.027),
					Vector3(0.247 - numero * 0.012, 0.03, 0.184), 0.005, tele[(numero + ripiano) % tele.size()])
				volume.rotation_degrees.y = [4, -1, 7][numero]
				_box(volume, "PaginePila", Vector3(0, 0, 0.091), Vector3(0.228 - numero * 0.012, 0.02, 0.005), carta)


func _bagno(bagno: Node3D) -> void:
	var ceramica: Material = superfici.ceramica
	var metallo: Material = superfici.metallo
	# Profiles progress up the outer shell, over the rounded lip and down into the well.
	_vasca(bagno, "Vasca", Vector3(-3.39, 0, -8.79), [
		Vector3(0.36, 0.00, 0.85), Vector3(0.40, 0.08, 0.91), Vector3(0.44, 0.51, 0.95),
		Vector3(0.44, 0.555, 0.95), Vector3(0.40, 0.57, 0.91), Vector3(0.366, 0.55, 0.87),
		Vector3(0.33, 0.45, 0.80), Vector3(0.255, 0.16, 0.685), Vector3(0.03, 0.13, 0.04),
		Vector3(0.0005, 0.13, 0.0005),
	], 4.0, ceramica)
	_cil(bagno, "ScaricoVasca", Vector3(-3.39, 0.148, -8.79), 0.035, 0.035, 0.014, metallo)
	_rubinetto(bagno, Vector3(-3.39, 0.569, -9.68), 1.0, 0.0)
	var mobile := Node3D.new()
	mobile.name = "MobileLavabo"
	mobile.position = Vector3(-1.478, 0, -7.32)
	bagno.add_child(mobile)
	_smussato(mobile, "Zoccolo", Vector3(0.021, 0.04, 0), Vector3(0.5, 0.08, 0.66),
		0.007, superfici.noce_telaio)
	_smussato(mobile, "Carcassa", Vector3(0, 0.415, 0), Vector3(0.576, 0.675, 0.72),
		0.012, superfici.noce_telaio)
	_smussato(mobile, "TopSigillato", Vector3(0, 0.751, 0), Vector3(0.596, 0.036, 0.752),
		0.012, superfici.noce)
	for frontale: Vector2 in [Vector2(0.29, 0.37), Vector2(0.603, 0.236)]:
		_smussato(mobile, "FrontaleMobile", Vector3(-0.293, frontale.x, 0), Vector3(0.027, frontale.y, 0.681),
			0.009, superfici.noce)
		for z in [-0.057, 0.057]:
			_smussato(mobile, "AttaccoTirante", Vector3(-0.313, frontale.x + 0.02, z), Vector3(0.024, 0.018, 0.018),
				0.007, metallo)
		_smussato(mobile, "Tirante", Vector3(-0.329, frontale.x + 0.02, 0), Vector3(0.017, 0.017, 0.146),
			0.007, metallo)
	_vasca(bagno, "Lavabo", Vector3(-1.49, 0.77, -7.32), [
		Vector3(0.26, 0.00, 0.33), Vector3(0.315, 0.090, 0.388), Vector3(0.312, 0.118, 0.385),
		Vector3(0.27, 0.128, 0.329), Vector3(0.24, 0.102, 0.29), Vector3(0.155, 0.029, 0.18),
		Vector3(0.0005, 0.012, 0.0005),
	], 3.1, ceramica)
	_rubinetto(bagno, Vector3(-1.205, 0.884, -7.32), 0.57, -90.0)
	var specchio: StandardMaterial3D = set_31c._finitura(Color("#b8c0bd"), 0.08)
	specchio.metallic = 0.9
	_box(bagno, "CorniceSpecchio", Vector3(-1.183, 1.54, -7.32), Vector3(0.045, 0.69, 0.65), superfici.legno)
	_box(bagno, "Specchio", Vector3(-1.21, 1.54, -7.32), Vector3(0.018, 0.62, 0.58), specchio)
	_box(bagno, "AppliqueSpecchio", Vector3(-1.23, 1.963, -7.32), Vector3(0.145, 0.07, 0.43), ceramica)
	_cil(bagno, "PiedeWC", Vector3(-3.42, 0.17, -6.33), 0.14, 0.19, 0.34, ceramica)
	_vasca(bagno, "TazzaWC", Vector3(-3.39, 0.26, -6.33), [
		Vector3(0.14, 0.0, 0.14), Vector3(0.28, 0.12, 0.195), Vector3(0.294, 0.19, 0.197),
		Vector3(0.264, 0.206, 0.172), Vector3(0.224, 0.185, 0.144), Vector3(0.105, 0.044, 0.09),
		Vector3(0.0005, 0.03, 0.0005),
	], 2.1, ceramica)
	_box(bagno, "CassettaWC", Vector3(-3.75, 0.62, -6.33), Vector3(0.23, 0.39, 0.41), ceramica)
	_box(bagno, "AttaccoCassetta", Vector3(-3.819, 0.604, -6.33), Vector3(0.164, 0.24, 0.264), ceramica)
	var condotto := _cil(bagno, "CondottoScaricoWC", Vector3(-3.645, 0.395, -6.33), 0.048, 0.048, 0.173, ceramica)
	condotto.rotation_degrees.z = 72.0
	_box(bagno, "CoperchioCassetta", Vector3(-3.75, 0.825, -6.33), Vector3(0.25, 0.034, 0.435), ceramica)
	_cil(bagno, "PulsanteWC", Vector3(-3.75, 0.851, -6.33), 0.026, 0.027, 0.020, metallo)
	_accessori_bagno(bagno)
	var riflessi := ReflectionProbe.new()
	riflessi.name = "RiflessiBagno"
	riflessi.position = Vector3(-2.55, 1.62, -7.8)
	riflessi.size = Vector3(2.88, 3.23, 4.39)
	riflessi.interior = true
	riflessi.box_projection = true
	riflessi.intensity = 0.66
	bagno.add_child(riflessi)
	_plafoniera(bagno, Vector3(-2.53, 3.25, -7.29), 0.82)


func _accessori_bagno(bagno: Node3D) -> void:
	var acciaio: Material = superfici.metallo
	var tessuto := superfici.stoffa.duplicate() as StandardMaterial3D
	tessuto.albedo_color = Color("#b5a687")
	var tessuto_2 := tessuto.duplicate() as StandardMaterial3D
	tessuto_2.albedo_color = Color("#758785")
	var barra := _cil(bagno, "Portasciugamani", Vector3(-1.237, 1.19, -8.65), 0.012, 0.012, 0.77, acciaio)
	barra.rotation_degrees.x = 90
	for z in [-8.98, -8.32]:
		_smussato(bagno, "AncoraggioPortasciugamani", Vector3(-1.207, 1.19, z), Vector3(0.095, 0.044, 0.05), 0.01, acciaio)
	_smussato(bagno, "AsciugamanoPiegato", Vector3(-1.253, 1.004, -8.74), Vector3(0.035, 0.397, 0.34), 0.016, tessuto)
	_smussato(bagno, "BordoAsciugamano", Vector3(-1.276, 0.84, -8.74), Vector3(0.012, 0.042, 0.324), 0.005, tessuto_2)
	_smussato(bagno, "MensolaDaBagno", Vector3(-1.235, 0.977, -7.91), Vector3(0.166, 0.028, 0.46), 0.012, superfici.legno)
	var vetro: Material = set_31c._finitura(Color("#698275"), 0.35)
	_cil(bagno, "FlaconeSapone", Vector3(-1.257, 1.05, -7.98), 0.027, 0.044, 0.118, vetro)
	_cil(bagno, "TappoSapone", Vector3(-1.257, 1.124, -7.98), 0.023, 0.023, 0.031, superfici.smalto)
	_smussato(bagno, "Portasapone", Vector3(-1.25, 1.0, -7.80), Vector3(0.083, 0.018, 0.115), 0.008, superfici.ceramica)
	_smussato(bagno, "Saponetta", Vector3(-1.25, 1.016, -7.80), Vector3(0.057, 0.029, 0.082), 0.013, tessuto)
	_smussato(bagno, "TappetinoVasca", Vector3(-2.54, 0.008, -8.69), Vector3(0.55, 0.016, 0.89), 0.007, tessuto_2)
	for zn in [-9.075, -8.305]:
		_smussato(bagno, "BordoTappetino", Vector3(-2.54, 0.016, zn), Vector3(0.49, 0.003, 0.020), 0.001, tessuto)
	var carta: Material = set_31c._finitura(Color("#e4ddc9"), 0.96)
	_smussato(bagno, "Portarotolo", Vector3(-3.879, 0.70, -6.78), Vector3(0.036, 0.078, 0.137), 0.008, acciaio)
	var rotolo := _cil(bagno, "Rotolo", Vector3(-3.807, 0.70, -6.78), 0.053, 0.053, 0.108, carta)
	rotolo.rotation_degrees.x = 90
	_smussato(bagno, "LemboCarta", Vector3(-3.752, 0.647, -6.78), Vector3(0.004, 0.10, 0.096), 0.001, carta)
	_box(bagno, "RosettaDoccia", Vector3(-3.882, 1.115, -9.37), Vector3(0.026, 0.074, 0.074), acciaio)
	_box(bagno, "PiastraSupportoDoccia", Vector3(-3.883, 1.695, -9.39), Vector3(0.025, 0.12, 0.075), acciaio)
	_tubo(bagno, "FlessibileDoccia", [
		Vector3(-3.854, 1.115, -9.37), Vector3(-3.836, 0.964, -9.358),
		Vector3(-3.827, 0.916, -9.275), Vector3(-3.821, 0.963, -9.188),
		Vector3(-3.821, 1.15, -9.193), Vector3(-3.826, 1.44, -9.254), Vector3(-3.832, 1.66, -9.324),
	], 0.009, acciaio)
	var doccia := _cil(bagno, "ManicoDoccia", Vector3(-3.827, 1.706, -9.338), 0.018, 0.013, 0.13, acciaio)
	doccia.rotation_degrees.x = -10.0
	var testa := _cil(bagno, "TestaDoccia", Vector3(-3.802, 1.783, -9.353), 0.041, 0.037, 0.032, acciaio)
	testa.rotation_degrees.z = 61.0


func _tubo(gruppo: Node3D, nome: String, punti: Array, raggio: float, mat: Material) -> void:
	for i in range(punti.size() - 1):
		var a: Vector3 = punti[i]
		var b: Vector3 = punti[i + 1]
		var segmento := _cil(gruppo, nome, (a + b) * 0.5, raggio, raggio, a.distance_to(b) + raggio, mat)
		segmento.quaternion = Quaternion(Vector3.UP, a.direction_to(b))


func _rubinetto(gruppo: Node3D, p: Vector3, scala: float, yaw: float) -> void:
	var rubinetto := Node3D.new()
	rubinetto.name = "Rubinetto"
	rubinetto.position = p
	rubinetto.rotation_degrees.y = yaw
	rubinetto.scale = Vector3.ONE * scala
	gruppo.add_child(rubinetto, true)
	_cil(rubinetto, "Rosetta", Vector3(0, 0.013, 0), 0.038, 0.039, 0.026, superfici.metallo)
	_cil(rubinetto, "Stelo", Vector3(0, 0.071, 0), 0.021, 0.025, 0.112, superfici.metallo)
	_box(rubinetto, "Bocca", Vector3(0, 0.114, 0.095), Vector3(0.038, 0.030, 0.19), superfici.metallo)
	_cil(rubinetto, "Rompigetto", Vector3(0, 0.083, 0.18), 0.019, 0.019, 0.038, superfici.metallo)
	_box(rubinetto, "Leva", Vector3(0, 0.14, -0.023), Vector3(0.031, 0.014, 0.087), superfici.metallo)


func _vasca(gruppo: Node3D, nome: String, p: Vector3, profilo: Array, squadratura: float,
		mat: Material) -> MeshInstance3D:
	const LATI := 48
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for anello: Vector3 in profilo:
		for i in LATI:
			var a := i * TAU / LATI
			var x := cos(a)
			var z := sin(a)
			s.add_vertex(Vector3(anello.x * signf(x) * pow(absf(x), 2.0 / squadratura), anello.y,
				anello.z * signf(z) * pow(absf(z), 2.0 / squadratura)))
	for r in range(profilo.size() - 1):
		for i in LATI:
			var a := r * LATI + i
			var b := r * LATI + (i + 1) % LATI
			for indice in [a, b, a + LATI, b, b + LATI, a + LATI]:
				s.add_index(indice)
	s.generate_normals()
	var nodo := MeshInstance3D.new()
	nodo.name = nome
	nodo.mesh = s.commit()
	nodo.position = p
	nodo.material_override = mat
	gruppo.add_child(nodo)
	return nodo


func _plafoniera(gruppo: Node3D, p: Vector3, energia: float) -> void:
	var diffusore: StandardMaterial3D = set_31c._finitura(Color("#eae1c9"), 0.56)
	diffusore.emission_enabled = true
	diffusore.emission = Color("#ffe1b7")
	diffusore.emission_energy_multiplier = 1.0
	_cil(gruppo, "AttaccoPlafoniera", p - Vector3.UP * 0.021, 0.218, 0.218, 0.042, superfici.legno)
	_cil(gruppo, "Plafoniera", p - Vector3.UP * 0.067, 0.206, 0.168, 0.063, diffusore)
	var luce := OmniLight3D.new()
	luce.name = "LucePlafoniera"
	luce.position = p - Vector3.UP * 0.21
	luce.light_color = Color("#ffe0bb")
	luce.light_energy = energia
	luce.omni_range = 5.5
	luce.shadow_enabled = true
	luce.shadow_bias = 0.04
	luce.shadow_normal_bias = 0.32
	gruppo.add_child(luce, true)


func _modello(gruppo: Node3D, asset: String, nome: String, p: Vector3, giro: float, finiture: Dictionary) -> void:
	var percorso := MODULI % asset
	if not ResourceLoader.exists(percorso, "PackedScene"):
		percorso = KIT % asset
	var modello: Node3D = set_31c._modello(gruppo, load(percorso), nome, p, giro)
	for mi: MeshInstance3D in modello.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(i)
			if mat and finiture.has(mat.resource_name):
				mi.set_surface_override_material(i, finiture[mat.resource_name])


func _box(gruppo: Node3D, nome: String, p: Vector3, misura: Vector3, mat: Material, ombra := true) -> void:
	set_31c._box(gruppo, nome, p, misura, mat, ombra)


func _cil(gruppo: Node3D, nome: String, p: Vector3, sopra: float, sotto: float, h: float,
		mat: Material) -> MeshInstance3D:
	set_31c._cilindro(gruppo, nome, p, sopra, sotto, h, mat)
	return gruppo.get_child(-1) as MeshInstance3D


func _piastrelle(smalto: Color, stucco: Color, lato: float, ruvidita: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = PIASTRELLE
	mat.set_shader_parameter("smalto", smalto)
	mat.set_shader_parameter("stucco", stucco)
	mat.set_shader_parameter("lato", lato)
	mat.set_shader_parameter("ruvidita", ruvidita)
	return mat


func _smussato(gruppo: Node3D, nome: String, posizione: Vector3, misura: Vector3, raggio: float,
		mat: Material) -> MeshInstance3D:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seme := misura * 0.5
	var interno := seme - Vector3.ONE * raggio
	var offset := 0
	for n: Vector3 in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var u := Vector3.RIGHT if absf(n.x) < 0.5 else Vector3.FORWARD
		var v := u.cross(n)
		var mezze := Vector2(u.abs().dot(seme), v.abs().dot(seme))
		var colonne := _campioni(mezze.x, raggio)
		var righe := _campioni(mezze.y, raggio)
		var larghezza := colonne.size()
		for y: float in righe:
			for x: float in colonne:
				var punto := n * n.abs().dot(seme) + u * x + v * y
				var appoggio := punto.clamp(-interno, interno)
				var normale := (punto - appoggio).normalized()
				s.set_normal(normale)
				s.set_uv(Vector2(x, y) + Vector2(0.5, 0.5))
				s.add_vertex(appoggio + normale * raggio)
		for r in range(righe.size() - 1):
			for c in range(larghezza - 1):
				var a := offset + r * larghezza + c
				for indice in [a, a + 1, a + larghezza, a + 1, a + larghezza + 1, a + larghezza]:
					s.add_index(indice)
		offset += colonne.size() * righe.size()
	s.generate_tangents()
	var nodo := MeshInstance3D.new()
	nodo.name = nome
	nodo.mesh = s.commit()
	nodo.position = posizione
	nodo.material_override = mat
	gruppo.add_child(nodo, true)
	return nodo


func _campioni(meta: float, bordo: float) -> PackedFloat32Array:
	return PackedFloat32Array([-meta, -meta + bordo * 0.3, -meta + bordo * 0.62, -meta + bordo,
		meta - bordo, meta - bordo * 0.62, meta - bordo * 0.3, meta])

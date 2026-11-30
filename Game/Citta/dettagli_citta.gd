extends RefCounted
## Dettagli che riempiono gli spazi aperti di Calder Square nelle due epoche.
##
## PRIMA   la piazza è un parco urbano con aiuole, alberi giovani, panchine e chioschi, trasformato in
##         centro di evacuazione: container dei rifornimenti, il carro armato, la torretta, il posto militare
##         coi sacchi; auto parcheggiate e il camion del convoglio North Transfer su Calder Road.
## DOPO    gli alberi sono cresciuti e hanno sfondato le aiuole, l'erba e le felci coprono il selciato, pozze,
##         carcasse d'auto, macerie, bidoni rovesciati.
## Restano liberi il percorso principale, la fuga verso la Line 2, le tappe delle ronde e i pascoli
## (le prove percorso_citta, prova_creature_citta e prova_animali_citta lo verificano).

const PRIMA := 0
const DOPO := 1
const COMUNE := -1
const C := preload("res://Game/Citta/pianta_citta.gd")


static func costruisci(l: Node3D) -> void:
	var k = l.k
	_piazza(k)
	_calder_road(k)
	_viale(k)
	_cortile(k)
	_tappeto_dopo(k)
	_selvatico(k)
	_prima_affollato(k)


## Aiuola rialzata 2,6 × 2,6 m con l'albero: giovane e potato nel Prima, enorme nel Dopo (le radici hanno
## spaccato il cordolo da un lato).
static func _aiuola(k, centro: Vector3, albero: String, yaw: float, scala_dopo := .85) -> void:
	var pietra_p: Material = k.pbr("concrete_wall_006", Color("#b8b0a0"), 1.2, .6)
	var pietra_d: Material = k.pbr("concrete_wall_006", Color("#6d6a60"), 1.2, 1.9)
	var terra: Material = k.colore(Color("#3a2f24"), 1.0)
	for ep in [PRIMA, DOPO]:
		var m: Material = pietra_p if ep == PRIMA else pietra_d
		for lato in [[-1.3, -1.1, -1.3, 1.3], [1.1, 1.3, -1.3, 1.3], [-1.1, 1.1, -1.3, -1.1], [-1.1, 1.1, 1.1, 1.3]]:
			# Nel Dopo un lato è spaccato dalle radici (più basso).
			var alto := .48 if ep == PRIMA or lato[2] > 0 else .2
			k.blocco(centro.x + lato[0], centro.z + lato[2], centro.x + lato[1], centro.z + lato[3], 0.0, alto, m, ep, false)
		k.blocco(centro.x - 1.1, centro.z - 1.1, centro.x + 1.1, centro.z + 1.1, 0.0, .4, terra, ep, false)
	k.muro(centro.x - 1.3, centro.z - 1.3, centro.x + 1.3, centro.z + 1.3, 0.0, .48)
	k.kit(albero, centro + Vector3(0, .4, 0), yaw, PRIMA, false, Vector3.ONE * .34, 120.0)
	k.ph("shrub_0%d" % (1 + int(absf(centro.x)) % 3), centro + Vector3(.6, .4, .5), yaw * 2.0, PRIMA, false, .9)
	k.kit(albero, centro, yaw + 25.0, DOPO, false, Vector3.ONE * scala_dopo, 160.0)
	k.kit("Vegetation_SwordFern_Mature", centro + Vector3(-.4, .4, .3), yaw, DOPO, false, Vector3.ONE * 1.3)
	k.scatola(centro + Vector3(0, 1.5, 0), Vector3(.6, 3.0, .6), null, COMUNE)


# --- Piazza -----------------------------------------------------------------------------------------

static func _piazza(k) -> void:
	# Aiuole con gli alberi: la corona attorno al monumento e i filari sui lati lunghi.
	for a in [[Vector3(-12, 0, -108), "Vegetation_RainTree_Mature"], [Vector3(12, 0, -92), "Vegetation_RainTree_Mature"],
			[Vector3(-24, 0, -104), "Vegetation_Willow_Mature"], [Vector3(-58, 0, -84), "Vegetation_RainTree_Mature"],
			[Vector3(-58, 0, -96), "Vegetation_Banyan_Mature"], [Vector3(-58, 0, -112), "Vegetation_RainTree_Mature"],
			[Vector3(-38, 0, -139), "Vegetation_RainTree_Mature"], [Vector3(-48, 0, -139), "Vegetation_Willow_Mature"],
			[Vector3(10, 0, -138.4), "Vegetation_RainTree_Mature"], [Vector3(36, 0, -139), "Vegetation_RainTree_Mature"],
			[Vector3(58, 0, -134), "Vegetation_Willow_Mature"], [Vector3(20, 0, -82), "Vegetation_RainTree_Mature"]]:
		_aiuola(k, a[0], a[1], a[0].x * 7.0 + a[0].z, .62 if a[1] == "Vegetation_Banyan_Mature" else .82)
	# Panchine attorno alle aiuole, cestini, colonnine e lampioni a corona.
	for b in [[Vector3(-12, 0, -105.6), 180.0], [Vector3(12, 0, -89.6), 180.0], [Vector3(-24, 0, -101.6), 180.0],
			[Vector3(-55.6, 0, -84), 90.0], [Vector3(-55.6, 0, -112), 90.0], [Vector3(-38, 0, -136.6), 0.0]]:
		k.coppia("City_Bench", b[0], b[1])
	for p in [Vector3(-9, 0, -110.5), Vector3(14.5, 0, -94.5), Vector3(-27, 0, -106.5), Vector3(-56, 0, -100.5)]:
		k.coppia("City_TrashBin", p, p.x * 9.0, true)
	for x in [-6.0, -3.0, 3.0, 6.0]:
		k.kit("Street_BollardSteel_Overgrown", Vector3(x, 0, -77.2), 0, COMUNE)
	for p in [Vector3(-20, 0, -120), Vector3(-44, 0, -79.5)]:
		k.coppia("City_StreetLamp", p, 0)
		k.luce(p + Vector3(1.7, 5.8, 0), Color("#ffcf8f"), 1.1, 11.0, PRIMA)
	k.coppia("City_NewsKiosk", Vector3(-48, 0, -80.5), 0, true)
	k.coppia("City_PhoneBooth", Vector3(-52, 0, -80.2), 0, true)
	# PRIMA: il centro di evacuazione. Container dei rifornimenti, il carro armato, la torretta, il posto coi sacchi.
	k.oxy("Containers", "green_container_LOD0", Vector3(-60.6, 0, -126), 90, PRIMA, true)
	k.oxy("Containers", "blue_container_LOD0", Vector3(-60.6, 4.2, -126.4), 88, PRIMA, true)
	k.oxy("MilitaryPost", "Tank", Vector3(48, 0, -122), 160, PRIMA, true)
	k.oxy("MilitaryPost", "Watchtower_1", Vector3(56.5, 0, -80.5), 0, PRIMA, true)
	k.oxy("MilitaryPost", "Military_Outpost_1", Vector3(40, 0, -131), 90, PRIMA, true)
	k.oxy("MilitaryPost", "Transformer", Vector3(57.5, 0, -100), 90, PRIMA, true)
	for p in [Vector3(53.5, 0, -95.5), Vector3(54.2, 0, -96.1), Vector3(52.9, 0, -96.4)]:
		k.oxy("MilitaryPost", "Metal_Barrel_1", p, p.x * 30.0, PRIMA, true)
	for p in [Vector3(-34, 0, -88), Vector3(30, 0, -132)]:
		k.oxy("MilitaryPost", "Roadway_Light_1", p, 0, PRIMA, true)
		k.luce(p + Vector3(0, 2.2, 0), Color("#fff1d6"), 1.4, 10.0, PRIMA)
	# PRIMA: bagagli lasciati, scatoloni, carte attorno alle tende della registrazione.
	var caso := RandomNumberGenerator.new()
	caso.seed = 7701
	for i in range(14):
		var p := Vector3(caso.randf_range(-56.0, -36.0), 0, caso.randf_range(-116.0, -121.0))
		if i % 3 == 0:
			k.ph("cardboard_box_01", p, caso.randf() * 360.0, PRIMA, false, caso.randf_range(.4, .6))
		elif i % 3 == 1:
			k.ph("trashbag", p, caso.randf() * 360.0, PRIMA, false, caso.randf_range(.45, .6))
		else:
			k.oxy("Office", "SM_Paper_Sheet_001", p, caso.randf() * 360.0, PRIMA)
	# DOPO: il container ribaltato, carcasse d'auto, bidoni rovesciati, macerie, pozze.
	var ribaltato: Node3D = k.oxy("Containers", "green_container_LOD0", Vector3(-60.0, 0, -126), 96, DOPO, true)
	ribaltato.rotation_degrees.z = 4.0
	k.veicolo("Vehicle_Sedan_Overgrown", Vector3(-47, 0, -92), 205, DOPO)
	k.veicolo("Vehicle_Taxi_Overgrown", Vector3(-6, 0, -134.5), 80, DOPO)
	k.veicolo("Vehicle_Patrol_Overgrown", Vector3(30, 0, -137), 100, DOPO)
	k.veicolo("Vehicle_BoxTruck_Overgrown", Vector3(-26, 0, -137), 85, DOPO)
	for p in [Vector3(53.5, 0, -95.5), Vector3(52.0, 0, -97.2)]:
		var bidone: Node3D = k.oxy("MilitaryPost", "Metal_Barrel_2", p, p.x * 30.0, DOPO, false)
		bidone.rotation_degrees.x = 90.0
		bidone.position.y = .27
	for p in [Vector3(-40, 0, -98), Vector3(8, 0, -84), Vector3(40, 0, -130), Vector3(-14, 0, -126)]:
		k.ph("rock_moss_set_01", p, p.x * 17.0, DOPO, false, 2.6)
		k.kit("Interior_CeilingFallen_Damp", p + Vector3(1.6, 0, .8), p.z * 9.0, DOPO, false, Vector3.ONE * 2.2)
	for r in [[-44, -110, -38, -104], [4, -90, 12, -86], [-20, -130, -14, -126], [34, -122, 40, -118]]:
		k.acqua(r[0], r[1], r[2], r[3], .015, DOPO)
	# DOPO: grandi alberi nati nel selciato (non nelle aiuole), con le radici a vista.
	for a in [[Vector3(-48, 0, -104), "Vegetation_Banyan_Mature", .55], [Vector3(2, 0, -112), "Vegetation_RainTree_Mature", .7],
			[Vector3(46, 0, -100), "Vegetation_Willow_Mature", .65]]:
		k.kit(a[1], a[0], a[0].x * 11.0, DOPO, false, Vector3.ONE * a[2], 160.0)
		k.scatola(a[0] + Vector3(0, 1.5, 0), Vector3(1.0, 3.0, 1.0), null, DOPO)
		k.ph("pine_roots", a[0], a[0].z * 5.0, DOPO, false, 3.0)


# --- Calder Road ------------------------------------------------------------------------------------

## Alberi nelle formelle dei marciapiedi (grata di ghisa nel Prima), auto parcheggiate e il camion del
## convoglio nel Prima, carrelli, gomme e rifiuti nel Dopo.
static func _calder_road(k) -> void:
	var ghisa: Material = k.colore(Color("#26282a"), .6, .7)
	for p in [Vector3(-48, 0, -10.6), Vector3(-15.5, 0, -10.6), Vector3(4, 0, -10.6), Vector3(28, 0, -10.6),
			Vector3(52, 0, -10.6), Vector3(-12, 0, -30.4), Vector3(42, 0, -30.4)]:
		for ep in [PRIMA, DOPO]:
			k.blocco(p.x - .7, p.z - .7, p.x + .7, p.z + .7, .0, .03, ghisa if ep == PRIMA else k.colore(Color("#2e2a22"), 1.0), ep, false)
		k.albero("Vegetation_RainTree_Mature", p, p.x * 13.0, .3, .62)
	# PRIMA: auto parcheggiate lungo il marciapiede nord e il camion del convoglio North Transfer.
	k.veicolo("Vehicle_Sedan_Abandoned", Vector3(-4.0, 0, -27.4), 92, PRIMA)
	k.veicolo("Vehicle_Taxi_Abandoned", Vector3(42.5, 0, -27.4), -88, PRIMA)
	var camion: Node3D = k.glb("res://Game/Deposito/modelli/convoy_truck_before.glb", Vector3(26.5, 0, -15.6), 90, PRIMA)
	k._sagoma(camion, PRIMA, .9)
	# DOPO: un camion del convoglio rimasto a metà strada, il carrello della spesa, gomme, sacchi, cartacce.
	var relitto: Node3D = k.glb("res://Game/Deposito/modelli/convoy_truck_after.glb", Vector3(-27.5, 0, -12.2), 96, DOPO)
	k._sagoma(relitto, DOPO, .9)
	for p in [Vector3(-6.5, 0, -30.0), Vector3(30.5, 0, -30.2), Vector3(-43.0, 0, -11.6)]:
		k.kit("Interior_ShoppingCart_Damp", p, p.x * 23.0, DOPO)
	for p in [Vector3(-20.5, 0, -27.2), Vector3(14.6, 0, -11.5), Vector3(46.5, 0, -12.2), Vector3(-44.5, 0, -12.8)]:
		k.ph("old_tyre", p, p.x * 19.0, DOPO, false, .75)
		k.ph("trashbag", p + Vector3(.9, 0, .4), p.z * 31.0, DOPO, false, .55)
	var caso := RandomNumberGenerator.new()
	caso.seed = 4404
	for i in range(18):
		var p := Vector3(caso.randf_range(-46.0, 56.0), .004, caso.randf_range(-9.0, -31.0))
		k.oxy("Office", "SM_Paper_Sheet_001", p, caso.randf() * 360.0, DOPO)


# --- Station Avenue ---------------------------------------------------------------------------------

## Il tratto del viale oltre la voragine (si vede dalla piazza): filari, panchine, l'erba che sale.
static func _viale(k) -> void:
	for p in [Vector3(12, 0, -66), Vector3(12, 0, -73.2), Vector3(28, 0, -63.6), Vector3(27.6, 0, -73.4)]:
		k.albero("Vegetation_RainTree_Mature", p, p.z * 7.0, .3, .6)
	k.coppia("City_Bench", Vector3(12.0, 0, -69.6), 90)
	k.coppia("City_TrashBin", Vector3(27.8, 0, -66.0), -90, true)
	for p in [Vector3(16, 0, -66), Vector3(23, 0, -70), Vector3(19, 0, -74)]:
		k.kit("Vegetation_NeedleGrass_Mature", p, p.x * 9.0, DOPO, false, Vector3(1.4, 2.0, 1.4), 70.0)
	k.veicolo("Vehicle_Sedan_Overgrown", Vector3(20, 0, -68), 12, DOPO)


# --- Cortile di North Transfer -----------------------------------------------------------------------

static func _cortile(k) -> void:
	# Container impilati contro il muro ovest (c'erano anche quella mattina: non si sono mai mossi).
	k.oxy("Containers", "red_container_LOD0", Vector3(-45.8, 0, 6.2), 90, COMUNE, true)
	var sopra: Node3D = k.oxy("Containers", "yellow_container_LOD0", Vector3(-45.9, 4.2, 6.0), 91, COMUNE, true)
	sopra.rotation_degrees.y += 2.0
	# Merce pronta al molo e quella rimasta lì.
	for p in [Vector3(-30.6, 0, 7.2), Vector3(-30.6, 0, 4.6)]:
		k.glb("res://Game/Deposito/modelli/cargo_before.glb", p, 0, PRIMA, Vector3(1.6, 1.2, 1.3))
		k.glb("res://Game/Deposito/modelli/cargo_after.glb", p, 6, DOPO, Vector3(1.15, 1.15, 1.1))
		k.muro(p.x - .8, p.z - .65, p.x + .8, p.z + .65, 0.0, 1.2)
	k.oxy("MilitaryPost", "Toolbox_1", Vector3(-26.4, 1.1, 2.2), 90, COMUNE)
	k.oxy("MilitaryPost", "Metal_Barrel_1", Vector3(-42.0, 0, -6.0), 0, COMUNE, true)
	k.oxy("MilitaryPost", "Metal_Barrel_3", Vector3(-41.3, 0, -6.6), 40, COMUNE, true)


# --- Tappeto del Dopo --------------------------------------------------------------------------------

## Erba bassa, felci e foglie secche sul selciato e lungo i marciapiedi (senza collisioni, in MultiMesh).
## Il verde del Dopo cresce dove ha una ragione: attorno ai tronchi, lungo le canaline dei cordoli, ai bordi
## delle pozzanghere e nelle crepe del lastricato. Macchie fitte al centro e rade ai bordi, con poco tra l'una
## e l'altra (non un tappeto uniforme).
static func _tappeto_dopo(k) -> void:
	var caso := RandomNumberGenerator.new()
	caso.seed = 9919
	var zone := [Rect2(-62, -138, 120, 60), Rect2(-62, -31, 118, 22), Rect2(10.5, -75, 19, 12)]
	# Dove non cresce nulla a terra: la tromba della metro e la vasca della fontana.
	var vuoti := [Rect2(-2.6, -130.8, 5.2, 7.0), Rect2(-5.2, -105.2, 10.4, 10.4)]
	var dentro := func(p: Vector3) -> bool:
		for v: Rect2 in vuoti:
			if v.has_point(Vector2(p.x, p.z)):
				return false
		for z: Rect2 in zone:
			if z.has_point(Vector2(p.x, p.z)):
				return true
		return false
	var cause: Array = []
	# Tronchi (aiuole, alberi nati nel selciato, alberi della piazza): macchie larghe.
	for t in [Vector3(-12, 0, -108), Vector3(12, 0, -92), Vector3(-24, 0, -104), Vector3(-58, 0, -84), Vector3(-58, 0, -96),
			Vector3(-58, 0, -112), Vector3(-38, 0, -137), Vector3(-48, 0, -137), Vector3(10, 0, -137), Vector3(36, 0, -137),
			Vector3(56, 0, -134), Vector3(20, 0, -82), Vector3(-16, 0, -90), Vector3(-30, 0, -112), Vector3(16, 0, -112),
			Vector3(-44, 0, -88), Vector3(24, 0, -128), Vector3(-22, 0, -130), Vector3(-50, 0, -88), Vector3(-36, 0, -92),
			Vector3(-18, 0, -134), Vector3(8, 0, -128), Vector3(26, 0, -86), Vector3(-30, 0, -24.5), Vector3(40, 0, -25.5),
			Vector3(-48, 0, -104), Vector3(2, 0, -112), Vector3(46, 0, -100)]:
		cause.append([t, caso.randf_range(2.0, 3.2), caso.randi_range(10, 16), Vector3.ZERO])
	# Pozzanghere: un anello attorno all'acqua.
	for c in [Vector3(-41, 0, -107), Vector3(8, 0, -88), Vector3(-17, 0, -128), Vector3(37, 0, -120), Vector3(-38, 0, -1)]:
		cause.append([c, 3.4, 12, Vector3.ZERO])
	# Canaline lungo i cordoli di Calder Road e del viale: macchie allungate sulla linea.
	for linea in [[Vector3(-62, 0, -14.3), Vector3(58, 0, -14.3)], [Vector3(-62, 0, -25.7), Vector3(9, 0, -25.7)],
			[Vector3(31, 0, -25.7), Vector3(58, 0, -25.7)], [Vector3(14.3, 0, -63.5), Vector3(14.3, 0, -75)],
			[Vector3(25.7, 0, -63.5), Vector3(25.7, 0, -75)], [Vector3(-62, 0, -78.5), Vector3(58, 0, -78.5)],
			[Vector3(-62, 0, -137.5), Vector3(58, 0, -137.5)]]:
		var da: Vector3 = linea[0]
		var a: Vector3 = linea[1]
		var dir := (a - da).normalized()
		var t := caso.randf_range(0.0, 4.0)
		while t < da.distance_to(a):
			cause.append([da + dir * t, 1.0, caso.randi_range(5, 9), dir])
			t += caso.randf_range(4.5, 9.0)
	# Crepe sparse nel lastricato della piazza e della strada.
	for i in range(26):
		var z: Rect2 = zone[0] if i < 18 else zone[1]
		cause.append([Vector3(z.position.x + caso.randf() * z.size.x, 0, z.position.y + caso.randf() * z.size.y),
				caso.randf_range(.9, 1.6), caso.randi_range(4, 8), Vector3.ZERO])
	var grandi := ["Vegetation_SwordFern_Mature", "Vegetation_NeedleGrass_Mature", "Vegetation_StreetFork_Mature"]
	for c: Array in cause:
		var centro: Vector3 = c[0]
		var raggio: float = c[1]
		var lungo: Vector3 = c[3]
		for i in range(int(c[2])):
			# Più fitto al centro: la distanza cresce col quadrato del caso.
			var d := caso.randf() * caso.randf()
			var p: Vector3
			if lungo != Vector3.ZERO:
				var di_traverso := Vector3(-lungo.z, 0, lungo.x)
				p = centro + lungo * caso.randf_range(-2.8, 2.8) + di_traverso * caso.randf_range(-.45, .45)
			else:
				var ang := caso.randf() * TAU
				p = centro + Vector3(cos(ang), 0, sin(ang)) * raggio * (.35 + .65 * d) * (1.0 if raggio < 3.3 else 1.0 - .25 * d)
			p.y = .025
			if not dentro.call(p):
				continue
			var nome := "Vegetation_MossCushion_Mature"
			var s := caso.randf_range(.6, .95)
			if d < .45 and caso.randf() < .75:
				nome = grandi[caso.randi() % grandi.size()]
				s = caso.randf_range(.95, 1.45)
			k.lotto(nome, Transform3D(Basis(Vector3.UP, caso.randf() * TAU).scaled(Vector3(s, s, s)), p), DOPO)
	# Qualche ciuffo isolato tra una macchia e l'altra.
	for z: Rect2 in zone:
		for i in range(int(z.size.x * z.size.y / 70.0)):
			var p := Vector3(z.position.x + caso.randf() * z.size.x, .025, z.position.y + caso.randf() * z.size.y)
			if dentro.call(p):
				var s := caso.randf_range(.55, .85)
				k.lotto("Vegetation_MossCushion_Mature" if i % 3 else "Vegetation_StreetFork_Mature",
						Transform3D(Basis(Vector3.UP, caso.randf() * TAU).scaled(Vector3(s, s, s)), p), DOPO)


# --- Il verde che si riprende la città (Dopo) ---------------------------------------------------------

## Cespugli e felci alla base delle facciate, grandi alberi nati nel selciato, un albero caduto.
static func _selvatico(k) -> void:
	var caso := RandomNumberGenerator.new()
	caso.seed = 5150
	# Strisce lungo le facciate: [x0, z0, x1, z1].
	var strisce := [[-63.0, -78.0, -60.5, -138.0], [-62.0, -137.0, -15.0, -139.5], [15.0, -137.0, 58.0, -139.5],
			[57.0, -86.0, 59.5, -138.0], [-62.0, -77.0, 9.0, -79.0], [42.0, -77.0, 58.0, -79.0],
			[-62.0, -8.4, 56.0, -9.6], [-62.0, -30.4, 8.0, -31.6], [32.0, -30.4, 56.0, -31.6]]
	for r in strisce:
		var area := absf(r[2] - r[0]) * absf(r[3] - r[1])
		for i in range(int(area / 2.2)):
			var p := Vector3(lerpf(r[0], r[2], caso.randf()), .02, lerpf(r[1], r[3], caso.randf()))
			var giro := Basis(Vector3.UP, caso.randf() * TAU)
			if caso.randf() < .55:
				var s := caso.randf_range(1.5, 2.2)
				k.lotto("Vegetation_SwordFern_Mature", Transform3D(giro.scaled(Vector3(s, s, s)), p), DOPO)
			else:
				var s := caso.randf_range(1.3, 1.8)
				k.lotto("Vegetation_StreetFork_Mature", Transform3D(giro.scaled(Vector3(s, s * 1.3, s)), p), DOPO)
	# Grandi alberi nati nel selciato (tronco solido): in piazza, sul viale, tra i mezzi di Calder Road.
	for a in [[Vector3(-50, 0, -88), "Vegetation_RainTree_Mature", .8], [Vector3(-36, 0, -92), "Vegetation_Mangrove_Mature", .9],
			[Vector3(-18, 0, -134), "Vegetation_FanPalm_Mature", .9], [Vector3(8, 0, -128), "Vegetation_RainTree_Mature", .72],
			[Vector3(26, 0, -86), "Vegetation_Willow_Mature", .7], [Vector3(-30, 0, -24.5), "Vegetation_RainTree_Mature", .7],
			[Vector3(40, 0, -25.5), "Vegetation_Mangrove_Mature", .8]]:
		k.kit(a[1], a[0], a[0].x * 13.0 + a[0].z, DOPO, false, Vector3.ONE * a[2], 170.0)
		k.scatola(a[0] + Vector3(0, 1.5, 0), Vector3(1.0, 3.0, 1.0), null, DOPO)
		k.ph("root_cluster_02", a[0] + Vector3(.6, 0, .4), a[0].x * 3.0, DOPO, false, 2.4)
	# L'albero caduto della piazza ovest, di traverso tra le aiuole.
	var caduto: Node3D = k.kit("Vegetation_RainTree_Mature", Vector3(-56.5, .5, -120.0), 0, DOPO, false, Vector3.ONE * .75, 170.0)
	caduto.rotation_degrees = Vector3(0, 90, -84)
	var tronco: StaticBody3D = k.scatola(Vector3(-52.0, .6, -120.0), Vector3(9.0, 1.1, 1.2), null, DOPO)
	tronco.rotation_degrees.z = 6.0
	k.ph("tree_stump_01", Vector3(-57.2, 0, -120.0), 30, DOPO, false, 1.6)


# --- Il Prima affollato --------------------------------------------------------------------------------

## La registrazione con la seconda fila di tende e i tavoli, il posto medico con le brande, i mezzi.
static func _prima_affollato(k) -> void:
	for i in range(5):
		var x := -54.0 + i * 4.0
		k.kit("Survival_WedgeTent_Weathered", Vector3(x, 0, -127.5), 180, PRIMA)
		k.oxy("Office", "SM_Table_Type_1_001", Vector3(x + 1.6, 0, -125.0), 90, PRIMA, true)
		k.ph("cardboard_box_01", Vector3(x + 1.6, .75, -124.6), x * 9.0, PRIMA, false, .45)
		k.oxy("Office", "SM_Paper_Pack_001", Vector3(x + 1.5, .75, -125.5), x, PRIMA)
	# Il posto medico: tenda, brande, la cassetta del pronto soccorso, un generatore.
	k.kit("Survival_WedgeTent_Weathered", Vector3(44.0, 0, -104.0), 90, PRIMA)
	for z in [-100.0, -102.4, -106.6]:
		k.kit("Interior_BedSingle_Damp", Vector3(38.6, 0, z), 90, PRIMA, true)
	k.ph("medical_box", Vector3(40.6, 0, -108.6), 30, PRIMA, false, .45)
	k.ph("portable_generator", Vector3(46.5, 0, -108.4), 0, PRIMA, true, 1.2)
	k.targa("FIRST AID", Vector3(42.0, 2.2, -98.6), 0, Vector2(1.2, .34), Color("#f2f1ec"), Color("#b01c16"), PRIMA, 40)
	for x in [41.0, 43.0]:
		k.blocco(x - .05, -98.55, x + .05, -98.65, 0.0, 2.4, k.colore(Color("#3a3a36"), .6, .5), PRIMA, false)
	# I mezzi: il camion militare telonato e il blindato davanti alla stazione.
	k.pacchetto("Vehicle_CanvasTruck_Prima", Vector3(-17.0, 0, -112.0), 20, PRIMA, true)
	k.pacchetto("Vehicle_LightArmoredCarrier_Prima", Vector3(12.0, 0, -113.0), 160, PRIMA, true)

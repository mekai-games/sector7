extends RefCounted
## Palazzi della Fase 3: le facciate a moduli (integre nel Prima, rovinate nel Dopo) attorno a Calder Road,
## Station Avenue e Calder Square, i grattacieli (nel Dopo alcuni pendono, altri hanno la cima spezzata)
## e la cima della torre ovest crollata di traverso su Calder Road.
## Tutto resta dentro la sagoma degli edifici: niente sporge sulle strade tranne le macerie a terra.

const PRIMA := 0
const DOPO := 1
const COMUNE := -1
const C := preload("res://Game/Citta/pianta_citta.gd")


static func costruisci(l: Node3D) -> void:
	var k = l.k
	_deposito(l, k)
	_isolati(k)
	_presidio(k)
	_piazza(k)
	_grattacieli(k)
	_cima_caduta(k)
	_sfondo(k)


## North Transfer visto da fuori: il capannone lungo Calder Road e il cortile con la porta antincendio.
static func _deposito(_l: Node3D, k) -> void:
	var industria := ["Shutter4m", "Shutter4m", "Mid4m", "Shutter4m"]
	k.palazzo(-64, -8, -48, 24, 3, "Concrete", {"facce": ["S", "E"], "terra_tipi": industria, "rotti": .05})
	k.palazzo(-24, -8, 60, 24, 3, "Concrete", {"facce": ["S", "O"], "terra_tipi": industria, "rotti": .06})
	# Fondo del cortile: il modulo 2 della facciata sud è la porta antincendio da cui si esce.
	k.palazzo(-48, 12, -24, 24, 3, "Concrete", {"facce": ["S"], "terra_tipi": ["Mid4m"], "terra": {"S|2": ""}})
	var p: Vector3 = C.PORTA_DEPOSITO
	var cemento: Material = k.pbr("concrete_wall_006", Color("#8b887f"), 2.2)
	var cemento_d: Material = k.pbr("concrete_wall_006", Color("#5e5d56"), 2.2, 1.8)
	for ep in [PRIMA, DOPO]:
		var m: Material = cemento if ep == PRIMA else cemento_d
		k.blocco(p.x - 2.0, p.z, p.x - .75, p.z + .5, 0.0, 3.5, m, ep, false)
		k.blocco(p.x + .75, p.z, p.x + 2.0, p.z + .5, 0.0, 3.5, m, ep, false)
		k.blocco(p.x - .75, p.z, p.x + .75, p.z + .5, 2.42, 3.5, m, ep, false)
		k.glb("res://Game/Deposito/modelli/firedoor_%s.glb" % ("before" if ep == PRIMA else "after"),
				Vector3(p.x - .7, 0, p.z + .1), 0, ep)
	k.muro(p.x - 2.0, p.z, p.x + 2.0, p.z + .6, 0.0, 3.5)
	k.targa("STAFF EXIT 2\nNORTH TRANSFER", Vector3(p.x, 2.85, p.z), 180, Vector2(1.3, .42),
			Color("#1f4f3c"), Color("#e4efe6"), COMUNE, 44)
	k.targa("NORTH TRANSFER  ·  FREIGHT & PASSENGER DEPOT", Vector3(-4, 6.2, -8.12), 180, Vector2(9.0, .9),
			Color("#2a2d2c"), Color("#ece6d4"), PRIMA, 72)
	k.targa("NORTH TRANSFER  ·  FREIGHT & PASSENGER DEPOT", Vector3(-4, 6.2, -8.12), 180, Vector2(9.0, .9),
			Color("#1c1e1d"), Color("#8f8b7f"), DOPO, 72)


## Isolati attorno a Calder Road, al viale e alla piazza (sagome piene: dentro non si entra).
static func _isolati(k) -> void:
	# Lato nord di Calder Road (facce "N" guardano la strada), da ovest al viale.
	k.palazzo(-80, -8, -64, -32, 3, "Terracotta", {"facce": ["N", "E", "S", "O"], "rotti": .3})
	k.palazzo(-64, -32, -42, -54, 5, "Limestone", {"facce": ["N", "E", "S", "O"], "terra": {"N|1": "pac:City_BankStorefront|_Porta"}})
	k.palazzo(-42, -32, -18, -54, 4, "Terracotta", {"facce": ["N", "E", "S", "O"], "buco": Rect2(-26.3, -42.3, 4.6, 10.3),
			"terra": {"N|4": "pac:City_PharmacyStorefront|_Porta|aperta", "N|1": "pac:City_GroceryStorefront|_Porta"}})
	k.palazzo(-18, -32, 10, -54, 6, "Concrete", {"facce": ["N", "E", "S", "O"], "terra": {"N|3": "pac:City_BarStorefront|_Porta"}})
	# Dietro, verso la piazza (facce "S" guardano la piazza, "E" il viale).
	k.palazzo(-64, -54, -24, -76, 6, "Limestone", {"facce": ["N", "E", "S", "O"], "rotti": .18})
	k.palazzo(-24, -54, 10, -76, 5, "Terracotta", {"facce": ["N", "E", "S", "O"]})
	# Capo est di Calder Road: il palazzo d'angolo, crollato a metà nel Dopo.
	k.palazzo(60, -8, 76, -32, 4, "Limestone", {"facce": ["N", "E", "S", "O"], "rotti": .45})


## Il posto della Transit Police: i piani alti a moduli; il piano terra (con le porte) è in presidio.gd.
static func _presidio(k) -> void:
	var r: Rect2 = C.PRESIDIO
	k.palazzo(r.position.x, r.end.y, r.end.x, r.position.y, 3, "Limestone",
			{"facce": ["O", "N", "S"], "pieno": false, "da_piano": 1, "rotti": .15})
	# Volume dei piani alti (vuoto dentro, ma non si vede il cielo dalle finestre).
	k.blocco(r.position.x + 1.4, r.end.y - 1.4, r.end.x - .4, r.position.y + 1.4, 3.8, 10.4,
			k.colore(Color("#151615"), 1.0), COMUNE, false)
	k.muro(r.position.x, r.end.y, r.end.x, r.position.y, 3.8, 10.5)
	# L'insegna sta sulla fascia della pensilina d'ingresso (presidio.gd).
	k.targa("LINE 2 TRANSIT POLICE  ·  CALDER SQUARE POST", Vector3(r.position.x - 1.6, 3.05, -44), -90, Vector2(3.8, .3),
			Color("#1b2f4a"), Color("#eef1f4"), PRIMA, 56)
	k.targa("LINE 2 TRANSIT POLICE  ·  CALDER SQUARE POST", Vector3(r.position.x - 1.6, 3.05, -44), -90, Vector2(3.8, .3),
			Color("#151c24"), Color("#9aa0a4"), DOPO, 56)
	# Il palazzo accanto, a est del posto di polizia (fino al bordo della zona).
	k.palazzo(60, -32, 76, -76, 5, "Concrete", {"facce": ["N", "E", "S", "O"]})


## Le quinte di Calder Square: palazzi bassi tutto attorno e la stazione della Line 2 a nord.
static func _piazza(k) -> void:
	k.palazzo(-80, -76, -64, -140, 5, "Limestone", {"facce": ["N", "E", "S", "O"], "rotti": .2})
	k.palazzo(60, -76, 76, -140, 6, "Terracotta", {"facce": ["N", "E", "S", "O"], "rotti": .25})
	k.palazzo(-64, -140, -14, -156, 5, "Terracotta", {"facce": ["N", "E", "S", "O"], "rotti": .2})
	k.palazzo(14, -140, 60, -156, 6, "Concrete", {"facce": ["N", "E", "S", "O"], "rotti": .1})
	# Dietro la stazione bassa: un palazzo che chiude la vista sopra il suo tetto.
	k.palazzo(-14, -152, 14, -168, 7, "Limestone", {"facce": ["N", "E", "S", "O"], "rotti": .15})
	# La stazione della Line 2 (due piani, pietra) dietro le scale.
	k.palazzo(-14, -140, 14, -152, 2, "Limestone", {"facce": ["N"], "terra_tipi": ["Mid4m", "Entry4m", "Mid4m"]})
	k.targa("CALDER SQUARE  ·  LINE 2", Vector3(0, 5.2, -139.94), 0, Vector2(7.0, .8),
			Color("#1d3b5e"), Color("#f2f0e8"), PRIMA, 72)
	k.targa("CALDER SQUARE  ·  LINE 2", Vector3(0, 5.2, -139.94), 0, Vector2(7.0, .8),
			Color("#18222c"), Color("#77808a"), DOPO, 72)
	# Gli angoli (prima erano muri invisibili: si vedeva il vuoto) e il lotto tra Calder Road e la piazza.
	k.palazzo(-80, -140, -64, -156, 6, "Concrete", {"rotti": .2})
	k.palazzo(60, -140, 76, -156, 7, "Limestone", {"rotti": .2})
	k.palazzo(76, -8, 92, -32, 5, "Terracotta", {"rotti": .3})
	k.palazzo(-80, -32, -64, -76, 5, "Concrete", {"rotti": .2})


## Grattacieli a moduli. Nel Prima integri; nel Dopo uno pende sulla piazza, uno ha la cima spezzata,
## quello a ovest di Calder Road pende verso la strada (la sua cima è sull'asfalto, _cima_caduta).
static func _grattacieli(k) -> void:
	# Calder Exchange: dietro la quinta nord, pende di 12° di fianco (verso est): dalla piazza la sagoma storta
	# si legge contro il cielo. Ha perso tre piani.
	k.grattacielo(-58, -160, -38, -176, 20, "Limestone", 12.0, Vector3(1, 0, .2), 17, 2)
	# Meridian, a est: spezzato a metà, appena storto.
	k.grattacielo(80, -92, 96, -112, 16, "Glass", 6.0, Vector3(-1, 0, 0), 9, 5)
	# La torre di Calder Road ovest: pende verso la strada, la cima è caduta di traverso.
	k.grattacielo(-108, -6, -90, -30, 15, "Concrete", 13.0, Vector3(1, 0, 0), 10, 1)
	# A nord-est, dietro la stazione: torre di pietra integra (riferimento nelle due epoche).
	k.grattacielo(26, -164, 42, -180, 18, "Limestone", 0.0, Vector3.ZERO, 18, 4)


## La cima della torre ovest è venuta giù sul capo ovest di Calder Road (Dopo): un cumulo di macerie con
## pannelli di facciata, solai spezzati e il serbatoio del tetto, appoggiato alla casa d'angolo. Chiude la strada.
static func _cima_caduta(k) -> void:
	var cemento: Material = k.pbr("concrete_floor_damaged_01", Color("#5b5c54"), 2.0, 1.8)
	# Il corpo del cumulo: blocchi di calcestruzzo inclinati, più alti contro la casa d'angolo.
	for b in [[Vector3(-60.0, 2.4, -20.0), Vector3(7.0, 5.2, 22.0), Vector3(0, 0, 8)],
			[Vector3(-54.5, 1.2, -16.0), Vector3(6.0, 3.0, 9.0), Vector3(-6, 20, -10)],
			[Vector3(-54.0, 1.0, -26.0), Vector3(6.5, 2.6, 8.0), Vector3(5, -15, 12)],
			[Vector3(-50.0, .5, -21.0), Vector3(4.0, 1.4, 7.0), Vector3(0, 35, 14)]]:
		var corpo: StaticBody3D = k.scatola(b[0], b[1], cemento, DOPO, false)
		corpo.rotation_degrees = b[2]
	# Pannelli di facciata della torre, caduti e piantati di sbieco nel cumulo.
	var pannelli := [
		["Tower_ConcreteMid4m_Collapsed", Vector3(-58.0, 3.0, -12.0), Vector3(-62, 80, 0)],
		["Tower_ConcreteDeepWindow4m_Damaged", Vector3(-57.0, 3.6, -19.0), Vector3(-48, 95, 6)],
		["Tower_ConcreteMid4m_Damaged", Vector3(-58.5, 2.6, -25.5), Vector3(-70, 70, -8)],
		["Tower_ConcreteExposedFloor4m_Collapsed", Vector3(-53.0, 1.2, -13.0), Vector3(-20, 120, 14)],
		["Tower_ConcreteBrokenSlab4m_Collapsed", Vector3(-52.0, .6, -27.5), Vector3(12, 60, -18)],
		["Tower_ConcreteDeepWindow4m_Collapsed", Vector3(-61.0, 5.6, -16.5), Vector3(-30, 88, 0)],
		["Tower_ConcreteMid4m_Collapsed", Vector3(-55.5, 2.0, -21.5), Vector3(-76, 100, 10)],
	]
	for p in pannelli:
		var pezzo: Node3D = k.kit(p[0], p[1], 0, DOPO, false, Vector3.ONE, 150.0)
		pezzo.rotation_degrees = p[2]
	# Il serbatoio del tetto, rotolato giù su un fianco, e l'antenna piegata.
	var serbatoio: Node3D = k.kit("Tower_WaterTank_Overgrown", Vector3(-49.0, 1.4, -11.5), 0, DOPO)
	serbatoio.rotation_degrees = Vector3(0, 30, 84)
	var antenna: Node3D = k.kit("Tower_Antenna_Overgrown", Vector3(-56.0, 4.0, -29.0), 0, DOPO)
	antenna.rotation_degrees = Vector3(70, -40, 0)
	for p in [Vector3(-47.5, 0, -14.5), Vector3(-47.0, 0, -27.0), Vector3(-49.5, 0, -20.0), Vector3(-51.5, 0, -30.0)]:
		k.ph("rock_moss_set_01", p, p.z * 13.0, DOPO, false, 4.2)
	k.kit("Interior_CeilingFallen_Damp", Vector3(-46.5, 0, -18.0), 80, DOPO, false, Vector3.ONE * 3.4)
	k.kit("Vegetation_HangingVines_Mature", Vector3(-57.0, 4.6, -20.0), 90, DOPO)
	k.kit("Vegetation_NeedleGrass_Mature", Vector3(-48.0, 0, -23.0), 0, DOPO, false, Vector3.ONE * 2.0)
	# Collisione: il cumulo occupa tutta la carreggiata e i marciapiedi del capo ovest.
	k.blocco(-64, -8.4, -48.0, -31.6, 0.0, 6.0, null, DOPO)


## Torri lontane (prefab interi del kit, senza collisioni): la città continua. Nel Dopo alcune pendono.
static func _sfondo(k) -> void:
	k.torre_sfondo("GlassTower", Vector3(-130, 0, -60), 0, 1.0, 5.0, Vector3(1, 0, -.3))
	k.torre_sfondo("ConcreteHabitat", Vector3(112, 0, -36), 90, 1.0)
	k.torre_sfondo("TerracottaStack", Vector3(-120, 0, -170), 0, 1.0, 3.5, Vector3(0, 0, 1))
	k.torre_sfondo("ConcreteDrift", Vector3(110, 0, -170), 0, .9)
	k.torre_sfondo("GlassFault", Vector3(50, 0, -214), 0, 1.0, 7.0, Vector3(-1, 0, .2))
	k.torre_sfondo("GlassNeedle", Vector3(-12, 0, -206), 0, 1.0)
	k.torre_sfondo("LimestoneCrown", Vector3(-70, 0, 70), 0, 1.0)
	k.torre_sfondo("TerracottaFoundry", Vector3(30, 0, 64), 0, .85)
	k.torre_sfondo("ConcreteSwitchback", Vector3(-150, 0, 20), 90, 1.0, 4.0, Vector3(1, 0, 0))
	k.torre_sfondo("LimestoneExchange", Vector3(136, 0, -110), 90, 1.0, 6.0, Vector3(-1, 0, 0))
	k.torre_sfondo("GlassTower", Vector3(-60, 0, -240), 0, 1.1)
	k.torre_sfondo("ConcreteHabitat", Vector3(90, 0, 50), 0, .9)

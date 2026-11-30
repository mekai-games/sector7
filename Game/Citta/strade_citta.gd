extends RefCounted
## Suolo, strade e arredo della Fase 3: il cortile di North Transfer, Calder Road con il convoglio
## dell'evacuazione, Station Avenue con il posto di blocco (Prima) e la voragine (Dopo), Calder Square.
##
## Le due epoche si sbarrano a vicenda, così si avanza solo cambiando epoca:
## - nel PRIMA (05:58, l'evacuazione) i recinti delle code tagliano Calder Road ogni 12–20 m, il posto di
##   blocco chiude il viale e altre due recinzioni lo chiudono sopra la voragine; la piazza è un recinto;
## - nel DOPO il cancello del cortile è schiacciato da un camion, il viale è sprofondato nella metro allagata.

const PRIMA := 0
const DOPO := 1
const COMUNE := -1
const C := preload("res://Game/Citta/pianta_citta.gd")
const T := preload("res://Game/Citta/testi_citta.gd")


static func costruisci(l: Node3D) -> void:
	var k = l.k
	_pavimenti(l, k)
	_carreggiate(k)
	_marciapiedi(k)
	_cortile(l, k)
	_calder_road(l, k)
	_recinti_prima(l, k)
	_posto_di_blocco(l, k)
	_voragine(l, k)
	_farmacia(l, k)
	_piazza(l, k)
	_lampioni(k)
	_erba_alta(k)


# --- Suolo (collisioni) -------------------------------------------------------------------------

static func _pavimenti(_l: Node3D, k) -> void:
	# Cortile, Calder Road, viale (tranne la voragine), piazza (tranne la tromba delle scale della metro).
	k.pavimento(-48, 12, -24, -8)
	k.pavimento(-64, -8, 60, -32)
	# Dietro lo spigolo nord-est di Calder Road (non ci si arriva: il varco è più stretto del giocatore).
	k.pavimento(60, -8, 64, 24)
	# Posto di polizia e farmacia (pavimento sotto le stanze).
	k.pavimento(30, -32, 60, -76)
	k.pavimento(-26.4, -32, -21.6, -42.4)
	k.pavimento(10, -32, 30, -50)
	k.pavimento(10, -50, 30, -62, 0.0, null, PRIMA)
	k.pavimento(10, -62, 30, -76)
	var m: Vector3 = C.METRO_INGRESSO
	k.pavimento(-64, -76, m.x - 2.3, -140)
	k.pavimento(m.x + 2.3, -76, 60, -140)
	k.pavimento(m.x - 2.3, -76, m.x + 2.3, m.z + .1)
	k.pavimento(m.x - 2.3, m.z - 6.4, m.x + 2.3, -140)
	# Asfalto e lastre visibili sotto i moduli (dove i moduli non arrivano).
	var asfalto_p: Material = k.pbr("worn_concrete_floor", Color("#55534e"), 3.0, .6)
	var asfalto_d: Material = k.pbr("concrete_floor_damaged_01", Color("#4a4c45"), 3.0, 1.4)
	for ep in [PRIMA, DOPO]:
		var mat: Material = asfalto_p if ep == PRIMA else asfalto_d
		k.blocco(-48, 12, -24, -8, -.02, -.004, k.pbr("hangar_concrete_floor", Color("#8b877d") if ep == PRIMA
				else Color("#5f5f57"), 4.0, .8 if ep == PRIMA else 1.6), ep, false)
		k.blocco(-64, -8, 60, -32, -.06, -.04, mat, ep, false)
		k.blocco(10, -32, 30, -50, -.06, -.04, mat, ep, false)
		k.blocco(10, -62, 30, -76, -.06, -.04, mat, ep, false)
	k.blocco(10, -50, 30, -62, -.06, -.04, asfalto_p, PRIMA, false)
	# I buchi veri (la tromba delle scale della metro, la voragine del viale nel Dopo) restano aperti anche nei
	# due fondi qui sotto: un fondo intero li copriva come un coperchio (si vedeva suolo e si cadeva).
	var scale := Rect2(m.x - 2.3, m.z - 6.4, 4.6, 6.5)
	var voragine := Rect2(C.VIALE.x, C.VORAGINE.y, C.VIALE.y - C.VIALE.x, C.VORAGINE.x - C.VORAGINE.y)
	# Fondo scuro sotto il selciato della piazza.
	var fondo: Material = k.colore(Color("#24251f"), 1.0)
	for r: Rect2 in meno_buchi(Rect2(-64, -140, 124, 64), [scale]):
		k.blocco(r.position.x, r.position.y, r.end.x, r.end.y, -.2, -.17, fondo, COMUNE, false)
	# Il suolo della città oltre la zona: da qualunque fessura tra i palazzi si vede terra, non il vuoto.
	var suolo: Material = k.pbr("worn_concrete_floor", Color("#3f403b"), 9.0, 1.2)
	for r: Rect2 in meno_buchi(Rect2(-420, -440, 840, 760), [scale, voragine]):
		k.blocco(r.position.x, r.position.y, r.end.x, r.end.y, -.32, -.26, suolo, COMUNE, false)


## Il rettangolo `esterno` (x, z) senza i rettangoli `buchi`, in strisce: righe tra i bordi dei buchi,
## celle contigue della stessa riga unite.
static func meno_buchi(esterno: Rect2, buchi: Array) -> Array[Rect2]:
	var xs := [esterno.position.x, esterno.end.x]
	var zs := [esterno.position.y, esterno.end.y]
	for b: Rect2 in buchi:
		var dentro := b.intersection(esterno)
		if dentro.has_area():
			xs.append_array([dentro.position.x, dentro.end.x])
			zs.append_array([dentro.position.y, dentro.end.y])
	xs.sort()
	zs.sort()
	var pezzi: Array[Rect2] = []
	for j in range(zs.size() - 1):
		if zs[j + 1] - zs[j] < .001:
			continue
		var inizio := -1.0e9
		for i in range(xs.size() - 1):
			if xs[i + 1] - xs[i] < .001:
				continue
			var cella := Rect2(xs[i], zs[j], xs[i + 1] - xs[i], zs[j + 1] - zs[j])
			var forata := false
			for b: Rect2 in buchi:
				if b.encloses(cella):
					forata = true
			if forata:
				if inizio > -1.0e8:
					pezzi.append(Rect2(inizio, zs[j], xs[i] - inizio, zs[j + 1] - zs[j]))
				inizio = -1.0e9
			elif inizio < -1.0e8:
				inizio = xs[i]
		if inizio > -1.0e8:
			pezzi.append(Rect2(inizio, zs[j], xs[xs.size() - 1] - inizio, zs[j + 1] - zs[j]))
	return pezzi


# --- Carreggiate (moduli 12 m del kit) ----------------------------------------------------------------

static func _carreggiate(k) -> void:
	# Calder Road: moduli girati di 90° (si estendono verso -X dalla loro origine), carreggiata z -14..-26.
	var dopo := ["StraightRoots12m", "BrokenStraight12m", "StraightRoots12m", "CrossroadsRuined12m",
			"BrokenStraight12m", "StraightRoots12m", "BrokenStraight12m", "FloodedStraight12m",
			"BrokenStraight12m", "StraightRoots12m", "BrokenStraight12m"]
	for i in range(11):
		var o := 62.0 - 12.0 * i
		k.kit("Street_StraightClean12m_Overgrown", Vector3(o, 0, -20), 90, PRIMA, false, Vector3.ONE, 150.0)
		k.kit("Street_%s_Overgrown" % dopo[i], Vector3(o, 0, -20), 90, DOPO, false, Vector3.ONE, 150.0)
	# Station Avenue: carreggiata x 14..26, verso -Z. Nel Dopo al posto del terzo modulo c'è la voragine vera
	# (_voragine): il modulo "SinkholeFlooded" del kit è asfalto intero con una pozza bassa e la copriva.
	var viale_dopo := ["BrokenStraight12m", "StraightRoots12m", "", "BrokenStraight12m"]
	for i in range(4):
		var z := -26.0 - 12.0 * i
		k.kit("Street_StraightClean12m_Overgrown", Vector3(20, 0, z), 0, PRIMA, false, Vector3.ONE, 150.0)
		if viale_dopo[i] != "":
			k.kit("Street_%s_Overgrown" % viale_dopo[i], Vector3(20, 0, z), 0, DOPO, false, Vector3.ONE, 150.0)


## Marciapiedi e lastricato della piazza (moduli 4 × 2 m in MultiMesh).
## Marciapiedi e piazza: superfici continue a lastre di pietra (texture fotografica con lo shader "vissuto":
## pulite nel Prima, sporche e colate nel Dopo). Prima erano migliaia di moduli da 2.000 triangoli con le
## fessure tra l'uno e l'altro: tremolavano e facevano griglia sotto il filtro.
static func _marciapiedi(k) -> void:
	# Le texture dei moduli del kit (pietra a corsi sfalsati, cemento dei marciapiedi), stese senza giunte.
	var lastre_p: Material = k.materiale_kit("Street_CobbleLane4m_Overgrown", "Limestone_Overgrown", 4.0, PRIMA)
	var lastre_d: Material = k.materiale_kit("Street_CobbleLane4m_Overgrown", "Limestone_Overgrown", 4.0, DOPO, Color(.82, .84, .8))
	var marc_p: Material = k.materiale_kit("Street_SidewalkStraight4m_Overgrown", "Concrete_Overgrown", 4.0, PRIMA)
	var marc_d: Material = k.materiale_kit("Street_SidewalkStraight4m_Overgrown", "Concrete_Overgrown", 4.0, DOPO, Color(.8, .82, .78))
	var cordolo: Material = k.pbr("concrete_wall_006", Color("#9b968b"), 1.0, .9)
	var strisce := [
		[-64.0, 60.0, -8.0, -14.0],   # Calder Road, lato sud
		[-64.0, 10.0, -26.0, -32.0],  # Calder Road, lato nord (ovest del viale)
		[30.0, 60.0, -26.0, -32.0],   # Calder Road, lato nord (est del viale)
		[10.0, 14.0, -32.0, C.VORAGINE.x], [26.0, 30.0, -32.0, C.VORAGINE.x],   # viale, prima della voragine
		[10.0, 14.0, C.VORAGINE.y, -76.0], [26.0, 30.0, C.VORAGINE.y, -76.0],   # viale, dopo
	]
	for st in strisce:
		k.blocco(st[0], st[2], st[1], st[3], -.05, .0, marc_p, PRIMA, false)
		k.blocco(st[0], st[2], st[1], st[3], -.05, .0, marc_d, DOPO, false)
	# Il tratto di marciapiede del viale sopra la voragine esiste solo nel Prima.
	for x0 in [10.0, 26.0]:
		k.blocco(x0, C.VORAGINE.x, x0 + 4.0, C.VORAGINE.y, -.05, .0, marc_p, PRIMA, false)
	# Cordoli verso la carreggiata (bassi: non sono un gradino).
	for c in [[-64.0, 60.0, -13.9, -14.1], [-64.0, 10.0, -25.9, -26.1], [30.0, 60.0, -25.9, -26.1]]:
		k.blocco(c[0], c[2], c[1], c[3], -.05, .05, cordolo, COMUNE, false)
	for x in [13.95, 26.05]:
		k.blocco(x - .1, -32.0, x + .1, C.VORAGINE.x, -.05, .05, cordolo, COMUNE, false)
		k.blocco(x - .1, C.VORAGINE.y, x + .1, -76.0, -.05, .05, cordolo, COMUNE, false)
		k.blocco(x - .1, C.VORAGINE.x, x + .1, C.VORAGINE.y, -.05, .05, cordolo, PRIMA, false)
	# Piazza: lastricato continuo, tranne la tromba delle scale della metro.
	var m: Vector3 = C.METRO_INGRESSO
	for r in [[-64.0, -76.0, m.x - 2.3, -140.0], [m.x + 2.3, -76.0, 60.0, -140.0],
			[m.x - 2.3, -76.0, m.x + 2.3, m.z + .1], [m.x - 2.3, m.z - 6.4, m.x + 2.3, -140.0]]:
		k.blocco(r[0], r[1], r[2], r[3], -.05, .0, lastre_p, PRIMA, false)
		k.blocco(r[0], r[1], r[2], r[3], -.05, .0, lastre_d, DOPO, false)


static func _lastre(k, x0: float, x1: float, z0: float, z1: float, prima: String, dopo: String) -> void:
	var x := x0
	while x < x1 - .1:
		var z := z0
		while z > z1 + .1:
			var t := Transform3D(Basis(), Vector3(x, -.16, z))
			k.lotto(prima, t, PRIMA)
			k.lotto(dopo, t, DOPO)
			z -= 2.0
		x += 4.0


# --- Cortile di North Transfer ----------------------------------------------------------------------

static func _cortile(l: Node3D, k) -> void:
	var muro_p: Material = k.pbr("concrete_block_wall_painted", Color("#a49c8c"), 2.4, .9)
	var muro_d: Material = k.pbr("concrete_block_wall", Color("#6d6c63"), 2.2, 1.7)
	var c: Vector2 = C.CANCELLO
	# Muretto del cortile sul lato strada, con il varco del cancello.
	for tratto in [[-48.0, c.x], [c.y, -24.0]]:
		k.muro(tratto[0], -7.7, tratto[1], -8.3, 0.0, 3.2)
		for ep in [PRIMA, DOPO]:
			k.blocco(tratto[0], -7.7, tratto[1], -8.3, 0.0, 3.0, muro_p if ep == PRIMA else muro_d, ep, false)
			k.blocco(tratto[0], -7.62, tratto[1], -8.38, 3.0, 3.18, k.pbr("concrete_wall_006", Color("#8d8a82"), 2.0), ep, false)
	for x in [c.x - .25, c.y + .25]:
		for ep in [PRIMA, DOPO]:
			k.blocco(x - .25, -7.6, x + .25, -8.4, 0.0, 3.6, k.pbr("concrete_wall_006", Color("#8a877f")
					if ep == PRIMA else Color("#605f58"), 1.6), ep, true)
	k.targa("NORTH TRANSFER\nYARD 2 — VEHICLE GATE", Vector3(c.y + 1.6, 2.2, -7.7), 0, Vector2(1.9, .62),
			Color("#24443b"), Color("#e8e3d1"), PRIMA, 48)
	k.targa("NORTH TRANSFER\nYARD 2 — VEHICLE GATE", Vector3(c.y + 1.6, 2.2, -7.7), 0, Vector2(1.9, .62),
			Color("#1e2b26"), Color("#a9a493"), DOPO, 48)
	# PRIMA: il cancello è aperto, l'anta scorrevole è tirata contro il muretto.
	k.kit("Street_FencePanel_Overgrown", Vector3(c.x - 2.2, 0, -7.2), 0, PRIMA, false, Vector3(1.05, 1, 1))
	k.kit("Street_FencePanel_Overgrown", Vector3(c.x - 6.1, 0, -7.2), 0, PRIMA, false, Vector3(1.05, 1, 1))
	# DOPO: il camion del convoglio ha sfondato il cancello e ci è rimasto di traverso.
	k.veicolo("Vehicle_BoxTruck_Overgrown", Vector3((c.x + c.y) * .5 + .4, 0, -9.0), 84, DOPO, false)
	k.blocco(c.x - .3, -6.4, c.y + .3, -11.6, 0.0, 3.6, null, DOPO, true)
	k.kit("Street_FenceCollapsed_Overgrown", Vector3(c.x + 1.8, 0, -6.6), 12, DOPO)
	k.kit("Street_LampBent_Overgrown", Vector3(c.y + 3.0, 0, -4.5), 140, DOPO)
	# Molo di carico lungo il lato est, con la cassetta delle munizioni e i bancali.
	var molo = k.pbr("concrete_wall_006", Color("#8c887e"), 2.0)
	k.blocco(-28, 9.5, -24, -2, 0.0, 1.1, molo, COMUNE, true)
	k.blocco(-28.05, 9.5, -27.95, -2, .9, 1.1, k.colore(Color("#2b2b28"), .7, .3), COMUNE, false)
	for i in range(3):
		k.blocco(-28.1, 8.0 - i * 4.0, -27.9, 7.6 - i * 4.0, 0.0, 1.0, k.colore(Color("#d1a326"), .6), PRIMA, false)
	k.ph("wooden_military_crate", Vector3(-25.4, 1.1, 6.6), 12, COMUNE, true, 1.1)
	k.ph("cardboard_box_01", Vector3(-26.0, 1.1, 1.4), -20, PRIMA, true, .6)
	k.ph("plastic_crate_01", Vector3(-25.2, 1.1, 0.4), 8, PRIMA, true, .55)
	k.kit("Street_Dumpster_Overgrown", Vector3(-46.4, 0, -1.6), 90, COMUNE, true)
	k.kit("Street_Dumpster_Overgrown", Vector3(-46.4, 0, -4.8), 84, COMUNE, true)
	k.ph("trashbag", Vector3(-44.6, 0, -2.4), 30, DOPO, false, .8)
	k.ph("trashbag", Vector3(-44.4, 0, -3.6), -60, DOPO, false, .7)
	k.ph("old_tyre", Vector3(-41.0, 0, 6.5), 0, COMUNE, false, .8)
	k.ph("metal_jerrycan", Vector3(-27.0, 1.1, -.8), 40, PRIMA, false, .45)
	k.ph("cement_bag", Vector3(-38.6, 0, -6.4), 10, COMUNE, false, .7)
	# DOPO: erba tra le crepe, edera sui muri, acqua ferma.
	for p in [Vector3(-44, 0, 8), Vector3(-30, 0, 5.5), Vector3(-39, 0, -3), Vector3(-32, 0, -5.5), Vector3(-46, 0, -6)]:
		k.kit("Vegetation_NeedleGrass_Mature", p, p.x * 13.0, DOPO, false, Vector3.ONE * 1.2, 60.0)
	k.kit("Vegetation_SwordFern_Mature", Vector3(-47, 0, 9), 0, DOPO)
	k.kit("Vegetation_IvyPanel4m_Mature", Vector3(-47.9, 0, 6), 90, DOPO)
	k.kit("Vegetation_IvyPanel4m_Mature", Vector3(-24.1, 1.1, -3), -90, DOPO)
	k.acqua(-42, 2, -34, -4, .015, DOPO)
	# Luce di servizio sopra la porta antincendio (Prima) e chiarore dalla strada.
	k.luce(Vector3(-34, 3.4, 9.4), Color("#ffd9a8"), 1.2, 7.0, PRIMA, true)
	k.luce(Vector3(-34, 3.4, 9.4), Color("#bf3a24"), .5, 4.0, DOPO)


# --- Calder Road -------------------------------------------------------------------------------------

static func _calder_road(l: Node3D, k) -> void:
	# PRIMA: gli autobus di North Transfer in fila lungo il marciapiede sud, la polizia, i taxi fermi.
	for b in [[Vector3(-14, 0, -15.6), 90.0], [Vector3(-1, 0, -15.6), 90.0], [Vector3(42, 0, -15.6), 90.0],
			[Vector3(54, 0, -15.6), 90.0]]:
		k.veicolo("Vehicle_CityBus_Abandoned", b[0], b[1], PRIMA)
	k.veicolo("Vehicle_Patrol_Abandoned", Vector3(-54, 0, -24), -70, PRIMA)
	k.veicolo("Vehicle_Taxi_Abandoned", Vector3(24, 0, -24.5), 95, PRIMA)
	k.veicolo("Vehicle_Sedan_Abandoned", Vector3(-46.3, 0, -28.0), 90, PRIMA)
	# DOPO: il convoglio non è mai partito. Autobus di traverso, l'ambulanza, la volante col bagagliaio aperto.
	for b in [[Vector3(-22, 0, -21), 72.0], [Vector3(-2, 0, -18.4), 98.0], [Vector3(13.5, 0, -22.5), 52.0],
			[Vector3(44, 0, -19.0), 104.0]]:
		k.veicolo("Vehicle_CityBus_Overgrown", b[0], b[1], DOPO)
	k.veicolo("Vehicle_Ambulance_Overgrown", Vector3(5.6, 0, -15.6), 84, DOPO)
	k.veicolo("Vehicle_Patrol_Overgrown", Vector3(-11, 0, -12.2), 96, DOPO)
	k.veicolo("Vehicle_Sedan_Overgrown", Vector3(-31, 0, -27.5), 18, DOPO)
	k.veicolo("Vehicle_Taxi_Abandoned", Vector3(28, 0, -26.5), 150, DOPO)
	k.veicolo("Vehicle_Sedan_Abandoned", Vector3(34, 0, -12.6), -80, DOPO)
	k.veicolo("Vehicle_BoxTruck_Overgrown", Vector3(-46, 0, -24), 20, DOPO)
	# Arredo comune: fermate, cassonetti, cabine.
	k.kit("Street_BusShelter_Overgrown", Vector3(17.5, 0, -9.4), 180, PRIMA, true)
	k.kit("Street_BusShelter_Overgrown", Vector3(17.5, 0, -9.4), 180, DOPO, true)
	k.coppia("City_PhoneBooth", Vector3(-46, 0, -30.2), 180, true)
	k.coppia("City_NewsKiosk", Vector3(36, 0, -29.6), 180, true)
	k.coppia("City_TrashBin", Vector3(-25.6, 0, -9.0), 0, true)
	k.coppia("City_TrashBin", Vector3(6, 0, -30.8), 180, true)
	k.coppia("City_Bench", Vector3(-2, 0, -9.0), 180)
	k.coppia("City_TrafficSignal", Vector3(9.4, 0, -31.0), 180)
	k.coppia("City_TrafficSignal", Vector3(30.6, 0, -9.0), 0)
	k.coppia("City_StreetSigns", Vector3(9.2, 0, -26.6), 90)
	k.kit("Street_Hydrant_Overgrown", Vector3(-20, 0, -9.6), 0, COMUNE)
	k.kit("Street_PlanterStreet_Overgrown", Vector3(-38, 0, -30.4), 0, COMUNE, true)
	k.kit("Street_PlanterStreet_Overgrown", Vector3(50, 0, -30.4), 0, COMUNE, true)
	# DOPO: alberi nati nell'asfalto, macerie, erba alta tra i mezzi (nasconde chi si accovaccia).
	for p in [Vector3(-36, 0, -24), Vector3(-8, 0, -27), Vector3(4, 0, -21.6), Vector3(22, 0, -17), Vector3(36, 0, -23),
			Vector3(-18, 0, -13), Vector3(48, 0, -26), Vector3(-52, 0, -14)]:
		k.kit("Vegetation_NeedleGrass_Mature", p, p.x * 7.0, DOPO, false, Vector3.ONE * 1.5, 70.0)
		k.kit("Vegetation_SwordFern_Mature", p + Vector3(1.4, 0, .8), p.z * 11.0, DOPO, false, Vector3.ONE * 1.2, 60.0)
	k.albero("Vegetation_RainTree_Mature", Vector3(-30, 0, -10.6), 30, .0001, .75)
	k.albero("Vegetation_Willow_Mature", Vector3(52, 0, -29.5), 60, .0001, .7)
	for p in [Vector3(-40, 0, -12), Vector3(18, 0, -11), Vector3(-6, 0, -30.4)]:
		k.kit("Street_FenceCollapsed_Overgrown", p, p.x * 5.0, DOPO)
	k.kit("Street_BarrierBroken_Overgrown", Vector3(32, 0, -21), 20, DOPO)
	k.kit("Street_LampBent_Overgrown", Vector3(-26, 0, -30.6), 200, DOPO)
	k.kit("Street_SignalBent_Overgrown", Vector3(30.8, 0, -9.6), 30, DOPO)
	# Capo ovest: la cima della torre crollata (palazzi_citta.gd) e la barricata della polizia (Prima).
	k.muro(-66, -8, -63.6, -32, 0.0, 8.0)
	k.veicolo("Vehicle_CityBus_Abandoned", Vector3(-58, 0, -20), 0, PRIMA)
	for z in [-10.5, -14.0, -25.5, -29.5]:
		k.kit("Street_BarrierConcrete_Overgrown", Vector3(-61.5, 0, z), 90, PRIMA, true)
	# Capo est: il palazzo d'angolo è venuto giù sulla strada (Dopo); il cordone militare (Prima).
	k.muro(58.6, -8, 62, -32, 0.0, 8.0)
	k.pacchetto("Vehicle_CanvasTruck_Prima", Vector3(54, 0, -24), 90, PRIMA, true)
	for z in [-10.0, -12.0]:
		k.kit("Street_BarricadeSteel_Overgrown", Vector3(56.5, 0, z), 90, PRIMA, true)
	# Il cartello è legato alla transenna (lato strada).
	k.targa("ROAD CLOSED\nMILITARY ZONE", Vector3(56.1, .85, -11.0), -90, Vector2(1.5, .62), Color("#a0261c"), Color("#f2ede0"), PRIMA, 56).set_meta("appeso", true)
	for p in [Vector3(56, 0, -12), Vector3(55, 0, -22), Vector3(57, 0, -28)]:
		k.ph("rock_moss_set_01", p, p.z * 9.0, DOPO, true, 4.6)
	k.kit("Interior_CeilingFallen_Damp", Vector3(52, 0, -17), 30, DOPO, false, Vector3.ONE * 3.0)
	k.kit("Interior_CeilingFallen_Damp", Vector3(50, 0, -27), -50, DOPO, false, Vector3.ONE * 2.6)


## PRIMA: i recinti delle code dell'evacuazione. Ogni linea taglia la strada da facciata a facciata.
static func _recinti_prima(l: Node3D, k) -> void:
	var c: Vector2 = C.CANCELLO
	# Il recinto davanti al cancello del cortile.
	k.recinto(Vector2(c.x - 2, -8.4), Vector2(c.x - 2, -20), PRIMA)
	k.recinto(Vector2(c.x - 2, -20), Vector2(c.y + 2, -20), PRIMA)
	k.recinto(Vector2(c.y + 2, -20), Vector2(c.y + 2, -8.4), PRIMA)
	# Linee trasversali della coda (da marciapiede a marciapiede).
	for x in [-50.0, -18.0, -7.2, 8.0, 34.0]:
		k.recinto(Vector2(x, -8.4), Vector2(x, -31.6), PRIMA)
	# Cartelli delle code e transenne interne.
	# Cartelli legati alle reti (sul lato della coda).
	for p in [Vector3(c.x - 1.89, 1.25, -14), Vector3(-17.89, 1.25, -24), Vector3(8.11, 1.25, -18)]:
		k.targa("EVACUATION QUEUE\nNORTH TRANSFER BUSES\nONE BAG PER PERSON", p, 90, Vector2(1.5, .9),
				Color("#e9e2c8"), Color("#1d2a3a"), PRIMA, 40)
	for x in [-42.0, -12.0, 0.0, 14.0, 20.0, 40.0, 46.0]:
		k.kit("Street_BarricadeSteel_Overgrown", Vector3(x, 0, -28.8), 0, PRIMA)
	k.kit("Survival_WedgeTent_Weathered", Vector3(-12, 0, -27.5), 90, PRIMA)
	k.kit("Survival_SupplyCrate_Weathered", Vector3(-9.5, 0, -28.4), 0, PRIMA, true)
	k.ph("flood_lights", Vector3(-26, 0, -30.4), 180, PRIMA, false, 3.0)
	k.luce(Vector3(-26, 2.6, -29), Color("#fff1d6"), 1.4, 12.0, PRIMA)
	# Avviso alla gente in coda, affisso alla rete del recinto (si legge solo nel Prima).
	k.targa("CITY OF CALDER\nEMERGENCY NOTICE", Vector3(c.y + 1.89, 1.45, -13.5), -90, Vector2(.9, .6),
			Color("#f1ecdc"), Color("#7a1a14"), PRIMA, 36)
	l.documento_in(Vector3(c.y + 1.6, 1.4, -13.5), PRIMA, "Read notice", "City of Calder / emergency notice",
			T.CARTELLO_EVACUAZIONE, "avviso", "registro")


## PRIMA: il posto di blocco all'imbocco di Station Avenue e le due recinzioni sopra la futura voragine.
static func _posto_di_blocco(_l: Node3D, k) -> void:
	var v: Vector2 = C.VIALE
	k.recinto(Vector2(v.x, -33.8), Vector2(v.y, -33.8), PRIMA, "Street_FencePanel_Overgrown")
	k.coppia("Vehicle_LightArmoredCarrier", Vector3(12.6, 0, -38.5), 0, false)
	k.blocco(11.2, -35.4, 14.0, -41.6, 0.0, 2.6, null, COMUNE)
	k.pacchetto("Vehicle_CanvasTruck_Prima", Vector3(26.6, 0, -42.0), 180, PRIMA, true)
	for x in [15.0, 18.4, 21.8, 25.2]:
		k.kit("Street_BarrierConcrete_Overgrown", Vector3(x, 0, -33.0), 0, PRIMA, true)
	k.ph("flood_lights", Vector3(25.8, 0, -35.9), 0, PRIMA, false, 3.0)
	k.luce(Vector3(25.8, 3.0, -35.2), Color("#fff4dc"), 2.0, 16.0, PRIMA, true)
	k.targa("MILITARY CHECKPOINT\nSTATION AVENUE CLOSED\nEVACUEES TO NORTH TRANSFER PENS", Vector3(20, 1.2, -33.69), 0,
			Vector2(2.6, 1.0), Color("#a0261c"), Color("#f4efe2"), PRIMA, 44)
	# Sopra la voragine del Dopo: due recinzioni (le linee cadono dentro il suo bordo, così non si aggira).
	for z in [-51.2, -60.8]:
		k.recinto(Vector2(v.x, z), Vector2(v.y, z), PRIMA)
	k.veicolo("Vehicle_CityBus_Abandoned", Vector3(20, 0, -56.0), 90, PRIMA)
	# DOPO: il blindato bruciato all'imbocco, la barriera rotta.
	for x in [15.0, 25.2]:
		k.kit("Street_BarrierBroken_Overgrown", Vector3(x, 0, -33.4), x * 3.0, DOPO)


## DOPO: Station Avenue è sprofondata nella metro allagata, da facciata a facciata.
static func _voragine(l: Node3D, k) -> void:
	var v: Vector2 = C.VIALE
	var z0: float = C.VORAGINE.x
	var z1: float = C.VORAGINE.y
	var terra: Material = k.pbr("concrete_floor_damaged_01", Color("#3a3b35"), 2.0, 1.8)
	# Pareti e fondo del pozzo (il fondo è sotto l'acqua: chi cade riparte dall'ultimo punto).
	k.blocco(v.x, z0, v.y, z1, -4.2, -3.8, terra, DOPO, true)
	k.blocco(v.x, z0 + .05, v.y, z0 - .35, -3.8, -.06, terra, DOPO, true)
	k.blocco(v.x, z1 + .35, v.y, z1 - .05, -3.8, -.06, terra, DOPO, true)
	# I due fianchi, sotto le facciate dei palazzi (sopra il suolo li chiudono le facciate).
	k.blocco(v.x - .05, z0, v.x + .35, z1, -3.8, -.06, terra, DOPO, true)
	k.blocco(v.y - .35, z0, v.y + .05, z1, -3.8, -.06, terra, DOPO, true)
	k.acqua(v.x, z0, v.y, z1, -2.6, DOPO)
	# Bordo rotto: lastre di marciapiede inclinate dentro il buco, la ringhiera della metro, cavi.
	for s in [[Vector3(12, -.9, z0 - 1.2), 25.0, 0.0], [Vector3(27.6, -1.1, z0 - 1.5), -30.0, 180.0],
			[Vector3(11.5, -1.0, z1 + 1.4), -22.0, 0.0], [Vector3(28.0, -.8, z1 + 1.0), 18.0, 180.0]]:
		# Solide sulla loro forma: spuntano sopra il bordo e sembrano rampe, ci si deve poter salire.
		var lastra: Node3D = k.kit("Tower_ConcreteBrokenSlab4m_Collapsed", s[0], s[2], DOPO, true, Vector3.ONE, 90.0)
		lastra.rotation.x = deg_to_rad(s[1])
	# Il tunnel della metro spezzato, mezzo sommerso: la cima resta 2,2 m sotto la strada (a -0,7 m sembrava un
	# terreno appena più basso su cui camminare, e senza collisione ci si cadeva dentro).
	k.kit("Street_MetroTunnelBroken_Overgrown", Vector3(20, -7.74, (z0 + z1) * .5 + 6.0), 0, DOPO, false, Vector3.ONE, 80.0)
	for x in [11.0, 18.6, 24.8, 28.0]:
		k.kit("Street_BarrierBroken_Overgrown", Vector3(x, 0, z0 + .9), x * 11.0, DOPO)
	k.kit("Vegetation_Cattail_Mature", Vector3(13, -2.6, z0 - 3), 0, DOPO)
	k.kit("Vegetation_LilyCluster_Mature", Vector3(22, -2.62, z0 - 6), 0, DOPO)
	k.kit("Vegetation_LilyCluster_Mature", Vector3(16, -2.62, z1 + 3), 90, DOPO)
	# Il cartello sul suo palo, piantato sul bordo.
	k.blocco(28.15, z0 + 1.05, 28.25, z0 + .95, 0.0, 1.62, k.colore(Color("#3a3a36"), .6, .5), DOPO, false)
	k.targa("DANGER — SUBSIDENCE\nKEEP BACK", Vector3(28.2, 1.35, z0 + 1.05), 0, Vector2(1.2, .5),
			Color("#d4b21c"), Color("#151515"), DOPO, 44)
	# Il blindato abbandonato e l'erba sul lato sud del buco.
	k.coppia("Vehicle_LightArmoredCarrier", Vector3(16.0, 0, -46.5), 160, false)
	k.blocco(14.4, -43.4, 17.6, -49.6, 0.0, 2.6, null, DOPO)


# --- Farmacia di Calder Road (facoltativa: scorte e due creature) -----------------------------------------

## Stanza dietro la vetrina della farmacia (palazzi_citta.gd la mette nella facciata del lotto W2,
## porta a x -24, z -32). Nel Prima la saracinesca è giù; nel Dopo la vetrina è sfondata.
static func _farmacia(l: Node3D, k) -> void:
	var x0 := -26.0
	var x1 := -22.0
	var za := -33.3
	var zb := -42.0
	var pav_p: Material = k.pbr("dirty_tiles", Color("#c9c6bb"), 1.2, .5)
	var pav_d: Material = k.pbr("dirty_tiles", Color("#7f7d72"), 1.2, 1.8)
	var par_p: Material = k.pbr("plastered_wall_04", Color("#d9d3c2"), 2.0, .6)
	var par_d: Material = k.pbr("peeling_painted_wall", Color("#8f8a7c"), 1.8, 1.7)
	k.muro(x0 - .3, za, x0, zb - .3, 0.0, 3.3)
	k.muro(x1, za, x1 + .3, zb - .3, 0.0, 3.3)
	k.muro(x0, zb, x1, zb - .3, 0.0, 3.3)
	k.blocco(x0 - .3, za + 1.4, x1 + .3, zb - .3, 3.25, 3.6, k.colore(Color("#3b3a36")), COMUNE, true)
	# Il davanzale ai lati della porta (la vetrina si attraversa solo dalla porta).
	k.muro(x0, -32.2, -24.6, -33.0, 0.0, 3.2)
	k.muro(-23.4, -32.2, x1, -33.0, 0.0, 3.2)
	for ep in [PRIMA, DOPO]:
		k.blocco(x0, za, x1, zb, .002, .01, pav_p if ep == PRIMA else pav_d, ep, false)
		k.blocco(x0, za, x0 + .06, zb, 0.0, 3.25, par_p if ep == PRIMA else par_d, ep, false)
		k.blocco(x1 - .06, za, x1, zb, 0.0, 3.25, par_p if ep == PRIMA else par_d, ep, false)
		k.blocco(x0, zb + .06, x1, zb, 0.0, 3.25, par_p if ep == PRIMA else par_d, ep, false)
	# Banco e scaffali (Prima ordinati e riforniti, Dopo rovesciati e saccheggiati).
	var banco_p = k.kit("Interior_ShopCounter_Damp", Vector3(-25.3, 0, -36.4), 90, PRIMA, true)
	var banco_d = k.kit("Interior_ShopCounter_Damp", Vector3(-25.2, 0, -36.8), 78, DOPO, true)
	var scaffali: Array = []
	for z in [-38.6, -40.4]:
		scaffali.append(k.oxy_a_muro("Office", "SM_Rack_Type_2_001", Vector3(-22.0, 0, z), Vector3(-1, 0, 0), PRIMA))
	k.oxy_a_muro("Office", "SM_Rack_Type_2_001", Vector3(-22.0, 0, -40.4), Vector3(-1, 0, 0), DOPO)
	k.kit("Interior_GondolaCollapsed_Damp", Vector3(-24.0, 0, -39.6), 70, DOPO)
	var armadio = k.ph("painted_wooden_cabinet", Vector3(-25.4, 0, -41.2), 0, COMUNE, true, 1.2)
	var tavolino = k.ph("metal_office_desk", Vector3(-23.75, 0, -41.35), 0, COMUNE, true, 1.4)
	# Farmaci sul ripiano alto degli scaffali (Prima): flaconi, bende, kit, disinfettanti.
	var merce := ["Pill_Bottle", "Iodine_Bottle", "Peroxide", "Bandage", "Pill_Bottle", "First_Aid_Kit", "Gauze", "Pill_Bottle"]
	for s_i in range(scaffali.size()):
		for i in range(6):
			k.oxy("Survival", merce[(i + s_i * 3) % merce.size()], k.sopra(scaffali[s_i], 0, -.38 + i * .15), i * 25.0, PRIMA)
	# Sul banco: la valigetta, la calcolatrice, i flaconi (Prima); il biglietto e un flacone rovesciato (Dopo).
	k.ph("medical_box", k.sopra(banco_p, 0, .4), 20, PRIMA, false, .4)
	k.oxy("Office", "SM_Calculator_001", k.sopra(banco_p, 0, -.3), 10, PRIMA)
	k.oxy("Survival", "Pill_Bottle", k.sopra(banco_p, .1, -.6), 0, PRIMA)
	k.oxy("Office", "SM_Square_Note_001", k.sopra(banco_d, 0, .2), 30, DOPO)
	k.oxy("Survival", "Peroxide", k.sopra(banco_d, .1, -.3), 0, DOPO)
	# Per terra, nel Dopo: quello che è caduto dagli scaffali.
	var caso := RandomNumberGenerator.new()
	caso.seed = 6061
	for i in range(10):
		k.oxy("Survival", merce[i % merce.size()], Vector3(caso.randf_range(-25.6, -22.6), 0, caso.randf_range(-35.0, -40.0)),
				caso.randf() * 360.0, DOPO)
	k.targa("DISPENSARY", Vector3(-25.94, 2.45, -38.6), 90, Vector2(1.2, .24), Color("#1f6b3a"), Color("#f2f6f0"), PRIMA, 40)
	# Le scorte (Dopo), sopra l'armadio e sopra il tavolino: due kit e munizioni.
	l.risorsa(k.sopra(armadio), DOPO, 0, 30)
	l.risorsa(k.sopra(tavolino), DOPO, 8, 30)
	# Nel Dopo: i resti del pasto delle creature e il biglietto sulla cassa.
	l.documento_in(k.sopra(banco_d, 0, .2) + Vector3(0, .15, 0), DOPO, "Read note", "Pharmacy / note on the till",
			T.BIGLIETTO_FARMACIA, "farmacia", "nota")
	k.luce(Vector3(-24, 2.9, -37.5), Color("#e9f2ff"), 2.2, 7.0, PRIMA)
	k.luce(Vector3(-24, 2.0, -34.0), Color("#a7b8b0"), .8, 6.0, DOPO)
	# PRIMA: saracinesca giù sulla vetrina (si entra solo nel Dopo).
	k.blocco(-24.7, -32.1, -23.3, -32.45, 0.0, 2.4, k.pbr("rusty_metal_shutter", Color("#8b8f8c"), 1.2), PRIMA, true)


# --- Calder Square ---------------------------------------------------------------------------------------

static func _piazza(l: Node3D, k) -> void:
	_fontana(l, k)
	# Alberi della piazza: piccoli nel Prima, giganti nel Dopo.
	for a in [["Vegetation_RainTree_Mature", Vector3(-16, 0, -90)], ["Vegetation_Banyan_Mature", Vector3(-30, 0, -112)],
			["Vegetation_RainTree_Mature", Vector3(16, 0, -112)], ["Vegetation_Willow_Mature", Vector3(-44, 0, -88)],
			["Vegetation_RainTree_Mature", Vector3(24, 0, -128)], ["Vegetation_RainTree_Mature", Vector3(-22, 0, -130)]]:
		k.albero(a[0], a[1], a[1].x * 3.0, .38, .9)
	# Arredo comune.
	k.kit("Street_BusShelter_Overgrown", Vector3(-40, 0, -78.2), 180, PRIMA, true)
	k.kit("Street_BusShelter_Overgrown", Vector3(-40, 0, -78.2), 180, DOPO, true)
	k.coppia("City_NewsKiosk", Vector3(-16, 0, -122), 90, true)
	k.coppia("City_PhoneBooth", Vector3(16, 0, -127), -90, true)
	for p in [Vector3(-8, 0, -96), Vector3(8, 0, -96), Vector3(-8, 0, -104), Vector3(8, 0, -104)]:
		k.coppia("City_Bench", p, 0.0 if p.z > -100 else 180.0)
	for p in [Vector3(-20, 0, -80), Vector3(20, 0, -136), Vector3(-36, 0, -136), Vector3(40, 0, -80)]:
		k.coppia("City_TrashBin", p, 0, true)
	k.kit("Street_PlanterStreet_Overgrown", Vector3(-4, 0, -84), 0, COMUNE, true)
	k.kit("Street_PlanterStreet_Overgrown", Vector3(4, 0, -84), 0, COMUNE, true)
	k.kit("Street_SignalOverhead_Overgrown", Vector3(14, 0, -77), 0, PRIMA)
	k.kit("Street_SignalBent_Overgrown", Vector3(14, 0, -77.5), 30, DOPO)
	# PRIMA: l'evacuazione. Il recinto davanti al retro del posto di polizia, le navette, i militari.
	var r: Vector3 = C.RETRO_PRESIDIO
	k.recinto(Vector2(r.x - 5, -76.3), Vector2(r.x - 5, -86), PRIMA)
	k.recinto(Vector2(r.x - 5, -86), Vector2(r.x + 12, -86), PRIMA)
	k.recinto(Vector2(r.x + 12, -86), Vector2(r.x + 12, -76.3), PRIMA)
	k.recinto(Vector2(10, -76.3), Vector2(30, -76.3), PRIMA, "Street_FencePanel_Overgrown")
	for b in [[Vector3(-46, 0, -100), 0.0], [Vector3(-52, 0, -100), 0.0], [Vector3(-26, 0, -136.5), 90.0],
			[Vector3(30, 0, -136.5), 90.0]]:
		k.veicolo("Vehicle_CityBus_Abandoned", b[0], b[1], PRIMA)
	k.coppia("Vehicle_LightArmoredCarrier", Vector3(-10, 0, -132), 90, true)
	for i in range(5):
		k.kit("Survival_WedgeTent_Weathered", Vector3(-54 + i * 4.0, 0, -122), 180, PRIMA)
	for x in [-42.0, -38.0, -34.0, 30.0, 34.0, 38.0, 42.0]:
		k.kit("Street_BarricadeSteel_Overgrown", Vector3(x, 0, -96), 0, PRIMA, true)
	k.ph("flood_lights", Vector3(-6, 0, -130), 90, PRIMA, false, 3.0)
	k.luce(Vector3(-5, 3.0, -128), Color("#fff4dc"), 2.0, 18.0, PRIMA, true)
	# Il pannello della registrazione, su due gambe.
	for x in [-47.15, -44.85]:
		k.blocco(x - .05, -118.35, x + .05, -118.45, 0.0, 2.2, k.colore(Color("#3a3a36"), .6, .5), PRIMA, false)
	k.blocco(-47.2, -118.38, -44.8, -118.42, 1.4, 2.2, k.colore(Color("#2a2c2a"), .8), PRIMA, false)
	k.targa("CALDER SQUARE\nREGISTRATION — ALL EVACUEES", Vector3(-46, 1.8, -118.38), 0, Vector2(2.3, .76),
			Color("#e9e2c8"), Color("#1d2a3a"), PRIMA, 44)
	# DOPO: il relitto dell'elicottero (la tana del branco), il bivacco dei tentativi, le carcasse.
	k.veicolo("Vehicle_Helicopter_Overgrown", Vector3(46, 0, -112), 35, DOPO)
	k.veicolo("Vehicle_CityBus_Overgrown", Vector3(-38, 0, -104), 30, DOPO)
	k.veicolo("Vehicle_Sedan_Overgrown", Vector3(-14, 0, -82), 62, DOPO)
	k.veicolo("Vehicle_Taxi_Overgrown", Vector3(22, 0, -98), -24, DOPO)
	k.veicolo("Vehicle_Ambulance_Abandoned", Vector3(-50, 0, -130), 120, DOPO)
	for t in [[Vector3(51, 0, -86.4), 200.0], [Vector3(54.5, 0, -90.5), 250.0]]:
		k.kit("Survival_WedgeTent_Weathered", t[0], t[1], DOPO)
	k.kit("Survival_StoneFireRing_Weathered", Vector3(49, 0, -91), 0, DOPO)
	k.kit("Survival_TinBarricade_Weathered", Vector3(45.5, 0, -84.5), 90, DOPO, true)
	k.kit("Survival_WoodBarricade_Weathered", Vector3(57.5, 0, -84.5), 90, DOPO, true)
	k.kit("Survival_SupplyCrate_Weathered", Vector3(52, 0, -92.6), 20, DOPO, true)
	k.kit("Survival_WaterJerrycan_Weathered", Vector3(53, 0, -92.8), 0, DOPO)
	k.ph("old_military_crate", Vector3(47.2, 0, -88.2), 30, DOPO, true, 1.0)
	for p in [Vector3(-8, 0, -88), Vector3(30, 0, -104), Vector3(-30, 0, -96), Vector3(36, 0, -126), Vector3(6, 0, -110),
			Vector3(-46, 0, -124), Vector3(52, 0, -130)]:
		k.kit("Vegetation_NeedleGrass_Mature", p, p.x * 9.0, DOPO, false, Vector3.ONE * 1.6, 80.0)
		k.kit("Vegetation_SwordFern_Mature", p + Vector3(-1.2, 0, 1.0), p.z, DOPO, false, Vector3.ONE * 1.3, 70.0)
	for p in [Vector3(28, 0, -84), Vector3(-26, 0, -120), Vector3(10, 0, -134)]:
		k.kit("Street_FenceCollapsed_Overgrown", p, p.x * 4.0, DOPO)
	k.kit("Interior_CeilingFallen_Damp", Vector3(-56, 0, -84), 20, DOPO, false, Vector3.ONE * 3.0)
	# La luce rossa che pulsa sull'ingresso della Line 2 (metro_citta.gd) guida la fuga.


## Il monumento di Calder Square: vasca con il basamento. Nel Dopo la vasca è piena d'acqua e di ninfee.
static func _fontana(_l: Node3D, k) -> void:
	var centro := Vector3(0, 0, -100)
	var pietra_p: Material = k.pbr("concrete_wall_006", Color("#b5ada0"), 1.6, .6)
	var pietra_d: Material = k.pbr("concrete_wall_006", Color("#6e6c62"), 1.6, 1.8)
	for ep in [PRIMA, DOPO]:
		var pietra: Material = pietra_p if ep == PRIMA else pietra_d
		for lato in [[-5.0, -4.6, -5.0, 5.0], [4.6, 5.0, -5.0, 5.0], [-4.6, 4.6, -5.0, -4.6], [-4.6, 4.6, 4.6, 5.0]]:
			k.blocco(centro.x + lato[0], centro.z + lato[2], centro.x + lato[1], centro.z + lato[3], 0.0, .62, pietra, ep, false)
		k.blocco(centro.x - 1.4, centro.z - 1.4, centro.x + 1.4, centro.z + 1.4, 0.0, 1.6, pietra, ep, false)
	# La colonna dell'orologio di Calder Square: integra nel Prima, spezzata nel Dopo (il troncone è nella vasca).
	var colonna_p: Material = k.pbr("concrete_wall_006", Color("#cfc6b3"), 1.2, .5)
	var colonna_d: Material = k.pbr("concrete_wall_006", Color("#77746a"), 1.2, 1.9)
	k.blocco(centro.x - .62, centro.z - .62, centro.x + .62, centro.z + .62, 1.6, 5.4, colonna_p, PRIMA, false)
	k.blocco(centro.x - .8, centro.z - .8, centro.x + .8, centro.z + .8, 5.4, 5.7, colonna_p, PRIMA, false)
	k.blocco(centro.x - .45, centro.z - .45, centro.x + .45, centro.z + .45, 5.7, 6.3, colonna_p, PRIMA, false)
	for lato in [[Vector3(0, 0, .62), 0.0], [Vector3(0, 0, -.62), 180.0], [Vector3(.62, 0, 0), 90.0], [Vector3(-.62, 0, 0), -90.0]]:
		var orologio: Node3D = k.pacchetto("Wall_WallClock_Prima", Vector3.ZERO, lato[1], PRIMA)
		var box: AABB = k.l.aabb_locale(orologio)
		var giro := Basis(Vector3.UP, deg_to_rad(lato[1]))
		orologio.position = centro + lato[0] + giro * Vector3(-box.get_center().x, 4.7 - box.get_center().y, -box.position.z)
	k.blocco(centro.x - .62, centro.z - .62, centro.x + .62, centro.z + .62, 1.6, 3.1, colonna_d, DOPO, false)
	var troncone: StaticBody3D = k.scatola(centro + Vector3(2.4, .75, .4), Vector3(1.24, 2.4, 1.24), colonna_d, DOPO, false)
	troncone.rotation = Vector3(deg_to_rad(8), deg_to_rad(30), deg_to_rad(84))
	# Collisione: bordo della vasca (0,62 m: non si scavalca camminando) e basamento.
	for lato in [[-5.0, -4.6, -5.0, 5.0], [4.6, 5.0, -5.0, 5.0], [-4.6, 4.6, -5.0, -4.6], [-4.6, 4.6, 4.6, 5.0]]:
		k.muro(centro.x + lato[0], centro.z + lato[2], centro.x + lato[1], centro.z + lato[3], 0.0, .62)
	k.muro(centro.x - 1.4, centro.z - 1.4, centro.x + 1.4, centro.z + 1.4, 0.0, 6.3)
	k.targa("CALDER SQUARE\n1931", Vector3(centro.x, 1.0, centro.z + 1.4), 0, Vector2(1.6, .6),
			Color("#5d5a50"), Color("#e2dccb"), COMUNE, 48)
	k.acqua(centro.x - 4.6, centro.z - 4.6, centro.x + 4.6, centro.z + 4.6, .45, DOPO)
	for p in [Vector3(-2.5, .45, -97.5), Vector3(2.4, .45, -102.6), Vector3(-3, .45, -103)]:
		# Galleggiano sull'acqua della vasca.
		k.kit("Vegetation_LilyCluster_Mature", p, p.x * 40.0, DOPO).set_meta("appeso", true)


static func _lampioni(k) -> void:
	# Lampioni del pacchetto: nel Prima ancora accesi all'alba, nel Dopo spenti. Il braccio (verso +X del
	# modello) guarda la carreggiata: [punto, direzione del braccio].
	var punti := [[Vector3(-44, 0, -9.0), Vector3(0, 0, -1)], [Vector3(-22, 0, -9.0), Vector3(0, 0, -1)],
			[Vector3(11.5, 0, -9.0), Vector3(0, 0, -1)], [Vector3(36, 0, -9.0), Vector3(0, 0, -1)],
			[Vector3(-26, 0, -31.0), Vector3(0, 0, 1)], [Vector3(-3, 0, -31.0), Vector3(0, 0, 1)],
			[Vector3(48, 0, -31.0), Vector3(0, 0, 1)], [Vector3(10.8, 0, -44), Vector3(1, 0, 0)],
			[Vector3(28.6, 0, -68), Vector3(-1, 0, 0)], [Vector3(-30, 0, -78), Vector3(0, 0, -1)],
			[Vector3(30, 0, -94), Vector3(-1, 0, 0)], [Vector3(-50, 0, -110), Vector3(1, 0, 0)],
			[Vector3(50, 0, -136), Vector3(-1, 0, 0)], [Vector3(-14, 0, -138), Vector3(0, 0, 1)],
			[Vector3(14, 0, -80), Vector3(0, 0, -1)]]
	for voce in punti:
		var p: Vector3 = voce[0]
		var braccio: Vector3 = voce[1]
		k.coppia("City_StreetLamp", p, rad_to_deg(atan2(-braccio.z, braccio.x)))
		k.luce(p + braccio * 1.7 + Vector3(0, 5.8, 0), Color("#ffcf8f"), 1.1, 11.0, PRIMA)


## Erba alta del Dopo (pianta_citta.gd, ERBA): ciuffi fitti alti ~1,3 m e canne, in MultiMesh. Accovacciati
## lì dentro le creature non ti vedono (citta.gd → _nascondigli).
static func _erba_alta(k) -> void:
	var caso := RandomNumberGenerator.new()
	caso.seed = 31337
	for r: Rect2 in C.ERBA:
		var x := r.position.x + .5
		while x < r.end.x - .3:
			var z := r.position.y + .5
			while z < r.end.y - .3:
				var p := Vector3(x + caso.randf_range(-.35, .35), 0, z + caso.randf_range(-.35, .35))
				var giro := Basis(Vector3.UP, caso.randf() * TAU)
				if caso.randf() < .72:
					var s := caso.randf_range(1.15, 1.45)
					k.lotto("Vegetation_NeedleGrass_Mature", Transform3D(giro.scaled(Vector3(s, caso.randf_range(2.2, 2.7), s)), p), DOPO)
				else:
					var s := caso.randf_range(.75, .95)
					k.lotto("Vegetation_Cattail_Mature", Transform3D(giro.scaled(Vector3(s, s * 1.05, s)), p), DOPO)
				z += 1.05
			x += 1.05
		# Bordo più rado e basso: l'erba non finisce con un taglio netto.
		for i in range(int(r.size.x + r.size.y) * 2):
			var lato := caso.randi() % 4
			var p := Vector3(r.position.x + caso.randf() * r.size.x, 0, r.position.y + caso.randf() * r.size.y)
			match lato:
				0:
					p.x = r.position.x - caso.randf_range(.2, .9)
				1:
					p.x = r.end.x + caso.randf_range(.2, .9)
				2:
					p.z = r.position.y - caso.randf_range(.2, .9)
				3:
					p.z = r.end.y + caso.randf_range(.2, .9)
			var s := caso.randf_range(.9, 1.3)
			k.lotto("Vegetation_NeedleGrass_Mature", Transform3D(Basis(Vector3.UP, caso.randf() * TAU).scaled(Vector3(s, s * 1.4, s)), p), DOPO)

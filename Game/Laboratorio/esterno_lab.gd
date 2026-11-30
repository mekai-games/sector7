extends RefCounted
## La strada di servizio dall'Annex al bunker del Lab A-07 (Fase 5), con il kit della città
## (Game/Citta/kit_citta.gd: modelli Overgrown puliti nel Prima, PBR, alberi, targhe).
##
## Si parte dal cancello carraio del cortile del Service Annex (dove finisce la metro) e si scende
## per 70 m verso sud, nella trincea tra due muri di contenimento, fino al piazzale del bunker.
##   Prima (05:58): la strada pulita, il posto di blocco 2 di Temporal Ops a metà (sbarra, garitta,
##   fari, due soldati), i coni e la segnaletica. Si passa a piedi accanto alla sbarra.
##   Dopo: l'asfalto spaccato dalle radici, la scarpata est franata con un albero di traverso sulla
##   strada: non si passa, si torna al Prima. I mezzi del posto di blocco abbandonati, l'erba alta.
## Coordinate del livello: strada su x −6..6, pavimento a y 5, da z −19 (cancello) a z −91 (piazzale).

const PRIMA := 0
const DOPO := 1
const COMUNE := -1
const Y := 5.0
const INIZIO := -19.0
const FINE := -91.0
const SOLDATI := preload("res://Game/Metro/soldati.gd")
## Dove la frana chiude la strada nel Dopo.
const FRANA_Z := -60.0


static func costruisci(l: Node3D, k) -> void:
	for pezzo: Callable in pezzi(l, k):
		pezzo.call()


## Pezzo per pezzo, nello stesso ordine di `costruisci` (il livello può alternarli ai frame).
static func pezzi(l: Node3D, k) -> Array[Callable]:
	return [_suolo.bind(l, k), _muri.bind(l, k), _cancello.bind(l, k), _posto_di_blocco.bind(l, k), _frana.bind(l, k),
			_dettagli.bind(l, k), _alberi.bind(l, k), _cortile_annex.bind(l, k), _prima_vivo.bind(l, k), _sfondo.bind(l, k)]


## La carreggiata a moduli da 12 m (quelli con le radici nel Dopo) e la collisione sotto.
static func _suolo(l: Node3D, k) -> void:
	k.pavimento(-6.7, INIZIO + 1.0, 6.7, FINE, Y)
	# Prima: la carreggiata integra (asfalto, cordoli, strisce): 05:58 la strada è in servizio.
	var asfalto: Material = k.pbr("worn_concrete_floor", Color("#4c4e51"), 5.0, 0.0) if _pbr(k, "worn_concrete_floor") else k.colore(Color("#4a4c4f"))
	var cordolo: Material = k.pbr("worn_concrete_floor", Color("#a6a49b"), 2.0, .4) if _pbr(k, "worn_concrete_floor") else k.colore(Color("#a3a198"))
	var giallo: Material = k.colore(Color("#c9a63a"), .7)
	var bianco: Material = k.colore(Color("#d9d6cc"), .7)
	k.blocco(-6.7, INIZIO + 1.0, 6.7, FINE, Y - .3, Y, asfalto, PRIMA, false)
	for sx in [-1, 1]:
		k.blocco(sx * 5.75, INIZIO + 1.0, sx * 6.2, FINE, Y, Y + .14, cordolo, PRIMA, false)
		k.blocco(sx * 4.95, INIZIO + 1.0, sx * 5.07, FINE, Y, Y + .006, bianco, PRIMA, false)
	var zz := INIZIO - 1.0
	while zz > FINE + 1.0:
		k.blocco(-.06, zz, .06, zz - 1.6, Y, Y + .006, giallo, PRIMA, false)
		zz -= 3.2
	# Dopo: i moduli spaccati dalle radici; sotto, terra scura dove l'asfalto manca.
	var fondo_d: Material = k.pbr("forest_ground_04", Color("#3c4035"), 3.0, 1.2) if _pbr(k, "forest_ground_04") else k.colore(Color("#33362e"))
	k.blocco(-6.7, INIZIO + 1.0, 6.7, FINE, Y - .3, Y - .015, fondo_d, DOPO, false)
	var z := INIZIO
	var i := 0
	while z > FINE + 1.0:
		var dopo := "Street_StraightRoots12m_Overgrown" if i % 2 == 0 else "Street_BrokenStraight12m_Overgrown"
		# Il modulo ha l'origine su un bordo: girato di 180° va spostato di 12 m, o lascia un buco.
		if i == 2:
			k.kit(dopo, Vector3(0, Y, z - 12.0), 180.0, DOPO)
		else:
			k.kit(dopo, Vector3(0, Y, z), 0.0, DOPO)
		z -= 12.0
		i += 1
	# Sopra le scarpate: terra, a 4,5 m sopra la strada, larga fino all'orizzonte vicino.
	var terra_p: Material = k.pbr("forest_ground_04", Color("#6d6a55"), 4.0, .6) if _pbr(k, "forest_ground_04") else k.colore(Color("#5d5c4a"))
	var terra_d: Material = k.pbr("forest_ground_04", Color("#4a5040"), 4.0, 1.4) if _pbr(k, "forest_ground_04") else k.colore(Color("#3f463a"))
	for s in [-1, 1]:
		for ep in [PRIMA, DOPO]:
			k.blocco(s * 7.0, INIZIO + 6.0, s * 40.0, FINE - 20.0, Y + 4.2, Y + 4.5, terra_p if ep == PRIMA else terra_d, ep, ep == PRIMA)
		k.muro(s * 7.0, INIZIO + 6.0, s * 40.0, FINE - 20.0, Y + 4.2, Y + 4.5, DOPO)


## Un portale d'acciaio a cavallo della strada: montanti a ±`mezzo`, traversa a quota `alto`.
static func _portale(l: Node3D, k, mezzo: float, z: float, alto: float, ep: int) -> void:
	var acciaio: Material = k.colore(Color("#5b625f") if ep == PRIMA else Color("#4b3f33"), .5, .6)
	for sx in [-1, 1]:
		k.blocco(sx * mezzo - .07, z - .07, sx * mezzo + .07, z + .07, Y, alto + .08, acciaio, ep, true)
		k.blocco(sx * mezzo - .18, z - .18, sx * mezzo + .18, z + .18, Y, Y + .04, acciaio, ep, false)
	k.blocco(-mezzo - .07, z - .06, mezzo + .07, z + .06, alto - .06, alto + .08, acciaio, ep, false)
	# I due tiranti del cartello.
	for x in [-1.9, 1.9]:
		k.blocco(x - .01, z - .01, x + .01, z + .01, Y + 3.6, alto - .06, acciaio, ep, false)


## La sbarra: solida solo nel palo con il contrappeso (la scatola automatica la chiuderebbe tutta).
static func _solo_palo(l: Node3D, sbarra: Node3D, ep: int) -> void:
	sbarra.set_meta("senza_collisione_automatica", true)
	var corpo := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(.55, 1.1, .55)
	forma.shape = box
	# Il palo è all'estremo -X del modello (lì c'è anche la targa), il braccio va verso +X.
	forma.position = Vector3(-1.58, .55, 0)
	corpo.add_child(forma)
	sbarra.add_child(corpo)
	l._strato(corpo, ep)


static func _pbr(k, id: String) -> bool:
	for c in k.CARTELLE_PBR:
		if DirAccess.dir_exists_absolute(c + id):
			return true
	return false


## I muri di contenimento della trincea, alti 4,5 m, con il coronamento e i pluviali.
static func _muri(l: Node3D, k) -> void:
	var cemento_p: Material = k.pbr("worn_concrete_floor", Color("#c2bdb0"), 3.0, .5)
	var cemento_d: Material = k.pbr("concrete_floor_damaged_01", Color("#8f9085"), 3.0, 1.6)
	for s in [-1, 1]:
		var x: float = s * 6.6
		for ep in [PRIMA, DOPO]:
			k.blocco(x - .4, INIZIO + 6.0, x + .4, FINE, Y, Y + 4.5, cemento_p if ep == PRIMA else cemento_d, ep, false)
			k.blocco(x - .55, INIZIO + 6.0, x + .55, FINE, Y + 4.5, Y + 4.7, cemento_p if ep == PRIMA else cemento_d, ep, false)
			# Lesene ogni 6 m.
			var z := INIZIO
			while z > FINE:
				k.blocco(x - s * .55, z - .3, x - s * .35, z + .3, Y, Y + 4.5, cemento_p if ep == PRIMA else cemento_d, ep, false)
				z -= 6.0
		k.muro(x - .4, INIZIO + 6.0, x + .4, FINE, Y, Y + 4.7)
	# Nel Dopo i muri hanno l'edera e il muschio colato.
	var z2 := INIZIO - 4.0
	var caso := RandomNumberGenerator.new()
	caso.seed = 51
	while z2 > FINE + 4.0:
		for s in [-1, 1]:
			if caso.randf() < .65:
				k.kit("Vegetation_IvyPanel4m_Mature", Vector3(s * 6.15, Y, z2 + caso.randf_range(-1, 1)), -90.0 * s, DOPO)
			if caso.randf() < .4:
				k.kit("Vegetation_VineSwag4m_Mature", Vector3(s * 6.2, Y + 4.4, z2), -90.0 * s, DOPO)
		z2 -= 7.0


## Il cancello carraio del cortile dell'Annex, chiuso alle spalle, con il cartello delle due direzioni.
## Il cancello del cortile del Service Annex è quello del guscio della scala A3 (Game/Metro/modelli/settori), che
## sta proprio qui (laboratorio.gd, DA_ANNEX): la recinzione di Pietro allo stesso punto ci si sovrapponeva. Resta
## la sbarra sulla strada, appena fuori dal cancello.
static func _cancello(l: Node3D, k) -> void:
	for ep in [PRIMA, DOPO]:
		var cancello: Node3D = l.settore7("boom_gate", Vector3(3.8, Y, INIZIO - 2.0), 180.0, ep)
		_solo_palo(l, cancello, ep)
	# Nel Dopo il cancello a sbarre del cortile è sfondato (laboratorio.apri_cancello_annex): le ante sono a terra.
	for anta: Array in [[Vector3(-1.1, Y + .05, INIZIO - .6), 12.0], [Vector3(1.3, Y + .07, INIZIO - .9), -9.0]]:
		var a: Node3D = l.settore7("welded_fence_panel", anta[0], anta[1], DOPO)
		a.rotation_degrees.x = -87.0
		a.set_meta("senza_collisione_automatica", true)


## Posto di blocco 2 di Temporal Ops, a metà strada. Prima: aperto ai pedoni sul lato ovest.
static func _posto_di_blocco(l: Node3D, k) -> void:
	var z := -46.0
	l.garitta(Vector3(-4.6, Y, z), 90.0, PRIMA)
	_solo_palo(l, l.settore7("boom_gate", Vector3(2.8, Y, z), 180.0, PRIMA), PRIMA)
	k.muro(-.2, z - .15, 5.8, z + .15, Y, Y + 1.1, PRIMA)
	for x in [-1.6, 1.6]:
		l.settore7("road_barrier", Vector3(x, Y, z + 6.0), 0.0 if x < 0 else 20.0, PRIMA)
	l.settore7("yard_floodlight", Vector3(5.6, Y, z + 2.0), -90.0, PRIMA)
	l.settore7("yard_floodlight", Vector3(-5.6, Y, z - 3.0), 90.0, PRIMA)
	k.luce(Vector3(4.8, Y + 4.0, z + 1.6), Color("#ffe2b0"), 3.0, 14.0, PRIMA, true)
	k.luce(Vector3(-4.8, Y + 4.0, z - 2.6), Color("#ffe2b0"), 2.4, 12.0, PRIMA, false)
	# La radio da campo su due casse, accanto alla garitta (non a mezz'aria).
	l.settore7("ration_supply_crate", Vector3(-3.15, Y, z + 1.05), 85.0, PRIMA)
	l.settore7("ration_supply_crate", Vector3(-3.15, Y + .3, z + 1.05), 93.0, PRIMA)
	l.settore7("field_radio", Vector3(-3.15, Y + .6, z + 1.0), 60.0, PRIMA)
	l.settore7("portable_antenna", Vector3(-3.1, Y, z + 1.85), 0.0, PRIMA)
	# Il cartello del posto di blocco appeso a un portale: due montanti sui cordoli e la traversa.
	_portale(l, k, 5.5, z - .1, Y + 3.75, PRIMA)
	k.targa("TEMPORAL OPERATIONS · CHECKPOINT 2 · PASSES READY", Vector3(0, Y + 3.4, z - .1), 0.0, Vector2(4.6, .42),
			Color("#e8e2cf"), Color("#1d2421"), PRIMA, 44)
	k.kit("Street_BarrierConcrete_Overgrown", Vector3(3.6, Y, z - 8.0), 0.0, PRIMA, true)
	# Due soldati: uno alla sbarra, uno alla garitta che si guarda attorno.
	var soldati: Node3D = SOLDATI.new()
	soldati.name = "Soldati"
	soldati.posti = [Transform3D(Basis(), Vector3(1.2, Y, z + 1.2)), Transform3D(Basis(), Vector3(2.2, Y, z + 1.8)),
			Transform3D(Basis(), Vector3(-3.0, Y, z - 2.3))]
	l.add_child(soldati)
	# Dopo: la garitta sfondata, la sbarra spezzata, la pattuglia ribaltata contro il muro.
	l.garitta(Vector3(-4.6, Y, z), 96.0, DOPO)
	var sbarra: Node3D = l.settore7("boom_gate", Vector3(2.8, Y, z), 180.0, DOPO)
	sbarra.rotation_degrees.x = 12.0
	_solo_palo(l, sbarra, DOPO)
	k.veicolo("Vehicle_Patrol_Overgrown", Vector3(4.0, Y, z - 4.5), 160.0, DOPO)
	k.kit("Street_BarrierBroken_Overgrown", Vector3(-2.2, Y, z + 5.0), 30.0, DOPO, true)


## Nel Dopo la scarpata est è franata: terra, cemento del muro, un albero di traverso. Non si passa.
## Nel Prima lì c'è solo la strada.
static func _frana(l: Node3D, k) -> void:
	var z := FRANA_Z
	var terra: Material = k.colore(Color("#4b4636"), .95)
	k.blocco(-6.2, z - 3.0, 6.2, z + 3.0, Y, Y + 2.2, null, DOPO, true)
	for i in 9:
		var t := float(i) / 8.0
		var cumulo: StaticBody3D = k.scatola(Vector3(lerpf(5.5, -5.0, t), Y + .9 - absf(t - .4) * 1.2, z + sin(t * 9.0) * 1.4),
				Vector3(3.0, 1.8 + (1.0 - absf(t - .4)) * 1.6, 3.6), terra, DOPO, false)
		cumulo.rotation_degrees.y = t * 70.0
	k.blocco(4.6, z - 4.0, 6.6, z + 3.6, Y, Y + 4.4, k.colore(Color("#5c5d55"), .95), DOPO, false)
	k.kit("Vegetation_RainTree_Mature", Vector3(1.0, Y + 1.6, z - .5), 80.0, DOPO, false, Vector3(1.0, .9, 1.0)).rotation_degrees.z = 82.0
	k.kit("Street_FenceCollapsed_Overgrown", Vector3(-2.0, Y + 1.0, z + 2.2), 20.0, DOPO)
	for p in [Vector3(-4.2, Y, z + 3.4), Vector3(3.0, Y, z + 3.6), Vector3(-1.0, Y + 1.8, z)]:
		k.kit("Vegetation_SwordFern_Mature", p, p.x * 40.0, DOPO)
	l.settore7("broken_concrete_cluster", Vector3(-3.6, Y, z + 3.4), 20.0, DOPO)
	l.settore7("broken_concrete_cluster", Vector3(3.8, Y, z + 3.2), -40.0, DOPO)


static func _dettagli(l: Node3D, k) -> void:
	# Lampioni lungo il muro ovest (Prima accesi, Dopo piegati e spenti).
	for z in [-26.0, -38.0, -52.0, -70.0, -84.0]:
		k.kit("Street_LampBent_Overgrown", Vector3(-5.6, Y, z), 90.0, DOPO)
		l.settore7("yard_floodlight", Vector3(-5.8, Y, z), 90.0, PRIMA)
		k.luce(Vector3(-4.6, Y + 4.2, z), Color("#ffe8c4"), 1.6, 10.0, PRIMA, false)
	# Prima: coni, il furgone dei tecnici in sosta, i rimorchi.
	k.veicolo("Vehicle_BoxTruck_Abandoned", Vector3(3.6, Y, -78.0), 0.0, PRIMA)
	k.veicolo("Vehicle_BoxTruck_Overgrown", Vector3(3.4, Y, -77.6), 6.0, DOPO)
	for z in [-30.0, -33.0, -66.0, -69.0]:
		l.settore7("security_bollard", Vector3(4.6, Y, z), 0.0, PRIMA)
	# Dopo: erba alta lungo i muri, foglie, pozzanghere, una sedan dimenticata.
	var caso := RandomNumberGenerator.new()
	caso.seed = 77
	for i in 40:
		var z := caso.randf_range(FINE + 3.0, INIZIO - 3.0)
		var x: float = caso.randf_range(4.2, 5.9) * (1 if caso.randf() < .5 else -1)
		k.kit("Vegetation_NeedleGrass_Mature" if caso.randf() < .6 else "Vegetation_SwordFern_Mature",
				Vector3(x, Y, z), caso.randf() * 360.0, DOPO, false, Vector3.ONE * caso.randf_range(.9, 1.5))
	for i in 10:
		k.kit("Vegetation_DriftLeaves_Mature", Vector3(caso.randf_range(-4, 4), Y + .01, caso.randf_range(FINE + 3.0, INIZIO - 3.0)),
				caso.randf() * 360.0, DOPO)
	k.veicolo("Vehicle_Sedan_Overgrown", Vector3(-3.4, Y, -32.0), -12.0, DOPO)
	k.acqua(-3.0, -40.0, 2.0, -45.0, Y + .03, DOPO)
	k.acqua(-1.5, -80.0, 3.5, -86.0, Y + .03, DOPO)


## Sulle scarpate: alberi (giovani e potati nel Prima, enormi nel Dopo), arbusti.
static func _alberi(l: Node3D, k) -> void:
	var caso := RandomNumberGenerator.new()
	caso.seed = 9
	var z := INIZIO - 2.0
	while z > FINE - 10.0:
		for s in [-1, 1]:
			var nome: String = ["Vegetation_RainTree_Mature", "Vegetation_Banyan_Mature", "Vegetation_Willow_Mature"][caso.randi() % 3]
			var x: float = s * caso.randf_range(10.0, 18.0)
			k.albero(nome, Vector3(x, Y + 4.5, z + caso.randf_range(-3, 3)), caso.randf() * 360.0, .45, caso.randf_range(.9, 1.2))
			if caso.randf() < .7:
				k.kit("Vegetation_SwordFern_Mature", Vector3(s * caso.randf_range(7.5, 9.5), Y + 4.5, z + caso.randf_range(-3, 3)),
						caso.randf() * 360.0, COMUNE, false, Vector3.ONE * 1.3)
		z -= 11.0


## Il raccordo con il cortile del Service Annex (il guscio della scala A3, oltre il cancello: x −4,55..5,45,
## da z −18 al posto di blocco a z −9,8, poi la scala sotto terra). Niente vuoto attorno: il pavimento della
## strada arriva al cancello, i varchi tra i muri del cortile e quelli della trincea sono chiusi, e attorno al
## cortile e sopra la scala c'è il terrapieno, alla quota della terra sulle scarpate, con il muro di sostegno.
const CORTILE_ANNEX := Rect2(-5.6, -18.0, 11.2, 8.2)
static func _cortile_annex(l: Node3D, k) -> void:
	var cem_p: Material = k.pbr("worn_concrete_floor", Color("#c2bdb0"), 3.0, .5)
	var cem_d: Material = k.pbr("concrete_floor_damaged_01", Color("#8f9085"), 3.0, 1.6)
	var terra_p: Material = k.pbr("forest_ground_04", Color("#6d6a55"), 4.0, .6) if _pbr(k, "forest_ground_04") else k.colore(Color("#5d5c4a"))
	var terra_d: Material = k.pbr("forest_ground_04", Color("#4a5040"), 4.0, 1.4) if _pbr(k, "forest_ground_04") else k.colore(Color("#3f463a"))
	# Il cancello del cortile è a z −18: lì finisce il pavimento della strada (_suolo) e comincia quello dell'Annex.
	var z_cancello := INIZIO + 1.0
	var z_fronte := CORTILE_ANNEX.end.y
	var x_c := CORTILE_ANNEX.end.x
	for ep in [PRIMA, DOPO]:
		var cem: Material = cem_p if ep == PRIMA else cem_d
		var terra: Material = terra_p if ep == PRIMA else terra_d
		for s in [-1, 1]:
			# Tra il muro del cortile e quello della trincea: pieno, fino alla terra.
			k.blocco(s * 5.45, z_cancello - .3, s * 6.6, INIZIO + 6.0, Y, Y + 4.5, cem, ep, false)
			# Il muro di sostegno attorno al cortile, dietro il suo muro basso, fino al posto di blocco.
			k.blocco(s * x_c, INIZIO + 6.0, s * (x_c + .4), z_fronte + .1, Y, Y + 4.5, cem, ep, false)
			k.blocco(s * (x_c - .1), INIZIO + 6.0, s * (x_c + .5), z_fronte + .1, Y + 4.5, Y + 4.7, cem, ep, false)
			# La terra ai lati del cortile e della scala, alla quota delle scarpate.
			k.blocco(s * (x_c + .4), INIZIO + 6.0, s * 40.0, 70.0, Y + 4.2, Y + 4.5, terra, ep, false)
		# Sopra il posto di blocco: il muro di sostegno sopra la porta della scala, e la terra sopra la scala.
		k.blocco(-x_c - .4, z_fronte - .1, x_c + .4, z_fronte + .3, Y + 3.3, Y + 4.7, cem, ep, false)
		k.blocco(-x_c - .4, z_fronte + .3, x_c + .4, 70.0, Y + 4.2, Y + 4.5, terra, ep, false)
	for s in [-1, 1]:
		k.muro(s * 5.45, z_cancello - .3, s * 6.6, INIZIO + 6.0, Y, Y + 4.5)
		k.muro(s * x_c, INIZIO + 6.0, s * (x_c + .4), z_fronte + .1, Y, Y + 4.7)
	# Nel Prima il cancello del cortile è chiuso: oltre alla collisione del guscio dell'Annex, una lastra lungo la
	# sua luce (quella del guscio, fatta di triangoli sottili, a volte si lasciava passare di corsa).
	k.muro(-2.8, z_cancello - .15, 2.8, z_cancello + .15, Y, Y + 3.0, PRIMA)
	# Nel Dopo l'edera scende dal muro di sostegno, sul terrapieno alberi e cespugli.
	for s in [-1, 1]:
		k.kit("Vegetation_VineSwag4m_Mature", Vector3(s * (x_c + .05), Y + 4.5, -13.0), -90.0 * s, DOPO)
		k.kit("Vegetation_IvyPanel4m_Mature", Vector3(s * x_c, Y, -12.0), -90.0 * s, DOPO)
	k.kit("Vegetation_HangingVines_Mature", Vector3(0, Y + 4.4, z_fronte - .15), 0.0, DOPO, false, Vector3(1.4, 1.2, 1.0))
	var caso := RandomNumberGenerator.new()
	caso.seed = 4242
	for i in 7:
		var p := Vector3(caso.randf_range(-24.0, 24.0), Y + 4.5, caso.randf_range(z_fronte + 4.0, 40.0))
		k.albero(["Vegetation_RainTree_Mature", "Vegetation_Banyan_Mature", "Vegetation_Willow_Mature"][i % 3], p,
				caso.randf() * 360.0, .45, caso.randf_range(.9, 1.2))
	for i in 10:
		k.kit("Vegetation_SwordFern_Mature", Vector3(caso.randf_range(-14.0, 14.0), Y + 4.5, caso.randf_range(z_fronte + 1.0, 30.0)),
				caso.randf() * 360.0, COMUNE, false, Vector3.ONE * 1.3)


## Il Prima della strada: non solo i lampioni. Una pattuglia in sosta, il cartello delle precedenze, le transenne
## pronte davanti al piazzale (05:58: il convoglio sta per passare).
static func _prima_vivo(l: Node3D, k) -> void:
	k.veicolo("Vehicle_Patrol_Abandoned", Vector3(3.9, Y, -29.0), 0.0, PRIMA)
	l.settore7("incident_route_board", Vector3(-5.4, Y, -24.0), 90.0, PRIMA)
	for x in [-3.2, 3.2]:
		l.settore7("road_barrier", Vector3(x, Y, -88.0), 0.0, PRIMA)
	l.settore7("security_bollard", Vector3(-4.8, Y, -58.0), 0.0, PRIMA)
	l.settore7("security_bollard", Vector3(-4.8, Y, -61.0), 0.0, PRIMA)


## Lo skyline del Sector 7 oltre le scarpate, verso ovest e verso est.
static func _sfondo(l: Node3D, k) -> void:
	k.torre_sfondo("ConcreteHabitat", Vector3(-70, Y, -40), 20.0)
	k.torre_sfondo("GlassTower", Vector3(-85, Y, -90), -10.0, 1.1, 7.0, Vector3(1, 0, 0))
	k.torre_sfondo("LimestoneCrown", Vector3(75, Y, -60), 200.0)
	k.torre_sfondo("TerracottaStack", Vector3(80, Y, -15), 160.0, 1.0, 5.0, Vector3(-1, 0, 0))
	# Dietro il cortile dell'Annex: i palazzi del Sector 7 chiudono il cielo che si vedeva oltre il cancello.
	# ConcreteDrift: nel Prima il kit mette il palazzo intero (ConcreteHabitat), rotto solo nel Dopo.
	k.torre_sfondo("ConcreteDrift", Vector3(-14, Y, 48), 180.0)
	k.torre_sfondo("TerracottaFoundry", Vector3(18, Y, 58), 200.0, 1.0, 4.0, Vector3(0, 0, 1))
	k.torre_sfondo("LimestoneExchange", Vector3(-40, Y, 34), 150.0)

extends RefCounted
## Il posto della Line 2 Transit Police su Station Avenue (x 30..60, z -76..-32), piano terra.
##
##   Atrio        x 30..42, z -32..-58   porta sul viale (Prima chiusa a chiave, Dopo sfondata).
##                                       Nel Dopo: tre creature (lo scontro della zona).
##   Porta staff  x 42, z -39..-41       Prima: codice, chiusa. Dopo: scardinata.
##   Corridoio    x 42..45, z -32..-76   Dopo: crollato a z -43..-49 (si passa solo nel Prima).
##   Armeria      x 45..60, z -32..-46   Prima: munizioni. Dopo: il biglietto del tentativo 05.
##   Sergente     x 45..60, z -46..-60   Prima: le chiavi della Line 2 (anello L2-CS) e il registro.
##   Barriera     x 45..60, z -60..-76   Prima: con le chiavi si abbassa la barriera antiallagamento
##                                       della stazione di Calder Square. Resta giù anche nel Dopo.
##   Retro        x 30..42, z -58..-76   porta sulla piazza (Prima chiusa, si apre da dentro; Dopo aperta).

const PRIMA := 0
const DOPO := 1
const COMUNE := -1
const T := preload("res://Game/Citta/testi_citta.gd")
const CADAVERI := preload("res://Game/Fase1/effetti/cadaveri.gd")
const X0 := 30.0
const X1 := 60.0
const ZA := -32.0
const ZB := -76.0
const H := 3.45
const MURO := .3
## Corridoio di servizio e crollo del Dopo.
const CORR := Vector2(42.3, 45.3)
const CROLLO := Vector2(-43.0, -49.0)
const PORTA_STAFF := Vector2(-39.0, -41.0)
const PORTA_INGRESSO := Vector2(-42.8, -45.2)
const PORTA_RETRO := Vector2(34.8, 37.2)

var l: Node3D
var k
var retro_aperto := false
var anta_retro: StaticBody3D
var punto_retro: Area3D
var punto_chiavi: Area3D
var anello: Node3D
var leva: Node3D
var mat := {}


func _init(livello: Node3D) -> void:
	l = livello
	k = livello.k


func dentro(p: Vector3) -> bool:
	return p.x > X0 + MURO and p.x < X1 - MURO and p.z < ZA - MURO and p.z > ZB + MURO and p.y < H


func nel_corridoio(p: Vector3) -> bool:
	return dentro(p) and p.x > CORR.x and p.x < CORR.y


func nel_corridoio_sud(p: Vector3) -> bool:
	return nel_corridoio(p) and p.z > CROLLO.x


## Oltre il crollo: corridoio nord, ufficio del sergente, sala della barriera, retro.
func corridoio_superato(p: Vector3) -> bool:
	if not dentro(p):
		return false
	if p.x < CORR.x:
		return p.z < -58.3
	return p.z < CROLLO.y


func costruisci() -> void:
	_materiali()
	_involucro()
	_ingresso()
	_atrio()
	_corridoio()
	_armeria()
	_ufficio()
	_barriera()
	_retro()
	_luci()
	_corpi()


func _materiali() -> void:
	mat.pav_p = k.pbr("old_linoleum_flooring_01", Color("#a7a291"), 1.6, .6)
	mat.pav_d = k.pbr("old_linoleum_flooring_01", Color("#5e5b50"), 1.6, 1.9)
	mat.par_p = k.pbr("painted_plaster_wall", Color("#c9c3b0"), 2.0, .7)
	mat.par_d = k.pbr("peeling_painted_wall", Color("#7f7b6c"), 1.8, 1.9)
	mat.zoc_p = k.pbr("painted_plaster_wall", Color("#3e5266"), 1.6, .6)
	mat.zoc_d = k.pbr("peeling_painted_wall", Color("#3a4246"), 1.6, 1.8)
	mat.sof_p = k.pbr("ceiling_interior", Color("#c4c1b6"), 2.2, .5)
	mat.sof_d = k.pbr("ceiling_interior", Color("#5f5d55"), 2.2, 1.8)
	mat.est_p = k.pbr("concrete_wall_008", Color("#b0a998"), 2.4, .8)
	mat.est_d = k.pbr("concrete_wall_008", Color("#6c6a60"), 2.4, 1.8)
	mat.metallo = k.pbr("rusty_painted_metal", Color("#43586a"), 1.2, .6)
	mat.metallo_d = k.pbr("rusty_metal_02", Color("#6f6152"), 1.2, 1.4)
	mat.vetro = k.colore(Color(.55, .65, .68, .28), .05, .2)
	mat.telaio = k.colore(Color("#2d3135"), .5, .6)


## Parete con zoccolo nelle due epoche (visiva) e collisione comune. Da (x0,z0) a (x1,z1), larga MURO.
func _parete(x0: float, z0: float, x1: float, z1: float, y0 := 0.0, y1 := H, esterna := false) -> void:
	k.muro(x0, z0, x1, z1, y0, y1)
	if y0 < .1:
		k.occlusore(Vector3((x0 + x1) * .5, (y0 + y1) * .5, (z0 + z1) * .5),
				Vector3(absf(x1 - x0), y1 - y0, absf(z1 - z0)))
	for ep in [PRIMA, DOPO]:
		var faccia: Material = (mat.est_p if ep == PRIMA else mat.est_d) if esterna else (mat.par_p if ep == PRIMA else mat.par_d)
		k.blocco(x0, z0, x1, z1, y0, y1, faccia, ep, false)
		if y0 < .1:
			var allarga := .02
			k.blocco(minf(x0, x1) - allarga, maxf(z0, z1) + allarga, maxf(x0, x1) + allarga, minf(z0, z1) - allarga,
					0.0, .9, mat.zoc_p if ep == PRIMA else mat.zoc_d, ep, false)


## Muro lungo X (z costante) con le aperture `vani` [[x0, x1, altezza]].
func _muro_x(z: float, x0: float, x1: float, vani: Array, esterna := false) -> void:
	var x := x0
	for v in vani:
		if v[0] > x:
			_parete(x, z + MURO * .5, v[0], z - MURO * .5, 0.0, H, esterna)
		_parete(v[0], z + MURO * .5, v[1], z - MURO * .5, v[2], H, esterna)
		x = v[1]
	if x < x1:
		_parete(x, z + MURO * .5, x1, z - MURO * .5, 0.0, H, esterna)


## Muro lungo Z (x costante) con le aperture `vani` [[z0, z1, altezza]] (z0 > z1).
func _muro_z(x: float, z0: float, z1: float, vani: Array, esterna := false) -> void:
	var z := z0
	for v in vani:
		if v[0] < z:
			_parete(x - MURO * .5, z, x + MURO * .5, v[0], 0.0, H, esterna)
		_parete(x - MURO * .5, v[0], x + MURO * .5, v[1], v[2], H, esterna)
		z = v[1]
	if z > z1:
		_parete(x - MURO * .5, z, x + MURO * .5, z1, 0.0, H, esterna)


func _involucro() -> void:
	# Pavimento e soffitto (nel Dopo l'atrio ha un buco nel soffitto: piove dentro la luce grigia).
	for ep in [PRIMA, DOPO]:
		k.blocco(X0, ZA, X1, ZB, .004, .012, mat.pav_p if ep == PRIMA else mat.pav_d, ep, false)
	k.blocco(X0, ZA, X1, ZB, H, H + .3, mat.sof_p, PRIMA, false)
	var buco := Rect2(33.0, -52.0, 4.0, 4.0)
	for r in [[X0, ZA, X1, buco.end.y], [X0, buco.position.y, X1, ZB], [X0, buco.end.y, buco.position.x, buco.position.y],
			[buco.end.x, buco.end.y, X1, buco.position.y]]:
		k.blocco(r[0], r[1], r[2], r[3], H, H + .3, mat.sof_d, DOPO, false)
	k.muro(X0, ZA, X1, ZB, H, H + .3)
	# Muri esterni (porta sul viale a ovest, porta sul retro a sud).
	_muro_z(X0 + MURO * .5, ZA, ZB, [[PORTA_INGRESSO.x, PORTA_INGRESSO.y, 2.7]], true)
	_muro_x(ZA - MURO * .5, X0, X1, [], true)
	_muro_x(ZB + MURO * .5, X0, X1, [[PORTA_RETRO.x, PORTA_RETRO.y, 2.5]], true)
	_muro_z(X1 - MURO * .5, ZA, ZB, [], true)
	# Muri interni.
	_muro_z(42.15, ZA, -58.0, [[PORTA_STAFF.x, PORTA_STAFF.y, 2.3]])
	_muro_z(42.15, -58.6, ZB, [[-68.0, -70.0, 2.3]])
	_muro_x(-58.3, X0, 42.0, [])
	_muro_z(45.45, ZA, ZB, [[-38.5, -40.0, 2.2], [-52.0, -53.5, 2.2], [-66.0, -67.5, 2.2]])
	_muro_x(-46.15, 45.6, X1, [])
	_muro_x(-60.15, 45.6, X1, [])
	_facciata_terra()
	# Finestre sulla facciata (vetro opaco di sporco, inferriate): da fuori si vede un interno.
	for z in [-36.0, -52.0, -64.0, -70.0]:
		_finestra_ovest(z)


## Il piano terra visto da fuori: zoccolo di pietra, lesene ogni 4 m, fascia marcapiano sotto i moduli.
func _facciata_terra() -> void:
	var pietra_p: Material = k.pbr("concrete_wall_006", Color("#c2b8a3"), 1.4, .6)
	var pietra_d: Material = k.pbr("concrete_wall_006", Color("#6f6a5e"), 1.4, 1.8)
	for ep in [PRIMA, DOPO]:
		var m: Material = pietra_p if ep == PRIMA else pietra_d
		# Lato viale (ovest) e lato Calder Road (nord) e lato piazza (sud).
		k.blocco(X0 - .12, ZA, X0, ZB, 0.0, .6, m, ep, false)
		k.blocco(X0 - .18, ZA, X0, ZB, 3.2, 3.5, m, ep, false)
		k.blocco(X0, ZA + .12, X1, ZA, 0.0, .6, m, ep, false)
		k.blocco(X0, ZA + .18, X1, ZA, 3.2, 3.5, m, ep, false)
		k.blocco(X0, ZB, X1, ZB - .12, 0.0, .6, m, ep, false)
		k.blocco(X0, ZB, X1, ZB - .18, 3.2, 3.5, m, ep, false)
		var z := ZA - 2.0
		while z > ZB + 1.0:
			if absf(z - (PORTA_INGRESSO.x + PORTA_INGRESSO.y) * .5) > 2.2:
				k.blocco(X0 - .22, z + .3, X0, z - .3, 0.0, 3.2, m, ep, false)
			z -= 4.0
		var x := X0 + 2.0
		while x < X1 - 1.0:
			k.blocco(x - .3, ZA + .22, x + .3, ZA, 0.0, 3.2, m, ep, false)
			if absf(x - (PORTA_RETRO.x + PORTA_RETRO.y) * .5) > 2.0:
				k.blocco(x - .3, ZB, x + .3, ZB - .22, 0.0, 3.2, m, ep, false)
			x += 4.0


func _finestra_ovest(z: float) -> void:
	for ep in [PRIMA, DOPO]:
		k.blocco(X0 - .04, z + .9, X0 + .02, z - .9, 1.1, 2.6, mat.vetro if ep == PRIMA
				else k.colore(Color(.12, .14, .13, .7), .3), ep, false)
		k.blocco(X0 - .08, z + 1.0, X0 - .02, z - 1.0, 1.0, 1.1, mat.telaio, ep, false)
		k.blocco(X0 - .08, z + 1.0, X0 - .02, z - 1.0, 2.6, 2.7, mat.telaio, ep, false)
		for dz in [-.6, -.2, .2, .6]:
			k.blocco(X0 - .1, z + dz + .02, X0 - .06, z + dz - .02, 1.1, 2.6, mat.telaio, ep, false)


# --- Ingresso sul viale -----------------------------------------------------------------------------

func _ingresso() -> void:
	var zc := (PORTA_INGRESSO.x + PORTA_INGRESSO.y) * .5
	# Gradino e pensilina con la fascia dell'insegna (palazzi_citta.gd ci mette la scritta).
	k.blocco(X0 - 1.2, PORTA_INGRESSO.x + .8, X0, PORTA_INGRESSO.y - .8, 0.0, .04,
			k.pbr("concrete_wall_006", Color("#9a968b"), 1.2), COMUNE, false)
	for ep in [PRIMA, DOPO]:
		k.blocco(X0 - 1.6, PORTA_INGRESSO.x + 1.7, X0, PORTA_INGRESSO.y - 1.7, 2.85, 3.25,
				mat.metallo if ep == PRIMA else mat.metallo_d, ep, false)
	# PRIMA: due ante di vetro chiuse, cartello sul vetro.
	for s in [-1.0, 1.0]:
		var centro: float = zc + s * .6
		k.blocco(X0 - .02, centro + .58, X0 + .06, centro - .58, 0.0, 2.65, mat.vetro, PRIMA, false)
		k.blocco(X0 - .04, centro + .6, X0 + .08, centro - .6, 0.0, .12, mat.telaio, PRIMA, false)
		k.blocco(X0 - .04, centro + .6, X0 + .08, centro + .52, 0.0, 2.65, mat.telaio, PRIMA, false)
	k.blocco(X0, PORTA_INGRESSO.x, X0 + .1, PORTA_INGRESSO.y, 0.0, 2.7, null, PRIMA, true)
	k.targa("CLOSED\nALL OFFICERS ON\nEVACUATION DUTY", Vector3(X0 - .02, 1.5, zc + .6), -90, Vector2(.55, .42),
			Color("#f2efe4"), Color("#8c1d16"), PRIMA, 32)
	l.usabile(Vector3(X0 - .5, 1.1, zc), Vector3(.6, 1.2, 2.0), PRIMA, func(): return "Try the door",
			func(): l.messaggio("Locked. Through the glass: rows of chairs, the duty desk, a lit corridor beyond."))
	# DOPO: telai storti, vetri a terra.
	k.blocco(X0 - .04, PORTA_INGRESSO.x, X0 + .08, PORTA_INGRESSO.x - .1, 0.0, 2.65, mat.telaio, DOPO, false)
	k.blocco(X0 - .04, PORTA_INGRESSO.y + .1, X0 + .08, PORTA_INGRESSO.y, 0.0, 2.65, mat.telaio, DOPO, false)
	var anta = k.blocco(X0 + .5, zc + 1.2, X0 + .58, zc + .05, 0.0, 2.6, mat.telaio, DOPO, false)
	anta.rotation.y = deg_to_rad(-38.0)
	var caso := RandomNumberGenerator.new()
	caso.seed = 4471
	for i in range(12):
		var p := Vector3(X0 + caso.randf_range(.3, 2.8), .006, zc + caso.randf_range(-1.6, 1.6))
		k.scatola(p, Vector3(caso.randf_range(.08, .3), .01, caso.randf_range(.08, .3)), mat.vetro, DOPO, false, caso.randf() * 90.0)


# --- Atrio ------------------------------------------------------------------------------------------

func _atrio() -> void:
	# Banco di servizio lungo il lato est dell'atrio (dietro: la porta staff).
	for ep in [PRIMA, DOPO]:
		var legno: Material = k.pbr("wood_table_worn", Color("#7a6550") if ep == PRIMA else Color("#4a3f33"), 1.0, 1.0)
		k.blocco(38.6, -34.5, 39.4, -46.5, 0.0, 1.05, legno, ep, false)
		k.blocco(38.4, -34.4, 39.6, -46.6, 1.05, 1.1, mat.telaio, ep, false)
	k.muro(38.6, -34.5, 39.4, -46.5, 0.0, 1.1)
	k.targa("DUTY DESK", Vector3(38.6, .7, -40.5), -90, Vector2(1.0, .22), Color("#1b2f4a"), Color("#eef1f4"), PRIMA, 40)
	# Sul banco (Prima): monitor, telefono, registri. Nel Dopo: il monitor rovesciato, carte.
	k.oxy("Office", "SM_CRT_Monitor_001", Vector3(39.0, 1.1, -42.4), 180, PRIMA)
	k.oxy("Office", "SM_Landline_Phone", Vector3(39.0, 1.1, -40.9), 160, PRIMA)
	k.oxy("Office", "SM_Paper_Pack_001", Vector3(39.0, 1.1, -38.2), 10, PRIMA)
	k.oxy("Office", "SM_Binder_001", Vector3(39.1, 1.1, -36.6), 90, PRIMA)
	k.oxy("Office", "SM_Tent_Calendar_001", Vector3(38.95, 1.1, -44.6), 180, PRIMA)
	k.oxy("Office", "SM_Paper_Sheet_001", Vector3(38.9, 1.1, -39.6), 30, DOPO)
	# Dietro il banco: la scrivania del piantone e la sua sedia.
	k.oxy("Office", "SM_Table_Type_2_001", Vector3(41.5, 0, -36.6), 90, PRIMA, true)
	k.oxy("Office", "SM_Office_Chair_001", Vector3(40.3, 0, -36.6), 0, PRIMA)
	k.kit("Interior_DeskBroken_Damp", Vector3(40.9, 0, -36.8), 80, DOPO, true)
	# PRIMA: la sala d'attesa della registrazione, sedie in fila, panche, il distributore.
	for fila in range(3):
		for i in range(4):
			k.ph("SchoolChair_01", Vector3(32.2 + fila * 2.0, 0, -48.5 - i * .6), 90, PRIMA, false, .82)
	k.blocco(31.7, -48.0, 36.6, -50.8, 0.0, .5, null, PRIMA, true)
	k.oxy_a_muro("Subway", "SM_Bench_Hall_001", Vector3(30.3, 0, -36.2), Vector3(1, 0, 0), COMUNE)
	k.oxy_a_muro("Subway", "SM_Bench_Hall_001", Vector3(30.3, 0, -54.2), Vector3(1, 0, 0), PRIMA)
	k.oxy_a_muro("Subway", "SM_Vending_Machine_Type_2_001", Vector3(31.4, 0, -58.15), Vector3(0, 0, 1), COMUNE)
	k.oxy_a_muro("Subway", "SM_Trash_Can_001", Vector3(37.0, 0, -32.3), Vector3(0, 0, -1), PRIMA)
	k.oxy_a_muro("Office", "SM_Table_Type_1_001", Vector3(30.3, 0, -40.0), Vector3(1, 0, 0), PRIMA)
	var tavolo = k.oxy_a_muro("Office", "SM_Table_Type_1_001", Vector3(30.6, 0, -40.0), Vector3(1, 0, 0), DOPO)
	tavolo.rotation.y += deg_to_rad(7.0)
	k.oxy("Office", "SM_Paper_Pack_001", Vector3(31.0, .75, -39.6), 20, PRIMA)
	k.oxy("Office", "SM_ArchiveBox_001", Vector3(31.0, .75, -40.6), 80, PRIMA)
	k.oxy("Office", "SM_Office_Chair_001", Vector3(32.2, 0, -40.0), 90, PRIMA)
	# Pareti: bacheca, orologio, la mappa dell'evacuazione, l'idrante, la videocamera.
	k.appendi("Wall_NoticeBoard", Vector3(30.3, 0, -51.0), 90, 1.55)
	k.appendi("Wall_WallClock", Vector3(35.0, 0, -32.3), 180, 2.65)
	k.appendi("State_EvacuationMap", Vector3(36.0, 0, -58.15), 0, 1.6)
	k.appendi("Wall_FireHoseCabinet", Vector3(42.0, 0, -55.0), -90, 1.15)
	k.oxy("Office", "SM_CCTV_Camera_001", Vector3(41.85, H - .12, -32.5), -135, COMUNE, false, 2.4)
	k.targa("LINE 2 SERVICE SUSPENDED\nTEMPORAL OPERATIONS ORDER 0430", Vector3(35.5, 2.0, -32.3), 180,
			Vector2(2.2, .5), Color("#efe9d5"), Color("#2a2a2a"), PRIMA, 36)
	k.ph("korean_fire_extinguisher_01", Vector3(33.6, 0, -57.8), 30, PRIMA, false, .65)
	# DOPO: sedie rovesciate, carte per terra, il soffitto venuto giù, radici, il pasto delle creature.
	for p in [Vector3(32.4, 0, -47.0), Vector3(35.6, 0, -51.5), Vector3(33.4, 0, -55.6), Vector3(36.6, 0, -38.0)]:
		k.ph("SchoolChair_01", p, p.x * 41.0, DOPO, false, .82)
	var caso := RandomNumberGenerator.new()
	caso.seed = 913
	for i in range(14):
		k.oxy("Office", "SM_Paper_Sheet_001", Vector3(caso.randf_range(31.0, 38.0), .004, caso.randf_range(-35.0, -57.0)),
				caso.randf() * 360.0, DOPO)
	k.kit("Interior_CeilingFallen_Damp", Vector3(35.0, 0, -50.0), 20, DOPO, false, Vector3.ONE * 1.6)
	k.kit("Vegetation_HangingVines_Mature", Vector3(35.0, H - 1.2, -50.0), 0, DOPO)
	k.kit("Vegetation_SwordFern_Mature", Vector3(34.0, 0, -49.0), 0, DOPO)
	k.kit("Vegetation_MossCushion_Mature", Vector3(36.0, 0, -51.0), 40, DOPO)
	k.acqua(33.2, -48.2, 36.8, -51.8, .02, DOPO)
	k.ph("rock_moss_set_01", Vector3(35.0, 0, -49.4), 30, DOPO, true, 1.6)


# --- Porta staff e corridoio -------------------------------------------------------------------------

func _corridoio() -> void:
	var zc := (PORTA_STAFF.x + PORTA_STAFF.y) * .5
	# PRIMA: porta blindata chiusa a codice. DOPO: scardinata, a terra nel corridoio.
	k.blocco(42.05, PORTA_STAFF.x, 42.25, PORTA_STAFF.y, 0.0, 2.3, mat.metallo, PRIMA, true)
	k.targa("STAFF ONLY", Vector3(42.05, 1.85, zc), -90, Vector2(.6, .16), Color("#8c1d16"), Color("#f4efe2"), PRIMA, 36)
	k.appendi("Lab_BadgeReader", Vector3(42.0, 0, PORTA_STAFF.x + .35), -90, 1.2)
	l.usabile(Vector3(41.6, 1.2, zc), Vector3(.5, 1.2, 1.8), PRIMA, func(): return "Try the staff door",
			func(): l.messaggio("Keypad lock. Only the duty sergeant had the code."))
	var anta = k.blocco(42.6, PORTA_STAFF.x, 44.8, PORTA_STAFF.x - .12, .02, .2, mat.metallo_d, DOPO, false)
	anta.rotation.y = deg_to_rad(6.0)
	# Il crollo del Dopo: lastre del solaio di sopra, tubi, calcinacci fino al soffitto.
	k.blocco(CORR.x, CROLLO.x, CORR.y, CROLLO.y, 0.0, H, null, DOPO, true)
	var cemento: Material = k.pbr("concrete_floor_damaged_01", Color("#5b5b54"), 1.4, 1.6)
	for s in [[Vector3(43.8, 1.2, -44.4), 38.0, 10.0], [Vector3(43.6, 1.6, -47.6), -30.0, -6.0], [Vector3(43.9, .6, -46.0), 8.0, 70.0]]:
		var lastra: StaticBody3D = k.scatola(s[0], Vector3(3.0, .25, 2.8), cemento, DOPO, false)
		lastra.rotation = Vector3(deg_to_rad(s[1]), deg_to_rad(s[2]), 0)
	k.ph("rock_moss_set_01", Vector3(43.8, 0, -43.4), 10, DOPO, false, 2.6)
	k.ph("rock_moss_set_01", Vector3(43.6, 0, -48.6), 200, DOPO, false, 2.6)
	# Tubi sotto il soffitto lungo tutto il corridoio, con le staffe (nel Dopo spezzati al crollo).
	_tubi(Vector2(44.8, 45.05), ZA - .3, ZB + .3)
	# Armadietti del personale, estintore, cassetta elettrica, le plafoniere a gabbia.
	for z in [-50.4, -51.0, -51.6, -56.6, -57.2, -57.8]:
		k.oxy_a_muro("Office", "SM_Locker_001", Vector3(42.3, 0, z), Vector3(1, 0, 0), COMUNE)
	k.ph("korean_fire_extinguisher_01", Vector3(45.05, 0, -62.5), -90, PRIMA, false, .65)
	k.appendi("Wall_JunctionBox", Vector3(45.3, 0, -62.0), -90, 1.9)
	k.appendi("Wall_NoticeBoard", Vector3(45.3, 0, -58.5), -90, 1.55)
	for z in [-36.0, -58.0, -72.0]:
		k.appendi("Wall_CagedWallLight", Vector3(45.3, 0, z), -90, 2.75)
	k.targa("ARMOURY  ·  DUTY SERGEANT  ·  FLOOD CONTROL  →", Vector3(42.3, 2.4, -42.2), 90, Vector2(1.9, .2),
			Color("#1b2f4a"), Color("#eef1f4"), PRIMA, 30)


## Due tubi paralleli sotto il soffitto, da za a zb, con le staffe ogni 3 m. Nel Dopo si interrompono al crollo.
func _tubi(x: Vector2, za: float, zb: float) -> void:
	for ep in [PRIMA, DOPO]:
		var m: Material = mat.metallo if ep == PRIMA else mat.metallo_d
		var tratti := [[za, zb]] if ep == PRIMA else [[za, CROLLO.x + .5], [CROLLO.y - .5, zb]]
		for t in tratti:
			for xi in x:
				var tubo := MeshInstance3D.new()
				var cil := CylinderMesh.new()
				cil.top_radius = .06
				cil.bottom_radius = .06
				cil.height = absf(t[1] - t[0])
				tubo.mesh = cil
				tubo.material_override = m
				tubo.position = Vector3(xi, H - .22, (t[0] + t[1]) * .5)
				tubo.rotation.x = deg_to_rad(90.0)
				l.add_child(tubo)
				l._strato(tubo, ep)
			var z: float = t[0]
			while z > t[1]:
				k.blocco(x.x - .1, z + .03, x.y + .1, z - .03, H - .3, H, m, ep, false)
				z -= 3.0


# --- Stanze ------------------------------------------------------------------------------------------

func _armeria() -> void:
	# Armadietti lungo la parete nord, la rastrelliera, la cassaforte.
	for i in range(6):
		k.oxy_a_muro("Office", "SM_Locker_001", Vector3(47.0 + i * .6, 0, -32.3), Vector3(0, 0, -1), COMUNE)
	var scaffale = k.oxy_a_muro("Office", "SM_Rack_Type_1_001", Vector3(59.7, 0, -38.5), Vector3(-1, 0, 0), COMUNE)
	for i in range(3):
		k.ph("ammo_box", k.sopra(scaffale, 0, -.7 + i * .7), i * 20.0, PRIMA, false, .3)
	k.oxy_a_muro("Office", "SM_Safe_001", Vector3(59.7, 0, -44.8), Vector3(-1, 0, 0), COMUNE)
	k.ph("metal_tool_chest", Vector3(52.0, 0, -45.4), 0, COMUNE, true, 1.0)
	var cassa = k.ph("wooden_military_crate", Vector3(55.0, 0, -38.0), 30, PRIMA, true, 1.1)
	# PRIMA: munizioni sulla cassa, medicazioni nella cassetta a terra.
	l.risorsa(k.sopra(cassa), PRIMA, 12, 0)
	l.risorsa(Vector3(57.6, 0, -44.6), PRIMA, 0, 30)
	k.targa("ARMOURY — SIGN OUT ALL ROUNDS", Vector3(52.0, 2.4, -32.3), 180, Vector2(1.8, .22),
			Color("#1b2f4a"), Color("#eef1f4"), PRIMA, 30)
	# DOPO: saccheggiata. Il tentativo 05 si è fermato qui a dormire: sacco a pelo, il quaderno aperto.
	k.glb("res://Game/Mondo/modelli/sacco_a_pelo.glb", Vector3(51.0, 0, -41.5), 70, DOPO)
	k.glb("res://Game/Mondo/modelli/camice_a_terra.glb", Vector3(53.5, 0, -42.5), 20, DOPO)
	k.ph("vintage_flashlight", Vector3(50.0, 0, -40.6), 40, DOPO, false, .25)
	k.oxy("Office", "SM_Notebook_Openned_001", Vector3(51.6, 0, -40.4), 25, DOPO)
	k.oxy("Survival", "Canned_Beans", Vector3(50.6, 0, -42.4), 0, DOPO)
	k.oxy("Survival", "Plastic_Bottle", Vector3(50.9, 0, -42.6), 0, DOPO)
	k.oxy("Survival", "Ration_Packaging", Vector3(52.3, 0, -42.0), 70, DOPO)
	l.documento_in(Vector3(51.6, .3, -40.4), DOPO, "Read the notebook", "Attempt 05 / notebook in the armoury",
			T.NOTA_TENTATIVO, "nota_05", "nota")
	l.risorsa(Vector3(52.4, 0, -40.2), DOPO, 4, 0)
	# La rastrelliera vuota, appesa alla parete sud: tavola, mensola e cinque supporti.
	var ferro: Material = k.colore(Color("#1e1d1a"), .8, .4)
	k.blocco(53.85, -45.96, 54.75, -46.0, .3, 1.7, k.pbr("wood_table_worn", Color("#5a4a3a"), .8, 1.4), DOPO, false)
	k.blocco(53.85, -45.7, 54.75, -45.96, .3, .36, ferro, DOPO, false)
	for i in range(5):
		k.blocco(53.95 + i * .17, -45.8, 54.01 + i * .17, -45.96, .36, 1.6, ferro, DOPO, false)


func _ufficio() -> void:
	var scrivania = k.ph("metal_office_desk", Vector3(53.0, 0, -53.0), 180, COMUNE, true, 2.0)
	k.kit("Interior_SwivelChair_Damp", Vector3(53.0, 0, -51.8), 180, COMUNE)
	k.kit("Interior_ArchiveCabinet_Damp", Vector3(59.2, 0, -48.5), -90, COMUNE, true)
	k.kit("Interior_ArchiveCabinet_Damp", Vector3(59.2, 0, -50.0), -90, COMUNE, true)
	k.oxy_a_muro("Office", "SM_Closet_Type_1_001", Vector3(59.7, 0, -56.5), Vector3(-1, 0, 0), COMUNE)
	k.oxy_a_muro("Office", "SM_Standing_Printer_001", Vector3(59.7, 0, -59.0), Vector3(-1, 0, 0), PRIMA)
	# Sulla scrivania (Prima): monitor, telefono, radio, registro, calendario. Nel Dopo: carte e polvere.
	k.oxy("Office", "SM_CRT_Monitor_001", k.sopra(scrivania, -.55, .1), 0, PRIMA)
	k.oxy("Office", "SM_Landline_Phone", k.sopra(scrivania, .25, .15), -20, PRIMA)
	k.ph("vintage_radio_transceiver", k.sopra(scrivania, .6, .05), 200, PRIMA, false, .4)
	k.ph("clipboard", k.sopra(scrivania, -.05, -.2), 10, PRIMA, false, .35)
	k.oxy("Office", "SM_Tent_Calendar_001", k.sopra(scrivania, .75, -.25), 0, PRIMA)
	k.oxy("Office", "SM_Paper_Sheet_001", k.sopra(scrivania, 0, 0), 40, DOPO)
	k.oxy("Office", "SM_CRT_Monitor_001", k.sopra(scrivania, -.5, .15), 20, DOPO)
	k.appendi("Wall_WallClock", Vector3(52.0, 0, -46.3), 180, 2.65)
	k.appendi("State_BunkerFloorPlan", Vector3(59.7, 0, -53.5), -90, 1.6)
	# La bacheca delle chiavi: nel Prima l'anello L2-CS è appeso; nel Dopo i ganci sono vuoti.
	var bacheca := Vector3(46.0, 1.5, -56.0)
	k.blocco(45.61, bacheca.z + .6, 45.68, bacheca.z - .6, 1.0, 2.0, k.colore(Color("#9c7a52"), .7), PRIMA, false)
	k.blocco(45.61, bacheca.z + .6, 45.68, bacheca.z - .6, 1.0, 2.0, k.colore(Color("#4f4234"), .9), DOPO, false)
	k.blocco(45.61, bacheca.z + .62, 45.7, bacheca.z - .62, .97, 1.0, mat.telaio, COMUNE, false)
	for i in range(6):
		k.blocco(45.68, bacheca.z + .45 - i * .18, 45.76, bacheca.z + .43 - i * .18, 1.7, 1.72, mat.telaio, COMUNE, false)
	k.targa("KEYS — LINE 2", Vector3(45.6, 2.12, bacheca.z), 90, Vector2(.8, .14), Color("#1b2f4a"), Color("#eef1f4"), COMUNE, 30)
	anello = k.pacchetto("Pickup_Keyring_Prima", Vector3(45.8, 1.5, bacheca.z - .05), 90, PRIMA, false, 1.8)
	anello.set_meta("appeso", true)
	punto_chiavi = l.usabile(Vector3(46.1, 1.6, bacheca.z), Vector3(.5, .7, 1.2), COMUNE,
			func():
				if l.chiavi:
					return ""
				return "Take the Line 2 key ring" if l.epoca == PRIMA else "Look at the key board",
			func():
				if l.epoca == DOPO:
					l.messaggio("Empty hooks. Whoever took the Line 2 ring took it years ago.")
					return
				anello.hide()
				l.prendi_chiavi())
	# Il registro di servizio sulla scrivania (Prima).
	var registro: Vector3 = k.sopra(scrivania, -.05, -.2)
	l.documento_in(registro + Vector3(0, .15, 0), PRIMA, "Read duty log", "Transit Police / duty log",
			T.REGISTRO_SERVIZIO, "registro", "registro")
	k.kit("Vegetation_MossCushion_Mature", Vector3(50.0, 0, -57.0), 0, DOPO)


func _barriera() -> void:
	# Il quadro della barriera antiallagamento della stazione di Calder Square, contro la parete nord.
	var quadro := Vector3(52.5, 0, -75.5)
	k.appendi("Lab_ElectricalPanel", Vector3(50.0, 0, -75.7), 0, 1.3)
	leva = k.pacchetto("Puzzle_GeneratorWithLever_Prima", quadro + Vector3(0, 0, .6), 0, PRIMA, true)
	k.pacchetto("Puzzle_GeneratorWithLever_Dopo", quadro + Vector3(0, 0, .6), 0, DOPO, true)
	k.coppia("Lab_Terminal80s", Vector3(58.8, 0, -68.0), -90, true)
	k.appendi("State_ElectricalWarning", Vector3(54.8, 0, -75.7), 0, 1.7)
	k.targa("CALDER SQ. STATION\nFLOOD BARRIER", Vector3(52.5, 2.3, -75.7), 0, Vector2(1.6, .46),
			Color("#d4b21c"), Color("#151515"), COMUNE, 40)
	k.targa("OPERATING\nINSTRUCTIONS", Vector3(56.4, 1.4, -75.7), 0, Vector2(.42, .56),
			Color("#f1ede0"), Color("#202020"), PRIMA, 28)
	l.documento_in(Vector3(56.4, 1.4, -75.3), PRIMA, "Read instructions", "Flood barrier / operating instructions",
			T.ORDINE_BARRIERA, "istruzioni", "registro")
	l.usabile(quadro + Vector3(0, .8, 1.1), Vector3(1.2, .9, .6), COMUNE,
			func():
				if l.barriera:
					return "" if l.epoca == PRIMA else "Look at the lever"
				if l.epoca == DOPO:
					return "Look at the panel"
				return "Drop the flood barrier" if l.chiavi else "Try the barrier panel",
			func():
				if l.epoca == DOPO:
					l.messaggio("The lever is rusted in place, all the way down." if l.barriera
							else "Rusted solid. The lever is still up — nobody pulled it that morning.")
					return
				if not l.chiavi:
					l.messaggio("The panel is locked: key ring L2-CS.")
					return
				leva.rotation.x = deg_to_rad(-35.0)
				l.abbassa_barriera())
	# Gli armadi delle pompe, i tubi che salgono dal pavimento, il generatore.
	for z in [-63.0, -63.9]:
		k.oxy_a_muro("Office", "SM_Server_Cabinet_001", Vector3(59.7, 0, z), Vector3(-1, 0, 0), COMUNE)
	for x in [58.9, 59.25]:
		for ep in [PRIMA, DOPO]:
			var tubo := MeshInstance3D.new()
			var cil := CylinderMesh.new()
			cil.top_radius = .11
			cil.bottom_radius = .11
			cil.height = H
			tubo.mesh = cil
			tubo.material_override = mat.metallo if ep == PRIMA else mat.metallo_d
			tubo.position = Vector3(x, H * .5, -71.5)
			l.add_child(tubo)
			l._strato(tubo, ep)
	k.ph("portable_generator", Vector3(57.0, 0, -73.6), 180, COMUNE, true, 1.4)
	k.ph("metal_jerrycan", Vector3(55.4, 0, -74.6), 20, PRIMA, false, .45)
	k.oxy_a_muro("Office", "SM_Rack_Type_2_001", Vector3(45.6, 0, -63.0), Vector3(1, 0, 0), COMUNE)


func _retro() -> void:
	var xc := (PORTA_RETRO.x + PORTA_RETRO.y) * .5
	# PRIMA: porta d'emergenza con maniglione, si apre verso fuori. DOPO: arrugginita, spalancata.
	anta_retro = StaticBody3D.new()
	anta_retro.set_meta("mobile", true)
	anta_retro.position = Vector3(PORTA_RETRO.x, 0, ZB + .2)
	l.add_child(anta_retro)
	var leaf := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(PORTA_RETRO.y - PORTA_RETRO.x, 2.45, .07)
	leaf.mesh = box
	leaf.material_override = mat.metallo
	leaf.position = Vector3(box.size.x * .5, 1.225, 0)
	anta_retro.add_child(leaf)
	var forma := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box.size
	forma.shape = shape
	forma.position = leaf.position
	anta_retro.add_child(forma)
	# Il cartello del maniglione è sull'anta (si apre con lei).
	var cartello: Node3D = k.targa("EMERGENCY EXIT\nPUSH BAR", Vector3(xc, 1.5, ZB + .235), 0, Vector2(.7, .24),
			Color("#1f6b3a"), Color("#f2f6f0"), PRIMA, 30)
	cartello.reparent(anta_retro)
	var maniglione := MeshInstance3D.new()
	var barra := BoxMesh.new()
	barra.size = Vector3(1.6, .06, .06)
	maniglione.mesh = barra
	maniglione.material_override = mat.telaio
	maniglione.position = Vector3(1.2, 1.0, .07)
	anta_retro.add_child(maniglione)
	l._strato(anta_retro, PRIMA)
	var aperta_d = k.blocco(PORTA_RETRO.x - .07, ZB - .1, PORTA_RETRO.x, ZB - 2.45, 0.0, 2.45, mat.metallo_d, DOPO, false)
	aperta_d.rotation.y = deg_to_rad(6.0)
	k.targa("EXIT", Vector3(xc, 2.75, ZB + .3), 0, Vector2(.5, .16), Color("#1f6b3a"), Color("#f2f6f0"), COMUNE, 30)
	punto_retro = l.usabile(Vector3(xc, 1.1, ZB + .9), Vector3(1.6, 1.2, .8), PRIMA,
			func(): return "" if retro_aperto else "Push the bar",
			func(): apri_retro())
	# Arredo del retro: brande, scaffale delle scorte, il tavolo del pronto soccorso.
	k.kit("Interior_BedSingle_Damp", Vector3(33.0, 0, -61.0), 90, COMUNE, true)
	k.kit("Interior_BedSingle_Damp", Vector3(33.0, 0, -64.2), 90, PRIMA, true)
	k.kit("Interior_BedSingle_Damp", Vector3(33.4, 0, -64.6), 72, DOPO, true)
	var scorte = k.oxy_a_muro("Office", "SM_Rack_Type_2_001", Vector3(42.0, 0, -61.0), Vector3(-1, 0, 0), COMUNE)
	for i in range(3):
		k.oxy("Office", "SM_ArchiveBox_001", k.sopra(scorte, 0, -.3 + i * .3), i * 7.0, PRIMA)
	k.ph("cardboard_box_01", Vector3(40.4, 0, -63.4), 20, PRIMA, true, .7)
	k.ph("cardboard_box_01", Vector3(40.8, 0, -64.6), -10, PRIMA, true, .6)
	var tavolo = k.oxy_a_muro("Office", "SM_Table_Type_1_001", Vector3(30.3, 0, -70.0), Vector3(1, 0, 0), COMUNE)
	k.oxy("Survival", "First_Aid_Kit", k.sopra(tavolo, 0, .5), 90, PRIMA)
	k.oxy("Survival", "Bandage", k.sopra(tavolo, .2, .2), 0, PRIMA)
	k.oxy("Survival", "Gauze", k.sopra(tavolo, -.2, .25), 0, PRIMA)
	l.risorsa(k.sopra(tavolo, 0, -.4), PRIMA, 0, 30)
	k.kit("Vegetation_WallStrangle_Mature", Vector3(31.0, 0, -73.0), 90, DOPO)
	k.kit("Vegetation_SwordFern_Mature", Vector3(36.0, 0, -72.5), 0, DOPO)


func apri_retro(subito := false) -> void:
	if retro_aperto:
		return
	retro_aperto = true
	punto_retro.collision_layer = 0
	# Il maniglione apre verso fuori (la piazza): l'anta non spazza la stanza.
	if subito:
		anta_retro.rotation.y = deg_to_rad(100.0)
		return
	l.suoni.suona("porta_apri", anta_retro.global_position)
	l.create_tween().tween_property(anta_retro, "rotation:y", deg_to_rad(100.0), .5).set_trans(Tween.TRANS_SINE)


func _luci() -> void:
	# PRIMA: neon accesi in tutte le stanze. DOPO: una plafoniera di emergenza, la luce grigia dal buco.
	for p in [Vector3(35, 3.15, -38), Vector3(35, 3.15, -46), Vector3(35, 3.15, -54), Vector3(43.8, 3.15, -36),
			Vector3(43.8, 3.15, -56), Vector3(43.8, 3.15, -70), Vector3(52, 3.15, -39), Vector3(52, 3.15, -53),
			Vector3(52, 3.15, -68), Vector3(36, 3.15, -66)]:
		var neon: OmniLight3D = k.luce(p, Color("#eef2ff"), 2.6, 9.5, PRIMA, p.x < 40 and p.z > -50)
		neon.omni_attenuation = 1.15
		k.blocco(p.x - .6, p.z + .15, p.x + .6, p.z - .15, H - .05, H, k.colore(Color("#f4f6ff"), .3, 0.0, 3.0), PRIMA, false)
	var buco = k.luce(Vector3(35.0, 3.6, -50.0), Color("#b8c6c4"), 1.6, 9.0, DOPO, true)
	buco.shadow_enabled = true
	k.luce(Vector3(43.8, 3.6, -40.0), Color("#c42a18"), .7, 6.0, DOPO)
	k.luce(Vector3(52.0, 3.4, -66.0), Color("#7d8f8a"), .35, 7.0, DOPO)
	k.luce(Vector3(36.0, 3.4, -70.0), Color("#7d8f8a"), .35, 7.0, DOPO)
	k.luce(Vector3(52.0, 3.4, -40.0), Color("#7d8f8a"), .3, 7.0, DOPO)


## I corpi dell'atrio, nel Dopo: due agenti rimasti al posto e un civile che cercava riparo.
func _corpi() -> void:
	var cadaveri := CADAVERI.new(null, null)
	cadaveri.rng.seed = 2207
	var macchia := func(_tipo: String, centro: Vector3, _normale: Vector3, lato: float, _alto: float, _giro: float, _forza: float) -> void:
		_sangue(centro, lato)
	for c: Array in [["Male_Adult_17", Vector3(37.4, 0, -52.9), Vector3(1, 0, .3), "prono"],
			["Female_Adult_13", Vector3(41.0, 0, -43.4), Vector3(-.4, 0, -1), "fianco"],
			["Male_Adult_03", Vector3(32.8, 0, -42.6), Vector3(.2, 0, 1), "supino"]]:
		if not ResourceLoader.exists("res://Catalogo/Civili/%s.glb" % c[0]):
			continue
		var corpo: Node3D = cadaveri.corpo_in(l, 0.0, c[0], c[1], c[2], c[3], {}, macchia)
		l._strato(corpo, DOPO)


## Macchia di sangue scuro sul pavimento (Dopo).
func _sangue(centro: Vector3, lato: float) -> void:
	var d := Decal.new()
	d.size = Vector3(lato, .6, lato)
	d.position = centro + Vector3(0, .1, 0)
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(.5, .5)
	g.fill_to = Vector2(1.0, .5)
	var grad := Gradient.new()
	grad.set_color(0, Color(.16, .02, .01, .92))
	grad.set_color(1, Color(.16, .02, .01, 0.0))
	grad.add_point(.55, Color(.2, .03, .02, .8))
	g.gradient = grad
	d.texture_albedo = g
	d.cull_mask = l.L_EPOCA[DOPO]
	l.add_child(d)


func salva() -> Dictionary:
	return {"retro": retro_aperto}


func ripristina(dati: Dictionary) -> void:
	if dati.get("retro", false) and not retro_aperto:
		apri_retro(true)

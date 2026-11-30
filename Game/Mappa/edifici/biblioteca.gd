extends RefCounted
## Biblioteca civica sulla piazza (lotto sinistro, z -80..-92) con l'uscita di sicurezza fino a z -94.
## Due piani attorno a un atrio a tutta altezza con lucernario. Nel DOPO un ficus è cresciuto nell'atrio
## e la sua chioma esce dal tetto: si vede dal ponte.
## Percorso: portone chiuso nel PRIMA → nel DOPO la vetrata nord è crollata → atrio: le scale sono crollate,
## ma le radici salgono fino al ballatoio (lo stesso trucco che serve all'aiuola della piazza) → la porta di
## sicurezza è ostruita nel DOPO → cerchio: PRIMA → maniglione → scala antincendio → piazza, accanto all'aiuola.

const CANTIERE := preload("res://Game/Mappa/edifici/cantiere.gd")
const PRIMA := 0
const DOPO := 1
const COMUNE := -1
const H := 3.5

const X0 := -22.7
const X1 := -6.7
const Z0 := -80.0
const Z1 := -92.0
const XI0 := -22.05
const XI1 := -7.32
const ZI0 := -80.62
const ZI1 := -91.38
const Y0 := .05
const TETTO := 7.0
const SOTTO := 3.25
const ATRIO := Rect2(-16.5, -89.2, 6.0, 6.4)
const VANO := Rect2(XI0, -83.32, 4.43, 2.7)
const XS := -17.6
const XM := -20.4
const LA := -81.25
const LB := -82.69
const PORTA := [-13.5, -12.4]

var k: CANTIERE
var ed
var m := {}
var uscita := {}


func costruisci(cantiere, edifici) -> void:
	k = cantiere
	ed = edifici
	_materiali()
	for piano in 3:
		k.gruppo = "C%d" % piano
		_facciate(piano)
	k.gruppo = "C0"
	_piano_terra()
	_scala()
	_atrio()
	k.gruppo = "C1"
	_ballatoio()
	_uscita()
	k.gruppo = "C2"
	_tetto()


func _materiali() -> void:
	m.muro_p = k.superficie("intonaco", Color("#e2d6bd"), 1.6, .9, "intonaco_n", .35)
	m.muro_d = k.superficie("intonaco_sporco", Color("#8f9282"), 2.2, .95)
	m.boiserie_p = k.superficie("legno_scuro", Color("#c89f7c"), 1.0, .5, "legno_scuro_n", .5)
	m.boiserie_d = k.superficie("legno_scuro", Color("#5d5f4f"), 1.0, .95, "legno_scuro_n", .5)
	m.marmo_p = k.superficie("marmo", Color.WHITE, 1.0, .25, "marmo_n", .4)
	m.marmo_d = k.superficie("marmo", Color("#5e6858"), 1.0, .85, "marmo_n", .4)
	m.parquet_p = k.superficie("parquet", Color.WHITE, 1.0, .5, "parquet_n", .6)
	m.parquet_d = k.superficie("9bd00c0d82ada32d7a64", Color("#7f836b"), 1.4, .95)
	m.soffitto_p = k.superficie("intonaco", Color("#f0ebe0"), 2.0, .9)
	m.soffitto_d = k.superficie("intonaco_sporco", Color("#6b7064"), 2.6, .95)
	m.gradino_p = k.superficie("marmo", Color("#ddd8cf"), .5, .35)
	m.ferro_p = k.tinta(Color("#2b2c29"), .4, .75)
	m.ferro_d = k.tinta(Color("#4c3b2b"), .85, .45)
	m.ottone = k.tinta(Color("#b39b5e"), .3, .85)
	m.cemento_p = k.superficie("5f99f0c5f7fad61e5e9b", Color("#bdb8ab"), 3.0, .9)
	m.cemento_d = k.superficie("9ea76d1c0e9100fcc258", Color("#8f9282"), 3.0, .95)
	m.corteccia = k.superficie("b907ee5cccad7b29031e", Color("#8a7a62"), 1.2, .95)
	m.macerie = k.superficie("9ea76d1c0e9100fcc258", Color("#8a8b7b"), 1.2, .95)
	m.verde_porta = k.tinta(Color("#3d5a4a"), .55, .3)
	m.ruggine = k.tinta(Color("#5c3f2a"), .9, .4)


func _per(ep: int, prima, dopo):
	return prima if ep == PRIMA else dopo


# --- Facciate -------------------------------------------------------------------------

func _facciate(piano: int) -> void:
	var facce := [[Vector2(X0, Z0), Vector2(1, 0), 4, "N"], [Vector2(X1, Z0), Vector2(0, -1), 3, "E"],
			[Vector2(X1, Z1), Vector2(-1, 0), 4, "S"], [Vector2(X0, Z1), Vector2(0, 1), 3, "O"]]
	var y := piano * H - .23 + Y0
	for f in facce:
		for ep in [PRIMA, DOPO]:
			var nomi := []
			for i in f[2]:
				nomi.append(_campata(f[3], i, piano, ep))
			k.facciata(f[0], f[1], y, nomi, ep)
	if piano == 2:
		return
	var y0 := piano * H + Y0
	k.muro_x(Z0 - .41, X0, X1, y0, SOTTO, null, null, COMUNE, [], .42)
	k.muro_z(X0 + .41, Z1, Z0, y0, SOTTO, null, null, COMUNE, [], .42)
	if piano == 0:
		k.muro_z(X1 - .41, Z1, Z0, y0, SOTTO, null, null, PRIMA, [], .42)
		k.muro_z(X1 - .41, Z1, Z0, y0, SOTTO, null, null, DOPO, [[-83.6, -80.4, 0.0, 2.6]], .42)
		k.muro_x(Z1 + .41, X0, X1, y0, SOTTO, null, null, COMUNE, [], .42)
	else:
		k.muro_z(X1 - .41, Z1, Z0, y0, SOTTO, null, null, COMUNE, [], .42)
		k.muro_x(Z1 + .41, X0, X1, y0, SOTTO, null, null, PRIMA, [PORTA + [0.0, 2.2]], .42)
		k.muro_x(Z1 + .41, X0, X1, y0, SOTTO, null, null, DOPO, [], .42)


func _campata(faccia: String, i: int, piano: int, ep: int) -> String:
	var stato := "Intact" if ep == PRIMA else "Damaged"
	if piano == 2:
		return "Tower_LimestoneCrown4m_" + ("Intact" if ep == PRIMA else ("Collapsed" if (i + faccia.length()) % 3 == 0 else "Damaged"))
	if piano == 0 and faccia == "E":
		if i == 0:
			return "Tower_LimestoneStorefront4m_Intact" if ep == PRIMA else "Tower_LimestoneMid4m_Collapsed"
		if i == 1:
			return "Tower_LimestoneEntry4m_" + stato
		return "Tower_LimestoneStorefront4m_" + stato
	if piano == 1 and faccia == "S" and i == 1:
		return "Tower_LimestoneExposedFloor4m_Intact" if ep == PRIMA else "Tower_LimestoneExposedFloor4m_Collapsed"
	if ep == DOPO and ((faccia == "N" and i == 2 and piano == 1) or (faccia == "O" and i == 1 and piano == 0)):
		stato = "Collapsed"
	return "Tower_Limestone%s4m_%s" % ["DeepWindow" if piano == 0 else "Mid", stato]


# --- Piano terra -------------------------------------------------------------------------

func _piano_terra() -> void:
	var y := Y0
	for ep in [PRIMA, DOPO]:
		k.solaio(X0 + .2, X1 - .2, Z1 + .2, Z0 - .2, y, _per(ep, m.marmo_p, m.marmo_d), m.cemento_d, ep, [], .3)
		var muro = _per(ep, m.muro_p, m.muro_d)
		# Vano scala: muro sul lato dell'atrio.
		k.muro_x(-83.4, XI0, XS, y, H, muro, muro, ep)
		# Boiserie lungo i muri perimetrali.
		var legno = _per(ep, m.boiserie_p, m.boiserie_d)
		k.tra(Vector3(XI0, y, ZI1 + .02), Vector3(XI1, y + 1.1, ZI1 + .07), legno, ep, false)
		k.tra(Vector3(XI0 + .02, y, ZI0), Vector3(XI0 + .07, y + 1.1, -83.4), legno, ep, false)
		k.tra(Vector3(XI0 + .02, y, -83.5), Vector3(XI0 + .07, y + 1.1, ZI1), legno, ep, false)
	# Soglie sul marciapiede (il pavimento della biblioteca è 5 cm più alto della piazza).
	k.rampa(Vector3(-5.6, 0, -82.0), Vector3(-6.95, Y0, -82.0), 3.2, DOPO)
	k.tra(Vector3(-6.95, -.3, -80.4), Vector3(-6.6, Y0, -83.6), m.cemento_d, DOPO)
	k.dettaglio(Vector3(-6.25, 1.3, -86.0), Vector3(.3, 2.0, 1.4), PRIMA, "Public library",
			"Closed. The plaque says “Open 9–19”. At 05:58 nobody is here.")
	k.dettaglio(Vector3(-6.25, 1.3, -86.0), Vector3(.3, 2.0, 1.4), DOPO, "Main door",
			"Roots have burst the door from the inside and hold it shut. Further north, the big window has collapsed.")
	k.scritta("PUBLIC LIBRARY", Vector3(-6.62, 3.15, -86.0), -90.0, PRIMA, 40, Color("#3a3226"), .005)
	k.scritta("PUBL C LIB ARY", Vector3(-6.62, 3.15, -86.0), -90.0, DOPO, 40, Color("#4a4a3a"), .005)
	# Banco dei prestiti e schedario all'ingresso.
	k.og("Interior_ShopCounter_Damp", Vector3(-8.6, y, -89.4), 90.0, PRIMA, Vector3.ONE, true)
	k.ph("binder_notebook", Vector3(-8.6, y + 1.04, -89.0), 30.0, PRIMA)
	k.leggibile(Vector3(-8.6, y + 1.2, -89.0), Vector3(.5, .4, .5), PRIMA, "Loans register",
			"Last loan, yesterday evening: “Botany of Tropical Figs — Sector 7, lab A-07”. Returned: never.")
	for i in 3:
		k.modulo("Interior_FileDrawers_Damp", Vector3(-8.0 - i * .7, y, -81.0), 180.0, PRIMA, Vector3(1, 1.3, 1), true)
	k.og("Interior_DeskBroken_Damp", Vector3(-8.7, y, -89.2), 75.0, DOPO, Vector3.ONE, true)
	# Librerie del piano terra.
	for i in 5:
		k.modulo("Interior_Bookcase_Damp", Vector3(-21.6, y, -84.4 - i * 1.36), 90.0, PRIMA, Vector3.ONE, true)
		k.modulo("Interior_Bookcase_Damp", Vector3(-21.6, y + (.25 if i % 2 else 0.0), -84.4 - i * 1.36), 90.0 + (25.0 if i % 2 else 0.0), DOPO)
	for i in 4:
		k.modulo("Interior_Bookcase_Damp", Vector3(-17.0 + i * 1.36, y, -90.95), 0.0, PRIMA, Vector3.ONE, true)
	k.modulo("Interior_GlassCase_Damp", Vector3(-12.0, y, -90.7), 0.0, PRIMA, Vector3.ONE, true)
	k.s7("microscopio", Vector3(-12.2, y + 1.11, -90.7), 30.0, PRIMA)
	k.cartello("Sector 7 and the city\npermanent exhibition", Vector3(-12.0, y + 1.8, ZI1 + .08), 0.0, PRIMA, .6, .3)
	k.lampadario(Vector3(-19.3, y + 2.9, -87.4), PRIMA, Color("#ffd8a8"), 1.0, 6.0)
	k.lampadario(Vector3(-8.9, y + 2.9, -84.5), PRIMA, Color("#ffd8a8"), 1.0, 6.0)
	k.og("Vegetation_SwordFern_Mature", Vector3(-8.0, y, -82.0), 0.0, DOPO)
	k.og("Vegetation_MossCushion_Mature", Vector3(-20.0, y, -90.6), 0.0, DOPO)
	k.og("Interior_CeilingFallen_Damp", Vector3(-19.5, y, -88.0), 20.0, DOPO)
	k.og("Interior_CeilingFallen_Damp", Vector3(-9.5, y, -86.8), -60.0, DOPO)
	k.luce(Vector3(-9.0, y + 2.2, -82.0), Color("#a9c8b2"), .8, 7.0, DOPO)


func _scala() -> void:
	k.scala_doppia(Y0, H, XS, XM, XI0, LA, LB, ZI0, -83.32, 1.2, PRIMA, m.gradino_p, m.soffitto_p)
	for ep in [PRIMA, DOPO]:
		k.tra(Vector3(XM, 0, -81.87), Vector3(XS, TETTO, -82.05), _per(ep, m.muro_p, m.muro_d), ep, false)
	k.tra(Vector3(XM, 0, -81.87), Vector3(XS, TETTO, -82.05), null, COMUNE)
	k.muro_z(XS, -82.05, -83.32, Y0, 2.9, m.boiserie_p, null, PRIMA)
	k.muro_z(XS, -82.05, -83.32, Y0, 2.9, m.boiserie_d, null, DOPO)
	k.ringhiera(Vector3(XS, Y0 + H, ZI0), Vector3(XS, Y0 + H, -81.87), PRIMA, m.ferro_p)
	# DOPO: la scala è crollata.
	k.tra(Vector3(XI0, 0, ZI0), Vector3(XS - .02, TETTO - .2, -83.32), null, DOPO)
	k.ringhiera(Vector3(XS, Y0 + H, ZI0), Vector3(XS, Y0 + H, -83.3), DOPO, m.ferro_d, false)
	for i in 4:
		k.s7("broken_concrete_cluster", Vector3(-21.4 + i * .9, Y0, -81.0 - (i % 2) * 1.4), i * 61.0, DOPO, 2.2)
	k.pezzo(Transform3D(Basis(Vector3(0, 0, 1), .45), Vector3(-19.6, .9, -82.0)), Vector3(3.0, .24, 2.4), m.macerie, DOPO)


func _atrio() -> void:
	var y := Y0
	var c := ATRIO.get_center()
	# PRIMA: tavoli di lettura sotto il lampadario.
	for t in [Vector2(-15.0, -84.6), Vector2(-12.0, -84.6), Vector2(-15.0, -87.4), Vector2(-12.0, -87.4)]:
		k.modulo("Interior_DiningTable_Damp", Vector3(t.x, y, t.y), 0.0, PRIMA, Vector3(1, 1, 1), true)
		for lato in [-1.0, 1.0]:
			k.modulo("Interior_DiningChair_Damp", Vector3(t.x, y, t.y + lato * .72), 0.0 if lato > 0 else 180.0, PRIMA)
		k.s7("task_lamp", Vector3(t.x + .4, y + .77, t.y), 200.0, PRIMA)
	k.ph("binder_notebook", Vector3(-12.2, y + .77, -87.3), 10.0, PRIMA)
	var lampadario := k.lampadario(Vector3(c.x, 5.6, c.y), PRIMA, Color("#ffd29a"), 2.2, 11.0)
	lampadario.shadow_enabled = false
	k.luce(Vector3(-13.5, 1.4, -86.0), Color("#ffcf96"), .9, 6.0, PRIMA)
	k.pulviscolo(Vector3(c.x, 3.0, c.y), Vector3(5.0, 5.0, 5.0), PRIMA, 50)
	# DOPO: il ficus dell'atrio. Tronco solido e radici che salgono fino al ballatoio est.
	var albero: Node3D = k.og("Vegetation_RainTree_Mature", Vector3(-13.6, y, -86.0), 25.0, DOPO, Vector3(1.05, 1.15, 1.05))
	albero.name = "FicusAtrio"
	k.tra(Vector3(-14.0, 0, -86.4), Vector3(-13.2, 6.0, -85.6), null, DOPO)
	k.og("Vegetation_WallStrangle_Mature", Vector3(-10.7, y + 1.2, -86.0), 90.0, DOPO)
	# La rampa finisce sul bordo del ballatoio, 1 cm sopra il pavimento: nessun gradino in cima.
	k.rampa(Vector3(-15.6, Y0, -88.6), Vector3(-10.5, Y0 + H + .022, -88.6), 1.2, DOPO)
	var radice := Basis.looking_at(Vector3(5.15, 3.51, 0).normalized(), Vector3.UP)
	k.pezzo(Transform3D(radice, Vector3(-13.03, Y0 + 1.6, -88.6)), Vector3(1.1, .34, 6.3), m.corteccia, DOPO)
	for i in 4:
		var t := float(i) / 3.0
		var p := Vector3(-15.4 + t * 4.8, Y0 + t * 3.2 + .1, -88.6 + (.45 if i % 2 else -.45))
		k.pezzo(Transform3D(radice * Basis(Vector3.UP, (i - 1.5) * .25), p), Vector3(.35, .3, 2.4), m.corteccia, DOPO)
	k.pezzo(Transform3D(Basis(Vector3(1, 0, 1).normalized(), .6), Vector3(-14.6, Y0 + .3, -87.6)), Vector3(.5, .4, 2.6), m.corteccia, DOPO)
	k.og("Vegetation_HangingVines_Mature", Vector3(-11.0, 5.0, -84.0), 0.0, DOPO, Vector3(1.4, 1.2, 1))
	k.og("Vegetation_DriftLeaves_Mature", Vector3(-12.5, y + .01, -84.2), 0.0, DOPO)
	k.og("Vegetation_MossCushion_Mature", Vector3(-15.5, y, -84.0), 60.0, DOPO)
	var tavolo: Node3D = k.modulo("Interior_DiningTable_Damp", Vector3(-15.2, y + .25, -84.4), 0.0, DOPO)
	tavolo.rotation = Vector3(deg_to_rad(18), deg_to_rad(30), 0)
	k.segno("freccia", Vector3(-15.9, Y0 + .03, -88.6), Vector3.UP, .8, DOPO, 0.0)
	k.scritta("THE ROOTS WILL HOLD", Vector3(-16.38, Y0 + 1.7, -87.0), -90.0, DOPO, 34, Color("#ec6034"), .005, false)
	k.faretto(Vector3(c.x, TETTO + 3.0, c.y), Vector3(.05, -1, .03), Color("#e2f2dc"), 2.6, 12.0, 32.0, DOPO)
	# Ingresso DOPO dalla vetrata crollata: macerie basse.
	for i in 5:
		k.pezzo(Transform3D(Basis(Vector3(randf(), 1, randf()).normalized(), randf() * 2.0),
				Vector3(-7.6 - randf() * .8, Y0 + .04, -80.9 - i * .55)), Vector3(.4, .1, .3), m.macerie, DOPO)
	k.og("Vegetation_SwordFern_Mature", Vector3(-7.8, Y0, -83.2), 30.0, DOPO)


# --- Ballatoio (primo piano) ------------------------------------------------------------

func _ballatoio() -> void:
	var y := Y0 + H
	for ep in [PRIMA, DOPO]:
		k.solaio(X0 + .2, X1 - .2, Z1 + .2, Z0 - .2, y + .012, _per(ep, m.parquet_p, m.parquet_d),
				_per(ep, m.soffitto_p, m.soffitto_d), ep, [ATRIO, VANO], .3)
		var legno = _per(ep, m.boiserie_p, m.boiserie_d)
		k.muro_x(-83.4, XI0, XS, y, SOTTO, _per(ep, m.muro_p, m.muro_d), _per(ep, m.muro_p, m.muro_d), ep)
		# Balaustra attorno all'atrio (nel DOPO aperta dove arrivano le radici).
		var mat = _per(ep, m.ottone, m.ferro_d)
		var a := ATRIO
		k.ringhiera(Vector3(a.position.x, y, a.end.y), Vector3(a.end.x, y, a.end.y), ep, mat)
		k.ringhiera(Vector3(a.position.x, y, a.position.y), Vector3(a.end.x, y, a.position.y), ep, mat)
		k.ringhiera(Vector3(a.position.x, y, a.position.y), Vector3(a.position.x, y, a.end.y), ep, mat)
		if ep == PRIMA:
			k.ringhiera(Vector3(a.end.x, y, a.position.y), Vector3(a.end.x, y, a.end.y), ep, mat)
		else:
			k.ringhiera(Vector3(a.end.x, y, -88.0), Vector3(a.end.x, y, a.end.y), ep, mat)
		k.tra(Vector3(a.position.x - .05, y - .3, a.end.y - .02), Vector3(a.end.x + .05, y + .1, a.end.y + .08), legno, ep, false)
		k.tra(Vector3(a.position.x - .05, y - .3, a.position.y - .08), Vector3(a.end.x + .05, y + .1, a.position.y + .02), legno, ep, false)
	# PRIMA: librerie lungo le pareti, scrivanie, la sezione di botanica.
	for i in 6:
		k.modulo("Interior_Bookcase_Damp", Vector3(-21.6, y, -84.4 - i * 1.3), 90.0, PRIMA, Vector3(1, 1.1, 1), true)
	for i in 4:
		k.modulo("Interior_Bookcase_Damp", Vector3(-16.4 + i * 1.36, y, -81.0), 180.0, PRIMA, Vector3(1, 1.1, 1), true)
	for i in 2:
		k.modulo("Interior_Bookcase_Damp", Vector3(-18.0 - i * 1.36, y, -90.95), 0.0, PRIMA, Vector3(1, 1.1, 1), true)
	for i in 3:
		var p := Vector3(-8.0, y, -82.2 - i * 2.0)
		k.og("Interior_DeskStraight_Damp", p, -90.0, PRIMA, Vector3(.9, 1, 1), true)
		k.og("Interior_SwivelChair_Damp", p + Vector3(-.8, 0, 0), 90.0, PRIMA)
		k.s7("task_lamp", p + Vector3(0, .76, .3), -60.0, PRIMA)
		k.luce(p + Vector3(0, 1.1, .3), Color("#ffd29a"), .6, 3.5, PRIMA)
	k.modulo("Interior_Bookcase_Damp", Vector3(-15.0, y, -90.95), 0.0, PRIMA, Vector3(1, 1.1, 1), true)
	k.cartello("BOTANY", Vector3(-15.0, y + 2.2, ZI1 + .08), 0.0, PRIMA, .5, .18)
	k.leggibile(Vector3(-15.0, y + 1.2, -90.6), Vector3(1.3, 1.6, .5), PRIMA, "Botany of Tropical Figs",
			"“Ficus benghalensis. Aerial roots drop from the branches, reach the ground and turn into trunks. In a few decades a single seed can climb a five-metre wall and hold it up.”")
	k.orologio(Vector3(-17.0, y + 2.4, -83.32), 180.0, PRIMA)
	k.lampadario(Vector3(-19.3, y + 2.9, -87.0), PRIMA, Color("#ffd8a8"), 1.0, 6.0)
	k.lampadario(Vector3(-13.5, y + 2.9, -90.3), PRIMA, Color("#ffd8a8"), .9, 5.0)
	# DOPO: librerie crollate, il campo del primo tentativo, la porta di sicurezza ostruita.
	for i in 4:
		var lib: Node3D = k.modulo("Interior_Bookcase_Damp", Vector3(-21.5, y + .1, -84.6 - i * 1.5), 90.0 + i * 9.0, DOPO)
		lib.rotation.z = deg_to_rad(8.0 * (i % 2))
	k.tra(Vector3(-14.1, y, -90.4), Vector3(-11.8, y + 1.3, ZI1), null, DOPO)
	var caduta: Node3D = k.modulo("Interior_Bookcase_Damp", Vector3(-12.95, y + .35, -90.9), 8.0, DOPO)
	caduta.rotation.x = deg_to_rad(-76)
	var caduta2: Node3D = k.modulo("Interior_Bookcase_Damp", Vector3(-13.6, y + .2, -90.5), -30.0, DOPO)
	caduta2.rotation.z = deg_to_rad(70)
	k.dettaglio(Vector3(-12.95, y + 1.0, -90.25), Vector3(2.2, 1.8, .2), DOPO, "Fallen bookcases",
			"Right in front of the emergency door. They won't move.")
	k.s7("strapped_bedroll", Vector3(-8.4, y, -84.4), 90.0, DOPO)
	k.s7("emergency_lantern", Vector3(-8.0, y, -85.4), 0.0, DOPO)
	k.luce(Vector3(-8.0, y + .5, -85.4), Color("#ffb46a"), 1.1, 5.0, DOPO)
	k.s7("field_canteen", Vector3(-8.3, y, -85.0), 30.0, DOPO)
	k.nota(Vector3(-7.9, y, -83.8), DOPO, "reel_recorder", "Recording, attempt 1",
			"“Attempt one. I thought I was dreaming. A tree inside a library, and the stairs gone. I climbed the roots: they hold better than the concrete. If I forget, someone remind me.”", -90.0)
	k.segno("tacche", Vector3(-7.34, y + 1.5, -85.0), Vector3(-1, 0, 0), .4, DOPO)
	k.cerchio(Vector3(-9.4, y + .03, -90.3))
	k.segno("freccia", Vector3(-10.6, y + 1.2, ZI1 + .1), Vector3(0, 0, 1), .5, DOPO, 180.0)
	k.scritta("EXIT: IN THE BEFORE", Vector3(-10.6, y + 1.75, ZI1 + .11), 0.0, DOPO, 30, Color("#ec6034"), .005, false)
	k.og("Vegetation_SwordFern_Mature", Vector3(-20.4, y, -81.2), 0.0, DOPO)
	k.og("Vegetation_HangingVines_Mature", Vector3(-17.2, y + 2.9, -80.9), 0.0, DOPO, Vector3(1, .8, 1))
	ed.stormo(Vector3(-13.6, TETTO + 7.0, -86.0), 6.0, 8, Color("#2d302c"), DOPO)
	ed.stormo(Vector3(-13.6, TETTO + 4.5, -86.0), 4.0, 5, Color("#6b6c70"), PRIMA)


func _uscita() -> void:
	var y := Y0 + H
	# Porta di sicurezza sul lato sud del ballatoio: maniglione, si apre solo da dentro.
	for ep in [PRIMA, DOPO]:
		k.muro_x(-91.62, -14.7, -10.7, y, SOTTO, _per(ep, m.muro_p, m.muro_d), _per(ep, m.cemento_p, m.cemento_d), ep,
				[PORTA + [0.0, 2.2]], .3, false)
	uscita = k.anta(Vector3(PORTA[0], y + .012, -91.6), Vector3(1, 0, 0), 1.1, PRIMA, m.verde_porta, 2.18, 95.0)
	var barra := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(.8, .05, .06)
	barra.mesh = box
	barra.material_override = m.ferro_p
	barra.position = Vector3(.55, 1.0, .08)
	barra.layers = k.bit(PRIMA)
	(uscita.perno as Node3D).add_child(barra)
	k.cartello("EMERGENCY EXIT", Vector3(-12.95, y + 2.45, ZI1 + .06), 0.0, PRIMA, .7, .2, Color("#2f8a52"), Color("#f4f4f0"), 22)
	var area_ref := []
	area_ref.append(k.usabile(Vector3(-12.95, y + 1.1, -91.6), Vector3(1.1, 2.0, .5), PRIMA,
			func():
				if uscita.aperta:
					return ""
				return "[E] Push bar" if k.liv.giocatore.global_position.z > -91.6 else "[E] Emergency door",
			func():
				if k.liv.giocatore.global_position.z > -91.6:
					k.apri(uscita)
					area_ref[0].collision_layer = 0
					k.messaggio("Outside, the fire escape leads down to the square.")
				else:
					k.messaggio("It only opens from the inside.")))
	k.anta(Vector3(PORTA[0], y + .012, -91.6), Vector3(1, 0, 0), 1.1, DOPO, m.ruggine, 2.18)
	# Fascia tra la biblioteca e il palazzo accanto (z -92..-94): pavimento, muri e scala antincendio.
	for ep in [PRIMA, DOPO]:
		k.tra(Vector3(X0, -.3, -91.8), Vector3(-6.6, .012, -94.0), _per(ep, m.cemento_p, m.cemento_d), ep)
		k.tra(Vector3(-6.95, -.3, -92.3), Vector3(-5.85, .012, -93.7), _per(ep, m.cemento_p, m.cemento_d), ep)
	k.muro_x(-94.15, X0, -6.4, 0.0, 8.0, null, null, COMUNE, [], .3)
	k.muro_z(X0 - .1, -91.8, -94.3, 0.0, 8.0, m.cemento_p, null, PRIMA, [], .3)
	k.muro_z(X0 - .1, -91.8, -94.3, 0.0, 8.0, m.cemento_d, null, DOPO, [], .3)
	# PRIMA: pianerottolo d'acciaio e rampa verso la piazza (34°).
	k.tra(Vector3(-14.1, y - .1, -91.8), Vector3(-11.8, y + .012, -93.45), m.ferro_p, PRIMA)
	# Sotto la rampa: gabbia chiusa, così da terra non ci si infila sotto la scala.
	k.tra(Vector3(-11.8, 0, -92.2), Vector3(-9.2, 1.2, -93.3), m.ferro_p, PRIMA)
	k.scala(Vector3(-11.8, y + .012, -92.75), Vector3(-6.75, .012, -92.75), 1.1, PRIMA, m.ferro_p, null)
	k.ringhiera(Vector3(-14.1, y, -93.45), Vector3(-11.8, y, -93.45), PRIMA, m.ferro_p)
	k.ringhiera(Vector3(-14.1, y, -92.05), Vector3(-14.1, y, -93.45), PRIMA, m.ferro_p)
	k.ringhiera(Vector3(-11.8, y, -93.35), Vector3(-6.75, 0.0, -93.35), PRIMA, m.ferro_p)
	k.ph("industrial_wall_lamp", Vector3(-12.95, y + 2.6, -92.02), 180.0, PRIMA)
	k.luce(Vector3(-12.95, y + 2.3, -92.6), Color("#ffd29a"), 1.2, 6.0, PRIMA)
	# DOPO: della scala resta il pianerottolo storto; le rampe sono a terra.
	k.pezzo(Transform3D(Basis(Vector3(1, 0, 0), .2), Vector3(-12.95, y - .3, -92.7)), Vector3(2.3, .06, 1.3), m.ferro_d, DOPO)
	k.pezzo(Transform3D(Basis(Vector3(0, 0, 1), .15) * Basis(Vector3.UP, .1), Vector3(-9.4, .25, -93.1)), Vector3(4.6, .08, 1.0), m.ferro_d, DOPO)
	k.og("Vegetation_SwordFern_Mature", Vector3(-17.0, 0, -93.0), 0.0, DOPO)
	k.og("Vegetation_MossCushion_Mature", Vector3(-20.0, 0, -93.2), 0.0, DOPO)


func _tetto() -> void:
	var y := Y0 + 2 * H
	var vetri := Rect2(ATRIO.position.x - .2, ATRIO.position.y - .2, ATRIO.size.x + .4, ATRIO.size.y + .4)
	for ep in [PRIMA, DOPO]:
		k.solaio(X0 + .2, X1 - .2, Z1 + .2, Z0 - .2, y + .012, _per(ep, m.cemento_p, m.cemento_d),
				_per(ep, m.soffitto_p, m.soffitto_d), ep, [vetri], .3, false)
	# Lucernario: telaio d'acciaio e vetri (nel DOPO rotti, attraversati dalla chioma).
	var c := vetri.get_center()
	for i in 7:
		var x := vetri.position.x + i * vetri.size.x / 6.0
		k.tra(Vector3(x - .04, y, vetri.position.y), Vector3(x + .04, y + .12, vetri.end.y), m.ferro_p, PRIMA, false)
		if i % 2 == 0:
			k.tra(Vector3(x - .04, y, vetri.position.y), Vector3(x + .04, y + .12, vetri.end.y), m.ferro_d, DOPO, false)
	k.tra(Vector3(vetri.position.x, y + .1, vetri.position.y), Vector3(vetri.end.x, y + .12, vetri.end.y), k.vetro(PRIMA), PRIMA, false)
	for i in 4:
		k.pezzo(Transform3D(Basis(Vector3.UP, i * .8), Vector3(c.x - 2.0 + i * 1.3, y + .1, c.y + (i % 2) * 1.8 - .9)),
				Vector3(.9, .01, .7), k.vetro(DOPO), DOPO)

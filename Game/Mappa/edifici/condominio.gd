extends RefCounted
## Condominio al civico 7 (lotto sinistro, z -14..-26). Sei piani, tetto a 21 m.
## PRIMA: le scale ci sono, gli appartamenti sono chiusi a chiave. DOPO: le scale sono crollate
## e piene di macerie, i muri hanno brecce e un solaio è sfondato.
## Percorso: androne (PRIMA) → scale fino al secondo piano → breccia nell'interno 4 (DOPO) →
## cerchio dipinto, si torna nel PRIMA dentro casa Sereni alle 05:58 → chiave del tetto e porta
## aperta da dentro → scale fino al torrino → tetto. Facoltativo: interno 3 (DOPO), il pavimento
## crollato porta nell'interno 1, dove si è accampato il tentativo 2.

const CANTIERE := preload("res://Game/Mappa/edifici/cantiere.gd")
const PRIMA := 0
const DOPO := 1
const COMUNE := -1
const H := 3.5

const X0 := -22.7
const X1 := -6.7
const Z0 := -14.0
const Z1 := -26.0
const XI0 := -22.05
const XI1 := -7.3
const ZI0 := -14.62
const ZI1 := -25.38
const ZN := -18.0
const ZS := -22.0
const XS := -17.6
const XM := -20.4
const LA := -18.99
const LB := -21.01
const LARGO := 1.8
const PIANI := 6
const TETTO := 21.0
const SOTTO := 3.25
const PARTIZIONI := [-18.7, -14.7, -10.7]
const PORTA_X := [-16.8, -15.7]
## Foro del solaio dell'interno 3 (DOPO), in (x, z). Non ha a che fare con la strada.
const VORAGINE := Rect2(-16.0, -17.3, 4.8, 2.68)
## Moduli crollati nel DOPO: [faccia, campata, piano].
const CROLLATI := [["N", 1, 2], ["N", 2, 2], ["E", 0, 4], ["S", 3, 5], ["O", 2, 3]]

var k: CANTIERE
var ed
var m := {}
var chiave_tetto := false


func costruisci(cantiere, edifici) -> void:
	k = cantiere
	ed = edifici
	_materiali()
	for piano in PIANI + 1:
		k.gruppo = "A%d" % piano
		_facciate(piano)
		if piano < PIANI:
			_piano(piano)
	k.gruppo = "A6"
	_tetto()
	_scale()
	k.gruppo = "A0"
	_androne()
	_guardiola()
	k.gruppo = "A1"
	_interno1()
	k.gruppo = "A2"
	_interno3()
	_interno4()
	k.gruppo = "A6"
	_arredo_tetto()


func _materiali() -> void:
	m.intonaco_p = k.superficie("intonaco", Color("#ddd2bc"), 1.6, .9, "intonaco_n", .4)
	m.intonaco_d = k.superficie("intonaco_sporco", Color("#8e9282"), 2.2, .95)
	m.soffitto_p = k.superficie("intonaco", Color("#efebe2"), 2.0, .9)
	m.soffitto_d = k.superficie("intonaco_sporco", Color("#6b7064"), 2.6, .95)
	m.zoccolo_p = k.tinta(Color("#6f5440"), .55)
	m.zoccolo_d = k.tinta(Color("#3f3d31"), .9)
	m.graniglia_p = k.superficie("graniglia", Color.WHITE, .8, .4, "graniglia_n", .5)
	m.graniglia_d = k.superficie("graniglia", Color("#5f6857"), .8, .9, "graniglia_n", .5)
	m.gradino_p = k.superficie("graniglia", Color("#ece5d6"), .6, .45)
	m.gradino_d = k.superficie("9ea76d1c0e9100fcc258", Color("#8d917f"), 1.4, .95)
	m.parquet_p = k.superficie("parquet", Color.WHITE, 1.0, .5, "parquet_n", .6)
	m.parquet_d = k.superficie("9bd00c0d82ada32d7a64", Color("#7f836b"), 1.4, .95)
	m.carta_p = k.superficie("carta_parati", Color.WHITE, 1.0, .9)
	m.carta_verde_p = k.superficie("carta_parati", Color("#bccaa6"), 1.0, .9)
	m.carta_d = k.superficie("carta_parati_marcia", Color("#a2a290"), 1.2, .95)
	m.piastrelle_p = k.superficie("piastrelle", Color.WHITE, 1.0, .2, "piastrelle_n", .6)
	m.piastrelle_d = k.superficie("piastrelle", Color("#7c8574"), 1.0, .8, "piastrelle_n", .6)
	m.cemento_p = k.superficie("5f99f0c5f7fad61e5e9b", Color("#c4bfb2"), 3.0, .9)
	m.cemento_d = k.superficie("9ea76d1c0e9100fcc258", Color("#9a9c8a"), 3.0, .95)
	m.ferro_p = k.tinta(Color("#2c2d2a"), .4, .7)
	m.ferro_d = k.tinta(Color("#4c3b2b"), .85, .45)
	m.legno_p = k.superficie("legno_scuro", Color("#b08f72"), 1.0, .45)
	m.legno_d = k.superficie("legno_scuro", Color("#666653"), 1.0, .95)
	m.ottone = k.tinta(Color("#b39b5e"), .3, .85)
	m.telo = k.tinta(Color("#d7dbd8"), .6)
	m.guaina_p = k.superficie("5f99f0c5f7fad61e5e9b", Color("#8f8b84"), 2.0, .95)
	m.guaina_d = k.superficie("148ca5df04317b0e9389", Color("#a7ab98"), 3.0, .95)
	m.tappeto = k.tinta(Color("#8a3b2e"), .95)
	m.macerie = k.superficie("9ea76d1c0e9100fcc258", Color("#8a8b7b"), 1.2, .95)


func _per(ep: int, prima, dopo):
	return prima if ep == PRIMA else dopo


# --- Facciate e struttura --------------------------------------------------------------

func _facciate(piano: int) -> void:
	var facce := [[Vector2(X0, Z0), Vector2(1, 0), 4, "N"], [Vector2(X1, Z0), Vector2(0, -1), 3, "E"],
			[Vector2(X1, Z1), Vector2(-1, 0), 4, "S"], [Vector2(X0, Z1), Vector2(0, 1), 3, "O"]]
	var y := piano * H - .23
	for f in facce:
		for ep in [PRIMA, DOPO]:
			var nomi := []
			for i in f[2]:
				nomi.append(_campata(f[3], i, piano, ep))
			k.facciata(f[0], f[1], y, nomi, ep)
	if piano == 0:
		var porta: Node3D = k.modulo("Tower_ConcreteEntry4m_Intact", Vector3(X1, -.23, ZN), 90.0, PRIMA)
		_togli_vetro(porta)
		k.modulo("Tower_ConcreteEntry4m_Collapsed", Vector3(X1, -.23, ZN), 90.0, DOPO)
	if piano == PIANI:
		return
	# Muri invisibili dietro le facciate: le finestre non si attraversano.
	var y0 := piano * H
	var porta_strada := [[-21.2, -18.8, 0.0, 2.45]] if piano == 0 else []
	k.muro_x(Z0 - .41, X0, X1, y0, SOTTO, null, null, COMUNE, [], .42)
	k.muro_x(Z1 + .41, X0, X1, y0, SOTTO, null, null, COMUNE, [], .42)
	k.muro_z(X1 - .41, Z1, Z0, y0, SOTTO, null, null, COMUNE, porta_strada, .42)
	k.muro_z(X0 + .41, Z1, Z0, y0, SOTTO, null, null, COMUNE, [], .42)


func _campata(faccia: String, i: int, piano: int, ep: int) -> String:
	var stato := "Intact" if ep == PRIMA else "Damaged"
	if piano == PIANI:
		if faccia == "O" and i == 1:
			return ""
		return "Tower_ConcreteParapet4m_" + stato
	if piano == 0:
		if faccia == "E" and i == 1:
			return ""
		if (faccia == "E" and i == 0) or (faccia == "N" and i >= 2):
			return "Tower_ConcreteStorefront4m_" + stato
		if ep == DOPO and (i + (1 if faccia == "S" else 0)) % 2 == 0:
			stato = "Collapsed"
		return "Tower_ConcreteShutter4m_" + stato
	if ep == DOPO and [faccia, i, piano] in CROLLATI:
		stato = "Collapsed"
	return "Tower_Concrete%s4m_%s" % ["DeepWindow" if (i + piano) % 3 == 0 else "Mid", stato]


func _togli_vetro(nodo: Node3D) -> void:
	for n in nodo.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(i)
			if mat == k.vetro(PRIMA) or mat == k.vetro(DOPO):
				mi.set_surface_override_material(i, k._nascosto())


## Solai, muri dell'androne, porte degli appartamenti e tende dei piani non visitabili.
func _piano(piano: int) -> void:
	var y := piano * H
	var vano := [Rect2(XI0, -21.92, XS - XI0, 3.84)] if piano > 0 else []
	for ep in [PRIMA, DOPO]:
		var fori: Array = vano.duplicate()
		if ep == DOPO and piano == 2:
			fori.append(VORAGINE)
		var pav = m.graniglia_p if ep == PRIMA else m.graniglia_d
		var sof = m.soffitto_p if ep == PRIMA else m.soffitto_d
		if piano == 0:
			sof = m.cemento_d
		k.solaio(XI0, X1 - .2, ZI0, ZI1, y + .012, pav, sof, ep, fori, .26)
		# Muri dell'androne (lato androne intonaco, lato alloggio secondo l'interno).
		var lato_n = _rivestimento(piano, "N", ep)
		var lato_s = _rivestimento(piano, "S", ep)
		var intonaco = m.intonaco_p if ep == PRIMA else m.intonaco_d
		var ap_n := [[PORTA_X[0], PORTA_X[1], 0.0, 2.2]]
		var ap_s := [[PORTA_X[0], PORTA_X[1], 0.0, 2.2]]
		if piano == 0:
			ap_n = [[-12.4, -11.4, 0.0, 2.2], [-10.2, -8.2, .95, 2.05]]
			ap_s = []
		if piano == 2 and ep == DOPO:
			ap_s.append([-13.6, -12.2, 0.0, 2.1])
		k.muro_x(ZN, XI0, XI1, y, H, lato_n, intonaco, ep, ap_n)
		k.muro_x(ZS, XI0, XI1, y, H, intonaco, lato_s, ep, ap_s)
		# Zoccolatura scura nell'androne.
		var zoc = m.zoccolo_p if ep == PRIMA else m.zoccolo_d
		for tratto in [[XS, PORTA_X[0]], [PORTA_X[1], XI1]]:
			if piano == 0:
				break
			k.tra(Vector3(tratto[0], y, ZN - .085), Vector3(tratto[1], y + 1.0, ZN - .1), zoc, ep, false)
			k.tra(Vector3(tratto[0], y, ZS + .085), Vector3(tratto[1], y + 1.0, ZS + .1), zoc, ep, false)
		if piano == 0:
			k.tra(Vector3(-17.6, 0, ZS + .085), Vector3(XI1, 1.0, ZS + .1), zoc, ep, false)
			k.tra(Vector3(-17.6, 0, ZN - .085), Vector3(-12.4, 1.0, ZN - .1), zoc, ep, false)
			k.tra(Vector3(-11.4, 0, ZN - .085), Vector3(XI1, .95, ZN - .1), zoc, ep, false)
		# Finestra d'androne verso la strada: davanzale.
		if piano > 0:
			k.tra(Vector3(XI1 - .05, y, -18.1), Vector3(XI1, y + .9, -21.9), intonaco, ep, false)
	if piano > 0:
		_porte_appartamenti(piano)
		_lampada_androne(piano)
	if piano in [1, 3, 4, 5]:
		_tende(piano, "S")
	if piano in [3, 4, 5]:
		_tende(piano, "N")


func _rivestimento(piano: int, lato: String, ep: int):
	if piano == 0:
		return m.intonaco_p if ep == PRIMA else m.intonaco_d
	if piano == 2 and lato == "S":
		return m.carta_p if ep == PRIMA else m.carta_d
	if piano == 1 and lato == "N":
		return m.carta_verde_p if ep == PRIMA else m.carta_d
	return m.intonaco_p if ep == PRIMA else m.intonaco_d


func _tende(piano: int, lato: String) -> void:
	var y := piano * H + .02
	for ep in [PRIMA, DOPO]:
		var colore: Color = [Color("#c9b48c"), Color("#9e8f7c"), Color("#b7c2b5")][piano % 3]
		if ep == DOPO:
			colore = colore.darkened(.55)
		if lato == "N":
			k.tenda(Vector3(X0 + .7, y, Z0 - .72), Vector3(X1 - .7, y, Z0 - .72), 2.85, ep, colore)
			k.tenda(Vector3(X1 - .72, y, Z0 - .7), Vector3(X1 - .72, y, ZN + .1), 2.85, ep, colore)
			k.tenda(Vector3(X0 + .72, y, Z0 - .7), Vector3(X0 + .72, y, ZN + .1), 2.85, ep, colore)
		else:
			k.tenda(Vector3(X0 + .7, y, Z1 + .72), Vector3(X1 - .7, y, Z1 + .72), 2.85, ep, colore)
			k.tenda(Vector3(X1 - .72, y, ZS - .1), Vector3(X1 - .72, y, Z1 + .7), 2.85, ep, colore)
			k.tenda(Vector3(X0 + .72, y, ZS - .1), Vector3(X0 + .72, y, Z1 + .7), 2.85, ep, colore)


## Porte sul pianerottolo. Quelle degli interni visitabili si aprono solo da dentro (PRIMA).
func _porte_appartamenti(piano: int) -> void:
	var y := piano * H
	var interni := {"N": 2 * piano - 1, "S": 2 * piano}
	for lato in ["N", "S"]:
		var z := ZN if lato == "N" else ZS
		var verso := 1.0 if lato == "N" else -1.0
		var numero: int = interni[lato]
		var visitabile: bool = numero in [1, 3, 4]
		# Stipiti e numero.
		for ep in [PRIMA, DOPO]:
			var legno = m.legno_p if ep == PRIMA else m.legno_d
			k.tra(Vector3(PORTA_X[0] - .08, y, z - .1), Vector3(PORTA_X[0], y + 2.28, z + .1), legno, ep, false)
			k.tra(Vector3(PORTA_X[1], y, z - .1), Vector3(PORTA_X[1] + .08, y + 2.28, z + .1), legno, ep, false)
			k.tra(Vector3(PORTA_X[0] - .08, y + 2.2, z - .1), Vector3(PORTA_X[1] + .08, y + 2.28, z + .1), legno, ep, false)
			k.scritta(str(numero), Vector3(PORTA_X[1] + .25, y + 1.6, z - verso * .085), 0.0 if lato == "S" else 180.0,
					ep, 40, Color("#b39b5e") if ep == PRIMA else Color("#4d4a3a"), .004)
		var prima := k.anta(Vector3(PORTA_X[0], y + .012, z), Vector3(1, 0, 0), PORTA_X[1] - PORTA_X[0], PRIMA,
				m.legno_p, 2.18, -95.0 * verso)
		var dentro := func() -> bool:
			var p: Vector3 = k.liv.giocatore.global_position
			return (p.z > z) == (lato == "N") and p.y > y - .5 and p.y < y + 2.5
		var titolo := "Flat %d" % numero
		var chiusa := _testo_porta(numero)
		var area_ref := []
		var area := k.usabile(Vector3((PORTA_X[0] + PORTA_X[1]) * .5, y + 1.1, z), Vector3(1.1, 2.0, .3), PRIMA,
				func():
					if prima.aperta:
						return ""
					if visitabile and dentro.call():
						return "[E] Open the door"
					return "[E] " + titolo,
				func():
					if visitabile and dentro.call():
						k.apri(prima)
						area_ref[0].collision_layer = 0
						k.messaggio("It opens from the inside. From the landing you would need the key.")
					else:
						k.messaggio(chiusa))
		area_ref.append(area)
		# DOPO: porte gonfie d'umidità, oppure sparite (interno 3) o bloccate da un armadio (1 e 4).
		if numero == 3:
			continue
		if numero in [1, 4]:
			var zz := z + verso * .55
			k.tra(Vector3(PORTA_X[0] - .2, y, zz - .35), Vector3(PORTA_X[1] + .2, y + 1.1, zz + .35), null, DOPO)
			var arm: Node3D = k.modulo("Interior_Wardrobe_Damp", Vector3(-16.25, y + .4, zz), 0.0, DOPO)
			arm.rotation = Vector3(deg_to_rad(-84.0 * verso), deg_to_rad(8.0), 0)
			continue
		k.anta(Vector3(PORTA_X[0], y + .012, z), Vector3(1, 0, 0), PORTA_X[1] - PORTA_X[0], DOPO, m.legno_d, 2.18)
		k.dettaglio(Vector3((PORTA_X[0] + PORTA_X[1]) * .5, y + 1.1, z), Vector3(1.1, 2.0, .3), DOPO, titolo,
				"The door has swollen with damp. It won't budge.")


func _testo_porta(numero: int) -> String:
	match numero:
		1:
			return "Flat 1. Locked. Inside, a radio is playing quietly."
		3:
			return "Flat 3. Locked. A sheet on the door: “Renovation in progress, Ferri Builders.”"
		4:
			return "Flat 4, Sereni. Locked. The order is taped to the door: “Vacate by 05:30.”"
	return "Flat %d. Locked." % numero


func _lampada_androne(piano: int) -> void:
	var y := piano * H
	k.lampadario(Vector3(-12.5, y + 2.75, -20.0), PRIMA, Color("#ffd29a"), 1.3, 7.0)
	k.lampadario(Vector3(-12.5, y + 2.75, -20.0), DOPO)


func _scale() -> void:
	for piano in PIANI:
		var y := piano * H
		k.gruppo = "A%d" % piano
		k.scala(Vector3(XS, y + .012, LA), Vector3(XM, y + 1.75, LA), LARGO, PRIMA, m.gradino_p, m.soffitto_p)
		k.tra(Vector3(XI0, y + 1.49, -18.08), Vector3(XM, y + 1.75, -21.92), m.gradino_p, PRIMA)
		k.scala(Vector3(XM, y + 1.75, LB), Vector3(XS, y + H + .012, LB), LARGO, PRIMA, m.gradino_p, m.soffitto_p)
		# Corrimano lungo il muro di spina.
		k.corrimano(Vector3(XS, y, -19.86), Vector3(XM, y + 1.75, -19.86), PRIMA, m.ferro_p)
		k.corrimano(Vector3(XM, y + 1.75, -20.14), Vector3(XS, y + H, -20.14), PRIMA, m.ferro_p)
		k.lampadario(Vector3(-21.2, y + 1.75 + 2.6, -20.0), PRIMA, Color("#ffd8a8"), .9, 5.0)
		# DOPO: della rampa resta il moncone attaccato al pianerottolo.
		if piano > 0:
			k.scala(Vector3(XS - .9, y - .55, LB), Vector3(XS, y + .012, LB), LARGO, DOPO, m.gradino_d, m.soffitto_d, false)
			k.ringhiera(Vector3(XS, y, -18.1), Vector3(XS, y, -21.9), DOPO, m.ferro_d, false)
			var giro := Basis(Vector3.UP, piano * .7) * Basis(Vector3(1, 0, 0), .35 + piano * .05)
			k.pezzo(Transform3D(giro, Vector3(-19.9, y - 1.0, -20.0)), Vector3(2.4, .22, 2.0), m.macerie, DOPO)
			k.og("Vegetation_HangingVines_Mature", Vector3(-19.5, y + 2.6, -20.0), piano * 50.0, DOPO, Vector3(1, .8, 1))
	k.gruppo = "A0"
	# Muro di spina: comune, rivestito in modo diverso nelle due epoche.
	k.tra(Vector3(XM, 0, -19.92), Vector3(XS, TETTO + 3.0, -20.08), m.intonaco_p, PRIMA, false)
	k.tra(Vector3(XM, 0, -19.92), Vector3(XS, TETTO + 3.0, -20.08), m.intonaco_d, DOPO, false)
	k.tra(Vector3(XM, 0, -19.92), Vector3(XS, TETTO + 3.0, -20.08), null, COMUNE)
	# Sottoscala chiuso al piano terra.
	k.muro_z(XS, -20.08, -21.92, 0.0, 2.9, m.intonaco_p, null, PRIMA, [[-20.6, -21.6, 0.0, 1.9]])
	k.anta(Vector3(XS + .02, 0.012, -21.6), Vector3(0, 0, 1), 1.0, PRIMA, m.legno_p, 1.88)
	k.muro_z(XS, -20.08, -21.92, 0.0, 2.9, m.intonaco_d, null, DOPO)
	# DOPO: il vano scala è pieno di macerie, impossibile starci o cambiarvi epoca.
	k.tra(Vector3(XI0, 0, -18.08), Vector3(XS - .02, TETTO + 1.6, -21.92), null, DOPO)
	k.tra(Vector3(XS - .02, TETTO, -18.08), Vector3(-16.12, TETTO + 1.6, -21.92), null, DOPO)
	for i in 5:
		k.s7("broken_concrete_cluster", Vector3(-21.5 + i * .9, 0, -18.6 - (i % 3) * 1.1), i * 47.0, DOPO, 2.2)
	k.pezzo(Transform3D(Basis(Vector3(0, 0, 1), .5) * Basis(Vector3.UP, .3), Vector3(-19.8, .7, -19.6)),
			Vector3(3.2, .3, 2.2), m.macerie, DOPO)
	k.pezzo(Transform3D(Basis(Vector3(1, 0, 0), -.4), Vector3(-20.6, .6, -21.0)), Vector3(2.4, .26, 2.0), m.macerie, DOPO)
	# Luce dall'alto nel DOPO: il torrino ha perso il tetto.
	k.faretto(Vector3(-19.6, TETTO + 3.2, -20.0), Vector3(.05, -1, .02), Color("#d9f0d8"), 2.6, TETTO + 6.0, 20.0, DOPO)


# --- Piano terra ------------------------------------------------------------------------

func _androne() -> void:
	# Soglia sul marciapiede (tra la strada e il muro), nelle due epoche.
	k.tra(Vector3(-6.95, -.3, -18.6), Vector3(-5.85, .012, -21.4), m.cemento_p, PRIMA)
	k.tra(Vector3(-6.95, -.3, -18.6), Vector3(-6.6, .012, -21.4), m.cemento_d, DOPO)
	k.raccordo(-1.0, -18.8, -21.2)
	# Portone: un'anta socchiusa nel PRIMA, vetri laterali.
	var anta := k.anta(Vector3(-6.95, .012, -18.8), Vector3(0, 0, -1), 1.2, PRIMA, m.legno_p, 2.42, 78.0)
	k.apri(anta, true)
	k.anta(Vector3(-6.95, .012, -21.2), Vector3(0, 0, 1), 1.2, PRIMA, m.legno_p, 2.42)
	for z in [[-18.37, -18.8], [-21.2, -21.63]]:
		k.tra(Vector3(-6.97, 0, z[0]), Vector3(-6.93, 2.45, z[1]), k.vetro(PRIMA), PRIMA, false)
	k.tra(Vector3(-7.0, 2.42, -18.37), Vector3(-6.9, 2.5, -21.63), m.legno_p, PRIMA, false)
	k.scritta("7", Vector3(-6.66, 2.62, -20.0), 90.0, PRIMA, 64, Color("#efe6cf"), .005)
	k.s7("wall_intercom", Vector3(-6.66, 1.25, -18.22), 90.0, PRIMA)
	var lampione: Node3D = k.ph("industrial_wall_lamp", Vector3(-6.62, 2.75, -21.8), 90.0, PRIMA)
	lampione.scale = Vector3.ONE * 1.2
	k.luce(Vector3(-6.0, 2.4, -21.6), Color("#ffc98a"), 1.6, 5.5, PRIMA)
	k.luce(Vector3(-8.5, 2.6, -20.0), Color("#ffd29a"), 1.2, 6.0, PRIMA)
	# Cassette della posta e avviso di evacuazione.
	for ep in [PRIMA, DOPO]:
		var legno = m.legno_p if ep == PRIMA else m.legno_d
		k.tra(Vector3(-12.7, .95, ZS + .08), Vector3(-9.3, 1.75, ZS + .3), legno, ep, true)
		for i in 6:
			for j in 2:
				var c := Vector3(-12.43 + i * .57, 1.15 + j * .36, ZS + .305)
				k.scatola(c, Vector3(.5, .3, .02), m.ottone if ep == PRIMA else m.ferro_d, ep, false)
	var nomi := ["GILDA B.", "ROSSI", "FERRI", "SERENI", "COLOMBO", "VITALE", "DE SANTIS", "MARINO", "GALLI", "COSTA", "RIZZI", "LEONE"]
	for i in 6:
		for j in 2:
			k.scritta(nomi[i * 2 + j], Vector3(-12.43 + i * .57, 1.15 + j * .36 + .09, ZS + .318), 0.0, PRIMA, 16,
					Color("#2a2418"), .0025)
	k.cartello("PUBLIC NOTICE\n\nPrefecture order no. 7/58\nFor a Defence exercise, Sector 7 residents must leave their homes by 05:30.\nBring your documents. Do not lock the main door.",
			Vector3(-14.6, 1.55, ZS + .1), 0.0, PRIMA, .72, .62, Color("#f2eee2"), Color("#1d1d1b"), 20)
	k.leggibile(Vector3(-14.6, 1.55, ZS + .3), Vector3(.8, .7, .3), PRIMA, "Public notice",
			"“Order no. 7/58. For a Defence exercise, Sector 7 residents must leave their homes by 05:30. Traffic resumes at 9:00. There is no danger to the public.”")
	k.cartello("...order...\n...05:30...", Vector3(-14.6, 1.4, ZS + .1), 4.0, DOPO, .5, .42, Color("#8f8a72"), Color("#3a3628"), 18)
	# PRIMA: androne pulito. DOPO: pozzanghera di pioggia, fango, piante.
	k.lampadario(Vector3(-15.5, 2.75, -20.0), PRIMA, Color("#ffd29a"), 1.2, 6.0)
	k.ph("korean_fire_extinguisher_01", Vector3(-16.9, 0, -21.6), 0.0, PRIMA)
	k.og("Vegetation_SwordFern_Mature", Vector3(-8.2, 0, -21.2), 40.0, DOPO)
	k.og("Vegetation_MossCushion_Mature", Vector3(-10.5, 0, -18.7), 0.0, DOPO)
	k.og("Vegetation_HangingVines_Mature", Vector3(-7.4, 2.6, -20.6), 90.0, DOPO, Vector3(1, .7, 1))
	k.og("Vegetation_DriftLeaves_Mature", Vector3(-13.0, .02, -20.3), 20.0, DOPO)
	var pozza := MeshInstance3D.new()
	var piano := PlaneMesh.new()
	piano.size = Vector2(5.5, 2.6)
	pozza.mesh = piano
	pozza.material_override = k.liv.acqua[DOPO]
	pozza.position = Vector3(-10.0, .04, -20.2)
	pozza.layers = k.bit(DOPO)
	k.radice.add_child(pozza)
	k.segno("freccia", Vector3(-16.0, 1.6, ZN - .09), Vector3(0, 0, -1), .7, DOPO, 90.0)
	k.scritta("GO UP IN THE BEFORE", Vector3(-16.0, 2.2, ZN - .1), 180.0, DOPO, 40, Color("#ec6034"), .005, false)


func _guardiola() -> void:
	var y := 0.012
	for ep in [PRIMA, DOPO]:
		var muro = m.intonaco_p if ep == PRIMA else m.intonaco_d
		k.muro_z(-14.7, ZI0, ZN, 0.0, SOTTO, muro, muro, ep)
		k.solaio(-14.7, XI1, ZI0, ZN, y + .006, m.parquet_p if ep == PRIMA else m.parquet_d, null, ep, [], .01, false)
	# Vetro dello sportello.
	k.tra(Vector3(-10.2, .95, ZN - .01), Vector3(-8.2, 2.05, ZN + .01), k.vetro(PRIMA), PRIMA, false)
	k.apri(k.anta(Vector3(-12.4, y, ZN), Vector3(1, 0, 0), 1.0, PRIMA, m.legno_p, 2.18, -100.0), true)
	# PRIMA: la portineria come l'ha lasciata il portiere.
	k.og("Interior_DeskStraight_Damp", Vector3(-9.2, y, -17.45), 180.0, PRIMA, Vector3.ONE, true)
	k.og("Interior_SwivelChair_Damp", Vector3(-9.3, y, -16.6), 10.0, PRIMA)
	k.ph("vintage_radio_transceiver", Vector3(-8.5, y + .76, -17.5), 200.0, PRIMA)
	k.s7("task_lamp", Vector3(-9.9, y + .76, -17.55), 150.0, PRIMA)
	k.luce(Vector3(-9.8, 1.3, -17.2), Color("#ffcf8f"), 1.1, 4.5, PRIMA)
	k.og("Interior_Television_Damp", Vector3(-13.9, y + .83, -15.1), 135.0, PRIMA)
	k.modulo("Interior_FileDrawers_Damp", Vector3(-13.9, y, -15.1), 135.0, PRIMA, Vector3.ONE, true)
	k.orologio(Vector3(-14.6, 2.35, -16.2), 90.0, PRIMA)
	_bacheca(Vector3(-14.6, 1.45, -16.2), PRIMA)
	var registro: Node3D = k.ph("binder_notebook", Vector3(-9.0, y + .765, -17.3), 15.0, PRIMA)
	registro.scale = Vector3.ONE * 1.1
	k.leggibile(Vector3(-9.0, y + .9, -17.3), Vector3(.6, .4, .5), PRIMA, "Porter's logbook",
			"“4:40, call from the Prefecture: evacuate by 5:30. All residents told. Keys handed out. The roof key is missing: Mr Sereni, flat 4, took it yesterday to fix the aerial. Never brought it back.”")
	k.usabile(Vector3(-14.5, 1.45, -16.2), Vector3(.3, .6, .7), PRIMA, func(): return "[E] Key board",
			func(): k.messaggio("Every hook is taken except one: “ROOF”."))
	# DOPO: soffitto crollato, scrivania sfondata.
	k.og("Interior_DeskBroken_Damp", Vector3(-9.2, y, -17.45), 172.0, DOPO, Vector3.ONE, true)
	k.og("Interior_CeilingFallen_Damp", Vector3(-11.5, y, -16.0), 30.0, DOPO)
	k.og("Interior_CeilingFallen_Damp", Vector3(-8.6, y, -15.4), -70.0, DOPO)
	var sedia: Node3D = k.og("Interior_SwivelChair_Damp", Vector3(-12.6, y + .3, -15.6), 0.0, DOPO)
	sedia.rotation = Vector3(deg_to_rad(80), deg_to_rad(40), 0)
	_bacheca(Vector3(-14.6, 1.45, -16.2), DOPO)
	k.og("Vegetation_SwordFern_Mature", Vector3(-8.0, y, -15.2), 0.0, DOPO)
	k.og("Vegetation_HangingVines_Mature", Vector3(-11.0, 2.5, -14.9), 0.0, DOPO, Vector3(1.2, .8, 1))


func _bacheca(p: Vector3, ep: int) -> void:
	var legno = m.legno_p if ep == PRIMA else m.legno_d
	k.scatola(p, Vector3(.03, .5, .62), legno, ep, false)
	k.scritta("KEYS", p + Vector3(.02, .19, 0), 90.0, ep, 18, Color("#efe6cf") if ep == PRIMA else Color("#7a7560"), .003)
	for i in 4:
		for j in 2:
			var c := p + Vector3(.03, .06 - j * .2, -.22 + i * .147)
			k.scatola(c, Vector3(.04, .012, .012), m.ottone, ep, false)
			var vuoto := ep == DOPO or (i == 3 and j == 1)
			if not vuoto:
				k.scatola(c + Vector3(.01, -.07, 0), Vector3(.008, .07, .03), m.ferro_p, ep, false)
				k.scatola(c + Vector3(.012, -.12, 0), Vector3(.006, .04, .05), k.tinta(Color("#d9c9a0")), ep, false)
	k.scritta("ROOF", p + Vector3(.033, -.27, .22), 90.0, ep, 12, Color("#2a2418"), .0022)


# --- Interni ------------------------------------------------------------------------------

## Pareti divisorie, pavimenti e luci di un interno. `lato` N o S, `vani` = tipi di pavimento.
func _stanze(y: float, lato: String, ep: int, carta, pavimenti: Array, porte_z: Array, tolte: Array = [],
		fori: Array = []) -> void:
	var z_a := ZN if lato == "N" else ZS
	var z_b := ZI0 if lato == "N" else ZI1
	for i in PARTIZIONI.size():
		if i in tolte:
			continue
		k.muro_z(PARTIZIONI[i], minf(z_a, z_b), maxf(z_a, z_b), y, SOTTO, carta, carta, ep,
				[[porte_z[0], porte_z[1], 0.0, 2.15]])
		var legno = m.legno_p if ep == PRIMA else m.legno_d
		k.tra(Vector3(PARTIZIONI[i] - .1, y + 2.15, porte_z[0]), Vector3(PARTIZIONI[i] + .1, y + 2.22, porte_z[1]), legno, ep, false)
	var bordi := [XI0, -18.7, -14.7, -10.7, XI1]
	for i in pavimenti.size():
		if pavimenti[i] == null:
			continue
		k.solaio(bordi[i] + .08, bordi[i + 1] - .08, minf(z_a, z_b) + .08, maxf(z_a, z_b) - .08, y + .018,
				pavimenti[i], null, ep, fori, .01, false)


func _interno4() -> void:
	var y := 2 * H + .012
	var pz := [-22.4, -23.4]
	_stanze(y, "S", PRIMA, m.carta_p, [m.parquet_p, m.piastrelle_p, m.parquet_p, m.parquet_p], pz)
	_stanze(y, "S", DOPO, m.carta_d, [m.parquet_d, m.piastrelle_d, m.parquet_d, m.parquet_d], pz)
	# Rivestimento a piastrelle dietro la cucina.
	k.tra(Vector3(-18.62, y, ZI1 + .02), Vector3(-14.78, y + 1.6, ZI1 + .06), m.piastrelle_p, PRIMA, false)
	# --- PRIMA: casa Sereni alle 05:58.
	k.og("Interior_KitchenRange_Damp", Vector3(-18.15, y, -24.95), 0.0, PRIMA, Vector3.ONE, true)
	k.modulo("Interior_KitchenSink_Damp", Vector3(-16.9, y, -24.95), 0.0, PRIMA, Vector3.ONE, true)
	k.modulo("Interior_Refrigerator_Damp", Vector3(-15.2, y, -24.97), 0.0, PRIMA, Vector3.ONE, true)
	k.modulo("Interior_DiningTable_Damp", Vector3(-16.6, y, -23.9), 0.0, PRIMA, Vector3.ONE, true)
	k.modulo("Interior_DiningChair_Damp", Vector3(-17.75, y, -23.9), 90.0, PRIMA)
	k.modulo("Interior_DiningChair_Damp", Vector3(-15.45, y, -23.9), -90.0, PRIMA)
	for tazza in [[-17.0, -23.75], [-16.2, -23.8], [-16.6, -24.1]]:
		k.s7("enamel_mess_mug", Vector3(tazza[0], y + .77, tazza[1]), randf() * 360.0, PRIMA)
	k.s7("shelter_flask", Vector3(-16.75, y + .77, -23.95), 0.0, PRIMA)
	k.scatola(Vector3(-16.35, y + .8, -24.05), Vector3(.28, .06, .16), k.tinta(Color("#c8954f")), PRIMA, false)
	k.ph("vintage_radio_transceiver", Vector3(-15.2, y + 1.79, -24.95), 180.0, PRIMA, false, .8)
	k.dettaglio(Vector3(-15.2, y + 1.95, -24.95), Vector3(.5, .4, .4), PRIMA, "Radio",
			"“...we repeat: a scheduled Defence exercise. No danger to the public. Stay away from the line until nine.”")
	k.orologio(Vector3(-17.6, y + 2.3, ZS - .09), 180.0, PRIMA)
	k.lampadario(Vector3(-16.6, y + 2.85, -23.9), PRIMA, Color("#ffcf96"), 1.3, 5.5)
	# Roof key al gancio vicino alla porta.
	k.scatola(Vector3(-15.3, y + 1.45, ZS - .1), Vector3(.22, .3, .02), m.legno_p, PRIMA, false)
	var chiave: Node3D = k.s7("service_keys", Vector3(-15.3, y + 1.36, ZS - .13), 0.0, PRIMA, 1.6)
	chiave.rotation = Vector3(deg_to_rad(-90), 0, 0)
	k.usabile(Vector3(-15.3, y + 1.4, ZS - .2), Vector3(.5, .5, .3), PRIMA,
			func(): return "" if chiave_tetto else "[E] Take the roof key",
			func():
				chiave_tetto = true
				chiave.hide()
				ed.aggiungi_oggetto("Roof key")
				k.messaggio("The tag says “ROOF”. Mr Sereni never brought it back."))
	k.leggibile(Vector3(-15.2, y + 1.3, -24.6), Vector3(.6, .5, .2), PRIMA, "List on the fridge",
			"“Documents. Grandma's pills. Marta's coat. Take the roof key back to the porter!!”")
	# Soggiorno.
	k.og("Interior_SofaTwo_Damp", Vector3(-11.25, y, -24.2), -90.0, PRIMA, Vector3.ONE, true)
	k.og("Interior_CoffeeTable_Damp", Vector3(-12.6, y, -24.4), 90.0, PRIMA, Vector3.ONE, true)
	k.modulo("Interior_Television_Damp", Vector3(-14.25, y + .5, -24.4), 90.0, PRIMA)
	k.modulo("Interior_FileDrawers_Damp", Vector3(-14.25, y, -24.4), 90.0, PRIMA, Vector3(1, .6, 1.2), true)
	k.modulo("Interior_Armchair_Damp", Vector3(-13.8, y, -25.0), 40.0, PRIMA, Vector3.ONE, true)
	k.tra(Vector3(-13.6, y + .02, -23.5), Vector3(-11.75, y + .028, -25.25), m.tappeto, PRIMA, false)
	_lampada_terra(Vector3(-11.2, y, -22.6), PRIMA)
	for f in 3:
		k.scatola(Vector3(-13.9 + f * .45, y + 1.65 + (f % 2) * .12, ZS - .095), Vector3(.24, .3, .02),
				k.tinta(Color("#2b2620")), PRIMA, false)
	k.leggibile(Vector3(-13.45, y + 1.7, ZS - .2), Vector3(1.2, .5, .3), PRIMA, "Photographs",
			"A family at the seaside: a man with a moustache, a woman, a little girl with a bucket. On the edge: “Marta, aged 4”.")
	# Camera e cameretta.
	k.modulo("Interior_BedDouble_Damp", Vector3(-9.6, y, -24.0), 90.0, PRIMA, Vector3.ONE, true)
	k.modulo("Interior_Wardrobe_Damp", Vector3(-8.3, y, -22.5), 180.0, PRIMA, Vector3.ONE, true)
	k.luce(Vector3(-10.2, y + .9, -25.0), Color("#ffc887"), .6, 3.5, PRIMA)
	k.og("Interior_BedSingle_Damp", Vector3(-21.5, y, -24.2), 0.0, PRIMA, Vector3.ONE, true)
	k.og("Interior_DeskStraight_Damp", Vector3(-19.9, y, -25.0), 0.0, PRIMA, Vector3(.8, 1, 1), true)
	for g in 4:
		k.scatola(Vector3(-20.4 + g * .22, y + .76 + .04, -25.0), Vector3(.12, .08, .16),
				k.tinta([Color("#c23b2e"), Color("#3a6fb0"), Color("#e2b33c"), Color("#4f9a5a")][g]), PRIMA, false)
	k.scritta("MARTA", Vector3(-18.79, y + 1.75, -24.4), -90.0, PRIMA, 64, Color("#d0453a"), .005)
	k.scatola(Vector3(-18.79, y + 1.3, -24.4), Vector3(.01, .42, .56), k.tinta(Color("#f4efe2")), PRIMA, false)
	k.leggibile(Vector3(-18.9, y + 1.4, -24.4), Vector3(.3, .8, 1.0), PRIMA, "Marta's drawing",
			"A house, the sun, three people holding hands. In one corner, a grey tower with a pendulum inside.")
	k.luce(Vector3(-20.0, y + 1.1, -24.6), Color("#ffd9a8"), .5, 3.0, PRIMA)
	# --- DOPO: la stessa casa, decenni dopo.
	k.og("Interior_KitchenRange_Damp", Vector3(-18.15, y, -24.95), 6.0, DOPO, Vector3.ONE, true)
	k.modulo("Interior_KitchenSink_Damp", Vector3(-16.9, y, -24.95), 0.0, DOPO, Vector3.ONE, true)
	var frigo: Node3D = k.modulo("Interior_Refrigerator_Damp", Vector3(-15.3, y + .35, -24.6), 0.0, DOPO)
	frigo.rotation = Vector3(deg_to_rad(-62), deg_to_rad(12), 0)
	k.modulo("Interior_DiningTable_Damp", Vector3(-16.6, y, -23.8), 14.0, DOPO, Vector3.ONE, true)
	var sedia: Node3D = k.modulo("Interior_DiningChair_Damp", Vector3(-17.6, y + .3, -23.2), 0.0, DOPO)
	sedia.rotation = Vector3(deg_to_rad(84), deg_to_rad(120), 0)
	k.og("Interior_SofaTwo_Damp", Vector3(-11.25, y, -24.2), -90.0, DOPO, Vector3.ONE, true)
	var tv: Node3D = k.modulo("Interior_Television_Damp", Vector3(-13.9, y + .2, -24.6), 0.0, DOPO)
	tv.rotation = Vector3(deg_to_rad(-90), deg_to_rad(70), 0)
	k.modulo("Interior_Armchair_Damp", Vector3(-13.9, y, -25.0), 70.0, DOPO, Vector3.ONE, true)
	k.modulo("Interior_BedDouble_Damp", Vector3(-9.6, y, -24.0), 96.0, DOPO, Vector3.ONE, true)
	k.og("Interior_BedSingle_Damp", Vector3(-21.5, y, -24.2), 0.0, DOPO, Vector3.ONE, true)
	k.og("Interior_CeilingFallen_Damp", Vector3(-16.4, y, -22.9), 20.0, DOPO)
	k.og("Interior_CeilingFallen_Damp", Vector3(-9.0, y, -22.8), -40.0, DOPO)
	k.og("Interior_CeilingFallen_Damp", Vector3(-20.4, y, -22.9), 75.0, DOPO)
	k.og("Vegetation_RainTree_Mature", Vector3(-8.6, y, -25.0), 30.0, DOPO, Vector3.ONE * .26)
	k.og("Vegetation_SwordFern_Mature", Vector3(-12.0, y, -25.1), 0.0, DOPO)
	k.og("Vegetation_MossCushion_Mature", Vector3(-19.8, y, -24.9), 50.0, DOPO)
	k.og("Vegetation_MossCushion_Mature", Vector3(-13.2, y, -22.7), 120.0, DOPO)
	k.og("Vegetation_HangingVines_Mature", Vector3(-12.7, y + 2.9, -25.2), 0.0, DOPO, Vector3(1, .7, 1))
	k.og("Vegetation_HangingVines_Mature", Vector3(-8.0, y + 2.9, -25.2), 0.0, DOPO, Vector3(1, .7, 1))
	k.og("Vegetation_DriftLeaves_Mature", Vector3(-12.6, y + .02, -23.6), 0.0, DOPO)
	# Breccia: mattoni rotti attorno al buco nel muro dell'androne.
	for b in 7:
		var bx := -13.6 + randf() * 1.4
		k.pezzo(Transform3D(Basis(Vector3(randf(), randf(), randf()).normalized(), randf() * 2.0),
				Vector3(bx, y + .06, ZS - .3 - randf() * .5)), Vector3(.22, .1, .12), m.macerie, DOPO)
	k.cerchio(Vector3(-12.6, y + .03, -23.0))
	k.segno("freccia", Vector3(-12.9, 1.3 + y, ZS + .09), Vector3(0, 0, 1), .6, DOPO, 0.0)
	k.scritta("SHIFT HERE", Vector3(-12.9, y + 1.85, ZS + .1), 0.0, DOPO, 40, Color("#ec6034"), .005, false)
	k.segno("cerchio", Vector3(-12.9, y + 1.95, ZS - .1), Vector3(0, 0, -1), .45, DOPO)
	var foto: Node3D = k.ph("clipboard", Vector3(-13.3, y + .02, -23.3), 30.0, DOPO)
	foto.scale = Vector3.ONE * .9
	k.leggibile(Vector3(-13.3, y + .2, -23.3), Vector3(.5, .4, .5), DOPO, "Water-swollen photograph",
			"The same family at the seaside, the colours almost gone. On the back, in pencil: “We came back only once. The district was already sealed off. M.”")
	k.luce(Vector3(-12.5, y + 2.4, -24.5), Color("#b9d6c0"), .7, 6.0, DOPO)
	k.pulviscolo(Vector3(-16.5, y + 1.6, -23.8), Vector3(3.5, 2.4, 2.8), PRIMA, 36)


func _lampada_terra(p: Vector3, ep: int) -> void:
	k.scatola(p + Vector3(0, .75, 0), Vector3(.03, 1.5, .03), m.ferro_p, ep, false)
	k.scatola(p + Vector3(0, .01, 0), Vector3(.3, .02, .3), m.ferro_p, ep, false)
	var paralume := MeshInstance3D.new()
	var cono := CylinderMesh.new()
	cono.top_radius = .14
	cono.bottom_radius = .24
	cono.height = .3
	paralume.mesh = cono
	paralume.material_override = k.luminoso(Color("#f3d8a8"), .9)
	paralume.position = p + Vector3(0, 1.55, 0)
	paralume.layers = k.bit(ep)
	k.radice.add_child(paralume)
	k.luce(p + Vector3(0, 1.45, 0), Color("#ffcf96"), 1.2, 5.0, ep)


func _interno1() -> void:
	var y := H + .012
	var pz := [-16.6, -17.6]
	_stanze(y, "N", PRIMA, m.carta_verde_p, [m.piastrelle_p, m.parquet_p, m.parquet_p, m.parquet_p], pz)
	_stanze(y, "N", DOPO, m.carta_d, [m.piastrelle_d, m.parquet_d, m.parquet_d, m.parquet_d], pz, [1])
	# --- PRIMA: la casa della signora Gilda.
	k.og("Interior_KitchenRange_Damp", Vector3(-21.6, y, -15.05), 180.0, PRIMA, Vector3.ONE, true)
	k.modulo("Interior_KitchenSink_Damp", Vector3(-20.3, y, -15.05), 180.0, PRIMA, Vector3.ONE, true)
	k.modulo("Interior_DiningTable_Damp", Vector3(-20.4, y, -16.6), 90.0, PRIMA, Vector3(.7, 1, .8), true)
	k.modulo("Interior_DiningChair_Damp", Vector3(-21.3, y, -16.6), 90.0, PRIMA)
	k.scatola(Vector3(-19.2, y + .04, -15.2), Vector3(.18, .05, .18), k.tinta(Color("#b8452f")), PRIMA, false)
	k.modulo("Interior_Bookcase_Damp", Vector3(-16.7, y, -14.95), 180.0, PRIMA, Vector3.ONE, true)
	k.modulo("Interior_Armchair_Damp", Vector3(-12.2, y, -15.3), 200.0, PRIMA, Vector3.ONE, true)
	k.modulo("Interior_Television_Damp", Vector3(-14.25, y + .5, -15.4), 90.0, PRIMA)
	k.modulo("Interior_FileDrawers_Damp", Vector3(-14.25, y, -15.4), 90.0, PRIMA, Vector3(1, .6, 1.1), true)
	k.ph("vintage_radio_transceiver", Vector3(-16.7, y + 1.84, -14.95), 180.0, PRIMA, false, .7)
	k.dettaglio(Vector3(-16.7, y + 1.95, -15.05), Vector3(.5, .4, .4), PRIMA, "Radio",
			"Dance music, turned low. Then the announcer: “...until nine. Have a good day.”")
	k.modulo("Interior_BedSingle_Damp", Vector3(-8.0, y, -16.0), 0.0, PRIMA, Vector3.ONE, true)
	k.modulo("Interior_Wardrobe_Damp", Vector3(-10.0, y, -15.0), 180.0, PRIMA, Vector3.ONE, true)
	k.orologio(Vector3(-12.0, y + 2.2, ZN + .09), 0.0, PRIMA)
	k.lampadario(Vector3(-12.6, y + 2.85, -16.2), PRIMA, Color("#ffcf96"), 1.1, 5.0)
	k.lampadario(Vector3(-16.6, y + 2.85, -16.2), PRIMA, Color("#ffcf96"), .8, 4.5)
	k.leggibile(Vector3(-19.2, y + .2, -15.2), Vector3(.5, .4, .5), PRIMA, "Cat bowl",
			"Full. Next to it, a note: “Marta from flat 4 is taking Romeo. Thank you! Gilda”")
	# --- DOPO: il pavimento del piano di sopra è crollato qui. Campo del tentativo 2.
	var cumulo := VORAGINE
	for i in 9:
		var c := Vector3(cumulo.position.x + randf() * cumulo.size.x, y + .05, cumulo.position.y + randf() * cumulo.size.y)
		k.pezzo(Transform3D(Basis(Vector3(randf() - .5, 1, randf() - .5).normalized(), randf() * 3.0), c),
				Vector3(.5 + randf() * .6, .12, .4 + randf() * .5), m.macerie, DOPO)
	k.og("Interior_CeilingFallen_Damp", Vector3(-14.6, y, -16.0), 80.0, DOPO)
	var libreria: Node3D = k.modulo("Interior_Bookcase_Damp", Vector3(-17.4, y + .15, -15.2), 160.0, DOPO)
	libreria.rotation.z = deg_to_rad(12)
	k.og("Interior_KitchenRange_Damp", Vector3(-21.6, y, -15.05), 180.0, DOPO, Vector3.ONE, true)
	k.modulo("Interior_Armchair_Damp", Vector3(-12.0, y, -15.2), 230.0, DOPO, Vector3.ONE, true)
	k.og("Survival_StoneFireRing_Weathered", Vector3(-9.0, y, -15.4), 0.0, DOPO)
	k.s7("strapped_bedroll", Vector3(-7.9, y, -16.6), 80.0, DOPO)
	k.s7("emergency_lantern", Vector3(-9.6, y, -16.9), 0.0, DOPO)
	k.luce(Vector3(-9.6, y + .5, -16.9), Color("#ffb46a"), 1.0, 4.0, DOPO)
	k.s7("mess_cooking_pot", Vector3(-9.0, y + .05, -15.4), 0.0, DOPO)
	k.s7("opened_ration_tin", Vector3(-8.5, y, -17.2), 40.0, DOPO)
	k.nota(Vector3(-8.3, y, -17.3), DOPO, "reel_recorder", "Recording, attempt 2",
			"“I fell through from the floor above. In the After the doors are blocked with junk, in the Before they're locked. But from the inside they always open. I've circled the spots where you can shift.”", 200.0)
	k.segno("tacche", Vector3(-7.5, y + 1.5, -16.0), Vector3(-1, 0, 0), .55, DOPO)
	k.cerchio(Vector3(-11.4, y + .03, -17.1))
	k.og("Vegetation_SwordFern_Mature", Vector3(-20.5, y, -15.0), 0.0, DOPO)
	k.og("Vegetation_HangingVines_Mature", Vector3(-13.6, y + 3.2, -16.0), 0.0, DOPO, Vector3(1.4, .9, 1))
	k.faretto(Vector3(-13.6, y + 6.6, -16.0), Vector3(0, -1, 0), Color("#dbeed4"), 1.4, 9.0, 35.0, DOPO)


func _interno3() -> void:
	var y := 2 * H + .012
	var pz := [-16.6, -17.6]
	# PRIMA: lavori in corso, la parete tra ingresso e soggiorno è già stata demolita.
	_stanze(y, "N", PRIMA, m.intonaco_p, [m.telo, m.telo, m.telo, m.telo], pz, [1])
	k.og("Interior_DeskStraight_Damp", Vector3(-12.6, y, -15.2), 0.0, PRIMA, Vector3(1.3, 1, 1), true)
	k.ph("cement_bag", Vector3(-20.6, y, -15.3), 30.0, PRIMA, true)
	k.ph("cement_bag", Vector3(-20.1, y, -15.1), 80.0, PRIMA, true)
	k.ph("cardboard_box_01", Vector3(-9.0, y, -15.2), 10.0, PRIMA, true)
	k.ph("cardboard_box_01", Vector3(-8.6, y, -15.6), 50.0, PRIMA, true)
	k.ph("plastic_crate_01", Vector3(-12.2, y + .76, -15.1), 0.0, PRIMA)
	var scala_a: Node3D = k.s7("escape_ladder", Vector3(-15.9, y, -14.75), 0.0, PRIMA)
	scala_a.rotation.x = deg_to_rad(-12)
	k.s7("salvage_work_light", Vector3(-11.0, y, -16.9), 200.0, PRIMA)
	k.luce(Vector3(-11.0, y + 1.5, -16.6), Color("#fff1d6"), 1.4, 6.0, PRIMA)
	for b in 3:
		var secchio := MeshInstance3D.new()
		var cil := CylinderMesh.new()
		cil.top_radius = .15
		cil.bottom_radius = .13
		cil.height = .32
		secchio.mesh = cil
		secchio.material_override = k.tinta(Color("#e8e4dc"), .5)
		secchio.position = Vector3(-18.2 + b * .4, y + .16, -15.0)
		secchio.layers = k.bit(PRIMA)
		k.radice.add_child(secchio)
	k.cartello("WORK IN PROGRESS\nFerri Builders", Vector3(-16.25, y + 1.6, ZN - .1), 180.0, PRIMA, .42, .3,
			Color("#e7c53a"), Color("#1d1d1b"), 22)
	# DOPO: il pavimento è crollato sull'interno 1. Resta una striscia lungo il muro.
	_stanze(y, "N", DOPO, m.intonaco_d, [m.parquet_d, m.parquet_d, m.parquet_d, m.parquet_d], pz, [1], [VORAGINE])
	for i in 10:
		var lungo_x := i < 6
		var t := randf()
		var c := Vector3(VORAGINE.position.x + t * VORAGINE.size.x, y - .18, VORAGINE.end.y - .05) if lungo_x \
				else Vector3(VORAGINE.position.x + (0.0 if i < 8 else VORAGINE.size.x), y - .18,
				VORAGINE.position.y + randf() * VORAGINE.size.y)
		var asse := Vector3(1, 0, 0) if lungo_x else Vector3(0, 0, 1)
		k.pezzo(Transform3D(Basis(asse, (.4 + randf() * .5) * (1 if i % 2 else -1)), c),
				Vector3(.6, .14, .3) if lungo_x else Vector3(.3, .14, .6), m.macerie, DOPO)
	for r in 8:
		var x := VORAGINE.position.x + .3 + r * .6
		k.pezzo(Transform3D(Basis(Vector3(1, 0, 0), .9), Vector3(x, y - .3, VORAGINE.end.y - .15)),
				Vector3(.02, .02, .6), k.tinta(Color("#5a3a22"), .8, .5), DOPO)
	k.og("Vegetation_HangingVines_Mature", Vector3(-12.0, y + 2.9, -14.9), 0.0, DOPO, Vector3(1.3, .9, 1))
	k.og("Vegetation_MossCushion_Mature", Vector3(-19.8, y, -15.3), 0.0, DOPO)
	k.segno("freccia", Vector3(-17.1, y + 1.0, ZN + .09), Vector3(0, 0, 1), .5, DOPO, -90.0)
	k.scritta("DOWN = FLAT 1", Vector3(-17.1, y + 1.5, ZN + .1), 0.0, DOPO, 28, Color("#ec6034"), .005, false)


# --- Tetto -------------------------------------------------------------------------------

func _tetto() -> void:
	var vano := [Rect2(XI0, -21.92, XS - XI0, 3.84)]
	k.solaio(X0 + .1, X1 - .1, Z1 + .1, Z0 - .1, TETTO + .012, m.guaina_p, m.soffitto_p, PRIMA, vano, .26)
	k.solaio(X0 + .1, X1 - .1, Z1 + .1, Z0 - .1, TETTO + .012, m.guaina_d, m.soffitto_d, DOPO, vano, .26)
	# Parapetto (comune).
	k.muro_x(Z0 - .3, X0, X1, TETTO, 1.25, null, null, COMUNE, [], .5)
	k.muro_x(Z1 + .3, X0, X1, TETTO, 1.25, null, null, COMUNE, [], .5)
	k.muro_z(X1 - .3, Z1, Z0, TETTO, 1.25, null, null, COMUNE, [], .5)
	k.muro_z(X0 + .3, Z1, Z0, TETTO, 1.25, null, null, COMUNE, [], .5)
	# Torrino della scala con la porta del tetto.
	for ep in [PRIMA, DOPO]:
		var muro = m.cemento_p if ep == PRIMA else m.cemento_d
		var dentro = m.intonaco_p if ep == PRIMA else m.intonaco_d
		var alto := 3.0 if ep == PRIMA else 2.1
		k.muro_x(ZN + .02, X0 + .05, -16.0, TETTO, alto, muro, dentro, ep)
		k.muro_x(ZS - .02, X0 + .05, -16.0, TETTO, alto, dentro, muro, ep)
		k.muro_z(-16.0, ZS - .02, ZN + .02, TETTO, alto, muro, dentro, ep, [[-21.35, -20.2, 0.0, 2.2]])
		k.muro_z(X0 + .25, ZS, ZN, TETTO, alto, dentro, muro, ep, [], .4)
	k.tra(Vector3(X0 + .05, TETTO + 3.0, ZN + .15), Vector3(-15.85, TETTO + 3.2, ZS - .15), m.cemento_p, PRIMA)
	k.ringhiera(Vector3(XS, TETTO, -18.1), Vector3(XS, TETTO, -19.9), PRIMA, m.ferro_p)
	k.lampadario(Vector3(-17.0, TETTO + 2.6, -20.8), PRIMA, Color("#fff0d0"), .8, 4.0)
	k.scritta("ROOF", Vector3(-15.97, TETTO + 2.4, -20.78), 90.0, PRIMA, 36, Color("#2a2418"), .005)
	var porta := k.anta(Vector3(-15.98, TETTO + .012, -21.35), Vector3(0, 0, 1), 1.15, PRIMA, m.legno_p, 2.18, 95.0)
	var area_ref := []
	area_ref.append(k.usabile(Vector3(-16.0, TETTO + 1.1, -20.78), Vector3(.4, 2.0, 1.15), PRIMA,
			func(): return "" if porta.aperta else "[E] Roof door",
			func():
				if chiave_tetto:
					k.apri(porta)
					area_ref[0].collision_layer = 0
					ed.togli_oggetto("Roof key")
					k.messaggio("The key turns. Outside, it's dawn.")
				else:
					k.messaggio("Locked. The plate reads: “Roof — keys at the porter's lodge”.")))
	# DOPO: il torrino è crollato su sé stesso.
	for i in 6:
		k.s7("broken_concrete_cluster", Vector3(-17.2 + (i % 3) * .5, TETTO + .2 + (i / 3) * .3, -18.6 - i * .55), i * 61.0, DOPO, 2.4)
	k.pezzo(Transform3D(Basis(Vector3(0, 0, 1), -.45), Vector3(-17.4, TETTO + 1.0, -20.0)), Vector3(3.4, .25, 3.9), m.cemento_d, DOPO)
	k.pezzo(Transform3D(Basis(Vector3(1, 0, 0), .35), Vector3(-20.5, TETTO + 1.6, -20.0)), Vector3(3.0, .25, 3.6), m.cemento_d, DOPO)


func _arredo_tetto() -> void:
	var y := TETTO + .012
	# PRIMA: antenna da sistemare, serbatoio, panni stesi, la colombaia.
	for ep in [PRIMA, DOPO]:
		var serb: Node3D = k.og("Tower_WaterTank_Overgrown", Vector3(-22.4, y, -22.5), 0.0, ep)
		if ep == DOPO:
			serb.rotation = Vector3(deg_to_rad(9), 0, deg_to_rad(-6))
		k.tra(Vector3(-22.1, y, -22.8), Vector3(-19.5, y + 3.3, -25.3), null, ep)
	var antenna: Node3D = k.og("Tower_Antenna_Overgrown", Vector3(-12.0, y, -15.0), 20.0, PRIMA)
	antenna.scale = Vector3(1, .9, 1)
	k.tra(Vector3(-11.6, y, -16.4), Vector3(-10.6, y + .3, -15.4), null, PRIMA)
	k.ph("metal_tool_chest", Vector3(-10.4, y, -16.9), 30.0, PRIMA, true)
	for palo in [Vector3(-14.5, y, -23.5), Vector3(-8.5, y, -23.5), Vector3(-14.5, y, -25.0), Vector3(-8.5, y, -25.0)]:
		k.scatola(palo + Vector3(0, .95, 0), Vector3(.05, 1.9, .05), m.ferro_p, PRIMA, true)
	for fila in [-23.5, -25.0]:
		k.scatola(Vector3(-11.5, y + 1.85, fila), Vector3(6.0, .01, .01), k.tinta(Color("#d8d8d0")), PRIMA, false)
		for p in 5:
			var col: Color = [Color("#f2f0e8"), Color("#c23b2e"), Color("#8fb0cf"), Color("#f2f0e8"), Color("#e6c15a")][(p + absi(int(fila))) % 5]
			k.scatola(Vector3(-13.9 + p * 1.15, y + 1.45, fila), Vector3(.8, .8, .015), k.tinta(col, .95), PRIMA, false)
	for i in 3:
		k.modulo("Interior_GuestChair_Damp", Vector3(-9.2 + i * .9, y, -19.6), -60.0 + i * 25, PRIMA)
	# Colombaia.
	k.tra(Vector3(-20.6, y, -15.2), Vector3(-18.6, y + 1.6, -16.6), m.legno_p, PRIMA)
	k.tra(Vector3(-20.75, y + 1.6, -15.05), Vector3(-18.45, y + 1.72, -16.75), m.ferro_p, PRIMA, false)
	for i in 4:
		k.tra(Vector3(-20.4 + i * .5, y + .9, -16.61), Vector3(-20.1 + i * .5, y + 1.25, -16.63), k.tinta(Color("#141414")), PRIMA, false)
	ed.stormo(Vector3(-17.0, TETTO + 4.0, -19.0), 6.0, 9, Color("#6b6c70"), PRIMA)
	# DOPO: giardino pensile spontaneo e il campo del tentativo 4.
	k.og("Vegetation_RainTree_Mature", Vector3(-13.0, y, -21.6), 70.0, DOPO, Vector3.ONE * .5)
	for v in [[-20.0, -15.5], [-9.0, -24.8], [-15.0, -15.2], [-21.2, -18.6], [-11.0, -18.2]]:
		k.og("Vegetation_MossCushion_Mature", Vector3(v[0], y, v[1]), v[0] * 13.0, DOPO)
	for v in [[-8.0, -15.0], [-19.0, -24.6], [-14.6, -24.9]]:
		k.og("Vegetation_SwordFern_Mature", Vector3(v[0], y, v[1]), v[1] * 7.0, DOPO)
	k.og("Vegetation_NeedleGrass_Mature", Vector3(-16.5, y, -23.6), 0.0, DOPO)
	k.og("Survival_WedgeTent_Weathered", Vector3(-9.6, y, -16.8), 100.0, DOPO)
	k.og("Survival_StoneFireRing_Weathered", Vector3(-11.6, y, -18.9), 0.0, DOPO)
	k.s7("emergency_lantern", Vector3(-8.2, y, -19.0), 0.0, DOPO)
	k.luce(Vector3(-8.2, y + .5, -19.0), Color("#ffb46a"), 1.2, 5.0, DOPO)
	k.nota(Vector3(-8.0, y, -19.6), DOPO, "reel_recorder", "Recording, attempt 4",
			"“You can see everything from up here. The bridge over the canal only exists in the Before. Past the bridge, the square and the lab terrace. The terrace stairs have collapsed: you need something else to climb. Something that grows.”", 250.0)
	k.segno("tacche", Vector3(-15.92, y + 1.3, -19.0), Vector3(1, 0, 0), .6, DOPO)
	ed.stormo(Vector3(-13.0, TETTO + 9.0, -20.0), 9.0, 7, Color("#2d302c"), DOPO)

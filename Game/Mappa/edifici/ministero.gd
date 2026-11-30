extends RefCounted
## Ufficio di collegamento del Ministero della Difesa (lotto destro, z -28..-40) e vicolo fino a z -42.
## Tre piani esplorabili; sopra, la torre di vetro decorativa del lotto.
## Percorso alternativo al posto di blocco:
## ingresso chiuso nel PRIMA → vetri rotti nel DOPO, oltre i tornelli sfondati → cerchio: PRIMA →
## scale al primo piano (uffici, finestra sul posto di blocco) → nel DOPO la sala radio è crollata
## sull'archivio: ci si cade dentro → cerchio: PRIMA nell'archivio → uscita di sicurezza (si apre da
## dentro) → vicolo → strada oltre il posto di blocco. Variante tutta PRIMA: dalla sala radio (entrandoci
## dal DOPO) si prende la chiave dell'archivio e si scende per le scale.

const CANTIERE := preload("res://Game/Mappa/edifici/cantiere.gd")
const PRIMA := 0
const DOPO := 1
const COMUNE := -1
const H := 3.5

const X0 := 6.7
const X1 := 18.7
const Z0 := -28.0
const Z1 := -40.0
const XI0 := 7.32
const XI1 := 18.08
const ZI0 := -28.62
const ZI1 := -39.38
const XS := 13.5
const XM := 16.3
const LA := -29.25
const LB := -30.69
const ZC := -31.4
const XG := 11.4
const Z2 := -34.3
const LARGO := 1.2
const PIANI := 3
const CIMA := 10.5
const SOTTO := 3.25
const FORO_RADIO := Rect2(14.6, -39.0, 3.3, 4.3)
const FORO_SALA := Rect2(8.2, -34.6, 2.9, 2.6)
const VANO := Rect2(XS, -31.32, XI1 - XS, 2.7)
const CROLLATI := [["S", 0, 1], ["O", 0, 2], ["N", 1, 2], ["E", 2, 1]]

var k: CANTIERE
var ed
var m := {}
var chiave_archivio := false
var uscita := {}


func costruisci(cantiere, edifici) -> void:
	k = cantiere
	ed = edifici
	_materiali()
	for piano in PIANI:
		k.gruppo = "B%d" % piano
		_facciate(piano)
		_piano(piano)
	k.gruppo = "B0"
	_scale()
	_atrio()
	_guardia()
	_archivio()
	_vicolo()
	_esterno()
	k.gruppo = "B1"
	_uffici()
	_radio()
	k.gruppo = "B2"
	_riunioni()
	# Soffitto dell'ultimo piano e, sopra, la torre di vetro decorativa rialzata dei tre piani visitabili.
	k.gruppo = "B2"
	k.solaio(X0 + .2, XI1, ZI0, ZI1, CIMA + .012, null, m.soffitto_p, PRIMA, [], .26, false)
	k.solaio(X0 + .2, XI1, ZI0, ZI1, CIMA + .012, null, m.soffitto_d, DOPO, [], .26, false)
	for ep in [PRIMA, DOPO]:
		k.og("Prefab_GlassNeedle_Assembled", Vector3(X0, CIMA, Z0), 0.0, ep, Vector3(1, 1.15, 1))


func _materiali() -> void:
	m.muro_p = k.superficie("intonaco", Color("#cdd2c8"), 1.6, .85, "intonaco_n", .35)
	m.muro_d = k.superficie("intonaco_sporco", Color("#8a9083"), 2.2, .95)
	m.fascia_p = k.tinta(Color("#5f6f68"), .6)
	m.soffitto_p = k.superficie("intonaco", Color("#eeeeea"), 2.0, .9)
	m.soffitto_d = k.superficie("intonaco_sporco", Color("#687064"), 2.6, .95)
	m.linoleum_p = k.superficie("linoleum", Color.WHITE, 1.5, .55)
	m.linoleum_d = k.superficie("9ea76d1c0e9100fcc258", Color("#7b806e"), 2.0, .95)
	m.marmo_p = k.superficie("marmo", Color.WHITE, 1.0, .25, "marmo_n", .4)
	m.marmo_d = k.superficie("marmo", Color("#5e6858"), 1.0, .85, "marmo_n", .4)
	m.moquette_p = k.superficie("moquette", Color.WHITE, 1.0, .95)
	m.gradino_p = k.superficie("marmo", Color("#d9d6cf"), .5, .35)
	m.cemento_p = k.superficie("5f99f0c5f7fad61e5e9b", Color("#b9b6ac"), 3.0, .9)
	m.cemento_d = k.superficie("9ea76d1c0e9100fcc258", Color("#8f9282"), 3.0, .95)
	m.asfalto_p = k.superficie("e4f4b773738c93fb1ee4", Color("#77777a"), 3.0, .9)
	m.asfalto_d = k.superficie("b8a08363bcb687424d08", Color("#8f9784"), 3.0, .95)
	m.ferro_p = k.tinta(Color("#2f3331"), .45, .7)
	m.ferro_d = k.tinta(Color("#4c3b2b"), .85, .45)
	m.verde_porta = k.tinta(Color("#3d5a4a"), .55, .3)
	m.ruggine = k.tinta(Color("#5c3f2a"), .9, .4)
	m.legno_p = k.superficie("legno_scuro", Color("#a68566"), 1.0, .45)
	m.macerie = k.superficie("9ea76d1c0e9100fcc258", Color("#8a8b7b"), 1.2, .95)
	m.neon = k.luminoso(Color("#eef4ff"), 2.4)
	m.neon_spento = k.tinta(Color("#4a4f4a"), .6)


# --- Struttura ----------------------------------------------------------------------------

func _facciate(piano: int) -> void:
	var facce := [[Vector2(X0, Z0), Vector2(1, 0), "N"], [Vector2(X1, Z0), Vector2(0, -1), "E"],
			[Vector2(X1, Z1), Vector2(-1, 0), "S"], [Vector2(X0, Z1), Vector2(0, 1), "O"]]
	var y := piano * H - .23
	for f in facce:
		for ep in [PRIMA, DOPO]:
			var nomi := []
			for i in 3:
				nomi.append(_campata(f[2], i, piano, ep))
			k.facciata(f[0], f[1], y, nomi, ep)
	var y0 := piano * H
	var ingresso_dopo := [[-30.6, -29.4, 0.0, 2.3]] if piano == 0 else []
	var uscita_prima := [[16.15, 17.25, 0.0, 2.2]] if piano == 0 else []
	k.muro_x(Z0 - .41, X0, X1, y0, SOTTO, null, null, COMUNE, [], .42)
	k.muro_z(X1 - .41, Z1, Z0, y0, SOTTO, null, null, COMUNE, [], .42)
	k.muro_x(Z1 + .41, X0, X1, y0, SOTTO, null, null, PRIMA, uscita_prima, .42)
	k.muro_x(Z1 + .41, X0, X1, y0, SOTTO, null, null, DOPO, [], .42)
	k.muro_z(X0 + .41, Z1, Z0, y0, SOTTO, null, null, PRIMA, [], .42)
	k.muro_z(X0 + .41, Z1, Z0, y0, SOTTO, null, null, DOPO, ingresso_dopo, .42)


func _campata(faccia: String, i: int, piano: int, ep: int) -> String:
	var stato := "Intact" if ep == PRIMA else "Damaged"
	if ep == DOPO and [faccia, i, piano] in CROLLATI:
		stato = "Collapsed"
	if piano == 0:
		if faccia == "O" and i == 2:
			return "Tower_Entry4m_" + ("Intact" if ep == PRIMA else "Collapsed")
		if faccia == "S" and i == 0:
			return "Tower_ExposedFloor4m_" + ("Intact" if ep == PRIMA else "Damaged")
		if faccia in ["O", "N"] or (faccia == "S" and i == 2):
			return "Tower_Storefront4m_" + stato
	return "Tower_GlassMid4m_" + stato


func _piano(piano: int) -> void:
	var y := piano * H
	for ep in [PRIMA, DOPO]:
		var fori := [VANO] if piano > 0 else []
		if ep == DOPO and piano == 1:
			fori.append(FORO_RADIO)
		if ep == DOPO and piano == 2:
			fori.append(FORO_SALA)
		var pav = _per(ep, m.linoleum_p, m.linoleum_d)
		if piano == 0:
			pav = _per(ep, m.marmo_p, m.marmo_d)
		elif piano == 2:
			pav = _per(ep, m.moquette_p, m.linoleum_d)
		var sof = _per(ep, m.soffitto_p, m.soffitto_d) if piano > 0 else m.cemento_d
		k.solaio(X0 + .2, XI1, ZI0, ZI1, y + .012, pav, sof, ep, fori, .26)
		var muro = _per(ep, m.muro_p, m.muro_d)
		# Vano scala e muro di spina.
		k.muro_x(ZC, XS, XI1, y, H, muro, muro, ep)
		# Muro degli uffici sul retro.
		var ap := []
		match piano:
			0:
				ap = [[8.6, 9.7, 0.0, 2.2], [15.0, 16.1, 0.0, 2.2]]
			1:
				ap = [[9.7, 10.8, 0.0, 2.2], [12.3, 13.4, 0.0, 2.2]]
				if ep == DOPO:
					ap.append([16.1, 17.5, 0.0, 2.3])
		if piano < 2:
			k.muro_x(Z2, XI0, XI1, y, SOTTO, muro, muro, ep, ap)
			k.muro_z(XG, Z2, ZI1, y, SOTTO, muro, muro, ep)
			for tratto in ap:
				k.tra(Vector3(tratto[0] - .07, y, Z2 - .1), Vector3(tratto[0], y + 2.27, Z2 + .1), m.ferro_p if ep == PRIMA else m.ferro_d, ep, false)
				k.tra(Vector3(tratto[1], y, Z2 - .1), Vector3(tratto[1] + .07, y + 2.27, Z2 + .1), m.ferro_p if ep == PRIMA else m.ferro_d, ep, false)
				k.tra(Vector3(tratto[0] - .07, y + 2.2, Z2 - .1), Vector3(tratto[1] + .07, y + 2.27, Z2 + .1), m.ferro_p if ep == PRIMA else m.ferro_d, ep, false)
		if piano == 0:
			k.muro_z(XG, ZC, Z2, y, SOTTO, muro, muro, ep)
		# Fascia scura alla base delle pareti (PRIMA).
		if ep == PRIMA and piano < 2:
			k.tra(Vector3(XI0, y, Z2 + .08), Vector3(XI1, y + .12, Z2 + .1), m.fascia_p, PRIMA, false)
		# Plafoniere al neon.
		var punti := [Vector3(9.5, 0, -31.5), Vector3(15.5, 0, -32.9), Vector3(9.4, 0, -36.8), Vector3(14.7, 0, -36.8)]
		for p: Vector3 in punti:
			if piano == 2 or (piano == 0 and p.z > -33.0):
				continue
			k.scatola(p + Vector3(0, y + SOTTO - .03, 0), Vector3(1.2, .05, .3), m.neon if ep == PRIMA else m.neon_spento, ep, false)
			if ep == PRIMA:
				k.luce(p + Vector3(0, y + SOTTO - .3, 0), Color("#e8eef8"), 1.2, 6.5, PRIMA)
	if piano == 2:
		k.ringhiera(Vector3(XS, y, ZI0 - .05), Vector3(XS, y, -29.88), PRIMA, m.ferro_p)
		k.ringhiera(Vector3(XS, y, ZI0 - .05), Vector3(XS, y, -31.3), DOPO, m.ferro_d, false)


func _per(ep: int, prima, dopo):
	return prima if ep == PRIMA else dopo


func _scale() -> void:
	for piano in 2:
		var y := piano * H + .012
		k.gruppo = "B%d" % piano
		k.scala_doppia(y, H, XS, XM, XI1, LA, LB, ZI0, -31.32, LARGO, PRIMA, m.gradino_p, m.soffitto_p)
		k.lampadario(Vector3(17.2, y + 1.75 + 2.5, -30.0), PRIMA, Color("#eef2f8"), .9, 5.0)
		if piano > 0:
			k.scala(Vector3(XS + .9, y - .55, LB), Vector3(XS, y, LB), LARGO, DOPO, m.cemento_d, m.soffitto_d, false)
			k.ringhiera(Vector3(XS, y, ZI0 - .05), Vector3(XS, y, -31.3), DOPO, m.ferro_d, false)
		var giro := Basis(Vector3.UP, piano * .9 + .3) * Basis(Vector3(1, 0, 0), .4)
		k.pezzo(Transform3D(giro, Vector3(15.7, y + 1.0, -30.0)), Vector3(2.4, .22, 1.9), m.macerie, DOPO)
	k.gruppo = "B0"
	for ep in [PRIMA, DOPO]:
		k.tra(Vector3(XS, 0, -29.88), Vector3(XM, CIMA, -30.06), _per(ep, m.muro_p, m.muro_d), ep, false)
	k.tra(Vector3(XS, 0, -29.88), Vector3(XM, CIMA, -30.06), null, COMUNE)
	k.muro_z(XS, -30.06, -31.32, 0.0, 2.9, m.muro_p, null, PRIMA)
	k.muro_z(XS, -30.06, -31.32, 0.0, 2.9, m.muro_d, null, DOPO)
	# DOPO: vano scala ingombro di macerie, niente cambi d'epoca sulle rampe.
	k.tra(Vector3(XS + .02, 0, ZI0), Vector3(XI1, CIMA - .1, -31.32), null, DOPO)
	for i in 4:
		k.s7("broken_concrete_cluster", Vector3(14.0 + i * 1.0, 0, -29.0 - (i % 2) * 1.3), i * 53.0, DOPO, 2.2)
	k.og("Vegetation_HangingVines_Mature", Vector3(15.5, 6.0, -30.0), 90.0, DOPO, Vector3(1, 1.2, 1))


# --- Piano terra ------------------------------------------------------------------------

func _atrio() -> void:
	var y := .012
	# Soglia sul marciapiede.
	k.tra(Vector3(5.85, -.3, -29.1), Vector3(6.95, y, -30.9), m.cemento_p, PRIMA)
	k.tra(Vector3(6.6, -.3, -29.1), Vector3(6.95, y, -30.9), m.cemento_d, DOPO)
	k.raccordo(1.0, -29.4, -30.6)
	k.dettaglio(Vector3(6.9, 1.2, -30.0), Vector3(.4, 2.2, 1.4), PRIMA, "Glass door",
			"Locked. A sign: “Office closed for the exercise. Authorised staff: use the Command entrance.”")
	# Tornelli e vetrata di sicurezza.
	var tornelli: Node3D = k.og("Street_MetroTurnstiles_Overgrown", Vector3(XG, y, -30.0), 90.0, PRIMA, Vector3(1, 1, .85))
	tornelli.name = "Turnstiles"
	k.tra(Vector3(XG - .15, 0, ZI0), Vector3(XG + .15, 1.15, ZC), null, PRIMA)
	k.tra(Vector3(XG - .02, 1.15, ZI0), Vector3(XG + .02, 2.8, ZC), k.vetro(PRIMA), PRIMA)
	k.tra(Vector3(XG - .06, 2.8, ZI0), Vector3(XG + .06, 2.9, ZC), m.ferro_p, PRIMA, false)
	var rotti: Node3D = k.og("Street_MetroTurnstiles_Overgrown", Vector3(XG + .2, y, -30.0), 101.0, DOPO, Vector3(1, 1, .85))
	rotti.rotation.z = deg_to_rad(-9)
	k.tra(Vector3(XG - .15, 0, ZI0), Vector3(XG + .15, 1.15, -29.4), null, DOPO)
	k.tra(Vector3(XG - .15, 0, -30.9), Vector3(XG + .15, 1.15, ZC), null, DOPO)
	k.dettaglio(Vector3(XG - .3, 1.0, -30.0), Vector3(.3, 1.4, 2.6), PRIMA, "Turnstiles",
			"Locked. You need a Ministry pass.")
	# Bancone, insegna, bandiera.
	k.og("Interior_ShopCounter_Damp", Vector3(9.4, y, -33.4), 0.0, PRIMA, Vector3.ONE, true)
	k.og("Interior_SwivelChair_Damp", Vector3(9.4, y, -34.0), 180.0, PRIMA)
	k.og("Interior_CRTMonitor_Damp", Vector3(9.9, y + 1.04, -33.45), 0.0, PRIMA)
	var registro: Node3D = k.ph("binder_notebook", Vector3(8.8, y + 1.04, -33.3), 80.0, PRIMA)
	registro.scale = Vector3.ONE
	k.leggibile(Vector3(8.8, y + 1.2, -33.3), Vector3(.5, .4, .5), PRIMA, "Visitors' log",
			"Last entry, 04:12: “Dr — Sector 7. Purpose: request to postpone the test. Outcome: refused.” The signature is yours.")
	k.scatola(Vector3(9.4, 2.55, Z2 + .1), Vector3(3.6, .62, .04), k.tinta(Color("#1f2a26"), .5), PRIMA, false)
	k.scritta("MINISTRY OF DEFENCE\nLiaison Office · Sector 7", Vector3(9.4, 2.55, Z2 + .125), 0.0, PRIMA, 30,
			Color("#e3d7a8"), .004)
	_bandiera(Vector3(7.8, 0, -33.6), PRIMA, false)
	k.ph("shrub_02", Vector3(7.9, y, -29.3), 0.0, PRIMA, false, .22)
	k.luce(Vector3(9.2, 2.6, -31.0), Color("#ffe2b8"), 1.4, 7.0, PRIMA)
	k.lampadario(Vector3(9.2, 2.85, -30.8), PRIMA, Color("#ffe2b8"), .6, 4.0)
	# DOPO: vetri in terra, acqua, piante dall'ingresso.
	k.og("Interior_ShopCounter_Damp", Vector3(9.5, y, -33.4), 8.0, DOPO, Vector3.ONE, true)
	k.og("Interior_CeilingFallen_Damp", Vector3(8.6, y, -31.0), 40.0, DOPO)
	k.og("Interior_CeilingFallen_Damp", Vector3(12.5, y, -33.0), -20.0, DOPO)
	k.og("Vegetation_SwordFern_Mature", Vector3(7.8, y, -31.2), 0.0, DOPO)
	k.og("Vegetation_MossCushion_Mature", Vector3(10.5, y, -29.2), 0.0, DOPO)
	k.og("Vegetation_HangingVines_Mature", Vector3(7.2, 2.6, -32.6), 90.0, DOPO, Vector3(1, .8, 1))
	k.og("Vegetation_DriftLeaves_Mature", Vector3(8.4, y + .01, -29.8), 0.0, DOPO)
	_bandiera(Vector3(7.8, 0, -33.6), DOPO, false)
	for i in 8:
		k.pezzo(Transform3D(Basis(Vector3.UP, randf() * 3.0), Vector3(7.2 + randf() * 1.8, y + .01, -29.0 - randf() * 2.2)),
				Vector3(.3 + randf() * .3, .01, .2 + randf() * .2), k.vetro(DOPO), DOPO)
	k.cerchio(Vector3(12.45, y + .02, -30.0))
	k.segno("freccia", Vector3(12.6, 1.5, ZC + .09), Vector3(0, 0, 1), .55, DOPO, 90.0)
	k.scritta("GO UP IN THE BEFORE", Vector3(12.6, 2.05, ZC + .1), 0.0, DOPO, 34, Color("#ec6034"), .005, false)
	k.luce(Vector3(9.5, 2.2, -31.0), Color("#a9c8b2"), .7, 8.0, DOPO)
	# Corridoio verso l'archivio: nel DOPO il soffitto è crollato.
	k.tra(Vector3(14.1, 0, ZC - .08), Vector3(XI1, 1.7, Z2 + .08), null, DOPO)
	for i in 6:
		var c := Vector3(14.5 + i * .6, .3 + (i % 3) * .35, -32.2 - (i % 2) * .9)
		k.pezzo(Transform3D(Basis(Vector3(randf(), 1, randf()).normalized(), randf() * 2.0), c), Vector3(1.4, .25, 1.1), m.macerie, DOPO)
	k.og("Interior_CeilingFallen_Damp", Vector3(15.4, 1.6, -32.8), 10.0, DOPO)
	k.dettaglio(Vector3(14.0, 1.0, -32.8), Vector3(.4, 1.8, 2.6), DOPO, "Rubble", "The ceiling has come down. The archive door is on the other side.")
	# PRIMA: porta dell'archivio chiusa a chiave.
	var porta := k.anta(Vector3(15.0, y, Z2), Vector3(1, 0, 0), 1.1, PRIMA, m.verde_porta, 2.18, 95.0)
	k.cartello("ARCHIVE\nrestricted", Vector3(15.55, 2.45, Z2 + .1), 0.0, PRIMA, .5, .26, Color("#e9e4d6"), Color("#1d1d1b"), 22)
	var area_ref := []
	area_ref.append(k.usabile(Vector3(15.55, 1.1, Z2), Vector3(1.1, 2.0, .3), PRIMA,
			func(): return "" if porta.aperta else "[E] Archive",
			func():
				if chiave_archivio or k.liv.giocatore.global_position.z < Z2:
					k.apri(porta)
					area_ref[0].collision_layer = 0
					k.messaggio("The archive door opens.")
				else:
					k.messaggio("Locked. “Key in the radio room.”")))
	k.luce(Vector3(16.0, 2.6, -32.8), Color("#e8eef8"), .9, 5.0, PRIMA)


func _bandiera(base: Vector3, ep: int, esterna: bool) -> void:
	var asta := Basis(Vector3(0, 0, 1), deg_to_rad(38.0)) if esterna else Basis()
	var lung := 2.4
	k.pezzo(Transform3D(asta, base + asta * Vector3(0, lung * .5, 0)), Vector3(.035, lung, .035), m.ferro_p if ep == PRIMA else m.ferro_d, ep)
	var cima := base + asta * Vector3(0, lung - .08, 0)
	var colori := [Color("#2a8c4a"), Color("#f2efe6"), Color("#cf3a35")] if ep == PRIMA else [Color("#55604f"), Color("#7c7b6c"), Color("#6b5146")]
	for i in 3:
		var alto := .78 if ep == PRIMA else .5 - i * .08
		var c := cima + Vector3(0, -alto * .5, 0) + Vector3(0, 0, -(.2 + i * .4)) * (1.0 if ep == PRIMA else .9)
		k.scatola(c, Vector3(.012, alto, .4), k.tinta(colori[i], .95), ep, false)


func _guardia() -> void:
	var y := .012
	k.apri(k.anta(Vector3(8.6, y, Z2), Vector3(1, 0, 0), 1.1, PRIMA, m.verde_porta, 2.18, 100.0), true)
	k.og("Interior_DeskStraight_Damp", Vector3(9.0, y, -38.9), 180.0, PRIMA, Vector3.ONE, true)
	k.og("Interior_CRTMonitor_Damp", Vector3(8.6, y + .76, -39.0), 180.0, PRIMA)
	k.og("Interior_CRTMonitor_Damp", Vector3(9.4, y + .76, -39.0), 165.0, PRIMA)
	k.og("Interior_SwivelChair_Damp", Vector3(9.0, y, -38.2), 10.0, PRIMA)
	for i in 3:
		k.s7("vented_locker", Vector3(11.0, y, -35.0 - i * .45), -90.0, PRIMA)
	k.s7("enamel_mess_mug", Vector3(9.8, y + .76, -38.9), 0.0, PRIMA)
	k.orologio(Vector3(7.9, 2.3, Z2 - .09), 180.0, PRIMA)
	k.luce(Vector3(9.0, 1.6, -38.0), Color("#cfe6ff"), .8, 4.0, PRIMA)
	k.dettaglio(Vector3(9.0, 1.1, -39.0), Vector3(1.4, .5, .5), PRIMA, "Monitor",
			"The checkpoint cameras: the barrier, two floodlights, a jeep. Nobody in the street.")
	k.og("Interior_DeskBroken_Damp", Vector3(9.1, y, -38.8), 170.0, DOPO, Vector3.ONE, true)
	var arm: Node3D = k.s7("vented_locker", Vector3(10.6, y + .25, -36.0), -60.0, DOPO)
	arm.rotation.x = deg_to_rad(-80)
	k.og("Vegetation_SwordFern_Mature", Vector3(8.0, y, -38.6), 0.0, DOPO)
	k.og("Vegetation_HangingVines_Mature", Vector3(7.4, 2.6, -37.6), 90.0, DOPO, Vector3(1, .8, 1))


func _archivio() -> void:
	var y := .012
	# PRIMA: schedari lungo le pareti, il fascicolo del Pendolo sul tavolo.
	for i in 6:
		k.og("Interior_ArchiveCabinet_Damp", Vector3(11.85, y, -34.85 - i * .72), 90.0, PRIMA, Vector3.ONE, true)
	for i in 4:
		k.og("Interior_ArchiveCabinet_Damp", Vector3(17.62, y, -34.95 - i * .72), -90.0, PRIMA, Vector3.ONE, true)
	k.s7("drawing_cabinet", Vector3(13.6, y, -34.75), 180.0, PRIMA)
	k.og("Interior_DeskStraight_Damp", Vector3(14.6, y, -37.0), 90.0, PRIMA, Vector3.ONE, true)
	k.ph("binder_notebook", Vector3(14.6, y + .76, -36.8), 20.0, PRIMA)
	k.leggibile(Vector3(14.6, y + .95, -36.8), Vector3(.6, .4, .6), PRIMA, "PENDULUM file",
			"“Sector 7 experimental device. Full-power trial: 06:00. Risk estimated by the chief scientist: 'local splitting of time'. Command authorises. District to be evacuated by 05:30.”")
	k.cartello("EMERGENCY EXIT", Vector3(16.7, 2.45, ZI1 + .06), 0.0, PRIMA, .7, .2, Color("#2f8a52"), Color("#f4f4f0"), 22)
	k.luce(Vector3(16.7, 2.3, -38.9), Color("#7dffa8"), .4, 2.5, PRIMA)
	# Porta di sicurezza: maniglione antipanico, si apre solo da dentro.
	uscita = k.anta(Vector3(17.25, y, -39.6), Vector3(-1, 0, 0), 1.1, PRIMA, m.verde_porta, 2.18, -95.0)
	var maniglione := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(.8, .05, .06)
	maniglione.mesh = box
	maniglione.material_override = m.ferro_p
	maniglione.position = Vector3(.55, 1.0, -.08)
	maniglione.layers = k.bit(PRIMA)
	(uscita.perno as Node3D).add_child(maniglione)
	var area_ref := []
	area_ref.append(k.usabile(Vector3(16.7, 1.1, -39.6), Vector3(1.1, 2.0, .5), PRIMA,
			func():
				if uscita.aperta:
					return ""
				return "[E] Push bar" if k.liv.giocatore.global_position.z > -39.6 else "[E] Emergency door",
			func():
				if k.liv.giocatore.global_position.z > -39.6:
					k.apri(uscita)
					area_ref[0].collision_layer = 0
					k.messaggio("The door swings open onto the alley.")
				else:
					k.messaggio("No handle on this side. It only opens from the inside.")))
	# Telaio della porta e muro della campata.
	for ep in [PRIMA, DOPO]:
		var muro = _per(ep, m.cemento_p, m.cemento_d)
		k.muro_x(-39.62, 14.7, X1, 0.0, SOTTO, muro, muro, ep, [[16.15, 17.25, 0.0, 2.2]], .3, false)
	k.anta(Vector3(17.25, y, -39.6), Vector3(-1, 0, 0), 1.1, DOPO, m.ruggine, 2.18)
	k.dettaglio(Vector3(16.7, 1.1, -39.4), Vector3(1.1, 2.0, .4), DOPO, "Emergency door", "Rust everywhere. The push bar won't move a millimetre.")
	# DOPO: la sala radio è caduta qui dentro.
	for i in 4:
		k.og("Interior_ArchiveCabinet_Damp", Vector3(11.85, y, -34.85 - i * .72), 90.0 + i * 6.0, DOPO, Vector3.ONE, true)
	var caduto: Node3D = k.og("Interior_ArchiveCabinet_Damp", Vector3(12.4, y + .35, -38.4), 20.0, DOPO)
	caduto.rotation.x = deg_to_rad(-88)
	for i in 10:
		var c := Vector3(FORO_RADIO.position.x + randf() * FORO_RADIO.size.x, y + .06, FORO_RADIO.position.y + randf() * FORO_RADIO.size.y)
		k.pezzo(Transform3D(Basis(Vector3(randf() - .5, 1, randf() - .5).normalized(), randf() * 3.0), c),
				Vector3(.5 + randf() * .7, .14, .4 + randf() * .6), m.macerie, DOPO)
	var banco: Node3D = k.og("Interior_DeskBroken_Damp", Vector3(16.6, y + .2, -36.2), 70.0, DOPO)
	banco.rotation.z = deg_to_rad(14)
	k.s7("signal_monitor", Vector3(15.9, y, -37.4), 130.0, DOPO)
	k.s7("field_radio", Vector3(17.0, y, -35.4), 60.0, DOPO)
	k.cerchio(Vector3(13.3, y + .02, -37.1))
	k.segno("freccia", Vector3(13.3, 1.4, ZI1 + .4), Vector3(0, 0, 1), .5, DOPO, 0.0)
	k.og("Vegetation_HangingVines_Mature", Vector3(16.2, 3.2, -36.8), 0.0, DOPO, Vector3(1.3, 1.0, 1))
	k.faretto(Vector3(16.2, 6.4, -36.8), Vector3(0, -1, 0), Color("#d6ecd2"), 1.6, 8.0, 40.0, DOPO)


func _vicolo() -> void:
	# Vicolo tra l'ufficio e il palazzo accanto (z -40..-42), uscita sulla strada oltre il posto di blocco.
	k.tra(Vector3(6.6, -.3, -39.8), Vector3(X1, .012, -41.95), m.asfalto_p, PRIMA)
	k.tra(Vector3(6.6, -.3, -39.8), Vector3(X1, .012, -41.95), m.asfalto_d, DOPO)
	k.tra(Vector3(5.85, -.3, -40.6), Vector3(6.6, .012, -41.95), m.cemento_p, PRIMA)
	k.tra(Vector3(5.85, -.3, -40.6), Vector3(6.6, .012, -41.95), m.cemento_d, DOPO)
	k.muro_x(-42.1, 6.4, X1 + .3, 0.0, 8.0, null, null, COMUNE, [], .3)
	k.muro_z(X1 + .1, -39.6, -42.2, 0.0, 8.0, m.cemento_p, null, PRIMA, [], .3)
	k.muro_z(X1 + .1, -39.6, -42.2, 0.0, 8.0, m.cemento_d, null, DOPO, [], .3)
	k.og("Street_DumpsterOpen_Overgrown", Vector3(17.4, 0, -41.1), 90.0, PRIMA, Vector3.ONE, true)
	k.og("Street_DumpsterOpen_Overgrown", Vector3(17.3, 0, -41.0), 76.0, DOPO, Vector3.ONE, true)
	k.ph("trashbag", Vector3(15.8, 0, -41.6), 30.0, PRIMA)
	k.ph("cardboard_box_01", Vector3(14.9, 0, -41.6), 10.0, PRIMA)
	k.ph("industrial_wall_lamp", Vector3(16.7, 2.7, -40.02), 180.0, PRIMA)
	k.luce(Vector3(16.7, 2.4, -40.6), Color("#ffd29a"), 1.2, 5.0, PRIMA)
	k.og("Vegetation_SwordFern_Mature", Vector3(12.0, 0, -41.4), 0.0, DOPO)
	k.og("Vegetation_MossCushion_Mature", Vector3(9.0, 0, -41.5), 30.0, DOPO)
	k.og("Vegetation_HangingVines_Mature", Vector3(13.6, 3.0, -40.1), 180.0, DOPO, Vector3(1.2, 1.1, 1))
	k.segno("freccia", Vector3(15.4, 1.4, -40.02), Vector3(0, 0, -1), .55, DOPO, 180.0)
	k.scritta("OPENS FROM INSIDE, IN THE BEFORE", Vector3(15.0, 2.0, -40.03), 180.0, DOPO, 30, Color("#ec6034"), .005, false)


func _esterno() -> void:
	# Insegna e bandiera sulla strada: si riconosce l'edificio da lontano.
	k.scatola(Vector3(X0 - .05, 3.0, -30.0), Vector3(.04, .5, 3.2), k.tinta(Color("#1f2a26"), .5), PRIMA, false)
	k.scritta("MINISTRY OF DEFENCE · SECTOR 7", Vector3(X0 - .08, 3.0, -30.0), -90.0, PRIMA, 34, Color("#e3d7a8"), .005)
	k.scatola(Vector3(X0 - .05, 3.0, -30.0), Vector3(.04, .5, 3.2), k.tinta(Color("#2b302b"), .9), DOPO, false)
	k.scritta("MIN STRY OF DEF  CE", Vector3(X0 - .08, 3.0, -30.0), -90.0, DOPO, 34, Color("#6f6c58"), .005)
	_bandiera(Vector3(X0 - .1, 4.4, -32.2), PRIMA, true)
	_bandiera(Vector3(X0 - .1, 4.4, -32.2), DOPO, true)


# --- Primo piano -------------------------------------------------------------------------

func _uffici() -> void:
	var y := H + .012
	# Open space: quattro scrivanie con i terminali accesi.
	var posti := [Vector3(8.6, 0, -29.6), Vector3(10.9, 0, -29.6), Vector3(8.6, 0, -32.4), Vector3(10.9, 0, -32.4)]
	for i in posti.size():
		var p: Vector3 = posti[i] + Vector3(0, y, 0)
		k.og("Interior_DeskStraight_Damp", p, 180.0, PRIMA, Vector3(.9, 1, 1), true)
		k.og("Interior_CRTMonitor_Damp", p + Vector3(.25, .76, -.05), 180.0 + i * 5, PRIMA)
		k.modulo("Interior_Keyboard_Damp", p + Vector3(.2, .76, .25), 180.0, PRIMA)
		k.og("Interior_SwivelChair_Damp", p + Vector3(.1, 0, .75), 15.0 * i, PRIMA)
		k.scatola(p + Vector3(.25, .98, .17), Vector3(.3, .22, .01), k.luminoso(Color("#7cffb0"), 1.2), PRIMA, false)
		var rotta: Node3D = k.og("Interior_DeskBroken_Damp", p + Vector3(0, 0, .1 * i), 180.0 + i * 9.0, DOPO, Vector3(.9, 1, 1), true)
		rotta.name = "Scrivania%d" % i
	k.og("Interior_OfficeShelf_Damp", Vector3(7.75, y, -33.3), 90.0, PRIMA, Vector3.ONE, true)
	k.modulo("Interior_Printer_Damp", Vector3(7.75, y + .83, -31.0), 90.0, PRIMA)
	k.modulo("Interior_FileDrawers_Damp", Vector3(7.75, y, -31.0), 90.0, PRIMA, Vector3.ONE, true)
	k.leggibile(Vector3(10.9, y + 1.0, -32.6), Vector3(.6, .5, .6), PRIMA, "Telex from Command",
			"“TOP PRIORITY. The Pendulum test goes ahead as scheduled. Every request for postponement is refused. Line closed at 05:30. End.”")
	k.orologio(Vector3(12.0, y + 2.4, ZC - .09), 180.0, PRIMA)
	# Ufficio d'angolo con la finestra sul posto di blocco.
	k.apri(k.anta(Vector3(9.7, y, Z2), Vector3(1, 0, 0), 1.1, PRIMA, m.legno_p, 2.18, 100.0), true)
	k.modulo("Interior_DeskCorner_Damp", Vector3(9.6, y, -37.8), 180.0, PRIMA, Vector3.ONE, true)
	k.og("Interior_SwivelChair_Damp", Vector3(10.0, y, -38.6), 200.0, PRIMA)
	k.modulo("Interior_GuestChair_Damp", Vector3(10.7, y, -36.1), 30.0, PRIMA)
	k.ph("binder_notebook", Vector3(9.3, y + .76, -38.0), 40.0, PRIMA)
	k.leggibile(Vector3(9.3, y + .95, -38.0), Vector3(.6, .4, .6), PRIMA, "Duty order",
			"“05:30: line closed level with this office. No civilians past the checkpoint. In case of anomaly, staff leave through the alley: archive emergency exit, opens from the inside only.”")
	k.dettaglio(Vector3(7.25, y + 1.5, -38.0), Vector3(.3, 1.6, 2.4), PRIMA, "Window",
			"The checkpoint is right below: the concrete barrier, two floodlights, the jeep. Nobody gets through.")
	k.dettaglio(Vector3(7.25, y + 1.5, -38.0), Vector3(.3, 1.6, 2.4), DOPO, "Window",
			"Below, the checkpoint has fallen apart. The alley next door is full of ferns.")
	k.luce(Vector3(9.6, y + 1.2, -37.8), Color("#ffd8a8"), .8, 4.0, PRIMA)
	k.s7("task_lamp", Vector3(10.1, y + .76, -38.3), 200.0, PRIMA)
	# DOPO: controsoffitto crollato, vetri rotti, il verde che entra.
	k.og("Interior_CeilingFallen_Damp", Vector3(9.6, y, -31.0), 20.0, DOPO)
	k.og("Interior_CeilingFallen_Damp", Vector3(12.8, y, -32.8), -60.0, DOPO)
	k.modulo("Interior_DeskCorner_Damp", Vector3(9.5, y, -37.7), 170.0, DOPO, Vector3.ONE, true)
	k.og("Vegetation_SwordFern_Mature", Vector3(8.0, y, -38.8), 0.0, DOPO)
	k.og("Vegetation_MossCushion_Mature", Vector3(11.0, y, -30.8), 0.0, DOPO)
	k.og("Vegetation_HangingVines_Mature", Vector3(7.4, y + 2.8, -30.0), 90.0, DOPO, Vector3(1, .8, 1))
	k.luce(Vector3(10.0, y + 2.2, -31.5), Color("#a9c8b2"), .6, 8.0, DOPO)


func _radio() -> void:
	var y := H + .012
	# PRIMA: sala radio chiusa a chiave da fuori.
	var porta := k.anta(Vector3(12.3, y, Z2), Vector3(1, 0, 0), 1.1, PRIMA, m.verde_porta, 2.18, -95.0)
	k.cartello("RADIO ROOM\nno entry", Vector3(12.85, y + 2.45, Z2 + .1), 0.0, PRIMA, .5, .26, Color("#e9e4d6"), Color("#a3221e"), 20)
	var area_ref := []
	area_ref.append(k.usabile(Vector3(12.85, y + 1.1, Z2), Vector3(1.1, 2.0, .3), PRIMA,
			func():
				if porta.aperta:
					return ""
				return "[E] Open the door" if k.liv.giocatore.global_position.z < Z2 else "[E] Radio room",
			func():
				if k.liv.giocatore.global_position.z < Z2:
					k.apri(porta)
					area_ref[0].collision_layer = 0
					k.messaggio("It opens from the inside.")
				else:
					k.messaggio("Locked. Inside, a radio crackles.")))
	for i in 2:
		k.og("Interior_DeskStraight_Damp", Vector3(17.55, y, -35.6 - i * 1.55), -90.0, PRIMA, Vector3.ONE, true)
	k.s7("signal_monitor", Vector3(17.7, y + .76, -35.3), -90.0, PRIMA)
	k.s7("signal_patch_panel", Vector3(17.75, y + .76, -36.0), -90.0, PRIMA)
	k.s7("field_radio", Vector3(17.7, y + .76, -36.9), -90.0, PRIMA)
	k.s7("dispatch_microphone", Vector3(17.4, y + .76, -37.4), -70.0, PRIMA)
	k.s7("reel_recorder", Vector3(17.6, y + .76, -38.0), -90.0, PRIMA)
	k.s7("operator_stool", Vector3(16.7, y, -36.6), 0.0, PRIMA)
	k.s7("incident_route_board", Vector3(14.0, y + 1.6, Z2 - .1), 180.0, PRIMA)
	k.orologio(Vector3(15.4, y + 2.4, Z2 - .09), 180.0, PRIMA)
	k.luce(Vector3(17.5, y + 1.0, -35.6), Color("#7cffb0"), .4, 2.0, PRIMA)
	k.dettaglio(Vector3(17.6, y + 1.0, -36.6), Vector3(.6, .6, 1.6), PRIMA, "Radio",
			"“Pendulum, this is Command. Line closed. Start at six, repeat: at six. Sector 7, confirm.” Then only static.")
	# Archive key.
	k.scatola(Vector3(11.9, y + 1.45, Z2 - .1), Vector3(.22, .3, .02), m.legno_p, PRIMA, false)
	var chiave: Node3D = k.s7("service_keys", Vector3(11.9, y + 1.36, Z2 - .13), 0.0, PRIMA, 1.6)
	chiave.rotation = Vector3(deg_to_rad(-90), 0, 0)
	k.usabile(Vector3(11.9, y + 1.4, Z2 - .2), Vector3(.5, .5, .3), PRIMA,
			func(): return "" if chiave_archivio else "[E] Take the archive key",
			func():
				chiave_archivio = true
				chiave.hide()
				ed.aggiungi_oggetto("Archive key")
				k.messaggio("Tag: “ARCHIVE — ground floor”."))
	# DOPO: metà della sala è caduta nell'archivio. Si cade dalla breccia o dal bordo.
	k.og("Interior_DeskBroken_Damp", Vector3(12.3, y, -38.6), 20.0, DOPO, Vector3.ONE, true)
	var sgabello: Node3D = k.s7("operator_stool", Vector3(13.0, y + .2, -35.4), 0.0, DOPO)
	sgabello.rotation.x = deg_to_rad(80)
	k.cerchio(Vector3(12.9, y + .02, -36.6))
	k.nota(Vector3(13.8, y, -38.8), DOPO, "reel_recorder", "Recording, attempt 3",
			"“The radio room. In the Before the door is locked, but it opens from the inside. The archive key hangs next to it. Or forget all that: jump down the hole, the archive is right underneath.”", 20.0)
	for r in 7:
		k.pezzo(Transform3D(Basis(Vector3(0, 0, 1), .8), Vector3(FORO_RADIO.position.x - .1, y - .3, FORO_RADIO.position.y + .3 + r * .6)),
				Vector3(.02, .6, .02), k.tinta(Color("#5a3a22"), .8, .5), DOPO)
	k.og("Vegetation_MossCushion_Mature", Vector3(11.9, y, -35.0), 0.0, DOPO)
	k.segno("freccia", Vector3(16.8, y + 1.0, Z2 + .09), Vector3(0, 0, 1), .5, DOPO, -90.0)
	k.scritta("ARCHIVE BELOW", Vector3(16.8, y + 1.5, Z2 + .1), 0.0, DOPO, 30, Color("#ec6034"), .005, false)


# --- Secondo piano -----------------------------------------------------------------------

func _riunioni() -> void:
	var y := 2 * H + .012
	for i in 3:
		k.og("Interior_DeskStraight_Damp", Vector3(9.0 + i * 1.52, y, -35.6), 0.0, PRIMA, Vector3.ONE, true)
		k.og("Interior_DeskStraight_Damp", Vector3(9.0 + i * 1.52, y, -36.33), 180.0, PRIMA, Vector3.ONE, true)
		for lato in [-1, 1]:
			k.modulo("Interior_GuestChair_Damp", Vector3(9.0 + i * 1.52, y, -35.97 + lato * 1.0), 0.0 if lato == 1 else 180.0, PRIMA)
		k.s7("enamel_mess_mug", Vector3(8.8 + i * 1.52, y + .76, -35.7), 0.0, PRIMA)
	k.s7("shelter_flask", Vector3(10.5, y + .76, -36.0), 0.0, PRIMA)
	var lavagna: Node3D = k.ph("standing_chalkboard_01", Vector3(15.2, y, -36.0), -90.0, PRIMA, true, 1.25)
	lavagna.name = "Blackboard"
	k.scritta("PENDULUM\n05:30 line closed\n05:58 final checks\n06:00 full power\nrisk: ??", Vector3(14.82, y + 1.35, -36.0), -90.0, PRIMA,
			30, Color("#eeeee6"), .004, false)
	k.leggibile(Vector3(14.9, y + 1.2, -36.0), Vector3(.4, 1.0, 1.2), PRIMA, "Blackboard",
			"PENDULUM. 05:30 line closed. 05:58 final checks. 06:00 full power. Underneath, badly rubbed out: “risk: ??”.")
	k.s7("incident_route_board", Vector3(10.0, y + 1.6, ZC - .1), 180.0, PRIMA, 1.4)
	k.ph("binder_notebook", Vector3(10.2, y + .76, -36.3), 0.0, PRIMA)
	k.leggibile(Vector3(10.2, y + .95, -36.3), Vector3(.6, .4, .6), PRIMA, "Meeting minutes",
			"“04:30. The chief scientist of Sector 7 asks to postpone: pushed past the limit, the Pendulum could leave the district caught halfway between two times. Command refuses. Proceed at 06:00.”")
	_bandiera(Vector3(17.5, y, -38.8), PRIMA, false)
	for p in [Vector3(10.5, 0, -35.9), Vector3(15.5, 0, -36.5), Vector3(10.0, 0, -30.0)]:
		k.scatola(p + Vector3(0, y + SOTTO - .03, 0), Vector3(1.2, .05, .3), m.neon, PRIMA, false)
		k.luce(p + Vector3(0, y + SOTTO - .3, 0), Color("#fff0dc"), 1.2, 7.0, PRIMA)
		k.scatola(p + Vector3(0, y + SOTTO - .03, 0), Vector3(1.2, .05, .3), m.neon_spento, DOPO, false)
	# DOPO: un buco nel pavimento sull'open space, il campo del tentativo 5 vicino alle finestre.
	for i in 2:
		var t: Node3D = k.og("Interior_DeskBroken_Damp", Vector3(12.0 + i * 1.6, y, -36.0 - i * .4), 12.0 * i, DOPO, Vector3.ONE, true)
		t.name = "Tavolo%d" % i
	k.og("Interior_CeilingFallen_Damp", Vector3(13.2, y, -33.0), 30.0, DOPO)
	k.s7("strapped_bedroll", Vector3(16.6, y, -38.6), 0.0, DOPO)
	k.s7("emergency_lantern", Vector3(15.6, y, -38.9), 0.0, DOPO)
	k.luce(Vector3(15.6, y + .5, -38.9), Color("#ffb46a"), 1.1, 5.0, DOPO)
	k.s7("opened_ration_tin", Vector3(15.9, y, -38.3), 0.0, DOPO)
	k.nota(Vector3(17.2, y, -37.6), DOPO, "reel_recorder", "Recording, attempt 5",
			"“You can get past the checkpoint this way too. In through the After, up through the Before, down into the archive. The alley exit comes out beyond the barrier. It isn't quicker. But this place explains why we're still here: read the minutes, in the Before.”", -90.0)
	k.segno("tacche", Vector3(17.95, y + 1.4, -36.5), Vector3(-1, 0, 0), .55, DOPO)
	k.og("Vegetation_SwordFern_Mature", Vector3(8.0, y, -38.9), 0.0, DOPO)
	k.og("Vegetation_RainTree_Mature", Vector3(8.1, y, -39.0), 50.0, DOPO, Vector3.ONE * .2)
	k.og("Vegetation_MossCushion_Mature", Vector3(16.0, y, -33.0), 0.0, DOPO)
	k.og("Vegetation_HangingVines_Mature", Vector3(7.4, y + 2.8, -37.0), 90.0, DOPO, Vector3(1, .8, 1))
	ed.stormo(Vector3(5.0, CIMA + 2.0, -37.0), 5.0, 6, Color("#2d302c"), DOPO)

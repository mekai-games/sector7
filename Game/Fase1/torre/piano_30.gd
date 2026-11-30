extends "res://Game/Fase1/torre/piano.gd"
## Piano 30: il piano sventrato, da attraversare senza farsi scoprire.
## Si arriva dalla scala principale (a est). Il corridoio è crollato a metà (x -1,6..8,5): la porta
## tagliafuoco del corridoio di servizio non si raggiunge da lì. Si gira largo attraverso gli
## appartamenti sventrati: la breccia del 30D (soggiorno), il muro sfondato verso la cucina del 30C,
## la camera del 30B, il corridoio ovest, l'ufficio del 30F, la stanzetta dietro il servizio e la breccia
## nel muro del corridoio di servizio. Le creature vagano tra le stanze (sequenze/fuga.gd): si passa
## accovacciati e al buio, dietro mobili e macerie, distraendole con bottiglie e mattoni.
## Oltre la porta tagliafuoco la scala di servizio scende al 29.

## Porta tagliafuoco: cardine a ovest del vano (x -0,6), larga 1,2 m, a z 4.
const PORTA_SERVIZIO_X := -.6
const LARGO_TAGLIAFUOCO := 1.2
## Vano della scala di servizio (pianta) e quota delle rampe.
const VANO_SERVIZIO := Rect2(Vector2(-3.9, 5.15), Vector2(6.1, 4.3))
const BIDONE := ["metal_trash_can", "metal_trash_can_lid", "metal_trash_can_handle_left", "metal_trash_can_handle_right"]
## Brecce nei muri del corridoio (x da, x a): verso il 30D e il 30B a sud, verso il 30F a nord.
const BRECCIA_D := Vector2(9.2, 11.2)
const BRECCIA_B := Vector2(-8.8, -6.4)
const BRECCIA_F := Vector2(-8.8, -6.6)
## Brecce nelle divisorie (z da, z a): D|C a x 4, C|B a x -4, F|stanzetta a x -4 (nord).
const BRECCIA_DC := Vector2(-2.1, -5.9)
const BRECCIA_CB := Vector2(-3.6, -7.3)
const BRECCIA_FT := Vector2(1.75, 3.55)
## Breccia nel muro ovest del corridoio di servizio (z da, z a).
const BRECCIA_SERVIZIO := Vector2(1.7, 3.5)
## Tratto di corridoio crollato (x da, x a).
const CROLLO := Vector2(-1.6, 8.5)


func costruisci() -> void:
	corridoio({"A": .6, "C": .6, "D": 2.4}, {"E": .6, "H": 2.0},
			[[BRECCIA_D.x, BRECCIA_D.y, 0.0, 2.75], [BRECCIA_B.x, BRECCIA_B.y, 0.0, 2.85]],
			[[-.8, .8, 0.0, 2.6], [12.25, 13.35, 0.0, 2.14], [BRECCIA_F.x, BRECCIA_F.y, 0.0, 2.8]], mat.linoleum)
	pareti_divisorie([[4.0, M.SUD], [-4.0, M.SUD], [-4.0, M.NORD]])
	c.gruppo = "30_struttura"
	var fondo := M.CORRIDOIO + PROFONDO
	c.muro_z(4.0, -M.CORRIDOIO, -fondo, y, M.LIBERA, mat.carta, mat.carta, COMUNE, [[BRECCIA_DC.x, BRECCIA_DC.y, 0.0, 2.85]], .2)
	c.muro_z(-4.0, -M.CORRIDOIO, -fondo, y, M.LIBERA, mat.carta, mat.carta, COMUNE, [[BRECCIA_CB.x, BRECCIA_CB.y, 0.0, 2.6]], .2)
	c.muro_z(-4.0, M.CORRIDOIO, fondo, y, M.LIBERA, mat.carta, mat.carta, COMUNE, [[BRECCIA_FT.x, BRECCIA_FT.y, 0.0, 2.5]], .2)
	for l in ["A", "C", "D", "E", "H"]:
		porta_appartamento(l, 2.4 if l == "D" else (2.0 if l == "H" else .6), PORTA.A_CHIAVE,
				{"testo": ["Locked.", "Locked. Something heavy is pushed against it.", "It won't move."][rng.randi() % 3]})
	_servizio()
	_crollo_centro()
	_soggiorno_d()
	_cucina_c()
	_camera_b()
	_ufficio_f()
	_stanzetta()
	_crollo_ovest()
	_dettagli()
	ascensore()


func fori_pavimento() -> Array:
	return [VANO_SERVIZIO, Rect2(Vector2(-20, -1.2), Vector2(4.8, 2.4))]


func stanze() -> Array:
	# Gli appartamenti sventrati no: i dettagli generici finirebbero davanti alle brecce.
	return [AABB(Vector3(-4, 0, M.SERVIZIO_Z), Vector3(8, 0, M.Z1 - M.SERVIZIO_Z))]


func fori_soffitto() -> Array:
	# Il vano della scala principale verso il 31.
	return [Rect2(Vector2(15.5, -5.95), Vector2(4.4, 4.65))]


# --- Brecce ------------------------------------------------------------------------------------

## Bordi di una breccia: blocchi di muro rotto sugli stipiti e sotto l'architrave, ferri che pendono,
## calcinacci a terra dalle due parti. `a`, `b`: gli stipiti a terra; `alto`: bordo di sopra;
## `normale`: verso una delle due facce.
func _breccia(a: Vector3, b: Vector3, alto: float, normale: Vector3, spessore := .18) -> void:
	var lungo := b - a
	var dir := lungo.normalized()
	var base := Basis(Vector3.UP, atan2(-dir.z, dir.x))
	for estremo in [[a, 1.0], [b, -1.0]]:
		var p: Vector3 = estremo[0]
		for k in 4:
			var h := lerpf(.25, alto - .3, (k + rng.randf()) / 4.0)
			var dim := Vector3(rng.randf_range(.14, .32), rng.randf_range(.22, .45), spessore + .05)
			blocco_rotto(Transform3D(base, p + dir * float(estremo[1]) * dim.x * .25 + Vector3(0, h, 0)), dim,
					mat.intonaco_sporco)
	for k in 4:
		var p := a.lerp(b, (k + .5) / 4.0) + Vector3(0, alto - .04, 0)
		blocco_rotto(Transform3D(base, p), Vector3(rng.randf_range(.3, .55), rng.randf_range(.12, .32), spessore + .06),
				mat.intonaco_sporco)
	ferri(a.lerp(b, .5) + Vector3(0, alto, 0), Vector3(0, -1, 0) + normale * .3, 4, .45)
	var mezzo := a.lerp(b, .5)
	macerie(mezzo + normale * .7, lungo.length() * .4, 7, false, .18)
	macerie(mezzo - normale * .6, lungo.length() * .3, 5, false, .12)


## Muretto rimasto in piedi a metà altezza (riparo), col bordo di sopra spezzato.
func _muretto(l: String, w: float, u0: float, u1: float, alto: float) -> void:
	parete_u(l, w, u0, u1, [], mat.carta_scura, mat.carta_scura, alto)
	var n := int((u1 - u0) / .5)
	for k in n:
		var u := lerpf(u0, u1, (k + .5) / n)
		blocco_rotto(Transform3D(Basis(Vector3.UP, rng.randf() * .3), pt(l, u, w, alto - .02)),
				Vector3(rng.randf_range(.3, .5), rng.randf_range(.1, .3), .16), mat.intonaco_sporco)
	macerie(pt(l, (u0 + u1) * .5, w + .5), (u1 - u0) * .3, 6, false, .15)


## Facciata dell'appartamento con le finestre rotte e un muro invisibile dove il vetro manca.
func _facciata_rotta(l: String, moduli: Array) -> void:
	facciata(l, moduli)
	barriera(l, Vector3(0, PROFONDO - .25, 0), Vector3(8, PROFONDO - .1, M.LIBERA))


# --- Il crollo del corridoio -------------------------------------------------------------------

func _crollo_centro() -> void:
	c.gruppo = "30_crollo"
	# Il solaio del 31 ha ceduto sopra il corridoio: macerie fino al soffitto. Una barriera piena
	# (invisibile, la coprono le macerie) ferma passi e sguardi delle creature.
	c.tra(Vector3(CROLLO.x, y, -M.CORRIDOIO), Vector3(CROLLO.y, y + M.LIBERA, M.CORRIDOIO), null, COMUNE, true)
	macerie(Vector3(-.7, y, .1), 1.25, 26, false, 2.2)
	macerie(Vector3(2.3, y, -.2), 1.4, 32, false, 3.3)
	macerie(Vector3(5.1, y, .2), 1.4, 30, false, 3.2)
	macerie(Vector3(7.5, y, -.1), 1.1, 20, false, 2.2)
	# Lastre del solaio venute giù di punta: dal soffitto al cumulo, chiudono la vista di là.
	for lastra in [[7.9, 1.9, 52.0, 2.6], [6.6, 2.5, 30.0, 2.2], [-1.0, 1.7, -48.0, 2.4], [.3, 2.5, -28.0, 2.0]]:
		lastra_rotta(Transform3D(Basis(Vector3.FORWARD, deg_to_rad(lastra[2])), Vector3(lastra[0], y + lastra[1], 0)),
				Vector3(lastra[3], .22, 2.3), mat.cemento_rotto)
	ferri(Vector3(8.3, y + 2.9, 0), Vector3(1, -.6, 0), 7, .8)
	ferri(Vector3(-1.5, y + 2.8, 0), Vector3(-1, -.6, 0), 6, .7)
	pannello_caduto(Vector3(9.4, y, .5), 70, 14)
	pannello_caduto(Vector3(-2.5, y, -.5), -30, 12)
	punti["crollo"] = Vector3(8.6, y + 1.2, 0)


# --- 30D: il soggiorno, da cui si comincia -------------------------------------------------------

func _soggiorno_d() -> void:
	c.gruppo = "30D"
	var l := "D"
	pavimento(l, 0, 0, 8, PROFONDO, mat.parquet)
	_facciata_rotta(l, ["Tower_GlassMid4m_Damaged", "Tower_GlassMid4m_Collapsed"])
	_breccia(Vector3(BRECCIA_D.x, y, -M.CORRIDOIO), Vector3(BRECCIA_D.y, y, -M.CORRIDOIO), 2.75, Vector3(0, 0, -1))
	_breccia(Vector3(4.0, y, BRECCIA_DC.x), Vector3(4.0, y, BRECCIA_DC.y), 2.85, Vector3(1, 0, 0), .2)
	# Il muro della camera è venuto giù a metà: resta un muretto, buono per nascondersi.
	_muretto(l, 5.4, .2, 3.8, 1.15)
	arredo("Interior_SofaTwo_Damp", pt(l, 5.4, 3.6), yaw(l, 180))
	arredo("Interior_DiningTable_Damp", pt(l, 2.4, 2.4), yaw(l, 15))
	var libreria := arredo("Interior_Bookcase_Damp", pt(l, .9, 3.2), yaw(l, 80), false)
	ribalta(libreria, Vector3.RIGHT, 86)
	arredo("Interior_Armchair_Damp", pt(l, 7.2, 5.0), yaw(l, -130))
	arredo("Interior_BedDouble_Damp", pt(l, 5.6, 7.0), yaw(l, 0))
	macerie(pt(l, 1.8, 7.4), .9, 14, true, .8)
	# Una lampada a batteria ancora accesa sul tavolino: l'unica luce calda del piano.
	blocco(l, Vector3(7.3, 2.7, 0), Vector3(7.9, 3.3, .5), mat.legno)
	lampada(pt(l, 7.6, 3.0, .5), 1.0, 5.0)
	luce_finestra(pt(l, 5.0, 8.1, 2.4), .4, 6.0)
	# Per cominciare: una bottiglia e un mattone a portata di mano.
	liv.lanciabili.metti("bottiglia", pt(l, 7.6, 1.6), radice, .4)
	liv.lanciabili.metti("mattone", pt(l, 4.4, 1.1), radice, 1.1)
	punti["innesco_furtivo"] = pt(l, 6.2, 1.5, 1.2)
	punti["dentro_d"] = pt(l, 6.0, 1.6)


# --- 30C: la cucina, col soffitto caduto ------------------------------------------------------------

func _cucina_c() -> void:
	c.gruppo = "30C"
	var l := "C"
	pavimento(l, 0, 0, 8, PROFONDO, mat.piastrelle)
	_facciata_rotta(l, ["Tower_GlassMid4m_Collapsed", "Tower_GlassMid4m_Damaged"])
	_breccia(Vector3(-4.0, y, BRECCIA_CB.x), Vector3(-4.0, y, BRECCIA_CB.y), 2.6, Vector3(1, 0, 0), .2)
	arredo("Interior_Refrigerator_Damp", pt(l, 7.2, 8.1), yaw(l, 180))
	arredo("Interior_KitchenSink_Damp", pt(l, 6.1, 8.1), yaw(l, 180))
	arredo("Interior_KitchenRange_Damp", pt(l, 5.1, 8.1), yaw(l, 180))
	arredo("Interior_DiningTable_Damp", pt(l, 5.8, 4.4), yaw(l, 5))
	var sedia := arredo("Interior_DiningChair_Damp", pt(l, 4.9, 3.4), yaw(l, 30), false)
	ribalta(sedia, Vector3.RIGHT, 80)
	arredo("Interior_DiningChair_Damp", pt(l, 6.7, 5.3), yaw(l, 200), false)
	# A metà stanza il soffitto è venuto giù: un cumulo pieno, il riparo migliore della cucina.
	macerie(pt(l, 2.7, 4.2), 1.2, 22, true, 1.25)
	arredo("Interior_CeilingFallen_Damp", pt(l, 2.0, 2.2), yaw(l, 25), false)
	emergenza(pt(l, 7.88, 1.0, 2.2), Vector3(-1, 0, 0), .4)
	luce_finestra(pt(l, 2.0, 8.1, 2.4), .35, 6.0)
	# Le due creature che si vedono subito: vanno avanti e indietro tra la cucina e la camera del 30B.
	punti["giro_capo"] = [pt(l, 6.6, 6.6), pt(l, 1.0, 6.8), pt("B", 6.2, 4.8), pt(l, .9, 2.0)]
	punti["giro_secondo"] = [pt(l, 4.6, 1.6), pt(l, 7.0, 6.2), pt(l, 3.6, 7.3), pt("B", 7.0, 2.6)]


# --- 30B: la camera, con una creatura che dorme -----------------------------------------------------

func _camera_b() -> void:
	c.gruppo = "30B"
	var l := "B"
	pavimento(l, 0, 0, 8, PROFONDO, mat.parquet)
	_facciata_rotta(l, ["Tower_GlassMid4m_Damaged", "Tower_GlassMid4m_Damaged"])
	_breccia(Vector3(BRECCIA_B.x, y, -M.CORRIDOIO), Vector3(BRECCIA_B.y, y, -M.CORRIDOIO), 2.85, Vector3(0, 0, -1))
	arredo("Interior_BedDouble_Damp", pt(l, 1.6, 6.6), yaw(l, 90))
	var armadio := arredo("Interior_Wardrobe_Damp", pt(l, 6.6, 7.6), yaw(l, -90), false)
	ribalta(armadio, Vector3.BACK, 84)
	arredo("Interior_Armchair_Damp", pt(l, .8, 2.8), yaw(l, 60))
	arredo("Interior_StoreCabinet_Damp", pt(l, 7.45, 1.2), yaw(l, -90))
	_muretto(l, 4.2, 4.6, 7.8, 1.0)
	macerie(pt(l, 3.4, 3.2), .8, 12, true, .85)
	luce_finestra(pt(l, 4.0, 8.1, 2.4), .3, 5.5)
	# Si nutre accanto al letto: dorme, ma sente i passi e vede chi le passa davanti.
	punti["dormiente"] = pt(l, 3.6, 6.0)
	# La Nidiata (sequenze/fuga.gd): tre piccoli tra lei e il corridoio, il muso verso di lei.
	punti["nido_1"] = pt(l, 2.8, 5.4)
	punti["nido_2"] = pt(l, 4.3, 5.5)
	punti["nido_3"] = pt(l, 3.5, 4.8)
	macchia(pt(l, 3.4, 6.2, .014), Vector3.UP, 1.3, 30)


# --- 30F: l'ufficio ---------------------------------------------------------------------------------

func _ufficio_f() -> void:
	c.gruppo = "30F"
	var l := "F"
	pavimento(l, 0, 0, 8, PROFONDO, mat.moquette)
	_facciata_rotta(l, ["Tower_GlassMid4m_Collapsed", "Tower_GlassMid4m_Damaged"])
	_breccia(Vector3(BRECCIA_F.x, y, M.CORRIDOIO), Vector3(BRECCIA_F.y, y, M.CORRIDOIO), 2.8, Vector3(0, 0, 1))
	_breccia(Vector3(-4.0, y, BRECCIA_FT.x), Vector3(-4.0, y, BRECCIA_FT.y), 2.5, Vector3(-1, 0, 0), .2)
	arredo("Interior_DeskStraight_Damp", pt(l, 2.2, 4.4), yaw(l, 180))
	arredo("Interior_DeskCorner_Damp", pt(l, 5.8, 6.4), yaw(l, 0))
	arredo("Interior_SwivelChair_Damp", pt(l, 2.4, 3.5), yaw(l, 160), false)
	var schedario := arredo("Interior_FileDrawers_Damp", pt(l, 6.4, 3.4), yaw(l, 30), false)
	ribalta(schedario, Vector3.RIGHT, 84)
	arredo("Interior_FileDrawers_Damp", pt(l, .45, 6.2), yaw(l, 90))
	arredo("Interior_StoreCabinet_Damp", pt(l, .55, 7.6), yaw(l, 90))
	macerie(pt(l, 3.2, 7.6), .9, 14, true, .9)
	emergenza(pt(l, 7.88, 3.6, 2.2), Vector3(-1, 0, 0), .45)
	luce_finestra(pt(l, 5.0, 8.1, 2.4), .35, 6.0)
	punti["giro_ufficio"] = [pt(l, 1.4, 2.0), pt(l, 7.0, 5.4), pt(l, 3.6, 6.4), pt(l, 6.8, 1.4)]


## La stanzetta tra l'ufficio e il corridoio di servizio (x -4..-0,8, z 1,2..4): l'ultimo passaggio.
func _stanzetta() -> void:
	c.gruppo = "30G"
	c.tra(Vector3(-3.9, y - .02, M.CORRIDOIO + .1), Vector3(-.9, y + .012, M.SERVIZIO_Z - .1), mat.linoleum, COMUNE, false)
	ph("cardboard_box_01", Vector3(-3.4, y, 3.5), 15.0, true)
	ph("cardboard_box_01", Vector3(-3.1, y, 3.4), 70.0, true, .8)
	# Lo scaffale Poly Haven non è in metri: lo si porta a 1,3 × 1,9 × 0,45 m, con la base a terra.
	var scaffale := ph("steel_frame_shelves_01", Vector3.ZERO, 0.0, true)
	var box := BASE.aabb_locale(scaffale)
	var f := Vector3(1.3, 1.9, .45) / box.size
	scaffale.scale = f
	scaffale.global_position = Vector3(-2.2, y, 3.65) - Vector3(box.get_center().x * f.x, box.position.y * f.y,
			box.get_center().z * f.z)
	macerie(Vector3(-2.3, y, 1.7), .5, 6, false, .15)


# --- Servizio: corridoio, porta tagliafuoco, scala verso il 29 ------------------------------

func _servizio() -> void:
	c.gruppo = "30_servizio"
	var z0 := M.CORRIDOIO
	var zs := M.SERVIZIO_Z
	# Corridoio di servizio (x -0,8..0,8) dal corridoio principale (sepolto dal crollo) alla porta
	# tagliafuoco. Il muro ovest è sfondato: si entra dalla stanzetta.
	c.muro_z(-.8, z0, zs, y, M.LIBERA, mat.intonaco_sporco, mat.intonaco, COMUNE,
			[[BRECCIA_SERVIZIO.x, BRECCIA_SERVIZIO.y, 0.0, 2.4]], .16)
	_breccia(Vector3(-.8, y, BRECCIA_SERVIZIO.x), Vector3(-.8, y, BRECCIA_SERVIZIO.y), 2.4, Vector3(1, 0, 0), .16)
	c.muro_z(.8, z0, zs, y, M.LIBERA, mat.intonaco, mat.intonaco_sporco, COMUNE, [], .16)
	c.tra(Vector3(-.72, y - .02, z0), Vector3(.72, y + .012, zs), mat.linoleum, COMUNE, false)
	# Muro della porta tagliafuoco e stanza della scala (x -4..4, z 4..10).
	c.muro_x(zs, -4.0, 4.0, y, M.LIBERA, mat.intonaco_sporco, mat.cemento, COMUNE,
			[[PORTA_SERVIZIO_X, PORTA_SERVIZIO_X + LARGO_TAGLIAFUOCO, 0.0, 2.15]], .24)
	c.muro_x(M.Z1 - .15, -4.0, 4.0, y, M.LIBERA, mat.cemento, mat.cemento, COMUNE, [], .3)
	segna_facciata("N", 4)
	segna_facciata("N", 5)
	c.tra(Vector3(2.2, y - .02, zs), Vector3(3.9, y + .012, M.Z1 - .3), mat.cemento, COMUNE, false)
	c.tra(Vector3(-3.9, y - .02, zs), Vector3(2.2, y + .012, VANO_SERVIZIO.position.y), mat.cemento, COMUNE, false)
	var porta: Node3D = PORTA.new()
	porta.larghezza = LARGO_TAGLIAFUOCO
	porta.altezza = 2.14
	porta.spessore = .07
	porta.tagliafuoco = true
	porta.stato_iniziale = PORTA.APERTA
	porta.giro = -105.0
	porta.nome_porta = "fire door"
	porta.materiale = mat.porta_tagliafuoco
	porta.position = Vector3(PORTA_SERVIZIO_X, y, zs)
	radice.add_child(porta)
	porta.collega(liv)
	porte["tagliafuoco"] = porta
	_telaio(Vector3(PORTA_SERVIZIO_X, y, zs), LARGO_TAGLIAFUOCO, .24)
	uscita(Vector3(0, y + 2.45, zs - .14), 180.0)
	c.cartello("FIRE DOOR\nKEEP CLOSED", Vector3(1.15, y + 1.5, zs - .13), 180.0, COMUNE, .42, .26,
			Color("#c9b98f"), Color("#5a1712"), 22)
	# Scala di servizio: rampa B arriva qui a x 2,2 (z 6,2), rampa A parte dal 29 lungo z 8,4.
	c.scala_doppia(M.y(29), M.H, 2.2, -2.0, -3.85, 8.4, 6.2, 5.2, 9.4, 1.9, COMUNE, mat.gradino, mat.cemento)
	c.ringhiera(Vector3(-3.9, y, 5.15), Vector3(1.25, y, 5.15), COMUNE, mat.metallo_scuro)
	c.ringhiera(Vector3(2.2, y, 7.25), Vector3(2.2, y, 9.4), COMUNE, mat.metallo_scuro)
	emergenza(Vector3(3.85, y + 2.3, 6.5), Vector3(-1, 0, 0), .8)
	arredo("Interior_StoreCabinet_Damp", Vector3(3.5, y, 8.9), -90.0)
	ph("metal_trash_can", Vector3(-3.3, y, 4.55), 20.0, true, 1.0, BIDONE)
	punti["oltre_porta"] = Vector3(0, y, zs + .9)
	punti["scala_servizio_30"] = Vector3(2.9, y, 6.2)
	punti["dentro_servizio"] = Vector3(0, y, 2.6)


# --- Fondo ovest: il crollo da cui è salito il branco -------------------------------------------------

func _crollo_ovest() -> void:
	c.gruppo = "30_ovest"
	# Bordo spezzato del solaio con i ferri e muro di fondo sfondato.
	ferri(Vector3(-15.2, y, -.8), Vector3(-1, -.5, 0), 8)
	c.pezzo(Transform3D(Basis(Vector3.FORWARD, deg_to_rad(-24)), Vector3(-16.4, y - .9, .1)), Vector3(2.4, .22, 2.3),
			mat.cemento_rotto, COMUNE, false)
	c.tra(Vector3(-20.15, y, -1.2), Vector3(-19.85, y + M.LIBERA, 1.2), mat.cemento_rotto, COMUNE, true)
	segna_facciata("O", 2)
	macerie(Vector3(-14.6, y, 0), .7, 9, false, .2)
	# Graffi e una scia scura che dal crollo va verso est.
	for i in 6:
		macchia(Vector3(-14.0 + i * 1.6, y + .012, rng.randf_range(-.5, .5)), Vector3.UP, rng.randf_range(.3, .7), rng.randf() * 180)
	# La creatura che striscia avanti e indietro nel corridoio ovest, tra il crollo e il fondo.
	punti["giro_corridoio"] = [Vector3(-13.6, y, .1), Vector3(-3.2, y, -.2), Vector3(-9.6, y, .4)]
	punti["branco_guarda"] = Vector3(-16.5, y + 1.0, 0)


func _dettagli() -> void:
	c.gruppo = "30_corridoio"
	for x in [-10.0, -4.0, 10.5]:
		neon(Vector3(x, y + M.LIBERA - .03, 0), x == 10.5)
	punti["neon_fuga"] = neon(Vector3(-6.6, y + M.LIBERA - .03, 0), true, true, true)
	emergenza(Vector3(11.8, y + 2.3, M.CORRIDOIO - .1), Vector3(0, 0, -1), .9)
	emergenza(Vector3(-5.2, y + 2.3, -M.CORRIDOIO + .1), Vector3(0, 0, 1), .5)
	pannello_caduto(Vector3(-3.0, y + .12, -.4), 20, 10)
	var carrello := ph("metal_tool_chest", Vector3(-5.5, y, .55), 70.0, false)
	ribalta(carrello, Vector3.BACK, 90)
	# Graffi profondi sulle porte chiuse.
	for x in [-10.9, -2.8]:
		for k in 4:
			c.pezzo(Transform3D(Basis(Vector3.BACK, deg_to_rad(60 + k * 4)), Vector3(x + k * .07, y + 1.3, -M.CORRIDOIO + .09)),
					Vector3(.012, .55, .01), mat.nero, COMUNE, false)
	punti["arrivo_scala_30"] = Vector3(14.6, y, 0)
	# Una bottiglia in fondo al corridoio ovest, vicino al crollo: da lanciare verso il fondo.
	liv.lanciabili.metti("bottiglia", Vector3(-2.4, y, .7), radice, 2.0)

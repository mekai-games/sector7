extends "res://Game/Fase1/torre/piano.gd"
## Piano 31: il risveglio.
##   31C  l'appartamento del protagonista, sbarrato da dentro: camera (risveglio, torcia, diario),
##        bagno (kit medico), zona giorno buia (piede di porco sotto il controsoffitto caduto).
##   31B  il vicino: biglietto su chi è sceso al 29 (la guardia e il corriere con le shard).
##   31G  porta strappata, facciata crollata: la vista sulla città a nord.
##   Corridoio: fine ovest crollata (pioggia dal soffitto), ascensore forzato, scala a est.

const PORTA_C := 6.4


func costruisci() -> void:
	corridoio({"A": .6, "B": .6, "C": PORTA_C, "D": .6}, {"E": .6, "F": .6, "G": 3.5, "H": .6},
			[], [[12.25, 13.35, 0.0, 2.14]])
	pareti_divisorie()
	_porte()
	_appartamento_c()
	_appartamento_b()
	_appartamento_g()
	_fine_ovest()
	_dettagli_corridoio()
	ascensore()


func stanze() -> Array:
	return [AABB(Vector3(-4, 0, M.Z0), Vector3(8, 0, 8.8)), AABB(Vector3(-12, 0, M.Z0), Vector3(8, 0, 8.8)),
			AABB(Vector3(-4, 0, M.CORRIDOIO), Vector3(8, 0, 8.8))]


func fori_soffitto() -> Array:
	# Il tetto è ceduto sopra la fine ovest del corridoio; sopra il vano della scala la scala sale al torrino.
	return [Rect2(Vector2(-20, -1.2), Vector2(4.6, 2.4)), Rect2(Vector2(15.5, -5.95), Vector2(4.4, 4.65))]


func fori_pavimento() -> Array:
	# Vano della scala: le rampe che salgono dal 30 arrivano qui.
	return [Rect2(Vector2(15.5, -5.95), Vector2(4.4, 4.65))]


func _porte() -> void:
	for l in ["A", "D", "E", "F", "H"]:
		porta_appartamento(l, .6, PORTA.A_CHIAVE, {"testo": ["Locked.", "It won't budge.", "Locked. Nobody answers."][rng.randi() % 3]})
	porta_appartamento("B", .6, PORTA.CHIUSA)
	var mia := porta_appartamento("C", PORTA_C, PORTA.SBARRATA, {"attrezzo": "piede_di_porco"})
	mia.testo_sbarrata = "I nailed these planks myself. I need something to pry them off."
	punti["porta_casa"] = mia


# --- 31C: casa ----------------------------------------------------------------------------

func _appartamento_c() -> void:
	c.gruppo = "31C"
	var l := "C"
	# Muro tra zona giorno e zona notte: porta del bagno e passaggio della camera.
	parete_u(l, 4.4, 0, 8, [[.9, 1.75, 0, 2.1], [4.6, 5.6, 0, 2.15]], mat.carta, mat.carta)
	parete_w(l, 2.9, 4.4, PROFONDO, [], mat.piastrelle_bagno, mat.carta)
	pavimento(l, 1.7, 0, 8, 4.4, mat.parquet)
	pavimento(l, 0, 0, 1.7, 4.4, mat.piastrelle)
	pavimento(l, 2.9, 4.4, 8, PROFONDO, mat.parquet)
	pavimento(l, 0, 4.4, 2.9, PROFONDO, mat.piastrelle_bagno)
	# Rivestimento del bagno sulla parete divisoria a ovest.
	blocco(l, Vector3(.1, 4.5, 0), Vector3(.12, 8.7, 2.1), mat.piastrelle_bagno, false)
	facciata(l, ["Tower_ConcreteDeepWindow4m_Damaged", "Tower_GlassMid4m_Damaged"])
	_parapetto(l)

	# Cucina contro la parete ovest, tavolo, divano davanti alla TV.
	arredo("Interior_Refrigerator_Damp", pt(l, .52, 1.0), yaw(l, 90))
	arredo("Interior_KitchenSink_Damp", pt(l, .52, 1.85), yaw(l, 90))
	arredo("Interior_KitchenRange_Damp", pt(l, .54, 2.65), yaw(l, 90))
	arredo("Interior_DiningTable_Damp", pt(l, 2.7, 2.2), yaw(l, 0))
	# L'unica luce della zona giorno: una lampada a batteria lasciata accesa sul tavolo.
	lampada(pt(l, 2.95, 2.02, .76), 1.5, 6.5)
	arredo("Interior_DiningChair_Damp", pt(l, 2.7, 1.45), yaw(l, 0))
	var sedia := arredo("Interior_DiningChair_Damp", pt(l, 3.5, 3.1), yaw(l, 120), false)
	ribalta(sedia, Vector3.BACK, 84)
	arredo("Interior_SofaTwo_Damp", pt(l, 7.35, 3.5), yaw(l, -90))
	arredo("Interior_Television_Damp", pt(l, 3.7, 3.8), yaw(l, 90))
	arredo("Interior_CoffeeTable_Damp", pt(l, 6.4, 3.6), yaw(l, 90))
	arredo("Interior_Bookcase_Damp", pt(l, 7.46, 1.7), yaw(l, -90))
	# Il controsoffitto è venuto giù sopra la cucina.
	arredo("Interior_CeilingFallen_Damp", pt(l, 1.5, 3.5), yaw(l, 25), false)
	pannello_caduto(pt(l, 2.1, 3.2, .35), 30, 25)
	pannello_caduto(pt(l, 1.0, 2.9, .1), -70, 4)
	# Il piede di porco è sul tavolo da pranzo, in mezzo al piano e lontano dalla lampada (fase1.gd lo gira
	# lungo il piano: tutto dentro il bordo del tavolo).
	punti["piede_di_porco"] = pt(l, 2.61, 2.25, .8)

	# Camera: letto, armadio, comodino con la torcia.
	# Letto con la testiera contro la parete est, comodino accanto: dalla porta della camera si
	# arriva al comodino senza passare stretti tra letto e muro.
	arredo("Interior_BedDouble_Damp", pt(l, 6.86, 6.5), yaw(l, -90))
	arredo("Interior_Wardrobe_Damp", pt(l, 3.38, 7.0), yaw(l, 90))
	# Comodino vero accanto al letto: la torcia è sopra (piano a 62 cm).
	ph("painted_wooden_nightstand", pt(l, 7.66, 5.17), yaw(l, -90), true)
	punti["torcia"] = pt(l, 7.66, 5.17, .62)
	punti["diario"] = pt(l, 6.8, 6.9, .55)
	punti["spawn"] = pt(l, 4.6, 7.7)
	punti["spawn_guarda"] = pt(l, 6.4, 5.4, .6)
	luce_finestra(pt(l, 5.8, 8.0, 2.3), 1.0, 7.5)
	# Il risveglio deve leggersi: un po' di luce fredda rimbalza dal pavimento verso il letto.
	c.luce(pt(l, 5.2, 6.2, .6), Color("#8796a0"), .35, 4.5, COMUNE, false)
	# Bagno: vasca, lavandino, kit medico a terra sotto lo specchio rotto.
	blocco(l, Vector3(.15, 6.9, 0), Vector3(1.0, PROFONDO - .2, .55), mat.piastrelle)
	blocco(l, Vector3(2.25, 4.5, 0), Vector3(2.8, 5.1, .85), mat.piastrelle)
	blocco(l, Vector3(2.4, 4.48, 1.3), Vector3(2.82, 5.2, 1.8), mat.nero, false)
	punti["kit_casa"] = pt(l, 1.6, 6.3, .02)
	luce_finestra(pt(l, 1.4, 8.1, 2.0), .3, 4.5)
	# Vetri rotti sotto la finestra della camera e macerie del parapetto.
	for i in 14:
		var p := pt(l, rng.randf_range(4.2, 7.8), rng.randf_range(7.6, 8.5), .01)
		c.pezzo(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p), Vector3(rng.randf_range(.05, .2), .005,
				rng.randf_range(.04, .15)), c.vetro(1), COMUNE, false)
	macerie(pt(l, 7.4, 7.9), .6, 8, false, .2)


## Muro invisibile lungo la facciata: dalle finestre rotte non si cade, ma quello che si lancia esce.
func _parapetto(l: String, u0 := 0.0, u1 := 8.0) -> void:
	barriera(l, Vector3(u0, PROFONDO - .25, 0), Vector3(u1, PROFONDO - .1, M.LIBERA))


# --- 31B: il vicino -----------------------------------------------------------------------

func _appartamento_b() -> void:
	c.gruppo = "31B"
	var l := "B"
	parete_u(l, 4.6, 3.2, 8, [[3.4, 4.3, 0, 2.15]], mat.carta_scura, mat.carta_scura)
	parete_w(l, 3.2, 4.6, PROFONDO, [], mat.carta_scura, mat.carta_scura)
	pavimento(l, 0, 0, 8, PROFONDO, mat.parquet)
	facciata(l, ["Tower_GlassMid4m_Collapsed", "Tower_GlassMid4m_Damaged"])
	_parapetto(l)
	arredo("Interior_SofaCorner_Damp", pt(l, 1.6, 6.8), yaw(l, 0))
	arredo("Interior_Armchair_Damp", pt(l, 2.4, 3.2), yaw(l, 200))
	var libreria := arredo("Interior_Bookcase_Damp", pt(l, 5.2, 2.6), yaw(l, 70), false)
	ribalta(libreria, Vector3.RIGHT, -80)
	# La scrivania vera è più lunga del pezzo del kit e spostata sul suo perno: così sta nell'angolo, con il
	# monitor e il biglietto sopra (prima passava il muro verso il 31C e il biglietto restava in aria).
	arredo("Interior_DeskCorner_Damp", pt(l, 6.45, 1.15), yaw(l, -90))
	arredo("Interior_LCDMonitor_Damp", pt(l, 7.4, .7, .76), yaw(l, -90), false)
	arredo("Interior_BedDouble_Damp", pt(l, 5.8, 6.9), yaw(l, 0))
	punti["biglietto_vicino"] = pt(l, 7.25, 1.45, .78)
	luce_finestra(pt(l, 3.5, 8.0, 2.4), .7, 7.5)
	luce_finestra(pt(l, 6.0, 8.0, 2.4), .45, 5.0)
	macerie(pt(l, 1.3, 7.6), .9, 12, false, .3)


# --- 31G: la vista ------------------------------------------------------------------------

func _appartamento_g() -> void:
	c.gruppo = "31G"
	var l := "G"
	pavimento(l, 0, 0, 8, PROFONDO, mat.parquet)
	# Due vetrate crollate: il modulo col solaio scoperto sporgeva 4 m fuori dalla torre (una lastra
	# sospesa nel vuoto, Fabio 26/11: fuori dalla sagoma niente).
	facciata(l, ["Tower_GlassMid4m_Collapsed", "Tower_GlassMid4m_Collapsed"])
	_parapetto(l)
	# La porta è stata strappata ed è a terra nell'ingresso.
	c.pezzo(Transform3D(Basis(Vector3.UP, deg_to_rad(yaw(l, 14))) * Basis(Vector3.RIGHT, deg_to_rad(-88)),
			pt(l, 4.1, 1.5, .04)), Vector3(.9, 2.1, .05), mat.porta_appartamento, COMUNE, false)
	arredo("Interior_DiningTable_Damp", pt(l, 2.2, 3.6), yaw(l, 10))
	arredo("Interior_Armchair_Damp", pt(l, 6.6, 4.6), yaw(l, -30))
	var tv := arredo("Interior_Television_Damp", pt(l, 6.9, 7.1), yaw(l, 160), false)
	ribalta(tv, Vector3.BACK, 90)
	macerie(pt(l, 5.8, 7.1), 1.4, 22, true, .7)
	macerie(pt(l, 1.6, 7.6), .9, 10, false, .3)
	ferri(pt(l, 4.0, 8.5, .05), Vector3(0, 0, 1) * lato(l), 7, .25)
	punti["avviso"] = pt(l, 2.2, 3.6, .78)
	punti["vista_nord"] = pt(l, 4.0, 8.2, 1.6)
	luce_finestra(pt(l, 4.0, 7.6, 2.3), .9, 8.0)


# --- Corridoio ----------------------------------------------------------------------------

func _fine_ovest() -> void:
	c.gruppo = "31_ovest"
	# Facciata ovest del corridoio sfondata: resta il parapetto spezzato e un moncone in alto.
	c.tra(Vector3(-20.15, 0, -1.2), Vector3(-19.85, .55, -.2), mat.cemento_rotto, COMUNE, true)
	c.tra(Vector3(-20.15, 0, .5), Vector3(-19.85, .3, 1.2), mat.cemento_rotto, COMUNE, true)
	c.tra(Vector3(-20.15, 2.6, -1.2), Vector3(-19.85, M.LIBERA, -.4), mat.cemento_rotto, COMUNE, false)
	c.barriera(Vector3(-19.9, 0, -1.2), Vector3(-19.7, M.LIBERA, 1.2))
	segna_facciata("O", 2)
	ferri(Vector3(-19.85, .55, -.7), Vector3(-1, .3, 0), 5, .2)
	ferri(Vector3(-19.85, 2.6, -.8), Vector3(-1, -.4, 0), 4, .2)
	# Il tetto ha ceduto: una lastra pende dentro il corridoio, le macerie coprono il pavimento.
	lastra_rotta(Transform3D(Basis(Vector3.FORWARD, deg_to_rad(28)), Vector3(-15.9, 2.35, 0)), Vector3(1.6, .22, 2.3),
			mat.cemento_rotto)
	macerie(Vector3(-17.8, 0, 0), 1.6, 34, true, .5)
	ferri(Vector3(-15.4, 3.2, -.6), Vector3(-1, -.6, 0), 6)
	punti["pioggia_dentro"] = Vector3(-17.8, 3.4, 0)
	luce_finestra(Vector3(-17.5, 2.6, 0), 1.1, 8.0)


func _dettagli_corridoio() -> void:
	c.gruppo = "31_corridoio"
	for x in [-12.0, -6.0, 0.0, 6.0]:
		neon(Vector3(x, M.LIBERA - .03, 0), x in [-6.0, 0.0])
	var tremolante := neon(Vector3(11.0, M.LIBERA - .03, 0), true)
	punti["neon_tremolante"] = tremolante
	emergenza(Vector3(1.0, 2.3, -M.CORRIDOIO + .1), Vector3(0, 0, 1), .7)
	pannello_caduto(Vector3(-8.6, .25, .3), 12, 38)
	pannello_caduto(Vector3(4.2, .05, -.5), 75, 3)
	macerie(Vector3(-6.5, 0, .7), .5, 7, false, .15)
	macchia(Vector3(-2.0, .01, .2), Vector3.UP, .8, 30)
	macchia(Vector3(-2.6, .01, .5), Vector3.UP, .4, 80)

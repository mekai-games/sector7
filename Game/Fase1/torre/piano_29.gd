extends "res://Game/Fase1/torre/piano.gd"
## Piano 29: la pistola, la valigetta vuota e l'ascensore.
##   Servizio (nord, x -4..4): si arriva dalla scala di servizio. A terra la pistola della guardia,
##   munizioni e un kit medico. La porta di servizio dà sul corridoio.
##   Corridoio: una creatura si nutre verso ovest; un'altra sfonda la porta del 29F al passaggio.
##   29B (sud): l'appartamento del corriere, porta sfondata. In camera la valigetta: aperta, vuota, con
##   la ricevuta della S-Corp (le shard sono al laboratorio del 22). La sorveglia la creatura mutata.
##   29D (sud): posto di guardia di Haskell, chiuso: si forza col piede di porco. Monitor, il registro
##   della sicurezza, la chiave della sala quadri.
##   29H (nord): sala quadri. La leva generale ridà corrente alla linea di riserva dell'ascensore.
##   Ascensore (est, nord): l'unico ancora appeso ai cavi (torre/ascensore.gd). Pulsante di chiamata.
##   Fondo ovest: il cumulo di macerie da cui il branco è salito al 30.

const LUCCHETTO := preload("res://Game/Fase1/oggetti/lucchetto.gd")
const PORTA_B := .6
const PORTA_F := .6


func costruisci() -> void:
	corridoio({"A": .6, "B": PORTA_B, "C": .6, "D": 2.4}, {"E": .6, "F": PORTA_F, "H": 2.0},
			[], [[-.8, .8, 0.0, 2.6], [12.25, 13.35, 0.0, 2.14]], mat.linoleum)
	pareti_divisorie()
	for l in ["A", "C", "E"]:
		porta_appartamento(l, .6, PORTA.A_CHIAVE,
				{"testo": ["Locked.", "Locked.", "There's scratching behind this one. Better not."][rng.randi() % 3]})
	var d := porta_appartamento("D", 2.4, PORTA.A_CHIAVE, {"chiave": "piede_di_porco", "statica": false,
			"testo": "SECURITY. Locked. The frame looks weak — something to lever it with?"})
	d.testo_chiave = "[E] Force the door with the crowbar"
	d.nome_porta = "security door"
	var h := porta_appartamento("H", 2.0, PORTA.A_CHIAVE, {"chiave": "chiave_quadri", "statica": false,
			"testo": "PLANT ROOM — authorised staff. Locked. Security would have a key."})
	h.nome_porta = "plant room door"
	var f := porta_appartamento("F", PORTA_F, PORTA.CHIUSA)
	f.si_chiude = false
	var b := porta_appartamento("B", PORTA_B, PORTA.APERTA)
	b.si_chiude = false
	_servizio()
	_appartamento_b()
	_ingresso_f()
	_crollo_ovest()
	_dettagli()
	_sicurezza()
	_quadri()
	# Il vano della scala principale qui sotto è pieno di macerie: muro di fondo del corridoio.
	c.muro_z(M.SCALA_X0, -M.CORRIDOIO, M.CORRIDOIO, y, M.LIBERA, mat.intonaco, mat.intonaco, COMUNE, [[-.5, .5, 0.0, 2.14]], .2)
	c.tra(Vector3(M.SCALA_X0 + .1, y, -1.2), Vector3(M.SCALA_X0 + .3, y + M.LIBERA, 1.2), mat.cemento_rotto, COMUNE, true)
	macerie(Vector3(M.SCALA_X0 - .4, y, 0), .6, 10, false, .4)


func stanze() -> Array:
	return [AABB(Vector3(-4, 0, M.SERVIZIO_Z), Vector3(8, 0, M.Z1 - M.SERVIZIO_Z)), AABB(Vector3(-12, 0, M.Z0), Vector3(8, 0, 8.8))]


## Il vano dell'ascensore scende sotto il 29: il solaio ha il buco.
func fori_pavimento() -> Array:
	return [Rect2(Vector2(12.1, 1.28), Vector2(3.4, 3.1))]


func fori_soffitto() -> Array:
	return [Rect2(Vector2(-3.9, 5.15), Vector2(6.1, 4.3)), Rect2(Vector2(-20, -1.2), Vector2(4.8, 2.4))]


# --- Servizio --------------------------------------------------------------------------------

func _servizio() -> void:
	c.gruppo = "29_servizio"
	var z0 := M.CORRIDOIO
	var zs := M.SERVIZIO_Z
	c.muro_z(-.8, z0, zs, y, M.LIBERA, mat.intonaco_sporco, mat.intonaco, COMUNE, [], .16)
	c.muro_z(.8, z0, zs, y, M.LIBERA, mat.intonaco, mat.intonaco_sporco, COMUNE, [], .16)
	c.tra(Vector3(-.72, y - .02, z0), Vector3(.72, y + .012, zs), mat.linoleum, COMUNE, false)
	c.muro_x(zs, -4.0, 4.0, y, M.LIBERA, mat.intonaco_sporco, mat.cemento, COMUNE, [[-.46, .46, 0.0, 2.14]], .24)
	c.muro_x(M.Z1 - .15, -4.0, 4.0, y, M.LIBERA, mat.cemento, mat.cemento, COMUNE, [], .3)
	segna_facciata("N", 4)
	segna_facciata("N", 5)
	c.tra(Vector3(-3.9, y - .02, zs), Vector3(3.9, y + .012, M.Z1 - .3), mat.cemento, COMUNE, false)
	var porta: Node3D = PORTA.new()
	porta.larghezza = .92
	porta.stato_iniziale = PORTA.CHIUSA
	porta.giro = -100.0
	porta.nome_porta = "door"
	porta.materiale = mat.metallo
	porta.position = Vector3(-.46, y, zs)
	radice.add_child(porta)
	porta.collega(liv)
	porte["servizio"] = porta
	_telaio(Vector3(-.46, y, zs), .92, .24)
	# Sotto le rampe non si passa: casse e scaffali chiudono lo spazio basso (sotto la rampa A).
	c.tra(Vector3(-3.9, y, 5.2), Vector3(-.6, y + 1.0, 9.4), null, COMUNE, true)
	# Casse e scatoloni contro il muro della porta, fuori dal passaggio e da sotto le rampe.
	ph("cardboard_box_01", Vector3(-3.4, y + .02, 4.55), 12.0, false)
	ph("cardboard_box_01", Vector3(-2.8, y + .02, 4.6), -30.0, false, 1.2)
	ph("plastic_crate_01", Vector3(-3.45, y + .4, 4.55), 80.0, false)
	ph("old_military_crate", Vector3(-1.9, y + .02, 4.75), 5.0, false, 1.0,
			["old_military_crate_a", "old_military_crate_lid_a", "old_military_crate_latch_a", "old_military_crate_loop_a"])
	# La guardia ha resistito qui: pistola a terra in una pozza scura, berretto e torcia rotta.
	# (Sul bordo della pozza, sul cemento chiaro: scura nella pozza scura non si vedeva.)
	punti["pistola"] = Vector3(1.85, y + .02, 6.05)
	# Tavolino di metallo della guardia contro il muro est: munizioni e kit sopra.
	var tavolo: Material = mat.metallo
	c.tra(Vector3(3.38, y + .72, 4.55), Vector3(3.88, y + .76, 6.15), tavolo, COMUNE, true)
	for gamba in [Vector2(3.42, 4.6), Vector2(3.84, 4.6), Vector2(3.42, 6.1), Vector2(3.84, 6.1)]:
		c.tra(Vector3(gamba.x - .025, y, gamba.y - .025), Vector3(gamba.x + .025, y + .72, gamba.y + .025), mat.metallo_scuro, COMUNE, false)
	punti["munizioni"] = Vector3(3.63, y + .765, 4.95)
	punti["kit_servizio"] = Vector3(3.63, y + .765, 5.7)
	macchia(Vector3(2.4, y + .014, 5.5), Vector3.UP, 1.3, 15)
	macchia(Vector3(1.6, y + .014, 4.9), Vector3.UP, .6, 70)
	for i in 5:
		macchia(Vector3(1.2 - i * .35, y + .014, 4.5 - i * .05), Vector3.UP, .35, rng.randf() * 180)
	ph("signal_flashlight", Vector3(3.1, y, 6.4), 140.0, false)
	# La torcia della guardia è rimasta accesa: il fascio, basso e giallo, cade sulla pistola (si vede dalla
	# scala). Un barlume sulla canna.
	var verso := (Vector3(1.85, y + .03, 6.05) - Vector3(3.04, y + .07, 6.3)).normalized()
	var fascio: SpotLight3D = c.faretto(Vector3(3.04, y + .07, 6.3), verso, Color("#ffe0a8"), 5.0, 4.0, 18.0, COMUNE, true)
	fascio.spot_attenuation = .6
	luci.append(fascio)
	var barlume: OmniLight3D = c.luce(Vector3(1.9, y + .25, 6.1), Color("#ffd9a0"), .35, 1.2, COMUNE, false)
	luci.append(barlume)
	punti["luce_pistola"] = fascio
	# La porta di servizio è chiusa con una catena e un lucchetto, dalla parte della stanza: si apre a colpi
	# di pistola (oggetti/lucchetto.gd).
	var lucchetto: StaticBody3D = LUCCHETTO.new()
	lucchetto.name = "Lucchetto"
	radice.add_child(lucchetto)
	# Fuori dall'anta (che col telaio arriva a zs + 0,09), più grande del vero perché si veda.
	lucchetto.position = Vector3(.33, y + 1.02, zs + .2)
	lucchetto.scale = Vector3.ONE * 1.5
	lucchetto.prepara(liv)
	punti["lucchetto"] = lucchetto
	for i in 6:
		var p := Vector3(rng.randf_range(1.6, 3.6), y + .01, rng.randf_range(4.6, 7.0))
		c.pezzo(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, PI * .5), p), Vector3(.009, .022, .009),
				c.tinta(Color("#b08d42"), .3, .9), COMUNE, false)
	emergenza(Vector3(-3.85, y + 2.3, 4.6), Vector3(1, 0, 0), .55)
	luce_finestra(Vector3(2.8, y + 2.6, 6.0), .25, 5.0)
	punti["arrivo_servizio"] = Vector3(3.0, y, 8.3)
	punti["porta_servizio"] = Vector3(0, y, zs - .6)


# --- 29B: il corriere ----------------------------------------------------------------------

func _appartamento_b() -> void:
	c.gruppo = "29B"
	var l := "B"
	parete_u(l, 4.4, 0, 8, [[4.6, 5.6, 0, 2.15]], mat.carta_scura, mat.carta_scura)
	parete_w(l, 3.0, 4.4, PROFONDO, [], mat.carta_scura, mat.carta_scura)
	pavimento(l, 0, 0, 8, PROFONDO, mat.parquet)
	facciata(l, ["Tower_GlassMid4m_Damaged", "Tower_GlassMid4m_Collapsed"])
	barriera(l, Vector3(0, PROFONDO - .25, 0), Vector3(8, PROFONDO - .1, M.LIBERA))
	# Ingresso e studio: scrivania con le mappe del corriere, schedari rovesciati.
	arredo("Interior_DeskStraight_Damp", pt(l, 6.6, 1.0), yaw(l, 180))
	arredo("Interior_FileDrawers_Damp", pt(l, 7.6, 3.4), yaw(l, -90))
	var schedario := arredo("Interior_FileDrawers_Damp", pt(l, 2.2, 2.9), yaw(l, 40), false)
	ribalta(schedario, Vector3.RIGHT, 84)
	arredo("Interior_SwivelChair_Damp", pt(l, 6.3, 1.9), yaw(l, 150), false)
	arredo("Interior_Armchair_Damp", pt(l, 1.4, 2.6), yaw(l, 60))
	punti["registro_corriere"] = pt(l, 6.6, 1.0, .76)
	# Lampada da scrivania del corriere: accesa, attira lo sguardo verso il registro.
	lampada(pt(l, 7.3, .7, .76), 1.2, 5.5)
	# Camera: letto disfatto, la valigetta sul comodino.
	arredo("Interior_BedDouble_Damp", pt(l, 5.6, 6.6), yaw(l, 0))
	arredo("Interior_Wardrobe_Damp", pt(l, 7.6, 7.6), yaw(l, -90))
	blocco(l, Vector3(3.3, 4.55, 0), Vector3(3.9, 5.05, .55), mat.legno)
	punti["valigetta"] = pt(l, 3.6, 4.8, .55)
	punti["mostro_b"] = pt(l, 5.0, 7.9)
	punti["dentro_b"] = pt(l, 1.2, 1.2)
	# Zona ovest della camera (u 0..3): un buco nel muro di facciata e un mucchio di macerie.
	macerie(pt(l, 1.4, 6.8), 1.0, 16, false, .4)
	luce_finestra(pt(l, 4.5, 8.0, 2.4), .55, 7.0)
	luce_finestra(pt(l, 1.5, 8.1, 2.4), .35, 5.0)
	emergenza(pt(l, 7.9, .3, 2.1), Vector3(-1, 0, 0), .35)


## Dietro la porta del 29F una creatura aspetta: basta un ingresso cieco.
func _ingresso_f() -> void:
	c.gruppo = "29F"
	var l := "F"
	parete_u(l, 2.6, 0, 3.0, [], mat.carta_scura, mat.carta_scura)
	parete_w(l, 3.0, 0, 2.6, [], mat.carta_scura, mat.carta_scura)
	pavimento(l, 0, 0, 3.0, 2.6, mat.parquet)
	punti["mostro_f"] = pt(l, 1.4, 1.4)
	punti["innesco_f"] = Vector3(x0(l) + 2.5, y + 1.2, 0)


# --- Fondo ovest ------------------------------------------------------------------------------

func _crollo_ovest() -> void:
	c.gruppo = "29_ovest"
	# Il solaio del 30 è crollato qui: un cumulo alto di macerie, troppo ripido per risalire.
	macerie(Vector3(-17.5, y, 0), 2.0, 46, false, 2.2)
	c.tra(Vector3(-20, y, -1.2), Vector3(-15.3, y + M.LIBERA, 1.2), null, COMUNE, true)
	c.pezzo(Transform3D(Basis(Vector3.FORWARD, deg_to_rad(-38)), Vector3(-16.2, y + 1.6, 0)), Vector3(2.6, .24, 2.3),
			mat.cemento_rotto, COMUNE, false)
	c.tra(Vector3(-20.15, y, -1.2), Vector3(-19.85, y + M.LIBERA, 1.2), mat.cemento_rotto, COMUNE, true)
	segna_facciata("O", 2)
	ferri(Vector3(-15.3, y + 3.2, -.6), Vector3(1, -.8, 0), 6)
	punti["mostro_ovest"] = Vector3(-12.8, y, -.2)
	# Il "pasto" della creatura: stracci scuri e una macchia larga.
	macchia(Vector3(-12.6, y + .014, 0), Vector3.UP, 1.4, 40)
	for i in 4:
		c.pezzo(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(-12.6 + rng.randf_range(-.7, .7), y + .03,
				rng.randf_range(-.6, .6))), Vector3(.5, .05, .3), mat.tessuto, COMUNE, false)


func _dettagli() -> void:
	c.gruppo = "29_corridoio"
	for x in [-12.0, -6.0, 6.0, 10.0]:
		var n := neon(Vector3(x, y + M.LIBERA - .03, 0), x in [-6.0, 6.0])
		if x == 6.0:
			# Quello davanti alla sala quadri cala con le luci della stanza (sequenze/discesa.gd).
			punti["neon_corridoio_quadri"] = n
	emergenza(Vector3(-4.5, y + 2.3, M.CORRIDOIO - .1), Vector3(0, 0, -1), .7)
	emergenza(Vector3(5.0, y + 2.3, -M.CORRIDOIO + .1), Vector3(0, 0, 1), .5)
	pannello_caduto(Vector3(-7.4, y + .14, .2), 64, 12)
	pannello_caduto(Vector3(3.8, y + .3, -.4), -10, 40)
	macerie(Vector3(8.0, y, .6), .5, 6, false, .15)


# --- 29D: posto di guardia -----------------------------------------------------------------------

func _sicurezza() -> void:
	c.gruppo = "29D"
	var l := "D"
	pavimento(l, 0, 0, 8, PROFONDO, mat.linoleum)
	# Finestre vere sulla facciata (prima dentro si vedeva la fascia di vetro scuro della torre).
	facciata(l, ["Tower_ConcreteDeepWindow4m_Damaged", "Tower_ConcreteDeepWindow4m_Damaged"])
	luce_finestra(pt(l, 2.0, 8.0, 2.3), .45, 6.0)
	luce_finestra(pt(l, 6.0, 8.0, 2.3), .45, 6.0)
	# Posto di guardia: interfono, orologio dei turni, registro, microfono, radio da campo.
	s7_vero("wall_intercom", pt(l, .12, 3.2, 1.35), yaw(l, 90))
	s7_vero("shift_wall_clock", pt(l, 4.0, .12, 2.2), yaw(l, 0))
	s7_vero("lockout_board", pt(l, 1.8, .12, 1.25), yaw(l, 0))
	s7_vero("dispatch_microphone", pt(l, 7.0, 2.2, .8), yaw(l, -90))
	s7_vero("field_radio", pt(l, 7.1, 4.6, .8), yaw(l, -70))
	s7_vero("vented_locker", pt(l, .3, 7.5), yaw(l, 90), true)
	barriera(l, Vector3(0, PROFONDO - .25, 0), Vector3(8, PROFONDO - .1, M.LIBERA))
	# Bancone dei monitor contro il muro est: schermi delle telecamere, uno solo ancora vivo.
	c.tra(pt(l, 6.6, 1.4), pt(l, 7.8, 5.6, .8), mat.metallo, COMUNE, true)
	for k in 4:
		var p := pt(l, 7.6, 1.9 + k * 1.0, .8)
		c.tra(p + Vector3(-.05, 0, -.4), p + Vector3(.05, .5, .4), mat.metallo_scuro, COMUNE, false)
		c.tra(p + Vector3(-.065, .05, -.36), p + Vector3(-.05, .46, .36),
				c.luminoso(Color("#9fc7b8"), .9) if k == 1 else mat.nero, COMUNE, false)
	arredo("Interior_SwivelChair_Damp", pt(l, 5.9, 3.0), yaw(l, 80), false)
	arredo("Interior_FileDrawers_Damp", pt(l, .5, 1.0), yaw(l, 90))
	arredo("Interior_StoreCabinet_Damp", pt(l, .5, 4.6), yaw(l, 90))
	# Armadietti del personale di sicurezza: ci si può nascondere.
	armadietto(pt(l, .52, 6.0), 90.0)
	armadietto(pt(l, .52, 6.68), 90.0)
	# Bacheca delle chiavi sul muro di fondo: ganci, uno con la chiave della sala quadri.
	c.tra(pt(l, 3.0, PROFONDO - .32, 1.3), pt(l, 4.4, PROFONDO - .28, 1.9), mat.legno, COMUNE, false)
	for k in 6:
		c.tra(pt(l, 3.2 + k * .2, PROFONDO - .38, 1.6), pt(l, 3.22 + k * .2, PROFONDO - .32, 1.62), mat.metallo, COMUNE, false)
	punti["chiave_quadri"] = pt(l, 3.6, PROFONDO - .5, 1.2)
	c.tra(pt(l, 3.1, PROFONDO - .9), pt(l, 4.3, PROFONDO - .35, 1.15), mat.metallo, COMUNE, true)
	punti["registro_sicurezza"] = pt(l, 6.9, 3.4, .8)
	punti["munizioni_29d"] = pt(l, 7.2, 5.0, .8)
	c.ph("security_camera_01", pt(l, .3, .3, 2.6), yaw(l, 135), COMUNE, false)
	# Appesa al muro sopra gli armadietti, col tubo che pende (a terra il tubo di un metro passava il solaio).
	c.ph("old_gas_mask", pt(l, .24, 5.3, 1.5), yaw(l, 90.0), COMUNE, false)
	for i in 5:
		macchia(pt(l, rng.randf_range(1.0, 6.0), rng.randf_range(1.0, 7.0), .014), Vector3.UP, rng.randf_range(.3, .8), rng.randf() * 180)
	var schermo: OmniLight3D = c.luce(pt(l, 7.2, 2.9, 1.1), Color("#9fd6c2"), .5, 3.5, COMUNE, false)
	schermo.set_meta("tipo", "neon")
	luci.append(schermo)
	punti["graffi_29d"] = pt(l, 3.5, 3.5, M.LIBERA - .2)


# --- 29H: sala quadri ------------------------------------------------------------------------------

func _quadri() -> void:
	c.gruppo = "29H"
	var l := "H"
	pavimento(l, 0, 0, 8, PROFONDO, mat.cemento)
	facciata(l, ["Tower_ConcreteMid4m_Damaged", "Tower_ConcreteDeepWindow4m_Damaged"])
	# Le luci della stanza calano quando ci si entra senza corrente e tornano col generatore
	# (sequenze/discesa.gd): qui si tengono da parte.
	var prima := luci.size()
	luce_finestra(pt(l, 2.0, 8.0, 2.3), .4, 6.0)
	punti["luci_quadri"] = luci.slice(prima)
	# Sala quadri vera: quadri elettrici, banco batterie, trasformatore, pompe, serbatoio dell'aria.
	s7_vero("breaker_panel", pt(l, .42, 5.0, 1.0), yaw(l, 90))
	s7_vero("breaker_panel", pt(l, .42, 6.1, 1.0), yaw(l, 90))
	s7_vero("battery_bank", pt(l, .8, 7.9), yaw(l, 90), true)
	s7_vero("repair_transformer", pt(l, 5.2, 1.1), yaw(l, 180), true)
	s7_vero("circulation_pump", pt(l, 6.7, 6.4), yaw(l, -60), true)
	s7_vero("horizontal_air_receiver", pt(l, 1.6, 4.6), yaw(l, 90), true)
	s7_vero("conduit_junction", pt(l, 3.0, .12, 2.2), yaw(l, 0))
	s7_vero("signal_patch_panel", pt(l, 6.4, .12, 1.4), yaw(l, 0))
	s7_vero("spares_box", pt(l, 6.6, 3.4), yaw(l, 15))
	s7_vero("field_cable_drum", pt(l, 3.6, 5.8), yaw(l, 60))
	barriera(l, Vector3(0, PROFONDO - .25, 0), Vector3(8, PROFONDO - .1, M.LIBERA))
	# Armadi elettrici lungo la parete est (verso il vano dell'ascensore) e il generatore.
	for k in 4:
		c.tra(pt(l, 7.4, 1.0 + k * 1.3), pt(l, 7.9, 2.1 + k * 1.3, 2.1), mat.metallo, COMUNE, true)
	c.ph("power_box_01", pt(l, 7.38, 3.0, 1.4), yaw(l, -90), COMUNE, false)
	c.ph("utility_box_01", pt(l, .32, 2.0, 1.2), yaw(l, 90), COMUNE, false)
	armadietto(pt(l, .45, 3.2), 90.0)
	ph("metal_jerrycan", pt(l, 5.5, 7.6), 30.0)
	ph("metal_jerrycan", pt(l, 5.9, 7.3), -70.0)
	# Il generatore della linea di riserva, al centro davanti alle finestre (Fabio, 26/11: il vecchio
	# armadio con la leva "faceva schifo"). Si avvia a strappo; acceso trema e romba (discesa.gd).
	var gen: Node3D = ph("portable_generator", pt(l, 4.4, 6.9), yaw(l, 180), true, 1.6)
	punti["generatore"] = gen
	punti["leva_punto"] = pt(l, 4.4, 6.9, .5)
	punti["davanti_generatore"] = pt(l, 4.4, 5.6)
	# I cavi dal generatore ai quadri sulla parete ovest, a terra e su per il muro.
	var gomma: Material = c.tinta(Color("#121212"), .7)
	for tratto in [[Vector3(3.75, 6.98, 0), Vector3(.3, 7.04, .035)], [Vector3(.24, 5.4, 0), Vector3(.3, 7.04, .035)],
			[Vector3(.12, 5.4, 0), Vector3(.17, 5.46, .95)], [Vector3(3.75, 6.78, 0), Vector3(.5, 6.83, .03)],
			[Vector3(.44, 6.1, 0), Vector3(.5, 6.83, .03)], [Vector3(.12, 6.1, 0), Vector3(.5, 6.16, .03)],
			[Vector3(.12, 6.1, 0), Vector3(.17, 6.16, .95)]]:
		var a: Vector3 = tratto[0]
		var b: Vector3 = tratto[1]
		c.tra(pt(l, minf(a.x, b.x), minf(a.y, b.y), a.z), pt(l, maxf(a.x, b.x), maxf(a.y, b.y), b.z), gomma, COMUNE, false)
	# Neon della stanza: spento finché il generatore non dà corrente.
	_neon_quadri(pt(l, 4.0, 4.4, M.LIBERA - .03))
	# Tubi e canaline sul soffitto.
	for k in 3:
		c.tra(pt(l, 0, 2.0 + k * .35, M.LIBERA - .3), pt(l, 8, 2.15 + k * .35, M.LIBERA - .15), mat.metallo_scuro, COMUNE, false)
	emergenza(pt(l, .1, 5.0, 2.3), Vector3(1, 0, 0), .35)
	# Pulsante di chiamata dell'ascensore, sul muro del corridoio accanto alla porta.
	var b := Vector3(11.95, y + 1.2, M.CORRIDOIO - .09)
	c.tra(b + Vector3(-.06, -.1, -.01), b + Vector3(.06, .1, .01), mat.metallo, COMUNE, false)
	var spia := MeshInstance3D.new()
	var bs := BoxMesh.new()
	bs.size = Vector3(.04, .04, .012)
	spia.mesh = bs
	var ms := StandardMaterial3D.new()
	ms.albedo_color = Color("#201510")
	ms.emission_enabled = true
	ms.emission = Color("#ff8a2a")
	ms.emission_energy_multiplier = 0.0
	spia.material_override = ms
	radice.add_child(spia)
	spia.global_position = b + Vector3(0, 0, -.012)
	punti["chiama_ascensore"] = b
	punti["spia_ascensore"] = spia
	punti["davanti_ascensore"] = Vector3(12.8, y, .2)


## Plafoniera della sala quadri: la accende il generatore (sequenze/discesa.gd, `_luci_quadri`).
func _neon_quadri(p: Vector3) -> void:
	var plafoniera: Node3D = c.ph("mounted_fluorescent_lights", p + Vector3(0, .028, 0), 0.0, COMUNE, false)
	for nodo in plafoniera.find_children("*", "GeometryInstance3D", true, false):
		(nodo as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var l: OmniLight3D = c.luce(p - Vector3(0, .3, 0), Color("#d7e4ff"), 1.9, 7.5, COMUNE, true)
	l.shadow_blur = 2.0
	l.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	l.rotation_degrees.x = 90.0
	l.light_bake_mode = Light3D.BAKE_DISABLED
	l.light_volumetric_fog_energy = 1.2
	luci.append(l)
	punti["neon_quadri"] = l
	punti["plafoniera_quadri"] = plafoniera

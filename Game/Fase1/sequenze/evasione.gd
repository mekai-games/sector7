extends "res://Game/Fase1/sequenze/sequenza.gd"
## La fuga finale della Fase 1, dalle shard al salto nel palazzo di fronte.
##
## 1. Impulso   preso il cristallo (il caso S-6), l'E-07 assorbe la carica con un lampo e un'onda d'urto:
##              esplodono la vetrata del laboratorio e un pannello del controsoffitto, i neon impazziscono,
##              sirene rosse. L'E-07 si calibra: il cambio d'epoca è negato. Checkpoint. Obiettivo: la grata
##              nel pavimento del corridoio (l'ascensore è morto, sotto c'è il cunicolo di servizio).
## 2. Grata     col piede di porco (quello preso all'inizio) la si fa saltare; [E] ci si cala. Nero, un
##              tonfo: si è nel cunicolo del 21 (torre/piano_21.gd), buio, rivolti verso est. Checkpoint.
## 3. Scena     subito, appena si riapre lo schermo: versi fortissimi, la torcia punta lontano (fascio lungo
##              e stretto) e nella nebbia l'orda sta già arrivando, su pavimento, pareti e soffitto
##              (mostri/orda.gd): il cunicolo gira ad angolo in fondo, non si vede da dove viene. La camera
##              si gira: in fondo, a ovest, l'unica luce, la crepa nella facciata. "RUN!".
## 4. Corsa     si corre nel buio con l'orda alle spalle (resta qualche metro dietro chi scatta; chi cammina
##              o si ferma viene preso). A metà: "I have to jump— it's the only way!".
## 5. Salto     davanti alla crepa, [Space]: un salto guidato (il giocatore non lo governa) fuori dalla crepa
##              fino allo squarcio del palazzo di fronte, illuminato di caldo. Si atterra nel DOPO; ci si
##              volta: l'orda ammassata nella crepa, due scendono sulla facciata, una salta il vuoto. L'E-07
##              è pronto: mentre lei è in volo (rallentatore) il giocatore preme Tab e torna nel PRIMA, le
##              05:58: lei sparisce a mezz'aria. Se non lo fa, lo prende (si riparte dall'atterraggio).
## Si muore se l'orda raggiunge il giocatore: si riparte dal cunicolo (scena più corta).

const ORDA := preload("res://Game/Fase1/mostri/orda.gd")
## Secondi dall'impulso perché la calibrazione arrivi (quasi) al massimo.
const CALIBRA := 26.0
## Davanti alla crepa: da quanti metri il salto si può prendere.
const ZONA_SALTO := 2.6

## attesa, pronta (dopo l'impulso), aperta (grata aperta), sotto (nel cunicolo), scena, caccia, salto,
## atterrato, orologio, salvo, finita
var stato := "attesa"
var orda: Node
## Creature della fuga, per la paura della camera (camera_viva.gd).
var mostri: Array = []
var _t := 0.0
var _t_sotto := 0.0
var _calibrazione := -1
var _obiettivo := ""
var _negazioni := 0
var _fatti := {}
var _sirene: Array[OmniLight3D] = []
var _neon: Array = []
var _detriti: Array[Node3D] = []
var _vista_prima := false
var y := 0.0
var y21 := 0.0
var _posa_grata := Transform3D()
var _area_grata: Area3D
## La luce calda nello squarcio del palazzo di fronte, accesa in corsa: il bersaglio del salto.
var _approdo: OmniLight3D
## Materiali degli effetti (fatti una volta, pronti dal caricamento: niente scatto alla prima esplosione).
var _mat_schegge: StandardMaterial3D
var _mat_polvere: StandardMaterial3D


func prepara() -> void:
	y = M.y(22)
	y21 = M.y(21)
	var t: Node3D = liv.torre
	var p22: Dictionary = t.piani[22].punti
	var crepa: Vector3 = t.punto("crepa")
	var fondo: Vector3 = t.punto("fondo_tunnel")
	orda = ORDA.new()
	orda.name = "Orda"
	add_child(orda)
	# Il percorso dell'orda: dal fondo del braccio cieco a sud, l'angolo, poi dritto fino alla crepa. Nel
	# braccio corrono solo a terra (le pareti e il soffitto sono quelli del corridoio dritto).
	var braccio := Vector3(fondo.x, y21, -7.6)
	orda.prepara(liv, [braccio, fondo, Vector3(crepa.x + .4, y21, crepa.z)])
	orda.solo_pavimento_fino = braccio.distance_to(fondo)
	orda.fine_corridoio = crepa.x + .2
	# Sul soffitto del cunicolo corrono sotto tubi e staffe.
	orda.soffitto = 2.6
	orda.crea(10, t.radici[21])
	orda.preso.connect(_preso)
	mostri = orda.mostri()
	# Neon del corridoio del 22 (per l'impazzimento all'impulso).
	for l: Light3D in t.piani[22].luci:
		if absf(l.global_position.z) < 1.3 and l.global_position.y > y + 2.0:
			_neon.append([l, l.light_energy, l.light_color])
	# Sirene rosse lungo il corridoio del 22, accese dall'impulso.
	for x in [9.0, -1.0, -11.0]:
		var s := OmniLight3D.new()
		s.light_color = Color("#ff2a18")
		s.omni_range = 7.0
		s.light_energy = 0.0
		s.light_volumetric_fog_energy = 1.5
		t.radici[22].add_child(s)
		s.global_position = Vector3(x, y + 3.0, 0)
		_sirene.append(s)
	# Lo squarcio del palazzo di fronte, dove si atterra: una luce calda che si accende in corsa e si vede
	# attraverso la crepa e la pioggia.
	_approdo = OmniLight3D.new()
	_approdo.light_color = Color("#ffae62")
	_approdo.omni_range = 7.5
	_approdo.light_energy = 0.0
	_approdo.light_volumetric_fog_energy = 2.5
	add_child(_approdo)
	_approdo.global_position = Vector3(liv.palazzo.bordo_solaio() - 2.2, liv.palazzo.quota() + 1.6, _z_approdo())
	# La grata: si apre col piede di porco, poi ci si cala.
	var g: Node3D = p22.grata
	_posa_grata = g.global_transform
	_area_grata = liv.usabile(g.global_position + Vector3(0, .35, 0), Vector3(1.3, .7, 1.3), liv.COMUNE, _testo_grata,
			_usa_grata)
	_riscalda.call_deferred()


func in_corso() -> bool:
	return stato in ["pronta", "aperta", "giu", "sotto", "scena", "caccia"]


## Dove si atterra nel palazzo di fronte (z del centro della campata).
func _z_approdo() -> float:
	return liv.palazzo.centro_campata()


# --- 1. Impulso ------------------------------------------------------------------------------

## Da fine_fase.gd, preso il caso con le shard.
func avvia() -> void:
	if stato != "attesa":
		return
	stato = "pronta"
	_t = 0.0
	liv.cambio_sbloccato = false
	_nascondi_laboratorio()
	var g: CharacterBody3D = liv.giocatore
	# Il lampo: bianco, il dispositivo che urla, la torre che trema.
	liv.suoni.suona("cambio_dopo", null, 4.0)
	liv.suoni.suona("tuono", g.global_position + Vector3(0, 6, 0), 6.0)
	g.scuoti(1.0)
	var lampo := ColorRect.new()
	lampo.color = Color(1, .97, .9, 0)
	lampo.set_anchors_preset(Control.PRESET_FULL_RECT)
	lampo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var strato := CanvasLayer.new()
	strato.layer = 20
	add_child(strato)
	strato.add_child(lampo)
	var tw := create_tween()
	tw.tween_property(lampo, "color:a", .85, .08)
	tw.tween_property(lampo, "color:a", 0.0, 1.4).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_callback(strato.queue_free)
	_impazzisci_luci()
	_esplosioni(false)
	liv.salva_checkpoint("evasione")
	_mostra_obiettivo(TESTI.OBIETTIVO_GRATA)
	liv.sottotitoli.interrompi()
	liv.sottotitoli.sequenza(TESTI.IMPULSO)


func _impazzisci_luci() -> void:
	var tw := create_tween()
	for k in 8:
		tw.tween_callback(func() -> void:
			for n in _neon:
				(n[0] as Light3D).light_energy = n[1] * (randf() * 1.6 if k < 7 else .3))
		tw.tween_interval(.09 + randf() * .12)
	tw.tween_callback(func() -> void:
		for n in _neon:
			(n[0] as Light3D).light_color = (n[2] as Color).lerp(Color("#ff8a70"), .35)
		for s in _sirene:
			s.light_energy = 1.0)


## L'onda d'urto del cristallo: la vetrata del laboratorio e un pannello del controsoffitto. `silenziose`
## (ripristino dal checkpoint): solo lo stato finale, senza schegge, polvere né suoni.
func _esplosioni(silenziose: bool) -> void:
	var p22: Dictionary = liv.torre.piani[22].punti
	var v: Node3D = p22.vetrata
	v.hide()
	_scollega(v)
	if silenziose:
		return
	_schegge(v.global_position, Vector3(0, 0, 1))
	liv.suoni.suona("scintilla", v.global_position, 6.0)
	var buco: Vector3 = p22.buco_soffitto
	_lastra_cade(buco + Vector3(.3, -.1, -.2))
	_polvere(buco + Vector3(0, -.2, 0), Vector3(.5, .1, .5), 40, Vector3.DOWN)
	liv.suoni.suona("calcinacci", buco, 4.0)


func _mostra_obiettivo(testo: String) -> void:
	_obiettivo = testo
	_calibrazione = -1
	_aggiorna_obiettivo()


func _aggiorna_obiettivo() -> void:
	if _obiettivo == "":
		return
	var pct := int(clampf(_t / CALIBRA, 0.0, .97) * 100.0)
	if pct == _calibrazione:
		return
	_calibrazione = pct
	liv.sottotitoli.obiettivo(TESTI.CALIBRAZIONE % [_obiettivo, pct])


## Tab durante la fuga: l'E-07 si sta calibrando.
func cambio_negato() -> void:
	liv.sottotitoli.di(TESTI.CALIBRA_NEGATO[_negazioni % TESTI.CALIBRA_NEGATO.size()], 1.8)
	_negazioni += 1


# --- 2. La grata e il cunicolo -----------------------------------------------------------------

func _testo_grata() -> String:
	match stato:
		"pronta":
			if liv.stato.get("piede_di_porco", false):
				return "[E] Pry the grate open with the crowbar"
			return "Bolted down. I need something to lever it."
		"aperta":
			return "[E] Drop down"
	return ""


func _usa_grata() -> void:
	if stato == "pronta" and liv.stato.get("piede_di_porco", false):
		_apri_grata(true)
		liv.sottotitoli.interrompi()
		liv.sottotitoli.di(TESTI.GRATA_APERTA, 2.4)
		_mostra_obiettivo(TESTI.OBIETTIVO_CALATI)
	elif stato == "aperta":
		_lasciati_cadere()


## La grata salta di lato (la leva sotto il telaio); il buco resta aperto sul cunicolo.
func _apri_grata(effetti: bool) -> void:
	stato = "aperta"
	var g: Node3D = liv.torre.piani[22].punti.grata
	_scollega(g)
	var via := Transform3D(Basis.from_euler(Vector3(.05, .6, -.04)), _posa_grata.origin + Vector3(.95, .02, .55))
	if not effetti:
		g.global_transform = via
		return
	liv.suoni.suona("porta_urto", g.global_position, 2.0)
	liv.suoni.suona("calcio_muro", g.global_position, 4.0)
	liv.giocatore.scuoti(.3)
	var tw := create_tween()
	tw.tween_property(g, "global_transform", Transform3D(Basis.from_euler(Vector3(1.1, .3, .2)),
			_posa_grata.origin + Vector3(.4, .5, .3)), .22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(g, "global_transform", via, .28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: liv.suoni.suona("porta_urto", via.origin, -2.0))


## [E] sul buco aperto: un passo dentro e giù. La caduta è quella vera del giocatore (gravità, niente nero
## né spostamenti): a terra nel cunicolo parte la scena (`_process`, stato "giu").
func _lasciati_cadere() -> void:
	var g: CharacterBody3D = liv.giocatore
	var r: Rect2 = liv.torre.piani[22].GRATA
	var centro := Vector3(r.get_center().x, 0.0, r.get_center().y)
	var da := g.global_position
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		if stato != "aperta":
			return
		g.global_position.x = lerpf(da.x, centro.x, k)
		g.global_position.z = lerpf(da.z, centro.z, k), 0.0, 1.0, .3).set_trans(Tween.TRANS_SINE)


## A terra nel cunicolo, dopo la caduta dal buco della grata: tonfo, scossa, checkpoint e subito la scena.
func _a_terra_nel_cunicolo() -> void:
	stato = "sotto"
	var g: CharacterBody3D = liv.giocatore
	liv.suoni.suona("carne_caduta", g.global_position, 2.0)
	liv.suoni.suona("calcinacci", g.global_position + Vector3(0, .3, 0), -2.0)
	g.scuoti(.6)
	_t_sotto = 0.0
	liv.salva_checkpoint("cunicolo")
	_scena()


func _process(dt: float) -> void:
	# Nel palazzo di fronte, con l'orologio in mano: chi esce dallo squarcio cade nel vuoto.
	if stato == "orologio" and liv.giocatore.global_position.y < liv.palazzo.quota() - 2.5 and not _fatti.has("caduto"):
		_fatti["caduto"] = true
		Engine.time_scale = 1.0
		liv.vita.uccidi(liv.giocatore.global_position + Vector3(0, 3.0, 0))
		return
	if not in_corso() or not liv.attivo:
		return
	_t += dt
	for i in _sirene.size():
		_sirene[i].light_energy = 1.2 * maxf(sin(_t * 7.0 + i * 1.7), 0.0)
	_aggiorna_obiettivo()
	var g: CharacterBody3D = liv.giocatore
	var gp := g.global_position
	match stato:
		"aperta":
			# Dentro il buco della grata (con [E] o camminandoci sopra): si cade davvero.
			if gp.y < y - .6:
				stato = "giu"
		"giu":
			if g.is_on_floor() and gp.y < y21 + .6:
				_a_terra_nel_cunicolo()
		"sotto":
			# Ripartiti dal checkpoint del cunicolo: la scena si rifà subito (più corta).
			_scena()
		"caccia":
			var crepa: Vector3 = liv.torre.punto("crepa")
			if gp.x < -9.0 and not _fatti.has("devo_saltare"):
				_fatti["devo_saltare"] = true
				liv.sottotitoli.interrompi()
				liv.sottotitoli.di(TESTI.DEVO_SALTARE, 2.4)
				_mostra_obiettivo(TESTI.OBIETTIVO_SALTO)
			if gp.x < crepa.x + ZONA_SALTO + 1.5 and not _fatti.has("spazio"):
				_fatti["spazio"] = true
				liv.hud.messaggio("[Space] JUMP", 2.5)
			# Davanti alla crepa: Spazio (o un salto vero) e parte il salto guidato.
			if gp.x < crepa.x + ZONA_SALTO and absf(gp.z - crepa.z) < 1.3 \
					and (Input.is_action_just_pressed("g_salto") or (not g.is_on_floor() and g.velocity.y > 1.0)):
				_salta()


# --- 3. La scena nel cunicolo ----------------------------------------------------------------

## Appena calati: dal fondo versi fortissimi, la torcia punta lontano e nel fascio, nella nebbia, l'orda sta
## già arrivando (su pavimento, pareti e soffitto). Non si vede da dove viene: il cunicolo gira ad angolo in
## fondo. Poi la camera si gira: in fondo, a ovest, l'unica luce. "RUN!".
func _scena() -> void:
	if stato != "sotto":
		return
	stato = "scena"
	var g: CharacterBody3D = liv.giocatore
	var corta := _vista_prima
	liv.attivo = false
	liv.hud_vita.bande(true, .3)
	liv.sottotitoli.interrompi()
	liv.sottotitoli.obiettivo("")
	# Ci si gira verso il fondo, da dove vengono i versi.
	var fondo: Vector3 = liv.torre.punto("fondo_tunnel")
	g.velocity = Vector3.ZERO
	g.guarda_verso(Vector3(fondo.x, y21 + 1.62, 0.0), .45)
	# L'orda è già lungo il cunicolo: la testa a 13 m, viene avanti piano mentre la si guarda.
	orda.passo_incontro = 2.2
	orda.schiera(maxf(orda.proietta(g.global_position) - 13.0, 1.0))
	orda.in_scena = true
	# La torcia punta lontano: fascio lungo e stretto.
	var torcia: SpotLight3D = g.torcia
	var prima := [torcia.visible, torcia.spot_range, torcia.spot_angle, torcia.light_energy]
	torcia.visible = true
	torcia.spot_range = 40.0
	torcia.spot_angle = 14.0
	torcia.light_energy = prima[3] * 1.8
	liv.hud_vita.dissolvi_da_nero(.6)
	liv.suoni.suona("mostro_urlo", fondo + Vector3(-3.0, 1.0, 0), 9.0)
	get_tree().create_timer(.4).timeout.connect(func() -> void:
		liv.suoni.suona("mostro_urlo", fondo + Vector3(-6.0, 2.0, .5), 7.0))
	if not corta:
		liv.sottotitoli.sequenza(TESTI.CUNICOLO_ARRIVANO)
	await attendi(1.2 if corta else 2.6)
	# La camera si gira: in fondo al cunicolo, l'unica luce.
	var crepa: Vector3 = liv.torre.punto("crepa")
	var torna := create_tween().set_parallel()
	torna.tween_property(torcia, "spot_range", prima[1], .4)
	torna.tween_property(torcia, "spot_angle", prima[2], .4)
	torna.tween_property(torcia, "light_energy", prima[3], .4)
	await g.guarda_verso(crepa + Vector3(0, 1.4, 0), .55)
	torcia.visible = prima[0] or torcia.visible
	liv.sottotitoli.interrompi()
	liv.sottotitoli.di(TESTI.CUNICOLO_CORRI, 1.4)
	liv.hud_vita.bande(false, .3)
	create_tween().tween_property(_approdo, "light_energy", 3.0, 1.0)
	orda.in_scena = false
	orda.passo_incontro = 4.0
	if stato != "scena":
		return
	stato = "caccia"
	_vista_prima = true
	liv.attivo = true
	_mostra_obiettivo(TESTI.OBIETTIVO_CUNICOLO_CORRI)
	liv.hud.messaggio("[Shift] RUN", 2.5)


# --- 4. Il salto ------------------------------------------------------------------------------

## Salto guidato: su sul davanzale della crepa, fuori, un arco nel vuoto fino allo squarcio del palazzo di
## fronte. Il giocatore non lo governa (troppo lontano per un salto vero).
func _salta() -> void:
	if stato != "caccia":
		return
	stato = "salto"
	orda.raduna()
	# Dal palazzo di fronte si guarda su, alla crepa: il 21 resta acceso anche tre piani più in basso.
	liv.torre.tieni_visibili([21])
	_obiettivo = ""
	liv.sottotitoli.obiettivo("")
	liv.attivo = false
	var g: CharacterBody3D = liv.giocatore
	g.velocity = Vector3.ZERO
	var crepa: Vector3 = liv.torre.punto("crepa")
	var davanzale := Vector3(crepa.x - .25, y21 + .45, crepa.z)
	var a := Vector3(liv.palazzo.bordo_solaio() - 1.4, liv.palazzo.quota(), _z_approdo())
	liv.suoni.suona("respiro", null, 3.0)
	g.guarda_verso(a + Vector3(-3.0, .9, 0), .5)
	# Su sul davanzale, poi una parabola vera: poco slancio verso l'alto e giù di un piano (gravità 20 m/s²
	# come il giocatore); la velocità in avanti viene dal tempo di volo.
	var su := 3.2
	var giu := davanzale.y - a.y
	var durata := (su + sqrt(su * su + 40.0 * giu)) / 20.0
	var tw := create_tween()
	tw.tween_property(g, "global_position", davanzale, .18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(t: float) -> void:
		var k := t / durata
		var p := Vector3(lerpf(davanzale.x, a.x, k), davanzale.y + su * t - 10.0 * t * t, lerpf(davanzale.z, a.z, k))
		g.global_position = p, 0.0, durata, durata)
	# Un attimo di rallentatore a metà volo, sopra il vuoto.
	get_tree().create_timer(.18 + durata * .35).timeout.connect(func() -> void:
		var r := create_tween()
		r.tween_method(func(v: float) -> void: Engine.time_scale = v, 1.0, .6, .1)
		r.tween_interval(.18)
		r.tween_method(func(v: float) -> void: Engine.time_scale = v, .6, 1.0, .12))
	await tw.finished
	Engine.time_scale = 1.0
	g.global_position = a
	_fatti["atterrato"] = true
	liv.attivo = true
	await _atterrato()


## Atterrati nel palazzo di fronte, nel Dopo. Checkpoint qui: se l'orologio non si usa in tempo si
## riparte dall'atterraggio, non dalle shard.
func _atterrato() -> void:
	liv.attivo = false
	stato = "atterrato"
	var g: CharacterBody3D = liv.giocatore
	var a := g.global_position
	g.velocity = Vector3.ZERO
	g.scuoti(1.0)
	liv.suoni.suona("carne_caduta", a, 4.0)
	liv.suoni.suona("calcinacci", a + Vector3(1.0, .3, 0), 3.0)
	liv.suoni.suona("respiro", null, 2.0)
	var botta := create_tween()
	botta.tween_property(g.occhio, "position:y", .85, .12).set_trans(Tween.TRANS_QUAD)
	botta.tween_property(g.occhio, "position:y", g.ALTEZZA, .9).set_trans(Tween.TRANS_SINE).set_delay(.4)
	liv.salva_checkpoint("atterraggio")
	await get_tree().create_timer(.8).timeout
	await _finale()


## Ci si volta verso la torre: l'orda sul bordo, due scendono sulla facciata, una salta il vuoto. Mentre è
## in volo (rallentatore) l'E-07 è pronto: Tab, e si torna indietro nel Prima; lei sparisce a mezz'aria.
func _finale() -> void:
	var g: CharacterBody3D = liv.giocatore
	var palazzo: Node3D = liv.palazzo
	var a := g.global_position
	var bordo: Vector3 = liv.torre.punto("crepa")
	await g.guarda_verso(bordo + Vector3(0, -.3, 0), 1.1)
	_lampo(bordo + Vector3(-1.5, 3.0, 0))
	liv.sottotitoli.sequenza(TESTI.ARRIVANO)
	var staccate: Array = orda.stacca(3)
	# Due scendono sulla facciata della torre (a filo del muro, fuori dalla crepa) e restano lì aggrappate.
	var facciata := M.X0 - .02
	if staccate.size() > 0:
		_su_parete(staccate[0], Vector3(facciata, y21 + 2.2, bordo.z - 1.4), Vector3(facciata, y21 - 5.6, bordo.z - 2.1), Vector3(-1, 0, 0), 2.5)
	if staccate.size() > 1:
		_su_parete(staccate[1], Vector3(facciata, y21 + 2.4, bordo.z + 1.5), Vector3(facciata, y21 - 4.8, bordo.z + 2.3), Vector3(-1, 0, 0), 2.3)
	# Un passo indietro, d'istinto, lontano dal bordo.
	# Resta vicino al bordo: tre piani sotto la crepa, più indietro il solaio di sopra la nasconderebbe.
	var indietro := Vector3(minf(a.x, palazzo.bordo_solaio() - 1.1) - .2, a.y, a.z)
	create_tween().tween_property(g, "global_position", indietro, .5).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(1.1).timeout
	if staccate.size() < 3:
		_salvo()
		return
	# Una salta il vuoto verso di lui. Il tempo rallenta: l'E-07 è pronto, tocca al giocatore.
	var m: CharacterBody3D = staccate[2]
	# Arriva dritta sugli occhi del giocatore, che guarda la crepa: la si vede venire per tutto il salto e
	# si ferma a un braccio (più vicino la testa entrava nella telecamera e spariva).
	var occhio: Vector3 = g.occhio.global_position
	var verso_crepa := (bordo + Vector3(0, .6, 0) - occhio).normalized()
	var presa: Vector3 = occhio + verso_crepa * 1.15 + Vector3(0, -.75, 0)
	var partenza := m.global_position
	var verso := presa - partenza
	m.rotation.y = atan2(verso.x, verso.z)
	# In volo per tutto il salto (la parte in aria del Pounce, tirata sui 1,4 s), poi la ricezione.
	m.suona_clip(&"Volo" if m.anim.has_animation(&"Volo") else &"Pounce", .05, .26)
	if m.anim.has_animation(&"Volo"):
		m.anim.seek(.45, true)
	liv.suoni.suona("mostro_urlo", partenza + Vector3(0, 1.0, 0), 10.0)
	_lampo(bordo + Vector3(-2.5, 2.0, 0))
	stato = "orologio"
	liv.cambio_sbloccato = true
	liv.attivo = true
	_obiettivo = ""
	liv.sottotitoli.obiettivo(TESTI.OROLOGIO)
	liv.hud.messaggio(TESTI.OROLOGIO_AIUTO, 3.0)
	liv.suoni.suona("codice_ok", null, 4.0)
	Engine.time_scale = .22
	var salto := create_tween()
	salto.tween_method(func(k: float) -> void:
		if stato != "orologio":
			return
		var p := partenza.lerp(presa, k)
		p.y += sin(PI * k) * .7
		m.global_position = p
		m.supporto.transform = m.supporto.transform.interpolate_with(Transform3D.IDENTITY, .3)
		# Tornato indietro nel Prima: lei non esiste più, sparisce a mezz'aria.
		if liv.epoca == liv.PRIMA:
			_salvo(m), 0.0, 1.0, 1.4)
	await salto.finished
	if stato != "orologio":
		return
	# Ancora nel Dopo (o a metà del cambio): se il cambio è partito, si aspetta che finisca.
	if g.in_cambio or g.preparo_cambio:
		while (g.in_cambio or g.preparo_cambio) and liv.epoca == liv.DOPO:
			await get_tree().process_frame
		if liv.epoca == liv.PRIMA:
			_salvo(m)
			return
	# Non l'ha usato in tempo: lo prende.
	stato = "atterrato"
	Engine.time_scale = 1.0
	liv.cambio_sbloccato = false
	liv.sottotitoli.obiettivo("")
	m.suona_clip(&"Lunge", .05, 1.3)
	liv.suoni.suona("mostro_attacco", m.global_position + Vector3(0, 1.0, 0), 8.0)
	liv.vita.uccidi(m.global_position + Vector3(0, 1.2, 0))


## Tornato indietro in tempo: il Prima delle 05:58, silenzio, l'ufficio intatto. Fine della fase.
func _salvo(m: CharacterBody3D = null) -> void:
	if stato == "salvo" or stato == "finita":
		return
	stato = "salvo"
	_fatti["salvo"] = true
	# Tornati nel Prima, il salto ha bruciato la carica: niente più cambio d'epoca nel resto della torre (si
	# rifà al magazzino, Game/Deposito/deposito.gd, che lo sblocca da sé). Fabio, 25/11.
	liv.cambio_sbloccato = false
	if m:
		m.hide()
		m.process_mode = Node.PROCESS_MODE_DISABLED
	liv.sottotitoli.obiettivo("")
	liv.sottotitoli.interrompi()
	var rallenta := create_tween()
	rallenta.tween_method(func(v: float) -> void: Engine.time_scale = v, Engine.time_scale, 1.0, .25)
	await rallenta.finished
	Engine.time_scale = 1.0
	liv.attivo = false
	var g: CharacterBody3D = liv.giocatore
	liv.suoni.pioggia(false, .4)
	liv.suoni.ambiente(liv.PRIMA, .6)
	await get_tree().create_timer(1.2).timeout
	# Due passi indietro, dentro l'ufficio delle 05:58, e lo sguardo nella stanza.
	var dentro := g.global_position + Vector3(-1.6, 0, 0)
	create_tween().tween_property(g, "global_position", dentro, 1.2).set_trans(Tween.TRANS_SINE)
	await g.guarda_verso(dentro + Vector3(-5.0, 1.3, -.6), 1.6)
	await liv.sottotitoli.sequenza(TESTI.SALTO_PRIMA)
	stato = "finita"
	# Niente nero: il montacarichi, il garage, il camion del convoglio (fine_fase.gd).
	liv.fine_fase.apri_uscita()


## Lampo: il cielo si accende (esterno.gd) e una luce fredda e fortissima tra i due palazzi, due volte.
func _lampo(p: Vector3) -> void:
	if liv.get("esterno"):
		liv.esterno.fulmine(1.0)
	var l := OmniLight3D.new()
	l.light_color = Color("#d9e6ff")
	l.omni_range = 16.0
	l.omni_attenuation = .8
	l.light_energy = 0.0
	l.layers = liv.L_COMUNE | liv.L_EPOCA[liv.DOPO]
	l.light_cull_mask = liv.L_COMUNE | liv.L_EPOCA[liv.DOPO]
	liv.add_child(l)
	l.global_position = p
	var tw := create_tween()
	for forza in [6.0, 3.5]:
		tw.tween_property(l, "light_energy", forza, .02)
		tw.tween_interval(randf_range(.07, .14))
		tw.tween_property(l, "light_energy", 0.0, .05)
		tw.tween_interval(randf_range(.06, .16))
	tw.tween_callback(l.queue_free)


## Una creatura sulla parete (normale `n`) che va da `da` ad `a` in `durata` secondi.
## Di corsa giù per la facciata (mai ferma sul muro): arrivata in fondo, fuori vista, sparisce.
func _su_parete(m: CharacterBody3D, da: Vector3, a: Vector3, n: Vector3, durata: float) -> void:
	m.suona_clip(&"Gallop", .2)
	m.anim.speed_scale = clampf(da.distance_to(a) / durata / m.PASSO_GALOPPO, .9, 1.4)
	var tw := m.create_tween()
	tw.tween_method(func(k: float) -> void:
		var p := da.lerp(a, k)
		var dir := (a - da).normalized()
		var avanti := (dir - n * dir.dot(n)).normalized()
		var x := n.cross(avanti).normalized()
		m.global_position = p
		m.supporto.global_transform = Transform3D(Basis(x, n, avanti), p), 0.0, 1.0, durata).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	# Ferma sul muro, aggrappata, a guardare giù.
	tw.tween_callback(func() -> void:
		m.anim.speed_scale = 1.0
		m.suona_clip(&"Idle_Quadruped", .3))


# --- Morte e checkpoint ---------------------------------------------------------------------

func _preso(_m: CharacterBody3D) -> void:
	liv.sottotitoli.interrompi()


func salva() -> Variant:
	return {"stato": stato}


## Dal checkpoint delle shard (dopo l'impulso, grata chiusa), da quello del cunicolo (appena calati, prima
## della scena) o da quello dell'atterraggio nel palazzo di fronte (si rifà il finale).
func ripristina(dati: Variant) -> void:
	var d: Dictionary = dati if dati is Dictionary else {}
	var salvato: String = d.get("stato", "attesa")
	Engine.time_scale = 1.0
	if liv.epoca != liv.DOPO:
		liv.imposta_epoca(liv.DOPO)
	orda.reset()
	orda.in_scena = false
	for n in _detriti:
		if is_instance_valid(n):
			n.queue_free()
	_detriti.clear()
	_fatti.clear()
	var p22: Dictionary = liv.torre.piani[22].punti
	for nome in ["grata", "vetrata"]:
		var nodo: Node3D = p22[nome]
		nodo.show()
		_ricollega(nodo)
	(p22.grata as Node3D).global_transform = _posa_grata
	for n in _neon:
		var l: Light3D = n[0]
		l.visible = true
		l.light_energy = n[1]
		l.light_color = n[2]
	for s in _sirene:
		s.light_energy = 0.0
	_approdo.light_energy = 0.0
	_t = 0.0
	_obiettivo = ""
	stato = "attesa"
	liv.torre.tieni_visibili([21] if salvato in ["atterrato", "orologio"] else [])
	if salvato in ["pronta", "aperta", "giu", "sotto", "scena", "caccia", "salto", "atterrato", "orologio"]:
		stato = "pronta"
		liv.cambio_sbloccato = false
		_nascondi_laboratorio()
		for n in _neon:
			(n[0] as Light3D).light_energy = n[1] * .3
			(n[0] as Light3D).light_color = (n[2] as Color).lerp(Color("#ff8a70"), .35)
		_esplosioni(true)
		_mostra_obiettivo(TESTI.OBIETTIVO_GRATA)
	if salvato in ["sotto", "scena", "caccia", "salto"]:
		# Nel cunicolo, appena calati: la grata è aperta, la scena si rifà (più corta).
		_apri_grata(false)
		stato = "sotto"
		_t_sotto = 0.0
		_mostra_obiettivo(TESTI.OBIETTIVO_CUNICOLO)
	if salvato in ["atterrato", "orologio"]:
		# Di nuovo nel palazzo di fronte, appena atterrati: l'orda già nella crepa, si rifà il finale.
		_apri_grata(false)
		stato = "atterrato"
		_obiettivo = ""
		liv.sottotitoli.obiettivo("")
		_fatti["atterrato"] = true
		orda.al_bordo()
		_approdo.light_energy = 3.0
		_riprendi_finale.call_deferred()


func _riprendi_finale() -> void:
	await get_tree().process_frame
	liv.attivo = false
	await _finale()


# --- Aiuti ------------------------------------------------------------------------------------

func _nascondi_laboratorio() -> void:
	for m in liv.laboratorio.mostri.values():
		if not m.e_viva():
			continue
		m.hide()
		m.process_mode = Node.PROCESS_MODE_DISABLED


func _scollega(nodo: Node3D) -> void:
	for f in nodo.find_children("*", "CollisionShape3D", true, false):
		(f as CollisionShape3D).set_deferred("disabled", true)


func _ricollega(nodo: Node3D) -> void:
	for f in nodo.find_children("*", "CollisionShape3D", true, false):
		(f as CollisionShape3D).set_deferred("disabled", false)


func _lastra_cade(p: Vector3) -> void:
	var corpo := RigidBody3D.new()
	corpo.collision_layer = 0
	corpo.collision_mask = 1
	var forma := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(.6, .03, .6)
	forma.shape = s
	corpo.add_child(forma)
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = s.size
	mi.mesh = b
	mi.material_override = liv.torre.mat.soffitto
	corpo.add_child(mi)
	liv.torre.radici[22].add_child(corpo)
	corpo.global_position = p
	corpo.angular_velocity = Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
	_detriti.append(corpo)


func _polvere(p: Vector3, estensione: Vector3, quanti: int, verso: Vector3) -> void:
	var fumo := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(.42, .42)
	if _mat_polvere == null:
		_mat_polvere = StandardMaterial3D.new()
		_mat_polvere.albedo_texture = _sbuffo()
		_mat_polvere.albedo_color = Color(.6, .57, .52, .5)
		_mat_polvere.vertex_color_use_as_albedo = true
		_mat_polvere.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_polvere.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_mat_polvere.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		_mat_polvere.disable_receive_shadows = true
	q.material = _mat_polvere
	var svanisce := Gradient.new()
	svanisce.set_color(0, Color(1, 1, 1, .9))
	svanisce.set_color(1, Color(1, 1, 1, 0))
	fumo.color_ramp = svanisce
	fumo.mesh = q
	fumo.amount = quanti
	fumo.one_shot = true
	fumo.explosiveness = .85
	fumo.lifetime = 2.4
	fumo.direction = verso
	fumo.spread = 60.0
	fumo.initial_velocity_min = .4
	fumo.initial_velocity_max = 1.8
	fumo.gravity = Vector3(0, -.4, 0)
	fumo.damping_min = 1.0
	fumo.damping_max = 2.0
	fumo.scale_amount_min = .6
	fumo.scale_amount_max = 1.8
	fumo.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fumo.emission_box_extents = estensione
	liv.torre.radici[22].add_child(fumo)
	fumo.global_position = p
	fumo.emitting = true
	_detriti.append(fumo)


## Sbuffo morbido (gradiente radiale), creato una volta.
static var _tex_sbuffo: Texture2D
func _sbuffo() -> Texture2D:
	if _tex_sbuffo == null:
		var gr := Gradient.new()
		gr.set_color(0, Color(1, 1, 1, 1))
		gr.set_color(1, Color(1, 1, 1, 0))
		gr.add_point(.45, Color(1, 1, 1, .45))
		var tex := GradientTexture2D.new()
		tex.gradient = gr
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(.5, .5)
		tex.fill_to = Vector2(.5, 0)
		tex.width = 64
		tex.height = 64
		_tex_sbuffo = tex
	return _tex_sbuffo


func _schegge(p: Vector3, verso: Vector3) -> void:
	var schegge := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(.05, .08)
	if _mat_schegge == null:
		_mat_schegge = StandardMaterial3D.new()
		_mat_schegge.albedo_color = Color(.7, .85, .85, .6)
		_mat_schegge.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_schegge.roughness = .05
		_mat_schegge.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = _mat_schegge
	schegge.mesh = q
	schegge.amount = 120
	schegge.one_shot = true
	schegge.explosiveness = .95
	schegge.lifetime = 1.4
	schegge.direction = verso
	schegge.spread = 50.0
	schegge.initial_velocity_min = 2.0
	schegge.initial_velocity_max = 5.5
	schegge.gravity = Vector3(0, -9.8, 0)
	schegge.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	schegge.emission_box_extents = Vector3(1.6, .55, .05)
	liv.torre.radici[22].add_child(schegge)
	schegge.global_position = p
	schegge.emitting = true
	_detriti.append(schegge)


## Effetti della fuga (polvere, schegge) disegnati una volta durante il caricamento, a schermo nero, davanti
## alla camera: la scheda video li compila lì. Prima la prima esplosione fermava il gioco per più di un
## secondo (1,28 s misurati), il tempo di compilarli.
func _riscalda() -> void:
	await get_tree().process_frame
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var davanti := cam.global_position - cam.global_basis.z * 2.0
	var radice: Node3D = liv.torre.radici[22]
	var prima := _detriti.size()
	var visibile_prima := radice.visible
	radice.visible = true
	_schegge(davanti, Vector3.UP)
	_polvere(davanti, Vector3(.2, .2, .2), 4, Vector3.UP)
	var nodi: Array[Node] = []
	for i in range(prima, _detriti.size()):
		nodi.append(_detriti[i])
	_detriti.resize(prima)
	for n in nodi:
		if n is Node3D:
			(n as Node3D).global_position = davanti
	for k in 3:
		await RenderingServer.frame_post_draw
	radice.visible = visibile_prima
	for n in nodi:
		if is_instance_valid(n):
			n.queue_free()

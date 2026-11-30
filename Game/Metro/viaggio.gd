extends Node
## Il viaggio sul treno speciale della Linea S, in due metà.
##
## `parti()` (Halden Cross): il giocatore entra dalla porta più vicina e si gira verso le porte;
## da lì in poi può guardarsi intorno col mouse. Il segnale suona, le porte si chiudono su tutti e
## due i lati, i freni sfiatano e il treno parte con uno strattone. In galleria le lampade passano
## nei finestrini, la carrozza oscilla, i carrelli battono sui giunti; a metà corsa la linea
## aerea fa arco e le luci si spengono per un attimo. Poi dissolvenza al nero.
## `arriva()` (Service Annex): si riparte dal nero già in corsa, in galleria; la banchina entra
## nei finestrini, i freni stridono, uno strattone, lo sfiato, il segnale e le porte del lato
## banchina si aprono. Allora tornano l'HUD, l'arma e i comandi: si scende da soli, senza scena.
##
## La galleria di Halden è lunga 180 m: durante la corsa, quando tutto il treno è già dentro,
## lo si riporta indietro di un multiplo del passo dei moduli (40 m, una nicchia ogni quattro
## moduli), così la galleria sembra non finire.

signal finito

const CHIUSURA := 1.3
const APERTURA := 1.1
## Corsa di un'anta (metà del vano da 1,3 m).
const CORSA_ANTA := .655
const SUONI := "res://Game/Audio/Treno/%s.wav"
## Passo dei moduli di galleria che si ripetono identici (nicchia ogni quattro).
const PASSO_GALLERIA := 40.0
## Distanza tra due giunti della rotaia e tra i due carrelli di una carrozza.
const GIUNTO := 18.0
const CARRELLI := 11.5

var L: Node3D
var carrozze: Array[Node3D] = []
var nero: ColorRect
var titolo: Label
var annuncio: Label
var motore: AudioStreamPlayer
var aria: AudioStreamPlayer
var velocita := 0.0
var _ancora := Vector3.ZERO
var _tempo := 0.0
var _strada := 0.0
var _prossimo_giunto := GIUNTO
var _secondo_carrello := INF
var _arco: OmniLight3D


func _init(livello: Node3D, treno: Array[Node3D]) -> void:
	L = livello
	carrozze = treno


func _ready() -> void:
	var strato := CanvasLayer.new()
	strato.layer = 20
	add_child(strato)
	nero = ColorRect.new()
	nero.color = Color.BLACK
	nero.set_anchors_preset(Control.PRESET_FULL_RECT)
	nero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nero.modulate.a = 0.0
	strato.add_child(nero)
	var tema: Theme = load("res://Game/UI/tema.tres")
	titolo = Label.new()
	titolo.theme = tema
	titolo.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	titolo.grow_horizontal = Control.GROW_DIRECTION_BOTH
	titolo.grow_vertical = Control.GROW_DIRECTION_BOTH
	titolo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titolo.add_theme_font_size_override("font_size", 26)
	titolo.add_theme_color_override("font_color", Color("#e8dcc0"))
	titolo.modulate.a = 0.0
	strato.add_child(titolo)
	# Annunci di bordo: sottotitoli in basso al centro.
	annuncio = Label.new()
	annuncio.theme = tema
	annuncio.theme_type_variation = "Didascalia"
	annuncio.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	annuncio.grow_horizontal = Control.GROW_DIRECTION_BOTH
	annuncio.offset_top = -110
	annuncio.offset_bottom = -70
	annuncio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	annuncio.add_theme_font_size_override("font_size", 19)
	annuncio.add_theme_color_override("font_color", Color("#f0e2bc"))
	annuncio.add_theme_color_override("font_outline_color", Color(0, 0, 0, .85))
	annuncio.add_theme_constant_override("outline_size", 6)
	annuncio.modulate.a = 0.0
	strato.add_child(annuncio)
	motore = _lettore("motore", true)
	aria = _lettore("galleria", true)


func _lettore(nome: String, in_loop: bool) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var s := load(SUONI % nome) as AudioStream
	if s is AudioStreamWAV and in_loop:
		var w := (s as AudioStreamWAV).duplicate() as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * w.mix_rate)
		s = w
	p.stream = s
	p.bus = "Effetti" if AudioServer.get_bus_index("Effetti") >= 0 else "Master"
	p.volume_db = -80.0
	add_child(p)
	return p


func _suona(nome: String, db := 0.0, tono := 1.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = load(SUONI % nome)
	p.bus = "Effetti" if AudioServer.get_bus_index("Effetti") >= 0 else "Master"
	p.volume_db = db
	p.pitch_scale = tono
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


# --- Porte ------------------------------------------------------------------------------------

## Ante di un fianco della carrozza: «East» (+X locale) o «West» (−X locale). Nel modello sono
## tutte aperte.
func ante(carrozza: Node3D, lato := "East") -> Array[Node3D]:
	var elenco: Array[Node3D] = []
	var prefisso := "Door_" + lato
	for nodo: Node in carrozza.get_children():
		if nodo is MeshInstance3D and String(nodo.name).begins_with(prefisso):
			elenco.append(nodo)
	return elenco


## Il fianco della carrozza che guarda nella direzione `verso` (nel livello).
static func lato_verso(carrozza: Node3D, verso: Vector3) -> String:
	return "East" if (carrozza.transform.basis * Vector3.RIGHT).dot(verso) > 0.0 else "West"


## Centri dei vani porta del fianco «East», in coordinate del livello.
static func vani(carrozza: Node3D, lato := "East") -> Array[Vector3]:
	var centri: Array[Vector3] = []
	var x := 1.278 if lato == "East" else -1.278
	for z in [5.82, 1.95, -1.95, -5.82]:
		centri.append(carrozza.transform * Vector3(x, 1.05, z))
	return centri


## Rotazione Y del giocatore che, dentro la carrozza, guarda verso le porte del fianco dato.
static func verso_porte(carrozza: Node3D, lato := "East") -> float:
	var fuori := carrozza.transform.basis * (Vector3.RIGHT if lato == "East" else Vector3.LEFT)
	return atan2(-fuori.x, -fuori.z)


func _posa_anta(anta: Node3D, chiusa: float) -> float:
	var verso := -1.0 if String(anta.name).ends_with("_Pair") else 1.0
	if not anta.has_meta("aperta"):
		anta.set_meta("aperta", anta.position.z)
	var aperta: float = anta.get_meta("aperta")
	return lerpf(aperta, aperta - verso * CORSA_ANTA, chiusa)


func _muovi_ante(chiudi: bool, durata: float, lati := ["East", "West"]) -> void:
	for c in carrozze:
		for lato: String in lati:
			for anta in ante(c, lato):
				L.create_tween().tween_property(anta, "position:z", _posa_anta(anta, 1.0 if chiudi else 0.0), durata) \
						.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func chiudi_subito() -> void:
	for c in carrozze:
		for lato in ["East", "West"]:
			for anta in ante(c, lato):
				anta.position.z = _posa_anta(anta, 1.0)


## Treno fermo senza l'arrivo (da "Continue" o nelle prove): aperte solo le porte del lato banchina, come
## le lascia `arriva()`. Le ante dell'altro lato darebbero sulla fossa dei binari.
func ferma_in_banchina(banchina: Vector3) -> void:
	chiudi_subito()
	for c in carrozze:
		for anta in ante(c, lato_verso(c, banchina)):
			anta.position.z = _posa_anta(anta, 0.0)


# --- Giocatore, HUD e luci di bordo -----------------------------------------------------------

func _blocca(g: CharacterBody3D, subito := false) -> void:
	L.attivo = false
	g.velocity = Vector3.ZERO
	g.set_physics_process(false)
	g.lente_rect.hide()
	g.bersaglio = null
	L.hud.mostra_azione("")
	g.arma.mira_richiesta = false
	# Vita, colpi e obiettivo della base comune (livello_base.gd): spariscono con l'HUD.
	if L.get("hud_vita"):
		L.hud_vita.visible = false
	if L.get("sottotitoli"):
		L.sottotitoli.obiettivo("")
		L._obiettivo = ""
	var radice: CanvasItem = L.hud.get_node("Radice")
	if subito:
		radice.modulate.a = 0.0
		g.arma.visible = false
		return
	L.create_tween().tween_property(radice, "modulate:a", 0.0, .5)
	var t := L.create_tween()
	t.tween_property(g.arma, "position:y", -.45, .45)
	t.tween_callback(func(): g.arma.visible = false)


func _sblocca(g: CharacterBody3D) -> void:
	g.sguardo_libero = false
	L.create_tween().tween_property(g.occhio, "position:y", OCCHIO_IN_PIEDI, .45) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	g.arma.visible = true
	g.arma.position.y = -.45
	L.create_tween().tween_property(g.arma, "position:y", 0.0, .5).set_trans(Tween.TRANS_SINE)
	L.create_tween().tween_property(L.hud.get_node("Radice"), "modulate:a", 1.0, .6)
	if L.get("hud_vita"):
		L.hud_vita.visible = true
	g.occhio.rotation.z = 0.0
	g.set_physics_process(true)
	L.attivo = true


func _annuncia(testo: String, durata := 3.6) -> void:
	annuncio.text = testo
	var t := L.create_tween()
	t.tween_property(annuncio, "modulate:a", 1.0, .25)
	t.tween_interval(durata)
	t.tween_property(annuncio, "modulate:a", 0.0, .5)


func _luci_bordo(accese: bool, energia := 1.0) -> void:
	for c in carrozze:
		for luce: Node in c.find_children("*", "OmniLight3D", true, false):
			(luce as OmniLight3D).visible = accese
			if accese:
				(luce as OmniLight3D).light_energy = .9 * energia
		var pannelli := c.get_node_or_null("InteriorLights") as Node3D
		if pannelli:
			pannelli.visible = accese


## In galleria le luci di bordo arrivano meno lontano: le pareti restano scure e le lampade
## che passano si leggono nei finestrini.
func _portata_bordo(raggio: float, durata: float) -> void:
	for c in carrozze:
		for luce: Node in c.find_children("*", "OmniLight3D", true, false):
			if luce == _arco:
				continue
			L.create_tween().tween_property(luce, "omni_range", raggio, durata)
			L.create_tween().tween_property(luce, "omni_attenuation", .8 if raggio < 4.0 else 1.2, durata)


## Lampade di galleria: due file di plafoniere (una per parete) ogni 10 m, che nei finestrini
## passano come strisce. Solo nell'epoca `ep`.
func lampade(asse_x: float, ferro: float, z_da: float, z_a: float, ep_bit: int) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(.06, .09, 1.1)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("#ffd9a0")
	mesh.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	var posti: Array[Vector3] = []
	var z := z_da
	# I moduli hanno già la loro plafoniera sulla parete +X (L_strip, x 2,18): qui si aggiunge
	# la fila sulla parete −X, sfalsata di mezzo modulo.
	while z > z_a:
		posti.append(Vector3(asse_x - 2.16, ferro + 2.36, z))
		z -= 10.0
	mm.instance_count = posti.size()
	for i in posti.size():
		mm.set_instance_transform(i, Transform3D(Basis(), posti[i]))
	var mi := MultiMeshInstance3D.new()
	mi.name = "LampadeGalleria"
	mi.multimesh = mm
	mi.layers = ep_bit
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	L.add_child(mi)


# --- Corsa ----------------------------------------------------------------------------------

## Un passo della corsa (le carrozze sono già state spostate di `passo` metri): aggiorna rumori,
## giunti e oscillazione e riporta il giocatore al suo posto nella carrozza.
func _avanza(g: CharacterBody3D, carrozza: Node3D, passo: float, dt: float) -> void:
	_tempo += dt
	_strada += passo
	# Rumori: il rombo sale di tono e di volume con la velocità; l'aria della galleria pure.
	var k := clampf(velocita / 22.0, 0.0, 1.0)
	motore.pitch_scale = .55 + k * .75
	motore.volume_db = lerpf(-14.0, -3.0, sqrt(k)) if velocita > .05 else -30.0
	aria.volume_db = lerpf(-40.0, -6.0, k)
	aria.pitch_scale = .8 + k * .5
	# Giunti: ogni 18 m il carrello davanti, poi quello dietro.
	if _strada >= _prossimo_giunto:
		_prossimo_giunto += GIUNTO
		_secondo_carrello = _strada + CARRELLI
		_giunto(g, k)
	elif _strada >= _secondo_carrello:
		_secondo_carrello = INF
		_giunto(g, k * .8)
	# Oscillazione della cassa: rollio lento e un poco di beccheggio, più forte in velocità.
	var lato := carrozza.transform.basis * Vector3.RIGHT
	var ondeggia := sin(_tempo * 1.7) * .012 + sin(_tempo * 4.3) * .004
	var sobbalzo := sin(_tempo * 9.0) * .0025 + sin(_tempo * 23.0) * .0012
	g.position = carrozza.transform * _ancora + lato * ondeggia * k + Vector3(0, sobbalzo * k, 0)
	if g.get("_scossa") == null or float(g._scossa) <= 0.0:
		g.occhio.rotation.z = (sin(_tempo * 1.7 + .4) * .006 + sin(_tempo * 3.1) * .002) * k


func _giunto(g: CharacterBody3D, k: float) -> void:
	if k < .08:
		return
	_suona("giunto", lerpf(-16.0, -4.0, k), .85 + k * .3)
	g.scuoti(.12 * k)


## Altezza dell'occhio da seduti. I finestrini della carrozza vanno da 0,70 a 1,47 m sopra il
## pavimento: in piedi (occhio a 1,65 m) si vede solo la fascia sopra di loro, da seduti si
## guarda fuori.
const OCCHIO_SEDUTO := 1.12
## Distanza dal centro della carrozza a cui si sta seduti all'arrivo (la panca comincia a 0,87 m).
const BORDO_PANCA := .55
const OCCHIO_IN_PIEDI := 1.65


## Il posto sulla panca di fronte ai finestrini del fianco `lato`, nella campata più vicina a
## `vicino` (coordinate del livello). Restituisce il punto ai piedi, nel livello.
static func posto(carrozza: Node3D, lato: String, vicino: Vector3) -> Vector3:
	var q := carrozza.transform.affine_inverse() * vicino
	var z := 0.0
	for campata in [-3.885, 0.0, 3.885]:
		if absf(q.z - campata) < absf(q.z - z):
			z = campata
	var x := -.9 if lato == "East" else .9
	return carrozza.transform * Vector3(x, 1.07, z)


func _siedi(g: CharacterBody3D, carrozza: Node3D, sedile: Vector3, lato: String, durata: float) -> void:
	var verso := verso_porte(carrozza, lato)
	var t := L.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(g, "position", sedile, durata)
	t.parallel().tween_property(g, "rotation:y", g.rotation.y + wrapf(verso - g.rotation.y, -PI, PI), durata)
	t.parallel().tween_property(g.occhio, "rotation:x", deg_to_rad(-2.0), durata)
	t.parallel().tween_property(g.occhio, "position:y", OCCHIO_SEDUTO, durata * .6).set_delay(durata * .4)
	await t.finished


## Halden Cross: dalla banchina dentro la carrozza, ci si siede di fronte ai finestrini del
## lato banchina, poi la partenza.
func parti(carrozza: Node3D, vano: Vector3, lato := "East") -> void:
	var g: CharacterBody3D = L.giocatore
	_blocca(g)
	lampade(6.8, -15.05, -136.0, -326.0, L._bit(0))
	var fuori := carrozza.transform.basis * (Vector3.RIGHT if lato == "East" else Vector3.LEFT)
	var dentro := vano - fuori * 1.15
	var t := L.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(g, "position", Vector3(dentro.x, vano.y + .02, dentro.z), .8)
	await t.finished
	await _siedi(g, carrozza, posto(carrozza, lato, vano), lato, 1.1)
	# Da qui il giocatore viaggia agganciato alla carrozza e può guardarsi intorno.
	_ancora = carrozza.transform.affine_inverse() * g.position
	g.sguardo_libero = true
	motore.play()
	aria.play()
	motore.volume_db = -30.0
	motore.pitch_scale = .5
	await _pausa(.5)
	_suona("campanella", -6.0)
	_annuncia("«Line S special to Service Annex. Stand clear of the doors.»", 3.4)
	await _pausa(1.4)
	_suona("porte", -4.0)
	_muovi_ante(true, CHIUSURA)
	await _pausa(CHIUSURA + .35)
	g.scuoti(.25)
	await _pausa(.6)
	_suona("sfiato", -8.0)
	await _pausa(.7)
	# Strattone e partenza: prima piano (la banchina scivola via), poi accelera fino a 22 m/s.
	g.scuoti(.55, -1.0)
	var origine: Array[float] = []
	for c in carrozze:
		origine.append(c.position.z)
	var percorso := 0.0
	var ricicli := 0
	var tempo := 0.0
	var blackout := false
	var dissolvenza := false
	var in_galleria := false
	var DURATA := 17.5
	while tempo < DURATA:
		var dt := L.get_process_delta_time()
		tempo += dt
		var accelerazione := 1.1 if tempo < 2.5 else 2.6
		velocita = minf(velocita + accelerazione * dt, 22.0)
		var passo := velocita * dt
		percorso += passo
		# Riciclo della galleria: quando tutto il treno è dentro, lo si riporta indietro di 40 m.
		if percorso - ricicli * PASSO_GALLERIA > 150.0:
			ricicli += 1
		for i in carrozze.size():
			carrozze[i].position.z = origine[i] - (percorso - ricicli * PASSO_GALLERIA)
		_avanza(g, carrozza, passo, dt)
		if not in_galleria and percorso > 40.0:
			in_galleria = true
			_portata_bordo(2.7, 2.0)
			L.create_tween().tween_property(L.ambienti[0], "ambient_light_energy", .14, 3.0)
			L.create_tween().tween_property(L.ambienti[0], "fog_density", .022, 3.0)
			_annuncia("«This is a Temporal Operations service. Next and only stop: Service Annex.»", 4.0)
		if not blackout and tempo > 10.5:
			blackout = true
			_blackout(g)
		# Il Lab A-07 si costruisce nei bui del viaggio: la galleria non finisce finché non è pronto.
		if not dissolvenza and tempo > DURATA - 2.6 and not _laboratorio_pronto():
			DURATA = tempo + 2.6
		if tempo > DURATA - 2.2 and not dissolvenza:
			dissolvenza = true
			L.create_tween().tween_property(nero, "modulate:a", 1.0, 1.8)
			var voce := L.create_tween()
			voce.tween_property(motore, "volume_db", -18.0, 2.0)
		await _fotogramma()
	titolo.text = "LINE S  ·  SERVICE ANNEX"
	var d := L.create_tween()
	d.tween_property(titolo, "modulate:a", 1.0, .6)
	await d.finished
	await _pausa(.4)
	finito.emit()



## A metà corsa la linea fa arco: lampi azzurri fuori dai finestrini, le luci di bordo si
## spengono e la carrozza sbanda; poi tornano a tremolare.
func _blackout(g: CharacterBody3D) -> void:
	var c: Node3D = carrozze[1]
	_arco = OmniLight3D.new()
	_arco.light_color = Color("#9cc8ff")
	_arco.omni_range = 9.0
	_arco.light_energy = 0.0
	_arco.layers = L._bit(0)
	_arco.light_cull_mask = L.L_COMUNE | L._bit(0)
	c.add_child(_arco)
	_arco.position = Vector3(1.9, 3.2, 2.0)
	_suona("scintilla", -2.0)
	for i in 3:
		_arco.light_energy = 7.0
		await _pausa(.05)
		_arco.light_energy = 0.0
		await _pausa(.07)
	_luci_bordo(false)
	g.scuoti(.7, 1.0)
	var calo := L.create_tween()
	calo.tween_property(motore, "pitch_scale", motore.pitch_scale * .7, .35)
	await _pausa(.25)
	_suona("scintilla", -6.0, .8)
	_arco.light_energy = 5.0
	await _pausa(.06)
	_arco.light_energy = 0.0
	await _pausa(1.0)
	for acceso in [true, false, true, false, true]:
		_luci_bordo(acceso, .7 if acceso else 1.0)
		await _pausa(.08 if acceso else .12)
	_luci_bordo(true)
	_arco.queue_free()


## Prima di ogni pezzo pesante del Lab A-07, che si costruisce di nascosto durante il viaggio (metro.gd): la linea fa
## arco, le luci di bordo saltano e il fermo dell'immagine cade nel buio della galleria; dopo tornano tremolando.
func buio(si: bool) -> void:
	if si:
		_suona("scintilla", -5.0, randf_range(.85, 1.1))
		_luci_bordo(false)
		return
	for acceso in [true, false, true, false]:
		_luci_bordo(acceso, .7 if acceso else 1.0)
		await _pausa(.06 if acceso else .09)
	_luci_bordo(true)


## Il laboratorio costruito di nascosto (nel gruppo «laboratorio_in_attesa») è pronto, o non c'è.
func _laboratorio_pronto() -> bool:
	var lab := L.get_tree().get_first_node_in_group("laboratorio_in_attesa")
	return lab == null or lab.get("pronto") == true


## Attese e fotogrammi del viaggio si fermano col menu di pausa (il timer di base corre anche in pausa).
func _pausa(s: float) -> void:
	await L.get_tree().create_timer(s, false).timeout


func _fotogramma() -> void:
	await L.get_tree().process_frame
	while L.get_tree().paused:
		await L.get_tree().process_frame


## Service Annex: si comincia dal nero, già in corsa nella galleria nord; la frenata porta la
## carrozza `carrozza` all'arresto con il giocatore davanti alle porte del lato banchina.
## `arresti` sono le posizioni finali delle carrozze lungo z; `verso` il senso di marcia lungo z.
## Il treno deve arrivare andando avanti come era partito: a Halden corre verso −Z con la testa
## «nord»; all'Annex è girato di 180°, quindi per andare avanti corre verso +Z.
func prepara_arrivo() -> void:
	nero.modulate.a = 1.0
	titolo.text = "LINE S  ·  SERVICE ANNEX"
	titolo.modulate.a = 1.0
	motore.play()
	aria.play()
	motore.pitch_scale = 1.1
	motore.volume_db = -14.0
	aria.volume_db = -10.0


func arriva(carrozza: Node3D, arresti: Array[float], banchina: Vector3, verso := 1.0) -> void:
	var g: CharacterBody3D = L.giocatore
	if nero.modulate.a < 1.0:
		prepara_arrivo()
	chiudi_subito()
	_blocca(g, true)
	var lato := lato_verso(carrozza, banchina)
	# Davanti a un vano porta, non a una parete: il secondo vano dalla testa.
	var vano: Vector3 = vani(carrozza, lato)[1]
	# Seduti di fronte ai finestrini del lato banchina: la banchina entra nei finestrini.
	_ancora = carrozza.transform.affine_inverse() * posto(carrozza, lato, vano)
	# Sul bordo della panca, non dentro: a 0,9 m dal centro la capsula (raggio 0,27) entrava nella
	# panca (da 0,87 m) e, tornati i comandi, il corpo veniva spinto fuori di colpo.
	_ancora.x = signf(_ancora.x) * BORDO_PANCA
	var corsa := 85.0
	for i in carrozze.size():
		carrozze[i].position.z = arresti[i] - verso * corsa
	g.rotation.y = verso_porte(carrozza, lato) + deg_to_rad(-20.0 * verso)
	g.occhio.rotation.x = deg_to_rad(-2.0)
	g.occhio.position.y = OCCHIO_SEDUTO
	g.occhio.rotation.z = 0.0
	g.position = carrozza.transform * _ancora
	g.sguardo_libero = true
	_portata_bordo(2.7, 0.0)
	var luce_amb: float = L.ambienti[0].ambient_light_energy
	var nebbia: float = L.ambienti[0].fog_density
	L.ambienti[0].ambient_light_energy = .14
	L.ambienti[0].fog_density = .02
	var t := L.create_tween()
	t.tween_interval(.5)
	t.tween_property(titolo, "modulate:a", 0.0, .8)
	t.parallel().tween_property(nero, "modulate:a", 0.0, 1.3)
	# 27 m di corsa a 18 m/s, poi frenata uniforme sui restanti 58 m: v² = 2 a s.
	velocita = 18.0
	var crociera := 27.0
	var decel := velocita * velocita / (2.0 * (corsa - crociera))
	var fatto := 0.0
	var frenando := false
	_annuncia("«Approaching Service Annex. This train terminates here.»", 3.6)
	while fatto < corsa - .001:
		var dt := L.get_process_delta_time()
		if fatto >= crociera:
			if not frenando:
				frenando = true
				_suona("freno", -5.0)
				_portata_bordo(6.5, 3.0)
				L.create_tween().tween_property(L.ambienti[0], "ambient_light_energy", luce_amb, 3.5)
				L.create_tween().tween_property(L.ambienti[0], "fog_density", nebbia, 3.5)
			velocita = maxf(velocita - decel * dt, .35)
		var passo := minf(velocita * dt, corsa - fatto)
		fatto += passo
		for c in carrozze:
			c.position.z += verso * passo
		_avanza(g, carrozza, passo, dt)
		await _fotogramma()
	velocita = 0.0
	for i in carrozze.size():
		carrozze[i].position.z = arresti[i]
	g.position = carrozza.transform * _ancora
	# Ultimo strattone a treno fermo: la cassa torna indietro sulle sospensioni.
	g.scuoti(.45, 1.0)
	L.create_tween().tween_property(motore, "volume_db", -40.0, 1.2)
	L.create_tween().tween_property(aria, "volume_db", -60.0, 1.0)
	await _pausa(.7)
	_suona("sfiato", -6.0)
	await _pausa(.6)
	_suona("campanella", -8.0)
	await _pausa(.7)
	_suona("porte", -4.0, 1.05)
	_muovi_ante(false, APERTURA, [lato])
	# Niente scena per scendere: appena le porte cominciano ad aprirsi tornano i comandi, ci si alza dal
	# posto (solo lo sguardo sale, in un attimo) e si esce da soli. Motore e aria finiscono di spegnersi.
	g.get_tree().create_timer(1.3).timeout.connect(func():
		motore.stop()
		aria.stop())
	_sblocca(g)
	finito.emit()

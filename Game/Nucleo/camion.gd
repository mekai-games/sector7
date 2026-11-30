extends Node3D
## Il camion del convoglio NT-966 (Game/Deposito/modelli/convoy_truck_*): il passaggio dalla torre al
## deposito. Lo stesso cassone esiste nel garage del palazzo di fronte (Fase 1, solo Prima) e
## nell'ingresso del personale del deposito (Fase 2, Prima pulito e Dopo arrugginito): uguale al
## centimetro, così il cambio di scena durante il viaggio (serranda chiusa) non si vede.
##
## Origine del nodo dove sta il modello: cabina verso +Z, retro (e serranda) verso -Z. Dentro il cassone
## una paratia con le casse a 2,5 m dal retro chiude lo spazio (nel deposito il muro di facciata taglia
## il camion poco più avanti). Il Dopo ha la sponda abbassata fino a terra: la rampa per scendere.

const SCRITTE := preload("res://Game/Nucleo/scritte.gd")
const PRIMA := 0
const DOPO := 1
const COMUNE := -1
## Pavimento, mezza larghezza, soffitto, retro e paratia del cassone (coordinate del camion: nel modello il
## cassone finisce a -3,45, il pianale è a 1,25, la sponda arriva a -4,15).
const PIANO := 1.27
const LARGO := 1.13
const TETTO := 3.36
const RETRO := -3.42
const PARATIA := -.85
## Dove sta il giocatore dentro, rivolto verso il retro.
const POSTO := Vector3(.15, PIANO, RETRO + .9)
const MOTORE := preload("res://Game/Audio/Ambienti/camion_motore.wav")

var liv: Node
var serranda: Node3D
var in_marcia := false
var _forma_serranda: CollisionShape3D
var _fessura: MeshInstance3D
var _sfiato: OmniLight3D
var _sfiato_vetro: MeshInstance3D
var _lampada: OmniLight3D
var _t := 0.0
var _buca := 4.0
## La lampadina e lo sfiato spenti (`buio`): il cambio di scena e i pezzi pesanti della costruzione del
## deposito succedono al buio, con il motore che continua.
var spento := false
var _tw_buio: Tween
var _rng := RandomNumberGenerator.new()


## `epoche`: [PRIMA] nel garage della torre, [PRIMA, DOPO] nel deposito.
func costruisci(livello: Node, epoche: Array) -> void:
	liv = livello
	_rng.seed = 966
	for ep in epoche:
		var modello: Node3D = load("res://Game/Deposito/modelli/convoy_truck_%s.glb" % ("before" if ep == PRIMA else "after")).instantiate()
		add_child(modello)
		_senza_porte(modello)
		_strato(modello, ep)
		_interno(ep)
	_solidi(epoche)
	_serranda()


## I modelli hanno le ante dentro il retro del cassone: stesso aspetto, ante tolte (camion_taglio.gdshader).
func _senza_porte(modello: Node3D) -> void:
	for nodo in modello.find_children("*", "MeshInstance3D", true, false):
		var mi := nodo as MeshInstance3D
		var al_camion := Projection(_relativa(modello, mi))
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if m == null:
				continue
			var t := ShaderMaterial.new()
			t.shader = preload("res://Game/Nucleo/camion_taglio.gdshader")
			t.set_shader_parameter("colore", m.albedo_texture)
			t.set_shader_parameter("normale", m.normal_texture)
			t.set_shader_parameter("orm", m.roughness_texture)
			t.set_shader_parameter("emissione", m.emission_texture)
			t.set_shader_parameter("emissione_energia", m.emission_energy_multiplier if m.emission_enabled else 0.0)
			t.set_shader_parameter("al_camion", al_camion)
			mi.set_surface_override_material(i, t)


## Trasformazione di `figlio` rispetto a `radice` (anche fuori dall'albero: si risale dai genitori).
static func _relativa(radice: Node3D, figlio: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n: Node = figlio
	while n != null and n != radice:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


func _strato(nodo: Node, ep: int) -> void:
	if liv and liv.has_method("_strato"):
		liv._strato(nodo, ep)


static func _mat(colore: Color, ruvido := .8, metallo := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colore
	m.roughness = ruvido
	m.metallic = metallo
	return m


func _scatola(genitore: Node3D, centro: Vector3, misure: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = misure
	mi.mesh = b
	mi.material_override = m
	mi.position = centro
	genitore.add_child(mi)
	return mi


func _scritta(genitore: Node3D, testo: String, p: Vector3, yaw: float, dim: int, colore: Color) -> void:
	var l := Label3D.new()
	l.text = testo
	l.font_size = dim
	l.pixel_size = .0016
	l.modulate = colore
	l.outline_size = 0
	l.shaded = true
	l.position = p
	l.rotation_degrees.y = yaw
	genitore.add_child(l)
	SCRITTE.dopo(l, "stencil")


## Pareti, pavimento, soffitto, paratia, casse e luci del cassone, per un'epoca.
func _interno(ep: int) -> void:
	var g := Node3D.new()
	g.name = "Cassone_%s" % ("Prima" if ep == PRIMA else "Dopo")
	add_child(g)
	var prima := ep == PRIMA
	var parete := _mat(Color("#9aa1a3") if prima else Color("#4a2f1f"), .45 if prima else .92, .55 if prima else .2)
	var costola := _mat(Color("#70777a") if prima else Color("#38231a"), .5 if prima else .95, .6 if prima else .1)
	var pavimento := _mat(Color("#6b5641") if prima else Color("#241c15"), .82 if prima else .97)
	var listello := _mat(Color("#8c8f8c") if prima else Color("#3b2c22"), .4 if prima else .9, .7 if prima else .1)
	var lungo := PARATIA - RETRO
	var zc := (RETRO + PARATIA) * .5
	var alto := TETTO - PIANO
	_scatola(g, Vector3(0, PIANO - .03, zc), Vector3(LARGO * 2.0, .06, lungo + .08), pavimento)
	for k in 5:
		_scatola(g, Vector3(-.9 + k * .45, PIANO + .006, zc), Vector3(.05, .012, lungo), listello)
	for s in [-1, 1]:
		_scatola(g, Vector3(s * (LARGO + .02), PIANO + alto * .5, zc), Vector3(.04, alto, lungo + .08), parete)
		for k in 6:
			_scatola(g, Vector3(s * (LARGO - .02), PIANO + alto * .5, RETRO + .15 + k * lungo / 6.0), Vector3(.05, alto, .06), costola)
		# Le guide per le cinghie, a mezza altezza.
		_scatola(g, Vector3(s * (LARGO - .03), PIANO + 1.1, zc), Vector3(.04, .06, lungo), listello)
	_scatola(g, Vector3(0, TETTO + .02, zc), Vector3(LARGO * 2.0 + .08, .04, lungo + .08), parete)
	for k in 6:
		_scatola(g, Vector3(0, TETTO - .03, RETRO + .15 + k * lungo / 6.0), Vector3(LARGO * 2.0, .05, .06), costola)
	# La paratia, con la scritta del convoglio.
	_scatola(g, Vector3(0, PIANO + alto * .5, PARATIA + .02), Vector3(LARGO * 2.0, alto, .04), _mat(Color("#5b6a60") if prima else Color("#2f2a20"), .7))
	_scritta(g, "S-CORP  ·  CONVOY NT-966\nNORTH TRANSFER", Vector3(0, PIANO + 1.85, PARATIA - .005), 180.0, 60,
			Color("#e8e2cf") if prima else Color(.6, .55, .45, .45))
	# Le casse del trasferimento, legate contro la paratia.
	var legno := _mat(Color("#7a6447") if prima else Color("#3a2c1f"), .85)
	var casse := [[Vector3(-.62, 0, PARATIA - .43), Vector3(.9, .75, .8)], [Vector3(.55, 0, PARATIA - .41), Vector3(.95, .9, .75)],
			[Vector3(-.6, .75, PARATIA - .43), Vector3(.8, .6, .7)], [Vector3(.8, 0, PARATIA - 1.2), Vector3(.55, .5, .55)]]
	for cassa: Array in casse:
		var misure: Vector3 = cassa[1]
		var p: Vector3 = cassa[0] + Vector3(0, PIANO + misure.y * .5, 0)
		if not prima:
			p.y -= .02
		var mi := _scatola(g, p, misure, legno)
		if not prima:
			mi.rotation.z = _rng.randf_range(-.05, .05)
		_scritta(g, "S-CORP\nCONTAINMENT\nS-%d" % (casse.find(cassa) + 1), p + Vector3(0, 0, misure.z * .5 + .004), 0.0, 34,
				Color("#1d1d1b") if prima else Color(.1, .08, .06, .6))
	# Cinghia sulle casse grandi.
	_scatola(g, Vector3(0, PIANO + .55, PARATIA - .84), Vector3(LARGO * 2.0, .05, .02), _mat(Color("#b8862a") if prima else Color("#4a3b20"), .7))
	# Lo sfiato sul tetto: la luce di fuori entra da lì.
	_sfiato_vetro = _scatola(g, Vector3(0, TETTO - .005, zc), Vector3(.5, .01, .34), _mat(Color("#cfd8dc"), .5))
	if prima:
		var luce := StandardMaterial3D.new()
		luce.albedo_color = Color("#d9e2e6")
		luce.emission_enabled = true
		luce.emission = Color("#d9e2e6")
		luce.emission_energy_multiplier = 1.2
		_sfiato_vetro.material_override = luce
		_sfiato = OmniLight3D.new()
		_sfiato.light_color = Color("#c9d6e0")
		_sfiato.light_energy = .35
		_sfiato.omni_range = 3.2
		_sfiato.position = Vector3(0, TETTO - .35, zc)
		g.add_child(_sfiato)
		# La lampadina in gabbia sulla paratia: calda e debole.
		_lampada = OmniLight3D.new()
		_lampada.light_color = Color("#ffcf8a")
		_lampada.light_energy = .45
		_lampada.omni_range = 4.0
		_lampada.shadow_enabled = true
		_lampada.position = Vector3(.6, TETTO - .25, PARATIA - .15)
		g.add_child(_lampada)
		var bulbo := StandardMaterial3D.new()
		bulbo.emission_enabled = true
		bulbo.emission = Color("#ffcf8a")
		bulbo.emission_energy_multiplier = 3.0
		_scatola(g, Vector3(.6, TETTO - .12, PARATIA - .08), Vector3(.1, .14, .1), bulbo)
		# La fessura di luce sotto la serranda chiusa.
		var fessura := StandardMaterial3D.new()
		fessura.albedo_color = Color.BLACK
		fessura.emission_enabled = true
		fessura.emission = Color("#ffd7a0")
		fessura.emission_energy_multiplier = 2.0
		_fessura = _scatola(g, Vector3(0, PIANO + .012, RETRO + .02), Vector3(LARGO * 2.0 - .1, .012, .02), fessura)
	else:
		# Anni dopo: muschio negli angoli, ruggine colata, una cassa sfondata.
		var muschio := _mat(Color("#2f3a22"), .95)
		for k in 4:
			_scatola(g, Vector3(_rng.randf_range(-1.0, 1.0), PIANO + .01, _rng.randf_range(RETRO + .3, PARATIA - .3)),
					Vector3(_rng.randf_range(.3, .7), .02, _rng.randf_range(.2, .5)), muschio)
		var ruggine := _mat(Color("#6b3a1c"), .95)
		for k in 5:
			var s := -1 if k % 2 == 0 else 1
			_scatola(g, Vector3(s * (LARGO - .005), PIANO + _rng.randf_range(.6, 1.6), _rng.randf_range(RETRO + .4, PARATIA - .2)),
					Vector3(.01, _rng.randf_range(.5, 1.4), _rng.randf_range(.06, .14)), ruggine)
	_strato(g, ep)


## Collisioni comuni alle due epoche: pavimento, pareti, tetto, paratia; la rampa solo nel Dopo.
func _solidi(epoche: Array) -> void:
	var corpo := StaticBody3D.new()
	corpo.name = "Solidi"
	add_child(corpo)
	var lungo := PARATIA - RETRO
	var zc := (RETRO + PARATIA) * .5
	var alto := TETTO - PIANO
	for pezzo: Array in [[Vector3(0, PIANO - .1, zc), Vector3(LARGO * 2.0 + .3, .2, lungo)],
			[Vector3(-(LARGO + .1), PIANO + alto * .5, zc), Vector3(.2, alto, lungo)],
			[Vector3(LARGO + .1, PIANO + alto * .5, zc), Vector3(.2, alto, lungo)],
			[Vector3(0, TETTO + .1, zc), Vector3(LARGO * 2.0, .2, lungo)],
			[Vector3(0, PIANO + alto * .5, PARATIA + .1), Vector3(LARGO * 2.0, alto, .2)],
			# Le casse: non ci si passa attraverso.
			[Vector3(0, PIANO + .5, PARATIA - .43), Vector3(LARGO * 2.0, 1.0, .85)],
			[Vector3(.8, PIANO + .25, PARATIA - 1.2), Vector3(.55, .5, .55)]]:
		var f := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = pezzo[1]
		f.shape = b
		f.position = pezzo[0]
		corpo.add_child(f)
	_strato(corpo, COMUNE)
	# Nel Dopo la sponda è a terra: si salta giù dal bordo del cassone (1,25 m), come da un camion vero.


## La serranda del retro: doghe appese all'architrave; aperta si arrotola in alto (si accorcia).
func _serranda() -> void:
	serranda = Node3D.new()
	serranda.name = "Serranda"
	serranda.position = Vector3(0, TETTO, RETRO + .03)
	add_child(serranda)
	var doga := _mat(Color("#8e9598"), .45, .6)
	var alto := TETTO - PIANO
	var n := 15
	for k in n:
		_scatola(serranda, Vector3(0, -(k + .5) * alto / n, 0), Vector3(LARGO * 2.0 - .02, alto / n - .012, .025), doga)
	_strato(serranda, PRIMA)
	var corpo := StaticBody3D.new()
	corpo.name = "SerrandaSolida"
	add_child(corpo)
	_forma_serranda = CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(LARGO * 2.0, alto, .1)
	_forma_serranda.shape = b
	_forma_serranda.position = Vector3(0, PIANO + alto * .5, RETRO)
	corpo.add_child(_forma_serranda)
	_strato(corpo, COMUNE)
	serranda.scale.y = .04
	_forma_serranda.disabled = true
	if _fessura:
		_fessura.hide()


func chiudi_serranda(subito := false) -> void:
	_forma_serranda.set_deferred("disabled", false)
	if _fessura:
		_fessura.show()
	if subito:
		serranda.scale.y = 1.0
		return
	_suona("serranda")
	create_tween().tween_property(serranda, "scale:y", 1.0, 1.4).set_trans(Tween.TRANS_SINE)


func apri_serranda() -> void:
	_suona("serranda")
	if _fessura:
		_fessura.hide()
	var tw := create_tween()
	tw.tween_property(serranda, "scale:y", .04, 1.3).set_trans(Tween.TRANS_SINE)
	await tw.finished
	_forma_serranda.disabled = true


func _suona(nome: String, db := 2.0) -> void:
	if liv and liv.get("suoni"):
		liv.suoni.suona(nome, global_transform * Vector3(0, PIANO + 1.0, RETRO + .3), db)


## Il giocatore al suo posto nel cassone (rivolto alla serranda), da coordinate del camion.
func posto_globale(locale := POSTO) -> Vector3:
	return global_transform * locale


func sguardo_globale(yaw_locale: float) -> float:
	return global_rotation.y + yaw_locale


## In marcia: il cassone vibra, la luce dello sfiato passa sotto i lampioni, ogni tanto una buca.
## `fase` continua da una scena all'altra (Fase 1 → deposito).
func avvia(fase := 0.0) -> void:
	in_marcia = true
	_t = fase


func ferma() -> void:
	in_marcia = false
	if _sfiato:
		_sfiato.light_energy = .35


func fase() -> float:
	return _t


## Buio nel cassone: la lampadina sfarfalla e muore (sì) o torna a scatti (no). Lo sfiato si spegne con lei
## (un sottopasso, una galleria): il buio copre il fermo dell'immagine mentre si costruisce il deposito.
func buio(si: bool) -> void:
	if si == spento:
		return
	spento = si
	if _tw_buio and _tw_buio.is_valid():
		_tw_buio.kill()
	if _lampada == null:
		return
	if si:
		_lampada.light_energy = 0.0
		_sfiato.light_energy = 0.0
		(_sfiato_vetro.material_override as StandardMaterial3D).emission_energy_multiplier = 0.0
		if _fessura:
			(_fessura.material_override as StandardMaterial3D).emission_energy_multiplier = 0.0
		_bulbo(0.0)
		return
	_tw_buio = create_tween()
	for k in 3:
		_tw_buio.tween_callback(func() -> void: _accendi(.45))
		_tw_buio.tween_interval(.06 + k * .03)
		_tw_buio.tween_callback(func() -> void: _accendi(0.0))
		_tw_buio.tween_interval(.08)
	_tw_buio.tween_callback(func() -> void: _accendi(.45))


func _accendi(e: float) -> void:
	_lampada.light_energy = e
	_bulbo(e / .45 * 3.0)
	(_sfiato_vetro.material_override as StandardMaterial3D).emission_energy_multiplier = 1.2 if e > 0.0 else 0.0
	if _fessura:
		(_fessura.material_override as StandardMaterial3D).emission_energy_multiplier = 2.0 if e > 0.0 else 0.0


func _bulbo(e: float) -> void:
	var g := get_node_or_null("Cassone_Prima")
	if g == null:
		return
	for mi in g.get_children():
		if mi is MeshInstance3D and (mi as MeshInstance3D).material_override is StandardMaterial3D \
				and ((mi as MeshInstance3D).material_override as StandardMaterial3D).emission == Color("#ffcf8a"):
			((mi as MeshInstance3D).material_override as StandardMaterial3D).emission_energy_multiplier = e


## Spegne il motore (menu, ripartenza, fine dell'arrivo). Niente se non c'è.
static func spegni_motore(albero: SceneTree) -> void:
	var p := albero.root.get_node_or_null("MotoreCamion")
	if p:
		p.queue_free()


## Il motore: un lettore sulla radice dell'albero, che sopravvive al cambio di scena (torre → deposito).
static func motore(albero: SceneTree) -> AudioStreamPlayer:
	var p := albero.root.get_node_or_null("MotoreCamion") as AudioStreamPlayer
	if p:
		return p
	p = AudioStreamPlayer.new()
	p.name = "MotoreCamion"
	var s: AudioStreamWAV = MOTORE.duplicate()
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = int(s.get_length() * s.mix_rate)
	p.stream = s
	p.bus = "Effetti"
	p.volume_db = -8.0
	albero.root.add_child(p)
	p.play()
	return p


func _process(dt: float) -> void:
	if not in_marcia:
		return
	_t += dt
	var g: Node = liv.get("giocatore") if liv else null
	if g and g.has_method("scuoti"):
		g.scuoti(dt * .55)
	# I lampioni: picchi di luce che scorrono, ogni tanto un tratto buio (un sottopasso).
	if _sfiato and not spento:
		var lampioni := pow(maxf(sin(_t * 2.1), 0.0), 10.0)
		var buio := smoothstep(.0, .25, absf(sin(_t * .17)))
		_sfiato.light_energy = (.18 + lampioni * 1.1) * buio
		_lampada.light_energy = .4 + .06 * sin(_t * 23.0) * sin(_t * 3.1)
	_buca -= dt
	if _buca <= 0.0:
		_buca = _rng.randf_range(4.0, 8.0)
		_suona("camion_buca", -2.0)
		if g and g.has_method("scuoti"):
			g.scuoti(.35)

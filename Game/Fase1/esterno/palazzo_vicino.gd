extends Node3D
## Il palazzo di fronte alla facciata ovest della torre: la meta del salto finale (sequenze/evasione.gd),
## dalla crepa del cunicolo del 21, tre piani più in basso. Se ne costruisce solo quello che si vede: la
## facciata est con i moduli del kit (piani 18–25), i fianchi e il fondo come volumi, e la stanza del piano
## 18 dove si atterra.
##
## La stanza esiste in due epoche:
##   PRIMA  le 05:58 del giorno del test: un ufficio in ordine, neon accesi, la luce dell'alba dalle
##          finestre a est. La finestra della campata d'arrivo è intera: nel salto si sfonda (rompi_vetro).
##   DOPO   la stessa stanza anni dopo: la campata è crollata, pioggia che entra, scrivanie rovesciate.

const SCRITTE := preload("res://Game/Nucleo/scritte.gd")
const M := preload("res://Game/Fase1/torre/misure.gd")
const CANTIERE := preload("res://Game/Mappa/edifici/cantiere.gd")
const STRISCIA := preload("res://Game/Atmosfera/pioggia.gdshader")
const COMUNE := -1
const PRIMA := 0
const DOPO := 1
## Filo della facciata est (piano dei moduli) e piano della stanza d'arrivo. Le misure sono quelle di
## costruzione; finito, il palazzo si sposta di SPOSTA_X verso la torre e di SPOSTA_Z di lato, così lo
## squarcio d'arrivo sta proprio di fronte alla crepa del cunicolo del 21: si salta dritti, su un vuoto di
## circa 8,5 m, e si cade di tre piani (prima, alla stessa quota, sembrava di volare).
const XB := -29.2
const PIANO := 18
const SPOSTA_X := .6
const SPOSTA_Z := -4.0
## Campata d'arrivo (z) e limiti della stanza.
const CAMPATA := Vector2(2.0, 6.0)
const STANZA := Rect2(Vector2(-37.8, -1.8), Vector2(9.6, 11.6))
const FONDO_X := -47.5
## L'uscita (dopo il salvataggio nel Prima): il montacarichi nel muro nord della stanza d'arrivo (vano in x,
## alto ASC_ALTO), la cabina dietro il muro, il garage al piano strada con il camion del convoglio.
const ASC := Vector2(-36.3, -34.9)
const ASC_ALTO := 2.3
const CABINA := Rect2(Vector2(-36.6, 9.82), Vector2(2.0, 2.2))
const CABINA_ALTO := 2.45
const GARAGE := Rect2(Vector2(-46.5, -4.0), Vector2(16.0, 13.8))
const GARAGE_ALTO := 4.6
## Il camion: retro verso il montacarichi, a 4 m dalle porte.
const CAMION_Z := 2.38
const CAMION := preload("res://Game/Nucleo/camion.gd")

var livello: Node3D
var c
var mat
var y := 0.0
var _vetro_intatto: Node3D
var _vetro_rotto: Node3D
## Uscita: porte delle due cabine (in alto, in basso), indicatori del piano, il camion, quota del garage.
var porte_alto: Array[Node3D] = []
var porte_basso: Array[Node3D] = []
var indicatori: Array[Label3D] = []
var camion: Node3D
var y_garage := 0.0
var _rng := RandomNumberGenerator.new()


func costruisci(liv: Node3D, torre: Node3D) -> void:
	livello = liv
	name = "PalazzoVicino"
	liv.add_child(self)
	_rng.seed = 2117
	c = CANTIERE.new(liv, self)
	c._mat = torre.materiali_cantiere
	mat = torre.mat
	c.gruppo = "palazzo_vicino"
	y = M.y(PIANO)
	_facciata()
	_volumi()
	_stanza_prima()
	_stanza_dopo()
	_uscita()
	_pioggia(Vector3(-26.0, M.y(22) + 1.0, (CAMPATA.x + CAMPATA.y) * .5), Vector3(4.5, 10.0, 8.0), 420)
	_pioggia(Vector3(-30.4, y + 1.7, (CAMPATA.x + CAMPATA.y) * .5), Vector3(1.6, 3.4, 3.4), 160)
	c.finisci()
	position = Vector3(SPOSTA_X, 0, SPOSTA_Z)


## Bordo del solaio dello squarcio, dove si può atterrare (x): oltre si cade nel vuoto.
func bordo_solaio() -> float:
	return XB + .9 + SPOSTA_X


## Quota del pavimento della stanza d'arrivo.
func quota() -> float:
	return M.y(PIANO)


## Centro della campata d'arrivo (z nel mondo, dopo lo spostamento).
func centro_campata() -> float:
	return (CAMPATA.x + CAMPATA.y) * .5 + SPOSTA_Z


## Nel Prima la finestra della campata è intera: il salto la sfonda.
func rompi_vetro(p: Vector3) -> void:
	if _vetro_intatto == null or not _vetro_intatto.visible:
		return
	_vetro_intatto.hide()
	_vetro_rotto.show()
	var schegge := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(.06, .09)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(.75, .88, .9, .7)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = .05
	m.metallic_specular = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = m
	schegge.mesh = q
	schegge.amount = 90
	schegge.one_shot = true
	schegge.explosiveness = .95
	schegge.lifetime = 1.6
	schegge.direction = Vector3(-1, .3, 0)
	schegge.spread = 55.0
	schegge.initial_velocity_min = 2.0
	schegge.initial_velocity_max = 6.0
	schegge.gravity = Vector3(0, -9.8, 0)
	schegge.angular_velocity_min = -720.0
	schegge.angular_velocity_max = 720.0
	schegge.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	schegge.emission_box_extents = Vector3(.1, .9, 1.4)
	schegge.layers = livello.L_EPOCA[PRIMA]
	add_child(schegge)
	schegge.global_position = p
	schegge.emitting = true
	get_tree().create_timer(3.0).timeout.connect(schegge.queue_free)


# --- Facciata e volumi ------------------------------------------------------------------------

func _facciata() -> void:
	for n in range(18, 26):
		var yp := M.y(n)
		for i in 6:
			var z0 := -10.0 + i * 4.0
			if n == PIANO + 1 and is_equal_approx(z0, CAMPATA.x):
				_prima(c.modulo("Tower_ConcreteDeepWindow4m_Intact", Vector3(XB, yp, z0), -90.0, PRIMA))
				continue
			if n == PIANO and is_equal_approx(z0, CAMPATA.x):
				_vetro_intatto = _prima(c.modulo("Tower_ConcreteDeepWindow4m_Intact", Vector3(XB, yp, z0), -90.0, PRIMA))
				_vetro_rotto = _prima(c.modulo("Tower_ConcreteDeepWindow4m_Damaged", Vector3(XB, yp, z0), -90.0, PRIMA))
				_vetro_rotto.hide()
				_breccia(yp)
				continue
			# Nel Prima la facciata è intera; nel Dopo rotta, a caso.
			var caso := _rng.randf()
			var finestra := caso < .55 or caso >= .88
			_prima(c.modulo("Tower_ConcreteDeepWindow4m_Intact" if finestra else "Tower_ConcreteMid4m_Intact", Vector3(XB, yp, z0), -90.0, PRIMA))
			var nome := "Tower_ConcreteDeepWindow4m_Damaged" if caso < .55 else ("Tower_ConcreteMid4m_Damaged" if caso < .88
					else "Tower_ConcreteDeepWindow4m_Collapsed")
			c.modulo(nome, Vector3(XB, yp, z0), -90.0, DOPO)
	# Coronamento in cima: intero nel Prima, rotto nel Dopo.
	for i in 6:
		_prima(c.modulo("Tower_ConcreteParapet4m_Intact", Vector3(XB, M.y(26), -10.0 + i * 4.0), -90.0, PRIMA))
		c.modulo("Tower_ConcreteParapet4m_Damaged", Vector3(XB, M.y(26), -10.0 + i * 4.0), -90.0, DOPO)


## Moduli del Prima: il cemento del kit è lo stesso, macchiato, del Dopo. Nel Prima diventa l'intonaco
## chiaro della torre e i profili d'acciaio tornano verniciati.
func _prima(item: Node3D) -> Node3D:
	var intonaco: Material = c.superficie("intonaco", Color("#a7a398"), 3.0, .9, "intonaco_n", 1.0)
	var profilo: Material = c.tinta(Color("#3a3d3d"), .4, .7)
	for nodo in item.find_children("*", "MeshInstance3D", true, false):
		var mi := nodo as MeshInstance3D
		if mi.is_queued_for_deletion() or mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s)
			if m == null:
				continue
			if m.resource_name.begins_with("Concrete") or m.resource_name.begins_with("Plaster"):
				mi.set_surface_override_material(s, intonaco)
			elif m.resource_name.begins_with("Steel"):
				mi.set_surface_override_material(s, profilo)
	return item


## Nel Dopo la campata d'arrivo è uno squarcio nel muro: il modulo non c'è più, restano spallette e
## architrave spezzati, ferri d'armatura, pezzi che pendono, il bordo del solaio rotto. Dentro, la luce
## fredda della stanza: dalla torre si legge come un buco, il bersaglio del salto.
func _breccia(yp: float) -> void:
	var cls: Material = mat.cemento_rotto
	var fuori := XB + 1.15
	var dentro := XB - 1.0
	var za := CAMPATA.x
	var zb := CAMPATA.y
	# Spallette: blocchi impilati con il bordo verso il buco frastagliato.
	for lato in [-1.0, 1.0]:
		var filo := za if lato < 0 else zb
		for k in 14:
			var h := .5
			# Il dente sporge nel buco di `morso` metri dal filo della spalletta.
			var morso := _rng.randf_range(.05, .42)
			var zz0 := filo - .05 if lato < 0 else filo - morso
			var zz1 := filo + morso if lato < 0 else filo + .05
			var basso := yp + k * h
			c.pezzo(Transform3D(Basis(Vector3.UP, _rng.randf_range(-.06, .06)) * Basis(Vector3.RIGHT, _rng.randf_range(-.05, .05)),
					Vector3((fuori + dentro) * .5 + _rng.randf_range(-.1, .1), basso + h * .5, (zz0 + zz1) * .5)),
					Vector3(fuori - dentro - _rng.randf_range(0, .4), h * 1.02, zz1 - zz0 + .05), cls, DOPO, false)
	# Architrave spezzato: denti che pendono.
	for k in 9:
		var z := lerpf(za + .2, zb - .2, k / 8.0)
		# Lo squarcio è alto due piani: il solaio di mezzo è crollato.
		var giu := _rng.randf_range(.04, .28)
		c.pezzo(Transform3D(Basis(Vector3.FORWARD, _rng.randf_range(-.12, .12)), Vector3((fuori + dentro) * .5,
				yp + 2.0 * M.H - .25 - giu * .5, z)), Vector3(fuori - dentro - _rng.randf_range(0, .5), giu + .25, .48), cls, DOPO, false)
	# Bordo del solaio rotto e calcinacci sul davanzale ai lati (il centro resta libero per l'atterraggio).
	c.tra(Vector3(dentro, yp - .3, za), Vector3(fuori - .3, yp + .02, zb), cls, DOPO, false)
	for lato in [-1.0, 1.0]:
		var z := (za + .5) if lato < 0 else (zb - .5)
		c.pezzo(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), Vector3(fuori - .5, yp + .15, z)), Vector3(.7, .32, .55), cls, DOPO, false)
	# Ferri d'armatura dai bordi, verso fuori e verso il buco.
	var ferro: Material = mat.metallo_scuro
	for i in 22:
		var su_bordo := i % 3
		var p: Vector3
		var dir: Vector3
		if su_bordo == 0:
			p = Vector3(fuori - .1, yp + _rng.randf_range(.3, 6.6), za + _rng.randf_range(.05, .6))
			dir = Vector3(_rng.randf_range(.2, 1.0), _rng.randf_range(-.4, .3), _rng.randf_range(.3, 1.0))
		elif su_bordo == 1:
			p = Vector3(fuori - .1, yp + _rng.randf_range(.3, 6.6), zb - _rng.randf_range(.05, .6))
			dir = Vector3(_rng.randf_range(.2, 1.0), _rng.randf_range(-.4, .3), -_rng.randf_range(.3, 1.0))
		else:
			p = Vector3(fuori - .1, yp + 2.0 * M.H - _rng.randf_range(.4, 1.0), _rng.randf_range(za + .4, zb - .4))
			dir = Vector3(_rng.randf_range(.3, 1.0), -_rng.randf_range(.4, 1.0), _rng.randf_range(-.3, .3))
		dir = dir.normalized()
		var lungo := _rng.randf_range(.35, .9)
		c.pezzo(Transform3D(Basis.looking_at(dir, Vector3.UP if absf(dir.y) < .95 else Vector3.FORWARD), p + dir * lungo * .5),
				Vector3(.018, .018, lungo), ferro, DOPO, false)
	# Un pezzo d'architrave appeso ai ferri.
	c.pezzo(Transform3D(Basis(Vector3.FORWARD, .5) * Basis(Vector3.RIGHT, .3), Vector3(fuori + .25, yp + 5.6, zb - 1.2)),
			Vector3(.25, .9, .5), cls, DOPO, false)
	# Fuliggine e umido attorno allo squarcio, sulla faccia esterna.
	var macchia := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(6.5, 8.0)
	macchia.mesh = q
	var mm := StandardMaterial3D.new()
	mm.albedo_texture = preload("res://Game/Fase1/texture/fuliggine.png")
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.albedo_color = Color(1, 1, 1, .85)
	macchia.material_override = mm
	macchia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	macchia.layers = livello.L_EPOCA[DOPO]
	add_child(macchia)
	macchia.global_position = Vector3(fuori + .02, yp + 3.5, (za + zb) * .5)
	macchia.rotation_degrees.y = 90.0


## Dietro le finestre: buio, tranne la stanza d'arrivo. Fianchi, fondo e base come volumi di cemento
## (la nebbia nasconde il resto fino a terra).
func _volumi() -> void:
	var cemento: Material = mat.cemento_rotto
	var pulito: Material = c.tinta(Color("#8e8a82"), .92)
	var soffitto_pulito: Material = c.tinta(Color("#e6e2d8"), .9)
	var nero: Material = mat.nero
	var dentro := XB - 1.1
	var alto := M.y(26)
	# Fondale nero dietro le finestre, con il vano della stanza d'arrivo.
	c.tra(Vector3(dentro - .2, M.y(18), -10.0), Vector3(dentro, y - .3, 14.0), nero, COMUNE, false)
	c.tra(Vector3(dentro - .2, y + M.H - .25, -10.0), Vector3(dentro, alto, 14.0), nero, COMUNE, false)
	c.tra(Vector3(dentro - .2, y - .3, -10.0), Vector3(dentro, y + M.H - .25, STANZA.position.y), nero, COMUNE, false)
	c.tra(Vector3(dentro - .2, y - .3, STANZA.end.y), Vector3(dentro, y + M.H - .25, 14.0), nero, COMUNE, false)
	# Base sotto la facciata dei moduli, fianchi, tetto: puliti nel Prima, sporchi e colati nel Dopo.
	for ep in [PRIMA, DOPO]:
		var m: Material = pulito if ep == PRIMA else cemento
		c.tra(Vector3(FONDO_X, M.SUOLO, -10.2), Vector3(XB + .6, M.y(18), 14.2), m, ep, false)
		c.tra(Vector3(FONDO_X, M.y(18), -10.6), Vector3(XB + .4, alto + .3, -10.0), m, ep, false)
		c.tra(Vector3(FONDO_X, M.y(18), 14.0), Vector3(XB + .4, alto + .3, 14.6), m, ep, false)
		c.tra(Vector3(FONDO_X, alto, -10.0), Vector3(dentro, alto + .3, 14.0), m, ep, false)
	# Pavimento e soffitto della stanza d'arrivo (il pavimento è calpestabile fino alla facciata).
	c.tra(Vector3(STANZA.position.x, y - .3, STANZA.position.y), Vector3(XB + .9, y, STANZA.end.y), null, COMUNE, true)
	# Soffitto: intero e pulito nel Prima; nel Dopo macchiato e crollato vicino allo squarcio.
	c.tra(Vector3(STANZA.position.x, y + M.LIBERA, STANZA.position.y), Vector3(XB - 1.0, y + M.H, STANZA.end.y), soffitto_pulito, PRIMA, false)
	c.tra(Vector3(STANZA.position.x, y + M.LIBERA, STANZA.position.y), Vector3(dentro - 1.6, y + M.H, STANZA.end.y), mat.soffitto, DOPO, false)
	c.tra(Vector3(dentro - 1.6, y + M.LIBERA, STANZA.position.y), Vector3(dentro, y + M.H, CAMPATA.x), mat.soffitto, DOPO, false)
	c.tra(Vector3(dentro - 1.6, y + M.LIBERA, CAMPATA.y), Vector3(dentro, y + M.H, STANZA.end.y), mat.soffitto, DOPO, false)
	# Muri della stanza (con collisione: dopo l'atterraggio non si esce).
	c.tra(Vector3(STANZA.position.x - .2, y, STANZA.position.y), Vector3(STANZA.position.x, y + M.LIBERA, STANZA.end.y), null, COMUNE, true)
	c.tra(Vector3(STANZA.position.x, y, STANZA.position.y - .2), Vector3(dentro, y + M.LIBERA, STANZA.position.y), null, COMUNE, true)
	c.tra(Vector3(STANZA.position.x, y, STANZA.end.y), Vector3(ASC.x, y + M.LIBERA, STANZA.end.y + .2), null, COMUNE, true)
	c.tra(Vector3(ASC.y, y, STANZA.end.y), Vector3(dentro, y + M.LIBERA, STANZA.end.y + .2), null, COMUNE, true)
	c.tra(Vector3(ASC.x, y + ASC_ALTO, STANZA.end.y), Vector3(ASC.y, y + M.LIBERA, STANZA.end.y + .2), null, COMUNE, true)
	# I muri sud e nord si fermavano al filo interno (`dentro`): tra lì e la facciata c'era un varco sul vuoto.
	c.tra(Vector3(dentro, y, STANZA.position.y - .2), Vector3(XB + .1, y + 2.0 * M.H, STANZA.position.y), null, COMUNE, true)
	c.tra(Vector3(dentro, y, STANZA.end.y), Vector3(XB + .1, y + 2.0 * M.H, STANZA.end.y + .2), null, COMUNE, true)
	_barriera_facciata()


## La facciata della stanza d'arrivo: i moduli del kit non hanno collisione (finestra intera nel Prima,
## squarcio nel Dopo) e dalla stanza ci si buttava giù. Una barriera invisibile sul filo della facciata, in
## tutte e due le epoche, alta quanto lo squarcio: ferma solo il giocatore (L_BARRIERA), non i colpi verso la
## torre. Sta fuori dal punto d'atterraggio (XB - .5) e da dove ci si sposta dopo.
func _barriera_facciata() -> void:
	var corpo := StaticBody3D.new()
	corpo.name = "BarrieraFacciata"
	corpo.collision_layer = livello.L_BARRIERA
	corpo.collision_mask = 0
	var forma := CollisionShape3D.new()
	var scatola := BoxShape3D.new()
	var lo := Vector3(XB - .05, y, STANZA.position.y - .2)
	var hi := Vector3(XB + .1, y + 2.0 * M.H, STANZA.end.y + .2)
	scatola.size = hi - lo
	forma.shape = scatola
	forma.position = (lo + hi) * .5
	corpo.add_child(forma)
	add_child(corpo)


func _pareti(ep: int, muro: Material, pavimento: Material) -> void:
	var x0 := STANZA.position.x
	# Nel Prima la stanza arriva fino alla finestra: niente spalle grezze della facciata.
	var x1 := XB - (1.0 if ep == PRIMA else 1.1)
	var z0 := STANZA.position.y
	var z1 := STANZA.end.y
	c.tra(Vector3(x0, y - .02, z0), Vector3(x1 + .05, y + .012, z1), pavimento, ep, false)
	c.tra(Vector3(x0 - .02, y, z0), Vector3(x0, y + M.LIBERA, z1), muro, ep, false)
	c.tra(Vector3(x0, y, z0 - .02), Vector3(x1, y + M.LIBERA, z0), muro, ep, false)
	# Muro nord con il vano del montacarichi.
	c.tra(Vector3(x0, y, z1), Vector3(ASC.x, y + M.LIBERA, z1 + .02), muro, ep, false)
	c.tra(Vector3(ASC.y, y, z1), Vector3(x1, y + M.LIBERA, z1 + .02), muro, ep, false)
	c.tra(Vector3(ASC.x, y + ASC_ALTO, z1), Vector3(ASC.y, y + M.LIBERA, z1 + .02), muro, ep, false)


# --- La stanza nel Prima: le 05:58 -------------------------------------------------------------

func _stanza_prima() -> void:
	var muro: Material = c.tinta(Color("#c9bea4"), .9)
	var pav: Material = mat._pbr(c, "wood_floor_worn", Color("#b39d7d"), 2.0, 0.0, false)
	_pareti(PRIMA, muro, pav)
	c.tra(Vector3(XB - 1.15, y - .02, STANZA.position.y), Vector3(XB + .9, y + .012, STANZA.end.y), pav, PRIMA, false)
	# Zoccolo e battiscopa scuri: la stanza non è una scatola bianca.
	var zoccolo: Material = c.tinta(Color("#5a4a3a"), .7)
	var x0 := STANZA.position.x
	c.tra(Vector3(x0, y, STANZA.position.y), Vector3(x0 + .02, y + .12, STANZA.end.y), zoccolo, PRIMA, false)
	c.tra(Vector3(x0, y + .95, STANZA.position.y), Vector3(x0 + .02, y + 1.0, STANZA.end.y), zoccolo, PRIMA, false)
	var zc := (CAMPATA.x + CAMPATA.y) * .5
	for k in 2:
		var p := Vector3(-35.0, y, zc - 2.4 + k * 4.8)
		c.ph("metal_office_desk", p, 90.0, PRIMA, true)
		c.ph("SchoolChair_01", p + Vector3(.9, 0, .3), -80.0 + k * 25.0, PRIMA, false)
		c.ph("binder_notebook", p + Vector3(0, .76, -.3), 75.0, PRIMA, false)
		c.ph("clipboard", p + Vector3(-.1, .76, .35), 20.0 + k * 40.0, PRIMA, false)
	c.ph("vintage_radio_transceiver", Vector3(-35.0, y + .76, zc - 1.9), 100.0, PRIMA, false)
	c.ph("cardboard_box_01", Vector3(-37.1, y, -.8), 20.0, PRIMA, false)
	c.ph("cardboard_box_01", Vector3(-36.9, y, -.2), -10.0, PRIMA, false)
	c.ph("wooden_bookshelf_worn", Vector3(x0 + .3, y, 1.6), 90.0, PRIMA, false)
	c.ph("painted_wooden_cabinet", Vector3(x0 + .3, y, 7.6), 90.0, PRIMA, false)
	c.ph("korean_fire_extinguisher_01", Vector3(-33.0, y, 9.55), 180.0, PRIMA, false)
	c.ph("fern_02", Vector3(-37.2, y, 8.8), 0.0, PRIMA, false)
	c.ph("wall_clock", Vector3(x0 + .03, y + 2.4, zc + 1.2), 90.0, PRIMA, false)
	# Il calendario: 17 marzo, il giorno del test Pendulum.
	var foglio := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(.5, .62)
	foglio.mesh = q
	foglio.material_override = c.tinta(Color("#efe9dc"), .9)
	foglio.layers = livello.L_EPOCA[PRIMA]
	add_child(foglio)
	foglio.global_position = Vector3(x0 + .025, y + 1.75, zc - 1.0)
	foglio.rotation_degrees.y = 90.0
	for riga in [["MARCH", Color("#1d1d1b"), 44, .2], ["17", Color("#b0261c"), 120, -.05]]:
		var l := Label3D.new()
		l.text = riga[0]
		l.font_size = riga[2]
		l.pixel_size = .0018
		l.modulate = riga[1]
		l.outline_size = 0
		l.shaded = true
		l.layers = livello.L_EPOCA[PRIMA]
		add_child(l)
		l.global_position = Vector3(x0 + .03, y + 1.75 + riga[3], zc - 1.0)
		l.rotation_degrees.y = 90.0
		SCRITTE.dopo(l, "stampa")
	for k in 2:
		var p := Vector3(-34.3, y + M.LIBERA - .03, zc - 2.5 + k * 5.0)
		c.ph("mounted_fluorescent_lights", p + Vector3(0, .028, 0), 90.0, PRIMA, false)
		c.luce(p - Vector3(0, .3, 0), Color("#f1ead6"), 1.2, 8.0, PRIMA, false)
	# L'alba dalle finestre a est: luce calda e radente, dentro la stanza (ombre dei mobili).
	var alba: SpotLight3D = c.faretto(Vector3(XB - 1.4, y + 2.9, zc + .4), Vector3(-1, -.42, -.05), Color("#ffbf80"), 6.0, 13.0, 48.0, PRIMA, true)
	alba.light_volumetric_fog_energy = 2.5


# --- La stanza nel Dopo: anni dopo -------------------------------------------------------------

func _stanza_dopo() -> void:
	var muro: Material = mat.intonaco_sporco
	var pav: Material = mat.cemento_rotto
	_pareti(DOPO, muro, pav)
	var zc := (CAMPATA.x + CAMPATA.y) * .5
	c.modulo("Interior_DeskBroken_Damp", Vector3(-35.2, y, zc - 2.2), 70.0, DOPO)
	c.modulo("Interior_FileDrawers_Damp", Vector3(-37.2, y, 7.9), 90.0, DOPO)
	var sedia: Node3D = c.ph("SchoolChair_01", Vector3(-32.8, y, zc + 2.6), 140.0, DOPO, false)
	sedia.rotation.z = deg_to_rad(88)
	sedia.position.y += .25
	# Calcinacci della campata crollata sparsi verso l'interno, muschio dove entra la pioggia.
	for i in 16:
		var p := Vector3(_rng.randf_range(XB - 4.0, XB - 1.3), y, _rng.randf_range(CAMPATA.x - .3, CAMPATA.y + .3))
		var d := Vector3(_rng.randf_range(.12, .5), _rng.randf_range(.05, .2), _rng.randf_range(.1, .45))
		c.pezzo(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.RIGHT, _rng.randf_range(-.2, .2)),
				p + Vector3(0, d.y * .4, 0)), d, mat.cemento_rotto, DOPO, false)
	var muschio := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(2.6, 3.0)
	muschio.mesh = q
	var mm := StandardMaterial3D.new()
	mm.albedo_texture = preload("res://Game/Fase1/texture/muschio.png")
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	mm.roughness = .95
	muschio.material_override = mm
	muschio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	muschio.layers = livello.L_EPOCA[DOPO]
	add_child(muschio)
	muschio.global_position = Vector3(XB - 1.8, y + .02, zc)
	var fredda: OmniLight3D = c.luce(Vector3(XB - 1.6, y + 2.2, zc), Color("#a9b8c0"), .7, 8.0, DOPO, false)
	fredda.light_volumetric_fog_energy = .6


func _pioggia(centro: Vector3, misure: Vector3, quante: int) -> void:
	var quad := QuadMesh.new()
	var m := ShaderMaterial.new()
	m.shader = STRISCIA
	m.set_shader_parameter("colore", Color(.82, .87, .9, .22))
	m.set_shader_parameter("lunghezza", .3)
	m.set_shader_parameter("larghezza", .0038)
	quad.material = m
	var proc := ParticleProcessMaterial.new()
	proc.particle_flag_align_y = true
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = misure * .5
	proc.direction = Vector3(.08, -1, .02)
	proc.spread = 2.0
	proc.initial_velocity_min = 9.5
	proc.initial_velocity_max = 11.5
	proc.gravity = Vector3.ZERO
	var p := GPUParticles3D.new()
	p.process_material = proc
	p.draw_pass_1 = quad
	p.amount = quante
	p.lifetime = .9
	p.preprocess = 1.0
	p.visibility_aabb = AABB(-misure * .6, misure * 1.2)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.global_position = centro
	p.layers = livello.L_EPOCA[DOPO]


# --- L'uscita: il montacarichi, il garage, il camion del convoglio ------------------------------------

## Dopo il salvataggio nel Prima (sequenze/fine_fase.gd): il montacarichi della stanza d'arrivo scende al
## garage del piano strada, dove il camion NT-966 del convoglio carica le ultime casse. La cabina esiste
## due volte, identica: in alto e in basso. Durante la discesa (porte chiuse) il giocatore passa dall'una
## all'altra e non se ne accorge.
func _uscita() -> void:
	y_garage = M.SUOLO
	var cornice: Array[Material] = [c.tinta(Color("#5c6266"), .5, .5), c.tinta(Color("#3b2a1f"), .9, .2)]
	for ep in [PRIMA, DOPO]:
		var m: Material = cornice[ep]
		var z := STANZA.end.y
		c.tra(Vector3(ASC.x - .12, y, z - .05), Vector3(ASC.x, y + ASC_ALTO + .1, z), m, ep, false)
		c.tra(Vector3(ASC.y, y, z - .05), Vector3(ASC.y + .12, y + ASC_ALTO + .1, z), m, ep, false)
		c.tra(Vector3(ASC.x - .12, y + ASC_ALTO, z - .05), Vector3(ASC.y + .12, y + ASC_ALTO + .12, z), m, ep, false)
	c.scritta("SERVICE LIFT  ·  G", Vector3((ASC.x + ASC.y) * .5, y + ASC_ALTO + .32, STANZA.end.y - .06), 180.0, PRIMA, 40,
			Color("#e9e4d6"))
	porte_alto = _cabina(y)
	porte_basso = _cabina(y_garage)
	_garage()


## Una cabina del montacarichi a quota `yb`: acciaio, corrimano, luce, indicatore del piano sopra le porte.
func _cabina(yb: float) -> Array[Node3D]:
	var x0 := CABINA.position.x
	var x1 := CABINA.end.x
	var z0 := CABINA.position.y
	var z1 := CABINA.end.y
	var inox: Material = c.tinta(Color("#b4b9bb"), .3, .85)
	var pav: Material = c.tinta(Color("#2b2b2a"), .9)
	c.tra(Vector3(x0, yb - .3, z0), Vector3(x1, yb, z1), pav, COMUNE, true)
	c.tra(Vector3(x0, yb + CABINA_ALTO, z0), Vector3(x1, yb + CABINA_ALTO + .1, z1), inox, COMUNE, true)
	c.tra(Vector3(x0 - .1, yb, z0), Vector3(x0, yb + CABINA_ALTO, z1), inox, COMUNE, true)
	c.tra(Vector3(x1, yb, z0), Vector3(x1 + .1, yb + CABINA_ALTO, z1), inox, COMUNE, true)
	c.tra(Vector3(x0, yb, z1), Vector3(x1, yb + CABINA_ALTO, z1 + .1), inox, COMUNE, true)
	c.tra(Vector3(x0, yb, z0), Vector3(ASC.x, yb + CABINA_ALTO, z0 + .05), inox, COMUNE, true)
	c.tra(Vector3(ASC.y, yb, z0), Vector3(x1, yb + CABINA_ALTO, z0 + .05), inox, COMUNE, true)
	c.tra(Vector3(ASC.x, yb + ASC_ALTO, z0), Vector3(ASC.y, yb + CABINA_ALTO, z0 + .05), inox, COMUNE, true)
	c.tra(Vector3(x0 + .02, yb + .9, z0 + .3), Vector3(x0 + .06, yb + .95, z1 - .3), inox, COMUNE, false)
	c.tra(Vector3(x1 - .06, yb + .9, z0 + .3), Vector3(x1 - .02, yb + .95, z1 - .3), inox, COMUNE, false)
	c.luce(Vector3((x0 + x1) * .5, yb + CABINA_ALTO - .3, (z0 + z1) * .5), Color("#f3ecdc"), .9, 4.0, COMUNE, false)
	var pannello: Material = c.luminoso(Color("#f3ecdc"), .6)
	c.tra(Vector3(x0 + .3, yb + CABINA_ALTO - .03, z0 + .4), Vector3(x1 - .3, yb + CABINA_ALTO - .01, z1 - .4), pannello, COMUNE, false)
	var indicatore := Label3D.new()
	indicatore.text = "18"
	indicatore.font_size = 64
	indicatore.pixel_size = .003
	indicatore.modulate = Color("#ff9a3c")
	indicatore.outline_size = 0
	indicatore.shaded = false
	add_child(indicatore)
	indicatore.position = Vector3((ASC.x + ASC.y) * .5, yb + ASC_ALTO + .07, z0 + .08)
	indicatori.append(indicatore)
	# Le porte: due ante che scorrono dietro il frontale; finché sono chiuse non si esce.
	var porte: Array[Node3D] = []
	var largo := (ASC.y - ASC.x) * .5
	var anta_mat: Material = c.tinta(Color("#a9afb1"), .3, .85)
	for k in 2:
		var corpo := StaticBody3D.new()
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(largo, ASC_ALTO, .04)
		mi.mesh = b
		mi.material_override = anta_mat
		corpo.add_child(mi)
		var f := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = b.size
		f.shape = bs
		corpo.add_child(f)
		add_child(corpo)
		var chiusa := ASC.x + largo * (k + .5)
		corpo.position = Vector3(chiusa, yb + ASC_ALTO * .5, z0 + .09)
		corpo.set_meta("chiusa", chiusa)
		corpo.set_meta("aperta", chiusa + (-1.0 if k == 0 else 1.0) * (largo - .04))
		corpo.set_meta("mobile", true)
		porte.append(corpo)
	return porte


## Il garage al piano strada: cemento, lampade al sodio, la segnaletica del convoglio, la saracinesca
## verso la strada abbassata (la luce dell'alba passa sotto), il camion in retromarcia verso il montacarichi.
func _garage() -> void:
	var yb := y_garage
	var g0 := GARAGE.position
	var g1 := GARAGE.end
	var cls: Material = c.tinta(Color("#77746d"), .93)
	var pav: Material = c.tinta(Color("#4c4944"), .86)
	var giallo: Material = c.tinta(Color("#c9a227"), .7)
	c.tra(Vector3(g0.x, yb - .3, g0.y), Vector3(g1.x, yb, g1.y), pav, COMUNE, true)
	c.tra(Vector3(g0.x, yb + GARAGE_ALTO, g0.y), Vector3(g1.x, yb + GARAGE_ALTO + .3, g1.y), cls, COMUNE, true)
	c.tra(Vector3(g0.x - .3, yb, g0.y), Vector3(g0.x, yb + GARAGE_ALTO, g1.y), cls, COMUNE, true)
	c.tra(Vector3(g1.x, yb, g0.y), Vector3(g1.x + .3, yb + GARAGE_ALTO, g1.y), cls, COMUNE, true)
	c.tra(Vector3(g0.x, yb, g0.y - .3), Vector3(g1.x, yb + GARAGE_ALTO, g0.y), cls, COMUNE, true)
	c.tra(Vector3(g0.x, yb, g1.y), Vector3(ASC.x, yb + GARAGE_ALTO, g1.y + .3), cls, COMUNE, true)
	c.tra(Vector3(ASC.y, yb, g1.y), Vector3(g1.x, yb + GARAGE_ALTO, g1.y + .3), cls, COMUNE, true)
	c.tra(Vector3(ASC.x, yb + ASC_ALTO, g1.y), Vector3(ASC.y, yb + GARAGE_ALTO, g1.y + .3), cls, COMUNE, true)
	# Cornice del montacarichi e strisce gialle a terra (la corsia del camion, lo stallo davanti alle porte).
	c.tra(Vector3(ASC.x - .12, yb, g1.y - .05), Vector3(ASC.x, yb + ASC_ALTO + .12, g1.y), giallo, COMUNE, false)
	c.tra(Vector3(ASC.y, yb, g1.y - .05), Vector3(ASC.y + .12, yb + ASC_ALTO + .12, g1.y), giallo, COMUNE, false)
	c.tra(Vector3(ASC.x - .12, yb + ASC_ALTO, g1.y - .05), Vector3(ASC.y + .12, yb + ASC_ALTO + .12, g1.y), giallo, COMUNE, false)
	for x in [-37.1, -34.1]:
		c.tra(Vector3(x - .06, yb + .002, -3.6), Vector3(x + .06, yb + .008, 8.6), giallo, COMUNE, false)
	for k in 6:
		var z := 6.6 + k * .45
		c.tra(Vector3(-36.6, yb + .002, z), Vector3(-34.6, yb + .008, z + .18), giallo, COMUNE, false)
	# La saracinesca verso la strada, dietro la cabina del camion, con la luce dell'alba sotto.
	c.tra(Vector3(-38.6, yb, g0.y + .02), Vector3(-32.6, yb + 3.8, g0.y + .12), c.tinta(Color("#6f767a"), .5, .6), COMUNE, false)
	c.tra(Vector3(-38.5, yb + .005, g0.y + .13), Vector3(-32.7, yb + .03, g0.y + .3), c.luminoso(Color("#ffcf9a"), 2.4), COMUNE, false)
	c.luce(Vector3(-35.6, yb + .3, g0.y + .6), Color("#ffcf9a"), .6, 5.0, COMUNE, false)
	# Lampade al sodio.
	for p: Vector3 in [Vector3(-42.0, 0, 1.0), Vector3(-35.6, 0, -1.0), Vector3(-35.6, 0, 6.5), Vector3(-42.0, 0, 7.0)]:
		c.tra(Vector3(p.x - .5, yb + GARAGE_ALTO - .12, p.z - .1), Vector3(p.x + .5, yb + GARAGE_ALTO - .02, p.z + .1),
				c.luminoso(Color("#ffb35c"), 3.0), COMUNE, false)
		c.luce(Vector3(p.x, yb + GARAGE_ALTO - .5, p.z), Color("#ffb35c"), 1.5, 9.0, COMUNE, true)
	# Segnaletica: il convoglio e la sua meta.
	c.cartello("S-CORP  ·  CONVOY LOADING\nNT-966  →  NORTH TRANSFER", Vector3(g0.x + .02, yb + 2.4, 4.0), 90.0, COMUNE, 2.4, .7,
			Color("#1b2f4a"), Color("#eef1f4"), 36)
	c.cartello("TRANSFER DAY  ·  05:00 – 07:00\nALL CASES S-1 … S-6", Vector3(g0.x + .02, yb + 1.5, 4.0), 90.0, COMUNE, 2.4, .5,
			Color("#e9e4d6"), Color("#1d1d1b"), 30)
	for p: Vector3 in [Vector3(-44.6, 0, 7.6), Vector3(-43.9, 0, 8.4), Vector3(-44.8, 0, -2.6)]:
		c.ph("cardboard_box_01", Vector3(p.x, yb, p.z), p.z * 20.0, COMUNE, true, 1.4)
	c.ph("plastic_crate_01", Vector3(-31.6, yb, 7.8), 30.0, COMUNE, true, 1.2)
	c.ph("metal_trash_can", Vector3(-31.4, yb, -3.2), 0.0, COMUNE, true)
	c.ph("korean_fire_extinguisher_01", Vector3(-33.6, yb, 9.6), 180.0, COMUNE, false)
	# Il camion: cabina verso la saracinesca, retro e serranda aperta verso il montacarichi.
	camion = CAMION.new()
	camion.name = "CamionNT966"
	add_child(camion)
	camion.position = Vector3((ASC.x + ASC.y) * .5, yb, CAMION_Z)
	camion.rotation.y = PI
	camion.costruisci(livello, [PRIMA])

extends Node3D
## Ascensore di servizio, l'unico ancora appeso ai cavi: vano dal 22 al 29, cabina, porte scorrevoli.
## Lo comanda la sequenza della discesa (sequenze/discesa.gd); qui ci sono solo i pezzi e i movimenti.
##
##   vano     pozzo nero dal fondo sotto il 22 al soffitto del 29, porte di piano al 29 e al 22
##   cabina   pavimento, pareti, tetto calpestabile (ci si esce dalla botola), pulsantiera, luce
##   vai()    sposta la cabina; il giocatore dentro (o sul tetto) viaggia con lei
##
## Coordinate: vano x 12,25..15,3, z 1,35..4,2 (dietro il muro nord del corridoio, a est).

signal fermata

const M := preload("res://Game/Fase1/torre/misure.gd")
const CANTIERE := preload("res://Game/Mappa/edifici/cantiere.gd")
const COMUNE := -1
const X0 := 12.25
const X1 := 15.3
const Z0 := 1.35
const Z1 := 4.2
## Vano porta (uguale per piani e cabina).
const PORTA_X0 := 12.3
const PORTA_X1 := 13.35
const ALTO_PORTA := 2.1
## Altezza interna della cabina e spessore del tetto.
const ALTO_CABINA := 2.5
const TETTO := .1
## Quota del pavimento della cabina quando si pianta sotto il 22: il tetto resta a filo del piano.
var fermo_22 := M.y(22) - ALTO_CABINA - TETTO - .01
## Pulsantiera della cabina (coordinate della cabina: y relativa al pavimento).
const PULSANTIERA := Vector3(14.72, 1.25, Z0 + .2)

var torre: Node3D
var livello: Node
var mat
var cabina: Node3D
var porta_cabina: Node3D
## piano -> pannello della porta di piano
var porte := {}
var luce: OmniLight3D
var luce_rossa: OmniLight3D
var _plafoniera: StandardMaterial3D
var _quota := 0.0
var _meta := 0.0
var _velocita := 0.0
var _in_moto := false
var _motore_tra := 0.0
var _sfarfallio := false
var _rng := RandomNumberGenerator.new()


func costruisci(nuova_torre: Node3D) -> void:
	torre = nuova_torre
	livello = torre.livello
	mat = torre.mat
	name = "Ascensore"
	_rng.seed = 2207
	# Prima di tutti nel passo di fisica: il giocatore si muove dopo la cabina che lo porta.
	process_physics_priority = -10
	_vano()
	_cabina()
	for n in [29, 22]:
		porte[n] = _porta_scorrevole(Vector3(PORTA_X0, M.y(n), Z0 + .02), "PortaPiano%d" % n,
				torre._cantieri[29].tinta(Color("#7d8386"), .38, .8))
		add_child(porte[n])
	_quota = M.y(29)
	cabina.position.y = _quota


# --- Costruzione --------------------------------------------------------------------------------

func _vano() -> void:
	var c = CANTIERE.new(livello, self)
	c._mat = torre.materiali_cantiere
	c.gruppo = "vano_ascensore"
	var fondo := M.y(22) - 3.9
	var cima := M.y(29) + M.LIBERA
	var nero: Material = mat.nero
	var muro: Material = mat.cemento_rotto
	# Pareti del pozzo (cemento sporco, si vede dal tetto della cabina) e fondo.
	c.tra(Vector3(X0 - .15, fondo, Z0), Vector3(X0, cima, Z1), muro, COMUNE, true)
	c.tra(Vector3(X1, fondo, Z0), Vector3(X1 + .15, cima, Z1), muro, COMUNE, true)
	c.tra(Vector3(X0 - .15, fondo, Z1), Vector3(X1 + .15, cima, Z1 + .15), muro, COMUNE, true)
	c.tra(Vector3(X0, fondo - .2, Z0), Vector3(X1, fondo, Z1), nero, COMUNE, true)
	# Parete di fronte (verso il corridoio) con le aperture al 29 e al 22.
	var buchi := [[M.y(22), M.y(22) + ALTO_PORTA + .04], [M.y(29), M.y(29) + ALTO_PORTA + .04]]
	var da := fondo
	for b in buchi:
		c.tra(Vector3(X0 - .15, da, Z0 - .06), Vector3(X1 + .15, b[0], Z0 - .02), muro, COMUNE, true)
		c.tra(Vector3(PORTA_X1, b[0], Z0 - .06), Vector3(X1 + .15, b[1], Z0 - .02), muro, COMUNE, true)
		c.tra(Vector3(X0 - .15, b[0], Z0 - .06), Vector3(PORTA_X0, b[1], Z0 - .02), muro, COMUNE, true)
		da = b[1]
	c.tra(Vector3(X0 - .15, da, Z0 - .06), Vector3(X1 + .15, cima, Z0 - .02), muro, COMUNE, true)
	# Soglie d'acciaio al 29 e al 22: coprono la fessura tra il pavimento del piano e la cabina.
	for n in [22, 29]:
		c.tra(Vector3(PORTA_X0, M.y(n) - .05, Z0 - .07), Vector3(PORTA_X1, M.y(n), Z0 + .06), mat.metallo, COMUNE, true)
	# Guide della cabina (nello spazio tra cabina e pareti), staffe a ogni piano e numeri sul muro di fondo.
	for x in [X0 + .07, X1 - .07]:
		c.tra(Vector3(x - .04, fondo, 2.7), Vector3(x + .04, cima, 2.85), mat.metallo_scuro, COMUNE, false)
	for n in range(22, 30):
		var y := M.y(n)
		c.tra(Vector3(X0, y - .25, Z1 - .08), Vector3(X1, y, Z1), muro, COMUNE, false)
		var numero: Label3D = c.scritta(str(n), Vector3(13.8, y + 1.4, Z1 - .01), 180.0, COMUNE, 160, Color("#8d877a"), .004, true)
		numero.outline_size = 0
	c.finisci()


func _cabina() -> void:
	cabina = Node3D.new()
	# Sale e scende: niente infestazione appoggiata (Game/Nucleo/infezione/infezione.gd).
	cabina.set_meta("mobile", true)
	cabina.name = "Cabina"
	add_child(cabina)
	var c = CANTIERE.new(livello, cabina)
	c._mat = torre.materiali_cantiere
	c.gruppo = "cabina"
	var acciaio: Material = c.tinta(Color("#8d9396"), .32, .85)
	# Pareti in lamiera verniciata e consumata (non più tinta unita chiara), giunti scuri, acciaio in basso.
	var pannelli: Material = c.tinta(Color("#5d6264"), .48, .7)
	var giunto: Material = c.tinta(Color("#17191a"), .7)
	var fondo: Material = c.tinta(Color("#2b2925"), .9)
	var x0 := X0 + .14
	var x1 := X1 - .14
	var z0 := Z0 + .07
	var z1 := Z1 - .05
	var h := ALTO_CABINA
	# Pavimento, tetto (calpestabile) e pareti.
	c.tra(Vector3(x0, -.12, z0), Vector3(x1, 0, z1), fondo, COMUNE, true)
	c.tra(Vector3(x0, h, z0), Vector3(x1, h + TETTO, z1), acciaio, COMUNE, true)
	c.tra(Vector3(x0, 0, z1 - .05), Vector3(x1, h, z1), pannelli, COMUNE, true)
	c.tra(Vector3(x0, 0, z0), Vector3(x0 + .05, h, z1), pannelli, COMUNE, true)
	c.tra(Vector3(x1 - .05, 0, z0), Vector3(x1, h, z1), pannelli, COMUNE, true)
	c.tra(Vector3(PORTA_X1, 0, z0), Vector3(x1, h, z0 + .05), pannelli, COMUNE, true)
	c.tra(Vector3(x0, ALTO_PORTA, z0), Vector3(PORTA_X1, h, z0 + .05), pannelli, COMUNE, true)
	# Giunti verticali dei pannelli, battiscopa d'acciaio e profilo alto sulle tre pareti.
	for k in range(1, 6):
		var x := lerpf(x0 + .05, x1 - .05, k / 6.0)
		c.tra(Vector3(x - .006, .14, z1 - .06), Vector3(x + .006, h - .1, z1 - .05), giunto, COMUNE, false)
	for k in range(1, 5):
		var z := lerpf(z0 + .05, z1 - .05, k / 5.0)
		c.tra(Vector3(x0 + .05, .14, z - .006), Vector3(x0 + .06, h - .1, z + .006), giunto, COMUNE, false)
		c.tra(Vector3(x1 - .06, .14, z - .006), Vector3(x1 - .05, h - .1, z + .006), giunto, COMUNE, false)
	c.tra(Vector3(x0 + .05, 0, z1 - .07), Vector3(x1 - .05, .14, z1 - .05), acciaio, COMUNE, false)
	c.tra(Vector3(x0 + .05, 0, z0 + .05), Vector3(x0 + .07, .14, z1 - .05), acciaio, COMUNE, false)
	c.tra(Vector3(x1 - .07, 0, z0 + .05), Vector3(x1 - .05, .14, z1 - .05), acciaio, COMUNE, false)
	c.tra(Vector3(x0 + .05, h - .1, z1 - .07), Vector3(x1 - .05, h, z1 - .05), acciaio, COMUNE, false)
	c.cartello("SERVICE LIFT · 8 PERSONS · 630 KG", Vector3(14.72, 1.8, z0 + .07), 0.0, COMUNE, .5, .1,
			Color("#c9c3b2"), Color("#1d1d1b"), 12)
	# Corrimano, specchio rotto, zoccolo.
	for z in [z1 - .09]:
		c.tra(Vector3(x0 + .1, .9, z - .03), Vector3(x1 - .1, .94, z), acciaio, COMUNE, false)
	c.tra(Vector3(x0 + .4, 1.0, z1 - .055), Vector3(x1 - .4, 2.1, z1 - .05), c.tinta(Color("#8e9ea2"), .08, .9), COMUNE, false)
	# Botola sul soffitto (bordo) e plafoniera.
	c.tra(Vector3(14.0, h - .02, 2.5), Vector3(14.9, h, 2.56), acciaio, COMUNE, false)
	c.tra(Vector3(14.0, h - .02, 3.4), Vector3(14.9, h, 3.46), acciaio, COMUNE, false)
	_plafoniera = c.luminoso(Color("#f2e6c8"), 2.0)
	c.tra(Vector3(12.8, h - .03, 2.3), Vector3(13.6, h, 3.5), _plafoniera, COMUNE, false)
	# Pulsantiera sul fronte, a est (la porta aperta scorre fino a x 14,45): placca e pulsanti.
	c.tra(Vector3(14.6, 1.0, z0 + .05), Vector3(14.85, 1.5, z0 + .065), acciaio, COMUNE, false)
	var tasto: Material = c.luminoso(Color("#ffb347"), 1.2)
	for i in 8:
		c.tra(Vector3(14.65 + (i % 2) * .1, 1.08 + (i / 2) * .1, z0 + .065), Vector3(14.7 + (i % 2) * .1, 1.12 + (i / 2) * .1, z0 + .072),
				tasto, COMUNE, false)
	# Cavi d'acciaio agganciati al tetto: salgono con la cabina fino in cima al vano.
	for i in 3:
		var x := 13.5 + i * .3
		c.tra(Vector3(x - .012, h + TETTO, 2.86), Vector3(x + .012, h + TETTO + 30.0, 2.89), mat.metallo_scuro, COMUNE, false)
	c.tra(Vector3(13.35, h + TETTO, 2.7), Vector3(14.35, h + TETTO + .25, 3.05), mat.metallo_scuro, COMUNE, false)
	c.finisci()
	porta_cabina = _porta_scorrevole(Vector3(PORTA_X0, 0, z0 + .1), "PortaCabina", acciaio)
	cabina.add_child(porta_cabina)
	luce = OmniLight3D.new()
	luce.light_color = Color("#f2e3c4")
	luce.light_energy = 1.4
	luce.omni_range = 4.0
	luce.shadow_enabled = true
	luce.light_bake_mode = Light3D.BAKE_DISABLED
	luce.position = Vector3(13.2, h - .3, 2.9)
	cabina.add_child(luce)
	luce_rossa = OmniLight3D.new()
	luce_rossa.light_color = Color("#ff3020")
	luce_rossa.light_energy = 0.0
	luce_rossa.omni_range = 3.5
	luce_rossa.light_bake_mode = Light3D.BAKE_DISABLED
	luce_rossa.position = Vector3(14.9, h - .2, 3.9)
	cabina.add_child(luce_rossa)


## Pannello scorrevole: scatola con collisione. Chiuso copre il vano porta, aperto scorre verso est.
func _porta_scorrevole(p: Vector3, nome: String, materiale: Material) -> Node3D:
	var corpo := StaticBody3D.new()
	corpo.name = nome
	corpo.collision_layer = 1
	corpo.collision_mask = 0
	corpo.position = p
	var largo := PORTA_X1 - PORTA_X0 + .04
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(largo, ALTO_PORTA, .04)
	mi.mesh = b
	mi.material_override = materiale
	mi.position = Vector3(largo * .5, ALTO_PORTA * .5, 0)
	corpo.add_child(mi)
	var forma := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = b.size
	forma.shape = bs
	forma.position = mi.position
	corpo.add_child(forma)
	corpo.set_meta("chiusa_x", p.x)
	return corpo


# --- Comandi -------------------------------------------------------------------------------------

## Apre (o chiude) una porta scorrevole. `quanto` 1 = tutta, .4 = forzata a metà.
func scorri(porta: Node3D, quanto: float, durata := 1.3) -> Signal:
	var x: float = porta.get_meta("chiusa_x") + (PORTA_X1 - PORTA_X0 + .02) * quanto
	var tw := create_tween()
	tw.tween_property(porta, "position:x", x, durata).set_trans(Tween.TRANS_SINE)
	return tw.finished


func porte_al_piano(n: int, aperte: bool, subito := false) -> void:
	var durata := 0.0 if subito else 1.3
	if not subito:
		_suona("ascensore_porte", Vector3(12.8, M.y(n) + 1.2, Z0))
	if subito:
		porte[n].position.x = porte[n].get_meta("chiusa_x") + ((PORTA_X1 - PORTA_X0 + .02) if aperte else 0.0)
		porta_cabina.position.x = porta_cabina.get_meta("chiusa_x") + ((PORTA_X1 - PORTA_X0 + .02) if aperte else 0.0)
		return
	scorri(porte[n], 1.0 if aperte else 0.0, durata)
	scorri(porta_cabina, 1.0 if aperte else 0.0, durata)


## Sposta la cabina a `quota` (pavimento) con `velocita` m/s; await per l'arrivo.
func vai(quota: float, velocita: float) -> void:
	_meta = quota
	_velocita = velocita
	_in_moto = true
	_motore_tra = 0.0
	await fermata


## Ferma la cabina dov'è (la scossa del blocco).
func ferma() -> void:
	if _in_moto:
		_in_moto = false
		fermata.emit()


## Mette la cabina a una quota senza movimento (checkpoint).
func metti(quota: float) -> void:
	_in_moto = false
	_quota = quota
	cabina.position.y = quota


func quota() -> float:
	return _quota


## Luci della cabina: "accese", "spente", "emergenza" (rossa fioca), "sfarfalla".
func luci(modo: String) -> void:
	_sfarfallio = modo == "sfarfalla"
	luce.light_energy = 1.4 if modo in ["accese", "sfarfalla"] else 0.0
	_plafoniera.emission_energy_multiplier = 2.0 if modo in ["accese", "sfarfalla"] else 0.0
	luce_rossa.light_energy = .9 if modo == "emergenza" else 0.0


func dentro(p: Vector3) -> bool:
	return p.x > X0 and p.x < X1 and p.z > Z0 and p.z < Z1 and p.y > _quota - .3 and p.y < _quota + ALTO_CABINA + TETTO + 1.9


func _physics_process(dt: float) -> void:
	# Luce della cabina (con ombre) solo se il giocatore è vicino.
	var gv: Node3D = livello.get("giocatore")
	var vicino := gv != null and absf(gv.global_position.y - _quota) < 7.0
	luce.visible = vicino
	luce_rossa.visible = vicino
	if _sfarfallio:
		var acceso := _rng.randf() > .12
		luce.light_energy = 1.4 if acceso else .1
		_plafoniera.emission_energy_multiplier = 2.0 if acceso else .1
	if not _in_moto:
		return
	var passo := signf(_meta - _quota) * minf(absf(_meta - _quota), _velocita * dt)
	var g: Node3D = livello.get("giocatore")
	var porta_con_se := g != null and dentro(g.global_position)
	_quota += passo
	cabina.position.y = _quota
	if porta_con_se:
		g.global_position.y += passo
	_motore_tra -= dt
	if _motore_tra <= 0.0:
		_motore_tra = 5.8
		_suona("ascensore_motore", null, -4.0)
	if absf(_meta - _quota) < .001:
		_in_moto = false
		fermata.emit()


func _suona(nome: String, p: Variant = null, db := 0.0) -> void:
	var suoni: Node = livello.get("suoni")
	if suoni:
		suoni.suona(nome, p, db)

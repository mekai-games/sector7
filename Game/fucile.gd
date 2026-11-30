extends Node3D
## Il fucile a pompa M07 in prima persona (lo gestisce arma.gd: stessa vista sovrapposta della pistola).
## Il modello (Game/Modelli/Fucile_Pompa) è il solo fucile, senza braccia né clip: le braccia vengono
## dalla Makarov (Makarov_FPS_Ricarica.glb), pezzi rigidi messi in posa e fermati: la destra con il
## guanto sull'impugnatura del calcio, la sinistra (quella della ricarica) sulla pompa, e segue la pompa.
## Tutto il movimento è fatto qui: estrazione, ondeggio del passo, rinculo, la pompa dopo ogni colpo, la
## ricarica una cartuccia alla volta (la sinistra va dalla pompa alla finestra di caricamento e torna),
## la mira (il fucile al centro, la bindella in linea con l'occhio).
##
## Cinque cartucce nel serbatoio; nove pallini a colpo (giocatore.gd, `_colpo_fucile`).

const MODELLO := preload("res://Game/Modelli/Fucile_Pompa/Fucile_Pompa_M07.glb")
const BRACCIA := preload("res://Game/Modelli/Makarov_FPS/Makarov_FPS_Ricarica.glb")
const CARTUCCE := 5
## Tempi (s): rinculo prima della pompa, pompa, una cartuccia, estrazione e riposizione.
const DOPO_SPARO := .2
const POMPA := .5
const CARTUCCIA := .62
const ESTRAI := .4
const RIPONI := .28
## La corsa della pompa (m, verso il calcio).
const CORSA := .085

signal finito_riponi

var arma: Node
var supporto: Node3D
var corpo_fucile: Node3D
var pompa: Node3D
var presa: Node3D
var cartuccia_in_mano: MeshInstance3D
var presente := false
var cartucce := 0
var riserva := 0
## Assente, Estrazione, Pronta, Sparo, Pompa, Ricarica, Riponi, Calcio
var stato := &"Assente"
var in_mira := false
var _t := 0.0
var _alza := 0.0
var _mira := 0.0
var _rinculo := 0.0
var _pompa_k := 0.0
var _carica_k := 0.0
var _ferma_ricarica := false
var _passo := 0.0
var _calcio := 0.0
## 1 mentre la sinistra è al dispositivo (cambio d'epoca, dispositivo scarico): il fucile in una mano sola.
var _libera := 0.0
var _pompa_riposo := Vector3.ZERO
var _fianco := Transform3D()
var _in_mira := Transform3D()
## La manica sinistra: dal polso (che segue la pompa) a una spalla ferma, fuori dallo schermo.
var _polso: Node3D
var _manica: MeshInstance3D
var _polso_in_presa := Vector3.ZERO
const SPALLA := Vector3(-.34, -.44, .12)
## Da fianco: quanto più in basso a destra della pistola (spazio della camera della vista) e quanto la
## canna piega verso il centro (x a sinistra, y in su).
const SPOSTA_FIANCO := Vector3(.075, -.07, .04)
const CONVERGE := Vector2(.2, .12)
## La sinistra: dove va il centro del pugno nel riferimento della pompa (appena sotto l'asse: il palmo
## sotto la pompa) e, nel riferimento del braccio della ricarica a 0,6 s, il centro del pugno e il polso.
## Quanto la mano può girare attorno alla pompa e piegarsi verso la spalla (gradi).
const PALMO_POMPA := Vector3(0, -.006, -.035)
const PUGNO_SINISTRA := Vector3(.084, -.192, -.243)
const POLSO_SINISTRA := Vector3(.016, -.257, -.238)
const GIRO_MAX := 25.0
const PIEGA_MAX := 12.0


## Costruisce la vista dentro `vista` (il SubViewport di arma.gd).
func costruisci(arma_: Node, vista: SubViewport) -> void:
	arma = arma_
	supporto = Node3D.new()
	supporto.name = "Fucile"
	vista.add_child(supporto)
	corpo_fucile = MODELLO.instantiate()
	supporto.add_child(corpo_fucile)
	pompa = corpo_fucile.find_child("M07_Pump", true, false) as Node3D
	_pompa_riposo = pompa.position
	# La destra: il braccio della Makarov nella posa da fermo, senza pistola.
	var destra: Node3D = BRACCIA.instantiate()
	supporto.add_child(destra)
	_metti_in_posa(destra, &"Idle", 0.0)
	_solo(destra, ["Makarov_ManoDestra"])
	# La sinistra: il braccio della ricarica a 0,6 s (la mano chiusa attorno al caricatore che entra).
	var sinistra: Node3D = BRACCIA.instantiate()
	presa = Node3D.new()
	presa.name = "Presa"
	pompa.add_child(presa)
	presa.add_child(sinistra)
	_metti_in_posa(sinistra, &"Reload", .6)
	_solo(sinistra, ["ReloadShoulder"])
	if arma.has_method("_maniche_come_la_giacca"):
		arma._maniche_come_la_giacca(destra)
		arma._maniche_come_la_giacca(sinistra)
	# La camera della vista guarda in basso a destra, verso la Makarov (tenuta di sbieco). Il fucile invece
	# va lungo lo sguardo, appena verso il centro: tutto il braccio destro gira attorno alla sua mano finché
	# la pistola (nascosta) punta lì, e il calcio del fucile va dove la mano stringeva l'impugnatura.
	var c: Transform3D = arma.camera_vista.transform
	var mano := destra.find_child("RightHand", true, false) as Node3D
	var pistola := destra.find_child("Pistola", true, false) as Node3D
	var impugnatura := corpo_fucile.find_child("Grip_Primary", true, false) as Node3D
	var presa_mano := _in(destra, mano).origin + Vector3(-.008, -.022, .012)
	var dir_pistola := (_in(destra, pistola).basis * Vector3(0, 0, -1)).normalized()
	# Più in basso a destra della pistola (si vedono canna, pompa e mano sinistra), la canna che converge
	# verso il centro dello schermo.
	var spostamento := c.basis * SPOSTA_FIANCO
	var dir := (-c.basis.z - c.basis.x * CONVERGE.x + c.basis.y * CONVERGE.y).normalized()
	var volta := Basis(Quaternion(dir_pistola, dir))
	destra.transform = Transform3D(volta, presa_mano - volta * presa_mano + spostamento)
	presa_mano += spostamento
	var su := c.basis.y
	var x := su.cross(-dir).normalized()
	corpo_fucile.transform = Transform3D(Basis(x, (-dir).cross(x).normalized(), -dir), Vector3.ZERO)
	var grip := corpo_fucile.transform * _in(corpo_fucile, impugnatura).origin
	corpo_fucile.position += presa_mano - grip
	# La sinistra sulla pompa: solo il guanto della ricarica, senza la sua manica corta; una manica vera la
	# collega a una spalla fuori dallo schermo, in basso a sinistra. In quella posa il pugno è chiuso attorno a
	# un tubo lungo Z (riferimento del braccio): il pollice lungo il tubo verso -Z, sul lato -X; le dita che
	# girano sopra il lato +X; il polso in basso verso -X. Il riferimento della pompa è girato di 180° rispetto
	# alla vista (la canna verso +Z, +X a sinistra): girata di mezzo giro, la mano ha il pollice sul fianco
	# sinistro della pompa verso la volata, le dita sopra il fianco destro e il polso in basso a sinistra.
	# Poi gira un poco attorno alla pompa e si inclina perché il polso vada verso la spalla.
	var pompa_in_vista := _in(supporto, pompa)
	var spalla := pompa_in_vista.affine_inverse() * (c * SPALLA)
	var bersaglio := PALMO_POMPA
	var mezzo_giro := Basis(Vector3.UP, PI)
	var dal_pugno := mezzo_giro * (POLSO_SINISTRA - PUGNO_SINISTRA)
	var verso_spalla := (spalla - bersaglio).normalized()
	var giro_pompa := Vector2(dal_pugno.x, dal_pugno.y).angle_to(Vector2(verso_spalla.x, verso_spalla.y))
	giro_pompa = clampf(giro_pompa, -deg_to_rad(GIRO_MAX), deg_to_rad(GIRO_MAX))
	var gira := Basis(Vector3.BACK, giro_pompa)
	var polso_ora := (gira * dal_pugno).normalized()
	var asse := polso_ora.cross(verso_spalla)
	if asse.length() > .001:
		gira = Basis(asse.normalized(), minf(polso_ora.angle_to(verso_spalla), deg_to_rad(PIEGA_MAX))) * gira
	# Il polso un poco dentro il polsino del guanto: il guanto entra nella manica.
	_polso_in_presa = bersaglio + gira * dal_pugno * .8
	gira = gira * mezzo_giro
	sinistra.transform = Transform3D(gira, bersaglio - gira * PUGNO_SINISTRA)
	for n in sinistra.find_children("ReloadSleeve*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).hide()
	# Il polso (nel riferimento della presa, che segue la pompa): da lì parte la manica.
	_polso = Node3D.new()
	_polso.name = "Polso"
	presa.add_child(_polso)
	_polso.position = _polso_in_presa
	_manica = MeshInstance3D.new()
	var tubo := CylinderMesh.new()
	tubo.top_radius = .043
	tubo.bottom_radius = .06
	tubo.height = 1.0
	tubo.radial_segments = 12
	_manica.mesh = tubo
	var giacca := destra.find_child("TailoredJacketSleeve", true, false) as MeshInstance3D
	if giacca:
		_manica.material_override = giacca.get_active_material(0)
	supporto.add_child(_manica)
	# Una cartuccia rossa per la ricarica, nella sinistra.
	cartuccia_in_mano = MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = .0095
	cil.bottom_radius = .0095
	cil.height = .065
	cil.radial_segments = 10
	var rossa := StandardMaterial3D.new()
	rossa.albedo_color = Color(.38, .05, .04)
	rossa.roughness = .55
	cil.material = rossa
	cartuccia_in_mano.mesh = cil
	cartuccia_in_mano.rotation_degrees = Vector3(90, 0, 0)
	cartuccia_in_mano.position = Vector3(0, -.025, .01)
	presa.add_child(cartuccia_in_mano)
	cartuccia_in_mano.hide()
	_fianco = Transform3D(Basis(), Vector3.ZERO)
	_in_mira = _posa_mira()
	supporto.hide()


func _in(radice: Node3D, nodo: Node3D) -> Transform3D:
	var t := Transform3D()
	var n: Node = nodo
	while n != null and n != radice:
		t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


func _metti_in_posa(braccia: Node3D, clip: StringName, quando: float) -> void:
	var ap := braccia.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap == null:
		return
	ap.play(clip)
	ap.seek(quando, true)
	ap.pause()


## Lascia visibili solo i rami `tenere` (e i loro figli), senza LOD.
func _solo(braccia: Node3D, tenere: Array) -> void:
	for mi in braccia.find_children("*", "MeshInstance3D", true, false):
		var n: Node = mi
		var tieni := false
		while n != null and n != braccia:
			if String(n.name) in tenere:
				tieni = true
				break
			n = n.get_parent()
		if "LOD1" in String(mi.name) or "LOD2" in String(mi.name) or "_LOD" in String(mi.get_parent().name):
			tieni = false
		(mi as MeshInstance3D).visible = tieni
	for nodo in braccia.find_children("*LOD1*", "Node3D", true, false) + braccia.find_children("*LOD2*", "Node3D", true, false):
		(nodo as Node3D).visible = false


## In mira: il mirino poco sotto il centro, il castello più in basso e appena a destra (con la canna dritta
## sotto l'occhio il calcio passava davanti alla camera e copriva tutto).
const MIRA_MIRINO := Vector3(0, -.034, -.9)
const MIRA_IMPUGNATURA := Vector3(.042, -.118, -.24)
func _posa_mira() -> Transform3D:
	var c: Transform3D = arma.camera_vista.transform
	var mirino := corpo_fucile.find_child("Front_Marker", true, false) as Node3D
	var impugnatura := corpo_fucile.find_child("Grip_Primary", true, false) as Node3D
	var davanti := corpo_fucile.transform * _in(corpo_fucile, mirino).origin
	var dietro := corpo_fucile.transform * _in(corpo_fucile, impugnatura).origin
	var voluto := (c * MIRA_MIRINO - c * MIRA_IMPUGNATURA).normalized()
	var giro := Basis(Quaternion((davanti - dietro).normalized(), voluto))
	return Transform3D(giro, c * MIRA_IMPUGNATURA - giro * dietro)


# --- Comandi (da arma.gd) -----------------------------------------------------------------------

func estrai() -> void:
	supporto.show()
	stato = &"Estrazione"
	_t = 0.0
	_alza = 0.0
	_suona("fucile_pompa", -10.0)


func riponi() -> void:
	if stato == &"Assente":
		finito_riponi.emit()
		return
	stato = &"Riponi"
	_t = 0.0
	in_mira = false


func spara() -> bool:
	if _libera > .05:
		return false
	if stato == &"Ricarica":
		_ferma_ricarica = true
		return false
	if stato != &"Pronta":
		return false
	if cartucce <= 0:
		_suona("fucile_vuoto")
		_rinculo = .15
		return false
	cartucce -= 1
	stato = &"Sparo"
	_t = 0.0
	_rinculo = 1.0
	_suona("fucile_sparo", 2.0)
	arma.munizioni_cambiate.emit(cartucce, riserva)
	return true


func ricarica() -> void:
	if _libera > .05 or stato != &"Pronta" or cartucce >= CARTUCCE or riserva <= 0:
		return
	stato = &"Ricarica"
	_ferma_ricarica = false
	_t = 0.0
	_carica_k = 0.0


## Colpo col calcio: una spinta in avanti del fucile.
func colpo_calcio() -> bool:
	if stato != &"Pronta":
		return false
	stato = &"Calcio"
	_t = 0.0
	return true


# --- Movimento ----------------------------------------------------------------------------------

func _process(dt: float) -> void:
	if supporto == null or not supporto.visible:
		return
	_t += dt
	match stato:
		&"Estrazione":
			_alza = minf(_t / ESTRAI, 1.0)
			if _t >= ESTRAI:
				stato = &"Pronta"
		&"Riponi":
			_alza = 1.0 - minf(_t / RIPONI, 1.0)
			if _t >= RIPONI:
				stato = &"Assente"
				supporto.hide()
				finito_riponi.emit()
				return
		&"Sparo":
			if _t >= DOPO_SPARO:
				stato = &"Pompa"
				_t = 0.0
				_suona("fucile_pompa")
		&"Pompa":
			var k := _t / POMPA
			_pompa_k = sin(clampf(k, 0.0, 1.0) * PI)
			if _t >= POMPA:
				_pompa_k = 0.0
				stato = &"Pronta"
		&"Ricarica":
			_ricarica(dt)
		&"Calcio":
			_calcio = sin(clampf(_t / .42, 0.0, 1.0) * PI)
			if _t >= .42:
				_calcio = 0.0
				stato = &"Pronta"
	# La sinistra va al dispositivo del polso: lascia la pompa (sparisce in basso, fuori dallo schermo,
	# mentre il braccio del dispositivo entra) e il fucile resta nella destra, abbassato e girato di fianco.
	# Senza questo si vedevano tre braccia: le due del fucile e quella del dispositivo.
	var dispositivo_su: bool = arma.dispositivo != null and arma.dispositivo.visible
	_libera = move_toward(_libera, 1.0 if dispositivo_su else 0.0, dt / (.12 if dispositivo_su else .22))
	var via := smoothstep(0.0, 1.0, _libera)
	if stato != &"Ricarica":
		presa.position = Vector3(0, -.22, -.1) * via
	presa.visible = via < .55
	_manica.visible = presa.visible
	# Mira solo da fermi col fucile pronto (o mentre spara), con due mani.
	var vuole_mira: bool = arma.mira_richiesta and stato in [&"Pronta", &"Sparo", &"Pompa"] and _libera < .05
	in_mira = vuole_mira
	_mira = move_toward(_mira, 1.0 if vuole_mira else 0.0, dt / .16)
	_rinculo = move_toward(_rinculo, 0.0, dt * 4.5)
	pompa.position = _pompa_riposo + Vector3(0, 0, -CORSA * _pompa_k)
	# Il passo: ondeggia di più da fianco che in mira.
	var corpo := get_parent().get_parent().get_parent() as CharacterBody3D
	var v := 0.0
	if corpo:
		v = Vector2(corpo.velocity.x, corpo.velocity.z).length()
	_passo += dt * clampf(v, 0.0, 7.0) * 1.6
	var ampiezza := clampf(v / 4.2, 0.0, 1.4) * lerpf(1.0, .25, _mira)
	var ondeggio := Vector3(sin(_passo) * .008, -absf(cos(_passo)) * .008, 0) * ampiezza
	var respiro := Vector3(0, sin(Time.get_ticks_msec() * .0013) * .0025, 0)
	var base := _fianco.interpolate_with(_in_mira, smoothstep(0.0, 1.0, _mira))
	# Rinculo: indietro e su, girato attorno all'impugnatura.
	var r := _rinculo * _rinculo
	var calcio := _calcio
	var giu := maxf(1.0 - smoothstep(0.0, 1.0, _alza), .1 * via)
	var giro := Basis.from_euler(Vector3(deg_to_rad(9.0 * r - 38.0 * giu - 6.0 * calcio), deg_to_rad(-8.0 * giu - 3.0 * via), deg_to_rad(10.0 * giu + 22.0 * _carica_k + 9.0 * via)))
	var sposta := Vector3(.012 * via, -.02 * r - .18 * giu - .03 * _carica_k, .07 * r - .12 * calcio + .015 * via) + ondeggio + respiro
	# Tutto nello spazio della camera della vista (come la pistola in arma.gd).
	var c: Transform3D = arma.camera_vista.transform
	supporto.transform = c * Transform3D(giro, sposta) * c.affine_inverse() * base
	_aggiorna_manica(c)


func _aggiorna_manica(c: Transform3D) -> void:
	if _manica == null or _polso == null:
		return
	var inv := supporto.global_transform.affine_inverse()
	var vista_cam: Transform3D = arma.camera_vista.global_transform
	var a: Vector3 = inv * _polso.global_position
	var b: Vector3 = inv * (vista_cam * SPALLA)
	var lungo: float = a.distance_to(b)
	var y: Vector3 = (a - b).normalized()
	var x: Vector3 = y.cross(Vector3.FORWARD if absf(y.z) < .9 else Vector3.RIGHT).normalized()
	var z: Vector3 = x.cross(y)
	_manica.transform = Transform3D(Basis(x, y * lungo, z), (a + b) * .5)


## Una cartuccia alla volta: la sinistra lascia la pompa, va alla finestra di caricamento con la
## cartuccia, la spinge dentro e torna. Uno sparo durante la ricarica la ferma alla fine della cartuccia.
func _ricarica(dt: float) -> void:
	var k := _t / CARTUCCIA
	_carica_k = move_toward(_carica_k, 1.0, dt * 5.0)
	var andata := sin(clampf(k, 0.0, 1.0) * PI)
	# Verso il calcio = -Z nel riferimento della pompa.
	presa.position = Vector3(0, -.045 * andata, -.2 * andata)
	cartuccia_in_mano.visible = k < .55
	if _t >= CARTUCCIA:
		_t = 0.0
		cartucce += 1
		riserva -= 1
		_suona("fucile_cartuccia")
		arma.munizioni_cambiate.emit(cartucce, riserva)
		if cartucce >= CARTUCCE or riserva <= 0 or _ferma_ricarica:
			presa.position = Vector3.ZERO
			cartuccia_in_mano.hide()
			_carica_k = 0.0
			stato = &"Pronta"


func _suona(nome: String, db := 0.0) -> void:
	var s: Node = get_tree().get_first_node_in_group("suoni")
	if s:
		s.suona(nome, null, db)

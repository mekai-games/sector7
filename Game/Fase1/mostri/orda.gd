extends Node
## L'orda della fuga finale (sequenze/evasione.gd): una massa di creature guidate lungo un percorso
## fisso (il corridoio del 22, il varco del 22E, il solaio rotto), su pavimento, pareti e soffitto.
## Non pensano da sole: le muove questo nodo, così la fuga è sempre leggibile e giusta.
##
## Ognuna tiene la sua corsia (pavimento, muro, soffitto) per tutta la corsa: sale una volta, dopo il
## tratto a terra, e scende una volta, qualche metro prima della fine, ciascuna in un punto suo (non tutte
## insieme). Sale e scende di corsa girando attorno agli spigoli, dal soffitto passando dal muro: niente
## salti in volo.
##
## Regolatore: la massa sta qualche metro dietro al giocatore. Se lui scatta il distacco resta, se
## cammina si accorcia, se si ferma lo prendono in un secondo. Quando l'orda è ancora davanti a lui
## (gli viene incontro) avanza più piano: il tempo di vederla e voltarsi.
##
##   orda.prepara(livello, punti)   percorso: dal pozzo dell'ascensore al bordo del salto
##   orda.crea(n, radice)           n creature nascoste, pronte a uscire
##   orda.esci(i, da)               la i-esima salta fuori da `da` e prende il percorso
##   orda.aggiungi(mostro, s)       una creatura di un evento (soffitto, griglia, vetrata) si unisce

signal preso(mostro: CharacterBody3D)

const MOSTRO := preload("res://Game/Fase1/mostri/mostro.gd")
const PASSO_GALOPPO := 4.25
## Scatto del giocatore (giocatore.gd).
const SCATTO := 6.2
enum { PAVIMENTO, SOFFITTO, PARETE_S, PARETE_N }
## Corsia e distanza dalla testa della massa, per le creature dell'orda (in ordine di uscita).
const FORMAZIONE := [[PAVIMENTO, 0.0, .35], [SOFFITTO, .6, 0.0], [PARETE_S, 1.1, 0.0], [PAVIMENTO, 1.5, -.4],
		[PARETE_N, 2.0, 0.0], [SOFFITTO, 2.6, 0.0], [PAVIMENTO, 3.1, .45], [PARETE_S, 3.7, 0.0],
		[PAVIMENTO, 4.3, -.35], [SOFFITTO, 4.9, 0.0], [PARETE_N, 5.4, 0.0], [PAVIMENTO, 6.0, .1]]

var liv: Node3D
var percorso: PackedVector3Array
var _cumul: PackedFloat32Array
## {m, s, corsia, scarto, lato, dentro}
var membri: Array = []
## Progresso della massa lungo il percorso (metri dal pozzo).
var testa := 0.0
var attiva := false
## Falso finché l'orda viene incontro al giocatore; vero quando lui si è voltato e scappa.
var caccia := false
## Distacco che la massa cerca di tenere dal giocatore che scappa.
var distacco := 4.0
## Quota del soffitto e filo dei muri del corridoio, sopra e ai lati del percorso.
var soffitto := 3.23
var muro_z := 1.1
## Oltre questa x il corridoio finisce (varco del 22E): niente pareti, si scende a terra.
var fine_corridoio := -15.6
## Oltre questa x (verso ovest) il muro sud è ingombro dalle travi crollate: chi corre lì passa sul soffitto.
var ingombro_sud := -INF
## Il giocatore ha saltato: si ammassano sul bordo e urlano verso il vuoto (niente più prese).
var radunata := false
var _presa := 0.0
var _sfiorata := 0.0
## Prossimo urlo della massa che corre.
var _urlo := 0.0
var _girato := 0.0
var _s_prec := 0.0
var s_giocatore := 0.0
var vicino := INF
## Vero durante una scena guidata: la massa avanza anche a gioco fermo (le si vede arrivare).
var in_scena := false
## Passo della massa che viene incontro (prima che il giocatore si volti e scappi), m/s.
var passo_incontro := 4.0
## Fino a questi metri dall'inizio del percorso tutte corrono a terra (un tratto che non è il corridoio
## dritto: il braccio da cui arriva la massa nel cunicolo del 21).
var solo_pavimento_fino := 0.0


func prepara(livello: Node3D, punti: Array) -> void:
	liv = livello
	percorso = PackedVector3Array(punti)
	_cumul = PackedFloat32Array([0.0])
	for i in range(1, percorso.size()):
		_cumul.append(_cumul[i - 1] + _piano(percorso[i]).distance_to(_piano(percorso[i - 1])))


func lunghezza() -> float:
	return _cumul[_cumul.size() - 1]


func crea(n: int, radice: Node3D) -> void:
	for i in n:
		var m: CharacterBody3D = MOSTRO.new()
		m.variante = ["base", "ferita", "base", "base", "ferita"][i % 5]
		m.vita_massima = 70.0
		m.danno = 30.0
		m.strato_modello = liv.L_EPOCA[liv.DOPO]
		m.name = "Orda%d" % i
		m.set_meta("orda", true)
		radice.add_child(m)
		m.collega(liv, liv.giocatore)
		var f: Array = FORMAZIONE[i % FORMAZIONE.size()]
		membri.append({"m": m, "s": -1.0, "corsia": f[0], "scarto": f[1], "lato": f[2], "dentro": false,
				"sale": .4 + fmod(i * 1.37, 4.2), "scende": 2.4 + fmod(i * .91, 3.2),
				"via": PARETE_S if i % 2 == 0 else PARETE_N})
		_parcheggia(membri[membri.size() - 1])


## Tutte le creature (vive e morte) per chi le cerca (camera_viva: la paura).
func mostri() -> Array:
	return membri.map(func(d: Dictionary) -> CharacterBody3D: return d.m)


## La i-esima creatura salta fuori da `da` (il pozzo) e prende il percorso.
func esci(i: int, da: Vector3) -> void:
	if i >= membri.size():
		return
	var d: Dictionary = membri[i]
	var m: CharacterBody3D = d.m
	m.show()
	m.process_mode = Node.PROCESS_MODE_INHERIT
	m.guida(true)
	m.suona_clip(&"Pounce", .05, 1.2)
	m.global_position = da
	var arrivo := punto(0.0)
	m.rotation.y = atan2(arrivo.x - da.x, arrivo.z - da.z)
	var tw := m.create_tween()
	tw.tween_property(m, "global_position", arrivo, .28).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void:
		d.s = minf(testa, 0.0)
		d.dentro = true
		m.suona_clip(&"Gallop", .15))
	if randf() < .6:
		liv.suoni.suona("mostro_urlo", da, -2.0)


## Una creatura di un evento si unisce all'orda a `s` (metri lungo il percorso).
func aggiungi(m: CharacterBody3D, s: float, corsia := PAVIMENTO) -> void:
	m.set_meta("orda", true)
	m.guida(true)
	m.suona_clip(&"Gallop", .15)
	membri.append({"m": m, "s": s, "corsia": corsia, "scarto": maxf(testa - s, 0.0), "lato": 0.0, "dentro": true,
			"sale": 0.0, "scende": 2.4, "via": PARETE_S})


## Si fermano (sul bordo del salto): urlano verso il vuoto.
func ferma() -> void:
	attiva = false
	for d in membri:
		var m: CharacterBody3D = d.m
		if d.dentro and m.e_viva():
			m.suona_clip(&"Roar_Quadruped" if d.corsia == PAVIMENTO else &"Idle_Quadruped", .3)


## Il giocatore è saltato: corrono fino al bordo e si ammassano lì.
func raduna() -> void:
	radunata = true
	attiva = true
	caccia = true


## Tutte subito sul bordo, già ammassate (ripresa dall'atterraggio nel palazzo di fronte).
func al_bordo() -> void:
	radunata = true
	attiva = true
	caccia = true
	testa = lunghezza()
	for d in membri:
		var m: CharacterBody3D = d.m
		if not is_instance_valid(m) or not m.e_viva():
			continue
		m.show()
		m.process_mode = Node.PROCESS_MODE_INHERIT
		m.guida(true)
		d.dentro = true
		d.s = lunghezza() - .3 - d.scarto * .55
		d.ferma = true
		_posa(d, 1.0, .01)
		m.suona_clip(&"Idle_Quadruped", .1)


## Tutte già lungo il percorso, in formazione, con la testa a `s_testa` metri dall'inizio: la massa che
## sta già arrivando (la scena del cunicolo). Chi resterebbe prima dell'inizio aspetta lì, nel buio.
func schiera(s_testa: float) -> void:
	attiva = true
	radunata = false
	caccia = false
	testa = s_testa
	for d in membri:
		var m: CharacterBody3D = d.m
		if not is_instance_valid(m) or not m.e_viva():
			continue
		m.show()
		m.process_mode = Node.PROCESS_MODE_INHERIT
		m.guida(true)
		m.a_terra_subito()
		d.dentro = true
		d.s = maxf(s_testa - d.scarto, 0.0)
		# Già sulla sua corsia: chi è nel corridoio dritto corre già sul muro o sul soffitto.
		_posa(d, 1.0, passo_incontro, true)
		m.suona_clip(&"Gallop", .1)


## Toglie dall'orda fino a `n` creature vive già uscite (per le scene guidate), dalla più vicina al bordo.
func stacca(n: int) -> Array:
	var vive := membri.filter(func(d: Dictionary) -> bool: return d.dentro and is_instance_valid(d.m) and d.m.e_viva())
	vive.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.s > b.s)
	var prese: Array = []
	for d in vive.slice(0, n):
		d.dentro = false
		prese.append(d.m)
	return prese


## Di nuovo tutte nascoste nel pozzo (checkpoint). Le morte rinascono.
func reset() -> void:
	attiva = false
	caccia = false
	radunata = false
	ingombro_sud = -INF
	testa = 0.0
	_presa = 0.0
	_girato = 0.0
	vicino = INF
	var restano: Array = []
	for d in membri:
		var m: CharacterBody3D = d.m
		if not String(m.name).begins_with("Orda"):
			# Creature degli eventi: le rimette a posto evasione.gd.
			continue
		if not m.e_viva():
			var nuovo: CharacterBody3D = MOSTRO.new()
			for prop in ["variante", "vita_massima", "danno", "strato_modello"]:
				nuovo.set(prop, m.get(prop))
			nuovo.name = m.name
			nuovo.set_meta("orda", true)
			var genitore := m.get_parent()
			m.free()
			genitore.add_child(nuovo)
			nuovo.collega(liv, liv.giocatore)
			d.m = nuovo
		_parcheggia(d)
		restano.append(d)
	membri = restano


func _parcheggia(d: Dictionary) -> void:
	var m: CharacterBody3D = d.m
	d.erase("ferma")
	d.s = -1.0
	d.dentro = false
	m.guida(true)
	m.velocity = Vector3.ZERO
	m.hide()
	m.process_mode = Node.PROCESS_MODE_DISABLED
	m.a_terra_subito()
	m.global_position = punto(0.0) + Vector3(1.0, -6.0, 2.6)


# --- Percorso --------------------------------------------------------------------------------

func _piano(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


## Punto del percorso a `s` metri dall'inizio (quota del pavimento).
func punto(s: float) -> Vector3:
	s = clampf(s, 0.0, lunghezza())
	for i in range(1, percorso.size()):
		if s <= _cumul[i] or i == percorso.size() - 1:
			var tratto := maxf(_cumul[i] - _cumul[i - 1], .001)
			return percorso[i - 1].lerp(percorso[i], clampf((s - _cumul[i - 1]) / tratto, 0.0, 1.0))
	return percorso[percorso.size() - 1]


func direzione(s: float) -> Vector3:
	var a := punto(s - .4)
	var b := punto(s + .4)
	var d := b - a
	d.y = 0.0
	return d.normalized() if d.length() > .01 else Vector3(-1, 0, 0)


## Progresso lungo il percorso del punto più vicino a `p`.
func proietta(p: Vector3) -> float:
	var q := _piano(p)
	var migliore := INF
	var risultato := 0.0
	for i in range(1, percorso.size()):
		var a := _piano(percorso[i - 1])
		var b := _piano(percorso[i])
		var ab := b - a
		var t := clampf((q - a).dot(ab) / maxf(ab.length_squared(), .0001), 0.0, 1.0)
		var d := q.distance_to(a + ab * t)
		if d < migliore:
			migliore = d
			risultato = _cumul[i - 1] + ab.length() * t
	return risultato


# --- Moto ------------------------------------------------------------------------------------

func _physics_process(dt: float) -> void:
	_sfiorata = maxf(_sfiorata - dt, 0.0)
	if radunata and attiva:
		_raduna(dt)
		return
	if not attiva or liv == null or (not liv.attivo and not in_scena):
		return
	var g: CharacterBody3D = liv.giocatore
	s_giocatore = proietta(g.global_position)
	# Il giocatore si è voltato e scappa lungo il percorso: da qui è caccia.
	if not caccia:
		_girato = _girato + dt if s_giocatore > _s_prec + .002 else maxf(_girato - dt * .5, 0.0)
		if _girato > .3:
			caccia = true
	_s_prec = s_giocatore
	_urla(dt)
	var v := passo_incontro
	if caccia:
		v = clampf(SCATTO + (s_giocatore - testa - distacco) * 1.4, 4.4, 9.5)
	testa = minf(testa + v * dt, lunghezza())
	vicino = INF
	var piu_vicina: CharacterBody3D = null
	for d in membri:
		var m: CharacterBody3D = d.m
		if not d.dentro or not is_instance_valid(m) or not m.e_viva():
			continue
		var meta: float = testa - d.scarto
		var vi := clampf(v + clampf(meta - d.s, -3.0, 3.0) * 1.3, 1.5, 11.0)
		d.s = minf(d.s + vi * dt, lunghezza())
		_posa(d, dt, vi)
		var distacco_m: float = s_giocatore - d.s
		if distacco_m < vicino:
			vicino = distacco_m
			piu_vicina = m
	if piu_vicina == null:
		return
	if vicino < 1.0:
		_presa += dt
	else:
		_presa = maxf(_presa - dt * 2.0, 0.0)
	if _presa > .3:
		_prendi(piu_vicina)
	elif vicino < 1.9 and _sfiorata <= 0.0:
		# Ti manca di un soffio: graffiata alle spalle.
		_sfiorata = 1.3
		piu_vicina.suona_clip(&"Swipe_Standing" if randf() < .5 else &"Lunge", .1, 1.3)
		liv.suoni.suona("mostro_attacco", piu_vicina.global_position + Vector3(0, 1.0, 0), 2.0)
		g.scuoti(.35)
		piu_vicina.create_tween().tween_callback(func() -> void:
			if piu_vicina.e_viva() and attiva:
				piu_vicina.suona_clip(&"Gallop", .15)).set_delay(.35)


func _raduna(dt: float) -> void:
	for d in membri:
		var m: CharacterBody3D = d.m
		if not d.dentro or not is_instance_valid(m) or not m.e_viva():
			continue
		var meta: float = lunghezza() - .3 - d.scarto * .55
		var vi := clampf((meta - d.s) * 2.5, 0.0, 7.0)
		d.s = minf(d.s + vi * dt, meta)
		_posa(d, dt, maxf(vi, .01))
		if vi < .2 and not d.has("ferma"):
			d.ferma = true
			m.suona_clip(&"Roar_Quadruped" if randf() < .5 else &"Idle_Quadruped", .3)
			if randf() < .5:
				liv.suoni.suona("mostro_urlo", m.global_position + Vector3(0, 1.0, 0), randf_range(-2.0, 3.0))


func _posa(d: Dictionary, dt: float, v: float, subito := false) -> void:
	var m: CharacterBody3D = d.m
	var p := punto(d.s)
	var dir := direzione(d.s)
	var destra := dir.cross(Vector3.UP).normalized()
	var corsia: int = d.corsia
	var in_corridoio := p.x > fine_corridoio
	if corsia in [PARETE_S, PARETE_N] and not in_corridoio:
		corsia = PAVIMENTO
	# A terra nel tratto iniziale e negli ultimi metri; sale e scende ciascuna in un punto suo.
	if float(d.s) < solo_pavimento_fino + float(d.get("sale", 0.0)) or float(d.s) > lunghezza() - float(d.get("scende", 2.4)):
		corsia = PAVIMENTO
	if corsia == PARETE_S and p.x < ingombro_sud:
		corsia = SOFFITTO
	var base: Vector3 = p + (destra * float(d.lato) if corsia == PAVIMENTO else Vector3.ZERO)
	m.global_position = base
	m.rotation.y = atan2(dir.x, dir.z)
	if not subito and in_corridoio:
		# Al soffitto si sale dal muro e dal soffitto si scende dal muro: prima il muro del suo lato.
		if corsia == SOFFITTO and m.superficie == m.PAVIMENTO:
			corsia = d.get("via", PARETE_S)
		elif corsia == PAVIMENTO and m.superficie == m.SOFFITTO:
			corsia = d.get("via", PARETE_S)
	var voluta := Transform3D.IDENTITY
	var tipo: int = m.PAVIMENTO
	match corsia:
		SOFFITTO:
			voluta = Transform3D(Basis(Vector3(0, 0, 1), PI), Vector3(0, soffitto, 0))
			tipo = m.SOFFITTO
		PARETE_S, PARETE_N:
			var n := Vector3(0, 0, 1) if corsia == PARETE_S else Vector3(0, 0, -1)
			var su := n
			var x := su.cross(dir).normalized()
			var mondo := Transform3D(Basis(x, su, dir), Vector3(p.x, p.y + 1.25, -n.z * muro_z))
			voluta = m.global_transform.affine_inverse() * mondo
			tipo = m.PARETE
	if subito:
		m.posa_subito(voluta, tipo)
	else:
		# Passaggi veri tra le superfici (di corsa attorno allo spigolo): mostro.gd.
		m.porta_supporto(voluta, tipo, dt)
	m.anim.speed_scale = clampf(v / PASSO_GALOPPO, .7, 2.2)


## La massa che corre urla: una creatura a caso ogni secondo o due, più spesso quando è vicina.
func _urla(dt: float) -> void:
	_urlo -= dt
	if _urlo > 0.0:
		return
	_urlo = randf_range(.7, 1.8) if vicino < 8.0 else randf_range(1.2, 2.6)
	var vive := membri.filter(func(d): return d.dentro and is_instance_valid(d.m) and d.m.e_viva())
	if vive.is_empty():
		return
	var m: CharacterBody3D = vive.pick_random().m
	liv.suoni.suona("mostro_urlo" if randf() < .65 else "mostro_ringhio", m.global_position + Vector3(0, 1.0, 0),
			randf_range(-1.0, 4.0))


func _prendi(m: CharacterBody3D) -> void:
	attiva = false
	var g: CharacterBody3D = liv.giocatore
	m.suona_clip(&"Lunge", .05, 1.3)
	liv.suoni.suona("mostro_urlo", m.global_position + Vector3(0, 1.0, 0), 4.0)
	var verso := m.global_position - g.global_position
	verso.y = 0.0
	var arrivo: Vector3 = g.global_position + (verso.normalized() if verso.length() > .01 else Vector3(1, 0, 0)) * MOSTRO.DISTANZA_MINIMA
	arrivo.y = m.global_position.y
	var tw := m.create_tween()
	tw.tween_property(m, "global_position", arrivo, .22)
	liv.vita.uccidi(m.global_position + Vector3(0, 1.2, 0))
	preso.emit(m)

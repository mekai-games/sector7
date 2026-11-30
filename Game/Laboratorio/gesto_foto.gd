extends Node3D
## La scena della foto, giocata nel livello con le mani di gioco (non una ripresa preregistrata).
##
## Lucius si avvicina al mobiletto; la destra posa sul piano quello che ha in mano (la Makarov o il fucile:
## è una copia della vista in prima persona, messa nel mondo dove si vedeva sullo schermo); la sinistra (il
## guanto della ricarica, forma GripInBetween) prende la polaroid per il bordo bianco, la porta agli occhi,
## la gira, la abbassa quando la cella si agita, la posa. Sotto c'era la chiave d'operatore: la prende.
## L'arma resta sul mobiletto: da qui Lucius non la riprende più.
##
## Riferimenti: la polaroid (Catalogo/Foto) giace nel piano XZ, fronte +Y, l'alto dell'immagine verso -Z.
## Il guanto sinistro, nel riferimento della sua spalla: dita +X, palmo +Y, pollice -Z.

const BRACCIA := preload("res://Game/Modelli/Makarov_FPS/Makarov_FPS_Ricarica.glb")
const FOTO := preload("res://Catalogo/Foto/polaroid_famiglia.glb")
const FUCILE := preload("res://Game/Modelli/Fucile_Pompa/Fucile_Pompa_M07.glb")
const TESTI := preload("res://Game/Laboratorio/testi_lab.gd")

## Dove pollice e indice si chiudono, nel riferimento della spalla, con GripInBetween a 1.
const PIZZICO := Vector3(.031, -.035, -.008)
## Dove si stringe la foto (coordinate della foto): al centro del bordo bianco in basso.
const PRESA_FOTO := Vector3(0, 0, .0415)
## Dove si stringe la chiave: in fondo alla targhetta.
const PRESA_CHIAVE := Vector3(0, 0, .052)
const EPOCA_DOPO := 1

var L: Node3D
var regia: Node
## Centro del piano del mobiletto, verso del mobiletto (orizzontale, dal giocatore), la destra.
var piano := Vector3.ZERO
var avanti := Vector3.FORWARD
var destra := Vector3.RIGHT
var foto: Node3D
var chiave: Node3D
## Ciò che resta posato sul mobiletto (&"pistola", &"fucile" o &"").
var posata := &""
## Dove guardare quando la cella si agita.
var cella := Vector3.ZERO
var _posata_nodo: Node3D
var _spalla: Node3D
var _guanto: MeshInstance3D
var _forma_presa := -1
## Le braccia che legano le mani alle spalle fuori dallo schermo:
## [pezzi, manica del modello, polsino, altro estremo, spalla, lato].
var _maniche: Array = []
## Le spalle, nel riferimento degli occhi (destra, su, indietro).
const SPALLA_DESTRA := Vector3(.19, -.24, .1)
const SPALLA_SINISTRA := Vector3(-.19, -.24, .1)
## Lunghezza del braccio (spalla-gomito).
const OMERO := .31


## `centro_piano`: il centro del piano del mobiletto; `verso`: da dove si sta a dove sta il mobiletto.
func prepara(livello: Node3D, regia_: Node, centro_piano: Vector3, verso: Vector3) -> void:
	L = livello
	regia = regia_
	name = "GestoFoto"
	piano = centro_piano
	avanti = Vector3(verso.x, 0, verso.z).normalized()
	destra = avanti.cross(Vector3.UP).normalized()
	chiave = _chiave()
	add_child(chiave)
	chiave.global_transform = _chiave_sul_piano()
	_piatta_chiave = -chiave.global_basis.z
	foto = FOTO.instantiate()
	foto.name = "Foto"
	add_child(foto)
	foto.global_transform = _foto_sul_piano()
	for n in [chiave, foto]:
		L._strato(n, EPOCA_DOPO)


# --- Pose -------------------------------------------------------------------------------------------

## Un oggetto piatto sul piano: +Y in su, -Z verso `fronte`.
func _piatto(fronte: Vector3) -> Basis:
	var z := -fronte.normalized()
	return Basis(Vector3.UP.cross(z).normalized(), Vector3.UP, z)


func _sul_piano(lato: float, fondo: float, alto: float) -> Vector3:
	return piano + destra * lato + avanti * fondo + Vector3.UP * alto


func _foto_sul_piano() -> Transform3D:
	return Transform3D(_piatto(avanti.rotated(Vector3.UP, deg_to_rad(-10))), _sul_piano(-.07, .02, .0045))


func _chiave_sul_piano() -> Transform3D:
	return Transform3D(_piatto(avanti.rotated(Vector3.UP, deg_to_rad(28))), _sul_piano(-.075, .03, .0016))


func _foto_posata() -> Transform3D:
	return Transform3D(_piatto(avanti.rotated(Vector3.UP, deg_to_rad(6))), _sul_piano(.0, -.06, .0012))


## La spalla (la mano) rispetto a un oggetto tenuto, con il pizzico su `punto` (coordinate dell'oggetto):
## l'oggetto sta nel piano tra pollice e dita, il fronte (+Y) dalla parte del pollice, il suo -Z oltre le dita.
func _relazione(punto: Vector3) -> Transform3D:
	var fronte := Vector3(0, .29, -.96).normalized()
	var su := Vector3(1, 0, 0)
	var b := Basis(su.cross(fronte).normalized(), fronte, -su)
	b = Basis(b.x.normalized(), b.y, b.z)
	# L'oggetto nel riferimento della mano; la mano rispetto all'oggetto è l'inversa.
	var oggetto := Transform3D(b, PIZZICO - b * punto)
	return oggetto.affine_inverse()


func _mano_per(oggetto: Transform3D, punto: Vector3) -> Transform3D:
	return oggetto * _relazione(punto)


## Il riferimento degli occhi senza il tremito della camera a mano (quello che regia insegue).
func _quadro() -> Transform3D:
	var d: Vector3 = regia._mira_att - regia._occhio_att
	if d.length() < .01:
		d = -regia.cam.global_basis.z
	return Transform3D(Basis.looking_at(d.normalized(), Vector3.UP), regia._occhio_att)


## Davanti agli occhi, in piedi, il fronte verso chi guarda: `p` (avanti, destra, su) dal punto `occhi`.
func _davanti(occhi: Vector3, p: Vector3, inclina := 12.0) -> Transform3D:
	var c := occhi + avanti * p.x + destra * p.y + Vector3.UP * p.z
	var verso_occhi := (occhi - c).normalized()
	var b := Basis.looking_at(-verso_occhi, Vector3.UP)
	# Foto: +Y verso gli occhi, -Z in alto. looking_at dà -Z verso il punto guardato, +Y su.
	b = Basis(b.x, b.z, -b.y)
	return Transform3D(Basis(b.x, deg_to_rad(-inclina)) * b, c)


## Un oggetto piatto sul piano, sollevato dal lato della presa di `alzata` metri ruotando attorno al
## lato opposto (`perno`, coordinate dell'oggetto, l'asse è il suo X): così pollice e dita ci stanno
## sotto e sopra senza entrare nel piano.
func _inclinata(t: Transform3D, presa_: Vector3, perno: Vector3, alzata: float) -> Transform3D:
	var angolo := asin(clampf(alzata / absf(presa_.z - perno.z), 0.0, 1.0)) * signf(presa_.z - perno.z)
	return t * Transform3D(Basis(), perno) * Transform3D(Basis(Vector3.RIGHT, -angolo), Vector3.ZERO) * Transform3D(Basis(), -perno)


## Porta `nodo` da com'è a `verso` (Transform3D) in `durata` secondi.
func porta(nodo: Node3D, verso: Transform3D, durata: float) -> Signal:
	var da := nodo.global_transform
	var t: Tween = regia.tw()
	t.tween_method(func(s: float) -> void:
		if is_instance_valid(nodo):
			nodo.global_transform = _mix(da, verso, s), 0.0, 1.0, durata).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return t.finished


func _mix(a: Transform3D, b: Transform3D, s: float) -> Transform3D:
	var q := a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), s)
	return Transform3D(Basis(q).scaled(b.basis.get_scale()), a.origin.lerp(b.origin, s))


## Porta `nodo` verso `verso` (Transform3D o Callable che la dà, valutata a ogni passo) in `durata`
## secondi, con un arco verso l'alto di `arco` metri a metà strada.
func vai(nodo: Node3D, verso: Variant, durata: float, arco := 0.0, curva := Tween.TRANS_SINE) -> Signal:
	var da := nodo.global_transform
	var t: Tween = regia.tw()
	t.tween_method(func(s: float) -> void:
		if not is_instance_valid(nodo):
			return
		var a: Transform3D = verso.call() if verso is Callable else verso
		var m := _mix(da, a, s)
		m.origin += Vector3.UP * sin(PI * s) * arco
		nodo.global_transform = m, 0.0, 1.0, durata).set_trans(curva).set_ease(Tween.EASE_IN_OUT)
	return t.finished


## Gira `nodo` di `angolo` gradi attorno all'asse `asse` passante per `perno`, spostandolo intanto di
## `sposta` (metri, nel mondo).
func gira(nodo: Node3D, asse: Vector3, perno: Vector3, angolo: float, durata: float, sposta := Vector3.ZERO) -> Signal:
	var da := nodo.global_transform
	var t: Tween = regia.tw()
	t.tween_method(func(s: float) -> void:
		var r := Transform3D(Basis(asse.normalized(), deg_to_rad(angolo * s)), Vector3.ZERO)
		var m := Transform3D(Basis(), perno + sposta * s) * r * Transform3D(Basis(), -perno) * da
		nodo.global_transform = m, 0.0, 1.0, durata).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return t.finished


func presa(valore: float, durata: float) -> void:
	if _guanto == null:
		return
	var da := _guanto.get_blend_shape_value(_forma_presa)
	regia.tw().tween_method(func(v: float) -> void: _guanto.set_blend_shape_value(_forma_presa, v), da, valore, durata)


# --- La scena -----------------------------------------------------------------------------------------

func esegui(famiglia: Node) -> void:
	var g: CharacterBody3D = L.giocatore
	var arma: Node = g.arma
	var vista_cam: Camera3D = arma.camera_vista
	# Prima di nascondere la vista: cosa si ha in mano e dove si vede.
	var copia := _copia_vista(arma)
	regia.inizia()
	regia.rapidita = 2.4
	# Niente camera a mano: le mani stanno ferme nel mondo, e uno sguardo che ondeggia le fa tremare.
	regia.mano_libera = 0.0
	if copia:
		_metti_come_in_vista(copia, arma, vista_cam)
	# Dove si sta: mezzo metro dal mobiletto, gli occhi all'altezza di quelli del giocatore.
	var occhi_y: float = g.occhio.global_position.y
	var occhi := Vector3(piano.x, occhi_y, piano.z) - avanti * .5 - destra * .03
	regia.occhio = occhi
	# Chinato sul mobiletto: avanti e in basso, per arrivare al piano con le mani.
	var chino := occhi + avanti * .2 + Vector3.DOWN * .24
	regia.mira = _sul_piano(.02, .05, 0)
	regia.suono("Passi/cemento_4.wav", -12.0)
	regia.ciclo("sospeso", -26.0)
	var t: Tween = regia.tw()
	t.tween_interval(.55)
	t.tween_callback(regia.suono.bind("Passi/cemento_2.wav", -12.0))

	# --- 1. Posa quello che ha in mano --------------------------------------------------------------
	if copia:
		var parte: Node3D = copia.get_meta("arma")
		var da_vista: Transform3D = copia.get_meta("da_vista")
		# Mentre si avvicina, l'arma resta dov'era sullo schermo e appena si abbassa.
		await vai(copia, func() -> Transform3D: return _quadro() * da_vista.translated(Vector3(0, -.035, .02)), 1.0)
		var sopra := _radice_per(copia, parte, _arma_sul_piano(parte, .06))
		var giu := _radice_per(copia, parte, _arma_sul_piano(parte, 0.0))
		# Si china sul mobiletto per posarla (il braccio non si allunga oltre il vero).
		regia.occhio = chino
		await vai(copia, sopra, .9, .05)
		await vai(copia, giu, .35)
		regia.suono("pistola_posata", -6.0)
		# Lascia l'arma: resta sul piano; la mano si apre (si solleva) ed esce in basso a destra.
		_lascia_arma(copia, parte)
		await vai(copia, copia.global_transform.translated(Vector3.UP * .035 - avanti * .02), .35)
		regia.occhio = occhi
		await vai(copia, func() -> Transform3D: return _quadro() * Transform3D(Basis(), Vector3(.32, -.5, -.18)), .6)
		copia.queue_free()
	else:
		await regia.aspetta(1.2)
	regia.suono("Ambienti/respiro_1.wav", -14.0)
	regia.mira = foto.global_position
	await regia.aspetta(.35)

	# --- 2. La foto ---------------------------------------------------------------------------------
	_crea_sinistra(arma)
	_spalla.global_transform = _quadro() * Transform3D(Basis(Vector3.UP, deg_to_rad(-30)) * Basis(Vector3.RIGHT, deg_to_rad(70)), Vector3(-.28, -.42, -.15))
	presa(0.0, .01)
	# La mano arriva sul bordo bianco; il pollice lo solleva appena (la foto ruota sul lato lontano) e le
	# dita ci passano sotto: niente dita dentro il piano.
	var bordo_alzato := _inclinata(foto.global_transform, PRESA_FOTO, Vector3(0, 0, -.0535), .028)
	var sopra_foto := _mano_per(bordo_alzato, PRESA_FOTO).translated(Vector3.UP * .05 - avanti * .03)
	regia.occhio = chino
	await vai(_spalla, sopra_foto, .95)
	porta(foto, bordo_alzato, .28)
	await vai(_spalla, func() -> Transform3D: return _mano_per(foto.global_transform, PRESA_FOTO), .3)
	presa(1.0, .18)
	regia.suono("foto_presa", -8.0)
	await regia.aspetta(.2)
	foto.reparent(_spalla, true)
	foto.transform = _relazione(PRESA_FOTO).affine_inverse()
	await vai(_spalla, _spalla.global_transform.translated(Vector3.UP * .1), .5)
	regia.occhio = occhi
	regia.musica("Musica/titolo.ogg", -15.0, 4.0)
	# Davanti agli occhi: la foto è ferma nel mondo, lo sguardo ci va sopra.
	var vista := _davanti(occhi, Vector3(.30, -.015, -.07))
	regia.mira = vista.origin
	regia.fuoco(.32, 1.2)
	await vai(_spalla, _mano_per(vista, PRESA_FOTO), 1.4, .03)
	regia.di(TESTI.FOTO_FRONTE)
	# Si avvicina appena, come chi guarda meglio.
	var piu_vicina := _davanti(occhi, Vector3(.27, -.015, -.065))
	await vai(_spalla, _mano_per(piu_vicina, PRESA_FOTO), 3.0)
	# Il retro: la sinistra ruota il polso in supinazione (il palmo verso il viso) attorno all'avambraccio,
	# e intanto porta la foto un po' più vicina e verso il centro; il retro resta appena di sbieco, come
	# lo si guarda davvero, e lo sguardo lo segue.
	regia.suono("foto_giro", -8.0)
	var avambraccio := _spalla.global_basis.x.normalized()
	var sposta := -destra * .035 - avanti * .03 + Vector3.UP * .01
	await gira(_spalla, avambraccio, _spalla.global_transform * PIZZICO, -160.0, 1.2, sposta)
	regia.mira = foto.global_position
	regia.di(TESTI.FOTO_RETRO)
	await regia.aspetta(4.2)
	regia.suono("foto_giro", -10.0)
	await gira(_spalla, avambraccio, _spalla.global_transform * PIZZICO, 160.0, 1.2, -sposta)
	regia.mira = vista.origin
	await regia.aspetta(.9)

	# --- 3. La cella --------------------------------------------------------------------------------
	# Un'occhiata, non uno scatto: la foto scende appena, la testa si gira piano verso le sbarre (senza
	# arrivarci del tutto) e piano torna.
	var petto := _davanti(occhi, Vector3(.27, .0, -.2), 28.0)
	regia.fuoco(-1.0)
	vai(_spalla, _mano_per(petto, PRESA_FOTO), 1.4)
	await regia.aspetta(.5)
	regia.rapidita = 1.1
	regia.mira = vista.origin.lerp(cella, .5)
	if famiglia:
		famiglia.agita(5.0)
	await regia.aspetta(.9)
	regia.suono("sbarre_scosse", -2.0)
	regia.suono("Mostri/mostro_urlo_2.wav", -4.0)
	await regia.aspetta(1.0)
	regia.suono("Mostri/mostro_ringhio_3.wav", -6.0)
	await regia.aspetta(1.2)
	# Di nuovo la foto.
	regia.rapidita = 1.8
	regia.mira = vista.origin
	regia.fuoco(.32, 1.4)
	await vai(_spalla, _mano_per(vista, PRESA_FOTO), 1.6, .01)
	regia.rapidita = 2.4
	regia.di(TESTI.FOTO_DOPO)
	await regia.aspetta(2.6)

	# --- 4. La posa, la chiave ---------------------------------------------------------------------
	regia.fuoco(-1.0)
	var posata_foto := _foto_posata()
	regia.mira = _sul_piano(-.02, 0, 0)
	regia.occhio = chino
	# La posa: il lato lontano tocca il piano, la mano apre, la foto si adagia.
	var posa_alzata := _inclinata(posata_foto, PRESA_FOTO, Vector3(0, 0, -.0535), .028)
	await vai(_spalla, _mano_per(posa_alzata, PRESA_FOTO).translated(Vector3.UP * .05), 1.2, .02)
	await vai(_spalla, _mano_per(posa_alzata, PRESA_FOTO), .3)
	regia.suono("foto_giro", -14.0)
	presa(0.0, .2)
	await regia.aspetta(.12)
	foto.reparent(self, true)
	porta(foto, posata_foto, .18)
	await vai(_spalla, _spalla.global_transform.translated(Vector3.UP * .06 - avanti * .03), .4)
	regia.mira = chiave.global_position
	await regia.aspetta(.5)
	# La chiave si prende per la targhetta: le dita la sollevano un poco (ruota sull'anello) e la stringono;
	# il corpo della chiave resta sul piano, poi, alzando la mano, pende dall'anello.
	var targa_alzata := _inclinata(chiave.global_transform, PRESA_CHIAVE, Vector3.ZERO, .022)
	await vai(_spalla, _mano_per(targa_alzata, PRESA_CHIAVE).translated(Vector3.UP * .045), .7, .02)
	_chiave_appesa = true
	porta(chiave, targa_alzata, .22)
	await vai(_spalla, func() -> Transform3D: return _mano_per(chiave.global_transform, PRESA_CHIAVE), .25)
	presa(1.0, .15)
	L.suoni.suona("raccogli")
	await regia.aspetta(.15)
	chiave.reparent(_spalla, true)
	chiave.transform = _relazione(PRESA_CHIAVE).affine_inverse()
	await vai(_spalla, _spalla.global_transform.translated(Vector3.UP * .09), .7)
	regia.occhio = occhi
	var vista_chiave := _davanti(occhi, Vector3(.30, .0, -.1), 20.0)
	regia.mira = vista_chiave.origin
	await vai(_spalla, _mano_per(vista_chiave, PRESA_CHIAVE), 1.0, .03)
	regia.suono("pistola_posata", -18.0)
	await regia.aspetta(1.4)
	regia.musica_via(6.0)
	# In tasca: la mano scende ed esce di sotto.
	regia.mira = _sul_piano(0, .6, .5)
	await vai(_spalla, func() -> Transform3D: return _quadro() * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(60)), Vector3(-.22, -.55, -.1)), .8)
	_spalla.queue_free()
	_spalla = null
	_guanto = null
	chiave.visible = false
	# Di nuovo il giocatore, dov'era Lucius e come guardava.
	g.global_position = Vector3(occhi.x, g.global_position.y, occhi.z)
	regia.sfuma_cicli(3.0)
	await regia.aspetta(.6)
	regia.rilascia()


## Stato finale per i checkpoint: la foto posata, la chiave presa, l'arma (`cosa`) sul mobiletto.
func finita(cosa: StringName) -> void:
	if foto.get_parent() != self:
		foto.reparent(self, false)
	foto.global_transform = _foto_posata()
	chiave.visible = false
	if _posata_nodo == null and cosa != &"":
		_posa_modello(cosa)


# --- L'arma -------------------------------------------------------------------------------------------

## Una copia della vista in prima persona (mani e arma attiva), ferma nella posa in cui è ora.
func _copia_vista(arma: Node) -> Node3D:
	var src: Node3D
	var parte_src: Node3D
	if arma.attiva == &"fucile" and arma.fucile_presente():
		src = arma.fucile.supporto
		parte_src = arma.fucile.corpo_fucile
		posata = &"fucile"
	elif arma.pistola_presente:
		src = arma.supporto
		parte_src = src.find_child("Pistola", true, false) as Node3D
		posata = &"pistola"
	else:
		posata = &""
		return null
	if src == null or parte_src == null or not src.visible:
		posata = &""
		return null
	var copia := src.duplicate() as Node3D
	for ap in copia.find_children("*", "AnimationPlayer", true, false):
		ap.free()
	var percorso := src.get_path_to(parte_src)
	copia.set_meta("arma", copia.get_node(percorso))
	copia.set_meta("src", src)
	copia.set_meta("parte_src", parte_src)
	return copia


## Mette la copia nel mondo dove si vedeva sullo schermo. La vista ha un campo più stretto della camera
## di gioco: la stessa posizione sullo schermo e la stessa grandezza si hanno avvicinando la copia lungo lo
## sguardo (la profondità per tan(fov_vista/2)/tan(fov_gioco/2)); l'arma fa da riferimento.
func _metti_come_in_vista(copia: Node3D, arma: Node, vista_cam: Camera3D) -> void:
	var src: Node3D = copia.get_meta("src")
	var parte_src: Node3D = copia.get_meta("parte_src")
	var cv := vista_cam.global_transform
	var rel := cv.affine_inverse() * src.global_transform
	var centro := cv.affine_inverse() * (_scatola_mondo(parte_src).get_center())
	var k := tan(deg_to_rad(vista_cam.fov * .5)) / tan(deg_to_rad(regia.cam.fov * .5))
	rel.origin += Vector3(0, 0, centro.z * (k - 1.0))
	add_child(copia)
	copia.set_meta("da_vista", rel)
	copia.global_transform = _quadro() * rel
	if arma.has_method("_maniche_come_la_giacca"):
		arma._maniche_come_la_giacca(copia)
	for mi: MeshInstance3D in copia.find_children("*", "MeshInstance3D", true, false):
		mi.layers = 1
	var fiamma := copia.find_child("MuzzleFlash", true, false) as Node3D
	if fiamma:
		fiamma.visible = false
	_senza_ombra(copia)
	_attacca_manica(copia.find_child("TailoredJacketSleeve", true, false) as MeshInstance3D,
			copia.find_child("AuthoredGlove", true, false) as Node3D, SPALLA_DESTRA)


## Scatola (nel mondo) delle mesh sotto `n`.
func _scatola_mondo(n: Node3D) -> AABB:
	var s := AABB()
	var primo := true
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree():
			continue
		var b := mi.global_transform * mi.get_aabb()
		s = b if primo else s.merge(b)
		primo = false
	return s


## Scatola delle mesh sotto `n` nel riferimento ortonormale di `n` (metri veri).
func _scatola_locale(n: Node3D) -> AABB:
	var f := Transform3D(n.global_basis.orthonormalized(), n.global_position).affine_inverse()
	var s := AABB()
	var primo := true
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() or mi.name.begins_with("Reload") or mi.name == "MuzzleFlash":
			continue
		var a := mi.get_aabb()
		for i in 8:
			var p := f * (mi.global_transform * a.get_endpoint(i))
			if primo:
				s = AABB(p, Vector3.ZERO)
				primo = false
			else:
				s = s.expand(p)
	return s


## Il riferimento ortonormale dell'arma (canna -Z, su +Y, destra +X) quando giace sul piano, sul fianco
## destro, la canna verso sinistra e un po' avanti, l'impugnatura verso chi guarda; `alto` sopra il piano.
func _arma_sul_piano(parte: Node3D, alto: float) -> Transform3D:
	var s := _scatola_locale(parte)
	var canna := (-destra).rotated(Vector3.UP, deg_to_rad(-18))
	var z := -canna
	var x := Vector3.DOWN
	var b := Basis(x, z.cross(x), z)
	var lungo := s.size.z
	# Nell'angolo vicino a destra del piano (il braccio si allunga meno); il fucile, lungo, in mezzo.
	var lato := .1 if lungo < .4 else .0
	var p := _sul_piano(lato, -.2 if lungo < .4 else -.06, .002 + alto)
	var c := s.get_center()
	return Transform3D(b, p - b * Vector3(s.end.x, c.y, c.z))


## La radice della copia tale che l'arma (con il suo riferimento ortonormale) stia in `meta`.
func _radice_per(copia: Node3D, parte: Node3D, meta: Transform3D) -> Transform3D:
	var f := Transform3D(parte.global_basis.orthonormalized(), parte.global_position)
	return meta * f.affine_inverse() * copia.global_transform


func _lascia_arma(copia: Node3D, parte: Node3D) -> void:
	# La sinistra del fucile è attaccata alla pompa: resta con le mani.
	var presa_fucile := parte.find_child("Presa", true, false) as Node3D
	if presa_fucile:
		presa_fucile.reparent(copia, true)
	parte.reparent(self, true)
	parte.name = "PistolaPosata" if posata == &"pistola" else "FucilePosato"
	_posata_nodo = parte
	L._strato(parte, EPOCA_DOPO)


## L'arma posata, per i checkpoint (senza la scena).
func _posa_modello(cosa: StringName) -> void:
	var n: Node3D
	if cosa == &"fucile":
		n = FUCILE.instantiate()
	else:
		var b := BRACCIA.instantiate()
		var p := b.find_child("Pistola", true, false) as Node3D
		p.get_parent().remove_child(p)
		b.free()
		n = p
		var spalla := n.find_child("ReloadContact", true, false)
		if spalla:
			spalla.free()
	n.name = "PistolaPosata" if cosa == &"pistola" else "FucilePosato"
	add_child(n)
	n.global_transform = Transform3D(Basis(), piano)
	var m := _arma_sul_piano(n, 0.0)
	n.global_transform = Transform3D(m.basis.scaled(n.global_basis.get_scale()), m.origin)
	_posata_nodo = n
	L._strato(n, EPOCA_DOPO)


## Le mani di gioco non hanno un corpo: la loro ombra da sola, sui muri, si vedrebbe staccata.
func _senza_ombra(n: Node) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- Le braccia ------------------------------------------------------------------------------------

## I modelli di gioco hanno solo mano e mezza manica (in prima persona il resto è fuori schermo). Qui la
## manica del modello si nasconde e il braccio intero, dal polsino del guanto alla spalla che segue gli
## occhi, si disegna con la stessa stoffa: avambraccio e braccio come due segmenti (lunghezze vere), il
## gomito piegato in basso e verso l'esterno, polso e gomito arrotondati. Niente tagli né pieghe a metà.
const AVAMBRACCIO := .27
func _attacca_manica(manica: MeshInstance3D, guanto: Node3D, spalla: Vector3) -> void:
	if manica == null or guanto == null:
		return
	# Il polsino: l'apertura del guanto dalla parte del gomito (nel riferimento del guanto, che si muove con
	# la mano); il braccio parte un poco dentro, perché il guanto ne copra l'attacco.
	var gm := guanto as MeshInstance3D
	var ga := gm.get_aabb()
	var asse := ga.size.max_axis_index()
	var e1 := ga.get_center()
	var e2 := ga.get_center()
	e1[asse] = ga.position[asse]
	e2[asse] = ga.end[asse]
	var verso_gomito := gm.global_transform.affine_inverse() * (manica.global_transform * manica.get_aabb().get_center())
	var polso := e1 if e1.distance_to(verso_gomito) < e2.distance_to(verso_gomito) else e2
	polso = polso.lerp(ga.get_center(), .22)
	var lontano := Vector3.ZERO
	var mat := manica.get_active_material(0)
	manica.visible = false
	var lato := signf(spalla.x)
	var pezzi := [_tubo(mat, .046, .054), _tubo(mat, .056, .066), _palla(mat, .057)]
	_maniche.append([pezzi, gm, polso, lontano, spalla, lato])
	_aggiorna_maniche()


func _tubo(mat: Material, r0: float, r1: float) -> MeshInstance3D:
	var tubo := MeshInstance3D.new()
	tubo.name = "Braccio"
	var cil := CylinderMesh.new()
	cil.bottom_radius = r0
	cil.top_radius = r1
	cil.height = 1.0
	cil.radial_segments = 18
	cil.rings = 1
	tubo.mesh = cil
	tubo.material_override = mat
	tubo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tubo)
	return tubo


func _palla(mat: Material, r: float) -> MeshInstance3D:
	var palla := MeshInstance3D.new()
	var sfera := SphereMesh.new()
	sfera.radius = r
	sfera.height = r * 2.0
	sfera.radial_segments = 18
	sfera.rings = 9
	palla.mesh = sfera
	palla.material_override = mat
	palla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(palla)
	return palla


## Un tubo da `a` a `b` (il raggio di fondo in `a`).
func _tendi(tubo: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var l := d.length()
	tubo.visible = l > .005
	if l <= .005:
		return
	var y := d / l
	var x := y.cross(Vector3.FORWARD if absf(y.z) < .9 else Vector3.RIGHT).normalized()
	tubo.global_transform = Transform3D(Basis(x, y * l, x.cross(y)), a + d * .5)


func _process(dt: float) -> void:
	if not _maniche.is_empty():
		_aggiorna_maniche()
	_aggiorna_chiave(minf(dt, 1.0 / 30.0))


func _aggiorna_maniche() -> void:
	var quadro := _quadro()
	for i in range(_maniche.size() - 1, -1, -1):
		var m: Array = _maniche[i]
		var pezzi: Array = m[0]
		var resto: Variant = m[1]
		if not is_instance_valid(resto) or not (resto as Node).is_inside_tree():
			for p in pezzi:
				(p as Node).queue_free()
			_maniche.remove_at(i)
			continue
		var t := (resto as Node3D).global_transform
		var w: Vector3 = t * (m[2] as Vector3)
		var s: Vector3 = quadro * (m[4] as Vector3)
		# Il gomito: due segmenti (omero, avambraccio) tra spalla e polso; piegato verso il basso e verso
		# l'esterno del corpo. Teso, se il polso è più lontano della somma.
		var d := w - s
		var l := d.length()
		var dir := d / maxf(l, .001)
		var gomito: Vector3
		if l >= OMERO + AVAMBRACCIO - .002:
			gomito = s + dir * OMERO * l / (OMERO + AVAMBRACCIO)
		else:
			var a := (OMERO * OMERO - AVAMBRACCIO * AVAMBRACCIO + l * l) / (2.0 * l)
			var h := sqrt(maxf(OMERO * OMERO - a * a, 0.0))
			var polo := quadro.basis.x * float(m[5]) * .8 + Vector3.DOWN + quadro.basis.z * .35
			polo = (polo - dir * polo.dot(dir)).normalized()
			gomito = s + dir * a + polo * h
		_tendi(pezzi[0], w, gomito)
		_tendi(pezzi[1], gomito, s)
		(pezzi[2] as Node3D).global_position = gomito


# --- Il finale: la mano sul Pendolo -----------------------------------------------------------------

## Il centro del palmo del guanto aperto (forma Basis), nel riferimento della spalla: il palmo guarda -Y.
const PALMO := Vector3(-.035, -.1, .015)

## La sinistra aperta si alza dal basso e si posa con il palmo su `punto` (normale `n`, verso fuori dalla
## superficie), le dita in su. Si attende.
func tocca(punto: Vector3, n: Vector3, durata: float) -> void:
	_crea_sinistra(L.giocatore.arma)
	presa(0.0, .01)
	var su := (Vector3.UP - n * n.dot(Vector3.UP)).normalized()
	# Dita verso l'alto e appena in fuori, il palmo contro la superficie.
	var y := n
	var x := (su - n * .1).normalized()
	x = (x - y * x.dot(y)).normalized()
	var b := Basis(x, y, x.cross(y))
	var contatto := Transform3D(b, punto - b * PALMO + n * .004)
	var vicino := contatto.translated(n * .12 - su * .05)
	_spalla.global_transform = _quadro() * Transform3D(Basis(Vector3.UP, deg_to_rad(-20)) * Basis(Vector3.RIGHT, deg_to_rad(60)), Vector3(-.2, -.48, -.12))
	await vai(_spalla, vicino, durata * .55, .04)
	# L'ultimo tratto, lento: le dita si aprono, il palmo si appoggia.
	await vai(_spalla, contatto, durata * .45, 0.0, Tween.TRANS_QUAD)


# --- La sinistra e la chiave ---------------------------------------------------------------------------

func _crea_sinistra(arma: Node) -> void:
	var b := BRACCIA.instantiate()
	add_child(b)
	_spalla = b.find_child("ReloadShoulder", true, false) as Node3D
	_spalla.reparent(self, false)
	b.queue_free()
	_spalla.scale = Vector3.ONE
	_spalla.transform = Transform3D()
	_guanto = _spalla.find_child("ReloadGlove", true, false) as MeshInstance3D
	_forma_presa = _guanto.find_blend_shape_by_name("GripInBetween")
	if arma.has_method("_maniche_come_la_giacca"):
		arma._maniche_come_la_giacca(_spalla)
	_senza_ombra(_spalla)
	_attacca_manica(_spalla.find_child("ReloadSleeve", true, false) as MeshInstance3D, _guanto, SPALLA_SINISTRA)


## La chiave d'operatore (Game/Laboratorio/modelli/chiave_a07_after.glb): piatta nel piano XZ, origine
## al centro dell'anello, il gambo verso -Z, la targhetta verso +Z (la presa a +5,2 cm). Il modello è una
## mesh sola: qui si divide in due, la targhetta con l'anello (la radice, quella che si tiene) e il corpo
## della chiave, che gira attorno al punto in cui l'anello passa nel foro e pende.
const CHIAVE_A07 := preload("res://Game/Laboratorio/modelli/chiave_a07_after.glb")
const PERNO_CHIAVE := Vector3(0, 0, -.0085)
const LUNGA_CHIAVE := .06
var _corpo_chiave: Node3D
var _chiave_appesa := false
var _giro_chiave := Quaternion.IDENTITY
var _vel_chiave := Vector3.ZERO
var _piatta_chiave := Vector3.FORWARD
func _chiave() -> Node3D:
	var modello := CHIAVE_A07.instantiate() as Node3D
	var mi := modello.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var radice := Node3D.new()
	radice.name = "ChiaveA07"
	var arr := mi.mesh.surface_get_arrays(0)
	var mat := mi.mesh.surface_get_material(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var targa := PackedInt32Array()
	var corpo := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		var c := (v[idx[t]] + v[idx[t + 1]] + v[idx[t + 2]]) / 3.0
		var anello := absf(Vector2(c.x, c.z).length() - .0085) < .0014 and absf(c.y) < .0016
		var dove := targa if c.z > .0125 or anello else corpo
		dove.append(idx[t])
		dove.append(idx[t + 1])
		dove.append(idx[t + 2])
	for parte in [[targa, "Targa"], [corpo, "Corpo"]]:
		var a2 := arr.duplicate()
		a2[Mesh.ARRAY_INDEX] = parte[0]
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2)
		am.surface_set_material(0, mat)
		var pezzo := MeshInstance3D.new()
		pezzo.name = parte[1]
		pezzo.mesh = am
		if parte[1] == "Corpo":
			# Il corpo ha l'origine nel perno: si gira attorno a quello.
			var perno := Node3D.new()
			perno.name = "PernoCorpo"
			perno.position = PERNO_CHIAVE
			radice.add_child(perno)
			perno.add_child(pezzo)
			pezzo.position = -PERNO_CHIAVE
			_corpo_chiave = perno
		else:
			radice.add_child(pezzo)
	modello.free()
	return radice


## Il corpo della chiave pende dall'anello: una molla smorzata lo porta verso il basso (oscilla un poco).
## Finché il perno è più basso della lunghezza della chiave sopra il piano, il corpo striscia sul piano.
func _aggiorna_chiave(dt: float) -> void:
	if not _chiave_appesa or _corpo_chiave == null or not is_instance_valid(_corpo_chiave):
		return
	var padre := _corpo_chiave.get_parent() as Node3D
	var perno := _corpo_chiave.global_position
	var h := perno.y - piano.y
	# Appesa, non cade dritta dietro la targhetta: resta un poco di sbieco (verso destra e verso gli
	# occhi), così la chiave si vede accanto alla targhetta.
	var occhi_b := _quadro().basis
	var giu := (Vector3.DOWN + occhi_b.x * .55 + occhi_b.z * .3).normalized()
	if h < LUNGA_CHIAVE and absf(perno.x - piano.x) < .35 and absf(perno.z - piano.z) < .35:
		var piatto := Vector3(_piatta_chiave.x, 0, _piatta_chiave.z).normalized()
		giu = (piatto * sqrt(maxf(LUNGA_CHIAVE * LUNGA_CHIAVE - h * h, 0.0)) + Vector3.DOWN * maxf(h, 0.0)).normalized()
	# La direzione voluta del gambo (-Z del corpo) nel riferimento della targhetta.
	var voluto := (padre.global_basis.orthonormalized().inverse() * giu).normalized()
	var meta := Quaternion(Vector3.FORWARD, voluto)
	var errore := meta * _giro_chiave.inverse()
	var asse := errore.get_axis()
	var ang := errore.get_angle()
	if ang > PI:
		ang -= TAU
	var spinta := asse * ang if asse.is_finite() and ang != 0.0 else Vector3.ZERO
	_vel_chiave += (spinta * 70.0 - _vel_chiave * 7.0) * dt
	if _vel_chiave.length() > .0001:
		_giro_chiave = (Quaternion(_vel_chiave.normalized(), _vel_chiave.length() * dt) * _giro_chiave).normalized()
	_corpo_chiave.quaternion = _giro_chiave

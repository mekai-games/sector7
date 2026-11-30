extends RefCounted
## Dettagli di scena che danno vita a stanze e corridoi della torre (dopo la geometria dei piani).
##   corridoi  cornice al soffitto, tubi e canaline, cavi che pendono dai neon rotti, estintori,
##             allarmi antincendio, quadro elettrico, prese e interruttori, zerbini
##   stanze    cornice al soffitto, termosifone su un muro pieno, plafoniera, quadri (qualcuno a terra),
##             tende strappate, tappeto, fogli e libri sparsi, prese e interruttori
## Quasi tutto è geometria unita (poche chiamate di disegno); gli oggetti Poly Haven a terra si posano
## al caricamento (assestamento), quelli appesi ai muri restano dove sono.

const M := preload("res://Game/Fase1/torre/misure.gd")
const BASE := preload("res://Game/Nucleo/livello_base.gd")
const COMUNE := -1

var torre
var mat
var rng := RandomNumberGenerator.new()
var _cornice: Material
var _vernice_termosifone: Material
var _tela: Array[Material] = []
var _carta: Material
var _libri: Array[Material] = []
var _tappeti: Array[Material] = []
var _placca: Material
var _boiserie: Material
var _tenda: Color
## Punte dei cavi che pendono dal soffitto, per piano: gli effetti vivi ci fanno uscire le scintille.
var cavi := {}


func _init(nuova_torre, materiali) -> void:
	torre = nuova_torre
	mat = materiali
	rng.seed = 5150


func costruisci() -> void:
	var c0 = torre._cantieri[31]
	_cornice = c0.tinta(Color("#8e897d"), .9)
	_vernice_termosifone = c0.tinta(Color("#b7b1a3"), .55, .3)
	_tela = [c0.tinta(Color("#2b2a24"), .8), c0.tinta(Color("#3d3328"), .8), c0.tinta(Color("#263033"), .8)]
	_carta = c0.tinta(Color("#cfc8b6"), .95)
	_libri = [c0.tinta(Color("#5a2a22"), .8), c0.tinta(Color("#23384a"), .8), c0.tinta(Color("#4d4a2c"), .8),
			c0.tinta(Color("#2e2b28"), .8)]
	_tappeti = [mat._pbr(c0, "rough_linen", Color("#5d3a2c"), .5, 0.0, false),
			mat._pbr(c0, "rough_linen", Color("#3d4a4a"), .5, 0.0, false)]
	_placca = c0.tinta(Color("#8a857a"), .8)
	_boiserie = mat._pbr(c0, "distressed_painted_planks", Color("#5d5346"), 1.1)
	for n in torre.piani:
		# Il cunicolo del 21 è cemento nudo e buio: niente cornici, applique né estintori.
		if torre.piani[n].has_method("cunicolo"):
			continue
		_corridoio(n)
		if not torre.piani[n].dettagli_generici():
			continue
		for stanza: AABB in torre.piani[n].stanze():
			_stanza(n, stanza)


# --- Corridoi ---------------------------------------------------------------------------------

func _corridoio(n: int) -> void:
	var c = torre._cantieri[n]
	var p = torre.piani[n]
	c.gruppo = "%d_corridoio" % n
	var y := M.y(n)
	var cielo := y + M.LIBERA
	for s in [-1.0, 1.0]:
		var z: float = s * (M.CORRIDOIO - .08)
		# Cornice al soffitto lungo tutto il corridoio.
		c.tra(Vector3(M.X0, cielo - .09, z - s * .05), Vector3(M.FINE_CORRIDOIO, cielo, z), _cornice, COMUNE, false)
	# Tubi lungo il muro nord sotto il soffitto, con le staffe.
	var zt := M.CORRIDOIO - .2
	for k in 2:
		var yt := cielo - .22 - k * .14
		c.tra(Vector3(M.X0 + .5, yt - .045, zt - .045 - k * .02), Vector3(M.FINE_CORRIDOIO - .3, yt + .045, zt + .045 - k * .02),
				mat.metallo_scuro, COMUNE, false)
	var x := M.X0 + 1.0
	while x < M.FINE_CORRIDOIO - .5:
		c.tra(Vector3(x - .02, cielo - .4, zt - .1), Vector3(x + .02, cielo - .09, zt + .12), mat.metallo_scuro, COMUNE, false)
		x += 1.6
	# Canalina elettrica lungo il muro sud, all'altezza delle porte.
	c.tra(Vector3(M.X0 + .4, y + 2.32, -M.CORRIDOIO + .08), Vector3(M.FINE_CORRIDOIO - .3, y + 2.38, -M.CORRIDOIO + .12),
			_placca, COMUNE, false)
	# Cavi che pendono da qualche plafoniera staccata.
	for i in 4:
		var px := rng.randf_range(M.X0 + 3, M.FINE_CORRIDOIO - 3)
		var punta := _cavo(c, Vector3(px, cielo - .05, rng.randf_range(-.4, .4)), rng.randf_range(.5, 1.3))
		if i < 2:
			cavi[n] = cavi.get(n, []) + [punta]
	# Estintori in nicchia (appoggiati a terra contro il muro) e allarmi antincendio.
	for px in [-8.0, 7.5]:
		var lato := -1.0 if px < 0 else 1.0
		var est: Node3D = p.ph("korean_fire_extinguisher_01", Vector3(px, y, lato * (M.CORRIDOIO - .25)), 0.0, false)
		est.rotation.y = rng.randf_range(-.4, .4)
		_appeso(n, "fire_alarm", Vector3(px + .5, y + 1.45, lato * (M.CORRIDOIO - .09)), 0.0 if lato < 0 else 180.0)
	_appeso(n, "power_box_01", Vector3(12.6, y + 1.3, -M.CORRIDOIO + .08), 0.0)
	_pareti_corridoio(n)
	if n == 31:
		_appeso(n, "wall_clock", Vector3(-1.5, y + 2.2, M.CORRIDOIO - .08), 180.0)
	# Interruttori accanto alle porte e prese basse.
	for l in p.porte:
		var porta: Node3D = p.porte[l]
		if not porta.has_method("blocca_mostri") or String(l) == "tagliafuoco":
			continue
		var lato := signf(porta.global_position.z)
		var zp := lato * (M.CORRIDOIO - .09)
		_placchetta(c, Vector3(porta.global_position.x + 1.12, y + 1.05, zp), lato)
		# Zerbino davanti a qualche porta.
		if rng.randf() < .5:
			c.tra(Vector3(porta.global_position.x + .05, y + .012, zp - lato * .1), Vector3(porta.global_position.x + .87, y + .03,
					zp - lato * .62), _tappeti[0], COMUNE, false)


## Pareti del corridoio meno uniformi: boiserie di legno verniciato e consumato sotto la fascia (non
## al 22, che è un laboratorio), applique d'ottone a intervalli irregolari (una su tre ancora accesa,
## luce calda e corta: pozze di luce nel buio) e bocchette dell'aria sotto il soffitto. Tutto lontano
## da porte e aperture (piano.aperture_corridoio).
func _pareti_corridoio(n: int) -> void:
	var c = torre._cantieri[n]
	var p = torre.piani[n]
	var y := M.y(n)
	var vani: Dictionary = p.aperture_corridoio
	for lato: int in [M.SUD, M.NORD]:
		var faccia := lato * (M.CORRIDOIO - .08)
		var dentro := -float(lato)
		var tratti: Array = p._tratti_pieni(M.X0 + .2, M.FINE_CORRIDOIO, vani.get(lato, []))
		for t: Vector2 in tratti:
			if t.y - t.x < .3:
				continue
			if n != 22:
				c.tra(Vector3(t.x, y + .1, faccia), Vector3(t.y, y + .9, faccia + dentro * .014), _boiserie, COMUNE, false)
				# Montanti della boiserie ogni 60 cm circa.
				var x := t.x + .3
				while x < t.y - .1:
					c.tra(Vector3(x - .02, y + .1, faccia + dentro * .014), Vector3(x + .02, y + .9, faccia + dentro * .022),
							_boiserie, COMUNE, false)
					x += rng.randf_range(.55, .65)
			# Applique a intervalli irregolari.
			var xa := t.x + rng.randf_range(.9, 1.6)
			while n != 22 and xa < t.y - .9:
				if rng.randf() < .6:
					_applique(n, Vector3(xa, y + 1.72, faccia), 0.0 if lato == M.SUD else 180.0, dentro)
				xa += rng.randf_range(4.0, 6.5)
			# Bocchette dell'aria sotto il soffitto, sul muro nord.
			if lato == M.NORD:
				var xb := t.x + rng.randf_range(.6, 2.0)
				while xb < t.y - .6:
					_bocchetta(c, Vector3(xb, y + M.LIBERA - .5, faccia), dentro)
					xb += rng.randf_range(6.0, 9.0)


func _applique(n: int, p: Vector3, yaw: float, dentro: float) -> void:
	var item: Node3D = torre._cantieri[n].ph("industrial_wall_sconce", p, yaw, COMUNE, false)
	item.rotation.z = deg_to_rad(rng.randf_range(-4.0, 4.0))
	_senza_ombra(item)
	if rng.randf() < .34:
		var l: OmniLight3D = torre._cantieri[n].luce(p + Vector3(0, .12, dentro * .22), Color("#ffb067"), .5, 3.4, COMUNE, false)
		l.omni_attenuation = 1.6
		l.light_volumetric_fog_energy = .7
		l.light_specular = .3
		torre.piani[n].luci.append(l)


## Piccoli oggetti fissati a muri e soffitti: la loro ombra non si vede, ma ogni mappa d'ombra vicina
## (torcia compresa, che si ridisegna a ogni movimento) dovrebbe ridisegnarne le migliaia di triangoli.
static func _senza_ombra(item: Node3D) -> void:
	for nodo in item.find_children("*", "GeometryInstance3D", true, false):
		(nodo as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _bocchetta(c, p: Vector3, dentro: float) -> void:
	c.tra(p + Vector3(-.22, -.13, 0), p + Vector3(.22, .13, dentro * .025), mat.metallo_scuro, COMUNE, false)
	for k in 5:
		var yy := -.09 + k * .045
		c.tra(p + Vector3(-.19, yy - .008, dentro * .025), p + Vector3(.19, yy + .008, dentro * .04), _placca, COMUNE, false)


## Cavo elettrico che scende dal soffitto e si piega: tre tratti sottili.
func _cavo(c, da: Vector3, lungo: float) -> Vector3:
	var p := da
	var dir := Vector3(rng.randf_range(-.3, .3), -1, rng.randf_range(-.3, .3)).normalized()
	for k in 3:
		var tratto := lungo / 3.0
		var fine := p + dir * tratto
		var xf := Transform3D(Basis.looking_at(fine - p, Vector3.FORWARD if absf(dir.y) < .99 else Vector3.RIGHT), (p + fine) * .5)
		c.pezzo(xf, Vector3(.018, .018, tratto + .01), mat.metallo_scuro, COMUNE, false)
		p = fine
		dir = (dir + Vector3(rng.randf_range(-.4, .4), .25, rng.randf_range(-.4, .4))).normalized()
	return p


func _placchetta(c, p: Vector3, lato: float) -> void:
	c.tra(p + Vector3(-.045, -.06, -lato * .012), p + Vector3(.045, .06, 0), _placca, COMUNE, false)
	c.tra(p + Vector3(-.045, -.82, -lato * .012), p + Vector3(.045, -.73, 0), _placca, COMUNE, false)


## Oggetto Poly Haven fissato al muro (niente fisica: non deve cadere).
func _appeso(n: int, nome: String, p: Vector3, yaw: float) -> void:
	torre._cantieri[n].ph(nome, p, yaw, COMUNE, false)


# --- Stanze ------------------------------------------------------------------------------------

func _stanza(n: int, s: AABB) -> void:
	var c = torre._cantieri[n]
	var p = torre.piani[n]
	var y := M.y(n)
	var cielo := y + M.LIBERA
	c.gruppo = "%d_dettagli_%d" % [n, int(s.position.x)]
	var x0 := s.position.x + .1
	var x1 := s.end.x - .1
	var z0 := s.position.z
	var z1 := s.end.z
	# Lato della facciata (finestre) e lato del corridoio.
	var facciata_z := z0 + .35 if z0 < -5.0 else z1 - .35
	var verso_dentro := 1.0 if z0 < -5.0 else -1.0
	# Cornice al soffitto sui due muri laterali (non dove il soffitto è il vuoto di una scala).
	for xm in [x0, x1]:
		var s_x := 1.0 if xm == x0 else -1.0
		if not _soffitto_pieno(n, Vector3(xm, y, z0 + .1), Vector3(xm + s_x * .06, y, z1 - .1)):
			continue
		c.tra(Vector3(xm, cielo - .08, z0 + .1), Vector3(xm + s_x * .06, cielo, z1 - .1), _cornice, COMUNE, false)
	# Termosifone su un tramezzo laterale, verso la facciata, dove non c'è un mobile: sotto le finestre
	# finiva appeso al vetro delle vetrate, staccato da tutto (Fabio, 26/11).
	var ingombri := _ingombri(n)
	_termosifone_al_muro(n, c, ingombri, x0, x1, facciata_z, verso_dentro, y)
	# Plafoniera spenta al centro.
	var centro := Vector3(s.get_center().x, cielo - .03, (z0 + z1) * .5)
	if _soffitto_pieno(n, centro - Vector3(.2, 0, .2), centro + Vector3(.2, 0, .2)):
		c.tra(centro + Vector3(-.2, -.06, -.2), centro + Vector3(.2, 0, .2), _vernice_termosifone, COMUNE, false)
		c.tra(centro + Vector3(-.17, -.1, -.17), centro + Vector3(.17, -.06, .17), mat.neon_spento, COMUNE, false)
	# Quadri sui muri laterali, uno caduto e appoggiato a terra.
	for xm in [x0, x1]:
		var s_x := 1.0 if xm == x0 else -1.0
		var zq := lerpf(z0, z1, rng.randf_range(.3, .7))
		# Non dietro un armadio o una libreria, né sopra il termosifone.
		var muro := AABB(Vector3(minf(xm, xm + s_x * .45), y, zq - .45), Vector3(.45, 2.4, .9))
		if _occupato(ingombri, muro):
			continue
		if rng.randf() < .35 and _a_terra(n, Vector3(xm + s_x * .12, y, zq - .4), Vector3(xm + s_x * .12, y, zq + .4)):
			_quadro_a_terra(c, Vector3(xm + s_x * .12, y, zq), s_x)
		else:
			_quadro(c, Vector3(xm + s_x * .015, y + rng.randf_range(1.5, 1.8), zq), s_x)
	# Tende strappate ai lati della finestra.
	var colore_tenda := Color("#7b7466") if rng.randf() < .5 else Color("#5f6a68")
	c.tenda(Vector3(x0 + .1, cielo - .15 - 2.0, facciata_z), Vector3(x0 + 1.2, cielo - .15 - 2.0, facciata_z), 2.0, COMUNE, colore_tenda)
	c.tenda(Vector3(x1 - .9, cielo - .15 - 1.4, facciata_z), Vector3(x1 - .1, cielo - .15 - 1.4, facciata_z), 1.4, COMUNE, colore_tenda.darkened(.1))
	# Tappeto, fogli e libri sparsi.
	var tc := Vector3(s.get_center().x + rng.randf_range(-1, 1), y, (z0 + z1) * .5 + rng.randf_range(-1, 1))
	var giro_tappeto := rng.randf_range(-.3, .3)
	if _a_terra(n, tc - Vector3(1.2, 0, .85), tc + Vector3(1.2, 0, .85)):
		c.pezzo(Transform3D(Basis(Vector3.UP, giro_tappeto), tc + Vector3(0, .014, 0)), Vector3(2.2, .012, 1.5),
				_tappeti[rng.randi() % 2], COMUNE, false)
	for i in 10:
		var fp := Vector3(rng.randf_range(x0 + .3, x1 - .3), y + .02 + i * .0008, rng.randf_range(z0 + .5, z1 - .5))
		var foglio_giro := rng.randf() * TAU
		if not _a_terra(n, fp - Vector3(.2, 0, .2), fp + Vector3(.2, 0, .2)):
			continue
		c.pezzo(Transform3D(Basis(Vector3.UP, foglio_giro) * Basis(Vector3.RIGHT, rng.randf_range(-.05, .05)), fp),
				Vector3(.21, .002, .29), _carta, COMUNE, false)
	for i in 5:
		var lp := Vector3(rng.randf_range(x0 + .4, x1 - .4), y, rng.randf_range(z0 + .6, z1 - .6))
		var d := Vector3(rng.randf_range(.14, .2), rng.randf_range(.025, .05), rng.randf_range(.2, .26))
		if not _a_terra(n, lp - Vector3(.2, 0, .2), lp + Vector3(.2, 0, .2)):
			continue
		c.pezzo(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), lp + Vector3(0, d.y * .5 + .015, 0)), d,
				_libri[rng.randi() % _libri.size()], COMUNE, false)
	# Prese e interruttore vicino all'ingresso.
	var lato_corr := -verso_dentro
	var zc := (z1 if lato_corr > 0 else z0) - lato_corr * .12
	_placchetta(c, Vector3(x0 + .7, y + 1.05, zc), lato_corr)


## Gli ingombri dei mobili e dei modelli del piano `n` (scatole nel mondo): dove non mettere termosifoni
## e quadri. Le geometrie unite (muri, pavimenti) e i moduli di facciata non contano.
func _ingombri(n: int) -> Array[AABB]:
	var lista: Array[AABB] = []
	for figlio in torre.radici[n].get_children():
		if not figlio is Node3D or figlio is Light3D or figlio is CollisionObject3D or figlio is Decal:
			continue
		var nome := String(figlio.name)
		if nome.begins_with("Unito") or nome.begins_with("SM_OC_Tower") or nome.begins_with("Solidi"):
			continue
		if figlio is MeshInstance3D and ((figlio as MeshInstance3D).mesh is QuadMesh or (figlio as MeshInstance3D).mesh is BoxMesh):
			continue
		if figlio.find_children("*", "MeshInstance3D", true, false).is_empty() and not figlio is MeshInstance3D:
			continue
		var box: AABB = (figlio as Node3D).global_transform * BASE.aabb_locale(figlio)
		if box.size.length() > .2:
			lista.append(box)
	return lista


func _occupato(ingombri: Array[AABB], box: AABB) -> bool:
	for b in ingombri:
		if b.intersects(box):
			return true
	return false


## Termosifone su uno dei due tramezzi laterali (x0 o x1), tra 1,2 e 4 m dalla facciata, in un tratto di
## muro libero da mobili e sopra il pavimento. Due tubi lo collegano al pavimento, con le valvole.
func _termosifone_al_muro(n: int, c, ingombri: Array[AABB], x0: float, x1: float, facciata_z: float,
		verso_dentro: float, y: float) -> void:
	var lati := [x0, x1]
	if rng.randf() < .5:
		lati.reverse()
	for xm: float in lati:
		var s_x := 1.0 if xm == x0 else -1.0
		for k in 6:
			var zc := facciata_z + verso_dentro * (1.25 + k * .55)
			var box := AABB(Vector3(minf(xm, xm + s_x * .32), y + .02, zc - .78), Vector3(.32, .75, 1.56))
			if not _a_terra(n, Vector3(xm, y, zc - .72), Vector3(xm + s_x * .3, y, zc + .72)) or _occupato(ingombri, box):
				continue
			_termosifone(c, Vector3(xm + s_x * .115, y + .12, zc), PI * .5 * s_x)
			for verso: float in [-1.0, 1.0]:
				var zt := zc + verso * .6
				var xt := xm + s_x * .07
				c.tra(Vector3(xt - .012, y, zt - .012), Vector3(xt + .012, y + .15, zt + .012), _vernice_termosifone, COMUNE, false)
				c.tra(Vector3(xt - .022, y + .07, zt - .022), Vector3(xt + .022, y + .1, zt + .022), mat.metallo_scuro, COMUNE, false)
			ingombri.append(box)
			return


## Vero se il rettangolo da `a` a `b` (in pianta) sta tutto sul pavimento del piano `n`: fuori dai
## buchi del solaio (vani scala, crolli) e fuori dall'impronta delle rampe che salgono al piano sopra.
## Termosifone vero: il modello si misura e si appoggia con la base a `p`, girato di `giro` (il davanti
## del modello è +Z: 0 guarda verso +Z, PI/2 verso +X).
func _termosifone(c, p: Vector3, giro: float) -> void:
	var r: Node3D = c.liv.materiali_settore7.instantiate("finned_radiator", 2)
	c.radice.add_child(r)
	r.rotation.y = giro
	var box := AABB()
	var primo := true
	for m in r.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var b: AABB = (r.global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb()
		box = b if primo else box.merge(b)
		primo = false
	var base := r.global_transform.basis * Vector3(box.get_center().x, box.position.y, box.get_center().z)
	r.global_position = p - base
	for m in r.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Prima fogli, libri, tappeto e termosifone della stanza della scala di servizio restavano sospesi
## sopra il vuoto delle rampe.
func _a_terra(n: int, a: Vector3, b: Vector3) -> bool:
	var area := Rect2(Vector2(minf(a.x, b.x), minf(a.z, b.z)), Vector2(absf(b.x - a.x), absf(b.z - a.z))).grow(.15)
	var buchi: Array = torre.piani[n].fori_pavimento()
	if torre.piani.has(n + 1):
		buchi = buchi + torre.piani[n + 1].fori_pavimento()
	for buco: Rect2 in buchi:
		if buco.intersects(area):
			return false
	return true


## Vero se sopra il rettangolo (in pianta) c'è il solaio: il soffitto del piano `n` è il pavimento
## del piano sopra, con i suoi buchi (la plafoniera del 29 finiva sospesa nel vano della scala).
func _soffitto_pieno(n: int, a: Vector3, b: Vector3) -> bool:
	if not torre.piani.has(n + 1):
		return true
	var area := Rect2(Vector2(minf(a.x, b.x), minf(a.z, b.z)), Vector2(absf(b.x - a.x), absf(b.z - a.z))).grow(.1)
	for buco: Rect2 in torre.piani[n + 1].fori_pavimento():
		if buco.intersects(area):
			return false
	return true


func _quadro(c, p: Vector3, s_x: float) -> void:
	var largo := rng.randf_range(.45, .8)
	var alto := rng.randf_range(.35, .6)
	c.tra(p + Vector3(0, -alto * .5, -largo * .5), p + Vector3(s_x * .03, alto * .5, largo * .5), mat.legno, COMUNE, false)
	c.tra(p + Vector3(s_x * .025, -alto * .5 + .05, -largo * .5 + .05), p + Vector3(s_x * .035, alto * .5 - .05, largo * .5 - .05),
			_tela[rng.randi() % _tela.size()], COMUNE, false)


## Quadro caduto: in piedi sul pavimento, la cima appoggiata al muro (xm = muro, s_x = verso la stanza).
func _quadro_a_terra(c, p: Vector3, s_x: float) -> void:
	var largo := rng.randf_range(.5, .8)
	var alto := rng.randf_range(.4, .6)
	var a := deg_to_rad(14.0)
	# Rotazione attorno a Z: con angolo s_x·a la cima va verso -s_x, cioè verso il muro.
	var base := Basis(Vector3.BACK, s_x * a)
	var muro := p.x - s_x * .12
	var centro := Vector3(muro + s_x * (alto * .5 * sin(a) + .03), p.y + alto * .5 * cos(a) + .015 * sin(a), p.z)
	c.pezzo(Transform3D(base, centro), Vector3(.03, alto, largo), mat.legno, COMUNE, false)
	c.pezzo(Transform3D(base, centro + base * Vector3(s_x * .018, 0, 0)), Vector3(.012, alto - .1, largo - .1),
			_tela[rng.randi() % _tela.size()], COMUNE, false)

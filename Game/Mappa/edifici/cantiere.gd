extends RefCounted
## Cantiere degli edifici esplorabili.
## Geometria semplice unita per materiale, epoca e piano (poche chiamate di disegno), collisioni
## per epoca, moduli di facciata del kit Overgrown, arredi dei tre pacchetti, luci, porte,
## oggetti da usare e i segni lasciati dai tentativi precedenti.

const SCRITTE := preload("res://Game/Nucleo/scritte.gd")
const PRIMA := 0
const DOPO := 1
const COMUNE := -1
const MODULI := "res://Game/Mappa/moduli/SM_OC_%s.gltf"
const KIT := "res://Overgrown/assets/SM_OC_%s.gltf"
const TEX := "res://Game/Mappa/edifici/texture/%s.png"
const ALTEZZA_PIANO := 3.5
const FINITURA := preload("res://Game/Settore7/materiali.gd").Finitura

var liv
var radice: Node3D
## Etichetta del gruppo corrente (edificio e piano): separa le mesh unite per non superare
## il limite di luci per oggetto del renderer Compatibility.
var gruppo := ""
## Solidi e rampe registrati per le piante e per i controlli.
var registro: Array[Dictionary] = []
var _secchi := {}
var _volumi_opachi := {}
var _corpi := {}
var _scene := {}
var _mesh_epoca := {}
var _mat := {}
var _cubo: Array


func _init(livello: Node3D, nodo: Node3D) -> void:
	liv = livello
	radice = nodo
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	_cubo = box.get_mesh_arrays()


static func bit(ep: int) -> int:
	return 1 if ep == COMUNE else (2 << ep)


# --- Materiali -------------------------------------------------------------------

## Materiale con proiezione triplanare nel mondo: le scatole unite non hanno bisogno di UV.
func superficie(nome: String, tinta := Color.WHITE, metri := 1.0, ruvido := .85, normale := "",
		forza := 1.0) -> StandardMaterial3D:
	var chiave := "%s|%s|%.2f|%s" % [nome, tinta.to_html(), metri, normale]
	if _mat.has(chiave):
		return _mat[chiave]
	var m := StandardMaterial3D.new()
	m.albedo_color = tinta
	m.roughness = ruvido
	if nome != "":
		m.albedo_texture = _texture(nome)
	if normale != "":
		m.normal_enabled = true
		m.normal_texture = _texture(normale)
		m.normal_scale = forza
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / metri
	m.uv1_triplanar_sharpness = 4.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mat[chiave] = m
	return m


func _texture(nome: String) -> Texture2D:
	if ResourceLoader.exists(TEX % nome):
		return load(TEX % nome)
	return load("res://Overgrown/runtime/material_maps/%s.jpg" % nome)


func tinta(colore: Color, ruvido := .8, metallico := 0.0) -> StandardMaterial3D:
	var chiave := "t|%s|%.2f|%.2f" % [colore.to_html(), ruvido, metallico]
	if _mat.has(chiave):
		return _mat[chiave]
	var m := StandardMaterial3D.new()
	m.albedo_color = colore
	m.roughness = ruvido
	m.metallic = metallico
	_mat[chiave] = m
	return m


func luminoso(colore: Color, energia := 2.0) -> StandardMaterial3D:
	var chiave := "e|%s|%.2f" % [colore.to_html(), energia]
	if _mat.has(chiave):
		return _mat[chiave]
	var m := StandardMaterial3D.new()
	m.albedo_color = colore
	m.emission_enabled = true
	m.emission = colore
	m.emission_energy_multiplier = energia
	_mat[chiave] = m
	return m


func vetro(ep: int) -> StandardMaterial3D:
	var chiave := "vetro%d" % ep
	if _mat.has(chiave):
		return _mat[chiave]
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(.62, .72, .74, .16) if ep == PRIMA else Color(.30, .36, .28, .42)
	m.roughness = .06 if ep == PRIMA else .4
	m.metallic = .2
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.shadow_to_opacity = false
	_mat[chiave] = m
	return m


func trasparente(texture: String, colore := Color.WHITE, luce := false) -> StandardMaterial3D:
	var chiave := "a|%s|%s|%s" % [texture, colore.to_html(), luce]
	if _mat.has(chiave):
		return _mat[chiave]
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	m.albedo_texture = _texture(texture)
	m.albedo_color = colore
	m.roughness = .9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if luce:
		m.emission_enabled = true
		m.emission = Color(colore.r, colore.g, colore.b) * .25
	_mat[chiave] = m
	return m


# --- Geometria unita ----------------------------------------------------------------

func _secchio(mat: Material, ep: int) -> Dictionary:
	var chiave := "%d|%d|%s" % [mat.get_instance_id(), ep, gruppo]
	if not _secchi.has(chiave):
		_secchi[chiave] = {"mat": mat, "ep": ep, "v": PackedVector3Array(), "n": PackedVector3Array(),
				"t": PackedFloat32Array(), "uv": PackedVector2Array(), "i": PackedInt32Array()}
	return _secchi[chiave]


## Aggiunge una scatola visiva (trasformazione `xf`, misure `d`) alla mesh unita del materiale.
func _aggiungi(mat: Material, ep: int, xf: Transform3D, d: Vector3) -> void:
	# I volumi identici nelle due epoche possono occultare anche attraverso la lente.
	var area := maxf(d.x * d.z, maxf(d.x * d.y, d.y * d.z))
	var opaco: bool = (mat is BaseMaterial3D and mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED) \
			or (mat is ShaderMaterial and mat.get_meta("opaco", true))
	if area > 7.0 and minf(d.x, minf(d.y, d.z)) > .07 and opaco:
		var chiave := [xf, d]
		_volumi_opachi[chiave] = int(_volumi_opachi.get(chiave, 0)) | (6 if ep == COMUNE else 2 << ep)
	var s := _secchio(mat, ep)
	var base: int = s.v.size()
	var rot := xf.basis.orthonormalized()
	var vv: PackedVector3Array = _cubo[Mesh.ARRAY_VERTEX]
	var nn: PackedVector3Array = _cubo[Mesh.ARRAY_NORMAL]
	var tt: PackedFloat32Array = _cubo[Mesh.ARRAY_TANGENT]
	var uu: PackedVector2Array = _cubo[Mesh.ARRAY_TEX_UV]
	for i in vv.size():
		s.v.append(xf * (vv[i] * d))
		s.n.append(rot * nn[i])
		var tg := rot * Vector3(tt[i * 4], tt[i * 4 + 1], tt[i * 4 + 2])
		s.t.append_array([tg.x, tg.y, tg.z, tt[i * 4 + 3]])
		s.uv.append(uu[i])
	for indice in _cubo[Mesh.ARRAY_INDEX]:
		s.i.append(base + indice)


func _corpo(ep: int) -> StaticBody3D:
	var chiave := "%d|%s" % [ep, gruppo]
	if not _corpi.has(chiave):
		var c := StaticBody3D.new()
		c.name = "Solidi_%s_%s" % [gruppo, ["Prima", "Dopo", "Comune"][ep if ep >= 0 else 2]]
		c.collision_layer = bit(ep)
		c.collision_mask = 0
		radice.add_child(c)
		_corpi[chiave] = c
	return _corpi[chiave]


func _forma(ep: int, xf: Transform3D, d: Vector3, tipo := "box") -> void:
	var f := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = d
	f.shape = s
	f.transform = xf
	_corpo(ep).add_child(f)
	registro.append({"t": tipo, "xf": xf, "d": d, "ep": ep, "g": gruppo})


## Scatola: visiva se `mat` non è nullo, solida se `solido`. `yaw` in gradi attorno a Y.
func scatola(c: Vector3, d: Vector3, mat: Material, ep: int, solido := true, yaw := 0.0) -> void:
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), c)
	if mat:
		_aggiungi(mat, ep, xf, d)
	if solido:
		_forma(ep, xf, d)


## Scatola definita dagli estremi (assi del mondo).
func tra(a: Vector3, b: Vector3, mat: Material, ep: int, solido := true) -> void:
	var lo := Vector3(minf(a.x, b.x), minf(a.y, b.y), minf(a.z, b.z))
	var hi := Vector3(maxf(a.x, b.x), maxf(a.y, b.y), maxf(a.z, b.z))
	if (hi - lo).x < .001 or (hi - lo).y < .001 or (hi - lo).z < .001:
		return
	scatola((lo + hi) * .5, hi - lo, mat, ep, solido)


## Muro invisibile che ferma solo il giocatore e le creature (strato L_BARRIERA del livello): bottiglie,
## mattoni e colpi passano (da una finestra rotta cadono fuori). Assi del mondo, come `tra`.
func barriera(a: Vector3, b: Vector3) -> void:
	var lo := Vector3(minf(a.x, b.x), minf(a.y, b.y), minf(a.z, b.z))
	var hi := Vector3(maxf(a.x, b.x), maxf(a.y, b.y), maxf(a.z, b.z))
	if not _corpi.has("barriera|" + gruppo):
		var corpo := StaticBody3D.new()
		corpo.name = "Barriera_%s" % gruppo
		corpo.collision_layer = 1 << 13
		corpo.collision_mask = 0
		radice.add_child(corpo)
		_corpi["barriera|" + gruppo] = corpo
	var f := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = hi - lo
	f.shape = s
	f.position = (lo + hi) * .5
	(_corpi["barriera|" + gruppo] as StaticBody3D).add_child(f)


## Scatola con trasformazione libera (inclinata).
func pezzo(xf: Transform3D, d: Vector3, mat: Material, ep: int, solido := false) -> void:
	if mat:
		_aggiungi(mat, ep, xf, d)
	if solido:
		_forma(ep, xf, d)


## Muro lungo X a profondità `z`, da x0 a x1, dal piano `y` per altezza `h`.
## Aperture: [a0, a1, basso, alto] con a in X e altezze relative a `y`.
## `mat_n` riveste la faccia verso +Z, `mat_s` quella verso -Z.
func muro_x(z: float, x0: float, x1: float, y: float, h: float, mat_n: Material, mat_s: Material,
		ep: int, aperture: Array = [], sp := .16, solido := true) -> void:
	_muro(true, z, x0, x1, y, h, mat_n, mat_s, ep, aperture, sp, solido)


## Muro lungo Z a coordinata `x`. `mat_e` verso +X, `mat_o` verso -X.
func muro_z(x: float, z0: float, z1: float, y: float, h: float, mat_e: Material, mat_o: Material,
		ep: int, aperture: Array = [], sp := .16, solido := true) -> void:
	_muro(false, x, z0, z1, y, h, mat_e, mat_o, ep, aperture, sp, solido)


func _muro(lungo_x: bool, q: float, a0: float, a1: float, y: float, h: float, mat_p: Material,
		mat_m: Material, ep: int, aperture: Array, sp: float, solido: bool) -> void:
	var lo := minf(a0, a1)
	var hi := maxf(a0, a1)
	var buchi := []
	for ap in aperture:
		buchi.append([minf(ap[0], ap[1]), maxf(ap[0], ap[1]), ap[2], ap[3]])
	buchi.sort_custom(func(p, r): return p[0] < r[0])
	var tratti := []
	var cursore := lo
	for b in buchi:
		tratti.append([cursore, b[0], 0.0, h])
		if b[2] > 0.0:
			tratti.append([b[0], b[1], 0.0, b[2]])
		if b[3] < h:
			tratti.append([b[0], b[1], b[3], h])
		cursore = b[1]
	tratti.append([cursore, hi, 0.0, h])
	for t in tratti:
		var l: float = t[1] - t[0]
		var alt: float = t[3] - t[2]
		if l < .005 or alt < .005:
			continue
		var m: float = (t[0] + t[1]) * .5
		var cy: float = y + (t[2] + t[3]) * .5
		for lato in [1, -1]:
			var mat: Material = mat_p if lato == 1 else mat_m
			if mat == null:
				continue
			var off: float = q + lato * sp * .25
			var c := Vector3(m, cy, off) if lungo_x else Vector3(off, cy, m)
			var d := Vector3(l, alt, sp * .5) if lungo_x else Vector3(sp * .5, alt, l)
			_aggiungi(mat, ep, Transform3D(Basis(), c), d)
		if solido:
			var c := Vector3(m, cy, q) if lungo_x else Vector3(q, cy, m)
			var d := Vector3(l, alt, sp) if lungo_x else Vector3(sp, alt, l)
			_forma(ep, Transform3D(Basis(), c), d)


## Solaio da x0..x1, z0..z1 con il pavimento a quota `y`. `fori`: Rect2 in (x, z) da escludere.
## Il pavimento (spessore 4 cm) usa `mat_pav`, il resto del solaio `mat_soffitto`.
func solaio(x0: float, x1: float, z0: float, z1: float, y: float, mat_pav: Material,
		mat_soffitto: Material, ep: int, fori: Array = [], sp := .25, solido := true) -> void:
	var xs := [minf(x0, x1), maxf(x0, x1)]
	var zs := [minf(z0, z1), maxf(z0, z1)]
	var lim := Rect2(xs[0], zs[0], xs[1] - xs[0], zs[1] - zs[0])
	for f: Rect2 in fori:
		for v in [f.position.x, f.end.x]:
			if v > lim.position.x and v < lim.end.x and not v in xs:
				xs.append(v)
		for v in [f.position.y, f.end.y]:
			if v > lim.position.y and v < lim.end.y and not v in zs:
				zs.append(v)
	xs.sort()
	zs.sort()
	for j in zs.size() - 1:
		var inizio := -1
		for i in xs.size():
			var pieno := false
			if i < xs.size() - 1:
				pieno = true
				var cx: float = (xs[i] + xs[i + 1]) * .5
				var cz: float = (zs[j] + zs[j + 1]) * .5
				for f: Rect2 in fori:
					if f.has_point(Vector2(cx, cz)):
						pieno = false
						break
			if pieno and inizio < 0:
				inizio = i
			elif not pieno and inizio >= 0:
				_lastra(xs[inizio], xs[i], zs[j], zs[j + 1], y, mat_pav, mat_soffitto, ep, sp, solido)
				inizio = -1


func _lastra(x0: float, x1: float, z0: float, z1: float, y: float, mat_pav: Material,
		mat_soffitto: Material, ep: int, sp: float, solido: bool) -> void:
	var c := Vector3((x0 + x1) * .5, 0, (z0 + z1) * .5)
	var d := Vector3(x1 - x0, 0, z1 - z0)
	if mat_pav:
		_aggiungi(mat_pav, ep, Transform3D(Basis(), Vector3(c.x, y - .02, c.z)), Vector3(d.x, .04, d.z))
	if mat_soffitto:
		_aggiungi(mat_soffitto, ep, Transform3D(Basis(), Vector3(c.x, y - .04 - (sp - .04) * .5, c.z)),
				Vector3(d.x, sp - .04, d.z))
	if solido:
		_forma(ep, Transform3D(Basis(), Vector3(c.x, y - sp * .5, c.z)), Vector3(d.x, sp, d.z), "pav")


## Rampa percorribile invisibile: la superficie passa per `da` e `a` (come prototipo.rampa).
func rampa(da: Vector3, a: Vector3, larghezza: float, ep: int) -> void:
	var xf := Transform3D().looking_at(a - da, Vector3.UP)
	xf.origin = (da + a) * .5
	xf = xf.translated_local(Vector3(0, -.15, 0))
	var d := Vector3(larghezza, .3, da.distance_to(a))
	_forma(ep, xf, d, "rampa")


## DOPO: il marciapiede della strada principale è alto 18 cm. Raccordo (solo collisione) da un ingresso
## sul lato `lato` (-1 sinistra, +1 destra) tra z0 e z1: soglia → marciapiede → carreggiata.
func raccordo(lato: float, z0: float, z1: float) -> void:
	var c := (z0 + z1) * .5
	var largo := absf(z1 - z0)
	rampa(Vector3(lato * 6.95, .012, c), Vector3(lato * 6.0, .25, c), largo, DOPO)
	tra(Vector3(lato * 6.0, 0.0, z0), Vector3(lato * 4.3, .25, z1), null, DOPO)
	rampa(Vector3(lato * 3.3, -.01, c), Vector3(lato * 4.3, .25, c), largo, DOPO)


## Rampa di scale: gradini visivi da `da` (piede, centro) ad `a` (testa, centro) e rampa invisibile.
func scala(da: Vector3, a: Vector3, larghezza: float, ep: int, mat_gradino: Material,
		mat_sotto: Material, solido := true) -> void:
	var oriz := Vector3(a.x - da.x, 0, a.z - da.z)
	var corsa := oriz.length()
	var salita := a.y - da.y
	var n := maxi(2, roundi(absf(salita) / .175))
	var alzata := salita / n
	var pedata := corsa / n
	var dir := oriz / corsa
	var base := Basis.looking_at(dir, Vector3.UP)
	for i in n:
		var centro := da + dir * pedata * (i + .5) + Vector3.UP * (alzata * (i + 1) - .09)
		_aggiungi(mat_gradino, ep, Transform3D(base, centro), Vector3(larghezza, .18, pedata + .01))
	if mat_sotto:
		var inclinazione := atan2(salita - alzata, corsa)
		var b2 := base * Basis(Vector3.RIGHT, inclinazione)
		var lung := sqrt(corsa * corsa + (salita - alzata) * (salita - alzata))
		var meta := da + dir * corsa * .5 + Vector3.UP * ((salita - alzata) * .5 - .12)
		_aggiungi(mat_sotto, ep, Transform3D(b2, meta), Vector3(larghezza, .22, lung))
	if solido:
		rampa(da, a, larghezza, ep)


## Scala a due rampe parallele lungo X tra il piano `y` e `y + h`: rampa A sull'asse `za` da `xs` a `xm`,
## pianerottolo intermedio da `xm` a `xfine` (larghezza in Z da `z0` a `z1`), rampa B sull'asse `zb` da `xm` a `xs`.
func scala_doppia(y: float, h: float, xs: float, xm: float, xfine: float, za: float, zb: float, z0: float, z1: float,
		largo: float, ep: int, gradino: Material, sotto: Material) -> void:
	scala(Vector3(xs, y, za), Vector3(xm, y + h * .5, za), largo, ep, gradino, sotto)
	tra(Vector3(xm, y + h * .5 - .26, z0), Vector3(xfine, y + h * .5, z1), gradino, ep)
	scala(Vector3(xm, y + h * .5, zb), Vector3(xs, y + h, zb), largo, ep, gradino, sotto)
	var verso := signf(xm - xs)
	if verso == 0.0:
		push_warning("scala_doppia: rampe di lunghezza nulla")
		return
	# Le balaustre sul bordo interno delle due rampe (verso il vano tra le rampe) e il tratto che chiude il
	# vano sul pianerottolo intermedio. Prima erano due corrimano «a muro» sospesi sopra il vano.
	var ferro := tinta(Color("#2c2d2a"), .4, .7)
	var verso_b := signf(zb - za)
	var dentro_a := za + verso_b * (largo * .5 - .05)
	var dentro_b := zb - verso_b * (largo * .5 - .05)
	balaustra(Vector3(xs, y, dentro_a), Vector3(xm, y + h * .5, dentro_a), ep, ferro)
	balaustra(Vector3(xm, y + h * .5, dentro_b), Vector3(xs, y + h, dentro_b), ep, ferro)
	ringhiera(Vector3(xm + verso * .03, y + h * .5, dentro_a), Vector3(xm + verso * .03, y + h * .5, dentro_b), ep, ferro, true, 1.0)


## Balaustra di una rampa, sul suo bordo: dal piede `da` alla testa `a` (quote del pavimento in fondo e in cima,
## gli stessi punti dati a `scala`). Un montante per gradino che poggia sulla pedata, il corrimano parallelo
## alla pendenza (a `h` dalla linea dei gradini), un ferro basso parallelo e i due pilastrini alle estremità.
## La collisione è inclinata come la rampa: non si cade di lato.
func balaustra(da: Vector3, a: Vector3, ep: int, mat: Material, h := 1.05, solido := true) -> void:
	var oriz := Vector3(a.x - da.x, 0, a.z - da.z)
	var corsa := oriz.length()
	if corsa < .1:
		return
	var salita := a.y - da.y
	var n := maxi(2, roundi(absf(salita) / .175))
	var alzata := salita / n
	var pedata := corsa / n
	var dir := oriz / corsa
	var base := Basis.looking_at(dir, Vector3.UP)
	var incl := base * Basis(Vector3.RIGHT, atan2(salita, corsa))
	var lungo := sqrt(corsa * corsa + salita * salita)
	var mezzo := (da + a) * .5
	# Corrimano (un poco più largo) e ferro basso, paralleli alla linea dei gradini.
	_aggiungi(mat, ep, Transform3D(incl, mezzo + Vector3.UP * h), Vector3(.055, .045, lungo + .06))
	_aggiungi(mat, ep, Transform3D(incl, mezzo + Vector3.UP * .22), Vector3(.03, .03, lungo))
	# Un montante a metà di ogni pedata: dalla pedata al corrimano.
	for i in n:
		var s := pedata * (i + .5)
		var piede := da.y + alzata * (i + 1) if salita > 0.0 else da.y + alzata * i
		var cima := da.y + salita * (s / corsa) + h
		var p := da + dir * s
		_aggiungi(mat, ep, Transform3D(Basis(), Vector3(p.x, (piede + cima) * .5, p.z)), Vector3(.02, cima - piede, .02))
	# Pilastrini alle due estremità, sul pavimento del piano e del pianerottolo.
	for estremo: Vector3 in [da, a]:
		_aggiungi(mat, ep, Transform3D(Basis(), estremo + Vector3.UP * (h + .04) * .5), Vector3(.05, h + .04, .05))
	# La collisione a gradini, una scatola verticale per gradino: inclinata e intera, in cima sporgeva sul
	# pianerottolo e fermava chi gira.
	if solido:
		for i in n:
			var s2 := pedata * (i + .5)
			var piede2 := da.y + alzata * (i + 1) if salita > 0.0 else da.y + alzata * i
			var p2 := da + dir * s2
			_forma(ep, Transform3D(base, Vector3(p2.x, piede2 + .55, p2.z)), Vector3(.08, 1.1, pedata + .005), "ringhiera")


## Ringhiera: montanti e corrimano visivi tra p0 e p1 (quota del piede), collisione alta 1.15 m.
func ringhiera(p0: Vector3, p1: Vector3, ep: int, mat: Material, solido := true, h := 1.0) -> void:
	var d := p1 - p0
	var l := Vector3(d.x, 0, d.z).length()
	var dir := Vector3(d.x, 0, d.z) / l
	var base := Basis.looking_at(dir, Vector3.UP)
	var incl := atan2(d.y, l)
	var b2 := base * Basis(Vector3.RIGHT, incl)
	var lung := sqrt(l * l + d.y * d.y)
	_aggiungi(mat, ep, Transform3D(b2, (p0 + p1) * .5 + Vector3.UP * h), Vector3(.05, .05, lung))
	_aggiungi(mat, ep, Transform3D(b2, (p0 + p1) * .5 + Vector3.UP * .1), Vector3(.03, .03, lung))
	var passi := maxi(1, int(l / .12))
	for i in passi + 1:
		var p := p0 + d * (float(i) / passi)
		_aggiungi(mat, ep, Transform3D(Basis(), p + Vector3.UP * h * .5), Vector3(.018, h, .018))
	if solido:
		var xf := Transform3D(b2, (p0 + p1) * .5 + Vector3.UP * .6)
		_forma(ep, xf, Vector3(.08, 1.2, lung), "ringhiera")


## Corrimano a muro: barra inclinata tra p0 e p1 (quota del piede) con due staffe.
func corrimano(p0: Vector3, p1: Vector3, ep: int, mat: Material, h := .9) -> void:
	var d := p1 - p0
	var l := Vector3(d.x, 0, d.z).length()
	var base := Basis.looking_at(Vector3(d.x, 0, d.z) / l, Vector3.UP)
	var b2 := base * Basis(Vector3.RIGHT, atan2(d.y, l))
	_aggiungi(mat, ep, Transform3D(b2, (p0 + p1) * .5 + Vector3.UP * h), Vector3(.045, .045, sqrt(l * l + d.y * d.y)))
	for t in [.12, .88]:
		_aggiungi(mat, ep, Transform3D(Basis(), p0 + d * t + Vector3.UP * (h - .05)), Vector3(.02, .1, .02))


## Unisce le scatole raccolte in una mesh per materiale, epoca e gruppo.
func finisci() -> void:
	for chiave in _secchi:
		var s: Dictionary = _secchi[chiave]
		if s.v.is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = s.v
		arr[Mesh.ARRAY_NORMAL] = s.n
		arr[Mesh.ARRAY_TANGENT] = s.t
		arr[Mesh.ARRAY_TEX_UV] = s.uv
		arr[Mesh.ARRAY_INDEX] = s.i
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = s.mat
		mi.layers = bit(s.ep)
		mi.name = "Unito_" + str(chiave).replace("|", "_")
		radice.add_child(mi)
	_secchi.clear()
	_crea_occlusori()


func _crea_occlusori() -> void:
	var vertici := PackedVector3Array()
	var indici := PackedInt32Array()
	var cubo := BoxOccluder3D.new()
	cubo.size = Vector3.ONE
	var punti := cubo.get_vertices()
	var facce := cubo.get_indices()
	for volume in _volumi_opachi:
		if _volumi_opachi[volume] != 6:
			continue
		var xf: Transform3D = volume[0]
		var dim: Vector3 = volume[1] - Vector3.ONE * .04
		var base := vertici.size()
		for p in punti:
			vertici.append(xf * (p * dim))
		for i in facce:
			indici.append(base + i)
	_volumi_opachi.clear()
	if indici.is_empty():
		return
	var risorsa := ArrayOccluder3D.new()
	risorsa.set_arrays(vertici, indici)
	var istanza := OccluderInstance3D.new()
	istanza.occluder = risorsa
	radice.add_child(istanza)


# --- Modelli ------------------------------------------------------------------------

func _scena(percorso: String) -> PackedScene:
	if not _scene.has(percorso):
		_scene[percorso] = load(percorso)
	return _scene[percorso]


## Modulo o arredo del kit Overgrown (cartella moduli, altrimenti il sottoinsieme del gioco).
## In PRIMA i materiali vengono ripuliti e il verde sparisce dagli arredi.
func modulo(nome: String, p: Vector3, yaw := 0.0, ep := COMUNE, scala := Vector3.ONE,
		solido := false) -> Node3D:
	var percorso := MODULI % nome
	if not ResourceLoader.exists(percorso):
		percorso = KIT % nome
	var item: Node3D = _scena(percorso).instantiate()
	radice.add_child(item)
	item.position = p
	item.rotation.y = deg_to_rad(yaw)
	item.scale = scala
	for nodo in item.find_children("*", "MeshInstance3D", true, false):
		var mi := nodo as MeshInstance3D
		if "_LOD1" in mi.name or "_LOD2" in mi.name:
			mi.queue_free()
			continue
		mi.mesh = _mesh_per_epoca(mi.mesh, ep)
		if solido:
			liv.collisione_mesh(mi)
	liv._strato(item, ep)
	return item


## Copia della mesh con i materiali adatti all'epoca (vetro trasparente, PRIMA pulito, foglie animate).
func _mesh_per_epoca(mesh: Mesh, ep: int) -> Mesh:
	var chiave := "%d|%d" % [mesh.get_instance_id(), ep]
	if _mesh_epoca.has(chiave):
		return _mesh_epoca[chiave]
	var copia := mesh.duplicate() as ArrayMesh
	var tolte := []
	for i in copia.get_surface_count():
		var mat := copia.surface_get_material(i)
		if mat == null:
			continue
		var nome := mat.resource_name
		if nome.begins_with("Glass"):
			copia.surface_set_material(i, vetro(DOPO if (ep == DOPO or "_Overgrown" in nome) else PRIMA))
		elif liv.foglie.has(nome):
			if ep == PRIMA:
				tolte.append(i)
			else:
				copia.surface_set_material(i, liv.foglie[nome])
		elif ep == PRIMA:
			copia.surface_set_material(i, _pulito(mat))
	if not tolte.is_empty():
		copia = _senza_superfici(copia, tolte)
	_mesh_epoca[chiave] = copia
	return copia


func _pulito(mat: Material) -> Material:
	var p: Material = liv._pulito(mat)
	if p:
		return p
	var base := mat as StandardMaterial3D
	if base and base.vertex_color_use_as_albedo:
		var chiave := "pulito%d" % base.get_instance_id()
		if not _mat.has(chiave):
			var c := base.duplicate() as StandardMaterial3D
			c.vertex_color_use_as_albedo = false
			_mat[chiave] = c
		return _mat[chiave]
	return mat


func _senza_superfici(mesh: ArrayMesh, tolte: Array) -> ArrayMesh:
	var nuova := ArrayMesh.new()
	for i in mesh.get_surface_count():
		if i in tolte:
			continue
		nuova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(i))
		nuova.surface_set_material(nuova.get_surface_count() - 1, mesh.surface_get_material(i))
	return nuova


## Arredo del sottoinsieme del gioco tramite `metti` del livello (riceve le eventuali finiture
## pulite aggiunte dai compagni); in PRIMA toglie le foglie. Riparentato sotto gli edifici.
func og(nome: String, p: Vector3, yaw := 0.0, ep := COMUNE, scala := Vector3.ONE, solido := false) -> Node3D:
	if not ResourceLoader.exists(KIT % nome):
		return modulo(nome, p, yaw, ep, scala, solido)
	var item: Node3D = liv.metti(nome, p, yaw, scala, ep, solido)
	item.reparent(radice)
	if ep == PRIMA:
		for nodo in item.find_children("*", "MeshInstance3D", true, false):
			var mi := nodo as MeshInstance3D
			for i in mi.mesh.get_surface_count():
				var mat := mi.mesh.surface_get_material(i)
				if mat and mat.resource_name.begins_with("Leaf"):
					mi.set_surface_override_material(i, _nascosto())
	return item


func _nascosto() -> Material:
	if not _mat.has("nascosto"):
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 1.0
		m.albedo_color = Color(0, 0, 0, 0)
		_mat["nascosto"] = m
	return _mat["nascosto"]


## Modello Poly Haven (CC0) riparentato sotto gli edifici.
func ph(nome: String, p: Vector3, yaw := 0.0, ep := COMUNE, solido := false, scala := 1.0) -> Node3D:
	var item: Node3D = liv.ph(nome, p, yaw, ep, solido, scala)
	item.reparent(radice)
	return item


## Modello Sector 7 con la finitura dell'epoca (intatta nel PRIMA, degradata nel DOPO).
func s7(nome: String, p: Vector3, yaw := 0.0, ep := COMUNE, scala := 1.0) -> Node3D:
	var stato: int = FINITURA.BASE
	if ep == PRIMA:
		stato = FINITURA.INTATTA
	elif ep == DOPO:
		stato = FINITURA.DEGRADATA
	var item: Node3D = liv.materiali_settore7.instantiate(nome, stato)
	radice.add_child(item)
	item.position = p
	item.rotation.y = deg_to_rad(yaw)
	item.scale = Vector3.ONE * scala
	liv._strato(item, ep)
	return item


# --- Facciate -------------------------------------------------------------------------

## Fila di moduli di facciata da 4 m: parte da `da` (x, z) e procede lungo `dir`;
## l'esterno sta a sinistra di `dir` guardando dall'alto con -Z avanti (come nel kit).
## `nomi`: un nome per campata (stringa vuota = nessun modulo).
func facciata(da: Vector2, dir: Vector2, y: float, nomi: Array, ep: int) -> void:
	var yaw := rad_to_deg(atan2(-dir.y, dir.x))
	for i in nomi.size():
		if nomi[i] == "":
			continue
		var o := da + dir * 4.0 * i
		modulo(nomi[i], Vector3(o.x, y, o.y), yaw, ep)


# --- Luci, scritte e segni ------------------------------------------------------------

func luce(p: Vector3, colore: Color, energia: float, raggio: float, ep: int, ombra := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = colore
	l.light_energy = energia
	l.omni_range = raggio
	l.omni_attenuation = 1.2
	l.shadow_enabled = ombra
	if ombra:
		_limita_ombre(l, ep, raggio)
	l.layers = bit(ep)
	l.light_cull_mask = 1 | bit(ep)
	radice.add_child(l)
	return l


func faretto(p: Vector3, verso: Vector3, colore: Color, energia: float, raggio: float, angolo: float,
		ep: int, ombra := false) -> SpotLight3D:
	var l := SpotLight3D.new()
	radice.add_child(l)
	l.look_at_from_position(p, p + verso, Vector3.UP if absf(verso.normalized().y) < .99 else Vector3.FORWARD)
	l.light_color = colore
	l.light_energy = energia
	l.spot_range = raggio
	l.spot_angle = angolo
	l.shadow_enabled = ombra
	if ombra:
		_limita_ombre(l, ep, raggio)
	l.layers = bit(ep)
	l.light_cull_mask = 1 | bit(ep)
	return l


## Lampada a sospensione: paralume luminoso e luce calda. Restituisce la luce.
func lampadario(p: Vector3, ep: int, colore := Color("#ffcf96"), energia := 1.6, raggio := 6.0,
		ombra := false) -> OmniLight3D:
	var filo := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = .008
	cil.bottom_radius = .008
	cil.height = .5
	filo.mesh = cil
	filo.material_override = tinta(Color("#202020"))
	filo.position = p + Vector3(0, .25, 0)
	filo.layers = bit(ep)
	radice.add_child(filo)
	var paralume := MeshInstance3D.new()
	var cono := CylinderMesh.new()
	cono.top_radius = .07
	cono.bottom_radius = .22
	cono.height = .2
	paralume.mesh = cono
	paralume.material_override = luminoso(colore, 1.4) if ep == PRIMA else tinta(Color("#3a3a32"), .9, .3)
	paralume.position = p
	paralume.layers = bit(ep)
	radice.add_child(paralume)
	if ep != PRIMA:
		return null
	return luce(p + Vector3(0, -.25, 0), colore, energia, raggio, ep, ombra)


func scritta(testo: String, p: Vector3, yaw: float, ep: int, dim := 32, colore := Color("#1d1d1b"),
		pixel := .004, ombreggiata := true) -> Label3D:
	var l := Label3D.new()
	l.text = testo
	l.position = p
	l.rotation.y = deg_to_rad(yaw)
	l.font_size = dim
	l.pixel_size = pixel
	l.modulate = colore
	l.outline_size = 0
	l.shaded = ombreggiata
	l.double_sided = false
	l.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	l.layers = bit(ep)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	radice.add_child(l)
	# Diventa un'immagine generata (Game/Nucleo/scritte.gd) a fine fotogramma.
	SCRITTE.dopo(l, "stampa")
	return l


func _limita_ombre(luce: Light3D, ep: int, raggio: float) -> void:
	luce.shadow_caster_mask = 1 | bit(ep)
	luce.distance_fade_enabled = true
	luce.distance_fade_shadow = raggio + 4.0
	luce.distance_fade_begin = raggio + 10.0
	luce.distance_fade_length = 6.0


## Cartello: pannello con testo, appeso a una parete con la faccia verso `yaw`.
func cartello(testo: String, p: Vector3, yaw: float, ep: int, largo := .6, alto := .4,
		fondo := Color("#e9e4d6"), inchiostro := Color("#1d1d1b"), dim := 28) -> void:
	var dir := Vector3(sin(deg_to_rad(yaw)), 0, cos(deg_to_rad(yaw)))
	scatola(p - dir * .012, Vector3(largo, alto, .02) if absf(dir.z) > .5 else Vector3(.02, alto, largo),
			tinta(fondo, .9), ep, false)
	var l := scritta(testo, p + dir * .004, yaw, ep, dim, inchiostro)
	l.width = largo / l.pixel_size * .92
	l.set_meta("misura_scritta", Vector2(largo * .9, alto * .82))


## Segno a spruzzo lasciato dai tentativi precedenti, a terra o su una parete.
func segno(texture: String, p: Vector3, normale: Vector3, lato: float, ep := DOPO, giro := 0.0) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(lato, lato)
	mi.mesh = q
	mi.material_override = trasparente(texture, Color(1, 1, 1, .92), true)
	mi.layers = bit(ep)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	radice.add_child(mi)
	var n := normale.normalized()
	var su := Vector3.FORWARD if absf(n.y) > .9 else Vector3.UP
	mi.global_transform = Transform3D(Basis.looking_at(-n, su), p + n * .015)
	mi.rotate_object_local(Vector3.BACK, deg_to_rad(giro))


## Cerchio dipinto a terra: punto sicuro per cambiare epoca, segnato da un tentativo precedente.
func cerchio(p: Vector3, ep := DOPO) -> void:
	segno("cerchio", p, Vector3.UP, 1.1, ep)


## Orologio da parete fermo alle 05:58.
func orologio(p: Vector3, yaw: float, ep: int, raggio := .16) -> void:
	var perno := Node3D.new()
	perno.position = p
	perno.rotation.y = deg_to_rad(yaw)
	radice.add_child(perno)
	var cassa := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = raggio
	cil.bottom_radius = raggio
	cil.height = .05
	cassa.mesh = cil
	cassa.rotation.x = PI * .5
	cassa.position.z = .025
	cassa.material_override = tinta(Color("#2b2b28") if ep == PRIMA else Color("#3a3d33"), .5, .4)
	perno.add_child(cassa)
	var quadrante := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = raggio * .9
	disco.bottom_radius = raggio * .9
	disco.height = .01
	quadrante.mesh = disco
	quadrante.rotation.x = PI * .5
	quadrante.position.z = .052
	quadrante.material_override = tinta(Color("#efe9da") if ep == PRIMA else Color("#a19c84"), .7)
	perno.add_child(quadrante)
	# 05:58: la lancetta delle ore quasi sulle sei, i minuti a due tacche dal dodici.
	for lancetta in [[deg_to_rad(179.0), raggio * .5, .016], [deg_to_rad(-12.0), raggio * .78, .01]]:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(lancetta[2], lancetta[1], .006)
		m.mesh = b
		m.material_override = tinta(Color("#151515"))
		var giro := Node3D.new()
		giro.position.z = .062
		giro.rotation.z = -lancetta[0]
		perno.add_child(giro)
		m.position.y = lancetta[1] * .5
		giro.add_child(m)
	for i in 12:
		var t := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(.008, .022 if i % 3 == 0 else .012, .004)
		t.mesh = b
		t.material_override = tinta(Color("#151515"))
		var a := TAU * i / 12.0
		t.position = Vector3(sin(a), cos(a), 0) * raggio * .78 + Vector3(0, 0, .06)
		t.rotation.z = -a
		perno.add_child(t)
	liv._strato(perno, ep)


## Tenda tirata davanti a una finestra (nasconde le stanze vuote dei piani non visitabili).
func tenda(a: Vector3, b: Vector3, h: float, ep: int, colore: Color) -> void:
	var d := b - a
	var passi := maxi(2, int(d.length() / .18))
	var dir := d.normalized()
	var norm := Vector3(-dir.z, 0, dir.x)
	for i in passi:
		var c := a + d * ((i + .5) / passi) + norm * (.04 if i % 2 == 0 else -.04) + Vector3.UP * h * .5
		var mat := tinta(colore.darkened(.08 if i % 2 == 0 else 0.0), .95)
		_aggiungi(mat, ep, Transform3D(Basis.looking_at(norm, Vector3.UP), c), Vector3(d.length() / passi + .02, h, .03))


# --- Interazioni -------------------------------------------------------------------------

## Anta incernierata. `cardine` alla base; l'anta si estende lungo `dir` per `larghezza`.
## Restituisce un dizionario con il perno e lo stato; `apri()` la ruota di `giro` gradi.
func anta(cardine: Vector3, dir: Vector3, larghezza: float, ep: int, mat: Material, alto := 2.15,
		giro := 95.0) -> Dictionary:
	var perno := Node3D.new()
	radice.add_child(perno)
	perno.position = cardine
	perno.rotation.y = atan2(-dir.z, dir.x)
	var corpo := StaticBody3D.new()
	corpo.collision_layer = bit(ep)
	corpo.collision_mask = 0
	perno.add_child(corpo)
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(larghezza - .02, alto, .05)
	mi.mesh = box
	mi.material_override = mat
	mi.position = Vector3(larghezza * .5, alto * .5, 0)
	mi.layers = bit(ep)
	corpo.add_child(mi)
	var pomello := MeshInstance3D.new()
	var sfera := SphereMesh.new()
	sfera.radius = .03
	sfera.height = .06
	pomello.mesh = sfera
	pomello.material_override = tinta(Color("#b8a46a"), .3, .9)
	pomello.position = Vector3(larghezza - .1, 1.0, 0)
	pomello.layers = bit(ep)
	corpo.add_child(pomello)
	var forma := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(larghezza - .02, alto, .06)
	forma.shape = s
	forma.position = mi.position
	corpo.add_child(forma)
	registro.append({"t": "anta", "xf": perno.transform * Transform3D(Basis(), mi.position), "d": s.size,
			"ep": ep, "g": gruppo})
	return {"perno": perno, "aperta": false, "giro": giro}


func apri(porta: Dictionary, subito := false) -> void:
	if porta.aperta:
		return
	porta.aperta = true
	var perno: Node3D = porta.perno
	var fine := perno.rotation.y + deg_to_rad(porta.giro)
	if subito:
		perno.rotation.y = fine
		return
	var tw := perno.create_tween()
	tw.tween_property(perno, "rotation:y", fine, .9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func usabile(p: Vector3, dim: Vector3, ep: int, testo: Callable, azione: Callable) -> Area3D:
	var area: Area3D = liv.usabile(p, dim, ep, testo, azione)
	area.reparent(radice)
	return area


## Registrazione o documento leggibile (usa `nota` del livello).
func nota(p: Vector3, ep: int, oggetto: String, titolo: String, testo: String, yaw := 0.0) -> void:
	var prima: int = liv.get_child_count()
	liv.nota(p, ep, oggetto, titolo, testo, yaw)
	for i in range(liv.get_child_count() - 1, prima - 1, -1):
		liv.get_child(i).reparent(radice)


## Documento leggibile su un oggetto già piazzato.
func leggibile(p: Vector3, dim: Vector3, ep: int, titolo: String, testo: String) -> Area3D:
	return usabile(p, dim, ep, func(): return "[E] " + titolo, func(): liv.mostra_nota(titolo, testo))


## Oggetto che risponde con un messaggio breve.
func dettaglio(p: Vector3, dim: Vector3, ep: int, etichetta: String, risposta: String) -> Area3D:
	return usabile(p, dim, ep, func(): return "[E] " + etichetta, func(): liv.messaggio(risposta))


func messaggio(testo: String) -> void:
	liv.messaggio(testo)


## Polvere sospesa nella luce (PRIMA) o spore e gocce (DOPO).
func pulviscolo(c: Vector3, dim: Vector3, ep: int, quanti := 40) -> void:
	var p := CPUParticles3D.new()
	p.position = c
	p.amount = quanti
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = dim * .5
	p.direction = Vector3(0, 1, 0)
	p.spread = 180
	p.gravity = Vector3(0, -.004 if ep == PRIMA else -.03, 0)
	p.initial_velocity_min = .01
	p.initial_velocity_max = .05
	p.scale_amount_min = .5
	p.scale_amount_max = 1.0
	var q := QuadMesh.new()
	q.size = Vector2(.014, .014)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1, .93, .8, .5) if ep == PRIMA else Color(.8, .9, .75, .35)
	q.material = m
	p.mesh = q
	p.layers = bit(ep)
	radice.add_child(p)

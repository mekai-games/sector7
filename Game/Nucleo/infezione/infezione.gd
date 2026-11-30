extends RefCounted
## L'infezione della specie: la carne che la creatura lascia dove si annida. Costruttori comuni a torre,
## deposito e città (texture da Game/Fase1/strumenti/genera_infezione.py, shader in questa cartella):
##   chiazza    biomassa posata su pavimento, parete o soffitto: carne scura e bagnata al centro, filamenti
##              chiari di micelio ai bordi; si gonfia e respira
##   vene       vene che si diramano sul muro, piatte (`chiazza(..., true)`) o in rilievo (`vena`)
##   sacca      organo: sacca di carne mezza affondata nella superficie, pulsa
##   organo     grappolo di sacche con vene che partono in tutte le direzioni
##   filamenti  fili di carne che pendono dal soffitto e oscillano appena
##   uovo       uovo.gd: trema, si rompe se colpito, dentro un embrione di Nidiata
##   nido       chiazze, uova, organi sui muri, filamenti: tutto insieme
##   contagia   le piante vicine a un organo si ammalano (foglie brune, corteccia scura e bagnata) e la
##              carne sale sul tronco a spirale
##   resina     la colata del nido su muri e soffitti: resina quasi nera a costoloni, cola in basso
##   costole    tubi di resina lungo uno spigolo (muro-pavimento, muro-soffitto)
##   funghi     crescita fungina ocra con mensole vere che sporgono dal muro
##   pustole    vesciche che pulsano con un barlume ambra (si vedono appena nel buio)
##   spore      polvere di spore sospesa in un volume (si vede nella luce della torcia)
##   tana       una zona grande e fitta: biomassa, resina, pustole e centinaia di fili sottili che escono e si
##              muovono; sul pavimento rallenta chi ci cammina (giocatore.gd), vicino a un muro sale anche lì;
##              dal soffitto i fili pendono
##   diffondi   tutto questo sparso a caso in un volume (un piano, un capannone), con una densità:
##              pavimenti, muri e soffitti trovati con dei raggi, lontano da porte e da cose da usare
##
##   var inf := INFEZIONE.new(livello, radice, epoca)   # epoca: -1 comune (torre), 1 = Dopo
##   inf.nido(centro, 1.6, 5, [[punto_muro, normale_muro]], quota_soffitto)

const CARTELLA := "res://Game/Nucleo/infezione/texture/"
const UOVO := preload("res://Game/Nucleo/infezione/uovo.gd")
const CARNE := preload("res://Game/Nucleo/infezione/carne.gdshader")
const CHIAZZA := preload("res://Game/Nucleo/infezione/chiazza.gdshader")
const PUSTOLA := preload("res://Game/Nucleo/infezione/pustola.gdshader")
const FILAMENTO := preload("res://Game/Nucleo/infezione/filamento.gdshader")
const L_GIOCATORE := 32
static var _filo: ArrayMesh
## Strati di collisione di porte e di cose da usare (livello_base / giocatore): l'infezione li evita.
const L_PORTE := 1024
const L_USABILI := 16 | 64 | 128
## Tinta delle foglie malate (lo shader del vento delle foglie ha `tint`) e della corteccia.
const FOGLIE_MALATE := Color(.38, .24, .16)
const CORTECCIA_MALATA := Color(.42, .24, .2)

var liv: Node
var radice: Node3D
var ep := -1
var rng := RandomNumberGenerator.new()
var uova: Array[StaticBody3D] = []
var _biomassa: ShaderMaterial
var _vene: ShaderMaterial
var _carne: ShaderMaterial
var _tubo: ShaderMaterial
var _uovo: ShaderMaterial
var _resina: ShaderMaterial
var _fungo: ShaderMaterial
var _tubo_resina: ShaderMaterial
var _mensola: ShaderMaterial
var _pustola: ShaderMaterial
var _fili: ShaderMaterial
var _malati := {}
## Pezzi messi da `diffondi` (per le prove e per chi conta).
var pezzi := 0
## Le tane di `diffondi` sul pavimento rallentano (falso dove si deve correre: il cunicolo del 21).
var _lente := true
## Prestazioni: i pezzi (chiazze, resina, funghi, sacche, vene, pustole) a fine fotogramma si uniscono in una
## mesh sola per materiale e zona di 8 m (`_fondi`): da migliaia di oggetti da disegnare a qualche decina. Fase,
## gonfio e scala di ogni pezzo vanno nel colore dei vertici (gli shader li leggono con `da_colore`). Falso
## nelle prove che controllano i pezzi uno per uno (Game/Prove/controllo_infezione.gd).
static var fondere := OS.get_environment("INFEZIONE_UNITA") != "0"
static var _uniti := {}
var _fondibili: Array = []
var _fondi_prenotato := false
## Costruita a fette mentre si gioca (il Metro sotto la Città, Game/Metro/metro.gd): con `fetta_ms` > 0 `diffondi`
## passa al fotogramma dopo quando ha speso tanto, e i pezzi si uniscono solo con `fondi_a_fette()`, un gruppo per
## volta. A 0 (com'è di solito) tutto avviene subito, come sempre.
var fetta_ms := 0.0
var _t_fetta := 0
## Il corpo su cui si è appoggiato l'ultimo pezzo (appoggia): se poi si muove, i suoi pezzi vanno via.
var _appoggio: Object = null
var _guardia: Node
## Nomi (del corpo e dei due nodi sopra) di cose che si aprono o si spostano: lì niente infezione.
## (Anche le collisioni senza niente di visibile, `-colonly` dei modelli: la carne resterebbe nell'aria.)
const MOBILI := ["porta", "door", "anta", "serrand", "shutter", "gate", "cancell", "lastra", "botola", "hatch",
		"portell", "sportell", "leva", "grata", "paratoia", "sluice", "tenda", "curtain", "teca", "vetro", "glass",
		"colonly", "flood", "allag", "carrozz", "treno", "train", "wagon", "metro_car", "car_after", "car_before", "vehicle", "veicol", "camion", "truck"]


func _init(livello: Node, genitore: Node3D, epoca := -1, seme := 731) -> void:
	liv = livello
	radice = genitore
	ep = epoca
	rng.seed = seme
	_biomassa = _chiazza_mat("biomassa", .1, .4)
	_biomassa.set_shader_parameter("specolare", .45)
	_vene = _chiazza_mat("vene", .012, .3)
	_resina = _chiazza_mat("resina", .17, .45)
	_resina.set_shader_parameter("respiro", .04)
	_resina.set_shader_parameter("specolare", .45)
	# Scura e bruna: liscia com'era rifletteva tutto e sembrava un lenzuolo grigio.
	_resina.set_shader_parameter("tinta", Color(.7, .62, .55))
	_fungo = _chiazza_mat("fungo", .09, .0)
	_fungo.set_shader_parameter("respiro", 0.0)
	_fungo.set_shader_parameter("specolare", .3)
	_fungo.set_shader_parameter("traslucido", .45)
	_carne = _carne_mat(Vector2(1.0, 1.0), .022)
	_tubo = _carne_mat(Vector2(1.0, 3.0), .006)
	# I tubi della resina: quasi neri, lucidissimi, fermi.
	_tubo_resina = _carne_mat(Vector2(1.0, 5.0), .0015)
	_tubo_resina.set_shader_parameter("tinta", Color(.32, .3, .3))
	_tubo_resina.set_shader_parameter("bagnato", .92)
	# Le mensole dei funghi: la membrana delle uova tinta d'ocra, asciutta, la luce passa dal bordo.
	_mensola = _carne_mat(Vector2(3.0, 1.0), 0.0)
	_mensola.set_shader_parameter("colore", load(CARTELLA + "lamelle.png"))
	_mensola.set_shader_parameter("normale", load(CARTELLA + "lamelle_n.png"))
	_mensola.set_shader_parameter("orm", load(CARTELLA + "lamelle_orm.png"))
	_mensola.set_shader_parameter("bagnato", .0)
	_pustola = ShaderMaterial.new()
	_pustola.shader = PUSTOLA
	_fili = ShaderMaterial.new()
	_fili.shader = FILAMENTO
	_uovo = UOVO.materiale(CARTELLA)


func _chiazza_mat(nome: String, spessore: float, bagnato: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = CHIAZZA
	m.set_shader_parameter("colore", load(CARTELLA + nome + ".png"))
	m.set_shader_parameter("normale", load(CARTELLA + nome + "_n.png"))
	m.set_shader_parameter("orm", load(CARTELLA + nome + "_orm.png"))
	m.set_shader_parameter("spessore", spessore)
	m.set_shader_parameter("bagnato", bagnato)
	return m


func _carne_mat(scala: Vector2, pulsazione: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = CARNE
	m.set_shader_parameter("colore", load(CARTELLA + "carne.png"))
	m.set_shader_parameter("normale", load(CARTELLA + "carne_n.png"))
	m.set_shader_parameter("orm", load(CARTELLA + "carne_orm.png"))
	m.set_shader_parameter("scala_uv", scala)
	m.set_shader_parameter("pulsazione", pulsazione)
	m.set_shader_parameter("ritmo", .45)
	return m


## Base con Y lungo `n` (le mesh piane e le sacche guardano fuori dalla superficie).
func _base(n: Vector3, giro := 0.0) -> Basis:
	n = n.normalized()
	var su := Vector3.FORWARD if absf(n.y) > .9 else Vector3.UP
	var x := su.cross(n).normalized()
	var z := x.cross(n).normalized()
	return Basis(x, n, z) * Basis(Vector3.UP, giro)


## La superficie vera vicino a `p` lungo `n` (muri con spessore, pavimenti rialzati, mobili): un raggio da
## fuori verso dentro. Torna [punto, normale]; se non trova niente, quelli dati. Serve la fisica pronta
## (chi semina aspetta un paio di frame di fisica dopo aver costruito).
func appoggia(p: Vector3, n: Vector3, cerca := .6) -> Array:
	n = n.normalized()
	var mondo := radice.get_world_3d()
	if mondo == null:
		return [p, n]
	var maschera := 1
	if ep >= 0 and liv.get("L_EPOCA") != null:
		maschera |= int(liv.L_EPOCA[ep])
	var q := PhysicsRayQueryParameters3D.create(p + n * cerca, p - n * cerca, maschera)
	var colpo := mondo.direct_space_state.intersect_ray(q)
	if colpo.is_empty() or (colpo.normal as Vector3).dot(n) < .6:
		_appoggio = null
		return [p, n]
	# Una porta, un'anta, una serranda non reggono niente: chi appoggia lì poi non trova `_pieno`.
	_appoggio = colpo.collider if _fermo(colpo.collider) else null
	return [colpo.position, colpo.normal]


## Quota del soffitto sopra `p` (INF se non c'è niente entro 8 m).
func soffitto(p: Vector3) -> float:
	var mondo := radice.get_world_3d()
	if mondo == null:
		return INF
	var maschera := 1
	if ep >= 0 and liv.get("L_EPOCA") != null:
		maschera |= int(liv.L_EPOCA[ep])
	var colpo := mondo.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, .3, 0), p + Vector3(0, 8.0, 0), maschera))
	return INF if colpo.is_empty() else (colpo.position as Vector3).y


func _metti(nodo: Node3D, t: Transform3D) -> void:
	radice.add_child(nodo)
	nodo.global_transform = t
	if liv.has_method("_strato"):
		liv._strato(nodo, ep)
	if _appoggio is Node3D and is_instance_valid(_appoggio):
		if _guardia == null or not is_instance_valid(_guardia):
			_guardia = Guardia.new()
			_guardia.name = "GuardiaInfezione"
			radice.add_child(_guardia)
		_guardia.segui(nodo, _appoggio)
	if fondere and nodo is MeshInstance3D:
		var tipo := _tipo_fondibile((nodo as MeshInstance3D).material_override)
		if tipo != "":
			_fondibili.append([nodo, tipo])
			if not _fondi_prenotato and fetta_ms <= 0.0:
				_fondi_prenotato = true
				_fondi.call_deferred()


func _tipo_fondibile(m: Material) -> String:
	if m == null:
		return ""
	if m in [_biomassa, _vene, _resina, _fungo]:
		return "chiazza"
	if m in [_carne, _tubo, _tubo_resina, _mensola]:
		return "carne"
	if m == _pustola:
		return "pustola"
	return ""


## Unisce i pezzi messi da questo fotogramma: per materiale, strato e zona (8 x 4 x 8 m) una mesh sola.
func _fondi() -> void:
	var gruppi := _gruppi_da_fondere()
	var inversa := radice.global_transform.affine_inverse() if gruppi.size() > 0 else Transform3D.IDENTITY
	for chiave in gruppi:
		_unisci(gruppi[chiave], inversa)


## Come `_fondi`, un gruppo per volta senza superare `fetta_ms` per fotogramma (vedi `fetta_ms`).
func fondi_a_fette() -> void:
	var gruppi := _gruppi_da_fondere()
	if gruppi.is_empty():
		return
	var inversa := radice.global_transform.affine_inverse()
	var inizio := Time.get_ticks_usec()
	for chiave in gruppi:
		# I gruppi grandi (centinaia di filamenti nella stessa zona) a lotti: una mesh per lotto, ognuna in un
		# fotogramma suo (un lotto da 8 pezzi costa circa 10 ms; 361 pezzi insieme erano 380 ms).
		var tutti: Array = gruppi[chiave]
		for da in range(0, tutti.size(), LOTTO_A_FETTE):
			if fetta_ms > 0.0 and Time.get_ticks_usec() - inizio > fetta_ms * 1000.0:
				await radice.get_tree().process_frame
				inizio = Time.get_ticks_usec()
			if is_instance_valid(radice) and radice.is_inside_tree():
				_unisci(tutti.slice(da, da + LOTTO_A_FETTE), inversa)


const LOTTO_A_FETTE := 8


func _gruppi_da_fondere() -> Dictionary:
	_fondi_prenotato = false
	var lista := _fondibili
	_fondibili = []
	if radice == null or not is_instance_valid(radice) or not radice.is_inside_tree():
		return {}
	var gruppi := {}
	for v in lista:
		var nodo = v[0]
		if not is_instance_valid(nodo):
			continue
		var m := nodo as MeshInstance3D
		if not m.is_inside_tree() or not m.visible or m.mesh == null:
			continue
		var p := m.global_position
		var chiave := "%d|%d|%s|%d|%d|%d" % [m.material_override.get_instance_id(), m.layers, v[1],
				floori(p.x / 8.0), floori(p.y / 4.0), floori(p.z / 8.0)]
		if not gruppi.has(chiave):
			gruppi[chiave] = []
		(gruppi[chiave] as Array).append([m, v[1]])
	return gruppi


func _unisci(pezzi_g: Array, inversa: Transform3D) -> void:
	if pezzi_g.size() < 2:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for voce in pezzi_g:
		var m: MeshInstance3D = voce[0]
		var arr := m.mesh.surface_get_arrays(0)
		var vertici: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var fase_v: Variant = m.get_instance_shader_parameter("fase")
		var gonfio_v: Variant = m.get_instance_shader_parameter("gonfio")
		var scala := m.global_transform.basis.get_scale()
		var c := Color(fposmod(float(fase_v) if fase_v != null else 0.0, TAU) / TAU,
				clampf((float(gonfio_v) if gonfio_v != null else 1.0) * .5, 0.0, 1.0),
				clampf((scala.x + scala.y + scala.z) / 6.0, 0.0, 1.0), 1.0)
		var colori := PackedColorArray()
		colori.resize(vertici.size())
		if voce[1] == "pustola":
			# La cupola della pustola (si gonfia in alto): dalla Y del pezzo, prima di unirlo.
			for i in vertici.size():
				colori[i] = Color(c.r, c.g, c.b, smoothstep(-.2, .5, vertici[i].y))
		else:
			colori.fill(c)
		arr[Mesh.ARRAY_COLOR] = colori
		var copia := ArrayMesh.new()
		copia.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		st.append_from(copia, 0, inversa * m.global_transform)
	var unita := MeshInstance3D.new()
	unita.name = "InfezioneUnita"
	unita.mesh = st.commit()
	var primo: MeshInstance3D = pezzi_g[0][0]
	unita.material_override = _materiale_unito(primo.material_override)
	unita.layers = primo.layers
	unita.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	radice.add_child(unita)
	for voce in pezzi_g:
		(voce[0] as Node).queue_free()


static func _materiale_unito(m: Material) -> Material:
	if not _uniti.has(m):
		var copia := m.duplicate() as ShaderMaterial
		copia.set_shader_parameter("da_colore", true)
		_uniti[m] = copia
	return _uniti[m]


## Toglie i pezzi appoggiati a un corpo che si muove o sparisce (una porta che si apre, un'anta che cade):
## mai carne sospesa nel vuoto. Controlla quattro volte al secondo, solo i corpi (non i pezzi).
class Guardia extends Node:
	var supporti := {}
	var _t := 0.0

	func segui(pezzo: Node3D, supporto: Node3D) -> void:
		if not supporti.has(supporto):
			supporti[supporto] = [supporto.global_transform, []]
		(supporti[supporto][1] as Array).append(pezzo)

	func _process(dt: float) -> void:
		_t += dt
		if _t < .25:
			return
		_t = 0.0
		# (Variabili senza tipo: un supporto o un pezzo già liberato non si può assegnare a un `Object`.)
		for s in supporti.keys():
			var voce: Array = supporti[s]
			var via := not is_instance_valid(s)
			if not via:
				var ora: Transform3D = (s as Node3D).global_transform
				var prima: Transform3D = voce[0]
				via = ora.origin.distance_to(prima.origin) > .01 or not ora.basis.is_equal_approx(prima.basis)
			if via:
				for p in voce[1]:
					if is_instance_valid(p):
						(p as Node).queue_free()
				supporti.erase(s)


## Vero per un corpo fermo del mondo (muro, pavimento, soffitto, arredo fisso): non una porta, un'anta, una
## serranda, un corpo fisico o qualcosa segnato `mobile`.
func _fermo(o: Object) -> bool:
	if not o is StaticBody3D:
		return false
	if (o as CollisionObject3D).collision_layer & L_PORTE:
		return false
	var n: Node = o as Node
	for i in 6:
		if n == null or n == radice:
			break
		if n.has_meta("mobile"):
			return false
		if i < 3:
			var nome := String(n.name).to_lower()
			for parola: String in MOBILI:
				if parola in nome:
					return false
		n = n.get_parent()
	return true


## Vero se il rettangolo attorno a `c` (mezzo_x lungo b.x, mezzo_z lungo b.z) sta tutto su una superficie
## piana di normale `n`, su corpi fermi: nove punti (angoli, metà dei lati, centro), ognuno entro 5 cm dal
## piano e con la stessa normale. Niente che sporge da uno spigolo, da un muro basso o da una porta.
func _pieno(c: Vector3, n: Vector3, b: Basis, mezzo_x: float, mezzo_z: float) -> bool:
	var mondo := radice.get_world_3d()
	if mondo == null:
		return false
	var spazio := mondo.direct_space_state
	var ax := b.x.normalized()
	var az := b.z.normalized()
	for i in 3:
		for j in 3:
			var q := c + ax * mezzo_x * (i - 1) * 1.03 + az * mezzo_z * (j - 1) * 1.03
			var colpo := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(q + n * .3, q - n * .3, _maschera()))
			if colpo.is_empty() or absf(((colpo.position as Vector3) - c).dot(n)) > .05 \
					or (colpo.normal as Vector3).dot(n) < .85 or not _fermo(colpo.collider):
				return false
	return true


## Il fattore (1, .7, .5) con cui il rettangolo ci sta tutto, o 0 se nemmeno il più piccolo.
func _adatta(c: Vector3, n: Vector3, b: Basis, mezzo_x: float, mezzo_z: float) -> float:
	for f in [1.0, .7, .5]:
		if _pieno(c, n, b, mezzo_x * f, mezzo_z * f):
			return f
	return 0.0


# --- Superfici ------------------------------------------------------------------------------------

## Chiazza di biomassa (o di vene, `vene`) larga `lato` metri, posata in `p` sulla superficie di normale `n`.
func chiazza(p: Vector3, n: Vector3, lato: float, vene := false) -> MeshInstance3D:
	var a := appoggia(p, n)
	p = a[0]
	n = a[1]
	var base := _base(n, rng.randf() * TAU)
	var misura := Vector2(lato, lato * rng.randf_range(.75, 1.0))
	var f := _adatta(p, n, base, misura.x * .5, misura.y * .5)
	if f == 0.0:
		return null
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = misura * f
	pm.subdivide_width = 24
	pm.subdivide_depth = 24
	mi.mesh = pm
	mi.material_override = _vene if vene else _biomassa
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_metti(mi, Transform3D(base, p + n.normalized() * (.008 + rng.randf() * .006)))
	mi.set_instance_shader_parameter("fase", rng.randf() * TAU)
	return mi


## Sacca di carne mezza affondata nella superficie (un organo), larga `d`.
func sacca(p: Vector3, n: Vector3, d: float) -> MeshInstance3D:
	var a := appoggia(p, n)
	p = a[0]
	n = a[1]
	if not _pieno(p, n, _base(n), d * .55, d * .55):
		return null
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = .5
	s.height = 1.0
	s.radial_segments = 20
	s.rings = 12
	mi.mesh = s
	mi.material_override = _carne
	var forma := Basis.from_scale(Vector3(d * rng.randf_range(.8, 1.15), d * rng.randf_range(.55, .85), d * rng.randf_range(.8, 1.1)))
	var t := Transform3D(_base(n, rng.randf() * TAU) * forma, p + n.normalized() * d * .18)
	_metti(mi, t)
	mi.set_instance_shader_parameter("fase", rng.randf() * TAU)
	return mi


## Tubo di carne lungo `punti`, raggio da `r0` a `r1` (vene in rilievo, tentacoli, fili).
func tubo(punti: Array, r0: float, r1: float, lati := 7, mat: Material = null) -> MeshInstance3D:
	if punti.size() < 2:
		return null
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lunghezza := 0.0
	var su := Vector3.UP
	var anelli: Array = []
	for i in punti.size():
		var a: Vector3 = punti[maxi(i - 1, 0)]
		var b: Vector3 = punti[mini(i + 1, punti.size() - 1)]
		var t := (b - a).normalized()
		if absf(t.dot(su)) > .95:
			su = Vector3.RIGHT
		var x := t.cross(su).normalized()
		var y := x.cross(t).normalized()
		su = y
		if i > 0:
			lunghezza += (punti[i] as Vector3).distance_to(punti[i - 1])
		var r := lerpf(r0, r1, float(i) / (punti.size() - 1)) * (1.0 + rng.randf_range(-.12, .12))
		anelli.append([punti[i], x, y, r, lunghezza])
	for i in anelli.size():
		var an: Array = anelli[i]
		for k in lati + 1:
			var ang := TAU * k / lati
			var dir: Vector3 = an[1] * cos(ang) + an[2] * sin(ang)
			st.set_uv(Vector2(float(k) / lati, an[4] * 1.6))
			st.set_normal(dir)
			st.add_vertex(an[0] + dir * an[3])
	for i in anelli.size() - 1:
		for k in lati:
			var a := i * (lati + 1) + k
			var b := a + lati + 1
			st.add_index(a)
			st.add_index(b)
			st.add_index(a + 1)
			st.add_index(a + 1)
			st.add_index(b)
			st.add_index(b + 1)
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat if mat else _tubo
	_metti(mi, Transform3D.IDENTITY)
	mi.set_instance_shader_parameter("fase", rng.randf() * TAU)
	return mi


## Vena in rilievo che serpeggia sulla superficie da `da` verso `verso` per `lunghezza` metri.
func vena(da: Vector3, n: Vector3, verso: Vector3, lunghezza: float, r := .03) -> MeshInstance3D:
	var a := appoggia(da, n)
	da = a[0]
	n = (a[1] as Vector3).normalized()
	verso = (verso - n * verso.dot(n)).normalized()
	var lato := n.cross(verso).normalized()
	var punti: Array = []
	var passi := maxi(int(lunghezza / .12), 3)
	var ondula := rng.randf() * TAU
	var p := da
	var spazio := radice.get_world_3d().direct_space_state
	for i in passi + 1:
		var f := float(i) / passi
		var q: Vector3 = p + lato * sin(f * 7.0 + ondula) * .08 * f
		# Dove la superficie finisce (spigolo, porta, vuoto) la vena si ferma: niente tubi nell'aria.
		var sotto := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(q + n * .2, q - n * .2, _maschera()))
		if sotto.is_empty() or absf(((sotto.position as Vector3) - da).dot(n)) > .05 or not _fermo(sotto.collider):
			break
		punti.append(q + n * r * .45)
		verso = (verso + lato * rng.randf_range(-.25, .25)).normalized()
		p += verso * lunghezza / passi
	if punti.size() < 3:
		return null
	return tubo(punti, r, r * .25)


## Organo: grappolo di sacche sulla superficie, con vene in rilievo e piatte tutto attorno.
func organo(p: Vector3, n: Vector3, d := .45) -> void:
	var a := appoggia(p, n)
	p = a[0]
	n = (a[1] as Vector3).normalized()
	var b := _base(n)
	if not _pieno(p, n, b, d * .9, d * .9):
		return
	chiazza(p, n, d * 3.4)
	sacca(p, n, d)
	for k in rng.randi_range(2, 4):
		var off := (b.x * rng.randf_range(-1, 1) + b.z * rng.randf_range(-1, 1)).normalized() * d * rng.randf_range(.45, .8)
		sacca(p + off, n, d * rng.randf_range(.35, .6))
	for k in rng.randi_range(4, 7):
		var ang := rng.randf() * TAU
		var verso := b.x * cos(ang) + b.z * sin(ang)
		vena(p + verso * d * .3, n, verso, rng.randf_range(.8, 2.2), rng.randf_range(.018, .04))
	chiazza(p + (b.x * rng.randf_range(-1, 1) + b.z * rng.randf_range(-1, 1)) * d, n, d * 4.5, true)


## Fili di carne che pendono dal soffitto (quota `y_soffitto`) attorno a `p`.
func filamenti(p: Vector3, y_soffitto: float, quanti := 5, lunghezza := 1.2) -> void:
	for k in quanti:
		var da := Vector3(p.x + rng.randf_range(-.6, .6), y_soffitto - .01, p.z + rng.randf_range(-.6, .6))
		var l := lunghezza * rng.randf_range(.5, 1.2)
		var punti: Array = []
		var deriva := Vector3(rng.randf_range(-.1, .1), 0, rng.randf_range(-.1, .1))
		for i in 7:
			var f := i / 6.0
			punti.append(da + Vector3(0, -l * f, 0) + deriva * f * f)
		tubo(punti, rng.randf_range(.015, .03), .004, 5)
		if rng.randf() < .4:
			sacca(punti[-1] + Vector3(0, .03, 0), Vector3.DOWN, rng.randf_range(.05, .09))
	chiazza(Vector3(p.x, y_soffitto, p.z), Vector3.DOWN, 1.6)


# --- Il nido: resina, funghi, pustole, spore ---------------------------------------------------------

## Colata di resina del nido su muro o soffitto, larga `lato` e alta `alto`: sui muri cola verso il basso.
func resina(p: Vector3, n: Vector3, lato: float, alto: float) -> MeshInstance3D:
	var a := appoggia(p, n)
	p = a[0]
	n = (a[1] as Vector3).normalized()
	# Sui muri la texture cola in basso (Z locale in giù): niente giro a caso.
	var giro := 0.0 if absf(n.y) < .5 else rng.randf() * TAU
	var base := _base(n, giro)
	var f := _adatta(p, n, base, lato * .5, alto * .5)
	if f == 0.0:
		return null
	lato *= f
	alto *= f
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(lato, alto)
	pm.subdivide_width = clampi(int(lato * 14.0), 12, 40)
	pm.subdivide_depth = clampi(int(alto * 14.0), 12, 40)
	mi.mesh = pm
	mi.material_override = _resina
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_metti(mi, Transform3D(base, p + n * (.01 + rng.randf() * .006)))
	mi.set_instance_shader_parameter("fase", rng.randf() * TAU)
	mi.set_instance_shader_parameter("gonfio", clampf((lato + alto) * .35, .6, 1.5))
	return mi


## Tubi di resina lungo uno spigolo, da `a` a `b`, appoggiati alla superficie di normale `n`.
func costole(a: Vector3, b: Vector3, n: Vector3, quante := 3) -> void:
	n = n.normalized()
	var spazio := radice.get_world_3d().direct_space_state
	for q: Vector3 in [a, b, (a + b) * .5]:
		var sotto := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(q + n * .25, q - n * .25, _maschera()))
		if sotto.is_empty() or not _fermo(sotto.collider):
			return
	var lungo := (b - a)
	var dir := lungo.normalized()
	var lato := n.cross(dir).normalized()
	for k in quante:
		var scosta := lato * (k - (quante - 1) * .5) * rng.randf_range(.06, .1)
		var r := rng.randf_range(.025, .055)
		var punti: Array = []
		var passi := maxi(int(lungo.length() / .15), 3)
		var ondula := rng.randf() * TAU
		for i in passi + 1:
			var f := float(i) / passi
			punti.append(a + lungo * f + scosta + n * r * .7 + lato * sin(f * 9.0 + ondula) * .03)
		tubo(punti, r, r * rng.randf_range(.6, 1.0), 8, _tubo_resina)


## Crescita fungina su muro o pavimento, larga `lato`; sui muri qualche mensola vera sporge.
func funghi(p: Vector3, n: Vector3, lato: float) -> void:
	var a := appoggia(p, n)
	p = a[0]
	n = (a[1] as Vector3).normalized()
	var giro := 0.0 if absf(n.y) < .5 else rng.randf() * TAU
	var base := _base(n, giro)
	var misura := Vector2(lato, lato * rng.randf_range(.8, 1.1))
	var f := _adatta(p, n, base, misura.x * .5, misura.y * .5)
	if f == 0.0:
		return
	lato *= f
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = misura * f
	pm.subdivide_width = 24
	pm.subdivide_depth = 24
	mi.mesh = pm
	mi.material_override = _fungo
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_metti(mi, Transform3D(base, p + n * (.012 + rng.randf() * .006)))
	mi.set_instance_shader_parameter("fase", rng.randf() * TAU)
	mi.set_instance_shader_parameter("gonfio", clampf(lato, .6, 1.4))
	if absf(n.y) > .5:
		return
	var lungo := n.cross(Vector3.UP).normalized()
	for k in rng.randi_range(3, 7):
		var q := p + lungo * rng.randf_range(-.35, .35) * lato + Vector3.UP * rng.randf_range(-.35, .3) * lato
		_mensola_fungo(q, n, rng.randf_range(.07, .16) * clampf(lato, .7, 1.6))


func _mensola_fungo(p: Vector3, n: Vector3, r: float) -> void:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = .5
	s.height = .5
	s.is_hemisphere = true
	s.radial_segments = 14
	s.rings = 5
	mi.mesh = s
	mi.material_override = _mensola
	# Schiacciate e sotto la torcia facevano ombra su se stesse a bande (strisce bianche e nere).
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lungo := n.cross(Vector3.UP).normalized()
	var b := Basis(lungo, Vector3.UP, n) * Basis(Vector3.UP, rng.randf_range(-.2, .2)) * Basis(Vector3.RIGHT, rng.randf_range(-.12, .05))
	b = b * Basis.from_scale(Vector3(r * 2.0, r * .55, r * 1.3))
	_metti(mi, Transform3D(b, p + n * r * .25))
	mi.set_instance_shader_parameter("fase", rng.randf() * TAU)


## Grappolo di `quante` pustole attorno a `p` sulla superficie di normale `n`.
func pustole(p: Vector3, n: Vector3, quante := 6, r := .04) -> void:
	var a := appoggia(p, n)
	p = a[0]
	n = (a[1] as Vector3).normalized()
	var b := _base(n)
	if not _pieno(p, n, b, .2, .2):
		return
	for k in quante:
		var off := (b.x * rng.randf_range(-1, 1) + b.z * rng.randf_range(-1, 1)) * .16
		var rr := r * rng.randf_range(.55, 1.4)
		var mi := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = .5
		s.height = 1.0
		s.radial_segments = 10
		s.rings = 6
		mi.mesh = s
		mi.material_override = _pustola
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_metti(mi, Transform3D(_base(n) * Basis.from_scale(Vector3(rr * 2.0, rr * 1.4, rr * 2.0)), p + off + n * rr * .35))
		mi.set_instance_shader_parameter("fase", rng.randf() * TAU)


## Spore sospese nel volume `vol`: punti chiari che salgono e scendono piano, visibili nella luce.
func spore(vol: AABB, quante := 70) -> GPUParticles3D:
	var pa := GPUParticles3D.new()
	pa.amount = quante
	pa.lifetime = 9.0
	pa.preprocess = 9.0
	pa.explosiveness = 0.0
	pa.randomness = 1.0
	pa.visibility_aabb = AABB(-vol.size * .5 - Vector3.ONE, vol.size + Vector3.ONE * 2.0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = vol.size * .5
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 180.0
	pm.initial_velocity_min = .01
	pm.initial_velocity_max = .06
	pm.gravity = Vector3(0, -.006, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = .4
	pm.turbulence_noise_scale = 3.0
	pm.turbulence_influence_min = .02
	pm.turbulence_influence_max = .06
	pm.scale_min = .5
	pm.scale_max = 1.4
	var alfa := Curve.new()
	alfa.add_point(Vector2(0, 0))
	alfa.add_point(Vector2(.2, 1))
	alfa.add_point(Vector2(.8, 1))
	alfa.add_point(Vector2(1, 0))
	var ct := CurveTexture.new()
	ct.curve = alfa
	pm.alpha_curve = ct
	pa.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(.014, .014)
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(.62, .52, .36, .55)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.disable_receive_shadows = true
	q.material = m
	pa.draw_pass_1 = q
	pa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_metti(pa, Transform3D(Basis(), vol.get_center()))
	return pa


# --- Tane: le zone grandi con i fili ------------------------------------------------------------------

## Una tana in `p` sulla superficie di normale `n`, larga `raggio`: biomassa fitta, resina, pustole e
## centinaia di fili sottili che escono e si muovono. Sul pavimento (`rallenta`) chi ci cammina affonda e
## va piano. `muro`: dal pavimento (o dal soffitto) sale anche sul muro più vicino, se c'è.
func tana(p: Vector3, n: Vector3, raggio: float, rallenta := true, muro := true) -> void:
	var a := appoggia(p, n)
	if _appoggio == null:
		return
	p = a[0]
	n = (a[1] as Vector3).normalized()
	var b := _base(n)
	chiazza(p, n, raggio * 2.1)
	for k in 4:
		var off := (b.x * rng.randf_range(-1, 1) + b.z * rng.randf_range(-1, 1)).normalized() * raggio * rng.randf_range(.5, .9)
		chiazza(p + off, n, raggio * rng.randf_range(.9, 1.4))
	if rng.randf() < .6:
		resina(p + b.x * raggio * .3, n, raggio * 1.3, raggio * 1.3)
	pustole(p + b.z * raggio * .4, n, rng.randi_range(4, 9))
	var quanti := int(clampf(raggio * raggio * 120.0, 90.0, 650.0))
	filamenti_tana(p, n, raggio, quanti)
	if rallenta and n.y > .7:
		_zona_lenta(p, raggio * .95)
	if not muro or absf(n.y) < .7:
		return
	# Sale sul muro vicino (dal pavimento) o ci scende (dal soffitto).
	var mondo := radice.get_world_3d()
	if mondo == null:
		return
	var spazio := mondo.direct_space_state
	var quota := .6 if n.y > 0 else -.6
	for dir: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		var da := p + Vector3(0, quota, 0)
		var colpo := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(da, da + dir * raggio * 1.3, _maschera()))
		if colpo.is_empty() or absf((colpo.normal as Vector3).y) > .3:
			continue
		var q: Vector3 = colpo.position
		var nm: Vector3 = colpo.normal
		var centro := Vector3(q.x, p.y + (1.0 if n.y > 0 else -1.0), q.z)
		resina(centro, nm, raggio * 1.6, 2.1)
		filamenti_tana(centro, nm, raggio * .8, quanti / 2)
		break


## `quanti` fili sottili attorno a `p` (entro `raggio`) sulla superficie di normale `n`: dal pavimento
## salgono, dai muri sporgono e piegano giù, dal soffitto pendono. Una sola MultiMesh.
func filamenti_tana(p: Vector3, n: Vector3, raggio: float, quanti: int) -> MultiMeshInstance3D:
	n = n.normalized()
	var b := _base(n)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _mesh_filo()
	mm.instance_count = quanti
	var spazio := radice.get_world_3d().direct_space_state
	var messi := 0
	for i in quanti:
		var r := raggio * sqrt(rng.randf())
		var ang := rng.randf() * TAU
		var off := (b.x * cos(ang) + b.z * sin(ang)) * r
		# Il filo nasce dove c'è la superficie della tana: oltre uno spigolo o su una porta no.
		var radice_filo := p + off
		var sotto := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(radice_filo + n * .2, radice_filo - n * .2, _maschera()))
		if sotto.is_empty() or absf(((sotto.position as Vector3) - p).dot(n)) > .06 or not _fermo(sotto.collider):
			continue
		var caso := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))
		var dir: Vector3
		var lungo := rng.randf_range(.12, .5) * (1.0 - r / raggio * .55)
		if n.y < -.7:
			dir = (Vector3.DOWN + caso * .18).normalized()
			lungo *= 2.4
		elif n.y < .7:
			dir = (n * .7 + Vector3.DOWN * .45 + caso * .3).normalized()
			lungo *= 1.3
		else:
			dir = (n + caso * .45).normalized()
		var x := dir.cross(Vector3.FORWARD if absf(dir.z) < .9 else Vector3.RIGHT).normalized()
		var z := x.cross(dir)
		mm.set_instance_transform(messi, Transform3D(Basis(x, dir * lungo, z), p + off + n * .01))
		mm.set_instance_custom_data(messi, Color(rng.randf(), rng.randf(), 0, 0))
		messi += 1
	mm.visible_instance_count = messi
	if messi == 0:
		return null
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _fili
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_metti(mmi, Transform3D.IDENTITY)
	return mmi


## Un filo: tubicino a quattro lati, da 5,5 mm alla radice a 1 mm in punta, alto 1 (la scala dell'istanza
## dà la lunghezza).
func _mesh_filo() -> ArrayMesh:
	if _filo:
		return _filo
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lati := 4
	var anelli := 6
	for i in anelli + 1:
		var f := float(i) / anelli
		var r := lerpf(.0055, .001, f)
		for k in lati + 1:
			var a := TAU * k / lati
			st.set_normal(Vector3(cos(a), 0, sin(a)))
			st.set_uv(Vector2(float(k) / lati, f))
			st.add_vertex(Vector3(cos(a) * r, f, sin(a) * r))
	for i in anelli:
		for k in lati:
			var a := i * (lati + 1) + k
			var c := a + lati + 1
			st.add_index(a)
			st.add_index(c)
			st.add_index(a + 1)
			st.add_index(a + 1)
			st.add_index(c)
			st.add_index(c + 1)
	_filo = st.commit()
	return _filo


## L'area che rallenta il giocatore (giocatore.gd: entra_tana / esce_tana), nell'epoca della tana.
func _zona_lenta(p: Vector3, raggio: float) -> void:
	var area := Area3D.new()
	area.name = "TanaLenta"
	area.collision_layer = 0
	area.collision_mask = L_GIOCATORE
	area.monitorable = false
	var f := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = raggio
	cil.height = 1.2
	f.shape = cil
	f.position = Vector3(0, .6, 0)
	area.add_child(f)
	radice.add_child(area)
	area.global_position = p
	var e := ep
	area.body_entered.connect(func(corpo: Node) -> void:
		if corpo.has_method("entra_tana"):
			corpo.entra_tana(area, e))
	area.body_exited.connect(func(corpo: Node) -> void:
		if corpo.has_method("esce_tana"):
			corpo.esce_tana(area))


# --- Diffusione --------------------------------------------------------------------------------------

## L'infezione sparsa nel volume `vol` (un piano, una stanza, un capannone): da punti a caso nell'aria,
## raggi verso pavimento, muri e soffitto; dove colpiscono una superficie abbastanza larga e lontana da porte
## e da cose da usare, un pezzo. `densita` = pezzi per m² di pianta: .015 un segno, .05 preso, .1 tana.
## `evita`: [[centro, raggio]] in più da lasciare puliti. Niente collisioni: si cammina attraverso.
func diffondi(vol: AABB, densita: float, evita: Array = [], lente := true) -> int:
	_lente = lente
	var mondo := radice.get_world_3d()
	if mondo == null:
		return 0
	var spazio := mondo.direct_space_state
	var maschera := _maschera()
	var voluti := int(round(vol.size.x * vol.size.z * densita))
	var fatti := 0
	var prove := 0
	var dirs := [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]
	var dentro := vol.grow(.35)
	_t_fetta = Time.get_ticks_usec()
	while fatti < voluti and prove < voluti * 14 + 20:
		prove += 1
		if fetta_ms > 0.0 and Time.get_ticks_usec() - _t_fetta > fetta_ms * 1000.0:
			await radice.get_tree().process_frame
			if not is_instance_valid(radice) or not radice.is_inside_tree():
				return fatti
			spazio = radice.get_world_3d().direct_space_state
			_t_fetta = Time.get_ticks_usec()
		var p := vol.position + Vector3(rng.randf() * vol.size.x, rng.randf_range(.45, maxf(vol.size.y - .45, .5)), rng.randf() * vol.size.z)
		var qp := PhysicsPointQueryParameters3D.new()
		qp.position = p
		qp.collision_mask = maschera
		if not spazio.intersect_point(qp, 1).is_empty():
			continue
		var r := rng.randf()
		var dir: Vector3 = Vector3.DOWN if r < .36 else (Vector3.UP if r < .52 else dirs[rng.randi() % 4])
		var colpo := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + dir * 6.0, maschera))
		if colpo.is_empty():
			continue
		var q: Vector3 = colpo.position
		var n: Vector3 = (colpo.normal as Vector3).normalized()
		if not dentro.has_point(q) or not _fermo(colpo.collider) or _vietato(spazio, q, evita):
			continue
		var forza := clampf(densita / .1, .15, 1.0)
		if n.y > .75:
			if not _pezzo_pavimento(q, n, forza):
				continue
		elif n.y < -.75:
			if not _pezzo_soffitto(q, n, forza, vol):
				continue
		elif absf(n.y) < .25:
			if not _pezzo_muro(q, n, forza, vol):
				continue
		else:
			continue
		fatti += 1
	pezzi += fatti
	if densita >= .045 and vol.size.y > 1.5:
		spore(AABB(vol.position + Vector3(0, .2, 0), vol.size - Vector3(0, .4, 0)), clampi(int(vol.size.x * vol.size.z * densita * 3.0), 40, 220))
	return fatti


func _maschera() -> int:
	var m := 1
	if ep >= 0 and liv.get("L_EPOCA") != null:
		m |= int(liv.L_EPOCA[ep])
	return m


## Sopra una porta (0,55 m), vicino a una cosa da usare (0,7 m) o a un punto di `evita`: lì niente.
func _vietato(spazio: PhysicsDirectSpaceState3D, q: Vector3, evita: Array) -> bool:
	for e: Array in evita:
		if q.distance_to(e[0]) < float(e[1]):
			return true
	var sfera := SphereShape3D.new()
	sfera.radius = .7
	var qs := PhysicsShapeQueryParameters3D.new()
	qs.shape = sfera
	qs.transform = Transform3D(Basis(), q)
	qs.collide_with_areas = true
	qs.collide_with_bodies = false
	qs.collision_mask = L_USABILI
	if not spazio.intersect_shape(qs, 1).is_empty():
		return true
	sfera.radius = .55
	qs.collide_with_areas = false
	qs.collide_with_bodies = true
	qs.collision_mask = L_PORTE
	return not spazio.intersect_shape(qs, 1).is_empty()


## Quanto è larga la superficie piana attorno a `q` (fino a `voluto`): i quattro angoli devono stare sullo
## stesso piano. Così le chiazze non pendono nel vuoto da uno spigolo o da un tavolo.
func _larghezza(q: Vector3, n: Vector3, voluto: float) -> float:
	var mondo := radice.get_world_3d()
	var spazio := mondo.direct_space_state
	var b := _base(n)
	var lato := voluto
	for tentativo in 3:
		var ok := true
		for k in 4:
			var off := (b.x * (1.0 if k % 2 == 0 else -1.0) + b.z * (1.0 if k < 2 else -1.0)) * lato * .38
			var da := q + off + n * .25
			var colpo := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(da, da - n * .45, _maschera()))
			if colpo.is_empty() or absf(((colpo.position as Vector3) - q).dot(n)) > .06:
				ok = false
				break
		if ok:
			return lato
		lato *= .6
	return 0.0


func _pezzo_pavimento(q: Vector3, n: Vector3, forza: float) -> bool:
	var lato := _larghezza(q, n, rng.randf_range(.9, 2.4) * lerpf(.8, 1.3, forza))
	if lato < .5:
		return false
	var r := rng.randf()
	if r < .1 + .08 * forza and lato >= 1.0:
		tana(q, n, rng.randf_range(1.0, 1.9) * lerpf(.9, 1.25, forza), _lente)
	elif r < .42:
		chiazza(q, n, lato)
		if rng.randf() < .35 * forza:
			pustole(q, n, rng.randi_range(3, 7))
	elif r < .64:
		funghi(q, n, lato * .8)
	elif r < .82:
		chiazza(q, n, lato * 1.2, true)
	else:
		chiazza(q, n, lato * .9)
		for k in rng.randi_range(2, 4):
			var ang := rng.randf() * TAU
			vena(q, n, Vector3(cos(ang), 0, sin(ang)), rng.randf_range(.6, 1.6), rng.randf_range(.018, .035))
	return true


func _pezzo_muro(q: Vector3, n: Vector3, forza: float, vol: AABB) -> bool:
	var lato := _larghezza(q, n, rng.randf_range(.9, 2.0) * lerpf(.8, 1.25, forza))
	if lato < .5:
		return false
	var r := rng.randf()
	if r < .08 + .06 * forza:
		# Fili che escono dal muro, sopra una colata.
		var centro_f := Vector3(q.x, vol.position.y + rng.randf_range(.9, 1.6), q.z)
		resina(centro_f, n, lato * 1.2, 2.0)
		filamenti_tana(centro_f, n, lato * .55, int(clampf(lato * lato * 70.0, 50.0, 260.0)))
	elif r < .34:
		# Resina: parte dal pavimento e sale (le colate più grandi negli angoli bassi).
		var basso := vol.position.y
		var alto := rng.randf_range(1.1, 2.4)
		var centro := Vector3(q.x, basso + alto * .5 + .02, q.z)
		resina(centro, n, lato, alto)
		if rng.randf() < .5:
			var lungo := n.cross(Vector3.UP).normalized()
			costole(Vector3(q.x, basso + .02, q.z) - lungo * lato * .45, Vector3(q.x, basso + .02, q.z) + lungo * lato * .45, n, rng.randi_range(2, 4))
		if rng.randf() < .3 * forza:
			pustole(centro + Vector3(0, rng.randf_range(-.3, .3), 0), n, rng.randi_range(3, 6))
	elif r < .58:
		funghi(q, n, lato)
	elif r < .74:
		chiazza(q, n, lato * 1.3, true)
		for k in rng.randi_range(1, 3):
			var su := Vector3(rng.randf_range(-.5, .5), 1, 0).normalized()
			vena(q, n, su if rng.randf() < .6 else -su, rng.randf_range(.8, 1.8), rng.randf_range(.02, .04))
	elif r < .86 and forza > .45:
		organo(q, n, rng.randf_range(.3, .45))
	else:
		chiazza(q, n, lato)
		pustole(q, n, rng.randi_range(4, 8))
	return true


func _pezzo_soffitto(q: Vector3, n: Vector3, forza: float, vol: AABB) -> bool:
	var lato := _larghezza(q, n, rng.randf_range(1.0, 2.4))
	if lato < .5:
		return false
	var r := rng.randf()
	if r < .1 + .08 * forza:
		tana(q, n, rng.randf_range(.9, 1.6), false)
	elif r < .38:
		chiazza(q, n, lato)
	elif r < .66:
		var giu := minf(q.y - vol.position.y - 1.0, 1.3)
		if giu < .4:
			chiazza(q, n, lato)
		else:
			filamenti(Vector3(q.x, vol.position.y, q.z), q.y, rng.randi_range(3, 6), giu)
	elif r < .86:
		resina(q, n, lato, lato * rng.randf_range(.7, 1.1))
	else:
		chiazza(q, n, lato * .8)
		for k in rng.randi_range(2, 4):
			var off := Vector3(rng.randf_range(-.4, .4), 0, rng.randf_range(-.4, .4))
			sacca(q + off, n, rng.randf_range(.12, .22))
	return true


# --- Uova e nidi ----------------------------------------------------------------------------------

func uovo(p: Vector3, alto := .55) -> StaticBody3D:
	p = appoggia(p, Vector3.UP)[0]
	var u: StaticBody3D = UOVO.new()
	u.name = "Uovo%d" % uova.size()
	u.prepara(liv, _uovo, alto * rng.randf_range(.85, 1.15), rng.randi())
	_metti(u, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p))
	# La base di carne su cui è attaccato.
	var base := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = .5
	s.height = 1.0
	s.radial_segments = 16
	s.rings = 8
	base.mesh = s
	base.material_override = _carne
	base.scale = Vector3(alto * .95, alto * .28, alto * .95)
	base.position.y = .01
	u.add_child(base)
	base.set_instance_shader_parameter("fase", rng.randf() * TAU)
	if liv.has_method("_strato"):
		liv._strato(u, ep)
	uova.append(u)
	return u


## Nido: biomassa a terra, `n_uova` uova, organi sui muri dati ([punto, normale]) e fili dal soffitto.
func nido(centro: Vector3, raggio: float, n_uova: int, muri: Array = [], y_soffitto := INF) -> void:
	chiazza(centro, Vector3.UP, raggio * 2.4)
	for k in 2:
		var off := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized() * raggio * .7
		chiazza(centro + off, Vector3.UP, raggio * rng.randf_range(1.2, 1.7))
	var posti: Array = []
	var tentativi := 0
	while posti.size() < n_uova and tentativi < 200:
		tentativi += 1
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * raggio * .85
		var q := centro + Vector3(cos(a) * d, 0, sin(a) * d)
		# Solo sul pavimento: niente uova su davanzali, macerie o mobili.
		var appoggio: Vector3 = appoggia(q + Vector3(0, .3, 0), Vector3.UP, .5)[0]
		if absf(appoggio.y - centro.y) > .1:
			continue
		var libero := true
		for altro: Vector3 in posti:
			if altro.distance_to(q) < .42:
				libero = false
				break
		if libero:
			posti.append(q)
	for q: Vector3 in posti:
		uovo(q, rng.randf_range(.45, .62))
	for m: Array in muri:
		organo(m[0], m[1], rng.randf_range(.35, .5))
		chiazza(m[0] + Vector3(0, -.5, 0), m[1], 2.2)
	if y_soffitto != INF:
		filamenti(centro, y_soffitto, 6, minf(y_soffitto - centro.y - .9, 1.6))


# --- Piante ---------------------------------------------------------------------------------------

## Le piante sotto `nodo` entro `raggio` da `centro` si ammalano; sui tronchi (`tronchi`: basi a terra,
## raggio del tronco `r`) la carne sale a spirale, con qualche sacca. Solo piante (pacchetto Vegetation_):
## muri, mezzi e selciato restano come sono.
func contagia(nodo: Node, centro: Vector3, raggio: float, tronchi: Array = [], r := .45) -> void:
	for mi in nodo.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		if m3.mesh == null or m3.global_position.distance_to(centro) > raggio or not _pianta(m3):
			continue
		for i in m3.mesh.get_surface_count():
			var m := m3.get_active_material(i)
			if m == null:
				continue
			m3.set_surface_override_material(i, _malato(m))
	for t: Vector3 in tronchi:
		for giro in 3:
			var punti: Array = []
			var fase := rng.randf() * TAU
			for i in 22:
				var f := i / 21.0
				var a := fase + f * TAU * 1.4
				punti.append(t + Vector3(cos(a) * r, f * rng.randf_range(2.2, 3.2), sin(a) * r))
			tubo(punti, .05, .012)
		for k in 3:
			var a := rng.randf() * TAU
			var n := Vector3(cos(a), 0, sin(a))
			sacca(t + n * r + Vector3(0, rng.randf_range(.4, 2.0), 0), n, rng.randf_range(.16, .28))
		chiazza(t + Vector3(0, .01, 0), Vector3.UP, 2.4)


func _pianta(n: Node) -> bool:
	var a := n
	for i in 6:
		if a == null or a == liv:
			return false
		if "Vegetation" in String(a.name):
			return true
		a = a.get_parent()
	return false


func _malato(m: Material) -> Material:
	if _malati.has(m):
		return _malati[m]
	var copia: Material = m.duplicate()
	if copia is ShaderMaterial and (copia as ShaderMaterial).get_shader_parameter("tint") != null:
		(copia as ShaderMaterial).set_shader_parameter("tint", FOGLIE_MALATE)
	elif copia is StandardMaterial3D:
		var s := copia as StandardMaterial3D
		s.albedo_color = s.albedo_color * CORTECCIA_MALATA
		s.roughness = s.roughness * .55
	_malati[m] = copia
	return copia

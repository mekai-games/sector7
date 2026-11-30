extends SkeletonModifier3D
## Accovacciato (corpo.gd), sopra la posa della clip: le pose delle foto di riferimento.
##   Fermo: un piede avanti piatto a terra (gamba a 90 gradi), l'altro dietro sulla punta con il
##   ginocchio basso; busto quasi dritto; gomiti piegati, avambracci in avanti, mani davanti alla vita.
##   Camminando: un affondo dopo l'altro (il piede dietro sulla punta, quello che avanza sfiora il
##   pavimento), busto più in avanti; il braccio opposto alla gamba avanti va avanti piegato, l'altro
##   scende lungo la coscia.
## I piedi li mette questo modificatore (non la clip): ciclo del passo da corpo.gd (`fase`, `moto`), con
## i piedi fermi a terra mentre il corpo avanza. Le gambe con un'IK a due ossa, ginocchia in avanti.
## Spazio dello scheletro come in corsa_modificatore.gd: +X avanti, +Y su, -Z sinistra.

const AVANTI := Vector3(1, 0, 0)
const SU := Vector3(0, 1, 0)
const SINISTRA := Vector3(0, 0, -1)
## Metri (nel mondo): quanto scende il bacino, quanto i piedi vanno avanti e indietro, quanto si alza il
## piede che avanza; gradi del tallone alzato del piede dietro.
## Il bacino scende quanto basta perché la testa del corpo resti sotto l'occhio (1,12 m): più su la
## camera finiva dentro il colletto guardando in basso.
const GIU := .5
const AFFONDO := .32
const ALZATA := .07
const TALLONE := 38.0
## Busto (gradi in avanti) fermo e camminando; il collo compensa in parte.
const BUSTO_FERMO := 10.0
const BUSTO_PASSO := 26.0
## Braccia (gradi, positivo = in avanti): fermo, e camminando avanti/indietro.
const BRACCIO_FERMO := 8.0
const GOMITO_FERMO := 86.0
const BRACCIO_AVANTI := 36.0
const GOMITO_AVANTI := 78.0
const BRACCIO_DIETRO := -6.0
const GOMITO_DIETRO := 32.0

## 0 in piedi, 1 del tutto giù (dall'altezza dell'occhio del giocatore).
var quanto := 0.0
## Ciclo del passo (giri) e quanto si cammina (0 fermi, 1 in moto).
var fase := 0.0
var moto := 0.0

var _sk: Skeleton3D
var _bacino := -1
var _busto := -1
var _collo := -1
var _gambe := {}
var _braccia := {}
var _riposo_braccia := {}


func prepara(sk: Skeleton3D) -> void:
	_sk = sk
	_bacino = sk.find_bone("Bip01 Pelvis")
	_busto = sk.find_bone("Bip01 Spine")
	_collo = sk.find_bone("Bip01 Neck")
	for lato in ["L", "R"]:
		_gambe[lato] = [sk.find_bone("Bip01 %s Thigh" % lato), sk.find_bone("Bip01 %s Calf" % lato),
				sk.find_bone("Bip01 %s Foot" % lato)]
		_braccia[lato] = [sk.find_bone("Bip01 %s UpperArm" % lato), sk.find_bone("Bip01 %s Forearm" % lato)]


## Braccia della clip a riposo (idle): da lì si costruisce la posa, non dal dondolio della camminata.
func memorizza() -> void:
	for lato in _braccia:
		for i: int in _braccia[lato]:
			if i >= 0:
				_riposo_braccia[i] = _sk.get_bone_pose_rotation(i)


func _process_modification() -> void:
	if _sk == null or quanto <= .001 or _bacino < 0:
		return
	var m := 1.0 / maxf(_sk.global_basis.get_scale().x, .0001)
	var b := _sk.get_bone_global_pose(_bacino)
	# Il suolo e la larghezza dei piedi dalla clip; avanti e indietro li decide il passo accovacciato.
	var suolo := INF
	var clip := {}
	for lato in _gambe:
		var f := _sk.get_bone_global_pose(_gambe[lato][2])
		clip[lato] = f
		suolo = minf(suolo, f.origin.dot(SU))
	var giro := fase * TAU
	var piedi := {}
	var avanti_di := {}
	for lato in _gambe:
		# Fermo: il destro avanti, il sinistro dietro. In moto: L e R in controfase, x = -A cos.
		var fermo := 1.0 if lato == "R" else -1.0
		var g := giro + (0.0 if lato == "L" else PI)
		var a := lerpf(fermo, -cos(g), moto)
		avanti_di[lato] = a
		var alza := maxf(sin(g), 0.0) * moto
		var f: Transform3D = clip[lato]
		var x := b.origin.dot(AVANTI) + a * AFFONDO * m
		var y := suolo + alza * ALZATA * m
		# Tallone su per il piede dietro: la caviglia sale, la punta resta a terra.
		var tallone := deg_to_rad(TALLONE) * clampf(-a, 0.0, 1.0) * (1.0 - alza)
		y += sin(tallone) * .11 * m
		var meta := f.origin - AVANTI * f.origin.dot(AVANTI) - SU * f.origin.dot(SU) + AVANTI * x + SU * y
		var voluta := Basis(SINISTRA, -tallone) * f.basis
		piedi[lato] = Transform3D(f.basis.slerp(voluta, quanto), f.origin.lerp(meta, quanto))
	# Bacino giù (un poco più giù a metà passo).
	var bob := absf(sin(giro)) * .025 * moto
	b.origin += -SU * (GIU + bob) * quanto * m
	_sk.set_bone_global_pose(_bacino, b)
	# Busto avanti, collo che compensa.
	var busto := lerpf(BUSTO_FERMO, BUSTO_PASSO, moto)
	_ruota(_busto, deg_to_rad(busto) * quanto)
	_ruota(_collo, -deg_to_rad(busto * .6) * quanto)
	for lato in _gambe:
		_gamba(_gambe[lato], piedi[lato])
	# Braccia: dalla posa a riposo, poi avanti e piegate. In moto il braccio opposto alla gamba avanti
	# va avanti, l'altro scende lungo la coscia.
	for lato in _braccia:
		var opposto := "R" if lato == "L" else "L"
		var k := clampf((float(avanti_di[opposto]) + 1.0) * .5, 0.0, 1.0)
		var spalla := lerpf(BRACCIO_FERMO, lerpf(BRACCIO_DIETRO, BRACCIO_AVANTI, k), moto)
		var gomito := lerpf(GOMITO_FERMO, lerpf(GOMITO_DIETRO, GOMITO_AVANTI, k), moto)
		var ossa: Array = _braccia[lato]
		for i: int in ossa:
			if i >= 0 and _riposo_braccia.has(i):
				_sk.set_bone_pose_rotation(i, _sk.get_bone_pose_rotation(i).slerp(_riposo_braccia[i], quanto))
		# Il busto ha già portato avanti le spalle: le braccia si raddrizzano di metà della piega. Le
		# braccia pendono verso il basso: per portarne avanti la punta si gira al contrario del busto.
		_ruota(ossa[0], -deg_to_rad(spalla - busto * .5) * quanto)
		_ruota(ossa[1], -deg_to_rad(gomito) * quanto)


## IK a due ossa: l'anca resta dov'è, il piede va alla sua posa (posizione e orientamento), il
## ginocchio dove le due ossa si incontrano, dalla parte di AVANTI.
func _gamba(ossa: Array, piede: Transform3D) -> void:
	var coscia: int = ossa[0]
	var polpaccio: int = ossa[1]
	var caviglia: int = ossa[2]
	if coscia < 0 or polpaccio < 0 or caviglia < 0:
		return
	var anca := _sk.get_bone_global_pose(coscia).origin
	var ginocchio := _sk.get_bone_global_pose(polpaccio).origin
	var tallone := _sk.get_bone_global_pose(caviglia).origin
	var l1 := anca.distance_to(ginocchio)
	var l2 := ginocchio.distance_to(tallone)
	var verso := piede.origin - anca
	var d := clampf(verso.length(), absf(l1 - l2) + .001, (l1 + l2) * .999)
	var dir := verso.normalized()
	var polo := AVANTI - dir * AVANTI.dot(dir)
	if polo.length() < .001:
		polo = AVANTI
	polo = polo.normalized()
	var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var h := sqrt(maxf(l1 * l1 - a * a, 0.0))
	_punta(coscia, ginocchio, anca + dir * a + polo * h)
	_punta(polpaccio, _sk.get_bone_global_pose(caviglia).origin, anca + dir * d)
	var f := _sk.get_bone_global_pose(caviglia)
	f.basis = piede.basis
	_sk.set_bone_global_pose(caviglia, f)


## Gira l'osso `i` attorno alla sua origine perché il punto `ora` (del figlio) vada verso `voluto`.
func _punta(i: int, ora: Vector3, voluto: Vector3) -> void:
	var g := _sk.get_bone_global_pose(i)
	var da := (ora - g.origin).normalized()
	var a := (voluto - g.origin).normalized()
	if da.dot(a) > .99999 or da.dot(a) < -.999:
		return
	g.basis = Basis(Quaternion(da, a)) * g.basis
	_sk.set_bone_global_pose(i, g)


## Come in corsa_modificatore.gd: attorno all'asse laterale, positivo = la punta va in avanti.
func _ruota(i: int, angolo: float) -> void:
	if i < 0:
		return
	var g := _sk.get_bone_global_pose(i)
	g.basis = Basis(Vector3(0, 0, -1), angolo) * g.basis
	_sk.set_bone_global_pose(i, g)

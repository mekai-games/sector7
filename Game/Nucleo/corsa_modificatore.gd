extends SkeletonModifier3D
## Dalla camminata alla corsa, sopra la clip walk dei civili Rocketbox (ossa "Bip01 ...").
##   ampiezza   >1 allarga il passo: le rotazioni di cosce, polpacci e piedi si allontanano dal riposo
##   corsa      0..1: busto in avanti, gomiti piegati, braccia che pompano in fase con le gambe
##   senza_*    nasconde un braccio (lo disegna la vista sovrapposta della pistola)
## Le pose si calcolano nello spazio dello scheletro: +X avanti, +Y su, -Z sinistra del modello.

const AVANTI := Vector3(1, 0, 0)
const SU := Vector3(0, 1, 0)
## Verso il centro del petto, per il braccio sinistro (per il destro è il contrario).
const DENTRO_SINISTRO := Vector3(0, 0, 1)
## Chiusura di ogni falange nel pugno (radianti).
const PIEGA_DITA := deg_to_rad(65.0)

var ampiezza := 1.0
var corsa := 0.0
## Quanto busto e collo si piegano in avanti (0 con le clip di corsa vere, che li hanno già).
var busto := 1.0
var senza_destro := false
var senza_sinistro := false

var _sk: Skeleton3D
var _gambe: Array[int] = []
var _piedi: Array[int] = []
var _busto := -1
var _collo := -1
var _braccia := {}
var _in_piedi := {}
var _dita := {}
var _media := 0.0
var _scarto := .3


func prepara(sk: Skeleton3D) -> void:
	_sk = sk
	for lato in ["L", "R"]:
		_gambe.append(sk.find_bone("Bip01 %s Thigh" % lato))
		_gambe.append(sk.find_bone("Bip01 %s Calf" % lato))
		_piedi.append(sk.find_bone("Bip01 %s Foot" % lato))
		_braccia[lato] = [sk.find_bone("Bip01 %s UpperArm" % lato), sk.find_bone("Bip01 %s Forearm" % lato),
				sk.find_bone("Bip01 %s Thigh" % lato)]
		var dita: Array[int] = []
		for d in ["1", "2", "3", "4"]:
			for f in ["", "1", "2"]:
				dita.append(sk.find_bone("Bip01 %s Finger%s%s" % [lato, d, f]))
		_dita[lato] = dita
	_busto = sk.find_bone("Bip01 Spine")
	_collo = sk.find_bone("Bip01 Neck")


func _process_modification() -> void:
	if _sk == null:
		return
	# Passo più ampio: rotazione locale estrapolata oltre la posa della clip, a partire dal riposo.
	if ampiezza > 1.001:
		for i in _gambe:
			_allarga(i, ampiezza)
		for i in _piedi:
			_allarga(i, lerpf(1.0, ampiezza, .5))
	if corsa > .001:
		# Busto in avanti (e collo che compensa, così lo sguardo resta dritto).
		_ruota(_busto, deg_to_rad(11.0) * corsa * busto)
		_ruota(_collo, -deg_to_rad(8.0) * corsa * busto)
		# Fase delle braccia dalle due cosce: +1 = destra avanti, quindi braccio sinistro avanti.
		# La clip non è simmetrica: si toglie la media e si normalizza sull'ampiezza vera, così le
		# braccia oscillano come un seno invece di restare ferme agli estremi.
		var d := _avanti_coscia("R") - _avanti_coscia("L")
		_media = lerpf(_media, d, .03)
		_scarto = maxf(lerpf(_scarto, absf(d - _media), .03), .04)
		var fase := clampf((d - _media) / (_scarto * 1.57), -1.0, 1.0)
		_pompa("L", fase)
		_pompa("R", -fase)
	if senza_destro:
		_sk.set_bone_pose_scale(_braccia.R[0], Vector3.ONE * .001)
	if senza_sinistro:
		_sk.set_bone_pose_scale(_braccia.L[0], Vector3.ONE * .001)


func _allarga(i: int, k: float) -> void:
	var riposo: Quaternion = _in_piedi.get(i, _sk.get_bone_rest(i).basis.get_rotation_quaternion())
	var posa := _sk.get_bone_pose_rotation(i)
	_sk.set_bone_pose_rotation(i, riposo.slerp(posa, k).normalized())


## Posa in piedi (clip idle) delle gambe: il passo si allarga a partire da lì, non dal riposo del
## rig, che ha le gambe un po' aperte e le farebbe divaricare.
func memorizza_in_piedi() -> void:
	for i in _gambe + _piedi:
		_in_piedi[i] = _sk.get_bone_pose_rotation(i)


## Ruota l'osso `i` attorno all'asse laterale dello scheletro (positivo: la punta va in avanti-su).
func _ruota(i: int, angolo: float) -> void:
	var g := _sk.get_bone_global_pose(i)
	g.basis = Basis(Vector3(0, 0, -1), angolo) * g.basis
	_sk.set_bone_global_pose(i, g)


## Quanto la coscia va avanti (il suo asse X corre lungo la gamba).
func _avanti_coscia(lato: String) -> float:
	return _sk.get_bone_global_pose(_braccia[lato][2]).basis.x.normalized().dot(AVANTI)


## Braccio da corsa: `oscilla` -1 indietro, +1 avanti; gomito piegato, mano verso il petto.
## I due bracci fanno lo stesso movimento, specchiato e in controfase (prima il sinistro saliva più
## del destro e sembrava fuori tempo). Avanti il pugno arriva all'altezza del mento: la spalla sta
## dietro l'occhio, e così entra nella vista in basso. Con la pistola in mano il destro lo disegna la
## vista della pistola, che oscilla poco: il sinistro allora pompa più basso e più corto.
func _pompa(lato: String, oscilla: float) -> void:
	var ossa: Array = _braccia[lato]
	var sinistro := lato == "L"
	var avanti := smoothstep(0.0, 1.0, (oscilla + 1.0) * .5)
	var armato := senza_destro
	var spalla := deg_to_rad(lerpf(-22.0 if armato else -32.0, 64.0 if armato else 78.0, avanti))
	var gomito := deg_to_rad(lerpf(92.0, 58.0 if armato else 46.0, avanti))
	var dentro := DENTRO_SINISTRO * (1.0 if sinistro else -1.0)
	var dir_braccio := (AVANTI * sin(spalla) - SU * cos(spalla) + dentro * lerpf(.0, .04, avanti)).normalized()
	var dir_avambraccio := (AVANTI * sin(spalla + gomito) - SU * cos(spalla + gomito) + dentro * lerpf(.1, .16, avanti)).normalized()
	_punta(ossa[0], dir_braccio, corsa)
	_punta(ossa[1], dir_avambraccio, corsa)
	# Pugno: le dita si chiudono (asse Z locale delle falangi del rig Biped).
	for dito: int in _dita[lato]:
		var r := _sk.get_bone_pose_rotation(dito)
		_sk.set_bone_pose_rotation(dito, r * Quaternion(Vector3(0, 0, 1), PIEGA_DITA * corsa))


## Gira l'osso perché il suo asse X (lungo l'arto) punti verso `dir`, mescolato con la clip per `peso`.
func _punta(i: int, dir: Vector3, peso: float) -> void:
	var g := _sk.get_bone_global_pose(i)
	var ora := g.basis.x.normalized()
	var giro := Quaternion(ora, dir.normalized())
	giro = Quaternion.IDENTITY.slerp(giro, peso)
	g.basis = Basis(giro) * g.basis
	_sk.set_bone_global_pose(i, g)

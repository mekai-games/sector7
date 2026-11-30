extends RefCounted
## La natura che si riprende la torre, dove entrano pioggia e luce: crolli del tetto, facciate rotte,
## cumuli di macerie. Felci, erbacce, ortiche e radici (Poly Haven) che si posano sulle macerie,
## edera che scende dai bordi dei crolli e muschio sui muri e sui pavimenti bagnati (decalcomanie).
## Il fogliame dei moduli di facciata del kit resta acceso (piano.facciata).
##
##   NATURA.new(torre, atmosfera).costruisci()

const M := preload("res://Game/Fase1/torre/misure.gd")
const BASE := preload("res://Game/Nucleo/livello_base.gd")
const PIANTE := ["fern_02", "weed_plant_02", "nettle_plant", "shrub_01", "shrub_02", "fern_02", "weed_plant_02"]
const RADICI := ["root_cluster_02", "single_root", "pine_roots"]

var torre: Node3D
var atmosfera: Node3D
var rng := RandomNumberGenerator.new()


func _init(nuova_torre: Node3D, atm: Node3D) -> void:
	torre = nuova_torre
	atmosfera = atm
	rng.seed = 3303


func costruisci() -> void:
	var y31 := M.y(31)
	var y30 := M.y(30)
	var y29 := M.y(29)
	# 31, fine ovest: il tetto è ceduto, piove dentro da anni.
	_angolo(31, Vector3(-19.4, y31, -1.0), Vector3(-15.6, y31, 1.0), 9, true)
	_edera_muri_corridoio(31, -19.6, -15.4)
	# 31G: facciata crollata a nord, luce piena.
	var p31: Object = torre.piani[31]
	_angolo(31, p31.pt("G", .6, 6.4), p31.pt("G", 7.4, 8.4), 8, false)
	_edera_muri_stanza(31, -4.0, 4.0, M.CORRIDOIO + 6.0, M.Z1 - .3, 1.0)
	# 31C: la breccia nel muro della camera da cui si vede la città.
	var p31c := p31.pt("C", 1.0, 7.6) as Vector3
	_angolo(31, p31c, p31.pt("C", 3.0, 8.4), 4, false)
	# 30, fine ovest: il buco da cui sale il branco. Radici e muschio, niente luce.
	_angolo(30, Vector3(-19.4, y30, -1.0), Vector3(-15.8, y30, 1.0), 4, true, true)
	_edera_muri_corridoio(30, -19.6, -15.6)
	# 29B: il buco nella facciata della camera, sul cumulo di macerie.
	var p29: Object = torre.piani[29]
	_angolo(29, p29.pt("B", .6, 6.0), p29.pt("B", 2.8, 8.3), 6, false)
	_edera_muri_stanza(29, -12.0, -9.0, -M.CORRIDOIO - 8.6, -M.CORRIDOIO - 6.0, -1.0)
	# 29 fine ovest: muschio alla base del cumulo.
	_angolo(29, Vector3(-15.4, y29, -1.0), Vector3(-14.2, y29, 1.0), 3, true, true)


## Piante e radici in un rettangolo (x/z tra `a` e `b`, quota di `a`); muschio a terra.
func _angolo(n: int, a: Vector3, b: Vector3, quante: int, bagnato: bool, buio := false) -> void:
	var piano: Object = torre.piani[n]
	var x0 := minf(a.x, b.x)
	var x1 := maxf(a.x, b.x)
	var z0 := minf(a.z, b.z)
	var z1 := maxf(a.z, b.z)
	for i in quante:
		var p := Vector3(rng.randf_range(x0, x1), a.y + .6, rng.randf_range(z0, z1))
		var nome: String = RADICI[rng.randi() % RADICI.size()] if buio or rng.randf() < .2 else PIANTE[rng.randi() % PIANTE.size()]
		var scala := rng.randf_range(.6, 1.0) if nome.begins_with("shrub") else rng.randf_range(.8, 1.25)
		_dentro_la_torre(piano.ph(nome, p, rng.randf() * 360.0, false, scala),
				Rect2(x0, z0, x1 - x0, z1 - z0).grow(.15))
	# Muschio a chiazze sul pavimento e alla base dei muri.
	for i in quante + 2:
		var p := Vector3(rng.randf_range(x0, x1), a.y + .03, rng.randf_range(z0, z1))
		atmosfera.decal(n, "muschio", p, Vector3.UP, rng.randf_range(.6, 1.5), -1, rng.randf() * 360.0, .9 if bagnato else .7)


## Le piante grandi (arbusti, radici) sporgevano oltre la facciata, nel vuoto (Fabio, 26/11: fuori dalla
## sagoma niente): si spostano dentro e, se non ci stanno, si rimpiccioliscono.
## Anche dentro il suo angolo (`zona`, allargata di 15 cm): nel corridoio le radici entravano nei muri.
func _dentro_la_torre(item: Node3D, zona: Rect2) -> void:
	if item == null:
		return
	var torre_r := Rect2(M.X0 + .25, M.Z0 + .3, M.X1 - M.X0 - .5, M.Z1 - M.Z0 - .6)
	var r := torre_r.intersection(zona)
	var limite := AABB(Vector3(r.position.x, -1e4, r.position.y), Vector3(r.size.x, 2e4, r.size.y))
	var box: AABB = item.global_transform * BASE.aabb_locale(item)
	var spazio := minf(limite.size.x, limite.size.z)
	if box.size.x > spazio or box.size.z > spazio:
		# Più grande del suo angolo: si rimpicciolisce finché ci sta (al massimo a metà).
		item.scale *= clampf(spazio / maxf(box.size.x, box.size.z), .5, 1.0)
		box = item.global_transform * BASE.aabb_locale(item)
	var sposta := Vector3.ZERO
	sposta.x = maxf(limite.position.x - box.position.x, 0.0) - maxf(box.end.x - limite.end.x, 0.0)
	sposta.z = maxf(limite.position.z - box.position.z, 0.0) - maxf(box.end.z - limite.end.z, 0.0)
	item.global_position += sposta


## Edera che scende dall'alto lungo i due muri del corridoio tra x0 e x1.
func _edera_muri_corridoio(n: int, x0: float, x1: float) -> void:
	var y := M.y(n)
	for lato in [-1.0, 1.0]:
		var x := x0 + .5
		while x < x1:
			var alto := rng.randf_range(1.2, 2.6)
			atmosfera.decal(n, "edera", Vector3(x, y + M.LIBERA - alto * .5, lato * (M.CORRIDOIO - .08)), Vector3(0, 0, -lato),
					rng.randf_range(.9, 1.5), alto, 0.0, .95)
			atmosfera.decal(n, "muschio", Vector3(x + .4, y + rng.randf_range(.2, .7), lato * (M.CORRIDOIO - .08)), Vector3(0, 0, -lato),
					rng.randf_range(.5, .9), -1, rng.randf() * 360.0, .8)
			x += rng.randf_range(.9, 1.6)


## Edera sui due muri laterali di una stanza (x0, x1) vicino alla facciata (z da za a zb).
func _edera_muri_stanza(n: int, x0: float, x1: float, za: float, zb: float, _verso: float) -> void:
	var y := M.y(n)
	for muro in [[x0 + .1, Vector3(1, 0, 0)], [x1 - .1, Vector3(-1, 0, 0)]]:
		var z := minf(za, zb)
		while z < maxf(za, zb):
			var alto := rng.randf_range(1.0, 2.4)
			atmosfera.decal(n, "edera", Vector3(muro[0], y + M.LIBERA - alto * .5, z), muro[1], rng.randf_range(.8, 1.4), alto, 0.0, .9)
			z += rng.randf_range(.8, 1.4)

extends RefCounted
## Corpi che raccontano cosa è successo (modelli Rocketbox del catalogo), in pose afflosciate vere:
## arti piegati, testa girata, gambe aperte, mani a terra. Nessuna collisione con chi passa.
## Macabri: pelle cerea con i lividi sul lato a terra, vestiti inzuppati attorno alle ferite e colati verso
## il basso, carne viva nelle ferite aperte (shader cadavere.gdshader); brandelli di carne sul corpo e a
## terra; arti strappati (moncherino con l'osso che spunta) e l'arto staccato poco più in là; pozze larghe,
## schizzi, scie di chi si è trascinato. Le pose si costruiscono osso per osso nel riferimento del corpo
## (testa, pancia, sinistra), non con la fisica: lo scheletro Rocketbox è in centimetri e le capsule
## delle ossa fisiche nascerebbero giganti.
##   29 servizio    Haskell, la guardia, prono: allunga il braccio verso la sua pistola
##   30 corridoio   un inquilino del 31 che non è arrivato alla tagliafuoco, seduto contro il muro
##   22F            la dottoressa Vale, supina accanto al suo biglietto: la pancia aperta
##   22 laboratorio un tecnico prono davanti alla vasca rotta: la gamba destra strappata, poco più in là
##   22 caveau      una ricercatrice rannicchiata su un fianco ai piedi delle console: la gola squarciata
##   (Haskell è stato morso alla schiena e si è trascinato; l'inquilino del 30 ha la gola aperta e
##   l'avambraccio sinistro è a terra davanti a lui.)
##
##   CADAVERI.new(torre, atmosfera).costruisci()

const M := preload("res://Game/Fase1/torre/misure.gd")
const MODELLI := "res://Catalogo/Civili/%s.glb"
const SHADER := preload("res://Game/Fase1/effetti/cadavere.gdshader")

static var _mat_carne: StandardMaterial3D
static var _mat_grumo: StandardMaterial3D
static var _mat_osso: StandardMaterial3D

var torre: Node3D
var atmosfera: Node3D
var rng := RandomNumberGenerator.new()


func _init(nuova_torre: Node3D, atm: Node3D) -> void:
	torre = nuova_torre
	atmosfera = atm
	rng.seed = 6161


func costruisci() -> void:
	var p22: Object = torre.piani[22]
	var pistola: Vector3 = torre.punto("pistola")
	var haskell := pistola + Vector3(-1.05, 0, .95)
	# Morso alla schiena: si è trascinato fino alla pistola.
	corpo(29, "Male_Adult_07", haskell, pistola - haskell, "prono", {"verso_pistola": true,
			"ferite": [["Bip01 Spine2", .36, .9], ["Bip01 Neck", .16, .7]], "brandelli": 6, "trascinato": 2.6})
	# Contro il muro sud del corridoio del 30, lontano dalle porte del 30B e del 30F (che si sfondano):
	# la gola aperta, l'avambraccio sinistro strappato è a terra davanti a lui.
	var y30 := M.y(30)
	corpo(30, "Male_Adult_12", Vector3(-9.55, y30, -M.CORRIDOIO + .34), Vector3(0, 0, 1), "seduto", {
			"ferite": [["Bip01 Neck", .22, 1.0], ["Bip01 Spine1", .3, .4]], "senza": ["Bip01 L Forearm"],
			"staccato": ["Bip01 L Forearm", Vector3(-8.75, y30, -.25), Vector3(.8, 0, .6)], "muro": true, "brandelli": 4})
	corpo(22, "Female_Adult_09", p22.pt("F", 2.2, 2.4), Vector3(-.6, 0, -1), "supino", {
			"ferite": [["Bip01 Spine1", .4, 1.0], ["Bip01 Neck", .14, .5]], "brandelli": 10})
	var tecnico := p22.pt("C", 2.6, 5.9) as Vector3
	corpo(22, "Male_Adult_03", tecnico, Vector3(.4, 0, -1), "prono", {
			"ferite": [["Bip01 Spine2", .3, .7]], "senza": ["Bip01 R Calf"],
			"staccato": ["Bip01 R Calf", tecnico + Vector3(1.1, 0, 1.0), Vector3(-.3, 0, 1)], "brandelli": 5})
	corpo(22, "Female_Adult_04", p22.pt("A", 6.6, 2.6), Vector3(1, 0, .3), "fianco", {
			"ferite": [["Bip01 Neck", .24, 1.0], ["Bip01 Spine2", .3, .5]], "brandelli": 5})


## Un corpo con il bacino sopra `p` (a terra). `verso`: per chi è disteso, dove sta la testa; per chi è
## seduto, dove guarda (la schiena va al muro dalla parte opposta).
func corpo(n: int, modello: String, p: Vector3, verso: Vector3, posa: String, opzioni := {}) -> Node3D:
	return corpo_in(torre.radici[n], M.y(n), modello, p, verso, posa, opzioni,
			func(tipo: String, centro: Vector3, normale: Vector3, lato: float, alto: float, giro: float, forza: float) -> void:
				atmosfera.decal(n, tipo, centro, normale, lato, alto, giro, forza))


## Come corpo(), fuori dalla torre (il deposito della Fase 2): `radice` e `quota` del pavimento al posto del
## piano, `decalca(tipo, centro, normale, lato, alto, giro, forza)` per il sangue.
## Opzioni: "ferite" [[osso, raggio, aperta 0..1], ...] (senza: una al petto, a volte una al collo),
## "senza" [ossa strappate: avambraccio o polpaccio], "staccato" [osso, dove a terra, verso dell'arto],
## "brandelli" quanti pezzi di carne, "trascinato" metri di scia dietro i piedi, "muro" schizzo sul muro
## dietro la testa (seduto).
func corpo_in(radice: Node3D, quota: float, modello: String, p: Vector3, verso: Vector3, posa: String,
		opzioni: Dictionary, decalca: Callable) -> Node3D:
	var scena: PackedScene = load(MODELLI % modello)
	var c: Node3D = scena.instantiate()
	c.name = "Cadavere_" + modello
	radice.add_child(c)
	var sk := c.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	# Posa di partenza: un fotogramma della clip a riposo; poi la clip si ferma per sempre.
	_ferma(c)
	var su := Vector3.UP
	var avanti := Vector3(verso.x, 0, verso.z).normalized()
	# Riferimento del corpo: T testa (dal bacino in su), A pancia, L sinistra (L = T x A).
	var T: Vector3
	var A: Vector3
	var altezza := .12
	match posa:
		"prono":
			T = avanti
			A = -su
		"supino":
			T = avanti
			A = su
		"fianco":
			T = avanti
			A = su.cross(T).normalized() if rng.randf() < .5 else T.cross(su).normalized()
			altezza = .17
		_:
			T = su
			A = avanti
			altezza = .15
	var L := T.cross(A).normalized()
	if posa == "fianco":
		# Disteso sul fianco sinistro: la sinistra va verso il pavimento.
		if L.dot(su) > 0.0:
			A = -A
			L = -L
	# Il modello ha +X sinistra, +Y su, +Z avanti: X→L, Y→T, Z→A.
	c.global_transform = Transform3D(Basis(L, T, A), p)
	var bacino := sk.find_bone("Bip01 Pelvis")
	var dove := sk.global_transform * sk.get_bone_global_pose(bacino).origin
	c.global_position += Vector3(p.x, quota + altezza, p.z) - dove
	_posa(sk, posa, T, A, L, opzioni)
	var seme := rng.randf() * 100.0
	# Arti strappati: l'osso (e quel che segue) si schiaccia nel punto del taglio; resta il moncherino.
	var strappi: Array[Vector3] = []
	for nome: String in opzioni.get("senza", []):
		var i := sk.find_bone(nome)
		if i < 0:
			continue
		var taglio: Vector3 = sk.global_transform * sk.get_bone_global_pose(i).origin
		var prima: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.get_bone_parent(i)).origin
		sk.set_bone_pose_scale(i, Vector3.ONE * .001)
		strappi.append(taglio)
		_moncherino(c, taglio, (taglio - prima).normalized())
		decalca.call("sangue", Vector3(taglio.x, quota + .02, taglio.z), Vector3.UP, rng.randf_range(1.1, 1.5), -1.0,
				rng.randf() * 360.0, 1.0)
	# Le ferite: punti nel mondo (un poco sopra l'osso, verso il lato che si vede).
	var ferite: Array = opzioni.get("ferite", _ferite_di_base())
	var punti: Array = []
	for f: Array in ferite:
		var i := sk.find_bone(f[0])
		if i >= 0:
			punti.append([sk.global_transform * sk.get_bone_global_pose(i).origin + Vector3(0, .07, 0), f[1], f[2]])
	_veste(c, punti, strappi, seme)
	_brandelli(c, punti, quota, int(opzioni.get("brandelli", 3)))
	# Pozza larga sotto il busto, schizzi attorno.
	var busto := Vector3(p.x, quota + .02, p.z) + (T * .35 if posa != "seduto" else A * .25)
	busto.y = quota + .02
	decalca.call("sangue", busto + Vector3(rng.randf_range(-.2, .2), 0, rng.randf_range(-.2, .2)), Vector3.UP,
			rng.randf_range(1.8, 2.4), -1.0, rng.randf() * 360.0, 1.0)
	decalca.call("sangue", busto + T * rng.randf_range(.5, .9) + L * rng.randf_range(-.5, .5), Vector3.UP,
			rng.randf_range(.8, 1.2), -1.0, rng.randf() * 360.0, .95)
	for k in 2:
		var a := rng.randf() * TAU
		decalca.call("sangue_schizzo", busto + Vector3(cos(a), 0, sin(a)) * rng.randf_range(.9, 1.5), Vector3.UP,
				rng.randf_range(.9, 1.4), -1.0, rng.randf() * 360.0, .9)
	# Si è trascinato: la scia dietro i piedi, e una mano insanguinata a terra davanti.
	var scia: float = opzioni.get("trascinato", 0.0)
	if scia > 0.0:
		var via := -T
		via.y = 0.0
		via = via.normalized()
		var giro := rad_to_deg(atan2(via.x, via.z))
		decalca.call("sangue_scia", busto + via * (scia * .5 + .5), Vector3.UP, .85, scia, giro, 1.0)
		decalca.call("impronta", busto + T * 1.1 + L * .3, Vector3.UP, .32, -1.0, giro + 180.0, .95)
		decalca.call("impronta", busto + T * .7 - L * .35, Vector3.UP, .3, -1.0, giro + 160.0, .85)
	# Seduto contro il muro: lo schizzo dietro la testa e la colata fino a terra.
	if opzioni.get("muro", false):
		var testa: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Bip01 Head")).origin
		var muro := Vector3(testa.x, testa.y, testa.z) - A * .2
		decalca.call("sangue_schizzo", muro, A, 1.5, 1.8, 180.0, 1.0)
	# L'arto staccato, a terra poco più in là, con la sua pozza.
	var staccato: Array = opzioni.get("staccato", [])
	if staccato.size() == 3:
		var terra: Vector3 = staccato[1]
		_arto(radice, modello, staccato[0], Vector3(terra.x, quota, terra.z), staccato[2], seme + 7.0)
		# La pozza esce dal taglio, dietro l'arto: l'arto resta riconoscibile, non affogato nel sangue.
		var dietro := -(staccato[2] as Vector3).normalized() * .4
		decalca.call("sangue", Vector3(terra.x, quota + .02, terra.z) + dietro, Vector3.UP, rng.randf_range(.8, 1.0), -1.0,
				rng.randf() * 360.0, 1.0)
	return c


## Senza ferite date: il petto squarciato e, una volta su due, il collo.
func _ferite_di_base() -> Array:
	var f: Array = [["Bip01 Spine2", rng.randf_range(.28, .36), rng.randf_range(.5, .9)]]
	if rng.randf() < .5:
		f.append(["Bip01 Neck", rng.randf_range(.14, .2), rng.randf_range(.6, 1.0)])
	return f


## Ferma per sempre le clip del modello su un fotogramma a riposo.
func _ferma(c: Node3D) -> void:
	for a in c.find_children("*", "AnimationPlayer", true, false):
		var ap := a as AnimationPlayer
		if ap.has_animation(&"idle"):
			ap.play(&"idle")
			ap.seek(rng.randf_range(0.0, .5), true)
		ap.pause()
		ap.active = false


## I materiali del corpo: pelle e vestiti con lo shader del cadavere (ferite e moncherini nel mondo);
## capelli e ciglia (trasparenti) solo più scuri.
func _veste(c: Node3D, punti: Array, strappi: Array[Vector3], seme: float) -> void:
	for nodo in c.find_children("*", "MeshInstance3D", true, false):
		var mi := nodo as MeshInstance3D
		# Fermo per sempre: la sua ombra resta nella cache delle luci e non costa nulla.
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mi.extra_cull_margin = 1.0
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			if not m is StandardMaterial3D:
				continue
			var sm := m as StandardMaterial3D
			if sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				var morto := sm.duplicate() as StandardMaterial3D
				morto.albedo_color = morto.albedo_color * Color(.4, .38, .36)
				mi.set_surface_override_material(i, morto)
				continue
			var s := ShaderMaterial.new()
			s.shader = SHADER
			s.set_shader_parameter("albedo_tex", sm.albedo_texture)
			s.set_shader_parameter("rugosita", sm.roughness)
			s.set_shader_parameter("pelle_testa", 1.0 if String(sm.resource_name).ends_with("_head") else 0.0)
			s.set_shader_parameter("seme", seme)
			s.set_shader_parameter("sporco", rng.randf_range(.3, .55))
			for k in mini(punti.size(), 2):
				var nome := "ab"[k]
				s.set_shader_parameter("ferita_" + nome, punti[k][0])
				s.set_shader_parameter("raggio_" + nome, punti[k][1])
				s.set_shader_parameter("aperta_" + nome, punti[k][2])
			for k in mini(strappi.size(), 2):
				var nome := "ab"[k]
				s.set_shader_parameter("strappo_" + nome, strappi[k])
				s.set_shader_parameter("strappo_%s_r" % nome, .16)
			mi.set_surface_override_material(i, s)


## Pezzi di carne: sulle ferite aperte (sul corpo) e sparsi a terra attorno.
func _brandelli(c: Node3D, punti: Array, quota: float, quanti: int) -> void:
	_risorse()
	for f: Array in punti:
		if float(f[2]) < .5:
			continue
		for k in quanti:
			var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-.2, 1), rng.randf_range(-1, 1)).normalized()
			_pezzo(c, (f[0] as Vector3) + dir * rng.randf_range(.04, float(f[1]) * .6), rng.randf_range(.02, .042))
		for k in quanti:
			var a := rng.randf() * TAU
			var dove: Vector3 = f[0]
			dove += Vector3(cos(a), 0, sin(a)) * rng.randf_range(.3, 1.3)
			var r := rng.randf_range(.016, .038)
			dove.y = quota + r * .45
			_pezzo(c, dove, r)


func _pezzo(c: Node3D, dove: Vector3, r: float) -> void:
	var mi := MeshInstance3D.new()
	var sfera := SphereMesh.new()
	sfera.radius = r
	sfera.height = r * 2.0
	sfera.radial_segments = 7
	sfera.rings = 4
	mi.mesh = sfera
	mi.material_override = _mat_carne if rng.randf() < .8 else _mat_grumo
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.add_child(mi)
	# Lembi, non palline: schiacciati e allungati, un po' di sbieco.
	var lembo := Basis.from_euler(Vector3(rng.randf_range(-.5, .5), rng.randf() * TAU, rng.randf_range(-.5, .5)))
	mi.global_transform = Transform3D(lembo.scaled(Vector3(rng.randf_range(1.2, 2.2), rng.randf_range(.22, .4),
			rng.randf_range(.7, 1.2))), dove)


## Il moncherino dove l'arto è stato strappato: carne a brandelli e l'osso che spunta.
func _moncherino(c: Node3D, taglio: Vector3, fuori: Vector3) -> void:
	_risorse()
	for k in 4:
		_pezzo(c, taglio + fuori * .01 + Vector3(rng.randf_range(-.03, .03), rng.randf_range(-.03, .03),
				rng.randf_range(-.03, .03)), rng.randf_range(.035, .055))
	var osso := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = .011
	cil.bottom_radius = .015
	cil.height = .08
	cil.radial_segments = 6
	osso.mesh = cil
	osso.material_override = _mat_osso
	osso.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.add_child(osso)
	var y := fuori if fuori.length() > .1 else Vector3.UP
	var x := y.cross(Vector3.UP if absf(y.y) < .9 else Vector3.RIGHT).normalized()
	osso.global_transform = Transform3D(Basis(x, y, x.cross(y)), taglio + y * .045)


## Un arto staccato a terra (dal gomito o dal ginocchio in giù): lo stesso modello del corpo, con tutte le
## altre ossa schiacciate in un punto dentro il taglio; solo l'arto resta com'era. `dove` è il taglio a
## terra, `verso` dove punta l'arto.
func _arto(radice: Node3D, modello: String, osso: String, dove: Vector3, verso: Vector3, seme: float) -> void:
	var c: Node3D = (load(MODELLI % modello) as PackedScene).instantiate()
	c.name = "Arto_" + modello
	radice.add_child(c)
	_ferma(c)
	var sk := c.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var b0 := sk.find_bone(osso)
	if b0 < 0:
		c.queue_free()
		return
	var globali: Array[Transform3D] = []
	for b in sk.get_bone_count():
		globali.append(sk.get_bone_global_pose(b))
	var taglio: Vector3 = globali[b0].origin
	for b in sk.get_bone_count():
		var tieni := false
		var su := b
		while su >= 0:
			if su == b0:
				tieni = true
				break
			su = sk.get_bone_parent(su)
		sk.set_bone_global_pose(b, globali[b] if tieni else Transform3D(Basis.from_scale(Vector3.ONE * .01), taglio))
	# Disteso a terra: l'asse dell'arto (dal taglio alla mano o al piede) quasi in piano, verso `verso`.
	var fine := sk.find_bone(osso.replace("Forearm", "Hand").replace("Calf", "Foot"))
	var a_m: Vector3 = sk.global_transform * taglio
	var b_m: Vector3 = sk.global_transform * (globali[fine].origin if fine >= 0 else taglio)
	var asse := (b_m - a_m).normalized()
	var voluto := Vector3(verso.x, -.06, verso.z).normalized()
	if asse.length() > .1 and asse.dot(voluto) > -.999:
		c.global_transform = Transform3D(Basis(Quaternion(asse, voluto)), Vector3.ZERO) * c.global_transform
	var qui: Vector3 = sk.global_transform * taglio
	var spessore := .06 if osso.contains("Calf") else .045
	c.global_position += dove + Vector3(0, spessore, 0) - qui
	var punto: Vector3 = sk.global_transform * taglio
	_veste(c, [], [punto], seme)
	_moncherino(c, punto, -voluto)


static func _risorse() -> void:
	if _mat_carne != null:
		return
	# Carne strappata: rosso cupo, bagnata e lucida.
	_mat_carne = StandardMaterial3D.new()
	_mat_carne.albedo_color = Color(.09, .007, .005)
	_mat_carne.roughness = .3
	_mat_carne.metallic_specular = .5
	# Grumi di sangue rappreso, quasi neri.
	_mat_grumo = StandardMaterial3D.new()
	_mat_grumo.albedo_color = Color(.025, .002, .0015)
	_mat_grumo.roughness = .28
	_mat_grumo.metallic_specular = .5
	_mat_osso = StandardMaterial3D.new()
	_mat_osso.albedo_color = Color(.55, .5, .4)
	_mat_osso.roughness = .45


## Pose costruite con le direzioni delle ossa nel riferimento del corpo (T testa, A pancia, L sinistra).
func _posa(sk: Skeleton3D, posa: String, T: Vector3, A: Vector3, L: Vector3, opzioni: Dictionary) -> void:
	var giro := 1.0 if rng.randf() < .5 else -1.0
	var d := {}
	match posa:
		"prono":
			d = {
				"Spine": T, "Spine1": T + L * .08 * giro, "Spine2": T + L * .14 * giro, "Neck": T + A * .1,
				"L UpperArm": T * .55 + L * .8 + A * .12, "L Forearm": T * .75 - L * .45 + A * .15,
				"R UpperArm": -T * .75 - L * .55 + A * .2, "R Forearm": -T * .85 - L * .2 + A * .15,
				"L Thigh": -T + L * .18 + A * .05, "L Calf": -T + L * .1 + A * .06,
				"R Thigh": -T * .55 - L * .8 + A * .05, "R Calf": -T * .9 + L * .35 + A * .05,
				"L Foot": -T * .9 + A * .4 + L * .1, "R Foot": -T * .9 + A * .4 - L * .1,
			}
			if opzioni.get("verso_pistola", false):
				# L'ultimo gesto: il braccio destro teso verso la pistola.
				d["R UpperArm"] = T * .92 - L * .3 + A * .12
				d["R Forearm"] = T + A * .12 - L * .05
		"supino":
			d = {
				"Spine": T, "Spine1": T - L * .08 * giro, "Spine2": T - L * .12 * giro, "Neck": T - A * .1,
				"Head": T - A * .3 + L * .25 * giro,
				"L UpperArm": L * .85 + T * .35 - A * .25, "L Forearm": L * .3 + T * .85 - A * .25,
				"R UpperArm": -L * .55 - T * .65 - A * .2, "R Forearm": L * .8 + T * .25 + A * .35,
				"L Thigh": -T + L * .22 - A * .08, "L Calf": -T + L * .12 - A * .08,
				"R Thigh": -T * .75 - L * .5 + A * .3, "R Calf": -T * .85 + L * .3 - A * .45,
				"L Foot": A * .7 - T * .3 + L * .5, "R Foot": A * .7 - T * .3 - L * .5,
			}
		"fianco":
			d = {
				"Spine": T, "Spine1": T + A * .15, "Spine2": T + A * .25, "Neck": T + A * .3 + L * .1,
				"Head": T + A * .35 + L * .25,
				"L UpperArm": A * .85 + T * .3 + L * .2, "L Forearm": A * .4 + T * .85 + L * .15,
				"R UpperArm": A * .6 - T * .55 + L * .45, "R Forearm": A * .8 + T * .1 + L * .55,
				"L Thigh": A * .75 - T * .6 + L * .1, "L Calf": -T * .9 - A * .35 + L * .1,
				"R Thigh": A * .55 - T * .8 + L * .3, "R Calf": -T * .85 - A * .4 + L * .4,
				"L Foot": A * .8 - T * .3, "R Foot": A * .8 - T * .3 + L * .2,
			}
		_:
			d = {
				"Spine": T * .95 - A * .2, "Spine1": T + A * .05, "Spine2": T * .8 + A * .5 + L * .15 * giro,
				"Neck": T * .5 + A * .8 + L * .2 * giro, "Head": T * .45 + A * .85 + L * .35 * giro,
				"L UpperArm": -T * .9 + L * .3 + A * .1, "L Forearm": -T * .55 + A * .75 + L * .25,
				"R UpperArm": -T * .95 - L * .2 + A * .05, "R Forearm": -T * .8 + A * .3 - L * .5,
				"L Thigh": A * .95 + L * .3 - T * .05, "L Calf": A * .95 + L * .15 - T * .15,
				"R Thigh": A * .65 - L * .25 + T * .55, "R Calf": A * .35 - L * .15 - T * .9,
				"L Foot": T * .8 + A * .5 + L * .35, "R Foot": A * .95 - T * .1,
			}
	# Dall'alto in basso: ogni osso si gira quando il genitore è già al suo posto.
	for nome in ["Spine", "Spine1", "Spine2", "Neck", "Head", "L UpperArm", "L Forearm", "R UpperArm", "R Forearm",
			"L Thigh", "L Calf", "L Foot", "R Thigh", "R Calf", "R Foot"]:
		if d.has(nome):
			_dirigi(sk, "Bip01 " + nome, d[nome])
	# Prono: la faccia è girata di lato, appoggiata sulla guancia.
	if posa == "prono":
		_torci(sk, "Bip01 Head", deg_to_rad(70.0) * giro)
	# Dita un po' chiuse: mani abbandonate, non aperte come nella clip.
	for lato in ["L", "R"]:
		for dito in ["1", "2", "3", "4"]:
			for f in ["", "1", "2"]:
				var i := sk.find_bone("Bip01 %s Finger%s%s" % [lato, dito, f])
				if i >= 0:
					sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i) * Quaternion(Vector3(0, 0, 1),
							deg_to_rad(rng.randf_range(20.0, 45.0))))


## Gira l'osso perché punti (asse X, verso il figlio) nella direzione `dir` del mondo.
func _dirigi(sk: Skeleton3D, nome: String, dir: Vector3) -> void:
	var i := sk.find_bone(nome)
	if i < 0 or dir.length() < .01:
		return
	var voluto := (sk.global_basis.inverse() * dir).normalized()
	var g := sk.get_bone_global_pose(i)
	var ora := g.basis.x.normalized()
	if ora.dot(voluto) < -.999:
		return
	g.basis = Basis(Quaternion(ora, voluto)) * g.basis
	sk.set_bone_global_pose(i, g)


## Ruota l'osso attorno al proprio asse (la testa che si gira).
func _torci(sk: Skeleton3D, nome: String, angolo: float) -> void:
	var i := sk.find_bone(nome)
	if i < 0:
		return
	var g := sk.get_bone_global_pose(i)
	g.basis = Basis(g.basis.x.normalized(), angolo) * g.basis
	sk.set_bone_global_pose(i, g)

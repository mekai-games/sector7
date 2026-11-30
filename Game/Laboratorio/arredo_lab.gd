extends Node3D
## L'arredo strutturato del bunker e della camera del Pendolo, nelle due epoche: scaffalature con gli
## oggetti sui ripiani, scrivanie e banchi con sopra gli strumenti, canaline portacavi a soffitto con i
## tiranti, calate dei cavi verso le macchine. Nel Prima tutto è in ordine; nel Dopo gli stessi mobili
## sono arrugginiti, qualcosa è caduto, i cavi pendono.
##
## Scaffali e canaline sono costruiti qui (sostituti provvisori di `scaffale_magazzino` e
## `canalina_soffitto`, vedi Produzione/Laboratorio/PROMPT_MODELLI.md: le quote dei ripiani sono quelle).

const PRIMA := 0
const DOPO := 1
const FLOOR := 5.0
## Piano d'appoggio dei ripiani dello scaffale, da terra (come nel prompt di `scaffale_magazzino`).
const RIPIANI := [.12, .57, 1.02, 1.47, 1.92]
const SCAFFALE := Vector3(1.5, 2.0, .5)

var L: Node3D
var _caso := RandomNumberGenerator.new()
var _mat := {}


func costruisci(livello: Node3D) -> void:
	for pezzo: Callable in pezzi(livello):
		pezzo.call()


## Stanza per stanza, nello stesso ordine di `costruisci` (il livello può alternarle ai frame).
func pezzi(livello: Node3D) -> Array[Callable]:
	return [
		func() -> void:
			L = livello
			name = "Arredo"
			_caso.seed = 7071
			_materiali()
			_camera_stagna(),
		_sala_controllo,
		_sala_impianti,
		_corridoio,
		_camera_pendolo,
	]


# --- Stanze ---------------------------------------------------------------------------------------------

func _camera_stagna() -> void:
	# Altri due armadietti accanto a quello che c'è, il presidio antincendio, la telecamera.
	for e in [PRIMA, DOPO]:
		for z in [-111.15]:
			var a: Node3D = L.settore7("vented_locker", Vector3(-5.39, FLOOR, z), 90.0, e)
			if e == DOPO and z < -111.5:
				a.rotation_degrees.z = -4.0
		_ph("korean_fire_extinguisher_01", Vector3(-1.95, FLOOR, -113.2), 200.0, e)
		_ph("security_camera_01", Vector3(5.5, 7.98, -108.6), 225.0, e)
	# Lo scaffale delle dotazioni, sul muro est.
	scaffale(Vector3(5.68, FLOOR, -109.7), -90.0, PRIMA, [
		[4, "ph", "medical_box", -.35, 0.0], [4, "ph", "medical_box", .3, 10.0],
		[3, "ph", "plastic_crate_01", -.45, 90.0], [3, "ph", "plastic_crate_01", -.05, 90.0], [3, "s7", "aid_tin", .45, 0.0],
		[2, "s7", "field_case", -.4, 0.0], [2, "s7", "field_canteen", .1, 20.0], [2, "s7", "field_canteen", .3, -10.0],
		[1, "ph", "cardboard_box_01", -.4, 90.0], [1, "ph", "cardboard_box_01", .35, 90.0],
		[0, "s7", "ration_supply_crate", 0.0, 0.0]])
	scaffale(Vector3(5.68, FLOOR, -109.7), -90.0, DOPO, [
		[3, "ph", "plastic_crate_01", -.3, 70.0], [2, "s7", "field_case", .3, 30.0],
		[0, "ph", "cardboard_box_01", -.4, 60.0]], 2.5)
	_ph("medical_box", Vector3(5.0, FLOOR, -110.3), 40.0, DOPO)
	_a_terra(_ph("plastic_crate_01", Vector3(4.3, FLOOR, -109.75), 120.0, DOPO), Vector3(0, 0, 90))
	for e in [PRIMA, DOPO]:
		modello("bacheca", Vector3(-4.6, 6.55, -113.43), 0.0, e)
	canalina(Vector3(-5.6, 8.0, -110.8), Vector3(5.6, 8.0, -110.8), 8.23)


func _sala_controllo() -> void:
	# La scrivania del turno contro il muro nord, a est del distributore d'acqua (un po' più piccola, ci sta
	# tra il distributore e l'angolo); la sedia davanti; la scaffalatura sul muro ovest.
	var piano := FLOOR + .79 * .85
	for e in [PRIMA, DOPO]:
		var scrivania := _ph("metal_office_desk", Vector3(-2.58, FLOOR, -114.13), 180.0, e)
		scrivania.scale = Vector3.ONE * .85
		_ph("wall_clock", Vector3(-2.58, 7.35, -113.62), 180.0, e)
	_ph("SchoolChair_01", Vector3(-2.5, FLOOR, -115.05), 175.0, PRIMA)
	_ph("vintage_radio_transceiver", Vector3(-2.15, piano, -114.05), 185.0, PRIMA)
	_ph("binder_notebook", Vector3(-2.95, piano, -114.2), 175.0, PRIMA)
	_ph("clipboard", Vector3(-2.6, piano, -114.3), 170.0, PRIMA)
	_s7("enamel_mess_mug", Vector3(-2.75, piano, -114.0), 30.0, PRIMA)
	_s7("task_lamp", Vector3(-3.1, piano, -114.1), 150.0, PRIMA)
	var sedia := _ph("SchoolChair_01", Vector3(-2.2, FLOOR + .3, -115.6), 70.0, DOPO)
	_a_terra(sedia, Vector3(0, 0, 90))
	_a_terra(_ph("vintage_radio_transceiver", Vector3(-3.2, FLOOR, -115.2), 140.0, DOPO), Vector3(-12, 0, 0))
	_ph("binder_notebook", Vector3(-2.7, FLOOR, -116.3), 60.0, DOPO)
	_s7("task_lamp", Vector3(-3.1, piano, -114.2), 110.0, DOPO).rotation_degrees.z = 85.0
	scaffale(Vector3(-1.93, FLOOR, -121.55), -90.0, PRIMA, [
		[4, "s7", "tape_archive_tin", -.5, 0.0], [4, "s7", "tape_archive_tin", -.3, 10.0], [4, "s7", "tape_archive_tin", -.1, -5.0],
		[3, "ph", "binder_notebook", -.35, 0.0], [3, "ph", "binder_notebook", -.35, 3.0, .03], [3, "s7", "reel_recorder", .35, 0.0],
		[2, "s7", "field_case", -.4, 0.0], [2, "s7", "spares_box", .2, 0.0], [2, "s7", "spares_box", .2, 4.0, .06],
		[1, "ph", "cardboard_box_01", -.4, 90.0], [1, "ph", "cardboard_box_01", .4, 90.0],
		[0, "s7", "spill_response_caddy", 0.0, 0.0]])
	scaffale(Vector3(-1.93, FLOOR, -121.55), -90.0, DOPO, [
		[4, "s7", "tape_archive_tin", -.4, 30.0], [2, "s7", "field_case", .3, -20.0], [1, "ph", "cardboard_box_01", -.3, 70.0]], -3.0)
	_s7("tape_archive_tin", Vector3(-2.5, FLOOR, -120.0), 0.0, DOPO)
	_s7("tape_archive_tin", Vector3(-2.8, FLOOR, -120.9), 70.0, DOPO)
	_ph("binder_notebook", Vector3(-2.6, FLOOR, -121.5), 200.0, DOPO)
	for e in [PRIMA, DOPO]:
		modello("rack_strumenti", Vector3(-5.47, FLOOR, -123.95), 90.0, e)
		modello("bacheca", Vector3(-1.67, 6.6, -115.5), -90.0, e)
	canalina(Vector3(-5.7, 8.0, -116.5), Vector3(-5.7, 8.0, -124.4), 8.23)


func _sala_impianti() -> void:
	scaffale(Vector3(2.9, FLOOR, -113.97), 180.0, PRIMA, [
		[4, "s7", "field_cable_drum", -.45, 90.0], [4, "s7", "spares_box", .3, 0.0],
		[3, "ph", "retro_multimeter", -.4, 180.0], [3, "s7", "moving_coil_meter", 0.0, 170.0], [3, "s7", "field_tool_tote", .4, 0.0],
		[2, "ph", "plastic_crate_01", -.45, 90.0], [2, "ph", "plastic_crate_01", -.05, 90.0], [2, "s7", "conduit_junction", .45, 0.0],
		[1, "ph", "cardboard_box_01", -.4, 90.0], [1, "ph", "cardboard_box_01", .35, 85.0],
		[0, "ph", "cement_bag", 0.0, 90.0]])
	scaffale(Vector3(2.9, FLOOR, -113.97), 180.0, DOPO, [
		[4, "s7", "field_cable_drum", -.3, 60.0], [2, "ph", "plastic_crate_01", .3, 40.0],
		[0, "ph", "cement_bag", 0.0, 80.0]], 2.0)
	_s7("field_tool_tote", Vector3(2.6, FLOOR, -114.8), 50.0, DOPO)
	for e in [PRIMA, DOPO]:
		_ph("metal_tool_chest", Vector3(1.95, FLOOR, -121.2), 90.0, e)
		_ph("korean_fire_extinguisher_01", Vector3(1.85, FLOOR, -114.4), 120.0, e)
	_ph("cement_bag", Vector3(5.55, FLOOR, -124.4), 90.0, PRIMA)
	_ph("cement_bag", Vector3(5.5, FLOOR + .18, -124.35), 95.0, PRIMA)
	_ph("cement_bag", Vector3(5.55, FLOOR, -124.4), 70.0, DOPO)
	for e in [PRIMA, DOPO]:
		modello("rastrelliera_bombole", Vector3(5.73, FLOOR, -120.8), -90.0, e)
	linea_tubi(Vector3(5.77, 7.55, -114.4), Vector3(0, 0, -1), 2, Vector3(1, 0, 0))
	canalina(Vector3(3.0, 8.0, -114.2), Vector3(3.0, 8.0, -124.4), 8.23)


func _corridoio() -> void:
	canalina(Vector3(1.0, 8.0, -113.9), Vector3(1.0, 8.0, -124.6), 8.23)


func _camera_pendolo() -> void:
	# Il fondo della camera (muro sud): due scaffalature, il banco con la morsa, la cassettiera attrezzi.
	scaffale(Vector3(-3.95, FLOOR, -165.5), 0.0, PRIMA, [
		[4, "s7", "field_cable_drum", -.45, 0.0], [4, "s7", "field_cable_drum", .05, 10.0], [4, "s7", "spares_box", .5, 0.0],
		[3, "s7", "field_case", -.4, 0.0], [3, "s7", "field_case", .1, 0.0], [3, "s7", "emergency_lantern", .5, 0.0],
		[2, "ph", "plastic_crate_01", -.45, 90.0], [2, "ph", "plastic_crate_01", -.05, 90.0], [2, "ph", "plastic_crate_01", .38, 90.0],
		[1, "s7", "ration_supply_crate", -.2, 0.0], [1, "s7", "bench_supply", .5, 0.0],
		[0, "ph", "cardboard_box_01", -.4, 90.0], [0, "ph", "cardboard_box_01", .4, 90.0]])
	scaffale(Vector3(3.95, FLOOR, -165.5), 0.0, PRIMA, [
		[4, "s7", "tape_archive_tin", -.5, 0.0], [4, "s7", "tape_archive_tin", -.3, 0.0], [4, "s7", "reel_recorder", .3, 0.0],
		[3, "ph", "binder_notebook", -.35, 0.0], [3, "ph", "binder_notebook", -.35, 3.0, .03], [3, "s7", "slide_rack", .35, 0.0],
		[2, "s7", "oscilloscopio", -.3, 0.0], [2, "s7", "moving_coil_meter", .3, 0.0],
		[1, "s7", "field_case", -.4, 0.0], [1, "s7", "spares_box", .3, 0.0],
		[0, "s7", "ration_supply_crate", 0.0, 0.0]])
	scaffale(Vector3(-3.95, FLOOR, -165.5), 0.0, DOPO, [
		[4, "s7", "field_cable_drum", .1, 50.0], [4, "s7", "spares_box", -.45, 20.0],
		[3, "s7", "field_case", -.3, 20.0], [3, "s7", "emergency_lantern", .45, 0.0],
		[2, "ph", "plastic_crate_01", -.4, 70.0], [2, "ph", "plastic_crate_01", .3, 110.0],
		[1, "s7", "ration_supply_crate", .2, 15.0], [0, "ph", "cardboard_box_01", -.35, 70.0]], 3.0)
	scaffale(Vector3(3.95, FLOOR, -165.5), 0.0, DOPO, [
		[4, "s7", "tape_archive_tin", -.45, 20.0], [4, "s7", "reel_recorder", .3, -15.0],
		[3, "ph", "binder_notebook", .2, -15.0], [2, "s7", "oscilloscopio", -.2, 30.0],
		[1, "s7", "field_case", .35, -25.0], [0, "s7", "ration_supply_crate", -.1, 10.0]], -2.0)
	_a_terra(_s7("field_cable_drum", Vector3(-3.3, FLOOR, -164.5), 30.0, DOPO), Vector3(90, 0, 0))
	_ph("plastic_crate_01", Vector3(-4.5, FLOOR, -164.7), 20.0, DOPO)
	_s7("tape_archive_tin", Vector3(4.4, FLOOR, -164.8), 0.0, DOPO)
	_ph("binder_notebook", Vector3(3.3, FLOOR, -164.6), 130.0, DOPO)
	# Il banco attrezzi sul fondo, e la cassettiera.
	var banco := FLOOR + .9
	for e in [PRIMA, DOPO]:
		modello("banco_attrezzi", Vector3(7.4, FLOOR, -165.45), 0.0, e)
		_ph("metal_tool_chest", Vector3(8.85, FLOOR, -164.4), -90.0, e)
	_s7("field_tool_tote", Vector3(7.0, banco, -165.4), 10.0, PRIMA)
	_ph("retro_multimeter", Vector3(7.6, banco, -165.3), -15.0, PRIMA)
	_s7("inspection_clipboard", Vector3(8.0, banco, -165.25), 5.0, PRIMA)
	_s7("field_tool_tote", Vector3(7.1, FLOOR, -164.6), 70.0, DOPO)
	# Il ballatoio di osservazione lungo il muro est, a sud della cella (scala verso sud); sotto, il
	# bancale con le casse, tra le colonne.
	for e in [PRIMA, DOPO]:
		modello("ballatoio", Vector3(8.93, FLOOR, -158.6), -90.0, e)
		L.settore7("salvage_pallet", Vector3(8.35, FLOOR, -157.6), 90.0, e)
	L.settore7("ration_supply_crate", Vector3(8.35, FLOOR + .19, -157.6), 90.0, PRIMA)
	L.settore7("ration_supply_crate", Vector3(8.35, FLOOR + .49, -157.6), 95.0, PRIMA)
	L.settore7("field_cable_drum", Vector3(8.3, FLOOR + .19, -158.25), 0.0, PRIMA)
	L.settore7("ration_supply_crate", Vector3(8.35, FLOOR + .19, -157.6), 70.0, DOPO)
	_a_terra(L.settore7("ration_supply_crate", Vector3(7.1, FLOOR, -156.9), 140.0, DOPO), Vector3(0, 0, -20))
	L.settore7("platform_handcart", Vector3(4.2, FLOOR, -162.9), 160.0, PRIMA)
	_a_terra(L.settore7("platform_handcart", Vector3(5.6, FLOOR, -162.9), 120.0, DOPO), Vector3(0, 0, 70))
	# Muro nord, a est della porta: scaffale delle scorte, estintore, una bobina di cavo.
	scaffale(Vector3(7.6, FLOOR, -139.55), 180.0, PRIMA, [
		[3, "ph", "medical_box", -.3, 0.0], [3, "s7", "aid_tin", .35, 0.0],
		[2, "s7", "field_case", -.35, 0.0], [2, "s7", "field_canteen", .3, 0.0],
		[1, "ph", "cardboard_box_01", -.35, 90.0], [1, "ph", "cardboard_box_01", .35, 90.0],
		[0, "s7", "ration_supply_crate", 0.0, 0.0]])
	scaffale(Vector3(7.6, FLOOR, -139.55), 180.0, DOPO, [[1, "ph", "cardboard_box_01", .2, 50.0]], -4.0)
	for e in [PRIMA, DOPO]:
		_ph("korean_fire_extinguisher_01", Vector3(4.3, FLOOR, -139.45), 180.0, e)
		L.settore7("field_cable_drum", Vector3(3.6, FLOOR, -140.1), 30.0, e)
		# Il rack degli strumenti accanto alla postazione, le bombole vicino al generatore.
		modello("rack_strumenti", Vector3(-8.82, FLOOR, -155.2), 90.0, e)
		modello("rastrelliera_bombole", Vector3(-9.1, FLOOR, -153.6), 90.0, e)
		# La baia ovest: il banco su cui il tentativo 05 ha rimesso in sesto il generatore.
		modello("banco_attrezzi", Vector3(-8.97, FLOOR, -145.65), 90.0, e)
		# Il parapetto dietro il Pendolo (davanti restano liberi consolle, spina e radici).
		for k in 4:
			var a := deg_to_rad(132.0 + k * 32.0)
			var r := 4.1
			var centro: Vector3 = L.BUNKER.PENDOLO_POS + Vector3(sin(a) * r, 0, cos(a) * r)
			# Nel Dopo la trave caduta occupa il tratto a ovest: lì il parapetto non c'è più.
			if e == DOPO and centro.x < -2.0 and centro.z < -156.0:
				continue
			modello("parapetto", centro, rad_to_deg(a) + 90.0, e)
		# Una bacheca degli avvisi sul muro ovest, vicino alla postazione.
		modello("bacheca", Vector3(-9.34, 7.05, -153.5), 90.0, e)
	_s7("field_tool_tote", Vector3(-8.95, FLOOR + .9, -145.15), 80.0, PRIMA)
	_ph("retro_multimeter", Vector3(-8.9, FLOOR + .9, -145.95), 100.0, PRIMA)
	_s7("spares_box", Vector3(-8.95, FLOOR + .9, -145.65), 75.0, DOPO)
	_ph("metal_jerrycan", Vector3(-6.9, FLOOR, -146.4), 30.0, DOPO)
	# Il bivacco del tentativo 05 nell'angolo sud-ovest.
	modello("barricata_tentativo05", Vector3(-7.65, FLOOR, -164.55), 0.0, DOPO)
	# Le tubazioni sul muro est, a nord della cella.
	linea_tubi(Vector3(9.17, 7.6, -140.6), Vector3(0, 0, -1), 1, Vector3(1, 0, 0))
	# Le canaline lungo i muri (sotto le rotaie del carroponte), e le calate verso le macchine.
	canalina(Vector3(-7.2, 10.1, -141.6), Vector3(-7.2, 10.1, -164.6), CAMERA_TETTO())
	canalina(Vector3(-7.6, 9.9, -164.85), Vector3(7.6, 9.9, -164.85), CAMERA_TETTO())
	for calata in [Vector3(-9.2, 0, -158.8), Vector3(-9.2, 0, -159.9), Vector3(-9.2, 0, -150.0)]:
		calata_cavi(Vector3(calata.x, CAMERA_TETTO() - .05, calata.z), FLOOR + 1.9)


func CAMERA_TETTO() -> float:
	return 12.0


# --- Costruttori ----------------------------------------------------------------------------------------

func _materiali() -> void:
	_mat["acciaio0"] = _vernice(Color("#5f6b64"), .55, .35)
	_mat["acciaio1"] = _vernice(Color("#5b4a3a"), .9, .4)
	_mat["zinco0"] = _vernice(Color("#8a908c"), .45, .7)
	_mat["zinco1"] = _vernice(Color("#6a5c4c"), .85, .45)
	_mat["cavo0"] = _vernice(Color("#1d1f1f"), .6, 0)
	_mat["cavo1"] = _vernice(Color("#222220"), .85, 0)
	_mat["grigio0"] = _vernice(Color("#5e6264"), .6, 0)
	_mat["rosso0"] = _vernice(Color("#7a2a22"), .6, 0)


func _vernice(c: Color, ruvido: float, metallo: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = ruvido
	m.metallic = metallo
	return m


## Un oggetto rovesciato (Dopo): ruotato di `giro` gradi e poggiato sul pavimento con il suo punto più
## basso, invece di entrarci dentro.
func _a_terra(n: Node3D, giro: Vector3) -> Node3D:
	n.rotation_degrees += giro
	var b: AABB = n.global_transform * L.aabb_locale(n)
	n.global_position.y += FLOOR + .004 - b.position.y
	return n


func _ph(nome: String, p: Vector3, yaw: float, e: int) -> Node3D:
	return L.ph(nome, p, yaw, e)


func _s7(nome: String, p: Vector3, yaw: float, e: int) -> Node3D:
	return L.settore7(nome, p, yaw, e)


func _cubo(genitore: Node3D, p: Vector3, dim: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = dim
	mi.mesh = b
	mi.material_override = mat
	mi.position = p
	genitore.add_child(mi)
	return mi


func _cilindro(genitore: Node3D, a: Vector3, b: Vector3, r: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = 1.0
	c.radial_segments = 8
	c.rings = 1
	mi.mesh = c
	mi.material_override = mat
	genitore.add_child(mi)
	var d := b - a
	var l := d.length()
	var y := d / l
	var x := y.cross(Vector3.FORWARD if absf(y.z) < .9 else Vector3.RIGHT).normalized()
	mi.transform = Transform3D(Basis(x, y * l, x.cross(y)), a + d * .5)
	return mi


## I modelli del capitolo (Produzione/Laboratorio/PROMPT_MODELLI.md): `<nome>_before.glb` nel Prima,
## `<nome>_after.glb` nel Dopo (se c'è solo l'after, vale per tutte e due).
const MODELLI := "res://Game/Laboratorio/modelli/%s_%s.glb"
var _modelli := {}
func modello(nome: String, p: Vector3, yaw: float, e: int, genitore: Node3D = null) -> Node3D:
	var chiave := nome + str(e)
	if not _modelli.has(chiave):
		var percorso := MODELLI % [nome, "before" if e == PRIMA else "after"]
		if not ResourceLoader.exists(percorso):
			percorso = MODELLI % [nome, "after"]
		_modelli[chiave] = load(percorso)
	var n: Node3D = (_modelli[chiave] as PackedScene).instantiate()
	(genitore if genitore else self).add_child(n)
	n.position = p
	n.rotation_degrees.y = yaw
	L._strato(n, e)
	return n


## Scaffalatura `scaffale_magazzino` (1,5 × 2 × 0,5 m, ripiani a RIPIANI), fronte verso +Z ruotato di
## `yaw`. `contenuto`: [ripiano 0-4, "ph"|"s7", nome, spostamento lungo il ripiano, yaw dell'oggetto,
## (alzata)]. `piega`: gradi di inclinazione laterale (nel Dopo, lo scaffale ha ceduto un poco).
func scaffale(p: Vector3, yaw: float, e: int, contenuto: Array, piega := 0.0) -> Node3D:
	var r := modello("scaffale_magazzino", p, yaw, e)
	r.name = "Scaffale"
	r.rotation_degrees.z = piega * .5
	var corpo := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = SCAFFALE
	forma.shape = box
	forma.position = Vector3(0, SCAFFALE.y * .5, 0)
	corpo.add_child(forma)
	r.add_child(corpo)
	L._strato(r, e)
	for c: Array in contenuto:
		var q: float = RIPIANI[int(c[0])] + (float(c[5]) if c.size() > 5 else 0.0)
		var dove := r.global_transform * Vector3(float(c[3]), q, 0)
		var y := yaw + float(c[4])
		var o: Node3D = _ph(c[2], dove, y, e) if c[1] == "ph" else _s7(c[2], dove, y, e)
		o.rotation_degrees.z += piega * .5
	return r


## Canalina portacavi da `a` a `b` (orizzontale), in moduli `canalina_soffitto` da 2 m (allungati appena
## perché la fila torni giusta); dove il soffitto è più alto dei tiranti del modello (0,7 m), i tiranti
## proseguono fino a `tetto`.
func canalina(a: Vector3, b: Vector3, tetto: float) -> void:
	var d := b - a
	var l := d.length()
	var x := d / l
	var n := maxi(1, roundi(l / 2.0))
	var passo := l / n
	var yaw := rad_to_deg(atan2(-x.z, x.x))
	for e in [PRIMA, DOPO]:
		for i in n:
			var c := a + x * passo * (i + .5)
			var m := modello("canalina_soffitto", c, yaw, e)
			m.scale = Vector3(passo / 2.0, 1, 1)
			if tetto - (c.y + .7) > .05:
				for t in [-.72, .72]:
					var piede := m.global_transform * Vector3(t, .69, .162)
					var tirante := Node3D.new()
					add_child(tirante)
					_cilindro(tirante, piede, Vector3(piede.x, tetto, piede.z), .008, _mat["zinco%d" % e])
					L._strato(tirante, e)


## Una linea di tubi a muro lungo `d` (orizzontale) da `a`, in segmenti `tubazioni` da 2 m, con una
## staffetta verso il muro (`muro`) a ogni giunto. Nel file del modello i pezzi del set (tubo, curva,
## valvola, staffa) sono un'unica mesh: ogni segmento è un tubo con la sua valvola.
func linea_tubi(a: Vector3, d: Vector3, pezzi: int, muro: Vector3) -> void:
	var x := d.normalized()
	var yaw := rad_to_deg(atan2(-x.z, x.x))
	for e in [PRIMA, DOPO]:
		var r := Node3D.new()
		add_child(r)
		for i in pezzi:
			modello("tubazioni", a + x * (2.0 * i + 1.0), yaw, e)
		for i in pezzi + 1:
			var p := a + x * 2.0 * i
			_cubo(r, p + muro * .075, Vector3(.04, .04, .04) + Vector3(absf(muro.x), 0, absf(muro.z)) * .15, _mat["zinco%d" % e])
			_cubo(r, p - Vector3.UP * .06, Vector3(.03, .1, .03), _mat["zinco%d" % e])
		L._strato(r, e)


## Un fascio di cavi che scende dalla canalina lungo il muro fino a `fino` (quota), con le fascette.
func calata_cavi(alto: Vector3, fino: float) -> void:
	for e in [PRIMA, DOPO]:
		var r := Node3D.new()
		r.name = "CalataCavi"
		add_child(r)
		var cavo: Material = _mat["cavo%d" % e]
		for k in 3:
			var off := Vector3(0, 0, (k - 1) * .035)
			_cilindro(r, alto + off, Vector3(alto.x, fino, alto.z) + off, .014, cavo if k != 2 else _mat["rosso0"])
		var y := fino + .3
		while y < alto.y:
			_cubo(r, Vector3(alto.x, y, alto.z), Vector3(.05, .02, .14), _mat["zinco%d" % e])
			y += .6
		L._strato(r, e)

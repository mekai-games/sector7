extends Node3D
## La città oltre la strada: suolo, banchine del canale, palazzi lungo il canale e skyline lontano.
## Gli stessi edifici esistono nelle due epoche: nel PRIMA intatti (materiali puliti, qualche
## finestra accesa, luci di segnalazione), nel DOPO coperti di verde, con cime spezzate e qualche
## torre crollata. Tutto è in MultiMesh (mesh LOD del kit) e non ha collisioni.

const KIT := "res://Overgrown/assets/SM_OC_"
const SKYLINE := preload("res://Game/Atmosfera/skyline.gdshader")
const LUCI := preload("res://Game/Atmosfera/luci_segnalazione.gdshader")
const MATERIALI_PRIMA := preload("res://Game/Atmosfera/materiali_prima.gd")
const CIELO := preload("res://Game/Atmosfera/cielo.gd")
const PRIMA := 0
const DOPO := 1
const CENTRO := Vector2(0, -62)
const CELLA_CITTA := 64.0
## Fascia del canale (z): niente torri sull'acqua.
const CANALE_Z := Vector2(-80.5, -57.5)
const TIPI := ["GlassTower", "GlassNeedle", "LimestoneExchange", "TerracottaStack", "ConcreteHabitat",
		"LimestoneCrown", "TerracottaFoundry", "ConcreteSwitchback", "GlassFault", "ConcreteDrift"]
## Tipi che nel PRIMA sembrano già danneggiati: solo nello skyline del DOPO.
const SOLO_DOPO := ["GlassFault", "ConcreteDrift"]
const ALBERI := ["RainTree", "Willow", "FanPalm"]
## Da dove partono (|x|) le file di palazzi lungo il canale e i muri di sponda: più vicino c'è il quartiere.
const INIZIO_FILE := {-42.0: 96.0, -80.0: 66.0}
const INIZIO_SPONDE := 64.0

var livello: Node3D
var lod := {}          # tipo -> [mesh LOD1, mesh LOD2]
var dimensioni := {}   # tipo -> AABB della LOD2
var prima_mesh := {}   # mesh originale -> copia con i materiali puliti
var skyline_mat := {}  # chiave -> ShaderMaterial
var rng := RandomNumberGenerator.new()


func costruisci(liv: Node3D) -> void:
	livello = liv
	rng.seed = 20251118
	for tipo in TIPI:
		lod[tipo] = [_mesh_lod("Prefab_%s_Assembled" % tipo, "_LOD1"), _mesh_lod("Prefab_%s_Assembled" % tipo, "_LOD2")]
		dimensioni[tipo] = (lod[tipo][1] as Mesh).get_aabb()
	_suolo()
	_banchine()
	_file_canale()
	_skyline()


# --- Caricamento ----------------------------------------------------------------

func _mesh_lod(asset: String, suffisso: String) -> Mesh:
	var scena := load(KIT + asset + ".gltf") as PackedScene
	var tmp := scena.instantiate()
	var risultato: Mesh = null
	for n in tmp.find_children("*", "MeshInstance3D", true, false):
		if suffisso == "" or n.name.ends_with(suffisso):
			risultato = (n as MeshInstance3D).mesh
			break
	tmp.free()
	return risultato


func _materiale_kit(asset: String, nome: String) -> StandardMaterial3D:
	var m := _mesh_lod(asset, "")
	for i in range(m.get_surface_count()):
		var mat := m.surface_get_material(i)
		if mat and mat.resource_name == nome:
			return mat as StandardMaterial3D
	return null


## Copia della mesh con i materiali puliti del PRIMA (e senza muschio).
func _pulita(m: Mesh) -> Mesh:
	if prima_mesh.has(m):
		return prima_mesh[m]
	var copia := m.duplicate() as Mesh
	for i in range(copia.get_surface_count()):
		var mat := copia.surface_get_material(i)
		if mat == null:
			continue
		if mat.resource_name in MATERIALI_PRIMA.FOGLIE_MUSCHIO:
			copia.surface_set_material(i, MATERIALI_PRIMA.nascosto())
			continue
		var p := MATERIALI_PRIMA.pulito(mat)
		if p:
			copia.surface_set_material(i, p)
	prima_mesh[m] = copia
	return copia


## Copia della mesh con lo shader dello skyline su ogni superficie.
func _da_skyline(m: Mesh, e: int) -> Mesh:
	var copia := m.duplicate() as Mesh
	for i in range(copia.get_surface_count()):
		var mat := copia.surface_get_material(i) as StandardMaterial3D
		if mat == null:
			continue
		if e == PRIMA:
			var p := MATERIALI_PRIMA.pulito(mat)
			if p:
				mat = p as StandardMaterial3D
		copia.surface_set_material(i, _shader_skyline(mat, e))
	return copia


func _shader_skyline(mat: StandardMaterial3D, e: int) -> ShaderMaterial:
	var chiave := "%s|%d" % [mat.resource_name, e]
	if skyline_mat.has(chiave):
		return skyline_mat[chiave]
	var s := ShaderMaterial.new()
	s.shader = SKYLINE
	s.set_shader_parameter("albedo_tex", mat.albedo_texture)
	s.set_shader_parameter("albedo_colore", mat.albedo_color)
	s.set_shader_parameter("ruvidita", clampf(mat.roughness, .4, 1.0))
	s.set_shader_parameter("metallo", mat.metallic * .5)
	var vetro := mat.resource_name.begins_with("Glass")
	s.set_shader_parameter("finestre", vetro and e == PRIMA)
	s.set_shader_parameter("rovina", e == DOPO)
	s.set_shader_parameter("muschio", 0.0 if vetro else .4)
	var p: Dictionary = CIELO.PROFILI[e]
	s.set_shader_parameter("nebbia", p.nebbia)
	s.set_shader_parameter("densita", p.densita * (1.7 if e == PRIMA else .55))
	s.set_shader_parameter("alleggerimento", .5 if e == PRIMA else .55)
	s.set_shader_parameter("sole_dir", CIELO.verso_sole(e))
	s.set_shader_parameter("sole_colore", p.sole_colore)
	s.set_shader_parameter("diffusione", p.diffusione_sole * 2.0)
	skyline_mat[chiave] = s
	return s


func _multi(mesh: Mesh, trasformazioni: Array, dati: Array, e: int, ombre := false) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = trasformazioni.size()
	for i in range(trasformazioni.size()):
		mm.set_instance_transform(i, trasformazioni[i])
		mm.set_instance_custom_data(i, dati[i] if i < dati.size() else Color(1e5, 0, 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ombre \
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	livello._strato(mi, e)
	return mi


## L'AABB di una MultiMesh è unica. Le celle evitano di inviare le torri dietro la camera.
func _multi_celle(mesh: Mesh, trasformazioni: Array, dati: Array, e: int) -> void:
	var celle := {}
	for i in range(trasformazioni.size()):
		var p: Vector3 = trasformazioni[i].origin
		var cella := Vector2i(floori(p.x / CELLA_CITTA), floori(p.z / CELLA_CITTA))
		if not celle.has(cella):
			celle[cella] = [[], []]
		celle[cella][0].append(trasformazioni[i])
		if i < dati.size():
			celle[cella][1].append(dati[i])
	for gruppo: Array in celle.values():
		_multi(mesh, gruppo[0], gruppo[1], e)


# --- Suolo e banchine -----------------------------------------------------------------

## Terreno oltre i palazzi della strada (solo visivo): asfalto con le coordinate del mondo.
func _suolo() -> void:
	# Tra la strada e |x| 54 (dal canale a z 16) c'è il quartiere con il suo suolo e le scale del sottopasso.
	var pezzi := [Rect2(-320, 16, 640, 300), Rect2(-320, -57.6, 266, 73.6), Rect2(54, -57.6, 266, 73.6),
			Rect2(-320, -320, 313.3, 239.6), Rect2(6.7, -320, 313.3, 239.6), Rect2(-6.7, -320, 13.4, 180)]
	var nomi := ["Asphalt", "Asphalt_Overgrown"]
	for e in [PRIMA, DOPO]:
		var base := _materiale_kit("Street_SinkholeFlooded12m_Overgrown", nomi[e])
		var mat: StandardMaterial3D = base.duplicate() if base else StandardMaterial3D.new()
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_scale = Vector3.ONE / 9.0
		mat.albedo_color = Color("#d6d6d6") if e == PRIMA else Color("#b9bfb2")
		for r: Rect2 in pezzi:
			var m := MeshInstance3D.new()
			var piano := PlaneMesh.new()
			piano.size = r.size
			m.mesh = piano
			m.material_override = mat
			m.position = Vector3(r.position.x + r.size.x * .5, -.02, r.position.y + r.size.y * .5)
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)
			livello._strato(m, e)


## Muri di sponda del canale (kit QuayWall) da una parte e dall'altra del ponte.
func _banchine() -> void:
	var muro := _mesh_lod("Street_QuayWall_Overgrown", "")
	var t: Array = []
	# Da |x| 64: più vicino al ponte ci sono le sponde e i gradini del quartiere (Game/Mappa).
	for k in range(14):
		var s := Vector3(1, 1.18, 1)
		# Sponda nord (acqua verso -Z) e sponda sud (girata di 180°).
		t.append(Transform3D(Basis().scaled(s), Vector3(INIZIO_SPONDE + 8.0 * k, -2.6, -58.27)))
		t.append(Transform3D(Basis().scaled(s), Vector3(-INIZIO_SPONDE - 8.0 * (k + 1), -2.6, -58.27)))
		t.append(Transform3D(Basis(Vector3.UP, PI).scaled(s), Vector3(INIZIO_SPONDE + 8.0 * (k + 1), -2.6, -79.73)))
		t.append(Transform3D(Basis(Vector3.UP, PI).scaled(s), Vector3(-INIZIO_SPONDE - 8.0 * k, -2.6, -79.73)))
	for e in [PRIMA, DOPO]:
		var m: Mesh = _pulita(muro) if e == PRIMA else muro.duplicate()
		for i in range(m.get_surface_count()):
			var mat := m.surface_get_material(i)
			if mat and mat.resource_name == "SiltWater":
				m.surface_set_material(i, MATERIALI_PRIMA.nascosto())
		_multi(m, t, [], e)


# --- Palazzi lungo il canale ------------------------------------------------------------

func _file_canale() -> void:
	var per_mesh := {}   # [tipo, lod] -> [trasformazioni]
	# Le file partono dopo il quartiere (vie, scale del sottopasso, gradini sull'acqua).
	for fila_z: float in INIZIO_FILE:
		for lato in [-1.0, 1.0]:
			var x: float = INIZIO_FILE[fila_z]
			while x < 175.0:
				var tipo: String = TIPI[rng.randi() % 8]
				var box: AABB = dimensioni[tipo]
				var largo := box.size.x
				var h := rng.randf_range(.75, 1.25)
				var ox := x if lato > 0 else -x - largo
				var livello_lod := 0 if x < 90.0 else 1
				var chiave := [tipo, livello_lod]
				if not per_mesh.has(chiave):
					per_mesh[chiave] = []
				per_mesh[chiave].append(Transform3D(Basis().scaled(Vector3(1, h, 1)), Vector3(ox, 0, fila_z)))
				x += largo + rng.randf_range(.5, 3.0)
	for chiave in per_mesh:
		var mesh: Mesh = lod[chiave[0]][chiave[1]]
		_multi_celle(_pulita(mesh), per_mesh[chiave], [], PRIMA)
		_multi_celle(mesh, per_mesh[chiave], [], DOPO)


# --- Skyline ------------------------------------------------------------------------------

func _skyline() -> void:
	var per_tipo := {}   # tipo -> {"prima": [...], "dopo": [...], "dati": [...]}
	var cime: Array = []         # posizioni delle luci di segnalazione (PRIMA)
	var alberi: Array = []       # [tipo albero, trasformazione] (DOPO)
	var sole := CIELO.verso_sole(PRIMA)
	# Due anelli, con varchi, gruppi più fitti e altezze molto diverse: niente palizzata regolare.
	for anello in [[132.0, 122.0, 30, Vector2(.7, 1.45)], [212.0, 182.0, 40, Vector2(1.0, 1.95)]]:
		var n: int = anello[2]
		for i in range(n):
			if rng.randf() < .2:
				continue
			var a := TAU * (i + rng.randf_range(-.45, .45)) / n
			var r := rng.randf_range(.86, 1.06)
			var p := CENTRO + Vector2(sin(a) * anello[0], cos(a) * anello[1]) * r
			if p.y > CANALE_Z.x and p.y < CANALE_Z.y:
				continue
			# Dalla parte del sole dell'alba il cielo resta libero (visto dalla strada).
			var verso := Vector2(p.x, p.y - CENTRO.y).normalized()
			if verso.dot(Vector2(sole.x, sole.z).normalized()) > cos(deg_to_rad(17.0)):
				continue
			var tipo: String = TIPI[rng.randi() % TIPI.size()]
			var box: AABB = dimensioni[tipo]
			var h := lerpf(anello[3].x, anello[3].y, pow(rng.randf(), 1.6))
			var yaw := (rng.randi() % 4) * PI * .5 + rng.randf_range(-.06, .06)
			var base := Basis(Vector3.UP, yaw)
			var centro_locale := Vector3(box.position.x + box.size.x * .5, 0, box.position.z + box.size.z * .5)
			var origine := Vector3(p.x, 0, p.y) - base * centro_locale
			var t := Transform3D(base.scaled(Vector3(1, h, 1)), origine)
			# DOPO: cime spezzate, qualche torre crollata o inclinata.
			var td := t
			var taglio := 1e5
			var caso := rng.randf()
			if caso < .12:
				var asse := base * Vector3(1, 0, 0) if rng.randf() < .5 else base * Vector3(0, 0, 1)
				td = Transform3D(Basis(asse, rng.randf_range(.07, .14)) * t.basis, origine - Vector3(0, rng.randf_range(4, 14), 0))
				taglio = box.size.y * rng.randf_range(.35, .6)
			elif caso < .55:
				taglio = box.size.y * rng.randf_range(.45, .82)
			if not per_tipo.has(tipo):
				per_tipo[tipo] = {"prima": [], "dopo": [], "dati_prima": [], "dati_dopo": []}
			if not tipo in SOLO_DOPO:
				per_tipo[tipo].prima.append(t)
				per_tipo[tipo].dati_prima.append(Color(1e5, rng.randf(), 0, 0))
				if box.size.y * h > 105.0:
					cime.append(t * Vector3(centro_locale.x, box.size.y + 1.0, centro_locale.z))
			per_tipo[tipo].dopo.append(td)
			per_tipo[tipo].dati_dopo.append(Color(taglio, rng.randf(), 0, 0))
			# Verde: alberi alla base e sulle cime spezzate.
			if taglio < 1e4 and rng.randf() < .6:
				var cima := td * Vector3(centro_locale.x, taglio - 4.0, centro_locale.z)
				alberi.append([ALBERI[rng.randi() % 3], Transform3D(Basis(Vector3.UP, rng.randf() * TAU)
						.scaled(Vector3.ONE * rng.randf_range(1.6, 2.6)), cima)])
			for k in range(rng.randi_range(0, 2)):
				var giro := rng.randf() * TAU
				var piede := Vector3(p.x, 0, p.y) + Vector3(cos(giro), 0, sin(giro)) * (box.size.x * .6 + rng.randf_range(2, 8))
				alberi.append([ALBERI[rng.randi() % 3], Transform3D(Basis(Vector3.UP, rng.randf() * TAU)
						.scaled(Vector3.ONE * rng.randf_range(1.4, 2.4)), piede)])
	for tipo in per_tipo:
		var mesh: Mesh = lod[tipo][1]
		var d: Dictionary = per_tipo[tipo]
		if not d.prima.is_empty():
			_multi_celle(_da_skyline(mesh, PRIMA), d.prima, d.dati_prima, PRIMA)
		_multi_celle(_da_skyline(mesh, DOPO), d.dopo, d.dati_dopo, DOPO)
	_alberi(alberi)
	_luci_segnalazione(cime)


func _alberi(alberi: Array) -> void:
	var per_tipo := {}
	for a in alberi:
		if not per_tipo.has(a[0]):
			per_tipo[a[0]] = []
		per_tipo[a[0]].append(a[1])
	for tipo in per_tipo:
		var mesh := _mesh_lod("Vegetation_%s_Mature" % tipo, "_LOD2")
		_multi_celle(mesh, per_tipo[tipo], [], DOPO)


## Luci rosse di segnalazione sulle torri più alte del PRIMA.
func _luci_segnalazione(cime: Array) -> void:
	if cime.is_empty():
		return
	var quad := QuadMesh.new()
	quad.size = Vector2(1.6, 1.6)
	var mat := ShaderMaterial.new()
	mat.shader = LUCI
	quad.material = mat
	var t: Array = []
	var dati: Array = []
	for c: Vector3 in cime:
		t.append(Transform3D(Basis(), c))
		dati.append(Color(rng.randf(), 0, 0, 0))
	_multi(quad, t, dati, PRIMA)

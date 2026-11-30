extends RefCounted
## Arredo della metro: oggetti dei cataloghi (Catalogo/GLB, PolyHaven, Overgrown) e manifesti,
## posati con raggi sulla collisione dei gusci. Niente è messo «a occhio»:
## - `terra()` cerca il pavimento sotto il punto e ci appoggia la base dell'oggetto;
## - `muro()` cerca il muro nella direzione data e ci appoggia il retro;
## - `sopra()` appoggia su un piano (tavolo, banco, cassa).
## Prima di tenerlo, ogni oggetto grande controlla di non entrare in muri o in altri oggetti:
## se ci entra prova a spostarsi di poco, altrimenti viene scartato e segnalato.

const PRIMA := 0
const DOPO := 1
const COMUNE := -1
const FINITURE := preload("res://Game/Settore7/materiali.gd")
const MANIFESTI := ["mercato", "orchestra", "radio", "sicurezza", "difesa", "osservatorio", "rete"]

var L: Node3D
var scene := {}
var scartati: Array[String] = []
var posati := 0
var _manifesto := 0


func _init(livello: Node3D) -> void:
	L = livello


# --- Caricamento --------------------------------------------------------------------------------

## `nome`: "c:chiave" (Catalogo/GLB, con le finiture del Settore 7 per epoca), "p:chiave"
## (PolyHaven), "o:Nome_Variante" (kit Overgrown; nel Prima i materiali si ripuliscono).
func _istanza(nome: String, ep: int) -> Node3D:
	var tipo := nome.left(2)
	var chiave := nome.substr(2)
	var n: Node3D
	match tipo:
		"c:":
			n = L.materiali_settore7.instantiate(chiave,
					FINITURE.Finitura.DEGRADATA if ep == DOPO else FINITURE.Finitura.INTATTA)
		"p:":
			var percorso := "res://ThirdParty/PolyHaven/%s/%s.gltf" % [chiave, chiave]
			if not scene.has(percorso):
				scene[percorso] = load(percorso)
			n = scene[percorso].instantiate()
		"o:":
			var percorso := "res://Overgrown/assets/SM_OC_%s.gltf" % chiave
			if not scene.has(percorso):
				scene[percorso] = load(percorso)
			n = L._istanza_kit(scene[percorso], L, chiave, Vector3.ZERO, 0.0, Vector3.ONE, ep, false)
			n.get_parent().remove_child(n)
	return n


func _limiti(n: Node3D) -> AABB:
	var box := AABB()
	var primo := true
	for m: Node in n.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var p: Node = m
		while p != null and p != n:
			t = (p as Node3D).transform * t
			p = p.get_parent()
		var b: AABB = t * (m as MeshInstance3D).get_aabb()
		box = b if primo else box.merge(b)
		primo = false
	return box


func _maschera(ep: int) -> int:
	return L.L_COMUNE | (L.L_EPOCA[0] | L.L_EPOCA[1] if ep == COMUNE else L.L_EPOCA[ep])


# --- Posa ---------------------------------------------------------------------------------------

## Appoggia l'oggetto sul pavimento sotto (x, z), con la quota di partenza `y` (cerca da y + 1,5 in giù).
func terra(nome: String, p: Vector3, yaw: float, ep: int, solido := true, scala := 1.0) -> Node3D:
	var spazio := L.get_world_3d().direct_space_state
	var r := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.5, 0), p + Vector3(0, -3, 0), _maschera(ep)))
	if r.is_empty():
		scartati.append("%s a %s: nessun pavimento" % [nome, p])
		return null
	return _posa(nome, r.position, yaw, ep, solido, scala, true)


## Appoggia su un piano: cerca la superficie più alta sotto il punto, entro 1,2 m.
func sopra(nome: String, p: Vector3, yaw: float, ep: int, scala := 1.0) -> Node3D:
	var spazio := L.get_world_3d().direct_space_state
	var r := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, .6, 0), p + Vector3(0, -1.2, 0), _maschera(ep)))
	if r.is_empty():
		scartati.append("%s a %s: nessun piano" % [nome, p])
		return null
	return _posa(nome, r.position, yaw, ep, false, scala, false)


## Appeso al soffitto: cerca il soffitto sopra `p` e ci aggancia la sommità dell'oggetto.
func soffitto(nome: String, p: Vector3, yaw: float, ep: int, scala := 1.0) -> Node3D:
	var spazio := L.get_world_3d().direct_space_state
	var r := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + Vector3(0, 4.0, 0), _maschera(ep)))
	if r.is_empty():
		scartati.append("%s a %s: nessun soffitto" % [nome, p])
		return null
	var n := _istanza(nome, ep)
	if n == null:
		return null
	n.scale = Vector3.ONE * scala
	n.rotation.y = deg_to_rad(yaw)
	var limiti := _limiti(n)
	n.position = r.position - Vector3(0, (limiti.position.y + limiti.size.y) * scala, 0)
	L.add_child(n)
	L._strato(n, ep)
	posati += 1
	return n


## Appeso al muro: dal punto `p` cerca il muro in direzione `verso` (orizzontale) e ci appoggia il
## retro dell'oggetto (il suo fronte guarda fuori dal muro, +Z locale).
func muro(nome: String, p: Vector3, verso: Vector3, ep: int, scala := 1.0) -> Node3D:
	var spazio := L.get_world_3d().direct_space_state
	var r := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + verso.normalized() * 3.0, _maschera(ep)))
	if r.is_empty():
		scartati.append("%s a %s: nessun muro verso %s" % [nome, p, verso])
		return null
	var normale: Vector3 = r.normal
	var n := _istanza(nome, ep)
	if n == null:
		return null
	n.scale = Vector3.ONE * scala
	var limiti := _limiti(n)
	var yaw := atan2(normale.x, normale.z)
	n.rotation.y = yaw
	# Il retro (z minima locale) tocca il muro; il centro verticale dell'oggetto sta alla quota di p.
	var dietro := -limiti.position.z * scala
	var centro_y := (limiti.position.y + limiti.size.y * .5) * scala
	n.position = r.position + normale * (dietro + .005) + Vector3(0, p.y - r.position.y - centro_y, 0)
	L.add_child(n)
	L._strato(n, ep)
	posati += 1
	return n


func _posa(nome: String, punto: Vector3, yaw: float, ep: int, solido: bool, scala: float, sposta: bool) -> Node3D:
	var n := _istanza(nome, ep)
	if n == null:
		return null
	n.scale = Vector3.ONE * scala
	n.rotation.y = deg_to_rad(yaw)
	var limiti := _limiti(n)
	n.position = punto - Vector3(0, limiti.position.y * scala, 0)
	L.add_child(n)
	if solido and limiti.size.length() * scala > .45:
		var tentativi := [Vector3.ZERO] if not sposta else [Vector3.ZERO,
				Vector3(.15, 0, 0), Vector3(-.15, 0, 0), Vector3(0, 0, .15), Vector3(0, 0, -.15),
				Vector3(.3, 0, 0), Vector3(-.3, 0, 0), Vector3(0, 0, .3), Vector3(0, 0, -.3)]
		var base := n.position
		var libero := false
		for d: Vector3 in tentativi:
			n.position = base + d
			if not _urta(n, limiti, scala, ep):
				libero = true
				break
		if not libero:
			scartati.append("%s a %s: urta muri o arredi" % [nome, punto])
			n.queue_free()
			return null
		_collisione(n, limiti, scala, ep)
	L._strato(n, ep)
	posati += 1
	return n


## Il volume dell'oggetto (ristretto di 3 cm, sollevato di 3 cm dal pavimento) tocca qualcosa?
func _urta(n: Node3D, limiti: AABB, scala: float, ep: int) -> bool:
	var forma := BoxShape3D.new()
	forma.size = (limiti.size * scala - Vector3(.06, .06, .06)).max(Vector3(.02, .02, .02))
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forma
	var centro := (limiti.position + limiti.size * .5) * scala
	q.transform = Transform3D(Basis(Vector3.UP, n.rotation.y), n.position + centro.rotated(Vector3.UP, n.rotation.y) + Vector3(0, .03, 0))
	q.collision_mask = _maschera(ep)
	return not L.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## La collisione dell'oggetto: un involucro convesso per ogni sua mesh, non la scatola che lo
## contiene tutto. Con la scatola un pannello di controsoffitto caduto di sbieco, un carrello,
## un tavolo con le panche diventavano muri invisibili alti quanto il loro punto più alto.
var _involucri := {}


func _collisione(n: Node3D, limiti: AABB, scala: float, ep: int) -> void:
	var corpo := StaticBody3D.new()
	n.add_child(corpo)
	for m: Node in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null or mi.get_aabb().size.length() < .12:
			continue
		if not _involucri.has(mi.mesh):
			_involucri[mi.mesh] = mi.mesh.create_convex_shape(true, true)
		var t := Transform3D.IDENTITY
		var p: Node = mi
		while p != null and p != n:
			t = (p as Node3D).transform * t
			p = p.get_parent()
		var cs := CollisionShape3D.new()
		cs.shape = _involucri[mi.mesh]
		cs.transform = t
		corpo.add_child(cs)


# --- Manifesti ----------------------------------------------------------------------------------

## Un manifesto 1,52 × 0,71 m appoggiato al muro dietro `p` (cercato in direzione `verso`),
## con cornice. Nel Dopo è la versione consumata, con gli angoli strappati.
func manifesto(p: Vector3, verso: Vector3, ep: int, nome := "", larghezza := 1.52, cornice := true, stacco := .012) -> void:
	var spazio := L.get_world_3d().direct_space_state
	var r := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + verso.normalized() * 3.0, _maschera(ep)))
	if r.is_empty():
		scartati.append("manifesto a %s: nessun muro" % p)
		return
	if nome == "":
		nome = MANIFESTI[_manifesto % MANIFESTI.size()]
		_manifesto += 1
	var normale: Vector3 = r.normal
	var altezza := larghezza * 478.0 / 1024.0
	var radice := Node3D.new()
	radice.position = Vector3(r.position.x, p.y, r.position.z) + normale * stacco
	radice.rotation.y = atan2(normale.x, normale.z)
	L.add_child(radice)
	var foglio := MeshInstance3D.new()
	var piano := QuadMesh.new()
	piano.size = Vector2(larghezza, altezza)
	foglio.mesh = piano
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://Game/Metro/manifesti/%s_%s.png" % [nome, "dopo" if ep == DOPO else "prima"])
	m.roughness = .55 if ep == PRIMA else .9
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = .5
	foglio.material_override = m
	radice.add_child(foglio)
	if cornice:
		var c := StandardMaterial3D.new()
		c.albedo_color = Color("#2f4a42") if ep == PRIMA else Color("#3a3328")
		c.metallic = .4
		c.roughness = .5 if ep == PRIMA else .85
		for lato in [Vector3(0, altezza * .5 + .02, -.005), Vector3(0, -altezza * .5 - .02, -.005)]:
			var b := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(larghezza + .08, .04, .03)
			b.mesh = box
			b.material_override = c
			b.position = lato
			radice.add_child(b)
		for lato in [Vector3(larghezza * .5 + .02, 0, -.005), Vector3(-larghezza * .5 - .02, 0, -.005)]:
			var b := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(.04, altezza, .03)
			b.mesh = box
			b.material_override = c
			b.position = lato
			radice.add_child(b)
	L._strato(radice, ep)
	posati += 1


func resoconto() -> void:
	print("ARREDO posati %d, scartati %d" % [posati, scartati.size()])
	for s in scartati:
		print("ARREDO scartato: ", s)

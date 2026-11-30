extends StaticBody3D
## Il lucchetto sulla porta di servizio del 29 (torre/piano_29.gd): una catena passata nella maniglia e
## nell'occhiello del telaio, chiusa da un lucchetto d'ottone. Si apre solo sparandogli (giocatore.gd chiama
## `colpito` come per le creature): scintille, il lucchetto salta via, la catena cade. Sullo strato dei corpi
## delle creature: i colpi lo prendono, il giocatore (e il passaggio della porta aperta) no.

signal rotto

const L_COLPI := 512

var livello: Node
var e_rotto := false
## giocatore.gd: niente sangue sui colpi.
var sanguina := false
var _pezzi: Array[Node3D] = []
var _rotti: Array[RigidBody3D] = []
var _posa: Array[Transform3D] = []


func prepara(liv: Node) -> void:
	livello = liv
	collision_layer = L_COLPI
	collision_mask = 0
	var ottone := StandardMaterial3D.new()
	ottone.albedo_color = Color(.55, .42, .2)
	ottone.metallic = .9
	ottone.roughness = .38
	var acciaio := StandardMaterial3D.new()
	acciaio.albedo_color = Color(.36, .36, .37)
	acciaio.metallic = .95
	acciaio.roughness = .45
	var ruggine := StandardMaterial3D.new()
	ruggine.albedo_color = Color(.24, .15, .1)
	ruggine.metallic = .6
	ruggine.roughness = .8
	# Il corpo del lucchetto.
	var corpo := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(.055, .06, .024)
	corpo.mesh = b
	corpo.material_override = ottone
	corpo.position = Vector3(0, -.03, 0)
	add_child(corpo)
	_pezzi.append(corpo)
	# L'arco.
	var arco := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = .016
	t.outer_radius = .024
	t.rings = 14
	t.ring_segments = 6
	arco.mesh = t
	arco.material_override = acciaio
	arco.rotation_degrees = Vector3(90, 0, 0)
	arco.position = Vector3(0, .008, 0)
	add_child(arco)
	_pezzi.append(arco)
	# La catena: anelli che pendono dalla maniglia al lucchetto e tornano verso il telaio.
	for i in 9:
		var anello := MeshInstance3D.new()
		var ta := TorusMesh.new()
		ta.inner_radius = .009
		ta.outer_radius = .015
		ta.rings = 8
		ta.ring_segments = 5
		anello.mesh = ta
		anello.material_override = ruggine
		var f := float(i) / 8.0
		anello.position = Vector3(lerpf(-.16, .1, f), .04 + sin(f * PI) * -.05, -.005)
		anello.rotation_degrees = Vector3(90 if i % 2 == 0 else 0, 0, 90)
		add_child(anello)
		_pezzi.append(anello)
	for p in _pezzi:
		_posa.append(p.transform)
	var forma := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(.12, .14, .08)
	forma.shape = box
	add_child(forma)


## Un colpo: il lucchetto salta (basta uno).
func colpito(_danno: float, punto: Vector3, normale: Vector3, dir: Vector3) -> void:
	if e_rotto:
		return
	e_rotto = true
	collision_layer = 0
	var effetti: Node = livello.get_node_or_null("Effetti")
	if effetti:
		effetti.impatto(punto, normale)
	var s: Node = livello.get("suoni")
	if s:
		s.suona("calcio_muro", global_position, 2.0)
		s.suona("ui_clic", global_position, 4.0)
	for p in _pezzi:
		var rb := RigidBody3D.new()
		rb.collision_layer = 0
		rb.collision_mask = 1
		rb.mass = .3
		var f := CollisionShape3D.new()
		var sf := SphereShape3D.new()
		sf.radius = .02
		f.shape = sf
		rb.add_child(f)
		livello.add_child(rb)
		rb.global_transform = p.global_transform
		p.reparent(rb)
		rb.linear_velocity = dir * randf_range(1.5, 3.5) + Vector3(randf_range(-.6, .6), randf_range(.5, 1.5), randf_range(-.6, .6))
		rb.angular_velocity = Vector3(randf_range(-12, 12), randf_range(-12, 12), randf_range(-12, 12))
		_rotti.append(rb)
		rb.create_tween().tween_callback(rb.set.bind("freeze", true)).set_delay(4.0)
	rotto.emit()


## Checkpoint: rotto resta rotto (i pezzi spariscono), intero torna com'era.
func ripristina(rotto_ora: bool) -> void:
	if rotto_ora == e_rotto:
		return
	if rotto_ora:
		e_rotto = true
		collision_layer = 0
		for p in _pezzi:
			p.hide()
		return
	e_rotto = false
	collision_layer = L_COLPI
	for i in _pezzi.size():
		var p := _pezzi[i]
		if p.get_parent() != self:
			p.reparent(self)
		p.transform = _posa[i]
		p.show()
	for rb in _rotti:
		if is_instance_valid(rb):
			rb.queue_free()
	_rotti.clear()

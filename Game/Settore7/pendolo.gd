extends Node3D
## Twin gimbals with a common pivot. The damaged assembly has locked bearings and residual power.

var broken := false
var powered := true
var outer: Node3D
var inner: Node3D
var core: StandardMaterial3D
var indicator: StandardMaterial3D
var lamp: OmniLight3D
var elapsed := 0.0


func build(damaged: bool) -> void:
	broken = damaged
	name = "Pendulum - seized" if damaged else "Pendulum - operational"
	var frame := _paint(Color("#434943") if damaged else Color("#486364"), .73, .35)
	var housing := _paint(Color("#303a36") if damaged else Color("#35484b"), .74, .30)
	var steel := _paint(Color("#6f6652") if damaged else Color("#9da5a1"), .55, .76)
	var insulated := _paint(Color("#373932"), .90, .04)
	var ceramic := _paint(Color("#a17e4b") if damaged else Color("#b0a382"), .69, .16)
	var tint := Color("#88bf8b") if damaged else Color("#91d8f0")
	core = _paint(tint.darkened(.2), .29, .08)
	core.emission_enabled = true
	core.emission = tint
	indicator = _paint(tint, .38, .0)
	indicator.emission_enabled = true
	indicator.emission = Color("#78d599")

	var base := Node3D.new()
	base.name = "Base"
	add_child(base)
	_cylinder(base, Vector3(0,.09,0), 1.00, .18, housing)
	_cylinder(base, Vector3(0,.244,0), .92, .128, frame)
	_cylinder(base, Vector3(0,.324,0), .82, .034, steel)
	for i in range(12):
		var a := TAU * i / 12.0
		var v := Vector3(sin(a), 0, cos(a))
		_cylinder(base, v * .752 + Vector3.UP * .350, .023, .036, steel, 6)
		var vent := _box(base, v * .923 + Vector3.UP * .237, Vector3(.105,.057,.028), insulated)
		vent.rotation.y = a

	var mount_y := 1.44
	for side in [-1, 1]:
		_box(base, Vector3(side * .74,.731,0), Vector3(.23,.79,.51), housing)
		_rod(base, Vector3(side * .82,.36,.26), Vector3(side * .88,1.42,.064), .058, steel)
		_rod(base, Vector3(side * .84,.36,-.29), Vector3(side * .89,1.42,-.064), .061, housing)
		var bearing := _cylinder(base, Vector3(side*.87,mount_y,0), .168,.224, frame)
		bearing.rotation_degrees.z = 90
		var face := _cylinder(base, Vector3(side*.986,mount_y,0), .10,.026, steel)
		face.rotation_degrees.z = 90
		for port in [-1, 1]:
			_rod(base, Vector3(side*.53,.368,port*.32), Vector3(side*.95,.31,port*.56),.022,insulated)
			_rod(base, Vector3(side*.95,.31,port*.56), Vector3(side*1.08,.10,port*.63),.022,insulated)

	outer = Node3D.new()
	outer.name = "Anello_A"
	outer.position = Vector3(0,mount_y,0)
	add_child(outer)
	_ring(outer, .735,.043, steel, 52)
	inner = Node3D.new()
	inner.name = "Anello_B"
	outer.add_child(inner)
	_ring(inner, .527,.033, frame, 44)
	for side in [-1,1]:
		_rod(outer, Vector3(side*.726,0,0), Vector3(side*.914,0,0), .064, steel)
		var joint := _cylinder(outer, Vector3(0,side*.622,0), .092,.22, steel)
		joint.rotation_degrees.x = 3 if damaged else 0
		_rod(inner, Vector3(0,side*.27,0), Vector3(0,side*.525,0), .027, ceramic)

	var nucleus := Node3D.new()
	nucleus.name = "Nucleo"
	inner.add_child(nucleus)
	var globe := _paint(tint.darkened(.35), .16, .34)
	globe.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	globe.albedo_color.a = .28 if not damaged else .37
	globe.cull_mode = BaseMaterial3D.CULL_DISABLED
	_sphere(nucleus, Vector3.ZERO, .222, globe)
	_cylinder(nucleus, Vector3.ZERO, .067, .274, core)
	_sphere(nucleus, Vector3.ZERO, .116, core)
	for side in [-1, 1]:
		_cylinder(nucleus, Vector3(0,side*.235,0), .092,.049, steel)
		_cylinder(nucleus, Vector3(0,side*.264,0), .046,.042, ceramic)
	if damaged:
		var crack := _paint(Color("#242b26"), .83, 0.0)
		var path := [Vector3(-.131,.162,.101), Vector3(-.082,.076,.194),
			Vector3(-.113,-.027,.192), Vector3(.045,-.138,.175), Vector3(.102,-.175,.108)]
		for i in range(path.size() - 1):
			_rod(nucleus, path[i], path[i+1], .007, crack, 6)
		_rod(nucleus, path[1], Vector3(.037,.077,.205), .005, crack, 6)
		outer.rotation_degrees.x = 23
		inner.rotation_degrees.z = -34
	else:
		outer.rotation_degrees.x = -28
		inner.rotation_degrees.y = 32

	var panel := Node3D.new()
	panel.name = "Console"
	panel.position = Vector3(0, .0, -.92)
	add_child(panel)
	_box(panel, Vector3(0,.39,0), Vector3(.37,.78,.27), frame)
	var face := Node3D.new()
	face.position = Vector3(0,.87,0)
	face.rotation_degrees.x = -25 if not damaged else -34
	panel.add_child(face)
	_box(face, Vector3.ZERO, Vector3(.63,.13,.42), housing)
	_box(face, Vector3(-.11,.073,-.031), Vector3(.27,.024,.158), insulated)
	for i in range(3):
		_box(face, Vector3(.08+i*.057,.083,-.018), Vector3(.024,.024,.039),
			indicator if i < 2 and not damaged else ceramic)
	for i in range(5):
		_box(face, Vector3(-.19 + i * .041, .089, -.025 + .017 * (i % 2)), Vector3(.028,.008,.013), indicator)
	for side in [-1, 1]:
		var feet := Vector3(side * .32, .066, -.27)
		_rod(panel, Vector3(0,.16,.025), feet, .019, insulated)
		_rod(panel, feet, Vector3(side * .53,.07,.095), .019, insulated)

	lamp = OmniLight3D.new()
	lamp.position = Vector3(0,mount_y,.0)
	lamp.light_color = tint
	lamp.omni_range = 4.1 if not damaged else 2.8
	var layer := 4 if damaged else 2
	lamp.light_cull_mask = 1 | layer
	lamp.layers = layer
	add_child(lamp)
	_set_energy()


func set_power(value: bool) -> void:
	powered = value
	_set_energy()


func _set_energy() -> void:
	core.emission_energy_multiplier = (.58 if broken else 1.9) if powered else .025
	indicator.emission_energy_multiplier = .9 if powered and not broken else .0
	lamp.light_energy = (.54 if broken else 1.37) if powered else 0.0


func _process(delta: float) -> void:
	if not is_instance_valid(lamp) or not powered:
		return
	elapsed += delta
	if broken:
		lamp.light_energy = .51 + .075 * sin(elapsed * 2.4)
	else:
		outer.rotate_x(delta * .55)
		inner.rotate_y(delta * .81)
		lamp.light_energy = 1.24 + .14 * sin(elapsed * 1.7)


func _paint(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func _mesh(parent: Node3D, p: Vector3, mesh: PrimitiveMesh, mat: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.position = p
	n.mesh = mesh
	n.material_override = mat
	parent.add_child(n)
	return n


func _box(parent: Node3D, p: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	return _mesh(parent,p,shape,mat)


func _cylinder(parent: Node3D, p: Vector3, r: float, height: float, mat: Material, sides := 32) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.top_radius = r
	shape.bottom_radius = r
	shape.height = height
	shape.radial_segments = sides
	shape.rings = 1
	return _mesh(parent,p,shape,mat)


func _rod(parent: Node3D, a: Vector3, b: Vector3, r: float, mat: Material, sides := 12) -> void:
	var n := _cylinder(parent, (a+b)*.5, r, a.distance_to(b),mat,sides)
	n.quaternion = Quaternion(Vector3.UP,(b-a).normalized())


func _ring(parent: Node3D, radius: float, thickness: float, mat: Material, segments: int) -> void:
	var shape := TorusMesh.new()
	shape.inner_radius = radius - thickness
	shape.outer_radius = radius + thickness
	shape.rings = segments
	shape.ring_segments = 10
	_mesh(parent,Vector3.ZERO,shape,mat).rotation_degrees.x = 90


func _sphere(parent: Node3D, p: Vector3, r: float, mat: Material) -> void:
	var shape := SphereMesh.new()
	shape.radius = r
	shape.height = r*2
	shape.radial_segments = 32
	shape.rings = 16
	_mesh(parent,p,shape,mat)

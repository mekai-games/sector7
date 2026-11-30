extends Node3D
## Double pocket door. The powered leaves use a shared safety zone.
## The damaged leaves only travel after the player releases the jam.

const MATERIALS := preload("res://Game/Settore7/materiali.gd")
const BEFORE := 0
const AFTER := 1
const DRIVE_SOUND := preload("res://Demo/Bunker/Audio/paratia_servo.wav")
const JAM_SOUND := preload("res://Demo/Bunker/Audio/paratia_grippata.wav")

var game
var fabric := MATERIALS.new()
var powered := true
var door_width: float
var door_height: float
var leaves: Array[Array] = [[], []]
var motion: Array[Tween] = [null, null]
var signals: Array[MeshInstance3D] = []
var header_segments: Array[MeshInstance3D] = []
var force_areas: Array[Area3D] = []
var release_handles: Array[Node3D] = []
var automatic_open := false
var forced := false
var forcing := false
var half_open := false
var audio: AudioStreamPlayer3D
var panel_glow: StandardMaterial3D
var open_glow: StandardMaterial3D
var alarm_glow: StandardMaterial3D
var travel_glow: StandardMaterial3D
var portal_id: String
var sensor_reach: float
var travel_time: float


func build(level, at: Vector3, width: float, height: float, condition_label: String, code: String,
		broken_ajar := false, reach := 2.18, travel := 1.08) -> void:
	game = level
	position = at
	door_width = width
	door_height = height
	name = condition_label
	half_open = broken_ajar
	portal_id = code
	sensor_reach = reach
	travel_time = travel
	panel_glow = _finish(Color("#497e86"), .48, .10, 1.18)
	open_glow = _finish(Color("#78dcd5"), .34, .10, 1.46)
	alarm_glow = _finish(Color("#79523c"), .76, .11)
	travel_glow = _finish(Color("#e6af5c"), .44, .07, 1.65)
	audio = AudioStreamPlayer3D.new()
	audio.max_distance = 7.0
	audio.volume_db = -16.0
	audio.unit_size = 1.15
	add_child(audio)

	for era in [BEFORE, AFTER]:
		_assemble(era)

	for face in [-1, 1]:
		var focus := to_global(Vector3(.52, 1.22, face * .40))
		var area: Area3D = game.usabile(focus, Vector3(1.18, .80, .32), AFTER, _prompt, force_open)
		area.global_rotation.y = global_rotation.y
		force_areas.append(area)


func _assemble(era: int) -> void:
	var healthy := era == BEFORE
	var materials := {
		"frame": _metal(Color("#344654") if healthy else Color("#4f554c"), healthy, .54, .46),
		"armor": _metal(Color("#526a79") if healthy else Color("#575f56"), healthy, .49, .25),
		"trim": _metal(Color("#8998a0") if healthy else Color("#7b7c68"), healthy, .48, .56),
		"seal": _finish(Color("#263037") if healthy else Color("#36382f"), .76, .10),
		"warning": _finish(Color("#b08e4e") if healthy else Color("#786347"), .64, .08),
		"glass": _finish(Color("#14262e") if healthy else Color("#303a33"), .27 if healthy else .67, .20),
		"rivet": _finish(Color("#a1aaa5") if healthy else Color("#7c6e56"), .58, .45),
	}
	var width := door_width
	var height := door_height
	var crash_beam := _metal(Color("#4a5f6a") if healthy else Color("#675f51"), healthy, .57, .38)
	for side in [-1, 1]:
		var edge := width * .5 * float(side)
		_pocket(side, era, materials)
		_box(self, Vector3(edge, height * .49, 0), Vector3(.18, height * .98, .44), materials.frame, era)
		for facing in [-1.0, 1.0]:
			_box(self, Vector3(edge, height*.53, .229*facing), Vector3(.123, height*.82, .043), materials.seal, era)
			_box(self, Vector3(edge + side*.047, height*.53, .254*facing),
				Vector3(.018, height*.79, .012), materials.trim, era)
			for end_y in [.11, height-.15]:
				_fastener(self, Vector3(edge, end_y, .236*facing), materials.rivet, era)
			for i in range(2):
				var x: float = edge + side * .016
				if healthy or side < 0:
					_indicator(self, Vector3(x, height * (.29 + i*.41), .254*facing), Vector3(.025, .25, .013), era)
				else:
					_box(self, Vector3(x, height * (.29 + i*.41), .254*facing),
						Vector3(.025, .25, .013), materials.glass, era)
		_leaf(side, era, materials, crash_beam)

	_box(self, Vector3(0, height + .073, 0), Vector3(width + .25, .18, .49), materials.frame, era)
	_box(self, Vector3(0, .017, 0), Vector3(width, .028, .48), materials.seal, era)
	for z in [-.102, .102]:
		_box(self, Vector3(0, .032, z), Vector3(width * .966, .005, .029), materials.trim, era)
	for facing in [-1.0, 1.0]:
		_box(self, Vector3(0, height + .074, facing*.258), Vector3(width*.53, .088, .028), materials.glass, era)
		for i in range(5):
			var pos := Vector3((i - 2) * width*.084, height + .074, facing*.273)
			var module := _indicator(self, pos, Vector3(width*.061, .025, .010), era)
			if healthy:
				header_segments.append(module)
		for x in [-width*.23, width*.23]:
			for height_offset in [.043, .105]:
				_fastener(self, Vector3(x, height + height_offset, facing*.275), materials.rivet, era)
		for side in [-1, 1]:
			var mount := _box(self, Vector3(side*width*.404, height+.007, facing*.237),
				Vector3(.189, .271, .064), materials.trim, era)
			mount.rotation_degrees.z = side * -22.0
			mount.scale *= .80
			_box(mount, Vector3(0, 0, facing*.038), Vector3(.142, .219, .024), materials.frame, era)
			_disc(mount, Vector3(0, -.031, facing*.051), materials.trim, era, .047, .014, 20)
			_disc(mount, Vector3(0, -.031, facing*.062), materials.glass, era, .033, .012, 20)
			if not healthy and side > 0:
				var fault := _box(mount, Vector3(0, -.032, facing*.070), Vector3(.059,.007,.004), materials.rivet, era)
				fault.rotation_degrees.z = -26
			if healthy:
				_indicator(mount, Vector3(0, .054, facing*.057), Vector3(.044,.014,.007), era)
			_fastener(mount, Vector3(0, -.093, facing*.059), materials.rivet, era)
			_fastener(self, Vector3(side*width*.425, height+.073, facing*.269), materials.rivet, era)
		_reader(facing, era, materials)


func _pocket(side: int, era: int, mat: Dictionary) -> void:
	var start := door_width * .51
	var stop := door_width * 1.05
	var span := stop - start
	var x := (start + stop) * .5 * side
	var height := door_height
	for facing in [-1.0, 1.0]:
		# Solid cover over the sliding hardware. The inner slot stays open.
		_box(self,Vector3(x,height*.5,.294*facing),Vector3(span,height,.045),mat.frame,era)
		_box(self,Vector3(x,height*.135,.322*facing),Vector3(span-.052,.17,.014),mat.armor,era)
		_box(self,Vector3(x,height*.855,.319*facing),Vector3(span-.052,.094,.012),mat.seal,era)
		for px in [start + .042, stop - .047]:
			for y in [.104, height-.095]:
				_fastener(self,Vector3(px*side,y,.321*facing),mat.rivet,era)
	_box(self,Vector3(stop*side,height*.5,0),Vector3(.031,height,.624),mat.trim,era)
	_box(self,Vector3(x,height+.015,0),Vector3(span,.033,.626),mat.frame,era)
	if era == BEFORE:
		var casing := StaticBody3D.new()
		casing.position = Vector3(x,height*.5,0)
		casing.collision_layer = 1
		casing.collision_mask = 0
		var bounds := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(span,height,.62)
		bounds.shape = shape
		casing.add_child(bounds)
		add_child(casing)


func _leaf(side: int, era: int, mat: Dictionary, bumper: Material) -> void:
	var healthy := era == BEFORE
	var half := door_width*.50
	var height := door_height
	var leaf := AnimatableBody3D.new()
	leaf.name = "Anta sinistra" if side < 0 else "Anta destra"
	leaf.sync_to_physics = false
	var home := half * .50 * float(side)
	if not healthy and half_open:
		home = door_width * (-.54 if side < 0 else .45)
	leaf.position = Vector3(home, 0, 0)
	add_child(leaf)
	leaves[era].append(leaf)

	var panel := Node3D.new()
	if not healthy:
		panel.rotation_degrees.z = side * (4.0 if side < 0 else 2.5)
		panel.position.z = side * .040
	leaf.add_child(panel)
	_box(panel, Vector3(0, height*.493, 0), Vector3(half - .014, height*.976, .147), mat.frame, era)
	_box(panel, Vector3(-side * (half*.5-.039), height*.495, 0), Vector3(.055, height*.958, .171), mat.seal, era)
	_box(panel, Vector3(side * (half*.5-.045), height*.496, 0), Vector3(.048, height*.89, .154), mat.trim, era)
	var seam_x := -side * (half*.5-.023)
	for z in [-.064, .064]:
		_box(panel, Vector3(seam_x, height*.493, z), Vector3(.026, height*.950, .024), mat.seal, era)
	_box(panel, Vector3(seam_x, height*.494, 0), Vector3(.022, height*.925, .064), mat.frame, era)

	for facing in [-1.0, 1.0]:
		var silhouette := PackedVector2Array([Vector2(-.438, .244), Vector2(-.438, .775),
			Vector2(-.294, .904), Vector2(.281, .904), Vector2(.427, .829),
			Vector2(.427, .385), Vector2(.282, .245)])
		_facet(panel, silhouette, Vector2(half * float(side), height), facing,
			.076, .139, mat.armor, mat.trim, era)
		var lower := PackedVector2Array([Vector2(-.437, .071), Vector2(-.437, .202),
			Vector2(-.324, .237), Vector2(.324, .237), Vector2(.436, .17), Vector2(.436, .071)])
		if healthy or side < 0:
			_facet(panel, lower, Vector2(half * float(side), height), facing, .076, .097, bumper, mat.frame, era)
		else:
			_box(panel, Vector3(side*.084, height*.14, facing*.10), Vector3(half*.68, height*.126, .049), mat.seal, era)
			for i in range(4):
				var slat := _box(panel, Vector3(0, height*(.103 + i*.027), facing*.127),
					Vector3(half*.64, .028, .031), mat.rivet, era)
				slat.rotation_degrees.z = -7 - i*2

		var grip_at := Vector3(side * half*.09, height*.522, facing*.144)
		if side > 0:
			_manual_release(panel, grip_at, facing, era, mat)
		else:
			_grip(panel, grip_at, facing, era, mat)

		for i in range(3):
			var hazard := _box(panel, Vector3(side*half*(-.30+i*.056), height*.762, facing*.145),
				Vector3(.043,.108,.011), mat.warning, era)
			hazard.rotation_degrees.z = -side * 26
		if side == -1:
			_lettering(panel, portal_id, Vector3(side*half*.008, height * .667, facing*.148), facing, era)
			if portal_id == "A-07":
				_lettering(panel, "CONTAINMENT", Vector3(0, height * .62, facing*.147),
					facing, era, .0012)

		var key_channel := Vector3(-side * half*.378, height * .52, facing*.148)
		_box(panel, key_channel, Vector3(.062, height*.39, .029), mat.seal, era)
		for i in range(3):
			var strip := key_channel + Vector3(0, .177 * (i-1), facing*.018)
			if healthy:
				_indicator(panel, strip, Vector3(.020,.129,.013), era)
			elif side < 0 and i == 0:
				_box(panel, strip, Vector3(.019,.131,.013), mat.warning, era)

		for y in [.13, height-.11]:
			_fastener(panel, Vector3(side*half*.40, y, facing*.087), mat.rivet, era)
		for point in [Vector2(-.364,.293), Vector2(.308,.438), Vector2(.269,.839), Vector2(-.311,.837)]:
			var at := Vector3(point.x * half * side, point.y * height, facing*.141)
			_disc(panel, at, mat.seal, era, .015, .006, 10)
			_disc(panel, at + Vector3(0,0,facing*.004), mat.rivet, era, .009, .007, 6)
		if not healthy:
			for mark in 2 if side < 0 else 3:
				var at := Vector3(half * (.15 - mark*.129) * side,
					height * ((.39 if side < 0 else .29) + mark*.048), facing * .141)
				var scrape := _box(panel, at,
					Vector3(half * (.192 + mark*.029), .008, .004), mat.trim, era)
				scrape.rotation_degrees.z = (-38 if side < 0 else 17) + mark * 13

	var shape := BoxShape3D.new()
	shape.size = Vector3(half, height, .185)
	var collision := CollisionShape3D.new()
	collision.position.y = height*.5
	collision.shape = shape
	leaf.add_child(collision)
	game._strato(leaf, era)


func _grip(parent: Node3D, at: Vector3, facing: float, era: int, mat: Dictionary) -> void:
	_box(parent, at, Vector3(.374, .092, .018), mat.trim, era)
	_box(parent, at + Vector3(0,0,facing*.012), Vector3(.330,.062,.010), mat.seal, era)
	for x in [-.166, .166]:
		_fastener(parent, at + Vector3(x,0,facing*.015), mat.rivet, era)
	for x in [-.112, .112]:
		_box(parent, at + Vector3(x,.004,facing*.023), Vector3(.025,.041,.031), mat.frame, era)
	_box(parent, at + Vector3(0,.009,facing*.044), Vector3(.249,.026,.026), mat.trim, era)


func _manual_release(parent: Node3D, at: Vector3, facing: float, era: int, mat: Dictionary) -> void:
	_box(parent, at, Vector3(.362,.141,.019), mat.trim, era)
	_box(parent, at + Vector3(0,0,facing*.012), Vector3(.320,.108,.014), mat.seal, era)
	for x in [-.158, .158]:
		_fastener(parent, at + Vector3(x, -.046, facing*.019), mat.rivet, era)
	var joint := at + Vector3(-.096, -.018, facing*.025)
	_box(parent, joint, Vector3(.079,.06,.027), mat.rivet, era)
	var lever := Node3D.new()
	lever.position = joint + Vector3(0, 0, facing*.017)
	parent.add_child(lever)
	_box(lever, Vector3(.11,0,0), Vector3(.246,.029,.028), mat.warning, era)
	if era == AFTER:
		lever.rotation_degrees.z = -10
		release_handles.append(lever)
	_lettering(parent, "MANUAL RELEASE", at + Vector3(0,.043,facing*.027), facing, era, .00105)


func _reader(facing: float, era: int, mat: Dictionary) -> void:
	var at := Vector3(door_width*.50, 1.23, .264 * facing)
	_box(self, at, Vector3(.20, .36, .09), mat.frame, era)
	_box(self, at + Vector3(0, .052, facing*.055), Vector3(.145, .152, .024), mat.glass, era)
	_indicator(self, at + Vector3(0, .067, facing*.070), Vector3(.092, .040, .012), era)
	for i in range(3):
		_box(self, at + Vector3((i-1)*.043, -.098, facing*.057), Vector3(.022,.027,.012), mat.trim, era)


func _lettering(parent: Node3D, title: String, at: Vector3, facing: float, era: int, size := .0038) -> void:
	var mark := Label3D.new()
	mark.position = at
	mark.rotation_degrees.y = 0 if facing > 0 else 180
	mark.text = title
	mark.font_size = 53
	mark.pixel_size = size
	mark.outline_size = 0
	mark.shaded = true
	mark.modulate = Color("#d1ddd8") if era == BEFORE else Color("#a4aa8c")
	mark.layers = 2 << era
	parent.add_child(mark)


func _indicator(parent: Node3D, at: Vector3, scale: Vector3, era: int) -> MeshInstance3D:
	var signal_mesh := _box(parent, at, scale, panel_glow if era == BEFORE else alarm_glow, era)
	if era == BEFORE:
		signals.append(signal_mesh)
	return signal_mesh


func _facet(parent: Node3D, path: PackedVector2Array, dimensions: Vector2, facing: float,
		root_depth: float, face_depth: float, surface: Material, bevel: Material, era: int) -> void:
	var middle := Vector2.ZERO
	for point in path:
		middle += point
	middle /= path.size()
	var bed: Array[Vector3] = []
	var top: Array[Vector3] = []
	for point in path:
		var inner := middle + (point - middle) * Vector2(.91,.955)
		bed.append(Vector3(point.x*dimensions.x,point.y*dimensions.y,root_depth*facing))
		top.append(Vector3(inner.x*dimensions.x,inner.y*dimensions.y,face_depth*facing))

	var cap := SurfaceTool.new()
	cap.begin(Mesh.PRIMITIVE_TRIANGLES)
	var edging := SurfaceTool.new()
	edging.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Clockwise front-face triangles with explicitly outward normals.
	var reverse := signf(dimensions.x) != facing
	for i in range(1, top.size()-1):
		_triangle(cap, top[0], top[i], top[i+1], Vector3(0,0,facing), reverse)
	for i in top.size():
		var j := (i+1) % top.size()
		var normal := (top[j]-top[i]).cross(bed[i]-top[i]).normalized()
		if reverse:
			normal = -normal
		_triangle(edging, top[i], top[j], bed[i], normal, not reverse)
		_triangle(edging, bed[i], top[j], bed[j], normal, not reverse)

	var geometry := cap.commit()
	edging.commit(geometry)
	var mesh := MeshInstance3D.new()
	mesh.mesh = geometry
	mesh.set_surface_override_material(0, surface)
	mesh.set_surface_override_material(1, bevel)
	mesh.layers = 2 << era
	parent.add_child(mesh)


func _triangle(builder: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3,
		reverse: bool) -> void:
	builder.set_normal(normal)
	builder.add_vertex(a)
	builder.set_normal(normal)
	builder.add_vertex(c if reverse else b)
	builder.set_normal(normal)
	builder.add_vertex(b if reverse else c)


func set_power(value: bool) -> void:
	powered = value
	if not powered and motion[BEFORE] and motion[BEFORE].is_running():
		motion[BEFORE].pause()
	elif powered and motion[BEFORE] and motion[BEFORE].is_valid():
		motion[BEFORE].play()
	_update_signals()


func _prompt() -> String:
	if forcing:
		return "[E] Bulkhead moving"
	if forced:
		return ""
	return "[E] Widen the gap" if half_open else "[E] Force the doors"


func force_open() -> void:
	if forced or forcing:
		return
	forcing = true
	game.messaggio("The latch gives. The doors grind open.")
	_sound(JAM_SOUND)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_parallel()
	for lever in release_handles:
		tween.tween_property(lever, "rotation_degrees:z", -58.0, .32).set_trans(Tween.TRANS_QUAD)
	for i in leaves[AFTER].size():
		var leaf: AnimatableBody3D = leaves[AFTER][i]
		var side := -1.0 if i == 0 else 1.0
		var travel := door_width * .77 * side
		var release := lerpf(leaf.position.x, travel, .17)
		tween.tween_property(leaf, "position:x", release, .31)
		tween.tween_property(leaf, "position:x", travel, 1.08).from(release).set_delay(.37 + .14 * i).set_trans(Tween.TRANS_QUAD)
	motion[AFTER] = tween
	tween.finished.connect(func():
		forced = true
		forcing = false)


func _physics_process(_dt: float) -> void:
	if not powered or not is_instance_valid(game.giocatore) or game.epoca != BEFORE:
		return
	var p := to_local(game.giocatore.global_position)
	var sense_distance := sensor_reach + .52 if automatic_open else sensor_reach
	var occupied := absf(p.z) < sense_distance and absf(p.x) < door_width * .57 and absf(p.y) < .90
	if occupied != automatic_open:
		_drive(occupied)


func _drive(opened: bool) -> void:
	automatic_open = opened
	if motion[BEFORE] and motion[BEFORE].is_valid():
		motion[BEFORE].kill()
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_parallel().set_trans(Tween.TRANS_SINE)
	for i in leaves[BEFORE].size():
		var side := -1.0 if i == 0 else 1.0
		tween.tween_property(leaves[BEFORE][i], "position:x", side * door_width * (.77 if opened else .25), travel_time)
	tween.tween_method(_animate_header, 0.0, 1.0, travel_time)
	tween.finished.connect(_update_signals)
	motion[BEFORE] = tween
	_animate_header(0.0)
	_sound(DRIVE_SOUND)


func _animate_header(progress: float) -> void:
	if not powered:
		return
	var active := clampi(int(progress * 5.0), 0, 4)
	if not automatic_open:
		active = 4 - active
	for i in header_segments.size():
		header_segments[i].material_override = (
			(open_glow if automatic_open else travel_glow) if i % 5 == active else panel_glow)


func _update_signals() -> void:
	for module in signals:
		module.material_override = alarm_glow if not powered else (open_glow if automatic_open else panel_glow)


func _sound(clip: AudioStream) -> void:
	if DisplayServer.get_name() != "headless":
		audio.stream = clip
		audio.play()


func _metal(color: Color, healthy: bool, roughness: float, metal: float) -> ShaderMaterial:
	var profile := MATERIALS.Finitura.INTATTA if healthy else MATERIALS.Finitura.DEGRADATA
	var m := fabric.architecture(color, profile)
	m.set_shader_parameter("roughness", roughness if healthy else .89)
	m.set_shader_parameter("metallic", metal)
	return m


func _fastener(parent: Node3D, at: Vector3, mat: Material, era: int) -> void:
	_disc(parent, at, mat, era, .012, .008, 6)


func _disc(parent: Node3D, at: Vector3, mat: Material, era: int, radius: float, depth: float, sides: int) -> void:
	var head := CylinderMesh.new()
	head.top_radius = radius
	head.bottom_radius = radius
	head.height = depth
	head.radial_segments = sides
	head.rings = 1
	var n := MeshInstance3D.new()
	n.mesh = head
	n.material_override = mat
	n.position = at
	n.rotation_degrees.x = 90
	n.layers = 2 << era
	parent.add_child(n)


func _finish(color: Color, roughness: float, metallic: float, emission := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	material.emission_enabled = emission > 0.0
	material.emission = color
	material.emission_energy_multiplier = emission
	return material


func _box(parent: Node3D, at: Vector3, size: Vector3, mat: Material, era: int) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	node.mesh = shape
	node.material_override = mat
	node.position = at
	node.layers = 2 << era
	parent.add_child(node)
	return node

extends Node3D
## The rooms share collision geometry. Finishes, props and operable fixtures are staged per era.

const MATERIALS := preload("res://Game/Settore7/materiali.gd")
const WATER := preload("res://Game/Settore7/acqua_stagnante.gdshader")
const DRESSING := preload("res://Game/Settore7/allestimento.gd")
const DOOR := preload("res://Game/Settore7/porta_epoca.gd")
const PENDULUM := preload("res://Game/Settore7/pendolo.gd")
const BEFORE := 0
const AFTER := 1
const COMMON := -1
const FLOOR := 5.0
const WATER_LEVEL := 5.31
const GATE_Z := -125.0

var game
var fabric := MATERIALS.new()
var finishes: Array[Dictionary] = [{}, {}]
var entry_door: Node3D
var lab_door: Node3D
var control_door: Node3D
var plant_door: Node3D
var breaker: Area3D
var recorder: Area3D
var pendulum_area: Area3D
var machinery: Node3D
var powered := true
var fan: Node3D
var meters: Array[MeshInstance3D] = []
var lab_lights: Array[OmniLight3D] = []
var pendulums: Array[Node3D] = []
var ambience: Array[AudioStreamPlayer] = []
var active_ambience := -1
var pump_handle: MeshInstance3D
var recorder_audio: AudioStreamPlayer3D


func build(level) -> void:
	game = level
	_finishes()
	_shell()
	_airlock()
	_control_room()
	_plant_room()
	_laboratory()
	var dressing := DRESSING.new()
	add_child(dressing)
	dressing.build(self)
	_install_audio()


func _finishes() -> void:
	finishes[BEFORE] = {
		"wall": fabric.architecture(Color("#adb3ac"), MATERIALS.Finitura.INTATTA),
		"skirt": fabric.architecture(Color("#566d69"), MATERIALS.Finitura.INTATTA),
		"floor": fabric.architecture(Color("#646d69"), MATERIALS.Finitura.INTATTA),
		"ceiling": fabric.architecture(Color("#a6aba5"), MATERIALS.Finitura.INTATTA),
	}
	finishes[BEFORE].floor.set_shader_parameter("floor_joints", .15)
	finishes[AFTER] = {
		"wall": fabric.architecture(Color("#777b6d"), MATERIALS.Finitura.DEGRADATA, WATER_LEVEL + .18),
		"skirt": fabric.architecture(Color("#4d5d52"), MATERIALS.Finitura.DEGRADATA, WATER_LEVEL + .18),
		"floor": fabric.architecture(Color("#525c54"), MATERIALS.Finitura.DEGRADATA, WATER_LEVEL + .10),
		"ceiling": fabric.architecture(Color("#767c70"), MATERIALS.Finitura.DEGRADATA),
	}
	finishes[AFTER].floor.set_shader_parameter("floor_joints", .19)


func _shell() -> void:
	_surface(Vector3(0, 4.82, -123.5), Vector3(12.3, .36, 31.0), "floor")
	_ceiling()
	_wall(Vector3(0, 0, -139.1), 12.3, .26)
	for side in [-1, 1]:
		_wall(Vector3(side * 6.08, 0, -123.5), .25, 31.0)
		_wall(Vector3(side * 3.78, 0, -108.04), 4.66, .26)
		_wall(Vector3(side * 3.72, 0, GATE_Z), 4.73, .29)
		_wall(Vector3(side * 3.76, 0, -113.56), 4.6, .24)
		_wall(Vector3(side * 1.55, 0, -115.24), .20, 3.34)
		_wall(Vector3(side * 1.55, 0, -122.09), .20, 5.82)
		_surface(Vector3(side * 1.55, 7.80, -118.04), Vector3(.20, .83, 2.26), "wall")
		_surface(Vector3(side * 4.91, 7.94, -128.6), Vector3(.38, .48, 6.7), "ceiling", false)
	_surface(Vector3(0, 7.88, -108.04), Vector3(2.9, .73, .26), "wall")
	_surface(Vector3(0, 7.94, -113.56), Vector3(2.92, .60, .24), "wall")
	_surface(Vector3(0, 7.82, GATE_Z), Vector3(2.72, .83, .30), "wall")

	for z in [-110.65, -115.8, -121.8, -127.8, -136.0]:
		_fixture(Vector3(0, 8.13, z), BEFORE, Color("#e5f2ec"), 1.8, 5.1, z < GATE_Z)
	for p in [Vector3(-3.72, 8.13, -118.45), Vector3(3.75, 8.13, -118.7),
			Vector3(-3.6, 8.13, -131.5), Vector3(3.6, 8.13, -132.4)]:
		var tint := Color("#f2e5ca") if p.x < 0.0 and p.z > GATE_Z else Color("#e1f1eb")
		_fixture(p, BEFORE, tint, 1.7, 5.4, p.z < GATE_Z)
	for p in [Vector3(0, 8.13, -110.65), Vector3(0, 8.13, -115.8), Vector3(0, 8.13, -121.8),
			Vector3(0, 8.13, -127.8), Vector3(0, 8.13, -136.0), Vector3(-3.72, 8.13, -118.45),
			Vector3(3.75, 8.13, -118.7), Vector3(-3.6, 8.13, -131.5), Vector3(3.6, 8.13, -132.4)]:
		_fixture(p, AFTER, Color("#657065"), 0.0, 1.0)
	_light(Vector3(0, 7.42, -110.8), Color("#b0c1a4"), .82, 5.0, AFTER)
	_light(Vector3(0, 6.4, -121.1), Color("#859d8b"), .68, 5.8, AFTER)
	_light(Vector3(3.73, 7.01, -120.1), Color("#839484"), .69, 4.5, AFTER)
	_light(Vector3(-4.0, 7.08, -119.1), Color("#798f79"), .68, 4.1, AFTER)
	_light(Vector3(-3.8, 7.4, -130.6), Color("#97b8a2"), .78, 6.0, AFTER)
	_light(Vector3(3.5, 7.45, -135.9), Color("#a1ac7d"), .85, 5.7, AFTER)


func _ceiling() -> void:
	_surface(Vector3(0, 8.36, -121.52), Vector3(12.3, .26, 27.04), "ceiling")
	_surface(Vector3(0, 8.36, -138.14), Vector3(12.3, .26, 1.72), "ceiling")
	var bay := Vector3(0, 8.36, -136.16)
	var size := Vector3(12.3, .26, 2.24)
	_static_box(bay, size, BEFORE)
	_box(bay, size, finishes[BEFORE].ceiling, BEFORE, self)
	for part in [Vector2(-1.69, 8.92), Vector2(5.42, 1.46)]:
		var tile := Vector3(part.x, bay.y, bay.z)
		var dimensions := Vector3(part.y, size.y, size.z)
		_static_box(tile, dimensions, AFTER)
		_box(tile, dimensions, finishes[AFTER].ceiling, AFTER, self)
	var exposed := _paint(Color("#57574b"), .91, .13)
	for x in [3.08, 3.57, 4.06, 4.58]:
		_pipe(Vector3(x, 8.24, -137.35), Vector3(x-.21, 7.92, -136.06), .020,
			Color("#796152"), AFTER)
		_box(Vector3(x, 8.15, -135.15), Vector3(.39, .24, .42), exposed, AFTER, self).rotation_degrees.x = -17
	_light(Vector3(3.68, 8.45, -136.05), Color("#c0c9b0"), 1.2, 5.3, AFTER)


func _airlock() -> void:
	_prop("incident_route_board", Vector3(-2.85, 6.20, -113.41), 0, BEFORE)
	_prop("incident_route_board", Vector3(-2.85, 6.17, -113.40), 0, AFTER).rotation_degrees.z = 8
	_prop("wall_intercom", Vector3(2.10, 6.22, -113.42), 0, BEFORE)
	_prop("wall_intercom", Vector3(2.10, 6.19, -113.40), 0, AFTER).rotation_degrees.z = -13
	_prop("vented_locker", Vector3(-5.39, FLOOR, -110.6), 90, BEFORE, Vector3(.4, 1.85, .51))
	_prop("vented_locker", Vector3(-5.39, FLOOR, -110.6), 90, AFTER, Vector3(.4, 1.85, .51))
	_prop("emergency_hose_cabinet", Vector3(5.88, 5.86, -111.55), -90, BEFORE)
	_prop("emergency_hose_cabinet", Vector3(5.88, 5.86, -111.55), -90, AFTER)

	entry_door = _install_door(Vector3(0, FLOOR, -108.1), 0, "Bunker entry", "S7", true)
	lab_door = _install_door(Vector3(0, FLOOR, GATE_Z), 0, "A-07 containment access", "A-07", false)
	control_door = _install_door(Vector3(-1.55, FLOOR, -118.04), 90, "Control room door", "C-02", true)
	plant_door = _install_door(Vector3(1.55, FLOOR, -118.04), -90, "Plant room door", "M-03", false)
	_puddle(Vector3(0, WATER_LEVEL, -121.2), Vector2(2.75, 6.7))
	_puddle(Vector3(0, 5.062, -128), Vector2(2.4, 4.0))
	_prop("broken_concrete_cluster", Vector3(-1.18, FLOOR, -123.55), -16, AFTER)
	_prop("broken_concrete_cluster", Vector3(1.13, FLOOR, -120.65), 21, AFTER)
	_pipe(Vector3(-1.155, 8.038, -114.0), Vector3(-1.155, 8.038, -124.7), .070, Color("#637273"), BEFORE)
	_pipe(Vector3(-1.155, 8.038, -114.0), Vector3(-1.155, 8.038, -121.0), .070, Color("#795546"), AFTER)
	_pipe(Vector3(-1.155, 8.038, -121.0), Vector3(-1.07, 6.78, -122.8), .061, Color("#795546"), AFTER)
	_plant("Vegetation_HangingVines_Mature", Vector3(-1.34, 6.18, -123.6), 90, Vector3(.48, .55, .47))
	_plant("Vegetation_MossCushion_Mature", Vector3(1.0, FLOOR, -123.4), 0, Vector3.ONE * .48)


func _install_door(p: Vector3, yaw: float, title: String, code: String, damaged_ajar: bool) -> Node3D:
	var portal := DOOR.new()
	portal.rotation_degrees.y = yaw
	add_child(portal)
	if yaw != 0.0:
		portal.build(game, p, 2.03, 2.28, title, code, damaged_ajar, 1.23, .69)
	else:
		var entry := code == "S7"
		portal.build(game, p, 2.82 if entry else 2.54, 2.51 if entry else 2.43,
			title, code, damaged_ajar)
	return portal


func _control_room() -> void:
	for era in [BEFORE, AFTER]:
		_bench(Vector3(-3.08, FLOOR, -122.88), Vector2(2.61, .72), era, 0)
		_prop("drawing_cabinet", Vector3(-5.50, FLOOR, -121.55), 90, era,
			Vector3(.78, 1.49, .60))
		_prop("shelter_cot", Vector3(-5.05, FLOOR, -115.5), 0, era,
			Vector3(.69, .43, 1.86))
		_prop("signal_patch_panel", Vector3(-3.63, 6.40, -124.79), 0, era)
		_prop("dispatch_microphone", Vector3(-2.41, 5.88, -122.91), -15, era)
	_prop("night_shift_log", Vector3(-3.10, 5.88, -122.79), 17, BEFORE)
	_prop("night_shift_log", Vector3(-2.76, FLOOR, -121.99), -42, AFTER)
	_prop("reel_recorder", Vector3(-3.88, 5.88, -122.93), 11, BEFORE)
	_prop("reel_recorder", Vector3(-3.89, 5.88, -122.90), -18, AFTER)
	_prop("operator_stool", Vector3(-3.07, FLOOR, -121.91), 178, BEFORE, Vector3(.45, .90, .45))
	var fallen := _prop("operator_stool", Vector3(-4.04, 5.22, -120.95), 36, AFTER)
	fallen.rotation_degrees.z = 85
	_prop("medical_pannier", Vector3(-4.31, FLOOR, -114.32), 23, BEFORE)
	_prop("medical_pannier", Vector3(-4.44, FLOOR, -115.12), -32, AFTER)
	_plant("Vegetation_HangingVines_Mature", Vector3(-5.83, 6.29, -122.5), 90, Vector3(.68, .68, .65))

	var log_area := Vector3(-3.11, 6.02, -122.67)
	game.usabile(log_area, Vector3(.52, .32, .40), BEFORE,
		func(): return "[E] Read the log",
		func(): game.mostra_nota("A-07 log", "05:58. Cooling stable. The A-07 bulkhead photocells are in service. Do not cross the yellow line during rotation."))
	var tape := AudioStreamPlayer3D.new()
	tape.stream = preload("res://Demo/Bunker/Audio/last_transmission.wav")
	tape.position = Vector3(-3.89, 6.04, -122.90)
	tape.max_distance = 5.0
	tape.volume_db = -10.5
	add_child(tape)
	recorder_audio = tape
	recorder = game.usabile(Vector3(-3.86, 6.06, -122.66), Vector3(.49, .38, .46), AFTER,
		func(): return "[E] Stop the recording" if tape.playing else "[E] Play the recording",
		func():
			if tape.playing:
				tape.stop()
			else:
				tape.play()
				game.mostra_nota("Recording · attempt 5", "The door has buckled. Force the latch and follow the roots to the Pendulum. The core still responds."))


func _plant_room() -> void:
	for era in [BEFORE, AFTER]:
		_prop("breaker_panel", Vector3(4.77, FLOOR, -122.39), -25, era, Vector3(.75, 1.85, .51))
		_prop("horizontal_air_receiver", Vector3(4.42, FLOOR, -115.11), -12, era,
			Vector3(1.26, .81, .58))
		_prop("circulation_pump", Vector3(4.49, FLOOR, -119.64), 0, era,
			Vector3(1.13, .56, .48))
		_prop("lockout_board", Vector3(5.91, 6.78, -121.85), -90, era)
		_prop("duct_elbow", Vector3(5.20, 7.26, -123.76), -90, era)
		_pipe(Vector3(5.63, 6.80, -114.17), Vector3(5.63, 6.8, -123.36), .081,
			Color("#61706e") if era == BEFORE else Color("#795942"), era)
		_pipe(Vector3(4.63, 5.54, -119.60), Vector3(4.63, 6.80, -119.60), .10,
			Color("#596868") if era == BEFORE else Color("#69503e"), era)
		_bench(Vector3(2.87, FLOOR, -123.7), Vector2(1.44, .62), era, 0)
	_prop("moving_coil_meter", Vector3(2.58, 5.88, -123.72), -9, BEFORE)
	_prop("spares_box", Vector3(3.25, 5.88, -123.70), 11, BEFORE)
	_prop("moving_coil_meter", Vector3(2.58, 5.88, -123.72), -25, AFTER)
	_prop("field_tool_tote", Vector3(3.21, FLOOR, -122.2), -32, AFTER)
	_prop("bent_air_louvre", Vector3(3.21, 5.50, -117.03), 25, AFTER).rotation_degrees.x = 69
	_puddle(Vector3(4.23, 5.118, -120.88), Vector2(2.6, 4.9))
	_plant("Vegetation_MossCushion_Mature", Vector3(5.25, FLOOR, -122.7), 0, Vector3.ONE * .70)

	machinery = Node3D.new()
	add_child(machinery)
	var dial := _box(Vector3(4.63, 6.02, -119.44), Vector3(.27, .264, .06),
		_paint(Color("#244141"), .70, .17), BEFORE, machinery)
	dial.position.x -= .16
	pump_handle = _box(Vector3(4.47, 6.02, -119.401), Vector3(.028, .193, .031),
		_glow(Color("#98d2bf"), .62), BEFORE, machinery)
	fan = Node3D.new()
	fan.position = Vector3(5.20, 7.61, -124.46)
	add_child(fan)
	_disc(Vector3.ZERO, .38, .38, .14, _paint(Color("#2b3a37"), .69, .26), BEFORE, fan).rotation_degrees.x = 90
	for angle in [0, 60, 120]:
		_box(Vector3(0, 0, .078), Vector3(.097, .585, .055),
			_paint(Color("#768781"), .53, .34), BEFORE, fan).rotation_degrees.z = angle
	_prop("axial_extractor", Vector3(5.19, 7.13, -124.71), 0, AFTER).rotation_degrees.z = -9

	breaker = game.usabile(Vector3(4.72, 6.26, -122.03), Vector3(.67, .70, .40), BEFORE,
		func(): return "[E] Isolate A-07 power" if powered else "[E] Restore A-07 power",
		_toggle_power)


func _laboratory() -> void:
	var safety := _paint(Color("#918049"), .75, .03)
	var old_safety := fabric.architecture(Color("#74603c"), MATERIALS.Finitura.DEGRADATA)
	for era in [BEFORE, AFTER]:
		for i in range(12):
			_box(Vector3(-2.42 + i * .43, 5.003, -130.9), Vector3(.25, .006, .073),
				safety if era == BEFORE else old_safety, era, self)
		_bench(Vector3(4.89, FLOOR, -130.05), Vector2(3.28, .86), era, -90)
		_bench(Vector3(-4.79, FLOOR, -135.88), Vector2(2.34, .84), era, 90)
		_prop("clean_bench", Vector3(-4.96, FLOOR, -129.51), 90, era, Vector3(1.3, 2.06, .67))
		_prop("vented_locker", Vector3(5.48, FLOOR, -137.73), -90, era, Vector3(.40, 1.84, .51))
		_prop("flacone_ambrato", Vector3(4.97, 5.88, -131.03), 12, era)
		_prop("task_lamp", Vector3(-4.78, 5.88, -136.41), 80, era)
		_prop("shift_wall_clock", Vector3(0, 7.65, -138.91), 0, era)
	_prop("microscopio", Vector3(4.83, 5.88, -129.75), -72, BEFORE)
	_prop("microscopio", Vector3(4.82, 5.88, -129.80), -118, AFTER).rotation_degrees.z = 9
	_prop("oscilloscopio", Vector3(-4.74, 5.88, -135.67), 86, BEFORE)
	_prop("oscilloscopio", Vector3(-4.75, 5.88, -135.71), 67, AFTER)
	_prop("sample_carrier", Vector3(4.86, 5.88, -128.86), -80, BEFORE)
	_prop("sample_carrier", Vector3(4.45, 5.87, -128.79), -111, AFTER)
	_prop("operator_stool", Vector3(3.91, FLOOR, -129.76), -80, BEFORE, Vector3(.45, .90, .45))
	var stool := _prop("operator_stool", Vector3(3.02, 5.25, -127.80), 66, AFTER)
	stool.rotation_degrees.z = 86
	_prop("reel_recorder", Vector3(-4.72, 5.88, -135.17), 81, BEFORE)
	_prop("signal_monitor", Vector3(-4.77, 5.88, -135.17), 81, AFTER)
	_prop("rescue_stretcher", Vector3(4.8, FLOOR, -134.8), 2, AFTER)
	_prop("broken_concrete_cluster", Vector3(-4.0, FLOOR, -127.5), 20, AFTER)
	_prop("broken_concrete_cluster", Vector3(3.72, FLOOR, -136.31), -51, AFTER)
	_prop("service_cart", Vector3(4.74, FLOOR, -134.3), -90, BEFORE, Vector3(.79, 1.06, .48))
	for era in [BEFORE, AFTER]:
		_prop("slotted_storage_rack", Vector3(-4.97, FLOOR, -137.92), 7, era, Vector3(1.15, 1.84, .46))
		_prop("breaker_panel", Vector3(2.41, FLOOR, -138.24), -5, era, Vector3(.75, 1.84, .51))
		_prop("slide_rack", Vector3(4.63, 5.88, -130.50), -66 if era == BEFORE else -99, era)
		_prop("bench_supply", Vector3(-4.78, 5.88, -136.78), 86, era)
		for lateral in [-1, 1]:
			var conduit_color := Color("#596d69") if era == BEFORE else Color("#726251")
			for k in range(2):
				_pipe(Vector3(lateral * 5.73, 7.12 + k*.22, -137.98),
					Vector3(lateral * 1.64, 7.12 + k*.22, -138.60), .031, conduit_color, era)

	_puddle(Vector3(3.42, 5.073, -134.1), Vector2(3.7, 5.3))
	_plant("Vegetation_IvyPanel4m_Mature", Vector3(5.88, FLOOR, -135.53), -90, Vector3(.91, .83, .83))
	_plant("Vegetation_HangingVines_Mature", Vector3(-4.36, 6.38, -130.34), 41, Vector3(.92, .91, .82))
	_plant("Vegetation_HangingVines_Mature", Vector3(3.40, 6.12, -136.21), -30, Vector3(.68, .84, .73))
	_plant("Vegetation_MossCushion_Mature", Vector3(-4.9, FLOOR, -128.30), 28, Vector3.ONE * .78)
	_plant("Vegetation_MossCushion_Mature", Vector3(3.6, FLOOR, -136.2), 30, Vector3.ONE * .83)

	var screen_front := Vector3(-4.50, 6.018, -135.77)
	var glow := _glow(Color("#2e7d74"), .85)
	var active_screen := _box(screen_front, Vector3(.009, .093, .167), glow, BEFORE, machinery)
	for i in range(9):
		_box(screen_front + Vector3(.006, sin(i * 1.62) * .021, -.066 + i * .016),
			Vector3(.004, .009, .017), _glow(Color("#9be8c8"), 1.9), BEFORE, active_screen, true)
	_light(Vector3(-4.35, 6.4, -135.5), Color("#b4e4cd"), .49, 2.3, BEFORE, true)
	var pendulum_position := Vector3(0, FLOOR, -134.9)
	for era in [BEFORE, AFTER]:
		var instrument := PENDULUM.new()
		add_child(instrument)
		instrument.position = pendulum_position
		instrument.build(era == AFTER)
		_stratum(instrument, era)
		pendulums.append(instrument)
	_static_box(pendulum_position + Vector3(0, .52, 0), Vector3(1.72, 1.04, 1.62), COMMON)
	pendulum_area = game.usabile(pendulum_position + Vector3(0, 1.33, 0),
		Vector3(1.7, 1.2, 1.73), COMMON, func(): return "[E] The Pendulum", func():
			if game.epoca == BEFORE and not powered:
				game.messaggio("The Pendulum is isolated. Restore power in the plant room.")
			else:
				game._apri_scelta())


func _toggle_power() -> void:
	powered = not powered
	machinery.visible = powered
	lab_door.set_power(powered)
	for light in lab_lights:
		light.visible = powered
	for lens in meters:
		lens.material_override = lens.get_meta("operating_glow") if powered else lens.get_meta("inactive_glow")
	pendulums[BEFORE].set_power(powered)
	game.messaggio("A-07 circuit live." if powered else "A-07 circuit isolated.")


func _install_audio() -> void:
	for era in [BEFORE, AFTER]:
		var player := AudioStreamPlayer.new()
		var track := preload("res://Demo/Bunker/Audio/ventilazione.wav") if era == BEFORE else preload("res://Demo/Bunker/Audio/vento.wav")
		var clip := track.duplicate() as AudioStreamWAV
		clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
		clip.loop_end = clip.data.size() / 2
		player.stream = clip
		player.volume_db = -23.0 if era == BEFORE else -27.0
		add_child(player)
		ambience.append(player)


func update_player(era: int, inside: bool) -> void:
	var target := era if inside else -1
	if target == active_ambience:
		return
	if active_ambience >= 0:
		ambience[active_ambience].stop()
	active_ambience = target
	if target >= 0 and DisplayServer.get_name() != "headless":
		ambience[target].play()
	if recorder_audio.playing and target != AFTER:
		recorder_audio.stop()


func _wall(p: Vector3, width: float, depth: float) -> void:
	_surface(p + Vector3.UP * 5.48, Vector3(width, .96, depth), "skirt")
	_surface(p + Vector3.UP * 7.165, Vector3(width, 2.41, depth), "wall")


func _surface(p: Vector3, size: Vector3, finish: String, solid := true) -> void:
	if solid:
		_static_box(p, size, COMMON)
		# Dentro la geometria opaca, così il culling non invade aperture o bordi.
		if size.x * size.y > 4.0 or size.y * size.z > 4.0 or size.x * size.z > 4.0:
			var box := BoxOccluder3D.new()
			box.size = size - Vector3.ONE * .04
			var occlusore := OccluderInstance3D.new()
			occlusore.occluder = box
			occlusore.position = p
			add_child(occlusore)
	for era in [BEFORE, AFTER]:
		_box(p, size, finishes[era][finish], era, self)


func _stratum(n: Node, era: int) -> void:
	game._strato(n, era)


func _prop(key: String, p: Vector3, yaw: float, era: int, collider := Vector3.ZERO) -> Node3D:
	var finish := MATERIALS.Finitura.INTATTA if era == BEFORE else MATERIALS.Finitura.DEGRADATA
	var item := fabric.instantiate(key, finish)
	item.position = p
	item.rotation_degrees.y = yaw
	add_child(item)
	if collider != Vector3.ZERO:
		var body := StaticBody3D.new()
		item.add_child(body)
		_collision(body, Vector3.UP * collider.y * .5, collider)
	_stratum(item, era)
	return item


func _plant(key: String, at: Vector3, yaw: float, size: Vector3) -> void:
	game.metti(key, at, yaw, size, AFTER)


func _bench(at: Vector3, size: Vector2, era: int, yaw: float) -> void:
	var table := StaticBody3D.new()
	table.position = at
	table.rotation_degrees.y = yaw
	add_child(table)
	var top: Material = fabric.architecture(Color("#687e78") if era == BEFORE else Color("#5c6660"),
		MATERIALS.Finitura.INTATTA if era == BEFORE else MATERIALS.Finitura.DEGRADATA)
	_box(Vector3(0, .84, 0), Vector3(size.x, .08, size.y), top, era, table)
	_collision(table, Vector3(0, .46, 0), Vector3(size.x, .84, size.y))
	for x in [-size.x / 2 + .079, size.x / 2 - .079]:
		for z in [-size.y / 2 + .071, size.y / 2 - .071]:
			_box(Vector3(x, .399, z), Vector3(.056, .798, .059), top, era, table)
	_box(Vector3(0, .211, -size.y / 2 + .08), Vector3(size.x - .16, .067, .066), top, era, table)
	_stratum(table, era)


func _fixture(p: Vector3, era: int, tint: Color, energy: float, spread: float, main_lab := false) -> void:
	var shade := _box(p, Vector3(.39, .10, 1.47), _paint(Color("#394342"), .81, .24), era, self)
	if era == AFTER and is_equal_approx(p.z, -121.8):
		shade.rotation_degrees.z = 10
	var lens := _box(p - Vector3.UP * .058, Vector3(.205, .032, 1.17),
		_glow(tint, 1.8) if energy > 0 else _paint(tint, .66, .03), era, self)
	if main_lab and energy > 0:
		_meter_lens(lens, tint)
	if energy > 0:
		_light(p - Vector3.UP * .28, tint, energy, spread, era, main_lab)


func _meter_lens(lens: MeshInstance3D, tint: Color) -> void:
	_circuit_surface(lens, lens.material_override, _paint(tint.darkened(.73), .68, 0))


func _circuit_surface(surface: MeshInstance3D, on: Material, off: Material) -> void:
	surface.set_meta("operating_glow", on)
	surface.set_meta("inactive_glow", off)
	meters.append(surface)


func _light(at: Vector3, tint: Color, energy: float, spread: float, era: int, main_lab := false) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = tint
	light.light_energy = energy
	light.omni_range = spread
	light.omni_attenuation = 1.05
	light.shadow_enabled = main_lab and at.z < -131.0 and at.x > -0.2
	if light.shadow_enabled:
		light.shadow_caster_mask = 1 | (2 << era)
		light.distance_fade_enabled = true
		light.distance_fade_shadow = 11.0
		light.distance_fade_begin = 17.0
		light.distance_fade_length = 5.0
	light.layers = 2 << era
	light.light_cull_mask = 1 | (2 << era)
	add_child(light)
	if main_lab:
		lab_lights.append(light)


func _pipe(a: Vector3, b: Vector3, radius: float, color: Color, era: int) -> void:
	var pipe := _disc((a + b) * .5, radius, radius, a.distance_to(b),
		_paint(color, .75, .30), era, self)
	pipe.quaternion = Quaternion(Vector3.UP, (b - a).normalized())


func _puddle(at: Vector3, dimensions: Vector2) -> void:
	var plane := PlaneMesh.new()
	plane.size = dimensions
	var mat := ShaderMaterial.new()
	mat.shader = WATER
	mat.set_shader_parameter("puddle", at.y < 5.2)
	_mesh(plane, at, mat, AFTER, self)


func _static_box(at: Vector3, size: Vector3, era: int) -> void:
	var body := StaticBody3D.new()
	body.position = at
	add_child(body)
	_collision(body, Vector3.ZERO, size)
	_stratum(body, era)


func _collision(body: Node3D, center: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = center
	body.add_child(collider)


func _paint(color: Color, roughness: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metal
	return m


func _glow(color: Color, energy: float) -> StandardMaterial3D:
	var m := _paint(color, .44, .0)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m


func _box(at: Vector3, dims: Vector3, mat: Material, era: int, parent: Node3D,
		global_space := false) -> MeshInstance3D:
	var cube := BoxMesh.new()
	cube.size = dims
	var result := _mesh(cube, at, mat, era, parent)
	if global_space:
		result.global_position = at
	return result


func _disc(at: Vector3, top: float, bottom: float, height: float, mat: Material,
		era: int, parent: Node3D) -> MeshInstance3D:
	var cyl := CylinderMesh.new()
	cyl.top_radius = top
	cyl.bottom_radius = bottom
	cyl.height = height
	cyl.radial_segments = 18
	cyl.rings = 1
	return _mesh(cyl, at, mat, era, parent)


func _mesh(geometry: Mesh, at: Vector3, mat: Material, era: int, parent: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = geometry
	node.material_override = mat
	node.position = at
	node.layers = 1 if era == COMMON else 2 << era
	parent.add_child(node)
	return node


func _process(dt: float) -> void:
	if powered and is_instance_valid(fan):
		fan.rotate_z(dt * 4.7)
		pump_handle.rotation.z = sin(Time.get_ticks_msec() * .004) * .21 - .35

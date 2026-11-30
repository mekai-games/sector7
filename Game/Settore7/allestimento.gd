extends Node3D
## Fixtures and work traces added to the shared bunker layout.

const DISPLAY := preload("res://Game/Settore7/monitor_servizio.gdshader")
const DRIP_SOUND := preload("res://Demo/Bunker/Audio/goccia.wav")
const RIPPLE := preload("res://Game/Settore7/gocce.gdshader")
const BEFORE := 0
const AFTER := 1

var bunker
var finish: Array[Dictionary] = []
var drips: Array[Dictionary] = []


func build(level) -> void:
	bunker = level
	name = "Bunker dressing"
	for era in [BEFORE, AFTER]:
		var aged: bool = era == AFTER
		finish.append({
			"steel": bunker._paint(Color("#5d6d6b") if not aged else Color("#51564d"), .68, .30),
			"edge": bunker._paint(Color("#a0a9a1") if not aged else Color("#8e8270"), .66, .36),
			"dark": bunker._paint(Color("#343e3c") if not aged else Color("#343831"), .79, .16),
			"enamel": bunker._paint(Color("#2d4648") if not aged else Color("#35443b"), .68, .09),
			"yellow": bunker._paint(Color("#bfa369") if not aged else Color("#8c7653"), .63, .06),
			"rubber": bunker._paint(Color("#303936") if not aged else Color("#3b4036"), .92, .015),
		})
	_signs()
	_intake()
	_corridor_hardware()
	_control()
	_utilities()
	_laboratory()
	_leaks()


func _signs() -> void:
	for era in [BEFORE, AFTER]:
		_plaque("S7", "RESEARCH ACCESS", Vector3(0, 7.942, -107.904), 0, Vector2(2.37,.292), era)
		_plaque("C-02", "CONTROL", Vector3(-1.443, 7.592, -118.04), 90, Vector2(1.19,.243), era,
			-4.0 if era == AFTER else 0.0)
		_plaque("M-03", "PLANT", Vector3(1.443, 7.592, -118.04), -90, Vector2(1.13,.243), era)
		_plaque("A-07", "CONTAINMENT", Vector3(0, 7.844, -124.845), 0, Vector2(2.12,.272), era)
		_plaque("A-07", "PENDULUM TEST CHAMBER", Vector3(0, 7.22, -138.964),
			0, Vector2(2.70,.294), era, 2.8 if era == AFTER else 0.0)
		_plaque("!", "LIVE CIRCUIT", Vector3(2.40, 7.56, -138.966), 0, Vector2(1.16,.234), era, 0, true)


func _plaque(code: String, legend: String, p: Vector3, yaw: float, size: Vector2,
		era: int, tilt := 0.0, warning := false) -> void:
	var panel := _mount(p, yaw, "Plaque %s [%s]" % [legend, "Before" if era == BEFORE else "After"])
	panel.rotation_degrees.z = tilt
	var m := finish[era]
	_box(panel, Vector3(0,0,.016), Vector3(size.x, size.y, .034), m.dark, era)
	_box(panel, Vector3(0,0,.034), Vector3(size.x-.033, size.y-.034, .009),
		m.yellow if warning else m.enamel, era)
	var tag := minf(.37, size.x*.27)
	_box(panel, Vector3(-size.x*.5 + .020 + tag*.5,0,.039),
		Vector3(tag, size.y-.041,.005), m.dark if warning else m.yellow, era)
	var ivory := Color("#e0e3d6") if era == BEFORE else Color("#b8bca6")
	var ink := Color("#212b29")
	_text(panel, code, Vector3(-size.x*.5+.020+tag*.5,0,.044), era,
		ivory if warning else ink, size.y*.36)
	_text(panel, legend, Vector3(tag*.49,0,.0435), era, ink if warning else ivory, size.y*.33)
	for side in [-1, 1]:
		for y in [-size.y*.37, size.y*.37]:
			_bolt(panel, Vector3(side*(size.x*.5-.024),y,.042), era)


func _intake() -> void:
	for era in [BEFORE, AFTER]:
		var m := finish[era]
		for x in [-1.58, 1.58]:
			_box(self, Vector3(x,5.68,-107.86), Vector3(.10,1.04,.074), m.steel, era)
			for y in [5.35, 5.57, 5.79]:
				_box(self, Vector3(x,y,-107.815), Vector3(.074,.106,.011), m.yellow, era)
		_box(self, Vector3(0,5.012,-111.28), Vector3(1.64,.023,1.13), m.rubber, era)
		for z in [-111.73, -110.83]:
			_box(self, Vector3(0,5.026,z), Vector3(1.51,.008,.027), m.steel, era)
		bunker._bench(Vector3(3.95,5.0,-112.93), Vector2(1.52,.58), era, 0)
		bunker._prop("aid_tin", Vector3(3.50,5.88,-112.94), -8, era)
		bunker._prop("field_case", Vector3(4.17,5.88,-112.96), 12 if era == BEFORE else 31, era)
		bunker._prop("emergency_wall_beacon", Vector3(2.18,7.14,-113.33), 0, era)
		for z in [-115.34, -120.45, -123.28]:
			var side := -1.0 if z == -115.34 else 1.0
			_bumper(Vector3(side * 1.441, 5.45, z), -90 * side, era)
	bunker._prop("field_canteen", Vector3(4.49,5.0,-112.09), 69, AFTER).rotation_degrees.x = 87
	bunker._prop("strapped_bedroll", Vector3(-5.16,5.0,-111.72), 32, AFTER)
	_board(Vector3(-3.99,6.84,-113.429), 0, BEFORE, -0.6)
	_board(Vector3(-3.99,6.81,-113.429), 0, AFTER, 7.0)


func _corridor_hardware() -> void:
	for era in [BEFORE, AFTER]:
		var m := finish[era]
		for z in [-114.08,-122.89]:
			_box(self,Vector3(0,8.175,z),Vector3(2.90,.112,.21),m.steel,era)
			for side in [-1,1]:
				_box(self,Vector3(side*1.393,7.93,z),Vector3(.116,.57,.23),m.steel,era)
				_box(self,Vector3(side*1.323,7.78,z),Vector3(.032,.091,.16),m.edge,era)
		_wall_rail(Vector3(1.442,6.91,-121.22),-90,Vector2(3.08,.079),era)
	var cover := _box(self,Vector3(1.293,7.87,-122.82),Vector3(.13,.29,.044),finish[AFTER].dark,AFTER)
	cover.rotation_degrees.z = -24


func _control() -> void:
	for era in [BEFORE, AFTER]:
		_board(Vector3(-5.948,6.82,-119.07), 90, era, -5.0 if era == AFTER else 0.0)
		_scope(Vector3(-3.75,6.96,-124.846), 0, era, "LINK 03", false)
		bunker._prop("tape_archive_tin", Vector3(-3.43,5.88,-123.08), 17, era)
		bunker._prop("shelter_flask", Vector3(-2.04,5.88,-123.00), -27, era)
		bunker._prop("shelter_water_tap", Vector3(-3.74,5.0,-114.03), 180, era, Vector3(.51,1.30,.46))
		_wall_rail(Vector3(-5.935,6.38,-117.47),90,Vector2(1.48,.082),era)
	bunker._prop("strapped_bedroll", Vector3(-5.12,5.464,-115.98), 8, BEFORE)
	bunker._prop("strapped_bedroll", Vector3(-4.25,5.0,-115.72), 92, AFTER)

	bunker._prop("enamel_mess_mug", Vector3(-2.14,5.88,-122.66), 21, BEFORE)
	bunker._prop("field_radio", Vector3(-5.50,6.49,-121.55), -11, BEFORE)
	bunker._prop("field_radio", Vector3(-4.32,5.0,-121.85), -28, AFTER).rotation_degrees.z = -14
	bunker._prop("emergency_lantern", Vector3(-5.12,5.0,-116.87), 33, AFTER)
	_paper(Vector3(-3.45,5.892,-122.64), Vector2(.19,.13), 12, BEFORE)
	_paper(Vector3(-2.88,5.012,-120.51), Vector2(.22,.16), -32, AFTER)


func _utilities() -> void:
	for era in [BEFORE, AFTER]:
		var m := finish[era]
		for z in [-115.05, -117.10, -119.50, -121.57]:
			_box(self, Vector3(5.84,6.80,z), Vector3(.35,.043,.079), m.steel, era)
			_box(self, Vector3(5.941,6.82,z), Vector3(.040,.20,.12), m.edge, era)
		for y in [6.61,6.36]:
			_box(self, Vector3(5.925,y,-118.95), Vector3(.065,.063,6.44), m.steel, era)
		_service_pad(Vector3(4.47,5.0,-119.62), Vector2(1.57,.85), era)
		bunker._prop("handwheel_valve", Vector3(5.67,6.20,-118.74), -90, era)
		var tint := Color("#58706a") if era == BEFORE else Color("#6e604c")
		bunker._pipe(Vector3(5.67,6.321,-120.25),Vector3(5.67,6.321,-118.953),.071,tint,era)
		bunker._pipe(Vector3(5.67,6.321,-118.527),Vector3(5.67,6.321,-117.50),.071,tint,era)
		for z in [-120.25,-117.50]:
			bunker._pipe(Vector3(5.67,6.321,z),Vector3(5.948,6.321,z),.071,tint,era)
			_box(self,Vector3(5.933,6.321,z),Vector3(.047,.263,.295),m.dark,era)
		for x in [4.98,5.38]:
			_box(self,Vector3(x,8.09,-123.76),Vector3(.044,.28,.060),m.edge,era)
		bunker._pipe(Vector3(5.20,7.61,-124.837),Vector3(5.20,7.61,-124.485),.248,tint,era)
		bunker._prop("treatment_cabinet", Vector3(5.862,6.10,-116.77), -90, era)
	bunker._prop("repair_transformer", Vector3(5.15,5.0,-116.15), -37, BEFORE)
	bunker._prop("spill_response_caddy", Vector3(5.16,5.0,-116.16), -23, AFTER)


func _laboratory() -> void:
	for era in [BEFORE, AFTER]:
		var m := finish[era]
		_scope(Vector3(5.947,6.49,-128.56), -90, era, "OPTICS", true)
		bunker._prop("reagent_wall_cabinet", Vector3(-5.745,6.16,-132.50), 90, era)
		bunker._prop("vial_rack", Vector3(4.84,5.897,-129.17), -83, era)
		_box(self,Vector3(4.85,5.889,-129.21),Vector3(.48,.016,.49),m.rubber,era)
		_wash_station(era)
		_electronics(era)
		bunker._prop("bench_desiccator", Vector3(4.92,5.88,-131.45), -75, era)
		bunker._prop("enamel_tray", Vector3(-4.71,5.88,-134.88), 87, era)
		for side in [-1, 1]:
			var x: float = side*2.57
			for z in [-137.6,-136.8,-136.0,-135.2,-134.4,-133.6]:
				if era == AFTER and side == 1 and z > -136.1 and z < -134.0:
					continue
				_box(self, Vector3(x,5.014,z), Vector3(.31,.025,.76), m.dark, era)
				for rail in [-.117,.117]:
					_box(self, Vector3(x+rail,5.029,z), Vector3(.017,.006,.72), m.steel, era)
				for dx in [-.087,.087]:
					_box(self, Vector3(x+dx,5.031,z), Vector3(.018,.005,.13), m.yellow, era)
			var head := Vector3(side*2.57,5.043,-134.88)
			var stop := Vector3(side*1.04,5.067,-135.12)
			bunker._pipe(head, stop, .022, Color("#333a35") if era == BEFORE else Color("#484234"), era)
		_corner_guard(Vector3(-5.911,6.06,-128.02), 90, era)
		_corner_guard(Vector3(5.911,6.06,-132.33), -90, era)

		_wall_rail(Vector3(-5.939,6.98,-132.08),90,Vector2(2.95,.108),era)
		_wall_rail(Vector3(5.946,7.36,-131.97),-90,Vector2(3.13,.073),era)
		_box(self,Vector3(-5.866,7.44,-132.14),Vector3(.18,1.48,.188),m.steel,era)
		_box(self,Vector3(-5.860,6.785,-132.14),Vector3(.195,.24,.294),m.dark,era)
		_box(self,Vector3(-5.735,6.80,-132.14),Vector3(.135,.157,.13),m.edge,era)

	bunker._prop("ward_privacy_screen", Vector3(-4.64,5.0,-126.64), 7, BEFORE,
		Vector3(1.61,1.71,.37))
	bunker._prop("ward_privacy_screen", Vector3(-4.81,5.0,-126.34), 32, AFTER)
	bunker._prop("spill_response_caddy", Vector3(-5.28,5.0,-133.86), 23, AFTER)

	bunker._prop("pipette_carousel", Vector3(4.98,5.88,-130.23), -83, BEFORE)
	bunker._prop("pipette_carousel", Vector3(4.87,5.975,-130.22), -67, AFTER).rotation_degrees.x = 84
	_paper(Vector3(-4.57,5.894,-134.98), Vector2(.151,.104), -22, BEFORE)
	_paper(Vector3(-3.31,5.012,-134.07), Vector2(.195,.129), 54, AFTER)
	_paper(Vector3(4.16,5.01,-132.46), Vector2(.174,.121), 30, AFTER)
	bunker._prop("floor_drain_grille", Vector3(3.56,4.94,-137.10), 2, AFTER)
	bunker._prop("bent_air_louvre", Vector3(3.47,5.105,-137.47), 18, AFTER).rotation_degrees.x = 84
	bunker._light(Vector3(4.83,6.48,-129.42), Color("#d6e4bc"), .62, 2.07, BEFORE, true)


func _wash_station(era: int) -> void:
	var station := _mount(Vector3(-5.33,5.0,-132.42),90,"Wet bench " + ("intact" if era == BEFORE else "abandoned"))
	var m := finish[era]
	var ceramic: Material = bunker._paint(Color("#9ca9a0") if era == BEFORE else Color("#707763"),.47,.07)
	var worktop: Material = bunker._paint(Color("#63756e") if era == BEFORE else Color("#505849"),.69,.10)
	# A two-piece worktop leaves the actual basin open.
	_box(station,Vector3(-.66,.882,0),Vector3(.54,.056,.76),worktop,era)
	_box(station,Vector3(.607,.882,0),Vector3(.65,.056,.76),worktop,era)
	for z in [-.315,.315]:
		_box(station,Vector3(-.052,.882,z),Vector3(.681,.056,.132),worktop,era)
	_box(station,Vector3(-.052,.752,-.012),Vector3(.642,.034,.481),ceramic,era)
	for x in [-.365,.262]:
		_box(station,Vector3(x,.821,-.012),Vector3(.027,.138,.481),ceramic,era)
	for z in [-.24,.217]:
		_box(station,Vector3(-.052,.821,z),Vector3(.626,.138,.027),ceramic,era)
	_box(station,Vector3(-.052,.897,.24),Vector3(.686,.022,.031),m.edge,era)
	_box(station,Vector3(-.052,.762,.082),Vector3(.10,.005,.076),m.dark,era)
	for i in range(4):
		_box(station,Vector3(-.081+i*.019,.766,.082),Vector3(.005,.004,.056),m.edge,era)
	_box(station,Vector3(0,.45,-.294),Vector3(1.78,.817,.065),m.dark,era)
	for x in [-.849,.849]:
		_box(station,Vector3(x,.44,.01),Vector3(.046,.84,.62),m.steel,era)
	for x in [-.45,.45]:
		_box(station,Vector3(x,.50,.218),Vector3(.822,.647,.065),m.steel,era)
		_box(station,Vector3(x,.702,.265),Vector3(.154,.022,.045),m.edge,era)
	bunker._static_box(Vector3(-5.33,5.44,-132.42),Vector3(.74,.88,1.82),era)
	_box(station,Vector3(0,.985,-.347),Vector3(1.83,.164,.041),ceramic,era)
	var faucet := [Vector3(-.052,.902,-.278),Vector3(-.052,1.197,-.278),
		Vector3(-.052,1.24,-.166),Vector3(-.052,1.19,-.06)]
	for i in range(faucet.size()-1):
		bunker._pipe(station.to_global(faucet[i]),station.to_global(faucet[i+1]),.021,
			Color("#9aa39e") if era == BEFORE else Color("#776d59"),era)
	_box(station,Vector3(-.221,.946,-.282),Vector3(.102,.038,.089),m.enamel,era)
	bunker._prop("flacone_ambrato",station.to_global(Vector3(.52,.91,-.129)),77,era)
	bunker._prop("dressing_bundle",station.to_global(Vector3(-.64,.91,.064)),88,era)
	_utility_lens(Vector3(-5.68,6.104,-132.42),era)


func _electronics(era: int) -> void:
	var m := finish[era]
	var bench := _mount(Vector3(-4.79,5.88,-135.88),90,"Instrument connections")
	_box(bench,Vector3(.014,.018,-.29),Vector3(1.82,.038,.083),m.rubber,era)
	for x in [-.78,-.46,-.13,.22,.59,.79]:
		_box(bench,Vector3(x,.037,-.29),Vector3(.063,.027,.049),m.steel,era)
	var copper := Color("#343e3d") if era == BEFORE else Color("#534839")
	bunker._pipe(bench.to_global(Vector3(.46,.046,-.290)),bench.to_global(Vector3(.25,.044,-.117)),.008,copper,era)
	bunker._pipe(bench.to_global(Vector3(-.48,.046,-.290)),bench.to_global(Vector3(-.67,.045,-.10)),.009,copper,era)
	_utility_lens(Vector3(-5.56,6.58,-135.77),era)


func _utility_lens(at: Vector3, era: int) -> void:
	var m := finish[era]
	_box(self,at,Vector3(.12,.112,1.04),m.dark,era)
	for z in [-.405,.405]:
		var bracket_width := at.x - (-5.945)
		_box(self,Vector3(-5.945+bracket_width*.5,at.y+.035,at.z+z),
			Vector3(bracket_width,.044,.055),m.steel,era)

	var shade: Material = bunker._glow(Color("#ebdfb8"),1.22) if era == BEFORE else m.rubber
	var strip := _box(self,at + Vector3(.023,-.061,0),Vector3(.063,.023,.86),shade,era)
	if era == BEFORE:
		bunker._circuit_surface(strip,shade,m.rubber)
		bunker._light(at + Vector3(.31,-.16,0),Color("#e3d9bb"),.60,2.15,BEFORE,true)


func _scope(p: Vector3, yaw: float, era: int, title: String, lab: bool) -> void:
	var holder := _mount(p, yaw, "Status monitor %s [%s]" % [title, "Before" if era == BEFORE else "After"])
	var m := finish[era]
	_box(holder, Vector3(0,.0,.063), Vector3(.68,.414,.139), m.dark, era)
	_box(holder, Vector3(0,.0,.136), Vector3(.636,.364,.018), m.steel, era)
	_box(holder, Vector3(-.075,.006,.147), Vector3(.438,.253,.011), m.rubber, era)
	var display := QuadMesh.new()
	display.size = Vector2(.415,.221)
	var display_mat := ShaderMaterial.new()
	display_mat.shader = DISPLAY
	if era == BEFORE:
		var screen: MeshInstance3D = bunker._mesh(display, Vector3(-.075,.006,.154), display_mat, era, holder)
		if lab:
			bunker._circuit_surface(screen, display_mat, m.rubber)
	else:
		var scratch := _box(holder, Vector3(-.023,.025,.153), Vector3(.181,.005,.004), m.edge, era)
		scratch.rotation_degrees.z = 34
	_text(holder,title,Vector3(.186,.109,.150),era,Color("#c3c6ab"),.036)
	var led: Material = bunker._glow(Color("#9bd8a4"), 1.08) if era == BEFORE else m.yellow
	var status := _box(holder,Vector3(.207,.035,.153),Vector3(.069,.022,.012),led,era)
	if lab and era == BEFORE:
		bunker._circuit_surface(status, led, m.rubber)
	for i in range(3):
		_box(holder,Vector3(.196,-.021-.038*i,.154),Vector3(.089,.020,.017),m.enamel,era)
	for x in [-.304,.304]:
		_bolt(holder,Vector3(x,-.153,.148),era)


func _board(p: Vector3, yaw: float, era: int, tilt: float) -> void:
	var holder := _mount(p, yaw, "Pinned shift notices")
	holder.rotation_degrees.z = tilt
	var m := finish[era]
	var board: Material = bunker._paint(Color("#665e48") if era == BEFORE else Color("#514636"),.96,0)
	_box(holder,Vector3(0,0,.024),Vector3(.85,.60,.050),m.dark,era)
	_box(holder,Vector3(0,0,.053),Vector3(.782,.53,.012),board,era)
	for i in (3 if era == BEFORE else 2):
		var page := Node3D.new()
		page.position = Vector3(-.233 + i*.232,.018 + .065*int(i==1),.064 + i*.003)
		page.rotation_degrees.z = -9 + i*7
		holder.add_child(page)
		var tint := Color("#c4bd9f") if era == BEFORE else Color("#928369")
		var sheet: Material = bunker._paint(tint,.95,0)
		_box(page,Vector3.ZERO,Vector3(.217,.265,.007),sheet,era)
		_box(page,Vector3(0,.074,.005),Vector3(.17,.016,.004),m.enamel,era)
		for j in range(4):
			_box(page,Vector3(-.013,-.016-j*.023,.005),Vector3(.143-.019*(j%2),.004,.003),board,era)
		_bolt(page,Vector3(0,.107,.008),era)
	for x in [-.403,.403]:
		_bolt(holder,Vector3(x,.277,.053),era)


func _paper(p: Vector3, size: Vector2, yaw: float, era: int) -> void:
	var page := _mount(p, yaw, "Shift paper")
	var tint := Color("#c5bea3") if era == BEFORE else Color("#9c8d70")
	var sheet: Material = bunker._paint(tint,.95,0)
	_box(page,Vector3.ZERO,Vector3(size.x,.005,size.y),sheet,era)
	for i in range(4):
		_box(page,Vector3(-.010,.004,-size.y*.24+size.y*.15*i),
			Vector3(size.x*(.75-.10*(i%2)),.001,.003),finish[era].dark,era)


func _service_pad(p: Vector3, size: Vector2, era: int) -> void:
	var m := finish[era]
	_box(self,p+Vector3.UP*.009,Vector3(size.x,.018,size.y),m.dark,era)
	for side in [-1,1]:
		for i in range(6):
			var mark := _box(self,p+Vector3(-.59+i*.22,.021,side*.389),Vector3(.132,.004,.043),m.yellow,era)
			mark.rotation_degrees.y = 27


func _bumper(p: Vector3, yaw: float, era: int) -> void:
	var holder := _mount(p, yaw, "Wall edge protection")
	var m := finish[era]
	_box(holder,Vector3(0,0,.025),Vector3(.18,.65,.052),m.dark,era)
	for y in [-.21,0,.21]:
		_box(holder,Vector3(0,y,.055),Vector3(.139,.056,.016),m.yellow,era)


func _corner_guard(p: Vector3, yaw: float, era: int) -> void:
	var holder := _mount(p, yaw, "Bench services")
	var m := finish[era]
	_box(holder,Vector3(0,0,.020),Vector3(.72,.143,.049),m.dark,era)
	for offset in [-.22,0,.22]:
		_box(holder,Vector3(offset,0,.050),Vector3(.122,.088,.022),m.steel,era)
		_box(holder,Vector3(offset,0,.064),Vector3(.041,.049,.009),m.rubber,era)


func _wall_rail(p: Vector3, yaw: float, dimensions: Vector2, era: int) -> void:
	var mount := _mount(p, yaw, "Service cable trunk")
	var m := finish[era]
	_box(mount,Vector3(0,0,.021),Vector3(dimensions.x,dimensions.y,.052),m.steel,era)
	for y in [-.024,.024]:
		_box(mount,Vector3(0,y,.049),Vector3(dimensions.x-.034,.010,.007),m.edge,era)
	for x in [-.413,0,.413]:
		_box(mount,Vector3(x*dimensions.x,0,.048),Vector3(.064,dimensions.y+.021,.012),m.dark,era)


func _leaks() -> void:
	_drip(Vector3(-1.07,6.73,-122.80), Vector3(-1.07,5.316,-122.80), .21)
	_drip(Vector3(4.02,7.94,-135.75), Vector3(4.02,5.08,-135.75), .69)


func _drip(source: Vector3, impact: Vector3, phase: float) -> void:
	var ripple := QuadMesh.new()
	ripple.size = Vector2(.50,.50)
	var water := ShaderMaterial.new()
	water.shader = RIPPLE
	var ring: MeshInstance3D = bunker._mesh(ripple, impact, water, AFTER, self)
	ring.rotation_degrees.x = -90
	var shape := SphereMesh.new()
	shape.radius = .009
	shape.height = .037
	shape.radial_segments = 6
	shape.rings = 2
	var drop: MeshInstance3D = bunker._mesh(shape,source,bunker._paint(Color("#9fb6a9"),.23,.04),AFTER,self)
	drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sound := AudioStreamPlayer3D.new()
	sound.position = impact
	sound.stream = DRIP_SOUND
	sound.pitch_scale = .91 + phase*.22
	sound.volume_db = -16.0
	sound.max_distance = 5.6
	sound.unit_size = 1.15
	add_child(sound)
	drips.append({
		"drop": drop, "ring": water, "source": source, "phase": phase, "sound": sound, "landed": true,
		"fall": sqrt(2.0 * (source.y - impact.y) / 5.3),
	})


func _process(_delta: float) -> void:
	var time := Time.get_ticks_msec() * .001
	for drip in drips:
		var age: float = fposmod(time + drip.phase * 3.0, drip.fall + 1.36)
		var landed: bool = age >= drip.fall
		drip.drop.visible = not landed
		if not landed:
			drip.drop.position = drip.source - Vector3.UP * (2.65 * age * age)
		drip.ring.set_shader_parameter("age", clampf((age - drip.fall) / 1.36, 0.0, 1.0) if landed else 1.0)
		if landed and not drip.landed and bunker.game.epoca == AFTER and bunker.game.nel_bunker:
			drip.sound.play()
		elif drip.sound.playing and bunker.game.epoca != AFTER:
			drip.sound.stop()
		drip.landed = landed


func _mount(p: Vector3, yaw: float, title: String) -> Node3D:
	var holder := Node3D.new()
	holder.name = title
	holder.position = p
	holder.rotation_degrees.y = yaw
	add_child(holder)
	return holder


func _box(parent: Node3D, p: Vector3, size: Vector3, material: Material, era: int) -> MeshInstance3D:
	return bunker._box(p, size, material, era, parent)


func _bolt(parent: Node3D, p: Vector3, era: int) -> void:
	var cap: MeshInstance3D = bunker._disc(p,.008,.010,.009,finish[era].edge,era,parent)
	cap.rotation_degrees.x = 90


func _text(parent: Node3D, title: String, p: Vector3, era: int, tint: Color, height: float) -> void:
	var face := Label3D.new()
	face.text = title
	face.position = p
	face.font_size = 56
	face.pixel_size = height / 56
	face.outline_size = 0
	face.shaded = true
	face.modulate = tint
	face.layers = 2 << era
	parent.add_child(face)

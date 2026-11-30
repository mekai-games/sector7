extends RefCounted
## Il magazzino consumato (Game/Deposito): segni sul pavimento e cose cadute, sparsi dove si cammina
## davvero (punti a caso sulla mesh di navigazione delle creature, a navigazione cotta).
##   olio, crepe, tracce del muletto   in tutte e due le epoche (il capannone lavorava già prima)
##   sporco, pozzanghere               nel Dopo: terra portata dentro, acqua ferma che entra dai crolli
##   rifiuti                           nel Dopo, contro i muri: sacchi, scatoloni sfondati, sacchi di cemento,
##                                     cassette, pneumatici
## Solo da vedere: niente collisioni, le ronde e la navigazione restano quelle. Texture da
## Game/Fase1/strumenti/genera_magazzino.py.

const CARTELLA := "res://Game/Deposito/texture/pavimento/"
const PRIMA := 0
const DOPO := 1
const COMUNE := -1
## [nome, peso, epoca, lato min, lato max]
const SEGNI := [["olio", 3.0, COMUNE, .8, 2.2], ["crepa", 2.5, COMUNE, 1.2, 3.0], ["gomme", 1.6, COMUNE, 2.0, 3.6],
		["sporco", 3.0, DOPO, 1.2, 3.2], ["pozza", 1.6, DOPO, 1.2, 3.0]]
const RIFIUTI := [["trashbag", .9], ["cardboard_box_01", 1.0], ["cement_bag", 1.0], ["plastic_crate_01", 1.0],
		["old_tyre", 1.0], ["cardboard_box_01", .8]]


static func semina(L: Node3D, segni := 240, rifiuti := 44) -> void:
	var albero := L.get_tree()
	for i in 4:
		await albero.physics_frame
	var mappa := L.get_world_3d().navigation_map
	var attesa := 0
	while NavigationServer3D.map_get_iteration_id(mappa) == 0 and attesa < 120:
		await albero.physics_frame
		attesa += 1
	var caso := RandomNumberGenerator.new()
	caso.seed = 8817
	var mat := {}
	for s in SEGNI:
		mat[s[0]] = [load(CARTELLA + s[0] + ".png"), load(CARTELLA + s[0] + "_orm.png"),
				load(CARTELLA + s[0] + "_n.png") if ResourceLoader.exists(CARTELLA + s[0] + "_n.png") else null]
	var totale := 0.0
	for s in SEGNI:
		totale += float(s[1])
	for i in segni:
		var p := NavigationServer3D.map_get_random_point(mappa, 1, true)
		if p == Vector3.ZERO:
			continue
		var r := caso.randf() * totale
		var scelto: Array = SEGNI[0]
		for s in SEGNI:
			r -= float(s[1])
			if r <= 0.0:
				scelto = s
				break
		var d := Decal.new()
		var lato := caso.randf_range(scelto[3], scelto[4])
		d.size = Vector3(lato, .8, lato * (caso.randf_range(.55, 1.0) if scelto[0] != "gomme" else 1.6))
		var t: Array = mat[scelto[0]]
		d.texture_albedo = t[0]
		d.texture_orm = t[1]
		if t[2]:
			d.texture_normal = t[2]
		d.albedo_mix = 1.0
		d.upper_fade = .3
		d.lower_fade = .3
		d.cull_mask = 1 | 2 | 4
		L.add_child(d)
		d.global_position = p + Vector3(0, .25, 0)
		d.rotation.y = caso.randf() * TAU
		L._strato(d, scelto[2])
	# Rifiuti contro i muri, nel Dopo.
	var spazio := L.get_world_3d().direct_space_state
	var dirs := [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]
	var messi := 0
	var prove := 0
	while messi < rifiuti and prove < rifiuti * 12:
		prove += 1
		var p := NavigationServer3D.map_get_random_point(mappa, 1, true)
		if p == Vector3.ZERO:
			continue
		var dir: Vector3 = dirs[caso.randi() % 4]
		var colpo := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, .35, 0), p + Vector3(0, .35, 0) + dir * 1.3, 1 | int(L.L_EPOCA[DOPO])))
		if colpo.is_empty():
			continue
		var muro: Vector3 = colpo.position
		var posto := Vector3(muro.x, p.y, muro.z) - dir * caso.randf_range(.3, .45)
		var voce: Array = RIFIUTI[caso.randi() % RIFIUTI.size()]
		var cosa: Node3D = L.ph(voce[0], posto, caso.randf() * 360.0, DOPO, false, float(voce[1]) * caso.randf_range(.85, 1.1))
		if voce[0] == "cardboard_box_01" and caso.randf() < .5:
			cosa.rotation.z = deg_to_rad(90.0)
			cosa.position.y += .12
		messi += 1

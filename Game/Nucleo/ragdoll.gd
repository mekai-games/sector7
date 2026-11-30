extends RefCounted
## Corpo che si affloscia: un osso fisico (capsula) per ogni osso dello scheletro, collegati da giunti a
## perno; cadono per gravità e si posano su pavimento e mobili (layer 1). Fra loro non si urtano
## (niente esplosioni). Usato dalle creature che muoiono e dai cadaveri di scena.
##
##   RAGDOLL.affloscia(scheletro, spinta)                    tutte le ossa
##   RAGDOLL.affloscia(scheletro, spinta, ["Pelvis", ...])   solo le ossa il cui nome contiene una voce
##   busto: raggio minimo di bacino, schiena e petto (0,16 per un corpo umano; meno per le creature piccole)

## Ossa principali di un rig umano (Biped e simili): dita, viso e occhi seguono quelle fisiche.
const UMANO := ["Pelvis", "Spine", "Neck", "Head", "UpperArm", "Forearm", "Hand", "Thigh", "Calf", "Foot"]


static func affloscia(sk: Skeleton3D, spinta := Vector3.ZERO, solo: Array = [], massa := 3.0,
		busto := .16) -> PhysicalBoneSimulator3D:
	for a in sk.get_parent().find_children("*", "AnimationPlayer", true, false):
		(a as AnimationPlayer).pause()
	var sim := PhysicalBoneSimulator3D.new()
	sim.name = "Ossa"
	sk.add_child(sim)
	for i in sk.get_bone_count():
		var nome := sk.get_bone_name(i)
		if not solo.is_empty() and not _in_lista(nome, solo):
			continue
		var figli := sk.get_bone_children(i)
		var lungo := .12
		var verso := Vector3(0, 1, 0)
		# Il figlio più lontano: per il bacino e le mani non conta il primo osso (spesso piccolo).
		for f in figli:
			var o := sk.get_bone_rest(f).origin
			if o.length() > lungo or verso == Vector3(0, 1, 0):
				verso = o
				lungo = maxf(o.length(), .06)
		if lungo < .02:
			continue
		var meta := lungo * .5
		var forma := CollisionShape3D.new()
		var capsula := CapsuleShape3D.new()
		# Busto e testa spessi quanto il corpo vero: con capsule sottili la carne affondava nel pavimento.
		capsula.radius = clampf(meta * .45, .035, .13)
		var minuscolo := nome.to_lower()
		if minuscolo.contains("pelvis") or minuscolo.contains("spine") or minuscolo.contains("chest"):
			capsula.radius = maxf(capsula.radius, busto)
		elif minuscolo.contains("head"):
			capsula.radius = maxf(capsula.radius, minf(.12, busto))
		capsula.height = maxf(lungo, capsula.radius * 2.0 + .01)
		forma.shape = capsula
		# Capsula lungo -Z del corpo (come la crea l'editor di Godot).
		forma.transform = Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)), Vector3.ZERO)
		var su := Vector3.UP if not Vector3.UP.cross(verso).is_zero_approx() else Vector3.BACK
		var corpo := Transform3D()
		corpo.basis = Basis.looking_at(verso, su)
		corpo.origin = corpo.basis * Vector3(0, 0, -meta)
		var osso := PhysicalBone3D.new()
		osso.name = "Osso_%d" % i
		osso.bone_name = nome
		# Giunto a cono (l'asse X del giunto lungo l'osso): piega e torsione limitate. Con il perno libero
		# le ossa si ripiegavano una sull'altra e il corpo si rimpiccioliva in un mucchio.
		osso.joint_type = PhysicalBone3D.JOINT_TYPE_CONE
		osso.set("joint_constraints/swing_span", 50.0)
		osso.set("joint_constraints/twist_span", 25.0)
		osso.body_offset = corpo
		osso.joint_offset = Transform3D(Basis(Vector3.UP, PI * .5), Vector3(0, 0, meta))
		osso.collision_layer = 0
		osso.collision_mask = 1
		osso.mass = massa
		osso.linear_damp = .6
		osso.angular_damp = 3.0
		osso.add_child(forma)
		sim.add_child(osso)
	sim.physical_bones_start_simulation()
	if spinta.length() > .01:
		for osso in sim.get_children():
			(osso as PhysicalBone3D).apply_central_impulse(spinta)
	return sim


static func _in_lista(nome: String, lista: Array) -> bool:
	for voce in lista:
		if nome.contains(voce):
			return true
	return false

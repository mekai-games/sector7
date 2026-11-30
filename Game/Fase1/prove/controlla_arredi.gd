extends Node
## Elenco degli arredi che non poggiano sul pavimento del loro piano (base più alta di 4 cm o sotto
## il pavimento di oltre 4 cm). Uso: godot --headless --path . res://Game/Fase1/Fase1.tscn -- --arredi
## Gli oggetti messi apposta su tavoli e mensole vanno guardati a mano nella lista.

const M := preload("res://Game/Fase1/torre/misure.gd")
const BASE := preload("res://Game/Nucleo/livello_base.gd")

var liv: Node3D


func _init(livello: Node3D) -> void:
	liv = livello


func _ready() -> void:
	_controlla.call_deferred()


func _controlla() -> void:
	await get_tree().process_frame
	while not liv.assestamento.finito:
		await get_tree().physics_frame
	var trovati := 0
	for n in liv.torre.radici:
		var y := M.y(n)
		for figlio in liv.torre.radici[n].get_children():
			if not figlio is Node3D or figlio is CollisionObject3D or figlio is Light3D or figlio is GPUParticles3D \
					or figlio is Decal or figlio is FogVolume or figlio is Label3D or figlio is NavigationRegion3D:
				continue
			if figlio is MeshInstance3D and (String(figlio.name).begins_with("Unito") or (figlio as MeshInstance3D).mesh is QuadMesh):
				continue
			if String(figlio.name).begins_with("Creatura") or String(figlio.name).begins_with("Branco") \
					or String(figlio.name).begins_with("SM_OC_Tower"):
				continue
			if figlio.find_children("*", "MeshInstance3D", true, false).is_empty():
				continue
			var box: AABB = figlio.global_transform * BASE.aabb_locale(figlio)
			if box.size.length() < .15:
				continue
			var vuoto := box.position.y - y
			if absf(vuoto) > .04 and not String(figlio.name).begins_with("SM_OC_Tower"):
				trovati += 1
				print("ARREDO piano %d  %-42s  base %+.2f m  centro %s  misure %s" % [n, figlio.name, vuoto,
						str(box.get_center().snapped(Vector3.ONE * .1)), str(box.size.snapped(Vector3.ONE * .1))])
	print("ARREDI CONTROLLATI: %d fuori dal pavimento" % trovati)
	_compenetrazioni()
	_fuori_dai_muri()
	# La navigazione si cuoce in un thread dopo l'assestamento: la si lascia finire prima di uscire.
	await get_tree().create_timer(3.0).timeout
	get_tree().quit()


## Mobili che entrano in muri e pavimenti (geometria della torre): profondità massima dei contatti.
## Le sagome dei mobili si sovrappongono tra loro di proposito (sedia sotto il tavolo): non contano.
func _compenetrazioni() -> void:
	var spazio := liv.get_world_3d().direct_space_state
	var trovate := 0
	for n in liv.torre.radici:
		for item in liv.torre.radici[n].get_children():
			var corpo := (item as Node).get_node_or_null("Fermo") as CollisionObject3D
			if corpo == null:
				continue
			var peggio := 0.0
			var contro := ""
			for cs in corpo.get_children():
				if not cs is CollisionShape3D:
					continue
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = (cs as CollisionShape3D).shape
				q.transform = (cs as CollisionShape3D).global_transform
				q.collision_mask = 1
				q.exclude = [corpo.get_rid()]
				var punti := spazio.collide_shape(q, 16)
				for k in range(0, punti.size(), 2):
					var d: float = (punti[k] as Vector3).distance_to(punti[k + 1])
					if d <= peggio:
						continue
					var info := spazio.get_rest_info(q)
					var altro := instance_from_id(info.get("collider_id", 0)) if not info.is_empty() else null
					if altro == null or not String(altro.name).begins_with("Solidi_"):
						continue
					peggio = d
					contro = String(altro.name)
			if peggio > .06:
				trovate += 1
				print("DENTRO piano %d  %-44s  %.2f m dentro  %s  pos %s" % [n, item.name, peggio, contro,
						str((item as Node3D).global_position.snapped(Vector3.ONE * .1))])
	print("COMPENETRAZIONI: %d" % trovate)


## Mobili che escono dalle pareti dell'appartamento in cui stanno (la scrivania del 31B entrava nel muro):
## la scatola del modello oltre i tramezzi laterali, il muro del corridoio o la facciata di più di 6 cm.
func _fuori_dai_muri() -> void:
	var trovati := 0
	for n in liv.torre.radici:
		var piano = liv.torre.piani[n]
		for item in liv.torre.radici[n].get_children():
			if not item is Node3D or item is CollisionObject3D or item is Light3D or item is Decal or item is Label3D \
					or item is GPUParticles3D or item is NavigationRegion3D or item is FogVolume:
				continue
			var nome := String(item.name)
			if nome.begins_with("Unito") or nome.begins_with("SM_OC_Tower") or nome.begins_with("Creatura") \
					or nome.begins_with("Agguato") or nome.begins_with("Branco") or nome.begins_with("Solidi") \
					or nome.begins_with("Barriera"):
				continue
			if item is MeshInstance3D and ((item as MeshInstance3D).mesh is QuadMesh or (item as MeshInstance3D).mesh is BoxMesh):
				continue
			if item.find_children("*", "MeshInstance3D", true, false).is_empty() and not item is MeshInstance3D:
				continue
			var box: AABB = (item as Node3D).global_transform * BASE.aabb_locale(item)
			if box.size.length() < .2:
				continue
			var c := box.get_center()
			for l: String in M.APPARTAMENTI:
				var x0: float = M.APPARTAMENTI[l][0]
				var s: int = M.APPARTAMENTI[l][1]
				var z_dentro := s * (M.CORRIDOIO + .08)
				var z_fondo := s * (M.CORRIDOIO + 8.8 - .3)
				var zmin := minf(z_dentro, z_fondo)
				var zmax := maxf(z_dentro, z_fondo)
				if c.x < x0 or c.x > x0 + 8.0 or c.z < zmin or c.z > zmax:
					continue
				var fuori := maxf(maxf((x0 + .1) - box.position.x, box.end.x - (x0 + 7.9)),
						maxf(zmin - box.position.z, box.end.z - zmax))
				if fuori > .06:
					trovati += 1
					print("MURO piano %d  %s  %-40s  esce di %.2f m  centro %s  misure %s" % [n, l, nome, fuori,
							str(c.snapped(Vector3.ONE * .1)), str(box.size.snapped(Vector3.ONE * .1))])
				break
	print("FUORI DAI MURI: %d" % trovati)


@tool
extends EditorScenePostImport
## glTF allows N1 under several parent nodes. Godot makes imported names globally unique,
## so restore the local patrol convention after the standard scene import.

func _post_import(scene: Node) -> Object:
	for enemy in scene.find_children("E_*", "Node3D", true, false):
		var index := 0
		for point in enemy.get_children():
			if point is Node3D and String(point.name).begins_with("N"):
				index += 1
				point.name = "N%d" % index
	return scene

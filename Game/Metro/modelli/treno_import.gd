@tool
extends EditorScenePostImport
## Convert the authored door proxy to a primitive while retaining its local centre.

func _post_import(scene: Node) -> Object:
	for leaf: Node in scene.get_children():
		if not leaf is MeshInstance3D or not String(leaf.name).begins_with("Door_"):
			continue
		var body := leaf.get_node_or_null(String(leaf.name) + "_col") as StaticBody3D
		if body == null:
			continue
		for node: Node in body.get_children():
			if node is CollisionShape3D and node.shape is ConvexPolygonShape3D:
				var points: PackedVector3Array = node.shape.points
				if points.is_empty():
					continue
				var bounds := AABB(points[0], Vector3.ZERO)
				for point in points:
					bounds = bounds.expand(point)
				var box := BoxShape3D.new()
				box.size = bounds.size
				node.position += node.basis * bounds.get_center()
				node.shape = box
	return scene

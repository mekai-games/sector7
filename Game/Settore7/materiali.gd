extends RefCounted
## Lit finishes for the game instances. The stand-alone pack uses its own PSX prefabs.

enum Finitura { BASE, INTATTA, DEGRADATA }

const SURFACE := preload("res://Game/Settore7/superficie.gdshader")
const GRAIN := preload("res://Overgrown/runtime/AccessSteel_Roughness.png")
const MODEL_PATH := "res://Catalogo/GLB/%s.glb"
const CONCRETE := ["road_barrier", "broken_concrete_cluster", "drainage_culvert", "precast_stairs"]
const EXPOSED_STEEL := ["pedestrian_mesh_gate", "welded_fence_panel", "security_bollard", "floor_drain_grille"]
const PAINTED_STEEL := ["blast_bulkhead", "incident_roller_shutter", "drawing_cabinet",
	"vented_locker", "clean_bench", "breaker_panel", "reagent_wall_cabinet"]
const SOFT := ["rescue_stretcher", "medical_pannier", "strapped_bedroll", "night_shift_log",
	"dressing_bundle", "ward_privacy_screen"]

var models: Dictionary[String, PackedScene] = {}
var finishes: Array[Dictionary] = [{}, {}, {}]


func instantiate(key: String, stato: Finitura = Finitura.BASE) -> Node3D:
	if not models.has(key):
		models[key] = load(MODEL_PATH % key) as PackedScene
	var item := models[key].instantiate() as Node3D
	for node in item.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		for index in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(index) as StandardMaterial3D
			if material:
				mesh.set_surface_override_material(index, _finish(key, material, stato))
	return item


func _finish(key: String, source: StandardMaterial3D, stato: Finitura) -> Material:
	var cache := finishes[stato]
	if cache.has(source):
		return cache[source]
	if source.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or source.emission_enabled:
		var label := source.duplicate() as StandardMaterial3D
		label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		if stato == Finitura.DEGRADATA:
			label.albedo_color *= Color("#8a8778")
		cache[source] = label
		return label

	var material := _surface(source.albedo_color, _profile(key), stato)
	material.set_shader_parameter("atlas", source.albedo_texture)
	if key in CONCRETE:
		material.set_shader_parameter("exposure", .68)
		material.set_shader_parameter("saturation", .56)
	cache[source] = material
	return material


func architecture(tint: Color, stato: Finitura, waterline := 0.0) -> ShaderMaterial:
	var surface := _surface(tint, Vector4(.91, 0.0, .18, .00028), stato)
	surface.set_shader_parameter("exposure", 1.0)
	surface.set_shader_parameter("waterline", waterline)
	return surface


func _surface(tint: Color, profile: Vector4, stato: Finitura) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SURFACE
	material.set_shader_parameter("tint", tint)
	material.set_shader_parameter("surface_grain", GRAIN)
	material.set_shader_parameter("roughness", profile.x)
	material.set_shader_parameter("metallic", profile.y)
	material.set_shader_parameter("wear", profile.z)
	material.set_shader_parameter("relief", profile.w)
	match stato:
		Finitura.INTATTA:
			material.set_shader_parameter("wear", profile.z * .55)
			material.set_shader_parameter("exposure", .94)
		Finitura.DEGRADATA:
			material.set_shader_parameter("weathering", 1.0)
			material.set_shader_parameter("wear", profile.z * 1.5)
			material.set_shader_parameter("roughness", profile.x + .10)
	return material


func _profile(key: String) -> Vector4:
	if key in CONCRETE:
		return Vector4(.92, .0, .22, .00038)
	if key in EXPOSED_STEEL:
		return Vector4(.78, .37, .22, .00029)
	if key in PAINTED_STEEL:
		return Vector4(.71, .07, .19, .00026)
	if key in SOFT:
		return Vector4(.89, .0, .10, .00011)
	return Vector4(.76, .02, .14, .00020)

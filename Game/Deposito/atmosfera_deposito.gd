extends Node3D
## Zone di pulviscolo sotto le lampade del deposito. La lente mostra il layer dell'altra epoca.

const PULVISCOLO := preload("res://Game/Deposito/pulviscolo.gdshader")
const L_PRIMA := 2
const L_DOPO := 4

var _luce_uscita: OmniLight3D


func _ready() -> void:
	_pozza(Vector3(33.0, 1.84, -5.78), Vector3(.76, .90, .35), 401)
	_pozza(Vector3(31.77, 1.86, 8.62), Vector3(.66, .92, .51), 328)
	_pozza(Vector3(8.65, 2.38, -23.17), Vector3(1.27, 1.58, .63), 103)
	_pozza(Vector3(-5.68, 2.08, -43.22), Vector3(.82, .91, .63), 513)
	_prepara_luce_uscita()


func accendi_luce_uscita() -> void:
	if _luce_uscita.visible:
		return
	_luce_uscita.show()
	create_tween().tween_property(_luce_uscita, "light_energy", 1.12, .8).set_trans(Tween.TRANS_SINE)


func _prepara_luce_uscita() -> void:
	_luce_uscita = OmniLight3D.new()
	_luce_uscita.position = Vector3(0, 2.84, -49.52)
	_luce_uscita.light_color = Color("#9dd7b3")
	_luce_uscita.light_energy = 0.0
	_luce_uscita.omni_range = 3.6
	_luce_uscita.omni_attenuation = 1.0
	_luce_uscita.distance_fade_enabled = true
	_luce_uscita.distance_fade_begin = 16.0
	_luce_uscita.distance_fade_length = 5.0
	_luce_uscita.hide()
	add_child(_luce_uscita)


func _pozza(centro: Vector3, raggio: Vector3, seme: int) -> void:
	_crea_pulviscolo(centro, raggio, L_PRIMA, 13, seme, Color("#dce4df"), .16)
	_crea_pulviscolo(centro, raggio, L_DOPO, 21, seme + 1, Color("#d7c7b3"), .236)


func _crea_pulviscolo(centro: Vector3, raggio: Vector3, layer: int,
		conteggio: int, seme: int, tinta: Color, intensita: float) -> void:
	var forma := QuadMesh.new()
	forma.size = Vector2.ONE
	var lotto := MultiMesh.new()
	lotto.transform_format = MultiMesh.TRANSFORM_3D
	lotto.use_custom_data = true
	lotto.mesh = forma
	lotto.instance_count = conteggio
	var bounds := raggio + Vector3(.26, .16, .23)
	lotto.custom_aabb = AABB(-bounds, bounds * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = seme
	for i in conteggio:
		var altezza := rng.randf_range(-1.0, 1.0)
		var angolo := rng.randf() * TAU
		var apertura := sqrt(rng.randf()) * remap(altezza, -1.0, 1.0, 1.0, .40)
		var p := raggio * Vector3(cos(angolo) * apertura, altezza, sin(angolo) * apertura)
		lotto.set_instance_transform(i, Transform3D(Basis.IDENTITY, p))
		lotto.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var materiale := ShaderMaterial.new()
	materiale.shader = PULVISCOLO
	materiale.set_shader_parameter("tint", tinta)
	materiale.set_shader_parameter("strength", intensita)
	var nube := MultiMeshInstance3D.new()
	nube.multimesh = lotto
	nube.material_override = materiale
	nube.position = centro
	nube.layers = layer
	nube.visibility_range_end = 21.0
	nube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nube)


## Pulviscolo che danza nella luce di una campata crollata (solo Dopo).
func fascio(centro: Vector3, misura: Vector2) -> void:
	_crea_pulviscolo(centro, Vector3(misura.x * .45, misura.y * .45, misura.x * .45), L_DOPO, 46,
			int(absf(centro.x) * 13 + absf(centro.z)), Color("#e8f0dc"), .34)

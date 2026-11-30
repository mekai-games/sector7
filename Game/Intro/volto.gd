extends SkeletonModifier3D
## Palpebre e bocca per gli scheletri Rocketbox (ossa facciali Bip0x): battito delle palpebre a
## intervalli irregolari e mandibola che segue un ritmo sillabico mentre `parla` è vero.
## Assi ricavati dalle prove: la mandibola si apre ruotando su +Z, la palpebra superiore
## scende traslando su -X (centimetri dello scheletro).

@export var prefisso := "Bip01"
@export var chiusura_palpebra := 1.1
@export var apertura_bocca := 7.0
## Quanto sale la palpebra inferiore rispetto alla discesa di quella superiore.
@export var rapporto_sotto := 0.3
var parla := false
## Occhi chiusi a lungo (0–1), per esempio quando qualcuno le accarezza il viso.
var occhi_chiusi := 0.0

var _tempo := 0.0
var _prossimo := 2.0
var _battito := -1.0
var _bocca := 0.0
var _seme := randf() * 10.0


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	var dt := get_process_delta_time() if is_inside_tree() else 0.016
	_tempo += dt
	# Palpebre: chiusura rapida (0,07 s) e riapertura più lenta (0,12 s).
	if _battito < 0.0 and _tempo >= _prossimo:
		_battito = 0.0
	var chiuso := 0.0
	if _battito >= 0.0:
		_battito += dt
		chiuso = clampf(_battito / 0.07, 0.0, 1.0) if _battito < 0.07 else clampf(1.0 - (_battito - 0.07) / 0.12, 0.0, 1.0)
		if _battito > 0.19:
			_battito = -1.0
			_prossimo = _tempo + randf_range(1.8, 4.6) * (0.6 if randf() < 0.2 else 1.0)
	chiuso = maxf(chiuso, occhi_chiusi)
	for lato in ["R", "L"]:
		var sopra := sk.find_bone("%s %sEyeBlinkTop" % [prefisso, lato])
		var sotto := sk.find_bone("%s %sEyeBlinkBottom" % [prefisso, lato])
		if sopra >= 0:
			sk.set_bone_pose_position(sopra, sk.get_bone_pose_position(sopra) + Vector3(-chiusura_palpebra * chiuso, 0, 0))
		if sotto >= 0:
			sk.set_bone_pose_position(sotto, sk.get_bone_pose_position(sotto) + Vector3(chiusura_palpebra * rapporto_sotto * chiuso, 0, 0))
	# Bocca: due oscillazioni sfasate danno sillabe di lunghezza diversa.
	var voluto := 0.0
	if parla:
		var t := _tempo + _seme
		voluto = maxf(0.0, sin(t * 10.7) * 0.6 + sin(t * 6.3 + 1.3) * 0.5 + 0.25) * apertura_bocca
	_bocca = lerpf(_bocca, voluto, clampf(dt * 18.0, 0.0, 1.0))
	var mandibola := sk.find_bone(prefisso + " MJaw")
	if mandibola >= 0 and _bocca > 0.01:
		sk.set_bone_pose_rotation(mandibola, sk.get_bone_pose_rotation(mandibola)
				* Quaternion(Vector3(0, 0, 1), deg_to_rad(_bocca)))

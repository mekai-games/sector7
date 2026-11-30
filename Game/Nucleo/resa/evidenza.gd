extends RefCounted
## Gli oggetti da raccogliere (scorte, kit, munizioni, cartucce, materiali del banco, bottiglie e mattoni, le
## armi e gli oggetti chiave) si vedono: un riflesso caldo solo sul contorno, che respira piano
## (evidenza.gdshader), sopra il loro materiale. Si legge anche al buio della metro.
##   EVIDENZA.applica(modello)          # forza 1
##   EVIDENZA.applica(modello, .7)      # più tenue (le cose da lanciare)

const SHADER := preload("res://Game/Nucleo/resa/evidenza.gdshader")
static var _materiali := {}


static func applica(nodo: Node, forza := 1.0) -> void:
	if nodo == null:
		return
	var chiave := snappedf(forza, .05)
	if not _materiali.has(chiave):
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("forza", forza)
		_materiali[chiave] = m
	var mat: ShaderMaterial = _materiali[chiave]
	var tutti: Array[Node] = nodo.find_children("*", "MeshInstance3D", true, false)
	if nodo is MeshInstance3D:
		tutti.append(nodo)
	for m: Node in tutti:
		var mi := m as MeshInstance3D
		if mi.material_overlay == null:
			mi.material_overlay = mat

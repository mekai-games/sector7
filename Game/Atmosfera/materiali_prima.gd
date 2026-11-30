extends RefCounted
## Materiali puliti del PRIMA.
## Ogni materiale `<Nome>_Overgrown` del kit Overgrown City viene sostituito da una copia che usa
## il set di texture pulito del kit (stessi parametri: metallo, clearcoat, scala delle normali, doppia faccia).
## I set copiati sono in texture_prima/: <Set>_BaseColor.jpg (sRGB), <Set>_Normal.png,
## <Set>_Roughness.png e <Set>_AO.png (lineari, canale R).
## Anche le vernici dei veicoli "Abandoned" (con le chiazze di ruggine) tornano nuove:
## <Vernice>_Pulita.jpg è la stessa vernice ridipinta (strumenti/vernici.py).

const CARTELLA := "res://Game/Atmosfera/texture_prima/"
## Materiali del kit che non hanno un set con lo stesso nome: usano l'atlante delle facciate.
const SET := {"Concrete": "Facade", "Glass": "Facade", "Plaster": "Facade", "Steel": "Facade"}
## Foglie che nel kit rappresentano muschio ed edera sui modelli non vegetali.
const FOGLIE_MUSCHIO := ["Leaf_Overgrown", "LeafBroad_Overgrown"]
## Vernici ridipinte per il PRIMA e quanto diventano più lucide.
const VERNICI := {"RescuePaint": .7, "SedanPaint": .6, "TaxiPaint": .6, "PatrolPaint": .65,
		"MunicipalRed": .75, "RustPaint": .9}

static var _puliti := {}
static var _texture := {}
static var _mancanti := {}
static var _nascosto: ShaderMaterial


## Restituisce il materiale pulito per il PRIMA, oppure null se il materiale non va cambiato.
static func pulito(mat: Material) -> Material:
	var base := mat as StandardMaterial3D
	if base == null:
		return null
	if VERNICI.has(base.resource_name):
		return _vernice(base)
	if not base.resource_name.ends_with("_Overgrown") or base.resource_name in FOGLIE_MUSCHIO:
		return null
	# Stesso nome e stessi parametri: un solo materiale condiviso da tutte le istanze.
	var chiave := "%s|%.3f|%.3f|%d|%d" % [base.resource_name, base.metallic, base.normal_scale,
			base.cull_mode, int(base.clearcoat_enabled)]
	if _puliti.has(chiave):
		return _puliti[chiave]
	var nome := base.resource_name.trim_suffix("_Overgrown")
	var set_texture: String = SET.get(nome, nome)
	var risultato: StandardMaterial3D = null
	if ResourceLoader.exists(CARTELLA + set_texture + "_BaseColor.jpg"):
		risultato = base.duplicate() as StandardMaterial3D
		risultato.resource_name = nome + "_Prima"
		risultato.albedo_texture = _carica(set_texture, "BaseColor.jpg")
		risultato.normal_enabled = true
		risultato.normal_texture = _carica(set_texture, "Normal.png")
		risultato.roughness_texture = _carica(set_texture, "Roughness.png")
		risultato.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		risultato.ao_enabled = true
		risultato.ao_texture = _carica(set_texture, "AO.png")
		risultato.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		# Nel kit il blu della mappa ORM vale 1: il metallo resta il valore costante del materiale.
		risultato.metallic_texture = null
	elif kit(nome) != null:
		# Il kit ha già il materiale pulito con lo stesso nome (Asphalt, CastConcrete, vernici...):
		# si prendono le sue texture. Le vernici usano il colore ridipinto senza ruggine.
		var pulito_kit := kit(nome)
		risultato = base.duplicate() as StandardMaterial3D
		risultato.resource_name = nome + "_Prima"
		risultato.albedo_texture = pulito_kit.albedo_texture
		risultato.albedo_color = pulito_kit.albedo_color
		risultato.normal_enabled = pulito_kit.normal_enabled
		risultato.normal_texture = pulito_kit.normal_texture
		risultato.roughness_texture = pulito_kit.roughness_texture
		risultato.roughness_texture_channel = pulito_kit.roughness_texture_channel
		risultato.ao_enabled = pulito_kit.ao_enabled
		risultato.ao_texture = pulito_kit.ao_texture
		risultato.ao_texture_channel = pulito_kit.ao_texture_channel
		risultato.metallic_texture = pulito_kit.metallic_texture
		if VERNICI.has(nome) and ResourceLoader.exists(CARTELLA + nome + "_Pulita.jpg"):
			risultato.albedo_texture = _carica(nome, "Pulita.jpg")
			risultato.roughness = base.roughness * VERNICI[nome]
	elif not _mancanti.has(set_texture):
		_mancanti[set_texture] = true
		push_warning("Atmosfera: manca il set pulito '%s' in %s (resta il materiale con il muschio)."
				% [set_texture, CARTELLA])
	_puliti[chiave] = risultato
	return risultato


## Vernice nuova: stessa mappa di rilievo del kit, colore ridipinto senza ruggine, più lucida.
static func _vernice(base: StandardMaterial3D) -> StandardMaterial3D:
	var chiave := "vernice|%s|%.3f|%d" % [base.resource_name, base.metallic, int(base.clearcoat_enabled)]
	if _puliti.has(chiave):
		return _puliti[chiave]
	var percorso := CARTELLA + base.resource_name + "_Pulita.jpg"
	var risultato: StandardMaterial3D = null
	if ResourceLoader.exists(percorso):
		risultato = base.duplicate() as StandardMaterial3D
		risultato.resource_name = base.resource_name + "_Prima"
		risultato.albedo_texture = _carica(base.resource_name, "Pulita.jpg")
		risultato.roughness = base.roughness * VERNICI[base.resource_name]
	_puliti[chiave] = risultato
	return risultato


## Materiale che non disegna nulla: nasconde muschio ed edera dei modelli non vegetali nel PRIMA.
static func nascosto() -> ShaderMaterial:
	if _nascosto == null:
		var shader := Shader.new()
		shader.code = "shader_type spatial;\nrender_mode unshaded, shadows_disabled;\n" \
				+ "void vertex() { VERTEX = vec3(0.0); }\nvoid fragment() { discard; }\n"
		_nascosto = ShaderMaterial.new()
		_nascosto.shader = shader
	return _nascosto


## Materiale del kit per nome, preso da un modello che lo usa (in cache).
## Modello del kit che contiene ogni materiale pulito (versione senza _Overgrown).
const FONTE_KIT := {"Asphalt": "Street_SinkholeFlooded12m_Overgrown", "CastConcrete": "Prefab_GlassTower_Assembled",
		"MunicipalRed": "Street_Hydrant_Overgrown", "TunnelEarth": "Street_MetroTunnelBroken_Overgrown",
		"RescuePaint": "Survival_WaterJerrycan_Weathered", "SedanPaint": "Vehicle_Sedan_Abandoned",
		"PatrolPaint": "Vehicle_Patrol_Abandoned", "TaxiPaint": "Vehicle_Taxi_Abandoned",
		"OldTimber": "Survival_RopeBridge12m_Weathered"}
const MODELLI_KIT := ["Street_SinkholeFlooded12m_Overgrown", "Prefab_GlassTower_Assembled",
		"Street_MetroTunnelStraight_Overgrown", "Interior_DeskStraight_Damp"]
static var _kit := {}

static func kit(nome: String) -> StandardMaterial3D:
	if _kit.has(nome):
		return _kit[nome]
	var trovato: StandardMaterial3D = null
	var modelli: Array = MODELLI_KIT.duplicate()
	if FONTE_KIT.has(nome):
		modelli.push_front(FONTE_KIT[nome])
	for modello in modelli:
		var scena := load("res://Overgrown/assets/SM_OC_%s.gltf" % modello) as PackedScene
		var tmp := scena.instantiate()
		for n in tmp.find_children("*", "MeshInstance3D", true, false):
			var m := (n as MeshInstance3D).mesh
			for i in range(m.get_surface_count()):
				var mat := m.surface_get_material(i) as StandardMaterial3D
				if mat and mat.resource_name == nome:
					trovato = mat
		tmp.free()
		if trovato:
			break
	_kit[nome] = trovato
	return trovato


## Copia di un materiale del kit con coordinate del mondo (triplanare): va bene su blocchi di ogni misura.
## Con `macchie` falso resta solo il rilievo (normali, ruvidità, occlusione) sul colore pieno.
static func triplanare(nome: String, colore: Color, metri: float, ruvidita := -1.0,
		macchie := true) -> StandardMaterial3D:
	var base := kit(nome)
	var m: StandardMaterial3D = base.duplicate() if base else StandardMaterial3D.new()
	m.resource_name = nome + "_Blocchi"
	m.albedo_color = colore
	if not macchie:
		m.albedo_texture = null
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / metri
	m.uv1_triplanar_sharpness = 4.0
	m.cull_mode = BaseMaterial3D.CULL_BACK
	if ruvidita >= 0.0:
		m.roughness = ruvidita
	return m


static func _carica(set_texture: String, canale: String) -> Texture2D:
	var percorso := CARTELLA + set_texture + "_" + canale
	if not _texture.has(percorso):
		_texture[percorso] = load(percorso)
	return _texture[percorso]

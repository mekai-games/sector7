extends RefCounted
## Tavolozza della torre: superfici triplanari scure e umide, create una volta sola e condivise da
## tutti i piani (stesso materiale = stessa mesh unita = poche chiamate di disegno).

var intonaco: Material
var intonaco_sporco: Material
var carta: Material
var carta_scura: Material
var cemento: Material
var cemento_rotto: Material
var parquet: Material
var linoleum: Material
var moquette: Material
var piastrelle: Material
var piastrelle_bagno: Material
var soffitto: Material
var soffitto_macchiato: Material
var legno: Material
var metallo: Material
var metallo_scuro: Material
var porta_appartamento: Material
var porta_tagliafuoco: Material
var telaio: Material
var gradino: Material
var sangue: Material
var nero: Material
var emergenza_rossa: Material
var uscita_verde: Material
var neon_spento: Material
var neon_acceso: Material
var tessuto: Material
var _cantiere


func _init(c) -> void:
	_cantiere = c
	# Superfici fotografiche (Poly Haven, CC0): una famiglia di materiali coerente per tutta la torre.
	intonaco = _pbr(c, "plastered_wall_04", Color("#9a9181"), 2.4)
	intonaco_sporco = _pbr(c, "plastered_wall_04", Color("#8e897e"), 1.9)
	carta = _pbr(c, "decrepit_wallpaper", Color("#c4bba4"), 1.6)
	carta_scura = _pbr(c, "decrepit_wallpaper", Color("#8f8775"), 1.6)
	cemento = _pbr(c, "concrete_wall_006", Color("#9d9b94"), 2.6)
	cemento_rotto = _pbr(c, "concrete_wall_006", Color("#77746c"), 1.6)
	parquet = _pbr(c, "wood_floor_worn", Color("#9b8a76"), 2.0)
	# Corridoi del 30 e del 29: moquette più scura e consumata (il linoleum del set era troppo acceso).
	linoleum = _pbr(c, "dirty_carpet", Color("#6f6a62"), 1.4)
	moquette = _pbr(c, "dirty_carpet", Color("#8f8576"), 1.6)
	piastrelle = _pbr(c, "dirty_tiles", Color("#c2c0b6"), 1.4)
	piastrelle_bagno = _pbr(c, "dirty_tiles", Color("#a7b9ad"), 1.2)
	soffitto = _pbr(c, "ceiling_interior", Color("#b4b2aa"), 2.4)
	soffitto_macchiato = _pbr(c, "ceiling_interior", Color("#8e8b80"), 2.4)
	legno = c.superficie("legno_scuro", Color("#6a5643"), 1.0, .8, "legno_scuro_n", .6)
	metallo = _pbr(c, "rusty_painted_metal", Color("#8c8f8a"), 1.2, .55)
	metallo_scuro = c.tinta(Color("#2f312f"), .55, .7)
	porta_appartamento = _pbr(c, "distressed_painted_planks", Color("#7d6a58"), 1.4)
	porta_tagliafuoco = _pbr(c, "rusty_painted_metal", Color("#9a3b2e"), 1.2, .5)
	telaio = c.tinta(Color("#3b3832"), .6, .5)
	gradino = _pbr(c, "concrete_wall_006", Color("#a8a59c"), 3.0)
	sangue = _macchia()
	nero = c.tinta(Color("#050505"), 1.0)
	emergenza_rossa = c.luminoso(Color("#ff2a18"), 3.0)
	uscita_verde = c.luminoso(Color("#2dff7a"), 2.4)
	neon_spento = c.tinta(Color("#c9cbc2"), .3)
	neon_acceso = c.luminoso(Color("#dfe9ff"), 3.5)
	tessuto = c.tinta(Color("#4d4a42"), 1.0)


## Materiale fotografico per una superficie di un mobile del kit, dal nome del suo materiale
## ("OldTimber_Overgrown", "DampFabric_Overgrown"...) e dal nome del mobile (letto o divano).
## Null se il materiale va lasciato com'è (vetro, carta).
func per_mobile(materiale: String, mobile: String) -> Material:
	var base := materiale.trim_suffix("_Overgrown")
	# I mobili non si muovono più (niente fisica): usano lo shader "vissuto" nelle coordinate del mondo,
	# con sporco, aloni d'umido e macchie come pareti e pavimenti.
	match base:
		"OldTimber":
			return _pbr(_cantiere, "wood_table_worn", Color("#7d6b58"), .9)
		"DampFabric":
			if "Bed" in mobile:
				# Lenzuola ingrigite e macchiate, non più bianco-azzurre.
				return _pbr(_cantiere, "rough_linen", Color("#6c6455"), .45)
			# Divani, poltrone e sedie: lino grosso color fango (il velluto del set era rosso acceso).
			return _pbr(_cantiere, "rough_linen", Color("#6e6452"), .45)
		"Steel":
			return _pbr(_cantiere, "metal_plate_02", Color("#8c8e88"), 1.0, .6, false)
		"RustPaint":
			return _pbr(_cantiere, "rusty_painted_metal", Color("#8c8e88"), 1.0, .5, false)
		"Plaster":
			return _pbr(_cantiere, "plastered_wall_04", Color("#a39e92"), 1.5)
		"Rubber":
			return _cantiere.tinta(Color("#202120"), .85)
	return null


## Materiale PBR triplanare nel mondo (le scatole unite non hanno UV): colore, normale, rugosità.
## `metri` = lato di una ripetizione della texture. Condiviso tramite la cache del cantiere.
const VISSUTA := preload("res://Game/Fase1/effetti/superficie_vissuta.gdshader")


## Con `mondo` falso la proiezione segue l'oggetto (mobili che cadono o si spostano).
## Le superfici costruite (`mondo` vero, non metalliche) usano lo shader "vissuto": sporco, colature,
## variazioni di tono e usura sopra la texture fotografica.
static func _pbr(c, id: String, tinta: Color, metri: float, metallico := 0.0, mondo := true) -> Material:
	if mondo and metallico == 0.0:
		var chiave_v := "vissuta|%s|%s|%.2f" % [id, tinta.to_html(), metri]
		if c._mat.has(chiave_v):
			return c._mat[chiave_v]
		var cartella := "res://Game/Fase1/texture/pbr/%s/%s_" % [id, id]
		var v := ShaderMaterial.new()
		v.shader = VISSUTA
		v.set_shader_parameter("albedo_tex", load(cartella + "diff.jpg"))
		v.set_shader_parameter("normal_tex", load(cartella + "nor_gl.jpg"))
		v.set_shader_parameter("rough_tex", load(cartella + "rough.jpg"))
		v.set_shader_parameter("tinta", tinta)
		v.set_shader_parameter("metri", metri)
		c._mat[chiave_v] = v
		return v
	var chiave := "pbr|%s|%s|%.2f|%s" % [id, tinta.to_html(), metri, mondo]
	if c._mat.has(chiave):
		return c._mat[chiave]
	var base := "res://Game/Fase1/texture/pbr/%s/%s_" % [id, id]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(base + "diff.jpg")
	m.albedo_color = tinta
	m.normal_enabled = true
	m.normal_texture = load(base + "nor_gl.jpg")
	m.normal_scale = 1.0
	m.roughness_texture = load(base + "rough.jpg")
	m.roughness = 1.0
	m.metallic = metallico
	m.uv1_triplanar = true
	m.uv1_world_triplanar = mondo
	m.uv1_scale = Vector3.ONE / metri
	m.uv1_triplanar_sharpness = 6.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	c._mat[chiave] = m
	return m


## Pozza di sangue sui quad (piano.macchia): la stessa texture delle decalcomanie (genera_sangue.py),
## quasi nera dove è spessa, lucida e in rilievo dove è bagnata, opaca dove si è seccata ai bordi.
static func _macchia() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://Game/Fase1/texture/sangue.png")
	m.normal_enabled = true
	m.normal_texture = load("res://Game/Fase1/texture/sangue_n.png")
	m.roughness_texture = load("res://Game/Fase1/texture/sangue_orm.png")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.roughness = 1.0
	m.metallic_specular = .7
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

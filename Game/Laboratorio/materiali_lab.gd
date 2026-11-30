extends RefCounted
## Superfici del Lab A-07 come nel resto del gioco: texture fotografiche Poly Haven (CC0, Game/Fase1/texture/pbr e
## Game/Deposito/texture/pbr) proiettate nel mondo con lo shader "vissuto" della torre
## (Game/Fase1/effetti/superficie_vissuta.gdshader). Nel Prima (le 05:58 del test) intonaco verniciato e cemento
## sigillato, puliti; nel Dopo gli stessi muri anni dopo: sporco che sale dal pavimento, colature dal soffitto,
## aloni d'umido, muffa, crepe. Un materiale per tipo di superficie e per epoca, condiviso da tutto il bunker.

const VISSUTA := preload("res://Game/Fase1/effetti/superficie_vissuta.gdshader")
const TORRE := "res://Game/Fase1/texture/pbr/%s/%s_"
const DEPOSITO := "res://Game/Deposito/texture/pbr/%s/%s_"
const PRIMA := 0
const DOPO := 1
## Pavimento del bunker e quote dei soffitti: lo sporco in basso e il fumo in alto seguono queste altezze.
const PAVIMENTO := 5.0
const ALTO_BUNKER := 3.36
const ALTO_CAMERA := 7.0

static var _cache := {}


## Superficie vissuta. `alto` è l'altezza del locale (sporco in basso, colature dal soffitto).
static func vissuta(id: String, cartella: String, tinta: Color, metri: float, ep: int, alto: float) -> ShaderMaterial:
	var chiave := "%s|%s|%.2f|%d|%.2f" % [id, tinta.to_html(), metri, ep, alto]
	if _cache.has(chiave):
		return _cache[chiave]
	var base := cartella % [id, id]
	var m := ShaderMaterial.new()
	m.shader = VISSUTA
	m.set_shader_parameter("albedo_tex", load(base + "diff.jpg"))
	m.set_shader_parameter("normal_tex", load(base + "nor_gl.jpg"))
	m.set_shader_parameter("rough_tex", load(base + "rough.jpg"))
	m.set_shader_parameter("tinta", tinta)
	m.set_shader_parameter("metri", metri)
	m.set_shader_parameter("quota_base", PAVIMENTO)
	m.set_shader_parameter("altezza_piano", alto)
	m.set_shader_parameter("sporco", .4 if ep == PRIMA else 1.65)
	m.set_shader_parameter("colature", .22 if ep == PRIMA else 1.55)
	if ep == DOPO:
		# Il bunker sotto terra: sporco verdastro e umido freddo (la luce verde dai crolli).
		m.set_shader_parameter("colore_sporco", Color(.11, .12, .09))
		m.set_shader_parameter("colore_umido", Color(.15, .17, .13))
	_cache[chiave] = m
	return m


## Le finiture del bunker (chiavi di Game/Settore7/bunker_epoche.gd più quelle della camera del Pendolo).
static func finiture() -> Dictionary:
	return {
		PRIMA: {
			"wall": vissuta("painted_plaster_wall", DEPOSITO, Color("#c3c8c0"), 2.2, PRIMA, ALTO_BUNKER),
			"skirt": vissuta("concrete_block_wall_painted", DEPOSITO, Color("#607670"), 1.6, PRIMA, ALTO_BUNKER),
			"floor": vissuta("hangar_concrete_floor", DEPOSITO, Color("#868b85"), 3.0, PRIMA, ALTO_BUNKER),
			"ceiling": vissuta("ceiling_interior", TORRE, Color("#b9bdb6"), 2.4, PRIMA, ALTO_BUNKER),
			"wall_camera": vissuta("concrete_wall_008", DEPOSITO, Color("#a7aca4"), 2.8, PRIMA, ALTO_CAMERA),
			"skirt_camera": vissuta("concrete_block_wall_painted", DEPOSITO, Color("#5b706a"), 1.6, PRIMA, ALTO_CAMERA),
			"ceiling_camera": vissuta("concrete_wall_008", DEPOSITO, Color("#8e938b"), 3.0, PRIMA, ALTO_CAMERA),
			"colonna": vissuta("concrete_wall_008", DEPOSITO, Color("#9da29a"), 2.4, PRIMA, ALTO_CAMERA),
		},
		DOPO: {
			"wall": vissuta("peeling_painted_wall", TORRE, Color("#8c9184"), 2.0, DOPO, ALTO_BUNKER),
			"skirt": vissuta("concrete_block_wall_painted", DEPOSITO, Color("#4d5b53"), 1.6, DOPO, ALTO_BUNKER),
			"floor": vissuta("concrete_floor_damaged_01", DEPOSITO, Color("#5e655d"), 2.6, DOPO, ALTO_BUNKER),
			"ceiling": vissuta("ceiling_interior", TORRE, Color("#6f7569"), 2.4, DOPO, ALTO_BUNKER),
			"wall_camera": vissuta("concrete_wall_008", DEPOSITO, Color("#697064"), 2.8, DOPO, ALTO_CAMERA),
			"skirt_camera": vissuta("concrete_block_wall_painted", DEPOSITO, Color("#465249"), 1.6, DOPO, ALTO_CAMERA),
			"ceiling_camera": vissuta("concrete_wall_008", DEPOSITO, Color("#4f554c"), 3.0, DOPO, ALTO_CAMERA),
			"colonna": vissuta("concrete_wall_008", DEPOSITO, Color("#5f665c"), 2.4, DOPO, ALTO_CAMERA),
		},
	}

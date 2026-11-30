extends RefCounted
## Cielo, luce ambiente, nebbia e sole delle due epoche.
## PRIMA: alba limpida delle 05:58, sole basso e caldo alle spalle, lungo il viale; ombre lunghe e fredde.
## DOPO: cielo coperto, aria umida, nebbia verdastra e luce diffusa dall'alto.

const PRIMA := 0
const DOPO := 1

const PROFILI := [
	{
		"cielo": "res://Game/Atmosfera/cielo/kloppenheim_06_puresky_2k.hdr",
		"energia_cielo": .32,
		# Rotazione del cielo (gradi): porta il sole dell'HDRI nella direzione della luce.
		"rotazione_cielo": 42.0,
		"ambiente": Color("#c9d6e6"),
		"energia_ambiente": .42,
		"quota_cielo": .55,
		"nebbia": Color("#bfcad6"),
		"densita": .0026,
		"diffusione_sole": .12,
		"cielo_in_nebbia": .22,
		"saturazione": 1.14,
		"contrasto": 1.08,
		"esposizione": 1.15,
		"bagliore": .22,
		# Sole: elevazione e azimut (gradi, azimut 0 = verso -Z, positivo verso +X).
		"sole_colore": Color("#ffd3a0"),
		"sole_energia": 1.85,
		"sole_elevazione": 14.0,
		"sole_azimut": 178.0,
	},
	{
		"cielo": "res://Game/Atmosfera/cielo/kloofendal_overcast_puresky_2k.hdr",
		"energia_cielo": .3,
		"rotazione_cielo": 0.0,
		"ambiente": Color("#9fb3a5"),
		"energia_ambiente": .62,
		"quota_cielo": .35,
		"nebbia": Color("#8ea597"),
		"densita": .016,
		"diffusione_sole": 0.0,
		"cielo_in_nebbia": .55,
		"saturazione": .9,
		"contrasto": 1.04,
		"esposizione": 1.15,
		"bagliore": .25,
		"sole_colore": Color("#d4e3d6"),
		"sole_energia": .62,
		"sole_elevazione": 58.0,
		"sole_azimut": -145.0,
	},
]


static func ambiente(epoca: int) -> Environment:
	var p: Dictionary = PROFILI[epoca]
	var e := Environment.new()
	var sky := Sky.new()
	var pano := PanoramaSkyMaterial.new()
	pano.panorama = load(p.cielo)
	pano.energy_multiplier = p.energia_cielo
	sky.sky_material = pano
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.sky_rotation = Vector3(0, deg_to_rad(p.rotazione_cielo), 0)
	# Luce ambiente: parte dal cielo (riempimento azzurro nelle ombre), parte colore fisso.
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_sky_contribution = p.quota_cielo
	e.ambient_light_color = p.ambiente
	e.ambient_light_energy = p.energia_ambiente
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = p.esposizione
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	e.fog_light_color = p.nebbia
	e.fog_density = p.densita
	e.fog_sun_scatter = p.diffusione_sole
	e.fog_sky_affect = p.cielo_in_nebbia
	e.glow_enabled = true
	e.glow_intensity = p.bagliore
	e.adjustment_enabled = true
	e.adjustment_saturation = p.saturazione
	e.adjustment_contrast = p.contrasto
	return e


## Imposta colore, energia e direzione del sole per l'epoca.
static func imposta_sole(sole: DirectionalLight3D, epoca: int) -> void:
	var p: Dictionary = PROFILI[epoca]
	sole.light_color = p.sole_colore
	sole.light_energy = p.sole_energia
	# La luce va lungo il suo -Z: yaw = 180° - azimut del sole, pitch = -elevazione.
	sole.rotation_degrees = Vector3(-p.sole_elevazione, 180.0 - p.sole_azimut, 0)


## Direzione (normalizzata) verso il sole.
static func verso_sole(epoca: int) -> Vector3:
	var p: Dictionary = PROFILI[epoca]
	var a := deg_to_rad(p.sole_azimut)
	var el := deg_to_rad(p.sole_elevazione)
	return Vector3(sin(a) * cos(el), sin(el), -cos(a) * cos(el))

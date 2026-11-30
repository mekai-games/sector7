extends RefCounted
## Stile visivo del gioco, uguale in tutti i livelli nuovi.
##   "base"     com'è oggi (renderer Mobile, nessun filtro)
##   "psx"      filtro a tutto schermo: bassa risoluzione, 15 bit, dithering, grana
##   "moderno"  solo gli effetti del renderer Forward+: nebbia volumetrica, SSAO, SSIL, bagliore
## Lo stile del gioco è "moderno" (scelta di Fabio dopo la prova del PSX): Forward+ senza filtro.
## Per i confronti: `-- --stile <nome>`.

const STILE := "moderno"
const PSX := preload("res://Game/Nucleo/resa/psx_schermo.gdshader")
## Altezza della risoluzione finta del filtro PSX (scelta di Fabio: 360, pixel visibili ma leggibili).
const RIGHE := 360.0


## Torcia più credibile: alone con anello e centro caldo, ombre vere, fascio visibile nella nebbia.
static func _torcia(t: SpotLight3D, forward: bool) -> void:
	t.light_color = Color("#f1ead8")
	# Fascio ampio e forte: illumina mezza stanza, con il centro più carico.
	t.light_energy = 6.5
	t.spot_range = 26.0
	t.spot_angle = 44.0
	t.spot_attenuation = .65
	t.shadow_enabled = true
	t.shadow_bias = .04
	t.shadow_normal_bias = 1.2
	t.light_volumetric_fog_energy = .7 if forward else 0.0
	t.light_projector = _alone_torcia()


static func _alone_torcia() -> Texture2D:
	var lato := 128
	var img := Image.create(lato, lato, false, Image.FORMAT_RGB8)
	for y in lato:
		for x in lato:
			var r := Vector2(x - lato * .5 + .5, y - lato * .5 + .5).length() / (lato * .5)
			# Centro caldo e pieno che sfuma in un alone largo e morbido: nessun anello netto.
			var v := pow(1.0 - smoothstep(.0, 1.0, r), 1.6) * .85 + (1.0 - smoothstep(.3, 1.0, r)) * .3
			v *= .96 + .04 * sin(r * 23.0 + 1.7)
			img.set_pixel(x, y, Color(v, v * .97, v * .9))
	return ImageTexture.create_from_image(img)


static func scelto() -> String:
	var args := OS.get_cmdline_user_args()
	if "--stile" in args:
		return args[args.find("--stile") + 1]
	return STILE


## Applica lo stile: `ambienti` del livello e nodo a cui appendere il filtro (dopo il giocatore).
static func applica(livello: Node, ambienti: Array) -> void:
	var stile := scelto()
	var forward := RenderingServer.get_current_rendering_method() == "forward_plus"
	for env: Environment in ambienti:
		if forward:
			env.volumetric_fog_enabled = true
			env.volumetric_fog_density = .007
			env.volumetric_fog_albedo = Color("#c5cfcb")
			env.volumetric_fog_emission_energy = 0.0
			env.volumetric_fog_gi_inject = .8
			env.volumetric_fog_anisotropy = .55
			env.volumetric_fog_length = 48.0
			env.volumetric_fog_sky_affect = .35
			env.fog_density = env.fog_density * .35
			env.ssao_enabled = true
			env.ssao_radius = 1.0
			env.ssao_intensity = 1.8
			env.ssao_light_affect = .1
			env.ssil_enabled = true
			env.ssil_intensity = 1.0
			# Luce globale in tempo reale: la luce di finestre, lampade e torcia rimbalza su pareti e
			# pavimenti. Permette una luce ambiente bassissima: zone buie vere e contrasto.
			env.sdfgi_enabled = true
			env.sdfgi_use_occlusion = true
			env.sdfgi_read_sky_light = true
			env.sdfgi_bounce_feedback = .55
			env.sdfgi_cascades = 3
			env.sdfgi_min_cell_size = .22
			env.sdfgi_energy = 1.6
			env.sdfgi_normal_bias = 1.1
			env.glow_enabled = true
			# Riflessi sulle pozzanghere e sui pavimenti bagnati.
			env.ssr_enabled = true
			env.ssr_max_steps = 40
			env.ssr_fade_in = .2
			env.ssr_fade_out = 2.5
	var g: Node = livello.get("giocatore")
	if g and g.get("torcia"):
		_torcia(g.torcia, forward)
	if stile == "psx":
		var strato := CanvasLayer.new()
		strato.name = "FiltroPSX"
		strato.layer = 3
		var rett := ColorRect.new()
		rett.set_anchors_preset(Control.PRESET_FULL_RECT)
		rett.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = PSX
		m.set_shader_parameter("righe", RIGHE)
		rett.material = m
		strato.add_child(rett)
		livello.add_child(strato)

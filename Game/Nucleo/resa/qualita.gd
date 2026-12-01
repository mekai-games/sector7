extends RefCounted
## Impostazioni grafiche per i PC meno potenti (menu: GRAPHICS), applicate al livello in corso:
##   qualita_ombre       3 alta (com'era), 2 media (mappe più piccole, bordi meno morbidi),
##                       1 bassa (mappe piccole, bordi netti), 0 niente ombre (né luci né sole)
##   scala_3d            frazione della risoluzione a cui si disegna il 3D (FSR la riporta a schermo)
##   luce_globale        SDFGI (rimbalzo della luce)
##   nebbia_volumetrica  nebbia che prende la luce (spenta: nebbia semplice un po' più fitta)
##   effetti_schermo     occlusione ambientale (SSAO, SSIL) e riflessi (SSR)
##   luminosita          curva gamma a tutto schermo (strato "Luminosita", sotto l'HUD; spento a 1)
## A 1.0 di scala e tutto acceso il gioco resta identico (filtro PSX compreso).
##   QUALITA.applica(livello)   all'avvio e a ogni cambio (lo collega livello_base.gd)

const IMPOSTAZIONI := preload("res://Game/UI/impostazioni.gd")
const LUMINOSITA := preload("res://Game/Nucleo/resa/luminosita.gdshader")
## Lato dell'atlante delle ombre delle luci per qualità 0..3, e morbidezza dei bordi.
const ATLANTE := [0, 512, 1024, 2048]
const MORBIDEZZA := [RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_HARD,
		RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW]


static var _morbidezza := -1


static func applica(livello: Node) -> void:
	if livello == null or not livello.is_inside_tree():
		return
	_luminosita(livello)
	var forward := RenderingServer.get_current_rendering_method() == "forward_plus"
	var vp := livello.get_viewport()
	var ombre := clampi(roundi(float(IMPOSTAZIONI.valore("qualita_ombre"))), 0, 3)
	# Nel browser le ombre delle lampade (sei passate per ognuna in Compatibility) costano troppo: solo il sole.
	var atlante: int = 0 if OS.has_feature("web") else ATLANTE[ombre]
	if vp.positional_shadow_atlas_size != atlante:
		vp.positional_shadow_atlas_size = atlante
	# La morbidezza delle ombre ricompila gli shader: solo se cambia (un livello che prende il posto di un altro
	# mentre si cammina la riapplicava uguale, con un fermo e gli avvisi del motore).
	if _morbidezza != MORBIDEZZA[ombre]:
		_morbidezza = MORBIDEZZA[ombre]
		RenderingServer.positional_soft_shadow_filter_set_quality(MORBIDEZZA[ombre])
		RenderingServer.directional_soft_shadow_filter_set_quality(MORBIDEZZA[ombre])
	var sole: DirectionalLight3D = livello.get("sole")
	if sole:
		if not sole.has_meta("ombra"):
			sole.set_meta("ombra", sole.shadow_enabled)
		sole.shadow_enabled = ombre > 0 and sole.get_meta("ombra")
	var scala := float(IMPOSTAZIONI.valore("scala_3d"))
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if scala < .99 and forward else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = scala if scala < .99 else 1.0
	if not forward:
		return
	var gi := bool(IMPOSTAZIONI.valore("luce_globale"))
	var nebbia := bool(IMPOSTAZIONI.valore("nebbia_volumetrica"))
	var schermo := bool(IMPOSTAZIONI.valore("effetti_schermo"))
	var ambienti: Array = livello.get("ambienti") if livello.get("ambienti") else []
	var bunker: Variant = livello.get("ambienti_bunker")
	if bunker is Array:
		ambienti = ambienti + bunker
	for env: Environment in ambienti:
		if env == null:
			continue
		# Com'erano dopo lo stile visivo: la qualità può solo spegnere ciò che era acceso.
		if not env.has_meta("qualita_base"):
			env.set_meta("qualita_base", {"sdfgi": env.sdfgi_enabled, "volumetrica": env.volumetric_fog_enabled,
					"nebbia": env.fog_density, "ssao": env.ssao_enabled, "ssil": env.ssil_enabled, "ssr": env.ssr_enabled,
					"ambiente": env.ambient_light_energy})
		var base: Dictionary = env.get_meta("qualita_base")
		env.sdfgi_enabled = base.sdfgi and gi
		# Senza rimbalzo della luce le zone buie diventerebbero nere: un po' più di luce ambiente.
		env.ambient_light_energy = base.ambiente * (1.0 if gi or not base.sdfgi else 1.6)
		env.volumetric_fog_enabled = base.volumetrica and nebbia
		env.fog_density = base.nebbia * (1.0 if nebbia or not base.volumetrica else 2.2)
		env.ssao_enabled = base.ssao and schermo
		env.ssil_enabled = base.ssil and schermo
		env.ssr_enabled = base.ssr and schermo


## Lo strato della luminosità: sopra il 3D, le braccia e la lente (strati 3 e 4), sotto l'HUD (5).
static func _luminosita(livello: Node) -> void:
	var g := float(IMPOSTAZIONI.valore("luminosita"))
	var strato := livello.get_node_or_null("Luminosita") as CanvasLayer
	if strato == null:
		if absf(g - 1.0) < .01:
			return
		strato = CanvasLayer.new()
		strato.name = "Luminosita"
		strato.layer = 4
		var r := ColorRect.new()
		r.name = "Curva"
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = LUMINOSITA
		r.material = m
		strato.add_child(r)
		livello.add_child(strato)
	strato.visible = absf(g - 1.0) >= .01
	((strato.get_node("Curva") as ColorRect).material as ShaderMaterial).set_shader_parameter("gamma", g)

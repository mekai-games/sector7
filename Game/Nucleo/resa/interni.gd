extends RefCounted
## Resa degli interni, uguale in tutte le fasi (prima stava in Game/Fase1/fase1.gd).
##
##   INTERNI.contrasto(ambienti)          ombre e angoli scuri, luce rimbalzata meno uniforme
##   INTERNI.qualita_interna(ambienti)    effetti di schermo più leggeri sotto il filtro PSX
##   INTERNI.occhio_adattivo(camera)      esposizione automatica a limiti stretti


## Più contrasto (riferimento: The Last of Us, Outlast): la luce globale rimbalza meno e in modo
## meno uniforme, l'occlusione ambientale scurisce angoli, battiscopa e mobili anche dove arriva la
## luce. Corridoi e stanze leggono pozze di luce e zone buie invece di un grigio uniforme.
static func contrasto(ambienti: Array) -> void:
	for env: Environment in ambienti:
		env.sdfgi_energy = minf(env.sdfgi_energy, 1.15)
		env.ambient_light_energy *= .75
		env.ssao_intensity = 2.4
		env.ssao_power = 1.7
		env.ssao_detail = .8
		env.ssao_light_affect = .25
		env.ssao_ao_channel_affect = .3


## Qualità interna degli effetti di schermo: sotto il filtro PSX (432 righe) la differenza non si
## vede, il tempo della GPU sì. Occlusione e luce indiretta a metà risoluzione, riflessi più corti,
## nebbia volumetrica su una griglia più rada.
static func qualita_interna(ambienti: Array) -> void:
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_LOW, true, .5, 2, 50.0, 300.0)
	RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_LOW, true, .5, 2, 50.0, 300.0)
	RenderingServer.environment_set_volumetric_fog_volume_size(64, 48)
	# Luce rimbalzata: dentro bastano due cascate; le luci che pulsano e sfarfallano si riversano
	# nella luce globale ogni 8 fotogrammi invece che ogni 2.
	RenderingServer.environment_set_sdfgi_frames_to_update_light(RenderingServer.ENV_SDFGI_UPDATE_LIGHT_IN_8_FRAMES)
	# Celle più grandi, metà altezza e niente occlusione: camminando la luce globale rifà meno celle
	# (misurato scendendo le scale dal 31 al 29: p95 da 19 a 17 ms, scatto al cambio di piano da
	# 17–68 a 15–21 ms) e a vista cambia appena (angoli un filo più scuri). `-- --sdfgi_piena` per
	# misurare com'era.
	var piena := "--sdfgi_piena" in OS.get_cmdline_user_args()
	for env: Environment in ambienti:
		env.ssr_max_steps = mini(env.ssr_max_steps, 24)
		env.sdfgi_cascades = mini(env.sdfgi_cascades, 2)
		if not piena:
			env.sdfgi_use_occlusion = false
			env.sdfgi_min_cell_size = maxf(env.sdfgi_min_cell_size, .32)
			env.sdfgi_y_scale = Environment.SDFGI_Y_SCALE_50_PERCENT


## Esposizione automatica, come l'occhio: al buio la vista si apre piano piano (si distinguono appena
## le forme), davanti a una finestra si richiude. Limiti stretti: il buio resta buio e fa paura
## (prima arrivava a 320 e al buio si vedeva quasi come di giorno).
static func occhio_adattivo(camera: Camera3D, massima := 140.0) -> void:
	var a := CameraAttributesPractical.new()
	a.auto_exposure_enabled = true
	a.auto_exposure_scale = .17
	a.auto_exposure_speed = .6
	a.auto_exposure_min_sensitivity = 60.0
	a.auto_exposure_max_sensitivity = massima
	camera.attributes = a

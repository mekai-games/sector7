extends "res://Game/Fase1/sequenze/sequenza.gd"
## Risveglio nella camera del 31C: schermo nero, il protagonista si tira su da terra accanto alla
## finestra, pensa ad alta voce (shard finite) e riceve il primo obiettivo.

signal finita

const VOCE_RISVEGLIO := preload("res://Game/Audio/Voci/Lucius/risveglio.wav")

var in_corso := false


func avvia() -> void:
	in_corso = true
	var g: CharacterBody3D = liv.giocatore
	liv.attivo = false
	liv.hud_vita.nero_subito()
	liv.hud.mostra_aiuto("")
	g.occhio.position.y = .3
	g.occhio.rotation = Vector3(.32, 0, deg_to_rad(-62))
	await attendi(.8)
	liv.hud_vita.dissolvi_da_nero(3.2)
	var voce := AudioStreamPlayer.new()
	voce.stream = VOCE_RISVEGLIO
	voce.bus = &"Effetti"
	add_child(voce)
	voce.finished.connect(voce.queue_free)
	voce.play()
	liv.sottotitoli.sequenza(TESTI.INTRO)
	# A terra, poi seduto, poi in piedi: la camera si raddrizza piano.
	var tw := g.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_interval(1.6)
	tw.tween_property(g.occhio, "rotation:z", deg_to_rad(-8), 1.4)
	tw.parallel().tween_property(g.occhio, "position:y", .85, 1.4)
	tw.tween_interval(.5)
	tw.tween_property(g.occhio, "position:y", g.ALTEZZA, 1.3)
	tw.parallel().tween_property(g.occhio, "rotation:z", 0.0, 1.1)
	tw.parallel().tween_property(g.occhio, "rotation:x", -.05, 1.3)
	await tw.finished
	liv.attivo = true
	liv.hud.mostra_aiuto("[Click] look around   [WASD] move   [Shift] run   [E] use   [Esc] pause")
	liv.sottotitoli.obiettivo(TESTI.OBIETTIVO_STANZA)
	in_corso = false
	finita.emit()

extends Node
## Ponte per il collaudo da fuori: un programma (o un agente) gioca mandando comandi e ricevendo
## solo ciò che vedrebbe un giocatore. Si attiva con `-- --collaudo <cartella>`.
##
## Protocollo a file nella cartella:
##   comando.json  {"id": N, "azioni": [ {...}, ... ]}   scritto dal controllore
##   stato.json    {"id": N, ...}                       scritto qui dopo aver eseguito le azioni
##   vista_N.jpg   lo schermo dopo le azioni (anche vista.jpg, sempre l'ultima)
## Tra un comando e l'altro il gioco resta in pausa: chi gioca può pensare quanto vuole.
##
## Azioni (campo "tipo"):
##   gira       {"gradi": 30}        a destra se positivo, a sinistra se negativo
##   guarda     {"gradi": -15}       in alto se positivo, in basso se negativo
##   cammina    {"secondi": 1.5, "verso": "avanti|indietro|sinistra|destra", "corsa": false}
##   usa        tasto E sull'oggetto al centro dello schermo
##   spara  ricarica  torcia  cura  salta  cambia_epoca  chiudi (chiude un documento aperto)
##   attendi    {"secondi": 2}
## Lo stato contiene solo testi visibili a schermo: azione sotto il mirino, sottotitolo, obiettivo,
## messaggio, documento aperto, vita, kit, colpi; più "morto" e "fase_finita".

const VERSI := {"avanti": "g_avanti", "indietro": "g_indietro", "sinistra": "g_sinistra", "destra": "g_destra"}
const DURATA_MASSIMA := 6.0

var livello: Node
var cartella := ""
var _ultimo := 0
var _occupato := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(cartella)
	for f in ["comando.json", "stato.json"]:
		if FileAccess.file_exists(cartella.path_join(f)):
			DirAccess.remove_absolute(cartella.path_join(f))
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_primo_stato.call_deferred()


func _primo_stato() -> void:
	# Si parte dall'inizio dell'intro (schermo che si schiarisce): chi gioca la guarda con "attendi".
	for i in 40:
		await get_tree().process_frame
	await _scrivi_stato(0)
	get_tree().paused = true


func _process(_dt: float) -> void:
	if _occupato:
		return
	var percorso := cartella.path_join("comando.json")
	if not FileAccess.file_exists(percorso):
		return
	var dati: Variant = JSON.parse_string(FileAccess.get_file_as_string(percorso))
	if not dati is Dictionary or int(dati.get("id", 0)) <= _ultimo:
		return
	_occupato = true
	_ultimo = int(dati.id)
	_esegui(dati.get("azioni", []))


func _esegui(azioni: Array) -> void:
	get_tree().paused = false
	var g: CharacterBody3D = livello.giocatore
	for a in azioni:
		if not a is Dictionary:
			continue
		match String(a.get("tipo", "")):
			"gira":
				g.rotate_y(-deg_to_rad(float(a.get("gradi", 0))))
				await _fotogrammi(2)
			"guarda":
				g.occhio.rotation.x = clampf(g.occhio.rotation.x + deg_to_rad(float(a.get("gradi", 0))), -1.4, 1.4)
				await _fotogrammi(2)
			"cammina":
				var azione: String = VERSI.get(String(a.get("verso", "avanti")), "g_avanti")
				var corsa := bool(a.get("corsa", false))
				Input.action_press(azione)
				if corsa:
					Input.action_press("g_corri")
				await get_tree().create_timer(clampf(float(a.get("secondi", 1.0)), .1, DURATA_MASSIMA), false).timeout
				Input.action_release(azione)
				Input.action_release("g_corri")
				await _fotogrammi(3)
			"usa":
				if g.bersaglio and livello.attivo:
					livello.usa(g.bersaglio)
				await _fotogrammi(6)
			"spara":
				if livello.attivo and g.arma.spara():
					g._colpo()
				await get_tree().create_timer(.35, false).timeout
			"ricarica":
				g.arma.ricarica()
				await get_tree().create_timer(2.2, false).timeout
			"torcia", "cura", "salta", "cambia_epoca":
				var nome: String = {"torcia": "g_torcia", "cura": "g_cura", "salta": "g_salto", "cambia_epoca": "g_cambia"}[a.tipo]
				var ev := InputEventAction.new()
				ev.action = nome
				ev.pressed = true
				Input.parse_input_event(ev)
				Input.action_press(nome)
				await _fotogrammi(2)
				Input.action_release(nome)
				await get_tree().create_timer(.6, false).timeout
			"chiudi":
				if livello.documento.e_aperto:
					livello.documento.chiudi()
				await _fotogrammi(10)
			"attendi":
				await get_tree().create_timer(clampf(float(a.get("secondi", 1.0)), .1, DURATA_MASSIMA), false).timeout
	await _fotogrammi(4)
	await _scrivi_stato(_ultimo)
	get_tree().paused = true
	_occupato = false


func _fotogrammi(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _scrivi_stato(id: int) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	# 960 px di larghezza: si legge tutto e costa poco a chi guarda.
	img.resize(960, roundi(960.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_BILINEAR)
	var nome := "vista_%d.jpg" % id
	img.save_jpg(cartella.path_join(nome), .82)
	img.save_jpg(cartella.path_join("vista.jpg"), .82)
	var stato := {
		"id": id,
		"vista": cartella.path_join(nome),
		"azione_sotto_il_mirino": livello.hud._azione,
		"sottotitolo": _sottotitolo(),
		"obiettivo": _obiettivo(),
		"messaggio": livello.hud.testo_messaggio.text if livello.hud.testo_messaggio.modulate.a > .1 else "",
		"documento_aperto": _documento(),
		"vita": roundi(livello.vita.punti),
		"kit_medici": livello.vita.kit,
		"pistola": livello.giocatore.arma.pistola_presente,
		"colpi": livello.giocatore.arma.colpi if livello.giocatore.arma.pistola_presente else 0,
		"riserva": livello.giocatore.arma.riserva if livello.giocatore.arma.pistola_presente else 0,
		"torcia_accesa": livello.giocatore.torcia.visible,
		"morto": livello.vita.e_morto,
		"puoi_muoverti": livello.attivo,
		"fase_finita": livello.fine_fase.finita if livello.get("fine_fase") else false,
	}
	var f := FileAccess.open(cartella.path_join("stato.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(stato, "  "))
	f.close()


func _sottotitolo() -> String:
	var s: Node = livello.sottotitoli
	return s._riga.text if s._fondo.modulate.a > .05 else ""


func _obiettivo() -> String:
	var s: Node = livello.sottotitoli
	return s._testo_obiettivo.text if s._obiettivo.modulate.a > .05 else ""


func _documento() -> String:
	var d: Node = livello.documento
	if not d.e_aperto:
		return ""
	return d.titolo.text + "\n" + d.corpo.get_parsed_text()

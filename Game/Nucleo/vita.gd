extends Node
## Vita del giocatore, kit medici (tasto H) e morte.
##
##   ferisci(danno, da)   da = punto da cui arriva il colpo (per la scossa e l'indicatore)
##   cura(punti)
##   aggiungi_kit(n)
##   salva() / ripristina(dati)   per i checkpoint del livello
## Segnali: ferito(punti_rimasti), morto.

signal ferito(rimasti: float)
signal morto

const MASSIMO := 100.0
const CURA_KIT := 55.0
## Dopo un colpo, per un attimo non se ne prendono altri (niente raffiche ingiuste).
const PROTEZIONE := .45

var punti := MASSIMO
var kit := 0
var e_morto := false
var livello: Node
var hud: CanvasLayer
var _protetto := 0.0


func collega(nuovo_livello: Node, nuovo_hud: CanvasLayer) -> void:
	livello = nuovo_livello
	hud = nuovo_hud
	hud.imposta_vita(punti / MASSIMO, kit)


func _process(dt: float) -> void:
	_protetto = maxf(_protetto - dt, 0.0)
	if e_morto or livello == null or not livello.attivo:
		return
	if Input.is_action_just_pressed("g_cura"):
		usa_kit()


func ferisci(danno: float, da := Vector3.INF) -> void:
	if e_morto or _protetto > 0.0:
		return
	_protetto = PROTEZIONE
	punti = maxf(punti - danno, 0.0)
	var g: Node = livello.giocatore
	var verso := 0.0
	if da != Vector3.INF and g:
		var locale: Vector3 = g.global_transform.affine_inverse() * da
		verso = clampf(locale.x / maxf(absf(locale.z), .5), -1.0, 1.0)
	if g and g.has_method("scuoti"):
		g.scuoti(clampf(danno / 35.0, .3, 1.0), verso)
	hud.colpo(clampf(danno / 40.0, .35, 1.0))
	hud.imposta_vita(punti / MASSIMO, kit)
	ferito.emit(punti)
	if punti <= 0.0:
		_muori()


func cura(quanti: float) -> void:
	punti = minf(punti + quanti, MASSIMO)
	hud.imposta_vita(punti / MASSIMO, kit)


func aggiungi_kit(n := 1) -> void:
	kit += n
	hud.imposta_vita(punti / MASSIMO, kit)


func usa_kit() -> void:
	if kit <= 0:
		livello.messaggio("No medkits left.")
		return
	if punti >= MASSIMO - 1.0:
		livello.messaggio("I'm not hurt.")
		return
	kit -= 1
	cura(CURA_KIT)
	hud.curato()
	if livello.suoni:
		livello.suoni.suona("raccogli")


## Morte immediata (per esempio un salto della creatura nella fuga).
func uccidi(da := Vector3.INF) -> void:
	_protetto = 0.0
	ferisci(punti + 1.0, da)


func salva() -> Dictionary:
	return {"punti": punti, "kit": kit}


func ripristina(dati: Variant) -> void:
	e_morto = false
	_protetto = 1.0
	if dati is Dictionary:
		punti = maxf(dati.get("punti", MASSIMO), 35.0)
		kit = dati.get("kit", 0)
	else:
		punti = MASSIMO
	hud.imposta_vita(punti / MASSIMO, kit)


func _muori() -> void:
	e_morto = true
	var g: Node = livello.giocatore
	if g and g.has_method("cadi"):
		g.cadi()
	hud.morte()
	morto.emit()

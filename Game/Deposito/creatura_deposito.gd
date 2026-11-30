extends "res://Game/Fase1/mostri/mostro.gd"
## Creatura del deposito: la creatura della Fase 1 (navigazione, porte, pareti e soffitto, ferite,
## carne che si stacca, ossa fisiche alla morte) che esiste solo nel Dopo.
##
## - Modello, sagoma colpibile, ferite e pezzi di carne stanno sullo strato del Dopo: nel Prima non si
##   vedono (si vedono solo con la lente) e i colpi le attraversano.
## - Urta e vede anche la geometria del Dopo (crolli, rottami): `maschera_mondo` = comune | Dopo.
## - Se il giocatore passa al Prima lo perde: va dove è sparito, annusa attorno e torna alla ronda.
## - Ronda lungo la navigazione, in piedi (Walk) o a quattro zampe (Crawl), con soste; vede e sente
##   come una sveglia. Da lontano galoppa e balza (Pounce), da vicino affonda o si alza e graffia.
## Varianti: `rendi_quieta()` (si nutre e non si accorge di nulla finché non si è vicini),
## `rendi_madre()` (il nido del Bonded Store: più grande, regge molti colpi), `rendi_guardiano()`,
## `rendi_nidiata()` (i piccoli attorno alla madre).

## Partenza e giro, per rimetterla a posto quando si riparte da un punto di ripresa.
var partenza := Vector3.ZERO
var giro_iniziale: Array = []
var passo_giro := .35
var quieta := false
## Zona della ronda (solo informativa: la creatura insegue anche fuori).
var area := Rect2()
## Compatibilità con i collaudi del deposito.
var viva: bool:
	get:
		return e_viva()
var allerta: bool:
	get:
		return _allarmata or stato in [ALLERTA, INSEGUE, ATTACCA, CERCA]
	set(v):
		_allarmata = v
		if v and stato in [DORME, VAGA]:
			attenta = true
			vista = maxf(vista, 16.0)
var _allarmata := false


## Da chiamare prima di add_child.
func prepara_deposito(liv: Node3D, nome_variante: String, punti: Array, confini: Rect2, ritmo: float) -> void:
	variante = nome_variante
	maschera_mondo = liv.L_COMUNE | liv.L_EPOCA[liv.DOPO]
	strato_modello = liv.L_EPOCA[liv.DOPO]
	attenta = true
	balzo = true
	giro_navigato = true
	rampicante = true
	# Il ritmo di Pietro (2,4–3,3 m/s) era il passo di caccia in piedi: qui si galoppa.
	velocita = clampf(ritmo * 1.5, 3.8, 5.0)
	vista = 11.0
	udito = 22.0
	danno = 24.0
	area = confini
	partenza = punti[0]
	position = punti[0]
	giro_iniziale = punti.duplicate()
	var caso := RandomNumberGenerator.new()
	caso.seed = int(absf(punti[0].x * 131.0 + punti[0].z * 17.0))
	if caso.randf() < .5:
		clip_giro = &"Walk"
		passo_giro = caso.randf_range(.55, .75)
	else:
		clip_giro = &"Crawl"
		passo_giro = caso.randf_range(.3, .38)


func _ready() -> void:
	super()
	if not quieta and giro_iniziale.size() > 1:
		vaga(giro_iniziale, passo_giro)


## Presente solo nel Dopo: nel Prima la sagoma non si colpisce.
func presente(si: bool) -> void:
	if stato != MORTA and _sagoma:
		_sagoma.collision_layer = L_NEMICI if si else 0


## Torna alla partenza e al suo giro, senza memoria del giocatore (si riparte da un punto di ripresa).
func rimetti() -> void:
	if stato == MORTA:
		return
	# Creatura di un agguato (Fase1/mostri/agguato.gd): torna nascosta e l'agguato si riarma.
	if has_meta("agguato"):
		get_meta("agguato").ripristina({})
		return
	velocity = Vector3.ZERO
	global_position = partenza
	if quieta:
		stato = DORME
		suona_clip(posa, .2)
	elif giro_iniziale.size() > 1:
		vaga(giro_iniziale, passo_giro)
	else:
		stato = DORME
		suona_clip(posa, .2)


## Già uccisa in un salvataggio (Continue dal titolo): sparisce senza clip, suoni né sangue.
func togli_morta() -> void:
	stato = MORTA
	velocity = Vector3.ZERO
	collision_layer = 0
	if _sagoma:
		_sagoma.collision_layer = 0
	if _forma:
		_forma.set_deferred("disabled", true)
	if agente:
		agente.avoidance_enabled = false
	hide()
	process_mode = Node.PROCESS_MODE_DISABLED


## Si nutre a quattro zampe e non si accorge di chi arriva finché non è vicino (o finché non spara).
func rendi_quieta() -> void:
	quieta = true
	attenta = false
	rampicante = false
	posa = &"Idle_Quadruped"
	vista = 4.5
	udito = 16.0
	stato = DORME


## La Nidiata (la variante "nidiata" va data a prepara_deposito): dopo add_child rifà il giro a
## quattro zampe e piano.
func rendi_nidiata() -> void:
	super()
	passo_giro = .3
	if is_inside_tree() and not quieta and giro_iniziale.size() > 1:
		vaga(giro_iniziale, passo_giro)


## La madre del nido: più grande e lenta, regge molti colpi, picchia forte. Resta a terra.
func rendi_madre() -> void:
	vita_massima = 300.0
	vita = vita_massima
	danno = 40.0
	velocita = 3.9
	vista = 13.0
	rampicante = false
	portata = 2.1
	set_meta("madre", true)
	if modello:
		modello.scale = Vector3.ONE * 1.32
	for f in _sagoma.get_children():
		var forma := f as CollisionShape3D
		(forma.shape as BoxShape3D).size *= 1.32
		forma.position *= 1.32


## Il guardiano in fondo all'Archivio D2: resiste di più e vede lontano nel buio.
func rendi_guardiano() -> void:
	vita_massima = 170.0
	vita = vita_massima
	vista = 14.0
	danno = 30.0


## Custode (metro, Pietro): bruto corazzato e lento, regge molti colpi e picchia forte. Variante "custode"
## (va data a prepara_deposito). Resta a terra.
func rendi_custode() -> void:
	vita_massima = 260.0
	vita = vita_massima
	danno = 34.0
	velocita = 3.4
	vista = 12.0
	rampicante = false
	portata = 2.0
	set_meta("custode", true)


## Eco (metro, Pietro): cacciatrice veloce che trova il giocatore dai rumori anche al buio. Variante "eco".
func rendi_eco() -> void:
	vita_massima = 80.0
	vita = vita_massima
	danno = 22.0
	velocita = 5.4
	vista = 6.0
	udito = 34.0
	set_meta("eco", true)

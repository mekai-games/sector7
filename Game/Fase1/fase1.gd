extends "res://Game/Nucleo/livello_base.gd"
## Fase 1 · La torre.
## Il protagonista si sveglia al 31° piano senza shard: non può cambiare epoca. Raccoglie torcia e
## piede di porco, esce, scende, scappa dal branco chiudendo la porta tagliafuoco, trova la pistola
## al 29. La valigetta del corriere è vuota: la S-Corp ha portato le shard nel suo laboratorio al 22.
## Chiave dal posto di guardia, corrente dalla sala quadri, ascensore, botola, laboratorio,
## il caveau vuoto, le shard. Fine della fase.
##
## Questo script tiene insieme i pezzi e non contiene logica di gioco propria:
##   torre/     geometria dei piani (torre.gd, piano_NN.gd)
##   esterno/   città, nebbia, pioggia, lampi
##   oggetti/   oggetti da raccogliere
##   mostri/    creature e branco
##   sequenze/  intro, fuga, scontro, discesa, laboratorio, fine fase (ognuna un nodo con il suo stato)
##   testi.gd   tutte le righe in inglese mostrate al giocatore
## Prove: `-- --cattura <cartella>` (viste fisse), `-- --test` (percorso e logica, vedi prove/).

const M := preload("res://Game/Fase1/torre/misure.gd")
const TORRE := preload("res://Game/Fase1/torre/torre.gd")
const ESTERNO := preload("res://Game/Fase1/esterno/esterno.gd")
const CIELO := preload("res://Game/Atmosfera/cielo.gd")
const TESTI := preload("res://Game/Fase1/testi.gd")
const RACCOGLIBILE := preload("res://Game/Fase1/oggetti/raccoglibile.gd")
const MODELLI := preload("res://Game/Fase1/oggetti/modelli.gd")
const ZONA := preload("res://Game/Nucleo/zona.gd")
const INTERNI := preload("res://Game/Nucleo/resa/interni.gd")
const PORTA := preload("res://Game/Nucleo/porta.gd")
const NAVIGAZIONE := preload("res://Game/Nucleo/navigazione.gd")
const INTRO := preload("res://Game/Fase1/sequenze/intro.gd")
const FUGA := preload("res://Game/Fase1/sequenze/fuga.gd")
const SCONTRO := preload("res://Game/Fase1/sequenze/scontro.gd")
const FINE_FASE := preload("res://Game/Fase1/sequenze/fine_fase.gd")
const EVASIONE := preload("res://Game/Fase1/sequenze/evasione.gd")
const PALAZZO := preload("res://Game/Fase1/esterno/palazzo_vicino.gd")
const DISCESA := preload("res://Game/Fase1/sequenze/discesa.gd")
const LABORATORIO := preload("res://Game/Fase1/sequenze/laboratorio.gd")
const AGGUATI := preload("res://Game/Fase1/sequenze/agguati.gd")
const INFEZIONE_TORRE := preload("res://Game/Fase1/torre/infezione_torre.gd")
const AIUTO_BASE := "[WASD] move   [Shift] run   [C] crouch   [V] shove   [G] throw   [E] use   [F] flashlight   [J] objectives"

var torre: Node3D
var esterno: Node3D
var intro: Node
var fuga: Node
var scontro: Node
var fine_fase: Node
## La fuga finale dalle shard al salto (sequenze/evasione.gd) e il palazzo di fronte dove si atterra.
var evasione: Node
var palazzo: Node3D
var discesa: Node
var laboratorio: Node
## Creature nascoste che saltano fuori (sequenze/agguati.gd).
var agguati: Node
## L'infezione della specie nei piani (torre/infezione_torre.gd): chiazze, organi, uova.
var infezione: Array = []
## Oggetti da raccogliere per chiave di `stato` (true = già presi).
var oggetti := {}
var _negazioni := 0


func _init() -> void:
	epoca_iniziale = DOPO
	cambio_sbloccato = false


func _costruisci() -> void:
	_ambiente()
	torre = TORRE.new()
	add_child(torre)
	torre.costruisci(self)
	esterno = ESTERNO.new()
	add_child(esterno)
	esterno.costruisci(self)
	esterno.usa_ambiente(ambienti[DOPO])
	palazzo = PALAZZO.new()
	palazzo.costruisci(self, torre)
	esterno.pioggia_dentro(torre.punto("pioggia_dentro"), Vector3(3.8, .4, 2.0))
	var atmosfera: Node3D = preload("res://Game/Fase1/effetti/atmosfera_torre.gd").new()
	add_child(atmosfera)
	atmosfera.costruisci(torre)
	# Natura che entra dai crolli e corpi che raccontano cosa è successo.
	preload("res://Game/Fase1/effetti/natura.gd").new(torre, atmosfera).costruisci()
	preload("res://Game/Fase1/effetti/cadaveri.gd").new(torre, atmosfera).costruisci()
	var vivi: Node3D = preload("res://Game/Fase1/effetti/effetti_vivi.gd").new()
	add_child(vivi)
	vivi.costruisci(torre, self, atmosfera)
	_oggetti()
	_pensieri()


func _prepara_giocatore(g: CharacterBody3D) -> void:
	g.pistola_iniziale = false
	g.torcia_disponibile = false
	g.position = torre.punto("spawn")


func _dopo_costruzione() -> void:
	# Al 31 le creature non si sentono: cominciano scendendo la scala (Fabio, 26/11).
	suoni.filtro_mostri = _rumore_mostri
	_assesta_e_naviga()
	_occhio_adattivo()
	_contrasto()
	_qualita_interna()
	var camera_viva: Node = preload("res://Game/Fase1/effetti/camera_viva.gd").new()
	camera_viva.livello = self
	camera_viva.name = "CameraViva"
	add_child(camera_viva)
	var guarda: Vector3 = torre.punto("spawn_guarda")
	var verso := guarda - giocatore.global_position
	giocatore.rotation.y = atan2(-verso.x, -verso.z)
	suoni.pioggia(true, .5)
	hud.mostra_aiuto(AIUTO_BASE)
	stato = {"torcia": false, "piede_di_porco": false, "kit_casa": false, "porta_casa": false,
			"pistola": false, "munizioni": false, "kit_servizio": false, "shard": false}
	intro = INTRO.new(self)
	fuga = FUGA.new(self)
	scontro = SCONTRO.new(self)
	discesa = DISCESA.new(self)
	laboratorio = LABORATORIO.new(self)
	fine_fase = FINE_FASE.new(self)
	evasione = EVASIONE.new(self)
	agguati = AGGUATI.new(self)
	for s in [intro, fuga, scontro, discesa, laboratorio, evasione, fine_fase, agguati]:
		add_child(s)
		s.prepara()
	fuga.iniziata.connect(func() -> void: hud.mostra_aiuto(AIUTO_BASE))
	_semina_infezione()
	_checkpoint_a_zone()
	var args := OS.get_cmdline_user_args()
	if "--cattura" in args:
		_cattura(args[args.find("--cattura") + 1])
	elif "--collaudo" in args:
		var ponte: Node = load("res://Game/Nucleo/collaudo/ponte.gd").new()
		ponte.livello = self
		ponte.cartella = args[args.find("--collaudo") + 1]
		add_child(ponte)
		intro.avvia()
	elif "--esploratore" in args:
		var bot: Node = load("res://Game/Nucleo/collaudo/esploratore.gd").new()
		bot.livello = self
		bot.cartella = args[args.find("--esploratore") + 1]
		add_child(bot)
		intro.avvia()
	elif "--creature" in args:
		add_child(load("res://Game/Fase1/prove/prova_creature.gd").new(self, args[args.find("--creature") + 1]))
	elif "--porte" in args:
		add_child(load("res://Game/Fase1/prove/prova_porte.gd").new(self))
	elif "--mischia" in args:
		add_child(load("res://Game/Fase1/prove/prova_mischia.gd").new(self))
	elif "--agguati" in args:
		add_child(load("res://Game/Fase1/prove/prova_agguati.gd").new(self))
	elif "--arredi" in args:
		add_child(load("res://Game/Fase1/prove/controlla_arredi.gd").new(self))
	elif "--caveau_cattura" in args:
		add_child(load("res://Game/Fase1/prove/foto_caveau.gd").new(self, args[args.find("--caveau_cattura") + 1]))
	elif "--evasione_cattura" in args:
		add_child(load("res://Game/Fase1/prove/prova_evasione.gd").new(self, args[args.find("--evasione_cattura") + 1]))
	elif "--evasione" in args:
		add_child(load("res://Game/Fase1/prove/prova_evasione.gd").new(self))
	elif "--test" in args:
		var prova: Node = load("res://Game/Fase1/prove/prova_fase1.gd").new(self)
		add_child(prova)
	elif not caricando:
		intro.avvia()


func _process(_dt: float) -> void:
	if giocatore == null:
		return
	torre.aggiorna_visibili(giocatore.global_position.y)
	if not scontro.attivo and giocatore.global_position.y < M.y(29) + 1.0:
		scontro.attiva()
	# Fuori dall'ascensore, nel corridoio del 22: il laboratorio si sveglia, checkpoint.
	if not laboratorio.attivo and discesa.stato == "al_22" and giocatore.global_position.y < M.y(22) + 1.0 \
			and giocatore.global_position.z < 1.0 and giocatore.is_on_floor():
		laboratorio.attiva()
		sottotitoli.di(TESTI.PENSIERI.arrivo_22)
		salva_checkpoint("arrivo_22")
		_aggiorna_obiettivo()


## La carne si appoggia ai muri veri (raggi): aspetta che la fisica abbia la geometria dei piani. Prima
## che si cuocia la navigazione (dopo l'assestamento degli arredi), così le uova sono ostacoli.
func _semina_infezione() -> void:
	for i in 2:
		await get_tree().physics_frame
	infezione = INFEZIONE_TORRE.semina(self)


## Le uova della torre (per le prove).
func uova() -> Array:
	var tutte: Array = []
	for inf in infezione:
		tutte.append_array(inf.uova)
	return tutte


## Gli arredi si posano (schermo ancora nero per l'intro), poi si cuoce la navigazione
## dei piani con le creature sulla geometria definitiva.
func _assesta_e_naviga() -> void:
	await assestamento.assesta()
	for chiave in oggetti:
		oggetti[chiave].segui_modello()
	# Bottiglie e mattoni messi dai piani: sul piano del tavolo e a terra accanto alle macerie.
	await lanciabili.posa_tutti()
	for n in [30, 29, 22]:
		var y := M.y(n)
		# Anche le barriere invisibili delle facciate (solo giocatore e creature): le creature restano dentro.
		NAVIGAZIONE.cuoci(torre.radici[n], AABB(Vector3(M.X0, y - .5, M.Z0), Vector3(M.X1 - M.X0, 2.6, M.Z1 - M.Z0)),
				Callable(), 1 | L_BARRIERA)


# --- Cambio d'epoca --------------------------------------------------------------------------

func cambio_negato() -> void:
	if evasione and evasione.in_corso():
		evasione.cambio_negato()
		return
	sottotitoli.interrompi()
	# Dopo il salto, nel Prima del palazzo di fronte: il salto ha bruciato la carica.
	var righe: Array = TESTI.DOPO_IL_SALTO if evasione and evasione.stato in ["salvo", "finita"] else TESTI.CAMBIO_NEGATO
	sottotitoli.di(righe[_negazioni % righe.size()], 2.6)
	_negazioni += 1


# --- Oggetti --------------------------------------------------------------------------------

func _oggetti() -> void:
	_raccoglibile("torcia", ph("vintage_flashlight", Vector3.ZERO, 70.0), torre.punto("torcia"), TESTI.TORCIA,
			func() -> void:
				giocatore.torcia_disponibile = true
				giocatore.torcia.visible = true
				hud.aggiungi_oggetto("torcia", "Flashlight"))
	var leva := MODELLI.piede_di_porco()
	# Lungo il tavolo tondo, dalla parte opposta alla lampada (piano_31.gd, "piede_di_porco").
	leva.rotation.y = deg_to_rad(63)
	_raccoglibile("piede_di_porco", leva, torre.punto("piede_di_porco"), TESTI.PIEDE_DI_PORCO,
			func() -> void: hud.aggiungi_oggetto("piede_di_porco", "Crowbar", "forza"))
	_raccoglibile("kit_casa", ph("medical_box", Vector3.ZERO, 20.0, COMUNE, false, .8), torre.punto("kit_casa"), TESTI.KIT,
			func() -> void: vita.aggiungi_kit(1))
	var pistola := ph("service_pistol", Vector3.ZERO, 0.0, COMUNE, false, 1.25,
			["service_pistol_pistol_a", "service_pistol_slide_a", "service_pistol_hammer_a", "service_pistol_trigger_a"])
	pistola.rotation = Vector3(PI * .5, deg_to_rad(30), 0)
	_raccoglibile("pistola", pistola, torre.punto("pistola"), TESTI.PISTOLA,
			_prendi_pistola)
	_raccoglibile("munizioni", ph("ammo_box", Vector3.ZERO, 80.0), torre.punto("munizioni"), TESTI.MUNIZIONI,
			func() -> void:
				if stato.pistola:
					giocatore.arma.aggiungi_riserva(10)
				else:
					stato["riserva_in_attesa"] = 10)
	_raccoglibile("kit_servizio", ph("medical_box", Vector3.ZERO, -30.0, COMUNE, false, .8), torre.punto("kit_servizio"),
			TESTI.KIT, func() -> void: vita.aggiungi_kit(1))
	_oggetti_discesa()
	_oggetti_laboratorio()
	_materiali_torre()
	_zona_pistola()
	# Documenti da leggere.
	var diario := ph("binder_notebook", torre.punto("diario"), 20.0, COMUNE, false, 1.0, ["binder_notebook_closed"])
	diario.reparent(torre.radici[31])
	usabile(torre.punto("diario") + Vector3(0, .15, 0), Vector3(.5, .4, .5), COMUNE,
			func() -> String: return "[E] Read my notes", func() -> void: mostra_nota(TESTI.DIARIO_TITOLO, TESTI.DIARIO, "nota"))
	var biglietto := ph("clipboard", torre.punto("biglietto_vicino"), 160.0)
	biglietto.reparent(torre.radici[31])
	usabile(torre.punto("biglietto_vicino") + Vector3(0, .12, 0), Vector3(.5, .4, .5), COMUNE,
			func() -> String: return "[E] Read the note", func() -> void: mostra_nota(TESTI.VICINO_TITOLO, TESTI.VICINO, "nota"))
	usabile(torre.punto("avviso") + Vector3(0, .12, 0), Vector3(.6, .4, .6), COMUNE,
			func() -> String: return "[E] Read the notice", func() -> void: mostra_nota(TESTI.AVVISO_TITOLO, TESTI.AVVISO, "registro"))
	var registro := ph("binder_notebook", torre.punto("registro_corriere"), -60.0, COMUNE, false, 1.0, ["binder_notebook"])
	registro.reparent(torre.radici[29])
	usabile(torre.punto("registro_corriere") + Vector3(0, .12, 0), Vector3(.5, .4, .5), COMUNE,
			func() -> String: return "[E] Read the log", func() -> void: mostra_nota(TESTI.REGISTRO_TITOLO, TESTI.REGISTRO, "registro"))
	# La porta di casa: tolte le assi si apre e cambia l'obiettivo.
	var casa: Node3D = torre.punto("porta_casa")
	casa.sbarrata_tolta.connect(func() -> void:
		stato["porta_casa"] = true
		_aggiorna_obiettivo())
	casa.aperta.connect(func() -> void: if not stato.get("uscito", false):
		stato["uscito"] = true
		sottotitoli.di(TESTI.PENSIERI.porta_casa_aperta)
		_aggiorna_obiettivo())


## Il 29 dopo la pistola: valigetta vuota, posto di guardia, chiave della sala quadri.
func _oggetti_discesa() -> void:
	# La valigetta del corriere: aperta, vuota, con la ricevuta della S-Corp.
	var valigetta := MODELLI.valigetta_shard(false)
	torre.radici[29].add_child(valigetta)
	valigetta.global_position = torre.punto("valigetta")
	valigetta.rotation.y = deg_to_rad(-90)
	usabile(torre.punto("valigetta") + Vector3(0, .15, 0), Vector3(.6, .4, .6), COMUNE,
			func() -> String: return TESTI.VALIGETTA[0] if not stato.get("valigetta_vuota", false) else "[E] Read the slip",
			func() -> void:
				if not stato.get("valigetta_vuota", false):
					stato["valigetta_vuota"] = true
					sottotitoli.interrompi()
					await sottotitoli.sequenza(TESTI.VALIGETTA_VUOTA)
					# Morti durante le battute: niente ricevuta aperta sopra la ripartenza (il giocatore
					# restava fermo per sempre chiudendola).
					if vita.e_morto or not attivo:
						return
					_aggiorna_obiettivo()
				mostra_nota(TESTI.RICEVUTA_TITOLO, TESTI.RICEVUTA, "registro"))
	_raccoglibile("chiave_quadri", MODELLI.chiave(), torre.punto("chiave_quadri"), TESTI.CHIAVE_QUADRI,
			func() -> void:
				hud.aggiungi_oggetto("chiave_quadri", "Plant room key")
				discesa.graffi())
	_raccoglibile("munizioni_29d", ph("ammo_box", Vector3.ZERO, 30.0), torre.punto("munizioni_29d"), TESTI.MUNIZIONI_6,
			func() -> void: _munizioni(6))
	_documento("registro_sicurezza", 29, "[E] Read the security log", TESTI.SICUREZZA_TITOLO, TESTI.SICUREZZA, "registro")


## Il 22: munizioni e kit, i documenti (memo, biglietto, lavagna), la teca con le shard.
func _oggetti_laboratorio() -> void:
	_raccoglibile("munizioni_22", ph("ammo_box", Vector3.ZERO, -20.0), torre.punto("munizioni_22"), TESTI.MUNIZIONI_8,
			func() -> void: _munizioni(8))
	_raccoglibile("munizioni_22f", ph("ammo_box", Vector3.ZERO, 70.0), torre.punto("munizioni_22f"), TESTI.MUNIZIONI_6,
			func() -> void: _munizioni(6))
	# Nel caveau, accanto al nido: una cassetta della sicurezza S-Corp.
	_raccoglibile("munizioni_caveau", ph("ammo_box", Vector3.ZERO, 15.0), torre.punto("munizioni_caveau"), TESTI.MUNIZIONI_5,
			func() -> void: _munizioni(5))
	_raccoglibile("kit_22", ph("medical_box", Vector3.ZERO, 10.0, COMUNE, false, .8), torre.punto("kit_22"), TESTI.KIT,
			func() -> void: vita.aggiungi_kit(1))
	_raccoglibile("kit_server", ph("medical_box", Vector3.ZERO, -40.0, COMUNE, false, .8), torre.punto("kit_server"), TESTI.KIT,
			func() -> void: vita.aggiungi_kit(1))
	_documento("memo_lockdown", 22, "[E] Read the memo", TESTI.MEMO_TITOLO, TESTI.MEMO, "registro")
	_documento("biglietto_vale", 22, "[E] Read the note", TESTI.VALE_TITOLO, TESTI.VALE, "nota")
	usabile(torre.punto("lavagna"), Vector3(1.4, 1.2, .6), COMUNE, func() -> String: return "[E] Read the whiteboard",
			func() -> void:
				stato["codice"] = true
				mostra_nota(TESTI.LAVAGNA_TITOLO, TESTI.LAVAGNA, "nota")
				_aggiorna_obiettivo())
	# La teca del laboratorio A-07: il caveau è vuoto, resta il nido.
	var teca := MODELLI.teca_shard()
	torre.radici[22].add_child(teca)
	teca.global_position = torre.punto("teca")
	torre.piani[22].punti["teca_nodo"] = teca
	var shard: Node3D = teca.get_node("Shard")
	teca.remove_child(shard)
	_raccoglibile("shard", shard, torre.punto("teca") + Vector3(0, 1.2, 0), TESTI.SHARD, func() -> void: fine_fase.avvia(),
			false)
	oggetti.shard.testo = TESTI.SHARD[0]


## La stanza di servizio del 29 (torre/piano_29.gd): la pistola a terra nel fascio della torcia della
## guardia; entrando dalla scala parte la scena (la si vede, ci si va, la si prende, lo sguardo va al
## lucchetto). La porta verso il corridoio è chiusa da catena e lucchetto: si apre sparandogli. Senza
## pistola, provando la porta: "I should grab that pistol on the floor first."
var _scena_pistola_in_corso := false
func _zona_pistola() -> void:
	var p29 = torre.piani[29]
	var lucchetto: Node3D = p29.punti["lucchetto"]
	lucchetto.rotto.connect(func() -> void:
		stato["lucchetto_29"] = true
		sottotitoli.interrompi()
		sottotitoli.di(TESTI.LUCCHETTO_ROTTO, 1.6))
	var porta: Node = p29.porte["servizio"]
	porta.prima_di_aprire = func() -> bool:
		if stato.get("lucchetto_29", false):
			return true
		sottotitoli.interrompi()
		sottotitoli.di(TESTI.LUCCHETTO if stato.get("pistola", false) else TESTI.PRIMA_LA_PISTOLA, 2.6)
		return false
	ripristinato.connect(func(_id: String) -> void: lucchetto.ripristina(stato.get("lucchetto_29", false)))
	var arrivo: Vector3 = torre.punto("arrivo_servizio")
	var z: Area3D = ZONA.crea(arrivo + Vector3(0, 1.0, -.6), Vector3(3.0, 2.0, 2.4))
	add_child(z)
	z.entrato.connect(_scena_pistola)


func _scena_pistola() -> void:
	# Nelle prove e nelle catture (argomenti da riga di comando) niente scena.
	if not OS.get_cmdline_user_args().is_empty():
		return
	if stato.get("pistola", false) or _scena_pistola_in_corso or not attivo or vita.e_morto:
		return
	var r: Node3D = oggetti.get("pistola")
	if r == null or r.preso:
		return
	_scena_pistola_in_corso = true
	var g := giocatore
	var p: Vector3 = r.modello.global_position
	# Solo lo sguardo che va alla pistola, a terra nel fascio della torcia: non si cammina né la si prende
	# (Fabio, 26/11: la prende il giocatore).
	attivo = false
	hud_vita.bande(true, .4)
	sottotitoli.interrompi()
	await g.guarda_verso(p + Vector3(0, .05, 0), .8)
	sottotitoli.di(TESTI.PISTOLA_VISTA, 2.2)
	await get_tree().create_timer(1.4).timeout
	hud_vita.bande(false, .4)
	attivo = true
	_scena_pistola_in_corso = false


## Il banco di fortuna (Game/Nucleo/banco.gd): alcol, stracci e nastro accanto alle scorte della torre.
## Con le bottiglie vuote dei piani si fanno molotov, oppure kit.
func _materiali_torre() -> void:
	for voce in [["mat_31_straccio", "straccio", "kit_casa", Vector3(.45, .1, .3)],
			["mat_29_alcol", "alcol", "munizioni", Vector3(0, .05, -.45)],
			["mat_29_nastro", "nastro", "munizioni_29d", Vector3(.4, .05, .3)],
			["mat_22_straccio", "straccio", "munizioni_22f", Vector3(.35, .05, .3)],
			["mat_22_alcol", "alcol", "kit_server", Vector3(-.4, .05, .2)],
			["mat_22_straccio_b", "straccio", "munizioni_22", Vector3(.5, .05, -.3)]]:
		var tipo: String = voce[1]
		var p: Variant = torre.punto(voce[2])
		if p == null:
			continue
		_raccoglibile(voce[0], modello_materiale(tipo), (p as Vector3) + voce[3], ["[E] Take the " + MATERIALI[tipo], ""],
				func() -> void: prendi_materiale(tipo))


func _munizioni(n: int) -> void:
	if stato.get("pistola", false):
		giocatore.arma.aggiungi_riserva(n)
	else:
		stato["riserva_in_attesa"] = stato.get("riserva_in_attesa", 0) + n


## Documento da leggere: un raccoglitore (o un foglio) nel punto `chiave` del piano `n`.
func _documento(chiave: String, n: int, azione: String, titolo: String, testo: String, tipo: String) -> void:
	var p: Vector3 = torre.punto(chiave)
	var foglio := ph("binder_notebook" if tipo == "registro" else "clipboard", p, randf() * 360.0, COMUNE, false, 1.0,
			["binder_notebook"] if tipo == "registro" else [])
	foglio.reparent(torre.radici[n])
	usabile(p + Vector3(0, .12, 0), Vector3(.5, .4, .5), COMUNE, func() -> String: return azione,
			func() -> void:
				stato[chiave] = true
				mostra_nota(titolo, testo, tipo)
				_aggiorna_obiettivo())


## Un oggetto da raccogliere legato a una chiave di `stato`. `posa` falso: resta dov'è (niente appoggio).
func _raccoglibile(chiave: String, modello: Node3D, p: Vector3, testi: Array, quando: Callable, posa := true) -> void:
	var r: Node3D = RACCOGLIBILE.crea(self, modello, p + Vector3(0, .02, 0), testi[0], func() -> void:
		stato[chiave] = true
		if testi[1] != "":
			sottotitoli.di(testi[1])
		quando.call()
		_aggiorna_obiettivo())
	var piano := M.piano_di(p.y)
	if torre.radici.has(piano):
		r.reparent(torre.radici[piano])
	# Gli oggetti da raccogliere si posano anche loro sul ripiano o sul pavimento.
	# Con la gravità: cadono sul ripiano o sul pavimento e si spostano (Game/Nucleo/fisica_oggetti.gd).
	if posa:
		FISICA_OGGETTI.rendi_fisico(self, modello, r.area, -1, .8)
	else:
		# Fermo dov'è (la shard nella teca) ma visibile come gli altri (Game/Nucleo/resa/evidenza.gd).
		preload("res://Game/Nucleo/resa/evidenza.gd").applica(modello)
	oggetti[chiave] = r


func _prendi_pistola() -> void:
	var riserva: int = stato.get("riserva_in_attesa", 0)
	stato.erase("riserva_in_attesa")
	giocatore.equipaggia_pistola(8, riserva)
	hud.mostra_aiuto(TESTI.AIUTO_PISTOLA)
	sottotitoli.interrompi()
	sottotitoli.sequenza(TESTI.PISTOLA_RACCOLTA)
	salva_checkpoint.call_deferred("pistola")


func _aggiorna_obiettivo() -> void:
	if intro and not intro.in_corso:
		sottotitoli.obiettivo(_obiettivo_ora())


## Le tappe della torre in ordine, per il menu degli obiettivi (UI/obiettivi.gd): quelle prima
## dell'obiettivo di ora sono fatte. Al 30 l'obiettivo cambia se si viene scoperti (stessa tappa).
const TAPPE := [TESTI.OBIETTIVO_LUCE, TESTI.OBIETTIVO_ATTREZZO, TESTI.OBIETTIVO_ESCI, TESTI.OBIETTIVO_SCENDI,
		[TESTI.OBIETTIVO_FURTIVO, TESTI.OBIETTIVO_SCAPPA], TESTI.OBIETTIVO_SERVIZIO, TESTI.OBIETTIVO_29B,
		TESTI.OBIETTIVO_CHIAVE, TESTI.OBIETTIVO_QUADRI, TESTI.OBIETTIVO_ASCENSORE, TESTI.OBIETTIVO_DISCESA,
		TESTI.OBIETTIVO_BOTOLA, TESTI.OBIETTIVO_PORTE_22, TESTI.OBIETTIVO_LAB, TESTI.OBIETTIVO_CODICE,
		TESTI.OBIETTIVO_CAVEAU, TESTI.OBIETTIVO_SHARD_22, "Get out of the tower"]


func tappe() -> Array:
	var ora := _obiettivo_ora()
	# Prese le shard si scappa: l'ultima tappa (il suggerimento è la riga della fuga).
	var i := TAPPE.size() - 1 if stato.get("shard", false) else 0
	if not stato.get("shard", false):
		for k in TAPPE.size():
			var t: Variant = TAPPE[k]
			if (t is Array and ora in t) or (t is String and t == ora):
				i = k
				break
	var lista := []
	for k in TAPPE.size():
		var t: Variant = TAPPE[k]
		var testo: String = (ora if ora in t else t[0]) if t is Array else t
		lista.append([testo, k < i])
	return lista


func nome_capitolo() -> String:
	return "The tower"


## DB in più per un rumore di creatura a `p`. Al 31 (casa, corridoio) quelle dei piani sotto non si sentono;
## scendendo la scala principale arrivano piano piano, dal 30 in giù si sentono come sempre. Le creature
## del 31 stesso (lo spavento del 31B) si sentono.
func _rumore_mostri(p: Vector3) -> float:
	var y31 := M.y(31)
	if p.y > y31 - .6 or giocatore == null:
		return 0.0
	var scesa := clampf((y31 - giocatore.global_position.y) / M.H, 0.0, 1.0)
	if scesa < .08:
		return -80.0
	return lerpf(-20.0, 0.0, smoothstep(.08, .75, scesa))


func _obiettivo_ora() -> String:
	var o := ""
	if stato.get("shard", false):
		o = ""
	elif discesa and discesa.stato == "al_22" and laboratorio.attivo:
		if laboratorio.caveau_aperto:
			o = TESTI.OBIETTIVO_SHARD_22
		elif stato.get("codice", false):
			o = TESTI.OBIETTIVO_CAVEAU
		elif stato.get("memo_lockdown", false) or stato.get("biglietto_vale", false):
			o = TESTI.OBIETTIVO_CODICE
		else:
			o = TESTI.OBIETTIVO_LAB
	elif discesa and discesa.stato == "al_22":
		o = TESTI.OBIETTIVO_LAB
	elif discesa and discesa.stato == "sul_tetto":
		o = TESTI.OBIETTIVO_PORTE_22
	elif discesa and discesa.stato == "bloccato":
		o = TESTI.OBIETTIVO_BOTOLA
	elif discesa and discesa.stato in ["al_29", "in_discesa"]:
		o = TESTI.OBIETTIVO_DISCESA
	elif discesa and discesa.stato == "corrente":
		o = TESTI.OBIETTIVO_ASCENSORE
	elif stato.get("valigetta_vuota", false):
		o = TESTI.OBIETTIVO_QUADRI if stato.get("chiave_quadri", false) else TESTI.OBIETTIVO_CHIAVE
	elif stato.get("pistola", false):
		o = TESTI.OBIETTIVO_29B
	elif fuga and fuga.stato == "superata":
		o = TESTI.OBIETTIVO_SERVIZIO
	elif fuga and fuga.stato == "furtivo":
		o = TESTI.OBIETTIVO_SCAPPA if fuga.scoperto else TESTI.OBIETTIVO_FURTIVO
	elif stato.get("uscito", false) or stato.get("porta_casa", false) and stato.get("uscito", false):
		o = TESTI.OBIETTIVO_SCENDI
	elif not stato.get("torcia", false):
		o = TESTI.OBIETTIVO_LUCE
	elif not stato.get("piede_di_porco", false):
		o = TESTI.OBIETTIVO_ATTREZZO
	else:
		o = TESTI.OBIETTIVO_ESCI
	return o


# --- Pensieri e checkpoint --------------------------------------------------------------------

## Righe pensate ad alta voce, una volta sola, entrando in una zona o guardando qualcosa.
func _pensieri() -> void:
	var zone := {
		"vista_nord": [torre.punto("vista_nord"), Vector3(5, 3, 3)],
		"fine_ovest": [Vector3(-14.8, 1.2, 0), Vector3(1.5, 2.5, 2.4)],
		"arrivo_30": [torre.punto("arrivo_scala_30") + Vector3(0, 1.2, 0), Vector3(1.6, 2.5, 2.4)],
		"servizio_29": [torre.punto("arrivo_servizio") + Vector3(0, 1.2, -1.5), Vector3(2.0, 2.5, 2.0)],
		"porta_29b": [torre.punto("dentro_b") + Vector3(0, 1.2, 0), Vector3(2.0, 2.5, 2.0)],
		"posto_guardia": [Vector3(6.9, M.y(29) + 1.2, -2.4), Vector3(2.0, 2.5, 1.6)],
		"sala_quadri": [Vector3(6.5, M.y(29) + 1.2, 2.4), Vector3(2.0, 2.5, 1.6)],
		"vetrata": [Vector3((-11.6 - 8.2) * .5, M.y(22) + 1.2, 0), Vector3(3.4, 2.5, 2.2)],
		"caveau": [torre.punto("tastierino") + Vector3(0, 0, 1.0), Vector3(2.4, 2.5, 2.0)],
		"server": [Vector3(6.5, M.y(22) + 1.2, 2.4), Vector3(2.0, 2.5, 1.6)],
	}
	for nome in zone:
		var z: Area3D = ZONA.crea(zone[nome][0], zone[nome][1])
		add_child(z)
		var testo: String = TESTI.PENSIERI[nome]
		z.entrato.connect(func() -> void: sottotitoli.di(testo))
	for coppia in [["ascensore_31", "ascensore"], ["ascensore_30", "ascensore"], ["ascensore_29", "ascensore"],
			["macerie_tetto", "macerie_tetto"], ["macerie_scala", "macerie_scala"]]:
		var p: Variant = torre.punto(coppia[0])
		if p == null:
			continue
		var testo: String = TESTI.PENSIERI[coppia[1]]
		usabile(p, Vector3(1.2, 1.4, 1.0), COMUNE, func() -> String: return "[E] Look", func() -> void: sottotitoli.di(testo))


func _checkpoint_a_zone() -> void:
	var punti := {
		"corridoio_31": [torre.punto("porta_casa").global_position + Vector3(.5, 1.2, .9), Vector3(1.6, 2.5, 1.2)],
		"arrivo_30": [torre.punto("arrivo_scala_30") + Vector3(0, 1.2, 0), Vector3(1.6, 2.5, 2.4)],
	}
	for nome in punti:
		var z: Area3D = ZONA.crea(punti[nome][0], punti[nome][1])
		add_child(z)
		var id: String = nome
		z.entrato.connect(func() -> void:
			if id == "arrivo_30" and fuga.stato != "attesa":
				return
			salva_checkpoint(id))


## Scale che le creature sanno fare inseguendo: [piano basso, piano alto, percorso dal basso all'alto]
## (imbocco al piano basso, rampe, pianerottolo, sbarco al piano alto). Il 29-22 è solo ascensore.
func _scale_creature() -> Array:
	var y29 := M.y(29)
	var y30 := M.y(30)
	var y31 := M.y(31)
	var mezzo := M.H * .5
	return [
		# Scala di servizio dietro la tagliafuoco del 30 (piano_30._servizio).
		[29, 30, PackedVector3Array([Vector3(3.1, y29, 8.4), Vector3(2.2, y29, 8.4), Vector3(-2.0, y29 + mezzo, 8.4),
				Vector3(-2.9, y29 + mezzo, 8.0), Vector3(-2.9, y29 + mezzo, 6.6), Vector3(-2.0, y29 + mezzo, 6.2),
				Vector3(2.2, y30, 6.2), Vector3(2.9, y30, 6.2), Vector3(3.2, y30, 4.9)])],
		# Scala principale a est (vano_scala.gd).
		[30, 31, PackedVector3Array([Vector3(14.6, y30, -2.4), Vector3(15.5, y30, -2.4), Vector3(19.0, y30 + mezzo, -2.4),
				Vector3(19.45, y30 + mezzo, -2.9), Vector3(19.45, y30 + mezzo, -4.2), Vector3(19.0, y30 + mezzo, -4.7),
				Vector3(15.5, y31, -4.7), Vector3(14.6, y31, -4.7)])],
	]


## Una creatura che insegue e il giocatore è a un altro piano: la scala dal suo piano verso il suo.
func scala_verso(m: Node3D, meta: Vector3) -> Dictionary:
	var da := M.piano_di(m.global_position.y)
	var a := M.piano_di(meta.y)
	if da == a:
		return {}
	for s in _scale_creature():
		if da == s[0] and a > da:
			return {"percorso": s[2], "piano": s[1]}
		if da == s[1] and a < da:
			var giu: PackedVector3Array = s[2].duplicate()
			giu.reverse()
			return {"percorso": giu, "piano": s[0]}
	return {}


## Arrivata a un altro piano: passa sotto la radice di quel piano (visibilità e navigazione).
func arrivata_al_piano(m: Node3D, piano: int) -> void:
	if torre and torre.radici.has(piano) and m.get_parent() != torre.radici[piano]:
		m.reparent(torre.radici[piano])


## Il risveglio non si scrive su disco: "Continue" serve dopo i primi passi.
func _da_salvare_su_disco(id: String) -> bool:
	return id != "inizio"


func _salva_stato() -> Variant:
	return {"fuga": fuga.salva() if fuga else null, "scontro": scontro.salva() if scontro else null,
			"discesa": discesa.salva() if discesa else null, "laboratorio": laboratorio.salva() if laboratorio else null,
			"evasione": evasione.salva() if evasione else null, "agguati": agguati.salva() if agguati else null,
			"cambio": cambio_sbloccato}


func _ripristina_stato(dati: Variant) -> void:
	var d: Dictionary = dati if dati is Dictionary else {}
	cambio_sbloccato = d.get("cambio", false)
	for chiave in oggetti:
		oggetti[chiave].ripristina(stato.get(chiave, false))
	for chiave in ["torcia", "piede_di_porco", "chiave_quadri"]:
		if stato.get(chiave, false):
			hud.aggiungi_oggetto(chiave, "Plant room key" if chiave == "chiave_quadri" else "",
					"forza" if chiave == "piede_di_porco" else "")
		else:
			hud.rimuovi_oggetto(chiave)
	fuga.ripristina(d.get("fuga"))
	scontro.ripristina(d.get("scontro"))
	discesa.ripristina(d.get("discesa"))
	laboratorio.ripristina(d.get("laboratorio"))
	agguati.ripristina(d.get("agguati"))
	hud.mostra_aiuto(TESTI.AIUTO_PISTOLA if stato.get("pistola", false) else AIUTO_BASE)
	# Le shard: prima del checkpoint si riprendono dalla teca; dopo (anche da Continue) sono nell'HUD.
	# Prima di interrompere le battute: quelle della presa, rimaste a metà, non devono far partire la fuga.
	if stato.get("shard", false):
		fine_fase.finita = true
		hud.aggiungi_oggetto("shard", "Shard case S-6")
	else:
		fine_fase.annulla()
		hud.rimuovi_oggetto("shard")
	sottotitoli.interrompi()
	_aggiorna_obiettivo()
	# Dopo l'obiettivo generico: la fuga rimette il suo (con la calibrazione dell'E-07).
	evasione.ripristina(d.get("evasione"))


## Resa degli interni comune a tutte le fasi (contrasto, qualità interna, esposizione):
## Game/Nucleo/resa/interni.gd.
func _contrasto() -> void:
	INTERNI.contrasto(ambienti)


func _qualita_interna() -> void:
	INTERNI.qualita_interna(ambienti)


func _occhio_adattivo() -> void:
	INTERNI.occhio_adattivo(giocatore.occhio)


## Cielo coperto e scuro del DOPO, più cupo di quello della strada: dentro la torre la luce
## arriva solo dalle finestre. Il sole è una luce diffusa alta, con ombre corte.
func _ambiente() -> void:
	for e in [PRIMA, DOPO]:
		var env := CIELO.ambiente(e)
		if e == DOPO:
			# Cielo coperto e luminoso: è la fonte principale della luce che entra dalle finestre.
			# Coperto e nebbioso: il cielo dalle finestre è chiaro ma non abbaglia (con .6 era un bianco pieno).
			(env.sky.sky_material as PanoramaSkyMaterial).energy_multiplier = .35
			# Quasi niente luce ambiente uniforme: la luce arriva da finestre e lampade (e rimbalza con SDFGI).
			env.ambient_light_energy = .14
			# Dentro la torre il cielo non si riflette: niente lucido grigio sui muri al buio.
			env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
			env.ambient_light_sky_contribution = .3
			env.ambient_light_color = Color("#a3b1ab")
			env.fog_density = .008
			env.fog_light_color = Color("#6f8079")
			env.fog_sky_affect = .7
			env.tonemap_exposure = 1.12
			env.adjustment_saturation = .82
			env.adjustment_contrast = 1.08
			env.glow_intensity = .35
		ambienti.append(env)
	sole = DirectionalLight3D.new()
	sole.name = "Sole"
	CIELO.imposta_sole(sole, DOPO)
	# Nebbia e nuvole: niente sole che si vede, solo un chiarore alto e diffuso con ombre molto morbide.
	# Debole: la nebbia se lo mangia quasi tutto (con 0,45 dentro le stanze le macchie di sole erano nette
	# e i fasci troppo forti).
	sole.light_energy = .22
	sole.light_color = Color("#bcc6c8")
	sole.shadow_blur = 4.0
	sole.light_angular_distance = 8.0
	# Luce bassa e fredda da sud-ovest: entra dalle finestre della camera e del 29B e, nella nebbia
	# volumetrica, disegna i fasci tra i montanti.
	sole.rotation_degrees = Vector3(-62, 160, 0)
	sole.light_volumetric_fog_energy = .75
	sole.shadow_enabled = true
	sole.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sole.directional_shadow_max_distance = 36.0
	sole.shadow_blur = 2.0
	add_child(sole)


# --- Prove ---

func _corpo_a(velocita: float) -> void:
	giocatore.corpo.velocita_finta = velocita


func _corpo_pistola() -> void:
	if not giocatore.arma.pistola_presente:
		giocatore.equipaggia_pistola(8, 8)
	giocatore.corpo.velocita_finta = 6.2


func _mostra_branco() -> void:
	# Le due creature che vagano in fondo al corridoio, come le vede chi arriva al 30.
	for i in 2:
		var m: CharacterBody3D = fuga.mostri[i]
		m.suona_clip(&"Crawl" if i == 0 else &"Idle_Quadruped", 0.0)


## Il giocatore accovacciato nel 30D e due creature che lo stanno notando (archi dell'HUD).
func _allerta_30() -> void:
	# Gli archi si disegnano solo a gioco attivo.
	attivo = true
	giocatore.accovacciato_fisso = true
	fuga.mostri[0].sospetto = .7
	fuga.mostri[1].sospetto = .3


## Copertina dello store: la prima creatura del branco in galoppo sulla parete sinistra (lato +Z, guardando
## verso −X) del corridoio del piano `piano`, a `x`, che corre verso chi guarda (verso +X). Ferma l'IA.
func _copertina_muro(piano: int, x: float) -> void:
	var m: CharacterBody3D = fuga.mostri[0]
	if m.get_parent() != torre.radici[piano]:
		m.reparent(torre.radici[piano])
	m.stato = m.GUIDATA
	m.set_physics_process(false)
	m.velocity = Vector3.ZERO
	var pavimento := M.y(piano)
	# Il muro a sinistra: un raggio dal centro del corridoio verso +Z.
	var da := Vector3(x, pavimento + 1.25, 0)
	var maschera: int = L_COMUNE | int(L_EPOCA[DOPO])
	var colpo := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(da, da + Vector3(0, 0, 3), maschera))
	var muro_z: float = (colpo.position as Vector3).z if colpo else 1.1
	m.global_position = Vector3(x, pavimento, muro_z - .9)
	var dir := Vector3.RIGHT
	m.rotation.y = atan2(dir.x, dir.z)
	var n := Vector3(0, 0, -1)
	var mondo := Transform3D(Basis(n.cross(dir).normalized(), n, dir), Vector3(x, pavimento + 1.25, muro_z))
	m.posa_subito(m.global_transform.affine_inverse() * mondo, m.PARETE)
	m.suona_clip(&"Gallop", 0.0, 1.0)


## Come `_copertina_muro`, con la pistola in mano e in mira (per gli screenshot di gioco).
func _copertina_pistola(piano: int, x: float) -> void:
	_copertina_muro(piano, x)
	giocatore.arma.equipaggia()
	giocatore.arma.mira_richiesta = true


func _sveglia_29b() -> void:
	scontro.attiva()
	var m: CharacterBody3D = scontro.mostri.b
	m.stato = m.GUIDATA
	m.rotation.y = deg_to_rad(20)
	m.suona_clip(&"Roar_Standing", 0.0)


func _apri_29() -> void:
	torre.porta(29, "D").imposta(PORTA.APERTA)
	torre.porta(29, "H").imposta(PORTA.APERTA)


func _menu_obiettivi() -> void:
	_quadri(false)
	discesa.stato = "spento"
	for k in ["torcia", "piede_di_porco", "uscito", "pistola", "valigetta_vuota", "chiave_quadri"]:
		stato[k] = true
	fuga.stato = "superata"
	sottotitoli.obiettivo(_obiettivo_ora())
	await get_tree().process_frame
	obiettivi.apri()


func _esci_armadietti() -> void:
	_apri_29()
	for a in torre.radici[29].find_children("Armadietto*", "Node3D", true, false):
		if a.dentro:
			a.esci()


func _nel_armadietto(giro: float, chino: float) -> void:
	_apri_29()
	var piu_vicino: Node3D = null
	for a in torre.radici[29].find_children("Armadietto*", "Node3D", true, false):
		if piu_vicino == null or a.global_position.distance_to(Vector3(4.4, M.y(29), -7.2)) \
				< piu_vicino.global_position.distance_to(Vector3(4.4, M.y(29), -7.2)):
			piu_vicino = a
	if piu_vicino.dentro:
		piu_vicino.esci()
	await get_tree().create_timer(.3).timeout
	piu_vicino._entra()
	await get_tree().create_timer(.6).timeout
	giocatore.rotation.y += giro
	giocatore.occhio.rotation.x += chino
	giocatore._limita_sguardo()


func _quadri(acceso: bool) -> void:
	_apri_29()
	discesa._calo_fatto = true
	discesa.stato = "corrente" if acceso else "spento"
	discesa._luci_quadri(acceso)


func _apri_22() -> void:
	for p in torre.piani[22].porte.values():
		p.imposta(PORTA.APERTA)


func _ascensore_al_29() -> void:
	discesa.ripristina({"stato": "corrente"})
	torre.ascensore.metti(M.y(29))
	torre.ascensore.porte_al_piano(29, true, true)
	torre.ascensore.luci("accese")


func _ascensore_al_22() -> void:
	discesa.ripristina({"stato": "al_22"})


func _uccidi_ovest() -> void:
	scontro.attiva()
	scontro.mostri.ovest.muori()


func _uccidi_corridoio_22() -> void:
	laboratorio.attiva()
	var m: CharacterBody3D = laboratorio.mostri.corridoio
	m.global_position = Vector3(-13.0, M.y(22), .2)
	m.process_mode = Node.PROCESS_MODE_INHERIT
	m.colpito(500.0, m.global_position + Vector3(0, 1.0, 0), Vector3.ZERO, Vector3(-1, 0, 0))


func _apri_caveau() -> void:
	laboratorio.apri_caveau(true)


func _accendi_torcia() -> void:
	giocatore.torcia.visible = true


## Solo per le misure: spegne gli effetti indicati (sole, sdfgi, ssil, ssr, ssao, volumetrica, glow,
## ombre, braccia, filtro).
func _spegni(cosa: Array) -> void:
	for env: Environment in ambienti:
		if "sdfgi" in cosa: env.sdfgi_enabled = false
		if "ssil" in cosa: env.ssil_enabled = false
		if "ssr" in cosa: env.ssr_enabled = false
		if "ssao" in cosa: env.ssao_enabled = false
		if "volumetrica" in cosa: env.volumetric_fog_enabled = false
		if "glow" in cosa: env.glow_enabled = false
	if "sole" in cosa:
		sole.shadow_enabled = false
	if "ombre" in cosa:
		for l in find_children("*", "Light3D", true, false):
			if l is OmniLight3D or l is SpotLight3D:
				(l as Light3D).shadow_enabled = false
				l.set_meta("ombra", false)
	if "braccia" in cosa:
		giocatore.arma.visible = false
		giocatore.arma.vista.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if "filtro" in cosa:
		for n in find_children("*", "CanvasLayer", true, false):
			if n.name.contains("Filtro"):
				n.hide()
	if "particelle" in cosa:
		for n in find_children("*", "GPUParticles3D", true, false) + find_children("*", "CPUParticles3D", true, false):
			(n as Node3D).hide()
	if "animazioni" in cosa:
		for n in find_children("*", "AnimationPlayer", true, false):
			(n as AnimationPlayer).pause()
			(n as AnimationPlayer).process_mode = Node.PROCESS_MODE_DISABLED
	if "scheletri" in cosa:
		for n in find_children("*", "Skeleton3D", true, false):
			(n.get_parent() as Node3D).hide()
	if "mostri" in cosa:
		for n in find_children("*", "CharacterBody3D", true, false):
			if n != giocatore:
				n.process_mode = Node.PROCESS_MODE_DISABLED
				(n as Node3D).hide()
	for voce: String in cosa:
		if voce.begins_with("proc_"):
			var nodo := get_node_or_null(voce.substr(5))
			if nodo:
				nodo.process_mode = Node.PROCESS_MODE_DISABLED
	if "elenco" in cosa:
		for n in get_children():
			if n.get_script() != null:
				print("PROCESSO ", n.name)
	if "processi" in cosa:
		for n in get_children():
			if n != giocatore and n.get_script() != null and n.name != "Torre":
				n.process_mode = Node.PROCESS_MODE_DISABLED


## Viste fisse salvate come JPG: `godot --path . res://Game/Fase1/Fase1.tscn -- --cattura <cartella>`.
## Con `-- --viste a,b` si limitano le viste.
func _cattura(cartella: String) -> void:
	DirAccess.make_dir_recursive_absolute(cartella)
	var viste := {
		"01_risveglio": [torre.punto("spawn") + Vector3(0, 1.65, 0), torre.punto("spawn_guarda")],
		"02_camera_finestra": [torre.punto("spawn") + Vector3(-.5, 1.6, .8), torre.punto("spawn") + Vector3(1.5, 1.2, -6)],
		"03_zona_giorno": [Vector3(3.0, 1.6, -2.2), Vector3(-3.6, .8, -3.4)],
		"04_corridoio_31_ovest": [Vector3(4.0, 1.6, 0), Vector3(-18, 1.4, 0)],
		"05_corridoio_31_est": [Vector3(-8.0, 1.6, 0), Vector3(13.5, 1.2, 0)],
		"06_vista_nord_31g": [Vector3(0.0, 1.6, 5.5), Vector3(10, -4, 60)],
		"07_fine_ovest": [Vector3(-14.5, 1.6, 0), Vector3(-40, -6, 4)],
		"08_scala": [Vector3(14.2, 1.6, -.3), Vector3(18, -1.5, -3.5)],
		"09_corridoio_30": [Vector3(12.0, -1.9, 0), Vector3(-16, -2.6, 0)],
		"10_tagliafuoco": [Vector3(0, -1.9, -.6), Vector3(0, -2.4, 6)],
		"11_servizio_29": [Vector3(3.2, -5.4, 8.6), Vector3(1.5, -6.8, 4.6)],
		"12_corridoio_29": [Vector3(0, -5.4, 0), Vector3(-16, -5.6, 0)],
		"13_corriere_29b": [Vector3(-10.8, -5.4, -2.4), Vector3(-7, -6.2, -8)],
		"14_esterno_alto": [Vector3(0, 6, -16), Vector3(0, -40, -150)],
		"15_branco": [Vector3(1.0, -1.9, 0), Vector3(-14, -2.8, 0), _mostra_branco],
		"19_sangue_30": [Vector3(-4.0, -1.8, .5), Vector3(-10.5, -3.4, -.4)],
		"20_soggiorno_30d": [Vector3(10.2, -1.9, -2.2), Vector3(-2.0, -2.6, -5.0)],
		"21_cucina_30c": [Vector3(3.2, -1.9, -3.2), Vector3(-6.0, -2.6, -6.0)],
		"22_camera_30b": [Vector3(-4.6, -1.9, -5.2), Vector3(-9.0, -3.0, -1.6)],
		"23_corridoio_ovest_30": [Vector3(-7.6, -1.9, -2.6), Vector3(-7.6, -2.4, 6.0)],
		"24_ufficio_30f": [Vector3(-7.6, -1.9, 2.4), Vector3(-1.0, -2.6, 2.6)],
		"25_breccia_servizio_30": [Vector3(-3.0, -1.9, 2.4), Vector3(.5, -2.4, 3.0)],
		"26_crollo_30": [Vector3(12.6, -1.9, .2), Vector3(4.0, -2.0, -.2)],
		"27_allerta_30": [Vector3(8.6, -1.9, -3.0), Vector3(-2.0, -2.6, -5.2), _allerta_30],
		"21_scala_dal_31": [Vector3(14.2, 1.6, -.6), Vector3(17.5, -.8, -4.4)],
		# La scala di servizio tra il 29 e il 30 (piano_30.gd): dal 30 giù per la rampa e dal pianerottolo.
		"21b_servizio_dal_30": [Vector3(1.5, -1.9, 6.0), Vector3(-2.5, -4.6, 8.0)],
		"21c_servizio_pianerottolo": [Vector3(-3.3, -3.6, 7.3), Vector3(1.5, -5.4, 8.6)],
		"22_scala_rampa": [Vector3(15.2, 1.4, -4.7), Vector3(19.5, -1.4, -4.2)],
		"23_scala_pianerottolo": [Vector3(19.4, -.1, -3.6), Vector3(15.5, -3.0, -2.4)],
		"24_scala_dal_30": [Vector3(14.2, -1.9, -.4), Vector3(18.0, -1.2, -3.6)],
		"25_porta_31c": [Vector3(2.0, 1.6, .9), Vector3(2.9, 1.2, -1.2)],
		"25b_scala_tetto_31": [Vector3(14.3, 1.6, -.9), Vector3(17.4, 1.5, -2.4)],
		"25c_scala_tetto_lato": [Vector3(14.6, 1.6, -4.4), Vector3(17.3, 1.7, -2.4)],
		"20_pioggia_31g": [Vector3(-1.0, 1.6, 4.0), Vector3(1.5, .3, 9.4)],
		"16_mutata_29b": [Vector3(-6.4, -5.4, -4.3), Vector3(-7.2, -6.4, -8.6), _sveglia_29b],
		"17_pistola": [Vector3(3.2, -5.6, 6.4), Vector3(2.5, -7.0, 5.5)],
		"18_risveglio_torcia": [torre.punto("spawn") + Vector3(0, 1.65, 0), Vector3(-1.5, .6, -3.0), _accendi_torcia],
		"26_posto_guardia": [Vector3(6.9, M.y(29) + 1.6, -2.0), Vector3(9.0, M.y(29) + .9, -8.0), _apri_29],
		"27_sala_quadri": [Vector3(6.5, M.y(29) + 1.6, 2.2), Vector3(8.0, M.y(29) + 1.0, 9.0), _apri_29],
		# La sala quadri senza corrente (luci calate) e col generatore acceso.
		"27b_quadri_buia": [Vector3(6.5, M.y(29) + 1.6, 2.2), Vector3(8.0, M.y(29) + .6, 9.0), _quadri.bind(false), .8],
		"27c_quadri_generatore": [Vector3(6.5, M.y(29) + 1.6, 2.2), Vector3(8.0, M.y(29) + .6, 9.0), _quadri.bind(true), .8],
		# Dentro l'armadietto del posto di guardia: dritto e con la testa girata al limite.
		"66_armadietto_dentro": [Vector3(6.0, M.y(29) + 1.6, -6.0), Vector3(8.0, M.y(29) + 1.4, -6.0), _nel_armadietto.bind(0.0, 0.0), 1.2],
		"66b_armadietto_destra": [Vector3(6.0, M.y(29) + 1.6, -6.0), Vector3(8.0, M.y(29) + 1.4, -6.0), _nel_armadietto.bind(-1.2, -.8), 1.2],
		"66c_armadietto_fuori": [Vector3(6.6, M.y(29) + 1.6, -5.4), Vector3(4.4, M.y(29) + 1.2, -7.2), _esci_armadietti],
		# La scala del 31 verso il tetto, crollata (vano_scala.gd), la scrivania del 31B, il tavolo del 31C.
		"98_scala_tetto_su": [Vector3(14.4, 1.6, -1.0), Vector3(18.6, 3.6, -4.4)],
		"98b_scala_tetto_rampa": [Vector3(15.2, 1.6, -2.0), Vector3(18.8, 2.2, -4.8)],
		"99_scrivania_31b": [Vector3(-6.2, 1.6, -3.6), Vector3(-4.6, .7, -2.0)],
		"99b_tavolo_31c": [Vector3(-2.2, 1.7, -2.6), Vector3(-1.4, .7, -3.4), _accendi_torcia],
		"99c_cucina_31c": [Vector3(-2.0, 1.6, -2.8), Vector3(-3.6, 1.0, -3.2)],
		# Fuori dalle finestre: i crolli scelti a sud, a nord e a ovest (esterno.gd).
		"95_fuori_sud": [Vector3(-1.0, 1.6, -8.4), Vector3(-26, -25, -78)],
		"96_fuori_nord": [Vector3(2.0, 1.6, 8.2), Vector3(34, -30, 84)],
		"97_fuori_ovest": [Vector3(-15.0, 1.6, 0.0), Vector3(-96, -20, 8)],
		"90_menu_obiettivi": [Vector3(6.5, M.y(29) + 1.6, 2.2), Vector3(8.0, M.y(29) + .6, 9.0), _menu_obiettivi, .6],
		"27d_generatore_vicino": [Vector3(8.0, M.y(29) + 1.5, 5.2), Vector3(8.0, M.y(29) + .4, 8.2), _quadri.bind(true), .8],
		"28_ascensore_29": [Vector3(11.0, M.y(29) + 1.6, -.6), Vector3(12.8, M.y(29) + 1.0, 2.5), _ascensore_al_29],
		"29_cabina": [Vector3(14.6, M.y(29) + 1.6, 3.6), Vector3(12.8, M.y(29) + 1.0, 1.0), _ascensore_al_29],
		"30_tetto_cabina": [Vector3(14.4, M.y(22) + 1.6, 3.4), Vector3(12.8, M.y(22) + 1.0, 1.2), _ascensore_al_22],
		"31_arrivo_22": [Vector3(12.8, M.y(22) + 1.6, .4), Vector3(-6.0, M.y(22) + 1.2, 0), _ascensore_al_22],
		"32_vetrata": [Vector3(-7.5, M.y(22) + 1.6, .6), Vector3(-10.5, M.y(22) + 1.0, -4.0)],
		"33_laboratorio": [Vector3(-3.2, M.y(22) + 1.6, -2.0), Vector3(-9.0, M.y(22) + .8, -7.0), _apri_22],
		"33b_laboratorio_c": [Vector3(-3.0, M.y(22) + 1.6, -2.6), Vector3(2.4, M.y(22) + .6, -6.0), _apri_22],
		"34_uffici": [Vector3(-3.0, M.y(22) + 1.6, 2.2), Vector3(2.8, M.y(22) + 1.2, 8.6), _apri_22],
		"35_server": [Vector3(6.4, M.y(22) + 1.6, 2.2), Vector3(8.0, M.y(22) + 1.0, 8.0), _apri_22],
		"36_accoglienza": [Vector3(6.3, M.y(22) + 1.6, .4), Vector3(8.0, M.y(22) + 1.2, -8.0)],
		"37_personale": [Vector3(-10.9, M.y(22) + 1.6, 2.0), Vector3(-8.0, M.y(22) + .8, 6.0), _apri_22],
		"38_caveau_porta": [Vector3(-12.0, M.y(22) + 1.6, .6), Vector3(-15.5, M.y(22) + 1.4, -1.2)],
		"39_caveau": [Vector3(-15.4, M.y(22) + 1.6, -2.0), Vector3(-16.0, M.y(22) + 1.2, -6.0), _apri_caveau],
		"40_creatura_morta": [Vector3(-9.5, M.y(29) + 1.6, .2), Vector3(-12.8, M.y(29) + .2, -.2), _uccidi_ovest, 3.0],
		"41_creatura_morta_22": [Vector3(-9.5, M.y(22) + 1.6, .6), Vector3(-13.0, M.y(22) + .2, .2), _uccidi_corridoio_22, 3.0],
		# Scala di servizio dal 30 al 29 (dietro la tagliafuoco).
		"50_servizio_30_porta": [Vector3(0, -1.9, 4.7), Vector3(-2.5, -5.0, 7.3)],
		"51_servizio_30_rampa": [Vector3(3.2, -1.9, 6.2), Vector3(-3.0, -4.5, 6.4)],
		"52_servizio_pianerottolo": [Vector3(-2.9, -3.65, 7.3), Vector3(2.2, -3.0, 6.2)],
		"53_servizio_29_arrivo": [Vector3(3.0, -5.4, 8.3), Vector3(-3.0, -6.5, 7.0)],
		"54_servizio_29_casse": [Vector3(2.5, -5.4, 7.5), Vector3(-3.0, -7.0, 4.6)],
		"55_servizio_29_porta": [Vector3(0, -5.4, 6.8), Vector3(0, -6.0, 4.0)],
		"56_scala_30_crollo": [Vector3(14.6, -1.9, -1.0), Vector3(17.5, -3.4, -4.7)],
		"57_scala_31_tetto": [Vector3(14.6, 1.6, -1.2), Vector3(17.0, .6, -2.4)],
		# Cadaveri.
		"60_cadavere_haskell": [Vector3(3.2, M.y(29) + 1.6, 5.0), Vector3(1.4, M.y(29), 6.5)],
		"61_cadavere_30": [Vector3(-8.0, M.y(30) + 1.6, .7), Vector3(-9.55, M.y(30) + .3, -.8)],
		"62_cadavere_vale": [Vector3(-8.0, M.y(22) + 1.6, 5.4), Vector3(-9.8, M.y(22), 3.6), _apri_22],
		"63_cadavere_tecnico": [Vector3(.4, M.y(22) + 1.6, -5.4), Vector3(-1.4, M.y(22), -7.1), _apri_22],
		"64_cadavere_caveau": [Vector3(-15.2, M.y(22) + 1.6, -2.3), Vector3(-13.4, M.y(22), -3.8), _apri_caveau],
		"65_cadavere_haskell_b": [Vector3(.2, M.y(29) + 1.4, 7.6), Vector3(1.5, M.y(29), 6.4)],
		# Copertina dello store: una creatura corre sulla parete sinistra del corridoio verso chi guarda.
		"70_copertina_31": [Vector3(4.0, 1.6, -.2), Vector3(-14, 1.8, .6), _copertina_muro.bind(31, 1.3)],
		"71_copertina_31_b": [Vector3(4.0, 1.6, -.2), Vector3(-14, 1.8, .6), _copertina_muro.bind(31, 1.3), .14],
		"72_copertina_31_c": [Vector3(4.0, 1.6, -.2), Vector3(-14, 1.8, .6), _copertina_muro.bind(31, .5), .27],
		"73_copertina_31_d": [Vector3(4.0, 1.6, -.2), Vector3(-14, 1.8, .6), _copertina_muro.bind(31, .5), .4],
		"74_copertina_31_e": [Vector3(4.0, 1.5, -.3), Vector3(-14, 2.2, .8), _copertina_muro.bind(31, 1.8), .2],
		"77_copertina_31_f": [Vector3(4.0, 1.55, -.3), Vector3(-14, 1.9, 1.2), _copertina_muro.bind(31, 2.0), .14],
		"78_copertina_31_g": [Vector3(4.0, 1.55, -.3), Vector3(-14, 1.9, 1.2), _copertina_muro.bind(31, 2.0), .27],
		"79_copertina_31_h": [Vector3(4.0, 1.55, -.3), Vector3(-14, 1.9, 1.2), _copertina_muro.bind(31, 2.4), .2],
		"80_copertina_31_pistola": [Vector3(4.0, 1.55, -.3), Vector3(-14, 1.9, 1.2), _copertina_pistola.bind(31, 2.0), .9],
		"81_copertina_31_pistola_b": [Vector3(4.0, 1.55, -.3), Vector3(-14, 1.9, 1.2), _copertina_pistola.bind(31, 2.4), 1.05],
		"75_copertina_29": [Vector3(0, -5.4, -.2), Vector3(-16, -5.2, .6), _copertina_muro.bind(29, -2.8)],
		"76_copertina_29_b": [Vector3(0, -5.4, -.2), Vector3(-16, -5.2, .6), _copertina_muro.bind(29, -2.8), .2],
		# Il corpo del giocatore: fermo e in cammino guardando in basso, di corsa guardando avanti.
		"42_corpo_fermo_giu": [Vector3(6.0, 1.65, 0), Vector3(5.2, -1.4, 0), _corpo_a.bind(0.0)],
		"43_corpo_cammina_giu": [Vector3(6.0, 1.65, 0), Vector3(4.6, -.6, 0), _corpo_a.bind(4.2)],
		"44_corpo_corsa_a": [Vector3(6.0, 1.65, 0), Vector3(-6.0, 1.2, 0), _corpo_a.bind(6.2)],
		"45_corpo_corsa_b": [Vector3(6.0, 1.65, 0), Vector3(-6.0, 1.2, 0), _corpo_a.bind(6.2), .12],
		"46_corpo_corsa_c": [Vector3(6.0, 1.65, 0), Vector3(-6.0, 1.2, 0), _corpo_a.bind(6.2), .25],
		"47_corpo_cammina_giu_b": [Vector3(6.0, 1.65, 0), Vector3(5.0, -1.2, 0), _corpo_a.bind(4.2), .2],
		"48_corpo_corsa_pistola": [Vector3(6.0, 1.65, 0), Vector3(-6.0, 1.2, 0), _corpo_pistola, .16],
		"49_corpo_corsa_pistola_b": [Vector3(6.0, 1.65, 0), Vector3(-6.0, 1.2, 0), _corpo_pistola, .3],
	}
	var args := OS.get_cmdline_user_args()
	var filtro: Array = []
	if "--viste" in args:
		filtro = args[args.find("--viste") + 1].split(",")
	attivo = false
	hud.hide()
	giocatore.torcia.visible = "--torcia" in args
	# Misure: `-- --spegni a,b` toglie effetti per vedere quanto costano.
	if "--spegni" in args:
		_spegni(args[args.find("--spegni") + 1].split(","))
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	for i in 6:
		await get_tree().process_frame
	for nome in viste:
		if not filtro.is_empty() and not nome in filtro:
			continue
		var v: Array = viste[nome]
		if v.size() > 2:
			(v[2] as Callable).call()
		giocatore.global_position = v[0] - Vector3(0, 1.65, 0)
		torre.aggiorna_visibili(giocatore.global_position.y)
		var verso: Vector3 = v[1] - v[0]
		giocatore.rotation.y = atan2(-verso.x, -verso.z)
		giocatore.occhio.rotation.x = atan2(verso.y, Vector2(verso.x, verso.z).length())
		for k in 24:
			await get_tree().process_frame
		if v.size() > 3:
			await get_tree().create_timer(v[3]).timeout
		if "--prestazioni" in args:
			# Frame senza VSync: mediana e 95° percentile, chiamate di disegno e triangoli.
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
			var tempi: Array[float] = []
			var cpu := 0.0
			var gpu := 0.0
			var vp := get_viewport().get_viewport_rid()
			var prima := Time.get_ticks_usec()
			for k in 96:
				await get_tree().process_frame
				var ora := Time.get_ticks_usec()
				tempi.append((ora - prima) / 1000.0)
				prima = ora
				cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
				gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
			tempi.sort()
			print("PRESTAZIONI %s mediana %.2f ms  p95 %.2f ms  cpu %.2f  gpu %.2f  disegni %d  triangoli %d" % [nome,
					tempi[48], tempi[91], cpu / 96.0, gpu / 96.0,
					RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
					RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		var img := get_viewport().get_texture().get_image()
		img.save_jpg(cartella.path_join(nome + ".jpg"), .85)
		print("CATTURA ", nome)
	if "--prestazioni" in args:
		await _misura_cambi_piano()
		await _misura_scale()
	get_tree().quit()


## Lo scatto vero: si scendono le scale camminando (4 m/s) dal 31 al 29, e si guarda il fotogramma più
## lungo intorno a ogni cambio di piano.
func _misura_scale() -> void:
	var tratti := _scale_creature()
	var percorso := PackedVector3Array()
	var giu_principale: PackedVector3Array = tratti[1][2].duplicate()
	giu_principale.reverse()
	var giu_servizio: PackedVector3Array = tratti[0][2].duplicate()
	giu_servizio.reverse()
	percorso.append_array(giu_principale)
	percorso.append(Vector3(10.0, M.y(30), 2.0))
	percorso.append(Vector3(4.0, M.y(30), 4.9))
	percorso.append_array(giu_servizio)
	giocatore.global_position = percorso[0]
	for k in 30:
		await get_tree().process_frame
	var piano: int = torre._visibile
	var tempi: Array[float] = []
	var cambi: Array[int] = []
	var prima := Time.get_ticks_usec()
	for i in range(1, percorso.size()):
		var a := percorso[i - 1]
		var b := percorso[i]
		var passi := maxi(1, int(a.distance_to(b) / (4.0 / 60.0)))
		var verso := b - a
		giocatore.rotation.y = atan2(-verso.x, -verso.z)
		for k in passi:
			giocatore.global_position = a.lerp(b, float(k + 1) / passi)
			await get_tree().process_frame
			var ora := Time.get_ticks_usec()
			tempi.append((ora - prima) / 1000.0)
			prima = ora
			var p: int = torre._visibile
			if p != piano:
				cambi.append(tempi.size() - 1)
				piano = p
	var ordinati := tempi.duplicate()
	ordinati.sort()
	print("SCALE fotogrammi %d  mediana %.1f ms  p95 %.1f ms  massimo %.1f ms" % [tempi.size(),
			ordinati[ordinati.size() / 2], ordinati[int(ordinati.size() * .95)], ordinati[-1]])
	for c in cambi:
		var finestra := tempi.slice(maxi(0, c - 2), mini(tempi.size(), c + 12))
		print("  cambio di piano al fotogramma %d: massimo %.1f ms  %s" % [c, finestra.max(),
				finestra.map(func(x: float) -> String: return "%.0f" % x)])


## Lo scatto quando si cambia piano: il fotogramma più lungo nei 30 dopo il passaggio, contro la mediana.
func _misura_cambi_piano() -> void:
	var tappe := ["spawn", "arrivo_scala_30", "pistola", "teca", "pistola", "arrivo_scala_30", "spawn"]
	var da := ""
	for nome in tappe:
		var p: Variant = torre.punto(nome)
		if p == null:
			continue
		giocatore.global_position = p
		var t0 := Time.get_ticks_usec()
		torre.aggiorna_visibili(giocatore.global_position.y + 1.65)
		var costo := (Time.get_ticks_usec() - t0) / 1000.0
		var tempi: Array[float] = []
		var prima := Time.get_ticks_usec()
		for k in 30:
			await get_tree().process_frame
			var ora := Time.get_ticks_usec()
			tempi.append((ora - prima) / 1000.0)
			prima = ora
		var massimo: float = tempi.max()
		if "--dettaglio" in OS.get_cmdline_user_args():
			print("  primi fotogrammi: ", tempi.slice(0, 8).map(func(x: float) -> String: return "%.0f" % x))
		tempi.sort()
		if not da.is_empty():
			print("CAMBIO_PIANO %s -> %s  massimo %.1f ms  mediana %.1f ms  (aggiorna_visibili %.1f ms)" % [da, nome,
					massimo, tempi[15], costo])
		da = nome

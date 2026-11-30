extends Node
## Prova automatica della Fase 1:
##   godot --headless --path . res://Game/Fase1/Fase1.tscn -- --test
## 1. Percorso: una capsula grande come il giocatore va dal risveglio al 29 lungo punti fissi;
##    ogni tratto deve essere libero e avere pavimento sotto (scale comprese). I tratti del 22 si
##    provano dopo la discesa, quando l'ascensore è dove lo lascia il gioco.
## 2. Logica, in ordine di gioco: shift negato, porta sbarrata, oggetti, fuga (scena, morte,
##    checkpoint, porta tagliafuoco), pistola che colpisce davvero, creature del 29, valigetta vuota,
##    posto di guardia, sala quadri, ascensore (scossa, blocco, botola, porte del 22), laboratorio
##    (agguato, tastierino, caveau vuoto), shard e inizio della fuga finale.
## Stampa una riga per controllo e alla fine "TEST FASE1 OK" o "TEST FASE1 FALLITO".

const M := preload("res://Game/Fase1/torre/misure.gd")
const PORTA := preload("res://Game/Nucleo/porta.gd")
const TESTI := preload("res://Game/Fase1/testi.gd")

var liv: Node3D
var g: CharacterBody3D
var esiti: Array[bool] = []


func _init(livello: Node3D) -> void:
	liv = livello


func _ready() -> void:
	g = liv.giocatore
	_esegui.call_deferred()


func _esegui() -> void:
	await _frame(10)
	# Gli arredi devono essersi posati (assestamento).
	while not liv.assestamento.finito:
		await _frame(1)
	await _frame(10)
	await _prova_percorso()
	if "--solo_percorso" in OS.get_cmdline_user_args():
		get_tree().quit(0)
		return
	await _prova_logica()
	var ok := not false in esiti
	print("TEST FASE1 ", "OK" if ok else "FALLITO", " (%d controlli)" % esiti.size())
	get_tree().quit(0 if ok else 1)


func _verifica(titolo: String, esito: bool) -> bool:
	print("  ", "ok  " if esito else "NO  ", titolo)
	esiti.append(esito)
	return esito


func _frame(n := 1) -> void:
	for i in n:
		await get_tree().physics_frame


func _tempo(s: float) -> void:
	await get_tree().create_timer(s).timeout


# --- Percorso ----------------------------------------------------------------------------

func _prova_percorso() -> void:
	var t: Node3D = liv.torre
	# Porte del percorso aperte, come le trova il giocatore quando passa.
	t.punto("porta_casa").imposta(PORTA.APERTA)
	t.porta(29, "servizio").imposta(PORTA.APERTA)
	t.porta(29, "D").imposta(PORTA.APERTA)
	t.porta(29, "H").imposta(PORTA.APERTA)
	# Le ante sono corpi fisici: la nuova posizione vale dal prossimo passo di fisica.
	await _frame(3)
	var spawn: Vector3 = t.punto("spawn")
	var y30 := M.y(30)
	var y29 := M.y(29)
	var tratti := {
		"camera → zona giorno": [spawn, Vector3(1.1, 0, -6.6), Vector3(1.1, 0, -4.6), Vector3(2.9, 0, -2.8)],
		"zona giorno → corridoio": [Vector3(2.9, 0, -2.8), Vector3(2.86, 0, -1.6), Vector3(2.86, 0, 0)],
		"corridoio 31 → scala": [Vector3(2.86, 0, 0), Vector3(12.8, 0, 0), Vector3(14.4, 0, 0), Vector3(14.6, 0, -4.7)],
		"scala 31 → 30": [Vector3(14.6, 0, -4.7), Vector3(15.5, 0, -4.7), Vector3(19.0, -1.75, -4.7),
				Vector3(19.45, -1.75, -3.5), Vector3(19.0, -1.75, -2.4), Vector3(15.5, y30, -2.4), Vector3(14.6, y30, -2.4)],
		"pianerottolo 30 → corridoio": [Vector3(14.6, y30, -2.4), Vector3(14.6, y30, 0), Vector3(12.0, y30, 0)],
		"corridoio 30 → soggiorno 30D": [Vector3(12.0, y30, 0), Vector3(10.2, y30, 0), Vector3(10.2, y30, -2.6)],
		"30D → cucina 30C": [Vector3(10.2, y30, -2.6), Vector3(8.0, y30, -2.4), Vector3(5.0, y30, -2.6),
				Vector3(4.0, y30, -3.0), Vector3(2.0, y30, -4.0), Vector3(-2.6, y30, -3.9)],
		"30C → camera 30B": [Vector3(-2.6, y30, -3.9), Vector3(-5.0, y30, -4.6), Vector3(-7.6, y30, -3.0)],
		"30B → corridoio ovest → ufficio 30F": [Vector3(-7.6, y30, -3.0), Vector3(-7.6, y30, 0), Vector3(-7.7, y30, 1.6),
				Vector3(-6.0, y30, 2.4)],
		"30F → stanzetta → tagliafuoco": [Vector3(-6.0, y30, 2.4), Vector3(-4.6, y30, 2.6), Vector3(-1.4, y30, 2.6),
				Vector3(0, y30, 2.6), Vector3(0, y30, 3.4), Vector3(0, y30, 4.8)],
		"servizio 30 → scala": [Vector3(0, y30, 4.8), Vector3(3.0, y30, 4.8), Vector3(3.0, y30, 6.2), Vector3(2.2, y30, 6.2)],
		"scala servizio → 29": [Vector3(2.2, y30, 6.2), Vector3(-2.2, -5.25, 6.2), Vector3(-2.9, -5.25, 7.3),
				Vector3(-2.0, -5.25, 8.4), Vector3(2.2, y29, 8.4), Vector3(3.0, y29, 8.4)],
		"servizio 29 → corridoio": [Vector3(3.0, y29, 8.4), Vector3(3.0, y29, 4.8), Vector3(0, y29, 4.8),
				Vector3(0, y29, 3.4), Vector3(0, y29, 0)],
		"corridoio 29 → 29B": [Vector3(0, y29, 0), Vector3(-10.9, y29, 0), Vector3(-10.9, y29, -2.6)],
		"29B → camera": [Vector3(-10.9, y29, -2.6), Vector3(-6.9, y29, -3.4), Vector3(-6.9, y29, -6.4),
				Vector3(-7.6, y29, -6.0)],
		"corridoio 29 → posto di guardia 29D": [Vector3(0, y29, 0), Vector3(6.86, y29, 0), Vector3(6.86, y29, -1.8),
				Vector3(6.4, y29, -3.4)],
		"corridoio 29 → sala quadri 29H": [Vector3(6.46, y29, 0), Vector3(6.46, y29, 1.8), Vector3(7.4, y29, 3.6),
				Vector3(8.4, y29, 6.7)],
	}
	for nome in tratti:
		var punti: Array = tratti[nome]
		var esito := ""
		for i in punti.size() - 1:
			esito = _tratto(punti[i], punti[i + 1])
			if esito != "":
				break
		_verifica("percorso: %s%s" % [nome, "" if esito == "" else " — " + esito], esito == "")
	_verifica("percorso: la valigetta è raggiungibile dalla camera del 29B",
			Vector2(t.punto("valigetta").x, t.punto("valigetta").z).distance_to(Vector2(-7.6, -6.0)) < 1.6)
	t.punto("porta_casa").imposta(PORTA.SBARRATA)
	t.porta(29, "servizio").imposta(PORTA.CHIUSA)
	t.porta(29, "D").imposta(PORTA.A_CHIAVE)
	t.porta(29, "H").imposta(PORTA.A_CHIAVE)


## Tratti del 22, con l'ascensore piantato sotto il piano e le porte forzate.
func _percorso_22() -> void:
	var t: Node3D = liv.torre
	var y22 := M.y(22)
	var tetto: float = t.ascensore.quota() + .1 + 2.5
	for p in t.piani[22].porte.values():
		p.imposta(PORTA.APERTA)
	var lastra: Node3D = t.punto("porta_caveau")
	var chiusa_x := lastra.global_position.x
	lastra.global_position.x = t.punto("caveau_aperto_x")
	await _frame(3)
	var tratti := {
		"tetto della cabina → corridoio 22": [Vector3(14.0, tetto, 3.0), Vector3(12.8, tetto, 2.6), Vector3(12.8, y22, 1.0),
				Vector3(12.8, y22, 0)],
		"corridoio 22 → caveau A-07": [Vector3(12.8, y22, 0), Vector3(-15.5, y22, 0), Vector3(-15.5, y22, -2.6),
				Vector3(-15.6, y22, -4.4)],
		"corridoio 22 → uffici 22G": [Vector3(-2.94, y22, 0), Vector3(-2.94, y22, 1.8), Vector3(-2.9, y22, 2.6)],
		"corridoio 22 → laboratorio 22C": [Vector3(-2.94, y22, 0), Vector3(-2.94, y22, -1.8), Vector3(-5.0, y22, -3.4)],
		"corridoio 22 → server 22H": [Vector3(6.46, y22, 0), Vector3(6.46, y22, 1.8), Vector3(6.46, y22, 3.0)],
		"corridoio 22 → accoglienza 22D": [Vector3(6.3, y22, 0), Vector3(6.3, y22, -2.0), Vector3(7.0, y22, -4.0)],
		"corridoio 22 → sala personale 22F": [Vector3(-10.94, y22, 0), Vector3(-10.94, y22, 1.8), Vector3(-9.0, y22, 3.0)],
	}
	for nome in tratti:
		var punti: Array = tratti[nome]
		var esito := ""
		for i in punti.size() - 1:
			esito = _tratto(punti[i], punti[i + 1])
			if esito != "":
				break
		_verifica("percorso: %s%s" % [nome, "" if esito == "" else " — " + esito], esito == "")
	for l in ["C", "F", "G", "H"]:
		t.piani[22].porte[l].imposta(PORTA.CHIUSA)
	lastra.global_position.x = chiusa_x


## Vuoto se la capsula passa da `da` ad `a` con il pavimento sempre sotto; altrimenti il motivo.
func _tratto(da: Vector3, a: Vector3) -> String:
	var spazio := g.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = .26
	capsula.height = 1.3
	q.shape = capsula
	q.collision_mask = 1 | 1024
	q.exclude = [g.get_rid()]
	q.transform = Transform3D(Basis(), da + Vector3(0, 1.0, 0))
	q.motion = a - da
	var risultato := spazio.cast_motion(q)
	if risultato[0] < .999:
		var dove := da.lerp(a, risultato[0])
		q.motion = Vector3.ZERO
		q.transform = Transform3D(Basis(), dove + (a - da).normalized() * .03 + Vector3(0, 1.0, 0))
		var info := spazio.get_rest_info(q)
		var chi := ""
		if not info.is_empty():
			var corpo := instance_from_id(info.collider_id) as Node
			var padre: Node = corpo.get_parent() if corpo else null
			chi = " (%s di %s, forma %d, punto %s)" % [corpo.name if corpo else "?", padre.name if padre else "?", info.shape,
					str((info.point as Vector3).snapped(Vector3.ONE * .01))]
		return "ostacolo a %s%s" % [str(dove.snapped(Vector3.ONE * .1)), chi]
	var raggio := PhysicsRayQueryParameters3D.new()
	raggio.collision_mask = 1
	var passi := maxi(1, int(da.distance_to(a) / .4))
	for i in passi + 1:
		var p := da.lerp(a, float(i) / passi)
		raggio.from = p + Vector3(0, .6, 0)
		raggio.to = p - Vector3(0, .5, 0)
		if spazio.intersect_ray(raggio).is_empty():
			return "niente pavimento a %s" % str(p.snapped(Vector3.ONE * .1))
	return ""


# --- Logica --------------------------------------------------------------------------------

func _prova_logica() -> void:
	var t: Node3D = liv.torre
	liv.attivo = true
	# Inizio: senza pistola, senza torcia, niente cambio d'epoca.
	_verifica("inizio: nessuna pistola", not g.arma.pistola_presente)
	_verifica("inizio: torcia non disponibile", not g.torcia_disponibile)
	g.prova_cambio()
	await _tempo(1.0)
	_verifica("inizio: il cambio d'epoca è negato senza shard", liv.epoca == liv.DOPO and not g.in_cambio)
	# Porta di casa sbarrata: senza piede di porco resta chiusa.
	var casa: Node3D = t.punto("porta_casa")
	casa._usa()
	_verifica("casa: porta sbarrata senza attrezzo", casa.stato == PORTA.SBARRATA)
	liv.oggetti.torcia._prendi()
	liv.oggetti.kit_casa._prendi()
	liv.oggetti.piede_di_porco._prendi()
	_verifica("oggetti: torcia accesa e disponibile", g.torcia_disponibile and g.torcia.visible)
	_verifica("oggetti: un kit medico", liv.vita.kit == 1)
	casa._usa()
	await _tempo(1.4)
	_verifica("casa: le assi vengono via", casa.stato == PORTA.CHIUSA)
	casa._usa()
	await _tempo(1.0)
	_verifica("casa: la porta si apre", casa.stato == PORTA.APERTA)
	# Il 30 sventrato: la scena all'ingresso del 30D, poi la parte furtiva.
	g.rinasci(t.punto("arrivo_scala_30"))
	await _frame(4)
	liv.salva_checkpoint("arrivo_30")
	var cp_arrivo: Dictionary = liv._checkpoint.duplicate(true)
	var fuga: Node = liv.fuga
	var innesco: Vector3 = t.punto("innesco_furtivo") - Vector3(0, 1.2, 0)
	g.rinasci(innesco)
	await _frame(6)
	_verifica("furtivo: la scena parte nel soggiorno del 30D", fuga.stato == "scena")
	await _tempo(6.5)
	_verifica("furtivo: dopo la scena si gioca, nessuna caccia (%s, scoperto %s)" % [fuga.stato, fuga.scoperto],
			fuga.stato == "furtivo" and liv.attivo and not fuga.scoperto)
	_verifica("furtivo: nella scena la torcia si spegne", not g.torcia.visible)
	_verifica("furtivo: obiettivo senza farsi vedere", liv.sottotitoli._testo_obiettivo.text == TESTI.OBIETTIVO_FURTIVO)
	var musica: Node = liv.get_node("CameraViva/MusicaPaura")
	# Accovacciati e fermi nell'angolo buio del soggiorno: non ci vedono.
	g.rinasci(t.piani[30].pt("D", 7.6, 1.0))
	g.accovacciato_fisso = true
	g.torcia.visible = false
	await _tempo(5.0)
	_verifica("furtivo: accovacciati al buio nessuno si accorge", not fuga.scoperto and not fuga._caccia())
	_verifica("musica: creature sveglie vicine, solo tensione (%.2f / %.2f)" % [musica.tensione, musica.inseguimento],
			musica.tensione > .1 and musica.inseguimento < .1)
	# In piedi, con la torcia, davanti al capo: ci scopre.
	g.accovacciato_fisso = false
	var capo: CharacterBody3D = fuga.mostri[0]
	var avanti := Vector3(sin(capo.rotation.y), 0, cos(capo.rotation.y))
	g.rinasci(capo.global_position + avanti * 3.2)
	g.torcia.visible = true
	await _tempo(3.8)
	_verifica("furtivo: in piedi con la torcia davanti a una creatura si è scoperti", fuga.scoperto and fuga._caccia())
	_verifica("musica: parte l'inseguimento (%.2f)" % musica.inseguimento, musica.inseguimento > .5 and musica._caccia.playing)
	_verifica("musica: stacco quando ci scopre", musica._attesa_stacco > 0.0)
	# Restare fermi significa morire, e si riparte dall'arrivo al 30 con la scena da rifare.
	for k in 80:
		await _tempo(.2)
		if liv.vita.e_morto or fuga.stato == "attesa":
			break
	_verifica("furtivo: restando fermi si muore", liv.vita.e_morto or liv.id_checkpoint() == "arrivo_30" and fuga.stato == "attesa")
	await _tempo(3.5)
	_verifica("furtivo: dopo la morte si riparte all'arrivo al 30", fuga.stato == "attesa"
			and g.global_position.distance_to(t.punto("arrivo_scala_30")) < 1.5 and liv.attivo)
	_verifica("musica: dopo la ripartenza niente inseguimento (%.2f)" % musica.inseguimento, musica.inseguimento < .05)
	# Seconda volta (scena più corta): si viene scoperti, si scappa oltre la porta e la si chiude.
	g.rinasci(innesco)
	await _frame(6)
	for k in 40:
		await _tempo(.2)
		if fuga.stato == "furtivo":
			break
	_verifica("furtivo: la seconda volta la scena è più corta", fuga.stato == "furtivo")
	capo = fuga.mostri[0]
	avanti = Vector3(sin(capo.rotation.y), 0, cos(capo.rotation.y))
	g.rinasci(capo.global_position + avanti * 3.0)
	await _tempo(2.0)
	var tagliafuoco: Node3D = t.porta(30, "tagliafuoco")
	# Sbattuta dalla parte delle creature (spalle alla porta, nel corridoio di servizio): non vale,
	# se no si chiudeva a chiave con il giocatore fuori e il checkpoint lo lasciava lì per sempre.
	g.rinasci(t.punto("dentro_servizio") + Vector3(0, 0, .3))
	g.rotation.y = 0.0
	await _frame(2)
	tagliafuoco.sbatti()
	await _frame(4)
	_verifica("furtivo: sbattuta dal lato delle creature non chiude a chiave (%s, porta %d)" % [fuga.stato,
			tagliafuoco.stato], fuga.stato == "furtivo" and tagliafuoco.stato == PORTA.CHIUSA)
	tagliafuoco._usa()
	g.rinasci(t.punto("oltre_porta"))
	await _tempo(.9)
	tagliafuoco._usa()
	await _tempo(1.6)
	_verifica("furtivo: porta tagliafuoco chiusa con le creature fuori (%s, porta %d, caccia %s)" % [fuga.stato,
			tagliafuoco.stato, fuga._caccia()], fuga.stato == "superata")
	tagliafuoco._usa()
	_verifica("furtivo: la porta tagliafuoco non si riapre", tagliafuoco.stato != PORTA.APERTA)
	var alla_porta := 0
	for k in 30:
		await _tempo(.5)
		alla_porta = 0
		for m in fuga.mostri:
			if m.stato == m.ALLA_PORTA:
				alla_porta += 1
		if alla_porta >= 1:
			break
	_verifica("furtivo: chi insegue martella la porta (%d)" % alla_porta, alla_porta >= 1)
	var di_qua := 0
	for m in fuga.mostri:
		if fuga.di_qua(m):
			di_qua += 1
	_verifica("furtivo: nessuna creatura dal lato del giocatore (%d)" % di_qua, di_qua == 0)
	_verifica("furtivo: checkpoint dopo la porta", liv.id_checkpoint() == "dopo_porta")
	# Senza farsi vedere: di nuovo dall'arrivo al 30, nella stanza della scala nessuna caccia: la porta si
	# accosta da sola e si chiude a chiave.
	liv._checkpoint = cp_arrivo
	liv.ripristina_checkpoint()
	await _tempo(.5)
	g.rinasci(innesco)
	await _frame(6)
	for k in 40:
		await _tempo(.2)
		if fuga.stato == "furtivo":
			break
	g.rinasci(t.punto("scala_servizio_30"))
	await _tempo(3.0)
	_verifica("furtivo: passati senza farsi vedere, la porta si chiude da sola",
			fuga.stato == "superata" and not fuga.scoperto and tagliafuoco.stato == PORTA.A_CHIAVE)
	_verifica("furtivo: checkpoint dopo la porta, anche così", liv.id_checkpoint() == "dopo_porta")
	# Salvataggio vecchio, scritto con il giocatore fuori dalla porta: si riparte di là, non chiusi fuori.
	var rotto: Dictionary = liv._checkpoint.duplicate(true)
	rotto.posizione = t.punto("dentro_servizio")
	liv._checkpoint = rotto
	liv.ripristina_checkpoint()
	await _frame(4)
	_verifica("furtivo: dal salvataggio rotto si riparte oltre la porta (%s)" % g.global_position.snapped(Vector3.ONE * .1),
			fuga.giocatore_di_la() and tagliafuoco.stato == PORTA.A_CHIAVE)
	# Pistola: si raccoglie e spara davvero.
	g.rinasci(t.punto("pistola") + Vector3(.8, 0, .4))
	await _frame(4)
	liv.oggetti.munizioni._prendi()
	liv.oggetti.pistola._prendi()
	await _tempo(1.2)
	_verifica("pistola: in mano con 8 colpi", g.arma.pistola_presente and g.arma.colpi == 8)
	_verifica("pistola: 10 colpi di riserva", g.arma.riserva == 10)
	_verifica("pistola: checkpoint", liv.id_checkpoint() == "pistola")
	await _frame(4)
	_verifica("scontro: creature del 29 attive", liv.scontro.attivo)
	# Sparo vero contro la creatura a ovest: raggio dal centro dello schermo.
	var ovest: CharacterBody3D = liv.scontro.mostri.ovest
	g.rinasci(ovest.global_position + Vector3(6.0, 0, 0))
	await _frame(3)
	var colpi_a_segno := 0
	for i in 4:
		g.guarda_verso(ovest.global_position + Vector3(0, .8, 0), .01)
		await _frame(3)
		var vita_prima: float = ovest.vita
		g.arma.stato = &"Pronta"
		if g.arma.spara():
			g.arma.in_mira = true
			g._colpo()
		await _frame(2)
		if ovest.vita < vita_prima or not ovest.e_viva():
			colpi_a_segno += 1
		await _tempo(.35)
	_verifica("scontro: i colpi della pistola feriscono (%d/4)" % colpi_a_segno, colpi_a_segno >= 3)
	_verifica("scontro: quattro colpi abbattono la creatura (vita %.0f)" % ovest.vita, not ovest.e_viva())
	_verifica("pistola: colpi scalati", g.arma.colpi == 4)
	# Ricarica con la riserva.
	g.arma.stato = &"Pronta"
	g.arma.in_mira = false
	g.arma.mira_richiesta = false
	g.arma.ricarica()
	await _tempo(3.0)
	_verifica("pistola: ricarica dalla riserva", g.arma.colpi == 8 and g.arma.riserva == 6)
	# Agguato del 29F.
	g.rinasci(liv.torre.punto("innesco_f") - Vector3(0, 1.2, 0) + Vector3(2.5, 0, 0))
	await _frame(3)
	# Gli spari di prima possono averla svegliata (allora sfonda la porta da sé e caccia): per provare
	# l'agguato la si rimette a dormire dietro la porta chiusa.
	var sc: Node = liv.scontro
	var morti: Array = sc.mostri.keys().filter(func(n): return not sc.mostri[n].e_viva())
	sc.ripristina({"morti": morti, "f": false, "attivo": true})
	liv.vita.ripristina({"punti": 100.0, "kit": liv.vita.kit})
	await _frame(3)
	var gia_rotta: bool = liv.scontro.porta_f.e_rotta
	g.rinasci(liv.torre.punto("innesco_f") - Vector3(0, 1.2, 0))
	await _frame(6)
	await _tempo(.5)
	var f: CharacterBody3D = liv.scontro.mostri.f
	_verifica("scontro: la porta del 29F trema sotto le spallate (o era già sfondata)",
			gia_rotta or not liv.scontro.porta_f.e_rotta)
	_verifica("scontro: la porta sfondata non torna un muro invisibile",
			not liv.scontro.porta_f.e_rotta or liv.scontro.porta_f.anta.collision_layer == 0)
	await _tempo(2.4)
	_verifica("scontro: la creatura del 29F sfonda la porta", f.visible and f.stato != f.DORME and liv.scontro.porta_f.e_rotta)
	# Danno subito, poi la creatura si toglie di mezzo per la prova.
	var prima: float = liv.vita.punti
	for k in 16:
		await _tempo(.25)
		if liv.vita.punti < prima:
			break
	_verifica("scontro: la creatura colpisce il giocatore", liv.vita.punti < prima or liv.vita.e_morto)
	f.muori()
	liv.scontro.mostri.b.muori()
	# Se la creatura ha ucciso il giocatore, si aspetta il ritorno al checkpoint (2,4 s dopo la morte).
	if liv.vita.e_morto:
		await _tempo(3.2)
	liv.vita.ripristina({"punti": 100.0, "kit": 1})
	liv.attivo = true
	await _prova_discesa()
	await _prova_laboratorio()


func _prova_discesa() -> void:
	var t: Node3D = liv.torre
	var d: Node = liv.discesa
	var asc: Node3D = t.ascensore
	var y29 := M.y(29)
	var y22 := M.y(22)
	# 29B: la valigetta è vuota.
	_verifica("29B: niente shard nella valigetta (sono al 22)", not liv.oggetti.has("shard") or liv.oggetti.shard.get_parent() != t.radici[29])
	liv.stato["valigetta_vuota"] = true
	liv._aggiorna_obiettivo()
	# 29D: si forza col piede di porco.
	var porta_d: Node3D = t.porta(29, "D")
	porta_d._usa()
	await _tempo(1.0)
	_verifica("29D: la porta si forza col piede di porco", porta_d.stato == PORTA.APERTA)
	var porta_h: Node3D = t.porta(29, "H")
	porta_h._usa()
	_verifica("29H: senza chiave la sala quadri resta chiusa", porta_h.stato == PORTA.A_CHIAVE)
	g.rinasci(t.punto("chiave_quadri") + Vector3(0, 0, 1.0) - Vector3(0, t.punto("chiave_quadri").y - y29, 0))
	await _frame(3)
	var riserva_prima: int = g.arma.riserva
	liv.oggetti.chiave_quadri._prendi()
	liv.oggetti.munizioni_29d._prendi()
	_verifica("29D: chiave della sala quadri presa", liv.stato.get("chiave_quadri", false))
	_verifica("29D: sei colpi in più", g.arma.riserva == riserva_prima + 6)
	# Nascondiglio: dentro l'armadietto prima che la creatura del controsoffitto cada.
	var armadietto: Node3D = null
	for n in t.radici[29].get_children():
		if String(n.name).begins_with("Armadietto"):
			armadietto = n
			break
	_verifica("29D: c'è un armadietto per nascondersi", armadietto != null)
	g.rinasci(armadietto.global_position + armadietto.global_basis * Vector3(0, 0, 1.0))
	await _frame(3)
	armadietto._entra()
	await _tempo(1.0)
	_verifica("armadietto: il giocatore è nascosto e fermo", g.nascosto and armadietto.dentro)
	var condotto: CharacterBody3D = liv.discesa.mostri.condotto
	for k in 40:
		await _tempo(.25)
		if condotto.visible and condotto.stato != condotto.DORME:
			break
	await _tempo(1.0)
	_verifica("controsoffitto: la creatura cade e non trova il giocatore nascosto (stato %d)" % condotto.stato,
			condotto.visible and condotto.stato == condotto.CERCA)
	_verifica("armadietto: nascosto non si subisce danno", liv.vita.punti >= 99.0)
	armadietto.esci()
	await _frame(3)
	_verifica("armadietto: si esce", not g.nascosto and not armadietto.dentro)
	condotto.muori()
	if porta_h.stato != PORTA.APERTA:
		porta_h._usa()
	await _tempo(1.0)
	_verifica("29H: con la chiave la sala quadri si apre", porta_h.stato == PORTA.APERTA)
	# Ascensore senza corrente: non risponde.
	d._chiama()
	await _tempo(.3)
	_verifica("ascensore: senza corrente non arriva", d.stato == "spento")
	# Leva: blackout e corrente.
	g.rinasci(t.punto("davanti_generatore"))
	await _tempo(1.2)
	_verifica("sala quadri: senza corrente, entrando, le luci calano", d._calo_fatto
			and float(t.punto("neon_corridoio_quadri").get_meta("attenua", 1.0)) < .2)
	d._leva()
	await _tempo(4.0)
	_verifica("generatore: acceso, neon della stanza, rombo e tremito", t.punto("neon_quadri").visible
			and d._moto != null and d._moto.stream is AudioStreamWAV and d._tremito != null and d._tremito.is_valid()
			and float(t.punto("neon_corridoio_quadri").get_meta("attenua", 1.0)) > .99)
	var creature_29 := 0
	for m in liv.agguati.mostri():
		if m.get_parent() == t.radici[29] and m.visible:
			creature_29 += 1
	_verifica("generatore: nessuna creatura appare alle spalle", creature_29 == 0)
	_verifica("quadro: corrente tornata", d.stato == "corrente")
	_verifica("quadro: checkpoint", liv.id_checkpoint() == "corrente")
	var luci_ok := true
	for l: Light3D in t.piani[29].luci:
		if not l.visible:
			luci_ok = false
	_verifica("quadro: le luci del 29 sono tornate dopo il blackout", luci_ok)
	# Chiamata: la cabina sale al 29 e apre.
	d._chiama()
	for k in 40:
		await _tempo(.25)
		if d.stato == "al_29":
			break
	_verifica("ascensore: arriva al 29", d.stato == "al_29" and absf(asc.quota() - y29) < .01)
	await _tempo(1.6)
	var esito := _tratto(Vector3(12.8, y29, 0), Vector3(12.8, y29, 2.8))
	_verifica("percorso: corridoio 29 → dentro la cabina%s" % ("" if esito == "" else " — " + esito), esito == "")
	# Uscito mentre le porte si chiudono: la cabina non parte senza il giocatore e le porte si riaprono.
	g.rinasci(Vector3(14.0, y29 + .05, 3.0))
	await _frame(4)
	d._scendi()
	await _tempo(.3)
	g.rinasci(Vector3(12.8, y29 + .05, -.6))
	await _tempo(1.6)
	_verifica("ascensore: uscendo prima della partenza resta al 29 aperto", d.stato == "al_29"
			and absf(asc.quota() - y29) < .01 and not d._occupato)
	await _tempo(1.4)
	# Discesa: scossa, blocco sotto il 22, il giocatore viaggia con la cabina.
	g.rinasci(Vector3(14.0, y29 + .05, 3.0))
	await _frame(4)
	d._scendi()
	await _tempo(3.0)
	_verifica("ascensore: in discesa con le porte chiuse", d.stato == "in_discesa" and asc.quota() < y29 - .5)
	for k in 160:
		await _tempo(.25)
		if d.stato == "bloccato":
			break
	_verifica("ascensore: si pianta sotto il 22", d.stato == "bloccato" and absf(asc.quota() - asc.fermo_22) < .02)
	_verifica("ascensore: il giocatore è sceso con la cabina (%.2f)" % (g.global_position.y - asc.quota()),
			absf(g.global_position.y - asc.quota()) < .4)
	# Botola, tetto, porte del 22.
	d._botola()
	await _tempo(1.4)
	_verifica("botola: il giocatore è sul tetto della cabina", d.stato == "sul_tetto" and absf(g.global_position.y - y22) < .3)
	d._porte_22()
	await _tempo(2.0)
	_verifica("22: porte di piano forzate", d.stato == "al_22")
	await _percorso_22()


func _prova_laboratorio() -> void:
	var t: Node3D = liv.torre
	var lab: Node = liv.laboratorio
	var y22 := M.y(22)
	g.rinasci(t.punto("arrivo_22"))
	await _frame(8)
	_verifica("22: il laboratorio si sveglia all'arrivo", lab.attivo)
	_verifica("22: checkpoint all'arrivo", liv.id_checkpoint() == "arrivo_22")
	await _tempo(1.0)
	var vetro: CharacterBody3D = lab.mostri.vetro
	_verifica("22: la creatura dietro la vetrata cammina", vetro.stato == vetro.VAGA)
	# Davanti alla porta del laboratorio la creatura la sfonda.
	g.rinasci(t.punto("innesco_vetro") - Vector3(0, 1.2, 0))
	await _frame(6)
	await _tempo(.6)
	var porta_c: Node3D = t.porta(22, "C")
	_verifica("22: la porta del laboratorio regge le prime spallate", porta_c.stato != PORTA.APERTA)
	await _tempo(2.6)
	_verifica("22: la creatura sfonda la porta del laboratorio (l'anta salta via)",
			porta_c.stato == PORTA.APERTA and porta_c.e_rotta and vetro.stato != vetro.VAGA)
	lab.mostri.vetro.muori()
	lab.mostri.corridoio.muori()
	var clip_morte: String = lab.mostri.vetro.anim.current_animation
	# La clip di morte in piedi dura 1,52 s (1,9 a velocità 1,25): si guarda dopo che è finita.
	await _tempo(1.7)
	var morta: CharacterBody3D = lab.mostri.vetro
	var afflosciata := morta.find_children("Ossa", "PhysicalBoneSimulator3D", true, false).size() == 1
	var stesa: bool = not afflosciata and (not morta.anim.is_playing()
			or morta.anim.current_animation_position >= morta.anim.current_animation_length - .05)
	_verifica("22: la creatura morta fa la clip di morte (%s), poi resta stesa o si affloscia (%s)" % [clip_morte,
			"ossa fisiche" if afflosciata else "clip"], clip_morte.begins_with("Death") and (afflosciata or stesa))
	# Il corpo resta grande quanto da vivo e non sprofonda: le ossa (la pelle le segue) stanno sopra il
	# pavimento e restano distese, non ammucchiate.
	var sk: Skeleton3D = morta.modello.find_children("*", "Skeleton3D", true, false)[0]
	var basso := INF
	var punti: Array[Vector3] = []
	for i in sk.get_bone_count():
		var p: Vector3 = sk.global_transform * sk.get_bone_global_pose(i).origin
		basso = minf(basso, p.y)
		punti.append(p)
	var largo := 0.0
	for p in punti:
		largo = maxf(largo, Vector2(p.x - punti[0].x, p.z - punti[0].z).length())
	_verifica("22: il corpo morto non sprofonda e non si rimpicciolisce (osso più basso %.2f, disteso %.2f m)" % [
			basso - morta.global_position.y, largo], basso > morta.global_position.y - .08 and largo > .7)
	# Svegliata dietro una porta chiusa, la creatura degli uffici la sfonda invece di piantarsi.
	liv.vita.ripristina({"punti": 100.0, "kit": 1})
	g.rinasci(Vector3(-1.0, y22, -.3))
	await _frame(3)
	var uffici: CharacterBody3D = lab.mostri.uffici
	var porta_g: Node3D = t.porta(22, "G")
	uffici.risveglia(false)
	var uscita := false
	for k in 40:
		await _tempo(.25)
		if porta_g.stato == PORTA.APERTA and uffici.global_position.z < 2.0:
			uscita = true
			break
	_verifica("22: la creatura sfonda a spallate la porta chiusa degli uffici ed esce", uscita and porta_g.e_rotta)
	uffici.muori()
	liv.vita.ripristina({"punti": 100.0, "kit": 1})
	liv.attivo = true
	# Tastierino: codice sbagliato, poi quello della lavagna.
	g.rinasci(t.punto("tastierino") - Vector3(0, 1.35, -.8))
	await _frame(3)
	lab._usa_tastierino()
	await _frame(2)
	_verifica("caveau: il tastierino si apre", lab._tastierino != null and not liv.attivo)
	lab._tastierino.digita("1111")
	await _tempo(1.0)
	_verifica("caveau: codice sbagliato, resta chiuso", not lab.caveau_aperto)
	lab._tastierino.digita("0317")
	await _tempo(1.2)
	_verifica("caveau: il codice della lavagna apre", lab.caveau_aperto and liv.attivo)
	_verifica("caveau: checkpoint", liv.id_checkpoint() == "caveau")
	await _tempo(4.5)
	var lastra: Node3D = t.punto("porta_caveau")
	_verifica("caveau: la porta blindata è scorsa nel muro", absf(lastra.global_position.x - t.punto("caveau_aperto_x")) < .05)
	# Il caveau è vuoto (niente guardiano): le shard si prendono subito.
	g.rinasci(t.punto("dentro_caveau"))
	await _frame(6)
	_verifica("caveau: nessun guardiano, le shard si possono prendere", not lab.mostri.has("guardiano")
			and liv.oggetti.shard.testo != "")
	# Morte nel caveau: si riparte dal checkpoint con ascensore, porte e creature al loro posto.
	var ferite_classe: GDScript = load("res://Game/Fase1/mostri/ferite.gd")
	liv.ripristina_checkpoint()
	await _frame(4)
	_verifica("checkpoint: via la carne a terra e le scie di sangue del tentativo di prima",
			ferite_classe.get("_pezzi").is_empty() and (ferite_classe.get("_scia") as Array).all(func(d): return not is_instance_valid(d) or not d.visible)
			and liv.effetti._fori.all(func(f): return not f.visible))
	_verifica("checkpoint 22: caveau aperto", lab.caveau_aperto)
	_verifica("checkpoint 22: le creature già uccise restano morte", not lab.mostri.vetro.e_viva() and not lab.mostri.uffici.e_viva())
	_verifica("checkpoint 22: ascensore ancora piantato, porte del 22 aperte", liv.discesa.stato == "al_22"
			and absf(t.ascensore.quota() - t.ascensore.fermo_22) < .02)
	_verifica("caveau: dopo il checkpoint le shard si prendono", liv.oggetti.shard.testo != "")
	liv.vita.ripristina({"punti": 100.0, "kit": 1})
	liv.attivo = true
	# Shard: sblocco del cambio d'epoca e fine fase.
	# Davvero, come un giocatore: davanti alla teca, guarda le shard e preme E.
	g.rinasci(t.punto("teca") + Vector3(.9, 0, 1.2))
	await _frame(3)
	var verso: Vector3 = liv.oggetti.shard.global_position - g.occhio.global_position
	g.rotation.y = atan2(-verso.x, -verso.z)
	g.occhio.rotation.x = atan2(verso.y, Vector2(verso.x, verso.z).length())
	await _frame(3)
	g._cerca_bersaglio()
	var mira: Variant = g.bersaglio
	print("SHARD mira: ", mira, " area shard: ", liv.oggetti.shard.area, " occhio ", g.occhio.global_position, " shard ", liv.oggetti.shard.global_position)
	_verifica("shard: guardando la teca compare \"prendi\"", mira == liv.oggetti.shard.area)
	var e := InputEventAction.new()
	e.action = "g_usa"
	e.pressed = true
	Input.parse_input_event(e)
	await _frame(2)
	e = InputEventAction.new()
	e.action = "g_usa"
	e.pressed = false
	Input.parse_input_event(e)
	await _frame(2)
	_verifica("shard: con E si prendono", liv.stato.get("shard", false))
	if not liv.stato.get("shard", false):
		liv.oggetti.shard._prendi()
	# Morte durante le battute della presa: si riparte da prima delle shard e si devono poter riprendere.
	await _tempo(1.0)
	liv.ripristina_checkpoint()
	await _frame(4)
	liv.attivo = true
	await _tempo(7.0)
	_verifica("shard: morti subito dopo la presa, la fuga non parte da sola", liv.evasione.stato != "pronta"
			and not liv.stato.get("shard", false))
	_verifica("shard: dopo la morte si riprendono", not liv.oggetti.shard.preso and liv.oggetti.shard.modello.visible
			and not liv.fine_fase.finita)
	liv.oggetti.shard._prendi()
	await _tempo(8.0)
	# Da qui la fuga finale: la collauda prova_evasione.gd (-- --evasione).
	_verifica("shard: parte la fuga finale, cambio d'epoca ancora negato",
			liv.evasione.stato == "pronta" and not liv.puo_cambiare())


func _nessuno_oltre(mostri: Array, porta: Node3D) -> bool:
	for m in mostri:
		if m.e_viva() and m.visible and (m.global_position - porta.global_position).dot(porta.normale_chiusa()) > .3:
			return false
	return true

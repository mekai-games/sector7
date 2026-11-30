extends "res://Game/capitolo.gd"
## Stazione di arrivo della Linea S, al Sector 7 Service Annex. Si arriva nel Prima dentro il
## treno speciale; sulla banchina c'è il bagaglio del convoglio NT-065. Al banco Temporal Ops
## si prende il pass di Temporal Operations; per uscire si passa il cancello nel Dopo, si sale la scala
## nel Prima e in cima si torna al Dopo, oltre il posto di blocco crollato.

signal completato(stato: Dictionary)

const STAZIONE := preload("res://Game/Metro/stazione_metro.gd")
const VIAGGIO := preload("res://Game/Metro/viaggio.gd")
const ALLESTIMENTO := preload("res://Game/Metro/allestimento_metro.gd")
const VISSUTO := preload("res://Game/Metro/vissuto_annex.gd")
const PROSSIMO_OBIETTIVO := "Temporal Operations, Sector 7 Service Annex"
const PUNTI_RIPRESA := {
	&"banchina": "C_banchina_annex",
	&"scala": "C_scala_annex",
}
const TESTO_REGISTRO := """SERVICE ANNEX / ARRIVALS LOG

05:47  NT-065 effects in from North Transfer. Passengers already delivered to Lab A-07, tower level 22.
05:49  Luggage held on the platform for T.O. review, as instructed.
05:52  Names removed from this log on order of Temporal Ops.
05:58  Line S special expected 06:10.

T.O. block visitor passes: issue only to T.O. escort."""

var viaggio: Node
var st: STAZIONE
## Il Lab A-07, costruito di nascosto (nel viaggio in treno o qui), posato oltre il cancello del cortile: un punto
## dell'Annex + DA_LAB è lo stesso punto nel laboratorio (laboratorio.DA_ANNEX).
var laboratorio: Node3D
var _cancello_aperto := false
const DA_LAB := Vector3(16.45, -3.0, 56.0)
## La scala A3, il posto di blocco e il cortile (coordinate dell'Annex): ciò che sta qui passa al laboratorio.
const REGIONE_A3 := AABB(Vector3(-21.9, -1.0, -76.0), Vector3(11.8, 14.5, 39.0))
var pass_preso := false
var uscito := false
var punto_pass: Area3D
## Il treno sta arrivando (viaggio.arriva): niente obiettivo, riprese né cadute finché non si scende.
var arrivando := false


func _init() -> void:
	super()
	epoca_iniziale = PRIMA
	titolo_capitolo = "SERVICE ANNEX"
	ore_capitolo = PackedStringArray(["05:58 / LINE S", "YEARS LATER"])


func configura_ingresso(stato_ingresso: Dictionary) -> void:
	super(stato_ingresso)
	# Si arriva sempre nel Prima, dentro il treno: nel Dopo il treno non c'è.
	epoca_iniziale = PRIMA


func _costruisci() -> void:
	_materiali()
	_ambienti()
	# In cima alla scala si esce all'aperto: il cielo resta.
	for e in [PRIMA, DOPO]:
		ambienti[e].ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		ambienti[e].fog_sky_affect = 0.0
		ambienti[e].reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	ambienti[PRIMA].ambient_light_color = Color("#c9cfc6")
	ambienti[PRIMA].ambient_light_energy = .45
	# Nel Dopo al buio come Halden Cross: si va con la torcia (metro.gd).
	ambienti[DOPO].ambient_light_color = Color("#5d6d63")
	ambienti[DOPO].ambient_light_energy = .05
	ambienti[DOPO].fog_density = .022
	ambienti[DOPO].fog_light_color = Color("#070908")
	ambienti[DOPO].sdfgi_energy = .3
	ambienti[PRIMA].fog_light_color = Color("#3a3f3a")
	st = STAZIONE.new(self)
	a = st
	st.allestisci_annex()
	_arreda.call_deferred()
	riprese = {&"ingresso": $Ingresso.position}
	for k: StringName in PUNTI_RIPRESA:
		riprese[k] = st.punto(PUNTI_RIPRESA[k]) + Vector3(0, .05, 0)
	_puzzle()
	_popola()
	cache.clear()


func _dopo_costruzione() -> void:
	super()
	# Esposizione fissa, come in metro: il buio resta buio.
	var occhio_fisso := CameraAttributesPractical.new()
	occhio_fisso.auto_exposure_enabled = false
	giocatore.occhio.attributes = occhio_fisso
	giocatore.torcia.spot_range = 13.0
	giocatore.torcia.light_energy = 1.9
	viaggio = VIAGGIO.new(self, st.carrozze)
	viaggio.name = "Viaggio"
	add_child(viaggio)
	# Si arriva dal nero del viaggio: il primo fotogramma deve essere già nero, altrimenti
	# la stazione lampeggia per un istante prima della dissolvenza.
	if not ingresso.get("senza_viaggio", false) and not caricando:
		viaggio.prepara_arrivo()
	imposta_epoca(epoca)
	_aggiorna_ui()
	_aggancia_laboratorio.call_deferred()
	# La fossa dei binari (fondo a −1,25, banchina a 0 fino a x −1,5): senza rampa, si risale saltando al bordo.
	fosse = [{"x0": -1.48, "x1": 3.0, "z0": -54.0, "z1": 7.0, "sopra": -.3, "bordo": -1.5, "verso": -1.0, "y": 0.0}]
	if not ingresso.get("senza_viaggio", false) and not caricando:
		_arrivo()
	else:
		# Da "Continue" il treno è già fermo: porte aperte solo sulla banchina (ovest), come all'arrivo.
		viaggio.ferma_in_banchina(Vector3.LEFT)


func _arrivo() -> void:
	# La carrozza centrale si ferma con le porte sulla banchina (a ovest dei binari).
	var carrozza: Node3D = st.carrozze[1]
	var arresti: Array[float] = []
	for c in st.carrozze:
		arresti.append(c.position.z)
	viaggio.lampade(0.0, -1.05, -64.0, -166.0, _bit(PRIMA))
	await get_tree().process_frame
	arrivando = true
	await viaggio.arriva(carrozza, arresti, Vector3.LEFT, 1.0)
	arrivando = false
	hud.messaggio("SERVICE ANNEX · 05:58. The convoy's luggage is still on the platform.", 5.0)


## Dentro la carrozza non si cambia epoca: nel Dopo il treno non c'è, e si cadrebbe sui binari.
func puo_cambiare() -> bool:
	return attivo and not _in_carrozza()


func cambio_negato() -> void:
	if _in_carrozza():
		messaggio("The device won't lock on inside the car. Step out onto the platform first.")


func _in_carrozza() -> bool:
	if giocatore == null:
		return false
	for c: Node3D in st.carrozze:
		var q := c.transform.affine_inverse() * giocatore.position
		if absf(q.x) < 1.5 and absf(q.z) < 8.3 and q.y > .5 and q.y < 2.6:
			return true
	return false


func _finito() -> bool:
	return uscito


func _taccuino() -> Array:
	var righe := PackedStringArray(["Service Annex — the Line S terminus, under the Temporal Operations block. The orders to send me back came from here."])
	righe.append("T.O. visitor pass " + ("taken from the T.O. reception desk." if pass_preso else "— at the T.O. reception desk, in BEFORE."))
	righe.append("The exit gate is magnetically locked in BEFORE; in AFTER it hangs open, but the stairs behind it have collapsed.")
	return ["Service Annex / case file", "\n\n".join(righe)]


func _puzzle() -> void:
	var banco := st.punto("I_pass", PRIMA)
	# Il vassoio dei pass di `to_reception_kit` sta un poco a sud del punto del guscio: l'area copre
	# entrambi.
	punto_pass = usabile(banco + Vector3(0, 0, .2), st.misura("I_pass", PRIMA) + Vector3(.5, .3, .8), COMUNE,
			func():
				if pass_preso:
					return ""
				return "Take a T.O. visitor pass" if epoca == PRIMA else "Search the collapsed desk",
			func():
				if epoca == DOPO:
					messaggio("The pass tray is empty. In BEFORE the desk is still staffed for the convoy.")
					return
				pass_preso = true
				punto_pass.collision_layer = 0
				mixer.suona("raccogli")
				hud.aggiungi_oggetto("pass_a07", "T.O. visitor pass")
				_salva_progresso())
	usabile(st.punto("R_doc_registro", PRIMA) + Vector3(0, .1, 0), Vector3(.5, .4, .5), PRIMA,
			func(): return "Read the arrivals log",
			func(): documento.mostra_documento("Service Annex / arrivals log", TESTO_REGISTRO))
	var bagaglio := st.trasformazione("A_luggage_nt065_1", PRIMA)
	usabile(bagaglio.origin + Vector3(.9, .6, 0), Vector3(.6, .8, 2.0), PRIMA,
			func(): return "Read the luggage tags",
			func(): documento.mostra_documento("Luggage tag / NT-065",
				"NT-065 · NORTH TRANSFER → T.O. ANNEX · HOLD\n\nThree names, struck through in black marker.\nOn the small blue suitcase, a red knitted keyring."))
	# Nel Dopo, sul banco crollato, l'ultima pagina del tentativo 02: dice come si esce.
	usabile(banco + Vector3(.35, -.25, .9), Vector3(.6, .5, .6), DOPO,
			func(): return "Read the page pinned under the desk",
			func(): documento.mostra_documento("Attempt 02 / last page",
				"Made it. No passes left, the tray's full of mud.\n\nGate's open on this side but the upper flight came down with the roof. Went back across: in BEFORE the steps are all there. Climbed in BEFORE, crossed over again at the top — the blast door's blown in on this side.\n\nIf you're reading this: take the pass when the desk is still staffed. They'll ask for it at the T.O. block."))
	usabile(bagaglio.origin + Vector3(.9, .4, 0), Vector3(.6, .6, 2.0), DOPO,
			func(): return "Look at the luggage",
			func(): messaggio("The cases have burst and rotted. The small blue one is still shut; its red keyring has faded almost white."))
	var cancello := st.punto("A_maglock_gate_1")
	usabile(cancello + Vector3(1.5, 1.2, .4), Vector3(.5, .6, .5), COMUNE,
			func(): return "Check the gate",
			func():
				if epoca == PRIMA:
					messaggio("Magnetically locked. LOCKED · T.O. In AFTER the lock has been dead for years.")
				else:
					messaggio("The gate hangs open on one hinge."))


func _salva_stato() -> Variant:
	var dati: Dictionary = super()
	dati["pass_preso"] = pass_preso
	return dati


func _ripristina_stato(dati: Variant) -> void:
	super(dati)
	if dati is Dictionary and dati.get("pass_preso", false) and not pass_preso:
		pass_preso = true
		if punto_pass:
			punto_pass.collision_layer = 0
		hud.aggiungi_oggetto("pass_a07", "T.O. visitor pass")


func _popola() -> void:
	var eco := load("res://Catalogo/Creatura/creatura_eco.glb") as PackedScene
	for nome in st.nomi("E_", DOPO):
		var giro: Array = []
		for q: Vector3 in st.ronde[DOPO].get(nome, [st.punto(nome, DOPO)]):
			giro.append(q + Vector3(0, .05, 0))
		var confini := Rect2(Vector2(giro[0].x, giro[0].z), Vector2.ZERO)
		for q: Vector3 in giro:
			confini = confini.expand(Vector2(q.x, q.z))
		_crea_nemico(eco, giro, confini.grow(4.0), 3.4).rendi_eco()


func _process(_dt: float) -> void:
	if giocatore == null or arrivando:
		return
	var p := giocatore.position
	# Il cielo si vede solo dal posto di blocco in cima e dal cortile.
	st.sfondo(p.y < 7.0)
	for k: StringName in PUNTI_RIPRESA:
		if p.distance_to(riprese[k]) < 3.0:
			_segna_ripresa(k)
	_risalite()
	if not vita.e_morto and epoca == DOPO and st.ha("K_annex_stair", DOPO) and st.dentro("K_annex_stair", p, DOPO):
		invulnerabile = 0.0
		ferisci_giocatore(15)
		if not vita.e_morto:
			giocatore.rinasci(to_global(riprese[&"scala"]))
		hud.messaggio("The upper flight is gone in AFTER. Climb it in BEFORE.", 5.0)
	if p.y < -6.0:
		_riparti()
	_aggiorna_laboratorio(p)
	# Il mondo continua: in cima alla scala il Lab A-07 prende il posto dell'Annex, senza nero. Se non è ancora
	# pronto si aspetta qui (il cancello del cortile resta chiuso finché non lo è).
	if not uscito and laboratorio and completato.get_connections().is_empty() and st.dentro("T_uscita", p):
		if laboratorio.pronto:
			uscito = true
			_al_laboratorio()
			return
	elif not uscito and st.dentro("T_uscita", p):
		uscito = true
		var stato := stato_uscita()
		stato["pass_a07"] = pass_preso
		stato["next_objective"] = PROSSIMO_OBIETTIVO
		hud.messaggio("Daylight. The Annex dock road runs up to the Temporal Operations block.", 6.0)
		completato.emit(stato)
		if completato.get_connections().is_empty():
			_fine_capitolo()
	_aggiorna_ui()


## Il Lab A-07 costruito nel viaggio in treno (metro.gd) si posa oltre il cancello del cortile. Senza viaggio (da
## Continue, dalle prove) lo si costruisce qui, tutto subito, a schermo ancora nero.
func _aggancia_laboratorio() -> void:
	laboratorio = get_tree().get_first_node_in_group("laboratorio_in_attesa") as Node3D
	if laboratorio == null:
		var lab: Node3D = (load(UI.SCENA_FASE5) as PackedScene).instantiate()
		lab.name = "LaboratorioInAttesa"
		lab.add_to_group("laboratorio_in_attesa")
		lab.graduale = true
		lab.costruzione_immediata = true
		lab.configura_ingresso({"dall_annex": true, "dall_annex_continuo": true, "epoca": DOPO})
		lab.position = -DA_LAB
		get_tree().root.add_child(lab)
		lab.prepara_per_annex()
		laboratorio = lab
	for c: Dictionary in laboratorio.tappa.get_connections():
		laboratorio.tappa.disconnect(c.callable)
	laboratorio.position = -DA_LAB
	laboratorio.anteprima(false)


## Pronto il laboratorio, nel Dopo il cancello a sbarre del cortile si sfonda (prima oltre c'era il vuoto). Il
## laboratorio si vede solo dalla scala A3 in su: sottoterra sarebbe da disegnare dietro i muri.
func _aggiorna_laboratorio(p: Vector3) -> void:
	if laboratorio == null or not is_instance_valid(laboratorio) or not laboratorio.pronto:
		return
	if not _cancello_aperto:
		_cancello_aperto = true
		var guscio := get_node_or_null("ax_a3_stair_checkpoint_after") as Node3D
		if guscio:
			laboratorio.apri_cancello_annex(guscio)
	var vicino := p.z < -36.0 and p.x > -23.0 and p.x < -9.0
	if laboratorio.visible != vicino:
		laboratorio.anteprima(vicino)


## Lo scambio, in cima alla scala: ciò che si vede della scala A3, del posto di blocco e del cortile passa al
## laboratorio con la sua posizione nel mondo; il laboratorio prende il posto dell'Annex, che se ne va.
func _al_laboratorio() -> void:
	var g: CharacterBody3D = giocatore
	var stato := stato_uscita()
	stato["pass_a07"] = pass_preso
	stato["dall_annex"] = true
	stato["dall_annex_continuo"] = true
	stato["epoca"] = epoca
	var da_portare: Array[Node3D] = []
	_cerca_da_portare(self, da_portare)
	for n in da_portare:
		n.reparent(laboratorio, true)
	print("RACCORDO annex -> laboratorio: ", da_portare.size(), " nodi passati")
	var lab := laboratorio
	laboratorio = null
	lab.prendi_il_posto(stato, g.global_position, g.rotation.y, g.occhio.rotation.x, g.velocity, g.torcia.visible)
	get_tree().current_scene = lab
	queue_free()


func _cerca_da_portare(n: Node, out: Array[Node3D]) -> void:
	for c in n.get_children():
		if c == giocatore or c in nemici or not c is Node3D:
			continue
		if c is Area3D or c is RigidBody3D or c is CharacterBody3D or c is Camera3D or c is DirectionalLight3D \
				or c is AudioStreamPlayer3D or c is WorldEnvironment:
			continue
		var c3 := c as Node3D
		if String(c3.name).begins_with("ax_a3_stair_checkpoint"):
			out.append(c3)
			continue
		if c3.get_script() != null:
			continue
		# Un contenitore nell'origine: si guarda dentro.
		if c3.get_class() == "Node3D" and c3.scene_file_path.is_empty() and c3.get_child_count() > 0 \
				and c3.position.is_zero_approx():
			_cerca_da_portare(c3, out)
			continue
		if REGIONE_A3.has_point(c3.global_position):
			out.append(c3)


## Senza un raccordo che ascolta (il gioco di oggi): due righe, nero e giù per la strada di servizio fino al
## bunker del Lab A-07 (la Fase 5, Game/Laboratorio), con vita, kit, armi, materiali e il pass di adesso.
func _fine_capitolo() -> void:
	await get_tree().create_timer(2.5).timeout
	if not is_inside_tree():
		return
	attivo = false
	pausa.abilitata = false
	sottotitoli.obiettivo("")
	for n in nemici:
		if is_instance_valid(n):
			n.set_physics_process(false)
	if mixer:
		mixer.attenua_ambiente(-14.0, 1.6)
	# Il pass non è obbligatorio per uscire: l'ultima riga dice se lo si ha.
	await sottotitoli.sequenza([
		["Temporal Operations. Whoever keeps putting me back in that room signs their orders up there.", 4.8],
		["This time I'm walking in with the paperwork." if pass_preso else "No pass. I'll have to find another way in.", 3.4],
	])
	hud_vita.nero(1.6)
	await get_tree().create_timer(1.8).timeout
	if not is_inside_tree():
		return
	var uscita := stato_uscita()
	uscita["pass_a07"] = pass_preso
	uscita["dall_annex"] = true
	uscita["epoca"] = DOPO
	var lab: Node = load(UI.SCENA_FASE5).instantiate()
	lab.configura_ingresso(uscita)
	var albero := get_tree()
	albero.root.add_child(lab)
	albero.current_scene = lab
	queue_free()


## Le tappe del Service Annex per il menu degli obiettivi (J).
func tappe() -> Array:
	var su: bool = uscito or giocatore.position.z < -38.2
	return [
		["Take a visitor pass at the T.O. reception desk", pass_preso or su],
		["Through the exit gate to the stairs", su],
		["Climb to the checkpoint and out into the yard", uscito],
	]


func _prossimo_obiettivo() -> String:
	var p := giocatore.position
	if uscito:
		return "Next: " + PROSSIMO_OBIETTIVO + "."
	if p.y > 7.0:
		if epoca == PRIMA:
			return "The blast door is shut in BEFORE. Shift to AFTER: it has been blown in."
		return "Out into the yard, towards the Temporal Operations block."
	if p.z < -38.2:
		if epoca == DOPO:
			return "The upper flight has collapsed in AFTER. Shift to BEFORE to climb."
		return "Climb to the checkpoint."
	if not pass_preso:
		return "Take a visitor pass at the T.O. reception desk, in BEFORE (side hall, behind the platform)."
	if epoca == PRIMA:
		return "The exit gate is maglocked in BEFORE. In AFTER it hangs open."
	return "Through the exit gate to the stairs."


## L'arredo si posa con i raggi sulla collisione dei gusci: va fatto dopo il primo passo della
## fisica, quando i gusci sono già nello spazio fisico.
func _arreda() -> void:
	await get_tree().physics_frame
	ALLESTIMENTO.new(self).annex()
	st.sole_fuori(7.0, ["ax_a3_stair_checkpoint"])
	await get_tree().physics_frame
	await get_tree().physics_frame
	var fatti := {}
	for ep in [PRIMA, DOPO]:
		for nome in st.nomi("R_", ep):
			if nome.begins_with("R_doc") or fatti.has(nome):
				continue
			fatti[nome] = true
			var quando: int = COMUNE if st.ha(nome, 1 - ep) else ep
			if nome.begins_with("R_9mm"):
				_risorsa(_appoggia(st.punto(nome, ep), quando), quando, 9, 0)
			elif nome.begins_with("R_shells"):
				_risorsa(_appoggia(st.punto(nome, ep), quando), quando, 0, 0, false, Callable(), 5)
			elif nome.begins_with("R_med"):
				_risorsa(_appoggia(st.punto(nome, ep), quando), quando, 0, 30)
	# Il Dopo macabro come Halden Cross: nidi, corpi, sangue, lanciabili (vissuto_annex.gd).
	VISSUTO.new(self).costruisci()


func _appoggia(p: Vector3, ep: int) -> Vector3:
	var maschera: int = L_COMUNE | (L_EPOCA[0] | L_EPOCA[1] if ep == COMUNE else L_EPOCA[ep])
	var r := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(p + Vector3(0, .35, 0), p + Vector3(0, -1.5, 0), maschera))
	return r.position if r else p

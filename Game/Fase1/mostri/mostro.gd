extends CharacterBody3D
## Creatura della Fase 1 (modello e clip di Catalogo/Creatura, rig a 40 ossa, andature in place).
##
## Stati:
##   DORME       posa di riposo; si sveglia se vede il giocatore, se lo sente sparare vicino o se è colpita
##   ALLERTA     si gira verso il giocatore e urla, poi insegue
##   INSEGUE     galoppa lungo la navigazione del piano (o dritta se manca); vicina attacca
##   ATTACCA     affondo con graffiata: il danno arriva a metà clip se il giocatore è ancora davanti
##   ALLA_PORTA  la porta chiusa la ferma: la colpisce finché non perde interesse
##   SFONDA      inseguendo trova una porta chiusa: la prende a spallate finché non salta (qualche
##               secondo: il giocatore ha il tempo di scappare)
##   SCALA       il giocatore è salito o sceso di piano: la creatura va all'imbocco della scala (il livello
##               le dà il percorso, `scala_verso`) e la fa di corsa, poi riprende a inseguire di sopra o di sotto
##   GUIDATA     la muove una scena (nessuna intelligenza)
##   CERCA       il giocatore si è nascosto senza farsi vedere: va dove l'ha visto l'ultima volta, annusa
##               qualche punto lì attorno e poi torna a vagare (o a riposo)
##   VAGA        cammina in piedi tra alcuni punti (o striscia, con `clip_giro`), con pause in cui si guarda
##               attorno e urla; non si accorge di nulla finché non la si sveglia
##               (con `attenta` invece vede e sente come una che dorme: le creature del laboratorio)
##   MORTA       il corpo si affloscia (ossa fisiche: cade e si appoggia a pavimento e mobili)
##   STORDITA    colpita col calcio della pistola, spinta o presa da un oggetto lanciato (`stordisci`):
##               barcolla indietro un secondo senza attaccare, poi insegue; per qualche secondo dopo un
##               altro colpo la fa solo sussultare
## Rumori (`senti_rumore`: bottiglia rotta, mattone, colluttazione): chi dorme, vaga o cerca va a vedere
## dove è nato il rumore (CERCA), di corsa in piedi se è lontano, poi annusa lì attorno. Non sa dov'è il
## giocatore: è il modo di spostarle. Attraverso un muro o una porta chiusa si sente da metà distanza.
## Inseguendo, se una porta chiusa le sbarra la strada la sfonda a spallate (tranne tagliafuoco e porte
## murate, che reggono). Da sveglia urla spesso: in giro, cercando e soprattutto inseguendo.
## Con `salto_mortale` (la fuga del 30) a pochi metri balza e uccide sul colpo.
##
## Pareti e soffitto (`rampicante`): solo inseguendo e di corsa, sempre al galoppo (mai ferma né lenta
## lassù). Il corpo che si muove (fisica, navigazione, porte) resta sempre a terra, dove la navigazione
## funziona; si sposta solo il modello, su `supporto`. Raggi verso l'alto (tre punti lungo il corpo:
## sotto gli architravi delle porte si abbassa) e di lato trovano soffitto e parete. I passaggi sono
## movimenti veri (`porta_supporto`, usato anche dall'orda): pavimento, muro e soffitto si toccano su uno
## spigolo e la creatura ci gira attorno di corsa, senza staccarsi (niente balzi in volo). Al soffitto
## ci arriva passando dal muro e dal soffitto scende dal muro; si lascia cadere solo dove il muro non c'è.
## Cambia superficie di rado (ogni 6–11 s, e spesso resta dov'è); sopra i vani delle porte e i buchi
## brevi passa di slancio invece di scendere e risalire. Per attaccare scende.
## Gli spari colpiscono la sagoma (`bersaglio.gd`) che segue il modello.
## Ferite (`ferite.gd`): sangue dove entra il colpo, carne che vola, pelle che si rovina, arti staccati.

signal morta(mostro: CharacterBody3D)
signal sveglia

enum { DORME, ALLERTA, INSEGUE, ATTACCA, ALLA_PORTA, GUIDATA, MORTA, VAGA, CERCA, SFONDA, SCALA, STORDITA }
## Sopra questa vita (guardiano, madre del nido) un colpo corpo a corpo la fa solo sussultare.
const VITA_GRANDE := 200.0
## Secondi in cui, dopo uno stordimento, un altro colpo non la ferma.
const IMMUNE_STORDITA := 3.0
## Passo della clip di corsa in piedi (Run, m/s): per andare a vedere un rumore lontano.
const PASSO_CORSA := 2.76

const MODELLI := {
	"base": preload("res://Catalogo/Creatura/creatura.glb"),
	"ferita": preload("res://Catalogo/Creatura/creatura_ferita.glb"),
	"mutata": preload("res://Catalogo/Creatura/creatura_mutata.glb"),
	"nidiata": preload("res://Catalogo/Creatura/creatura_nidiata.glb"),
	"custode": preload("res://Catalogo/Creatura/creatura_custode.glb"),
	"eco": preload("res://Catalogo/Creatura/creatura_eco.glb"),
}
## Nidiata: nomi della famiglia -> sue clip ("" = un attimo di riposo, per le clip di passaggio).
const CLIP_NIDIATA := {&"Idle_Quadruped": &"Idle", &"Crawl": &"Walk", &"Gallop": &"Run", &"Lunge": &"Bite",
		&"Swipe_Standing": &"Bite", &"Roar_Standing": &"Roar", &"Roar_Quadruped": &"Roar", &"Drop": &"",
		&"Rise": &""}
const IN_CICLO := [&"Idle", &"Walk", &"Run", &"Crawl", &"Gallop", &"Idle_Quadruped"]
## Velocità del galoppo nella clip (m/s): la clip si accelera con la velocità vera.
const PASSO_GALOPPO := 4.25
const RAGDOLL := preload("res://Game/Nucleo/ragdoll.gd")
const L_NEMICI := 512
const L_PORTE := 1024
const GRAVITA := 20.0
const RAGGIO := .24
## Distanza minima tra la creatura e il giocatore (centro a centro, in piano): più vicino la testa del
## modello entra nella telecamera e la creatura sparisce.
const DISTANZA_MINIMA := 1.15
const BERSAGLIO := preload("res://Game/Fase1/mostri/bersaglio.gd")
const FERITE := preload("res://Game/Fase1/mostri/ferite.gd")
enum { PAVIMENTO, PARETE, SOFFITTO }
## Clip in piedi: la sagoma alta (busto e testa) conta solo con queste.
const IN_PIEDI := [&"Idle", &"Walk", &"Run", &"Roar_Standing", &"Swipe_Standing", &"Rise"]
## Altezza della parete dove si aggrappa.
const QUOTA_PARETE := 1.25
## Gravità dei passaggi (cadute dal soffitto): la stessa del corpo.
const GRAVITA_SALTO := 20.0

@export var variante := "base"
@export var vita_massima := 100.0
@export var velocita := 4.8
@export var danno := 28.0
@export var portata := 1.7
@export var vista := 11.0
@export var udito := 26.0
@export var posa := &"Idle_Quadruped"
@export var salto_mortale := false
## Mentre vaga si accorge del giocatore (vista e udito), come se dormisse.
@export var attenta := false
## Furtività (il piano 30): vede solo davanti (cono di ~140°) e non si accorge subito. Il `sospetto`
## sale finché vede il giocatore (8/d² al secondo: più in fretta da vicino, con la torcia, se corre;
## piano se è accovacciato e fermo) e cala quando lo perde; nelle scene guidate resta fermo. A metà va a vedere dove l'ha visto, pieno lo caccia.
@export var sospettosa := false
## Corre e striscia anche su pareti e soffitto.
@export var rampicante := false
## Non più usato: le creature non stanno ferme sul soffitto (resta per le scene che lo impostano).
@export var appeso := false
## Collisioni del mondo che fermano corpo, vista e raggi (1 = comune). Nei livelli con due epoche la
## creatura che vive in una sola epoca aggiunge il suo strato (il deposito: 1 | 4). Prima di add_child.
@export var maschera_mondo := 1
## Da lontano (3–5 m, campo libero) si lancia con un balzo (Pounce) invece di galoppare fino addosso.
@export var balzo := false
## Nel giro segue la navigazione (giri lunghi tra stanze e scaffali) invece di andare dritta.
@export var giro_navigato := false
## Clip e passo del giro: Walk in piedi (default) o Crawl a quattro zampe.
@export var clip_giro := &"Walk"
## Caccia a copione (la fuga finale della città): sa sempre dov'è il giocatore. Le altre inseguono solo
## finché lo vedono o lo sentono correre vicino; perso, vanno dov'era e lo cercano lì.
@export var ostinata := false
## Strato visivo del modello (0 = quello del file). Nel deposito: solo il Dopo (4).
var strato_modello := 0

var livello: Node
var bersaglio: Node3D
var stato := DORME
var vita := 100.0
var modello: Node3D
var anim: AnimationPlayer
var agente: NavigationAgent3D
## Porta che la fuga sorveglia: se chiusa, la creatura si ferma e la colpisce.
var porta: Node3D
var _tempo := 0.0
var _controllo := 0.0
var _ricalcolo := 0.0
var _colpo_dato := false
var _urti := 0
var _raggio := PhysicsRayQueryParameters3D.new()
var _forma: CollisionShape3D
var _velocita_sicura := Vector3.ZERO
## Secondi passati quasi ferma mentre insegue: oltre una soglia punta dritta al giocatore.
var _bloccata := 0.0
var _giro: Array = []
var _meta_giro := 0
var _pausa := 0.0
var _passo_giro := .35
var _rng := RandomNumberGenerator.new()
## Direzione dell'ultimo colpo ricevuto: il corpo cade da quella parte.
var _ultimo_colpo := Vector3.ZERO
var _cerca_porta := 0.0
var _punti_cerca: Array[Vector3] = []
var _durata_cerca := 0.0
var _raggio_porta := PhysicsRayQueryParameters3D.new()
var _cerchio_porte := PhysicsShapeQueryParameters3D.new()
## Il modello sta qui sopra: a terra è fermo, su pareti e soffitto si sposta e si gira.
var supporto: Node3D
var superficie := PAVIMENTO
var ferite: Node
var _sagoma: AnimatableBody3D
var _sagoma_alta: CollisionShape3D
var _voluta := PAVIMENTO
var _prossima_scelta := 0.0
## Ultima posa su muro o soffitto e da quanto l'appoggio manca (vani delle porte: ci si passa sopra).
var _ultima_posa := Transform3D.IDENTITY
var _senza_appoggio := 0.0
## Normale (nel mondo) del muro su cui sta: da un muro a quello di fronte non si salta.
var _normale_parete := Vector3.ZERO
## Secondi a terra dopo essere stata fatta scendere (vicino al giocatore, piantata).
var _a_terra_per := 0.0
var _rumore_superficie := 0.0
var _q_superficie := PhysicsRayQueryParameters3D.new()
var _ricarica_balzo := 0.0
## Passaggio in corso tra due superfici: {da, a, meta, modo, t, durata, giro}; vuoto se non passa.
var _passaggio := {}
## Porta presa a spallate (stato SFONDA) e secondi alla prossima spallata.
var _porta_sfondo: Node3D
var _spallata := 0.0
## Prossimo verso (urlo, ringhio) quando è sveglia.
var _prossimo_verso := 0.0
## Secondi in cui corre più piano (si sta abbassando a quattro zampe, o è appena atterrata).
var _frenata := 0.0
## Scala in corso: percorso (dal suo piano all'altro), metri fatti, piano d'arrivo.
var _scala := {}
## Stordimento: secondi che dura, spinta all'indietro, secondi di immunità che restano dopo.
var _durata_stordita := 0.0
var _spinta := Vector3.ZERO
## Scarto di lato dopo un colpo (si difende): velocità che si smorza in un terzo di secondo.
var _scarto := Vector3.ZERO
var _immune := 0.0
## Memoria della caccia: dove l'ha visto (o sentito) l'ultima volta, come si muoveva, da quanto non lo vede.
var _ultima_vista := Vector3.INF
var _vel_vista := Vector3.ZERO
var _senza_vista := 0.0
var _a_vista := false
var _occhiata := 0.0
## CERCA per un rumore (non per il giocatore sparito): corre verso il primo punto, scadenze più lunghe.
var _per_rumore := false
var _verso_rumore := false
var _limite_cerca := 14.0
var _scadenza_punto := 0.0
## 0..1: quanto la creatura sospettosa ha notato il giocatore (lo legge anche l'HUD).
var sospetto := 0.0
## Va a vedere un sospetto (cammina, non corre).
var _cauta := false
## La Nidiata (variante "nidiata"): un quadrupede di un metro con rig e clip suoi. Le clip della
## famiglia diventano nomi in più delle sue (Gallop = Run, Lunge = Bite...), i passi sono quelli delle
## sue andature, il corpo e la sagoma sono bassi. Niente clip di morte: cade libera con le ossa fisiche.
var piccola := false
## Passo delle andature nelle clip (m/s): galoppo, corsa in piedi, passo a quattro zampe.
var _passo_galoppo := PASSO_GALOPPO
var _passo_corsa := PASSO_CORSA
var _passo_strisciata := .28
## Fin dove la clip di galoppo si accelera (oltre, i piedi scivolerebbero di meno ma frullerebbero).
var _galoppo_max := 1.6
var _distanza_minima := DISTANZA_MINIMA


func _ready() -> void:
	add_to_group("creature")
	vita = vita_massima
	piccola = variante == "nidiata"
	if piccola:
		# Passi delle sue clip (Produzione/Creatura/Nidiata/anima_nidiata.py).
		_passo_galoppo = 2.27
		_passo_corsa = 2.27
		_passo_strisciata = .2
		_galoppo_max = 2.7
		_distanza_minima = .8
	# Il corpo che si muove non si colpisce: i colpi vanno alla sagoma, che segue il modello.
	collision_layer = 0
	# Le barriere invisibili delle facciate (L_BARRIERA) fermano anche le creature, non le cose lanciate.
	collision_mask = maschera_mondo | L_PORTE | (1 << 13)
	floor_snap_length = .4
	floor_max_angle = deg_to_rad(48.0)
	_forma = CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	# Più stretta dell'erosione della navigazione (0,3 m): seguendo il percorso la capsula non tocca
	# stipiti e spigoli, che sono la prima causa delle creature piantate nei vani.
	capsula.radius = RAGGIO
	capsula.height = .55 if piccola else 1.7
	_forma.shape = capsula
	_forma.position.y = capsula.height * .5
	add_child(_forma)
	supporto = Node3D.new()
	supporto.name = "Supporto"
	add_child(supporto)
	modello = MODELLI.get(variante, MODELLI.base).instantiate()
	supporto.add_child(modello)
	for nodo in modello.find_children("*", "GeometryInstance3D", true, false):
		(nodo as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if strato_modello:
			(nodo as GeometryInstance3D).layers = strato_modello
	_crea_sagoma()
	ferite = FERITE.new()
	ferite.name = "Ferite"
	if strato_modello:
		ferite.strato = strato_modello
	add_child(ferite)
	ferite.prepara(self, modello)
	_q_superficie.collision_mask = maschera_mondo
	anim =modello.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	if piccola:
		_clip_nidiata()
	for clip in IN_CICLO:
		if anim.has_animation(clip):
			anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	anim.animation_finished.connect(_clip_finita)
	_prepara_volo()
	agente = NavigationAgent3D.new()
	# Punti del percorso seguiti da vicino: con soglie larghe la creatura taglia gli angoli e
	# si pianta sugli stipiti delle porte.
	agente.path_desired_distance = .22
	agente.target_desired_distance = .5
	agente.path_max_distance = 1.2
	agente.radius = .32
	agente.height = .6 if piccola else 1.6
	agente.avoidance_enabled = true
	agente.max_speed = velocita * 1.2
	agente.neighbor_distance = 3.0
	agente.max_neighbors = 4
	agente.time_horizon_agents = .6
	agente.velocity_computed.connect(func(v: Vector3) -> void: _velocita_sicura = v)
	add_child(agente)
	_raggio.collision_mask = maschera_mondo | L_PORTE
	var sfera := SphereShape3D.new()
	sfera.radius = .65
	_cerchio_porte.shape = sfera
	_cerchio_porte.collision_mask = L_PORTE
	_rng.randomize()
	_tempo = _rng.randf() * 2.0
	suona_clip(posa, 0.0)
	anim.seek(_rng.randf() * 1.5, true)


## Nidiata: le clip della famiglia come nomi in più delle sue (la libreria è condivisa: una volta sola).
## Drop e Rise (passaggi tra in piedi e a quattro zampe, che lei non fa) sono un attimo di riposo.
func _clip_nidiata() -> void:
	# Senza le sue clip (copia importata guasta: Game/Prove/controllo_animazioni.gd) non c'è niente da copiare.
	if anim.has_animation(&"Gallop") or not anim.has_animation(&"Idle"):
		return
	var lib := anim.get_animation_library(anim.find_animation_library(anim.get_animation(&"Idle")))
	for nome: StringName in CLIP_NIDIATA:
		var sua: StringName = CLIP_NIDIATA[nome]
		if sua != &"":
			lib.add_animation(nome, anim.get_animation(sua))
		else:
			var attimo := anim.get_animation(&"Idle").duplicate() as Animation
			attimo.length = .25
			attimo.loop_mode = Animation.LOOP_NONE
			lib.add_animation(nome, attimo)


## "Volo": il salto (Pounce) senza l'avanzamento dell'osso root, per i passaggi tra le superfici
## (il corpo lo muove già la traiettoria). Una volta per tutte le creature (la libreria è condivisa).
func _prepara_volo() -> void:
	if anim.has_animation(&"Volo") or not anim.has_animation(&"Pounce"):
		return
	var salto := anim.get_animation(&"Pounce")
	var volo := salto.duplicate() as Animation
	for i in range(volo.get_track_count() - 1, -1, -1):
		if String(volo.track_get_path(i)).ends_with(":root") and volo.track_get_type(i) == Animation.TYPE_POSITION_3D:
			volo.remove_track(i)
	anim.get_animation_library(anim.find_animation_library(salto)).add_animation(&"Volo", volo)


func collega(nuovo_livello: Node, giocatore: Node3D) -> void:
	livello = nuovo_livello
	bersaglio = giocatore
	_raggio.exclude = [get_rid(), giocatore.get_rid(), _sagoma.get_rid()]
	_q_superficie.exclude = [get_rid(), _sagoma.get_rid()]


## Sagoma colpibile: corpo a quattro zampe (sempre) e busto con la testa (solo in piedi).
func _crea_sagoma() -> void:
	_sagoma = BERSAGLIO.new()
	_sagoma.name = "Sagoma"
	_sagoma.creatura = self
	_sagoma.sync_to_physics = false
	_sagoma.collision_layer = L_NEMICI
	_sagoma.collision_mask = 0
	var basso := CollisionShape3D.new()
	var scatola := BoxShape3D.new()
	scatola.size = Vector3(.45, .5, 1.0) if piccola else Vector3(.72, .95, 1.45)
	basso.shape = scatola
	basso.position = Vector3(0, .26, 0) if piccola else Vector3(0, .5, .05)
	_sagoma.add_child(basso)
	if piccola:
		# Non si alza mai: niente busto.
		supporto.add_child(_sagoma)
		return
	_sagoma_alta = CollisionShape3D.new()
	var busto := BoxShape3D.new()
	busto.size = Vector3(.62, 1.05, .62)
	_sagoma_alta.shape = busto
	_sagoma_alta.position = Vector3(0, 1.5, 0)
	_sagoma.add_child(_sagoma_alta)
	supporto.add_child(_sagoma)


# --- Eventi ---------------------------------------------------------------------------

## Uno sparo a `punto` (dov'è chi spara). La creatura capisce da dove viene, non con precisione: va a
## vedere una zona lì attorno (l'errore cresce con la distanza e con i muri in mezzo) e caccia solo se
## vede qualcuno. Da un altro piano non si sente; attraverso i muri vale poco più di metà udito. Chi sta
## già cacciando aggiorna dove crede che sia. Le creature cieche delle scene (vista 0) aspettano la scena.
func senti(punto: Vector3) -> void:
	if _irraggiungibile() or bersaglio == null or has_meta("orda") or stato in [MORTA, GUIDATA]:
		return
	if absf(punto.y - global_position.y) > 2.4:
		return
	var d := global_position.distance_to(punto)
	var libero := _libero_fino(punto)
	if d > udito * (1.0 if libero else .6):
		return
	var stima := _stima_rumore(punto, d, libero)
	if stato in [ALLERTA, INSEGUE, ATTACCA, SFONDA, ALLA_PORTA, SCALA, STORDITA]:
		if not _a_vista:
			_ultima_vista = stima
			_vel_vista = Vector3.ZERO
		return
	if vista <= 0.0:
		return
	if _vede_giocatore():
		risveglia(true)
		return
	if stato in [DORME, VAGA, CERCA]:
		indaga(stima, true)
		if _rng.randf() < .5:
			_suona("mostro_urlo", -2.0)


## Dove crede che sia nato un rumore sentito da `d` metri: un punto a caso attorno, più largo da lontano
## e attraverso i muri.
func _stima_rumore(punto: Vector3, d: float, libero: bool) -> Vector3:
	var errore := clampf(d * (.12 if libero else .25), .5, 5.0)
	var a := _rng.randf() * TAU
	var p := punto + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(0.0, errore)
	var mappa := agente.get_navigation_map()
	if NavigationServer3D.map_get_iteration_id(mappa) != 0:
		p = NavigationServer3D.map_get_closest_point(mappa, p)
	return p


## Un rumore forte a `punto` (bottiglia rotta, mattone caduto, colluttazione) che si sente fino a
## `raggio` metri: chi dorme, vaga o cerca va a vedere. Attraverso muri e porte chiuse vale metà raggio;
## da un altro piano non si sente. Vero se la creatura ci va.
func senti_rumore(punto: Vector3, raggio: float) -> bool:
	if not stato in [DORME, VAGA, CERCA] or vista <= 0.0 or has_meta("orda") or bersaglio == null:
		return false
	if absf(punto.y - global_position.y) > 2.4:
		return false
	var d := global_position.distance_to(punto)
	if d > raggio:
		return false
	if d > raggio * .5:
		_raggio.from = global_position + Vector3(0, 1.0, 0)
		_raggio.to = punto + Vector3(0, .3, 0)
		if not get_world_3d().direct_space_state.intersect_ray(_raggio).is_empty():
			return false
	indaga(punto)
	return true


## Va a vedere `punto` (sulla navigazione): di corsa in piedi se è lontano, al passo vicino, poi annusa
## due punti lì attorno e torna al suo giro (o si rimette a riposo dove si trova).
func indaga(punto: Vector3, di_corsa := true) -> void:
	_cauta = not di_corsa
	var meta := punto
	var mappa := agente.get_navigation_map()
	if NavigationServer3D.map_get_iteration_id(mappa) != 0:
		meta = NavigationServer3D.map_get_closest_point(mappa, punto)
	# A riposo a quattro zampe: prima si alza.
	var si_alza := stato == DORME and not _in_piedi() and anim.has_animation(&"Rise")
	stato = CERCA
	_per_rumore = true
	_verso_rumore = true
	_tempo = 0.0
	_durata_cerca = 0.0
	_punti_cerca.clear()
	_punti_cerca.append(meta)
	for i in 2:
		var a := _rng.randf() * TAU
		_punti_cerca.append(meta + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(1.0, 2.4))
	var d := global_position.distance_to(meta)
	_limite_cerca = d / 2.2 + 16.0
	_scadenza_punto = d / 1.6 + 4.0
	if si_alza:
		suona_clip(&"Rise", .2, 1.6)
		_pausa = .85
	else:
		# Un attimo per girarsi verso il rumore.
		suona_clip(&"Idle", .2)
		_pausa = _rng.randf_range(.2, .5)
	if _rng.randf() < .6:
		_suona("mostro_ringhio", -1.0)


## Colpo corpo a corpo (calcio della pistola, spinta) o oggetto lanciato addosso, nella direzione
## `verso`: la creatura barcolla indietro e per un attimo non attacca (anche l'affondo già partito si
## ferma), poi insegue. `forza` 1 = calcio della pistola. Le creature grandi e quelle appena stordite
## sussultano soltanto. Vero se l'ha fermata davvero.
func stordisci(verso: Vector3, forza := 1.0, danno_colpo := 0.0) -> bool:
	if stato in [MORTA, GUIDATA] or has_meta("orda"):
		return false
	verso.y = 0.0
	verso = verso.normalized() if verso.length() > .01 else -Vector3(sin(rotation.y), 0, cos(rotation.y))
	if danno_colpo > 0.0:
		_ultimo_colpo = verso
		vita -= danno_colpo
		if vita <= 0.0:
			muori()
			return true
	_suona("mostro_ferito", -2.0)
	# Il balzo che uccide (la fuga del 30) non si ferma; lassù sui muri non la si raggiunge.
	var ferma := _immune <= 0.0 and _a_terra() and vita_massima < VITA_GRANDE \
			and not (salto_mortale and stato == ATTACCA)
	if not ferma:
		_sussulta(.12)
		if stato in [DORME, VAGA, CERCA, ALLERTA]:
			insegui()
		return false
	stato = STORDITA
	_tempo = 0.0
	_colpo_dato = true
	_durata_stordita = 1.15 * forza
	_spinta = verso * 3.4 * forza
	_frenata = 0.0
	# Non c'è una clip di colpo subito: l'inizio della caduta (le gambe cedono) e poi si riprende.
	suona_clip(&"Death_Standing" if _in_piedi() else &"Death_Quadruped", .06, 1.7)
	_sussulta(.3)
	return true


## Scarto di lato (verso il giocatore resta davanti): solo a terra, con spazio libero e sulla navigazione.
func _scarta() -> void:
	if bersaglio == null or not _a_terra() or not is_on_floor():
		return
	var verso := bersaglio.global_position - global_position
	verso.y = 0.0
	if verso.length() < .1:
		return
	var lato := verso.normalized().cross(Vector3.UP) * (1.0 if _rng.randf() < .5 else -1.0)
	var mappa := agente.get_navigation_map()
	for prova in [lato, -lato]:
		var dove: Vector3 = global_position + prova * .8
		var su_nav := NavigationServer3D.map_get_closest_point(mappa, dove)
		if Vector2(su_nav.x - dove.x, su_nav.z - dove.z).length() < .15 and _libero_fino(dove):
			_scarto = prova * 5.0
			# Il corpo si piega dalla parte dello scarto.
			var tw := create_tween()
			tw.tween_property(modello, "rotation:z", -.22 * signf(prova.dot(global_basis.x)), .08)
			tw.tween_property(modello, "rotation:z", 0.0, .3).set_trans(Tween.TRANS_SINE)
			return


## Il corpo scatta indietro di qualche grado e torna.
func _sussulta(quanto: float) -> void:
	var tw := create_tween()
	tw.tween_property(modello, "rotation:x", -quanto, .07)
	tw.tween_property(modello, "rotation:x", 0.0, .35).set_trans(Tween.TRANS_SINE)


func risveglia(urla := true) -> void:
	if stato == VAGA or stato == CERCA:
		stato = DORME
	if stato != DORME:
		return
	sveglia.emit()
	if sospettosa:
		sospetto = 1.0
		# L'urlo si sente: le altre vengono a vedere.
		if urla and livello and livello.has_method("rumore"):
			livello.rumore.call_deferred(global_position, 16.0)
	if urla:
		stato = ALLERTA
		_tempo = 0.0
		suona_clip(&"Roar_Standing" if _in_piedi() else &"Roar_Quadruped", .2, 1.25)
		_suona("mostro_urlo", 2.0)
	else:
		insegui()


func insegui() -> void:
	stato = INSEGUE
	_ricalcolo = 0.0
	# Parte sapendo dov'è (l'ha visto, l'ha colpita, la scena l'ha lanciata): poi deve vederlo per seguirlo.
	if bersaglio:
		_ultima_vista = bersaglio.global_position
	_vel_vista = Vector3.ZERO
	_senza_vista = 0.0
	_a_vista = true
	_occhiata = 0.0
	_prossimo_verso = _rng.randf_range(.8, 1.8)
	# In piedi: si butta giù a quattro zampe (Drop accelerata) e solo dopo galoppa.
	if _in_piedi():
		suona_clip(&"Drop", .15, 2.2)
		_frenata = .55
	else:
		suona_clip(&"Gallop", .25)


## La clip in corso è in piedi (giro, ricerca, urlo bipede).
func _in_piedi() -> bool:
	return anim != null and StringName(anim.current_animation) in IN_PIEDI


## Chiamata dal proiettile del giocatore (giocatore._colpo, attraverso la sagoma).
func colpito(danno_colpo: float, punto: Vector3, _normale: Vector3, _dir: Vector3) -> void:
	if stato == MORTA:
		return
	_ultimo_colpo = _dir
	var testa := _vicino_alla_testa(punto)
	vita -= danno_colpo * (2.0 if testa else 1.0)
	if ferite:
		ferite.ferisci(punto, _dir, clampf(vita / vita_massima, 0.0, 1.0), vita <= 0.0)
	if vita <= 0.0:
		muori()
		return
	_suona("mostro_ferito")
	# Il colpo la frena appena (prima un terzo di secondo a un terzo del passo: a raffica non arrivava mai).
	_frenata = maxf(_frenata, .12)
	# Si difende: spesso scarta di lato mentre carica, e il colpo dopo va a vuoto.
	if stato == INSEGUE and vita_massima < VITA_GRANDE and _rng.randf() < .55:
		_scarta()
	# Sussulto: il corpo scatta indietro di qualche grado.
	var tw := create_tween()
	tw.tween_property(modello, "rotation:x", -.16, .06)
	tw.tween_property(modello, "rotation:x", 0.0, .22)
	if stato == DORME or stato == ALLERTA:
		insegui()


func muori() -> void:
	if stato == MORTA:
		return
	stato = MORTA
	velocity = Vector3.ZERO
	# Stretta in un varco: torna larga (le ossa fisiche non sopportano la scala).
	_stretta = 1.0
	modello.scale = Vector3.ONE
	agente.avoidance_enabled = false
	_forma.set_deferred("disabled", true)
	collision_layer = 0
	_sagoma.collision_layer = 0
	_suona("mostro_morte")
	# A terra: la clip di morte (le ginocchia o gli anteriori cedono). In piano e lontano da muri e mobili
	# la clip va fino in fondo e il corpo resta steso come è stato animato; altrimenti (gradini, contro un
	# muro, sopra un mobile) a metà caduta le ossa fisiche lo posano. Su muro o soffitto cade subito, molle.
	# Prima le ossa fisiche partivano sempre: il corpo si ripiegava su sé stesso e affondava nel pavimento.
	var clip := &"Death_Standing" if _in_piedi() else &"Death_Quadruped"
	if superficie != PAVIMENTO or not _passaggio.is_empty() or not anim.has_animation(clip):
		_affloscia()
	else:
		anim.speed_scale = 1.0
		anim.play(clip, .08, 1.25)
		if not _terra_libera():
			var cade := anim.get_animation(clip).length / 1.25 * .55
			get_tree().create_timer(cade).timeout.connect(func() -> void:
				if is_instance_valid(self):
					_affloscia(.45))
	if ferite:
		ferite.morte(_ultimo_colpo)
	morta.emit(self)


## Il corpo può restare nella posa della clip di morte: pavimento in piano sotto tutto il corpo (fino a
## 1,3 m avanti, dove la clip lo stende) e niente muri, porte né mobili attorno a meno di un metro.
func _terra_libera() -> bool:
	var spazio := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.new()
	q.collision_mask = maschera_mondo
	q.exclude = _q_superficie.exclude
	var y0 := global_position.y
	for o in [Vector3.ZERO, Vector3(.35, 0, .8), Vector3(-.35, 0, .8), Vector3(.35, 0, -.7), Vector3(-.35, 0, -.7),
			Vector3(0, 0, 1.3)]:
		var p: Vector3 = global_transform * o
		q.from = p + Vector3(0, .6, 0)
		q.to = p + Vector3(0, -.4, 0)
		var colpo := spazio.intersect_ray(q)
		if colpo.is_empty() or absf(colpo.position.y - y0) > .12:
			return false
	q.collision_mask = maschera_mondo | L_PORTE
	var da := global_position + Vector3(0, .35, 0)
	for i in 8:
		var a := TAU * i / 8.0
		q.from = da
		q.to = da + Vector3(cos(a), 0, sin(a)) * .95
		if not spazio.intersect_ray(q).is_empty():
			return false
	return true


## Corpo morto: si affloscia con ossa fisiche (Nucleo/ragdoll.gd) e cade dalla parte del colpo.
func _affloscia(forza := 1.0) -> void:
	var scheletro := modello.find_children("*", "Skeleton3D", true, false)
	if scheletro.is_empty() or not scheletro[0].find_children("Ossa", "PhysicalBoneSimulator3D", false, false).is_empty():
		return
	var spinta := _ultimo_colpo
	spinta.y = 0.0
	if spinta.length() < .1:
		spinta = -Vector3(sin(rotation.y), 0, cos(rotation.y))
	var spinta_corpo := spinta.normalized() * 2.2 * forza + Vector3(0, -.5, 0)
	if piccola:
		# Un metro di corpo: capsule del busto sottili (sennò resta sollevata da terra) e poca massa.
		RAGDOLL.affloscia(scheletro[0] as Skeleton3D, spinta_corpo * .5, [], 1.2, .1)
	else:
		RAGDOLL.affloscia(scheletro[0] as Skeleton3D, spinta_corpo)
	if ferite:
		ferite.sposta_in_fondo()


## La Nidiata: piccola, a quattro zampe, in branco. Più lenta delle altre (si scappa), morde poco ma
## in tre fanno male, da 3–5 m balza; muore libera (ossa fisiche). `variante` conta solo prima di
## add_child: dopo (deposito, città) la variante va data alla creazione.
func rendi_nidiata() -> void:
	variante = "nidiata"
	velocita = 3.6
	danno = 12.0
	vita_massima = 35.0
	vita = vita_massima
	portata = 1.1
	balzo = true
	rampicante = false
	clip_giro = &"Crawl"
	posa = &"Idle_Quadruped"


## Si trascina avanti e indietro tra `punti` a `passo` m/s, fermandosi ogni tanto.
func vaga(punti: Array, passo := .35) -> void:
	_giro = punti
	_meta_giro = 0
	# In piedi il passo della clip è 0,7 m/s: più piano i piedi scivolerebbero.
	_passo_giro = maxf(passo, .62) if clip_giro == &"Walk" else passo
	_pausa = _rng.randf_range(.5, 2.5)
	_prossimo_verso = _rng.randf_range(1.5, 5.0)
	stato = VAGA
	suona_clip(&"Idle" if clip_giro == &"Walk" else &"Idle_Quadruped", .3)


## La scena prende il controllo (la creatura non pensa più da sola).
func guida(attiva: bool) -> void:
	stato = GUIDATA if attiva else INSEGUE
	if not attiva:
		suona_clip(&"Gallop", .2)


func suona_clip(clip: StringName, fusione := .2, velocita_clip := 1.0) -> void:
	if anim.has_animation(clip):
		anim.play(clip, fusione, velocita_clip)
	if _sagoma_alta:
		# Differito: spesso si arriva qui da un'area che scatta (zona), mentre la fisica è bloccata.
		_sagoma_alta.set_deferred("disabled", not clip in IN_PIEDI)


func e_viva() -> bool:
	return stato != MORTA


# --- Ciclo --------------------------------------------------------------------------------

func _physics_process(dt: float) -> void:
	if stato == MORTA or stato == GUIDATA or bersaglio == null:
		return
	_tempo += dt
	_ricarica_balzo = maxf(_ricarica_balzo - dt, 0.0)
	_immune = maxf(_immune - dt, 0.0)
	_aggiorna_superficie(dt)
	if not is_on_floor():
		velocity.y -= GRAVITA * dt
	else:
		velocity.y = -.5
	if stato in [ALLERTA, INSEGUE] and _nascosto():
		_inizia_cerca()
	match stato:
		DORME:
			_controllo -= dt
			if _controllo <= 0.0:
				_controllo = .25
				# Le creature "cieche" delle scene (vista 0: l'agguato del 29F) aspettano la loro scena.
				if _percepisce(.25):
					risveglia(true)
			velocity.x = 0.0
			velocity.z = 0.0
		ALLERTA:
			_gira_verso(bersaglio.global_position, dt, 5.0)
			velocity.x = 0.0
			velocity.z = 0.0
			if _tempo > 1.5:
				insegui()
		INSEGUE:
			_insegui(dt)
		ATTACCA:
			_attacca(dt)
		ALLA_PORTA:
			_alla_porta(dt)
		SFONDA:
			_sfonda(dt)
		SCALA:
			_fai_scala(dt)
		STORDITA:
			_stordita(dt)
		CERCA:
			_cerca(dt)
		VAGA:
			_vaga(dt)
			if attenta:
				_controllo -= dt
				if _controllo <= 0.0:
					_controllo = .25
					if _percepisce(.25):
						risveglia(true)
	_versi(dt)
	_frenata = maxf(_frenata - dt, 0.0)
	var da := global_position
	move_and_slide()
	_tieni_le_distanze()
	if ferite and superficie == PAVIMENTO and Vector2(velocity.x, velocity.z).length() > .3:
		ferite.scia(global_position)
	if stato == INSEGUE and livello and livello.attivo:
		# Spostamento vero del passo (scivolata compresa) contro quello voluto.
		var fatto := Vector2(global_position.x - da.x, global_position.z - da.z).length() / maxf(dt, .001)
		_bloccata = minf(_bloccata + dt, 3.0) if fatto < velocita * .3 else maxf(_bloccata - dt * 2.0, 0.0)
	else:
		_bloccata = 0.0


func _insegui(dt: float) -> void:
	if livello and not livello.attivo:
		# Durante documenti e morte del giocatore la creatura aspetta ringhiando.
		velocity.x = move_toward(velocity.x, 0.0, dt * 20.0)
		velocity.z = move_toward(velocity.z, 0.0, dt * 20.0)
		return
	var meta := _meta_caccia(dt)
	# Perso: arrivata dove l'aveva visto (e un po' oltre) senza ritrovarlo, lo cerca lì attorno. Prima
	# lo inseguiva per sempre sapendo dov'era, anche dietro i muri.
	if not _a_vista and _senza_vista > .8 and (_senza_vista > 25.0
			or Vector2(meta.x - global_position.x, meta.z - global_position.z).length() < 1.1
			and absf(meta.y - global_position.y) < 1.8):
		_inizia_cerca()
		return
	var distanza := global_position.distance_to(meta)
	# Il giocatore è salito o sceso di piano: prima l'imbocco della scala, poi le rampe.
	if absf(meta.y - global_position.y) > 1.8 and livello and livello.has_method("scala_verso"):
		var s: Dictionary = livello.scala_verso(self, meta)
		if not s.is_empty():
			var imbocco: Vector3 = s.percorso[0]
			if Vector2(imbocco.x - global_position.x, imbocco.z - global_position.z).length() < .9:
				_inizia_scala(s)
				return
			meta = imbocco
	# Una porta chiusa tra la creatura e il giocatore: niente salti né graffi attraverso l'anta.
	var separati: bool = porta != null and porta.blocca_mostri() and _dall_altra_parte(meta)
	if separati and global_position.distance_to(porta.global_position) < 3.2:
		stato = ALLA_PORTA
		_tempo = 0.0
		_urti = 0
		suona_clip(&"Swipe_Standing", .2)
		return
	if separati:
		distanza = INF
	var a_vista := _a_vista and distanza < 3.2 and _libero_fino(meta) and _a_terra()
	if salto_mortale and distanza < 3.0 and absf(meta.y - global_position.y) < 1.0 and a_vista \
			and _tragitto_libero(global_position.lerp(meta, .8)):
		_salta_addosso()
		return
	if distanza < portata and absf(meta.y - global_position.y) < 1.2 and a_vista:
		stato = ATTACCA
		_tempo = 0.0
		_colpo_dato = false
		# La Nidiata arriva con la corsa accelerata fino a 2,4x: il morso, a quella velocità, finiva
		# prima del colpo (a 0,5 s) e non faceva danno.
		if piccola:
			anim.speed_scale = 1.0
		# Le creature del deposito (con il balzo) da vicino a volte si alzano e graffiano.
		if balzo and _rng.randf() < .45:
			suona_clip(&"Swipe_Standing", .12, 1.1)
		else:
			suona_clip(&"Lunge", .12, 1.15)
		_suona("mostro_attacco")
		return
	if balzo and _a_vista and _ricarica_balzo <= 0.0 and distanza > 2.6 and distanza < 5.0 \
			and absf(meta.y - global_position.y) < .8 and _a_terra() and _libero_fino(meta) \
			and _tragitto_libero(meta + (global_position - meta).normalized() * 1.0):
		_balza(meta)
		return
	_ricalcolo -= dt
	if _ricalcolo <= 0.0:
		_ricalcolo = .25
		agente.target_position = meta
	var mappa := agente.get_navigation_map()
	var senza_nav := NavigationServer3D.map_get_iteration_id(mappa) == 0
	var prossimo := agente.get_next_path_position()
	if senza_nav or agente.is_navigation_finished() or prossimo.distance_to(global_position) < .05:
		# Fine del percorso: dritta al giocatore solo se non c'è un muro in mezzo (prima puntava
		# dritta anche da piantata, e finiva contro lo stipite).
		prossimo = meta if senza_nav or _libero_fino(meta) else global_position
	var dir := prossimo - global_position
	dir.y = 0.0
	if dir.length() > .01:
		dir = dir.normalized()
	_sfonda_se_porta(dt, dir)
	agente.velocity = dir * velocita
	var v := dir * velocita
	# L'evitamento tra creature ignora i muri: si usa la sua velocità solo se non porta fuori dalla
	# navigazione (contro uno stipite) e non fa tornare indietro. Nei vani stretti le creature si
	# sovrappongono un attimo invece di incastrarsi a vicenda.
	if not senza_nav and _velocita_sicura.length() > .1 and _velocita_sicura.normalized().dot(dir) > .25:
		var dove := global_position + _velocita_sicura * .3
		var su_nav := NavigationServer3D.map_get_closest_point(mappa, dove)
		if Vector2(su_nav.x - dove.x, su_nav.z - dove.z).length() < .06:
			v = _velocita_sicura
	# Mentre si butta giù a quattro zampe o riprende l'equilibrio dopo un salto corre più piano.
	if _frenata > 0.0:
		v *= .35
	if _scarto.length_squared() > .01:
		v += _scarto
		_scarto = _scarto.move_toward(Vector3.ZERO, dt * 16.0)
	velocity.x = v.x
	velocity.z = v.z
	# Piantata comunque (calca nel vano, spigolo di un mobile): scivola lungo il percorso. Il punto sta
	# sulla navigazione, lontano dai muri quanto l'erosione, quindi la capsula non ci entra.
	if _bloccata > .45 and not senza_nav:
		_scivola_verso(NavigationServer3D.map_get_closest_point(mappa, prossimo), dt)
	_gira_verso(global_position + dir, dt, 8.0)
	anim.speed_scale = clampf(maxf(Vector2(velocity.x, velocity.z).length(), velocita * .6) / _passo_galoppo, .6, _galoppo_max)


## Il corpo della creatura non si scontra con il giocatore (i colpi vanno alla sagoma): gli arrivava
## addosso, o il giocatore ci camminava dentro, e la testa del modello finiva nella telecamera. La
## creatura spariva e intanto colpiva. Si tiene a un braccio: si scosta lei e, se ha un muro dietro,
## scosta il giocatore.
func _tieni_le_distanze() -> void:
	if bersaglio == null or not stato in [ALLERTA, INSEGUE, ATTACCA, STORDITA, CERCA, ALLA_PORTA, SFONDA]:
		return
	if absf(global_position.y - bersaglio.global_position.y) > 1.5:
		return
	var via := global_position - bersaglio.global_position
	via.y = 0.0
	var d := via.length()
	if d >= _distanza_minima:
		return
	var dir := via / d if d > .01 else Vector3(-sin(rotation.y), 0, -cos(rotation.y))
	var manca := _distanza_minima - d
	var urto := move_and_collide(dir * manca)
	var resta := urto.get_remainder().length() if urto else 0.0
	if resta > .02 and bersaglio is CharacterBody3D:
		(bersaglio as CharacterBody3D).move_and_collide(-dir * resta)


## Sposta la creatura verso `punto` (sulla navigazione) senza passare per gli urti.
## La navigazione ha dato un percorso (senza regione cotta è vuoto: allora si va dritti).
func _ha_percorso() -> bool:
	return not agente.get_current_navigation_path().is_empty()


## Niente muri, mobili né porte chiuse sul tragitto del corpo intero (capsula) da qui ad `a`: i salti
## spostano il corpo di peso e non devono passare attraverso uno stipite.
func _tragitto_libero(a: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = RAGGIO + .06
	capsula.height = 1.2
	q.shape = capsula
	q.collision_mask = maschera_mondo | L_PORTE
	q.exclude = [get_rid()]
	q.transform = Transform3D(Basis(), global_position + Vector3(0, .75, 0))
	q.motion = Vector3(a.x - global_position.x, 0, a.z - global_position.z)
	var esito := get_world_3d().direct_space_state.cast_motion(q)
	return esito.is_empty() or esito[0] >= .999


func _scivola_verso(punto: Vector3, dt: float) -> void:
	var passo := punto - global_position
	passo.y = 0.0
	var l := passo.length()
	if l < .02:
		return
	# Con le collisioni: prima si spostava di peso e tagliava stipiti e spigoli, dentro il muro.
	move_and_collide(passo / l * minf(l, velocita * .55 * dt))


func _vaga(dt: float) -> void:
	if _giro.is_empty():
		return
	if _pausa > 0.0:
		_pausa -= dt
		velocity.x = move_toward(velocity.x, 0.0, dt * 4.0)
		velocity.z = move_toward(velocity.z, 0.0, dt * 4.0)
		if _pausa <= 0.0:
			suona_clip(clip_giro, .4, 1.0)
		return
	var meta: Vector3 = _giro[_meta_giro]
	var dir := meta - global_position
	dir.y = 0.0
	var arrivata := dir.length() < .35
	if giro_navigato and not arrivata:
		if not agente.target_position.is_equal_approx(meta):
			agente.target_position = meta
		var prossimo := agente.get_next_path_position()
		# Il percorso finisce prima del punto (dentro un mobile, oltre un muro): tappa raggiunta. Prima
		# tirava dritta verso il punto e restava a spingere contro il muro.
		if agente.is_navigation_finished() and _ha_percorso():
			arrivata = true
		elif prossimo.distance_to(global_position) > .05:
			dir = prossimo - global_position
			dir.y = 0.0
	if arrivata:
		_meta_giro = (_meta_giro + 1) % _giro.size()
		_pausa = _rng.randf_range(1.5, 4.5)
		suona_clip(&"Idle" if clip_giro == &"Walk" else &"Idle_Quadruped", .5)
		if _rng.randf() < .4:
			_suona("mostro_ringhio")
		return
	dir = dir.normalized()
	velocity.x = dir.x * _passo_giro
	velocity.z = dir.z * _passo_giro
	_gira_verso(global_position + dir, dt, 2.5)
	anim.speed_scale = clampf(_passo_giro / (.7 if clip_giro == &"Walk" else _passo_strisciata), .8, 2.2)


func _attacca(dt: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, dt * 25.0)
	velocity.z = move_toward(velocity.z, 0.0, dt * 25.0)
	_gira_verso(bersaglio.global_position, dt, 7.0)
	# La graffiata dell'affondo cade verso il 45% della clip.
	if not _colpo_dato and _tempo > .5:
		_colpo_dato = true
		var verso := bersaglio.global_position - global_position
		verso.y = 0.0
		var avanti := Vector3(sin(rotation.y), 0, cos(rotation.y))
		if verso.length() < portata + .7 and avanti.dot(verso.normalized()) > .35 and livello.attivo \
				and not _irraggiungibile() and is_visible_in_tree() and _libero_fino(bersaglio.global_position):
			livello.vita.ferisci(danno, global_position + Vector3(0, 1.2, 0))
			_suona("mostro_colpo")


func _alla_porta(dt: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	_gira_verso(porta.global_position, dt, 6.0)
	if not porta.blocca_mostri():
		insegui()
		return
	if _tempo > .55 and _urti == 0 or _tempo > 1.25:
		_tempo = 0.0 if _urti > 0 else .56
		_urti += 1
		porta.urto(1.0)
		if _urti % 2 == 0:
			suona_clip(&"Swipe_Standing", .15)
		if _rng.randf() < .35:
			_suona("mostro_ringhio")


## Inseguendo, una porta chiusa davanti (entro un metro e mezzo) viene sfondata. Non vale per la
## porta sorvegliata dalla fuga (`porta`), che resta il muro della scena.
func _sfonda_se_porta(dt: float, dir: Vector3) -> void:
	_cerca_porta -= dt
	if _cerca_porta > 0.0 or dir.length() < .1:
		return
	_cerca_porta = .3
	var spazio := get_world_3d().direct_space_state
	var da := global_position + Vector3(0, 1.0, 0)
	_raggio_porta.from = da
	_raggio_porta.to = da + dir * 1.5
	_raggio_porta.collision_mask = L_PORTE
	var colpo := spazio.intersect_ray(_raggio_porta)
	var collider: Object = colpo.collider if not colpo.is_empty() else null
	var di_lato := false
	# Ferma accanto a un'anta (arrivata di sbieco, o con l'anta chiusa addosso): il raggio dritto non
	# la trova, la cerca attorno, ma solo davanti (non sfonda le porte a fianco nel corridoio).
	if collider == null and _bloccata > .3:
		_cerchio_porte.transform = Transform3D(Basis(), da)
		for vicina in spazio.intersect_shape(_cerchio_porte, 4):
			var corpo := vicina.collider as Node3D
			if corpo and (corpo.global_position - global_position).dot(dir) > -.2:
				collider = corpo
				di_lato = true
				break
	if collider == null:
		return
	var nodo: Node = collider as Node
	while nodo and not nodo.has_method("colpo_mostro"):
		nodo = nodo.get_parent()
	if nodo == null or nodo == porta:
		return
	if di_lato and (nodo.get("statica") or nodo.get("tagliafuoco")):
		return
	if nodo.get("statica") or nodo.get("tagliafuoco"):
		# Regge: un colpo e via, la navigazione la gira attorno.
		nodo.colpo_mostro(global_position)
		_bloccata = 0.0
		return
	if not nodo.blocca_mostri():
		return
	# Una porta normale: si ferma e la prende a spallate finché non salta.
	_porta_sfondo = nodo as Node3D
	stato = SFONDA
	_spallata = .4
	_urti = 0
	velocity.x = 0.0
	velocity.z = 0.0
	_suona("mostro_urlo", 1.0)


func _inizia_scala(s: Dictionary) -> void:
	stato = SCALA
	_scala = {"percorso": s.percorso, "fatti": 0.0, "piano": s.piano}
	a_terra_subito()
	suona_clip(&"Gallop", .2)
	_suona("mostro_urlo", 2.0)


## Su per (o giù per) le rampe a passo di corsa, lungo il percorso dato dal livello.
func _fai_scala(dt: float) -> void:
	velocity = Vector3.ZERO
	var percorso: PackedVector3Array = _scala.percorso
	_scala.fatti += velocita * .85 * dt
	var resta: float = _scala.fatti
	for i in percorso.size() - 1:
		var tratto := percorso[i + 1] - percorso[i]
		if resta <= tratto.length():
			global_position = percorso[i] + tratto.normalized() * resta
			_gira_verso(global_position + Vector3(tratto.x, 0, tratto.z), dt, 10.0)
			anim.speed_scale = clampf(velocita / _passo_galoppo, .8, maxf(1.4, _galoppo_max))
			return
		resta -= tratto.length()
	global_position = percorso[percorso.size() - 1]
	if livello and livello.has_method("arrivata_al_piano"):
		livello.arrivata_al_piano(self, _scala.piano)
	_scala = {}
	stato = INSEGUE
	_ricalcolo = 0.0
	suona_clip(&"Gallop", .2)


## Spallate e graffi contro la porta, uno ogni tre quarti di secondo; quando salta riprende la corsa.
func _sfonda(dt: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, dt * 25.0)
	velocity.z = move_toward(velocity.z, 0.0, dt * 25.0)
	if _porta_sfondo == null or not is_instance_valid(_porta_sfondo) or not _porta_sfondo.blocca_mostri():
		_porta_sfondo = null
		insegui()
		return
	var centro: Vector3 = _porta_sfondo.global_transform * Vector3(_porta_sfondo.larghezza * .5, 0, 0)
	_gira_verso(centro, dt, 8.0)
	# Un passo indietro dall'anta: braccia e testa delle spallate non devono passarci attraverso.
	var n: Vector3 = _porta_sfondo.normale_chiusa()
	var lato := (global_position - centro).dot(n)
	if absf(lato) < .95:
		velocity += n * signf(lato if absf(lato) > .01 else 1.0) * 1.6
	_spallata -= dt
	if _spallata > 0.0:
		return
	_spallata = _rng.randf_range(.65, .85)
	_urti += 1
	suona_clip(&"Swipe_Standing", .08, 1.6)
	_suona("mostro_urlo" if _rng.randf() < .45 else "mostro_ringhio", 1.0)
	if _porta_sfondo.colpo_mostro(global_position):
		_porta_sfondo = null
		_suona("mostro_urlo", 3.0)
		insegui()


func _nascosto() -> bool:
	if _irraggiungibile():
		return true
	return bersaglio != null and bersaglio.get("nascosto") == true and not bersaglio.get("visto_nascondersi")


## Dove va inseguendo. Lo vede (o lo sente correre vicino): dritta su di lui. Non lo vede più: per un
## attimo ancora su di lui (dietro un mobile, uno spigolo), poi dove l'ha visto l'ultima volta e un po'
## più in là nella direzione in cui correva. Le cacce a copione (`ostinata`) sanno sempre dov'è.
func _meta_caccia(dt: float) -> Vector3:
	var vero := bersaglio.global_position
	if ostinata:
		_ultima_vista = vero
		_senza_vista = 0.0
		_a_vista = true
		return vero
	_occhiata -= dt
	if _occhiata <= 0.0:
		_occhiata = .15
		_a_vista = _vede_giocatore() or _sente_passi()
		if _a_vista:
			_ultima_vista = vero
			_vel_vista = Vector3(bersaglio.velocity.x, 0, bersaglio.velocity.z)
			_senza_vista = 0.0
	if _a_vista:
		return vero
	_senza_vista += dt
	if _ultima_vista == Vector3.INF:
		_ultima_vista = global_position
	if _senza_vista < .35:
		return vero
	var previsto := _ultima_vista + _vel_vista * minf(_senza_vista, 1.4)
	var mappa := agente.get_navigation_map()
	if NavigationServer3D.map_get_iteration_id(mappa) != 0 and absf(previsto.y - global_position.y) < 1.8:
		previsto = NavigationServer3D.map_get_closest_point(mappa, previsto)
	return previsto


## Il giocatore è sparito (nascosto, perso di vista, nell'altra epoca): punti da annusare attorno a dove
## l'ha visto l'ultima volta (non dove è adesso: non lo sa).
func _inizia_cerca() -> void:
	stato = CERCA
	_tempo = 0.0
	_durata_cerca = 0.0
	_pausa = 0.0
	_punti_cerca.clear()
	var centro := bersaglio.global_position if _ultima_vista == Vector3.INF else _ultima_vista
	_ultima_vista = Vector3.INF
	_a_vista = false
	for i in 3:
		var a := _rng.randf() * TAU
		_punti_cerca.append(centro + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(1.2, 3.5))
	_punti_cerca.push_front(centro + (global_position - centro).normalized() * 1.4)
	_cauta = false
	_per_rumore = false
	_verso_rumore = false
	_limite_cerca = 14.0
	suona_clip(&"Walk", .3)
	_suona("mostro_ringhio")


## Barcolla all'indietro (la spinta si smorza), si riprende a quattro zampe e torna a inseguire.
func _stordita(dt: float) -> void:
	_spinta = _spinta.move_toward(Vector3.ZERO, dt * 7.0)
	velocity.x = _spinta.x
	velocity.z = _spinta.z
	if _tempo > .3 and StringName(anim.current_animation) in [&"Death_Standing", &"Death_Quadruped"]:
		suona_clip(&"Idle_Quadruped", .35)
	if _tempo > _durata_stordita:
		_immune = IMMUNE_STORDITA
		insegui()


func _cerca(dt: float) -> void:
	_durata_cerca += dt
	_controllo -= dt
	if _controllo <= 0.0:
		_controllo = .25
		if _percepisce(.25, true):
			risveglia(true)
			return
	if _punti_cerca.is_empty() or _durata_cerca > _limite_cerca:
		# Niente: torna al suo giro, o si rimette a riposo dov'è.
		_per_rumore = false
		_verso_rumore = false
		if not _giro.is_empty():
			vaga(_giro, _passo_giro)
		else:
			stato = DORME
			suona_clip(posa, .4)
		return
	if _pausa > 0.0:
		_pausa -= dt
		velocity.x = move_toward(velocity.x, 0.0, dt * 8.0)
		velocity.z = move_toward(velocity.z, 0.0, dt * 8.0)
		if _pausa <= 0.0:
			var lontano := _verso_rumore and not _cauta and global_position.distance_to(_punti_cerca[0]) > 4.0
			suona_clip(&"Run" if lontano or piccola else &"Walk", .3)
		return
	var meta: Vector3 = _punti_cerca[0]
	if not agente.target_position.is_equal_approx(meta):
		agente.target_position = meta
	var prossimo := agente.get_next_path_position()
	var fine_percorso := agente.is_navigation_finished() and _ha_percorso()
	if not fine_percorso and (agente.is_navigation_finished() or prossimo.distance_to(global_position) < .05):
		prossimo = meta
	var dir := prossimo - global_position
	dir.y = 0.0
	var resta := Vector2(meta.x - global_position.x, meta.z - global_position.z).length()
	# Fin dove arriva il percorso (il punto può stare oltre un muro): basta così, niente spinte nel muro.
	if fine_percorso:
		resta = 0.0
	var scaduto := _durata_cerca > (_scadenza_punto if _per_rumore else 4.0 * (5 - _punti_cerca.size()))
	if resta < .5 or scaduto:
		_punti_cerca.pop_front()
		_pausa = _rng.randf_range(1.2, 2.4) if not _verso_rumore else _rng.randf_range(2.0, 3.2)
		_verso_rumore = false
		_scadenza_punto = _durata_cerca + _pausa + 5.0
		# Arrivata dove è nato il rumore: si ferma, si guarda attorno e a volte urla.
		if _per_rumore and _rng.randf() < .35:
			suona_clip(&"Roar_Standing", .3)
			_suona("mostro_urlo", -3.0)
		else:
			suona_clip(&"Idle", .3)
		if _rng.randf() < .5:
			_suona("mostro_ringhio")
		return
	dir = dir.normalized()
	# Verso un rumore lontano corre in piedi; a pochi metri rallenta e cammina.
	var passo := 1.7
	if _verso_rumore:
		var corre := resta > 3.0 and not _cauta
		passo = _passo_corsa * .95 if corre else .95
		var clip := &"Run" if corre or piccola else &"Walk"
		if anim.current_animation != clip and not StringName(anim.current_animation) in [&"Rise"]:
			suona_clip(clip, .35)
	velocity.x = dir.x * passo
	velocity.z = dir.z * passo
	_gira_verso(global_position + dir, dt, 4.0 if not _verso_rumore else 6.0)
	if piccola:
		# La Nidiata cerca trotterellando: la sua camminata è un passo lento da agguato.
		anim.speed_scale = clampf(passo / _passo_corsa, .45, _galoppo_max)
	else:
		anim.speed_scale = .95 if anim.current_animation == &"Run" else (1.35 if _verso_rumore else 1.0)


func _salta_addosso() -> void:
	stato = ATTACCA
	_tempo = 0.0
	_colpo_dato = true
	velocity = Vector3.ZERO
	# La clip del balzo senza l'avanzamento dell'osso root: lo spostamento lo fa il tween. Con il Pounce
	# i due si sommavano e il modello finiva oltre il giocatore, dentro la telecamera.
	suona_clip(&"Volo" if anim.has_animation(&"Volo") else &"Pounce", .1, 1.2)
	_suona("mostro_urlo")
	var meta := bersaglio.global_position
	var arrivo := meta + _in_piano(global_position - meta).normalized() * _distanza_minima
	arrivo.y = global_position.y
	var tw := create_tween()
	tw.tween_property(self, "global_position", arrivo, .35).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void:
		if livello.attivo and is_visible_in_tree():
			livello.vita.uccidi(global_position + Vector3(0, 1.2, 0)))


## Balzo da 3–5 m (Pounce): atterra a un metro dal giocatore; la graffiata la dà _attacca a metà clip.
func _balza(meta: Vector3) -> void:
	stato = ATTACCA
	_tempo = 0.0
	_colpo_dato = false
	_ricarica_balzo = _rng.randf_range(3.5, 6.0)
	velocity = Vector3.ZERO
	if piccola:
		anim.speed_scale = 1.0
	_gira_verso(meta, 1.0, 1.0)
	suona_clip(&"Volo" if anim.has_animation(&"Volo") else &"Pounce", .1, 1.1)
	_suona("mostro_urlo", -3.0)
	var arrivo := meta + _in_piano(global_position - meta).normalized() * _distanza_minima
	arrivo.y = global_position.y
	var tw := create_tween()
	tw.tween_interval(.12)
	tw.tween_property(self, "global_position", arrivo, .42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


static func _in_piano(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


## Il giocatore è fuori dalla portata della creatura (nel deposito: nell'altra epoca).
## Per i sensi vale come nascosto: la creatura lo perde e va ad annusare dove è sparito.
func _irraggiungibile() -> bool:
	return livello != null and livello.has_method("fuori_portata") and livello.fuori_portata(self)


func _clip_finita(clip: StringName) -> void:
	match clip:
		&"Lunge", &"Pounce", &"Volo", &"Swipe_Standing":
			if stato == ATTACCA:
				insegui()
			elif stato == ALLA_PORTA:
				suona_clip(&"Idle", .2)
			elif stato == SFONDA:
				suona_clip(&"Idle_Quadruped", .15)
		&"Drop":
			if stato == INSEGUE:
				suona_clip(&"Gallop", .15)
		&"Roar_Standing":
			if stato in [VAGA, CERCA]:
				suona_clip(&"Idle", .3)
		&"Roar_Quadruped":
			if stato == VAGA:
				suona_clip(&"Idle_Quadruped", .3)


## Versi da sveglia: in giro e cercando ringhia e ogni tanto si ferma e urla; inseguendo urla spesso.
func _versi(dt: float) -> void:
	if stato in [DORME, MORTA, GUIDATA, ALLERTA]:
		return
	_prossimo_verso -= dt
	if _prossimo_verso > 0.0:
		return
	match stato:
		INSEGUE, SFONDA, ATTACCA:
			_prossimo_verso = _rng.randf_range(1.6, 3.4)
			_suona("mostro_urlo" if _rng.randf() < .6 else "mostro_ringhio", _rng.randf_range(-1.0, 3.0))
		VAGA:
			_prossimo_verso = _rng.randf_range(4.5, 9.0)
			if _pausa > .8 and _rng.randf() < .6:
				# Ferma: alza la testa e urla.
				suona_clip(&"Roar_Standing" if clip_giro == &"Walk" else &"Roar_Quadruped", .25)
				_suona("mostro_urlo", -2.0)
			else:
				_suona("mostro_ringhio" if _rng.randf() < .7 else "mostro_urlo", -5.0)
		CERCA:
			_prossimo_verso = _rng.randf_range(2.5, 5.0)
			_suona("mostro_ringhio" if _rng.randf() < .55 else "mostro_urlo", -2.0)


# --- Sensi ---------------------------------------------------------------------------------

## Vero se la creatura si accorge del giocatore in questo controllo (ogni `passo_t` secondi).
## Senza `sospettosa`: subito, appena lo vede o lo sente. Con: il sospetto sale e cala (vedi sopra).
## `cercando`: è già in allerta (CERCA): il sospetto sale più in fretta.
func _percepisce(passo_t: float, cercando := false) -> bool:
	var sente := vista > 0.0 and (_per_rumore or not cercando) and _sente_passi()
	if not sospettosa:
		return _vede_giocatore() or sente
	# Scene guidate, documenti aperti: il sospetto resta dov'è.
	if livello and not livello.attivo:
		return false
	if _vede_giocatore():
		var d := global_position.distance_to(bersaglio.global_position)
		if d < 2.0:
			sospetto = 1.0
		else:
			# Da vicino in un attimo, da lontano molto piano (col quadrato della distanza).
			var rapidita := 8.0 / maxf(d * d, 2.0)
			if bersaglio.get("accovacciato") == true:
				rapidita *= .5
			var torcia: bool = bersaglio.get("torcia") != null and bersaglio.torcia.visible
			if torcia:
				rapidita *= 1.8
			var passo := Vector2(bersaglio.velocity.x, bersaglio.velocity.z).length()
			rapidita *= .65 if passo < .3 else (1.5 if passo > 5.0 else 1.0)
			if cercando:
				rapidita *= 1.5
			sospetto = minf(sospetto + rapidita * passo_t, 1.0)
	elif sente:
		sospetto = minf(sospetto + .4, 1.0)
	else:
		sospetto = maxf(sospetto - passo_t * .12, 0.0)
		return false
	if sospetto >= 1.0:
		return true
	# A metà: si gira e va a vedere, al passo, dove l'ha visto (o sentito).
	if sospetto >= .45 and not (stato == CERCA and _verso_rumore):
		indaga(bersaglio.global_position, false)
		_suona("mostro_ringhio", -2.0)
	return false


func _vede_giocatore() -> bool:
	if _nascosto() or not _stesso_piano():
		return false
	var basso: bool = bersaglio.get("accovacciato") == true
	var occhio := bersaglio.global_position + Vector3(0, .9 if basso else 1.5, 0)
	var testa := global_position + Vector3(0, .4 if piccola else 1.0, 0)
	var d := testa.distance_to(occhio)
	# A un passo lo sente comunque (odore, respiro), anche alle spalle.
	if d < 1.2:
		return true
	# Vista vera: un cono davanti agli occhi. Calma guarda dove va (75°, le sospettose 70°); a caccia si
	# guarda attorno (110°); da vicino lo coglie con la coda dell'occhio, ma non dritto alle spalle.
	var cono := 70.0 if sospettosa else 75.0
	if stato in [ALLERTA, INSEGUE, ATTACCA, SFONDA, ALLA_PORTA, SCALA]:
		cono = 110.0
	if d < (1.6 if basso else 3.0):
		cono = maxf(cono, 125.0)
	var avanti := Vector3(sin(rotation.y), 0, cos(rotation.y))
	var verso := occhio - testa
	verso.y = 0.0
	if verso.length() > .1 and avanti.dot(verso.normalized()) < cos(deg_to_rad(cono)):
		return false
	# Distanza: accovacciato a metà; al buio (torcia spenta) da poco più di metà; con la torcia puntata
	# addosso lo nota da più lontano.
	var portata_vista := vista * (.5 if basso else 1.0)
	var torcia: bool = bersaglio.get("torcia") != null and bersaglio.torcia.visible
	if not torcia:
		portata_vista *= .55
	elif bersaglio.get("occhio") != null:
		var verso_me := (testa - (bersaglio.occhio as Node3D).global_position).normalized()
		if (-(bersaglio.occhio as Node3D).global_basis.z).dot(verso_me) > cos(deg_to_rad(22.0)):
			portata_vista *= 1.4
	if d > portata_vista and d >= (1.6 if basso else 3.0):
		return false
	# Deve vederlo davvero: testa o petto, niente muri, mobili o porte in mezzo.
	var spazio := get_world_3d().direct_space_state
	_raggio.from = testa
	_raggio.to = occhio
	if spazio.intersect_ray(_raggio).is_empty():
		return true
	_raggio.to = bersaglio.global_position + Vector3(0, .6 if basso else 1.0, 0)
	return spazio.intersect_ray(_raggio).is_empty()


## I passi del giocatore: correndo si sentono a 7 m, camminando a 3; accovacciato niente. Solo sullo
## stesso piano (prima si sentivano attraverso il solaio: correndo al 31 si svegliavano quelle del 30) e
## attraverso un muro o una porta chiusa solo a metà distanza.
func _sente_passi() -> bool:
	if bersaglio == null or bersaglio.get("accovacciato") == true or not _stesso_piano():
		return false
	var passo := Vector2(bersaglio.velocity.x, bersaglio.velocity.z).length()
	if passo < .5 or not bersaglio.is_on_floor():
		return false
	var raggio := 7.0 if passo > 5.0 else 3.0
	var d := global_position.distance_to(bersaglio.global_position)
	if d >= raggio or _nascosto():
		return false
	if d > raggio * .5:
		_raggio.from = global_position + Vector3(0, 1.0, 0)
		_raggio.to = bersaglio.global_position + Vector3(0, .3, 0)
		if not get_world_3d().direct_space_state.intersect_ray(_raggio).is_empty():
			return false
	return true


## Il giocatore cammina sullo stesso piano della creatura (sulle rampe delle scale vale fino a metà).
func _stesso_piano() -> bool:
	return bersaglio != null and absf(bersaglio.global_position.y - global_position.y) < 1.8


## Niente muri né porte chiuse tra il petto della creatura e quello del giocatore.
func _libero_fino(meta: Vector3) -> bool:
	_raggio.from = global_position + Vector3(0, .9, 0)
	_raggio.to = meta + Vector3(0, 1.0, 0)
	return get_world_3d().direct_space_state.intersect_ray(_raggio).is_empty()


## Vero se il giocatore sta dall'altra parte della porta rispetto alla creatura.
func _dall_altra_parte(meta: Vector3) -> bool:
	var normale: Vector3 = porta.normale_chiusa()
	var mio := (global_position - porta.global_position).dot(normale)
	var suo := (meta - porta.global_position).dot(normale)
	return signf(mio) != signf(suo)


func _gira_verso(punto: Vector3, dt: float, rapidita: float) -> void:
	var dir := punto - global_position
	if Vector2(dir.x, dir.z).length() < .05:
		return
	var voluto := atan2(dir.x, dir.z)
	rotation.y = lerp_angle(rotation.y, voluto, clampf(dt * rapidita, 0.0, 1.0))


func _suona(nome: String, db := 0.0) -> void:
	if livello and livello.suoni:
		livello.suoni.suona(nome, _centro(), db)


## Dove sta davvero il corpo (sul soffitto, sulla parete o a terra).
func _centro() -> Vector3:
	return supporto.global_transform * Vector3(0, .3 if piccola else .7, 0) if supporto else global_position + Vector3(0, 1.0, 0)


func _vicino_alla_testa(punto: Vector3) -> bool:
	var sk := modello.find_children("*", "Skeleton3D", true, false)
	if sk.is_empty():
		return false
	var s := sk[0] as Skeleton3D
	var i := s.find_bone("head")
	return i >= 0 and punto.distance_to(s.global_transform * s.get_bone_global_pose(i).origin) < .26


# --- Pareti e soffitto ------------------------------------------------------------------------

## Il modello è a terra (e non sta passando altrove): si può attaccare.
func _a_terra() -> bool:
	return supporto == null or (superficie == PAVIMENTO and _passaggio.is_empty() and supporto.position.length() < .3)


## Il modello subito sulla superficie `tipo` con la posa `meta` (scene: l'orda già in corsa sui muri).
func posa_subito(meta: Transform3D, tipo: int) -> void:
	_passaggio = {}
	superficie = tipo
	if supporto:
		supporto.transform = meta


## Il modello torna di colpo a terra (scene, checkpoint): nessun passaggio in corso.
func a_terra_subito() -> void:
	_passaggio = {}
	superficie = PAVIMENTO
	if supporto:
		supporto.transform = Transform3D.IDENTITY
	if modello:
		modello.position = Vector3.ZERO


## Dove vuole correre: pareti e soffitto solo inseguendo, di corsa e non troppo vicino al giocatore.
## Cambiare superficie è un fatto, non un tic: si decide ogni 6–11 s e più spesso si resta dove si è.
func _scegli_superficie(dt: float) -> int:
	var giu := not rampicante or stato != INSEGUE or _frenata > 0.0
	if not giu and bersaglio and global_position.distance_to(bersaglio.global_position) < 4.5:
		giu = true
	# Rallentata (calca, spigolo, porta): lassù non si sta piano.
	if not giu and _bloccata > .25:
		giu = true
	if giu:
		# Fatta scendere per forza da lassù: non risale appena può, resta a terra qualche secondo.
		if superficie != PAVIMENTO:
			_a_terra_per = _rng.randf_range(3.5, 6.0)
		return PAVIMENTO
	if _a_terra_per > 0.0:
		_a_terra_per -= dt
		return PAVIMENTO
	_prossima_scelta -= dt
	if _prossima_scelta <= 0.0:
		_prossima_scelta = _rng.randf_range(6.0, 11.0)
		var r := _rng.randf()
		if superficie == PAVIMENTO:
			_voluta = PARETE if r < .3 else (SOFFITTO if r < .5 else PAVIMENTO)
		elif r < .6:
			_voluta = superficie
		else:
			_voluta = PAVIMENTO if r < .85 else (SOFFITTO if superficie == PARETE else PARETE)
	return _voluta


func _aggiorna_superficie(dt: float) -> void:
	if supporto == null:
		return
	var voluta := _scegli_superficie(dt)
	var meta := Transform3D.IDENTITY
	var tipo := PAVIMENTO
	if voluta == PAVIMENTO and superficie == SOFFITTO and _passaggio.is_empty():
		# Dal soffitto a terra si scende dal muro, se c'è (sennò ci si lascia cadere).
		var muro: Variant = _posa_parete()
		if muro != null:
			meta = muro
			tipo = PARETE
	elif voluta != PAVIMENTO:
		var parete: Variant = _posa_parete()
		var h := _altezza_soffitto()
		var soffitto_ok := h >= 1.9 and h < 4.2
		# Al soffitto si arriva solo dal muro (su per il muro, poi giro sullo spigolo).
		if voluta == SOFFITTO and superficie != PAVIMENTO and soffitto_ok:
			meta = Transform3D(Basis(Vector3(0, 0, 1), PI), Vector3(0, h, 0))
			tipo = SOFFITTO
		elif parete != null and not (superficie == SOFFITTO and soffitto_ok and voluta == SOFFITTO):
			meta = parete
			tipo = PARETE
		elif superficie == SOFFITTO and soffitto_ok:
			meta = Transform3D(Basis(Vector3(0, 0, 1), PI), Vector3(0, h, 0))
			tipo = SOFFITTO
	# Un vano di porta, una trave, un buco nel soffitto: per un attimo l'appoggio manca. Ci si passa
	# sopra di slancio, sulla stessa posa, invece di scendere e risalire subito dopo.
	if voluta != PAVIMENTO and superficie != PAVIMENTO and tipo != superficie and tipo != voluta \
			and _passaggio.is_empty():
		_senza_appoggio += dt
		if _senza_appoggio < .4:
			tipo = superficie
			meta = _ultima_posa
	else:
		_senza_appoggio = 0.0
	if tipo != PAVIMENTO:
		_ultima_posa = meta
	if tipo == PARETE:
		_normale_parete = (global_basis * meta.basis.y).normalized()
	elif superficie == PAVIMENTO and _passaggio.is_empty():
		_normale_parete = Vector3.ZERO
	if tipo == PAVIMENTO:
		meta.origin += _scosta_dai_muri(dt)
	porta_supporto(meta, tipo, dt)
	# Artigli e scricchiolii mentre corre lassù.
	if superficie != PAVIMENTO and Vector2(velocity.x, velocity.z).length() > .3:
		_rumore_superficie -= dt
		if _rumore_superficie <= 0.0:
			_rumore_superficie = _rng.randf_range(.45, 1.0)
			_suona("mostro_artigli" if _rng.randf() < .55 else "mostro_scricchiolio", -5.0)


## Il corpo che si muove è una capsula stretta (0,24 m), il modello è largo e lungo (1,4 m a quattro
## zampe, braccia larghe al galoppo): vicino a un muro mani, spalle, testa e coda ci entravano. Raggi di
## lato (fino alle mani), davanti (testa), dietro (coda) e in diagonale, a tre altezze, ogni decimo di
## secondo: il modello si scosta dal muro (o dalla porta chiusa) quanto serve, nello spazio del corpo,
## di lato fino a 0,4 m e avanti/indietro fino a 0,45. Con muri da tutti e due i lati (porte, varchi)
## il modello si stringe di fianco fino al 30% mentre passa. Correndo si controlla 25 volte al secondo.
const SONDE := [[Vector3(1, 0, 0), .62], [Vector3(-1, 0, 0), .62], [Vector3(0, 0, 1), .95], [Vector3(0, 0, -1), .8],
		[Vector3(.55, 0, .83), .85], [Vector3(-.55, 0, .83), .85], [Vector3(.6, 0, -.8), .62], [Vector3(-.6, 0, -.8), .62]]
var _scosta := Vector3.ZERO
var _scosta_voluto := Vector3.ZERO
var _prossimo_scosta := 0.0
var _q_scosta := PhysicsRayQueryParameters3D.new()
var _stretta := 1.0
var _stretta_voluta := 1.0
func _scosta_dai_muri(dt: float) -> Vector3:
	_prossimo_scosta -= dt
	if _prossimo_scosta <= 0.0 and stato != MORTA:
		# Correndo si controlla più spesso: a 4,8 m/s in un decimo di secondo si è già dentro la porta.
		_prossimo_scosta = .1 if Vector2(velocity.x, velocity.z).length() < 2.0 else .04
		var spinta := Vector3.ZERO
		var destra := 0.0
		var sinistra := 0.0
		var spazio := get_world_3d().direct_space_state
		_q_scosta.collision_mask = maschera_mondo | L_PORTE
		_q_scosta.exclude = _q_superficie.exclude
		for h in [.25, .6, .95]:
			var da := global_position + Vector3(0, h, 0)
			for sonda in SONDE:
				var dir_locale: Vector3 = sonda[0]
				var lungo: float = sonda[1]
				var dir := global_basis * dir_locale
				_q_scosta.from = da
				_q_scosta.to = da + dir * lungo
				var colpo := spazio.intersect_ray(_q_scosta)
				if colpo.is_empty():
					continue
				var entra := lungo - da.distance_to(colpo.position)
				# Il più profondo per asse vince (più sonde sullo stesso muro non si sommano).
				var via := -dir_locale * entra
				spinta.x = via.x if absf(via.x) > absf(spinta.x) else spinta.x
				spinta.z = via.z if absf(via.z) > absf(spinta.z) else spinta.z
				if dir_locale.z == 0.0:
					if dir_locale.x > 0.0:
						destra = maxf(destra, entra)
					else:
						sinistra = maxf(sinistra, entra)
		# Muri dai due lati: niente spinta di lato (si sposterebbe dentro l'altro), si stringe.
		if destra > 0.0 and sinistra > 0.0:
			spinta.x = (sinistra - destra) * .5
			_stretta_voluta = clampf(1.0 - (destra + sinistra) * .6, .7, 1.0)
		else:
			_stretta_voluta = 1.0
		_scosta_voluto = Vector3(clampf(spinta.x, -.4, .4), 0, clampf(spinta.z, -.45, .45))
	_scosta = _scosta.lerp(_scosta_voluto, 1.0 - exp(-dt * 18.0))
	_stretta = lerpf(_stretta, _stretta_voluta, 1.0 - exp(-dt * 14.0))
	if modello and stato != MORTA:
		modello.scale.x = _stretta
	return _scosta


## Porta il modello sulla posa `meta` (nello spazio del corpo) della superficie `tipo`. Se la superficie
## cambia parte un passaggio vero (balzo, spigolo, caduta, stacco) che dura qualche decimo di secondo;
## sulla stessa superficie la posa si segue da vicino (parete più o meno lontana, architravi).
## Lo usa anche l'orda (mostri/orda.gd) con le sue corsie.
func porta_supporto(meta: Transform3D, tipo: int, dt: float) -> void:
	if _passaggio.is_empty() and tipo != superficie:
		_inizia_passaggio(tipo, meta)
	if not _passaggio.is_empty():
		if tipo == _passaggio.a:
			_passaggio.meta = meta
		_passaggio.t += dt
		var k := clampf(_passaggio.t / _passaggio.durata, 0.0, 1.0)
		supporto.transform = _traiettoria(k)
		if k >= 1.0:
			superficie = _passaggio.a
			var modo: String = _passaggio.modo
			_passaggio = {}
			_atterra(modo)
		return
	supporto.transform = supporto.transform.interpolate_with(meta, 1.0 - exp(-dt * 16.0))


func _inizia_passaggio(a: int, meta: Transform3D) -> void:
	var da := supporto.transform
	var modo := "spigolo"
	var durata := .4
	if superficie == PAVIMENTO and a == SOFFITTO:
		# Solo l'orda, senza muro vicino: un salto vero fino al soffitto.
		modo = "salto"
		durata = .5
		_suona("mostro_urlo", -2.0)
	elif superficie == SOFFITTO and a == PAVIMENTO:
		# Nessun muro da cui scendere: si lascia andare, il tempo è quello di una caduta vera.
		modo = "caduta"
		durata = clampf(sqrt(2.0 * maxf(da.origin.y, .3) / GRAVITA_SALTO), .25, .75)
		_suona("mostro_ringhio", 0.0)
	else:
		# Pavimento e muro, muro e soffitto si toccano su uno spigolo: ci si arrampica (o si scende) di
		# corsa girandoci attorno, sempre aggrappata. Il tempo è quello del tragitto a passo di galoppo.
		var angolo := _spigolo(da.origin, meta.origin, superficie == PARETE)
		var tragitto := da.origin.distance_to(angolo) + angolo.distance_to(meta.origin)
		durata = clampf(tragitto / 4.6, .3, .65)
		_suona("mostro_artigli" if a != SOFFITTO else "mostro_scricchiolio", 0.0)
	_passaggio = {"da": da, "a": a, "meta": meta, "modo": modo, "t": 0.0, "durata": durata,
			"dal_muro": superficie == PARETE, "giro": 1.0 if _rng.randf() < .5 else -1.0}
	# In aria niente galoppo: la parte in volo del salto (zampe tese, poi la ricezione sulle nocche),
	# tirata sulla durata del passaggio. Sullo spigolo continua a correre.
	if modo != "spigolo" and anim.has_animation(&"Volo"):
		var inizio := .5 if modo == "caduta" else .45
		anim.play(&"Volo", .08, (.82 - inizio) / durata / maxf(anim.speed_scale, .1))
		anim.seek(inizio, true)
		_passaggio.volo = true


## Lo spigolo tra due superfici, nello spazio del corpo: i muri stanno sempre di lato (asse x). Dal muro
## si va al pavimento o al soffitto (spigolo alla x del muro, alla quota d'arrivo); verso il muro al
## contrario.
static func _spigolo(p0: Vector3, p2: Vector3, dal_muro: bool) -> Vector3:
	if dal_muro:
		return Vector3(p0.x, p2.y, (p0.z + p2.z) * .5)
	return Vector3(p2.x, p0.y, (p0.z + p2.z) * .5)


## Posa del modello a `k` (0..1) del passaggio.
func _traiettoria(k: float) -> Transform3D:
	var da: Transform3D = _passaggio.da
	var meta: Transform3D = _passaggio.meta
	var p0 := da.origin
	var p2 := meta.origin
	var q0 := da.basis.get_rotation_quaternion()
	var q1 := meta.basis.get_rotation_quaternion()
	match _passaggio.modo:
		"caduta":
			# Gravità vera; si gira sul fianco come un gatto e arriva a terra sulle quattro zampe.
			var t: float = k * _passaggio.durata
			var quota := maxf(p0.y - .5 * GRAVITA_SALTO * t * t, p2.y)
			var piano := p0.lerp(p2, k)
			var giro: float = PI * (1.0 - smoothstep(0.0, .7, k)) * _passaggio.giro
			return Transform3D(Basis(Vector3(0, 0, 1), giro), Vector3(piano.x, quota, piano.z))
		"salto":
			var c := (p0 + p2) * .5 + Vector3(0, .5, 0)
			var giro: float = PI * smoothstep(.2, .8, k) * _passaggio.giro
			return Transform3D(Basis(Vector3(0, 0, 1), giro), _bezier(p0, c, p2, k))
	# Sullo spigolo: corre fino all'angolo e ci gira attorno. Il punto di controllo sta un poco dentro
	# la stanza rispetto allo spigolo: il corpo lo gira largo, senza entrare nel muro né nel pavimento.
	var angolo := _spigolo(p0, p2, bool(_passaggio.get("dal_muro", false)))
	var dentro := Vector3.ZERO
	if p0.distance_to(angolo) > .05:
		dentro += (p0 - angolo).normalized()
	if p2.distance_to(angolo) > .05:
		dentro += (p2 - angolo).normalized()
	if dentro.length() > .01:
		angolo += dentro.normalized() * .22
	return Transform3D(Basis(q0.slerp(q1, smoothstep(.2, .8, k))), _bezier(p0, angolo, p2, k))


static func _bezier(a: Vector3, b: Vector3, c: Vector3, t: float) -> Vector3:
	return a.lerp(b, t).lerp(b.lerp(c, t), t)


## Fine del passaggio: colpo d'artigli; a terra il corpo si schiaccia un attimo e rallenta.
func _atterra(modo: String) -> void:
	if modo != "spigolo" and StringName(anim.current_animation) == &"Volo" and stato in [INSEGUE, GUIDATA]:
		suona_clip(&"Gallop", .14)
	if modo == "caduta":
		_suona("carne_caduta", 2.0)
		_suona("mostro_artigli", 0.0)
		_frenata = maxf(_frenata, .22)
		var tw := modello.create_tween()
		tw.tween_property(modello, "position:y", -.14, .07).set_ease(Tween.EASE_OUT)
		tw.tween_property(modello, "position:y", 0.0, .22).set_trans(Tween.TRANS_QUAD)
	else:
		_suona("mostro_artigli", 2.0)


## Altezza del soffitto sopra il corpo (minimo di tre punti lungo il corpo); INF se non c'è.
func _altezza_soffitto() -> float:
	var spazio := get_world_3d().direct_space_state
	var avanti := global_basis.z.normalized()
	var minima := INF
	for k: float in [-.6, 0.0, .65]:
		var da := global_position + avanti * k + Vector3(0, .3, 0)
		_q_superficie.from = da
		_q_superficie.to = da + Vector3(0, 4.2, 0)
		var colpo := spazio.intersect_ray(_q_superficie)
		if colpo.is_empty():
			if k == 0.0:
				return INF
			continue
		minima = minf(minima, colpo.position.y - global_position.y)
	return minima - .02


## Posa sulla parete più vicina a destra o a sinistra (nello spazio della creatura), o null.
func _posa_parete() -> Variant:
	var spazio := get_world_3d().direct_space_state
	var da := global_position + Vector3(0, QUOTA_PARETE, 0)
	var migliore := {}
	var lato_migliore := 1.0
	for lato: float in [1.0, -1.0]:
		_q_superficie.from = da
		_q_superficie.to = da + global_basis.x.normalized() * lato * 1.5
		var colpo := spazio.intersect_ray(_q_superficie)
		if colpo.is_empty() or absf((colpo.normal as Vector3).y) > .3:
			continue
		# Già su un muro: solo quello (o il suo seguito nello stesso verso). Il muro di fronte non vale:
		# per arrivarci si passa dal soffitto o da terra, girando sugli spigoli, non si vola.
		if _normale_parete != Vector3.ZERO and (superficie == PARETE or _passaggio.get("a", -1) == PARETE) \
				and (colpo.normal as Vector3).dot(_normale_parete) < .7:
			continue
		if migliore.is_empty() or da.distance_to(colpo.position) < da.distance_to(migliore.position):
			migliore = colpo
			lato_migliore = lato
	if migliore.is_empty():
		return null
	var n: Vector3 = migliore.normal
	# Il muro deve esserci per tutto il corpo, dalla testa alla coda, sullo stesso piano: vicino a porte,
	# brecce e spigoli testa e coda finivano oltre la fine del muro, dentro il muro accanto.
	var distanza := da.distance_to(migliore.position)
	for lungo in [.7, -.65]:
		_q_superficie.from = da + global_basis.z.normalized() * lungo
		_q_superficie.to = _q_superficie.from + global_basis.x.normalized() * lato_migliore * 1.5
		var c := spazio.intersect_ray(_q_superficie)
		if c.is_empty() or (c.normal as Vector3).dot(n) < .95 \
				or absf(_q_superficie.from.distance_to(c.position) - distanza) > .2:
			return null
	var avanti := global_basis.z.normalized()
	avanti = (avanti - n * avanti.dot(n))
	if avanti.length() < .2:
		avanti = Vector3.UP.cross(n)
	avanti = avanti.normalized()
	var su := n.normalized()
	var x := su.cross(avanti).normalized()
	var mondo := Transform3D(Basis(x, su, avanti), migliore.position)
	return global_transform.affine_inverse() * mondo

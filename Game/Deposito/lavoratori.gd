extends Node3D
## Personale del turno di notte di North Transfer, solo nel Prima (05:58, lockdown in corso).
## Ognuno è al suo posto di lavoro, fuori dai percorsi di gioco. Lo strato del Prima li
## nasconde nel Dopo e li mostra attraverso la lente; la collisione esiste solo nel Prima.

const PRIMA := 0
## Modelli disponibili; le sottoclassi (es. i soldati della metro) ne aggiungono altri.
var modelli := {
	"Construction_Female_01": preload("res://Catalogo/Civili/Construction_Female_01.glb"),
	"Construction_Male_02": preload("res://Catalogo/Civili/Construction_Male_02.glb"),
	"Construction_Male_03": preload("res://Catalogo/Civili/Construction_Male_03.glb"),
	"Construction_Male_05": preload("res://Catalogo/Civili/Construction_Male_05.glb"),
	"Construction_Male_07": preload("res://Catalogo/Civili/Construction_Male_07.glb"),
	"Construction_Male_08": preload("res://Catalogo/Civili/Construction_Male_08.glb"),
}
## Clip che girano in continuo; le altre si alternano con `idle`.
const CICLICHE := [&"idle", &"talk", &"listen", &"work_table", &"work_mid", &"crouch"]

var L: Node3D
var agenti: Array[Dictionary] = []
var tempo := 0.0


func _ready() -> void:
	L = get_parent()
	_disponi()


func _disponi() -> void:
	# Ricevimento R: la capoturno ricontrolla i documenti di consegna accanto al banco.
	_posiziona("Construction_Female_01", Vector3(30.2, 0, 7.4), 60.0, &"documents", 0.0)
	# Corsie di carico: un magazziniere accovacciato controlla le etichette di un bancale.
	_posiziona("Construction_Male_02", Vector3(10.8, 0, -.45), 180.0, &"crouch", 1.3)
	# Angolo di ricarica: un operatore al quadro dei carrelli.
	_posiziona("Construction_Male_05", Vector3(20.2, 0, -5.75), 180.0, &"work_mid", 2.1)
	# Smistamento: due colleghi aspettano la fine del lockdown parlando.
	_coppia("Construction_Male_03", "Construction_Male_07",
			Vector3(-13.6, 0, 4.6), Vector3(-12.55, 0, 3.75), 0.6)
	# Baia D: l'addetto alle spedizioni confronta il carico del NT-066 con la lista.
	_posiziona("Construction_Male_08", Vector3(1.55, 0, -44.4), 90.0, &"documents", 3.4)


func _posiziona(id: String, punto: Vector3, gradi: float, azione: StringName, fase: float) -> void:
	var nodo := Node3D.new()
	nodo.name = id
	nodo.position = punto
	nodo.rotation_degrees.y = gradi
	add_child(nodo)
	var corpo: Node3D = (modelli[id] as PackedScene).instantiate()
	nodo.add_child(corpo)
	# Ingombro di una persona: il giocatore non ci passa attraverso.
	var solido := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = .28
	capsula.height = 1.0 if azione == &"crouch" else 1.75
	forma.shape = capsula
	forma.position.y = capsula.height / 2.0
	solido.add_child(forma)
	nodo.add_child(solido)
	L._strato(nodo, PRIMA)
	var animatore: AnimationPlayer = corpo.find_children("*", "AnimationPlayer", true, false)[0]
	for clip in CICLICHE:
		if animatore.has_animation(clip):
			animatore.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	animatore.play(azione if azione in CICLICHE else &"idle")
	animatore.seek(fase, true)
	animatore.active = false
	agenti.append({"nodo": nodo, "animatore": animatore, "azione": azione, "fase": fase})


func _coppia(a: String, b: String, punto_a: Vector3, punto_b: Vector3, fase: float) -> void:
	var asse := punto_b - punto_a
	var gradi := rad_to_deg(atan2(asse.x, asse.z))
	_posiziona(a, punto_a, gradi, &"talk", fase)
	_posiziona(b, punto_b, gradi + 180.0, &"talk", fase + 6.0)


func _process(delta: float) -> void:
	tempo += delta
	var g: Node3D = L.giocatore
	if g == null:
		return
	var visibili: bool = L.epoca == PRIMA or g.lente_rect.visible
	for agente in agenti:
		var player: AnimationPlayer = agente.animatore
		var nodo: Node3D = agente.nodo
		var anima := visibili and g.global_position.distance_squared_to(nodo.global_position) < 36.0 * 36.0
		if player.active != anima:
			player.active = anima
		if not anima:
			continue
		var clip: StringName = agente.azione
		var fase: float = agente.fase
		match clip:
			&"talk":
				clip = &"talk" if fposmod(tempo + fase, 12.0) < 6.0 else &"listen"
			&"documents":
				# Legge, alza lo sguardo, torna a leggere.
				if not player.has_animation(clip):
					continue
				var durata := player.get_animation(clip).length
				if fposmod(tempo + fase, durata + 5.0) >= durata:
					clip = &"idle"
		if player.current_animation != clip and player.has_animation(clip):
			player.play(clip, .35)

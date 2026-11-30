extends Node
## Foto fisse del caveau A-07 (la stanza delle shard), per lavorarne il design.
##   godot --path . --resolution 1200x800 res://Game/Fase1/Fase1.tscn -- --caveau_cattura <cartella>

const M := preload("res://Game/Fase1/torre/misure.gd")

var liv: Node3D
var cartella := ""


func _init(livello: Node3D, dove: String) -> void:
	liv = livello
	cartella = dove


func _ready() -> void:
	_esegui.call_deferred()


func _esegui() -> void:
	DirAccess.make_dir_recursive_absolute(cartella)
	while not liv.assestamento.finito:
		await get_tree().physics_frame
	await get_tree().create_timer(2.0).timeout
	var t: Node3D = liv.torre
	var g: CharacterBody3D = liv.giocatore
	var lab: Node = liv.laboratorio
	var y := M.y(22)
	liv.hud.hide()
	liv.discesa.stato = "al_22"
	t.aggiorna_visibili(y)
	g.torcia_disponibile = true
	g.torcia.visible = "--senza_torcia" not in OS.get_cmdline_user_args()
	lab.attiva()
	lab.apri_caveau(true)
	var p22: Variant = t.piani[22]
	var teca: Vector3 = t.punto("teca")
	var scatti := [
		["01_dalla_porta", Vector3(-15.5, y, -1.6), teca + Vector3(0, 1.0, 0)],
		["02_angolo_ovest", p22.pt("A", .7, 8.0), teca + Vector3(0, 1.0, 0)],
		["03_angolo_est", p22.pt("A", 7.3, 8.2), teca + Vector3(0, 1.0, 0)],
		["04_teca", teca + Vector3(1.4, 0, 1.6), teca + Vector3(0, 1.2, 0)],
		["05_verso_porta", p22.pt("A", 4.0, 8.4), Vector3(-15.5, y + 1.2, -1.2)],
		["06_soffitto", p22.pt("A", 2.0, 2.0), teca + Vector3(0, 3.0, 0)],
	]
	for s in scatti:
		g.global_position = s[1]
		g.velocity = Vector3.ZERO
		var v: Vector3 = s[2] - (g.global_position + Vector3(0, 1.65, 0))
		g.rotation.y = atan2(-v.x, -v.z)
		g.occhio.rotation.x = atan2(v.y, Vector2(v.x, v.z).length())
		for i in 20:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_jpg(cartella.path_join(s[0] + ".jpg"), .88)
		print("CATTURA ", s[0])
	get_tree().quit()

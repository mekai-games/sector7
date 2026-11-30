extends Node
## Base delle sequenze della Fase 1. Una sequenza riceve il livello, prepara i suoi pezzi quando il
## giocatore esiste (`prepara`), e sa salvarsi e ripristinarsi ai checkpoint.

const TESTI := preload("res://Game/Fase1/testi.gd")
const M := preload("res://Game/Fase1/torre/misure.gd")

var liv: Node3D


func _init(livello: Node3D) -> void:
	liv = livello


## Da riempire: crea mostri, zone, collegamenti. Il giocatore esiste già.
func prepara() -> void:
	pass


func salva() -> Variant:
	return null


func ripristina(_dati: Variant) -> void:
	pass


func attendi(secondi: float) -> Signal:
	return get_tree().create_timer(secondi).timeout

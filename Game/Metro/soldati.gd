extends "res://Game/Deposito/lavoratori.gd"
## Soldati Temporal Ops di Halden Cross, solo nel Prima: due dietro il cordone in fondo alle
## scale mobili e uno al posto di controllo della banchina 2. Fermi, non reagiscono, e bloccano
## fisicamente il passaggio come il personale del deposito. I posti vengono dagli empty
## `P_soldier_*` dei gusci.

const SOLDATI := {
	"Military_Male_01": preload("res://Catalogo/Civili/Military_Male_01.glb"),
	"Military_Male_03": preload("res://Catalogo/Civili/Military_Male_03.glb"),
	"Military_Male_04": preload("res://Catalogo/Civili/Military_Male_04.glb"),
}

## Trasformazioni nel mondo dei tre posti: cordone ovest, cordone est, banchina 2.
var posti: Array = []


func _disponi() -> void:
	modelli = SOLDATI
	if posti.size() < 3:
		return
	# Al cordone: i due soldati parlano tra loro, di fianco al cancello.
	_coppia("Military_Male_01", "Military_Male_03", posti[0].origin, posti[1].origin, .4)
	# Al posto di controllo della banchina 2: si guarda attorno, rivolto al treno.
	_posiziona("Military_Male_04", posti[2].origin, 250.0, &"look_around", 1.7)

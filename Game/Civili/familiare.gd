extends Node3D

const CICLI := [&"idle", &"walk", &"talk", &"listen", &"sit"]

@export var animazione_iniziale: StringName = &"idle"

@onready var animatore := $Modello.find_child("AnimationPlayer", true, false) as AnimationPlayer


func _ready() -> void:
	for clip in CICLI:
		animatore.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	interpreta(animazione_iniziale, 0.0)
	animatore.advance(0.0)


func interpreta(clip: StringName, transizione: float = 0.2) -> void:
	animatore.play(clip, transizione)

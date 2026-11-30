extends RigidBody3D
## Il corpo rigido di un oggetto da raccogliere (Game/Nucleo/fisica_oggetti.gd, lanciabili.gd): cade e si
## posa da sé. Se attraversa il pavimento e cade fuori dal mondo (una collisione mancante, nato dentro un
## muro), torna dov'era nato e lì resta fermo: un oggetto non si perde mai.

## Dove è nato (o dove è stato rimesso): il punto a cui torna.
var partenza := Transform3D()
## Quanto può cadere sotto la partenza prima di tornare (m).
var caduta_massima := 3.0


func _ready() -> void:
	if partenza == Transform3D():
		partenza = global_transform


func _physics_process(_dt: float) -> void:
	if freeze or sleeping:
		return
	if global_position.y < partenza.origin.y - caduta_massima:
		global_transform = partenza
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		set_deferred("freeze", true)

extends AnimatableBody3D
## Sagoma da colpire della creatura: segue il modello (anche su pareti e soffitto, dove il corpo
## che si muove a terra non c'è) e passa i colpi alla creatura.

var creatura: Node


func colpito(danno_colpo: float, punto: Vector3, normale: Vector3, dir: Vector3) -> void:
	if creatura:
		creatura.colpito(danno_colpo, punto, normale, dir)

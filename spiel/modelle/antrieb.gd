extends Node3D
## Rein optische Antriebe. Alle Teile behalten ihre eigenen lokalen Drehpunkte.

var _zeit: float = 0
var _teile: Array[MeshInstance3D] = []


func _ready() -> void:
	for kind: Node in get_children():
		if kind is MeshInstance3D and kind.name in [&"Rad", &"Schaufelrad", &"Ausleger", &"Flamme", &"Wippe"]:
			_teile.append(kind)
	set_process(not _teile.is_empty())


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	stelle(_zeit + delta)


func stelle(zeit: float) -> void:
	_zeit = zeit
	for teil: MeshInstance3D in _teile:
		match teil.name:
			&"Rad":
				teil.rotation.z = sin(_zeit * 0.53) * 4.2
			&"Schaufelrad":
				teil.rotation.z = -_zeit * 0.81
			&"Ausleger":
				teil.rotation.y = sin(_zeit * 0.472) * 0.432
			&"Flamme":
				teil.scale.y = 0.88 + 0.13 * sin(11 * _zeit) + 0.09 * cos(17 * _zeit)
			&"Wippe":
				teil.rotation.z = sin(_zeit * 1.6) * 0.226

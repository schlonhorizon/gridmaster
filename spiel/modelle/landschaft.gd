extends RefCounted

const B := preload("res://modelle/baukasten.gd")
const P := preload("res://modelle/palette.gd")


static func baue(b: B, art: String) -> void:
	var i: int = 0 if art == "busch" else art.get_slice("_", 1).to_int() - 1
	var s: float = 0.84 + i * 0.14
	if art.begins_with("fels"):
		b.zylinder(0, 0, 0, 1.3 * s, 0.76, s, P.STEIN, 6 + i)
	elif art == "busch":
		b.zylinder(0, 0, 0, 0.85, 0.45, 0.78, P.LAUB, 7)
	else:
		b.zylinder(0, 0, 0, 0.24, 0.16, 1.4 * s, P.HOLZ, 5)
		if art.begins_with("nadel"):
			b.zylinder(0, 0.7 * s, 0, 1.2 * s, 0, 3.3 * s, P.TANNE if i == 1 else P.NADEL, 7)
		else:
			b.zylinder(0, s, 0, 0.68 * s, 1.28 * s, 1.3 * s, P.LAUB, 7)
			b.zylinder(0, 2.3 * s, 0, 1.28 * s, 0.48 * s, 1.28 * s, P.LIND if i == 2 else P.LAUB, 7)

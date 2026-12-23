extends RefCounted
## Übergabestation mit einem nach außen geneigten Endmast und regionaler Feldreihe.
const B := preload("res://modelle/baukasten.gd")
const P := preload("res://modelle/palette.gd")
const STUFEN := ["netz", "netz_m", "netz_g"]


static func felder(art: String) -> Array[Dictionary]:
	var stufe: int = STUFEN.find(art)
	var aus: Array[Dictionary] = []
	if stufe < 0:
		return aus
	var anzahl: int = 2 * (stufe + 1)
	for i: int in anzahl:
		var x: float = (i - (anzahl - 1) * 0.5) * 1.18
		var v: int = stufe - (i >> 1)
		var ort := Vector3(x, 0, 1.43 + stufe * 0.32)
		var p := ort + Vector3.UP * (2.12 + v * 0.67)
		var d := Vector3.RIGHT * 0.336
		aus.append({v = v, ort = ort, richtung = Vector2.DOWN,
				seile = PackedVector3Array([p - d, p, p + d])})
	return aus


static func aussen(art: String) -> Dictionary:
	var stufe: int = STUFEN.find(art)
	if stufe < 0:
		return {}
	var p := Vector3(0, 3.94 + stufe * 0.92, -1.62 - stufe * 0.32)
	var d := Vector3.RIGHT * (0.86 + stufe * 0.39)
	return {ort = p, richtung = Vector2.UP, seile = PackedVector3Array([p - d, p, p + d])}


static func baue(b: B, art: String) -> void:
	var stufe: int = STUFEN.find(art)
	var breite: float = 3.38 + 2.19 * stufe
	b.fundament(breite, 3.69 + 0.68 * stufe, 0.44)
	var abgang: Dictionary = aussen(art)
	var p: Vector3 = abgang.ort
	var h: float = p.y - 0.49
	var arm: float = abgang.seile[2].x + 0.29
	for s: float in [-1, 1]:
		var fuss := Vector3(0.39 * s, 0.16, p.z + 0.47)
		var kopf := Vector3(arm * s, h, p.z)
		b.balken(fuss, kopf, 0.28, 0.32, P.MODUL)
		b.balken(fuss.lerp(kopf, 0.72), kopf, 0.314, 0.35, P.GELB)
		b.quader(fuss.x, 0.15, fuss.z, 0.62, 0.48, 0.68, P.STAHL)
		b.balken(fuss.lerp(kopf, 0.52), Vector3(0, h, p.z), 0.17, 0.19, P.SILBER)
	b.quader(0, h - 0.18, p.z, 2 * arm + 0.28, 0.25, 0.34, P.MODUL)
	_isolatoren(b, abgang.seile)
	for i: int in stufe + 1:
		var x: float = (i - 0.5 * stufe) * 2.28
		b.quader(x, 0.15, 0, 2.13, 1.31, 1.64, P.KALK)
		b.quader(x, 1.46, 0, 2.23, 0.18, 1.76, P.MODUL)
		b.fenster(x, 0.91, 0.83, 1.86, 0.37)
		b.quader(x, 0.15, 0.83, 0.68, 0.71, 0.08, P.STAHL)
		# Gegenläufige Pfeile für Import und Export.
		for s: float in [-1, 1]:
			var a := Vector3(s * 0.39 + x, 1.66, s * 0.57)
			b.quader(a.x, 1.64, -0.19 * s, 0.24, 0.05, 0.88, P.GELB)
			for r: float in [-1, 1]:
				b.balken(a, a + Vector3(0.34 * r, 0, -s * 0.42), 0.17, 0.067, P.GELB)
	for f: Dictionary in felder(art):
		var kopf: Vector3 = f.seile[1] - Vector3.UP * 0.49
		b.quader(kopf.x, 0.15, kopf.z, 0.18, kopf.y - 0.15, 0.19, P.STAHL)
		b.quader(kopf.x, kopf.y - 0.09, kopf.z, 1.05, 0.16, 0.33, [P.KESSEL, P.BLAU, P.ORANGE][f.v])
		b.quader(kopf.x, 0.15, kopf.z, 0.48, 0.38, 0.47, P.SCHIEFER)
		_isolatoren(b, f.seile)


static func _isolatoren(b: B, seile: PackedVector3Array) -> void:
	for p: Vector3 in seile:
		b.rohr(p - Vector3.UP * 0.48, p, 0.081, P.ROTBRAUN, 6, false)
		b.zylinder(p.x, p.y - 0.12, p.z, 0.129, 0.129, 0.12, P.KALK, 6)

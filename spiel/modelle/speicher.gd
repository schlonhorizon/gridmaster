extends RefCounted

const P := preload("res://modelle/palette.gd")
const B := preload("res://modelle/baukasten.gd")
const Bauplan := preload("res://modelle/bauplan.gd")
const I := preload("res://modelle/industrie.gd")


static func klein(b: B, plan: Bauplan) -> void:
	b.fundament(5.62, 4.52, 0.56)
	# Die dunklen Rahmen bleiben sichtbar, auch wenn ein Segment aus ist.
	var lampe := B.new()
	lampe.quader(0, 0.97, 1.53, 0.86, 0.49, 0.055, P.MINT)
	lampe.quader(0, 2.101, -0.22, 0.82, 0.05, 1.85, P.MINT)
	var anzeige: Mesh = lampe.netz()
	b.quader(0, 0.15, -1.924, 4.25, 0.23, 0.25, P.ASPHALT)
	for i: int in 4:
		var pfosten: float = (i - 1.5) * 1.632
		b.quader(pfosten, 0.15, 1.755, 0.085, 0.42, 0.085, P.GELB)
		b.quader(pfosten, 0.47, 1.755, 0.096, 0.053, 0.096, P.ASPHALT)
	for i: int in 3:
		var x: float = (i - 1) * 1.722
		b.quader(x, 0.15, -0.15, 1.54, 0.19, 3.34, P.ASPHALT)
		b.platte(x, 0.34, -0.15, 1.48, 1.42, 3.2, 0.109, P.WEISS)
		b.platte(x, 1.76, -0.15, 1.546, 0.23, 3.29, 0.147, P.PETROL)
		b.quader(x, 1.99, -0.22, 1.071, 0.114, 2.12, P.EISEN)
		b.quader(x, 1.99, -1.351, 0.46, 0.095, 0.19, P.EISEN)
		b.quader(x, 0.85, 1.45, 1.077, 0.738, 0.118, P.EISEN)
		for j: int in 3:
			b.quader(x, 0.449 + j * 0.12, 1.468, 0.96, 0.066, 0.085, P.STAHL)
		for j: int in 7:
			b.quader(x, 0.41, -1.36 + j * 0.4, 1.534, 1.19, 0.12, P.SILBER)
		# Ein eingeprägter Blitz bleibt beim Abschalten im dunklen Feld.
		_blitz(b, Vector3(x, 2.158, -0.22), 1.0)
		plan.teil("Ladung%d" % (i + 1), anzeige, Vector3(x, 0, 0))


static func _blitz(b: B, blitz: Vector3, s: float) -> void:
	var a: Vector3 = blitz + Vector3(0.13, 0, -0.66) * s
	var c: Vector3 = blitz + Vector3(-0.25, 0, 0.07) * s
	var d: Vector3 = blitz + Vector3(-0.069, 0, 0.07) * s
	var e: Vector3 = blitz + Vector3(-0.13, 0, 0.66) * s
	var f: Vector3 = blitz + Vector3(0.25, 0, -0.07) * s
	var g: Vector3 = blitz + Vector3(0.069, 0, -0.07) * s
	b.dreieck(a, c, g, P.PETROL)
	b.flaeche(c, d, f, g, P.PETROL)
	b.dreieck(d, e, f, P.PETROL)


static func ausbau(b: B, plan: Bauplan, gross: bool) -> void:
	var lampe := B.new()
	var achse: float = 1.924
	var x0: float = -0.886 if gross else 0
	if gross:
		_halle(b, lampe)
	else:
		_feld(b, lampe)
	var anzeige: Mesh = lampe.netz()
	for i: int in 3:
		plan.teil("Ladung%d" % (i + 1), anzeige, Vector3(x0 + (i - 1) * achse, 0, 0))


static func _feld(b: B, lampe: B) -> void:
	b.fundament(6.642, 6.421, 0.648)
	# Die hintere Containerreihe liegt auf einer erhöhten Kabeltrasse.
	for j: int in 2:
		var y: float = 0.362 + j * 0.647
		var z: float = 1.28 - j * 2.935
		b.quader(0, 0.15, z, 5.907, y - 0.15, 2.49, P.ASPHALT)
		lampe.quader(0, y + 1.686, z, 1.167, 0.047, 1.703, P.MINT)
		lampe.quader(0, y + 0.856, z + 1.272, 0.969, 0.513, 0.047, P.MINT)
		for i: int in [-1, 0, 1]:
			var x: float = i * 1.924
			_blitz(b, Vector3(x, y + 1.748, z), 1.02)
			b.platte(x, y, z, 1.668, 1.408, 2.314, 0.132, P.WEISS)
			b.platte(x, y + 1.408, z, 1.764, 0.211, 2.408, 0.129, P.PETROL)
			b.quader(x, y + 1.619, z, 1.375, 0.067, 1.949, P.EISEN)
			b.quader(x, y + 1.619, z - 1.046, 0.674, 0.061, 0.161, P.EISEN)
			b.quader(x, y + 0.726, z + 1.203, 1.196, 0.771, 0.095, P.EISEN)
			for k: int in 3:
				b.quader(x, y + 0.199 + k * 0.159, z + 1.171, 1.175, 0.089, 0.068, P.STAHL)
			for k: int in 5:
				b.quader(x, y + 0.122, z - 0.861 + 0.43 * k, 1.729, 1.171, 0.117, P.SILBER)
	for s: float in [-1, 1]:
		b.quader(s * 2.92, 0.15, 2.693, 0.118, 0.688, 0.113, P.GELB)
	b.gelaender(Vector3(-2.772, 0.15, 2.899), Vector3(2.772, 0.15, 2.899), 0.424, 5, P.GELB)


static func _halle(b: B, lampe: B) -> void:
	b.fundament(8.875, 7.151, 0.884)
	b.platte(-0.886, 0.15, -0.487, 6.258, 0.34, 5.779, 0.331, P.EISEN)
	b.platte(-0.886, 0.49, -0.487, 6.066, 2.894, 5.461, 0.285, P.WEISS)
	b.platte(-0.886, 3.384, -0.487, 6.262, 0.326, 5.66, 0.289, P.PETROL)
	# Die Dachfläche liest sich aus der Vogelperspektive als große Batterie.
	b.platte(-0.886, 3.71, 0.394, 5.824, 0.117, 3.199, 0.233, P.EISEN)
	b.quader(2.121, 3.71, 0.394, 0.216, 0.108, 1.447, P.EISEN)
	lampe.quader(0, 3.827, 0.394, 1.633, 0.082, 2.769, P.MINT)
	lampe.quader(0, 2.439, 2.344, 1.401, 0.525, 0.053, P.MINT)
	for i: int in [-1, 0, 1]:
		var x: float = -0.886 + i * 1.924
		_blitz(b, Vector3(x, 3.926, 0.394), 1.69)
		I.tor(b, x, 2.256, 1.294, 1.64, P.STAHL, 0.49)
		b.quader(x, 2.273, 2.276, 1.654, 0.845, 0.105, P.EISEN)
		I.luefter(b, x, 3.71, -2.245, 1.426)
		b.quader(x, 0.482, -3.221, 1.568, 2.844, 0.107, P.SILBER)
		for j: int in 6:
			b.quader(x, 1.413 + j * 0.252, -3.288, 1.238, 0.138, 0.052, P.ASPHALT)
		for s: float in [-1, 1]:
			b.quader(x + 0.784 * s, 0.15, 2.922, 0.111, 0.735, 0.118, P.GELB)
	for i: int in 8:
		b.quader(-0.886, 0.544, -2.735 + 0.643 * i, 6.193, 2.819, 0.119, P.SILBER)
	# Seitlich getrennter Transformator und ein Paar Wechselrichter.
	b.quader(3.233, 0.15, -1.27, 1.946, 0.237, 2.978, P.ASPHALT)
	b.quader(3.233, 0.387, -1.27, 1.286, 1.784, 2.487, P.KESSEL)
	b.quader(3.233, 2.171, -1.27, 1.633, 0.208, 2.706, P.PETROL)
	for i: int in 7:
		b.quader(3.902, 0.605, -2.246 + i * 0.331, 0.391, 1.327, 0.153, P.STAHL)
	for i: int in 3:
		b.zylinder(3.216, 2.379, -2.187 + i * 0.917, 0.199, 0.124, 0.659, P.ROTBRAUN)
	b.quader(3.14, 0.15, 3.027, 1.352, 1.375, 0.071, P.STAHL)
	for j: int in 4:
		b.quader(3.14, 0.811 + j * 0.147, 3.079, 0.931, 0.077, 0.059, P.EISEN)
	for i: int in 2:
		var z: float = 0.973 + i * 1.414
		b.quader(3.14, 0.15, z, 1.585, 1.645, 1.267, P.SILBER)
		b.quader(3.14, 1.795, z, 1.658, 0.199, 1.365, P.PETROL)
		for j: int in 4:
			b.quader(3.948, 0.771 + j * 0.169, z, 0.088, 0.089, 0.822, P.EISEN)

extends RefCounted

const P := preload("res://modelle/palette.gd")
const B := preload("res://modelle/baukasten.gd")
const I := preload("res://modelle/industrie.gd")
const Landschaft := preload("res://modelle/landschaft.gd")
const Bauplan := preload("res://modelle/bauplan.gd")


static func baue(b: B, plan: Bauplan, art: String) -> void:
	match art:
		"tagebau":
			_tagebau(b, plan)
		"bergwerk":
			_schacht(b, plan)
		"gasfeld":
			_feld(b, plan)
		"bohrinsel":
			_insel(b, plan)
		"kohlehafen":
			_kai(b, plan)
		"lager_k":
			_kohle(b)
		"lager_g":
			_gas(b)


static func _haus(b: B, x: float, y: float, z: float, w: float, farbe: Color) -> void:
	b.quader(x, y, z, w, 1.68, 1.88, P.PUTZ)
	b.dach(x, y + 1.68, z, w + 0.21, 0.55, 2.062, farbe, P.SAND)
	I.tor(b, x - w * 0.201, z + 0.967, 0.33 * w, 1.244, P.STAHL, y)
	b.fensterband(Vector3(x + w * 0.063, y + 0.827, z + 0.951),
			Vector3(x + w * 0.441, y + 0.827, z + 0.951), 0.551, 3, 0.081)
	b.fensterband(Vector3(x + w * 0.5 + 0.015, y + 0.827, z + 0.755),
			Vector3(x + w * 0.5 + 0.015, y + 0.827, z - 0.755), 0.551, 3, 0.092)


static func _rad(plan: Bauplan, mitte: Vector3, bagger: bool, mass: float = 1.0) -> void:
	var rad := B.new()
	var r: float = 1.197 if bagger else 0.986
	rad.rohr(Vector3.FORWARD * 0.223, Vector3.BACK * 0.286, 0.281, P.STAHL, 10)
	for i: int in 10:
		var a: Vector3 = Vector3.RIGHT.rotated(Vector3.BACK, i * TAU / 10) * r
		var c: Vector3 = a.rotated(Vector3.BACK, TAU / 10)
		rad.rohr(Vector3.ZERO, a, 0.067, P.ORANGE if bagger else P.ROT, 4, false)
		rad.balken(a, c, 0.245, 0.157, P.ORANGE if bagger else P.ROT)
		if bagger:
			rad.balken(a, a * 1.366, 0.56, 0.305, P.SCHIEFER)
	var teil := B.new()
	teil.einsetzen(rad, Vector3.ZERO, 0, mass)
	plan.teil("Schaufelrad" if bagger else "Rad", teil.netz(), mitte)


static func _tagebau(b: B, plan: Bauplan) -> void:
	b.fundament(10.811, 9.289, 1.503, P.ERDE)
	# Die Sohle liegt über dem Geländesockel, drei Böschungen steigen nach außen.
	b.platte(0, 0.15, 0, 10.722, 0.288, 9.197, 1.527, P.BRAUNKOHLE)
	for i: int in 3:
		var rand: float = 4.973 - 0.378 * i
		var h: float = 0.288 * (3 - i)
		var farbe: Color = [P.STEIN, P.ERDE, P.BRETTER][i]
		b.quader(0, 0.438, -rand + 1.312, 7.832, h, 0.89, farbe)
		b.quader(0, 0.438, rand - 0.698, 7.141, h, 0.466, farbe)
		for s: float in [-1, 1]:
			b.quader(s * rand, 0.438, 0.151, 0.435, h, 5.326, farbe)
			for k: float in [-1, 1]:
				b.balken(Vector3(s * rand, 0.438 + h * 0.5, 0.151 + k * 2.623),
						Vector3(s * 3.416, 0.438 + h * 0.5, 0.22 + k * (rand - 1.003)), 0.438, h, farbe)
	b.platte(-2.656, 0.438, -3.251, 3.632, 0.864, 2.207, 0.573, P.STEIN)
	_haus(b, -2.656, 1.302, -3.251, 3.121, P.ZIEGEL)
	_fahrwerk(b)
	_rad(plan, Vector3(2.85, 2.153, 2.014), true)
	for i: int in 4:
		Landschaft.haufen(b, Vector3(0.332 + i, 0.438, -1.886), Vector3(0.89, 0.765, 1.064), P.BRAUNKOHLE, i)


static func _schacht(b: B, plan: Bauplan) -> void:
	b.fundament(8.83, 7.381, 1.114)
	_haus(b, -1.766, 0.15, -2.173, 4.133, P.ZIEGEL)
	for s: float in [-1, 1]:
		var x: float = 1.45 + s * 1.021
		for z: float in [-1.714, 0.422]:
			var oben := Vector3(x, 5.73, z * 0.718)
			b.balken(Vector3(x + s * 0.398, 0.15, z), oben, 0.249, 0.239, P.ROTBRAUN)
			b.balken(Vector3(-1.915, 0.15, z), oben, 0.201, 0.192, P.STAHL)
		for i: int in 3:
			var h: float = 0.396 + 1.634 * i
			b.balken(Vector3(x, h, 0.34), Vector3(x, h + 1.63, -1.22), 0.139, 0.138, P.STAHL)
	b.quader(1.45, 5.421, -0.374, 2.766, 0.34, 2.337, P.SCHIEFER)
	b.quader(1.45, 5.761, -0.543, 2.149, 1.496, 1.752, P.KLINKER)
	b.dach(1.45, 7.257, -0.543, 2.71, 0.542, 2.216, P.SCHIEFER, P.SAND)
	_rad(plan, Vector3(1.45, 6.37, 0.652), false)
	b.rohr(Vector3(0.688, 6.911, 0.658), Vector3(-2.718, 1.914, -1.514), 0.063, P.EISEN)
	b.quader(1.45, 0.15, -0.417, 2.573, 0.638, 2.151, P.SCHIEFER)
	b.quader(1.45, 0.788, -0.417, 2.652, 0.155, 2.193, P.GELB)
	b.quader(1.45, 0.943, -0.417, 1.928, 0.086, 1.522, P.KOHLE)
	b.rohr(Vector3(2.437, 6.361, 0.652), Vector3(2.437, 0.15, 0.652), 0.057, P.EISEN)
	for i: int in 5:
		Landschaft.haufen(b, Vector3(-2.816 + 1.281 * i, 0.15, 2.203), Vector3(1.153, 1.3 - i * 0.13, 1.09), P.KOHLE, i)


static func _fackel(b: B, plan: Bauplan, x: float, y: float, z: float) -> void:
	b.zylinder(x, y, z, 0.304, 0.158, 4.246, P.STAHL)
	b.zylinder(x, y + 3.927, z, 0.243, 0.243, 0.367, P.EISEN)
	var feuer := B.new()
	feuer.zylinder(0, 0, 0, 0.171, 0.374, 0.499, P.ORANGE)
	feuer.rund(Vector3.UP * 0.499, Vector3(0.319, 1.616, 0), 0.374, 0, P.ORANGE, 7, false)
	feuer.rund(Vector3(0, 0.148, 0.184), Vector3(0.109, 1.032, 0.248), 0.26, 0, P.GELB, 6, true)
	plan.teil("Flamme", feuer.netz(), Vector3(x, y + 4.294, z))


static func _feld(b: B, plan: Bauplan) -> void:
	b.fundament(7.92, 6.204, 1.094)
	_haus(b, -1.725, 0.15, -1.762, 3.109, P.BLAU)
	_fackel(b, plan, 2.612, 0.15, -1.882)
	for x: float in [1.223, 2.904]:
		I.tank(b, x, 0.15, 0.332, 0.768, 2.683, P.PETROL)
		I.leitung(b, [Vector3(x, 0.781, 0.331), Vector3(x, 0.781, 1.831),
				Vector3(-0.175, 0.781, 1.831)], 0.136, P.GELB)
	b.quader(-1.418, 0.15, 1.046, 3.815, 0.31, 1.921, P.STAHL)
	for s: float in [-1, 1]:
		b.balken(Vector3(-1.418 + s * 0.917, 0.46, 1.046), Vector3(-1.418, 3.265, 1.046), 0.416, 0.262, P.PETROL)
	b.zylinder(-0.034, 0.46, 1.046, 0.289, 0.289, 1.328, P.STAHL)
	b.zylinder(-0.034, 1.788, 1.046, 0.124, 0.124, 1.951, P.EISEN)
	var hebel := B.new()
	hebel.quader(0, -0.212, 0, 3.713, 0.424, 0.512, P.ORANGE)
	hebel.quader(1.717, -0.674, 0, 0.489, 1.124, 0.659, P.GELB)
	hebel.quader(-1.553, -0.416, 0, 0.748, 0.831, 0.656, P.SCHIEFER)
	plan.teil("Wippe", hebel.netz(), Vector3(-1.418, 3.265, 1.046))


static func _insel(b: B, plan: Bauplan) -> void:
	for x: float in [-3.34, 3.34]:
		for z: float in [-2.526, 2.526]:
			b.zylinder(x, 0, z, 0.764, 0.654, 2.725, P.ORANGE)
			b.zylinder(x, 0.339, z, 0.798, 0.798, 0.559, P.SCHIEFER)
			b.balken(Vector3(x, 0.449, z), Vector3(x, 2.526, -z), 0.238, 0.229, P.GELB)
	b.platte(0, 2.633, 0, 9.322, 0.458, 7.231, 0.723, P.STAHL)
	b.platte(0, 3.091, 0, 9.448, 0.217, 7.347, 0.721, P.GELB)
	_haus(b, -2.677, 3.308, 1.284, 3.123, P.ZIEGEL)
	_fackel(b, plan, 3.504, 3.308, -2.519)
	var turm := B.new()
	turm.gittermast(7.339, 1.203, 0.392)
	b.einsetzen(turm, Vector3(0.46, 3.308, -0.682))
	b.quader(0.46, 10.621, -0.682, 1.443, 0.493, 1.394, P.ROT)
	b.zylinder(0.46, 3.308, -0.682, 0.211, 0.211, 7.419, P.GELB)
	for z: float in [-3.39, 3.39]:
		b.gelaender(Vector3(-3.762, 3.308, z), Vector3(3.762, 3.308, z), 0.592, 9, P.KALK)
	b.zylinder(-2.951, 3.308, -1.786, 0.583, 0.583, 1.759, P.STAHL)
	b.zylinder(-2.951, 5.067, -1.786, 1.689, 1.689, 0.258, P.PETROL, 10)
	for s: float in [-1, 1]:
		b.quader(-2.951 + s * 0.439, 5.325, -1.786, 0.218, 0.035, 1.798, P.KALK)
	b.quader(-2.951, 5.325, -1.786, 0.713, 0.035, 0.212, P.KALK)
	I.tank(b, 2.754, 3.308, 1.529, 1.035, 1.622, P.ORANGE)


static func _kai(b: B, plan: Bauplan) -> void:
	b.fundament(9.648, 7.493, 1.272, P.STAHL)
	_haus(b, -2.146, 0.15, -2.069, 3.514, P.SCHIEFER)
	for i: int in 4:
		Landschaft.haufen(b, Vector3(-3.611 + i * 0.982, 0.15, 0.545), Vector3(1.075, 1.811 - 0.206 * i, 1.174), P.KOHLE, i)
	for i: int in 7:
		b.quader(-3.241 + 1.081 * i, 0.15, 3.567, 0.305, 0.516, 0.354, P.EISEN)
		b.quader(-3.241 + 1.081 * i, 0.666, 3.567, 0.312, 0.086, 0.364, P.GELB)
	for s: float in [-1, 1]:
		b.quader(1.927 + 1.13 * s, 0.15, 1.819, 0.416, 0.287, 2.71, P.SCHIEFER)
		for z: float in [0.864, 2.775]:
			b.balken(Vector3(1.927 + 1.13 * s, 0.437, z), Vector3(1.927, 3.04, 1.819), 0.379, 0.325, P.ORANGE)
	b.zylinder(1.927, 2.736, 1.819, 1.183, 1.183, 0.412, P.EISEN)
	var kran := B.new()
	kran.quader(0, 0, 0, 1.891, 0.679, 2.762, P.GELB)
	kran.quader(0, 0.679, -0.084, 1.434, 1.082, 1.856, P.ORANGE)
	kran.fenster(0, 0.934, 0.859, 1.169, 0.648)
	kran.quader(0, 1.761, -0.084, 1.598, 0.128, 1.968, P.BETON)
	var spitze := Vector3(-1.32, 3.261, 2.815)
	for s: float in [-1, 1]:
		var fuss := Vector3(0.784 * s, 0.552, 0.79)
		kran.balken(fuss, spitze, 0.224, 0.293, P.GELB)
		kran.rohr(Vector3(0.511 * s, 1.889, -0.952), spitze, 0.066, P.EISEN)
		kran.rohr(spitze, spitze + Vector3(0.339 * s, -2.565, 0), 0.044, P.EISEN)
	kran.quader(-1.32, 0.173, 2.815, 1.054, 0.538, 0.716, P.SCHIEFER)
	plan.teil("Ausleger", kran.netz(), Vector3(1.927, 3.148, 1.819))


static func _kohle(b: B) -> void:
	b.fundament(6.626, 5.317, 0.914, P.STEIN)
	_haus(b, -1.087, 0.15, -1.403, 3.384, P.SCHIEFER)
	for i: int in 4:
		b.quader(-2.844 + i * 1.864, 0.15, 0.903, 0.178, 1.224, 2.793, P.BETON)
		if i == 3:
			break
		for j: int in 2:
			Landschaft.haufen(b, Vector3(-1.912 + i * 1.864, 0.15, 0.304 + j * 1.158),
					Vector3(0.949, 1.886 - j * 0.517, 0.971), P.KOHLE if i < 2 else P.BRAUNKOHLE, i + j)
	b.quader(2.127, 0.15, -1.278, 1.096, 2.913, 1.074, P.STAHL)
	b.balken(Vector3(2.127, 2.907, -1.278), Vector3(-2.43, 2.324, 1.088), 0.611, 0.276, P.GELB)
	b.quader(-2.43, 0.15, 1.088, 0.178, 2.177, 0.176, P.EISEN)


static func _gas(b: B) -> void:
	b.fundament(6.947, 5.661, 0.941)
	for i: int in 2:
		var x: float = -1.566 + 3.128 * i
		for s: float in [-1, 1]:
			for z: float in [-1.604, 0.173]:
				b.quader(x + 0.806 * s, 0.15, z, 0.241, 1.884, 0.24, P.STAHL)
		var mitte := Vector3(x, 2.146, -0.724)
		for j: int in 8:
			var a: float = PI * j / 8.0
			var c: float = PI * (j + 1) / 8.0
			var oben: Vector3 = mitte + Vector3.UP * 1.469 * cos(c)
			var unten: Vector3 = mitte + Vector3.UP * 1.469 * cos(a)
			b.rund(oben, unten, 1.469 * sin(c) if j < 7 else 0.046, 1.469 * sin(a), P.BLAU if j == 4 else P.WEISS, 14, false)
		b.zylinder(x, 3.567, -0.724, 0.294, 0.294, 0.251, P.STAHL)
		I.leitung(b, [Vector3(x, 2.131, 0.58), Vector3(x, 2.131, 1.281),
				Vector3(x, 0.718, 1.281), Vector3(x, 0.718, 2.061)], 0.168, P.GELB)
	b.rohr(Vector3(-2.514, 0.718, 2.061), Vector3(2.514, 0.718, 2.061), 0.206, P.PETROL)
	for x: float in [-2.143, 0, 2.143]:
		b.quader(x, 0.15, 2.061, 0.291, 0.533, 0.565, P.STAHL)


static func _fahrwerk(b: B) -> void:
	for z: float in [0.147, 1.681]:
		b.platte(-1.397, 0.438, z, 3.449, 0.742, 0.866, 0.226, P.EISEN)
		for j: int in 6:
			b.quader(-2.744 + 0.534 * j, 0.492, z, 0.177, 0.557, 0.917, P.STAHL)
	b.zylinder(-1.397, 1.18, 0.914, 1.146, 1.146, 0.521, P.STAHL)
	b.quader(-1.432, 1.701, 0.914, 3.64, 0.61, 1.831, P.GELB)
	b.quader(-2.286, 2.311, 0.914, 1.516, 1.113, 1.533, P.ORANGE)
	b.fenster(-2.286, 2.617, 1.694, 1.312, 0.589)
	var spitze := Vector3(-0.946, 5.052, 0.951)
	for x: float in [-1.76, -0.126]:
		b.balken(Vector3(x, 2.248, 0.951), spitze, 0.223, 0.253, P.GELB)
	for z: float in [0.708, 1.255]:
		b.balken(Vector3(-3.827, 3.18, z), Vector3(2.85, 2.153, z), 0.269, 0.481, P.ORANGE)
		b.rohr(spitze, Vector3(2.85, 2.153, z), 0.054, P.SCHIEFER)
		b.rohr(spitze, Vector3(-3.827, 3.18, z), 0.054, P.SCHIEFER)
	b.rohr(Vector3(2.85, 2.153, 0.781), Vector3(2.85, 2.153, 2.21), 0.212, P.STAHL)


static func zelle(b: B, plan: Bauplan, art: String) -> void:
	if art == "bagger":
		var teil := B.new()
		_fahrwerk(teil)
		var mass: float = 0.41
		var ursprung := Vector3(0, 0.438, 0.914)
		b.einsetzen(teil, -ursprung * mass, 0, mass)
		_rad(plan, (Vector3(2.85, 2.153, 2.014) - ursprung) * mass, true, mass)
		return
	var abbau: bool = art == "tagebau_abbau"
	var leer: bool = art == "tagebau_leer"
	var frei: bool = art == "tagebau_frei"
	var grund: Color = P.WIESE if frei else P.LAUB
	if leer or abbau:
		grund = P.SCHOTTER if leer else P.BRAUNKOHLE
	# Die Sohle bleibt oberhalb des Kartenbodens.
	for i: int in 6:
		var a: Vector3 = Vector3.BACK.rotated(Vector3.UP, i * TAU / 6)
		var c: Vector3 = a.rotated(Vector3.UP, TAU / 6)
		var h := Vector3.UP * 0.08
		b.dreieck(h, a * 2.5 + h, c * 2.5 + h, grund)
		b.flaeche(a * 2.5, c * 2.5, c * 2.5 + h, a * 2.5 + h, P.ERDE)
		if leer or abbau:
			for j: int in 3:
				var r: float = 2.5 - j * 0.25
				var oben := Vector3.UP * (0.08 + (3 - j) * (0.17 if abbau else 0.105))
				var innen: float = r - 0.25
				var f: Color = [P.ERDE, P.BRETTER, P.KOHLE][j] if abbau else [P.STEIN, P.KIES, P.GRANIT][j]
				b.flaeche(a * r + oben, c * r + oben, c * innen + oben, a * innen + oben, f)
				b.flaeche(a * innen + oben, c * innen + oben, c * innen + h, a * innen + h, f.darkened(0.18))
				b.flaeche(a * r + h, c * r + h, c * r + oben, a * r + oben, f)
	if leer:
		b.zylinder(-0.45, 0.08, 0.12, 0.96, 0.94, 0.026, P.WASSER)
		Landschaft.haufen(b, Vector3(0.89, 0.08, -0.5), Vector3(0.47, 0.36, 0.62), P.STEIN, 0.8)
	elif not abbau:
		for i: int in (3 if frei else 8):
			var p := Vector3(1.37, 0.08, 0).rotated(Vector3.UP, i * 2.4)
			Landschaft.busch(b, p, 0.42 if frei else 0.67)
			if not frei and i % 2 == 0:
				b.zylinder(p.x, 0.08, p.z, 0.51, 0.04, 1.37 + i * 0.08, P.FICHTE, 6)
		if not frei:
			b.zylinder(0, 0.08, 0, 0.81, 0.8, 0.04, P.WASSER)

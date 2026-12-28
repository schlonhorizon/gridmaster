extends RefCounted
## Bewegliche Teile eines Lagers teilen sich ihre Geometrie über alle Instanzen.
const B := preload("res://modelle/baukasten.gd")
const P := preload("res://modelle/palette.gd")
const Bauplan := preload("res://modelle/bauplan.gd")
const Landschaft := preload("res://modelle/landschaft.gd")
const HUB := 2.45
static var _halden: Dictionary[String, Mesh] = {}


static func baue(b: B, plan: Bauplan, art: String) -> void:
	var n: int = art.get_slice_count("_")
	var stufe: int = 1 if n == 2 else (2 if art.ends_with("_m") else 3)
	var breite: float = [6.0, 7.4, 9.0][stufe - 1]
	var tiefe: float = [4.9, 5.9, 7.1][stufe - 1]
	b.fundament(breite, tiefe, 0.62, P.SCHOTTER)
	if art.begins_with("lager_k"):
		_kohle(b, plan, stufe, breite, tiefe)
	else:
		_tanks(b, plan, stufe, art.begins_with("lager_g"), breite, tiefe)


static func stelle(knoten: Node3D, anteil: float, roh: String) -> void:
	var f: float = clampf(anteil, 0, 1)
	var halde := knoten.get_node_or_null("Halde") as MeshInstance3D
	if halde != null:
		if not roh.is_empty():
			var art: String = halde.mesh.resource_name.get_slice("/", 0)
			halde.mesh = _halden[art + ("/braun" if roh == "braunkohle" else "/stein")]
		halde.visible = f > 0
		halde.scale.y = maxf(0.001, sqrt(f))
		return
	var dach := knoten.get_node_or_null("Deckel") as MeshInstance3D
	if dach != null:
		dach.position.y = 0.42 + HUB * f
		var glocke := knoten.get_node_or_null("Glocke") as MeshInstance3D
		if glocke != null:
			glocke.scale.y = dach.position.y - glocke.position.y


static func _kohle(b: B, plan: Bauplan, stufe: int, w: float, t: float) -> void:
	var art: String = ["lager_k", "lager_k_m", "lager_k_g"][stufe - 1]
	var span: float = (w - 0.92) / (stufe + 1)
	for roh: String in ["stein", "braun"]:
		var berg := B.new()
		var farbe: Color = P.BRAUNKOHLE if roh == "braun" else P.KOHLE
		for i: int in stufe + 1:
			var x: float = (i - stufe * 0.5) * span
			for j: int in 2:
				Landschaft.haufen(berg, Vector3(x, 0, 0.21 + j * (t - 2) * 0.27),
						Vector3(span * 0.56, 2.43 - j * 0.68 + (i % 2) * 0.29, (t - 2) * 0.34),
						farbe.lightened(0.046 * ((i + j) % 2)), i + j)
		var mesh: Mesh = berg.netz()
		mesh.resource_name = art + "/" + roh
		_halden[mesh.resource_name] = mesh
	plan.teil("Halde", _halden[art + "/stein"], Vector3.UP * 0.15)
	for s: float in [-1, 1]:
		b.quader(s * (w * 0.5 - 0.35), 0.15, 0.43, 0.21, 0.77, t - 1.86, P.BETON)
	var z: float = 1.03 - t * 0.5
	b.quader(-1.25, 0.15, z, 2.71, 1.46, 1.21, P.PUTZ)
	b.quader(-1.25, 1.61, z, 2.85, 0.18, 1.39, P.SCHIEFER)
	b.fensterband(Vector3(-2.39, 0.81, z + 0.62), Vector3(-0.2, 0.81, z + 0.62), 0.52, 4, 0.09)
	b.quader(1.48, 0.15, z, 1.01, 3.28, 1.08, P.STAHL)
	var a := Vector3(1.48, 3.43, z)
	var c := Vector3(-w * 0.28, 3.17, 0.62)
	b.balken(a, c, 0.64, 0.23, P.GELB)
	b.balken(a + Vector3.UP * 0.13, c + Vector3.UP * 0.13, 0.38, 0.06, P.EISEN)
	b.quader(c.x, 0.15, c.z, 0.15, 3.02, 0.15, P.STAHL)


static func _tanks(b: B, plan: Bauplan, n: int, gas: bool, w: float, t: float) -> void:
	var deckel := B.new()
	var mantel := B.new()
	var r: float = [1.84, 1.54, 1.37][n - 1]
	var farbe: Color = P.BLAU if gas else P.ORANGE
	var z: float = 0.43 - t * 0.5
	b.rohr(Vector3(-w * 0.39, 0.52, z), Vector3(w * 0.39, 0.52, z), 0.15, farbe)
	for i: int in n:
		var x: float = (i - (n - 1) * 0.5) * (2 * r + 0.21)
		var ort := Vector3(x, 0, 0.23)
		b.zylinder(x, 0.15, ort.z, r + 0.09, r + 0.09, 0.19, P.STAHL, 16)
		b.rohr(Vector3(x, 0.52, z), Vector3(x, 0.52, ort.z - r + 0.16), 0.12, farbe)
		if gas:
			mantel.zylinder(x, 0, ort.z, r - 0.11, r - 0.11, 1, P.KESSEL, 16)
			for j: int in 8:
				var p: Vector3 = ort + Vector3.RIGHT.rotated(Vector3.UP, j * PI / 4) * r
				b.quader(p.x, 0.34, p.z, 0.117, 2.94, 0.117, P.STAHL)
			b.rund(ort + Vector3.UP * 3.19, ort + Vector3.UP * 3.31, r + 0.06, r + 0.06, P.STAHL, 16, false)
			b.rund(ort + Vector3.UP * 3.19, ort + Vector3.UP * 3.31, r + 0.06, r + 0.06, P.STAHL, 16, false, true)
			deckel.kuppel(x, 0.13, ort.z, r - 0.08, 0.43, P.WEISS, 16, 3)
		else:
			var a := ort + Vector3.UP * 0.34
			var c := ort + Vector3.UP * 3.07
			b.rund(a, c, r, r, P.PUTZ, 16, false)
			b.rund(a, c, r - 0.03, r - 0.03, P.SCHIEFER, 16, false, true)
			b.rund(c - Vector3.UP * 0.19, c, r + 0.02, r + 0.02, farbe, 16, false)
			b.rund(c, c + Vector3.UP * 0.01, r + 0.02, r - 0.04, P.STAHL, 16, false)
			deckel.zylinder(x, 0.13, ort.z, r * 0.71, r * 0.71, 0.038, P.SILBER, 16)
			deckel.zylinder(x, 0.168, ort.z, 0.26, 0.22, 0.09, P.EISEN)
		deckel.zylinder(x, 0, ort.z, r - 0.06, r - 0.06, 0.13, farbe, 16)
		# Mitlaufender Schwimmer außen, auch bei flacher Kameraneigung ablesbar.
		b.quader(x, 0.18, ort.z + r + 0.06, 0.38, 3.02, 0.13, P.EISEN)
		deckel.quader(x, -0.07, ort.z + r + 0.18, 0.57, 0.31, 0.16, P.GELB)
	plan.teil("Deckel", deckel.netz(), Vector3.UP * (0.42 + HUB))
	if gas:
		plan.teil("Glocke", mantel.netz(), Vector3.UP * 0.32)

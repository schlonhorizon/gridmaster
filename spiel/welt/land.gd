class_name Land
extends Node3D
## Gelaende, Wasser und Feldgrenzen. Kennt danach die Hoehe an jeder Stelle ohne erneutes Rechnen.

const SCHRITT := 2.0
const RAND := 62.0
const SPIEGEL := -0.85
const KARTE_N := 144

const WIESE := ["#97c47a", "#9dca80", "#90bf73", "#a4cd85"]
const FELD := ["#d8cd88", "#b7cd7d", "#c5d38a", "#a6c97a", "#d0c37f"]
const WALD := ["#83b16d", "#7baa67", "#8bb874"]
const FELS := ["#aaa598", "#b5b0a4", "#a09b8e"]
const REVIER := ["#b89c78", "#ab8f6e", "#c0a883"]

## Hoehen, Flussabstand und Bodenart je Gitterpunkt
var x0 := 0.0
var z0 := 0.0
var nx := 0
var nz := 0
var hoehen := PackedFloat32Array()
var _px := PackedFloat32Array()
var _pz := PackedFloat32Array()
var _fluss := PackedFloat32Array()
var _boden := PackedColorArray()

var grenzen: Dictionary = {}
var _anteil: Dictionary = {}
var _zellen := PackedInt32Array()
var _misch := PackedFloat32Array()
var _weg := PackedByteArray()
var _namen: Array[String] = []
var _bild: Image
var _textur: ImageTexture
var _grenz_ziel: Dictionary = {}


func baue() -> void:
	var f := Spiel.felder()
	var lx := INF
	var hx := -INF
	var lz := INF
	var hz := -INF
	for i: String in f:
		_namen.append(i)
		_anteil[i] = 1.0 if Spiel.gehoert(i) else 0.0
		lx = minf(lx, f[i].x)
		hx = maxf(hx, f[i].x)
		lz = minf(lz, f[i].z)
		hz = maxf(hz, f[i].z)
	x0 = lx - RAND
	z0 = lz - RAND
	nx = ceili((hx + RAND - x0) / SCHRITT) + 1
	nz = ceili((hz + RAND - z0) / SCHRITT) + 1
	_rechne_gitter()
	_baue_boden()
	_baue_wasser()
	_baue_karte()
	_baue_grenzen()


func _rechne_gitter() -> void:
	var n := nx * nz
	hoehen.resize(n)
	_px.resize(n)
	_pz.resize(n)
	_fluss.resize(n)
	_boden.resize(n)
	var zeilen: Array = []
	zeilen.resize(nz)
	var auftrag := WorkerThreadPool.add_group_task(func(j: int) -> void: zeilen[j] = _zeile(j), nz, -1, true)
	WorkerThreadPool.wait_for_group_task_completion(auftrag)
	for j in nz:
		var z: Array = zeilen[j]
		for i in nx:
			var k := j * nx + i
			_px[k] = z[0][i]
			_pz[k] = z[1][i]
			hoehen[k] = z[2][i]
			_fluss[k] = z[3][i]
			_boden[k] = z[4][i]


func _zufall(a: float, b: float) -> float:
	var v := sin(a * 127.1 + b * 311.7) * 43758.5453
	return v - floorf(v)


func _zeile(j: int) -> Array:
	var ax := PackedFloat32Array()
	var az := PackedFloat32Array()
	var ah := PackedFloat32Array()
	var af := PackedFloat32Array()
	var ab := PackedColorArray()
	for i in nx:
		var rand := i == 0 or j == 0 or i == nx - 1 or j == nz - 1
		var x := x0 + i * SCHRITT + (0.0 if rand else (_zufall(i, j) - 0.5) * 0.7)
		var z := z0 + j * SCHRITT + (0.0 if rand else (_zufall(j, i + 7) - 0.5) * 0.7)
		var w := Spiel.R.gelaende(x, z)
		ax.append(x)
		az.append(z)
		ah.append(Spiel.R.hoehe(x, z))
		af.append(Spiel.R.fluss_abstand(x, z))
		## r: Meer, g: Wald und Berg, b: Revier, a: Ebene und Kueste
		ab.append(Color(w.get("M", 0.0), w.get("W", 0.0) + w.get("G", 0.0), w.get("C", 0.0), w.get("E", 0.0) + w.get("K", 0.0)))
	return [ax, az, ah, af, ab]


## Hoehe des gebauten Bodens, liegt genau auf den Dreiecken (bis auf das leichte Verrutschen der Punkte).
func hoehe(x: float, z: float) -> float:
	var u := clampf((x - x0) / SCHRITT, 0.0, nx - 1.001)
	var v := clampf((z - z0) / SCHRITT, 0.0, nz - 1.001)
	var i := int(u)
	var j := int(v)
	var a := u - i
	var b := v - j
	var k := j * nx + i
	return lerpf(lerpf(hoehen[k], hoehen[k + 1], a), lerpf(hoehen[k + nx], hoehen[k + nx + 1], a), b)


## Richtung zum naechsten Wasser, als Drehung um die Hochachse: So dreht man +Z dorthin.
## NAN, wenn weit und breit keines ist.
func zum_wasser(x: float, z: float) -> float:
	for stufe in range(2, 41):
		var w := stufe * 0.8
		var summe := Vector2.ZERO
		for i in 48:
			var r := Vector2.from_angle(TAU * i / 48.0)
			if hoehe(x + r.x * w, z + r.y * w) < SPIEGEL - 0.05:
				summe += r
		if summe.length() > 0.3:
			return atan2(summe.x, summe.y)
	return NAN


## Wie hoehe, aber nie unter dem Wasserspiegel.
func boden(x: float, z: float) -> float:
	return maxf(SPIEGEL, hoehe(x, z))


func fluss(x: float, z: float) -> float:
	var i := clampi(roundi((x - x0) / SCHRITT), 0, nx - 1)
	var j := clampi(roundi((z - z0) / SCHRITT), 0, nz - 1)
	return _fluss[j * nx + i]


func bodenart(x: float, z: float) -> Color:
	var i := clampi(roundi((x - x0) / SCHRITT), 0, nx - 1)
	var j := clampi(roundi((z - z0) / SCHRITT), 0, nz - 1)
	return _boden[j * nx + i]


func _farbe(a: int, b: int, c: int) -> Color:
	var ha := hoehen[a]
	var hb := hoehen[b]
	var hc := hoehen[c]
	var x := (_px[a] + _px[b] + _px[c]) / 3.0
	var z := (_pz[a] + _pz[b] + _pz[c]) / 3.0
	var y := (ha + hb + hc) / 3.0
	var w := (_boden[a] + _boden[b] + _boden[c]) / 3.0
	var steil := maxf(ha, maxf(hb, hc)) - minf(ha, minf(hb, hc))
	var h := _zufall(floorf(x / 7.0), floorf(z / 7.0))
	var fein := _zufall(x * 1.7, z * 2.3)
	var f: Color
	if y < -0.3:
		f = Color("#dccb9d")
	elif y < 0.32 and (w.r > 0.2 or _fluss[a] < 5.0):
		f = Color("#e9d9ab")
	elif y > 21.0:
		f = Color("#f0f3f4")
	elif y > 13.0 or steil > 3.4:
		f = Color(FELS[int(h * 3.0)])
	elif w.b > 0.55:
		f = Color(REVIER[int(h * 3.0)])
	elif w.g > 0.5:
		f = Color(WALD[int(h * 3.0)])
	else:
		var cx := floorf((x + z * 0.2) / 9.0)
		var cz := floorf((z - x * 0.1) / 6.0)
		var acker := _zufall(cx + 3.0, cz)
		if w.a > 0.5 and acker > 0.6:
			f = Color(FELD[int(acker * 97.0) % 5])
		else:
			f = Color(WIESE[int(h * 4.0)])
	return f.lightened((fein - 0.5) * 0.05) if fein > 0.5 else f.darkened((0.5 - fein) * 0.05)


func _baue_boden() -> void:
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	for j in nz - 1:
		for i in nx - 1:
			var a := j * nx + i
			var b := a + nx
			var e := b + 1
			var g := a + 1
			var drei := [a, g, b, g, e, b] if (i + j) & 1 else [a, g, e, a, e, b]
			for t: int in [0, 3]:
				var u: int = drei[t]
				var v: int = drei[t + 1]
				var w: int = drei[t + 2]
				var pu := Vector3(_px[u], hoehen[u], _pz[u])
				var pv := Vector3(_px[v], hoehen[v], _pz[v])
				var pw := Vector3(_px[w], hoehen[w], _pz[w])
				var nn := (pw - pu).cross(pv - pu).normalized()
				var f := _farbe(u, v, w)
				p.append_array([pu, pv, pw])
				n.append_array([nn, nn, nn])
				c.append_array([f, f, f])
	var netz := ArrayMesh.new()
	var feld := []
	feld.resize(Mesh.ARRAY_MAX)
	feld[Mesh.ARRAY_VERTEX] = p
	feld[Mesh.ARRAY_NORMAL] = n
	feld[Mesh.ARRAY_COLOR] = c
	netz.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, feld)
	var m := MeshInstance3D.new()
	m.mesh = netz
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://welt/shader/land.gdshader")
	m.material_override = mat
	add_child(m)


func _baue_wasser() -> void:
	var bild := Image.create_from_data(nx, nz, false, Image.FORMAT_RF, hoehen.to_byte_array())
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://welt/shader/wasser.gdshader")
	mat.set_shader_parameter("hoehen", ImageTexture.create_from_image(bild))
	mat.set_shader_parameter("rahmen", Vector4(x0 - SCHRITT * 0.5, z0 - SCHRITT * 0.5, nx * SCHRITT, nz * SCHRITT))
	mat.set_shader_parameter("spiegel", SPIEGEL)
	var e := PlaneMesh.new()
	e.size = Vector2(3000, 3000)
	var m := MeshInstance3D.new()
	m.mesh = e
	m.position.y = SPIEGEL
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


# ---------- Was mir gehoert ----------
func _baue_karte() -> void:
	var f := Spiel.felder()
	var k := Spiel.R.karte()
	var r: float = k.R
	var lang := maxf(nx, nz) * SCHRITT
	RenderingServer.global_shader_parameter_set("eigen_rahmen", Vector4(x0, z0, lang, lang))
	_zellen.resize(KARTE_N * KARTE_N * 2)
	_misch.resize(KARTE_N * KARTE_N)
	_weg.resize(KARTE_N * KARTE_N)
	var c0: int = int(f[k.start].c)
	var r0: int = int(f[k.start].r)
	var breit := sqrt(3.0) * r
	var mitten: Array[Vector2] = []
	var wer: Array[int] = []
	for rr in range(-3, 14):
		for cc in range(-4, 14):
			var i := -1
			for q in _namen.size():
				if int(f[_namen[q]].c) == cc and int(f[_namen[q]].r) == rr:
					i = q
			mitten.append(Vector2(breit * (cc - c0 + ((rr & 1) - (r0 & 1)) * 0.5), r * 1.5 * (rr - r0)))
			wer.append(i)
	for j in KARTE_N:
		for i in KARTE_N:
			var p := Vector2(x0 + (i + 0.5) / KARTE_N * lang, z0 + (j + 0.5) / KARTE_N * lang)
			var a := -1
			var b := -1
			var da := INF
			var db := INF
			var df := INF
			for q in mitten.size():
				var e := p.distance_to(mitten[q])
				if wer[q] >= 0:
					df = minf(df, e)
				if e < da:
					db = da
					b = a
					da = e
					a = q
				elif e < db:
					db = e
					b = q
			var o := j * KARTE_N + i
			_zellen[o * 2] = wer[a]
			_zellen[o * 2 + 1] = wer[b]
			_misch[o] = smoothstep(0.0, 5.5, (db - da) * 0.5)
			_weg[o] = int(255.0 * smoothstep(r * 0.98, r * 1.62, df))
	_zeichne_karte()


func _zeichne_karte() -> void:
	var roh := PackedByteArray()
	roh.resize(KARTE_N * KARTE_N * 2)
	var wert := PackedFloat32Array()
	for i in _namen:
		wert.append(_anteil[i])
	wert.append(0.0)
	for o in KARTE_N * KARTE_N:
		var p := wert[_zellen[o * 2]]
		var q := wert[_zellen[o * 2 + 1]]
		roh[o * 2] = int(255.0 * lerpf((p + q) * 0.5, p, _misch[o]))
		roh[o * 2 + 1] = _weg[o]
	_bild = Image.create_from_data(KARTE_N, KARTE_N, false, Image.FORMAT_RG8, roh)
	if _textur == null:
		_textur = ImageTexture.create_from_image(_bild)
		RenderingServer.global_shader_parameter_set("eigen_karte", _textur)
	else:
		_textur.update(_bild)


## Sofort umschalten, zum Beispiel nach dem Laden.
func besitz_sofort() -> void:
	for i in _namen:
		_anteil[i] = 1.0 if Spiel.gehoert(i) else 0.0
	_zeichne_karte()


func _process(dt: float) -> void:
	if _namen.is_empty():
		return
	var neu := false
	for i in _namen:
		var ziel := 1.0 if Spiel.gehoert(i) else 0.0
		if _anteil[i] != ziel:
			_anteil[i] = move_toward(_anteil[i], ziel, dt * 0.6)
			neu = true
	if neu:
		_zeichne_karte()
	for i in _namen:
		var g: Dictionary = grenzen[i]
		var z: float = _grenz_ziel.get(i, 0.0)
		if absf(g.w - z) > 0.002:
			g.w = lerpf(g.w, z, 1.0 - exp(-dt * 9.0))
			(g.m as MeshInstance3D).set_instance_shader_parameter("staerke", g.w)
			(g.m as MeshInstance3D).visible = g.w > 0.01


func zeige_grenze(feld: String, staerke: float) -> void:
	_grenz_ziel[feld] = staerke


## Ecken eines Feldes in der Ebene, fuer Grenzen und Netzplan.
func ecken(feld: String, anteil: float = 0.985) -> PackedVector2Array:
	var f: Dictionary = Spiel.felder()[feld]
	var r: float = float(Spiel.R.karte().R) * anteil
	var e := PackedVector2Array()
	for k in 6:
		var a := PI / 3.0 * k + PI / 6.0
		e.append(Vector2(f.x + cos(a) * r, f.z + sin(a) * r))
	return e


func _baue_grenzen() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://welt/shader/grenze.gdshader")
	for i in _namen:
		var aussen := ecken(i, 0.99)
		var innen := ecken(i, 0.965)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 6:
			for t in 24:
				var a := aussen[k].lerp(aussen[(k + 1) % 6], t / 24.0)
				var b := aussen[k].lerp(aussen[(k + 1) % 6], (t + 1) / 24.0)
				var c := innen[k].lerp(innen[(k + 1) % 6], t / 24.0)
				var e := innen[k].lerp(innen[(k + 1) % 6], (t + 1) / 24.0)
				for q: Array in [[a, -1.0], [b, -1.0], [e, 1.0], [a, -1.0], [e, 1.0], [c, 1.0]]:
					var p: Vector2 = q[0]
					st.set_uv(Vector2(q[1], 0))
					st.add_vertex(Vector3(p.x, boden(p.x, p.y) + 0.55, p.y))
		var m := MeshInstance3D.new()
		m.mesh = st.commit()
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		add_child(m)
		grenzen[i] = {m = m, w = 0.0}

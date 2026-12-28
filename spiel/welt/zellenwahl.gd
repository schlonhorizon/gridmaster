class_name Zellenwahl
extends Node3D
## Auswahl der Flaeche fuer einen Park: freie Zellen in den Farben der Guete, ziehen oder einzeln antippen.

signal neu

const BLOCK := 16.0
const NACHBARN := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 1)]

var land: Land
var orte: Orte
var kamera: Spielkamera
## Bauart des Parks, leer = nichts auszuwaehlen
var art := ""
## Der Park, der wachsen soll, leer = ein neuer
var ort := ""
## Gewaehlte Zellen: Kennung -> Zelle
var wahl: Dictionary = {}
## Zelle unter der Maus, leer ausserhalb
var unter: Dictionary = {}
var _alle: Dictionary = {}
var _offen: Array[Vector2i] = []
var _bloecke := Node3D.new()
var _geister := Node3D.new()
var _stoff := ShaderMaterial.new()
var _stoff_wahl := ShaderMaterial.new()
var _rand := MeshInstance3D.new()
var _finger := MeshInstance3D.new()
var _gewaehlt := MeshInstance3D.new()
var _von := Vector2.INF
var _vorher: Dictionary = {}


func _ready() -> void:
	_stoff.shader = preload("res://welt/shader/zellen.gdshader")
	_stoff_wahl.shader = _stoff.shader
	_stoff_wahl.render_priority = 1
	var weiss := ShaderMaterial.new()
	weiss.shader = preload("res://welt/shader/marke.gdshader")
	weiss.set_shader_parameter("farbe", Color(1, 0.98, 0.92, 0.95))
	weiss.render_priority = 2
	for m in [_rand, _finger]:
		m.material_override = weiss
	_gewaehlt.material_override = _stoff_wahl
	for m: MeshInstance3D in [_rand, _finger, _gewaehlt]:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
	add_child(_bloecke)
	add_child(_geister)
	visible = false


func hoechstens() -> int:
	var n := int(RegelnParks.park_werte(Spiel.s, art).max_zellen)
	return maxi(0, n - (Spiel.ort(ort).zellen as Array).size()) if ort else n


func oeffne(k: String, ort_: String = "") -> void:
	art = k
	ort = ort_
	wahl = {}
	unter = {}
	visible = true
	_lade()
	_zeige_wahl()


func schliesse() -> void:
	if art.is_empty():
		return
	art = ""
	ort = ""
	wahl = {}
	unter = {}
	_von = Vector2.INF
	_offen.clear()
	visible = false
	for l: Node in [_bloecke, _geister]:
		for k in l.get_children():
			k.queue_free()
	neu.emit()


## Der Spielstand hat sich geaendert: Was nicht mehr frei ist, faellt aus der Auswahl.
func erneuere() -> void:
	if art.is_empty():
		return
	if ort and Spiel.ort(ort).is_empty():
		schliesse()
		return
	for id: String in wahl.keys():
		if _zelle_bei(Vector2(wahl[id].x, wahl[id].z)).is_empty():
			wahl.erase(id)
	_lade()
	_zeige_wahl()


## Alle Bloecke der eigenen Gebiete, der naechste zuletzt, weil von hinten genommen wird.
func _lade() -> void:
	for k in _bloecke.get_children():
		k.queue_free()
	_alle.clear()
	_offen.clear()
	var r := float(Spiel.R.karte().R) + BLOCK * 0.5
	var da := {}
	var fern: Array = []
	for f: String in Spiel.s.own:
		var m := Vector2(Spiel.felder()[f].x, Spiel.felder()[f].z)
		for j in range(floori((m.y - r) / BLOCK), ceili((m.y + r) / BLOCK) + 1):
			for i in range(floori((m.x - r) / BLOCK), ceili((m.x + r) / BLOCK) + 1):
				var b := Vector2i(i, j)
				if not da.has(b) and Vector2(b * BLOCK).distance_to(m) < r + BLOCK:
					da[b] = true
					fern.append([-Vector2(b * BLOCK).distance_squared_to(kamera.ort), b])
	fern.sort()
	for e: Array in fern:
		_offen.append(e[1])


func _process(_dt: float) -> void:
	var bis := Time.get_ticks_usec() + 4000
	while not _offen.is_empty() and Time.get_ticks_usec() < bis:
		_block(_offen.pop_back())


func _block(b: Vector2i) -> void:
	var m := Vector2(b) * BLOCK
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for z: Dictionary in Spiel.R.parkzellen(Spiel.s, art, m.x, m.y, BLOCK * 0.72):
		if not z.frei or absf(float(z.x) - m.x) > BLOCK * 0.5 or absf(float(z.z) - m.y) > BLOCK * 0.5 or _alle.has(z.id):
			continue
		_alle[z.id] = z
		_sechseck(st, Vector2(z.x, z.z), farbe(float(z.guete)), 0.3)
		n += 1
	if n == 0:
		return
	var k := MeshInstance3D.new()
	k.mesh = st.commit()
	k.material_override = _stoff
	k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bloecke.add_child(k)


func farbe(guete: float) -> Color:
	return Bauen.farbe_guete(1.05 + 0.35 * guete if art == "tagebau" else guete)


## Sechseck, das dem Boden folgt: jede der sechs Seiten in vier Dreiecken
func _sechseck(st: SurfaceTool, m: Vector2, f: Color, hoch: float) -> void:
	const TIEF := Parkbild.R * 0.8660254
	st.set_color(f.srgb_to_linear())
	for i in 6:
		var a := Vector2.from_angle(PI / 6.0 + PI / 3.0 * i) * Parkbild.R
		var b := Vector2.from_angle(PI / 6.0 + PI / 3.0 * (i + 1)) * Parkbild.R
		var p := [Vector2.ZERO, a * 0.5, b * 0.5, a, (a + b) * 0.5, b]
		var tief := [TIEF, TIEF * 0.5, TIEF * 0.5, 0.0, 0.0, 0.0]
		for e: int in [0, 1, 2, 1, 3, 4, 1, 4, 2, 2, 4, 5]:
			var q: Vector2 = m + p[e]
			st.set_uv(Vector2(tief[e], 0))
			st.add_vertex(Vector3(q.x, maxf(land.boden(q.x, q.y), Land.SPIEGEL) + hoch, q.y))


## Die Zelle an dieser Stelle, leer, wenn dort nichts gebaut werden kann
func _zelle_bei(p: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var nah := INF
	for z: Dictionary in Spiel.R.parkzellen(Spiel.s, art, p.x, p.y, Parkbild.R + 0.2):
		var d := Vector2(z.x, z.z).distance_squared_to(p)
		if d < nah:
			nah = d
			best = z
	return best


func ziele(p: Vector2) -> void:
	RenderingServer.global_shader_parameter_set("raster_maus", p)
	var z := _zelle_bei(p)
	if z.get("id", "") == unter.get("id", ""):
		return
	unter = z
	_finger.visible = z.get("frei", false)
	if _finger.visible:
		_finger.mesh = orte.parks.band(Parkbild.umriss([Vector2(z.x, z.z)]), 0.13, 0.5)


# ---------- Auswaehlen ----------
static func _qr(id: String) -> Vector2i:
	return Vector2i(int(id.get_slice(",", 0)), int(id.get_slice(",", 1)))


## Zellen, an die sich anbauen laesst: die gewaehlten und die des Parks, der waechst
func _kern() -> Dictionary:
	var aus := {}
	for id: String in wahl:
		aus[_qr(id)] = true
	if ort:
		for z: Dictionary in Spiel.ort(ort).zellen:
			aus[_qr(z.id)] = true
	return aus


static func _grenzt(kern: Dictionary, q: Vector2i) -> bool:
	return NACHBARN.any(func(n: Vector2i) -> bool: return kern.has(q + n))


## Ein Klick waehlt eine Zelle an oder ab. Liegt sie abseits, beginnt dort eine neue Flaeche.
func tippe(p: Vector2) -> String:
	var z := _zelle_bei(p)
	if z.is_empty():
		return ""
	if wahl.has(z.id):
		wahl.erase(z.id)
	else:
		if not z.frei:
			return z.grund
		var kern := _kern()
		if not kern.is_empty() and not _grenzt(kern, _qr(z.id)):
			if ort:
				return "grund.flaeche_nicht_zusammenhaengend"
			wahl = {}
		if wahl.size() >= hoechstens():
			return "grund.park_zu_gross|%d" % int(RegelnParks.park_werte(Spiel.s, art).max_zellen)
		wahl[z.id] = z
	_zeige_wahl()
	return ""


func beginne(p: Vector2) -> void:
	_von = p
	_vorher = wahl.duplicate()


## Rechteck im Blick der Kamera. Von der Stelle aus, an der gedrueckt wurde, waechst die Flaeche bis zur erlaubten Groesse.
func ziehe(p: Vector2) -> void:
	if _von == Vector2.INF:
		return
	var w := kamera.global_rotation.y
	var r := Rect2(_von.rotated(w), Vector2.ZERO).expand(p.rotated(w)).grow(0.6)
	var drin: Array = []
	for z: Dictionary in _alle.values():
		var q := Vector2(z.x, z.z)
		if r.has_point(q.rotated(w)):
			drin.append([q.distance_squared_to(_von), z.id])
	drin.sort()
	wahl = _vorher.duplicate()
	var kern := _kern()
	if not kern.is_empty() and not ort and not drin.any(func(e: Array) -> bool: return kern.has(_qr(e[1])) or _grenzt(kern, _qr(e[1]))):
		wahl = {}
		kern = {}
	var platz := hoechstens()
	var dazu := true
	while dazu and wahl.size() < platz:
		dazu = false
		for e: Array in drin:
			var q := _qr(e[1])
			if kern.has(q) or not kern.is_empty() and not _grenzt(kern, q):
				continue
			kern[q] = true
			wahl[e[1]] = _alle[e[1]]
			dazu = true
			if wahl.size() >= platz:
				break
	_zeige_wahl()


func ende() -> void:
	_von = Vector2.INF


func zieht() -> bool:
	return _von != Vector2.INF


## Gute freie Zellen in diesem Ausschnitt, von wo nach wo man ziehen koennte: [Bildpunkt, Bildpunkt]
func vorschlag(drin: Rect2, im_bild: Callable) -> Array:
	var best := {}
	var wert := -INF
	for z: Dictionary in _alle.values():
		var p: Vector2 = im_bild.call(z.x, z.z, land.hoehe(z.x, z.z))
		## Lieber gut im Blick als ein wenig windiger.
		var w := float(z.guete) - p.distance_to(drin.get_center()) / drin.size.x * 0.3
		if z.frei and w > wert and drin.has_point(p):
			wert = w
			best = z
	if best.is_empty():
		return []
	var a: Vector2 = im_bild.call(best.x, best.z, land.hoehe(best.x, best.z))
	var b := a + Vector2(90, 60)
	for z: Dictionary in _alle.values():
		if z.frei and Vector2(z.x - best.x, z.z - best.z).length() < 14.0:
			var q: Vector2 = im_bild.call(z.x, z.z, land.hoehe(z.x, z.z))
			if q.distance_to(a) > b.distance_to(a):
				b = q
	return [a, b]


## Zu einer schon bekannten Stelle, zum Beispiel aus dem Auswahlrad
func nimm_stelle(p: Vector2) -> void:
	var z := _zelle_bei(p)
	if z.get("frei", false):
		wahl = {z.id: z}
		_zeige_wahl()


func ids() -> Array:
	return wahl.keys()


func _zeige_wahl() -> void:
	for k in _geister.get_children():
		k.queue_free()
	_gewaehlt.visible = not wahl.is_empty()
	var kanten: Array = []
	if ort:
		kanten = (Spiel.ort(ort).zellen as Array).map(func(z: Dictionary) -> Vector2: return Vector2(z.x, z.z))
	if not wahl.is_empty():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var form := "tagebau_abbau" if art == "tagebau" else Parkbild.modell(art, float(RegelnParks.park_werte(Spiel.s, art).mw))
		for z: Dictionary in wahl.values():
			var p := Vector2(z.x, z.z)
			kanten.append(p)
			_sechseck(st, p, Color(1, 1, 1, 0.34), 0.36)
			var g := Modelle.erzeuge(form)
			g.position = Vector3(p.x, Land.SPIEGEL if art == "seepark" else land.hoehe(p.x, p.y) + 0.1, p.y)
			for c in g.get_children():
				if c is MeshInstance3D:
					(c as MeshInstance3D).material_override = orte.stoff()
					(c as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					(c as MeshInstance3D).set_instance_shader_parameter("faerbung", Color(Bauen.FARBE_JA, 0.28))
					(c as MeshInstance3D).set_instance_shader_parameter("glut", 0.18)
			_geister.add_child(g)
		_gewaehlt.mesh = st.commit()
	_rand.visible = not kanten.is_empty()
	if _rand.visible:
		_rand.mesh = orte.parks.band(Parkbild.umriss(kanten), 0.16, 0.5)
	neu.emit()


# ---------- Was die Flaeche bringt ----------
## Vorschau der Regeln. Beim Erweitern zaehlt nur, was dazukommt, der Grund gilt fuer den ganzen Park.
func vorschau() -> Dictionary:
	var v: Dictionary = Spiel.R.park_vorschau(Spiel.s, art, ids())
	if ort:
		v = v.duplicate()
		v.anschluss_kosten = 0.0
		var k: Dictionary = Spiel.s.duplicate()
		k.sites = (Spiel.s.sites as Dictionary).duplicate()
		k.sites[ort] = (Spiel.ort(ort) as Dictionary).duplicate(true)
		v.grund = Spiel.R.erweitere_park(k, ort, ids())
	elif str(v.grund).begins_with("grund.kein_geld"):
		v.grund = ""
	return v

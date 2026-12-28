class_name Bauen
extends Node3D
## Bauvorschau am Raster und das Ziehen von Leitungen. Fragt nur, gebaut wird in Spiel.

const FARBE_JA := Color("#1d9a6c")
const FARBE_NEIN := Color("#d0402b")
const FARBE_KNAPP := Color("#f2a81d")
const KARTE_LEER := Color("#efe9dc")
## Farben der Karten fuer das, was im Boden liegt
const VORKOMMEN := {kohle = Color("#3a2c26"), gas = Color("#e0681c"), oel = Color("#4c3a66"), waerme = Color("#cf3558"), braunkohle = Color("#3a2c26"), steinkohle = Color("#3a2c26"), gas_oel = Color("#4c3a66")}

var land: Land
var orte: Orte
var kamera: Spielkamera

## Bauwerk in der Hand, leer = keins
var werkzeug := ""
var platz := Vector2.INF
var grund := ""
var guete := 0.0
## Was dort wirklich entsteht: Bei Staumauern gibt die Stelle die Groesse vor.
var gezeigt := ""
## Flaeche eines Parks, solange einer geplant wird
var zellen := Zellenwahl.new()
## Freie Stellen fuer Staumauern
var _stellen: Array = []
## "kasse" oder "projekt"
var zahlen := "kasse"
## Angebot der Bank fuer die Stelle unter der Maus, leer ohne Projektkredit
var angebot: Dictionary = {}
var anschluss: Dictionary = {}

## In der Leiste gewaehlte Spannung, -1 = was passt
var wunsch := -1
## In der Leiste gewaehlte Leitungsart, siehe Leitungsart
var wie := Leitungsart.EINFACH

## Leitung, die gerade gezogen wird: von, nach, wunsch, plan, linie, stelle.
## linie ist eine bestehende Leitung, von der abgezweigt wird, oder -1. Zieht man aus ihr heraus, ist von leer.
var zug: Dictionary = {}

## Dasselbe fuer den Netzplan, der flach gezeichnet wird: Weg der Vorschau, moegliche Ziele, gedachter Platz
var weg: Array = []
var weg_farbe := Color.WHITE
var moeglich: Array[String] = []
var reichweite := 0.0
var gedacht := Vector2.INF

## Das Raster zeichnet der Shader von Boden und Wasser, hier entsteht nur die Karte dafuer.
var _raster: Image
var _raster_bild: ImageTexture
var _raster_ecke := Vector2i.ZERO
var _raster_an := 0.0
## Kartenansicht: "", wind, sonne, kohle, gas, oel oder waerme
var ansicht := ""
var _ansicht_an := 0.0
var _werte: Dictionary = {}
var _bilder: Dictionary = {}
var _offen: Array[Vector2i] = []
var _zellen: Dictionary = {}
var _geist: Node3D
var _band := MeshInstance3D.new()
var _band_stoff := ShaderMaterial.new()
var _knoten := MeshInstance3D.new()
var _kreis := MeshInstance3D.new()
var _kreis_stoff := ShaderMaterial.new()
var _ringe: Array[MeshInstance3D] = []
var _ring_ja := ShaderMaterial.new()
var _ring_wahl := ShaderMaterial.new()
var _wahl := MeshInstance3D.new()
var _wahl_id := ""


func _ready() -> void:
	for m: ShaderMaterial in [_band_stoff, _kreis_stoff, _ring_ja, _ring_wahl]:
		m.shader = preload("res://welt/shader/marke.gdshader")
	_kreis_stoff.set_shader_parameter("farbe", Color(1, 1, 1, 0.45))
	_kreis_stoff.set_shader_parameter("strich", 3.0)
	_ring_ja.set_shader_parameter("farbe", Color(FARBE_JA, 0.9))
	_ring_wahl.set_shader_parameter("farbe", Color(1, 0.98, 0.92, 0.95))
	_band.material_override = _band_stoff
	_kreis.material_override = _kreis_stoff
	_wahl.material_override = _ring_wahl
	_knoten.material_override = orte.stoff()
	for k: GeometryInstance3D in [_band, _kreis, _wahl, _knoten]:
		k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		k.visible = false
		add_child(k)
	zellen.land = land
	zellen.orte = orte
	zellen.kamera = kamera
	add_child(zellen)


# ---------- Bauwerk setzen ----------
func nimm(k: String) -> void:
	lege_weg()
	lass_leitung()
	werkzeug = k
	gezeigt = k
	platz = Vector2.INF
	if ist_park(k):
		_lade_karte(_soll_karte())
		zellen.oeffne(k)
		return
	if Spiel.arten[k].get("kueste", 0):
		Kueste.beginne(land)
	_baue_geist(k)
	_geist.visible = false
	_lade_karte(_soll_karte())
	erneuere()


static func ist_park(k: String) -> bool:
	return bool(Spiel.arten.get(k, {}).get("flaeche", 0))


## Einem Park weitere Zellen geben
func erweitere(id: String) -> void:
	lege_weg()
	lass_leitung()
	werkzeug = Spiel.ort(id).k
	gezeigt = werkzeug
	platz = Vector2.INF
	zellen.oeffne(werkzeug, id)


## Freie Stelle fuer eine Staumauer in der Naehe, sonst leer
static func wasserstelle(p: Vector2, weit: float) -> Dictionary:
	var best: Dictionary = {}
	for w: Dictionary in Spiel.R.wasserstellen(Spiel.s):
		var d := p.distance_to(Vector2(w.x, w.z))
		if w.frei and d < weit:
			weit = d
			best = w
	return best


func _baue_geist(k: String) -> void:
	_geist = Groessen.erzeuge(k, 1)
	Stuetzen.ergaenze(_geist, k)
	add_child(_geist)
	for c in _geist.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).material_override = orte.stoff()
			(c as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _faerbe_geist(f: Color) -> void:
	for c in _geist.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).set_instance_shader_parameter("faerbung", f)
			(c as MeshInstance3D).set_instance_shader_parameter("glut", 0.18)


## Nur zeigen, wie es dort aussaehe. Fuer das Auswahlrad.
func probe(k: String, p: Vector2) -> void:
	if werkzeug:
		return
	if _geist:
		_geist.queue_free()
		_geist = null
	gedacht = Vector2.INF if k.is_empty() else p
	if k.is_empty():
		return
	_baue_geist(k)
	_stelle_geist(k, p)
	_faerbe_geist(Color(FARBE_JA, 0.28))


func _stelle_geist(k: String, p: Vector2) -> void:
	_geist.position = Vector3(p.x, Land.SPIEGEL if Groessen.ist_staumauer(k) else orte.standhoehe(p.x, p.y, Spiel.arten[k].r, k) + 0.15, p.y)
	_geist.rotation.y = orte.drehung(k, p.x, p.y)


func lege_weg() -> void:
	angebot = {}
	if _stellen.size() > 0:
		_stellen = []
		lass_leitung()
	werkzeug = ""
	gezeigt = ""
	zellen.schliesse()
	_kreis.visible = false
	_lade_karte(ansicht)
	wunsch = -1
	grund = ""
	anschluss = {}
	_offen.clear()
	if _geist:
		_geist.queue_free()
		_geist = null


## Raster neu aufbauen, zum Beispiel wenn sich der Spielstand geaendert hat.
func erneuere() -> void:
	if werkzeug.is_empty():
		return
	platz = Vector2.INF
	_offen.clear()
	_zellen.clear()
	if ist_park(werkzeug):
		zellen.erneuere()
		return
	_zeige_stellen()
	if nur_stellen():
		return
	var r: float = float(Spiel.R.karte().R)
	for f: String in Spiel.s.own:
		var m := Vector2(Spiel.felder()[f].x, Spiel.felder()[f].z)
		for j in range(floori((m.y - r) / RegelnLand.CZ), ceili((m.y + r) / RegelnLand.CZ) + 1):
			for i in range(floori((m.x - r) / RegelnLand.CP) - 1, ceili((m.x + r) / RegelnLand.CP) + 1):
				var z := Vector2i(i, j)
				if not _zellen.has(z):
					_zellen[z] = true
					_offen.append(z)
	## Nach Abstand zur Bildmitte, das Naechste zuletzt, weil von hinten genommen wird.
	var mitte := kamera.ort
	var fern: Array[Vector3] = []
	for z in _offen:
		fern.append(Vector3(-Vector2((z.x + (z.y & 1) * 0.5) * RegelnLand.CP, z.y * RegelnLand.CZ).distance_squared_to(mitte), z.x, z.y))
	fern.sort()
	for i in fern.size():
		_offen[i] = Vector2i(int(fern[i].y), int(fern[i].z))
	if _offen.is_empty():
		return
	var von := _offen[0]
	var bis := _offen[0]
	for z in _offen:
		von = von.min(z)
		bis = bis.max(z)
	var gr := bis - von + Vector2i.ONE
	_raster_ecke = von
	if _raster == null or _raster.get_size() != gr:
		_raster = Image.create_empty(gr.x, gr.y, false, Image.FORMAT_RGBA8)
		_raster_bild = ImageTexture.create_from_image(_raster)
		RenderingServer.global_shader_parameter_set("raster_karte", _raster_bild)
	_raster.fill(Color.TRANSPARENT)
	_raster_bild.update(_raster)
	RenderingServer.global_shader_parameter_set("raster_rahmen", Vector4(von.x, von.y, gr.x, gr.y))


## Staumauern gehen nur an festen Stellen. Alte Karten haben keine, dort gilt das Raster.
func nur_stellen() -> bool:
	return Groessen.ist_staumauer(werkzeug) and not (Spiel.R.wasserstellen(Spiel.s) as Array).is_empty()


func _zeige_stellen() -> void:
	if not nur_stellen():
		return
	_stellen = (Spiel.R.wasserstellen(Spiel.s) as Array).filter(func(w: Dictionary) -> bool: return w.frei)
	for i in _stellen.size():
		_ring(i, _ring_ja, {x = _stellen[i].x, z = _stellen[i].z, k = _stellen[i].groesse}, 0.4)
	for i in range(_stellen.size(), _ringe.size()):
		_ringe[i].visible = false


static func _ort(z: Vector2i) -> Vector2:
	var p: Array = RegelnLand.einrasten((z.x + (z.y & 1) * 0.5) * RegelnLand.CP, z.y * RegelnLand.CZ)
	return Vector2(p[0], p[1])


func _guete(p: Vector2) -> float:
	match str(Spiel.arten[werkzeug].get("src", "")):
		"wind":
			return Spiel.R.wind(p.x, p.y)
		"solar":
			return Spiel.R.sonne(p.x, p.y)
	if Spiel.arten[werkzeug].has("vork"):
		return vorkommen(Spiel.arten[werkzeug].vork, p)
	return 0.0


## Anteil von 0 bis 1. Kohle und gas_oel fassen zwei Rohstoffe zusammen.
static func vorkommen(art: String, p: Vector2) -> float:
	var v: Dictionary = Spiel.R.vorkommen(p.x, p.y)
	match art:
		"kohle":
			return maxf(v.braunkohle, v.steinkohle)
		"gas_oel":
			return maxf(v.gas, v.oel)
	return float(v.get(art, 0.0))


## Farbe der Karte, t von 0 (nichts) bis 1 (reich)
static func farbe_karte(art: String, t: float) -> Color:
	if not VORKOMMEN.has(art):
		return farbe_guete(lerpf(0.72, 1.4, t))
	return Color(KARTE_LEER.lerp(VORKOMMEN[art], smoothstep(0.0, 0.85, t)), 0.62)


static func farbe_guete(q: float) -> Color:
	if q <= 0.0:
		return Color("#fff6df", 0.42)
	var stufen := [[0.72, Color("#efe9dc")], [0.95, Color("#f6d55c")], [1.15, Color("#6dbb63")], [1.4, Color("#12805f")]]
	for i in range(1, stufen.size()):
		if q < stufen[i][0]:
			var t := clampf(inverse_lerp(stufen[i - 1][0], stufen[i][0], q), 0.0, 1.0)
			return Color((stufen[i - 1][1] as Color).lerp(stufen[i][1], t), 0.62)
	return Color(stufen[3][1], 0.62)


## Raster in kleinen Haeppchen fuellen, von der Bildmitte nach aussen.
func _fuelle_raster() -> void:
	var bis := Time.get_ticks_usec() + 3500
	while not _offen.is_empty() and Time.get_ticks_usec() < bis:
		var z: Vector2i = _offen.pop_back()
		var p := _ort(z)
		if Groessen.darf_bauen(Spiel.planung.stand(), werkzeug, p.x, p.y).is_empty():
			_raster.set_pixelv(z - _raster_ecke, farbe_guete(1.05 + 0.35 * _guete(p) if Spiel.arten[werkzeug].has("vork") else _guete(p)))
	_raster_bild.update(_raster)


# ---------- Kartenansicht ----------
func zeige_karte(art: String) -> void:
	ansicht = art
	_lade_karte(art)


## Beim Foerdern zeigt die Karte von selbst, wo etwas liegt.
func _soll_karte() -> String:
	return ansicht if werkzeug.is_empty() else str(Spiel.arten[werkzeug].get("vork", ""))


func _lade_karte(art: String) -> void:
	if art.is_empty():
		return
	if not _werte.has(art):
		_werte[art] = _rechne_werte(art)
	RenderingServer.global_shader_parameter_set("wert_karte", _werte[art])


## Farbe je Stelle, im Alphakanal die Staerke fuer die feinen Linien.
func _rechne_werte(art: String) -> ImageTexture:
	const N := 128
	var lang := maxf(land.nx, land.nz) * Land.SCHRITT
	var zeilen: Array = []
	zeilen.resize(N)
	var auftrag := WorkerThreadPool.add_group_task(func(j: int) -> void:
		var zeile := PackedFloat32Array()
		for i in N:
			zeile.append(guete_bei(art, Vector2(land.x0 + (i + 0.5) / N * lang, land.z0 + (j + 0.5) / N * lang)))
		zeilen[j] = zeile, N, -1, true)
	WorkerThreadPool.wait_for_group_task_completion(auftrag)
	var bild := Image.create_empty(N, N, false, Image.FORMAT_RGBAH)
	for j in N:
		for i in N:
			var q: float = zeilen[j][i]
			bild.set_pixel(i, j, Color((farbe_karte(art, q) if VORKOMMEN.has(art) else farbe_guete(q)).srgb_to_linear(), q))
	return ImageTexture.create_from_image(bild)


## Dieselbe Karte fuer den Netzplan
func karte_als_bild(art: String) -> ImageTexture:
	if not _bilder.has(art):
		if not _werte.has(art):
			_werte[art] = _rechne_werte(art)
		var b := (_werte[art] as ImageTexture).get_image()
		for j in b.get_height():
			for i in b.get_width():
				b.set_pixel(i, j, Color(b.get_pixel(i, j).linear_to_srgb(), 1.0))
		b.convert(Image.FORMAT_RGB8)
		_bilder[art] = ImageTexture.create_from_image(b)
	return _bilder[art]


static func guete_bei(art: String, p: Vector2) -> float:
	return vorkommen(art, p) if VORKOMMEN.has(art) else Spiel.R.wind(p.x, p.y) if art == "wind" else Spiel.R.sonne(p.x, p.y)


## Ob die Bank diese Bauart ueberhaupt bezahlt
static func projektfaehig(k: String) -> bool:
	return Spiel.r2() and not str(Spiel.R.projektangebot(Spiel.s, k, 0.0, 0.0).grund).get_slice("|", 0) in ["grund.kein_kredit_ziel", "grund.braucht_faehigkeit"]


func als_projekt(k: String) -> bool:
	return zahlen == "projekt" and projektfaehig(k)


## Zeigt die Vorschau an der Stelle unter der Maus.
func ziele(boden: Vector2) -> void:
	if werkzeug.is_empty() or _geist == null:
		return
	var e: Array = Spiel.R.einrasten(boden.x, boden.y)
	var p := Vector2(e[0], e[1])
	if nur_stellen():
		var w := wasserstelle(boden, 16.0)
		if w.is_empty():
			platz = boden
			grund = "grund.nur_wasserstelle"
			_geist.visible = false
			return
		p = Vector2(w.x, w.z)
		if gezeigt != str(w.groesse):
			gezeigt = w.groesse
			_geist.free()
			_baue_geist(gezeigt)
			platz = Vector2.INF
	elif Spiel.arten[werkzeug].get("kueste", 0):
		## Rueckt an die naechste Stelle am Meer. Gibt es keine, bleibt er rot unter der Maus.
		var am_meer := Kueste.naechste(Spiel.planung.stand(), werkzeug, boden, 26.0)
		if am_meer.is_finite():
			p = am_meer
	RenderingServer.global_shader_parameter_set("raster_maus", boden)
	if p == platz:
		return
	platz = p
	grund = Groessen.darf_bauen(Spiel.planung.stand(), gezeigt, p.x, p.y)
	angebot = Spiel.R.projektangebot(Spiel.s, gezeigt, p.x, p.y) if als_projekt(werkzeug) else {}
	if grund.is_empty():
		if angebot.is_empty():
			grund = Spiel.planung.ohne_geld(Spiel.zahlbar(Spiel.kosten(gezeigt)))
		else:
			grund = Spiel.zahlbar(angebot.eigenanteil) if angebot.moeglich else angebot.grund
	guete = _guete(p)
	_kreis.visible = false
	if Brennstoff.da() and Brennstoff.ist_lager(werkzeug):
		_zeige_reichweite(0, 60.0, {x = p.x, z = p.y})
	anschluss = Spiel.naechster_anschluss(gezeigt, p.x, p.y) if grund.is_empty() and Spiel.arten[werkzeug].t != "r" else {}
	_geist.visible = true
	_stelle_geist(gezeigt, p)
	_faerbe_geist(Color(FARBE_JA, 0.28) if grund.is_empty() else Color(FARBE_NEIN, 0.6))


# ---------- Leitung ziehen ----------
func fass_an(von: String) -> void:
	## Foerderanlagen und Lager haengen nicht am Netz.
	if (Spiel.art(Spiel.ort(von)).lv as Array).is_empty():
		return
	var w0 := wunsch
	lege_weg()
	wunsch = w0
	Ton.spiele("leitung_ansetzen")
	zug = {von = von, nach = "", wunsch = w0, wie = wie, plan = {}, punkt = Vector2.ZERO, linie = -1, stelle = Vector2.ZERO}
	var a := Spiel.ort(von)
	var weit := _weit(a)
	reichweite = weit
	moeglich.clear()
	var n := 0
	for id: String in Bedienung._alle_orte():
		if id == von or not Spiel.meins(Spiel.ort(id)):
			continue
		var p := Spiel.plane(von, id)
		if p.has("v") and int(p.n) == 0:
			var w := Spiel.ort(id)
			_ring(n, _ring_ja, w, 0.0)
			moeglich.append(id)
			n += 1
	_zeige_reichweite(n, weit, a)


## So weit reicht die hoechste Spannung, die ein Ort kann und die freigeschaltet ist.
static func _weit(w: Dictionary) -> float:
	var weit := 0.0
	for v: Variant in Spiel.art(w).lv:
		var sp: Dictionary = Spiel.spannungen[int(v)]
		if not sp.has("skill") or Spiel.hat(sp.skill):
			weit = maxf(weit, sp.max)
	return weit


## Ein Ende einer Leitung in die Hand nehmen, das andere bleibt, wo es ist
func fass_ende(id: int, ende: String) -> void:
	lege_weg()
	Ton.spiele("leitung_ansetzen")
	var l := Spiel.leitung(id)
	var fest: String = l.b if str(l.a) == ende else l.a
	zug = {von = fest, nach = "", wunsch = int(l.v), wie = Leitungsart.von(l), plan = {}, punkt = Vector2.ZERO, linie = -1, stelle = Vector2.ZERO, um = id, ende = ende}
	reichweite = _weit(Spiel.ort(fest))
	moeglich.clear()
	var n := 0
	for ort: String in Bedienung._alle_orte():
		if not ort in [fest, ende] and Spiel.meins(Spiel.ort(ort)) and str(Spiel.plane_umhaengen(id, ende, ort).e).get_slice("|", 0) in ["", "grund.kein_geld"]:
			_ring(n, _ring_ja, Spiel.ort(ort), 0.0)
			moeglich.append(ort)
			n += 1
	_zeige_reichweite(n, reichweite, Spiel.ort(fest))


## Aus einer bestehenden Leitung eine neue herausziehen
func fass_linie(id: int, stelle: Vector2) -> void:
	var w0 := wunsch
	lege_weg()
	wunsch = w0
	Ton.spiele("leitung_ansetzen")
	zug = {von = "", nach = "", wunsch = w0, wie = Leitungsart.EINFACH, plan = {}, punkt = stelle, linie = id, stelle = stelle}
	reichweite = Spiel.spannungen[int(Spiel.leitung(id).v)].max
	moeglich.clear()
	var n := 0
	for ort: String in Spiel.s.sites:
		if Spiel.meins(Spiel.ort(ort)) and Spiel.plane_abzweig(id, stelle, ort).has("v"):
			_ring(n, _ring_ja, Spiel.ort(ort), 0.0)
			moeglich.append(ort)
			n += 1
	_zeige_reichweite(n, reichweite, {x = stelle.x, z = stelle.y})


func _zeige_reichweite(n: int, weit: float, a: Dictionary) -> void:
	for i in range(n, _ringe.size()):
		_ringe[i].visible = false
	if weit < 100.0:
		_kreis.mesh = band(_kreislinie(Vector2(a.x, a.z), weit), 0.22, 0.6)
		_kreis.visible = true


func _kreislinie(m: Vector2, r: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 97:
		p.append(m + Vector2.from_angle(TAU * i / 96.0) * r)
	return p


func _ring(i: int, stoff: Material, w: Dictionary, mehr: float) -> void:
	while _ringe.size() <= i:
		var m := MeshInstance3D.new()
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_ringe.append(m)
	_ringe[i].mesh = band(_kreislinie(Vector2(w.x, w.z), float(Spiel.art(w).r) + 0.6 + mehr), 0.2, 0.5)
	_ringe[i].material_override = stoff
	_ringe[i].visible = true


## linie und stelle: bestehende Leitung unter der Maus
func zieh(boden: Vector2, ueber: String, linie: int = -1, stelle: Vector2 = Vector2.ZERO) -> void:
	if zug.is_empty():
		return
	zug.punkt = boden
	if zug.von.is_empty():
		linie = zug.linie
		stelle = zug.stelle
	if zug.nach != ueber or zug.linie != linie or zug.stelle.distance_to(stelle) > 0.4:
		zug.nach = ueber
		zug.linie = linie
		zug.stelle = stelle
		plane_neu()
	if zug.linie >= 0:
		_zieh_abzweig(boden)
		return
	_knoten.visible = false
	var a := Spiel.ort(zug.von)
	var von := Vector2(a.x, a.z)
	var bis := boden
	if ueber:
		bis = Vector2(Spiel.ort(ueber).x, Spiel.ort(ueber).z)
	var f := Color(1, 0.98, 0.92, 0.9)
	if ueber:
		f = FARBE_JA if str(zug.plan.get("e", "")).is_empty() else FARBE_NEIN
	var punkte: Array = [von]
	if ueber:
		for q: Variant in zug.plan.get("weg", []):
			punkte.append(Vector2(float(q[0]), float(q[1])))
	zeige_weg(punkte + [bis], f)


## Vorschau eines Abzweigs: der Mast an der Leitung und der Weg zum Ort
func _zieh_abzweig(boden: Vector2) -> void:
	var p: Dictionary = zug.plan
	var stelle := Vector2(p.x, p.z) if p.has("x") else zug.stelle as Vector2
	var ort: String = zug.nach if zug.nach else zug.von
	var bis := Vector2(Spiel.ort(ort).x, Spiel.ort(ort).z) if ort else boden
	var gut: bool = str(p.get("e", "")).is_empty()
	var punkte: Array = [stelle]
	for q: Variant in p.get("weg", []):
		punkte.append(Vector2(float(q[0]), float(q[1])))
	var f := Color(1, 0.98, 0.92, 0.9)
	if ort:
		f = FARBE_JA if gut else FARBE_NEIN
	zeige_weg(punkte + [bis], f)
	var v := int(Spiel.leitung(zug.linie).v)
	_knoten.mesh = Stuetzen.netz("abzweig_" + Stuetzen.KV[v])
	_knoten.position = Vector3(stelle.x, land.boden(stelle.x, stelle.y), stelle.y)
	_knoten.visible = true
	_knoten.set_instance_shader_parameter("faerbung", Color(f, 0.75 if ort else 0.35))
	_knoten.set_instance_shader_parameter("glut", 0.3)


func zeige_weg(punkte: Array, farbe: Color) -> void:
	weg = punkte
	weg_farbe = farbe
	_band_stoff.set_shader_parameter("farbe", farbe)
	var linie := PackedVector2Array([punkte[0]])
	for i in punkte.size() - 1:
		var a: Vector2 = punkte[i]
		var b: Vector2 = punkte[i + 1]
		var teile := maxi(2, int(a.distance_to(b) / 2.0))
		for k in range(1, teile + 1):
			linie.append(a.lerp(b, float(k) / teile))
	_band.mesh = band(linie, clampf(kamera.weite * 0.0045, 0.25, 1.1), 1.4)
	_band.visible = linie[0].distance_to(linie[-1]) > 0.5


func plane_neu() -> void:
	if zug.has("um"):
		zug.plan = Spiel.plane_umhaengen(zug.um, zug.ende, zug.nach) if zug.nach else {}
	elif zug.linie >= 0:
		var ort: String = zug.nach if zug.nach else zug.von
		zug.plan = Spiel.plane_abzweig(zug.linie, zug.stelle, ort) if ort else {}
	else:
		zug.plan = Spiel.plane(zug.von, zug.nach, zug.wunsch, zug.wie) if zug.nach else {}
		if zug.plan.has("e"):
			zug.plan.e = Spiel.planung.ohne_geld(zug.plan.e)


## Naechste moegliche Spannung waehlen.
func wechsle_spannung() -> void:
	if zug.is_empty() or not zug.plan.has("opts"):
		return
	var o: Array = zug.plan.opts
	zug.wunsch = o[(o.find(zug.plan.v) + 1) % o.size()]
	plane_neu()


## Einzelleitung, zwei Stromkreise, Erdkabel: was bei dieser Spannung geht
func wechsle_art() -> void:
	if zug.is_empty() or zug.linie >= 0 or zug.has("um"):
		return
	var l := Leitungsart.moeglich(int(zug.plan.get("v", -1)))
	zug.wie = l[(l.find(zug.wie) + 1) % l.size()]
	plane_neu()


func lass_leitung() -> void:
	zug = {}
	weg = []
	moeglich.clear()
	_knoten.visible = false
	_band.visible = false
	_kreis.visible = false
	for r in _ringe:
		r.visible = false


## Ring um das ausgewaehlte Bauwerk.
func zeige_wahl(id: String) -> void:
	if id == _wahl_id:
		return
	_wahl_id = id
	_wahl.visible = not id.is_empty()
	if id:
		var w := Spiel.ort(id)
		_wahl.visible = not w.has("zellen")
		_wahl.mesh = band(_kreislinie(Vector2(w.x, w.z), float(Spiel.art(w).r) + 0.9), 0.16, 0.5)


## Flaches Band, das dem Boden folgt.
func band(punkte: PackedVector2Array, halb: float, hoch: float) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var weg := 0.0
	for i in punkte.size():
		var p := punkte[i]
		var u := (punkte[mini(i + 1, punkte.size() - 1)] - punkte[maxi(i - 1, 0)]).normalized()
		if i > 0:
			weg += p.distance_to(punkte[i - 1])
		var n := Vector2(-u.y, u.x) * halb
		var y := maxf(land.boden(p.x, p.y), Land.SPIEGEL) + hoch
		for seite: float in [-1.0, 1.0]:
			st.set_uv(Vector2(seite, weg))
			st.add_vertex(Vector3(p.x + n.x * seite, y, p.y + n.y * seite))
	return st.commit()


func _process(dt: float) -> void:
	if not werkzeug.is_empty() and not _offen.is_empty():
		_fuelle_raster()
	var an := move_toward(_raster_an, 0.0 if werkzeug.is_empty() or ist_park(werkzeug) or not _stellen.is_empty() else 1.0, dt / 0.18)
	if an != _raster_an:
		_raster_an = an
		RenderingServer.global_shader_parameter_set("raster_an", an)
	## Beim Bauen zaehlt das Raster, die Karte tritt zurueck.
	an = move_toward(_ansicht_an, 0.0 if _soll_karte().is_empty() else 1.0, dt / 0.25)
	if an != _ansicht_an:
		_ansicht_an = an
		RenderingServer.global_shader_parameter_set("wert_an", an)


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("raster_an", 0.0)
	RenderingServer.global_shader_parameter_set("wert_an", 0.0)


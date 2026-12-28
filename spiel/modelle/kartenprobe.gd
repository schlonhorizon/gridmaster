extends Node2D
## Vergleicht Modelle in Buchtal und in der echten 76 × 64-Vorschau.
## Eigene Prüfszene, keine gespeicherten Spielstände und keine Simulationsschritte.

const HANDEL := [preload("res://modelle/symbole/import.svg"), preload("res://modelle/symbole/export.svg")]
const VORSCHAU := Vector2(76, 64)
const LEISTE := 104.0

var _zeichen: Array[Texture2D] = []
var _alter: bool = false
var _ausschnitte: Array[Texture2D] = []
var _vergleich: bool = false
var _versorgung: ShaderMaterial
var _haeuser: ShaderMaterial
var _kamera := Spielkamera.new()
var _land := Land.new()
var _orte := Orte.new()
var _licht := Licht.new()
var _bilder := Modellbilder.new()
var _wiese := Node3D.new()
var _liste: Array[String] = []
var _abstand: float = 12.0
var _mitte := Vector2.ZERO
var _winkel: float = 0.0
var _umbau: bool = false
var _pfad: String = ""


func _ready() -> void:
	var p: Dictionary = Probe.parameter()
	if p.has("vorrat"):
		for art: String in preload("res://modelle/symboltafel.gd").VORRAT:
			_zeichen.append(load("res://modelle/symbole/%s.svg" % art))
	if DisplayServer.get_name() == "headless":
		_ende("Für die Kartenprobe wird ein Grafiktreiber benötigt.")
		return
	var format: PackedStringArray = str(p.get("format", "1280x660")).split("x")
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(int(format[0]), int(format[1]))
	for i: int in 3:
		await get_tree().process_frame
	Spiel.speichern_an = false
	Spiel.set_process(false)
	Spiel.karte_id = p.get("karte", "buchtal")
	Spiel.bereite_vor()
	if Spiel.karte_id == "buchtal":
		Spiel.s = JSON.parse_string(FileAccess.get_file_as_string(MenueWelt.STAND))
	else:
		Spiel.s = Regeln.neues_spiel(17, 2, "normal")
		Spiel.s.own = Spiel.felder().keys()
	Spiel.zeit = float(p.get("zeit", 10.5))
	Spiel.s.m = int(p.get("monat", 4))
	Spiel.tempo = 0
	_liste.assign(str(p.get("reihe", "wind,solar,gas")).split(",", false))
	_umbau = p.has("umbau")
	_alter = p.has("alter")
	_vergleich = p.has("vergleich")
	if _vergleich:
		_versorgung = Modelle.versorgungsstoff()
		_haeuser = Modelle.versorgungsstoff(true)
	_pfad = p.get("bild", "")
	_winkel = deg_to_rad(float(p.get("winkel", 0)))
	_abstand = float(p.get("abstand", 12))
	var feld: Dictionary = Spiel.felder()[p.get("feld", "alt")]
	_mitte = Vector2(float(p.get("x", feld.x)), float(p.get("z", feld.z)))
	var ort: Dictionary = {}
	if p.has("ort"):
		for o: Dictionary in Regeln.karte().orte:
			if o.id == p.ort:
				ort = o
				_mitte = Vector2(o.x, o.z)
				Spiel.s.sites[o.id] = o
		if ort.is_empty():
			_ende("Unbekannter Ort " + str(p.ort))
			return
	if _liste.is_empty() or _abstand <= 0:
		_ende("Leere Modellreihe oder ungültiger Abstand.")
		return
	for art: String in _liste:
		if Modelle.netz(art) == null:
			_ende("Unbekanntes Modell " + art)
			return
	add_child(_licht)
	add_child(_land)
	_land.baue()
	_land.besitz_sofort()
	_orte.land = _land
	add_child(_orte)
	_orte.set_process(false)
	if not ort.is_empty() and ort.k in ["stadt", "gstadt"]:
		_orte._lege_haeuser(ort)
		_orte._plane_haeuser(true)
		_orte._zeichne_haeuser(0)
	add_child(_kamera)
	_kamera.make_current()
	_kamera.richte_ein()
	_kamera.gesperrt = true
	_kamera.set_process(false)
	add_child(_bilder)
	add_child(_wiese)
	var h: float = 0
	for i: int in _liste.size():
		h = maxf(h, _setze(_liste[i], i))
	var breite: float = _abstand * _liste.size()
	var bild: Vector2 = get_viewport_rect().size
	var sicht: float = maxf(breite * bild.y / bild.x, (h * 0.8 + _abstand * 0.62) * 1.49)
	_kamera.weite = float(p.get("weite", maxf(24, sicht / (2 * tan(deg_to_rad(_kamera.fov * 0.5))))))
	var neigung: float = deg_to_rad(float(p.get("neigung", 40)))
	_kamera.rotation = Vector3(-neigung, _winkel, 0)
	var ziel := Vector3(_mitte.x, _land.boden(_mitte.x, _mitte.y) + h * 0.42, _mitte.y)
	ziel -= _kamera.basis.y * LEISTE * 0.5 / _kamera.massstab()
	_kamera.position = ziel + _kamera.basis.z * _kamera.weite
	_licht.stelle(0, _kamera)
	print(Spiel.karte_id, " ", _mitte, ", Distanz %.1f, %s" % [_kamera.weite, _liste])
	var vorschau: Array[String] = []
	for art: String in _liste:
		vorschau.append(_bildschluessel(art))
	await _bilder.male(vorschau)
	for art: String in _liste:
		if Modellbilder.bild(_bildschluessel(art)) == null:
			_ende("Vorschau fehlt für " + art)
			return
	if _alter or p.has("stand"):
		await RenderingServer.frame_post_draw
		var aufnahme: Image = get_viewport().get_texture().get_image()
		var abstand: float = _abstand * _kamera.massstab()
		for i: int in _liste.size():
			var x: float = bild.x * 0.5 + (i - _liste.size() * 0.5) * abstand
			var teil: Image = aufnahme.get_region(Rect2i(roundi(x), roundi((bild.y - LEISTE - abstand) * 0.5), roundi(abstand), roundi(abstand)))
			teil.resize(64, 64, Image.INTERPOLATE_LANCZOS)
			_ausschnitte.append(ImageTexture.create_from_image(teil))
	queue_redraw()
	for i: int in 4:
		await RenderingServer.frame_post_draw
	if not _pfad.is_empty():
		var datei: String = ProjectSettings.globalize_path(_pfad)
		var fehler: Error = DirAccess.make_dir_recursive_absolute(datei.get_base_dir())
		if fehler == OK:
			fehler = get_viewport().get_texture().get_image().save_png(datei)
		if fehler != OK:
			_ende(error_string(fehler))
			return
		print("Gespeichert ", datei)
		get_tree().quit()


# Die Welt bezeichnet die Vorschaubilder intern nach Ebenenindex.
# Groessen.leitung wählt daraus die Modellschlüssel mit Spannungswert.
func _bildschluessel(art: String) -> String:
	if art.begins_with("leitung_"):
		return "leitung_" + str(Leitungen.EBENE.find(art.get_slice("_", 1)))
	return art


func _setze(art: String, i: int) -> float:
	var p: Vector2 = _mitte + Vector2.RIGHT.rotated(-_winkel) * (i - (_liste.size() - 1) * 0.5) * _abstand
	var m: Node3D = Groessen.erzeuge(art, 1)
	if art.begins_with("lager_") and Probe.parameter().has("stand"):
		var werte: PackedStringArray = str(Probe.parameter().stand).split(",")
		Modelle.fuellstand(m, float(werte[i % werte.size()]), "braunkohle" if i == 2 else "steinkohle")
	var r: float = Spiel.arten.get(art, {}).get("r", 1.0)
	var meer: bool = art.begins_with("wasser") or art.begins_with("seerad") or art in ["gastanker", "seeplattform", "off", "off_g", "bohrinsel", "umbau_see"] or Probe.parameter().has("kai")
	var y: float = Land.SPIEGEL if meer else _orte.standhoehe(p.x, p.y, r, art)
	if art.begins_with("solarfeld_"):
		y = _land.boden(p.x, p.y)
		var grund: float = y
		var boden := func(x: float, z: float) -> float: return _land.boden(p.x + x, p.y + z) - grund
		m.get_node("Koerper").mesh = Modelle.solarfeld(art, boden)
	elif art.begins_with("windrad") or art == "parkanschluss":
		y = _land.boden(p.x, p.y)
	var sockel := Node3D.new()
	sockel.position = Vector3(p.x, y, p.y)
	_wiese.add_child(sockel)
	if art == "bootssteg" and Probe.parameter().has("ufer"):
		m.rotation.y = PI
		for j: int in 360:
			var z: float = -36.0 + j * 0.1
			if _land.boden(p.x, z) > Land.SPIEGEL + 0.49:
				print("Ufer bei ", p.x, " / ", z)
				sockel.position.z = z - 2.68
				break
	if art.begins_with("wasser"):
		m.rotation.y = deg_to_rad(float(Probe.parameter().get("flusswinkel", 0)))
	sockel.add_child(m)
	if art == "tagebau_abbau" and Probe.parameter().has("bagger"):
		var bagger: Node3D = Modelle.erzeuge("bagger")
		sockel.add_child(bagger)
		bagger.call("wandere", Vector3(0, 0.08, 0), 0.0)
	var faktor: float = float(Probe.parameter().get("massstab", 1.0))
	m.scale = Vector3.ONE * faktor
	var h: float = 0
	for kind: Node in m.get_children():
		if not kind is MeshInstance3D:
			continue
		var g := kind as MeshInstance3D
		if Probe.parameter().has("wege"):
			var teil := MultiMeshInstance3D.new()
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = g.mesh
			mm.instance_count = 1
			var lage := Transform3D.IDENTITY
			var ecken := Color(0, 0, 0, 0)
			if art.ends_with("_bruecke"):
				if Probe.parameter().has("fluss"):
					lage = lage.rotated(Vector3.UP, PI * 0.5)
					var links: float = _land.boden(p.x - 6, p.y)
					var rechts: float = _land.boden(p.x + 6, p.y)
					sockel.position.y = maxf(links, rechts) + 0.13
					for seite: float in [-1, 1]:
						var stuetze := MeshInstance3D.new()
						var block := BoxMesh.new()
						block.size = Vector3(0.61, 1.21, 2.45)
						stuetze.mesh = block
						stuetze.position = Vector3(seite * 5.67, -0.59, 0)
						sockel.add_child(stuetze)
			else:
				for j: int in 4:
					ecken[j] = _land.boden(p.x + (4 if j % 2 else -4), p.y + (4 if j >= 2 else -4)) - y
			mm.set_instance_transform(0, lage)
			mm.set_instance_custom_data(0, ecken)
			teil.multimesh = mm
			var belag := ShaderMaterial.new()
			belag.shader = preload("res://modelle/weg.gdshader")
			teil.material_override = belag
			sockel.add_child(teil)
			g.hide()
		if _vergleich and "haus_" in art:
			var gruppe := MultiMeshInstance3D.new()
			var menge := MultiMesh.new()
			menge.transform_format = MultiMesh.TRANSFORM_3D
			menge.use_custom_data = true
			menge.mesh = g.mesh
			menge.instance_count = 1
			menge.set_instance_transform(0, g.transform)
			menge.set_instance_custom_data(0, Color(0.0 if i % 2 else 1.0, 0.5, 0, 0))
			gruppe.multimesh = menge
			gruppe.material_override = _haeuser
			sockel.add_child(gruppe)
			g.hide()
		g.material_override = _versorgung if _vergleich else _orte.stoff()
		g.set_instance_shader_parameter("strom", 0.0 if _vergleich and i % 2 else 1.0)
		if g.name.begins_with("Ladung") or g.name.begins_with("Licht"):
			g.set_instance_shader_parameter("glut", 0.58)
		var kasten: AABB = g.transform * g.mesh.get_aabb()
		h = maxf(h, kasten.end.y)
		if not meer and g.name.begins_with("Koerper") and art in Spiel.arten:
			_orte._baue_sockel(sockel, m, g)
	if _alter:
		Modelle.setze_alter(m, minf(i * 0.5, 1.0))
		if i == 3:
			Modelle.setze_alter(m, 0)
	if Probe.parameter().has("anschluss"):
		var plaetze: Array[Dictionary] = Modelle.anschlussplaetze(art)
		var platz: Dictionary = plaetze.back()
		var typ: String = ["anschluss_mv", "anschluss_hv", "anschluss_ehv"][i % 3]
		var mast: Node3D = Modelle.erzeuge(typ)
		mast.position = platz.ort
		mast.rotation.y = atan2(platz.richtung.x, platz.richtung.y)
		m.add_child(mast)
		for teil: MeshInstance3D in mast.get_children():
			teil.material_override = _orte.stoff()
			teil.set_instance_shader_parameter("strom", 1.0)
	if Probe.parameter().has("felder"):
		var draht := preload("res://modelle/baukasten.gd").new()
		var felder: Array[Dictionary] = Modelle.felder(art)
		var auswahl: Array = [0, 1, 3, 4, 6, 7]
		if art.begins_with("netz"):
			felder.append(Modelle.aussenanschluss(art))
			auswahl = range(felder.size())
		for j: int in auswahl:
			var f: Dictionary = felder[j]
			for a: Vector3 in f.seile:
				var vorher: Vector3 = a
				for l: int in range(1, 7):
					var t: float = l / 6.0
					var q: Vector3 = a + Vector3(f.richtung.x * 5, 2 * t - 0.6, f.ort.z * 0.81) * t
					if f.richtung.y != 0:
						q = a + Vector3(f.ort.x * 0.72, 2 * t - 0.6, f.richtung.y * 5) * t
					draht.rohr(vorher, q, 0.043, preload("res://modelle/palette.gd").EISEN, 5, false)
					vorher = q
		var kabel := MeshInstance3D.new()
		kabel.mesh = draht.netz()
		sockel.add_child(kabel)
	if _umbau and not art.begins_with("umbau"):
		var kran := Modelle.umbau(art)
		if not meer:
			kran.position.y = _land.boden(p.x + kran.position.x, p.y + kran.position.z) - y
		sockel.add_child(kran)
		for kind: MeshInstance3D in kran.get_children():
			kind.material_override = _orte.stoff()
			kind.set_instance_shader_parameter("strom", 1.0)
			h = maxf(h, kran.scale.y * kind.mesh.get_aabb().end.y)
	return h * faktor


func _draw() -> void:
	if not _kamera.is_inside_tree() or _liste.is_empty():
		return
	var groesse: Vector2 = get_viewport_rect().size
	var y: float = groesse.y - LEISTE
	draw_rect(Rect2(0, y, groesse.x, LEISTE), Werte.FLAECHE)
	draw_line(Vector2(0, y), Vector2(groesse.x, y), Werte.KONTUR, Werte.STRICH)
	if not _zeichen.is_empty():
		for j: int in _zeichen.size():
			var zeichen: Texture2D = _zeichen[j]
			var ort := Vector2((j % 5 + 0.5) * groesse.x / 5, 48 if j < 5 else y - 46)
			for k: int in 3:
				var seite: float = [18, 32, 48][k]
				var mitte: Vector2 = ort + Vector2((k - 1) * 55, 0)
				draw_circle(mitte, seite * 0.59 + 3, Werte.FLAECHE)
				draw_texture_rect(zeichen, Rect2(mitte - Vector2.ONE * seite / 2, Vector2.ONE * seite), false)
			var pos := Vector2((j + 0.5) * groesse.x / 10, y + 50)
			draw_texture_rect(zeichen, Rect2(pos - Vector2.ONE * 9, Vector2(18, 18)), false)
		return
	var breite: float = minf(groesse.x / _liste.size(), maxf(176, _abstand * _kamera.massstab()))
	for i: int in _liste.size():
		var art: String = _liste[i]
		var bild: Texture2D = Modellbilder.bild(_bildschluessel(art))
		if bild == null:
			continue
		var x: float = groesse.x * 0.5 + (i - (_liste.size() - 1) * 0.5) * breite
		var lage: Vector2 = Vector2(x - VORSCHAU.x * 0.5, y + Werte.ABSTAND).round()
		if Probe.parameter().has("handel"):
			var zeichen: Texture2D = HANDEL[i % 2]
			for j: int in 3:
				var k: float = [18, 32, 48][j]
				var mitte := Vector2(x - 62 + 62 * j, 42)
				draw_circle(mitte, k * 0.64, Werte.FLAECHE)
				draw_texture_rect(zeichen, Rect2(mitte - Vector2.ONE * k * 0.5, Vector2.ONE * k), false)
			draw_texture_rect(zeichen, Rect2(lage + Vector2(90, 23), Vector2(18, 18)), false)
		if i < _ausschnitte.size():
			draw_texture_rect(_ausschnitte[i], Rect2(lage + Vector2(6, 0), Vector2(64, 64)), false)
		elif _vergleich and i % 2:
			if not has_node("Ausfall%d" % i):
				var klein := TextureRect.new()
				klein.name = "Ausfall%d" % i
				klein.texture = bild
				klein.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				klein.size = VORSCHAU
				klein.position = lage
				var stoff := ShaderMaterial.new()
				stoff.shader = preload("res://modelle/ausfallbild.gdshader")
				klein.material = stoff
				add_child.call_deferred(klein)
		else:
			draw_texture_rect(bild, Rect2(lage, VORSCHAU), false)
		draw_string(ThemeDB.fallback_font, Vector2(x - breite * 0.5, groesse.y - Werte.RAND), art,
				HORIZONTAL_ALIGNMENT_CENTER, breite, Werte.NORMAL, Werte.TEXT)


func _ende(meldung: String) -> void:
	push_error(meldung)
	get_tree().quit(1)

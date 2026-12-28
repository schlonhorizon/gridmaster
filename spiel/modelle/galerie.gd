extends Node3D
## Eigenständige Galerie. Die Beschriftungen sind die Schlüssel der Schnittstelle.
## Aufruf und Tastatur siehe README.md in diesem Ordner.

const B := preload("res://modelle/baukasten.gd")
const P := preload("res://modelle/palette.gd")
const FENSTERSHADER := preload("res://modelle/galerie.gdshader")
const Symboltafel := preload("res://modelle/symboltafel.gd")
const NEIGUNG := 40.0
const ABSTAND := 60.0
const GRUPPEN := {
	"nordflur": [["marschhof", "weide", "saatfeld"],["waldstueck", "feldweg", "schaf", "schafherde"]],
	"versorgung": [["tankwagen", "kohlelaster", "kohlezug_kurz", "gastanker"]],
	"wahrzeichen": [["wahrzeichen_kessel", "wahrzeichen_seestadt"]],
	"lager": [["lager_k_m", "lager_k_g"],["lager_g_m", "lager_g_g"],["lager_o", "lager_o_m", "lager_o_g"]],
	"betriebe_zwei": [["molkerei_2", "baeckerei_2", "papier_2", "moebel_2", "fahrrad_2"]],
	"abbau": [["tagebau_frei", "tagebau_abbau", "tagebau_leer", "tagebau_gruen", "bagger"]],
	"terrassen": [["terrasse_gerade_1", "terrasse_ecke_1", "terrasse_ende_1"],["terrasse_gerade_2", "terrasse_ecke_2", "terrasse_ende_2"]],
	"stromkreise": [["mast_20_2", "mast_110_2", "mast_380_2", "kabelende_20"]],
	"parks": [["windrad", "windrad_m", "windrad_g", "parkanschluss"],["solarfeld_1", "solarfeld_2", "solarfeld_3"],["seerad", "seerad_g", "seeplattform"]],
	"flur": [["acker", "kornfeld", "hecke", "einzelhof", "bootssteg"]],
	"strasse": [["strasse_gerade", "strasse_kurve", "strasse_abzweig"], ["strasse_kreuzung", "strasse_ende", "strasse_bruecke"]],
	"gleis": [["gleis_gerade", "gleis_kurve", "gleis_abzweig"], ["gleis_kreuzung", "gleis_ende", "gleis_bruecke"], ["bahnuebergang"]],
	"stadtbild": [["kstadt_1", "kstadt_2", "kstadt_3", "kstadt_4"], ["stadt_1", "stadt_2", "stadt_3", "stadt_4"], ["gstadt_1", "gstadt_2", "gstadt_3", "gstadt_4"]],
	"strassendorf": [["strassendorf_1", "strassendorf_2", "strassendorf_3", "strassendorf_4"], ["strassendorf_5", "strassendorf_6", "strassendorf_7", "strassendorf_8"]],
	"uferdorf": [["uferdorf_1", "uferdorf_2", "uferdorf_3", "uferdorf_4"], ["uferdorf_5", "uferdorf_6", "uferdorf_7", "uferdorf_8"]],
	"wachstum": [["dorf_1", "dorf_2", "dorf_3", "dorf_4", "dorf_5", "dorf_6", "dorf_7", "dorf_8"]],
	"diesel": [["notstrom"]],
	"betriebe": [["molkerei", "baeckerei", "tischlerei", "papier", "moebel", "fahrrad"]],
	"landesnetz": [["netz", "netz_m", "netz_g"]],
	"verkehr": [["lieferwagen", "lastwagen", "kohlezug", "frachter", "kutter"]],
	"bauplaetze": [["bauplatz"]],
	"restenergie": [["oel", "oel_g", "psw"]],
	"rohstoffe": [["tagebau", "bergwerk", "gasfeld"], ["bohrinsel", "kohlehafen", "lager_k", "lager_g"]],
	"gemeinsam": [["mast_doppel_mv", "mast_doppel_hv", "mast_doppel_ehv", "mast_abzweig_mv", "mast_abzweig_hv", "mast_misch"]],
	"anschluss": [["anschluss_mv", "anschluss_hv", "anschluss_ehv"]],
	"geothermie": [["geo", "geo_g"]],
	"biogas": [["bio", "bio_m"]],
	"schaeden": [["mast_liegt_mv", "mast_liegt_hv", "mast_liegt_ehv", "seil_liegt"]],
	"leitungen": [["leitung_20", "leitung_110", "leitung_380"]],
	"umbauten": [["umbau", "umbau_see"]],
	"kerngroessen": [["atom", "atom_g"]],
	"kohlegroessen": [["kohle", "kohle_g"], ["braun", "braun_g"]],
	"batteriegroessen": [["bat", "bat_m", "bat_g"]],
	"gasgroessen": [["gas", "gas_m", "gas_g"]],
	"wassergroessen": [["wasser", "wasser_m", "wasser_g"]],
	"solargroessen": [["solar", "solar_m", "solar_g"]],
	"windgroessen": [["wind", "wind_m", "wind_g"]],
	"seewind": [["off", "off_g"]],
	"alle": [
		["sp", "uw", "uw3", "grenz", "mast_20", "mast_110", "mast_380", "portal_20", "portal_110", "portal_380"],
		["wind", "solar", "alt", "gas", "wasser", "bat", "off"],
		["kohle", "braun", "atom", "stahl", "chemie"],
		["saege", "kuehl", "fabrik", "rz", "hafen", "flug"],
		["haus_1", "haus_2", "haus_3", "haus_4", "haus_5", "haus_6", "kirche", "rathaus", "stadthaus_1", "stadthaus_2", "stadthaus_3", "stadthaus_4"],
		["hochhaus_1", "hochhaus_2", "hochhaus_3", "nadelbaum_1", "nadelbaum_2", "nadelbaum_3", "laubbaum_1", "laubbaum_2", "laubbaum_3", "busch", "fels_1", "fels_2", "fahne"],
		["baustelle_1", "baustelle", "baustelle_3"],
		["dorfhaus_1", "dorfhaus_2", "dorfhaus_3", "dorfhaus_4"],
	],
	"netz": [["sp", "uw", "uw3", "grenz"], ["mast_20", "mast_110", "mast_380", "portal_20", "portal_110", "portal_380"]],
	"wind": [["wind"]],
	"solar": [["solar"]],
	"gas": [["alt", "gas"]],
	"haeuser": [["haus_1", "haus_2", "haus_3", "haus_4", "haus_5", "haus_6", "kirche", "rathaus"],
		["stadthaus_1", "stadthaus_2", "stadthaus_3", "stadthaus_4", "hochhaus_1", "hochhaus_2", "hochhaus_3"]],
	"natur": [["nadelbaum_1", "nadelbaum_2", "nadelbaum_3", "laubbaum_1", "laubbaum_2", "laubbaum_3"], ["busch", "fels_1", "fels_2"]],
	"hafen": [["hafen"]],
	"stahl": [["stahl"]],
	"kohle": [["kohle", "braun"]],
	"wasser": [["wasser"]],
	"speicher": [["bat"]],
	"atom": [["atom"]],
	"off": [["off"]],
	"kunden": [["saege", "kuehl", "fabrik", "rz"], ["chemie", "flug"]],
	"gewerbe": [["saege", "kuehl"], ["fabrik", "rz"]],
	"dorf": [["dorfhaus_1", "dorfhaus_2", "dorfhaus_3", "dorfhaus_4"]],
	"baustufen": [["baustelle_1", "baustelle_2", "baustelle_3"]],
	"symbole": [],
	"markierungen": [["baustelle", "fahne"]],
}

class Exponat:
	var ort: Node3D
	var rahmen: Rect2
	var schild: Label

var _kamera := Camera3D.new()
var _sonne := DirectionalLight3D.new()
var _umgebung := Environment.new()
var _fenster := ShaderMaterial.new()
var _lichter: Array[MeshInstance3D] = []
var _ausstellung := Node3D.new()
var _grund := MeshInstance3D.new()
var _wiesennetz: Mesh
var _meernetz: Mesh
var _tafel: Symboltafel
var _reihe: String = "alle"
var _nacht: bool = false
var _strom: bool = true
var _ladung: int = 3
var _saat: int = 0
var _winkel: float = 28.0
var _bild: String = ""
var _ordner: String = ""


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		var wert: String = argument.get_slice("=", 1)
		match argument.get_slice("=", 0):
			"--gruppe": _reihe = wert
			"--bild": _bild = wert
			"--ordner": _ordner = wert
			"--nacht": _nacht = true
			"--aus": _strom = false
			"--ladung": _ladung = clampi(wert.to_int(), 0, 3)
			"--saat": _saat = wert.to_int()
			"--winkel": _winkel = wert.to_float()
	if not GRUPPEN.has(_reihe) and _reihe not in Modelle.arten() and _reihe != "baustelle_2":
		push_error("Unbekannte Gruppe " + _reihe)
		get_tree().quit(1)
		return
	_aufbauen()
	if _ordner != "":
		for gruppe: String in GRUPPEN:
			_reihe = gruppe
			_zeigen()
			if not await _speichern(_ordner.path_join(gruppe + ".png")):
				get_tree().quit(1)
				return
		get_tree().quit()
		return
	_zeigen()
	if _bild != "":
		var ok: bool = await _speichern(_bild)
		get_tree().quit(0 if ok else 1)
	else:
		get_viewport().size_changed.connect(_zeigen)


func _aufbauen() -> void:
	_fenster.shader = FENSTERSHADER
	_kamera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_kamera.far = 250.0
	add_child(_kamera)
	_kamera.current = true
	_umgebung.background_mode = Environment.BG_COLOR
	_umgebung.tonemap_mode = Environment.TONE_MAPPER_ACES
	_umgebung.tonemap_exposure = 0.85
	_umgebung.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_umgebung.ssao_enabled = RenderingServer.get_current_rendering_method() == "forward_plus"
	_umgebung.ssao_radius = 0.86
	_umgebung.ssao_intensity = 2.1
	_kamera.environment = _umgebung
	_sonne.rotation_degrees = Vector3(-55, -29, 0)
	_sonne.shadow_enabled = true
	_sonne.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sonne.directional_shadow_max_distance = 135.0
	_sonne.directional_shadow_blend_splits = true
	_sonne.shadow_bias = 0.035
	_sonne.shadow_normal_bias = 0.7
	add_child(_sonne)
	add_child(_ausstellung)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	_grund.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_grund)
	_wiesennetz = _boden(P.WIESE, P.LIND)


func _boden(basis: Color, akzent: Color) -> Mesh:
	var b := B.new()
	var zufall := RandomNumberGenerator.new()
	zufall.seed = 432
	for x: int in range(-27, 27):
		for z: int in range(-27, 27):
			var a := Vector3(x * 6.0, -0.003, z * 6.0)
			var u: Vector3 = a + Vector3.RIGHT * 6.0
			var v: Vector3 = a + Vector3.BACK * 6.0
			var w: Vector3 = v + Vector3.RIGHT * 6.0
			var m: Vector3 = a + Vector3(zufall.randf_range(1, 5), 0, zufall.randf_range(1, 5))
			var ecken := PackedVector3Array([a, v, w, u, a])
			for i: int in 4:
				b.dreieck(ecken[i], ecken[i + 1], m, basis.lerp(akzent, zufall.randf_range(0, 0.32)))
	return b.netz()


func _beleuchten() -> void:
	if _tafel != null:
		_tafel.nacht = _nacht
		_tafel.queue_redraw()
	_sonne.light_color = Color("99b6ff") if _nacht else Color("fff1d9")
	_sonne.light_energy = 0.36 if _nacht else 1.01
	_umgebung.ambient_light_color = Color("7083c1") if _nacht else Color("e2efff")
	_umgebung.ambient_light_energy = 0.34 if _nacht else 0.48
	_fenster.set_shader_parameter("nacht", _nacht)
	_fenster.set_shader_parameter("strom", _strom)
	for licht: MeshInstance3D in _lichter:
		var material: StandardMaterial3D = licht.material_override
		var ladung: bool = String(licht.name).begins_with("Ladung")
		if ladung:
			licht.visible = String(licht.name).right(1).to_int() <= _ladung
		material.emission_enabled = _nacht and _strom
		var farben: PackedColorArray = licht.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		material.emission = farben[0]
		material.albedo_color = Color.WHITE if _strom else P.EISEN


func _zeigen() -> void:
	for kind: Node in _ausstellung.get_children():
		kind.free()
	_lichter.clear()
	_tafel = null
	_grund.visible = _reihe != "symbole"
	if _reihe == "symbole":
		_tafel = Symboltafel.new()
		_ausstellung.add_child(_tafel)
		_beleuchten()
		return
	if _reihe in ["off", "off_g", "seewind", "bohrinsel"]:
		if _meernetz == null:
			_meernetz = _boden(P.WASSER, P.BLAU)
		_grund.mesh = _meernetz
	else:
		_grund.mesh = _wiesennetz
	_kamera.rotation_degrees = Vector3(-NEIGUNG, _winkel, 0)
	var zeilen: Array = GRUPPEN.get(_reihe, [[_reihe]])
	var reihen: Array[Array] = []
	for zeile: Array in zeilen:
		var exponate: Array[Exponat] = []
		for art: String in zeile:
			exponate.append(_exponat(art))
		reihen.append(exponate)
	_beleuchten()
	_anordnen(reihen)


func _exponat(art: String) -> Exponat:
	var e := Exponat.new()
	e.ort = Modelle.erzeuge(art, _saat)
	_ausstellung.add_child(e.ort)
	for kind: Node in e.ort.get_children():
		if kind is MeshInstance3D:
			if kind.material_override == null:
				kind.material_override = _fenster
			else:
				_lichter.append(kind)
			var daten: Array = kind.mesh.surface_get_arrays(0)
			var relativ: Transform3D = Transform3D(_kamera.basis.inverse(), Vector3.ZERO) * kind.transform
			for p: Vector3 in daten[Mesh.ARRAY_VERTEX]:
				var ort: Vector3 = relativ * p
				e.rahmen = e.rahmen.expand(Vector2(ort.x, -ort.y))
	e.schild = Label.new()
	e.schild.text = art
	e.schild.add_theme_font_size_override("font_size", 15 if _reihe == "alle" else 21)
	e.schild.add_theme_color_override("font_color", P.KALK)
	var grund := StyleBoxFlat.new()
	grund.bg_color = Color("203533e0")
	grund.set_corner_radius_all(4)
	grund.content_margin_left = 9
	grund.content_margin_right = 9
	grund.content_margin_top = 3
	grund.content_margin_bottom = 4
	e.schild.add_theme_stylebox_override("normal", grund)
	_ausstellung.add_child(e.schild)
	e.schild.reset_size()
	return e


# In der Bildebene messen, damit die Beschriftung auch bei schrägem
# Blickwinkel unter dem Modell bleibt. Die Modelle selbst bleiben auf Y = 0.
func _anordnen(reihen: Array[Array]) -> void:
	var bild: Vector2 = get_viewport().get_visible_rect().size
	var abstand: float = 14.0 if _reihe == "alle" else 46.0
	var schild: float = 38.0 if _reihe == "alle" else 64.0
	var hoehen := PackedFloat32Array()
	var summe: float = 0
	var massstab: float = 1000
	for zeile: Array in reihen:
		var h: float = 0
		var breite: float = 0
		for e: Exponat in zeile:
			h = maxf(h, e.rahmen.size.y)
			breite += e.rahmen.size.x
		hoehen.append(h)
		summe += h
		massstab = minf(massstab, (bild.x - abstand * (zeile.size() + 1)) / breite)
	massstab = minf(massstab, (bild.y - (abstand + schild) * reihen.size() - abstand) / summe)
	massstab = maxf(massstab, 0.5)
	var platz: float = (bild.y - massstab * summe - reihen.size() * schild) / (reihen.size() + 1)
	var y: float = platz
	_kamera.size = bild.y / massstab
	# Bei der Gesamtansicht darf die vordere Schnittebene die Wiese nicht kappen.
	_kamera.position = _kamera.basis.z * maxf(ABSTAND, 0.5 * _kamera.size / tan(deg_to_rad(NEIGUNG)) + 6.0)
	var vorn: Vector3 = Vector3.BACK.rotated(Vector3.UP, deg_to_rad(_winkel))
	for i: int in reihen.size():
		var zeile: Array = reihen[i]
		var breite: float = 0
		for e: Exponat in zeile:
			breite += maxf(e.rahmen.size.x * massstab, e.schild.size.x)
		var luecke: float = (bild.x - breite) / (zeile.size() + 1)
		var x: float = luecke
		y += hoehen[i] * massstab
		for e: Exponat in zeile:
			var w: float = maxf(e.rahmen.size.x * massstab, e.schild.size.x)
			x += 0.5 * w
			var seitlich: float = (x - bild.x * 0.5) / massstab - e.rahmen.get_center().x
			var laengs: float = (y - bild.y * 0.5) / massstab - e.rahmen.end.y
			e.ort.position = _kamera.basis.x * seitlich + vorn * laengs / sin(deg_to_rad(NEIGUNG))
			e.schild.position = Vector2(x - e.schild.size.x * 0.5, y + schild * 0.18).round()
			x += 0.5 * w + luecke
		y += platz + schild


func _speichern(pfad: String) -> bool:
	if DisplayServer.get_name() == "headless":
		push_error("Zum Rendern wird ein Grafiktreiber benötigt.")
		return false
	var ziel: String = ProjectSettings.globalize_path(pfad)
	var fehler: Error = DirAccess.make_dir_recursive_absolute(ziel.get_base_dir())
	if fehler != OK:
		push_error(error_string(fehler))
		return false
	for i: int in 4:
		await RenderingServer.frame_post_draw
	var bild: Image = get_viewport().get_texture().get_image()
	if "--stromsymbole" in OS.get_cmdline_user_args() and bild.get_width() >= 1520 and bild.get_height() >= 830:
		bild = bild.get_region(Rect2i((bild.get_size() - Vector2i(1496, 181)) / 2, Vector2i(1496, 181)))
	fehler = bild.save_png(ziel)
	if fehler != OK:
		push_error(error_string(fehler))
		return false
	print("Gespeichert ", ziel)
	return true


func _unhandled_key_input(ereignis: InputEvent) -> void:
	if not ereignis is InputEventKey or not ereignis.pressed or ereignis.echo:
		return
	match ereignis.keycode:
		KEY_N:
			_nacht = not _nacht
			_beleuchten()
		KEY_S:
			_strom = not _strom
			_beleuchten()
		KEY_0, KEY_1, KEY_2, KEY_3:
			_ladung = ereignis.keycode - KEY_0
			_beleuchten()
		KEY_LEFT, KEY_RIGHT:
			var schritt: int = 1 if ereignis.keycode == KEY_RIGHT else -1
			var gruppen: Array = GRUPPEN.keys()
			_reihe = gruppen[posmod(gruppen.find(_reihe) + schritt, gruppen.size())]
			_zeigen()
		KEY_Q, KEY_E:
			_winkel += 20.0 if ereignis.keycode == KEY_E else -20.0
			_zeigen()
		KEY_HOME:
			_reihe = "alle"
			_zeigen()
		KEY_ESCAPE:
			get_tree().quit()

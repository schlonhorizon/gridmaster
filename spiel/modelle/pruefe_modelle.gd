extends SceneTree
## Start nach dem Import mit --headless --path spiel --script res://modelle/pruefe_modelle.gd
## Die Sollwerte kommen aus dem Vertrag, damit auch ein entfernter Schlüssel auffällt.

const P := preload("res://modelle/palette.gd")
const GALERIE := preload("res://modelle/galerie.gd")
const EPS := 0.0001

# Tabelle T in regeln.js. Die letzten vier haben dort keinen eigenen Radius.
# Für sie gilt hier die kleinste Siedlung bzw. der kleinste Bauplatz.
const ORTE := {
	"sp": 2.2, "uw": 4.0, "uw3": 5.5, "grenz": 5.0,
	"alt": 4.0, "wind": 4.0, "solar": 4.0, "wasser": 4.0, "off": 8.0,
	"bat": 3.4, "gas": 4.4, "kohle": 5.5, "braun": 6.5, "atom": 8.0,
	"saege": 4.0, "kuehl": 4.0, "fabrik": 5.0, "hafen": 8.0,
	"flug": 10.0, "rz": 6.0, "stahl": 9.0, "chemie": 10.0,
	"kirche": 5.0, "rathaus": 5.0, "baustelle": 2.2, "fahne": 2.2,
}
const NEU := {
	"marschhof": 3.6, "weide": 4.6, "saatfeld": 4.6, "waldstueck": 3.8, "feldweg": 4.1, "schaf": 0.8, "schafherde": 3.3,
	"tankwagen": 2.2, "kohlelaster": 2.2, "kohlezug_kurz": 6.2, "gastanker": 4.3,
	"wahrzeichen_kessel": 2.8, "wahrzeichen_seestadt": 2.8,
	"lager_k_m": 5, "lager_k_g": 6, "lager_g_m": 5, "lager_g_g": 6, "lager_o": 4, "lager_o_m": 5, "lager_o_g": 6,
	"molkerei_2": 4, "baeckerei_2": 4, "papier_2": 5, "moebel_2": 5, "fahrrad_2": 5,
	"tagebau_frei": 2.5, "tagebau_abbau": 2.5, "tagebau_leer": 2.5, "tagebau_gruen": 2.5, "bagger": 2.5,
	"terrasse_gerade_1": 1.5, "terrasse_ecke_1": 1.5, "terrasse_ende_1": 1.5, "terrasse_gerade_2": 1.5, "terrasse_ecke_2": 1.5, "terrasse_ende_2": 1.5,
	"mast_20_2": 2.5, "mast_110_2": 2.5, "mast_380_2": 2.5, "kabelende_20": 2.5,
	"windrad": 2.5, "windrad_m": 2.5, "windrad_g": 2.5, "parkanschluss": 2.5, "solarfeld_1": 2.5, "solarfeld_2": 2.5, "solarfeld_3": 2.5, "seerad": 2.5, "seerad_g": 2.5, "seeplattform": 2.5,
	"acker": 4.7, "kornfeld": 4.7, "hecke": 3.3, "einzelhof": 3.3, "bootssteg": 3.5,
	"strasse_gerade": 4.2, "strasse_kurve": 4.2, "strasse_abzweig": 4.2,
	"strasse_kreuzung": 4.2, "strasse_ende": 4.2, "strasse_bruecke": 6.3,
	"gleis_gerade": 4.2, "gleis_kurve": 4.2, "gleis_abzweig": 4.2,
	"gleis_kreuzung": 4.2, "gleis_ende": 4.2, "gleis_bruecke": 6.3,
	"bahnuebergang": 4.2,
	"kstadt_1": 7.5, "kstadt_2": 7.5, "kstadt_3": 7.5, "kstadt_4": 7.5,
	"stadt_1": 11.0, "stadt_2": 11.0, "stadt_3": 11.0, "stadt_4": 11.0,
	"gstadt_1": 15.0, "gstadt_2": 15.0, "gstadt_3": 15.0, "gstadt_4": 15.0,
	"strassendorf_1": 5.0, "strassendorf_2": 5.0, "strassendorf_3": 5.0, "strassendorf_4": 5.0,
	"strassendorf_5": 5.0, "strassendorf_6": 5.0, "strassendorf_7": 5.0, "strassendorf_8": 5.0,
	"uferdorf_1": 5.0, "uferdorf_2": 5.0, "uferdorf_3": 5.0, "uferdorf_4": 5.0,
	"uferdorf_5": 5.0, "uferdorf_6": 5.0, "uferdorf_7": 5.0, "uferdorf_8": 5.0,
	"dorf_1": 5.0, "dorf_2": 5.0, "dorf_3": 5.0, "dorf_4": 5.0, "dorf_5": 5.0, "dorf_6": 5.0, "dorf_7": 5.0, "dorf_8": 5.0,
	"notstrom": 1.9,
	"molkerei": 4.0, "baeckerei": 4.0, "tischlerei": 4.0, "papier": 5.0, "moebel": 5.0, "fahrrad": 5.0,
	"netz": 2.5, "netz_m": 3.5, "netz_g": 4.6,
	"lieferwagen": 2.0, "lastwagen": 2.2, "kohlezug": 8.2, "frachter": 4.3, "kutter": 2.5,
	"bauplatz": 2.2,
	"oel": 4.0, "oel_g": 5.4, "psw": 5.8, "tagebau": 6.5, "bergwerk": 5.5, "gasfeld": 4.8, "bohrinsel": 6.5, "kohlehafen": 5.8, "lager_k": 4.0, "lager_g": 4.2,
	"mast_doppel_mv": 2.9, "mast_doppel_hv": 2.9, "mast_doppel_ehv": 2.9, "mast_abzweig_mv": 2.9, "mast_abzweig_hv": 2.9, "mast_misch": 2.9,
	"anschluss_mv": 1.9, "anschluss_hv": 1.9, "anschluss_ehv": 1.9,
	"geo": 4.8, "geo_g": 6.2,
	"bio": 3.4, "bio_m": 4.4,
	"mast_liegt_mv": 3.8, "mast_liegt_hv": 8.2, "mast_liegt_ehv": 11.4, "seil_liegt": 3.5,
	"leitung_20": 4.0, "leitung_110": 7.0, "leitung_380": 10.0,
	"umbau": 2.2, "umbau_see": 2.2,
	"atom_g": 10.0,
	"kohle_g": 7.2, "braun_g": 8.2,
	"bat_m": 4.4, "bat_g": 5.6,
	"gas_m": 5.4, "gas_g": 6.6,
	"wasser_m": 5.2, "wasser_g": 6.6,
	"solar_m": 5.4, "solar_g": 7.0,
	"wind_m": 5.2, "wind_g": 6.8, "off_g": 10.0,
}
const ZUSAETZE := {"baustelle_1": 2.2, "baustelle_3": 2.2}
const SERIEN := {"dorfhaus": 4, "haus": 6, "stadthaus": 4, "hochhaus": 3, "nadelbaum": 3, "laubbaum": 3, "fels": 2}
const SEILE := {"mast_20": 3, "mast_110": 4, "mast_380": 6, "portal_20": 3, "portal_110": 4, "portal_380": 6}
const GEWERBE := ["molkerei", "baeckerei", "tischlerei", "papier", "moebel", "fahrrad", "saege", "kuehl", "fabrik", "hafen", "flug", "rz", "stahl", "chemie"]
const FENSTER := [
	"marschhof",
	"tankwagen", "kohlelaster", "kohlezug_kurz", "gastanker",
	"wahrzeichen_kessel", "wahrzeichen_seestadt",
	"lager_k_m", "lager_k_g",
	"molkerei_2", "baeckerei_2", "papier_2", "moebel_2", "fahrrad_2",
	"einzelhof",
	"kstadt_1", "kstadt_2", "kstadt_3", "kstadt_4",
	"stadt_1", "stadt_2", "stadt_3", "stadt_4",
	"gstadt_1", "gstadt_2", "gstadt_3", "gstadt_4",
	"strassendorf_1", "strassendorf_2", "strassendorf_3", "strassendorf_4",
	"strassendorf_5", "strassendorf_6", "strassendorf_7", "strassendorf_8",
	"uferdorf_1", "uferdorf_2", "uferdorf_3", "uferdorf_4",
	"uferdorf_5", "uferdorf_6", "uferdorf_7", "uferdorf_8",
] + ["bagger", "dorf_1", "dorf_2", "dorf_3", "dorf_4", "dorf_5", "dorf_6", "dorf_7", "dorf_8", "netz", "netz_m", "netz_g", "lieferwagen", "lastwagen", "kohlezug", "frachter", "kutter", "oel", "oel_g", "psw", "tagebau", "bergwerk", "gasfeld", "bohrinsel", "kohlehafen", "lager_k", "geo", "geo_g", "bio", "bio_m", "umbau", "umbau_see", "atom_g", "kohle_g", "braun_g", "gas_m", "gas_g", "wasser_m", "wasser_g", "grenz", "alt", "wasser", "gas", "kohle", "braun", "atom", "kirche", "rathaus", "baustelle", "baustelle_1", "baustelle_3"]
const RAUCH := {"oel": 1, "oel_g": 2, "geo": 1, "geo_g": 3, "bio": 1, "bio_m": 1, "atom_g": 4, "kohle_g": 3, "braun_g": 5, "gas_m": 2, "gas_g": 3, "alt": 1, "gas": 1, "kohle": 2, "braun": 3, "atom": 2, "fabrik": 1, "stahl": 2, "chemie": 1}
const LICHT := {"grenz": 1, "stahl": 1, "rz": 1, "flug": 2}
const ROTOREN := {"windrad": 1, "windrad_m": 1, "windrad_g": 1, "seerad": 1, "seerad_g": 1, "wind_m": 3, "wind_g": 5, "off_g": 5, "wind": 2, "off": 3}
const SYMBOLE := preload("res://modelle/symboltafel.gd").VORRAT + [
	"import", "export", "reserve", "abgeregelt", "stadt", "industrie", "speicher", "notfall",
	"firma_1", "firma_2", "firma_3", "firma_4",
	"rohstoffe", "auftrag",
	"leitung", "problem", "anfrage", "sturm", "fertig", "geld",
	"bautrupp", "firma", "klemmbrett", "netzplan", "pause", "play",
]

class Messung:
	var radius: float = 0.0
	var boden: float = INF
	var dreiecke: int = 0
	var fenster: int = 0
	var rotoren: Dictionary[Vector3, float] = {}

var _fehler: int = 0
var _varianten: int = 0
var _material: Material


func _init() -> void:
	var pflicht := PackedStringArray(ORTE.keys())
	pflicht.append("busch")
	pflicht.append_array(PackedStringArray(ZUSAETZE.keys()))
	for serie: String in SERIEN:
		for i: int in SERIEN[serie]:
			pflicht.append("%s_%d" % [serie, i + 1])
	pflicht.append_array(PackedStringArray(SEILE.keys()))
	var arten: PackedStringArray = Modelle.arten()
	var ausstellung := PackedStringArray()
	for reihe: Array in GALERIE.GRUPPEN["alle"]:
		ausstellung.append_array(PackedStringArray(reihe))
	for art: String in pflicht:
		_pruefe(arten.count(art) == 1, art + " fehlt oder steht doppelt in arten()")
		_pruefe(ausstellung.count(art) == 1, art + " fehlt oder steht doppelt in der Galerie")
		_modell(art)
	for art: String in NEU:
		_pruefe(arten.count(art) == 1, art + " fehlt oder steht doppelt in arten()")
		var gezeigt: bool = false
		for reihen: Array in GALERIE.GRUPPEN.values():
			for reihe: Array in reihen:
				if art in reihe:
					gezeigt = true
		_pruefe(gezeigt, art + " fehlt in der Galerie")
		if art in RegelnDaten.ARTEN:
			_pruefe(art in Modelle.ORTE, art + " fehlt in Modelle.ORTE")
			_pruefe(is_equal_approx(NEU[art], RegelnDaten.ARTEN[art].r), art + " hat einen anderen Spielradius")
		_modell(art)
	_pruefe(arten.size() == pflicht.size() + NEU.size(), "Ungeprüfte Einträge in arten()")
	for betrieb: String in ["molkerei", "baeckerei", "papier", "moebel", "fahrrad"]:
		var variante: Node3D = Modelle.erzeuge(betrieb, 2)
		var form: Mesh = variante.get_node("Koerper").mesh
		_pruefe(form != Modelle.netz(betrieb) and form.get_aabb().size != Modelle.netz(betrieb).get_aabb().size,
				betrieb + " hat keine zweite Bauform")
		_pruefe(form.get_aabb().is_equal_approx(Modelle.netz(betrieb + "_2").get_aabb()), betrieb + " zweite Form weicht ab")
		variante.free()
	for park: String in ["pw", "ps"]:
		var vorbild: String = "wind" if park == "pw" else "solar"
		var ort: Node3D = Modelle.erzeuge(park)
		_pruefe(ort != null and Modelle.netz(park) == Modelle.netz(vorbild), park + " gehört zu " + vorbild)
		if ort != null:
			ort.free()
	_pruefe(Modelle.netz("baustelle_2") == Modelle.netz("baustelle"), "Baustufe 2 ist der Standard")
	_pruefe(Modelle.netz("unbekannt") == null, "Unbekanntes Netz akzeptiert")
	_seile()
	_umbau()
	for art: String in Modelle.ZUSAETZE:
		if not (art.begins_with("gleis_") or art.begins_with("strasse_") or art == "bahnuebergang"):
			continue
		var punkte: PackedVector3Array = Modelle.Wege.punkte(art)
		var soll: int = {"ende": 1, "abzweig": 3, "kreuzung": 4}.get(art.get_slice("_", 1), 4 if art == "bahnuebergang" else 2)
		_pruefe(punkte.size() == soll, art + " Verbindungen")
		for p: Vector3 in punkte:
			_pruefe(is_equal_approx(p.y, 0.18) and is_equal_approx(Vector2(p.x, p.z).length(), 6.0 if art.ends_with("_bruecke") else 4.0), art + " Raster")
	for typ: String in ["kstadt", "stadt", "gstadt"]:
		var bestand: int = 0
		for i: int in range(1, 5):
			var k: String = Modelle.stadtmodell(typ, i)
			var anzahl: int = Modelle.netz(k).surface_get_array_len(0)
			_pruefe(anzahl > bestand, k + " wächst nicht")
			bestand = anzahl
			_pruefe(Modelle.anschlussplaetze(k) == Modelle.anschlussplaetze(typ + "_1"), k + " versetzt Anschluss")
	for form: int in 3:
		var vorher := PackedVector3Array()
		for i: int in 8:
			var art: String = Modelle.dorfmodell(400 + i * 100, form)
			if form == 0:
				_pruefe(art == "dorf_%d" % (i + 1) and art == Modelle.dorfmodell(400 + i * 100), "Dorfstufe " + art)
			_pruefe(Modelle.anschlussplaetze(art) == Modelle.anschlussplaetze(Modelle.dorfmodell(400, form)), art + " versetzt Anschluss")
			var jetzt: PackedVector3Array = Modelle.netz(art).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			_pruefe(jetzt.size() > vorher.size() and jetzt.slice(0, vorher.size()) == vorher, art + " verschiebt Bestand")
			vorher = jetzt
	for art: String in ["uw", "uw3", "sp", "netz", "netz_m", "netz_g"]:
		var felder: Array[Dictionary] = Modelle.felder(art)
		_pruefe(felder.size() == {"netz": 2, "netz_m": 4, "netz_g": 6}.get(art, 8), art + " Feldzahl")
		if art.begins_with("netz"):
			var aussen: Dictionary = Modelle.aussenanschluss(art)
			_pruefe(aussen.ort == aussen.seile[1] and aussen.richtung == Vector2.UP, art + " Abgang")
			felder.append(aussen)
		var ecken: PackedVector3Array = Modelle.netz(art).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for f: Dictionary in felder:
			_pruefe(f.seile is PackedVector3Array and f.seile.size() == 3, art + " Seilzahl")
			for punkt: Vector3 in f.seile:
				_pruefe(ecken.has(punkt), art + " Seil ohne Isolator")
	for art: String in Modelle.ORTE + Modelle.SIEDLUNG.keys():
		for stufe: int in (3 if art in Modelle.SIEDLUNG else 1):
			var plaetze: Array[Dictionary] = Modelle.anschlussplaetze(art, stufe)
			_pruefe(plaetze.size() >= 4 and plaetze.size() <= 6, art + " Anschlusszahl")
			var gesehen: Array[Vector3] = []
			for platz: Dictionary in plaetze:
				_pruefe(platz.ort not in gesehen, art + " doppelter Anschlussplatz")
				gesehen.append(platz.ort)
				_pruefe(platz.richtung.is_normalized() and platz.ort.is_finite(), art + " Anschlusslage")
				if art.begins_with("wasser") or art in ["hafen", "kohlehafen"]:
					_pruefe(platz.richtung.y <= 0, art + " Anschluss im Wasser")
	for miene: String in ["neutral", "freut_sich", "besorgt", "erklaert", "ueberrascht", "nachdenklich", "zeigt"]:
		var bild := load("res://modelle/begleiter/%s.png" % miene) as Texture2D
		_pruefe(bild != null and bild.get_size() == Vector2(512, 576)
				and bild.get_image().get_pixel(0, 0).a < 0.02 and bild.get_image().get_pixel(256, 150).a > 0.98, miene + " Porträtformat")
	var nord := load("res://modelle/menue/karte_nordland.png") as Texture2D
	_pruefe(nord != null and nord.get_size() == Vector2(840, 352), "Menükarte Nordland")
	for name: String in ["gaskrise", "sturm", "flaute", "hitze", "kaelte", "notfall"]:
		var bild: Texture2D = load("res://modelle/szenen/%s.png" % name)
		_pruefe(bild != null and bild.get_size() == Vector2(960, 540), name + " Ereignisbild")
	for art: String in ORTE.keys() + SYMBOLE:
		_symbol(art)
	print("%d Modelle, %d Varianten, %d Seilsätze, %d Symbole. %d Fehler." % [
		pflicht.size() + NEU.size(), _varianten, Modelle.SEILPUNKTE.size(), ORTE.size() + SYMBOLE.size(), _fehler])
	quit(0 if _fehler == 0 else 1)


func _umbau() -> void:
	for art: String in ORTE.keys() + NEU.keys():
		if art not in RegelnDaten.ARTEN or RegelnDaten.ARTEN[art].t != "g":
			continue
		var kran := Modelle.umbau(art)
		if kran == null:
			_pruefe(false, art + " hat keine Umbau-Stufe")
			continue
		var bau := kran.get_node("Koerper") as MeshInstance3D
		var platz: AABB = kran.transform * bau.mesh.get_aabb()
		var anlage: AABB = Modelle.netz(art).get_aabb()
		_pruefe(platz.position.z > anlage.end.z and absf(platz.position.y) < EPS,
				art + " berührt die Umbau-Stufe oder steht zu hoch")
		kran.free()
	_pruefe(Modelle.umbau("unbekannt") == null, "Umbau ohne Ausgangsmodell akzeptiert")


func _pruefe(ok: bool, meldung: String) -> void:
	if not ok:
		_fehler += 1
		push_error(meldung)


func _radius(art: String) -> float:
	if art in ORTE:
		return ORTE[art]
	if art in NEU:
		return NEU[art]
	if art in ZUSAETZE:
		return ZUSAETZE[art]
	# Lokale Grenzen für die MultiMesh-Objekte ohne Tabellenwert.
	if art in SEILE:
		return 2.9
	return 1.25 if "haus_" in art else 1.8


func _budget(art: String) -> int:
	if art.begins_with("mast_") and art in Modelle.SEILPUNKTE:
		return 400
	if "haus_" in art:
		return 150
	if "baum_" in art or art == "busch" or art.begins_with("fels_"):
		return 100
	if art in SEILE:
		return 400
	return 6000 if art in ["atom", "atom_g"] else 3000


func _modell(art: String) -> void:
	var netz: Mesh = Modelle.netz(art)
	_pruefe(netz is ArrayMesh and netz == Modelle.netz(art), art + " fehlt im Mesh-Speicher")
	if netz == null:
		return
	var anzahl: int = 4 if "haus_" in art or art in GEWERBE else 1
	var farbsaetze: Array[PackedColorArray] = []
	for saat: int in anzahl:
		var ort: Node3D = Modelle.erzeuge(art, saat)
		var kopie: Node3D = Modelle.erzeuge(art, saat - 4)
		var name: String = "%s (%d)" % [art, saat]
		if ort == null or kopie == null or ort == kopie:
			_pruefe(false, name + " erzeugt keine unabhängigen Instanzen")
			if is_instance_valid(ort):
				ort.free()
			if is_instance_valid(kopie):
				kopie.free()
			continue
		if art.begins_with("lager_"):
			var teil := ort.get_child(1) as MeshInstance3D
			var voll: Transform3D = teil.transform
			var stein: Mesh = teil.mesh
			Modelle.fuellstand(ort, -1.0, "braunkohle")
			_pruefe(teil.transform != voll and kopie.get_child(1).transform == voll, name + " Füllstand")
			if art.begins_with("lager_k"):
				_pruefe(not teil.visible and teil.mesh != stein, name + " Kohlefarbe")
			Modelle.fuellstand(ort, 2.0, "steinkohle")
			_pruefe(teil.visible and teil.transform == voll and teil.mesh == stein, name + " Wiederbefüllung")
		var m := Messung.new()
		if ort.has_method("stelle"):
			_bewegung(ort, art)
		_knoten(name, art, ort, kopie, m)
		var koerper := ort.get_node_or_null("Koerper") as MeshInstance3D
		if koerper != null and koerper.mesh != null and koerper.mesh.get_surface_count() == 1:
			_pruefe(saat != 0 or koerper.mesh == netz, name + " weicht von netz() ab")
			var farben: PackedColorArray = koerper.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
			farbsaetze.append(farben)
		_pruefe(absf(m.boden) < EPS, "%s steht bei Y = %.5f" % [name, m.boden])
		_pruefe(m.radius <= _radius(art) + EPS, "%s Radius %.4f > %.2f" % [name, m.radius, _radius(art)])
		_pruefe(m.dreiecke > 0 and m.dreiecke <= _budget(art),
				"%s hat %d Dreiecke bei einem Budget von %d" % [name, m.dreiecke, _budget(art)])
		var hat_fenster: bool = "haus_" in art or art in GEWERBE or art in FENSTER
		_pruefe((m.fenster > 0) == hat_fenster, name + " hat die falsche Fenstermarkierung")
		if saat == 0 and "--details" in OS.get_cmdline_user_args():
			print("%-17s %4d Dreiecke   r = %.4f   Y = %.4f" % [art, m.dreiecke, m.radius, m.boden])
		_varianten += 1
		ort.free()
		kopie.free()
	if anzahl > 1:
		_pruefe(farbsaetze.size() == anzahl and farbsaetze.count(farbsaetze[0]) < anzahl,
				art + " reagiert nicht auf die Saat")


func _bewegung(ort: Node3D, art: String) -> void:
	ort.call("_ready")
	ort.set_process(false)
	for g: Node in ort.get_children():
		if not g is MeshInstance3D or g.name == &"Koerper":
			continue
		var ursprung: Transform3D = g.transform
		var bewegt: bool = false
		var groesster: float = 0
		var tiefster: float = INF
		var punkte: PackedVector3Array = g.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for i: int in 64:
			ort.call("stelle", i * 0.252)
			bewegt = bewegt or not ursprung.is_equal_approx(g.transform)
			for punkt: Vector3 in punkte:
				var ortsteil: Vector3 = g.transform * punkt
				groesster = maxf(groesster, Vector2(ortsteil.x, ortsteil.z).length())
				tiefster = minf(tiefster, ortsteil.y)
		_pruefe(bewegt and groesster <= _radius(art) + EPS and tiefster >= -EPS,
				"%s/%s Bewegung r=%.3f y=%.3f" % [art, g.name, groesster, tiefster])
		ort.call("stelle", 0.0)


func _knoten(name: String, art: String, ort: Node3D, kopie: Node3D, m: Messung) -> void:
	var erwartet: Array[String] = ["Koerper"]
	if art.begins_with("lager_k"):
		erwartet.append("Halde")
	elif art.begins_with("lager_"):
		erwartet.append("Deckel")
		if art.begins_with("lager_g"):
			erwartet.append("Glocke")
	var antriebe := {"bagger": ["Schaufelrad"], "tagebau": ["Schaufelrad"], "bergwerk": ["Rad"], "gasfeld": ["Wippe", "Flamme"],
			"bohrinsel": ["Flamme"], "kohlehafen": ["Ausleger"]}
	for teil: String in antriebe.get(art, []):
		erwartet.append(teil)
	var zahlen: Dictionary = {
		"Rotor": ROTOREN.get(art, 0), "Licht": LICHT.get(art, 0),
		"Rauch": RAUCH.get(art, 0), "Ladung": 3 if art in ["bat", "bat_m", "bat_g", "psw"] else 0,
	}
	for kennung: String in zahlen:
		for i: int in zahlen[kennung]:
			erwartet.append(kennung + str(i + 1))
	_pruefe(ort.get_child_count() == erwartet.size(), name + " hat eine unerwartete Knotenzahl")
	_pruefe(ort.transform.is_equal_approx(Transform3D.IDENTITY), name + " hat einen versetzten Ursprung")
	for schluessel: String in erwartet:
		var pfad: String = name + "/" + schluessel
		var kind: Node = ort.get_node_or_null(NodePath(schluessel))
		if schluessel.begins_with("Rauch"):
			_pruefe(kind is Marker3D and kind.position.y > 0 and
					Vector2(kind.position.x, kind.position.z).length() <= _radius(art), pfad + " ist kein gültiger Rauchpunkt")
			continue
		var anderes := kopie.get_node_or_null(NodePath(schluessel)) as MeshInstance3D
		if not kind is MeshInstance3D or kind.mesh == null or anderes == null:
			_pruefe(false, pfad + " fehlt oder hat kein Mesh")
			continue
		_pruefe(kind.mesh == anderes.mesh, pfad + " erzeugt sein Mesh mehrfach")
		if schluessel.begins_with("Licht") or schluessel.begins_with("Ladung"):
			_pruefe(kind.material_override != null and kind.material_override != anderes.material_override,
					pfad + " braucht ein eigenes Material pro Instanz")
		else:
			_pruefe(kind.material_override == null, pfad + " überschreibt das gemeinsame Material")
		_mesh(pfad, kind, m)
	_pruefe(m.rotoren.size() == zahlen["Rotor"], name + " hat überlagerte Rotornaben")


func _mesh(pfad: String, knoten: MeshInstance3D, m: Messung) -> void:
	var mesh: Mesh = knoten.mesh
	if not mesh is ArrayMesh or mesh.get_surface_count() != 1 or mesh.surface_get_primitive_type(0) != Mesh.PRIMITIVE_TRIANGLES:
		_pruefe(false, pfad + " erwartet ein Dreiecksmesh mit genau einer Oberfläche")
		return
	if _material == null:
		_material = mesh.surface_get_material(0)
		_pruefe(_material is StandardMaterial3D and _material.vertex_color_use_as_albedo, "Material ohne Vertexfarben")
	_pruefe(mesh.surface_get_material(0) == _material, pfad + " teilt das Material nicht")
	var daten: Array = mesh.surface_get_arrays(0)
	if daten[Mesh.ARRAY_NORMAL] == null or daten[Mesh.ARRAY_COLOR] == null or daten[Mesh.ARRAY_INDEX] == null:
		_pruefe(false, pfad + " braucht Normalen, Vertexfarben und Indizes")
		return
	var punkte: PackedVector3Array = daten[Mesh.ARRAY_VERTEX]
	var normalen: PackedVector3Array = daten[Mesh.ARRAY_NORMAL]
	var farben: PackedColorArray = daten[Mesh.ARRAY_COLOR]
	var indizes: PackedInt32Array = daten[Mesh.ARRAY_INDEX]
	if punkte.is_empty() or normalen.size() != punkte.size() or farben.size() != punkte.size() or indizes.size() % 3 != 0:
		_pruefe(false, pfad + " hat unvollständige Geometriedaten")
		return
	var rotor: bool = String(knoten.name).begins_with("Rotor")
	var laenge: float = 0.0
	for i: int in punkte.size():
		var p: Vector3 = punkte[i]
		var v: Vector3 = knoten.transform * p
		if not v.is_finite() or not normalen[i].is_normalized():
			_pruefe(false, "%s hat einen ungültigen Punkt oder eine ungültige Normale bei %d" % [pfad, i])
			return
		if rotor:
			# Ein voller Umlauf um die lokale Z-Achse hat zwei unabhängige
			# Extremwerte für die Grundfläche und die tiefste Blattspitze.
			var r: float = Vector2(p.x, p.y).length()
			laenge = maxf(r, laenge)
			v.x = absf(knoten.position.x) + r
			v.y = knoten.position.y - r
		m.radius = maxf(m.radius, Vector2(v.x, v.z).length())
		m.boden = minf(m.boden, v.y)
		var farbe: Color = farben[i]
		if farbe.a == 0:
			m.fenster += 1
			if farbe.to_rgba32() not in [P.GLAS.to_rgba32(), P.FENSTER.to_rgba32()]:
				_pruefe(false, pfad + " markiert eine Fremdfarbe als Fenster")
				return
		elif farbe.a != 1:
			_pruefe(false, pfad + " hat eine teilweise transparente Fläche")
			return
	if rotor:
		var mitte: Vector3 = knoten.position
		_pruefe(knoten.basis.z.is_equal_approx(Vector3.BACK) and laenge > 0 and mitte.y > laenge,
				pfad + " hat keinen freien Umlauf um Z")
		for ort: Vector3 in m.rotoren:
			if is_equal_approx(mitte.z, ort.z):
				_pruefe(ort.distance_to(mitte) > laenge + m.rotoren[ort], pfad + " berührt einen Nachbarrotor")
		m.rotoren[mitte] = laenge
	for i: int in range(0, indizes.size(), 3):
		var a: int = indizes[i]
		var b: int = indizes[i + 1]
		var c: int = indizes[i + 2]
		if mini(a, mini(b, c)) < 0 or maxi(a, maxi(b, c)) >= punkte.size():
			_pruefe(false, pfad + " enthält einen ungültigen Index")
			return
		var n: Vector3 = (punkte[c] - punkte[a]).cross(punkte[b] - punkte[a]).normalized()
		if n.dot(normalen[a]) < 0.99 or normalen[a] != normalen[b] or normalen[a] != normalen[c]:
			_pruefe(false, "%s hat ein entartetes oder falsch schattiertes Dreieck bei Index %d" % [pfad, i])
			return
	m.dreiecke += int(indizes.size() / 3.0)


func _seile() -> void:
	_pruefe(Modelle.SEILPUNKTE.is_read_only(), "Seilpunkte sind nicht schreibgeschützt")
	for art: String in Modelle.SEILPUNKTE:
		var netz: Mesh = Modelle.netz(art)
		if not Modelle.SEILPUNKTE.has(art) or netz == null:
			_pruefe(false, art + " hat keine Seilpunkte oder kein Mesh")
			continue
		# Vor dem typisierten Zugriff auch die tatsächliche Array-Art kontrollieren.
		if typeof(Modelle.SEILPUNKTE.get(art)) != TYPE_PACKED_VECTOR3_ARRAY:
			_pruefe(false, art + " braucht ein PackedVector3Array")
			continue
		var punkte: PackedVector3Array = Modelle.SEILPUNKTE[art]
		var ecken: PackedVector3Array = netz.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var doppelt: bool = art in Modelle.DOPPEL or art.begins_with("mast_doppel") or art == "mast_misch"
		_pruefe(punkte.size() == SEILE.get(art, 6 if doppelt else 3), art + " hat die falsche Seilzahl")
		for p: Vector3 in punkte:
			var abstand: float = INF
			for ecke: Vector3 in ecken:
				abstand = minf(abstand, p.distance_to(ecke))
			_pruefe(punkte.count(p) == 1 and p.y > 0 and abstand < 0.18,
					"%s hat einen ungültigen oder freien Seilpunkt %s" % [art, p])


func _symbol(art: String) -> void:
	var pfad: String = "res://modelle/symbole/%s.svg" % art
	if not ResourceLoader.exists(pfad):
		_pruefe(false, pfad + " fehlt. Vor der Prüfung Godot mit --import starten.")
		return
	var textur := load(pfad) as Texture2D
	if textur == null or textur.get_size() != Vector2(48, 48):
		_pruefe(false, pfad + " hat nicht die Größe 48 × 48")
		return
	var bild: Image = textur.get_image()
	if bild == null or bild.is_empty():
		_pruefe(false, pfad + " hat keine Bilddaten")
		return
	var sichtbar: int = 0
	for y: int in 48:
		for x: int in 48:
			var c: Color = bild.get_pixel(x, y)
			if c.a > 0.5:
				sichtbar += 1
				if minf(c.r, minf(c.g, c.b)) < 0.97:
					_pruefe(false, pfad + " ist nicht einfarbig weiß")
					return
	_pruefe(sichtbar > 0 and sichtbar < 48 * 48 and bild.get_pixel(0, 0).a == 0,
			pfad + " ist leer oder der Hintergrund ist nicht transparent")

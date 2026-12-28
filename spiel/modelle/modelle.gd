class_name Modelle
extends RefCounted
## Lokale Koordinaten in Spielkilometern. Vorne ist +Z, Boden ist Y = 0.
## Auf dem Hauptthread aufrufen. Geteilte Meshes und Materialien nicht verändern.

const B := preload("res://modelle/baukasten.gd")
const Bauplan := preload("res://modelle/bauplan.gd")
const Freileitung := preload("res://modelle/freileitung.gd")
const Landesnetz := preload("res://modelle/landesnetz.gd")
const Netzbau := preload("res://modelle/netzbau.gd")
const Markierungen := preload("res://modelle/markierungen.gd")
const Kraftwerke := preload("res://modelle/kraftwerke.gd")
const Gewerbe := preload("res://modelle/gewerbe.gd")
const Wege := preload("res://modelle/wege.gd")
const Stadtbild := preload("res://modelle/stadtbild.gd")
const Siedlung := preload("res://modelle/siedlung.gd")
const Landschaft := preload("res://modelle/landschaft.gd")

const ORTE := [
	"marschhof", "weide", "saatfeld", "waldstueck", "feldweg", "schaf", "schafherde",
	"tankwagen", "kohlelaster", "kohlezug_kurz", "gastanker",
	"wahrzeichen_kessel", "wahrzeichen_seestadt",
	"lager_k_m", "lager_k_g", "lager_g_m", "lager_g_g", "lager_o", "lager_o_m", "lager_o_g",
	"molkerei_2", "baeckerei_2", "papier_2", "moebel_2", "fahrrad_2",
	"tagebau_frei", "tagebau_abbau", "tagebau_leer", "tagebau_gruen", "bagger",
	"terrasse_gerade_1", "terrasse_ecke_1", "terrasse_ende_1", "terrasse_gerade_2", "terrasse_ecke_2", "terrasse_ende_2",
	"mast_20_2", "mast_110_2", "mast_380_2", "kabelende_20",
	"windrad", "windrad_m", "windrad_g", "parkanschluss", "solarfeld_1", "solarfeld_2", "solarfeld_3", "seerad", "seerad_g", "seeplattform",
	"kstadt_1", "kstadt_2", "kstadt_3", "kstadt_4",
	"stadt_1", "stadt_2", "stadt_3", "stadt_4",
	"gstadt_1", "gstadt_2", "gstadt_3", "gstadt_4",
	"strassendorf_1", "strassendorf_2", "strassendorf_3", "strassendorf_4",
	"strassendorf_5", "strassendorf_6", "strassendorf_7", "strassendorf_8",
	"uferdorf_1", "uferdorf_2", "uferdorf_3", "uferdorf_4",
	"uferdorf_5", "uferdorf_6", "uferdorf_7", "uferdorf_8",
	"dorf_1", "dorf_2", "dorf_3", "dorf_4", "dorf_5", "dorf_6", "dorf_7", "dorf_8",
	"notstrom",
	"molkerei", "baeckerei", "tischlerei", "papier", "moebel", "fahrrad",
	"netz", "netz_m", "netz_g",
	"bauplatz",
	"oel", "oel_g", "psw", "tagebau", "bergwerk", "gasfeld", "bohrinsel", "kohlehafen", "lager_k", "lager_g",
	"mast_doppel_mv", "mast_doppel_hv", "mast_doppel_ehv", "mast_abzweig_mv", "mast_abzweig_hv", "mast_misch",
	"anschluss_mv", "anschluss_hv", "anschluss_ehv",
	"geo", "geo_g",
	"bio", "bio_m",
	"mast_liegt_mv", "mast_liegt_hv", "mast_liegt_ehv", "seil_liegt",
	"leitung_20", "leitung_110", "leitung_380",
	"umbau", "umbau_see",
	"atom_g",
	"kohle_g", "braun_g",
	"bat_m", "bat_g",
	"gas_m", "gas_g",
	"wasser_m", "wasser_g",
	"solar_m", "solar_g",
	"wind_m", "wind_g", "off_g",
	"sp", "uw", "uw3", "grenz",
	"alt", "wind", "solar", "wasser", "off", "bat", "gas", "kohle", "braun", "atom",
	"saege", "kuehl", "fabrik", "hafen", "flug", "rz", "stahl", "chemie", "kirche", "rathaus",
	"baustelle", "fahne",
]
const NETZE := [
	"haus_1", "haus_2", "haus_3", "haus_4", "haus_5", "haus_6",
	"stadthaus_1", "stadthaus_2", "stadthaus_3", "stadthaus_4",
	"hochhaus_1", "hochhaus_2", "hochhaus_3",
	"nadelbaum_1", "nadelbaum_2", "nadelbaum_3", "laubbaum_1", "laubbaum_2", "laubbaum_3",
	"busch", "fels_1", "fels_2", "mast_20", "mast_110", "mast_380", "portal_20", "portal_110", "portal_380",
]
# Zusätzliche Einzelmeshes. baustelle_2 ist ein Alias für baustelle.
const ZUSAETZE := [
	"acker", "kornfeld", "hecke", "einzelhof", "bootssteg",
	"strasse_gerade", "strasse_kurve", "strasse_abzweig",
	"strasse_kreuzung", "strasse_ende", "strasse_bruecke",
	"gleis_gerade", "gleis_kurve", "gleis_abzweig",
	"gleis_kreuzung", "gleis_ende", "gleis_bruecke",
	"bahnuebergang",
	"lieferwagen", "lastwagen", "kohlezug", "frachter", "kutter",
	"baustelle_1", "baustelle_3",
	"dorfhaus_1", "dorfhaus_2", "dorfhaus_3", "dorfhaus_4",
]

# Reihenfolge je Ebene entspricht den Leitungen des Prototyps, in lokalen Koordinaten.
const MASTMASS := 0.7
const DOPPEL := {"mast_20_2": "mast_doppel_mv", "mast_110_2": "mast_doppel_hv", "mast_380_2": "mast_doppel_ehv"}
static var _vorlage: Dictionary[String, PackedVector3Array] = _seilpunkte()
static var SEILPUNKTE: Dictionary[String, PackedVector3Array] = _aufhaengung()
static var _huellen: Dictionary[String, PackedVector2Array] = {}
const SIEDLUNG := {"dorf": 5.4, "kstadt": 7.6, "stadt": 10.8, "gstadt": 14.6}


static func _aufhaengung() -> Dictionary[String, PackedVector3Array]:
	var aus: Dictionary[String, PackedVector3Array] = {}
	for art: String in _vorlage:
		var satz := PackedVector3Array()
		for p: Vector3 in _vorlage[art]:
			satz.append(p * MASTMASS)
		aus[art] = satz
	aus.make_read_only()
	return aus


static func _seilpunkte() -> Dictionary[String, PackedVector3Array]:
	var punkte: Dictionary[String, PackedVector3Array] = {






	"mast_doppel_mv": PackedVector3Array([Vector3(-1, 2.52, 0), Vector3(-0.86, 3.2, 0), Vector3(-0.62, 3.88, 0), Vector3(1, 2.52, 0), Vector3(0.86, 3.2, 0), Vector3(0.62, 3.88, 0)]),
	"mast_doppel_hv": PackedVector3Array([Vector3(-1.78, 4.52, 0), Vector3(-1.531, 5.96, 0), Vector3(-1.104, 7.4, 0), Vector3(1.78, 4.52, 0), Vector3(1.531, 5.96, 0), Vector3(1.104, 7.4, 0)]),
	"mast_doppel_ehv": PackedVector3Array([Vector3(-2.62, 7.56, 0), Vector3(-2.253, 9.393, 0), Vector3(-1.624, 11.226, 0), Vector3(2.62, 7.56, 0), Vector3(2.253, 9.393, 0), Vector3(1.624, 11.226, 0)]),
	"mast_abzweig_mv": PackedVector3Array([Vector3(-1, 2.72, 0), Vector3(1, 2.72, 0), Vector3(0, 3.14, -1)]),
	"mast_abzweig_hv": PackedVector3Array([Vector3(-1.75, 5.4, 0), Vector3(1.75, 5.4, 0), Vector3(0, 6.25, -1.75)]),
	"mast_misch": PackedVector3Array([Vector3(-1.78, 6.12, 0), Vector3(1.78, 6.12, 0), Vector3(0, 7.52, -1.03), Vector3(-1.19, 3.54, 0), Vector3(1.19, 3.54, 0), Vector3(0, 4.43, -0.768)]),
	"anschluss_mv": PackedVector3Array([Vector3(-0.55, 2.6, 0.22), Vector3(0, 2.6, -0.4), Vector3(0.55, 2.6, 0.22)]),
	"anschluss_hv": PackedVector3Array([Vector3(-0.76, 4.2, 0.22), Vector3(0, 4.2, -0.4), Vector3(0.76, 4.2, 0.22)]),
	"anschluss_ehv": PackedVector3Array([Vector3(-0.98, 6.4, 0.22), Vector3(0, 6.4, -0.4), Vector3(0.98, 6.4, 0.22)]),
	"mast_20": PackedVector3Array([Vector3(-0.75, 2.9, 0), Vector3(0, 3.2, 0), Vector3(0.75, 2.9, 0)]),
	"mast_110": PackedVector3Array([Vector3(-1.6, 5.4, 0), Vector3(1.6, 5.4, 0), Vector3(-1, 7, 0), Vector3(1, 7, 0)]),
	"mast_380": PackedVector3Array([Vector3(-2.6, 8, 0), Vector3(2.6, 8, 0), Vector3(-2, 9.8, 0),
		Vector3(2, 9.8, 0), Vector3(-1.2, 11.3, 0), Vector3(1.2, 11.3, 0)]),
	"portal_20": PackedVector3Array([Vector3(-0.6, 2, 0), Vector3(0, 2, 0), Vector3(0.6, 2, 0)]),
	"portal_110": PackedVector3Array([Vector3(-1.28, 4.2, 0), Vector3(1.28, 4.2, 0), Vector3(-0.8, 4.2, 0), Vector3(0.8, 4.2, 0)]),
	"portal_380": PackedVector3Array([Vector3(-2.08, 6.4, 0), Vector3(2.08, 6.4, 0), Vector3(-1.6, 6.4, 0),
		Vector3(1.6, 6.4, 0), Vector3(-0.96, 6.4, 0), Vector3(0.96, 6.4, 0)]),
	}
	for art: String in DOPPEL:
		punkte[art] = punkte[DOPPEL[art]]
	punkte["kabelende_20"] = punkte["mast_20"]
	punkte.make_read_only()
	return punkte


## Nur die Darstellung. Die Einwohnerzahl liefert das Regelwerk.
static func dorfmodell(einwohner: int, form: int = 0) -> String:
	var typ: String = ["dorf", "strassendorf", "uferdorf"][posmod(form, 3)]
	return "%s_%d" % [typ, clampi(1 + floori((einwohner - 400) / 100.0), 1, 8)]


static func stadtmodell(art: String, stufe: int = 1) -> String:
	return "%s_%d" % [art, clampi(stufe, 1, 4)] if art in Stadtbild.ARTEN else ""


## Lokale XZ-Richtungen. +Z am Anschluss zeigt aus dem Werk heraus.
static func anschlussplaetze(schluessel: String, stufe: int = 0) -> Array[Dictionary]:
	var aus: Array[Dictionary] = []
	if schluessel.get_slice("_", 0) in Stadtbild.ARTEN and schluessel in ORTE:
		schluessel = stadtmodell(schluessel.get_slice("_", 0), 4)
	if schluessel.get_slice("_", 0) in ["dorf", "strassendorf", "uferdorf"] and schluessel in ORTE:
		# Auf das ausgewachsene Dorf ausrichten, damit der Anschluss stehen bleibt.
		schluessel = schluessel.get_slice("_", 0) + "_8"
	if schluessel in SIEDLUNG:
		var anteil: float = 0.94 if schluessel == "dorf" else 0.84
		var r: float = SIEDLUNG[schluessel] * minf(1, anteil + 0.08 * maxi(0, stufe)) + 1.41
		for i: int in 6:
			var n := Vector2.RIGHT.rotated(i * TAU / 6)
			aus.append({ort = Vector3(n.x, 0, n.y) * (r + 0.76), richtung = n})
		return aus
	if not _huellen.has(schluessel):
		var m: Mesh = netz(schluessel)
		if m == null:
			return aus
		var umriss := PackedVector2Array()
		for p: Vector3 in m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			umriss.append(Vector2(p.x, p.z))
		_huellen[schluessel] = Geometry2D.convex_hull(umriss)
	var h: PackedVector2Array = _huellen[schluessel]
	var ufer: bool = schluessel in ["hafen", "kohlehafen", "uferdorf_8"] or schluessel.begins_with("wasser")
	for seite: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		if ufer and seite == Vector2.DOWN:
			continue
		var rand: float = -INF
		for p: Vector2 in h:
			rand = maxf(rand, p.dot(seite))
		var quer: Vector2 = seite.orthogonal()
		var a: float = INF
		var b: float = -INF
		for p: Vector2 in h:
			if p.dot(seite) >= rand - 0.32:
				a = minf(a, p.dot(quer))
				b = maxf(b, p.dot(quer))
		var doppelt: bool = (ufer and seite == Vector2.UP) or (not ufer and seite.y != 0 and b - a > 4)
		for t: float in ([0.24, 0.76] if doppelt else [0.5]):
			var q: Vector2 = seite * (rand + 0.76) + quer * lerpf(a, b, t)
			aus.append({ort = Vector3(q.x, 0, q.y), richtung = seite})
	return aus

static var _plaene: Dictionary[String, Bauplan] = {}


static var _alterung: ShaderMaterial


static func alterungsstoff() -> ShaderMaterial:
	if _alterung == null:
		_alterung = ShaderMaterial.new()
		_alterung.shader = preload("res://modelle/alterung.gdshader")
	return _alterung


static func setze_alter(werk: Node3D, wert: float) -> void:
	for teil: Node in werk.get_children():
		if teil is MeshInstance3D and not (teil.name.begins_with("Licht") or teil.name.begins_with("Ladung")):
			teil.material_override = alterungsstoff()
			teil.set_instance_shader_parameter("alter", clampf(wert, 0, 1))


## Je ein Material für einzelne Verbraucher und für ganze Häusergruppen teilen.
static func versorgungsstoff(menge: bool = false) -> ShaderMaterial:
	var stoff := ShaderMaterial.new()
	stoff.shader = preload("res://modelle/versorgung.gdshader")
	stoff.set_shader_parameter("menge", menge)
	return stoff


static func aussenanschluss(schluessel: String) -> Dictionary:
	return Landesnetz.aussen(schluessel)


static func felder(schluessel: String) -> Array[Dictionary]:
	if schluessel in Landesnetz.STUFEN:
		return Landesnetz.felder(schluessel)
	return Netzbau.felder(schluessel)


static func arten() -> PackedStringArray:
	var alle: PackedStringArray = PackedStringArray(ORTE)
	alle.append_array(PackedStringArray(NETZE))
	alle.append_array(PackedStringArray(ZUSAETZE))
	return alle


static func fuellstand(knoten: Node3D, anteil: float, roh: String = "") -> void:
	preload("res://modelle/lager.gd").stelle(knoten, anteil, roh)


static func erzeuge(art: String, saat: int = 0) -> Node3D:
	var plan: Bauplan = _plan(art, saat)
	if plan == null:
		return null
	var knoten: Node3D = plan.instanz(art)
	if art.begins_with("lager_"):
		fuellstand(knoten, 1.0)
	return knoten


## Als zusätzlicher Knoten unter dem bisherigen Ort. Die Welt setzt an
## Land die lokale Höhe am Kranfuß, auf See bleibt er auf dem Wasserspiegel.
static func umbau(art: String) -> Node3D:
	var anlage: Mesh = netz(art)
	if anlage == null:
		return null
	var see: bool = art in ["off", "off_g", "bohrinsel"]
	var kran := erzeuge("umbau_see" if see else "umbau")
	var rand: AABB = anlage.get_aabb()
	var s: float = clampf(rand.size.x * 0.102, 0.79, 1.24)
	kran.scale = Vector3.ONE * s
	kran.position = Vector3(rand.end.x * 0.62, 0, rand.end.z + 1.35 * s)
	return kran


static func netz(art: String) -> Mesh:
	var plan: Bauplan = _plan(art, 0)
	return plan.rumpf if plan != null else null


## Lokale X/Z und relative Höhe. Der gemeinsame Bauplan bleibt unverändert.
static func solarfeld(art: String, boden: Callable) -> ArrayMesh:
	if not art.begins_with("solarfeld_") or art not in ORTE:
		return null
	var b := B.new()
	preload("res://modelle/windpark.gd").solar(b, art, boden)
	return b.netz()


static func _plan(art: String, saat: int) -> Bauplan:
	if art == "pw":
		art = "wind"
	elif art == "baustelle_2":
		art = "baustelle"
	elif art == "ps":
		art = "solar"
	var variante: int = 0
	if art in Gewerbe.ARTEN or "haus_" in art:
		variante = posmod(saat, 4)
	var schluessel: String = art + "#" + str(variante)
	if _plaene.has(schluessel):
		return _plaene[schluessel]
	if art not in ORTE and art not in NETZE and art not in ZUSAETZE:
		return null
	var plan := Bauplan.new()
	var b := B.new()
	if art.begins_with("lager_"):
		preload("res://modelle/lager.gd").baue(b, plan, art)
	elif art.begins_with("solarfeld_"):
		preload("res://modelle/windpark.gd").solar(b, art, Callable())
	elif art.begins_with("windrad") or art.begins_with("seerad") or art in ["seeplattform", "parkanschluss"]:
		preload("res://modelle/windpark.gd").zelle(b, plan, art)
	elif _vorlage.has(art):
		var typ: String = DOPPEL.get(art, art)
		var teil := B.new()
		if typ == "kabelende_20":
			Netzbau.kabelende(teil, _vorlage[art])
		elif typ.begins_with("anschluss_"):
			Netzbau.anschluss(teil, _vorlage[art])
		elif typ.begins_with("mast_") and not typ.get_slice("_", 1).is_valid_int():
			Netzbau.gemeinsam(teil, typ, _vorlage[art])
		else:
			Netzbau.mast(teil, typ, _vorlage[art])
		b.einsetzen(teil, Vector3.ZERO, 0, MASTMASS)
	elif art.begins_with("tagebau_") or art == "bagger":
		preload("res://modelle/rohstoffe.gd").zelle(b, plan, art)
	elif art.begins_with("wahrzeichen_"):
		Stadtbild.wahrzeichen(b, art)
	elif art.begins_with("terrasse_"):
		Landschaft.terrasse(b, art)
	elif art == "bauplatz":
		Markierungen.bauplatz(b)
	elif art in ["tankwagen", "kohlelaster", "kohlezug_kurz", "gastanker", "lieferwagen", "lastwagen", "kohlezug", "frachter", "kutter"]:
		preload("res://modelle/verkehr.gd").neu(b, art)
	elif art in Landesnetz.STUFEN:
		Landesnetz.baue(b, art)
	elif art.begins_with("gleis_") or art.begins_with("strasse_") or art == "bahnuebergang":
		Wege.baue(b, art)
	elif art == "notstrom":
		Markierungen.notstrom(b)
	elif art.get_slice("_", 0) in Stadtbild.ARTEN:
		Stadtbild.baue(b, art)
	elif art.begins_with("strassendorf_") or art.begins_with("uferdorf_"):
		Siedlung.zeile(b, art.get_slice("_", 1).to_int(), art.begins_with("uferdorf_"))
	elif art.begins_with("dorf_"):
		Siedlung.dorf(b, art.get_slice("_", 1).to_int())
	elif art == "seil_liegt" or art.begins_with("mast_liegt_"):
		var bruch := B.new()
		Freileitung.schaden(bruch, art)
		b.einsetzen(bruch, Vector3.ZERO, 0, MASTMASS)
	elif art.begins_with("leitung_"):
		var mast: String = "mast_" + art.get_slice("_", 1)
		var muster := B.new()
		Freileitung.muster(muster, mast, _vorlage[mast])
		b.einsetzen(muster, Vector3.ZERO, 0, MASTMASS)
	elif art in ["sp", "uw", "uw3", "grenz"]:
		Netzbau.station(b, plan, art)
	elif art in ["kirche", "rathaus"] or "haus_" in art:
		Siedlung.baue(b, art, variante)
	elif art.ends_with("_2") and art.get_slice("_", 0) in Gewerbe.Betriebe.ARTEN:
		Gewerbe.baue(b, plan, art.get_slice("_", 0), 2)
	elif art in Gewerbe.ARTEN:
		Gewerbe.baue(b, plan, art, variante)
	elif art in ["marschhof", "weide", "saatfeld", "waldstueck", "feldweg", "schaf", "schafherde"]:
		Landschaft.nordflur(b, art)
	elif art in ["acker", "kornfeld", "hecke", "einzelhof", "bootssteg"]:
		Landschaft.flur(b, art)
	elif art in NETZE:
		Landschaft.baue(b, art)
	elif art == "baustelle" or art.begins_with("baustelle_"):
		var stufe: int = 2 if art == "baustelle" else art.get_slice("_", 1).to_int()
		Markierungen.baustelle(b, stufe)
	elif art in ["umbau", "umbau_see"]:
		Markierungen.umbau(b, art == "umbau_see")
	elif art == "fahne":
		Markierungen.fahne(b)
	else:
		Kraftwerke.baue(b, plan, art)
	plan.rumpf = b.netz()
	_plaene[schluessel] = plan
	return plan

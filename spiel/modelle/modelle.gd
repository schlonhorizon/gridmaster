class_name Modelle
extends RefCounted
## Lokale Koordinaten in Spielkilometern. Vorne ist +Z, Boden ist Y = 0.
## Auf dem Hauptthread aufrufen. Geteilte Meshes und Materialien nicht verändern.

const B := preload("res://modelle/baukasten.gd")
const Bauplan := preload("res://modelle/bauplan.gd")
const Freileitung := preload("res://modelle/freileitung.gd")
const Netzbau := preload("res://modelle/netzbau.gd")
const Markierungen := preload("res://modelle/markierungen.gd")
const Kraftwerke := preload("res://modelle/kraftwerke.gd")
const Gewerbe := preload("res://modelle/gewerbe.gd")
const Siedlung := preload("res://modelle/siedlung.gd")
const Landschaft := preload("res://modelle/landschaft.gd")

const ORTE := [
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
	"baustelle_1", "baustelle_3",
	"dorfhaus_1", "dorfhaus_2", "dorfhaus_3", "dorfhaus_4",
]

# Reihenfolge je Ebene entspricht den Leitungen des Prototyps, in lokalen Koordinaten.
# Die explizite Umwandlung erzeugt schon in der Konstanten gepackte Arrays.
const SEILPUNKTE: Dictionary[String, PackedVector3Array] = {
	"mast_20": [Vector3(-0.75, 2.9, 0), Vector3(0, 3.2, 0), Vector3(0.75, 2.9, 0)] as PackedVector3Array,
	"mast_110": [Vector3(-1.6, 5.4, 0), Vector3(1.6, 5.4, 0), Vector3(-1, 7, 0), Vector3(1, 7, 0)] as PackedVector3Array,
	"mast_380": [Vector3(-2.6, 8, 0), Vector3(2.6, 8, 0), Vector3(-2, 9.8, 0),
		Vector3(2, 9.8, 0), Vector3(-1.2, 11.3, 0), Vector3(1.2, 11.3, 0)] as PackedVector3Array,
	"portal_20": [Vector3(-0.6, 2, 0), Vector3(0, 2, 0), Vector3(0.6, 2, 0)] as PackedVector3Array,
	"portal_110": [Vector3(-1.28, 4.2, 0), Vector3(1.28, 4.2, 0), Vector3(-0.8, 4.2, 0), Vector3(0.8, 4.2, 0)] as PackedVector3Array,
	"portal_380": [Vector3(-2.08, 6.4, 0), Vector3(2.08, 6.4, 0), Vector3(-1.6, 6.4, 0),
		Vector3(1.6, 6.4, 0), Vector3(-0.96, 6.4, 0), Vector3(0.96, 6.4, 0)] as PackedVector3Array,
}

static var _plaene: Dictionary[String, Bauplan] = {}


static func arten() -> PackedStringArray:
	var alle: PackedStringArray = PackedStringArray(ORTE)
	alle.append_array(PackedStringArray(NETZE))
	alle.append_array(PackedStringArray(ZUSAETZE))
	return alle


static func erzeuge(art: String, saat: int = 0) -> Node3D:
	var plan: Bauplan = _plan(art, saat)
	return plan.instanz(art) if plan != null else null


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
	if SEILPUNKTE.has(art):
		Netzbau.mast(b, art, SEILPUNKTE[art])
	elif art == "seil_liegt" or art.begins_with("mast_liegt_"):
		Freileitung.schaden(b, art)
	elif art.begins_with("leitung_"):
		var mast: String = "mast_" + art.get_slice("_", 1)
		Freileitung.muster(b, mast, SEILPUNKTE[mast])
	elif art in ["sp", "uw", "uw3", "grenz"]:
		Netzbau.station(b, plan, art)
	elif art in ["kirche", "rathaus"] or "haus_" in art:
		Siedlung.baue(b, art, variante)
	elif art in Gewerbe.ARTEN:
		Gewerbe.baue(b, plan, art, variante)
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

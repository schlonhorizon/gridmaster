extends Control
## Zeigt dieselben importierten SVG-Texturen in drei üblichen UI-Größen.

const P := preload("res://modelle/palette.gd")
const STROM := [
	"import", "export", "reserve", "abgeregelt", "stadt", "industrie", "speicher", "notfall",
]
const VORRAT := ["vorrat", "lager_k", "lager_g", "lager_o", "lieferant", "liefervertrag", "tagespreis", "versorgung", "vorrat_knapp", "lieferausfall"]
const BEDIENUNG := STROM + VORRAT + [
	"firma_1", "firma_2", "firma_3", "firma_4",
	"rohstoffe", "auftrag",
	"leitung", "problem", "anfrage", "sturm", "fertig", "geld",
	"bautrupp", "firma", "klemmbrett", "netzplan", "pause", "play",
]
const SPALTEN := 8

var nacht: bool = false
var _bilder: Dictionary[String, Texture2D] = {}


func _ready() -> void:
	size = get_viewport_rect().size
	var auswahl: Array = STROM if "--stromsymbole" in OS.get_cmdline_user_args() else Modelle.ORTE + BEDIENUNG
	for art: String in auswahl:
		var pfad: String = "res://modelle/symbole/%s.svg" % art
		if ResourceLoader.exists(pfad):
			_bilder[art] = load(pfad)


func _draw() -> void:
	var zeilen: int = ceili(float(_bilder.size()) / SPALTEN)
	var skala: float = minf(1, minf(size.x / 1520, size.y / 830))
	var fach := Vector2(182, 151) * skala
	var start: Vector2 = (size - fach * Vector2(SPALTEN, zeilen)) * 0.5
	var grund: Color = P.EISEN if nacht else P.BETON
	var tinte: Color = P.KALK if nacht else P.EISEN
	draw_rect(Rect2(Vector2.ZERO, size), grund)
	var kachel := StyleBoxFlat.new()
	kachel.set_corner_radius_all(roundi(9 * skala))
	kachel.bg_color = P.SCHIEFER if nacht else P.KALK
	var index: int = 0
	for art: String in _bilder:
		var zeile: int = floori(float(index) / SPALTEN)
		var spalten: int = mini(SPALTEN, _bilder.size() - zeile * SPALTEN)
		var spalte: float = index % SPALTEN + (SPALTEN - spalten) * 0.5
		var ecke: Vector2 = (start + Vector2(spalte, zeile) * fach).round()
		draw_style_box(kachel, Rect2(ecke, fach - Vector2.ONE * 10 * skala))
		var mitte: Vector2 = ecke + Vector2(86, 56) * skala
		for i: int in 3:
			var laenge: int = roundi([48, 32, 18][i] * skala)
			var versatz: float = [-49, 8, 51][i]
			var ort: Vector2 = mitte + Vector2.RIGHT * versatz * skala - Vector2.ONE * laenge * 0.5
			draw_texture_rect(_bilder[art], Rect2(ort.round(), Vector2.ONE * laenge), false, tinte)
		draw_string(ThemeDB.fallback_font, ecke + Vector2(0, 115) * skala, art,
				HORIZONTAL_ALIGNMENT_CENTER, 172 * skala, roundi(19 * skala), tinte)
		index += 1

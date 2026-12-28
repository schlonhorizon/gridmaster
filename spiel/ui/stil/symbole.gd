class_name Symbole
extends RefCounted
## Linien-Symbole fuer Menues, Kategorien und Meldungen. Aus Pfaden gemalt, darum in jeder Groesse scharf.

## Kantenlaenge des Zeichenfelds ist 28, wenn nichts anderes dabeisteht.
const PFADE := {
	netzplan = "M5 22 H12 L20 14 V6 M20 14 H24 M5 22 m-2 0 a2 2 0 1 0 4 0 a2 2 0 1 0 -4 0 M20 6 m-2 0 a2 2 0 1 0 4 0 a2 2 0 1 0 -4 0",
	karten = "M4 8 L10 5 L18 8 L24 5 V20 L18 23 L10 20 L4 23 Z M10 5 V20 M18 8 V23",
	entwicklung = "M14 24 V16 M14 16 L6 10 V5 M14 16 L22 10 V5 M14 16 V5",
	leitwarte = "M4 6 H24 V19 H4 Z M10 24 H18 M8 15 L12 11 L15 13 L20 9",
	baustellen = "M7 24 V5 H22 M7 9 L11 5 M18 5 V12 M15 12 H21 V17 H15 Z M4 24 H12",
	menue = "M5 8 H23 M5 14 H23 M5 20 H23",
	leitungen = "M8 25 L14 3 L20 25 M6 9 H22 M8 15 H20",
	umspannwerke = "M5 24 V11 H23 V24 Z M9 11 V5 M14 11 V5 M19 11 V5 M10 17 H18",
	kraftwerke = "M15 3 L7 16 H13 L12 25 L21 11 H15 Z",
	speicher = "M4 9 H22 V20 H4 Z M22 12.5 H25 V16.5 H22 M8 14.5 H12 M10 12.5 V16.5 M15 14.5 H18",
	planen = "M5 23 L6.5 17 L18.5 5 L23 9.5 L11 21.5 Z M15.5 8 L20 12.5 M14 24 H24",
	schaufel = "M18.2 3.6 L24.4 9.8 M21.3 6.7 L12.6 15.4 M8.8 11.6 L16.4 19.2 L14 21.6 Q9.6 25.4 3.6 24.4 Q2.6 18.4 6.4 14 Z",
	hammer = "M4 24 L15 13 M10 7 Q17 2 23 9 L19 13 L22 16 L18 20 L10 12 L13 9 Z",
	haken = "M7 15 L12 20 L21 9",
	geld = "M4 9 a10 4 0 1 0 20 0 a10 4 0 1 0 -20 0 M4 9 V19 a10 4 0 0 0 20 0 V9 M4 14 a10 4 0 0 0 20 0",
	strom = "M15 3 L7 16 H13 L12 25 L21 11 H15 Z",
	bautrupp = "M4 21 H24 M6 21 V17 a8 8 0 0 1 16 0 V21 M12 9.5 V14 M16 9.5 V14",
	mast = "M7 25 L14 4 L21 25 M8 10.5 H20 M10.5 17.5 H17.5",
	umgestuerzt = "M7 23 L14 5 L17.5 12.3 M9.6 15.8 H16.6 M18.4 18.4 L23.6 23.6 M23.6 18.4 L18.4 23.6",
	sturm = "M4 10 H17 Q21.5 10 21.5 6 Q21.5 3 18.5 3 M4 15 H23 M7 20 H17.5 Q21.5 20 21.5 23 Q21.5 25.5 19 25.5",
	wind = "M3 11 H16 Q20 11 20 7.5 Q20 5 17.5 5 M3 16 H22 M6 21 H15 Q18.5 21 18.5 23.5",
	sonne = "M14 9 a5 5 0 1 0 0.01 0 M14 2.5 V5 M14 23 V25.5 M2.5 14 H5 M23 14 H25.5 M6 6 L7.7 7.7 M20.3 20.3 L22 22 M22 6 L20.3 7.7 M7.7 20.3 L6 22",
	wolke = "M8 21 a5 5 0 0 1 0 -10 a6.5 6.5 0 0 1 12.4 1.6 a4.2 4.2 0 0 1 -0.4 8.4 Z",
	regen = "M8 16 a4.5 4.5 0 0 1 0 -9 a6 6 0 0 1 11.4 1.5 a3.8 3.8 0 0 1 -0.4 7.5 Z M9 20 L8 24 M14 20 L13 24 M19 20 L18 24",
	schnee = "M14 4 V24 M5.3 9 L22.7 19 M22.7 9 L5.3 19 M11 5.5 L14 8 L17 5.5 M11 22.5 L14 20 L17 22.5",
	achtung = "M14 4 L25 23 H3 Z M14 11 V16.5 M14 19.8 V20",
	info = "M14 4 a10 10 0 1 0 0.01 0 M14 13 V19 M14 9 V9.2",
	schloss = "M7 13 H21 V24 H7 Z M10 13 V9 a4 4 0 0 1 8 0 V13",
	kreuz = "M8 8 L20 20 M20 8 L8 20",
	zurueck = "M17 6 L9 14 L17 22",
	vor = "M11 6 L19 14 L11 22",
	weiter = "M11 6 L19 14 L11 22",
	hoch = "M6 17 L14 9 L22 17",
	runter = "M6 11 L14 19 L22 11",
	plus = "M14 6 V22 M6 14 H22",
	minus = "M6 14 H22",
	haus = "M4 14 L14 5 L24 14 M7 12 V23 H21 V12 M12 23 V17 H16 V23",
	kunden = "M9 12 a3.6 3.6 0 1 0 0.01 0 M3 23 a6.2 6.2 0 0 1 12 0 M19 9.5 a3 3 0 1 0 0.01 0 M18 16.2 a5.4 5.4 0 0 1 7 5.2",
	tropfen = "M14 4 C18 10 21 13.5 21 17.5 A7 7 0 0 1 7 17.5 C7 13.5 10 10 14 4 Z M11 18 A3.2 3.2 0 0 0 14 21",
	flamme = "M14.5 4 C15.5 9 21.5 11.5 21.5 17.5 A7.5 7.5 0 0 1 6.5 17.5 C6.5 14 9 12.5 9.5 9.5 C11.5 11 12 12.5 12 14 C14 12 15 8.5 14.5 4 Z",
	kohle = "M4 21 L7 13 L13 8 L20 10.5 L24 18 L21 23 H7 Z M7 13 L13 16 L20 10.5 M13 16 L12 23",
	atom = "M14 12.6 A1.4 1.4 0 1 0 14.01 12.6 M14 4 C17 4 18.5 9 18.5 14 C18.5 19 17 24 14 24 C11 24 9.5 19 9.5 14 C9.5 9 11 4 14 4 Z M5.3 9 C6.8 6.4 11.9 7.6 16.2 10.1 C20.6 12.6 24.2 16.4 22.7 19 C21.2 21.6 16.1 20.4 11.8 17.9 C7.4 15.4 3.8 11.6 5.3 9 Z",
	rotor = "M14 12 V25 M10.5 25 H17.5 M14 11 V3 M14 11 L21 15 M14 11 L7 15",
	seewind = "M14 10.5 V20 M14 9.5 V2.5 M14 9.5 L20.5 13 M14 9.5 L7.5 13 M3.5 22.5 C6 20 8 20 10.5 22.5 C13 25 15 25 17.5 22.5 C20 20 22 20 24.5 22.5",
	blatt = "M6 22 C4 12 10 5 23 5 C23 17 17 23 8 20.5 M5 25 C8 18 12 14 17 11",
	schild = "M14 4 L23 7 V14 C23 19 19 22.5 14 24.5 C9 22.5 5 19 5 14 V7 Z M10 14 L13 17 L18.5 11",
	werk = "M4 23.5 V12.5 L10.5 16.5 V12.5 L17 16.5 V4.5 H22 L24 23.5 Z M9 20 H10.5 M14.5 20 H16",
	bank = "M4 11 L14 5 L24 11 Z M7 11 V20 M12 11 V20 M16 11 V20 M21 11 V20 M4 23.5 H24",
	kurve = "M4 5 V23 H24 M7 18 L12 12 L16 15 L23 7",
	uebersicht = "M4 5 H12 V13 H4 Z M16 5 H24 V10 H16 Z M16 14 H24 V23 H16 Z M4 17 H12 V23 H4 Z",
	stecker = "M10 4 V9 M18 4 V9 M7 9 H21 V13 a7 7 0 0 1 -14 0 Z M14 20 V25",
	feld = "M9 5 H19 L25 14 L19 23 H9 L3 14 Z M14 10 V18 M10 14 H18",
	flagge = "M7 25 V4 H21 L17.5 9 L21 14 H7",
	brief = "M4 7 H24 V21 H4 Z M4 8 L14 15.5 L24 8",
	werkzeug = "M5 23 L14 14 M12 7 a6 6 0 0 1 8.5 -1.5 L17 9 L19 11 L22.6 7.6 a6 6 0 0 1 -8.4 7.2",
	uhr = "M14 4 a10 10 0 1 0 0.01 0 M14 8.5 V14 L18 16.5",
	abriss = "M6 8 H22 M10 8 V5 H18 V8 M8 8 L9.5 24 H18.5 L20 8 M12 12 V20 M16 12 V20",
	ausbau = "M5 23 H23 M8 23 V15 H13 M13 23 V9 H20 V23 M16.5 6 V2 M14.5 4 L16.5 2 L18.5 4",
	auge = "M3 14 Q14 3 25 14 Q14 25 3 14 Z M14 11 a3 3 0 1 0 0.01 0",
	kamera = "M4 9 H9 L11 6 H17 L19 9 H24 V22 H4 Z M14 11.5 a4 4 0 1 0 0.01 0",
	zeitung = "M5 5 H20 V23 H7 a2 2 0 0 1 -2 -2 Z M20 10 H24 V21 a2 2 0 0 1 -4 0 M8.5 9 H16.5 M8.5 13 H16.5 M8.5 17 H13",
	waerme = "M8 21 C4.5 16.5 11.5 13 8 7 M14 21 C10.5 16.5 17.5 13 14 7 M20 21 C16.5 16.5 23.5 13 20 7 M5 25 H23",
	schiff = "M4 16 H24 L21 22 H7 Z M9 16 V10 H16 V16 M12 10 V5 H15 M3 25 Q7 23 10 25 T17 25 T24 25",
	hacke = "M6 23 L19 10 M22 23 L9 10 M15.5 6.5 L22.5 13.5 M5.5 13.5 L12.5 6.5",
	lore = "M3.5 12 H24.5 L21 20 H7 Z M7 12 L9.5 7.5 L13 9 L16 5 L20 8 L21 12 M10 23 m-2 0 a2 2 0 1 0 4 0 a2 2 0 1 0 -4 0 M18 23 m-2 0 a2 2 0 1 0 4 0 a2 2 0 1 0 -4 0",
	fass = "M7 6 a7 2.6 0 1 0 14 0 a7 2.6 0 1 0 -14 0 M7 6 V22 a7 2.6 0 0 0 14 0 V6 M7 14 a7 2.6 0 0 0 14 0",
	stern = "M14 4 L17 11 L24.5 11.6 L18.8 16.5 L20.6 24 L14 19.9 L7.4 24 L9.2 16.5 L3.5 11.6 L11 11 Z",
	speichern = "M5 5 H19 L23 9 V23 H5 Z M9 5 V11 H17 V5 M9 23 V16 H19 V23",
	import = "M13 4 H23.5 V24.5 H13 M3 14 H17 M11 8 L17 14 L11 20",
	export = "M13 4 H23.5 V24.5 H13 M17.5 14 H3 M9 8 L3 14 L9 20",
	zuwenig = "M14 4.5 V16.5 M14 22.4 V22.6",
	notfall = "M3.5 23.3 H24.5 V19.8 H3.5 Z M6.4 19.8 L7.6 11.7 a6.4 6.4 0 0 1 12.8 0 L21.6 19.8 M14 10 V15 M2.3 6.4 L4.7 8.8 M25.7 6.4 L23.3 8.8 M14 1.8 V3",
	tuer = "M7 24 V4 H19 V24 M4 24 H24 M15.5 14 V14.6",
}
## Gefuellte Zeichen der Zeitsteuerung, Feld 22 x 16
const TEMPO := [
	"M5 1 H9 V15 H5 Z M13 1 H17 V15 H13 Z",
	"M6 1 L17 8 L6 15 Z",
	"M2 1 L11 8 L2 15 Z M11 1 L20 8 L11 15 Z",
	"M0 2 L7 8 L0 14 Z M7 2 L14 8 L7 14 Z M14 2 L21 8 L14 14 Z",
]

static var _da: Dictionary = {}


## Weisses Bild in genau so vielen Bildpunkten. Farbe kommt beim Zeichnen dazu.
static func textur(name: String, punkte: int, strich: float = Werte.SYMBOL_STRICH) -> Texture2D:
	var k := "%s|%d|%.2f" % [name, punkte, strich]
	if not _da.has(k):
		if not PFADE.has(name):
			push_warning("Symbol fehlt: " + name)
		_da[k] = _male("<svg xmlns='http://www.w3.org/2000/svg' width='28' height='28' viewBox='0 0 28 28'><path d='%s' fill='none' stroke='#fff' stroke-width='%.2f' stroke-linecap='round' stroke-linejoin='round'/></svg>" % [PFADE.get(name, "M4 4 H24 V24 H4 Z"), strich], punkte / 28.0)
	return _da[k]


static func tempo(i: int, breit: int) -> Texture2D:
	var k := "tempo%d|%d" % [i, breit]
	if not _da.has(k):
		_da[k] = _male("<svg xmlns='http://www.w3.org/2000/svg' width='22' height='16' viewBox='0 0 22 16'><path d='%s' fill='#fff'/></svg>" % TEMPO[i], breit / 22.0)
	return _da[k]


static func _male(svg: String, faktor: float) -> Texture2D:
	var b := Image.new()
	b.load_svg_from_string(svg, maxf(0.1, faktor))
	return ImageTexture.create_from_image(b)


## Zeichnet das Symbol um einen Mittelpunkt, auf ganze Bildpunkte gesetzt.
static func zeichne(auf: CanvasItem, name: String, mitte: Vector2, groesse: float, farbe: Color, strich: float = Werte.SYMBOL_STRICH) -> void:
	var f := Stil.faktor(auf)
	var n := maxi(4, roundi(groesse * f))
	auf.draw_texture_rect(textur(name, n, strich), Rect2(((mitte - Vector2.ONE * groesse * 0.5) * f).round() / f, Vector2.ONE * n / f), false, farbe)

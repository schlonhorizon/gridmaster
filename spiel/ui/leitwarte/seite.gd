class_name Seite
extends VBoxContainer
## Grundlage fuer jede Seite der Leitwarte. Ueberall gleich: oben Titel und die Antwort in einem Satz,
## links das Ganze, rechts das Gewaehlte. Keine Kaesten, nur Abstand und Linien.

const RECHTS := 560.0

var bed: Bedienung
var lw: Leitwarte
## Bleibt ueber einen Neubau erhalten: Sortierung, Rollstand, Auswahl
var merk: Dictionary = {}
## Wahr, wenn die Seite gerade aufgeschlagen wurde. Dann duerfen Bilder sich aufbauen.
var frisch := true


func _init() -> void:
	add_theme_constant_override("separation", 14)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func baue() -> void:
	pass


func kopf(titel: String, satz: String = "", ton: Color = Color.TRANSPARENT) -> HBoxContainer:
	var h := Stil.reihe(18)
	h.custom_minimum_size.y = 34
	h.add_child(Stil.text(titel, "Zahl"))
	if satz:
		var l := Stil.text(satz, "Leise", ton)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(l)
	h.add_child(Stil.luft())
	add_child(h)
	return h


## Zwei Spalten, links breit, rechts fest. Gibt beide zurueck.
func spalten(rechts: float = RECHTS) -> Array[VBoxContainer]:
	var h := Stil.reihe(40)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(h)
	var a := Stil.stapel(10)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(a)
	var l := VSeparator.new()
	l.add_theme_stylebox_override("separator", Stil.senkrecht())
	l.add_theme_constant_override("separation", 1)
	h.add_child(l)
	var b := Stil.stapel(10)
	b.custom_minimum_size.x = rechts
	h.add_child(b)
	return [a, b]


## Gibt es getrennte Stromnetze mit Kunden, laesst sich oben eines waehlen. Sonst steht hier nichts.
## Gibt die Nummer des Netzes zurueck, -1 fuer alle zusammen.
func netzwahl(in_: Control) -> int:
	var n: Array = Spiel.strom.netze.filter(func(x: Dictionary) -> bool: return int(x.kunden) > 0)
	if n.size() < 2:
		lw.netz = -1
		return -1
	if not n.any(func(x: Dictionary) -> bool: return int(x.id) == lw.netz):
		lw.netz = -1
	var w := Wahlschiene.neu([[Texte.t("lw.alle_netze"), "", true]] + n.slice(0, 4).map(func(x: Dictionary) -> Array: return [Texte.t("lw.netz_name", [_groesster(x.orte)]), "", true]), func(i: int) -> void:
		lw.netz = -1 if i == 0 else int(n[i - 1].id)
		lw.zeige_ruhig(), false)
	for i in mini(4, n.size()):
		if int(n[i].id) == lw.netz:
			w.wahl = i + 1
	w._wo = w.wahl
	in_.add_child(w)
	return lw.netz


## Name des groessten Kunden, danach heisst das Netz.
static func _groesster(orte: Array) -> String:
	var best := ""
	var hoch := -1.0
	for id: String in orte:
		var w := Spiel.ort(id)
		var mw := float(w.get("mw", 0.0)) if Spiel.art(w).t == "c" and w.get("on", 0) else 0.0
		if mw > hoch:
			hoch = mw
			best = w.n
	return best


func block(in_: Control, titel: String, dazu: String = "") -> HBoxContainer:
	var h := Stil.reihe(12)
	h.custom_minimum_size.y = 30
	h.add_child(Stil.text(titel, "Fett"))
	if dazu:
		h.add_child(Stil.text(dazu, "Leise"))
	h.add_child(Stil.luft())
	in_.add_child(h)
	return h


## Gruppierung und Suche ueber einer Tabelle. Baut die Tabelle gleich mit.
func liste(in_: Control, gruppen: Array, spalten_: Array, zeilen: Array, nach: int) -> void:
	var h := Stil.reihe(12)
	var l := Stil.text(Texte.t("lw.gruppiert"), "Leise")
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	var w := Wahlschiene.neu(gruppen.map(func(g: String) -> Array: return [Texte.t("lw.nach_" + g), "", true]), func(i: int) -> void:
		merk.gruppe = gruppen[i]
		merk.rolle = 0
		lw.zeige_ruhig(), false)
	w.wahl = maxi(0, gruppen.find(merk.get("gruppe", gruppen[0])))
	w._wo = w.wahl
	h.add_child(w)
	h.add_child(Stil.luft())
	var t := Tabelle.neu(spalten_, zeilen, nach, merk)
	var s := LineEdit.new()
	s.placeholder_text = Texte.t("lw.suchen")
	s.text = merk.get("such", "")
	s.custom_minimum_size.x = 260
	s.clear_button_enabled = true
	s.text_changed.connect(t.suche)
	h.add_child(s)
	in_.add_child(h)
	in_.add_child(t)
	if merk.get("sucht", false):
		s.grab_focus()
		s.caret_column = s.text.length()


func graph(in_: Control, reihen: Array, hoch: float = 0.0) -> Graph:
	var g := Graph.neu(maxf(hoch, 120.0))
	if hoch <= 0.0:
		g.size_flags_vertical = Control.SIZE_EXPAND_FILL
	g.reihen = reihen
	if not frisch:
		g.ruhig()
	in_.add_child(g)
	return g


## Statt eines leeren Bildes ein Satz
func leer(in_: Control, schluessel: String) -> void:
	in_.add_child(Stil.text(Texte.t(schluessel), "Leise"))
	in_.add_child(Stil.luft())


func zeile(in_: Control, schluessel: String, wert: Variant, ton: Color = Werte.TEXT, tipp: Variant = "") -> void:
	in_.add_child(Zeile.neu(Texte.t(schluessel), wert, ton, tipp))


func knopf(in_: Control, t: String, grund: String, tat: Callable, haupt: bool = false) -> Button:
	var b := Stil.knopf(t, tat, "KnopfHaupt" if haupt else "")
	b.disabled = not grund.is_empty()
	if grund:
		Tipp.an(b, Texte.grund(grund))
	in_.add_child(b)
	return b


## Kopf des Gewaehlten rechts: Bild, Name, Zeile darunter, Monatsergebnis.
func steckbrief(in_: Control, name_: String, unter: String, rechts: String = "", ton: Color = Werte.TEXT, bild: Texture2D = null, symbol: String = "") -> void:
	var h := Stil.reihe(16)
	h.custom_minimum_size.y = 64
	if bild:
		var b := TextureRect.new()
		b.texture = bild
		b.custom_minimum_size = Vector2(86, 64)
		b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		b.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		h.add_child(b)
	elif symbol:
		h.add_child(Symbolbild.neu(symbol, 38))
	var v := Stil.stapel(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(Stil.text(name_, "Zahl"))
	v.add_child(Stil.text(unter, "Leise"))
	h.add_child(v)
	if rechts:
		var r := Stil.stapel(0)
		r.alignment = BoxContainer.ALIGNMENT_CENTER
		var z := Stil.text(rechts, "Zahl", ton)
		z.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		r.add_child(z)
		var i := Stil.text(Texte.t("lw.im_monat"), "Klein")
		i.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		r.add_child(i)
		h.add_child(r)
	in_.add_child(h)


func tageskurve(in_: Control, werte: Array, ton: Color, hoch: float = 190.0) -> Graph:
	var g := graph(in_, [{name = "", werte = werte, ton = ton, art = "flaeche"}], hoch)
	g.legende = false
	stunden(g)
	g.marke = clampf(Spiel.zeit - 0.5, 0.0, 23.0)
	return g


static func stunden(g: Graph) -> void:
	g.x_text = func(i: int) -> String: return Texte.t("ort.uhr", [i]) if i % 6 == 0 else ""
	g.x_lang = func(i: int) -> String: return Texte.t("ort.uhr", [i])
	g.y_text = func(v: float) -> String: return Texte.mw_rund(v)


static func summe(a: Array) -> float:
	var s := 0.0
	for v: float in a:
		s += v
	return s


static func geldton(v: float) -> Color:
	return Werte.GUT if v >= 0.0 else Werte.ROT

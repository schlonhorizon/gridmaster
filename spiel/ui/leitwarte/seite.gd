class_name Seite
extends VBoxContainer
## Grundlage fuer jede Seite der Leitwarte. Ueberall gleich: oben Titel und die Antwort in einem Satz,
## links das Ganze, rechts das Gewaehlte. Keine Kaesten, nur Abstand und Linien.

const RECHTS := 560.0
## Ab so vielen Orten sind die Gruppen anfangs zu.
const VIELE := 18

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
	## Mehr als zwei Teilnetze passen nicht nebeneinander, dann als Liste zum Aufklappen.
	if n.size() > 2:
		var q := OptionButton.new()
		q.focus_mode = Control.FOCUS_NONE
		q.add_item(Texte.t("lw.alle_netze"))
		for i in n.size():
			q.add_item(Texte.t("lw.netz_name", [_groesster(n[i].orte)]))
			if int(n[i].id) == lw.netz:
				q.select(i + 1)
		q.item_selected.connect(func(i: int) -> void:
			lw.netz = -1 if i == 0 else int(n[i - 1].id)
			lw.zeige_ruhig())
		in_.add_child(q)
		return lw.netz
	var w := Wahlschiene.neu([[Texte.t("lw.alle_netze"), "", true]] + n.map(func(x: Dictionary) -> Array: return [Texte.t("lw.netz_name", [_groesster(x.orte)]), "", true]), func(i: int) -> void:
		lw.netz = -1 if i == 0 else int(n[i - 1].id)
		lw.zeige_ruhig(), false)
	for i in n.size():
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


## Umschalter fuer die Einteilung einer Liste. Das Erste gilt, solange nichts gewaehlt ist.
func einteilung(in_: Control, arten: Array) -> void:
	var l := Stil.text(Texte.t("lw.gruppiert"), "Leise")
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	in_.add_child(l)
	var w := Wahlschiene.neu(arten.map(func(g: String) -> Array: return [Texte.t("lw.nach_" + g), "", true]), func(i: int) -> void:
		merk.gruppe = arten[i]
		merk.rolle = 0
		lw.zeige_ruhig(), false)
	w.wahl = maxi(0, arten.find(merk.get("gruppe", arten[0])))
	w._wo = w.wahl
	in_.add_child(w)


## Zwischenzeile einer Gruppe mit ihren Summen unter den Spalten. Eigene Gruppen lassen sich hier aendern.
func gruppenkopf(g: Dictionary, dazu: String, summe: Array, zu: bool) -> Dictionary:
	var k := {kopf = g.name, gruppe = g.k, dazu = dazu, summe = summe, zu = zu, ids = g.orte.map(func(w: Dictionary) -> String: return w.id)}
	if g.eigen and not bed.sammelt.an:
		k.stift = bed.sammelt.beginne.bind(g.k)
	return k


## Gruppierung und Suche ueber einer Tabelle. Baut die Tabelle gleich mit.
## Zeilen mit ort lassen sich fuer eine eigene Gruppe ankreuzen.
func liste(in_: Control, arten: Array, spalten_: Array, zeilen: Array, nach: int) -> void:
	var h := Stil.reihe(12)
	einteilung(h, arten)
	h.add_child(Stil.luft())
	var waehlbar := zeilen.any(func(z: Dictionary) -> bool: return z.has("ort"))
	var g := bed.sammelt
	if waehlbar and not g.an:
		h.add_child(Stil.knopf(Texte.t("gruppen.neu"), g.beginne))
	var t := Tabelle.neu(spalten_, ankreuzbar(zeilen, g.orte, g.schalte, g.schalte_alle) if g.an else zeilen, nach, merk)
	var s := LineEdit.new()
	s.name = "Suche"
	s.placeholder_text = Texte.t("lw.suchen")
	s.text = merk.get("such", "")
	s.custom_minimum_size.x = 200
	s.clear_button_enabled = true
	s.text_changed.connect(t.suche)
	h.add_child(s)
	in_.add_child(h)
	in_.add_child(t)
	if waehlbar and g.an:
		_gruppenzeile(in_)


## Dieselben Zeilen mit Haken davor
static func ankreuzbar(zeilen: Array, gewaehlt: Array, eins: Callable, alle: Callable) -> Array:
	return zeilen.map(func(z: Dictionary) -> Dictionary:
		var n := z.duplicate()
		if z.has("ort"):
			n.haken = 1 if z.ort in gewaehlt else 0
			n.hell = false
			n.tat = eins.bind(z.ort)
		elif z.has("ids"):
			var da := (z.ids as Array).filter(func(x: String) -> bool: return x in gewaehlt).size()
			n.haken = 0 if da == 0 else 1 if da == z.ids.size() else 2
			n.haken_tat = alle.bind(z.ids)
		return n)


## Unter der Liste: Name der Gruppe und speichern
func _gruppenzeile(in_: Control) -> void:
	var g := bed.sammelt
	in_.add_child(Stil.strich())
	var h := Stil.reihe(10)
	var n := LineEdit.new()
	n.name = "Gruppenname"
	n.placeholder_text = Texte.t("gruppen.name")
	n.text = g.name
	n.max_length = 24
	n.custom_minimum_size.x = 220
	n.text_changed.connect(func(t: String) -> void: g.name = t)
	n.text_submitted.connect(func(_t: String) -> void: speichere_gruppe())
	h.add_child(n)
	var z := Stil.text(Texte.t("gruppen.orte_1" if g.orte.size() == 1 else "gruppen.orte_n", [g.orte.size()]), "Leise")
	z.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(z)
	h.add_child(Stil.luft())
	h.add_child(Stil.knopf(Texte.t("gruppen.karte"), func() -> void: lw.leiste.oeffne("")))
	if g.id:
		h.add_child(Stil.knopf(Texte.t("gruppen.loeschen"), g.loesche))
	h.add_child(Stil.knopf(Texte.t("gruppen.abbrechen"), g.brich_ab))
	var f := Stil.knopf(Texte.t("gruppen.speichern"), speichere_gruppe, "KnopfHaupt")
	f.disabled = g.orte.is_empty()
	h.add_child(f)
	in_.add_child(h)


func speichere_gruppe() -> void:
	if not bed.sammelt.orte.is_empty():
		merk.gruppe = "eigen"
		bed.sammelt.fertig()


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


## Zeile fuer grosse Betriebe, die gegen einen kleineren Preis vom Netz duerfen. Fuer alle anderen steht hier nichts.
func abschaltvertrag(in_: Control, w: Dictionary) -> void:
	var an: bool = w.get("abschaltbar", 0)
	if not an and not Spiel.kann_abschaltvertrag(w):
		return
	in_.add_child(Schaltzeile.neu(Texte.t("vorsorge.abschalt"), Texte.t("vorsorge.genutzt", [int(w.get("abschalt_jahr", 0)), RegelnNotfall.ABSCHALT_FREI_JAHR]) if an else "", Texte.t("vorsorge.abschalt_text", [roundi(RegelnNotfall.ABSCHALT_RABATT * 100.0)]), Werte.LEISE, an, func() -> void: Spiel.abschaltvertrag(w.id, not an)))


static func summe(a: Array) -> float:
	var s := 0.0
	for v: float in a:
		s += v
	return s


static func geldton(v: float) -> Color:
	return Werte.GUT if v >= 0.0 else Werte.ROT

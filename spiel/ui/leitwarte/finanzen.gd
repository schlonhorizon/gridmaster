class_name SeiteFinanzen
extends Seite
## Oben die Bewertung, darunter alle Angebote nebeneinander, unten laufende Kredite mit Restlaufzeit.

const SYMBOL := {bank = "bank", projekt = "werk", anleihe = "brief", foerderung = "wind"}


func baue() -> void:
	var s := Spiel.s
	var o := kopf(Texte.t("lw.finanzen"))
	var schuld: float = RegelnFinanz.restschuld(s)
	if schuld > 0.5:
		o.add_child(Stil.text(Texte.t("lw.schulden", [Texte.geld(schuld), Texte.geld(_raten())]), "Leise"))
	if Spiel.r2():
		_note(self)
	add_child(Stil.strich())
	block(self, Texte.t("lw.aufnehmen"))
	var arten: Array = Spiel.R.finanzierungsarten().filter(func(a: Dictionary) -> bool: return Spiel.r2() or a.id == "bank")
	var zins := 1.0
	for a: Dictionary in arten:
		var x := _angebot(a.id, _ziel(a.id))
		if x.has("zins") and _frei(a.id):
			zins = minf(zins, x.zins)
	var h := Stil.reihe(24)
	add_child(h)
	for i in arten.size():
		if i > 0:
			var l := VSeparator.new()
			l.add_theme_stylebox_override("separator", Stil.senkrecht())
			l.add_theme_constant_override("separation", 1)
			h.add_child(l)
		var v := Stil.stapel(6)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.custom_minimum_size.x = 240
		h.add_child(v)
		_spalte(v, arten[i], zins)
	_laufend(self)


## Gibt es das Angebot ueberhaupt, unabhaengig vom Geld gerade?
func _frei(id: String) -> bool:
	return not _angebot(id, _ziel(id)).is_empty() and not _grund(id, _ziel(id)).get_slice("|", 0) in ["grund.braucht_faehigkeit", "grund.anleihe_zu_klein", "grund.bonitaet_zu_schlecht", "grund.kredit_limit"]


func _raten() -> float:
	var r := 0.0
	for x: Dictionary in Spiel.s.loans:
		r += float(RegelnFinanz.monatsrate_details(x).gesamt)
	return r


func _zins(o: Dictionary) -> String:
	return Texte.t("brett.prozent", [Texte.zahl(float(o.zins) * 100.0)]) if o.has("zins") else "–"


func _angebot(art: String, ziel: String) -> Dictionary:
	if Spiel.r2():
		return Spiel.R.kredit_angebot(Spiel.s, art, ziel)
	var c: float = RegelnBauen.kreditsumme(Spiel.s)
	return {art = "bank", betrag = c, rate = c / 20.0, laufzeit = 24}


func _grund(art: String, ziel: String) -> String:
	return Spiel.R.darf_kredit(Spiel.s, art, ziel)


## Kraftwerke, die fuer diese Art haften koennen
func _ziele(art: String) -> Array:
	var l: Array = []
	if art in ["projekt", "foerderung"]:
		for id: String in Spiel.s.sites:
			if Spiel.meins(Spiel.ort(id)) and not _grund(art, id).get_slice("|", 0) in ["grund.kein_kredit_ziel", "grund.nur_erneuerbar", "grund.bereits_verpfaendet", "grund.ziel_fehlt"] and Spiel.art(Spiel.ort(id)).t == "g":
				l.append(id)
		l.sort_custom(func(a: String, b: String) -> bool: return Spiel.kosten(Spiel.ort(a).k) > Spiel.kosten(Spiel.ort(b).k))
	return l


func _ziel(art: String) -> String:
	var l := _ziele(art)
	var z: String = merk.get("ziel_" + art, "")
	return z if z in l else l[0] if not l.is_empty() else ""


# ---------- Bonitaet ----------
func _note(v: VBoxContainer) -> void:
	var b: Dictionary = Spiel.R.bonitaet(Spiel.s)
	block(v, Texte.t("lw.vertrauen"), Texte.t("lw.note_" + str(b.note)))
	var n := Notenleiste.new()
	n.note = b.note
	v.add_child(n)


## Fuenf Stufen, die eigene ist hell und gross.
class Notenleiste:
	extends Control
	var note := "B"

	func _init() -> void:
		custom_minimum_size.y = 52
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var b := (size.x - 16.0) / 5.0
		for i in 5:
			var n: String = "EDCBA"[i]
			var an := n == note
			var r := Rect2(i * (b + 4.0), 8, b, 36)
			draw_style_box(Stil.flaeche(Werte.STROM if an else Werte.INNEN, Werte.RUND_KNOPF), r)
			Stil.schreibe(self, n, r.get_center() + Vector2(0, 6), Werte.GROSS if an else Werte.NORMAL, Werte.FETT, Werte.AUF_STROM if an else Color(Werte.LEISE, 0.7), 0.5)


# ---------- Laufende Kredite ----------
func _laufend(v: VBoxContainer) -> void:
	v.add_child(Stil.strich())
	var l: Array = Spiel.s.loans
	block(v, Texte.t("lw.laufend"))
	if l.is_empty():
		v.add_child(Stil.text(Texte.t("lw.keine_kredite"), "Leise"))
		v.add_child(Stil.luft())
		return
	var lang := 12
	for x: Dictionary in l:
		lang = maxi(lang, int(x.n))
	v.add_child(Laufkopf.new())
	var r := ScrollContainer.new()
	r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(r)
	var reihen := Stil.stapel(2)
	reihen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(reihen)
	for i in l.size():
		var x: Dictionary = l[i]
		var k := Laufzeile.new()
		k.name_ = Texte.t("kredit." + str(x.get("art", "bank")))
		k.ziel = str(Spiel.ort(x.ziel).get("n", "")) if x.get("ziel", "") else ""
		k.symbol = SYMBOL[str(x.get("art", "bank"))]
		k.rest = Texte.geld(float(x.get("rest", float(x.c) * float(x.n))))
		k.rate = Texte.geld(float(x.c))
		k.n = int(x.n)
		k.lang = lang
		reihen.add_child(k)
		if Spiel.r2():
			var g: String = Spiel.R.darf_sondertilgung(Spiel.s, i)
			var b := knopf(k, Texte.t("lw.abloesen"), g, func() -> void: Spiel.tilge(i))
			b.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE)
			b.grow_horizontal = Control.GROW_DIRECTION_BEGIN


## Spalten der laufenden Kredite: Name, Restschuld, Rate, Restlaufzeit
const SPALTEN: Array[float] = [470.0, 610.0, 660.0]


class Laufkopf:
	extends Control

	func _init() -> void:
		custom_minimum_size.y = 22
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		Stil.schreibe(self, Texte.t("lw.restschuld"), Vector2(SPALTEN[0], 15), Werte.KLEIN, Werte.MITTEL, Werte.LEISE, 1.0)
		Stil.schreibe(self, Texte.t("lw.rate"), Vector2(SPALTEN[1], 15), Werte.KLEIN, Werte.MITTEL, Werte.LEISE, 1.0)
		Stil.schreibe(self, Texte.t("lw.restlaufzeit"), Vector2(SPALTEN[2], 15), Werte.KLEIN, Werte.MITTEL, Werte.LEISE)


class Laufzeile:
	extends Control
	var name_ := ""
	var ziel := ""
	var symbol := ""
	var rest := ""
	var rate := ""
	var n := 0
	var lang := 12

	func _init() -> void:
		custom_minimum_size.y = 46
		size_flags_horizontal = Control.SIZE_EXPAND_FILL

	func _draw() -> void:
		var y := size.y * 0.5 + 6.0
		Symbole.zeichne(self, symbol, Vector2(16, y - 6.0), 24, Werte.TEXT)
		var x := 44.0 + Stil.schreibe(self, name_, Vector2(44, y), Werte.NORMAL, Werte.FETT)
		Stil.schreibe(self, Stil.kuerze(ziel, SPALTEN[0] - 130.0 - x, Werte.NORMAL), Vector2(x + 12.0, y), Werte.NORMAL, Werte.MITTEL, Werte.LEISE)
		Stil.schreibe(self, rest, Vector2(SPALTEN[0], y), Werte.NORMAL, Werte.FETT, Werte.TEXT, 1.0)
		Stil.schreibe(self, rate, Vector2(SPALTEN[1], y), Werte.NORMAL, Werte.MITTEL, Werte.TEXT, 1.0)
		var bis := int(Spiel.s.m) + n
		@warning_ignore("integer_division")
		var t := Texte.t("lw.rest_bis", [Texte.monate(n), Texte.monat(bis), bis / 12 + 1])
		var platz := size.x - SPALTEN[2] - 130.0 - Stil.schrift().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.NORMAL).x - 14.0
		var b := maxf(6.0, platz * n / lang)
		draw_style_box(Stil.flaeche(Werte.LEISE, 3.0), Rect2(SPALTEN[2], y - 12.0, b, 12))
		Stil.schreibe(self, t, Vector2(SPALTEN[2] + b + 12.0, y), Werte.NORMAL, Werte.MITTEL, Werte.LEISE)


# ---------- Angebote ----------
## Ein Angebot als Spalte. Alle haben dieselben Zeilen an derselben Stelle, so lassen sie sich vergleichen.
func _spalte(v: VBoxContainer, a: Dictionary, zins: float) -> void:
	var art: String = a.id
	var ziel := _ziel(art)
	var o := _angebot(art, ziel)
	var frei := _frei(art)
	var g := _grund(art, ziel)
	var h := Stil.reihe(10)
	h.custom_minimum_size.y = 34
	h.add_child(Symbolbild.neu(SYMBOL[art], 26))
	h.add_child(Stil.text(Texte.t("kredit." + art), "Zahl"))
	v.add_child(h)
	Tipp.an(h, Texte.t("kredit.%s.d" % art))
	var ton := Werte.TEXT if frei else Color(Werte.LEISE, 0.6)
	zeile(v, "lw.betrag", Texte.geld(o.betrag) if not o.is_empty() else "–", ton)
	zeile(v, "lw.geschenkt", Texte.geld(o.zuschuss) if float(o.get("zuschuss", 0.0)) > 0.0 else "–", Werte.GUT if frei and float(o.get("zuschuss", 0.0)) > 0.0 else ton)
	zeile(v, "lw.zins", _zins(o), Werte.GUT if frei and is_equal_approx(float(o.get("zins", 1.0)), zins) else ton)
	zeile(v, "lw.laufzeit", Texte.monate(int(a.laufzeit)), ton)
	zeile(v, "lw.rate", Texte.geld(o.rate) if not o.is_empty() else "–", ton)
	var ende: bool = o.get("endfaellig", false)
	zeile(v, "lw.am_ende", Texte.geld(o.rest) if ende else "–", ton)
	zeile(v, "lw.zurueck", Texte.geld(float(o.rate) * float(o.laufzeit) + (float(o.rest) if ende else 0.0)) if not o.is_empty() else "–", ton)
	var wahl := Stil.reihe(8)
	wahl.custom_minimum_size.y = 38
	v.add_child(wahl)
	if art in ["projekt", "foerderung"]:
		var ziele := _ziele(art)
		var l := Stil.text(Texte.t("lw.haftet"), "Leise")
		wahl.add_child(l)
		if ziele.is_empty():
			wahl.add_child(Stil.luft())
			wahl.add_child(Stil.text(Texte.t("lw.kein_ziel"), "Leise"))
		else:
			var q := OptionButton.new()
			q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			q.clip_text = true
			q.focus_mode = Control.FOCUS_NONE
			for id: String in ziele:
				q.add_item(Spiel.ort(id).n)
			q.selected = ziele.find(ziel)
			q.item_selected.connect(func(i: int) -> void:
				merk["ziel_" + art] = ziele[i]
				lw.zeige_ruhig())
			wahl.add_child(q)
	knopf(v, Texte.t("lw.nehmen"), g, func() -> void:
		if Spiel.r2():
			Spiel.nimm_kredit(art, ziel)
		else:
			Spiel.kredit(), g.is_empty())
	var w := Stil.text(_warum(g) if g and not (g.begins_with("grund.ziel_fehlt") or g.begins_with("grund.kein_kredit_ziel")) else "", "Klein", Werte.WARN, 240.0)
	w.custom_minimum_size.y = 40
	v.add_child(w)


static func _warum(g: String) -> String:
	if g.begins_with("grund.braucht_faehigkeit|"):
		return Texte.t("lw.erst_lernen", [Texte.t("koennen." + g.get_slice("|", 1))])
	return Texte.grund(g)

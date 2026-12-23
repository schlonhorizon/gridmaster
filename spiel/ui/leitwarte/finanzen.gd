class_name SeiteFinanzen
extends Seite
## Kredite: links die Moeglichkeiten und was laeuft, rechts das gewaehlte Angebot mit allen Zahlen.

const SYMBOL := {bank = "bank", projekt = "werk", anleihe = "brief", foerderung = "wind"}


func baue() -> void:
	var s := Spiel.s
	var schuld: float = RegelnFinanz.restschuld(s)
	kopf(Texte.t("lw.finanzen"), Texte.t("lw.schulden", [Texte.geld(schuld), Texte.geld(_raten())]) if schuld > 0.5 else Texte.t("lw.schuldenfrei"))
	var arten: Array = Spiel.R.finanzierungsarten().filter(func(a: Dictionary) -> bool: return Spiel.r2() or a.id == "bank")
	if not merk.has("wahl"):
		merk.wahl = "bank"
	var sp := spalten()
	if Spiel.r2():
		_note(sp[0])
		sp[0].add_child(Stil.strich())
	block(sp[0], Texte.t("lw.aufnehmen"))
	var z: Array = []
	for a: Dictionary in arten:
		var id: String = a.id
		var o := _angebot(id, _ziel(id))
		var g := _grund(id, _ziel(id))
		var zu := g.get_slice("|", 0) in ["grund.braucht_faehigkeit", "grund.anleihe_zu_klein", "grund.bonitaet_zu_schlecht", "grund.kredit_limit"] or o.is_empty()
		var ton := Color(Werte.TEXT, 0.55) if zu else Werte.TEXT
		z.append({zellen = [{symbol = SYMBOL[id], text = Texte.t("kredit." + id), ton = ton, ton_text = ton},
			[Texte.geld(o.betrag), ton] if not o.is_empty() else ["–", ton], [_zins(o), ton], [Texte.monate(int(a.laufzeit)), ton], [Texte.geld(o.rate), ton] if not o.is_empty() else ["–", ton]],
			hell = merk.wahl == id, tat = func() -> void:
				merk.wahl = id
				lw.zeige_ruhig()})
	var t := Tabelle.neu([["", 2.4], [Texte.t("lw.betrag"), 1.4, true], [Texte.t("lw.zins"), 1.0, true], [Texte.t("lw.laufzeit"), 1.3, true], [Texte.t("lw.rate"), 1.4, true]], z)
	t.size_flags_vertical = Control.SIZE_FILL
	t.custom_minimum_size.y = Tabelle.KOPF + Tabelle.HOCH * z.size() + 2.0
	sp[0].add_child(t)
	_laufend(sp[0])
	_wahl(sp[1], merk.wahl)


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
		return
	var r := ScrollContainer.new()
	r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(r)
	var liste := Stil.stapel(4)
	liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(liste)
	for i in l.size():
		var x: Dictionary = l[i]
		var k := Laufzeile.new()
		var rest := float(x.get("rest", float(x.c) * float(x.n)))
		k.name_ = Texte.t("kredit." + str(x.get("art", "bank")))
		if x.get("ziel", ""):
			k.name_ += ", " + str(Spiel.ort(x.ziel).get("n", ""))
		k.symbol = SYMBOL[str(x.get("art", "bank"))]
		k.anteil = 1.0 - rest / maxf(1.0, float(x.get("start", float(x.c) * 24.0)))
		k.text = Texte.t("lw.kredit_rest", [Texte.geld(rest), Texte.monate(int(x.n)), Texte.geld(float(x.c))])
		liste.add_child(k)
		if Spiel.r2():
			var g: String = Spiel.R.darf_sondertilgung(Spiel.s, i)
			var b := knopf(k, Texte.t("lw.abloesen"), g, func() -> void: Spiel.tilge(i))
			b.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE)
			b.grow_horizontal = Control.GROW_DIRECTION_BEGIN


class Laufzeile:
	extends Control
	var name_ := ""
	var symbol := ""
	var text := ""
	var anteil := 0.0

	func _init() -> void:
		custom_minimum_size.y = 58
		size_flags_horizontal = Control.SIZE_EXPAND_FILL

	func _draw() -> void:
		Symbole.zeichne(self, symbol, Vector2(24, 26), 24, Werte.TEXT)
		var x := 58.0 + Stil.schreibe(self, name_, Vector2(58, 22), Werte.NORMAL, Werte.FETT)
		Stil.schreibe(self, text, Vector2(x + 16.0, 22), Werte.NORMAL, Werte.MITTEL, Werte.LEISE)
		var b := size.x - 58.0 - 130.0
		draw_style_box(Stil.flaeche(Werte.INNEN, 3.0), Rect2(58, 36, b, 6))
		if anteil > 0.005:
			draw_style_box(Stil.flaeche(Werte.GUT, 3.0), Rect2(58, 36, maxf(6.0, b * anteil), 6))


# ---------- Angebot ----------
func _wahl(v: VBoxContainer, art: String) -> void:
	var ziel := _ziel(art)
	var o := _angebot(art, ziel)
	steckbrief(v, Texte.t("kredit." + art), Texte.t("kredit.%s.d" % art), "", Werte.TEXT, null, SYMBOL[art])
	var ziele := _ziele(art)
	if art in ["projekt", "foerderung"]:
		block(v, Texte.t("lw.haftet"))
		if ziele.is_empty():
			v.add_child(Stil.text(Texte.t("lw.kein_ziel"), "Leise"))
		var r := ScrollContainer.new()
		r.custom_minimum_size.y = minf(5.0, ziele.size()) * 40.0
		r.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		var l := Stil.stapel(2)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(l)
		v.add_child(r)
		for id: String in ziele:
			var e := Eintrag.neu("", Spiel.ort(id).n, func() -> void:
				merk["ziel_" + art] = id
				lw.zeige_ruhig(), Texte.geld(_angebot(art, id).betrag))
			e.an = id == ziel
			e.mouse_filter = Control.MOUSE_FILTER_PASS
			l.add_child(e)
	if not o.is_empty():
		v.add_child(Stil.strich())
		zeile(v, "lw.betrag", Texte.geld(o.betrag), Werte.GUT)
		if float(o.get("zuschuss", 0.0)) > 0.0:
			zeile(v, "lw.geschenkt", Texte.geld(o.zuschuss), Werte.GUT)
		if o.has("zins"):
			zeile(v, "lw.zins", Texte.t("lw.im_jahr", [_zins(o)]))
		zeile(v, "lw.rate", Texte.geld(o.rate), Werte.ROT)
		zeile(v, "lw.laufzeit", Texte.monate(int(o.laufzeit)))
		if o.get("endfaellig", false):
			zeile(v, "lw.am_ende", Texte.geld(o.rest), Werte.ROT)
		var ganz := float(o.rate) * float(o.laufzeit) + (float(o.rest) if o.get("endfaellig", false) else 0.0)
		zeile(v, "lw.zurueck", Texte.geld(ganz))
	v.add_child(Stil.luft())
	var g := _grund(art, ziel)
	if g:
		v.add_child(Stil.text(_warum(g), "Fett", Werte.WARN, RECHTS))
	knopf(v, Texte.t("brett.kredit"), g, func() -> void:
		if Spiel.r2():
			Spiel.nimm_kredit(art, ziel)
		else:
			Spiel.kredit(), true)


static func _warum(g: String) -> String:
	if g.begins_with("grund.braucht_faehigkeit|"):
		return Texte.t("lw.erst_lernen", [Texte.t("koennen." + g.get_slice("|", 1))])
	return Texte.grund(g)

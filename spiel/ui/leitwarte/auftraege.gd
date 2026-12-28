class_name SeiteAuftraege
extends Seite
## Alle Auftraege: neu, laeuft, geschafft. Links die Liste, rechts das Blatt zum gewaehlten.

const GRUPPEN := [["neu", ["neu"]], ["laeuft", ["laeuft"]], ["fertig", ["geschafft", "verpasst"]]]


static func _marke(a: Dictionary) -> String:
	return "%s:%s" % [a.id, a.status if not Auftragsblatt.offen(a) else "offen"]


func baue() -> void:
	var alle := Auftragsblatt.alle()
	var o := kopf(Texte.t("lw.auftraege"))
	var kap := Begleiter.kapitel()
	var fertig := kap.filter(func(k: Array) -> bool: return k[1]).size()
	var aus := Begleiter.aus()
	if fertig < kap.size():
		var t := Stil.text(Texte.t("begleiter.stand", [fertig, kap.size()]), "Leise")
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		o.add_child(t)
	o.add_child(Stil.knopf(Begleiterdatei.schalter("an" if aus else "aus"), func() -> void:
		Begleiter.schalte(aus)
		lw.zeige_ruhig()))
	var erklaert := Begleiter.nachlesen()
	if alle.is_empty() and erklaert.is_empty():
		leer(self, "auftrag.keine")
		return
	var marken := alle.map(_marke) + erklaert.map(func(x: Dictionary) -> String: return "erklaert:" + str(x.id))
	if not str(merk.get("wahl", "")) in marken:
		merk.wahl = marken[0]
	var sp := spalten()
	var rolle := ScrollContainer.new()
	rolle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolle.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sp[0].add_child(rolle)
	var v := Stil.stapel(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolle.add_child(v)
	for g: Array in GRUPPEN:
		var teil := alle.filter(func(a: Dictionary) -> bool: return a.status in g[1])
		if teil.is_empty():
			continue
		if g[0] == "fertig":
			teil.reverse()
		else:
			teil.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (int(a.bis) if int(a.bis) > 0 else 9999) < (int(b.bis) if int(b.bis) > 0 else 9999))
		if v.get_child_count() > 0:
			var luft := Control.new()
			luft.custom_minimum_size.y = 12
			v.add_child(luft)
		if g[0] == "fertig":
			var auf: bool = merk.get("fertig", false)
			v.add_child(Klappkopf.neu(Texte.t("auftrag.gruppe_fertig"), str(teil.size()), auf, func() -> void:
				merk.fertig = not auf
				lw.zeige_ruhig()))
			if not auf:
				continue
		else:
			block(v, Texte.t("auftrag.gruppe_" + g[0]), str(teil.size()))
		for a: Dictionary in teil:
			var m := _marke(a)
			v.add_child(Auftragszeile.neu(a, m == merk.wahl, func() -> void:
				merk.wahl = m
				lw.zeige_ruhig()))
	_erklaert(v, sp[1], erklaert)
	for a: Dictionary in alle:
		if _marke(a) == merk.wahl:
			_blatt(sp[1], a)
			break


## Was der Begleiter schon gesagt hat, zum Nachlesen
func _erklaert(v: VBoxContainer, blatt: VBoxContainer, liste_: Array) -> void:
	if liste_.is_empty():
		return
	if v.get_child_count() > 0:
		var luft := Control.new()
		luft.custom_minimum_size.y = 12
		v.add_child(luft)
	var auf: bool = merk.get("erklaert", str(merk.wahl).begins_with("erklaert:"))
	v.add_child(Klappkopf.neu(Texte.t("auftrag.gruppe_erklaert"), str(liste_.size()), auf, func() -> void:
		merk.erklaert = not auf
		lw.zeige_ruhig()))
	for x: Dictionary in liste_:
		var m := "erklaert:" + str(x.id)
		if auf:
			var z := Eintrag.neu("", x.name, func() -> void:
				merk.wahl = m
				merk.erklaert = true
				lw.zeige_ruhig(), Texte.t("auftrag.erklaert_einf") if int(x.m) < 0 else Texte.datum(int(x.m)), Werte.LEISE)
			z.an = m == merk.wahl
			v.add_child(z)
		if m != merk.wahl:
			continue
		steckbrief(blatt, x.name, Texte.t("auftrag.erklaert_einf") if int(x.m) < 0 else Texte.t("auftrag.erklaert_wann", [Texte.datum(int(x.m))]))
		var r := ScrollContainer.new()
		r.size_flags_vertical = Control.SIZE_EXPAND_FILL
		r.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		blatt.add_child(r)
		var t := Stil.stapel(14)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(t)
		for s: String in x.seiten:
			t.add_child(Stil.text(s, "", Color.TRANSPARENT, RECHTS - 30.0))


static func bild(a: Dictionary) -> Texture2D:
	var k := Groessen.form(a)
	if a.art != "bauplatz":
		var w := Spiel.ort(a.ort)
		if w.is_empty():
			return null
		k = Groessen.form(w)
	return Modellbilder.bild(k)


func _blatt(v: VBoxContainer, a: Dictionary) -> void:
	steckbrief(v, Auftragsblatt.titel(a), Auftragsblatt.unter(a), "", Werte.TEXT, bild(a), Auftragsblatt.symbol(a))
	var b := Auftragsblatt.new()
	b.mach.connect(func(was: String, wert: Variant) -> void: lw.mach.emit(was, wert))
	v.add_child(b)
	b.setze(a, false)
	v.add_child(Stil.luft())


## Bild, Name, Stand und Fortschritt, rechts Praemie und Restzeit
class Auftragszeile:
	extends BaseButton
	var _a: Dictionary
	var _bild: Texture2D
	var _hell := 0.0
	var _an := false

	static func neu(a: Dictionary, an: bool, tat: Callable) -> Auftragszeile:
		var z := Auftragszeile.new()
		z._a = a
		z._an = an
		z._bild = SeiteAuftraege.bild(a)
		z.custom_minimum_size.y = 62
		z.focus_mode = Control.FOCUS_NONE
		z.mouse_filter = Control.MOUSE_FILTER_PASS
		z.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		z.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		z.pressed.connect(tat)
		return z

	func _process(dt: float) -> void:
		var h := move_toward(_hell, 1.0 if is_hovered() else 0.0, dt / Werte.KURZ)
		if h != _hell:
			_hell = h
			queue_redraw()

	func _draw() -> void:
		if _an or _hell > 0.0:
			draw_style_box(Stil.flaeche(Color(Werte.INNEN, 1.0 if _an else _hell * 0.6)), Rect2(Vector2.ZERO, size))
		if _bild:
			var g := _bild.get_size()
			var f := minf(72.0 / g.x, 54.0 / g.y)
			draw_texture_rect(_bild, Rect2(Vector2(46, 31) - g * f * 0.5, g * f), false)
		else:
			Symbole.zeichne(self, Auftragsblatt.symbol(_a), Vector2(46, 31), 28, Werte.TEXT)
		var m := size.y * 0.5
		var unter := Auftragsblatt.unter(_a)
		Stil.schreibe(self, Auftragsblatt.titel(_a), Vector2(94, m - 4.0 if unter else m + 6.0), Werte.NORMAL, Werte.FETT)
		Stil.schreibe(self, unter, Vector2(94, m + 17.0), Werte.KLEIN, Werte.MITTEL, Werte.LEISE)
		var r := size.x - 16.0
		if not Auftragsblatt.offen(_a):
			var gut: bool = _a.status == "geschafft"
			Stil.schreibe(self, Texte.t("auftrag.st_" + str(_a.status)), Vector2(r, m + 6.0), Werte.NORMAL, Werte.FETT, Werte.GUT if gut else Werte.ROT, 1.0)
			if gut:
				Stil.schreibe(self, Texte.geld_vz(_a.belohnung), Vector2(r - 130.0, m + 6.0), Werte.NORMAL, Werte.MITTEL, Werte.GUT, 1.0)
			return
		var t := Auftragsblatt.rest(_a)
		Stil.schreibe(self, t, Vector2(r, m + 6.0), Werte.NORMAL, Werte.MITTEL, Werte.WARN if Auftragsblatt.eilig(_a) else Werte.LEISE, 1.0)
		if float(_a.belohnung) > 0.0:
			Stil.schreibe(self, Texte.geld(_a.belohnung), Vector2(r - 110.0, m + 6.0), Werte.NORMAL, Werte.FETT, Werte.GUT, 1.0)
		if _a.status == "laeuft" and float(_a.ziel) > 1.0:
			var b := 170.0
			var x := r - 250.0 - b
			draw_style_box(Stil.flaeche(Werte.KONTUR if _an else Werte.INNEN, 3.0), Rect2(x, m - 3.0, b, 6))
			if Auftragsblatt.anteil(_a) > 0.01:
				draw_style_box(Stil.flaeche(Werte.QUELLE.wind, 3.0), Rect2(x, m - 3.0, maxf(5.0, b * Auftragsblatt.anteil(_a)), 6))

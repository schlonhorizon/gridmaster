class_name Meilensteine
extends VBoxContainer
## Abzeichen fuer alles, was geschafft ist, und wie weit es bis zum naechsten ist.

const SYMBOL := {licht = "haus", drei = "kunden", uw = "umspannwerke", ruhe = "uhr", jahr12 = "uhr", jahr = "uhr", roh1 = "hacke", anf = "brief", anf5 = "brief", sturm = "sturm", ausbau1 = "ausbau", mod1 = "werkzeug", bat1 = "speicher", gruen = "blatt", gruen50 = "blatt", off1 = "seewind", hv_leitung = "mast", alle = "stern"}
const SPALTEN := 7


func _init() -> void:
	add_theme_constant_override("separation", 14)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## [Stand, Ziel], leer, wenn es nur geschafft oder nicht geschafft gibt
static func fortschritt(id: String) -> Array:
	var st: Dictionary = Spiel.s.st
	if id.begins_with("mw"):
		return [float(st.mw), float(id.trim_prefix("mw")), 1]
	if id == "alle":
		return [float((Spiel.s.own as Array).size()), float(Spiel.felder().size()), 0]
	if id.begins_with("f") and id.trim_prefix("f").is_valid_int():
		return [float((Spiel.s.own as Array).size()), float(id.trim_prefix("f")), 0]
	match id:
		"drei":
			return [float(st.orte), 4.0 if Spiel.r2() else 3.0, 0]
		"ruhe":
			return [float(st.ruhe), 6.0, 0]
		"jahr12":
			return [float(st.ruhe), 12.0, 0]
		"jahr":
			return [float(st.ruhe), 24.0 if Spiel.r2() else 12.0, 0]
		"anf":
			return [float(st.anf), 2.0, 0]
		"anf5":
			return [float(st.anf), 6.0, 0]
		"gruen50", "gruen":
			return [roundf(float(st.get("gruen", 0.0)) * 100.0), 50.0 if id == "gruen50" else 70.0, 0]
	return []


static func stand(id: String) -> String:
	var f := fortschritt(id)
	return "" if f.is_empty() else Texte.t("ecke.von", [Texte.zahl(minf(f[0], f[1]), f[2] if absf(f[0] - roundf(f[0])) > 0.05 else 0), Texte.zahl(f[1], 0)])


## Ziele, die auf dieser Karte zu schaffen sind. Mehr Felder, als es gibt, kann niemand kaufen.
static func liste() -> Array:
	return Spiel.R.meilensteine(Spiel.s).filter(func(m: Dictionary) -> bool:
		var f := str(m.id).trim_prefix("f")
		return not (str(m.id).begins_with("f") and f.is_valid_int()) or int(f) <= Spiel.felder().size())


## Das offene Ziel, das am weitesten ist: [id, Stand]
static func naechster() -> Array:
	var best: Array = []
	var weit := -1.0
	for m: Dictionary in liste():
		var f := fortschritt(m.id)
		if not Spiel.s.ms.get(m.id, 0) and not f.is_empty() and f[0] / f[1] > weit:
			weit = f[0] / f[1]
			best = [m.id, stand(m.id)]
	return best


func zeige() -> void:
	frische_auf()


func frische_auf() -> void:
	Stil.leere(self)
	var alle := liste()
	var n := alle.filter(func(m: Dictionary) -> bool: return Spiel.s.ms.get(m.id, 0)).size()
	var h := Stil.reihe(18)
	h.add_child(Stil.text(Texte.t("firma.ziele"), "Zahl"))
	var l := Stil.text(Texte.t("ew.geschafft", [n, alle.size()]), "Leise")
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	add_child(h)
	var g := GridContainer.new()
	g.columns = SPALTEN
	g.size_flags_vertical = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 4)
	add_child(g)
	for m: Dictionary in alle:
		var a := Abzeichen.new()
		a.id = m.id
		a.lohn = int(m.get("pt", 0))
		a.an = bool(Spiel.s.ms.get(m.id, 0))
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		a.size_flags_vertical = Control.SIZE_EXPAND_FILL
		g.add_child(a)


static func _umbruch(t: String, breit: float) -> PackedStringArray:
	var f := Stil.schrift(Werte.FETT)
	var aus := PackedStringArray([""])
	for w in t.replace("-", "- ").split(" "):
		var neu := aus[-1] + ("" if aus[-1].is_empty() or aus[-1].ends_with("-") else " ") + w
		if aus[-1].is_empty() or f.get_string_size(neu, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.KLEIN).x <= breit:
			aus[-1] = neu
		else:
			aus.append(w)
	return aus


class Abzeichen:
	extends Control
	var id := ""
	var an := false
	## Entwicklungspunkte, die es dafuer gibt
	var lohn := 0

	func _init() -> void:
		custom_minimum_size = Vector2(120, 150)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := clampf(size.y * 0.22, 32.0, 46.0)
		var m := Vector2(size.x * 0.5, r + 12.0)
		if an:
			## Medaille: aussen Kante, innen Flaeche, darauf eine feine zweite Linie
			for e: Array in [[r + 5.0, Werte.STROM_KANTE], [r, Werte.STROM]]:
				var p := Form.sechseck_um(m, e[0])
				draw_colored_polygon(p, e[1])
				p.append(p[0])
				draw_polyline(p, e[1], 1.5, true)
			var q := Form.sechseck_um(m, r - 5.0)
			q.append(q[0])
			draw_polyline(q, Color(Werte.STROM_KANTE, 0.9), 1.5, true)
		else:
			var p := Form.sechseck_um(m, r + 3.0)
			p.append(p[0])
			draw_polyline(p, Color(Werte.KONTUR, 0.7), 1.5, true)
			var f := Meilensteine.fortschritt(id)
			if not f.is_empty():
				_ring(p, clampf(f[0] / f[1], 0.0, 1.0))
		var ton := Werte.AUF_STROM if an else Color(Werte.LEISE, 0.6)
		var zahl := ""
		if id.begins_with("mw"):
			zahl = id.trim_prefix("mw")
		elif id.begins_with("f") and id.trim_prefix("f").is_valid_int():
			zahl = id.trim_prefix("f")
		if zahl:
			Symbole.zeichne(self, "strom" if id.begins_with("mw") else "feld", m - Vector2(0, r * 0.32), r * 0.62, ton)
			Stil.schreibe(self, zahl, m + Vector2(0, r * 0.55), Werte.GROSS, Werte.STARK, ton, 0.5)
		else:
			Symbole.zeichne(self, SYMBOL.get(id, "stern"), m, r * 1.0, ton)
		var y := m.y + r + 28.0
		Stil.schreibe(self, Texte.t("ziel." + id), Vector2(m.x, y), Werte.NORMAL, Werte.FETT, Werte.TEXT if an else Werte.LEISE, 0.5)
		for t in Meilensteine._umbruch(Texte.t("ziel.%s.d" % id), size.x - 26.0):
			y += 17.0
			Stil.schreibe(self, t, Vector2(m.x, y), Werte.KLEIN, Werte.MITTEL, Color(Werte.LEISE, 0.85), 0.5)
		var s := Meilensteine.stand(id)
		if an:
			return
		## Stand und Belohnung nebeneinander
		var l := Texte.t("ew.lohn_1" if lohn == 1 else "ew.lohn_n", [lohn]) if lohn > 0 else ""
		var f := Stil.schrift(Werte.FETT)
		var a := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.KLEIN).x if s else 0.0
		var b := f.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.KLEIN).x + 18.0 if l else 0.0
		var x := m.x - (a + b + (14.0 if s and l else 0.0)) * 0.5
		if s:
			Stil.schreibe(self, s, Vector2(x, y + 19.0), Werte.KLEIN, Werte.FETT, Werte.TEXT)
			x += a + 14.0
		if l:
			Symbole.zeichne(self, "entwicklung", Vector2(x + 7.0, y + 14.0), 14, Werte.STROM, 3.0)
			Stil.schreibe(self, l, Vector2(x + 18.0, y + 19.0), Werte.KLEIN, Werte.FETT, Werte.STROM)

	## Fortschritt entlang der Kante, oben links beginnend
	func _ring(p: PackedVector2Array, anteil: float) -> void:
		var ganz := 0.0
		for i in p.size() - 1:
			ganz += p[i].distance_to(p[i + 1])
		var rest := ganz * anteil
		var q := PackedVector2Array([p[0]])
		for i in p.size() - 1:
			var d := p[i].distance_to(p[i + 1])
			q.append(p[i].lerp(p[i + 1], minf(1.0, rest / d)))
			rest -= d
			if rest <= 0.0:
				break
		if anteil > 0.01:
			draw_polyline(q, Werte.STROM, 3.0, true)

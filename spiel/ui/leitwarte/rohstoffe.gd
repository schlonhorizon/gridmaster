class_name SeiteRohstoffe
extends Seite
## Je Brennstoff eine Spalte: woher er kommt, wohin er geht, was er kostet und was mit dem Rest passiert.

const ART := {braunkohle = ["braun", "kohle", ""], steinkohle = ["kohle", "kohle", "kohle"], gas = ["gas", "flamme", "gas"], oel = ["oel", "tropfen", ""]}
const REGELN: Array[String] = ["nichts", "ueberschuss", "alles"]


func baue() -> void:
	kopf(Texte.t("lw.rohstoffe"))
	var alle: Dictionary = RegelnRohstoffe.uebersicht(Spiel.s, Spiel.d)
	var h := Stil.reihe(24)
	add_child(h)
	var erst := true
	for r: String in alle:
		if r == "oel" and not Spiel.arten.has("oel"):
			continue
		if not erst:
			var l := VSeparator.new()
			l.add_theme_stylebox_override("separator", Stil.senkrecht())
			l.add_theme_constant_override("separation", 1)
			h.add_child(l)
		erst = false
		var v := Stil.stapel(6)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.custom_minimum_size.x = 240
		h.add_child(v)
		_spalte(v, r, alle[r])
	add_child(Stil.strich())
	_preise()


func _spalte(v: VBoxContainer, r: String, x: Dictionary) -> void:
	var h := Stil.reihe(10)
	h.custom_minimum_size.y = 34
	var b := Symbolbild.neu(ART[r][1], 26)
	b.modulate = Werte.QUELLE.get(ART[r][0], Werte.LEISE)
	h.add_child(b)
	h.add_child(Stil.text(Texte.t("rohstoff." + r), "Zahl"))
	v.add_child(h)
	var m := Mengen.new()
	m.x = x
	m.ton = Werte.QUELLE.get(ART[r][0], Werte.LEISE)
	v.add_child(m)
	zeile(v, "lw.vorrat", (Texte.t("lw.vorrat_reicht", [Texte.tausend(x.vorrat), Texte.monate(int(x.reicht_monate))]) if float(x.verbrauch) > 0.5 and float(x.reicht_monate) >= 1.0 else Texte.tausend(x.vorrat)) if float(x.vorrat) > 0.5 else "–")
	zeile(v, "lw.einkaufspreis", Texte.t("lw.je_mwh", [Texte.zahl(x.preis, 0)]))
	zeile(v, "lw.verkaufspreis", Texte.t("lw.je_mwh", [Texte.zahl(x.verkaufspreis, 0)]))
	if Spiel.r2():
		var l := Stil.text(Texte.t("lw.verkaufsregel"), "Leise")
		v.add_child(l)
		var w := Wahlschiene.neu(REGELN.map(func(k: String) -> Array: return [Texte.t("lw.verkauf_" + k), "", true, Texte.t("lw.verkauf_%s_tipp" % k)]), func(i: int) -> void: Spiel.setze_rohstoffhandel(r, REGELN[i]))
		w.wahl = REGELN.find(x.regel)
		w._wo = w.wahl
		v.add_child(w)
	var k: String = ART[r][2]
	if k.is_empty():
		return
	if Spiel.s.vt.has(k):
		zeile(v, "lw.festpreis", Texte.t("lw.fest_bis", [Texte.zahl(x.preis, 0), Texte.monate(int(Spiel.s.vt[k].n))]))
	else:
		knopf(v, Texte.t("lw.festschreiben", [RegelnLand.js_round(float(Spiel.s.px[k]) * 1.06)]), "" if Spiel.hat("vertrag") else "grund.braucht_faehigkeit", func() -> void: Spiel.vertrag(k))


func _preise() -> void:
	block(self, Texte.t("lw.brennstoffpreise"), Texte.t("lw.je_mwh_kopf"))
	var h: Array = (Spiel.s.hist as Array).filter(func(e: Dictionary) -> bool: return e.has("preise")).slice(-36)
	if h.size() < 2:
		leer(self, "lw.noch_nichts")
		return
	var reihen: Array = []
	for q: String in ["gas", "kohle", "oel", "co2"]:
		if h[-1].preise.has(q):
			reihen.append({name = Texte.t("lw.co2") if q == "co2" else Texte.t("quelle." + q), werte = h.map(func(e: Dictionary) -> float: return float(e.preise.get(q, NAN))), ton = Werte.TEXT if q == "co2" else Werte.QUELLE.get(q, Werte.LEISE), art = "linie", strich = q == "co2"})
	var g := graph(self, reihen)
	SeiteGeld.monate(g, h)
	g.y_text = func(x: float) -> String: return Texte.t("ort.euro", [roundi(x)])


## Zwei Balken: oben, woher (Foerderung, Einkauf), unten, wohin (Verbrauch, Verkauf)
class Mengen:
	extends Control
	var x: Dictionary = {}
	var ton := Werte.LEISE

	func _init() -> void:
		custom_minimum_size.y = 128
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var hoch := maxf(1.0, maxf(float(x.foerderung) + float(x.einkauf), float(x.verbrauch) + float(x.verkauf)))
		var y := 0.0
		for paar: Array in [["foerderung", "einkauf"], ["verbrauch", "verkauf"]]:
			for i in 2:
				var w := float(x[paar[i]])
				Stil.schreibe(self, Texte.t("lw." + paar[i]), Vector2(0, y + 17.0), Werte.NORMAL, Werte.MITTEL, Werte.LEISE)
				Stil.schreibe(self, Texte.tausend(w) if w > 0.5 else "–", Vector2(size.x, y + 17.0), Werte.NORMAL, Werte.FETT, Werte.TEXT, 1.0)
				y += 22.0
			draw_style_box(Stil.flaeche(Werte.INNEN, 3.0), Rect2(0, y + 3.0, size.x, 8))
			var a := size.x * float(x[paar[0]]) / hoch
			var b := size.x * float(x[paar[1]]) / hoch
			if a > 1.0:
				draw_style_box(Stil.flaeche(ton, 3.0), Rect2(0, y + 3.0, a - (2.0 if b > 1.0 else 0.0), 8))
			if b > 1.0:
				draw_style_box(Stil.flaeche(Color(ton, 0.5), 3.0), Rect2(a, y + 3.0, b, 8))
			y += 20.0

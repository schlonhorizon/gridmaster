class_name Brennstoff
extends RefCounted
## Brennstoff und Lager. Fragt die Regeln nach der Schnittstelle aus Runde 7 (docs/auftraege/runde7-absprache.md).
## Solange die Regeln noch keine Lager kennen, ist da() falsch und die Oberflaeche zeigt nichts davon.

## Quelle der Erzeugung, Symbol, Schluessel des Festpreises
const ART := {steinkohle = ["kohle", "kohle", "kohle"], braunkohle = ["braun", "kohle", ""], gas = ["gas", "flamme", "gas"], oel = ["oel", "tropfen", ""]}
## Ab so vielen Monaten gilt ein Vorrat nicht mehr als knapp.
const KNAPP := 2.0
## Mehr als das ist fuer niemanden mehr eine Zahl.
const LANGE := 36.0

static var _quelle: GDScript
static var _gesucht := false
static var _nr := -1
static var _merk: Dictionary = {}


static func quelle() -> GDScript:
	if not _gesucht:
		_gesucht = true
		var r: GDScript = Spiel.R
		if kennt(r, "lager") and kennt(r, "versorgung"):
			_quelle = r
		elif OS.has_environment("GM_VORRATSPROBE"):
			_quelle = load("res://welt/vorratsprobe.gd")
	return _quelle


static func kennt(skript: Script, name_: String) -> bool:
	return skript.get_script_method_list().any(func(m: Dictionary) -> bool: return m.name == name_)


static func da() -> bool:
	return Spiel.r2() and quelle() != null


## Einmal je Stand fragen, die Boegen auf der Karte wollen es in jedem Bild wissen.
static func _frage(k: String, tat: Callable) -> Variant:
	if _nr != Spiel.stand_nummer():
		vergiss()
	if not _merk.has(k):
		_merk[k] = tat.call()
	return _merk[k]


static func vergiss() -> void:
	_nr = Spiel.stand_nummer()
	_merk.clear()


# ---------- Fragen ----------
static func lager() -> Array:
	return _frage("lager", func() -> Array: return quelle().call("lager", Spiel.s)) if da() else []


static func eines(id: String) -> Dictionary:
	for l: Dictionary in lager():
		if l.id == id:
			return l
	return {}


static func versorgung(id: String) -> Dictionary:
	return _frage("v " + id, func() -> Dictionary: return quelle().call("versorgung", Spiel.s, id)) if da() else {}


static func vorschau(k: String, p: Vector2) -> Dictionary:
	return quelle().call("lager_vorschau", Spiel.s, k, p.x, p.y) if da() else {}


static func verlauf(roh: String, id: String = "") -> Dictionary:
	return _frage("k %s %s" % [roh, id], func() -> Dictionary: return quelle().call("vorrat_verlauf", Spiel.s, roh, id)) if da() else {}


static func lieferanten(roh: String) -> Array:
	return _frage("l " + roh, func() -> Array: return quelle().call("lieferanten", Spiel.s, roh)) if da() else []


# ---------- Aendern, gibt den Grund, wenn es nicht geht ----------
static func setze(id: String, werte: Dictionary) -> String:
	return _tu("setze_lager", [Spiel.s, id, werte])


static func schliesse_vertrag(lieferant: String, roh: String, menge: float) -> String:
	return _tu("schliesse_liefervertrag", [Spiel.s, lieferant, roh, menge])


static func kuendige_vertrag(id: String) -> String:
	return _tu("kuendige_liefervertrag", [Spiel.s, id])


static func _tu(was: String, mit: Array) -> String:
	var g: Variant = quelle().callv(was, mit)
	var grund := str(g) if g is String else "" if g else "grund.geht_nicht"
	if grund.is_empty():
		Spiel.stand_geaendert()
	return grund


# ---------- Nachschlagen ----------
## Brennstoff eines Kraftwerks, leer bei Wind, Sonne und Wasser
static func brennstoff(k: String) -> String:
	return str(RegelnRohstoffe.QUELLE_ZU_ROH.get(str(Spiel.arten.get(k, {}).get("src", "")), ""))


static func farbe(roh: String) -> Color:
	return Werte.QUELLE.get(ART[roh][0], Werte.LEISE) if ART.has(roh) else Werte.LEISE


static func ist_lager(k: String) -> bool:
	return k.begins_with("lager_")


## Was ein Lager dieser Bauart fuehren kann
static func fuehrt(k: String) -> Array[String]:
	var l: Array[String] = []
	match k.trim_suffix("_m").trim_suffix("_g") if k.count("_") > 1 else k:
		"lager_k":
			l = ["steinkohle", "braunkohle"]
		"lager_g":
			l = ["gas"]
		"lager_o":
			l = ["oel"]
	return l


## Eigene Kraftwerke, die diesen Brennstoff verbrennen
static func werke(roh: String) -> Array[String]:
	var l: Array[String] = []
	for id: String in Spiel.s.sites:
		var w := Spiel.ort(id)
		if Spiel.art(w).t == "g" and w.st in ["ok", "umbau"] and Spiel.meins(w) and brennstoff(w.k) == roh:
			l.append(id)
	return l


## Ziele koennen als Kennung oder als Eintrag mit id kommen.
static func id_von(x: Variant) -> String:
	return str(x.id) if x is Dictionary else str(x)


## „4 Monate“, bei sehr viel Vorrat „mehr als 3 Jahre“
static func reicht_text(monate: float) -> String:
	if monate >= LANGE:
		return Texte.t("vorrat.lange")
	return Texte.monate(int(monate)) if monate >= 1.0 else Texte.t("vorrat.kein_monat")


static func reicht_ton(monate: float) -> Color:
	return Werte.ROT if monate < 1.0 else Werte.WARN if monate < KNAPP else Werte.GUT


## Alle Brennstoffe, die im Spiel gerade eine Rolle spielen, der wichtigste zuerst
static func wichtig() -> Array[String]:
	var l: Array[String] = []
	for r: String in ART:
		if not werke(r).is_empty() or lager().any(func(x: Dictionary) -> bool: return x.roh == r) or not foerderung(r).is_empty():
			l.append(r)
	l.sort_custom(func(a: String, b: String) -> bool: return werke(a).size() > werke(b).size())
	return l


## Eigene Anlagen, die diesen Brennstoff foerdern
static func foerderung(roh: String) -> Array[String]:
	var l: Array[String] = []
	for id: String in Spiel.s.sites:
		var w := Spiel.ort(id)
		var t := Spiel.art(w)
		if t.t == "r" and t.has("foerd") and w.st == "ok" and str(w.get("roh", t.get("roh", ""))) == roh:
			l.append(id)
	return l


## Vorrat der letzten und naechsten zwoelf Monate mit den Strichen fuer heute und „reicht bis“
static func stapel_bild(roh: String, id: String = "", hoch: float = 236.0) -> Graph:
	var v := verlauf(roh, id)
	var g := Graph.neu(hoch)
	var war: Array = v.gewesen
	var wird: Array = v.voraus
	var n := war.size()
	var leer: Array = []
	leer.resize(maxi(0, n - 1))
	leer.fill(NAN)
	g.reihen = [{name = Texte.t("vorrat.bisher"), werte = war, ton = farbe(roh), art = "flaeche"}, {name = Texte.t("vorrat.voraus"), werte = leer + war.slice(-1) + wird, ton = farbe(roh), art = "linie", strich = true}]
	g.mindestens = float(v.kap)
	var m0 := int(Spiel.s.m) - n + 1
	g.x_text = func(i: int) -> String: return Texte.monat(posmod(m0 + i, 12)).left(3) if (i - n + 1) % 3 == 0 else ""
	g.x_lang = func(i: int) -> String: return Texte.monat(posmod(m0 + i, 12))
	g.y_text = func(x: float) -> String: return Texte.punkte(x)
	g.marken = [{stelle = float(n - 1), text = Texte.t("vorrat.heute"), ton = Werte.LEISE}]
	var ende := int(v.get("leer_im", -1))
	if ende >= 0 and ende - m0 < n + wird.size():
		g.marken.append({stelle = float(ende - m0), text = Texte.t("vorrat.reicht_bis", [Texte.monat(ende % 12)]), ton = Werte.WARN if ende - int(Spiel.s.m) > 2 else Werte.ROT})
	return g

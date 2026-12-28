class_name Begleiterdatei
extends RefCounted
## Liest begleiter.json. Dort stehen Name, Ablauf und alle Texte des Begleiters, hier nur der Zugriff.
## Wie man die Datei erweitert, steht in docs/texte/LIESMICH.md.

const DATEI := "res://ui/begleiter/begleiter.json"
const FELDER := ["id", "name", "kapitel", "prio", "wenn", "auch", "erledigt", "seiten", "tun", "bild"]

static var _d: Dictionary = {}


static func hole() -> Dictionary:
	if _d.is_empty():
		var x: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATEI))
		_d = x if x is Dictionary else {name = "", rolle = "", kapitel = {}, einfuehrung = [], themen = [], schalter = {}, knoepfe = {}}
	return _d


static func schritte() -> Array:
	return hole().einfuehrung


static func themen() -> Array:
	return hole().themen


## Alle Bedingungen eines Eintrags, die ihn ausloesen koennen
static func anlaesse(e: Dictionary) -> Array:
	return (e.get("wenn", []) as Array) + (e.get("auch", []) as Array)


## Ueberschrift zum Nachlesen. Ohne eigenen Namen genuegt der erste Satz.
static func titel(e: Dictionary) -> String:
	if e.has("name"):
		return e.name
	var k := "thema." + str(e.id)
	return Texte.t(k) if Texte.gibt_es(k) else str(e.seiten[0].t).get_slice(". ", 0).left(60)


static func knopf(k: String, werte: Array = []) -> String:
	return str(hole().knoepfe[k]).format(werte)


static func schalter(k: String) -> String:
	return str(hole().schalter[k]).format({begleiter = hole().name})


## „gewaehlt:gas|bat“ wird zu [gewaehlt, [gas, bat]], „spielbeginn“ zu [spielbeginn, []]
static func zerlege(b: String) -> Array:
	var i := b.find(":")
	return [b, []] if i < 0 else [b.left(i), Array(b.substr(i + 1).split("|"))]


## „monat>=8“ wird zu [monat, 8.0], alles andere ist leer
static func zahl(b: String) -> Array:
	var i := b.find(">=")
	return [] if i < 0 else [b.left(i).strip_edges(), float(b.substr(i + 2))]


static func worte(t: String) -> Array[String]:
	var l: Array[String] = []
	for m in RegEx.create_from_string("\\{([^}]*)\\}").search_all(t):
		l.append(m.get_string(1))
	return l


# ---------- Pruefung ----------
static func _kann(skript: Script, name_: String) -> bool:
	return skript.get_script_method_list().any(func(m: Dictionary) -> bool: return m.name == name_)


## Alle Fehler in der Datei als lesbare Zeilen. orte: Kennungen, die es auf der Karte gibt.
static func pruefe(d: Dictionary, orte: Array) -> PackedStringArray:
	var f := PackedStringArray()
	for k: String in ["name", "rolle", "kapitel", "einfuehrung", "themen", "schalter", "knoepfe"]:
		if not d.has(k):
			f.append("Es fehlt: " + k)
	if not f.is_empty():
		return f
	var da := {}
	var schritte_: Array = (d.einfuehrung as Array).map(func(e: Dictionary) -> String: return str(e.get("id", "")))
	for teil: String in ["einfuehrung", "themen"]:
		for e: Dictionary in d[teil]:
			var id := str(e.get("id", ""))
			var wo := "%s/%s" % [teil, id]
			if id.is_empty():
				f.append(teil + ": Eintrag ohne id")
			elif da.has(id):
				f.append(wo + ": id doppelt")
			da[id] = true
			for k: String in e:
				if not k in FELDER:
					f.append("%s: unbekanntes Feld %s" % [wo, k])
			if teil == "einfuehrung" and not (d.kapitel as Dictionary).has(e.get("kapitel", "")):
				f.append("%s: Kapitel %s hat keinen Namen" % [wo, e.get("kapitel", "")])
			if teil == "themen" and (e.get("wenn", []) as Array).is_empty():
				f.append(wo + ": ohne Bedingung")
			if teil == "themen" and not int(e.get("prio", 0)) in [1, 2, 3]:
				f.append(wo + ": prio muss 1, 2 oder 3 sein")
			if (e.get("seiten", []) as Array).is_empty() and not e.has("tun"):
				f.append(wo + ": weder seiten noch tun")
			for b: String in anlaesse(e) + e.get("erledigt", []):
				var x := _bedingung(b, orte, schritte_)
				if x:
					f.append("%s: %s" % [wo, x])
			var stuecke: Array = (e.get("seiten", []) as Array).duplicate()
			if e.has("tun"):
				stuecke.append({t = e.tun.get("t", ""), zeige = e.tun.get("ziel", "")})
			for s: Dictionary in stuecke:
				if str(s.get("t", "")).is_empty():
					f.append(wo + ": Seite ohne Text")
				for w in worte(str(s.get("t", ""))):
					if w != "begleiter" and not _kann(Begleiterworte, "w_" + w):
						f.append("%s: unbekannter Platzhalter {%s}" % [wo, w])
				var z := str(s.get("zeige", ""))
				if z and not _ziel(z, orte):
					f.append("%s: unbekanntes Ziel %s" % [wo, z])
	return f


static func _bedingung(b: String, orte: Array, schritte_: Array) -> String:
	var n := zahl(b)
	if not n.is_empty():
		return "" if _kann(Begleiterlage, "z_" + str(n[0])) else "unbekannte Zahl " + b
	var z := zerlege(b)
	if not _kann(Begleiterlage, "b_" + str(z[0])):
		return "unbekannte Bedingung " + b
	if (z[1] as Array).is_empty() and z[0] != "spielbeginn":
		return "Bedingung ohne Angabe " + b
	for x: String in z[1]:
		var gut := true
		match str(z[0]):
			"gewaehlt", "markiert", "beauftragt", "liefert":
				## Lager und Leitungen kommen aus den Regeln und der Bauleiste.
				gut = Regeln.arten().has(x) or x in Begleiterlage.LAGER or z[0] == "gewaehlt" and x in Begleiterlage.LEITUNGSARTEN
			"verbunden", "versorgt":
				gut = x in orte
			"ereignis":
				gut = _kann(Begleiterlage, "e_" + x) or x in Begleiterlage.REGELEREIGNISSE
			"moeglich":
				gut = _kann(Begleiterlage, "m_" + x)
			"offen", "zu":
				gut = x.get_slice(":", 1) in orte + Begleiterlage.ORTSARTEN if x.begins_with("ort:") else x.substr(10) in Begleiterlage.SEITEN if x.begins_with("leitwarte:") else x.begins_with("karte:") or x in Begleiterlage.FENSTER
			"schritt":
				gut = x in schritte_
			"geplant":
				gut = x == "leitung"
			"kaufbar":
				gut = x == "feld"
		if not gut:
			return "unbekannte Angabe %s in %s" % [x, b]
	return ""


static func _ziel(z: String, orte: Array) -> bool:
	var art := z.get_slice(":", 0)
	var was := z.substr(art.length() + 1)
	match art:
		"ort":
			return was in orte or was in Begleiterziele.ORTE
		"leitung":
			return was in Begleiterziele.LEITUNGEN or was.contains(">") and Array(was.split(">")).all(func(x: String) -> bool: return x in orte or x in ["park", "nahe"])
		"ui":
			return was in Begleiterziele.UI
		"kurve":
			return was in Begleiterziele.KURVEN
		"werte":
			return was in Begleiterziele.WERTE
		"karte":
			return was in Begleiterziele.KARTEN
		"park":
			return was == "erster"
	return false

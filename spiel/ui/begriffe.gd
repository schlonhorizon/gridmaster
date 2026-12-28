class_name Begriffe
extends RefCounted
## Alle Erklaerungen an einer Stelle. hole() liefert Zeilen fuer Tipp, mit den Zahlen von jetzt.
## Texte: begriff.<schluessel> ist der Name, begriff.<schluessel>.text der Satz.


static func hole(k: String) -> Array:
	var z: Array = [[Texte.t("begriff." + k), "Fett"]]
	match k:
		"import":
			var n := float(Spiel.strom.netz.import_max)
			z.append(_satz("import.text", [Texte.mw_rund(n)]) if n > 0.0 else _satz("import.ohne"))
		"netzanschluss":
			var n: Dictionary = Spiel.strom.netz
			z.append(_satz("netzanschluss.text", [Texte.mw_rund(n.import_max), Texte.mw_rund(n.export_max)]) if float(n.import_max) > 0.0 else _satz("netzanschluss.ohne"))
		"reserve":
			z.append(_satz("reserve.text"))
			var r: Dictionary = Spiel.strom.reserve
			z.append(["", "Strich"])
			z.append([Texte.t("begriff.eigen"), "Reihe", Texte.mw(r.eigen)])
			z.append([marke("import"), "Reihe", Texte.mw(r.import_max)])
			z.append([Texte.t("begriff.hoechster_verbrauch"), "Reihe", Texte.mw(r.verbrauch_max)])
			z.append([Texte.t("begriff.reserve"), "Reihe", Texte.mw(r.reserve) if float(r.reserve) >= 0.0 else "−" + Texte.mw(-float(r.reserve)), Color.TRANSPARENT, Kopfleiste.reserveton(r.reserve)])
			var offen := Brennstoff.ungesichert()
			if offen > 0.5:
				z.append([Texte.t("begriff.ohne_vorrat", [Texte.mw(offen)]), "Klein", Werte.WARN])
			if Spiel.netz_bilanz.get("netz_bremst", false):
				z.append([Texte.t("ecke.netz_bremst", [Texte.mw(Spiel.netz_bilanz.kommt_an)]), "Klein", Werte.WARN])
		"handel":
			_handel(z)
		"quellen":
			_quellen(z)
		"abnehmer":
			_abnehmer(z)
		"speicher":
			_speicher(z)
		_:
			z.append(_satz(k + ".text"))
	return z


static func _satz(k: String, werte: Array = []) -> Array:
	return [Texte.t("begriff." + k, werte), "Klein"]


## Ein Begriff als ueberfahrbarer Name
static func marke(k: String) -> String:
	return "[%s:%s]" % [k, Texte.t("begriff." + k)]


static func _handel(z: Array) -> void:
	@warning_ignore("integer_division")
	var jahr := int(Spiel.s.m) / 12 + 1
	var e := {import_mwh = 0.0, export_mwh = 0.0, kosten = 0.0, erloes = 0.0}
	for x: Dictionary in Spiel.aussenhandel():
		if int(x.jahr) == jahr:
			e = x
	var i := clampi(int(Spiel.zeit), 0, 23)
	z.append([Texte.t("begriff.dieses_jahr", [jahr]), "Klein"])
	z.append([marke("import"), "Reihe", Texte.tausend(e.import_mwh), Werte.QUELLE.imp])
	z.append([Texte.t("begriff.kosten"), "Reihe", Texte.geld(e.kosten)])
	z.append([marke("export"), "Reihe", Texte.tausend(e.export_mwh), Werte.EXPORT])
	z.append([Texte.t("begriff.erloes"), "Reihe", Texte.geld(e.erloes)])
	z.append(["", "Strich"])
	z.append([Texte.t("begriff.import_kostet"), "Reihe", Texte.t("lw.je_mwh", [roundi(Spiel.strom.preise.import[i])])])
	z.append([Texte.t("begriff.export_bringt"), "Reihe", Texte.t("lw.je_mwh", [roundi(Spiel.strom.preise.export[i])])])
	z.append([marke("netzanschluss"), "Reihe", Texte.mw_rund(Spiel.strom.netz.import_max)])


## Bei vielen Orten zusammengefasst, damit das Fenster nicht ueber den Bildschirm laeuft
const HOECHSTENS := 9


static func _quellen(z: Array) -> void:
	var j := Spiel.strom_jetzt()
	var orte: Array = Spiel.strom_orte().quellen
	z.append(["", "Spalten", [Texte.t("begriff.jetzt"), Texte.t("begriff.moeglich"), Texte.t("begriff.installiert")]])
	if orte.size() <= HOECHSTENS:
		for o: Dictionary in orte:
			var w := Spiel.ort(o.id)
			var src: String = Spiel.art(w).src
			z.append([w.n, "Spalten", _drei(o.mw, o.moeglich, o.hoechst), Werte.QUELLE.get(src, Werte.LEISE), Werte.TEXT, src])
			if float(o.abgeregelt) > 0.05:
				z.append([abgeregelt(o.abgeregelt, o.grund), "Klein", Werte.WARN])
	else:
		var je := {}
		for o: Dictionary in orte:
			var src: String = Spiel.art(Spiel.ort(o.id)).src
			if not je.has(src):
				je[src] = [0.0, 0.0, 0, 0.0, 0.0, ""]
			je[src][0] += maxf(0.0, o.mw)
			je[src][1] += float(o.hoechst)
			je[src][2] += 1
			je[src][3] += float(o.moeglich)
			je[src][4] += float(o.abgeregelt)
			if o.grund:
				je[src][5] = o.grund
		for src: String in Werte.FOLGE:
			if je.has(src):
				z.append([Texte.t("begriff.mal", [je[src][2], Texte.t("quelle." + src)]), "Spalten", _drei(je[src][0], je[src][3], je[src][1]), Werte.QUELLE[src], Werte.TEXT, src])
				if je[src][4] > 0.05:
					z.append([abgeregelt(je[src][4], je[src][5]), "Klein", Werte.WARN])
	if float(Spiel.strom.netz.import_max) > 0.0:
		z.append([Texte.t("begriff.import"), "Spalten", _drei(j.import, Spiel.strom.netz.import_max, Spiel.strom.netz.import_max), Werte.QUELLE.imp])
	z.append(["", "Strich"])
	if float(j.abgeregelt) > 0.05:
		z.append([marke("abgeregelt"), "Reihe", Texte.mw(j.abgeregelt), Werte.STROM])
	if float(j.nicht_an) > 0.0:
		z.append([Texte.t("begriff.nicht_an"), "Reihe", Texte.mw(j.nicht_an), Werte.WARN, Werte.WARN])
	if float(j.fehlt) > 0.0:
		z.append([Texte.t("begriff.fehlt"), "Reihe", Texte.mw(j.fehlt), Werte.OHNE, Werte.ROT])


static func _drei(mw: float, moeglich: float, hoechst: float) -> Array:
	return [Texte.zahl(maxf(0.0, mw)), Texte.zahl(moeglich), Texte.mw_rund(hoechst)]


## „4 MW abgeregelt, Leitung voll“
static func abgeregelt(mw: float, grund: String) -> String:
	return Texte.t("begriff.weg_" + (grund if grund in ["leitung", "schaden"] else "ueberschuss"), [Texte.mw(mw)])


static func _abnehmer(z: Array) -> void:
	var j := Spiel.strom_jetzt()
	var orte: Array = Spiel.strom_orte().abnehmer
	for i in mini(orte.size(), HOECHSTENS):
		var o: Dictionary = orte[i]
		var dunkel: bool = float(o.mw) - float(o.da) > 0.05
		z.append([Spiel.ort(o.id).n, "Reihe", Texte.t("begriff.von_mw", [Texte.zahl(o.da), Texte.mw(o.mw)]) if dunkel else Texte.mw(o.mw), Werte.STAEDTE if Spiel.art(Spiel.ort(o.id)).g == "Wohnen" else Werte.INDUSTRIE, Werte.ROT if dunkel else Werte.TEXT])
	if orte.size() > HOECHSTENS:
		var rest := 0.0
		for o: Dictionary in orte.slice(HOECHSTENS):
			rest += float(o.mw)
		z.append([Texte.t("begriff.weitere", [orte.size() - HOECHSTENS]), "Reihe", Texte.mw(rest), Werte.INDUSTRIE])
	if float(j.laden) > 0.05:
		z.append([Texte.t("begriff.laedt"), "Reihe", Texte.mw(j.laden), Werte.QUELLE.bat])
	if float(Spiel.strom.netz.export_max) > 0.0:
		z.append([marke("export"), "Reihe", Texte.t("begriff.von_mw", [Texte.zahl(j.export), Texte.mw_rund(Spiel.strom.netz.export_max)]), Werte.EXPORT])


static func _speicher(z: Array) -> void:
	var alle := Spiel.speicher()
	if alle.is_empty():
		z.append(_satz("speicher.ohne"))
		return
	z.append(_satz("speicher.text"))
	z.append(["", "Strich"])
	for x: Dictionary in alle:
		z.append([Texte.t("vorrat." + str(x.art)), "Reihe", Texte.t("begriff.voll", [roundi(float(x.anteil) * 100.0), Texte.punkte(x.menge), Texte.punkte(x.kap)]), Werte.QUELLE[x.farbe]])

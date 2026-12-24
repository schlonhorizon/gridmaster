class_name Radtaten
extends RefCounted
## Was man mit einem Ort oder einer Leitung machen kann, fuer das Auswahlrad der rechten Maustaste.
## Jede Tat: [Symbol, Name, Preis oder "", Sperrgrund oder "", Tat]


static func ort(bed: Bedienung, id: String) -> Array:
	var w := Spiel.ort(id)
	var l: Array = []
	if w.is_empty() or not Spiel.meins(w):
		return l
	var t := Spiel.art(w)
	if not (t.lv as Array).is_empty() and (t.t != "k" or w.st == "ok"):
		l.append(["leitungen", Texte.t("tat.leitung"), "", "", func() -> void: bed.bauen.fass_an(id)])
	var liegen: Array = Spiel.leitungen_von(id).filter(func(x: Dictionary) -> bool: return Spiel.liegt(x) and not Spiel.reparatur(x).laeuft).map(func(x: Dictionary) -> int: return int(x.id))
	if not liegen.is_empty():
		var preis := 0.0
		for i: int in liegen:
			preis += float(Spiel.reparatur(Spiel.leitung(i)).preis)
		l.append(["umgestuerzt", Texte.t("knopf.alle_reparieren" if liegen.size() > 1 else "knopf.reparieren"), Texte.geld(preis), Spiel.zahlbar(preis), func() -> void: Spiel.repariere(liegen)])
	var bau := Ortskarte.auftrag_an(id)
	if not bau.is_empty():
		if int(bau.m) == int(Spiel.s.m) and (bau.t != "site" or Spiel.leitungen_von(id).is_empty()):
			l.append(["zurueck", Texte.t("knopf.zurueck"), "", "", func() -> void: Spiel.nimm_zurueck(bau)])
	elif Spiel.r2() and w.st == "ok" and t.t in ["g", "k"] and not t.get("priv", 0):
		var naechste := Ortsfenster.naechste_groesse(w.k)
		if naechste:
			var g: String = Spiel.R.darf_ausbauen(Spiel.s, w)
			if not g.get_slice("|", 0) in ["grund.kein_ausbau"]:
				l.append(["ausbau", Texte.t("tat.ausbauen", [Texte.mw_rund(Spiel.arten[naechste].get("mw", 0.0))]), Texte.geld(Spiel.R.ausbaukosten(Spiel.s, w)), g, func() -> void: Spiel.baue_aus(w)])
		if t.t == "g":
			var g: String = Spiel.R.darf_modernisieren(Spiel.s, w)
			if g.get_slice("|", 0) in ["", "grund.kein_geld"]:
				l.append(["werkzeug", Texte.t("knopf.modernisieren"), Texte.geld(Spiel.R.modernisierungskosten(Spiel.s, w)), g, func() -> void: Spiel.modernisiere(w)])
	for u: Dictionary in Spiel.umwandlungen(id):
		l.append(["ausbau", Texte.t("tat.umwandeln", [Texte.t("art." + u.ziel)]), Texte.geld(u.preis), u.grund, func() -> void: Spiel.wandle_um(id, u.ziel)])
	l.append(["info", Texte.t("tat.ansehen"), "", "", func() -> void: bed.zeige("ort", id)])
	if Ortskarte.abreissbar(w):
		l.append(["abriss", Texte.t("knopf.abreissen"), "", "", Callable()])
	return l


static func linie(bed: Bedienung, id: int) -> Array:
	var x := Spiel.leitung(id)
	var l: Array = []
	if x.is_empty():
		return l
	var bau := Spiel.auftrag("line", id)
	if not bau.is_empty():
		if int(bau.m) == int(Spiel.s.m):
			l.append(["zurueck", Texte.t("knopf.zurueck"), "", "", func() -> void: Spiel.nimm_zurueck(bau)])
		l.append(["abriss", Texte.t("knopf.abreissen"), "", "", Callable()])
		return l
	if Spiel.liegt(x):
		var r := Spiel.reparatur(x)
		l.append(["umgestuerzt", Texte.t("knopf.reparieren"), Texte.geld(r.preis), r.grund, func() -> void: Spiel.repariere([id])])
	else:
		var q := Spiel.plane(x.a, x.b, int(x.v))
		if q.get("v", -1) == int(x.v) and int(q.n) < 2:
			l.append(["plus", Texte.t("knopf.zweite"), Texte.geld(q.c), q.e, func() -> void: bed.verbinde(x.a, x.b, int(x.v))])
		if Spiel.r2() and not x.get("verstaerkt", 0):
			l.append(["schild", Texte.t("knopf.sturmfest"), Texte.geld(Spiel.R.verstaerken_kosten(Spiel.s, x)), Spiel.R.darf_verstaerken(Spiel.s, x), func() -> void: Spiel.verstaerke(id)])
	l.append(["info", Texte.t("tat.ansehen"), "", "", func() -> void: bed.zeige("linie", id)])
	if Spiel.planung.an:
		l.append(["kreuz", Texte.t("planen.behalten" if Spiel.planung.abriss().has(id) else "planen.abriss"), "", "", func() -> void: Spiel.planung.merke_abriss(id)])
		return l
	l.append(["abriss", Texte.t("knopf.abreissen"), "", "", Callable()])
	return l

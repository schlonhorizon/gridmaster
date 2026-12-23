class_name Strombild
extends RefCounted
## Alles, was Leiste, Fenster und Leitwarte ueber Strom wissen wollen, in der Form aus docs/auftraege/runde5-absprache.md.
## Liefern die Regeln eine Funktion selbst, wird sie benutzt. Sonst entsteht die Antwort hier aus den vorhandenen Regeln.
## Laeuft auch im Hintergrund, darum ohne Zugriff auf Spiel.

const R := preload("res://regeln/regeln.gd")
const TAGE := ["soa", "sob", "soc", "wia", "wib", "wic"]
const JAHRESZEIT := {so = 4, wi = 10}
const WETTERQUELLEN := ["wind", "solar"]
const SPEICHER := ["bat", "psw"]
## Stunden mit weniger Luecke zaehlen nicht als Ausfall.
const NICHTS := 0.05
const EINWOHNER_JE_MW := 370.0
const BESCHAEFTIGTE_JE_MW := {saege = 32.0, fabrik = 40.0, kuehl = 14.0, hafen = 30.0, flug = 45.0, rz = 3.0, stahl = 25.0, chemie = 20.0}

static var _da: Dictionary = {}


## Gibt es die Funktion schon in den Regeln?
static func kann(name: String) -> bool:
	if _da.is_empty():
		var alle := {"": true}
		for f: Dictionary in (R as Script).get_script_method_list():
			alle[f.name] = true
		_da = alle
	return _da.has(name)


static func _ruf(name: String, werte: Array) -> Variant:
	return (R as Script).callv(name, werte)


# ---------- Spielstand mit einem gedachten Anschluss ----------
## mit: {ort, von} fuer einen Kunden, {bau, x, z} fuer ein Kraftwerk
static func _mit(s: Dictionary, mit: Dictionary) -> Dictionary:
	if mit.is_empty():
		return s
	var k := s.duplicate()
	k.sites = (s.sites as Dictionary).duplicate()
	k.lines = (s.lines as Array).duplicate()
	var id := ""
	if mit.has("ort"):
		id = mit.ort
		var o: Dictionary = (k.sites[id] as Dictionary).duplicate()
		o.on = 1
		o.st = "ok"
		k.sites[id] = o
	else:
		id = "?"
		var t: Dictionary = RegelnDaten.ARTEN[mit.bau]
		k.sites[id] = {id = id, k = mit.bau, n = "", st = "ok", f = "", x = float(mit.get("x", 0.0)), z = float(mit.get("z", 0.0)), mw = float(t.get("mw", 0.0)), q = float(mit.get("q", 1.0)), m0 = int(s.m), bau = int(s.m)}
		if t.t == "c":
			k.sites[id].on = 1
			k.sites[id].mw = float(mit.get("mw", t.get("mw", 1.0)))
	for l: Dictionary in k.lines:
		if (l.a == id or l.b == id) and l.st == "ok":
			return k
	var von: String = mit.get("von", "")
	var v := 0
	if von.is_empty():
		var a := _naechster(s, k.sites[id])
		von = a[0]
		v = a[1]
	else:
		v = int(mit.get("v", _gemeinsam(k.sites[id], k.sites[von])))
	if von:
		k.lines.append({id = -7, a = von, b = id, v = maxi(0, v), st = "ok", d = 5.0, age = 0})
	return k


static func _gemeinsam(a: Dictionary, b: Dictionary) -> int:
	var hoch := -1
	for v: int in RegelnDaten.ARTEN[a.k].lv:
		if v in (RegelnDaten.ARTEN[b.k].lv as Array):
			hoch = maxi(hoch, v)
	return hoch


## Der naechste Ort im Netz, an den sich etwas anschliessen laesst: [Ort, Spannung]
static func _naechster(s: Dictionary, o: Dictionary) -> Array:
	var netz: Dictionary = RegelnNetz.erreichbar(s)
	var best := INF
	var wahl := ["", 0]
	for id: String in s.sites:
		var w: Dictionary = s.sites[id]
		if id == str(o.id):
			continue
		var v := _gemeinsam(o, w)
		if v < 0 or not netz.has("%s%d" % [id, v]):
			continue
		var weit := Vector2(float(w.x) - float(o.x), float(w.z) - float(o.z)).length()
		if weit < best:
			best = weit
			wahl = [id, v]
	return wahl


# ---------- Die sechs Tage ----------
static func _wetter(tag: String) -> Dictionary:
	var wi := tag.begins_with("wi")
	var wind: Array[float] = []
	for h in 24:
		match tag[2]:
			"a":
				wind.append(0.0)
			"b":
				wind.append((0.46 if wi else 0.36) + 0.09 * sin((h + 4) / 24.0 * TAU))
			_:
				wind.append(minf(1.0, 0.78 + 0.1 * sin((h + 4) / 24.0 * TAU)))
	return {wind = wind, sun = {"a": 0.0, "b": 0.7, "c": 1.0}[tag[2]], cold = 1.0}


static func monat(s: Dictionary, tag: String) -> int:
	@warning_ignore("integer_division")
	return int(s.m) / 12 * 12 + int(JAHRESZEIT[tag.left(2)])


static func _hat_speicher(s: Dictionary) -> bool:
	return (s.sites as Dictionary).values().any(func(o: Dictionary) -> bool: return str(RegelnDaten.ARTEN[o.k].get("src", "")) in SPEICHER)


## Rechnet einen der Tage voll durch, Speicher im eingeschwungenen Zustand.
static func tagesrechnung(s: Dictionary, tag: String) -> Dictionary:
	var m := monat(s, tag)
	var wx := _wetter(tag)
	var opt := {}
	if _hat_speicher(s):
		var ende: Dictionary = RegelnNetz.rechne_tag(s, m, wx, {soc = 0.5}).get("end", {})
		var summe := 0.0
		for id: String in ende:
			summe += float(ende[id])
		opt.soc = summe / maxi(1, ende.size())
	return RegelnNetz.rechne_tag(s, m, wx, opt)


## Eine Tagesrechnung in die Form der Absprache bringen
static func form(d: Dictionary) -> Dictionary:
	var fehlt: Array[float] = []
	for h in 24:
		var f := float(d.load[h]) - float(d.srv[h])
		fehlt.append(f if f > NICHTS else 0.0)
	var q := {}
	for k: String in Werte.FOLGE:
		if k != "imp" and d.has(k) and (d[k] as Array).max() > 0.01:
			q[k] = d[k]
	return {status = "fehlt" if fehlt.max() > NICHTS else "import" if summe(d.imp) > 0.5 else "genug", last = d.load, quellen = q,
		import = d.imp, export = d.exp, laden = d.chg, abgeregelt = d.lost, fehlt = fehlt}


static func typtage(s: Dictionary, mit: Dictionary = {}) -> Dictionary:
	if kann("typtage"):
		return _ruf("typtage", [s, _vertrag(mit)])
	var k := _mit(s, mit)
	var aus := {}
	for t: String in TAGE:
		aus[t] = form(tagesrechnung(k, t))
	return aus


## Nur die Angaben, die in der Absprache stehen
static func _vertrag(mit: Dictionary) -> Dictionary:
	return {ort = mit.ort} if mit.has("ort") else {bau = mit.bau} if mit.has("bau") else {}


# ---------- Reserve ----------
static func _am_netz(s: Dictionary) -> Dictionary:
	var a := {}
	for l: Dictionary in s.lines:
		if l.st == "ok":
			a[l.a] = true
			a[l.b] = true
	return a


static func reserve(s: Dictionary, mit: Dictionary = {}) -> Dictionary:
	if kann("reserve"):
		return _ruf("reserve", [s, _vertrag(mit)])
	var k := _mit(s, mit)
	return _reserve(k, form(tagesrechnung(k, "wia")))


static func _reserve(s: Dictionary, wia: Dictionary) -> Dictionary:
	var netz := _am_netz(s)
	var wx := _wetter("wia")
	var m := monat(s, "wia")
	var eigen := 0.0
	var kap := 0.0
	var mw := 0.0
	for id: String in s.sites:
		var o: Dictionary = s.sites[id]
		var t: Dictionary = RegelnDaten.ARTEN[o.k]
		if t.t != "g" or o.st != "ok" or not netz.has(id):
			continue
		if str(t.src) in SPEICHER:
			mw += float(t.mw)
			kap += float(t.mwh)
		elif not str(t.src) in WETTERQUELLEN:
			eigen += RegelnDaten.leistung(s, o, 19, m, wx)
	var n := netzanschluss(s)
	var hoechst: float = (wia.last as Array).max()
	eigen += _speicherhilfe(wia.last, eigen + float(n.import_max), mw, kap)
	var rest := eigen + float(n.import_max) - hoechst
	## Was nicht durch die Leitungen passt, hilft niemandem.
	var fehlt: float = (wia.fehlt as Array).max()
	if fehlt > NICHTS:
		rest = minf(rest, -fehlt)
	return {eigen = eigen, import_max = n.import_max, export_max = n.export_max, verbrauch_max = hoechst, reserve = rest}


## Um so viel darf die Spitze hoeher liegen, weil Speicher sie abfangen.
static func _speicherhilfe(last: Array, da: float, mw: float, kap: float) -> float:
	if mw <= 0.0:
		return 0.0
	var spitze: float = last.max()
	var a := 0.0
	var b := mw
	for i in 14:
		var x := (a + b) * 0.5
		## Die Last so verschoben, dass ihre Spitze um x ueber dem Verlaesslichen liegt
		var oben := 0.0
		var frei := 0.0
		for v: float in last:
			var u := v - spitze + x
			if u > 0.0:
				oben += u
			else:
				frei += minf(-u, mw)
		if oben <= kap * 0.9 and oben <= frei * 0.85 and da > 0.0:
			a = x
		else:
			b = x
	return a


# ---------- Was ein neuer Anschluss ausloest ----------
## Alles auf einmal fuer das Fenster: {tage, alt, vorschau}. alt sind die sechs Tage ohne den neuen Anschluss.
static func auskunft(s: Dictionary, mit: Dictionary, alt: Dictionary, reserve_alt: Dictionary, ergebnis_alt: float, kosten: float) -> Dictionary:
	var k := _mit(s, mit)
	var tage := typtage(s, mit) if kann("typtage") else {}
	if tage.is_empty():
		for t: String in TAGE:
			tage[t] = form(tagesrechnung(k, t))
	var neu := reserve(s, mit) if kann("reserve") else _reserve(k, tage.wia)
	var v := {}
	if mit.has("ort") and kann("anschlussvorschau"):
		v = _ruf("anschlussvorschau", [s, mit.ort])
	if v.is_empty():
		v = {reserve = [reserve_alt.reserve, neu.reserve], import_mwh = [summe(alt.wia.import), summe(tage.wia.import)], ohne_strom = stunden(tage.wia.fehlt),
			ergebnis = [ergebnis_alt, float(R.geld_lage(k).erwartet)], kosten = kosten}
	v.kosten = kosten
	var aus := {tage = tage, alt = alt, vorschau = v, reserve = neu, einzel = _einzel(k, mit)}
	if mit.has("bau") and RegelnDaten.ARTEN[mit.bau].t == "g" and not str(RegelnDaten.ARTEN[mit.bau].src) in SPEICHER:
		aus.kosten_mwh = float(R.ertrag(k, k.sites["?"], tagesrechnung(k, "wib")).get("kosten_je_mwh", 0.0))
	return aus


## Der Verbrauch des neuen Kunden je Tag
static func _einzel(k: Dictionary, mit: Dictionary) -> Dictionary:
	var aus := {}
	if mit.has("ort"):
		for t: String in TAGE:
			aus[t] = verbrauch(k, k.sites[mit.ort], monat(k, t))
	return aus


static func stunden(fehlt: Array) -> Array:
	return range(24).filter(func(h: int) -> bool: return float(fehlt[h]) > NICHTS)


static func summe(a: Array) -> float:
	var x := 0.0
	for v: float in a:
		x += v
	return x


static func verbrauch(s: Dictionary, o: Dictionary, m: int) -> Array:
	return range(24).map(func(h: int) -> float: return RegelnDaten.bedarf(s, o, m, h))


# ---------- Netzanschluss und Handel ----------
static func netzanschluss(s: Dictionary) -> Dictionary:
	if kann("netzanschluss"):
		return _ruf("netzanschluss", [s])
	var netz := _am_netz(s)
	var wege: Array = []
	var mw := 0.0
	for id: String in s.sites:
		var o: Dictionary = s.sites[id]
		if RegelnDaten.ARTEN[o.k].t == "n" and netz.has(id):
			var x := float(RegelnDaten.ARTEN[o.k].mw)
			wege.append({id = id, name = o.n, import = x, export = x})
			mw += x
	return {import_max = mw, export_max = mw, wege = wege, ausbau = {moeglich = false, grund = "", kosten = 0.0, import = 0.0, export = 0.0}}


## Preise des Tages je Stunde: {import, export}
static func preise(s: Dictionary) -> Dictionary:
	var imp: Array[float] = []
	var ex: Array[float] = []
	var q := RegelnDaten.jahreszeit(int(s.m))
	for h in 24:
		if kann("strom_jetzt"):
			var x: Dictionary = _ruf("strom_jetzt", [s, float(h) + 0.5])
			imp.append(float(x.preis_import))
			ex.append(float(x.preis_export))
		else:
			imp.append(RegelnNetz._import_preis(s, h, q, s.wx))
			ex.append(RegelnNetz._export_preis(s, h, q, s.wx))
	return {import = imp, export = ex}


## Je Jahr {jahr, import_mwh, export_mwh, kosten, erloes}
static func aussenhandel(s: Dictionary) -> Array:
	if kann("aussenhandel"):
		return _ruf("aussenhandel", [s])
	var je := {}
	for e: Dictionary in s.get("hist", []):
		@warning_ignore("integer_division")
		var j := int(e.m) / 12 + 1
		if not je.has(j):
			je[j] = {jahr = j, import_mwh = 0.0, export_mwh = 0.0, kosten = 0.0, erloes = 0.0}
		je[j].import_mwh += float(e.get("imp_mwh", 0.0))
		je[j].export_mwh += float(e.get("exp_mwh", 0.0))
		je[j].kosten += float((e.get("ausgaben", {}) as Dictionary).get("import", 0.0)) if e.get("ausgaben") is Dictionary else 0.0
		je[j].erloes += float((e.get("einnahmen", {}) as Dictionary).get("export", 0.0)) if e.get("einnahmen") is Dictionary else 0.0
	return je.values()


static func importvertraege(s: Dictionary) -> Array:
	return _ruf("importvertraege", [s]) if kann("importvertraege") else []


## Wer bei zu viel Strom zuerst heruntergefahren wird: erst nach Wunsch, dann die teuersten zuerst
static func abregelfolge(s: Dictionary) -> Array:
	var netz := _am_netz(s)
	var l: Array = []
	for id: String in s.sites:
		var o: Dictionary = s.sites[id]
		var t: Dictionary = RegelnDaten.ARTEN[o.k]
		if t.t == "g" and o.st == "ok" and netz.has(id) and not str(t.src) in SPEICHER:
			var k := RegelnDaten.brennstoff_kosten_je_mwh(s, o) + (RegelnR2.co2_kosten_je_mwh(s, o) if RegelnR2.ist_r2(s) else 0.0)
			l.append([["zuerst", "normal", "zuletzt"].find(o.get("abregeln", "normal")), -k, id])
	l.sort()
	return l.map(func(e: Array) -> String: return e[2])


# ---------- Orte ----------
static func ortsdaten(s: Dictionary, id: String, d: Dictionary) -> Dictionary:
	if kann("ortsdaten"):
		var x: Dictionary = _ruf("ortsdaten", [s, id])
		if not x.is_empty():
			return x
	var o: Dictionary = s.sites[id]
	var t: Dictionary = RegelnDaten.ARTEN[o.k]
	var aus := {groesse = 0, groesse_art = "", kurve = [], spitze = 0.0, spitze_stunde = 0, mwh_monat = 0.0}
	if t.t == "c":
		aus.kurve = d.cust[id].l if d.cust.has(id) else verbrauch(s, o, int(s.m))
		aus.merge(groesse(o), true)
		var e: Dictionary = R.ertrag(s, o, d) if d.cust.has(id) else {}
		aus.zahlt = float(e.get("einnahmen", 0.0))
		aus.preis = aus.zahlt * 1000.0 / float(e.mwh_monat) if float(e.get("mwh_monat", 0.0)) > 0.5 else preis(s, o)
	else:
		aus.kurve = d.gen.get(id, [])
		aus.hoechst = float(o.get("mw", t.get("mw", 0.0))) if float(o.get("mw", 0.0)) > 0.0 else float(t.get("mw", 0.0))
		if t.t == "g":
			var e: Dictionary = R.ertrag(s, o, d)
			var mwh := float(e.mwh_monat) / 1000.0
			var je := func(x: float) -> float: return x / mwh if mwh > 0.0005 else 0.0
			aus.kosten_mwh = {brennstoff = RegelnDaten.brennstoff_kosten_je_mwh(s, o), co2 = RegelnR2.co2_kosten_je_mwh(s, o) if RegelnR2.ist_r2(s) else 0.0, betrieb = je.call(float(e.unterhalt)), summe = float(e.kosten_je_mwh)}
	if not (aus.kurve as Array).is_empty():
		aus.spitze = (aus.kurve as Array).max()
		aus.spitze_stunde = (aus.kurve as Array).find(aus.spitze)
		aus.mwh_monat = summe((aus.kurve as Array).map(func(v: float) -> float: return maxf(0.0, v))) * 30.0
	return aus


## Einwohner oder Beschaeftigte, abgeleitet aus der Anschlussleistung
static func groesse(o: Dictionary) -> Dictionary:
	var wohnt: bool = RegelnDaten.ARTEN[o.k].g == "Wohnen"
	var n := float(o.get("mw", 0.0)) * (EINWOHNER_JE_MW if wohnt else float(BESCHAEFTIGTE_JE_MW.get(o.k, 25.0)))
	return {groesse = int(o.get("einwohner", o.get("beschaeftigte", snappedf(n, 10.0) if wohnt else roundf(n)))), groesse_art = "einwohner" if wohnt else "beschaeftigte"}


## Was der Kunde je MWh zahlt
static func preis(s: Dictionary, o: Dictionary) -> float:
	var p := float(o.get("pr", 0.0))
	return (p if p > 0.0 else float(RegelnDaten.ARTEN[o.k].pr)) * (RegelnR2.kundenpreis_faktor(s) if RegelnR2.ist_r2(s) else 1.0)


# ---------- Beim Rechnen im Hintergrund dabei ----------
static func berechne(s: Dictionary) -> Dictionary:
	var t := typtage(s)
	return {tage = t, reserve = reserve(s) if kann("reserve") else _reserve(s, t.wia), netz = netzanschluss(s), preise = preise(s)}

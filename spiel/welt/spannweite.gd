class_name Spannweite
extends RefCounted
## Wie viel Strom sicher, im Schnitt und hoechstens da ist und gebraucht wird, im Ganzen und je Ort.
## Liefern die Regeln `spannweite`, gilt das. Bis dahin aus deren Einzelteilen zusammengesetzt. Laeuft im Hintergrund.


static func berechne(k: Dictionary, schlimm: Dictionary) -> Dictionary:
	var regeln: Script = load("res://regeln/regeln.gd")
	for m: Dictionary in regeln.get_script_method_list():
		if m.name == "spannweite":
			return regeln.call("spannweite", k)
	var am_netz := {}
	for l: Dictionary in k.lines:
		if l.st != "bau":
			am_netz[l.a] = true
			am_netz[l.b] = true
	var orte: Array = []
	var werke := [0.0, 0.0, 0.0]
	var last: Array = []
	last.resize(96)
	last.fill(0.0)
	for id: String in k.sites:
		var o: Dictionary = k.sites[id]
		var t: Dictionary = RegelnDaten.ARTEN[o.k]
		if o.st != "ok":
			continue
		if t.t == "c":
			if not o.get("on", 0):
				continue
			var tief := INF
			var hoch := 0.0
			var alles := 0.0
			for q in 4:
				for h in 24:
					var v := RegelnDaten.bedarf(k, o, q * 3 + 1, h)
					last[q * 24 + h] += v
					tief = minf(tief, v)
					hoch = maxf(hoch, v)
					alles += v
			orte.append({id = id, art = "verbrauch", mindest = tief, schnitt = alles / 96.0, hoechst = hoch})
		elif t.t in ["g", "n"] and am_netz.has(id):
			var b := RegelnBilanz._erzeugung_beitrag(k, o.k, float(o.get("mw", 0.0)), float(o.get("q", 0.0)))
			for i in 3:
				werke[i] += b[i]
			orte.append({id = id, art = "erzeugung", mindest = b[0], schnitt = b[1], hoechst = b[2]})
	## Gesichert ist nur, was auch durchs Netz passt.
	var sicher := minf(werke[0], float(schlimm.get("gesichert", werke[0]))) if not schlimm.is_empty() else float(werke[0])
	var summe := 0.0
	for v: float in last:
		summe += v
	return {erzeugung = {sicher = sicher, schnitt = werke[1], hoechst = werke[2]}, verbrauch = {mindest = last.min(), schnitt = summe / 96.0, hoechst = last.max()}, orte = orte}


## Die naechsten Monate aus dem Wetterbericht mit dem, was dann fehlt: [{m, wind, sonne, hinweis, fehlt}]
static func wetter(k: Dictionary) -> Array:
	var aus: Array = []
	for w: Dictionary in load("res://regeln/regeln.gd").wetterbericht(k):
		var wind: Array[float] = []
		for i in 24:
			wind.append(clampf(float(w.wind_mittel) + 0.08 * sin(i / 4.0), 0.0, 1.0))
		var d := RegelnNetz.rechne_tag(k, int(w.m), {wind = wind, sun = float(w.sonne), cold = 1.0, calm = 1 if w.hinweis == "flaute" else 0, hitze = 1 if w.hinweis == "hitze" else 0})
		var fehlt := 0.0
		for h in 24:
			fehlt = maxf(fehlt, float(d.load[h]) - float(d.srv[h]))
		aus.append({m = int(w.m), wind = str(w.wind_tendenz), sonne = str(w.sonne_tendenz), hinweis = str(w.hinweis), fehlt = fehlt if fehlt > 0.05 else 0.0, last = (d.load as Array).max()})
	return aus

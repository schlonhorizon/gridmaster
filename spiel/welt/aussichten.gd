class_name Aussichten
extends RefCounted
## Der Wetterbericht der Regeln mit der Folge fuers eigene Netz. Laeuft im Hintergrund.


## Die naechsten Monate aus dem Wetterbericht mit dem, was dann fehlt: [{m, wind, sonne, hinweis, fehlt}]
static func berechne(k: Dictionary) -> Array:
	var aus: Array = []
	for w: Dictionary in RegelnIdeen.wetterbericht(k):
		var wind: Array[float] = []
		for i in 24:
			wind.append(clampf(float(w.wind_mittel) + 0.08 * sin(i / 4.0), 0.0, 1.0))
		var d := RegelnNetz.rechne_tag(k, int(w.m), {wind = wind, sun = float(w.sonne), cold = 1.0, calm = 1 if w.hinweis == "flaute" else 0, hitze = 1 if w.hinweis == "hitze" else 0})
		var fehlt := 0.0
		for h in 24:
			fehlt = maxf(fehlt, float(d.load[h]) - float(d.srv[h]))
		aus.append({m = int(w.m), wind = str(w.wind_tendenz), sonne = str(w.sonne_tendenz), hinweis = str(w.hinweis), fehlt = fehlt if fehlt > 0.05 else 0.0, last = (d.load as Array).max()})
	return aus

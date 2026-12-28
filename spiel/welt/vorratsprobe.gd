extends RefCounted
## Platzhalter fuer die Lagerregeln, nur zum Entwickeln der Oberflaeche. Laeuft allein mit der Umgebungsvariable
## GM_VORRATSPROBE und faellt weg, sobald agent/regeln die Schnittstelle liefert. Zaehlt fuer kein Ergebnis im Spiel.

const WEIT := 60.0
const LEUTE := {
	gas = [["nordgas", "Nordgas", 91.0, 30000.0, 0.97], ["alpin", "Alpin Energie", 84.0, 18000.0, 0.88], ["seetank", "Seetank", 79.0, 45000.0, 0.76]],
	steinkohle = [["bergmann", "Bergmann Kohle", 63.0, 40000.0, 0.95], ["ueberseekohle", "Überseekohle", 55.0, 60000.0, 0.8]],
	braunkohle = [["revier", "Revier Mitte", 44.0, 50000.0, 0.96]],
	oel = [["raffinerie", "Raffinerie Süd", 124.0, 20000.0, 0.94], ["tankhof", "Tankhof", 115.0, 9000.0, 0.82]],
}


static func _bedarf(id: String) -> float:
	var g: Array = Spiel.d.get("gen", {}).get(id, [])
	return Strombild.summe(g) * 30.0 if not g.is_empty() else float(Spiel.art(Spiel.ort(id)).get("mw", 0.0)) * 300.0


static func _roh(o: Dictionary) -> String:
	return str(o.get("roh", Brennstoff.fuehrt(o.k)[0]))


static func _nahe(roh: String, p: Vector2) -> Array:
	var l: Array = Brennstoff.werke(roh).filter(func(id: String) -> bool: return p.distance_to(Vector2(Spiel.ort(id).x, Spiel.ort(id).z)) <= WEIT)
	l.sort_custom(func(a: String, b: String) -> bool: return p.distance_to(Vector2(Spiel.ort(a).x, Spiel.ort(a).z)) < p.distance_to(Vector2(Spiel.ort(b).x, Spiel.ort(b).z)))
	return l


static func lager(s: Dictionary) -> Array:
	var aus: Array = []
	for id: String in s.sites:
		var o: Dictionary = s.sites[id]
		if not Brennstoff.ist_lager(o.k) or o.st != "ok":
			continue
		var roh := _roh(o)
		var p := Vector2(o.x, o.z)
		var kap := float(Spiel.arten[o.k].kap)
		var stand := float(o.get("stand", kap * 0.55))
		var ziele: Array = []
		var ab := 0.0
		for z: String in o.get("ziele", _nahe(roh, p)):
			var km := p.distance_to(Vector2(s.sites[z].x, s.sites[z].z))
			var m := _bedarf(z)
			ab += m
			ziele.append({id = z, menge = m, km = km, weg_eur = m * km * 0.14 * 0.001})
		var zu := ab * 0.6
		var rest := maxf(ab - zu, 0.01)
		aus.append({id = id, name = o.n, roh = roh, kap = kap, stand = stand, anteil = stand / kap, zugang = zu, abgang = ab, reicht_monate = minf(stand / maxf(ab, 0.01), 99.0),
			leer_im = int(s.m) + int(stand / rest) if ab > 0.0 and stand / rest < 24.0 else -1, ziele = ziele, bezug = o.get("bezug", [{art = "tagespreis", id = "", anteil = 1.0}]), fuellen = o.get("fuellen", {ziel = 0.9, ab = 4, bis = 10}), reichweite = WEIT})
	return aus


static func setze_lager(s: Dictionary, id: String, werte: Dictionary) -> String:
	(s.sites[id] as Dictionary).merge(werte, true)
	return ""


static func lager_vorschau(_s: Dictionary, k: String, x: float, z: float) -> Dictionary:
	var l: Array = []
	for r in Brennstoff.fuehrt(k):
		l.append_array(_nahe(r, Vector2(x, z)))
	var ab := 0.0
	for id: String in l:
		ab += _bedarf(id)
	return {ziele = l, km = 0.0, reicht_monate = float(Spiel.arten[k].kap) / maxf(ab, 0.01), spart_monat = ab * 0.008}


static func versorgung(s: Dictionary, id: String) -> Dictionary:
	var l := lager(s).filter(func(x: Dictionary) -> bool: return x.ziele.any(func(z: Dictionary) -> bool: return z.id == id))
	var b := _bedarf(id)
	return {roh = Brennstoff.brennstoff(Spiel.ort(id).k), lager = l.map(func(x: Dictionary) -> String: return x.id), bedarf = b, gedeckt = b if not l.is_empty() else 0.0, direkt = 0.0 if not l.is_empty() else b, reicht_monate = l.map(func(x: Dictionary) -> float: return x.reicht_monate).max() if not l.is_empty() else 0.3, grund = ""}


static func vorrat_verlauf(s: Dictionary, roh: String, id: String = "") -> Dictionary:
	var kap := 0.0
	var stand := 0.0
	var ab := 0.0
	for l: Dictionary in lager(s):
		if l.roh == roh and (id.is_empty() or l.id == id):
			kap += l.kap
			stand += l.stand
			ab += l.abgang * 0.4
	var gewesen: Array = []
	var voraus: Array = []
	for i in 12:
		gewesen.append(clampf(stand + kap * 0.22 * sin((i - 11) * 0.55), 0.0, kap))
		voraus.append(clampf(stand - ab * (i + 1), 0.0, kap))
	var leer := voraus.find(0.0)
	return {gewesen = gewesen, voraus = voraus, kap = kap, leer_im = int(s.m) + leer + 1 if leer >= 0 else -1}


static func lieferanten(s: Dictionary, roh: String) -> Array:
	return LEUTE[roh].map(func(e: Array) -> Dictionary: return {id = e[0], name = e[1], preis = e[2], menge_max = e[3], zuverlaessig = e[4], vertrag = s.get("probe_vertrag", {}).get(e[0], {}), grund = ""})


static func schliesse_liefervertrag(s: Dictionary, lieferant: String, roh: String, menge: float) -> String:
	s.get_or_add("probe_vertrag", {})[lieferant] = {id = lieferant, menge = menge, roh = roh, rest_monate = 12}
	return ""


static func kuendige_liefervertrag(s: Dictionary, id: String) -> String:
	s.get("probe_vertrag", {}).erase(id)
	return ""

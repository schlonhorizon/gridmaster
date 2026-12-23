# Runde 4 Abschnitt 2: Einheitliche Auftragsliste (auftraege, nimm_an, lehne_ab) und ruhigeres Tempo.
# Vereint Bauplatz-Anfragen (ask), Anschluss-Auftraege (wartende/angenommene Orte) und Buergermeister-Wuensche.
class_name RegelnAuftraege
extends RefCounted

const ARCHIV_LIMIT: int = 8


static func bauplatz_frist(s: Dictionary) -> int:
	if not RegelnR2.ist_r2(s):
		return 3
	match String(s.get("schwierigkeit", "normal")):
		"entspannt":
			return 15
		"hart":
			return 9
		_:
			return 12


static func anschluss_frist(s: Dictionary) -> int:
	if not RegelnR2.ist_r2(s):
		return 10
	match String(s.get("schwierigkeit", "normal")):
		"entspannt":
			return 28
		"hart":
			return 18
		_:
			return 24


static func anfrage_abstand(s: Dictionary) -> int:
	if not RegelnR2.ist_r2(s):
		return 3
	match String(s.get("schwierigkeit", "normal")):
		"entspannt":
			return 9
		"hart":
			return 8
		_:
			return 8


static func _archiv_anhaengen(s: Dictionary, eintrag: Dictionary) -> void:
	if not RegelnR2.ist_r2(s):
		return
	if not s.has("auftraege_archiv") or not (s["auftraege_archiv"] is Array):
		s["auftraege_archiv"] = []
	var arch: Array = s["auftraege_archiv"]
	arch.append(eintrag)
	while arch.size() > ARCHIV_LIMIT:
		arch.remove_at(0)


static func vermerke_anschluss(s: Dictionary, o: Dictionary, geschafft: bool) -> void:
	if not RegelnR2.ist_r2(s):
		return
	_archiv_anhaengen(s, {
		"id": "anschluss_%s" % String(o["id"]),
		"art": "anschluss",
		"ort": String(o["id"]),
		"k": String(o["k"]),
		"name": String(o.get("n", o["id"])),
		"status": "geschafft" if geschafft else "verpasst",
		"fortschritt": 1.0 if geschafft else 0.0,
		"ziel": 1.0,
		"bis": int(o.get("due", 0)),
		"belohnung": float(o.get("b", 0.0)),
		"folge": 0.0 if geschafft else 150.0,
	})


static func vermerke_wunsch(s: Dictionary, w: Dictionary, geschafft: bool) -> void:
	if not RegelnR2.ist_r2(s):
		return
	_archiv_anhaengen(s, {
		"id": String(w["id"]),
		"art": "wunsch",
		"ort": String(w.get("ort", "")),
		"k": String(w.get("art", "")),
		"name": String(w.get("ort_name", w.get("ort", ""))),
		"status": "geschafft" if geschafft else "verpasst",
		"fortschritt": float(w.get("ziel", 1)) if geschafft else float(w.get("fortschritt", 0)),
		"ziel": float(w.get("ziel", 1)),
		"bis": int(w.get("bis", 0)),
		"belohnung": float(w.get("belohnung", 0.0)),
		"folge": 0.0 if geschafft else float(w.get("folge", 0.0)),
	})


static func offene_anzahl(s: Dictionary) -> int:
	var n: int = 0
	for a: Dictionary in auftraege(s):
		var st: String = String(a["status"])
		if st == "neu" or st == "laeuft":
			n += 1
	return n


static func auftraege(s: Dictionary) -> Array[Dictionary]:
	var erg: Array[Dictionary] = []
	var sm: int = int(s.get("m", 0))
	var own: Array = s.get("own", [])
	var sites: Dictionary = s.get("sites", {})

	# 1. Offene Bauplatz-Anfragen (s["ask"])
	for q: Dictionary in s.get("ask", []):
		var spots: Array = q.get("spots", [])
		var bel: float = float((spots[0] as Dictionary).get("b", 0.0)) if not spots.is_empty() else 0.0
		erg.append({
			"id": String(q["id"]),
			"art": "bauplatz",
			"ort": "",
			"k": String(q["k"]),
			"modell": String(q.get("modell", q["k"])),
			"name": String(q.get("n", q["id"])),
			"status": "neu",
			"fortschritt": 0.0,
			"ziel": 1.0,
			"bis": int(q.get("until", sm + bauplatz_frist(s))),
			"belohnung": bel,
			"folge": 0.0,
		})

	# 2. Anschluss-Auftraege (angenommene Bauplaetze mit Frist + wartende Kunden auf eigenen Feldern)
	for id: String in sites:
		var o: Dictionary = sites[id]
		var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
		var tt: String = String(t["t"])
		var due: int = int(o.get("due", 0))
		if due > 0 and (tt == "c" or bool(t.get("priv", 0))):
			if tt == "c" and bool(o.get("on", 0)):
				continue
			erg.append({
				"id": "anschluss_%s" % id,
				"art": "anschluss",
				"ort": id,
				"k": String(o["k"]),
				"modell": String(o.get("modell", RegelnDaten.ARTEN[o["k"]].get("modell", o["k"]))),
				"name": String(o.get("n", id)),
				"status": "laeuft",
				"fortschritt": 0.0,
				"ziel": 1.0,
				"bis": due,
				"belohnung": float(o.get("b", 0.0)),
				"folge": 150.0,
			})
		elif tt == "c" and not bool(o.get("on", 0)) and own.has(o["f"]) and int(o.get("m", 0)) <= sm and not bool(o.get("auftrag_abgelehnt", 0)):
			erg.append({
				"id": "anschluss_%s" % id,
				"art": "anschluss",
				"ort": id,
				"k": String(o["k"]),
				"modell": String(o.get("modell", RegelnDaten.ARTEN[o["k"]].get("modell", o["k"]))),
				"name": String(o.get("n", id)),
				"status": "neu",
				"fortschritt": 0.0,
				"ziel": 1.0,
				"bis": 0,
				"belohnung": float(o.get("b", 0.0)),
				"folge": 0.0,
			})

	# 3. Buergermeister-Wunsch (s["wunsch"])
	var w_var: Variant = s.get("wunsch", null)
	if w_var is Dictionary and not (w_var as Dictionary).is_empty():
		var w: Dictionary = w_var
		var wst: String = String(w.get("status", "laeuft"))
		if wst != "abgelehnt":
			erg.append({
				"id": String(w["id"]),
				"art": "wunsch",
				"ort": String(w.get("ort", "")),
				"k": String(w.get("art", "")),
				"name": String(w.get("ort_name", w.get("ort", ""))),
				"status": wst,
				"fortschritt": float(w.get("fortschritt", 0)),
				"ziel": float(w.get("ziel", 1)),
				"bis": int(w.get("bis", 0)),
				"belohnung": float(w.get("belohnung", 0.0)),
				"folge": float(w.get("folge", 0.0)) if wst == "laeuft" else 0.0,
			})

	# 4. Archivierte (geschafft / verpasst)
	for arch_e: Variant in s.get("auftraege_archiv", []):
		if arch_e is Dictionary:
			erg.append((arch_e as Dictionary).duplicate(true))

	return erg


static func nimm_an(s: Dictionary, id: String) -> bool:
	if bool(s.get("over", 0)):
		return false
	# 1. Bauplatz-Anfrage -> nimmt ersten freien Platz an
	for q: Dictionary in s.get("ask", []):
		if String(q["id"]) == id:
			return not RegelnBauen.antworte(s, id, 0).is_empty()

	# 2. Wartender Anschluss-Auftrag -> Versprechen mit Frist (24 Monate auf Normal) und +20 % Bonus
	var ort_id: String = id.substr(10) if id.begins_with("anschluss_") else id
	var sites: Dictionary = s.get("sites", {})
	if sites.has(ort_id):
		var o: Dictionary = sites[ort_id]
		var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
		if String(t["t"]) == "c" and not bool(o.get("on", 0)) and (s["own"] as Array).has(o["f"]) and int(o.get("due", 0)) == 0:
			o["auftrag_angenommen"] = 1
			o.erase("auftrag_abgelehnt")
			o["due"] = int(s["m"]) + anschluss_frist(s)
			var alt_b: float = float(o.get("b", 200.0))
			if alt_b <= 0.0:
				alt_b = 200.0
			o["b"] = float(RegelnLand.js_round(alt_b * 1.2 / 10.0) * 10)
			return true

	# 3. Buergermeister-Wunsch annehmen -> wird verbindliches Versprechen mit langer Frist (3-5 Jahre)
	var w_var: Variant = s.get("wunsch", null)
	if w_var is Dictionary and String((w_var as Dictionary).get("id", "")) == id:
		var w: Dictionary = w_var
		if String(w.get("status", "neu")) == "neu":
			w["status"] = "laeuft"
			var dauer: int = int(w.get("laufzeit", 36))
			w["bis"] = int(s["m"]) + dauer
			w["folge"] = 150.0
			return true

	return false


static func lehne_ab(s: Dictionary, id: String) -> bool:
	# Ablehnen kostet nichts und hat keine Folge; laufende Versprechen koennen nicht gratis storniert werden.
	for q: Dictionary in s.get("ask", []):
		if String(q["id"]) == id:
			RegelnBauen.antworte(s, id, -1)
			return true

	var ort_id: String = id.substr(10) if id.begins_with("anschluss_") else id
	var sites: Dictionary = s.get("sites", {})
	if sites.has(ort_id):
		var o: Dictionary = sites[ort_id]
		if int(o.get("due", 0)) == 0 and not bool(o.get("on", 0)):
			o["auftrag_abgelehnt"] = 1
			return true

	var w_var: Variant = s.get("wunsch", null)
	if w_var is Dictionary and String((w_var as Dictionary).get("id", "")) == id:
		var w: Dictionary = w_var
		if String(w.get("status", "neu")) == "neu":
			s["wunsch"] = null
			return true

	return false


static func staffele_feld_kunden(s: Dictionary, f: String) -> void:
	# Neue Orte in einem frisch gekauften Feld melden sich nacheinander statt alle auf einmal (nur R2).
	if not RegelnR2.ist_r2(s):
		return
	var sm: int = int(s["m"])
	var neue: Array = []
	var sites: Dictionary = s["sites"]
	for id: String in sites:
		var o: Dictionary = sites[id]
		if String(o["f"]) == f and String(RegelnDaten.ARTEN[o["k"]]["t"]) == "c" and not bool(o.get("on", 0)):
			neue.append(o)
	neue.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.get("mw", 0.0)) < float(b.get("mw", 0.0)))
	for idx: int in range(neue.size()):
		var o: Dictionary = neue[idx]
		var ziel_m: int = sm + idx * 4
		if int(o.get("m", 0)) < ziel_m:
			o["m"] = ziel_m

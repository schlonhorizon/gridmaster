class_name Auftragsblatt
extends VBoxContainer
## Einzelheiten zu einem Auftrag: was verlangt wird, wie weit man ist, was es bringt und was hilft.
## Dasselbe Blatt steht neben der Liste links und auf der Seite Auftraege.

## was: "ort", "bauen", "seite", "anfrage" oder "zu"
signal mach(was: String, wert: Variant)

const BREIT := 354.0


func _init() -> void:
	add_theme_constant_override("separation", 5)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


# ---------- Nachschlagen ----------
static func alle() -> Array:
	return Spiel.R.auftraege(Spiel.s)


static func suche(id: String) -> Dictionary:
	for a: Dictionary in alle():
		if a.id == id:
			return a
	return {}


static func offen(a: Dictionary) -> bool:
	return a.status in ["neu", "laeuft"]


static func im_bau(id: String) -> bool:
	return Spiel.leitungen_von(id).any(func(l: Dictionary) -> bool: return l.st == "bau")


static func titel(a: Dictionary) -> String:
	return Texte.t("auftrag." + ("wunsch_" + str(a.k) if a.art == "wunsch" else str(a.art)), [a.name])


## Eine Zeile darunter: was noch fehlt oder verlangt wird
static func unter(a: Dictionary) -> String:
	match str(a.art):
		"wunsch":
			return Texte.t("wunsch." + str(a.k), [int(a.ziel)])
		"bauplatz":
			return Texte.t("auftrag.bauplatz_text")
	if not offen(a):
		return ""
	var w := Spiel.ort(a.ort)
	if w.is_empty():
		return ""
	if im_bau(a.ort):
		var rest := 0
		for l: Dictionary in Spiel.leitungen_von(a.ort):
			var p := Spiel.auftrag("line", int(l.id))
			if not p.is_empty():
				rest = maxi(rest, ceili(float(p.get("left", 0.0))))
		return Texte.t("auftrag.im_bau", [Texte.monate(rest)]) if rest > 0 else Texte.t("auftrag.im_bau_kurz")
	return leitungstext(a.ort)


## Eine Leitung allein reicht nicht, am anderen Ende muss irgendwo ein Kraftwerk oder der Netzanschluss haengen.
static func leitungstext(id: String) -> String:
	if Spiel.leitungen_von(id).is_empty():
		return Texte.t("auftrag.leitung_fehlt")
	return Texte.t("auftrag.leitung_da" if Spiel.am_kraftwerk(id) else "auftrag.leitung_insel")


static func symbol(a: Dictionary) -> String:
	if a.art == "wunsch":
		return {gruen_anteil = "blatt", leitung_sturm = "sturm"}.get(a.k, "strom")
	if a.art == "bauplatz":
		return "brief"
	return "stecker"


static func rest(a: Dictionary) -> String:
	if int(a.bis) <= 0:
		return ""
	var n := maxi(0, int(a.bis) - int(Spiel.s.m))
	@warning_ignore("integer_division")
	return Texte.t("auftrag.jahre", [n / 12]) if n >= 24 else Texte.t("auftrag.mon", [n])


static func eilig(a: Dictionary) -> bool:
	return int(a.bis) > 0 and int(a.bis) - int(Spiel.s.m) <= 3


static func datum(m: int) -> String:
	@warning_ignore("integer_division")
	return Texte.t("auftrag.datum", [Texte.monat(m), m / 12 + 1])


static func anteil(a: Dictionary) -> float:
	return clampf(erreicht(a) / maxf(0.001, float(a.ziel)), 0.0, 1.0)


## Der guenstigste Anschluss ans Netz: {von, preis, grund, v} oder leer, wenn nichts in Reichweite ist.
static func anschluss(id: String) -> Dictionary:
	var w := Spiel.ort(id)
	var netz: Dictionary = RegelnNetz.erreichbar(Spiel.s)
	var nah: Array = []
	for x: String in Spiel.s.sites:
		var o := Spiel.ort(x)
		if x != id and Spiel.meins(o) and (Spiel.art(w).lv as Array).any(func(v: int) -> bool: return netz.has("%s%d" % [x, v])):
			nah.append([Vector2(o.x - w.x, o.z - w.z).length(), x])
	nah.sort()
	var best := {}
	for e: Array in nah.slice(0, 5):
		var p := Spiel.plane(e[1], id)
		var g := str(p.get("e", "grund.zu_weit"))
		if not g in ["", "grund.kein_geld"] or not p.has("c"):
			continue
		if best.is_empty() or float(p.c) < float(best.preis):
			best = {von = e[1], preis = float(p.c), grund = g, v = int(p.v)}
	return best


# ---------- Aufbau ----------
## mit_kopf: Name und Untertitel ueber dem Blatt
func setze(a: Dictionary, mit_kopf: bool = true) -> void:
	Stil.leere(self)
	if mit_kopf:
		add_child(Stil.text(titel(a), "Titel"))
		if unter(a) and a.k != "leitung_sturm":
			add_child(Stil.text(unter(a), "Leise", Color.TRANSPARENT, BREIT))
	if a.status in ["geschafft", "verpasst"]:
		_zeile("auftrag.praemie", Texte.geld(a.belohnung), Werte.GUT if a.status == "geschafft" else Werte.LEISE)
		if a.status == "verpasst" and float(a.folge) > 0.0:
			_zeile("auftrag.strafe", Texte.geld(a.folge), Werte.ROT)
		return
	match str(a.art):
		"wunsch":
			_wunsch(a)
		"anschluss":
			_anschluss(a)
		"bauplatz":
			_bauplatz(a)


func _zeile(k: String, wert: Variant, ton: Color = Werte.TEXT, tipp: Variant = "") -> void:
	add_child(Zeile.neu(Texte.t(k), wert, ton, tipp))


func _frist(a: Dictionary) -> void:
	if a.status == "laeuft":
		if int(a.bis) > 0:
			_zeile("auftrag.frist", datum(int(a.bis)), Werte.WARN if eilig(a) else Werte.TEXT, Texte.monate(maxi(0, int(a.bis) - int(Spiel.s.m))))
	elif int(a.bis) > 0:
		_zeile("auftrag.antwort", datum(int(a.bis)))


func _knoepfe(liste: Array) -> void:
	var r := MarginContainer.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_constant_override("margin_top", 8)
	var h := Stil.reihe(8)
	for e: Array in liste:
		var b := Stil.knopf(e[0], e[1], "KnopfHaupt" if e.size() > 3 and e[3] else "")
		b.disabled = not (e[2] as String).is_empty()
		if e[2]:
			Tipp.an(b, Texte.grund(e[2]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b)
	r.add_child(h)
	add_child(r)


## Zusagen und Ablehnen fuer alles, was noch offen ist
func _antwort(a: Dictionary, frist: String) -> void:
	_zeile("auftrag.bei_zusage", frist)
	_knoepfe([[Texte.t("knopf.absagen"), func() -> void:
		Spiel.lehne_ab(a.id), ""], [Texte.t("knopf.zusagen"), func() -> void: Spiel.nimm_an(a.id), "", true]])


func _anschluss(a: Dictionary) -> void:
	var w := Spiel.ort(a.ort)
	var kunde: bool = Spiel.art(w).t == "c"
	if kunde:
		_zeile("ort.braucht", Texte.mw_rund(Spiel.R.spitze(w)))
		var v := Spiel.erwartet(w)
		_zeile("ort.im_monat", Texte.t("ort.etwa", [Texte.geld(v)]), Werte.GUT if v >= 0.0 else Werte.ROT)
	if float(a.belohnung) > 0.0:
		_zeile("auftrag.praemie", Texte.geld(Spiel.praemie(w)), Werte.GUT)
	_frist(a)
	if a.status == "laeuft" and float(a.folge) > 0.0:
		_zeile("auftrag.strafe_droht", Texte.geld(a.folge))
	if a.status == "neu":
		_antwort(a, Texte.t("auftrag.zusage_anschluss", [Texte.monate(RegelnAuftraege.anschluss_frist(Spiel.s))]))
		return
	var zeigen := [Texte.t("knopf.zeigen"), func() -> void: mach.emit("ort", a.ort), ""]
	if im_bau(a.ort) or not Spiel.leitungen_von(a.ort).is_empty():
		_knoepfe([zeigen])
		return
	var n := anschluss(a.ort)
	if n.is_empty():
		_zeile("auftrag.umspannwerk", Texte.t("auftrag.keins"), Werte.WARN)
		_knoepfe([[Texte.t("auftrag.uw_bauen"), func() -> void:
			mach.emit("ort", a.ort)
			mach.emit("bauen", "uw"), "", true], zeigen])
		return
	_zeile("auftrag.leitung_ab", Spiel.ort(n.von).n)
	_knoepfe([[Texte.t("knopf.mit_preis", [Texte.t("auftrag.anschliessen"), Texte.geld(n.preis)]), func() -> void:
		mach.emit("ort", a.ort)
		Spiel.baue_leitung(n.von, a.ort), n.grund, true], zeigen])


## Beim Oekostrom rechnen die Regeln erst zum Monatsende neu. Hier zaehlt der Anteil von heute, wie im Fenster des Orts.
static func erreicht(a: Dictionary) -> float:
	if a.get("k", "") == "gruen_anteil":
		var o: Dictionary = (Spiel.R.gruenstrom(Spiel.s).get("orte", {}) as Dictionary).get(a.ort, {})
		if not o.is_empty():
			return roundf(float(o.anteil) * 100.0)
	return float(a.fortschritt)


func _wunsch(a: Dictionary) -> void:
	if float(a.ziel) > 1.0:
		add_child(Zielbalken.neu(erreicht(a), float(a.ziel), a.k == "gruen_anteil"))
	var taten: Array = []
	if a.k == "gruen_anteil":
		var g: Dictionary = RegelnOekostrom.berechne(Spiel.s, Spiel.d)
		var o: Dictionary = g.orte.get(a.ort, {})
		if not o.is_empty():
			var fehlt := float(o.braucht) * float(a.ziel) / 100.0 - float(o.bekommt)
			_zeile("auftrag.oeko_jetzt", Texte.t("auftrag.im_monat", [Texte.tausend(float(o.bekommt))]))
			if fehlt > 0.5:
				_zeile("auftrag.es_fehlen", Texte.t("auftrag.im_monat", [Texte.tausend(fehlt)]), Werte.WARN)
		var je := _windpark()
		if je > 0.0:
			_zeile("auftrag.windpark", Texte.tausend(je))
		taten = [[Texte.t("auftrag.wind_bauen"), func() -> void: mach.emit("bauen", "windpark"), "", true], [Texte.t("auftrag.verteilen"), func() -> void: mach.emit("seite", "umwelt"), ""]]
	elif a.k == "leitung_sturm":
		_sturmleitungen(a)
	else:
		taten = [[Texte.t("knopf.zeigen"), func() -> void: mach.emit("ort", a.ort), ""]]
	_zeile("auftrag.praemie", Texte.geld(a.belohnung), Werte.GUT)
	_frist(a)
	if a.status == "neu":
		_antwort(a, Texte.t("auftrag.zusage_wunsch", [Texte.monate(int(Spiel.s.wunsch.get("laufzeit", 36)))]))
	else:
		if float(a.folge) > 0.0:
			_zeile("auftrag.strafe_droht", Texte.geld(a.folge))
		if not taten.is_empty():
			_knoepfe(taten)


## Welche Leitungen gemeint sind. Klick fuehrt zur Leitung, verstaerkt wird dort.
static func gemeinte(a: Dictionary) -> Array:
	var ids: Array = a.get("leitungen", [])
	return Spiel.leitungen_von(a.ort).filter(func(l: Dictionary) -> bool: return ids.is_empty() or ids.any(func(i: Variant) -> bool: return int(i) == int(l.id)))


func _sturmleitungen(a: Dictionary) -> void:
	var alle_ := gemeinte(a)
	var fertig := alle_.filter(func(l: Dictionary) -> bool: return bool(l.get("verstaerkt", 0))).size()
	add_child(Stil.text(Texte.t("auftrag.sturm_erfuellt") if fertig >= int(a.ziel) else Texte.t("auftrag.sturm_eine" if int(a.ziel) <= 1 else "auftrag.sturm_mehrere", [int(a.ziel), Spiel.ort(a.ort).get("n", "")]), "Leise", Werte.GUT if fertig >= int(a.ziel) else Color.TRANSPARENT, BREIT))
	for l: Dictionary in alle_:
		var id := int(l.id)
		var fest: bool = bool(l.get("verstaerkt", 0))
		var rechts := Texte.t("ort.sturmfest") if fest else Texte.t("auftrag.im_bau_kurz") if l.st == "bau" else Texte.geld(Spiel.R.verstaerken_kosten(Spiel.s, l))
		add_child(Klickzeile.neu(Merkzettel.name_linie(l), rechts, func() -> void: mach.emit("linie", id), Werte.GUT if fest else Werte.TEXT, "haken" if fest else "mast", Werte.GUT if fest else Werte.LEISE))


func _bauplatz(a: Dictionary) -> void:
	var q := Anfragefenster.frage(a.id)
	if q.is_empty():
		return
	## Am Winterabend braucht ein Ort mehr als an einem gewoehnlichen Tag. Daran haengt, ob die Reserve reicht.
	var kunde: bool = Spiel.arten[q.k].t == "c"
	_zeile("ort.braucht" if kunde else "ort.leistung", Texte.mw(Spiel.R.spitze(q)) if kunde else Texte.mw_rund(q.mw))
	_zeile("auftrag.plaetze", str((q.spots as Array).size()))
	if float(a.belohnung) > 0.0:
		_zeile("auftrag.praemie", Texte.geld(Spiel.praemie(q.spots[0])), Werte.GUT)
	_frist(a)
	_knoepfe([[Texte.t("auftrag.plaetze_ansehen"), func() -> void: mach.emit("anfrage", a.id), "", true], [Texte.t("knopf.absagen"), func() -> void: Spiel.lehne_ab(a.id), ""]])


## Was ein eigener kleiner Windpark zurzeit im Monat liefert, 0 ohne Windpark
static func _windpark() -> float:
	var summe := 0.0
	var n := 0
	for id: String in Spiel.s.sites:
		var w := Spiel.ort(id)
		if w.k in ["wind", "windpark"] and Spiel.d.get("gen", {}).has(id):
			summe += float(Spiel.ertrag(w).get("mwh_monat", 0.0))
			n += 1
	return summe / n if n > 0 else 0.0


## Balken mit Stand und Zielmarke
class Zielbalken:
	extends Control
	var _wert := 0.0
	var _ziel := 1.0
	var _prozent := false

	static func neu(wert: float, ziel: float, prozent: bool) -> Zielbalken:
		var z := Zielbalken.new()
		z._wert = wert
		z._ziel = ziel
		z._prozent = prozent
		z.custom_minimum_size = Vector2(0, 46)
		z.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return z

	func _draw() -> void:
		var ganz := 100.0 if _prozent else _ziel
		var r := Rect2(0, 10, size.x, 12)
		draw_style_box(Stil.flaeche(Werte.INNEN, 3.0), r)
		var x := size.x * clampf(_wert / ganz, 0.0, 1.0)
		if x > 1.0:
			draw_style_box(Stil.flaeche(Werte.QUELLE.wind, 3.0), Rect2(0, 10, maxf(4.0, x), 12))
		var t := Texte.t("auftrag.prozent" if _prozent else "auftrag.zahl", [int(_wert)])
		var tz := Texte.t("auftrag.prozent" if _prozent else "auftrag.monate_ziel", [int(_ziel)])
		var bz := Stil.schrift(Werte.FETT).get_string_size(tz, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.NORMAL).x
		var bt := Stil.schrift(Werte.FETT).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.NORMAL).x
		var xz := size.x * _ziel / ganz
		if _prozent:
			draw_rect(Rect2(xz - 1.5, 5, 3, 22), Werte.STROM)
		var sz := clampf(xz - bz * 0.5, 0.0, size.x - bz)
		Stil.schreibe(self, tz, Vector2(sz, 42), Werte.NORMAL, Werte.FETT, Werte.STROM if _prozent else Werte.LEISE)
		var st := clampf(x - bt * 0.5, 0.0, size.x - bt)
		## Liegen beide Zahlen aufeinander, rueckt der Stand zur Seite.
		if st + bt > sz - 8.0 and st < sz + bz + 8.0:
			st = sz - bt - 10.0 if x < xz else sz + bz + 10.0
		Stil.schreibe(self, t, Vector2(st, 42), Werte.NORMAL, Werte.FETT)

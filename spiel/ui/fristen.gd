class_name Fristen
extends Control
## Oben in der Mitte: alles mit Ablaufdatum. Sturm, Anfragen, zugesagte Anschluesse und ein Zeichen fuer wartende Kunden.

signal anfrage_auf(id: String)

const HOECHSTENS := 5
const ABSTAND := 20.0
const JE_REIHE := 7
## So viele Monate hat eine Anfrage, bis der Ring leer ist.
const ANFRAGE_MONATE := 3.0

var bed: Bedienung
var _alle := false
var _muster := ""
var _da: Array[Fristsymbol] = []
var _sturm := Sturmkarte.new()
var _sturm_bei: Fristsymbol
var _kunde := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sturm.bed = bed
	add_child(_sturm)
	Spiel.stand_neu.connect(frische_auf)
	Spiel.rechnung_neu.connect(frische_auf)
	frische_auf()


## Kunden, die ans Netz wollen, aber Zeit haben.
static func wartende() -> Array:
	var l: Array = []
	for id: String in Spiel.s.sites:
		var w := Spiel.ort(id)
		if Spiel.wartet(w) and int(w.get("due", 0)) == 0 and not _im_bau(id):
			l.append(id)
	return l


static func _im_bau(id: String) -> bool:
	return Spiel.leitungen_von(id).any(func(l: Dictionary) -> bool: return l.st == "bau")


func _sammle() -> Array:
	var liste: Array = []
	var st: Dictionary = Spiel.R.sturm_vorlauf(Spiel.s)
	if st.aktiv and Spiel.s.get("hit") == null and not (st.sturm_jetzt and Spiel.zeit > 16.5):
		var tage := maxi(1, roundi((16.0 - Spiel.zeit) / 24.0 * 30.0))
		liste.append({art = "sturm", rest = -1, text = Texte.monate(int(st.monate)) if int(st.monate) > 0 else Texte.t("frist.tag_1" if tage == 1 else "frist.tag_n", [tage]), anteil = (float(st.monate) + 0.5) / 2.5, eilig = true})
	for q: Dictionary in Spiel.s.ask:
		var r := int(q.until) - int(Spiel.s.m)
		liste.append({art = "anfrage", id = q.id, k = q.k, n = q.n, rest = r, text = Texte.monate(r), anteil = r / ANFRAGE_MONATE, eilig = r <= 1})
	for id: String in Spiel.s.sites:
		var w := Spiel.ort(id)
		var due := int(w.get("due", 0))
		if due > 0 and Spiel.wartet(w) and not _im_bau(id):
			var r := due - int(Spiel.s.m)
			liste.append({art = "ort", id = id, k = w.k, n = w.n, rest = r, text = Texte.monate(r), anteil = r / 10.0, eilig = r <= 3})
	var wu: Dictionary = Spiel.R.buergermeister_wunsch(Spiel.s)
	if not wu.is_empty():
		var r := maxi(0, int(wu.bis) - int(Spiel.s.m))
		liste.append({art = "wunsch", w = wu.duplicate(), rest = r, text = Texte.monate(r), anteil = r / 10.0, eilig = false})
	liste.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.rest < b.rest)
	var warten := wartende()
	if not warten.is_empty():
		liste.append({art = "kunden", ids = warten, rest = 99, text = "", anteil = 0.0, eilig = false})
	return liste


func frische_auf() -> void:
	var liste := _sammle()
	var muster := str(liste) + str(Modellbilder.anzahl()) + str(_alle)
	if muster == _muster:
		return
	_muster = muster
	for f in _da:
		f.queue_free()
	_da.clear()
	_sturm_bei = null
	var mehr := 0
	if liste.size() > HOECHSTENS and not _alle:
		## Das Zeichen fuer wartende Kunden bleibt sichtbar, gekuerzt wird davor.
		var letzte: Array = [liste.pop_back()] if liste[-1].art == "kunden" else []
		var platz := HOECHSTENS - letzte.size()
		mehr = liste.size() - platz
		liste = liste.slice(0, platz) + letzte
	for e: Dictionary in liste:
		_da.append(_symbol(e))
	if mehr > 0 or _alle and liste.size() > HOECHSTENS:
		var f := Fristsymbol.neu(Texte.t("frist.mehr" if mehr > 0 else "frist.weniger"), func() -> void:
			_alle = not _alle
			frische_auf())
		f.symbol = "plus" if mehr > 0 else "hoch"
		f.anteil = 0.0
		f.rest = Texte.t("frist.plus", [mehr]) if mehr > 0 else ""
		_da.append(f)
	else:
		_alle = false
	for f in _da:
		add_child(f)
		f._auf = 0.8
	move_child(_sturm, -1)
	if _sturm_bei == null:
		_sturm.zu()
	_stelle()


func _symbol(e: Dictionary) -> Fristsymbol:
	var f: Fristsymbol
	match str(e.art):
		"sturm":
			f = Fristsymbol.neu(func() -> Variant: return "" if _sturm.visible else [[Texte.t("frist.sturm"), "Fett"], [Texte.t("frist.sturm_in", [e.text]), "Klein"]], func() -> void: _sturm.schalte())
			f.symbol = "sturm"
			_sturm_bei = f
		"kunden":
			f = Fristsymbol.neu(_tipp_kunden.bind(e.ids), func() -> void:
				_kunde = (_kunde + 1) % (e.ids as Array).size()
				bed.zeige("ort", e.ids[_kunde]))
			f.symbol = "stecker"
			f.zahl = str((e.ids as Array).size())
		"wunsch":
			f = Fristsymbol.neu([[Texte.t("wunsch.kopf", [e.w.ort_name]), "Fett"], [wunsch_text(e.w), "Klein"]] + ([[wunsch_stand(e.w), "Klein", Werte.STROM]] if int(e.w.ziel) > 1 else []) + [[Texte.t("wunsch.praemie", [Texte.geld(e.w.belohnung)]), "Klein"], [Texte.t("wunsch.frist", [e.text]), "Klein"]], func() -> void: bed.zeige("ort", e.w.ort))
			f.symbol = "stern"
		"anfrage":
			f = Fristsymbol.neu([[e.n, "Fett"], [Texte.t("frist.anfrage", [e.text]), "Klein"]], func() -> void: anfrage_auf.emit(e.id))
		_:
			f = Fristsymbol.neu([[e.n, "Fett"], [Texte.t("frist.anschluss", [e.text]), "Klein"]], func() -> void: bed.zeige("ort", e.id))
	if e.has("k"):
		f.bild = Modellbilder.bild(e.k)
	f.rest = e.text
	f.anteil = e.anteil
	f.dringend = e.eilig
	return f


static func wunsch_text(w: Dictionary) -> String:
	return Texte.t("wunsch." + str(w.art), [int(w.ziel)])


static func wunsch_stand(w: Dictionary) -> String:
	return Texte.t("wunsch.stand_prozent" if w.art == "gruen_anteil" else "wunsch.stand", [int(w.fortschritt), int(w.ziel)])


func _tipp_kunden(ids: Array) -> Variant:
	var z: Array = [[Texte.t("frist.kunden_1" if ids.size() == 1 else "frist.kunden_n", [ids.size()]), "Fett"]]
	for id: String in ids.slice(0, 5):
		if Spiel.s.sites.has(id):
			z.append([Texte.t("leitung.plan2", [Spiel.ort(id).n, Texte.mw_rund(Spiel.R.spitze(Spiel.ort(id)))]), "Klein"])
	if ids.size() > 5:
		z.append([Texte.t("problem.weitere", [ids.size() - 5]), "Klein"])
	return z


func _stelle() -> void:
	var n := _da.size()
	for i in n:
		@warning_ignore("integer_division")
		var zeile := i / JE_REIHE
		var in_zeile := mini(JE_REIHE, n - zeile * JE_REIHE)
		var b := in_zeile * Fristsymbol.GROSS.x + (in_zeile - 1) * ABSTAND
		_da[i].size = Fristsymbol.GROSS
		_da[i].position = Vector2(roundf(size.x * 0.5 - b * 0.5 + (i % JE_REIHE) * (Fristsymbol.GROSS.x + ABSTAND)), 16.0 + zeile * 108.0)


func _process(_dt: float) -> void:
	_stelle()
	if _sturm.visible and _sturm_bei:
		_sturm.stelle(_sturm_bei.position + Vector2(39, 40), 54.0, [Rect2(0, 0, size.x, 96)])


func _notification(was: int) -> void:
	if was == NOTIFICATION_RESIZED:
		_stelle()


func sturm_offen() -> bool:
	return _sturm.visible


func zeige_sturm() -> void:
	if _sturm_bei and not _sturm.visible:
		_sturm.schalte()


## Leitungen, die in der Welt hervorgehoben werden sollen: [{id, risiko}]
func gefahr() -> Array:
	return _sturm.gefahr if _sturm.visible else []


func zurueck() -> bool:
	if _sturm.visible:
		_sturm.zu()
		return true
	return false


func flaechen() -> Array[Rect2]:
	var l: Array[Rect2] = []
	for f in _da:
		l.append(f.get_global_rect())
	if _sturm.visible:
		l.append(_sturm.get_global_rect())
	return l

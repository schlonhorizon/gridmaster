class_name Meldungen
extends Control
## Kurze Nachrichten unten rechts als Laschen, sie laufen durch. Klick klappt auf.
## Was bleibt und eine Reaktion braucht, steht in der Liste links.

const SICHTBAR := 4
const DAUER := 9.0
const LUFT := 8.0
const UNTEN := 26.0

var bed: Bedienung
## Neben der grossen Leitwarte bleiben die Laschen zu.
var schmal := false
var _neues: Array = []
var _laschen: Dictionary = {}
var _wahl := ""
var _alle := false
var _nr := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Spiel.spiel_neu.connect(leere)


func leere() -> void:
	_neues.clear()


## Zaehlt mit jeder neuen Meldung hoch.
func anzahl() -> int:
	return _nr


func melde(kopf: String, ton: Color = Werte.GUT, hin: Callable = Callable(), text: String = "", symbol: String = "", mehr: Array = []) -> void:
	_neues = _neues.filter(func(e: Dictionary) -> bool: return e.kopf != kopf)
	_nr += 1
	_neues.push_front({schluessel = "neu%d" % _nr, symbol = symbol if symbol else "achtung" if ton == Werte.ROT else "haken" if ton == Werte.GUT else "info", ton = ton, kopf = kopf, text = text, hin = hin, mehr = mehr, alter = 0.0})
	while _neues.size() > 12:
		_neues.pop_back()


# ---------- Anzeige ----------
func _liste() -> Array:
	var l: Array = _neues.duplicate()
	var platz := maxi(SICHTBAR, int((size.y - 320.0) / (Lasche.HOCH + LUFT)))
	if l.size() <= SICHTBAR:
		_alle = false
	elif _alle:
		if l.size() > platz - 1:
			l = l.slice(0, platz - 1)
		l.append({schluessel = "mehr", symbol = "runter", ton = Werte.TEXT, kopf = Texte.t("meldung.weniger"), auf = false})
	else:
		var mehr := l.size() - SICHTBAR + 1
		l = l.slice(0, SICHTBAR - 1)
		l.append({schluessel = "mehr", symbol = "plus", ton = Werte.TEXT, kopf = Texte.t("problem.weitere", [mehr])})
	return l


func _process(dt: float) -> void:
	for e: Dictionary in _neues:
		## Unter der Maus und aufgeklappt bleibt eine Meldung stehen.
		var u: Lasche = _laschen.get(e.schluessel)
		if e.schluessel != _wahl and (u == null or not u.get_global_rect().has_point(get_global_mouse_position())):
			e.alter += dt
	_neues = _neues.filter(func(e: Dictionary) -> bool: return e.alter < DAUER)
	var liste := _liste()
	var soll := {}
	for i in liste.size():
		soll[liste[i].schluessel] = i
	for k: String in _laschen.keys():
		if not soll.has(k):
			var alt: Lasche = _laschen[k]
			_laschen.erase(k)
			alt.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var w := alt.create_tween()
			w.tween_property(alt, "position:x", size.x + 20.0, Werte.LANG if Stil.bewegt else 0.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
			w.tween_callback(alt.queue_free)
	if schmal or _wahl and not soll.has(_wahl):
		_wahl = ""
	var k := Stil.weich(dt, 0.075)
	var y := size.y - UNTEN
	for i in range(liste.size() - 1, -1, -1):
		var e: Dictionary = liste[i]
		var s: String = e.schluessel
		var l: Lasche = _laschen.get(s)
		var neu := l == null
		if neu:
			l = Lasche.new()
			l.geklickt.connect(_klick.bind(s))
			add_child(l)
			_laschen[s] = l
			l.set_meta("ein", 1.0)
		var muster := str([e.symbol, e.ton, e.kopf, e.get("text", ""), (e.get("loesung", [""]) as Array)[0], (e.get("loesung", [0, 0, true]) as Array)[2], e.get("mehr", [])])
		if l.get_meta("muster", "") != muster:
			l.set_meta("muster", muster)
			l.setze(e)
		l.auf = s == _wahl
		l.schmal = schmal
		l.lauf(1.0 if neu else k)
		var ein: float = l.get_meta("ein")
		ein = lerpf(ein, 0.0, k) if ein > 0.003 else 0.0
		l.set_meta("ein", ein)
		y -= l.hoch
		var ziel := Vector2(size.x - l.breit + ein * (l.breit + 24.0), y)
		l.position = Vector2(ziel.x, ziel.y if neu else lerpf(l.position.y, ziel.y, k) if absf(l.position.y - ziel.y) > 0.4 else ziel.y)
		y -= LUFT


func _klick(s: String) -> void:
	if s == "mehr":
		_alle = not _alle
		return
	_wahl = "" if s == _wahl or schmal else s
	if schmal:
		for e: Dictionary in _liste():
			if e.schluessel == s and (e.get("hin", Callable()) as Callable).is_valid():
				(e.hin as Callable).call()


func flaeche() -> Rect2:
	var r := Rect2(size.x, size.y - UNTEN, 0, 0)
	for k: String in _laschen:
		r = r.merge(_laschen[k].get_global_rect())
	return r

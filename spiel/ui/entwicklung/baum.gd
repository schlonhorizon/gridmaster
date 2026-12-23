class_name Baum
extends Control
## Der Entwicklungsbaum. Er waechst vom gelben Knopf nach oben, jeder Bereich ist ein Ast.
## Er ist breiter als das Bild: Ziehen oder die Wahl oben rechts verschiebt, das Mausrad zoomt.
## Beim Ueberfahren steht eine Karte am Punkt. Die Lage kommt aus den Regeln (x, y je Zweig).

## Abstand zwischen zwei Spalten. So breit, dass zwei Namen nebeneinander passen.
const SPALTE := 122.0
## Kleinster und groesster Abstand zwischen zwei Reihen
const REIHE := Vector2(118, 178)
const LUECKE := 1.3
## Unten sammeln sich alle Aeste auf einer Schiene und laufen gemeinsam in den gelben Knopf.
const FUSS := 74.0
## Damit kein Ast durch einen fremden Punkt laeuft, stehen diese weiter aussen als in den Regeln.
const LAGE := {psw_sk = Vector2(5.1, 2), bio_sk = Vector2(6.3, 0), bio_m = Vector2(6.3, 1), geo_sk = Vector2(6.3, 2), geo_g = Vector2(6.3, 3), oel_sk = Vector2(7.2, 0), oel_g = Vector2(7.2, 1)}
const NAME_BREIT := 104.0
const ZWEIGE := ["Bau", "Netz", "Erneuerbar", "Klassisch", "Handel"]
const SYMBOL := {
	fertig = "baustellen", bauplanung = "karten", umbau = "ausbau", wartung = "werkzeug", trafo = "umspannwerke", sturm = "sturm", hv = "mast", verlust = "leitungen",
	verstaerkung = "schild", auto = "werkzeug", leittechnik = "leitwarte", smartgrid = "kurve", rotor1 = "rotor", rotor2 = "rotor", rotor3 = "rotor", rotor = "rotor",
	abscheidung = "wolke", boerse = "kurve", vertrag = "brief", investoren = "kunden", bank = "bank", anleihe_sk = "geld", foerderung_sk = "blatt", ruf = "stern", baufirmen_sk = "hammer", kohle_g = "kohle",
}
const NACH_ART := {bautrupp = "bautrupp", wind = "rotor", solar = "sonne", bat = "speicher", wasser = "tropfen", off = "seewind", gas = "flamme", kohle = "kohle", braun = "kohle", atom = "atom", uw = "umspannwerke", uw3 = "umspannwerke", leitung = "leitungen", netzplan = "netzplan", geld = "geld", sturm = "sturm",
	bio = "blatt", geo = "waerme", psw = "tropfen", oel = "fass", lager_g = "speicher", gasfeld = "flamme", tagebau = "lore", bergwerk = "hacke", bohrinsel = "fass", kohlehafen = "kohle"}

var _punkte: Dictionary = {}
var _aeste: Array = []
var _rahmen := Rect2()
## Breite in Spalten und Hoehe in Reihen
var _raster := Vector2.ONE
var _zoom := 1.0
var _mitte := Vector2.ZERO
var _soll_zoom := 1.0
var _soll_mitte := Vector2.ZERO
var _fuer := Vector2.ZERO
var _zieht := false
var _weit := 0.0
var _zuletzt := Vector2.ZERO
var _ueber := ""
var _wahl := ""
var _karte := Zeigerkarte.new()
var _karte_fuer := ""
var _weg_in := 0.0
var _kopf := Stil.reihe(18)
var _punkte_text := Stil.text("", "Fett", Werte.STROM)
var _naechstes := Stil.text("", "Leise")
var _sprung: Wahlschiene
## Letztes Stueck vom Rand der Flaeche bis zum Knopf, liegt ausserhalb und wird darum nicht abgeschnitten.
var _stamm := ColorRect.new()
## Frisch Freigeschaltetes: id -> Sekunden seitdem
var _frisch: Dictionary = {}
var _zeit := 0.0


func _ready() -> void:
	clip_contents = true
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	add_child(_kopf)
	_kopf.add_child(Stil.text(Texte.t("leiste.entwicklung"), "Zahl"))
	for l: Label in [_punkte_text, _naechstes]:
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_kopf.add_child(l)
	_stamm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stamm.visible = false
	_stamm.color = Werte.STROM
	_stamm.size = Vector2(4, 14)
	get_parent().add_child.call_deferred(_stamm)
	_karte.top_level = true
	_karte.visible = false
	add_child(_karte)
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree():
			_karte.visible = false
			_stamm.visible = false)
	mouse_exited.connect(func() -> void: _ueber = "")


# ---------- Aufbau ----------
func vergiss() -> void:
	_punkte.clear()
	_frisch.clear()
	_wahl = ""


func zeige() -> void:
	## Die Karte vom letzten Mal stuende sonst ueber den Nachbarn.
	_wahl = ""
	_ueber = ""
	_karte_fuer = ""
	_karte.visible = false
	frische_auf()
	_fuer = Vector2.ZERO


func frische_auf() -> void:
	if _punkte.is_empty():
		_ordne()
	var p := int(Spiel.s.pt)
	_punkte_text.text = Texte.t("firma.punkte_0" if p == 0 else "firma.punkte_1" if p == 1 else "firma.punkte_n", [p])
	Stil.faerbe(_punkte_text, Werte.STROM if p > 0 else Werte.LEISE)
	var n := Meilensteine.naechster()
	_naechstes.text = Texte.t("ew.naechster", [Texte.t("ziel." + n[0]), n[1]]) if not n.is_empty() else ""
	_karte_fuer = ""
	queue_redraw()


func _ordne() -> void:
	_aeste.clear()
	var liste: Array = []
	var firma: Dictionary = Spiel.R.firma(Spiel.s)
	for abt: String in firma:
		for i in (firma[abt] as Array).size():
			var x: Dictionary = (firma[abt][i] as Dictionary).duplicate()
			if not x.has("x"):
				x.x = 0.0
				x.y = float(i)
				x.eltern = [firma[abt][i - 1].id] if i > 0 else []
			if LAGE.has(x.id):
				x.x = LAGE[x.id].x
				x.y = LAGE[x.id].y
			x.zweig = x.get("zweig", abt)
			liste.append(x)
	var namen: Array = ZWEIGE.duplicate()
	for x: Dictionary in liste:
		if not x.zweig in namen:
			namen.append(x.zweig)
	var links := 0.0
	var rechts := 0.0
	var hoch := 0.0
	for z: String in namen:
		var teil := liste.filter(func(x: Dictionary) -> bool: return x.zweig == z)
		if teil.is_empty():
			continue
		var breit := 0.0
		for x: Dictionary in teil:
			breit = maxf(breit, float(x.x))
			hoch = maxf(hoch, float(x.y))
			_punkte[x.id] = {id = x.id, x = x, ort = Vector2.ZERO, gitter = Vector2(links + float(x.x), float(x.y)), eltern = x.eltern, symbol = SYMBOL.get(x.id, NACH_ART.get(x.get("symbol", ""), "")), ast = _aeste.size()}
			if _punkte[x.id].symbol == "":
				_punkte[x.id].symbol = NACH_ART.get(x.id, "bautrupp" if str(x.id).begins_with("crew") else "stern")
		_aeste.append({name = z, ort = Vector2.ZERO, spalte = links + breit * 0.5, von = links, bis = links + breit})
		rechts = links + breit
		links += breit + LUECKE + (0.8 if breit < 0.1 else 0.0)
	_raster = Vector2(rechts, hoch)
	_fuer = Vector2.ZERO


func _passe_ein() -> void:
	var neu := _fuer == Vector2.ZERO
	_fuer = size
	var y := clampf((size.y - FUSS - 210.0) / maxf(_raster.y, 1.0), REIHE.x, REIHE.y)
	for id: String in _punkte:
		var p: Dictionary = _punkte[id]
		p.ort = Vector2(p.gitter.x * SPALTE, -p.gitter.y * y - 116.0)
	for a: Dictionary in _aeste:
		a.ort = Vector2(float(a.spalte) * SPALTE, 0.0)
	_rahmen = Rect2(-70.0, -_raster.y * y - 170.0, _raster.x * SPALTE + 140.0, _raster.y * y + 170.0)
	if neu and _soll_mitte == Vector2.ZERO:
		_soll_mitte = Vector2(size.x * 0.5 - 70.0, 0.0)
	_begrenze()
	_mitte = _soll_mitte
	_zoom = _soll_zoom


## Zu einem Ast fahren
func springe_zu(i: int) -> void:
	_soll_mitte.x = (_aeste[i].ort as Vector2).x
	_begrenze()


## Baum -> eigene Flaeche. y = 0 liegt immer auf der Schiene unten.
func _im_bild(p: Vector2) -> Vector2:
	return Vector2((p.x - _mitte.x) * _zoom + size.x * 0.5, (p.y - _mitte.y) * _zoom + size.y - FUSS)


func _r() -> float:
	return clampf(34.0 * _zoom, 18.0, 50.0)


# ---------- Bedienung ----------
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		var m := e as InputEventMouseMotion
		if _zieht:
			var weg := m.position - _zuletzt
			_zuletzt = m.position
			_weit += weg.length()
			if _weit > 6.0:
				_soll_mitte -= weg / _zoom
				_mitte = _soll_mitte
				_begrenze()
		else:
			_ueber = _bei(m.position)
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _ueber else Control.CURSOR_ARROW
	elif e is InputEventMouseButton:
		var b := e as InputEventMouseButton
		match b.button_index:
			MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE:
				accept_event()
				if b.pressed:
					_zieht = true
					_weit = 0.0
					_zuletzt = b.position
				else:
					_zieht = false
					if _weit <= 6.0 and b.button_index == MOUSE_BUTTON_LEFT:
						_wahl = _bei(b.position)
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				if b.pressed:
					accept_event()
					_zoome(1.15 if b.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.15, b.position)


func _zoome(f: float, um: Vector2) -> void:
	var neu := clampf(_soll_zoom * f, clampf(size.x / _rahmen.size.x, 0.4, 1.0), 1.6)
	var p := um - Vector2(size.x * 0.5, size.y - FUSS)
	_soll_mitte += p / _soll_zoom - p / neu
	_soll_zoom = neu
	_begrenze()


## Der Baum laesst sich nicht aus dem Bild schieben.
func _begrenze() -> void:
	var halb := size.x * 0.5 / _soll_zoom
	var c := _rahmen.get_center().x
	var frei := maxf(0.0, _rahmen.size.x * 0.5 - halb)
	_soll_mitte.x = clampf(_soll_mitte.x, c - frei, c + frei)
	_soll_mitte.y = clampf(_soll_mitte.y, minf(0.0, _rahmen.position.y + (size.y - FUSS - 44.0) / _soll_zoom), 0.0)


func _bei(p: Vector2) -> String:
	for id: String in _punkte:
		var q := _im_bild(_punkte[id].ort)
		if q.distance_to(p) < _r() + 6.0 or Rect2(q + Vector2(-46, _r()), Vector2(92, 38)).has_point(p):
			return id
	return ""


func zurueck() -> bool:
	if _wahl.is_empty():
		return false
	_wahl = ""
	return true


func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	if _punkte.is_empty():
		_ordne()
	if _fuer != size:
		_passe_ein()
	_folge_wahl()
	_stamm.visible = true
	_stamm.position = position + Vector2(size.x * 0.5 - 2.0, size.y - 1.0)
	var k := Stil.weich(dt)
	_zoom = lerpf(_zoom, _soll_zoom, k)
	_mitte = _mitte.lerp(_soll_mitte, k)
	_zeit += dt
	for id: String in _frisch.keys():
		_frisch[id] += dt
		if _frisch[id] > 1.6:
			_frisch.erase(id)
	_folge_karte(dt)
	queue_redraw()


## Oben rechts die fuenf Bereiche. Gelb ist, was gerade in der Mitte steht.
func _folge_wahl() -> void:
	if _sprung == null:
		_sprung = Wahlschiene.neu(_aeste.map(func(a: Dictionary) -> Array: return [_ast_name(a), "", true]), springe_zu, false, 34.0)
		add_child(_sprung)
		_sprung.size = Vector2(_sprung.custom_minimum_size.x, 34)
	_sprung.position = Vector2(size.x - _sprung.size.x, -2.0)
	var best := INF
	for i in _aeste.size():
		var a: Dictionary = _aeste[i]
		var m := _mitte.x / SPALTE
		var d := maxf(maxf(float(a.von) - m, m - float(a.bis)), 0.0)
		## Am Rand steht der aeusserste Ast nie genau in der Mitte.
		if i == 0 and _mitte.x <= _rahmen.position.x + size.x * 0.5 / _zoom + 2.0 or i == _aeste.size() - 1 and _mitte.x >= _rahmen.end.x - size.x * 0.5 / _zoom - 2.0:
			d = -1.0
		if d < best:
			best = d
			_sprung.wahl = i


static func _ast_name(a: Dictionary) -> String:
	return Texte.t("ew.zweig_" + a.name) if Texte.gibt_es("ew.zweig_" + a.name) else str(a.name)


# ---------- Karte ----------
func _folge_karte(dt: float) -> void:
	var soll := _ueber if _ueber else _wahl
	if soll.is_empty() and _karte.visible and _karte_fuer:
		## Auf dem Weg vom Punkt zum Knopf bleibt die Karte stehen.
		_weg_in -= dt
		var u := get_viewport().gui_get_hovered_control()
		if u and (u == _karte or _karte.is_ancestor_of(u)) or _weg_in > 0.0:
			soll = _karte_fuer
	elif soll:
		_weg_in = 0.35
	if soll.is_empty() or _zieht and _weit > 6.0:
		_karte.visible = false
		_karte_fuer = ""
		return
	if soll != _karte_fuer:
		_karte_fuer = soll
		_baue_karte(soll)
	_karte.visible = true
	_karte.modulate.a = get_parent_control().modulate.a
	_karte.stelle(get_global_transform() * _im_bild(_punkte[soll].ort), _r() + 2.0, [Rect2(get_global_rect().position.x, get_global_rect().end.y, size.x, 200)])


func _baue_karte(id: String) -> void:
	var v := _karte.inhalt
	Stil.leere(v)
	v.custom_minimum_size.x = 290
	var x: Dictionary = _punkte[id].x
	v.add_child(Stil.text(Texte.t("koennen." + id), "Zahl"))
	## Zuerst, was es bringt, dann, wie es wirkt.
	v.add_child(Stil.text(Texte.t("koennen.%s.d" % id), "Fett", Werte.STROM, 290))
	if Texte.gibt_es("koennen.%s.w" % id):
		v.add_child(Stil.text(Texte.t("koennen.%s.w" % id), "Leise", Color.TRANSPARENT, 290))
	if Spiel.hat(id):
		var h := Stil.reihe(8)
		h.add_child(Symbolbild.neu("haken", 18, Werte.GUT))
		h.add_child(Stil.text(Texte.t("firma.aktiv"), "Fett", Werte.GUT))
		v.add_child(h)
		return
	for e: String in _punkte[id].eltern:
		_bedingung(v, Texte.t("ew.erst", [Texte.t("koennen." + e)]), Spiel.hat(e))
	var b: Dictionary = x.get("bedingung", {})
	if not b.is_empty():
		_bedingung(v, Texte.t("ew.bed_feld_" + str(b.v) if b.art == "feld_typ" else "ew.bed_" + str(b.art), [b.get("v", "")]) + _stand(b), RegelnEntwicklung.bedingung_erfuellt(Spiel.s, b))
	var g: String = Spiel.R.darf_lernen(Spiel.s, id)
	var c := int(x.c)
	var knopf := Stil.knopf(Texte.t("knopf.mit_preis", [Texte.t("knopf.freischalten"), Texte.t("firma.kosten_1" if c == 1 else "firma.kosten_n", [c])]), _lerne.bind(id), "KnopfHaupt" if g.is_empty() else "")
	knopf.disabled = not g.is_empty()
	v.add_child(knopf)


## Wie weit man bei einer Bedingung mit einer Zahl ist
func _stand(b: Dictionary) -> String:
	match str(b.art):
		"mw":
			return Texte.t("ew.stand", [Texte.mw_rund(float(Spiel.s.st.mw))])
		"monat":
			return Texte.t("ew.stand", [mini(int(Spiel.s.m), int(b.v))])
		"wind_monate", "solar_monate", "gas_monate", "kohle_monate", "bat_monate", "sturm_schaden":
			return Texte.t("ew.stand", [mini(int(Spiel.s.st.get(b.art, 0)), int(b.v))])
		"co2_hoch":
			return Texte.t("ew.stand", [Texte.t("ort.euro", [roundi(Spiel.R.co2_preis(Spiel.s))])])
	return ""


func _bedingung(v: VBoxContainer, t: String, ok: bool) -> void:
	var h := Stil.reihe(8)
	var s := Symbolbild.neu("haken" if ok else "schloss", 18, Werte.GUT if ok else Werte.WARN)
	s.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(s)
	h.add_child(Stil.text(t, "Leise" if ok else "", Color.TRANSPARENT, 240))
	v.add_child(h)


func _lerne(id: String) -> void:
	if Spiel.lerne(id):
		_frisch[id] = 0.0 if Stil.bewegt else 1.5


# ---------- Zeichnen ----------
func _kurve(a: Vector2, b: Vector2) -> PackedVector2Array:
	var p := PackedVector2Array()
	var h := (b.y - a.y) * 0.5
	for i in 25:
		p.append(a.bezier_interpolate(a + Vector2(0, h), b - Vector2(0, h), b, i / 24.0))
	return p


func _stand_von(id: String) -> int:
	## 3 gelernt, 2 jetzt moeglich, 1 nur Punkte fehlen, 0 gesperrt
	if Spiel.hat(id):
		return 3
	var g: String = Spiel.R.darf_lernen(Spiel.s, id)
	return 2 if g.is_empty() else 1 if g.begins_with("grund.punkt") else 0


func _draw() -> void:
	if _punkte.is_empty():
		return
	var g := clampf(_zoom, 0.6, 1.3)
	var hin := _vorfahren(_ueber if _ueber else _karte_fuer)
	for id: String in _punkte:
		var p: Dictionary = _punkte[id]
		var st := _stand_von(id)
		## Von der Oberkante des Vorgaengers bis unter den Namen
		var ziel := _im_bild(p.ort) + Vector2(0, _r() + 8.0 + (16.0 * _namen(id).size() if _zoom >= 0.8 else -2.0))
		var starts: Array = p.eltern.map(func(e: String) -> Vector2: return _im_bild(_punkte[e].ort) - Vector2(0, _r() * 0.87)) if not (p.eltern as Array).is_empty() else [_im_bild(_aeste[p.ast].ort)]
		for i in starts.size():
			var c := _kurve(starts[i], ziel)
			var da: bool = (p.eltern as Array).is_empty() or Spiel.hat(p.eltern[i])
			var ton := Werte.STROM if st == 3 else Color(Werte.LEISE, 0.75) if da else Color(Werte.KONTUR, 0.6)
			if id in hin:
				ton = Werte.TEXT if st != 3 else Werte.STROM
			if _frisch.has(id):
				draw_polyline(c, Color(Werte.LEISE, 0.75), 2.0 * g, true)
				var n := clampi(int(smoothstep(0.0, 0.4, _frisch[id]) * 25.0), 2, 25)
				draw_polyline(c.slice(0, n), Werte.STROM, 4.0 * g, true)
			else:
				draw_polyline(c, ton, (3.0 if st == 3 or id in hin else 2.0) * g, true)
	for id: String in _punkte:
		_male_punkt(id)
	_male_fuss()
	## Beim Hineinzoomen bleibt die Kopfzeile lesbar.
	draw_rect(Rect2(0, -4, size.x, 40), Werte.FLAECHE)


## Namen der Aeste und darunter die Schiene, die alle in den gelben Knopf fuehrt
func _male_fuss() -> void:
	var oben := size.y - FUSS
	var schiene := size.y - 20.0
	draw_rect(Rect2(0, oben, size.x, FUSS), Werte.FLAECHE)
	var mitte := size.x * 0.5
	var stellen: Array = []
	for i in _aeste.size():
		var lebt := false
		for id: String in _punkte:
			lebt = lebt or (_punkte[id].ast == i and Spiel.hat(id))
		stellen.append([_im_bild(_aeste[i].ort).x, lebt])
	## Erst grau, dann gelb darueber, damit der Strom nicht unterbrochen wird.
	for gelb: bool in [false, true]:
		for q: Array in stellen:
			if q[1] != gelb:
				continue
			var x: float = q[0]
			var weg := PackedVector2Array([Vector2(x, oben + 30.0)])
			var zu := signf(mitte - x)
			var bogen := minf(16.0, absf(mitte - x) * 0.5)
			_bogen(weg, Vector2(x, schiene), Vector2(0, -1), Vector2(zu, 0), bogen)
			_bogen(weg, Vector2(mitte, schiene), Vector2(-zu, 0), Vector2(0, 1), bogen)
			weg.append(Vector2(mitte, size.y + 2.0))
			draw_polyline(weg, Werte.STROM if gelb else Werte.KONTUR, 4.0 if gelb else 2.5, true)
	for i in _aeste.size():
		Stil.schreibe(self, _ast_name(_aeste[i]), Vector2(stellen[i][0], oben + 20.0), Werte.GROSS, Werte.FETT, Werte.TEXT, 0.5)


## Runde Ecke an e: kommt aus Richtung von, geht in Richtung nach
static func _bogen(weg: PackedVector2Array, e: Vector2, von: Vector2, nach: Vector2, r: float) -> void:
	for i in 7:
		var t := i / 6.0
		weg.append((e + von * r).lerp(e, t).lerp(e.lerp(e + nach * r, t), t))


func _vorfahren(id: String) -> Dictionary:
	var d := {}
	var offen: Array = [id] if id else []
	while not offen.is_empty():
		var x: String = offen.pop_back()
		if not d.has(x):
			d[x] = true
			offen.append_array(_punkte[x].eltern)
	return d


func _male_punkt(id: String) -> void:
	var p: Dictionary = _punkte[id]
	var m := _im_bild(p.ort)
	if not Rect2(Vector2.ZERO, size).grow(80.0).has_point(m):
		return
	var st := _stand_von(id)
	var r := _r()
	var t: float = _frisch.get(id, 9.0)
	var puls := 1.0
	if t < 1.6:
		## Erst fliesst der Strom hoch, dann springt der Punkt an.
		if t < 0.4:
			st = 2
		else:
			var u := (t - 0.4) / 1.2
			puls = 1.0 + 0.35 * exp(-u * 5.0) * cos(u * 14.0)
			for k in 2:
				var w := clampf(u * 1.5 - k * 0.25, 0.0, 1.0)
				if w > 0.0 and w < 1.0:
					_sechseck(m, r * (1.0 + w * 2.2), Color.TRANSPARENT, Color(Werte.STROM, 1.0 - w), 3.0 * (1.0 - w) + 0.5)
			for k in 10:
				var d := Vector2.from_angle(TAU * k / 10.0 + 0.3)
				var w := clampf(u * 1.3, 0.0, 1.0)
				if w < 1.0:
					draw_line(m + d * r * (1.1 + w * 1.5), m + d * r * (1.25 + w * 1.9), Color(Werte.STROM, 1.0 - w), 2.5, true)
	r *= puls * (1.08 if _ueber == id else 1.0)
	var symbol: Color
	match st:
		3:
			_sechseck(m, r, Werte.STROM, Werte.STROM_KANTE, 2.0)
			symbol = Werte.AUF_STROM
		2:
			var s := 0.5 + 0.5 * sin(_zeit * 2.6)
			if Stil.bewegt:
				_sechseck(m, r + 3.0 + 3.0 * s, Color.TRANSPARENT, Color(Werte.STROM, 0.35 * (1.0 - s * 0.6)), 2.0)
			_sechseck(m, r, Werte.INNEN, Werte.STROM, 2.5)
			symbol = Werte.TEXT
		1:
			_sechseck(m, r, Werte.INNEN, Werte.LEISE, 1.5)
			symbol = Werte.TEXT
		_:
			_sechseck(m, r, Werte.FLAECHE, Werte.KONTUR, 1.5)
			symbol = Color(Werte.LEISE, 0.5)
	Symbole.zeichne(self, p.symbol, m, r * 1.02, symbol)
	if st < 3:
		## Preis in Punkten
		var c := int(p.x.c)
		var q := m + Vector2(r * 0.78, -r * 0.72)
		draw_circle(q, 11.0, Werte.FLAECHE, true, -1.0, true)
		draw_circle(q, 9.0, Werte.STROM if st == 2 else Werte.KONTUR, true, -1.0, true)
		Stil.schreibe(self, str(c), q + Vector2(0, 5), Werte.KLEIN, Werte.STARK, Werte.AUF_STROM if st == 2 else Werte.TEXT, 0.5)
	## Weit herausgezoomt passen die Namen nicht mehr, dort zaehlt der Ueberblick.
	if _zoom < 0.8 and _ueber != id:
		return
	var ton := Werte.TEXT if st >= 1 else Color(Werte.LEISE, 0.75)
	var zeilen := _namen(id)
	for i in zeilen.size():
		Stil.schreibe(self, zeilen[i], m + Vector2(0, _r() + 17.0 + i * 16.0), Werte.KLEIN, Werte.FETT if st >= 2 else Werte.MITTEL, ton, 0.5)


func _namen(id: String) -> PackedStringArray:
	return _umbruch(Texte.t("koennen." + id), NAME_BREIT)


static func _umbruch(t: String, breit: float) -> PackedStringArray:
	var f := Stil.schrift(Werte.FETT)
	var aus := PackedStringArray([""])
	for w in t.replace("-", "- ").split(" "):
		var neu := aus[-1] + ("" if aus[-1].is_empty() or aus[-1].ends_with("-") else " ") + w
		if aus[-1].is_empty() or f.get_string_size(neu, HORIZONTAL_ALIGNMENT_LEFT, -1, Werte.KLEIN).x <= breit:
			aus[-1] = neu
		else:
			aus.append(w)
	return aus


func _sechseck(m: Vector2, r: float, fuell: Color, rand: Color, dick: float) -> void:
	var p := Form.sechseck_um(m, r)
	if fuell.a > 0.0:
		draw_colored_polygon(p, fuell)
	p.append(p[0])
	draw_polyline(p, rand, dick, true)

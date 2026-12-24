class_name Rad
extends Control
## Auswahlrad um die Maus: was hier moeglich ist. Beim Leitungsziehen wird das Neue gleich verbunden.

signal abreissen(was: Dictionary)
## Hier soll die Flaeche eines Parks beginnen.
signal park_an(art: String, stelle: Vector2)

const KACHEL := Vector2(82, 82)

var bed: Bedienung
var _wahl: Array = []
var _mitte := Vector2.ZERO
var _name := Stil.text("", "Fett")
var _unten := Stil.text("", "Klein")
var _folge := Stil.text("", "Klein")
var _folge_fuer: Dictionary = {}
var _tafel := Stil.panel("Tipp")
var _t := 0.0
var _knoepfe: Array[Radkachel] = []
var _halb := 110.0
## Funktion Bauart -> gewaehlte Groesse
var groesse := func(k: String) -> String: return k
var _von := ""
var _ziel := Vector2.ZERO
## Wo die Stelle beim Oeffnen im Bild lag
var _anker := Vector2.ZERO


func _ready() -> void:
	Spiel.auskunft_neu.connect(_zeig_folge)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_tafel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := Stil.stapel(0)
	for l: Label in [_name, _unten, _folge]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	_tafel.add_child(v)
	add_child(_tafel)


func auf(maus: Vector2, boden: Vector2, von: String, nach: String = "") -> void:
	zu()
	_oeffne(maus, boden, von, _sammle(boden, von, nach))


## Was man mit einem Ort oder einer Leitung machen kann
func taten(maus: Vector2, art: String, id: Variant) -> void:
	zu()
	var wo := bed.kamera.auf_boden(maus, bed.land)
	var liste := Radtaten.ort(bed, id) if art == "ort" else Radtaten.linie(bed, id)
	for t: Array in liste:
		if t[0] == "abriss":
			t[4] = func() -> void: abreissen.emit(Spiel.ort(id) if art == "ort" else Spiel.leitung(id))
	if liste.is_empty():
		bed.waehle(art, id)
		return
	_oeffne(maus, wo, "", liste.map(func(t: Array) -> Dictionary: return {symbol = t[0], name = t[1], unten = t[2], sperre = t[3], tat = t[4], zwischen = false}))


func _oeffne(maus: Vector2, boden: Vector2, von: String, wahl: Array) -> void:
	_wahl = wahl
	_von = von
	_ziel = boden
	_anker = bed.im_bild(boden.x, boden.y)
	if _wahl.is_empty():
		bed.bauen.lass_leitung()
		bed.meldung.emit(Texte.t("rad.leer"), Werte.LEISE)
		return
	visible = true
	bed.rad_offen = true
	_t = 0.0
	_halb = maxf(112.0, _wahl.size() * 14.6)
	var rand := Vector2(_halb + KACHEL.x * 0.5 + 8.0, _halb + KACHEL.y * 0.5 + 8.0)
	_mitte = maus.clamp(rand + Vector2(0, 60), size - rand - Vector2(0, 150))
	for i in _wahl.size():
		var b := _kachel(_wahl[i])
		_knoepfe.append(b)
		add_child(b)
	_zeig({})
	_stelle()


func zu() -> void:
	for b in _knoepfe:
		b.queue_free()
	_knoepfe.clear()
	if not visible:
		return
	visible = false
	bed.rad_offen = false
	bed.bauen.probe("", Vector2.ZERO)
	bed.bauen.lass_leitung()


# ---------- Was geht hier? ----------
func _sammle(boden: Vector2, von: String, nach: String) -> Array:
	var aus: Array = []
	var gruppen := ["Netz", "Erneuerbar", "Brennstoff", "Rohstoffe"]
	for g: String in gruppen:
		for basis: String in LeisteBauen.alle():
			## Die Groesse, die zuletzt in der Leiste gewaehlt war
			var k: String = groesse.call(basis)
			if LeisteBauen.gesperrt(k):
				k = basis
			var t: Dictionary = Spiel.arten[k]
			if t.get("b", "") != g or (t.has("skill") and not Spiel.hat(t.skill)):
				continue
			if von and g != "Netz" and nach:
				continue
			if Bauen.ist_park(k):
				if von.is_empty() and not (Spiel.R.parkzellen(Spiel.s, k, boden.x, boden.y, 2.5) as Array).filter(func(z: Dictionary) -> bool: return z.frei).is_empty():
					aus.append({k = k, x = boden.x, z = boden.y, von = "", nach = "", zwischen = false, kosten = Spiel.kosten(k), rest = 0.0, d = 0.0, sperre = ""})
				continue
			if Groessen.ist_staumauer(k):
				var st := Bauen.wasserstelle(boden, 9.0)
				if not st.is_empty() and von.is_empty():
					aus.append({k = st.groesse, x = float(st.x), z = float(st.z), von = "", nach = "", zwischen = false, kosten = float(st.kosten), rest = 0.0, d = 0.0, sperre = Spiel.zahlbar(st.kosten)})
				if not (Spiel.R.wasserstellen(Spiel.s) as Array).is_empty():
					continue
			var e := _nah(k, boden, von, nach)
			if e.is_empty() and von and g == "Netz":
				e = _zwischen(k, boden, von, nach)
			if not e.is_empty():
				aus.append(e)
	return aus


## Genau hier oder am naechsten freien Rasterpunkt ein kleines Stueck daneben.
func _nah(k: String, p: Vector2, von: String, nach: String) -> Dictionary:
	var e := _versuch(k, p, von, nach)
	var r := RegelnLand.CP
	while e.is_empty() and r < 9.0:
		for i in 6:
			e = _versuch(k, p + Vector2.from_angle(PI / 3.0 * i) * r, von, nach)
			if not e.is_empty():
				break
		r += RegelnLand.CP
	return e


## Bauwerk genau hier, mit Leitung vom Anfang (und zum Ziel, wenn es eins gibt).
func _versuch(k: String, p: Vector2, von: String, nach: String) -> Dictionary:
	var r: Array = Spiel.R.einrasten(p.x, p.y)
	var x: float = r[0]
	var z: float = r[1]
	if not Spiel.R.darf_bauen(Spiel.s, k, x, z).is_empty():
		return {}
	var e := {k = k, x = x, z = z, von = von, nach = nach, zwischen = false, kosten = Spiel.kosten(k), rest = 0.0, d = 0.0}
	if von:
		var stand := Spiel.mit_gedacht(k, x, z)
		for id: String in [von, nach]:
			if id.is_empty():
				continue
			var plan: Dictionary = Spiel.R.plane_leitung(stand, id, "?")
			if not plan.has("d"):
				return {}
			e.kosten += float(plan.c)
			e.d = maxf(e.d, float(plan.d))
	e.sperre = Spiel.zahlbar(e.kosten)
	return e


## Zu weit weg: eine Station auf dem Weg, so nah am Ziel wie moeglich.
func _zwischen(k: String, ziel: Vector2, von: String, nach: String) -> Dictionary:
	var a := Vector2(Spiel.ort(von).x, Spiel.ort(von).z)
	var u := (ziel - a).normalized()
	var weit := a.distance_to(ziel)
	var quer := Vector2(-u.y, u.x)
	var d := weit
	while d > 6.0:
		for q: float in [0.0, 4.5, -4.5]:
			var e := _versuch(k, a + u * d + quer * q, von, nach)
			if not e.is_empty():
				e.zwischen = true
				e.rest = 0.0 if nach else Vector2(e.x, e.z).distance_to(ziel)
				return e
		d -= 2.2
	return {}


# ---------- Darstellung ----------
func _kachel(e: Dictionary) -> Radkachel:
	var b := Radkachel.new()
	if e.has("tat"):
		b.symbol = e.symbol
	else:
		b.bild = Modellbilder.bild(e.k)
	b.blass = not (e.sperre as String).is_empty()
	b.zwischen = e.zwischen
	b.size = KACHEL
	b.pivot_offset = KACHEL * 0.5
	b.pressed.connect(func() -> void: _nimm(e))
	b.mouse_entered.connect(func() -> void: _zeig(e))
	b.mouse_exited.connect(func() -> void: _zeig({}))
	return b


func _zeig(e: Dictionary) -> void:
	_tafel.visible = not e.is_empty()
	if e.is_empty():
		bed.bauen.probe("", Vector2.ZERO)
		if _von:
			bed.bauen.zeige_weg([Vector2(Spiel.ort(_von).x, Spiel.ort(_von).z), _ziel], Color(Werte.TEXT, 0.9))
		return
	if e.has("tat"):
		_name.text = e.name
		_unten.text = Texte.grund(e.sperre) if e.sperre else e.unten
		_unten.visible = not _unten.text.is_empty()
		Stil.faerbe(_unten, Werte.ROT if e.sperre else Werte.LEISE)
		_folge.visible = false
		return
	_unten.visible = true
	_name.text = Texte.t("art." + e.k) if Bauen.ist_park(e.k) else Texte.t("leitung.plan2", [Texte.t("art." + e.k), Texte.geld(e.kosten)])
	var u := ""
	if e.sperre:
		u = Texte.grund(e.sperre)
	elif e.zwischen or e.nach:
		u = Texte.t("rad.zwischen") if e.rest < 1.0 else Texte.t("rad.rest", [Texte.km(e.rest)])
	elif e.von:
		u = Texte.t("rad.mit_leitung", [Texte.km(e.d)])
	else:
		u = LeisteBauen.kennzahlen(e.k)
	_unten.text = u
	Stil.faerbe(_unten, Werte.ROT if e.sperre else Werte.LEISE)
	_folge_fuer = {bau = e.k, x = snappedf(e.x, 4.0), z = snappedf(e.z, 4.0)} if Spiel.arten[e.k].t == "g" and not Bauen.ist_park(e.k) else {}
	_zeig_folge()
	if not Bauen.ist_park(e.k):
		bed.bauen.probe(e.k, Vector2(e.x, e.z))
	if _von:
		var weg: Array = [Vector2(Spiel.ort(_von).x, Spiel.ort(_von).z), Vector2(e.x, e.z)]
		if e.nach:
			weg.append(_ziel)
		bed.bauen.zeige_weg(weg, Bauen.FARBE_JA if e.sperre.is_empty() else Bauen.FARBE_NEIN)


func _zeig_folge() -> void:
	var f := Merkzettel.zeile_folge(_folge_fuer) if visible and not _folge_fuer.is_empty() else []
	_folge.visible = not f.is_empty()
	if not f.is_empty():
		_folge.text = f[0]
		Stil.faerbe(_folge, f[1])


func _process(dt: float) -> void:
	if visible:
		## Ist die Karte weitergewandert, passt das Rad nicht mehr zur Stelle.
		if bed.im_bild(_ziel.x, _ziel.y).distance_to(_anker) > 70.0:
			zu()
			return
		_t = minf(1.0, _t + dt / 0.2)
		_stelle()
		queue_redraw()


func _stelle() -> void:
	var w := 1.0 - pow(1.0 - _t, 3.0)
	var n := _knoepfe.size()
	for i in n:
		var a := -PI * 0.5 + TAU * i / n - (1.0 - w) * 0.7
		_knoepfe[i].position = (_mitte + Vector2.from_angle(a) * _halb * w - KACHEL * 0.5).round()
		_knoepfe[i].scale = Vector2.ONE * lerpf(0.4, 1.0, w)
		_knoepfe[i].modulate.a = w
	_tafel.size = _tafel.get_combined_minimum_size()
	var p := _mitte - _tafel.size * 0.5
	## Passt der Text nicht in die Mitte, steht er unter dem Rad.
	if _tafel.size.x > (_halb - KACHEL.x * 0.5) * 2.0:
		p.y = _mitte.y + _halb + KACHEL.y * 0.5 + 8.0
		if p.y + _tafel.size.y > size.y:
			p.y = _mitte.y - _halb - KACHEL.y * 0.5 - 8.0 - _tafel.size.y
	_tafel.position = p.round()


func _draw() -> void:
	draw_arc(_mitte, 7.0, 0, TAU, 24, Werte.TEXT, 3.0, true)


func _nimm(e: Dictionary) -> void:
	if e.sperre:
		bed.meldung.emit(Texte.grund(e.sperre), Werte.ROT)
		return
	zu()
	if e.has("tat"):
		(e.tat as Callable).call()
		return
	if Bauen.ist_park(e.k):
		park_an.emit(e.k, Vector2(e.x, e.z))
		return
	var id := Spiel.baue(e.k, e.x, e.z)
	if id.is_empty():
		return
	if e.von:
		bed.verbinde(e.von, id)
	if e.nach:
		bed.verbinde(id, e.nach)
	bed.waehle("ort", id)

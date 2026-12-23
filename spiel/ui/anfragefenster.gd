class_name Anfragefenster
extends Fenster
## Eine Entscheidung: wer fragt, was er braucht und welche Plaetze es gibt.

signal ueber(aktion: Dictionary)
signal entschieden(name: String, id: String, platz: int)

var bed: Bedienung
var fahnen: Fahnen
var offen := ""
var _karten: Array[PanelContainer] = []
var _platz := -1


func _ready() -> void:
	super()
	zu_gemacht.connect(func() -> void:
		offen = ""
		fahnen.hervor = ""
		ueber.emit({}))


static func frage(id: String) -> Dictionary:
	for q: Dictionary in Spiel.s.ask:
		if q.id == id:
			return q
	return {}


func zeige(id: String) -> void:
	var q := frage(id)
	if q.is_empty():
		return
	bed.brich_ab()
	bed.waehle("", "")
	var t: Dictionary = Spiel.arten[q.k]
	var spots: Array = q.spots
	oeffne(760.0 if spots.size() > 1 else 560.0, 0.0, 0.94)
	offen = id
	_fliege(spots)
	titel(q.n, "%s, %s" % [Texte.t("art." + q.k), Texte.t("anfrage.rest", [Texte.monate(int(q.until) - int(Spiel.s.m))])])
	var kunde: bool = t.t == "c"
	if kunde:
		satz(Texte.t("anfrage.kunde" if spots.size() > 1 else "anfrage.kunde_fest", [q.n, Texte.mw(q.mw)]))
	else:
		satz(Texte.t("anfrage.wind" if t.src == "wind" else "anfrage.sonne", [q.n, Texte.mw(q.mw), int(t.mc)]))
	var h := Thema.reihe(10)
	_karten.clear()
	for i in spots.size():
		var k := _karte(q, t, i)
		_karten.append(k)
		h.add_child(k)
	inhalt.add_child(h)
	var u := Thema.reihe(10)
	var l := Thema.text(Texte.t("anfrage.frist"), 14, 500, Thema.LEISE, true)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	u.add_child(l)
	for e: Array in [["knopf.absagen", func() -> void: _antworte(-1)], ["knopf.spaeter", schliesse]]:
		var b := Thema.knopf(Texte.t(e[0]), e[1])
		b.custom_minimum_size.x = 104
		u.add_child(b)
	inhalt.add_child(u)
	_zeig_platz(0 if spots.size() == 1 else -1)


func _karte(q: Dictionary, t: Dictionary, i: int) -> PanelContainer:
	var p: Dictionary = q.spots[i]
	var viele: bool = (q.spots as Array).size() > 1
	var k := PanelContainer.new()
	k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	k.mouse_filter = Control.MOUSE_FILTER_PASS
	var v := Thema.stapel(5)
	k.add_child(v)
	var kopf := Thema.reihe(8)
	if viele:
		var b := Thema.text(Fahnen.BUCHSTABEN[i], 16, 700)
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.custom_minimum_size = Vector2(28, 26)
		b.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_theme_stylebox_override("normal", Thema.kasten(Thema.GELB, 3, Vector2(4, 0)))
		kopf.add_child(b)
	kopf.add_child(Thema.text(Spiel.felder()[p.f].n, 16, 700))
	v.add_child(kopf)
	var d := float(p.d)
	v.add_child(Thema.zeile(Texte.t("anfrage.umspannwerk"), Texte.km(d) if d < 200.0 else Texte.t("anfrage.keins"), Thema.TINTE if d <= 20.0 else Thema.ROT))
	if t.t == "c":
		v.add_child(Thema.zeile(Texte.t("tafel.zahlt"), Texte.t("tafel.euro", [int(p.pr)])))
		v.add_child(Thema.zeile(Texte.t("tafel.praemie"), Texte.geld(Spiel.praemie(p)), Thema.GRUEN))
	else:
		v.add_child(Thema.zeile(Texte.t("tafel.wind" if t.src == "wind" else "tafel.sonne"), Thema.guete(p.q)))
	v.add_child(Thema.knopf(Texte.t("anfrage.platz", [Fahnen.BUCHSTABEN[i]]) if viele else Texte.t("knopf.zusagen"), func() -> void: _antworte(i), true))
	k.mouse_entered.connect(func() -> void: _zeig_platz(i))
	return k


func _zeig_platz(i: int) -> void:
	_platz = i
	fahnen.hervor = "%s:%d" % [offen, i] if i >= 0 else ""
	for j in _karten.size():
		_karten[j].add_theme_stylebox_override("panel", Thema.kasten(Color("#fff0c9") if i == j and _karten.size() > 1 else Color("#f3eee3"), 5, Vector2(12, 10), Thema.GELB if i == j else Color.TRANSPARENT, 2))
	ueber.emit({art = "anfrage", id = offen, platz = maxi(0, i)})


func _antworte(i: int) -> void:
	var id := offen
	var name_: String = frage(id).n
	schliesse()
	entschieden.emit(name_, Spiel.antworte(id, i), i)


## Alle Plaetze in die obere Bildhaelfte holen, darunter liegt das Fenster.
func _fliege(spots: Array) -> void:
	var r := Rect2(spots[0].x, spots[0].z, 0, 0)
	for p: Dictionary in spots:
		r = r.expand(Vector2(p.x, p.z))
	var w := clampf(maxf(r.size.x * 1.25, r.size.y * 3.0) + 66.0, 84.0, 225.0)
	var y := 0.0
	for i in spots.size():
		y = maxf(y, fahnen.hoehe("%s:%d" % [offen, i]))
	bed.kamera.fliege_zu(Vector3(r.get_center().x, y + 5.0, r.get_center().y + w * (0.13 if spots.size() > 1 else 0.05)), w)


func _process(dt: float) -> void:
	super(dt)
	if visible and frage(offen).is_empty():
		schliesse()


## Klick auf eine Fahne waehlt den Platz, Klick daneben legt die Frage oben ab.
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.is_pressed():
		var f := bed.triff_fahne((e as InputEventMouseButton).global_position)
		if f.get("id") == offen:
			accept_event()
			_zeig_platz(f.platz)
			return
	elif e is InputEventMouseMotion:
		var f := bed.triff_fahne((e as InputEventMouseMotion).global_position)
		if f.get("id") == offen and f.platz != _platz:
			_zeig_platz(f.platz)
	super(e)

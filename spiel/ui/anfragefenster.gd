class_name Anfragefenster
extends Fenster
## Eine Entscheidung: wer fragt, was er braucht, was es bringt und welche Plaetze es gibt.

signal entschieden(name: String, id: String, platz: int)

var bed: Bedienung
var fahnen: Fahnen
var offen := ""
var _spalten: Array[PanelContainer] = []
var _platz := -1
var _folge := Stil.text("", "Fett")
var _ja: Button
var _bild: TextureRect


func _ready() -> void:
	super()
	Spiel.auskunft_neu.connect(_zeig_folge)
	frei_unten = 172.0
	zu_gemacht.connect(func() -> void:
		offen = ""
		fahnen.hervor = "")


## Wer zum ersten Mal anfragt, dessen Bild wird erst noch gemalt.
func bild_da(art: String) -> void:
	var q := frage(offen)
	if is_instance_valid(_bild) and not q.is_empty() and Groessen.form(q) == art:
		_bild.texture = Modellbilder.bild(art)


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
	oeffne(maxf(500.0, 250.0 * spots.size() + 60.0), false, 1.0)
	offen = id
	_fliege(spots)
	var kopf := Stil.reihe(18)
	var b := TextureRect.new()
	b.texture = Modellbilder.bild(Groessen.form(q))
	_bild = b
	b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	b.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	b.custom_minimum_size = Vector2(112, 92)
	kopf.add_child(b)
	var v := Stil.stapel(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_child(Stil.text(q.n, "Titel"))
	var breit := kasten.custom_minimum_size.x - 230.0
	if t.t == "c":
		v.add_child(Stil.text(Texte.t("anfrage.kunde" if spots.size() > 1 else "anfrage.kunde_fest", [Texte.mw(Spiel.R.spitze(q))]), "Leise", Color.TRANSPARENT, breit))
	else:
		v.add_child(Stil.text(Texte.t("anfrage.wind" if t.src == "wind" else "anfrage.sonne", [Texte.mw_rund(q.mw), int(t.mc)]), "Leise", Color.TRANSPARENT, breit))
	v.add_child(_folge_neu())
	kopf.add_child(v)
	var x := Symbolknopf.neu("kreuz", Texte.t("knopf.spaeter"), schliesse, Vector2(36, 32), 20.0)
	x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	kopf.add_child(x)
	inhalt.add_child(kopf)
	var h := Stil.reihe(8)
	_spalten.clear()
	for i in spots.size():
		var k := _spalte(q, t, i)
		_spalten.append(k)
		h.add_child(k)
	inhalt.add_child(h)
	var u := Stil.reihe(8)
	var l := Stil.text(Texte.t("anfrage.rest", [Texte.monate(int(q.until) - int(Spiel.s.m))]), "Klein")
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	u.add_child(l)
	var nein := Stil.knopf(Texte.t("knopf.absagen"), _antworte.bind(-1))
	_ja = Stil.knopf(Texte.t("knopf.zusagen"), func() -> void: _antworte(maxi(0, _platz)), "KnopfHaupt")
	for k: Button in [nein, _ja]:
		k.custom_minimum_size = Vector2(120, 38)
		u.add_child(k)
	inhalt.add_child(u)
	_zeig_platz(0)


func _folge_neu() -> Label:
	_folge = Stil.text("", "Fett")
	return _folge


## Ein moeglicher Platz. Klick waehlt ihn, zugesagt wird unten.
func _spalte(q: Dictionary, t: Dictionary, i: int) -> PanelContainer:
	var p: Dictionary = q.spots[i]
	var viele: bool = (q.spots as Array).size() > 1
	var k := PanelContainer.new()
	k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	k.mouse_filter = Control.MOUSE_FILTER_STOP if viele else Control.MOUSE_FILTER_IGNORE
	if viele:
		k.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		k.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.is_pressed() and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				k.accept_event()
				Ton.spiele("umschalten")
				_zeig_platz(i))
	var v := Stil.stapel(2)
	k.add_child(v)
	var ort: String = Spiel.felder()[p.f].n
	v.add_child(Stil.text("%s  %s" % [Fahnen.BUCHSTABEN[i], ort] if viele else ort, "Fett"))
	if t.t == "c":
		var g := Spiel.erwartet({id = "?", k = q.k, mw = q.mw, pr = p.pr, st = "ok", x = p.x, z = p.z, f = p.f})
		v.add_child(Zeile.neu(Texte.t("ort.im_monat"), Texte.t("ort.etwa", [Texte.geld(g)]), Werte.GUT if g >= 0.0 else Werte.ROT, Texte.t("ort.je_mwh", [int(p.pr)])))
		v.add_child(Zeile.neu(Texte.t("ort.praemie"), Texte.geld(Spiel.praemie(p)), Werte.GUT))
	else:
		v.add_child(Zeile.neu(Texte.t("tafel.wind" if t.src == "wind" else "tafel.sonne"), Texte.guete(p.q), Werte.GUT if float(p.q) > 1.0 else Werte.TEXT))
	var d := float(p.d)
	v.add_child(Zeile.neu(Texte.t("anfrage.umspannwerk"), Texte.km(d) if d < 200.0 else Texte.t("anfrage.keins"), Werte.TEXT if d <= 20.0 else Werte.WARN))
	return k


func _zeig_platz(i: int) -> void:
	_platz = i
	fahnen.hervor = "%s:%d" % [offen, i] if i >= 0 else ""
	for j in _spalten.size():
		_spalten[j].add_theme_stylebox_override("panel", Stil.flaeche(Werte.INNEN if i == j and _spalten.size() > 1 else Color(Werte.INNEN, 0.0), Werte.RUND_INNEN, Vector2(12, 8) if _spalten.size() > 1 else Vector2.ZERO, Werte.STROM if i == j and _spalten.size() > 1 else Color.TRANSPARENT, 2))
	_zeig_folge()


func _zeig_folge() -> void:
	var q := frage(offen)
	if not visible or q.is_empty():
		return
	var p: Dictionary = q.spots[maxi(0, _platz)]
	var f := Merkzettel.zeile_folge({bau = q.k, x = p.x, z = p.z, q = p.get("q", 1.0), mw = q.mw})
	_folge.text = f[0] if not f.is_empty() else ""
	_folge.visible = not f.is_empty()
	if not f.is_empty():
		Stil.faerbe(_folge, f[1])


func _antworte(i: int) -> void:
	var id := offen
	var name_: String = frage(id).n
	schliesse()
	entschieden.emit(name_, Spiel.antworte(id, i), i)


## Alle Plaetze in die obere Bildhaelfte holen, darunter liegt das Fenster.
func _fliege(spots: Array) -> void:
	## So gemessen, wie es im Bild liegt, auch wenn die Karte gedreht ist.
	var w0 := bed.kamera.ziel_dreh
	var r := Rect2(Vector2(spots[0].x, spots[0].z).rotated(w0), Vector2.ZERO)
	for p: Dictionary in spots:
		r = r.expand(Vector2(p.x, p.z).rotated(w0))
	var w := clampf(maxf(r.size.x * 1.25, r.size.y * 3.0) + 66.0, 84.0, 225.0)
	var y := 0.0
	for i in spots.size():
		y = maxf(y, fahnen.hoehe("%s:%d" % [offen, i]))
	var m := (r.get_center() + Vector2(0, w * (0.13 if spots.size() > 1 else 0.05))).rotated(-w0)
	bed.kamera.fliege_zu(Vector3(m.x, y + 5.0, m.y), w)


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
	super(e)

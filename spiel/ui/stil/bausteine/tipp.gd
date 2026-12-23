class_name Tipp
extends PanelContainer
## Kleines Schild direkt ueber dem, worauf die Maus zeigt. Kommt nach 0,3 s.
## Inhalt ist ein Text, eine Liste [[Text, Variante, Farbe], ...] oder eine Funktion, die eins davon liefert.
## Die Variante „Lage“ zeichnet statt Text zwei Balken: ["", "Lage", [hat, braucht, quellen]].

static var _eins: Tipp

var _fuer: Control
var _zeit := 0.0
var _v := Stil.stapel(0)
var _alt: Variant


func _init() -> void:
	theme_type_variation = "Tipp"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	z_index = 50
	add_child(_v)


func _enter_tree() -> void:
	_eins = self


static func an(k: Control, inhalt: Variant) -> void:
	k.set_meta("tipp", inhalt)
	if k.has_meta("tipp_an"):
		return
	k.set_meta("tipp_an", true)
	k.mouse_entered.connect(func() -> void:
		if is_instance_valid(_eins):
			_eins._merke(k))
	k.mouse_exited.connect(func() -> void:
		if is_instance_valid(_eins) and _eins._fuer == k:
			_eins._merke(null))


func _merke(k: Control) -> void:
	## Wer schon ein Schild sieht, bekommt das naechste sofort.
	_zeit = Werte.TIPP_NACH if visible and k else 0.0
	_fuer = k
	_alt = null
	if k == null:
		visible = false


func _process(dt: float) -> void:
	if _fuer == null:
		return
	if not is_instance_valid(_fuer) or not _fuer.is_visible_in_tree():
		_merke(null)
		return
	_zeit += dt
	if _zeit < Werte.TIPP_NACH:
		return
	var i: Variant = _fuer.get_meta("tipp")
	if i is Callable:
		i = (i as Callable).call()
	if i is String:
		i = [[i, "Fett"]] if i else []
	if (i as Array).is_empty():
		visible = false
		return
	if i != _alt:
		_alt = i
		Stil.leere(_v)
		for z: Array in i:
			if z.size() > 2 and z[1] == "Lage":
				_v.add_child(Lagebild.neu(z[2][0], z[2][1], z[2][2]))
				continue
			_v.add_child(Stil.text(z[0], z[1] if z.size() > 1 else "Leise", z[2] if z.size() > 2 else Color.TRANSPARENT))
	if not visible:
		visible = true
		modulate.a = 0.0
	modulate.a = move_toward(modulate.a, 1.0, dt / Werte.KURZ)
	size = get_combined_minimum_size()
	var r := _fuer.get_global_rect()
	var ganz := get_viewport_rect().size
	var p := Vector2(r.get_center().x - size.x * 0.5, r.position.y - size.y - 8.0)
	if p.y < 6.0:
		p.y = r.end.y + 8.0
	global_position = p.clamp(Vector2(6, 6), ganz - size - Vector2(6, 6)).round()

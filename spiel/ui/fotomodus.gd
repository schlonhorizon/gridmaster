class_name Fotomodus
extends Control
## Eigene Idee: Oberflaeche weg, Zeit steht, Kamera frei. Die Bilder landen in user://fotos.

const ORDNER := "user://fotos"

var bed: Bedienung
var _leiste := Stil.panel("Fenster")
var _regler := HSlider.new()
var _uhr := Stil.text("", "Fett")
var _hinweis := Stil.text("", "Klein")
var _schild := Stil.panel("Tipp")
var _zeit := 0.0
var _davor: Array = []
var _knopf := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Stil.thema()
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	add_child(_leiste)
	var h := Stil.reihe(14)
	_leiste.add_child(h)
	h.add_child(Symbolbild.neu("uhr", 20))
	_regler.min_value = 0.0
	_regler.max_value = 23.9
	_regler.step = 0.1
	_regler.custom_minimum_size = Vector2(260, 24)
	_regler.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_regler.focus_mode = Control.FOCUS_NONE
	_regler.value_changed.connect(func(v: float) -> void:
		Spiel.zeit = v
		_uhr.text = Texte.t("foto.uhr", [int(v)]))
	h.add_child(_regler)
	_uhr.custom_minimum_size.x = 62
	h.add_child(_uhr)
	h.add_child(Stil.knopf(Texte.t("foto.fertig"), schliesse))
	h.add_child(Stil.knopf(Texte.t("foto.machen"), mache, "KnopfHaupt"))
	_schild.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_schild.add_child(_hinweis)
	add_child(_schild)


func oeffne() -> void:
	if visible:
		return
	visible = true
	Spiel.halt += 1
	var k := bed.kamera
	_zeit = Spiel.zeit
	_davor = [k.ziel, k.ziel_weite, k.ziel_dreh]
	_regler.set_value_no_signal(_zeit)
	_uhr.text = Texte.t("foto.uhr", [int(_zeit)])
	_hinweis.text = Texte.t("foto.hinweis")
	(get_parent().get_node("Flaeche") as CanvasItem).visible = false


func schliesse() -> void:
	if not visible:
		return
	visible = false
	Spiel.halt = maxi(0, Spiel.halt - 1)
	Spiel.zeit = _zeit
	var k := bed.kamera
	k.ziel_dreh = _davor[2]
	k.kipp = 0.0
	k.lass_los()
	k.ziel = _davor[0]
	k.ziel_weite = _davor[1]
	(get_parent().get_node("Flaeche") as CanvasItem).visible = true


func mache() -> void:
	_leiste.visible = false
	_schild.visible = false
	await RenderingServer.frame_post_draw
	var b := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ORDNER)
	var datei := "%s/%s.png" % [ORDNER, Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")]
	var ok := b.save_png(datei) == OK
	_leiste.visible = true
	_schild.visible = true
	_hinweis.text = Texte.t("foto.gespeichert", [ProjectSettings.globalize_path(ORDNER)]) if ok else Texte.t("foto.fehler")


func _process(_dt: float) -> void:
	if not visible:
		return
	_leiste.size = _leiste.get_combined_minimum_size()
	_leiste.position = Vector2((size.x - _leiste.size.x) * 0.5, size.y - _leiste.size.y - 16.0).round()
	_schild.size = _schild.get_combined_minimum_size()
	_schild.position = Vector2((size.x - _schild.size.x) * 0.5, _leiste.position.y - _schild.size.y - 8.0).round()


func _gui_input(e: InputEvent) -> void:
	var k := bed.kamera
	if e is InputEventMouseButton:
		var b := e as InputEventMouseButton
		match b.button_index:
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				if b.pressed:
					k.zoome((-1.0 if b.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0) * maxf(b.factor, 1.0), b.global_position)
			MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT:
				_knopf = b.button_index if b.pressed else 0
				if b.pressed and b.button_index == MOUSE_BUTTON_LEFT:
					k.ziehe_an(b.global_position)
				else:
					k.lass_los()
	elif e is InputEventGesture:
		k.zoome(Spielkamera.geste(e), get_global_mouse_position())
	elif e is InputEventMouseMotion:
		var m := e as InputEventMouseMotion
		if _knopf == MOUSE_BUTTON_LEFT:
			k.ziehe(m.global_position)
		elif _knopf == MOUSE_BUTTON_RIGHT:
			k.drehe(-m.relative.x * 0.005)
			k.kipp = clampf(k.kipp + m.relative.y * 0.003, -0.7, 0.6)

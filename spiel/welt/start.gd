extends Node3D
## Setzt Welt und Oberflaeche zusammen und verteilt die Eingaben.

var land := Land.new()
var kamera := Spielkamera.new()
var licht := Licht.new()
var orte := Orte.new()
var leitungen := Leitungen.new()
var baeume := Baeume.new()
var wetter := Wetter.new()
var probe := Probe.new()

var _druck := Vector2.INF


func _ready() -> void:
	var p := Probe.parameter()
	Spiel.bereite_vor()
	if p.has("stand"):
		Spiel.setze_stand(JSON.parse_string(FileAccess.get_file_as_string(p.stand)))
	else:
		Spiel.setze_stand(Spiel.R.neues_spiel(77))
	add_child(licht)
	add_child(land)
	land.baue()
	orte.land = land
	leitungen.land = land
	baeume.land = land
	wetter.land = land
	baeume.leitungen = leitungen
	for k: Node in [orte, leitungen, baeume, wetter]:
		add_child(k)
	orte.gleiche_ab(true)
	leitungen.gleiche_ab()
	baeume.baue()
	add_child(kamera)
	kamera.make_current()
	kamera.richte_ein()
	probe.start = self
	add_child(probe)
	probe.laufe(p)


func _process(dt: float) -> void:
	wetter.stelle(dt, kamera)
	licht.stelle(dt, kamera, wetter.sturm)
	for f: String in Spiel.felder():
		var w := 0.0
		if Spiel.gehoert(f):
			w = 0.13
		elif Spiel.am_rand(f):
			w = 0.5
		land.zeige_grenze(f, w * (1.0 - kamera.plan))


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		var b := e as InputEventMouseButton
		match b.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				if b.pressed:
					kamera.zoome(-1.0 * maxf(b.factor, 1.0), b.position)
			MOUSE_BUTTON_WHEEL_DOWN:
				if b.pressed:
					kamera.zoome(1.0 * maxf(b.factor, 1.0), b.position)
			MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE:
				if b.pressed:
					_druck = b.position
					kamera.ziehe_an(b.position)
				else:
					kamera.lass_los()
	elif e is InputEventMouseMotion:
		kamera.ziehe((e as InputEventMouseMotion).position)
	elif e is InputEventKey and e.is_pressed() and not e.is_echo():
		if (e as InputEventKey).keycode == KEY_N:
			kamera.plan_an = not kamera.plan_an

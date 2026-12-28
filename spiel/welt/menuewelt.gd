class_name MenueWelt
extends Node3D
## Die echte Spielwelt hinter dem Hauptmenue: ein fertiges Netz, die Kamera gleitet darueber, Tag und Nacht ziehen durch.
## Ersetzt beim Laden den einfachen Hintergrund aus spiel/menue/, siehe Spiel._neuer_knoten.

const STAND := "res://welt/menue_stand.json"
const WEG := [Vector2(6, 2), Vector2(44, -20), Vector2(62, 22), Vector2(20, 34), Vector2(-8, 14)]

var land := Land.new()
var kamera := Spielkamera.new()
var licht := Licht.new()
var orte := Orte.new()
var leitungen := Leitungen.new()
var baeume := Baeume.new()
var wetter := Wetter.new()
var _t := 0.0


func _ready() -> void:
	Spiel.speichern_an = false
	Spiel.karte_id = Spiel.beste_karte()
	Spiel.bereite_vor()
	Spiel.setze_stand(JSON.parse_string(FileAccess.get_file_as_string(STAND)))
	Spiel.zeit = 16.0
	add_child(licht)
	licht.stelle_ein(Optionen.hole().bild)
	add_child(land)
	land.baue()
	for k: Node in [orte, leitungen, baeume, wetter]:
		k.set("land", land)
	baeume.leitungen = leitungen
	leitungen.trassen.orte = orte
	for k: Node in [orte, leitungen, baeume, wetter]:
		add_child(k)
	land.besitz_sofort()
	orte.gleiche_ab(true)
	leitungen.gleiche_ab()
	land.zeichne()
	baeume.baue()
	add_child(kamera)
	kamera.make_current()
	kamera.richte_ein()
	kamera.gesperrt = true
	_gleite(0.0)
	kamera.springe()
	Ton.welt.betrete(land, kamera, wetter, true)
	_baue_schatten()


## Links dunkler, damit die Schrift auf jedem Wetter lesbar bleibt.
func _baue_schatten() -> void:
	var g := Gradient.new()
	g.set_color(0, Color(Werte.SCHATTEN_MENUE, 0.86))
	g.set_color(1, Color(Werte.SCHATTEN_MENUE, 0.0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_from = Vector2(0.0, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	var bild := TextureRect.new()
	bild.texture = t
	bild.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bild.anchor_bottom = 1.0
	bild.anchor_right = 0.42
	var c := CanvasLayer.new()
	c.layer = 0
	add_child(c)
	c.add_child(bild)


func _gleite(dt: float) -> void:
	_t += dt / 26.0
	var i := int(_t) % WEG.size()
	var n := WEG.size()
	var p: Vector2 = (WEG[i] as Vector2).cubic_interpolate(WEG[(i + 1) % n], WEG[(i + n - 1) % n], WEG[(i + 2) % n], fposmod(_t, 1.0))
	kamera.ziel = p + Vector2(-10, 0)
	kamera.ziel_weite = 74.0 + 16.0 * sin(_t * 1.1)


func _process(dt: float) -> void:
	if Spiel.s.is_empty():
		return
	Spiel.zeit = fposmod(Spiel.zeit + dt * 0.3, 24.0)
	_gleite(dt)
	wetter.stelle(dt, kamera)
	licht.stelle(dt, kamera, 0.0)
	for f: String in Spiel.felder():
		land.zeige_grenze(f, 0.0)


func _exit_tree() -> void:
	Spiel.verlasse()

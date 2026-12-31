# Spieloptionen: Bild, Oberflaeche, Ton, Steuerung, Spiel.
# Gespeichert in user://optionen.cfg, wirkt sofort beim Aendern.
class_name Optionen
extends RefCounted

const DATEI: String = "user://optionen.cfg"

const AUFLOESUNGEN: Array[String] = ["1280x720", "1600x900", "1920x1080", "2560x1440", "3840x2160"]
const MODI: Array[String] = ["fenster", "randlos", "vollbild"]
const FPS_WERTE: Array[int] = [0, 30, 60, 120, 144, 240]
const QUALITAETEN: Array[String] = ["niedrig", "mittel", "hoch", "ultra"]
const SCHATTEN_WERTE: Array[String] = ["aus", "niedrig", "mittel", "hoch"]
const MSAA_WERTE: Array[String] = ["aus", "2x", "4x", "8x"]
const AUTOSAVE_WERTE: Array[int] = [0, 1, 3, 6, 12]
const TON_BUSSE: Array[String] = ["Musik", "Effekte", "Umgebung"]

const STANDARD_TASTEN: Dictionary = {
	"kamera_vor": KEY_W,
	"kamera_zurueck": KEY_S,
	"kamera_links": KEY_A,
	"kamera_rechts": KEY_D,
	"pause": KEY_SPACE,
	"tempo_1": KEY_1,
	"tempo_2": KEY_2,
	"tempo_3": KEY_3,
	"bauen": KEY_B,
	"netzplan": KEY_N,
	"leitwarte": KEY_TAB,
	"entwicklung": KEY_F,
	"schnellspeichern": KEY_F5,
	"menue": KEY_ESCAPE,
}

static var _daten: Dictionary = {}


static func standard() -> Dictionary:
	return {
		"bild": {
			"monitor": 0,
			"aufloesung": "1920x1080",
			"modus": "randlos",
			"vsync": true,
			"fps_grenze": 0,
			"qualitaet": "hoch",
			"schatten": "hoch",
			"msaa": "2x",
			"ssao": true,
		},
		"oberflaeche": {
			"ui_skala": 130 if OS.has_feature("macos") else 100,
			"animationen": true,
			"kamera_tempo": 1.0,
			"rand_scrollen": true,
		},
		"ton": {
			"gesamt": 0.8,
			"musik": 0.6,
			"effekte": 0.8,
			"umgebung": 0.7,
		},
		"steuerung": STANDARD_TASTEN.duplicate(),
		"spiel": {
			"autosave_abstand": 3,
			"pause_bei_ereignis": true,
			"begleiter_aktiv": true,
		},
	}


static func lade(pfad: String = DATEI) -> Dictionary:
	_daten = standard()
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(pfad) == OK:
		for gruppe: String in _daten:
			var g_dict: Dictionary = _daten[gruppe]
			for schluessel: String in g_dict:
				if cfg.has_section_key(gruppe, schluessel):
					g_dict[schluessel] = cfg.get_value(gruppe, schluessel, g_dict[schluessel])
	return _daten


static func hole() -> Dictionary:
	if _daten.is_empty():
		lade()
	return _daten


static func speichere(pfad: String = DATEI) -> bool:
	if _daten.is_empty():
		lade(pfad)
	var cfg: ConfigFile = ConfigFile.new()
	for gruppe: String in _daten:
		var g_dict: Dictionary = _daten[gruppe]
		for schluessel: String in g_dict:
			cfg.set_value(gruppe, schluessel, g_dict[schluessel])
	return cfg.save(pfad) == OK


static func setze(gruppe: String, schluessel: String, wert: Variant) -> void:
	var d: Dictionary = hole()
	if d.has(gruppe):
		(d[gruppe] as Dictionary)[schluessel] = wert


static func steuerung_zuruecksetzen() -> void:
	var d: Dictionary = hole()
	d["steuerung"] = STANDARD_TASTEN.duplicate()
	_wende_steuerung_an()


static func stelle_tonbusse_sicher() -> void:
	for bus_name: String in TON_BUSSE:
		if AudioServer.get_bus_index(bus_name) < 0:
			var idx: int = AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")


static func _setze_bus_lautstaerke(bus_name: String, wert: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var v: float = clampf(wert, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, v <= 0.001)
	if v > 0.001:
		AudioServer.set_bus_volume_db(idx, linear_to_db(v))


static func _wende_steuerung_an() -> void:
	var st: Dictionary = hole()["steuerung"]
	for aktion: String in STANDARD_TASTEN:
		if not InputMap.has_action(aktion):
			InputMap.add_action(aktion)
		InputMap.action_erase_events(aktion)
		var ev: InputEventKey = InputEventKey.new()
		ev.physical_keycode = int(st.get(aktion, STANDARD_TASTEN[aktion])) as Key
		InputMap.action_add_event(aktion, ev)


# Der Vollbildwechsel laeuft auf dem Mac als Animation. Nur umschalten, wenn sich etwas aendert.
static func _setze_fenster_mac(modus: String, aufloesung: String) -> void:
	var ist: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	var soll: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_WINDOWED
	if modus == "vollbild":
		soll = DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	elif modus == "randlos":
		soll = DisplayServer.WINDOW_MODE_FULLSCREEN
	if soll != DisplayServer.WINDOW_MODE_WINDOWED:
		if ist != soll:
			DisplayServer.window_set_mode(soll)
		return
	if ist == DisplayServer.WINDOW_MODE_FULLSCREEN or ist == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(soll)
	var teile: PackedStringArray = aufloesung.split("x")
	if teile.size() == 2 and int(teile[0]) >= 640 and int(teile[1]) >= 480:
		DisplayServer.window_set_size(Vector2i(int(teile[0]), int(teile[1])))


static func wende_an(fenster: Window = null) -> void:
	var d: Dictionary = hole()
	stelle_tonbusse_sicher()
	var ton: Dictionary = d["ton"]
	_setze_bus_lautstaerke("Master", float(ton["gesamt"]))
	_setze_bus_lautstaerke("Musik", float(ton["musik"]))
	_setze_bus_lautstaerke("Effekte", float(ton["effekte"]))
	_setze_bus_lautstaerke("Umgebung", float(ton["umgebung"]))

	_wende_steuerung_an()

	var bild: Dictionary = d["bild"]
	Engine.max_fps = int(bild["fps_grenze"])

	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(
			DisplayServer.VSYNC_ENABLED if bool(bild["vsync"]) else DisplayServer.VSYNC_DISABLED
		)
		var mon: int = clampi(int(bild["monitor"]), 0, maxi(0, DisplayServer.get_screen_count() - 1))
		DisplayServer.window_set_current_screen(mon)
		var modus: String = String(bild["modus"])
		if OS.has_feature("macos"):
			_setze_fenster_mac(modus, String(bild["aufloesung"]))
		elif modus == "vollbild":
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		elif modus == "randlos":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			var teile: PackedStringArray = String(bild["aufloesung"]).split("x")
			if teile.size() == 2:
				var w: int = int(teile[0])
				var h: int = int(teile[1])
				if w >= 640 and h >= 480:
					DisplayServer.window_set_size(Vector2i(w, h))

	var ob: Dictionary = d["oberflaeche"]
	var skala: float = clampf(float(ob["ui_skala"]) / 100.0, 0.7, 1.5)
	if ResourceLoader.exists("res://ui/stil/stil.gd"):
		Stil.groesse = skala
		Stil.bewegt = bool(ob["animationen"])
		if fenster != null:
			Stil.passe_an(fenster)
	elif fenster != null:
		fenster.content_scale_factor = skala

	if fenster != null:
		var msaa_txt: String = String(bild["msaa"])
		var msaa_val: Viewport.MSAA = Viewport.MSAA_DISABLED
		match msaa_txt:
			"2x":
				msaa_val = Viewport.MSAA_2X
			"4x":
				msaa_val = Viewport.MSAA_4X
			"8x":
				msaa_val = Viewport.MSAA_8X
		fenster.msaa_3d = msaa_val
		var schatten_txt: String = String(bild["schatten"])
		var schatten_gr: int = 0
		match schatten_txt:
			"niedrig":
				schatten_gr = 1024
			"mittel":
				schatten_gr = 2048
			"hoch":
				schatten_gr = 4096
		fenster.positional_shadow_atlas_size = schatten_gr


static func tasten_name(code: int) -> String:
	return OS.get_keycode_string(code as Key)

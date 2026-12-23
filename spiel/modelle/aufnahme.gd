extends "res://modelle/kartenprobe.gd"
## Eigenständige Aufnahmen, keine Änderungen am Spielstand.
const SZENEN := {
	"gaskrise": [16.4, 8, 25, 28, 26, 2.2, [
		["gasfeld", -3, 0, 0.94], ["lager_g", 4, -2, 0.92], ["lastwagen", 3, 4, 0.64, -1.57]]],
	"sturm": [19.2, 8, 21, 37, 43, 0.6, [
		["mast_liegt_hv", 2, 3.8, 1], ["seil_liegt", -3, 2, 0.67], ["mast_110", -5, -4, 0.86]]],
	"flaute": [17.6, 4, 33, 24, -23, 4.7, [
		["wind", -5, 0, 1, -0.89], ["wind", 2, -4, 0.78, -0.62], ["wind", 8, 1, 0.56, -0.7], ["solar", -1, 5, 0.85]]],
	"hitze": [13.1, 7, 24, 28, 28, 2.6, [
		["atom", 0, 0, 0.82], ["solar", -7, 3, 0.6], ["mast_110", 7, -3, 0.72]]],
	"kaelte": [16.5, 10, 22, 32, -26, 1.72, [
		["dorf_8", 0, 0, 1.08], ["haus_4", 5.7, -1, 0.97], ["haus_2", -5, 0, 1.07]]],
	"notfall": [21.1, 4, 15, 30, 31, 1.07, [
		["kuehl", -1.4, -1.8, 0.91], ["notstrom", 1.2, 2.12, 1.14], ["lieferwagen", 3.41, -0.61, 0.9]]],
}
var _art: String
var _stoff: ShaderMaterial


func _ready() -> void:
	add_child(_bilder)
	_orte.land = _land
	add_child(_orte)
	_orte.set_process(false)
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(960, 540)
	for i: int in 3:
		await get_tree().process_frame
	Spiel.speichern_an = false
	Spiel.set_process(false)
	Spiel.karte_id = "buchtal"
	Spiel.bereite_vor()
	Spiel.s = JSON.parse_string(FileAccess.get_file_as_string(MenueWelt.STAND))
	Spiel.tempo = 0
	add_child(_licht)
	add_child(_land)
	_land.baue()
	_land.besitz_sofort()
	add_child(_kamera)
	_kamera.make_current()
	_kamera.richte_ein()
	_kamera.gesperrt = true
	_kamera.set_process(false)
	add_child(_wiese)
	_stoff = Modelle.versorgungsstoff()
	var rand := ColorRect.new()
	rand.size = Vector2(960, 540)
	var filter := ShaderMaterial.new()
	filter.shader = preload("res://modelle/wetterbild.gdshader")
	rand.material = filter
	add_child(rand)
	var ordner: String = ProjectSettings.globalize_path("res://modelle/szenen/")
	DirAccess.make_dir_recursive_absolute(ordner)
	var tafel := Image.create(960, 360, false, Image.FORMAT_RGB8)
	var nummer: int = 0
	for k: String in SZENEN:
		_art = k
		for alt: Node in _wiese.get_children():
			alt.queue_free()
		var daten: Array = SZENEN[k]
		Spiel.zeit = daten[0]
		Spiel.s.m = daten[1]
		_kamera.weite = daten[2]
		_kamera.rotation = Vector3(-deg_to_rad(daten[3]), deg_to_rad(daten[4]), 0)
		_kamera.position = Vector3(0, daten[5], 5) + _kamera.basis.z * _kamera.weite
		_licht.stelle(30, _kamera, 1 if k == "sturm" else 0)
		if k == "kaelte":
			RenderingServer.global_shader_parameter_set("schnee", 0.97)
		filter.set_shader_parameter("wetter", nummer)
		for ort: Array in daten[6]:
			_objekt(ort[0], ort[1], ort[2], ort[3], ort[4] if ort.size() > 4 else 0.0)
		for i: int in 28:
			var a: float = i * 2.4
			var r: float = 8.2 + (i % 5) * 0.92
			if sin(a) < -0.38 or (absf(cos(a)) > 0.83 and k not in ["flaute", "gaskrise", "hitze"]):
				_objekt("nadelbaum_1" if i % 3 else "laubbaum_2", cos(a) * r, sin(a) * r, 1.11 + 0.23 * (i % 4))
		if k in ["notfall", "sturm"]:
			var lampe := OmniLight3D.new()
			lampe.position = Vector3(1.6, 2.25, 8.27)
			lampe.light_color = Color("ffac56")
			lampe.light_energy = 3.2 if k == "sturm" else 4.3
			lampe.omni_range = 5.0
			_wiese.add_child(lampe)
		for i: int in 7:
			await RenderingServer.frame_post_draw
		var bild := get_viewport().get_texture().get_image()
		if bild.get_size() != Vector2i(960, 540) or bild.save_png(ordner + k + ".png") != OK:
			_ende(k)
			return
		bild.resize(320, 180, Image.INTERPOLATE_LANCZOS)
		bild.convert(Image.FORMAT_RGB8)
		tafel.blit_rect(bild, Rect2i(0, 0, 320, 180), Vector2i(nummer % 3 * 320, floori(nummer / 3.0) * 180))
		nummer += 1
	get_tree().quit(tafel.save_png("res://../docs/bilder/modelle/zusatz/szenen.png"))


func _objekt(k: String, x: float, z: float, s: float, drehung: float = 0.0) -> void:
	var m: Node3D = Modelle.erzeuge(k, 1)
	m.position = Vector3(x, _land.boden(x, z + 5), z + 5)
	m.rotation.y = drehung
	m.scale = Vector3.ONE * s
	_wiese.add_child(m)
	for teil: Node in m.get_children():
		if teil is MeshInstance3D:
			teil.material_override = _stoff
			teil.set_instance_shader_parameter("strom", 0.0 if _art == "notfall" and k == "kuehl" else 1.0)


func _draw() -> void:
	pass

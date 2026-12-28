class_name Modellbilder
extends Node
## Malt von jedem Bauwerk einmal ein kleines Bild fuer Baumenue, Rad und Fenster.

signal fertig(art: String)

const GROSS := Vector2i(304, 256)

static var _bilder: Dictionary = {}
## Hoehe des Ausschnitts in Metern, um Groessen zu vergleichen
static var _mass: Dictionary = {}
static var _wunsch: Array[String] = []
var _offen: Array[String] = []
var _malt := false


## Was noch keines hat, wird bei der naechsten Gelegenheit gemalt.
static func bild(art: String) -> Texture2D:
	if not _bilder.has(art) and art and not art in _wunsch:
		_wunsch.append(art)
	return _bilder.get(art)


## Wie gross ein Bauwerk neben einem anderen wirkt, 0,72 bis 1
static func verhaeltnis(art: String, zu: String) -> float:
	return clampf(pow(float(_mass.get(art, 1.0)) / float(_mass.get(zu, 1.0)), 0.6), 0.72, 1.0)


## Das Modell, das fuer eine Art steht. Doerfer zeigen ihre Kirche, Staedte ihr Rathaus.
static func modell(art: String) -> Node3D:
	if art.begins_with("leitung_"):
		return Groessen.leitung(int(art.trim_prefix("leitung_")))
	return Groessen.erzeuge("kirche" if art == "dorf" else "rathaus" if art in ["kstadt", "stadt", "gstadt"] else art, 1)


static func anzahl() -> int:
	return _bilder.size()


func male(arten: Array[String]) -> void:
	_offen = arten.filter(func(a: String) -> bool: return not _bilder.has(a))
	if _malt or _offen.is_empty() or DisplayServer.get_name() == "headless":
		return
	_malt = true
	var v := SubViewport.new()
	v.size = GROSS
	v.transparent_bg = true
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	var u := Environment.new()
	u.background_mode = Environment.BG_CLEAR_COLOR
	u.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	u.ambient_light_color = Werte.LICHT_HIMMEL
	u.ambient_light_energy = 0.75
	var w := WorldEnvironment.new()
	w.environment = u
	v.add_child(w)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-48, -38, 0)
	l.light_color = Werte.LICHT_SONNE
	l.light_energy = 1.15
	l.shadow_enabled = true
	v.add_child(l)
	var k := Camera3D.new()
	k.projection = Camera3D.PROJECTION_ORTHOGONAL
	v.add_child(k)
	var stoff := StandardMaterial3D.new()
	stoff.vertex_color_use_as_albedo = true
	stoff.vertex_color_is_srgb = true
	stoff.roughness = 0.9
	for art in _offen:
		var m := modell(art)
		if m == null:
			continue
		var kasten := AABB()
		var erst := true
		for c in m.get_children():
			if c is MeshInstance3D and (c as MeshInstance3D).mesh:
				var g := c as MeshInstance3D
				g.material_override = stoff
				var a := g.transform * g.mesh.get_aabb()
				kasten = a if erst else kasten.merge(a)
				erst = false
		## Das dunkle Metall der Masten braucht vor der dunklen Leiste mehr Licht.
		stoff.albedo_color = Werte.LICHT_MAST if art.begins_with("leitung_") else Color.WHITE
		v.add_child(m)
		_stelle(k, kasten)
		_mass[art] = k.size
		for i in 2:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var b := v.get_texture().get_image()
		b.generate_mipmaps()
		_bilder[art] = ImageTexture.create_from_image(b)
		m.queue_free()
		fertig.emit(art)
	v.queue_free()
	_malt = false


func _process(_dt: float) -> void:
	if not _malt and not _wunsch.is_empty():
		var l := _wunsch.duplicate()
		_wunsch.clear()
		male(l)


## Bildausschnitt so legen, dass das Modell gerade hineinpasst.
func _stelle(k: Camera3D, a: AABB) -> void:
	k.rotation_degrees = Vector3(-30, 32, 0)
	var inv := k.basis.inverse()
	var r := Rect2()
	for i in 8:
		var e := inv * a.get_endpoint(i)
		var p := Vector2(e.x, e.y)
		r = Rect2(p, Vector2.ZERO) if i == 0 else r.expand(p)
	var c := r.get_center()
	k.position = k.basis * Vector3(c.x, c.y, 0) + k.basis.z * 80.0 + Vector3.ZERO
	k.size = maxf(r.size.y, r.size.x * GROSS.y / GROSS.x) * 1.06
	k.far = 200.0

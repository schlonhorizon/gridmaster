class_name Wetter
extends Node3D
## Wolken, Regen im Sturm und Schnee im Winter.

const WOLKEN := 9
## Eigene Ebene, damit das Luftbild der Leitwarte ohne Wolken auskommt
const EBENE := 1 << 10
## Ueber eigenen Orten loesen sich Wolken in diesem Abstand auf.
const NAH := 8.0
const WEG := 19.0

var land: Land
var sturm := 0.0
var _wolken: Array[MeshInstance3D] = []
var _sicht := PackedFloat32Array()
var _stoff := ShaderMaterial.new()
var _regen: GPUParticles3D
var _schnee: GPUParticles3D


func _ready() -> void:
	_stoff.shader = preload("res://welt/shader/wolke.gdshader")
	for i in WOLKEN:
		var m := MeshInstance3D.new()
		m.mesh = _wolke(i)
		m.material_override = _stoff
		m.layers = EBENE
		m.position = Vector3(land.x0 + Orte.zufall(float(i), 5.0) * land.nx * Land.SCHRITT, 30.0 + Orte.zufall(float(i), 2.0) * 7.0, land.z0 + (i + 0.5) / WOLKEN * land.nz * Land.SCHRITT)
		add_child(m)
		_wolken.append(m)
		_sicht.append(0.0)
	_regen = _niederschlag(1400, 0.75, Vector3(0.035, 1.5, 0.035), Color(0.78, 0.86, 0.95, 0.5), 52.0)
	_schnee = _niederschlag(700, 7.0, Vector3(0.16, 0.16, 0.16), Color(1, 1, 1, 0.85), 5.0)


func _wolke(k: int) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5:
		var q := SphereMesh.new()
		q.radius = 1.7 + Orte.zufall(float(k), float(i)) * 1.8
		q.height = q.radius * 1.15
		q.radial_segments = 9
		q.rings = 4
		var t := Transform3D(Basis(Vector3.UP, Orte.zufall(float(i), float(k)) * 3.0).scaled(Vector3(1.35, 1, 1)), Vector3((i - 2.0) * 2.4, Orte.zufall(float(i) + 0.5, float(k)) * 1.2, (Orte.zufall(float(k) + 3.0, float(i)) - 0.5) * 4.5))
		st.append_from(q, 0, t)
	st.deindex()
	st.generate_normals()
	return st.commit()


func _niederschlag(anzahl: int, dauer: float, form: Vector3, farbe: Color, tempo: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var s := ParticleProcessMaterial.new()
	s.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	s.emission_box_extents = Vector3(70, 1, 55)
	s.direction = Vector3.DOWN
	s.spread = 4.0
	s.initial_velocity_min = tempo * 0.9
	s.initial_velocity_max = tempo * 1.1
	s.gravity = Vector3.ZERO
	p.process_material = s
	var b := BoxMesh.new()
	b.size = form
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = farbe
	## Dicht vor der Kamera waeren Flocken und Tropfen riesig.
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 16.0
	m.distance_fade_max_distance = 34.0
	b.material = m
	p.draw_pass_1 = b
	p.amount = anzahl
	p.lifetime = dauer
	p.preprocess = dauer
	p.visibility_aabb = AABB(Vector3(-90, -60, -80), Vector3(180, 90, 160))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	p.visible = false
	add_child(p)
	return p


func stelle(dt: float, kamera: Spielkamera) -> void:
	var wind := Spiel.wind_jetzt()
	var t := Spiel.zeit
	var soll := 1.0 if Spiel.s.wx.get("storm") and t > 11.0 and t < 22.5 else 0.0
	sturm = lerpf(sturm, soll, 1.0 - exp(-dt * 1.2))
	RenderingServer.global_shader_parameter_set("wind_staerke", wind + sturm * 0.8)
	var breit := land.nx * Land.SCHRITT
	var fern := clampf((kamera.weite - 78.0) / 40.0, 0.0, 1.0) * (1.0 - kamera.plan)
	_stoff.set_shader_parameter("deckung", fern * 0.55)
	_stoff.set_shader_parameter("sturm", sturm)
	for i in _wolken.size():
		var w := _wolken[i]
		w.position.x += dt * (0.5 + wind * 3.0) * (0.7 + 0.6 * Orte.zufall(float(i), 1.0))
		if w.position.x > land.x0 + breit + 15.0:
			w.position.x = land.x0 - 15.0
		_sicht[i] = lerpf(_sicht[i], _frei(w.position, kamera), 1.0 - exp(-dt * 1.5))
		w.set_instance_shader_parameter("sicht", _sicht[i])
		w.visible = kamera.plan < 0.9
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if fern * _sicht[i] > 0.3 else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var offen := kamera.plan < 0.4 and kamera.weite < 150.0
	_stelle_fall(_regen, sturm > 0.25 and offen, kamera, 34.0)
	_stelle_fall(_schnee, Spiel.jahreszeit() == 3 and offen and _es_schneit(), kamera, 32.0)
	(_regen.process_material as ParticleProcessMaterial).direction = Vector3(0.3 + wind * 0.35, -1, 0).normalized()
	(_schnee.process_material as ParticleProcessMaterial).direction = Vector3(wind * 0.9, -1, 0.1).normalized()


## Was die Wolke im Bild verdeckt: 0 ueber einem eigenen Ort, 1 ueber freiem Land
func _frei(p: Vector3, kamera: Spielkamera) -> float:
	var von := kamera.global_position
	if von.y <= p.y + 1.0:
		return 0.0
	var q := von + (p - von) * (von.y / (von.y - p.y))
	var weit := INF
	for id: String in Spiel.s.sites:
		var o: Dictionary = Spiel.s.sites[id]
		weit = minf(weit, Vector2(q.x - float(o.x), q.z - float(o.z)).length_squared())
	return smoothstep(NAH, WEG, sqrt(weit))


## Schnee faellt nur an manchen Wintertagen, sonst liegt er einfach.
func _es_schneit() -> bool:
	return int(Spiel.s.m) % 12 != 10 or not Spiel.s.wx.get("calm")


func _stelle_fall(p: GPUParticles3D, an: bool, kamera: Spielkamera, hoch: float) -> void:
	if an:
		p.visible = true
	p.emitting = an
	p.position = Vector3(kamera.ort.x, hoch, kamera.ort.y)

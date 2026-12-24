class_name Planbild
extends Node3D
## Zeigt in der Welt, was geplant ist: halb durchsichtige Bauwerke und Leitungen.

const DECKT := 0.55

var land: Land
var orte: Orte
var leitungen: Leitungen
var baeume: Baeume
var _stoff := StandardMaterial3D.new()
var _seil := StandardMaterial3D.new()
var _stand := ""


func _ready() -> void:
	_stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	_stoff.vertex_color_use_as_albedo = true
	_stoff.vertex_color_is_srgb = true
	_stoff.albedo_color = Color(1.1, 1.1, 1.1, DECKT)
	_seil.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_seil.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_seil.albedo_color = Color("#fff3c8", 0.85)
	Spiel.planung.neu.connect(baue)


func baue() -> void:
	var p := Spiel.planung
	leitungen.weg_damit = p.abriss() if p.an else {}
	visible = p.an
	var stand := str([p.an, p.plan().bau])
	if stand == _stand:
		return
	_stand = stand
	for c in get_children():
		c.queue_free()
	baeume.pflanze()
	if not p.an:
		return
	for e: Dictionary in p.plan().bau:
		if e.has("k"):
			_bauwerk(e)
	for e: Dictionary in p.plan().bau:
		if e.has("a") and not Spiel.ort(e.a).is_empty() and not Spiel.ort(e.b).is_empty():
			_leitung(e)


func _bauwerk(e: Dictionary) -> void:
	var m := Groessen.erzeuge(e.k, 1)
	Stuetzen.ergaenze(m, e.k)
	m.position = Vector3(e.x, Land.SPIEGEL if Groessen.ist_staumauer(e.k) else orte.standhoehe(e.x, e.z, Spiel.arten[e.k].r, e.k) + 0.1, e.z)
	m.rotation.y = orte.drehung(e.k, e.x, e.z)
	for c in m.find_children("*", "GeometryInstance3D", true, false):
		if c is MeshInstance3D:
			(c as MeshInstance3D).material_override = _stoff
			(c as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


## Masten im ueblichen Abstand auf dem geplanten Weg, dazwischen die Seile
func _leitung(e: Dictionary) -> void:
	var v := int(e.v)
	var wie := Leitungsart.von(e)
	var a := Spiel.ort(e.a)
	var b := Spiel.ort(e.b)
	var weg := PackedVector2Array([Vector2(a.x, a.z)])
	for q: Variant in Spiel.plane(e.a, e.b, v, wie).get("weg", []):
		weg.append(Vector2(float(q[0]), float(q[1])))
	weg.append(Vector2(b.x, b.z))
	## Am Bauwerk selbst steht kein Mast.
	var ra := float(Spiel.art(a).r) * 0.8
	var rb := float(Spiel.art(b).r) * 0.8
	weg[0] = weg[0].move_toward(weg[1], minf(ra, weg[0].distance_to(weg[1]) * 0.4))
	weg[-1] = weg[-1].move_toward(weg[-2], minf(rb, weg[-1].distance_to(weg[-2]) * 0.4))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if wie == Leitungsart.KABEL:
		var alt := Vector3.INF
		for i in weg.size() - 1:
			var n := maxi(1, ceili(weg[i].distance_to(weg[i + 1]) / 2.0))
			for k in n + 1:
				var q := weg[i].lerp(weg[i + 1], float(k) / n)
				var o := Vector3(q.x, maxf(land.boden(q.x, q.y), Land.SPIEGEL) + 0.4, q.y)
				if alt != Vector3.INF and k % 2 == 1:
					_balken(st, alt, o, 0.3)
				alt = o
	else:
		var art := "mast_%s_2" % Leitungen.EBENE[v] if wie == Leitungsart.DOPPELT else Stuetzen.mast([v])
		var stellen: Array[Transform3D] = []
		for i in weg.size() - 1:
			var u := (weg[i + 1] - weg[i]).normalized()
			var n := maxi(1, roundi(weg[i].distance_to(weg[i + 1]) / Leitungen.ABSTAND[v]))
			for k in n + (1 if i == weg.size() - 2 else 0):
				var q := weg[i].lerp(weg[i + 1], float(k) / n)
				stellen.append(Transform3D(Basis(Vector3.UP, atan2(-u.x, -u.y)).scaled(Vector3.ONE * Stuetzen.mass()), Vector3(q.x, land.boden(q.x, q.y), q.y)))
		var sitze := Stuetzen.sitze(art)
		for i in stellen.size() - 1:
			for s in sitze:
				var o := stellen[i] * s
				var z := stellen[i + 1] * s
				var tief := Vector3(0, -Leitungen.HANG[v], 0)
				_balken(st, o, (o + z) * 0.5 + tief, 0.07 + v * 0.03)
				_balken(st, (o + z) * 0.5 + tief, z, 0.07 + v * 0.03)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Stuetzen.netz(art)
		mm.instance_count = stellen.size()
		for i in stellen.size():
			mm.set_instance_transform(i, stellen[i])
		var g := MultiMeshInstance3D.new()
		g.multimesh = mm
		g.material_override = _stoff
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(g)
	var s := MeshInstance3D.new()
	s.mesh = st.commit()
	s.material_override = _seil
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(s)


static func _balken(st: SurfaceTool, a: Vector3, b: Vector3, dick: float) -> void:
	var u := (b - a).normalized()
	var n := u.cross(Vector3.UP).normalized() * dick
	var h := Vector3.UP * dick
	for r: Array in [[n, h], [h, -n], [-n, -h], [-h, n]]:
		for q: Vector3 in [a + r[0], b + r[0], b + r[1], a + r[0], b + r[1], a + r[1]]:
			st.add_vertex(q)

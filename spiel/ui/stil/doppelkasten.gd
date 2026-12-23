class_name Doppelkasten
extends StyleBox
## Flaeche mit weichem Schatten und einem feinen Umriss auf der Kante. Grundform von allem ausser der Leiste.

## Radius je Ecke: oben links, oben rechts, unten rechts, unten links. 0 am Bildschirmrand.
var ecken := Vector4.ONE * Werte.RUND_AUSSEN
## Welche Seiten einen Umriss haben: links, oben, rechts, unten
var seiten: Array[bool] = [true, true, true, true]
var umriss := Werte.KONTUR
var _grund := StyleBoxFlat.new()


static func neu(ecken_: Vector4 = Vector4.ONE * Werte.RUND_AUSSEN, seiten_: Array[bool] = [true, true, true, true], innen: Vector4 = Vector4(16, 12, 16, 14)) -> Doppelkasten:
	var d := Doppelkasten.new()
	d.ecken = ecken_
	d.seiten = seiten_
	var g := d._grund
	g.bg_color = Werte.FLAECHE
	g.corner_radius_top_left = int(ecken_.x)
	g.corner_radius_top_right = int(ecken_.y)
	g.corner_radius_bottom_right = int(ecken_.z)
	g.corner_radius_bottom_left = int(ecken_.w)
	g.corner_detail = 10
	g.shadow_color = Color(Werte.SCHATTEN, 0.17)
	g.shadow_size = 14
	g.shadow_offset = Vector2(0, 2)
	d.content_margin_left = innen.x + (Werte.KANTE if seiten_[0] else 0.0)
	d.content_margin_top = innen.y + (Werte.KANTE if seiten_[1] else 0.0)
	d.content_margin_right = innen.z + (Werte.KANTE if seiten_[2] else 0.0)
	d.content_margin_bottom = innen.w + (Werte.KANTE if seiten_[3] else 0.0)
	return d


func _draw(ziel: RID, r: Rect2) -> void:
	_grund.draw(ziel, r)
	var v := Werte.VERSATZ
	## Offene Seiten laufen ueber den Rand hinaus und werden dort abgeschnitten.
	var i := Rect2(r.position + Vector2(v if seiten[0] else 0.0, v if seiten[1] else 0.0), Vector2.ZERO)
	i.end = r.end - Vector2(v if seiten[2] else 0.0, v if seiten[3] else 0.0)
	var e := Vector4(maxf(0.0, ecken.x - v), maxf(0.0, ecken.y - v), maxf(0.0, ecken.z - v), maxf(0.0, ecken.w - v))
	var p := Form.rechteck(i, e)
	p.append(p[0])
	var farbe := PackedColorArray([umriss])
	if not seiten.has(false):
		RenderingServer.canvas_item_add_polyline(ziel, p, farbe, Werte.STRICH, true)
		return
	## Strecken auf offenen Seiten auslassen
	var zug := PackedVector2Array()
	for k in p.size() - 1:
		var a := p[k]
		var b := p[k + 1]
		var offen: bool = (not seiten[0] and is_equal_approx(a.x, i.position.x) and is_equal_approx(b.x, i.position.x)) \
			or (not seiten[1] and is_equal_approx(a.y, i.position.y) and is_equal_approx(b.y, i.position.y)) \
			or (not seiten[2] and is_equal_approx(a.x, i.end.x) and is_equal_approx(b.x, i.end.x)) \
			or (not seiten[3] and is_equal_approx(a.y, i.end.y) and is_equal_approx(b.y, i.end.y))
		if offen:
			if zug.size() > 1:
				RenderingServer.canvas_item_add_polyline(ziel, zug, farbe, Werte.STRICH, true)
			zug = PackedVector2Array()
			continue
		if zug.is_empty():
			zug.append(a)
		zug.append(b)
	if zug.size() > 1:
		RenderingServer.canvas_item_add_polyline(ziel, zug, farbe, Werte.STRICH, true)

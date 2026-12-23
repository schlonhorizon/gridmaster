class_name Firma
extends Fenster
## Faehigkeiten in vier Abteilungen, darunter die Meilensteine.


func zeige() -> void:
	oeffne(1060, 0.4)
	_baue()


func _baue() -> void:
	Thema.leere(inhalt)
	var p := int(Spiel.s.pt)
	titel(Texte.t("firma.titel"), Texte.t("firma.punkte_0" if p == 0 else "firma.punkte_1" if p == 1 else "firma.punkte_n", [p]))
	var r := Thema.reihe(14)
	inhalt.add_child(r)
	var firma: Dictionary = Spiel.R.firma()
	for abt: String in firma:
		var v := Thema.stapel(0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var k := Thema.text(Texte.t("firma." + abt), 16, 700)
		k.custom_minimum_size.y = 28
		v.add_child(k)
		var erst := true
		for x: Dictionary in firma[abt]:
			if not erst:
				var s := ColorRect.new()
				s.color = Thema.GRUEN if Spiel.hat(x.id) else Color("#22303c40")
				s.custom_minimum_size = Vector2(3, 12)
				s.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
				v.add_child(s)
			erst = false
			v.add_child(_karte(x))
		r.add_child(v)
	inhalt.add_child(Thema.strich())
	inhalt.add_child(Thema.text(Texte.t("firma.ziele"), 16, 700))
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 6)
	inhalt.add_child(g)
	for m: Dictionary in Spiel.R.meilensteine():
		var an := bool(Spiel.s.ms.get(m.id, 0))
		var c := PanelContainer.new()
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.add_theme_stylebox_override("panel", Thema.kasten(Color("#dcefe5") if an else Color("#f3eee3"), 4, Vector2(10, 5)))
		var v := Thema.stapel(-1)
		v.add_child(Thema.text(Texte.t("ziel." + m.id), 14, 600, Thema.GRUEN if an else Thema.TINTE))
		v.add_child(Thema.text(Texte.t("firma.geschafft") if an else Texte.t("ziel." + m.id + ".d"), 12, 500, Thema.LEISE))
		c.add_child(v)
		g.add_child(c)


func _karte(x: Dictionary) -> Button:
	var hat := Spiel.hat(x.id)
	var g: String = Spiel.R.darf_lernen(Spiel.s, x.id)
	var b := Thema.knopf("", func() -> void:
		if Spiel.lerne(x.id):
			_baue())
	b.disabled = not g.is_empty()
	b.custom_minimum_size.y = 84
	var grund := Color("#dcefe5") if hat else Color("#ffeec2") if g.is_empty() else Color("#f3eee3")
	var rand := Thema.GRUEN if hat else Thema.GELB if g.is_empty() else Color("#22303c22")
	for z: String in ["normal", "disabled"]:
		b.add_theme_stylebox_override(z, Thema.kasten(grund, 5, Vector2(10, 8), rand, 2 if hat or g.is_empty() else 1))
	b.add_theme_stylebox_override("hover", Thema.kasten(Color("#ffe3a3"), 5, Vector2(10, 8), Thema.GELB, 2))
	var v := Thema.stapel(1)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 0)
	v.offset_left = 12
	v.offset_right = -10
	v.offset_top = 8
	v.offset_bottom = -6
	v.add_child(Thema.text(Texte.t("koennen." + x.id), 15, 700, Thema.TINTE))
	v.add_child(Thema.text(Texte.t("koennen." + x.id + ".d"), 13, 500, Thema.LEISE, true))
	var u := Texte.t("firma.aktiv") if hat else ""
	if not hat:
		if g.begins_with("grund.erst_faehigkeit"):
			u = Texte.t("grund.erst_faehigkeit", [Texte.t("koennen." + RegelnDaten.faehigkeit(x.id).prev)])
		else:
			u = Texte.t("firma.kosten_1" if int(x.c) == 1 else "firma.kosten_n", [int(x.c)])
	v.add_child(Thema.text(u, 13, 600, Thema.GRUEN if hat else Thema.TINTE if g.is_empty() else Thema.LEISE))
	b.add_child(v)
	return b

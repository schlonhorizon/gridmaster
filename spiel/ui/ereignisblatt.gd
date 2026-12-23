class_name Ereignisblatt
extends RefCounted
## Was ein Ereignis diesen Spieler im Monat kostet, wie lange es dauert und was sich tun laesst. Zahlen aus Regeln.ereignisinfo.


static func fuelle(v: Container, id: String, breit: float) -> void:
	var e: Dictionary = Spiel.R.ereignisinfo(Spiel.s, id)
	if e.is_empty():
		return
	var w := float(e.wirkung_monat)
	v.add_child(Zeile.neu(Texte.t("ereignis.kostet" if w <= 0.0 else "ereignis.bringt"), Texte.t("ereignis.nichts") if absf(w) < 0.5 else Texte.t("ecke.geld_monat", [Texte.geld(absf(w))]), Werte.TEXT if absf(w) < 0.5 else Werte.ROT if w < 0.0 else Werte.GUT))
	v.add_child(Zeile.neu(Texte.t("ereignis.dauer"), Texte.monate(int(e.dauer))))
	_liste(v, "ereignis.ursachen", e.ursachen, breit)
	_liste(v, "ereignis.massnahmen", e.massnahmen, breit)


static func _liste(v: Container, titel: String, liste: Array, breit: float) -> void:
	if liste.is_empty():
		return
	v.add_child(Stil.strich())
	v.add_child(Stil.text(Texte.t(titel), "Fett"))
	for k: String in liste:
		v.add_child(Stil.text(Texte.t(k), "Leise", Color.TRANSPARENT, breit))

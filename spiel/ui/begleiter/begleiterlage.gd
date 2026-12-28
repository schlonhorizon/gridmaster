class_name Begleiterlage
extends RefCounted
## Die eine Stelle, die Bedingungen aus begleiter.json prueft. Eine neue Art von Bedingung ist hier eine neue Funktion:
## b_NAME fuer „name:wert“, z_NAME fuer „name>=zahl“, e_NAME fuer „ereignis:name“, m_NAME fuer „moeglich:name“.

## „Bald beginnt der Winter“ stimmt nur von September bis November.
const NUR_IM_HERBST := ["vorsorge"]
const LEITUNGSARTEN := ["kabel", "zweites_system", "leitung110"]
const LAGER := ["lager_k", "lager_g", "lager_o"]
const ORTSARTEN := ["kraftwerk", "lager"]
const SEITEN := ["uebersicht", "auftraege", "strom", "werke", "netz", "kunden", "rohstoffe", "geld", "finanzen", "bau", "umwelt"]
const FENSTER := ["leitwarte", "netzplan", "planung", "bauen", "karten", "entwicklung", "baustellen", "projektkredit", "anleihe", "foerderung", "baufirma", "anfrage", "tafel:reserve", "lieferanten"]
## Ereignisse, die die Regeln am Monatsende melden. Sie gelten bis zum Ende des naechsten Monats.
const REGELEREIGNISSE := ["alter_hinweis", "ausbau", "bau_nachforderung", "bau_verzug", "bauvertrag_ende", "defekt", "feed", "importvertrag_ende", "join", "krisend", "kraftwerk_ohne_brennstoff", "kunde_kuendigt", "lieferausfall", "lizenz_warnung", "mangel_warnung", "mod", "mod_gestartet", "mod_verschoben", "oekostrom_knapp", "plan_fertig", "projekt_verwertet", "reserve_knapp", "umwelt_strafe", "vertrag", "vorrat_knapp", "wachs", "wunsch_neu", "wunsch_erfuellt", "ziel"]

var ui: Oberflaeche
## Was die Regeln zuletzt gemeldet haben: Art -> {m, e}
var _gemeldet: Dictionary = {}
## Teures wird je Spielstand nur einmal gerechnet.
var _merk: Dictionary = {}
var _nr := -1


func melde(liste: Array) -> void:
	for e: Dictionary in liste:
		_gemeldet[str(e.t)] = {m = int(Spiel.s.m), e = e}


func vergiss() -> void:
	_gemeldet.clear()


func alle(e: Dictionary) -> bool:
	return (e.get("wenn", []) as Array).all(stimmt)


func stimmt(b: String) -> bool:
	var n := Begleiterdatei.zahl(b)
	if not n.is_empty():
		return has_method("z_" + str(n[0])) and float(call("z_" + str(n[0]))) >= float(n[1])
	var z := Begleiterdatei.zerlege(b)
	var f := "b_" + str(z[0])
	if not has_method(f):
		return false
	if (z[1] as Array).is_empty():
		return call(f, "")
	return (z[1] as Array).any(func(x: String) -> bool: return call(f, x))


## Etwas, das der Spieler selbst aufmacht oder in die Hand nimmt
static func ist_klick(b: String) -> bool:
	return b.begins_with("gewaehlt:") or b.begins_with("offen:") or b.begins_with("markiert:")


## Trifft ein Thema gerade zu? "klick", weil jemand es selbst aufgemacht hat, "spiel" durch das Spiel, sonst leer.
func anlass(e: Dictionary) -> String:
	if e.id in NUR_IM_HERBST and RegelnDaten.jahreszeit(int(Spiel.s.m)) != 2:
		return ""
	var wie := ""
	var wenn: Array = e.get("wenn", [])
	if not wenn.is_empty() and wenn.all(_jetzt):
		wie = "klick" if wenn.any(ist_klick) else "spiel"
	for b: String in e.get("auch", []):
		if wie != "klick" and _jetzt(b):
			wie = "klick" if ist_klick(b) else "spiel"
	return wie


## Ein Thema zu einem Bauwerk kommt, waehrend man es in der Hand hat, nicht danach.
func _jetzt(b: String) -> bool:
	return (Begleiterdatei.zerlege(b)[1] as Array).any(in_der_hand) if b.begins_with("gewaehlt:") else stimmt(b)


func _einmal(k: String, rechne: Callable) -> Variant:
	if _nr != Spiel.stand_nummer():
		_nr = Spiel.stand_nummer()
		_merk.clear()
	if not _merk.has(k):
		_merk[k] = rechne.call()
	return _merk[k]


# ---------- Bedingungen ----------
func b_spielbeginn(_x: String) -> bool:
	return true


static func _ist(k: String, x: String) -> bool:
	return k == x or Spiel.arten.has(k) and Spiel.arten[k].get("modell", "") == x


## In der Hand oder schon gebaut. Wer es laengst hat, muss es nicht noch einmal waehlen.
func b_gewaehlt(x: String) -> bool:
	return in_der_hand(x) or b_beauftragt(x)


func in_der_hand(x: String) -> bool:
	var b := ui.bed.bauen
	match x:
		"kabel":
			return b.wie == Leitungsart.KABEL
		"zweites_system":
			return b.wie == Leitungsart.DOPPELT
		"leitung110":
			return ui.leiste.bereich == "bauen" and ui.leiste.bauen.wahl is int and int(ui.leiste.bauen.wahl) == 1 and not LeisteBauen.gesperrt(1)
	return not b.werkzeug.is_empty() and _ist(b.werkzeug, x)


func b_markiert(x: String) -> bool:
	var z := ui.bed.bauen.zellen
	return _ist(z.art, x) and not z.wahl.is_empty() and not z.zieht() or b_beauftragt(x)


func b_schritt(x: String) -> bool:
	return (Begleiter.stand().weg as Dictionary).has(x)


## Eigene Bauwerke dieser Art, ohne die vom Spielanfang
static func bauwerke(x: String) -> Array:
	return Spiel.s.sites.keys().filter(func(id: String) -> bool:
		var w := Spiel.ort(id)
		return _ist(str(w.k), x) and Spiel.meins(w) and not id in ["akw", "netz_start"] and (not w.has("zellen") or (w.zellen as Array).any(func(z: Dictionary) -> bool: return z.st in ["ok", "bau"])))


func b_beauftragt(x: String) -> bool:
	return not bauwerke(x).is_empty()


static func hat_leitung(id: String) -> bool:
	return not Spiel.leitungen_von(id).is_empty()


## Bei Flaute stehen die Windraeder still, dann liefert auch ein fertiger Park nichts.
func b_liefert(x: String) -> bool:
	return am_netz(x) and not (x in ["windpark", "seepark"] and Spiel.s.wx.get("calm", 0))


static func am_netz(x: String) -> bool:
	return bauwerke(x).any(func(id: String) -> bool:
		var w := Spiel.ort(id)
		return w.st == "ok" and (not w.has("zellen") or (w.zellen as Array).any(func(z: Dictionary) -> bool: return z.st == "ok")) and Spiel.leitungen_von(id).any(func(l: Dictionary) -> bool: return l.st == "ok"))


## Eine Leitung, die der Spieler gezogen hat. Die zum Netzanschluss liegt von Anfang an.
func b_geplant(_x: String) -> bool:
	return Spiel.s.lines.any(func(l: Dictionary) -> bool: return Spiel.art(Spiel.ort(l.a)).t == "c" or Spiel.art(Spiel.ort(l.b)).t == "c")


func b_verbunden(x: String) -> bool:
	return Spiel.s.sites.has(x) and hat_leitung(x)


func b_versorgt(x: String) -> bool:
	return bool(Spiel.ort(x).get("on", 0)) and Spiel.d.get("cust", {}).has(x)


func b_offen(x: String) -> bool:
	return ui.ist_offen(x)


func b_zu(x: String) -> bool:
	return not ui.ist_offen(x)


func b_ereignis(x: String) -> bool:
	if has_method("e_" + x):
		return call("e_" + x)
	return _gemeldet.has(x) and int(Spiel.s.m) <= int(_gemeldet[x].m) + 1


func b_kaufbar(_x: String) -> bool:
	return not feld().is_empty()


func b_moeglich(x: String) -> bool:
	return has_method("m_" + x) and call("m_" + x)


# ---------- Zahlen ----------
func z_monat() -> float:
	return int(Spiel.s.m)


func z_uhr() -> float:
	return Spiel.zeit


func z_orte() -> float:
	return (Spiel.d.get("cust", {}) as Dictionary).size()


func z_punkte() -> float:
	return int(Spiel.s.pt)


## Der wievielte Monat mit fehlendem Strom es ist
func z_mangel() -> float:
	## Liegt es nur an einer umgestuerzten Leitung, ist es keine dauerhafte Luecke.
	if Spiel.nur_leitung():
		return 0.0
	var x := mangel()
	return 0.0 if x.is_empty() else int(Spiel.s.m) - int(x.seit) + 1


# ---------- Ereignisse ----------
## Ohne eigene Windraeder merkt niemand etwas davon.
func e_flaute() -> bool:
	return bool(Spiel.s.wx.get("calm", 0)) and hat_wind()


func hat_wind() -> bool:
	return am_netz("windpark") or am_netz("seepark")


func e_lieferausfall() -> bool:
	return _gemeldet.has("lieferausfall") and int(Spiel.s.m) <= int(_gemeldet.lieferausfall.m) + 1 and Brennstoff.trifft_uns(str(_gemeldet.lieferausfall.e.lieferant), str(_gemeldet.lieferausfall.e.roh))


func e_hitze() -> bool:
	return bool(Spiel.s.wx.get("hitze", 0))


func e_kaelte() -> bool:
	return float(Spiel.s.wx.get("cold", 1.0)) > 1.05


func e_krise() -> bool:
	return int(Spiel.s.get("kris", 0)) > 0 and float(_einmal("krise", func() -> float: return absf(float(Spiel.R.ereignisinfo(Spiel.s, "krise").get("wirkung_monat", 0.0))))) > 0.5


func e_sturmschaden() -> bool:
	## Aiden sagt, dass der Bautrupp schon unterwegs ist. Das stimmt erst mit einer laufenden Reparatur.
	return not umgestuerzt().is_empty() and umgestuerzt().all(func(l: Dictionary) -> bool: return Spiel.reparatur(l).laeuft)


func e_anfrage() -> bool:
	return not anfrage().is_empty()


func e_export() -> bool:
	## Oben in der Leiste soll dann auch wirklich Export stehen.
	return Spiel.d.has("exp") and Spiel.jetzt("exp") > 0.3 and Strombild.summe(Spiel.d.exp) > 1.0


func e_abregeln() -> bool:
	return hat_wind() and Spiel.jetzt("lost") > 0.1 and Spiel.d.has("load") and not Spiel.strom.abregeln.is_empty() and float(_einmal("abregeln", func() -> float: return Strombild.summe(Strombild.form(Spiel.d).abgeregelt))) > 1.0


func e_leitung_voll() -> bool:
	return volle() >= 0


## Ab 80 % in der staerksten Stunde
func e_leitung_knapp() -> bool:
	var l := vollste()
	return not l.is_empty() and Spiel.spitze_linie(l) >= Spiel.kapazitaet(l) * 0.8


## Das Dorfkraftwerk ist von Anfang an alt. Im ersten halben Jahr gibt es Wichtigeres.
const ALTER_AB := 8


func e_alter() -> bool:
	return not altes().is_empty()


func altes() -> String:
	if int(Spiel.s.m) >= ALTER_AB:
		for x: Dictionary in Spiel.alter:
			if int(x.geplant) < 0 and not Spiel.ort(x.id).is_empty():
				return x.id
	return ""


func e_umwelt() -> bool:
	return b_ereignis("umwelt_strafe")


# ---------- Moeglich ----------
func m_oekotarif() -> bool:
	return _einmal("oekotarif", func() -> bool:
		return int(Spiel.s.m) >= 12 and (Spiel.d.get("cust", {}) as Dictionary).keys().any(func(id: String) -> bool: return Spiel.R.darf_tarif(Spiel.s, id, "gruen").is_empty() and float(Spiel.R.gruenstrom(Spiel.s).get("frei_jahr", 0.0)) > 1.0))


func m_abschaltvertrag() -> bool:
	return Ideen.an("abschaltvertrag") and not abschaltbar().is_empty()


# ---------- Um wen es geht ----------
func umgestuerzt() -> Array:
	return Spiel.s.lines.filter(func(l: Dictionary) -> bool: return Spiel.liegt(l))


## Ein Betrieb, der gross genug fuer einen Abschaltvertrag ist
func abschaltbar() -> String:
	return _einmal("abschaltbar", func() -> String:
		for id: String in Spiel.d.get("cust", {}):
			var w := Spiel.ort(id)
			if not w.is_empty() and Spiel.art(w).g != "Wohnen" and float(w.get("mw", 0.0)) >= 4.0 and not w.get("abschaltbar", 0):
				return id
		return "")


func mangel() -> Dictionary:
	return _einmal("mangel", func() -> Dictionary:
		var best := {}
		for x: Dictionary in Spiel.mangel:
			if best.is_empty() or int(x.seit) < int(best.seit):
				best = x
		return best)


func volle() -> int:
	return _einmal("volle", func() -> int:
		for l: Dictionary in Spiel.s.lines:
			if l.st == "ok" and not Spiel.liegt(l) and Spiel.spitze_linie(l) > Spiel.kapazitaet(l) * 0.985:
				return int(l.id)
		return -1)


## Die Leitung, die ihrer Grenze am naechsten ist
func vollste() -> Dictionary:
	return _einmal("vollste", func() -> Dictionary:
		var best := {}
		var hoch := -1.0
		for l: Dictionary in Spiel.s.lines:
			var x := Spiel.spitze_linie(l) / maxf(0.1, Spiel.kapazitaet(l)) if l.st == "ok" else -1.0
			if x > hoch:
				hoch = x
				best = l
		return best)


func anfrage() -> Dictionary:
	if ui.anfrage.offen:
		return Anfragefenster.frage(ui.anfrage.offen).merged({name = Anfragefenster.frage(ui.anfrage.offen).get("n", "")})
	return _einmal("anfrage", func() -> Dictionary:
		for a: Dictionary in Auftragsblatt.alle():
			if a.status == "neu" and a.art == "bauplatz":
				return a
		return {})


func feld() -> String:
	return _einmal("feld", func() -> String:
		if int(Spiel.s.m) < 10:
			return ""
		for id: String in Spiel.felder():
			if Spiel.am_rand(id) and Spiel.R.darf_feld(Spiel.s, id).is_empty():
				return id
		return "")


## Das Lager, das als Erstes leer ist
func knappes_lager() -> Dictionary:
	return _einmal("lager", func() -> Dictionary:
		var best := {}
		for l: Dictionary in Brennstoff.lager():
			if best.is_empty() or float(l.reicht_monate) < float(best.reicht_monate):
				best = l
		return best)


func parks() -> Array:
	return Spiel.s.sites.keys().filter(func(id: String) -> bool: return Spiel.ort(id).has("zellen") and Spiel.meins(Spiel.ort(id)))


func gemeldet(x: String) -> Dictionary:
	return _gemeldet.get(x, {}).get("e", {})

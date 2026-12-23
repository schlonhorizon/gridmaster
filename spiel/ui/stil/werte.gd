class_name Werte
extends RefCounted
## Alle Farben, Groessen, Abstaende und Zeiten der Oberflaeche. Nur hier aendern.
## Vorlage: docs/entwuerfe/Kompakt.dc.html bei 2560 x 1440.

# ---------- Flaechen und Text ----------
## Der Grundton. Steht nur hier, damit er sich spaeter mit einer Zeile aendern laesst.
const FLAECHE := Color("#393e43")
const INNEN := Color("#4a5056")
const KONTUR := Color("#7b838b")
const TEXT := Color("#ffffff")
const LEISE := Color("#dde1e5")
const SCHATTEN := Color("#14181c")
## Legt sich hinter Entscheidungsfenstern ueber die Welt.
const SCHLEIER := Color("#14181c66")

# ---------- Bedeutung ----------
const STROM := Color("#ffc933")
const STROM_KANTE := Color("#e0a413")
const AUF_STROM := Color("#243640")
const ROT := Color("#ffab99")
const WARN := Color("#ffd36b")
const GUT := Color("#b4ecc6")
## Ring einer dringenden Frist, kraeftiger als der Text
const DRINGEND := Color("#e2543f")
## Kraeftiges Gruen und Rot fuer Vorschauen in der Welt
const JA := Color("#1d9a6c")
const NEIN := Color("#d0402b")

const QUELLE := {
	solar = Color("#ffcf3a"), wind = Color("#7fdcd0"), wasser = Color("#3f97d6"), atom = Color("#f7b0cf"),
	braun = Color("#b8622e"), kohle = Color("#c3cdcb"), gas = Color("#f0914a"), bat = Color("#35b485"), imp = Color("#a78bf5"),
	bio = Color("#a5cf4f"), geo = Color("#d4568c"), oel = Color("#8f7350"), psw = Color("#1f93a6"),
}

## Wappen der Baufirmen: Grund und Zeichen
const FIRMA := {
	firma_1 = [Color("#2f6b57"), Color("#f4e7c3")], firma_2 = [Color("#8c3a2e"), Color("#f7dcc8")],
	firma_3 = [Color("#2d6f8f"), Color("#e3f4ef")], firma_4 = [Color("#c98a1b"), Color("#2c2417")],
}

# ---------- Netzplan ----------
const PLAN_GRUND := Color("#d8dadc")
const PLAN_FELD := Color("#ffffff")
const PLAN_FREMD := Color("#e5e7e9")
const PLAN_KANTE := Color("#b3b8bd")
const PLAN_WASSER := Color("#c4d5da")
const PLAN_LINIE := Color("#2c3136")
const PLAN_BAU := Color("#9aa1a7")
const PLAN_KNAPP := Color("#e88a12")
const PLAN_VOLL := Color("#d63a26")
const PLAN_KUNDE := Color("#ffffff")

## Dunkler Verlauf hinter dem Hauptmenue
const SCHATTEN_MENUE := Color("#1c2024")
## Licht fuer die Bilder der Bauwerke
const LICHT_HIMMEL := Color("#dfe8f2")
const LICHT_MAST := Color(1.75, 1.75, 1.75)
const LICHT_SONNE := Color("#fff1d8")

# ---------- Schrift ----------
const GROSS := 18
const NORMAL := 16
const KLEIN := 14
## Nur die Beschriftung im Sechseck
const KNOPF := 19
## Nur die Kennzahlen im Fluegel, wie im Entwurf
const FLUEGEL := 15
## Nur Name und Schlagzeile der Zeitung, eine Idee mit Schalter
const ZEITUNG := 34
const SCHLAGZEILE := 26

const MITTEL := 500
const FETT := 600
const STARK := 700

# ---------- Abstaende und Formen ----------
const ABSTAND := 8
const RAND := 16
const RUND_AUSSEN := 18.0
const RUND_INNEN := 12.0
const RUND_KNOPF := 9.0
const STRICH := 1.5
## Der Umriss liegt mit seiner Aussenseite genau auf der Kante.
const VERSATZ := STRICH * 0.5
## Zusaetzliche Luft an Seiten mit Umriss
const KANTE := 5.0
const SYMBOL_STRICH := 2.2

# ---------- Zeiten in Sekunden ----------
## Traegheit der weichen Bewegung: nach 0,06 s sind 63 % geschafft, nach 0,25 s fast alles.
const TRAEGE := 0.062
const TIPP_NACH := 0.3
const KURZ := 0.12
const LANG := 0.25

# ---------- Deckkraft ----------
const GESPERRT := 0.42
const AUS := 0.5

class_name Werte
extends RefCounted
## Alle Farben, Groessen, Abstaende und Zeiten der Oberflaeche. Nur hier aendern.
## Vorlage: docs/entwuerfe/Kompakt.dc.html bei 2560 x 1440.

# ---------- Flaechen und Text ----------
## Der Grundton. Steht nur hier, damit er sich spaeter mit einer Zeile aendern laesst.
const FLAECHE := Color("#3a4542")
const INNEN := Color("#4a5652")
const KONTUR := Color("#76847e")
const TEXT := Color("#ffffff")
const LEISE := Color("#dde4e0")
const SCHATTEN := Color("#142428")
## Legt sich hinter Entscheidungsfenstern ueber die Welt.
const SCHLEIER := Color("#14201e66")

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
}

# ---------- Netzplan ----------
const PLAN_GRUND := Color("#d9dcd8")
const PLAN_FELD := Color("#ffffff")
const PLAN_FREMD := Color("#e6e8e4")
const PLAN_KANTE := Color("#b4bcb6")
const PLAN_WASSER := Color("#c4d5da")
const PLAN_LINIE := Color("#2c3835")
const PLAN_BAU := Color("#9aa5a0")
const PLAN_KNAPP := Color("#e88a12")
const PLAN_VOLL := Color("#d63a26")
const PLAN_KUNDE := Color("#ffffff")

## Dunkler Verlauf hinter dem Hauptmenue
const SCHATTEN_MENUE := Color("#1c2422")
## Licht fuer die Bilder der Bauwerke
const LICHT_HIMMEL := Color("#dfe8f2")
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
## Die zweite Linie laeuft so weit innen mit.
const VERSATZ := 6.0
const STRICH := 1.5
const SYMBOL_STRICH := 2.2

# ---------- Zeiten in Sekunden ----------
## Traegheit der weichen Bewegung: nach 0,06 s sind 63 % geschafft, nach 0,25 s fast alles.
const TRAEGE := 0.062
const TIPP_NACH := 0.3
const KURZ := 0.12
const LANG := 0.25

# ---------- Deckkraft ----------
const GESPERRT := 0.32
const AUS := 0.5

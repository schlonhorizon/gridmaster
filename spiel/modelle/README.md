# Modellgalerie

Im Projektverzeichnis oberhalb von `spiel/` mit Godot 4.8 Standard starten.

```sh
godot --path spiel res://modelle/galerie.tscn
godot --path spiel res://modelle/galerie.tscn -- --gruppe=netz --bild=res://../docs/bilder/modelle/netz.png
godot --path spiel res://modelle/galerie.tscn -- --gruppe=haeuser --nacht --aus --bild=user://ausfall.png
godot --path spiel res://modelle/galerie.tscn -- --ordner=user://modellbilder
```

Unter Windows kann `godot` durch `.\.werkzeuge\Godot_v4.8-stable_win64_console.exe` ersetzt werden.
Bilder brauchen einen Grafiktreiber. Für Linux ohne Bildschirm eignet sich `xvfb-run godot --rendering-driver opengl3`.

| Taste | Funktion |
| --- | --- |
| ← und → | Gruppe wechseln |
| Pos1 | Gesamtansicht |
| Q und E | Kamera drehen |
| N | Tag oder Nacht |
| S | Stromversorgung umschalten |
| 0 bis 3 | Anzahl sichtbarer Speichersegmente, auch über `--ladung=2` wählbar |
| Esc | Beenden |

`--gruppe` nimmt auch einzelne Modellschlüssel an. Bei gleichnamigen Gruppen hat die Gruppe Vorrang.
Mit `--winkel=28` wird die Blickrichtung in Grad gewählt. Die Kamera blickt aus 40 Grad Neigung in der
Gruppenansicht aus 60 Einheiten Abstand auf die Modelle. Der orthogonale Bildausschnitt passt sich an.
`--saat=1` wählt eine Farbvariante. `--ordner` rendert die Übersicht und alle Gruppen in einem Durchgang.
Dateipfade können absolut sein oder mit `res://` oder `user://` beginnen.

Die Galerie ist eine eigene Testszene ohne Spielregeln. Sie überschreibt das Material pro Knoten,
sodass die Modelle weiterhin ihr gemeinsames Material behalten. Der Testshader wertet für Fenster
die Vertexfarbe mit Alpha 0 aus. Die Schilder zeigen direkt die technischen Schlüssel.

## Symbole

Die 52 eigenen SVGs unter `res://modelle/symbole/` haben eine transparente Fläche von
48 × 48 Pixeln und weiße Konturen und Flächen. In Godot über `self_modulate` einfärben.
Die Gruppe `symbole` zeigt die importierten Texturen in 48, 32 und 18 Pixeln.
Mit `--stromsymbole` zeigt sie nur die acht Zeichen für die Stromübersicht.
Mit N wechselt der Hintergrund zwischen hell und dunkel.

## Prüfung

```sh
godot --headless --path spiel --import
godot --headless --path spiel --quit-after 5
godot --headless --path spiel --script res://modelle/pruefe_modelle.gd -- --details
```

Ohne `-- --details` erscheint nur die Zusammenfassung. Ein Fehler führt zum Rückgabewert 1.
Das Skript prüft den vollständigen Schlüsselsatz, alle Saatvarianten, Dreiecke, Normalen,
Bodenkontakt, Radien einschließlich der Rotorkreise, Fenster, Sonderknoten, Seilpunkte,
gemeinsam genutzte Meshes, getrennt schaltbare Materialien und die importierten SVGs.
Die Tabellenradien gelten für die gesamte Geometrie in der XZ-Ebene. Für Modelle ohne
eigenen Tabellenwert sind die zusätzlichen Prüfgrenzen im Skript vermerkt.

## Zusätzliche Einzelmeshes

`Modelle.arten()` listet die Pflichtmodelle und die zusätzlichen eindeutigen Schlüssel
aus `Modelle.ZUSAETZE`. Die Ergänzungen können mit `erzeuge` oder `netz` abgerufen werden.
Die Gruppe `baustufen` vergleicht `baustelle_1` (Aushub), `baustelle_2` (Rohbau) und
`baustelle_3` (Ausbau). Der bisherige Schlüssel `baustelle` steht für den Rohbau.
Die Wahl der Stufe bleibt unabhängig von der Saat.

Vier zusätzliche Dorfgebäude stehen unter `dorfhaus_1` bis `dorfhaus_4` bereit. Vorschau mit `--gruppe=dorf`.

## Kartenprobe

Für den Netzanschluss dient `--reihe=netz,netz_m,netz_g --felder`.
`Modelle.felder(k)` enthält nur regionale Felder. Bei `Modelle.aussenanschluss(k)`
ist `ort` der mittlere Seilpunkt in der Luft, `richtung` zeigt nach −Z.
Für die sechs Industriebetriebe den Modellschlüssel aus der Anfrage auch an
`Modelle.anschlussplaetze` übergeben.

Mit `--vergleich --reihe=dorfhaus_1,dorfhaus_1,fabrik,fabrik` ist jedes zweite
Gebäude ohne Strom. Für eine Nachtprobe `--zeit=23` ergänzen.
Bei Verbrauchern `Modelle.versorgungsstoff()` mit Instanzparameter `strom`
verwenden. Bei Häusergruppen `Modelle.versorgungsstoff(true)` verwenden,
mit Versorgung in `INSTANCE_CUSTOM.x` und Helligkeitsvariation in `.y`.
Je ein Material für alle Instanzen teilen. Die Vorschau lässt sich mit
`ausfallbild.gdshader` auf einem TextureRect abdunkeln.

`Modelle.dorfmodell(einwohner)` liefert einen der acht Schlüssel der Gruppe
`wachstum`. Das Modell bringt bereits Kirche und Häuser mit.
Die fünf Modelle in `verkehr` haben die lokale Fahrtrichtung +Z. Zum Drehen
auf der Karte dient `rotation.y = atan2(richtung.x, richtung.z)`.
Der Ursprung liegt auf Fahrbahn, Schienenoberkante oder Wasserspiegel.

```sh
godot --path spiel res://modelle/kartenprobe.tscn -- --reihe=wind,wind_m,wind_g --z=11 --abstand=15 --winkel=-6 --weite=46 --bild=user://wind.png
```

Die Prüfszene lädt Buchtal mit `Land`, `Licht`, `Spielkamera`, dem Baustoff der Welt und
`Groessen.erzeuge`. Darunter liegt die Vorschau aus `Modellbilder.male` in 76 × 64 Pixeln.
Sie erzeugt keinen Spielstand und trifft keine Bauentscheidungen. Die Platzierung ist ein
optischer Vergleich auf echtem Gelände. Für Seeanlagen eignet sich `--feld=bucht`.
`--x`, `--z` und `--abstand` steuern die Aufstellung. Kamera, Zeit und Ausgabe sind über
`--winkel`, `--neigung`, `--weite`, `--zeit`, `--monat` und `--format=1280x660` einstellbar.

Mit `--umbau` kommt vor jedem Werk die zusätzliche Montagefläche aus `Modelle.umbau(art)`
hinzu. Der Rückgabewert ist ein eigener, bereits in X und Z positionierter Knoten für
den bestehenden Ort. An Land die lokale Y-Position auf Bodenhöhe am Kran setzen, auf See
bleibt sie null. Beim Abschluss des Umbaus den Knoten wieder entfernen. Einzelmodelle
sind unter `umbau` und `umbau_see` abrufbar.

Mit `--anschluss` setzt die Probe am jeweils letzten Platz einen Anschluss in der
Reihenfolge MV, HV, EHV. Die Welt wählt pro Ort einmal aus
`Modelle.anschlussplaetze(schluessel, stufe)`. Position und Richtung gelten lokal.
Die Anschlussmodelle zeigen mit +Z nach außen. Der Kabelkanal läuft nach innen.

Mit `--reihe=sp,uw,uw3 --felder` belegt die Probe sechs der acht Felder je Anlage.
Die drei Punkte in `feld.seile` beziehen sich auf den Ursprung der Anlage, genau wie
`feld.ort`. Über `Modelle.felder(schluessel)` abrufen und einmal mit der Anlage
transformieren. Bei Doppelmasten enthält `Modelle.SEILPUNKTE` zuerst die drei
Punkte des ersten Systems, beim Mischmast die der höheren Spannung.

Für `--reihe=frachter,kutter --feld=bucht --kai` liegen die Modelle auf dem
Wasserspiegel. Bei Häfen liegt der Kai in Richtung +Z, bei Fahrzeugen ist +Z vorn.
Die Galeriegruppe `verkehr` zeigt alle fünf beweglichen Modelle.

Das Kartenbild im Hauptmenü lässt sich nach Änderungen an Buchtal erneuern.

```sh
godot --headless --path spiel --script res://modelle/menue/karte.gd
godot --headless --path spiel --import
```

## Straßen und Schienen

`Modelle.netz(k)` liefert ein geteiltes Mesh, `Modelle.Wege.punkte(k)` die lokalen
Anschlüsse auf Höhe 0,18. Ein Rasterfeld ist 8 × 8 groß. Norden liegt bei −Z.
Die Straße ist 2,06 breit, das Schotterbett 1,83 mit Schienenabstand 1,0.
Straßen und Gleise verwenden `strasse_` bzw. `gleis_` vor dem jeweiligen Namen.

| Teil | Verbindungspunkte in X/Z |
| --- | --- |
| gerade | (0,−4), (0,4) |
| kurve | (0,−4), (4,0), Viertelkreis um (4,−4) mit Radius 4 |
| abzweig | (0,−4), (0,4), (4,0), Weiche von −Z nach +X |
| kreuzung | (0,−4), (0,4), (4,0), (−4,0) |
| ende | (0,−4), vor dem Prellbock bei Z = 0 anhalten |
| bruecke | (0,−6), (0,6), Länge 12 und Außenbreite 2,47 |
| `bahnuebergang` ohne Präfix | Gleis (0,±4), Straße (±4,0) |

Um Y in Vierteldrehungen drehen und die Punkte mit demselben Transform abbilden.
Für Gelände pro Typ ein MultiMesh mit `use_custom_data = true` und dem Material
`res://modelle/weg.gdshader` nutzen. In den vier Farbkanälen die relativen Höhen
über dem Instanzursprung an den lokalen Ecken (−4,−4), (4,−4), (−4,4), (4,4)
übergeben. Die Weltpositionen vor der Höhenabfrage mit der Instanz drehen.
Benachbarte Teile müssen dieselben Kantenhöhen verwenden. Der Shader interpoliert
die Höhen an den Meshpunkten. Für steile Kuppen kleinere Abschnitte skalieren
und den Sichtbereich um die Höhendifferenz erweitern. Die Brücke bleibt waagerecht
mit vier Nullwerten. Auflager und Rampen sind geländeabhängig und separat zu setzen.
Die Kartenprobe zeigt `--wege` und mit `--fluss --x=27 --z=3 --winkel=87 --abstand=6`
beispielhafte Auflager für `--reihe=strasse_bruecke,gleis_bruecke`.

## Vorrat nach Runde 5

`Modelle.dorfmodell(einwohner)` bleibt unverändert. Der optionale zweite Parameter
ist 0 für das Kirchdorf, 1 für das Straßendorf oder 2 für das Uferdorf mit Mühle
nach +Z. Die Form beim Wachsen beibehalten. `Modelle.stadtmodell(art, stufe)`
nimmt `kstadt`, `stadt` oder `gstadt` und die Stufen 1 bis 4. Für den Anschluss
immer den gelieferten Schlüssel verwenden. Jedes dieser Modelle enthält die
gesamte Siedlung in einem Mesh.

`Modelle.setze_alter(werk, wert)` nach dem Setzen der regulären Materialien
aufrufen. Der Wert gehört zur Instanz. 0 zeigt den Neuzustand, 1 den höchsten
Verschleiß. Nach Modernisierung wieder 0 setzen. Das Alterungsbild lässt sich
mit `--reihe=gas,gas,gas,gas --alter --abstand=10 --weite=39` prüfen.

Die Gruppe `flur` enthält `acker`, `kornfeld`, `hecke`, `einzelhof` und
`bootssteg`. Der Steg liegt mit Y = 0 am Wasserspiegel, das breite Ende zeigt
nach +Z. Die Streuung bleibt der Welt überlassen.

Die Aufnahmeszene schreibt die sechs Ereignisbilder neu und erzeugt eine
Übersicht unter `docs/bilder/modelle/zusatz/szenen.png`.

```sh
godot --path spiel --windowed --resolution 960x540 res://modelle/aufnahme.tscn
godot --headless --path spiel --import
```

## Parkzellen

Je ein windrad, windrad_m, windrad_g, seerad oder seerad_g pro Zelle.
Rotor1 dreht wie bisher. parkanschluss und seeplattform jeweils einmal pro Park.
Der Ursprung auf See liegt am Wasserspiegel. Solarzellen solarfeld_1 bis solarfeld_3
haben Radius 2,5, Spitzen in ±Z und einen X-Abstand von 2,5 × √3.
Am Hang das Mesh von Koerper einmal beim Platzieren ersetzen wie in kartenprobe.gd.
Modelle.solarfeld(art, boden) fragt boden(x, z) in lokalen Koordinaten ab.
Die Rückgabe ist die Höhe relativ zum Mittelpunkt. Kein Sockel, keine zufällige Drehung.

## Masten in Runde 6

Masten, Anschlussmasten, Portale und ihre Seilpunkte enthalten bereits den Faktor 0,7.
mast_20_2, mast_110_2 und mast_380_2 verwenden die Geometrie der jeweiligen
mast_doppel-Variante. Indizes 0–2 links (gelb), 3–5 rechts (hell), jeweils von
unten nach oben. kabelende_20 hat oben die drei Kontakte des mast_20.
Die Schaltfelder der Stationen behalten ihre Maße.

## Staumauern in Runde 6

Den Mittelpunkt auf die Flussachse bei Land.SPIEGEL setzen (Buchtal −0,85).
Kein zusätzlicher Sockel. Lokales +Z zeigt zum Auslauf, −Z zum Stausee,
X quer zum Fluss. Das Krafthaus liegt bei negativem X. Die Angaben sind
Spielkilometer relativ zum Unterwasser, für beide Ufer symmetrisch.

| Schlüssel | Flussbreite empfohlen | Gesamtbreite | Uferhöhe am Widerlager | Stauhöhe | Tiefe oberhalb |
| --- | ---: | ---: | ---: | ---: | ---: |
| wasser | 5,0–6,0 | 7,36 | 0,3–1,4 | 1,04 | 2,91 |
| wasser_m | 5,5–7,5 | 9,26 | 0,3–1,8 | 1,43 | 4,18 |
| wasser_g | 5,8–9,5 | 11,70 | 0,3–2,2 | 1,82 | 5,33 |

Die Ufer sollen an beiden Enden in die Mauer laufen. Das Oberwasser ist
ein kurzer optischer Übergang zum ebenen Fluss. Die Welt muss dafür keine
Wasserhöhe ändern. Kartenprobe in Buchtal mit --reihe=wasser_g --x=27 --z=4
--flusswinkel=20.56 --winkel=4 --weite=21 (nur die Probe verwendet Grad).

## Terrassen

terrasse_gerade_1, terrasse_ecke_1 und terrasse_ende_1 sind 0,72 hoch,
die Gegenstücke mit _2 sind 1,44 hoch. Raster 2 × 2, Mauer nach +Z,
Außenecke zusätzlich nach +X, abgestufter Abschluss fällt nach +X ab.
Y = 0 liegt am Fuß. Auf dem Hang die Rückseite ins Gelände einlassen.

## Tagebauzellen

tagebau_frei, tagebau_abbau, tagebau_leer und tagebau_gruen haben das Raster der
Solarfelder. bagger separat unter den gemeinsamen Elternknoten setzen.
Mit bagger.call("wandere", ziel, 0.0) initialisieren, beim Wechsel zur Nachbarzelle
bagger.call("wandere", ziel) aufrufen. Ziel ist die Zellmitte plus 0,08 in Y,
lokal im Elternknoten. Das Schaufelrad dreht sich selbst. Der alte Schlüssel
tagebau bleibt das vollständige Werk.

## Zweite Betriebsformen

Bei molkerei, baeckerei, papier, moebel und fahrrad wählt die Saat modulo 4
die Form. 0 und 1 sind die bisherigen Hallen, 2 und 3 die zweite Form.
Für eine feste Vorschau dienen molkerei_2, baeckerei_2, papier_2, moebel_2
und fahrrad_2. Die Spielschlüssel und Platzradien bleiben gleich.

## Lager in Runde 7

lager_k, lager_g und lager_o jeweils auch mit _m und _g. Für die Bauvorschau
sind die Speicher voll. Auf der Instanz nach dem Erzeugen und bei Änderungen
Modelle.fuellstand(knoten, anteil) aufrufen. Bei Kohle den Rohstoff einmal
mitgeben, z. B. Modelle.fuellstand(knoten, 0.6, "braunkohle"). Ohne dritten
Parameter bleibt die Farbe erhalten. Standard ist Steinkohle. Die Halden,
Glocken und Schwimmdächer sind eigene MeshInstance3D-Kinder.
Kartenprobe mit --reihe=lager_o,lager_o_m,lager_o_g --stand=0,0.5,1.

## Nordland

Menübild neu erzeugen mit --headless --path spiel --script res://modelle/menue/karte.gd -- --nordland.
Auf nordland12 im Zentrum von kessel und seestadt jeweils "wahrzeichen_" + o.id
anstelle des Rathauses einsetzen. Beide passen in die zentrale Freifläche.
Kartenprobe mit --karte=nordland12 --ort=kessel --reihe=wahrzeichen_kessel --weite=58.

## Landschaft für Nordland

marschhof ergänzt einzelhof. saatfeld und weide haben je 7,3 × 5,3 Einheiten.
weide enthält Zaun und Herde, schaf und schafherde sind auch einzeln verfügbar.
waldstueck fasst elf Bäume zusammen. feldweg läuft 8 Einheiten entlang Z.
Alle sieben Schlüssel liefern mit Modelle.netz einen gemeinsamen Mesh pro Art
für MultiMesh. Auf flachen Flächen setzen, gegenüberliegende Höfe drehen.

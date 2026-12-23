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

# Status der Modelle

## Runde 8 · Klänge

**Bereit zum Einbauen** Ja, alle acht Gruppen bis `c46a578` auf `agent/modelle`. [Quellen und Lizenzen](../../spiel/modelle/ton/LIZENZEN.md)

### Fertig

- **1. Oberfläche mit acht kurzen Klängen** `b3e7fee` Drei Klickvarianten und fünf Aktionen, 66–215 ms. FFmpeg misst Spitzen von −12,4 bis −11,8 dBTP. Godot-Import erfolgreich.
- **2. Fünf Baugeräusche** `d556d02` Leitungsbeginn bei −12 dBTP, Abschluss, Auftrag, Fertigstellung und Abriss bei −23,5 bis −22 LUFS.
- **3. Sieben Ereignisse** `d5887f3` FFmpeg misst −20,1 bis −19,9 LUFS, bei Punkt und Geld −12 und −12,1 dBTP. Notfall hat zwei Schläge.
- **4. Sieben Kraftwerkschleifen** `1a4e6ef` 12–18 s mit Überblendung, −28,1 bis −28 LUFS. Übergänge nach Dekodierung geprüft. Windrad und Trafo selbst berechnet.
- **5. Acht Kundenschleifen** `5333b42` 12–19 s, jeweils −28 LUFS. Steinimpulse im Tagebau zurückgenommen, alle acht Übergänge rechnerisch geprüft.
- **6. Baustelle mit Werkzeug und Schlägen** `290ca6b` 19 s bei −28 LUFS, Übergang bei −60 dBFS. Baustellenaufnahme auf mögliche Hintergrundstimmen anhören.
- **7. Sieben Umgebungsschleifen** `a566c0f` 16–19 s, jeweils −28 LUFS. Regen ohne Donnerschlag. Alle sieben Übergänge rechnerisch geprüft.
- **8. Drei Donner, Kirchglocke und Schiffshorn** `c46a578` −24,4 bis −24 LUFS. Für die Glocke verlangsamte Aufnahmen mit Nachhall, für das Horn berechneter Klang mit Generatoranteil.

### [Hörprobe](../hoerprobe/index.html)

Lokal öffnen. Chrome hat ohne Internet und stumm alle 48 Einzelknöpfe, die Wiederholung am Trafo und den beschleunigten Gesamtdurchlauf mit 48 Wiedergabeenden bestanden. „Alle abspielen“ spielt jede Schleife einmal.

- Alle 48 Namen mit der Auftragstabelle abgeglichen. Ogg Vorbis, Mono, 44,1 kHz, zusammen 3 585 993 Byte. Höchste gemessene Spitze −3,5 dBTP.
- Alle 23 Schleifen sind 12–19 s lang und liegen bei −28,1 bis −28 LUFS. Zwei Sekunden überblendet. Nach Vorbis-Dekodierung beträgt der größte Sprung zwischen letztem und erstem Sample −41 dBFS. Keine fehlenden Samples.
- Godot 4.8 hat alle Dateien importiert und geladen. Jede Schleife hat im Wiedergabetest die Grenze einmal durchlaufen. Projektstart fehlerfrei.

**Offen** Hörurteil und Einbau durch Claude Code.

**Selbst entschieden** Kurze Effekte nach Spitzenpegel, Bauen um −22 LUFS, längere Einzelgeräusche der Umgebung um −24 LUFS. Fremdmaterial ausschließlich von Quellseiten mit CC0.

**Wünsche an andere** Welt übernimmt Busse, Abstand und Überblendungen. Leon beurteilt Lautheit und Charakter im Spiel.

**Nicht getestet** Keine akustische Abnahme. Besonders unsicher sind die wiederholten Klicks, der Hinweis für den Begleiter, Alarmwirkung, Maschinen im Zusammenspiel, mögliche verständliche Worte auf Baustelle, im Verkehr und in Naturaufnahmen sowie Glocke und Horn.

## Runde 7

**Bereit zum Einbauen** Ja, bis Punkt 6 einschließlich im Commit `modelle: Marschhof, Felder, Waldstück, Feldweg und Schafe` auf `agent/modelle`.

### Fertig

- **1. Neun Lager mit sichtbarem Füllstand** `e79e3ab` [Leer und voll](../bilder/modelle/r7/fuellstand.png), [Kohle](../bilder/modelle/r7/lager_k.png), [Gas](../bilder/modelle/r7/lager_g.png), [Öl](../bilder/modelle/r7/lager_o.png). Import und Start erfolgreich. Alle Lagertests bestanden.
- **2. Zehn Symbole für Vorrat und Versorgung** `8a2208a` [Kartenprobe bei 18, 32 und 48 px](../bilder/modelle/r7/symbole.png). Alle 62 Symbolprüfungen bestanden.
- **3. Nordland mit zwölf Gebieten und zwei Wahrzeichen** `a519125` [Menübild](../../spiel/modelle/menue/karte_nordland.png), [Kesselstadt](../bilder/modelle/r7/kessel.png), [Seestadt](../bilder/modelle/r7/seestadt.png), [Chemiepark](../bilder/modelle/r7/chem.png), [Rechenzentrum](../bilder/modelle/r7/rz.png) in Nordland12 mit Regeln 98ff050.
- **4. Tankwagen, Kohlelaster, kurzer Zug und Gastanker** `482f5eb` [Laster](../bilder/modelle/r7/laster.png), [Zug](../bilder/modelle/r7/zug.png), [Tanker in der Nordbucht](../bilder/modelle/r7/tanker.png).
- **5. Begleiter denkt nach und zeigt nach rechts** `5829f1b` [Vergleich mit neutral und erklärt](../bilder/modelle/r7/begleiter.png) auf Nordland und dunklem Grund bei 150 × 168. Alle sieben PNGs auf Größe und Alpha geprüft.
- **6. Marschhof, Felder, Waldstück, Feldweg und Schafe** [Nordland](../bilder/modelle/r7/flur.png) und [Schafe am Feldweg](../bilder/modelle/r7/schafe.png). Godot 4.8 Import und Start fehlerfrei. 226 Modelle, 319 Varianten, 19 Seilsätze und 62 Symbole geprüft.

**Offen** Alle sechs Modellpunkte bereit. Ein bestehender Prüffehler bei `tagebau` (Regeln 4,0, Modellvorgabe 6,5).

**Selbst entschieden** Glocken für Gas, Schwimmer außen für Gas und Öl. Bei Kohle optional dritter Parameter `roh`. `vorrat`, `lager_k`, `lager_g`, `lager_o`, `lieferant`, `liefervertrag`, `tagespreis`, `versorgung`, `vorrat_knapp`, `lieferausfall` als SVG. Rechenzentrum als Anfrage bei (105, 8) platziert. Kupferkuppel und Leuchtturm als Ortsmitten. `tankwagen`, `kohlelaster`, `kohlezug_kurz` mit zwei Wagen und `gastanker` fahren nach +Z. `nachdenklich` und `zeigt` mit Imagegen nach den vorhandenen Porträts erstellt. Zeigegeste nach rechts. Gruppen für MultiMesh, auch ein einzelnes Schaf.

**Wünsche an andere** Welt ruft `Modelle.fuellstand(knoten, anteil, roh)` auf. Regeln gleicht den Tagebauradius ab. Welt nutzt auf nordland12 für `kessel` und `seestadt` die Schlüssel `wahrzeichen_kessel` und `wahrzeichen_seestadt` anstelle von `rathaus`.

**Nicht getestet** Lagerzuordnung im laufenden Spiel. Einbindung in die Lagerfenster. Automatischer Austausch im Spiel. Fahrten im Verkehrsnetz. Mienenwechsel im Dialogfenster. Bildrate bei großflächiger Verteilung und vollständige Demopartie.

## Runde 6

**Bereit zum Einbauen** Ja, bis einschließlich Punkt 7 im Commit `modelle: Zweite Bauformen für fünf Betriebe` auf `agent/modelle`.

### Fertig

- **1. Fünf Porträts für die Einführung** `731264c` · [Kartenmontage und UI-Probe](../bilder/modelle/r6/begleiter.png) bei 150 × 168. Fünf transparente PNGs in `res://modelle/begleiter/`, je 512 × 576. Godot 4.8 Import und Start geprüft.
- **2. Einzelanlagen und gemeinsame Parkanschlüsse** `dd1c7bc` · [Wind](../bilder/modelle/r6/wind.png), [Solar](../bilder/modelle/r6/solar.png), [See](../bilder/modelle/r6/see.png) mit kleinen Vorschaubildern. 186 Modelle fehlerfrei.
- **3. Schlankere Masten, zwei Stromkreise und Kabelende** `9476583` · [Masten](../bilder/modelle/r6/masten.png), [Portale](../bilder/modelle/r6/portale.png), [Reihe](../bilder/modelle/r6/trasse.png). 190 Modelle, 19 Seilsätze ohne Fehler.
- **4. Drei Staumauern mit Uferanschluss und Auslauf** `fa76b34` · [Klein](../bilder/modelle/r6/wasser.png), [mittel](../bilder/modelle/r6/wasser_m.png), [groß](../bilder/modelle/r6/wasser_g.png), [Oberwasser](../bilder/modelle/r6/oberwasser.png). Maße in README.md, Modellprüfung fehlerfrei.
- **5. Stützmauern und Terrassen in zwei Höhen** `1eaaf57` · [Reihe](../bilder/modelle/r6/terrasse1.png) und [Einzelteile](../bilder/modelle/r6/terrasse2.png), 196 Modelle geprüft.
- **6. Tagebauzellen und fahrbarer Schaufelradbagger** `e84bb57` · [Zellen](../bilder/modelle/r6/abbau.png) und [Bagger](../bilder/modelle/r6/bagger.png). 201 Modelle geprüft, Höhe am Rand und Ziel einer Fahrt in Godot kontrolliert.
- **7. Zweite Bauformen für fünf Betriebe** · [Neue Formen](../bilder/modelle/r6/betriebe.png) und [Bestand](../bilder/modelle/r6/bestand.png). Godot 4.8 Import, Start und Prüfung von 206 Modellen, 299 Varianten, 19 Seilsätzen und 52 Symbolen ohne Fehler.

**Offen** Keine Modellaufträge aus Runde 6.

**Selbst entschieden** Von zwei mit Imagegen erstellten Entwürfen den ohne Brille gewählt, damit die Brauen klein lesbar bleiben. Solarspitzen ±Z, Rotoren bis 2,06 km Radius. Mastmaß 0,7 inklusive Seilpunkten. Bei `_2` links 0–2, rechts 3–5. Kurzer Übergang vom Stausee zum flachen Kartenfluss. Terrassenraster 2 × 2, Höhen 0,72 und 1,44. Separate Maschine mit `wandere(ziel, dauer)` über benachbarte Zellen. Saat modulo 4 ab 2 wählt die zweite Betriebsform. Vorschau über `_2`.

**Wünsche an andere** Welt bindet die fünf Dateinamen gemäß Absprache ein. Am Hang `Modelle.solarfeld(art, boden)` wie in kartenprobe.gd einsetzen. Keine weitere Skalierung in der Welt. Wasser auf Flussmitte und Land.SPIEGEL setzen, +Z flussabwärts, ohne Sockel. Terrassen bei Bedarf in der Welt setzen. Ziel auf Zellmitte plus Y 0,08 setzen. Bei der Hangplatzierung auf verdeckte Hallenfronten achten.

**Nicht getestet** Fertiges Einführungsfenster. Parkbau im neuen Spielstand. Durchhang im fertigen Leitungsnetz. Neue Karte buchtal2 fehlt im gemergten Stand. Kartenproben in Buchtal. Automatische Sockelablösung. Automatische Zellenwahl durch die Welt. Vollständige Partie mit allen neuen Modellen.

## Vorrat nach Runde 5

**Bereit zum Einbauen:** ja, einzeln ab den genannten Commits auf `agent/modelle`.

### Fertig

- `origin/main` bis ed183c0 übernommen (3cadf96).
- **Strommast und getrennte Pfeile für Import und Export** (2f098b0) · bereit. `import` zum Mast, `export` vom Mast weg. In der Kartenprobe mit `--handel` bei 18, 32 und 48 Pixeln verglichen. [handel](../bilder/modelle/zusatz/handel.png)
- **Straßen- und Uferdorf mit Wasserturm und Mühle** (3643ce2) · bereit. `Modelle.dorfmodell(einwohner, form = 0)` behält das Kirchdorf, Form 1 liefert `strassendorf_1` bis `_8`, Form 2 `uferdorf_1` bis `_8` mit Ufer nach +Z. Unveränderte Bestandsgeometrie und Anschlüsse in allen Stufen getestet. Uferformen zur Vergleichbarkeit an Land gezeigt. [dorf1](../bilder/modelle/zusatz/dorf1.png) · [dorf2](../bilder/modelle/zusatz/dorf2.png) · [strassendorf1](../bilder/modelle/zusatz/strassendorf1.png) · [strassendorf2](../bilder/modelle/zusatz/strassendorf2.png) · [uferdorf1](../bilder/modelle/zusatz/uferdorf1.png) · [uferdorf2](../bilder/modelle/zusatz/uferdorf2.png)
- **Vier Wachstumsstufen je Stadt mit festen Anschlüssen** (b451263) · bereit. `Modelle.stadtmodell(art, stufe)` wählt `kstadt_1` bis `_4`, `stadt_1` bis `_4` oder `gstadt_1` bis `_4`. Rathaus, Konzerthaus und Fernsehturm. Alle zwölf Stufen auf Wachstum und identische Anschlussplätze pro Größe geprüft. Vergleich auf ebenem Gelände verkleinert (65, 44 und 32 Prozent), damit alle Stufen im sichtbaren Feld liegen. [kstadt](../bilder/modelle/zusatz/kstadt.png) · [stadt](../bilder/modelle/zusatz/stadt.png) · [gstadt](../bilder/modelle/zusatz/gstadt.png)
- **Straßen, Gleise und Brücken als MultiMesh-Bausteine** (0304737) · bereit. Je sechs Straßen- und Gleisteile plus `bahnuebergang`. Gelände über vier Eckhöhen je Instanz. [Maße und Anschlüsse](../../spiel/modelle/README.md#straßen-und-schienen). Beide Brücken am Fluss mit separaten Beispielauflagern geprüft, höchstens 804 Dreiecke pro Teil. [weg0](../bilder/modelle/zusatz/weg0.png) · [weg1](../bilder/modelle/zusatz/weg1.png) · [weg2](../bilder/modelle/zusatz/weg2.png) · [weg3](../bilder/modelle/zusatz/weg3.png) · [uebergang](../bilder/modelle/zusatz/uebergang.png) · [fluss](../bilder/modelle/zusatz/fluss.png)
- **Sechs Ereignisbilder aus Buchtal für die Leitwarte** (b05d03a) · bereit. `res://modelle/szenen/` enthält `gaskrise`, `sturm`, `flaute`, `hitze`, `kaelte`, `notfall` als PNG in 960 × 540. Ohne Text, mit Randverlauf zu `#393E43`. Über `res://modelle/aufnahme.tscn` erneut renderbar. Kleinansichten 320 × 180. [szenen](../bilder/modelle/zusatz/szenen.png)
- **Kraftwerke mit gemeinsamem Material altern lassen** (0e4cb6d) · bereit. `Modelle.setze_alter(werk, wert)` nutzt ein gemeinsames Material und einen Instanzwert von 0 bis 1. Fenster, Ladung und Lichter bleiben erhalten. Die Bilder zeigen neu, halb gealtert, alt, nach dem Zurücksetzen. Die Prüfleiste zeigt hier echte Kartenausschnitte in 64 × 64. [alter_gas](../bilder/modelle/zusatz/alter_gas.png) · [alter_kohle](../bilder/modelle/zusatz/alter_kohle.png) · [alter_atom](../bilder/modelle/zusatz/alter_atom.png)
- **Äcker, Hecke, Einzelhof und Bootssteg für die Landschaft** (dieser Commit) · bereit. `acker`, `kornfeld`, `hecke`, `einzelhof`, `bootssteg` als einzelne Ergänzungen mit 94 bis 360 Dreiecken. Verglichen mit Gaskraftwerk und 110-kV-Leitung. Steg mit breitem Ende nach +Z am Ufer geprüft. [flur](../bilder/modelle/zusatz/flur.png) · [umfeld](../bilder/modelle/zusatz/umfeld.png) · [steg](../bilder/modelle/zusatz/steg.png)

### Offen

Alle sieben Zusatzpunkte sind als Vorrat fertig. Keine automatische Platzierung. Import und fünf Frames Spielstart mit Godot 4.8 Standard auf Windows ohne Fehler. 176 Modelle, 269 Varianten, 15 Seilsätze, 52 Symbole und sechs Ereignisbilder geprüft. 0 Fehler. Keine FPS-Messung einer voll ausgebauten Karte.

### Selbst entschieden

Die Kartenprobe rendert auf Buchtal mit den 76 × 64 Pixel großen Vorschaubildern des Spiels. Neue Modelle ergänzen die bisherigen Schlüssel. Keine Spielregeln geändert.

### Wünsche an andere

- Welt – `setze_alter` nach der Materialvergabe am Werk und bei Altersänderungen aufrufen. Nach der Modernisierung mit 0 zurücksetzen.

- Welt – für gleichbleibende Anschlüsse den konkreten Stufenschlüssel übergeben. Die alten Ortsaufrufe bleiben erhalten.

Keine Voraussetzung für Runde 5.

### Nicht getestet

Linux, Export und die spätere Verwendung durch andere Branches.

---

## Runde 5

**Bereit zum Einbauen:** ja, ab den jeweils genannten Commits auf `agent/modelle`.

### Fertig

- `origin/main` und `origin/agent/regeln` übernommen (9572b18, e5a5300).
- **Netzanschluss in drei Stufen mit eigenem Außenabgang** (a65d8b2) · bereit. `netz`, `netz_m`, `netz_g` mit 2, 4 und 6 regionalen Feldern und je einem Außenabgang. Alle 45 Seilpunkte am Mesh geprüft, alle Felder in der Probe belegt. [netz](../bilder/modelle/r5/netz.png)
- **Sechs Industriebauten mit eigenen Silhouetten** (ad9666e) · bereit. `molkerei`, `baeckerei`, `tischlerei` mit Radius 4 und `papier`, `moebel`, `fahrrad` mit Radius 5. Je vier Farbvarianten und sechs Anschlussplätze. Tor der Papierfabrik freigestellt, Dachfirste und Speichen nachgebessert. [betriebe](../bilder/modelle/r5/betriebe.png) · [industrie](../bilder/modelle/r5/industrie.png)
- **Dieselaggregat im Notstromcontainer** (10b39ed) · bereit. `notstrom` mit Lüftungsgitter, Auspuff, Dachlüfter und Blitz. Freistehend, Radius 1,9. Größenvergleich neben dem Kühlhaus. [notstrom](../bilder/modelle/r5/notstrom.png)
- **Stromausfall an Fassaden, Dächern und Fenstern zeigen** (474dd6a) · bereit. Kaltes, abgedunkeltes Material bei Ausfall. Tag mit Dorf- und Stadthaus als MultiMesh und Fabrik geprüft, Nacht mit Kirche, Rathaus und Molkerei. In der Kartenprobe `--vergleich` steht rechts im Paar der Ausfall. Die kleine Vorschau nutzt eine eigene Farbkorrektur. [strom](../bilder/modelle/r5/strom.png) · [nacht](../bilder/modelle/r5/nacht.png)
- **Acht Stromsymbole bis 18 Pixel** (1017e48) · bereit. `import`, `export`, `reserve`, `abgeregelt`, `stadt`, `industrie`, `speicher`, `notfall` unter `res://modelle/symbole/`. Exportpfeil umgedreht, damit die beiden Handelsrichtungen bei 18 Pixeln klar bleiben. [symbole](../bilder/modelle/r5/symbole.png)
- **Acht Dorfstufen um einen festen Kirchplatz** (f1f64a9) · bereit. `dorf_1` bis `dorf_8` als zusammenhängende Modelle mit 3 bis 10 Häusern. `Modelle.dorfmodell(einwohner)` wählt die Stufe. Selbst gewählte Bildschwellen ab 500 in Hunderterschritten bis 1100. Vorhandene Geometrie und Anschlüsse bleiben bei allen Stufen identisch, Radius unter 5. [dorf1](../bilder/modelle/r5/dorf1.png) · [dorf2](../bilder/modelle/r5/dorf2.png)
- **Verkehrsmodelle auf Buchtal prüfen und Einbau dokumentieren** (dieser Commit) · bereit. `lieferwagen`, `lastwagen`, `kohlezug`, `frachter`, `kutter` unverändert ab `6b66935`. Der Welt-Status auf `f777a54` enthält keinen weiteren Fahrzeugwunsch. Neue Sichtproben an Land und auf See. Fahrtrichtung und Bezugshöhen in der [Anleitung](../../spiel/modelle/README.md). [fahrzeuge](../bilder/modelle/r5/fahrzeuge.png) · [schiffe](../bilder/modelle/r5/schiffe.png) · [zug](../bilder/modelle/r5/zug.png)

### Offen

Alle sieben Modellpunkte abgeschlossen. Die Fahrwege und die Einbindung in die Spielwelt liegen bei Welt. Godot 4.8 Standard auf Windows hat Import und fünf Frames ohne Fehler ausgeführt. Die Prüfung umfasst 130 Modelle, 223 Varianten, 15 Seilsätze und 52 Symbole mit 0 Fehlern.

### Selbst entschieden

Die Kartenprobe verwendet Buchtal und die Spielvorschau mit 76 × 64 Pixeln. Für den Netzanschluss fehlen in diesem Regelstand feste Maße. Vorläufige Radien 2,5 / 3,5 / 4,6. Pro Ausbaustufe kommen zwei Felder der nächsthöheren Spannung dazu, beginnend bei 20 kV.

### Wünsche an andere

- Welt – `Modelle.dorfmodell(einwohner)` als vollständiges Dorf inklusive Kirche verwenden. Separate Häuser an diesem Ort dann weglassen. Für die stabilen Anschlüsse den konkreten Modellschlüssel übergeben.

- Welt – für Verbraucher `Modelle.versorgungsstoff()` teilen, für Häuser-MultiMeshes `Modelle.versorgungsstoff(true)`. Nutzt wie bisher `strom` bzw. `INSTANCE_CUSTOM.x`. Die Welt bindet das neue Material noch nicht ein.

- Welt – für Modell und Anschlussplätze den Schlüssel aus `modell` der Anfrage nutzen.

- Welt – `Modelle.aussenanschluss(k)` liefert den mittleren Aufhängepunkt `ort`, die Richtung −Z und drei lokale `seile`. Diesen Abgang zum Kartenrand drehen, die regionalen `felder(k)` zeigen nach +Z.

### Nicht getestet

Linux, Export und die Anbindung an spätere Regel- und Weltstände.

---

## Runde 4

**Bereit zum Einbauen:** ja, auf `agent/modelle` ab den genannten Commits.

### Fertig

- Geothermie (`5d93cd2`) bereit. Danach main (`fa1ebfc`) und den freigegebenen Spielstand aus agent/regeln (`f32bafb`) übernommen.
- **Anschlussplätze und drei Anschlussmasten** (`f39d6ca`) · bereit. `Modelle.anschlussplaetze(schluessel, stufe)` liefert 4–6 Plätze in lokalen XZ-Koordinaten. `anschluss_mv`, `anschluss_hv`, `anschluss_ehv` mit drei Seilpunkten, Trafo und Kabelkanal. +Z nach außen drehen. Siedlungen ab Stufe 0 mit 8 Prozentpunkten Radiuszuwachs je Stufe bis zur vollen Ausdehnung. [anschluss](../bilder/modelle/r4/anschluss.png)
- **Schaltpunkt und Umspannwerke mit je acht Feldern** (5cf184a) · bereit. `Modelle.felder(schluessel)` für `sp`, `uw`, `uw3`. Vier Felder je Seite, höhere Spannung links (−X), niedrigere rechts (+X), Schaltpunkt beidseits 20 kV. Alle 72 Seilpunkte sind lokale Meshpunkte. Sichtprobe mit je sechs angeschlossenen Leitungsabschnitten über `--felder`. [felder](../bilder/modelle/r4/felder.png)
- **Gemeinsame Masten und Abzweige** (c96674f) · bereit. `mast_doppel_mv`, `mast_doppel_hv`, `mast_doppel_ehv`, `mast_misch`, `mast_abzweig_mv`, `mast_abzweig_hv` mit Seilpunkten je System. Mischmast zuerst 110, dann 20 kV. Alle Mastgeometrien unter 400 Dreiecken. [masten](../bilder/modelle/r4/masten.png)
- **Hafen ohne eigene Wasserplatte und festes Schiff** (b73a174) · bereit. `hafen` hat einen freien Kai nach +Z. Wasserkraftwerke mit derselben Ausrichtung und alle vier kleinen Bilder kontrolliert. [ufer](../bilder/modelle/r4/ufer.png)
- **Neue Kraftwerke, Speicher und Rohstoffbetriebe** (e6d2ee1) · bereit. `oel`, `oel_g`, `psw`, `tagebau`, `bergwerk`, `gasfeld`, `bohrinsel`, `kohlehafen`, `lager_k`, `lager_g`. Förderrad, Schaufelrad, Kran, Flammen und Wippe bewegen sich lokal. 64 Zeitpunkte pro Antrieb auf Bewegung, Boden und Radius geprüft. Beide Häfen mit Kai nach +Z. Bilder der vereinfachten Masten erneut geprüft. [oel](../bilder/modelle/r4/oel.png) · [bergbau](../bilder/modelle/r4/bergbau.png) · [bohrinsel](../bilder/modelle/r4/bohrinsel.png) · [lager](../bilder/modelle/r4/lager.png)
- **Bauplatz mit Fluchtschnur und Hausschild** (130bd11) · bereit. `bauplatz` mit beidseitigem Schild, vier markierten Holzpflöcken und durchhängender Schnur. Die alte Fahne bleibt als kompatibler Schlüssel erhalten. [bauplatz](../bilder/modelle/r4/bauplatz.png)
- **Rohstoffe und Auftrag als weiße Liniensymbole** (70683eb) · bereit. `rohstoffe.svg` und `auftrag.svg` liegen unter `res://modelle/symbole/`. In drei Größen aus dem Godot-Import geprüft. [symbole](../bilder/modelle/r4/symbole.png)
- **Wappen für die vier Baufirmen** (0d96417) · bereit. `firma_1` bis `firma_4` als SVG. Zwei Leitungsmasten für Brandt, Werk im Sechseck für Nordwerk, Rotor für Windhoff und Mauerwerk für Krause. [wappen](../bilder/modelle/r4/wappen.png)
- **Schriftzug und farbige Buchtal-Karte** (18f3bd6) · bereit. Eigener Schriftzug unter `res://modelle/menue/schriftzug.svg` und `karte_buchtal.png` aus den Höhen und Feldgrenzen der Spielkarte. Gelber Startpunkt in Altdorf. Im Spielmenü geprüft. [menue](../bilder/modelle/r4/menue.png)
- **Lieferwagen, Lastwagen, Schiffe und Kohlezug** (6b66935) · bereit. Unter `Modelle.ZUSAETZE` sind `lieferwagen`, `lastwagen`, `frachter`, `kutter` und `kohlezug` bereit. Fahrtrichtung +Z. Lok mit Führerstandsfenstern, Leuchten und Dachlüfter nach der ersten Sichtprobe ergänzt. [fahrzeuge](../bilder/modelle/r4/fahrzeuge.png) · [schiffe](../bilder/modelle/r4/schiffe.png) · [zug](../bilder/modelle/r4/zug.png)

### Abschlussprüfung auf Windows

Godot 4.8 Standard hat das Projekt importiert und fünf Frames ohne Fehler ausgeführt. Die Modellprüfung meldet 112 Modelle, 187 Varianten, 15 Seilsätze, 44 Symbole und 0 Fehler. Sie prüft auch, dass jeder Anschlussplatz pro Modell und Stufe nur einmal vorkommt. Die [Anleitung](../../spiel/modelle/README.md) beschreibt die Prüfoptionen und das Erzeugen der Menükarte.

### Offen

Alle zehn Modellpunkte abgeschlossen. Einbindung in die Welt siehe unten.

### Selbst entschieden

Die drei Anschlüsse stehen in der [zusätzlichen Kartenprobe](../bilder/modelle/r4/anschlussorte.png) am letzten Platz von Sägewerk, Gas- und Kernkraftwerk. Das ist eine Auswahl für den Vergleich. Die aktuelle Welt entscheidet über Platz und Drehung. Die Kartenprobe verwendet Buchtal und die Vorschau aus dem Spiel bei 76 × 64 Pixeln. Frühere offene Listen sind durch Runde 4 ersetzt.

### Wünsche an andere

- Welt – Fahrzeuge separat setzen und bewegen. Fahrwege und Schienen liegen bei der Welt, Schiffe gehören auf den Wasserspiegel.

- Welt – für neue Bauplätze den Schlüssel `bauplatz` verwenden.

- Welt – `bohrinsel` in `Groessen.auf_see` einbeziehen. Die Kartenprobe stellt die Plattform direkt auf den Meeresspiegel. Die rein optischen Antriebe laufen bei sichtbarem Modell unabhängig vom Spieltempo.

- Welt – Kai (+Z) ans Ufer drehen und Schiffe separat auf dem Wasserspiegel setzen. Die Gegenüberstellung zeigt die lokale Ausrichtung auf Land.

- Welt – `feld.seile` direkt mit dem Orts-Transform in die Welt setzen. `feld.ort` ist der Bodenpunkt im selben Bezugssystem.

- Welt – einen Platz dauerhaft wählen und bei gedrehten Anlagen Ort und Richtung gemeinsam drehen.

### Nicht getestet

Linux, Export und die spätere Einbindung durch andere Branches.

---

# Status der Modelle

## Runde 3

**Bereit zum Einbauen:** ja, auf `agent/modelle` ab `b1d5785` für den bisherigen Bestand. Die jeweils aufgeführten Schlüssel sind mit dem angegebenen Stand freigegeben.

### Fertig

- Beide freigegebenen Merges in der vorgegebenen Reihenfolge übernommen. `origin/main` auf `7de3ae2` und der Spielstand aus `origin/agent/regeln` auf `2ca4058` sind enthalten. Godot 4.8 importiert und startet das Spiel mit fünf Frames ohne Fehler. 60 Modelle, 135 Varianten, sechs Seilsätze und 38 Symbole bestanden die bisherige Prüfung.
- **1a · Wind an Land und auf See** (`b666bea`) · bereit `wind_m`, `wind_g`, `off_g`. Drei und fünf Rotoren mit Schalthof sowie fünf Seewindräder mit Umspannplattform. Abstände und Anfangswinkel in Buchtal und bei 76 Pixeln überprüft. Die hintere Turbine des mittleren Parks wurde für die Vorschau versetzt. [wind](../bilder/modelle/r3/wind.png) · [off](../bilder/modelle/r3/off.png)
- **1b · Solar** (`b7c809e`) · bereit `solar_m`, `solar_g`. Zwei getrennte Felder mit Wechselrichtern, dann ein gestaffelter Park mit eigenem Trafo. Die Modulreihen bleiben auch von schräg oben einzeln lesbar. [solar](../bilder/modelle/r3/solar.png)
- **1c · Wasser** (`c489c9c`) · bereit `wasser_m`, `wasser_g`. Vier Wehrfelder unter dem Rechenkran und eine Bogenstaumauer mit Schieberhäusern und Druckrohren. Alle drei Ausläufe zeigen nach +Z. [wasser](../bilder/modelle/r3/wasser.png)
- **1d · Gas** (`8308a1f`) · bereit `gas_m`, `gas_g`. Zwei Turbinen mit gelber Regelstrecke, drei Kessel mit Doppeltank. Jede Esse hat einen eigenen Rauchpunkt. Die Verbindungen zu den Kaminen sind nach der Bildprüfung mit Manschetten gefasst. [gas](../bilder/modelle/r3/gas.png)
- **1e · Batterien** (`24108ad`) · bereit `bat_m`, `bat_g`. Zwei Containerreihen auf der Trasse und eine Speicherhalle mit Umrichtern. Die drei getrennt steuerbaren Ladeanzeigen sind auch von oben zu erkennen. [batterie](../bilder/modelle/r3/batterie.png)
- **1f · Stein- und Braunkohle** (`7ac9adf`) · bereit `kohle_g`, `braun_g`. Versetzte Kessel mit zwei Schornsteinen, Filterhaus und breitem Kühlturm bei Steinkohle, drei verbundene Kühltürme bei Braunkohle. Beide Förderbänder führen nach vorn. [kohle](../bilder/modelle/r3/kohle.png) · [braun](../bilder/modelle/r3/braun.png)
- **1g · Kernkraft** (`cff5813`) · bereit `atom_g`. Zwei Kuppeln mit eigener Zufahrt, eine gemeinsame Turbinenhalle und vier Kühltürme. Die Kuppeln sind im kleinen Bild getrennt. Damit sind alle 14 Größen in `Modelle.ORTE` verfügbar. [atom](../bilder/modelle/r3/atom.png)
- **1h · Umbau-Stufe** (`f610b54`) · bereit `umbau`, `umbau_see`. Der Teleskopkran hebt eine Schaltzelle auf die neue Fassung. Die Zusatzfläche lässt Mittelpunkt und Orientierung des Bestands frei. Vergleich neben Gas und Seewind. [umbau](../bilder/modelle/r3/umbau.png) · [umbau_see](../bilder/modelle/r3/umbau_see.png)
- **2a · Leitungen** (`4284364`) · bereit `leitung_20`, `leitung_110`, `leitung_380`. Je ein Feld mit drei, vier oder sechs durchhängenden Leitern und versetzten Stromimpulsen. Helle Traversen, Isolatoren und Seile für die dunkle Menüleiste nachbearbeitet. [leitungen](../bilder/modelle/r3/leitungen.png)
- **2b · Leitungsschäden** (`5b39570`) · bereit `mast_liegt_mv`, `mast_liegt_hv`, `mast_liegt_ehv`, `seil_liegt`. Gebrochene Holzmasten, eingeknickte Stahlprofile, Absperrbaken und abgerissene Seile. Sichtprüfung in der Vorschau sowie aus 45 und 119 Einheiten Abstand. [schaeden](../bilder/modelle/r3/schaeden.png) · [fern](../bilder/modelle/r3/fern.png)
- **Abgleich mit Regelwerk 2** (`d93f351`) · `origin/agent/regeln` auf `e1434d2` mit Bauwerksradien und Menüpfaden übernommen. Import, Spielstart, Modelltest und Leitungsvorschau in der neuen Leiste geprüft. `Modellbilder` verwendet intern die Ebenenindizes 0–2 und lädt die unveränderten Schlüssel mit Spannungswert.
- **3a · Biogas** (`767c7ba`) · bereit `bio`, `bio_m`. Fermenter mit Membrandach und Leiter, Maschinenhaus mit Abgaspunkt und Fahrsilo. Beim Ausbau kommt eine zweite Kuppel hinzu. Kamin und Zuleitung nach Prüfung aus der Sichtachse verschoben. [biogas](../bilder/modelle/r3/biogas.png)
- **3b · Geothermie** (`5d93cd2`) · bereit `geo`, `geo_g`. Bohrköpfe mit Manometern, Rücklauf, Vorlauf und ein bzw. drei Wärmetauscher auf Karte und in der Vorschau geprüft. [geothermie](../bilder/modelle/r3/geothermie.png)

### Offen

- Neue Bauwerke, Bauplatz, Anschlusspunkte, Hauptmenü und Leben auf der Karte.

### Selbst entschieden

- Die Größenprüfung verwendet die Radien aus `spiel/regeln/daten.gd`. Für die Bildkontrolle werden die Buchtal-Karte und die im Spiel erzeugten Vorschaubilder in 76 × 64 Pixeln verwendet.
- Den unfertigen Zwischenstand der alten Stadthäuser habe ich lokal gesichert und aus Runde 3 herausgehalten.
- Die Absprache benennt keine Schlüssel für die Umbau-Stufe. `Modelle.umbau(art)` platziert `umbau` oder `umbau_see` anhand der tatsächlichen Modellabmessungen vor der bestehenden Anlage.
- Schadensmodelle sind Einzelmeshes für `Modelle.netz`. Die Mastfüße bleiben am alten Ursprung, die Masten fallen lokal in Richtung −Z. `seil_liegt` liegt um die Feldmitte mit Enden auf Z = ±3,25 und lässt sich entlang Z auf Feldlänge bringen.
- Für die neuen Anlagen stehen im Regelstand auch `bio_m`, `geo_g`, `oel_g`. Sie werden zusammen mit den Grundstufen gebaut.

### Wünsche an andere
- Welt – bei größeren Anlagen auf starken Neigungen können die sechs Messpunkte von `Orte.standhoehe` einen Hang zwischen zwei Stichproben verfehlen. Auf Buchtal bei (13, 12) ragte Gelände vor den Schalthof. Den Sockel bitte künftig an der tatsächlichen Außenkante abtasten.
- Welt – für `o.st == "umbau"` in `Orte._baue_baustelle` den Knoten `Modelle.umbau(o.k)` anhängen. An Land die lokale Y-Höhe auf den Boden am Kran setzen, auf See Y gleich null lassen. Die Position in X und Z sowie die Größe sind schon gesetzt. Bis dahin verwendet das Spiel weiter seine drei bisherigen Baustufen.
- Welt – für ausgefallene Leitungen im vorhandenen Mast-Transform das jeweilige `mast_liegt_*` ohne zusätzliche Kippung einsetzen und `seil_liegt` auf Bodenniveau zeigen. Abwechselnde Fallrichtung durch Drehung um Y möglich.

### Nicht getestet

- Die noch offenen Gruppen, Linux und der exportierte Build.

---

# Frühere Modellstände

**Bereit zum Einbauen:** ja, ab `32fc0ed` auf `agent/modelle`.

## Fertig

- Schritt 1. Alle 26 Orte und 28 Einzelmeshes, Palette, Baukasten und gemeinsame Meshes mit flachen Normalen. Alle sechs Masten und Portale haben Seilpunkte.
- Godot 4.8 stable. Import und Projektstart mit fünf Frames erfolgreich. Eine erste Laufzeitprobe erzeugte alle 54 Modelle, prüfte die Bodenkontakte und ermittelte die Radien einschließlich der Rotorkreise. Die Grundflächen passen zu den Vorgaben aus `regeln.js`.
- Schritt 2. [Galerie](../../spiel/modelle/README.md) mit Bildexport, Tag, Nacht, Stromausfall und Gruppenwahl. [Tag](../bilder/modelle/schlicht.png) und [Nacht](../bilder/modelle/schlicht-nacht.png) der ersten Fassung mit Godot Forward+ gerendert und angesehen. Helle Wiese gedämpft, abgeschnittene Ränder behoben und Gasfenster mit abgeschaltetem Strom geprüft.
- [Umspannwerke und Masten](../bilder/modelle/netz.png). Trafos mit Kühlrippen, Gitterträger, Isolatoren und Seilanschlüsse ausgebaut. Nach der Bildkontrolle verdeckte Leitungen am Grenzschild tiefer gesetzt. Die sechs Einzelmeshes bleiben unter 400 Dreiecken.
- [Windpark](../bilder/modelle/wind.png). Zwei separat drehbare Rotoren mit verwundenen Blättern, Fundamenten und Schalthaus. Nach Sichtprüfung Anfangswinkel und Wege korrigiert. Der gesamte Rotorkreis bleibt mit Radius 3,899 innerhalb von 4.
- [Solarpark](../bilder/modelle/solar.png). Acht geneigte Tische mit insgesamt 64 Modulen, Kabelkanal und Wechselrichter. Im zweiten Render sind durch flachere Tische die drei Reihen getrennt lesbar.
- [Gaskraftwerke](../bilder/modelle/gas.png). Klinkerhalle mit Oberlichtern und moderner Bau mit Dachlüftern, Gasleitung und Tank. Bei Tag und Nacht kontrolliert, Leitungsdurchführung aus dem Fenster ins Wandfeld verlegt.
- [Häuser, Kirche und Rathaus](../bilder/modelle/haeuser.png). Sechs Landhäuser, vier Stadthäuser und drei Hochhäuser mit Dachvarianten und Fenstern an allen Seiten. Hauseingänge und Kirchentür nachgeschärft. Alle Wohnhäuser liegen bei 110 bis 150 Dreiecken. [Nachtansicht](../bilder/modelle/haeuser-nacht.png) kontrolliert.
- [Bäume, Busch und Felsen](../bilder/modelle/natur.png). Drei gestufte Nadelbäume, drei mehrteilige Laubkronen, Busch und zwei Felsgruppen. Nach den Aufnahmen Kronen angehoben und ineinander ragende Zweige gekürzt. Bäume mit 88 bis 100 Dreiecken.
- [Hafen](../bilder/modelle/hafen.png). Zwei Containerbrücken, ein Frachter, gestapelte Container und ein Lagerhaus in einem Mesh. Reflexe, Poller und Seitenfenster nach Sichtprüfung ergänzt. Das Becken gehört zum Modell und weist nach +Z.
- [Stahlwerk](../bilder/modelle/stahl.png). Hochofen, Winderhitzer, Walzhalle, zwei Kamine und zwei schaltbar leuchtende Gießpfannen. Helle Kaminringe, Rohrkupplungen und Gleisenden im zweiten Bild überprüft.
- [Stein- und Braunkohle](../bilder/modelle/kohle.png). Profilierte Kühltürme mit offener Mündung, getrennte Dampf- und Rauchmarker, Förderbänder und Kohlelager. Lagerplatte am zweiten Turm gekürzt und Übergabestellen an der Halle ergänzt.
- [Wasserkraft](../bilder/modelle/wasser.png). Maschinenhaus, drei Schütze und eine Bedienbrücke mit Winden. Überlagerte Seitenflächen durch geschlossene Wehrpfeiler ersetzt und Wasserlauf deutlicher gemacht.
- [Batteriespeicher](../bilder/modelle/speicher.png). Drei einzeln schaltbare Anzeigen an Dach und Front. Blitz und Schutzpfosten nach Sichtprüfung angepasst. Am Tag zwei Segmente und [bei Nacht eines](../bilder/modelle/speicher-nacht.png) gerendert. Galerie schaltet mit 0 bis 3.
- [Kernkraftwerk](../bilder/modelle/atom.png). Reaktorkuppel, Maschinenhalle, zwei Kühltürme mit Dampfmarkern und Pförtnerhaus. Türme für freie Sicht versetzt und Zufahrt bis zum Rand geführt. 3.582 Dreiecke bei Radius 7,904.
- [Wind auf See](../bilder/modelle/off.png). Drei größere Rotoren mit Leitern und Wartungsplattformen. Nach Bildvergleich hintere Turbine versetzt und Animationen mit getrennten Startwinkeln vorbereitet. Radius mit voller Drehung 7,793. In der Einzelansicht liefert die Galerie die Wasserfläche.
- [Sägewerk, Kühlhaus, Fabrik und Rechenzentrum](../bilder/modelle/gewerbe.png). Holzlager, Lieferwagen, Sägezahndach und Serverhallen gebaut. Dachneigung, Fenster und Laderampe korrigiert, Leuchten bei Nacht geprüft.
- [Chemiepark](../bilder/modelle/chemie.png). Kugeltank, Tanklager und drei Destillationskolonnen an einer Rohrbrücke. Rohr am vorderen Tank umgelegt und Kanten reduziert. 2.996 Dreiecke bei Radius 9,553.
- [Flughafen](../bilder/modelle/flug.png). Piste, Tower, Vorfeld und Terminal. Halle verkürzt, Flieger gedreht und seitliche Fenster am Baukörper ausgerichtet. In der [Nachtansicht](../bilder/modelle/flug-nacht.png) sind Befeuerung und rotes Warnlicht getrennt schaltbar.
- [Baustelle und Fahne](../bilder/modelle/markierungen.png). Kran mit Laufkatze und Stahlträger, Rohbau, Absperrung und gewellter Stoff mit Blitz. Von beiden Seiten geprüft, Streben abgesetzt und flackernde Warnstreifen korrigiert. Damit sind die Schritte 3 und 4 für alle Pflichtmodelle abgeschlossen.
- [Schritt 5 – Symbole](../bilder/modelle/symbole.png). 38 eigene, einfarbige SVGs. In Godot auf hellem und [dunklem Grund](../bilder/modelle/symbole-nacht.png) in 48, 32 und 20 Pixeln verglichen. Großumspannwerk, Rotoren und Sägeblatt nachgeschärft.
- Schritt 6. [Prüfskript](../../spiel/modelle/pruefe_modelle.gd) in Godot 4.8 nach dem Import ausgeführt. Alle 54 Pflichtmodelle mit 117 Varianten, sechs Seilpunktsätzen und 38 importierten Symbolen bestehen die Prüfung. Projektstart mit fünf Frames erfolgreich. Das Skript hat einen Typfehler beim direkten Zugriff auf `SEILPUNKTE` aufgedeckt. Die Arrays sind nun bereits in der Konstanten explizit gepackt, die Netzgruppe ist nochmals gerendert und geprüft.
- [Drei Baustufen](../bilder/modelle/baustufen.png). Bagger und abgesteckte Grube, Rohbau mit Kran, Ausbau mit Gerüst und Kabelrollen. Schaufel geöffnet und Dachzugang nach Bildkontrolle ergänzt. Alle drei Varianten passen in einen Radius von 2,2.
- [Dorf](../bilder/modelle/dorf.png). Fachwerkhaus, Scheune, Kate und Hof. Streben aus den Fensteröffnungen in die Mitte verschoben, Hecke gekürzt und verschiedene Dachfarben auch bei gleicher Saat gewählt. Tag und Nacht geprüft.

## Offen

- Varianten für Stadt und Bergdorf sowie Verkehr.

## Selbst entschieden

- `Modelle.arten()` umfasst `ORTE`, `NETZE` und `ZUSAETZE`. `baustelle_1` bis `baustelle_3` sind einzeln abrufbar. `baustelle_2` ist wie `baustelle` der Rohbau und wird nur einmal gelistet. Fremde Parks akzeptieren zusätzlich `pw` und `ps`. Unbekannte Schlüssel liefern `null`.
- Die Haus- und Gewerbevarianten sind mit `erzeuge(art, saat)` auf vier je Schlüssel begrenzt. `netz(art)` liefert das gemeinsame Hauptmesh mit Saat 0.
- Die Seilpunkte folgen der Reihenfolge des Prototyps. Für Portale sind sie bereits auf 80 % Breite und die jeweilige Anschlusshöhe gesetzt. Plattformen bleiben innerhalb der Radien, auch an den Ecken.
- `Koerper` und Rotoren teilen ihr Material. `Licht*` und `Ladung*` besitzen je Instanz ein eigenes `material_override`. Für Nachtfenster im Weltsystem das Material am Knoten überschreiben.
- Weiße SVGs mit transparentem Hintergrund lassen sich per `self_modulate` in der Oberfläche einfärben.
- Für Baustelle und Fahne ohne Tabellenradius gilt der kleinste Bauplatz mit Radius 2,2. Bei Kirche und Rathaus ist die kleinste Siedlung mit Radius 5 die Prüfgrenze.

## Wünsche an andere

- Keine Änderung am Vertrag nötig. Der Bereich Welt kann die ausgearbeiteten Gruppen einbauen.

## Nicht getestet

- Zusammenspiel mit der fertigen Welt, vollständiger Bildserienlauf, Export und Linux.

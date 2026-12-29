# Runde 9: Häfen, ehrliche Stromanzeige, Lager, drei Klänge, Bauen-Knopf

Letzte Runde vor der Demo für Leons Freunde. Aus Leons Probespiel vom 28.12.2026.

**Wer macht was**

| Abschnitt | Antigravity (Regeln) | Claude Code (Welt und Oberfläche) |
|---|---|---|
| 1 Häfen | | alles, samt Eintrag `haf` in beiden Karten |
| 2 Kohlehafen | Regel | Vorschau und Einrasten |
| 3 Bauwerke prüfen | | alles, samt Prüfung in `spiel/tests/` und CI |
| 4 Strom kommt nicht an | Rechnung, `schaden` | Anzeige |
| 5 Lager | Rechnung, `krisenreserve`, Notvorrat | Anzeige, Fenster, Bauen |
| 6 Lieferverträge | Rechnung, `vertrag_vorschau` | Anzeige |
| 7 Quellen und Batterie | Einsatz der Batterie | Anzeige |
| 8 Knopf, 9 Klänge | | alles |
| 10 Schluss | Protokoll, Versionsnummer, Balancing | Probespiel |
| 11 Altes Kraftwerk abreißen | Rechnung, `abriss_vorschau` | Anzeige |
| 12 Netzanschluss verbinden | `plane_umhaengen`, `haenge_um` | Anzeige und Bedienung |

Antigravity pusht zuerst alle neuen Funktionen und Feldnamen, das Feintuning danach. Claude Code beginnt mit 1, 3, 8 und 9, die von niemandem abhängen.

## 1. Häfen ans Wasser
Bild: `runde9/hafen.png`. Der Hafen steht mitten auf der Wiese, auf **beiden** Karten. Gemessen: Wasser beginnt 19 (Nordland) und 20 (Buchtal) Einheiten vom Mittelpunkt. Die Kaikante des Modells liegt aber 5,2 vor der Mitte.

- **Nordland:** `haf` in `nordland12.json` auf `x -78.125, z -87.5` setzen. Ausprobiert, der Hafen steht dort richtig herum an der Küste.
- **Buchtal:** `haf` in `buchtal2.json` an die Küste. `x 62.5, z -112.5` liegt am Wasser, aber zu nah am Rand des Gebiets: Der halbe Hafen verblasst im Dunst. Eine bessere Stelle suchen, zum Beispiel an der Westküste um `x 21, z -105`, mit genug Abstand zu Deichdorf und zur Flussmündung. Findet sich keine, den Dunst dort zurücknehmen.
- **Wasser unter den Kränen:** Der eingeebnete Bauplatz schüttet das Wasser vor der Kaimauer zu, der Container hängt über Erde. Vor der Kaikante bleibt Wasser. Dort soll ein Schiff anlegen können.
- **Zufahrt:** Die Straße endet sichtbar vor dem Hafentor, ebenso beim Stahlwerk auf Nordland. Straßen reichen immer bis an die Bodenplatte.
- Schiffe, Schiffshorn und Anschlusspunkte der Leitungen auf die neuen Stellen prüfen.

## 2. Kohlehafen
Selbst gebaute Kohlehäfen haben denselben Fehler. `ist_kueste` erlaubt jede Stelle, die im Umkreis von 10 Wasser hat, die Kaikante liegt aber nur etwa 4 vor der Mitte. Auf Nordland liegt an 57 von 113 erlaubten Stellen kein Wasser am Kai. Außerdem ist auf Buchtal das Flussufer erlaubt.
- Nur Stellen erlauben, an denen die Kaikante wirklich im Meer steht und das Land dahinter trocken ist. Beim Platzieren rückt der Hafen an die nächste passende Stelle der Küste, damit man nicht lange suchen muss.
- Vorschau und fertiges Bauwerk stehen gleich.

## 3. Alle Bauwerke prüfen
Ich habe alle Orte beider Karten angesehen. Außer den Häfen und den Zufahrten steht alles richtig. Damit das so bleibt:
- **Neue Prüfung** `tests/pruefe_orte.gd`, läuft in CI mit: für jeden Ort jeder spielbaren Karte Lage im richtigen Gebiet, nicht im Wasser, Abstand zu Nachbarn, Gefälle der Grundfläche, Häfen am Meer, Straße bis zum Tor (oder bewusst keine).
- **Jede baubare Art** einmal an fünf erlaubte Stellen setzen, auf beiden Karten, auch am Hang, am Ufer und am Rand eines Gebiets. Automatisch prüfen: nichts schwebt, nichts steckt im Boden, nichts steht im Wasser, was dort nicht hingehört. Dazu gehören alle Größen, Parks, Lager, Umspannwerke, Seewind, Tagebau, Bohrinsel und Wasserkraft.
- Von jeder Art ein Bild ansehen und Fehler beheben. Bilder nach `docs/bilder/godot/r9/`.

## 4. „Zu wenig Strom“ und „Strom kommt nicht an“ trennen
Bild: `runde9/widerspruch.png`. Eine umgestürzte Leitung schneidet einen Kunden ab. Oben steht „Zu wenig Strom“, die Reserve ist −2,7 MW und alle sechs Felder sind rot. Die Kurve darunter zeigt aber genug Strom. Wer das liest, baut ein Kraftwerk, obwohl er nur die Reparatur abwarten muss.

**An Leons Spielstand geprüft:** Nach der Reparatur steht die Reserve bei +8,4 MW und kein Feld ist rot. Fällt dort die Leitung Kühlhaus Reifberg – Marschen Umspannwerk aus, entsteht fast genau das Bild: Reserve −2,6 MW, alle Felder rot, den ganzen Tag fehlen 2,4 bis 2,6 MW.

**Ursache** in `regeln/stromdaten.gd`: `reserve()` gibt den Überschuss zurück, wechselt aber zu `-max_fehlt`, sobald irgendwo etwas fehlt. `_baue_typtag_ergebnis()` setzt „fehlt“, ohne den Grund zu unterscheiden.

**So soll es sein:**
- **Reserve, sechs Felder und „X MW zu wenig im Winter“** rechnen so, als wären umgestürzte und defekte Leitungen repariert. Sie sagen, ob das Netz grundsätzlich reicht. Dauerhafte Engpässe zählen weiter: Leitung zu klein, Trafo voll, Kunde nie angeschlossen.
- **Der Schaden steht für sich.** Neue Funktion `Regeln.schaden(s) -> Dictionary` `{mw, leitungen: [{id, a, b, fertig_im}], orte: [id], erzeugung_mw}`. `erzeugung_mw` ist, was wegen des Schadens an Kraftwerksleistung fehlt.
- **Leiste oben:** „Strom kommt nicht an“, darunter „2,6 MW Notstrom, Kühlhaus Reifberg“. Bei mehreren „3 Orte“. „Zu wenig Strom“ nur, wenn Kraftwerke und Import wirklich nicht reichen, auch wenn die Ursache ein abgeschnittenes Kraftwerk ist. Dann steht darunter, welches.
- **Tageskurve:** eigene Fläche „Kommt nicht an“ in Gelb, „Fehlt“ bleibt rot und bedeutet nur noch fehlende Erzeugung.
- **Probleme links und Anstehend:** „Leitung umgestürzt“ nennt die Strecke, die Orte ohne Strom und wann sie fertig ist. Klick führt dorthin.
- **Trifft beides zu**, erscheinen beide Meldungen getrennt mit eigener Menge.
- Der Grund „Wenn kein Wind weht und keine Sonne scheint“ steht nur da, wenn er stimmt.
- Aidens Themen `reserve`, `mangel` und `sturm` auf die neuen Fälle prüfen. Er rät nie zu einem Kraftwerk, wenn nur eine Leitung fehlt.

**Prüfungen:** genug Erzeugung und ein Kunde abgeschnitten, zu wenig Erzeugung bei heilen Leitungen, beides zugleich, Kraftwerk abgeschnitten, Leitung zu klein, Doppelleitung mit einem Ausfall, zwei getrennte Netze. Die Spielstärke darf sich dadurch nicht ändern: Geld, Strafen und Notfälle rechnen wie bisher.

## 5. Brennstoff: Ein leeres Lager darf nie schaden
Bild: `runde9/lager_leer.png`. Leon hat einen Gasspeicher gebaut, im Dezember war er leer. Plötzlich stand die Reserve bei −13,8 MW und ein Feld auf „Vorrat fehlt“, obwohl beide Gaskraftwerke voll liefen. Nichts davon wurde erklärt.

**An Leons Spielstand nachgerechnet**, alle Leitungen heil, Winterverbrauch 49,9 MW:

| | Reserve |
|---|---|
| Lager leer | −13,8 MW |
| gar kein Lager | +2,2 MW |
| Lager voll | +20,5 MW |

**Zwei Fehler** in `regeln/rohstoffe.gd`:
1. `reserve_faktoren()` zählt ein Kraftwerk mit Lager nur mit dem Bestand. Der Direktkauf fehlt, den `kraftwerk_faktoren()` in Wirklichkeit erlaubt. Ohne Lager zählt nur, was in einer Gaskrise zu bekommen wäre. Beides steht nirgends.
2. Das Lager füllt sich nie wieder. `max_monat_kauf` ist das Größere aus Verbrauch und 35 % der Kapazität. Verbraucht das Kraftwerk mehr, bleibt nichts zum Einlagern. In 14 simulierten Monaten blieb es leer, auch im Sommer.

`runde9/lager.patch` ist eine Probe, die beides angeht. Die Reserve stimmt damit, das Lager füllt sich aber noch zu langsam. Als Hinweis verwenden, nicht ungeprüft übernehmen.

**So soll es sein:**
- **Reserve, sechs Felder, die Linien in der Tageskurve und „MW möglich“** zeigen, was wirklich zur Verfügung steht: Vorrat plus normaler Direktkauf. Der Zustand „Vorrat fehlt“ entfällt in den Feldern. Ein Lager macht die Reserve nie kleiner als ohne Lager.
- **Gaskrise getrennt:** `Regeln.krisenreserve(s) -> Dictionary` `{reserve, fehlt_mwh, lager_reicht_monate}` rechnet mit den Krisengrenzen und dem jetzigen Bestand. 💡 In der Übersicht eine dritte Zeile „Winter, Gaskrise“, sobald es Gaskraftwerke gibt. Fehlt dort etwas, steht unter Anstehend „In einer Gaskrise fehlen 5 MW“ mit dem Weg zur Seite Rohstoffe. Das ist ein Hinweis und keine rote Warnung oben.
- **Füllen:** Ein leeres Lager ist bei genug Geld nach einem Sommer mindestens zu 85 % voll, egal wie groß das Kraftwerk ist. Ist der Tagespreis die einzige Quelle, bremst ein Anteil unter 100 % das Füllen nicht.
- **Notvorrat:** Neues Feld `fuellen.not`, voreingestellt 25 %. Diesen Teil gibt das Lager nur in einer Gaskrise oder bei einem Lieferausfall ab. Im Fenster des Lagers einstellbar, auch auf 0.
- **Beim Bauen** steht neben den Bögen: welche Kraftwerke es beliefert, wie lange der volle Vorrat im Winter reicht und was es ungefähr im Jahr spart. Ist kein passendes Kraftwerk in Reichweite, steht „Kein Gaskraftwerk in Reichweite“ in Rot. Leon hat so einen Speicher gebaut, der niemanden belieferte.
- **Fenster des Lagers:** Ist es leer, steht dort „Leer, das Kraftwerk kauft direkt ein“ mit dem Aufschlag in €.
- **Aiden:** `lager`, `vorrat_knapp` und `krise` sind in `docs/texte/begleiter.json` neu geschrieben, bitte unverändert übernehmen. Tooltips an der Reserve und an den beiden Linien der Tageskurve sagen in einem Satz, was mitzählt.

**Prüfungen:** leeres Lager nie schlechter als keines, Lager füllt sich mit kleinem und großem Kraftwerk, Notvorrat bleibt liegen und hilft in der Krise, Lager ohne Kraftwerk. Die Prüfung `R7.2 Reserve mit und ohne Vorrat` beschreibt das alte Verhalten und wird ersetzt. Danach die drei Spielstile auf beiden Karten laufen lassen und mit `docs/status/balancing.md` vergleichen. Lager sollen sich weiter lohnen.

## 6. Lieferverträge
Leons Vertrag lief nach zwölf Monaten aus. Er hat ihn neu abgeschlossen, und die Reserve sprang von −17,2 auf +17,1 MW. Nachgerechnet: Der Vertrag hatte nur das leere Lager gefüllt. Mit der Korrektur aus Abschnitt 5 steht die Reserve mit und ohne Vertrag bei +17,1 MW. **Ein Vertrag ändert Kosten und Krisensicherheit, nie die normale Reserve.**

- **Laufzeit wählbar:** 1, 3 oder 5 Jahre. Länger ist etwas günstiger, Vorschlag 3 % und 5 %.
- **Verlängern:** Schalter „Verlängert sich“, voreingestellt an, zum dann gültigen Preis. Zwei Monate vorher kommt ein Hinweis mit altem und neuem Preis (`liefervertrag_bald`). Kein Vertrag läuft unbemerkt aus.
- **Kündigen** kostet drei Monatsgebühren. Heute ist es umsonst, dadurch hätte eine lange Laufzeit keinen Nachteil.
- **Menge:** Auf nicht abgenommene Mengen fallen 15 % des Preises an. Leon hatte 19.200 MWh im Monat bestellt und verbraucht im Schnitt etwa 9.600. Das kostet ihn rund 125 Tsd. € im Monat für nichts. Vorgeschlagen wird künftig der Verbrauch eines ruhigen Monats aus den letzten zwölf, nicht der letzte Monat. Zu viel bestellt steht deutlich da, mit Betrag.
- **Ohne Lager** beliefert ein Vertrag die Kraftwerke direkt und spart den Aufschlag.
- **In einer Gaskrise** gelten Preis und Menge weiter. Das ist der eigentliche Grund für einen Vertrag und zählt in `krisenreserve` mit.
- **Angebot auf einen Blick:** „Mit Vertrag etwa 9,8 Mio. € im Jahr, zum Tagespreis 10,4 Mio. €, in einer Gaskrise 14 Mio. €“. Die Zahlen kommen aus den Regeln und müssen stimmen, auch wenn der Vertrag sich gerade nicht lohnt.

Schnittstelle:
- `lieferanten(s, roh)` zusätzlich `laufzeiten: [{jahre, preis}]`, im Vertrag `ende_monat`, `jahre`, `verlaengern`
- `schliesse_liefervertrag(s, lieferant, roh, menge, jahre = 1, verlaengern = true)`, `setze_vertrag(s, id, {verlaengern})`
- `vertrag_vorschau(s, lieferant, roh, menge, jahre) -> Dictionary` `{kosten_jahr, tagespreis_jahr, krise_jahr, gebuehr_monat, menge_rat}`
- `kuendigungskosten(s, id) -> float`

Aidens Thema `lieferant` ist in `docs/texte/begleiter.json` neu geschrieben.

**Prüfungen:** Reserve mit und ohne Vertrag gleich, Verlängerung, Hinweis, Kündigung, Vertrag ohne Lager, zu viel bestellt, Vorschau gegen eine wirklich gespielte Partie über zwölf Monate.

## 7. Quellen verständlich, Batterie sinnvoll
Bild: `runde9/quellen.png`. Um 23 Uhr steht beim Windpark „13,7 von 28,3 MW“. Leon dachte, fast die Hälfte des Winds bliebe ungenutzt. In Wirklichkeit war nicht mehr Wind da. An seinem Spielstand über vier Monate nachgerechnet: Kein Windstrom wurde verschenkt.
- **Tooltip der Quellen:** drei Spalten „Jetzt“, „Gerade möglich“ und „Installiert“. Beim Windpark also 13,7, 13,7 und 28,3. Ein Solarpark in der Nacht zeigt 0, 0 und 12,8. Bei Batterien steht in der zweiten Spalte, was der Ladestand hergibt.
- Wird wirklich etwas abgeregelt, steht das in Gelb dabei: „4 MW abgeregelt, Leitung voll“ mit dem Grund.
- Dieselbe Unterscheidung im Fenster des Windparks und auf der Seite Kraftwerke.
- **Batterie:** Im August lädt sie nachts aus Wind und gibt um 16 Uhr alles in einer einzigen Stunde ab. In der Kurve ist das eine spitze grüne Zacke, und zur Abendspitze ist sie leer. Sie soll sich über die Stunden mit dem höchsten Restverbrauch verteilen, meist 17 bis 21 Uhr. Geladen wird aus Wind und Sonne, die sonst verloren gingen oder billig exportiert würden, nie aus Gas.

## 8. Rand um den Bauen-Knopf
Der Halbkreis um das gelbe Sechseck wird selbst ein Sechseck, mit überall gleichem Abstand zum Knopf. Vorlage `runde9/knopfform.patch`, Bild `runde9/knopfform.png`, ausprobiert in Ruhe, beim Bauen und in der Leitwarte.
- Der Schatten in `leistenschatten.gdshader` rechnet noch mit einem Kreis und braucht dieselbe Form.
- Übergänge beim Öffnen und Schließen ansehen, dabei darf nichts springen.
- Das Netzplan-Menü und die Hervorhebung von Aiden am Knopf prüfen.

## 9. Klänge
Leon hat Varianten angehört und ausgewählt. Die Dateien liegen in `runde9/`, unverändert nach `spiel/modelle/ton/` übernehmen.

| Datei | Wann |
|---|---|
| `aiden.ogg` | ersetzt den alten Klang. Der helle Ton hat genervt |
| `leitung_an.ogg` | neue Leitung ist fertig und führt Strom, ebenso Solarpark, Batterie, Umspannwerk |
| `kraftwerk_an.ogg` | neues Kraftwerk mit Turbine ist fertig: Gas, Kohle, Kernkraft, Biogas, Erdwärme, Wasser, Wind, Pumpspeicher |
| `fertig.ogg` | bleibt für alles andere, was fertig wird |

- Bekommt durch die Leitung ein Ort zum ersten Mal Strom, kommt erst `leitung_an`, gut eine Sekunde später `strom_an`.
- Werden im selben Monat mehrere Dinge fertig, klingt nur das wichtigste: Kraftwerk vor Leitung vor allem anderen.
- Aiden klingt nur, wenn ein neuer Hinweis erscheint, nicht beim Weiterblättern. Kommt er direkt nach einem Klick zum Bauen, klingt nur das Bauen.
- Herkunft in `LIZENZEN.md`: alle drei selbst berechnet mit `runde9/klaenge.py`.

## 10. Zum Schluss
Im Spielprotokoll steht das Jahr 4 in Leons Datei doppelt (`jahre`, zweimal Monat 48). Jedes Jahr nur einmal eintragen.

Versionsnummer auf „Demo 0.8“, damit man die Protokolle unterscheiden kann. Ein neues Spiel auf Nordland bis zum Hafen spielen. Alle Prüfungen und der Windows-Bau müssen grün sein.

## 11. Nachtrag: Altes Dorfkraftwerk abreißen
Nach zwei Modernisierungen lässt sich das alte Dorfkraftwerk nicht mehr erneuern, abreißen aber auch nicht. In Leons Partie steht es defekt in Altdorf. Die Regeln könnten es, nur `abreissbar()` in `ui/ortskarte.gd` lehnt alles ohne `b` ab.

Am Kraftwerk hängen vier Leitungen, darunter die zum Netzanschluss. An Leons Spielstand nachgerechnet:

| | Import möglich | Reserve |
|---|---|---|
| jetzt | 31 MW | 13,4 MW |
| einfach abgerissen | 27 MW | 9,4 MW |
| Schaltpunkt bleibt stehen | 31 MW | 13,4 MW |

- **Abreißen erlauben**, sobald die Einführung vorbei oder ausgeschaltet ist.
- **„Leitungen behalten“:** Hängen an einem Kraftwerk zwei oder mehr Leitungen derselben Spannung, bleibt beim Abriss auf Wunsch ein Schaltpunkt (`abzw`, Preis wie sonst) an derselben Stelle. Voreingestellt an. Gilt für alle Kraftwerke. Doppelleitungen bleiben erhalten.
- **Vor dem Bestätigen** steht da, was sich ändert: Reserve vorher und nachher, Import, Orte ohne Strom, Kosten. Schadet es, steht es in Rot.
- **Im Fenster des Kraftwerks** steht nach der zweiten Modernisierung statt eines grauen Knopfs: „Lässt sich nicht mehr modernisieren“, daneben „Abreißen“. Ist es alt und defekt, führt auch der Hinweis unter Probleme dorthin.
- Danach nachsehen, dass nichts mehr das Kraftwerk `akw` voraussetzt: Aiden, Verkehr, Netzanschluss, Kamera beim Start eines alten Stands.

Antigravity: `Regeln.reisse_ab(s, ort, behalten = false)` und `Regeln.abriss_vorschau(s, ort_id, behalten) -> Dictionary` `{reserve_vor, reserve_nach, import_vor, import_nach, ohne_strom: [id], kosten, kann_behalten}`. Claude Code: Anzeige.

**Prüfungen:** Abriss mit und ohne Schaltpunkt, defektes Kraftwerk, laufende Modernisierung, Doppelleitung, neues Spiel während der Einführung.

## 12. Nachtrag: Netzanschluss frei verbinden
Leon ging davon aus, dass der Netzanschluss fest am alten Dorfkraftwerk hängt. Die Regeln erlauben längst andere Leitungen, in seiner Partie zum Beispiel zum Altdorf Schaltpunkt oder zum mittleren Gaskraftwerk. Das Umspannwerk liegt mit 46 km außer Reichweite, 20 kV reicht 32 km. Im Spiel sieht man davon nichts.

- **Fenster des Netzanschlusses:** Knopf „Verbinden“. Er nimmt die Leitung in die Hand, auf der Karte leuchten alle Orte in Reichweite. Was zu weit weg ist, zeigt „46 km, 20 kV reicht 32 km“. Dazu der Hinweis, dass ein Schaltpunkt dazwischen hilft oder ab dem mittleren Netzanschluss 110 kV geht.
- **Umhängen:** Im Fenster jeder Leitung lässt sich ein Ende an einen anderen Ort hängen. Man wählt das Ende und klickt das neue Ziel an, mit Preis vorher. Die alte Leitung bleibt in Betrieb, bis die neue steht, und verschwindet dann. Preis und Bauzeit wie bei einer neuen Leitung. Den Ablauf gibt es schon beim Abriss am Planende.
- Ist der Netzanschluss mit nichts mehr verbunden, steht das unter Probleme: „Netzanschluss ist nicht verbunden, kein Import und Export“.
- Gilt genauso für Grenzleitungen.

Antigravity: `Regeln.plane_umhaengen(s, leitung_id, von_ort, zu_ort) -> Dictionary` `{e, c, km, v, monate}` und `Regeln.haenge_um(s, leitung_id, von_ort, zu_ort) -> String`. Claude Code: Anzeige und Bedienung.

**Prüfungen:** Umhängen mit Doppelleitung, während eines Sturmschadens, zu weit, Abbruch während des Baus (die alte Leitung bleibt), Netzanschluss ohne Verbindung.

## 13. Nachtrag aus der Abnahme: Obergrenze beim Direktkauf
Abnahme am 28.12.2026 auf `d52314b`: alle Prüfungen grün, Leons gemeldete Punkte sind behoben. Ein Rest bleibt.

`DIREKT_GRENZE_NORMAL` begrenzt Gas auch in normalen Zeiten auf 14.000 MWh im Monat. In Leons großem Netz (32.000 MWh im Monat) fällt die Reserve bei leerem Lager deshalb weiter von +26,7 auf −6,5 MW, und die Gaskrise steht mit +14,6 MW besser da als der Normalfall. In einer Partie ohne Vertrag stand die Reserve nach einer Gaskrise drei Monate auf −14 MW.

**Lösung:** In normalen Zeiten gibt es keine Obergrenze, nur in einer Gaskrise oder bei einem Lieferausfall. Mit Leons Zustimmung am 29.12.2026 auf `agent/regeln` eingebaut (`b79df36`). `agent/welt` übernimmt es beim nächsten Zusammenführen. Damit bleibt die Reserve gleich, alle 180 Prüfungen sind grün, die Kasse ändert sich über 30 Monate um 4 Tsd. €. Die Demo für Leons Freunde ist schon so gebaut.

**Noch ergänzen:** Prüfung mit einem großen Netz (Verbrauch über 14.000 MWh): Reserve mit vollem, leerem und ohne Lager gleich, `krisenreserve` nie höher als die normale Reserve. Danach das Balancing kurz gegenprüfen.

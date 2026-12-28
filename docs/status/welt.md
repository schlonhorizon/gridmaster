# Status: welt

**Runde 9 ist fertig.** Runde 8 bis 1 stehen unten.

**Bereit zum Einbauen:** Runde 9 ja (letzter Commit auf `agent/welt`), Runde 8 ja (Commit `195d229`), Runde 7 ja (Commit `ce13d52`), Runde 6 ja (Commit `59593c7`) · **Stil bereit: ja** (Regeln siehe unten)

## Runde 9

**Bereit zum Einbauen:** ja, letzter Commit auf `agent/welt`. Enthalten sind `main` und `agent/regeln` bis `8a84251`. Bilder in `docs/bilder/godot/r9/`.

Geprüft auf dem letzten Stand: Regeln 180 OK, 0 Fehler (vor der letzten Änderung am Boden, die keine Regeln berührt). Bauwerke auf beiden Karten mit je vier Saaten, 8790 OK, 0 Fehler. Stil 77 Dateien, 0 Verstöße. Begleiter 15 Schritte und 54 Themen, 0 Fehler. Start ohne Fehlermeldung.

Die Regelprüfung misst auch Zeiten. Läuft nebenher viel anderes, reißen zwei davon die Grenze (77 statt 60 ms, 680 statt 400 ms). Allein laufen gelassen sind sie grün.

### Fertig
- **1 Häfen** `a8acf0e`: Beide Häfen stehen am Wasser, der Frachter legt an, die Straßen reichen bis zum Tor. Buchtal: `x 14.5, z -104.5`. Im Probespiel auf Nordland kommt die Leitung sauber von der Landseite an (`hafen_nordland.jpg`).
- **2 Kohlehafen** `31d4c6a`: rastet beim Bauen an der Küste ein und zeigt vorher, wie er steht.
- **3 Bauwerke** `ad79642` `35c44f2`: `tests/pruefe_orte.gd` prüft alle Orte und jede baubare Art auf beiden Karten und läuft auf GitHub mit. Bauwerke lassen dem Fluss sein Bett, Sockel und Parks stehen auf dem fertigen Boden. Stehen zwei große Bauwerke am Hang dicht nebeneinander, ragt der Boden nicht mehr durch die untere Platte.
- **4 Strom kommt nicht an** `7a74561`: eigene Anzeige neben „Zu wenig Strom“, oben, in der Übersicht, in der Kurve und unter Probleme. Aidens neue Texte sind übernommen.
- **5 Lager** `ef8fa53`: Zeile „Winter, Gaskrise“ in der Übersicht, Notvorrat einstellbar. Beim Bauen steht, für welche Kraftwerke das Lager da ist, wie lange es reicht und was es spart.
- **6 Lieferverträge** `1170f11`: Laufzeit, Verlängerung, Vergleich mit dem Tagespreis und der Gaskrise, Kosten der Kündigung. Meldung vor dem Ende und nach der Verlängerung.
- **7 Quellen** `ed67cb3`: Jetzt, Gerade möglich und Installiert, dazu wie viel warum abgeregelt wird.
- **8 Bauen-Knopf, 9 Klänge** `0a233de`: Rand als Sechseck, Klänge für Leitung, Kraftwerk und Aiden mit Quellen in `LIZENZEN.md`.
- **11 Altes Dorfkraftwerk** `f1c80ae`: lässt sich abreißen. Das Fenster zeigt Reserve und Import vorher und nachher, auf Wunsch bleiben die Leitungen und ein Schaltpunkt.
- **12 Netzanschluss** `0844ebb`: „Verbinden“ im Fenster, auch bei der Grenzleitung. Orte in Reichweite leuchten. Zu weit heißt „65 km, 20 kV reicht 32 km“ mit dem, was hilft. Jede Leitung lässt sich an einem Ende umhängen, die alte bleibt, bis die neue steht. Ohne Verbindung steht „Netzanschluss ist nicht verbunden“ unter Probleme.

**Durchgespielt**

| Fall | Ergebnis |
|---|---|
| Neues Spiel auf Nordland, vom automatischen Spieler gespielt (Saat 77) | Hafen in Monat 76 angeschlossen |
| Dasselbe mit Saat 154, 170 Monate | der automatische Spieler kauft das Hafengebiet nicht |
| Umhängen mit Doppelleitung | bleibt doppelt, alte Leitung verschwindet bei Fertigstellung |
| Umhängen bei Sturmschaden | geht, die beschädigte Leitung verschwindet danach |
| Abbruch während des Baus | alte Leitung bleibt |
| Zu weit, Netzanschluss ohne Verbindung, Grenzleitung | im Bild geprüft |
| Abriss heil, defekt, während der Modernisierung, je mit und ohne Leitungen | geht, kein Projekt bleibt übrig |

### Offen
- Leon hört sich die drei neuen Klänge an.

### Selbst entschieden
- Solange die Regeln es nicht selbst verbieten, sperrt `Groessen.darf_bauen` große Bauwerke im Fluss sowie Seepark und Bohrinsel außerhalb des Meeres.
- Reparatur und Modernisierung klingen wie `fertig`. Geht ein Kraftwerk samt Anschluss ans Netz, klingt nur `kraftwerk_an`. Öl klingt wie ein Kraftwerk mit Turbine.
- Volle Leitungen und fehlende Verbindungen zählen auch als „Strom kommt nicht an“. Ein Sturmschaden steht nur einmal unter Probleme, beim Eintrag der Leitung.
- Der Vorrat wird nie rot, weil ein leeres Lager nur teurer ist. Das alte Dorfkraftwerk zählt nicht für die Gaskrisen-Zeile.
- „Gerade möglich“ steht im Ortsfenster nur bei Wind, Sonne, Wasser und Speichern.
- Das Abrissfenster mit den Folgen gilt für alle Orte, nicht nur für Kraftwerke.
- Umhängen gibt es nicht während der Einführung und nicht in der Planung. Wird eine Leitung schon umgehängt, steht das im Fenster statt der Knöpfe.
- Steht das Ziel weiter weg und beide Orte können 110 kV, plant das Umhängen gleich 110 kV. Spannung, Preis und Bauzeit stehen vorher an der Maus.

### Wünsche an andere
- **regeln:** Sturmschäden suchen unter `hit.l`, im Stand steht `hit.ids`. Bei mir ausgeglichen.
- **regeln:** `menge_rat` in `vertrag_vorschau` folgt dem Verlauf. Kommt ein Kohlekraftwerk dazu, schlägt es noch Monate zu viel Gas vor (Probespiel: 17.600 MWh bei 5.992 MWh Verbrauch). Der Kostenvergleich darunter stimmt.
- **regeln:** `plane_umhaengen` erlaubt eine Leitung, die schon umgehängt wird, noch einmal umzuhängen. Die Oberfläche verhindert das.
- **regeln:** Abstand großer Bauwerke zum Fluss und „Seepark, Bohrinsel nur im Meer“ als Regel übernehmen. `kohlehafen_platz` ist zu langsam für die Vorschau, `kommt_nicht_an` als Reihe über 24 Stunden wäre schneller.
- **Karten:** Der Tagebau auf Nordland grenzt dicht an ein Dorfhaus.

### Nicht getestet
- Wie die drei Klänge klingen. Das Probespiel hat kein Mensch gespielt.
- „Kein Gaskraftwerk in Reichweite“ beim Lager, Leitung zu klein und zwei getrennte Netze im Bild.
- Die Einführung nach dem Abriss des alten Dorfkraftwerks noch einmal zu starten.
- Alte Spielstände behalten den Hafen an der alten Stelle auf der Wiese.

## Runde 8

**Bereit zum Einbauen:** ja, letzter Commit auf `agent/welt`. Netzplan (`cfe99fb`) und Mauern (`874d97f`) sind eigene Commits. Enthalten sind `main` bis `4be8299`, `agent/regeln` bis `6c5d78d` und `agent/modelle` bis `19cdc04` mit allen 48 Klängen.

Geprüft auf dem letzten Stand: Regeln 148 OK, 0 Fehler. Stil 77 Dateien, 0 Verstöße. Begleiter 15 Schritte und 54 Themen, 0 Fehler. Start ohne Fehlermeldung.

### Fertig
- **Netzplan bleibt stehen** `cfe99fb`
  - Die drei Ebenen sind jetzt `Node2D`. Andere `Control` ohne Größe liegen fest auf dem Bildschirm und sind nicht betroffen.
  - Die Bildmitte bleibt im Netzplan in den Gebieten.
  - Gemessen in 14 Ansichten, in Pause und im Zeitraffer, mit Zoom, bei 1600 × 900, während der Bewegung:

| Plan leer in | vorher | nachher |
|---|---|---|
| Fahren mit Tasten | 505 von 672 Bildern | 0 von 672 |
| Ziehen mit der Maus | 134 von 448 | 0 von 448 |
| Stand | 2 von 28 | 0 von 28 |
| Kartenrand, acht Richtungen | 5 von 8 | 0 von 8 |

- **Mauern um Orte** `874d97f`
  - Mauern stehen nur noch oben am Hang, als ein kurzer Bogen an der steilsten Stelle, höchstens 22 % des Umfangs. Sonst läuft der Hang aus.
  - Die Oberseite hat die Farbe des Bodens. In fremden Gebieten verblassen sie, im Winter liegt Schnee darauf.
  - Bilder von Waldheim, fremd und eigen, Sommer und Winter, in `docs/bilder/godot/r8/`. Auch Steinbruch, Seeburg, Hochalm und Kesselstadt angesehen. Kesselstadt hat auf Nordland keine Mauer mehr.
  - `--karte=nordland12` lädt das richtige Gelände. Bei einem ganzen Spielstand erkennt `--stand` die Karte selbst.
- **Ton**
  - `welt/ton.gd` ist die eine Stelle: `Ton.spiele(name)` für Klicks und Handgriffe, `Ton.meldung(name)` für Nachrichten. Fehlende Dateien bleiben still. Was in der Welt klingt, steht in `welt/klangwelt.gd`.
  - Knöpfe, Reiter, Schalter, Listen und Fenster bekommen ihren Klang zentral. Gesperrte Knöpfe antworten mit `geht_nicht`. Löst ein Klick mehreres aus, klingt nur das Wichtigste.
  - Höchstens sechs Bauwerke gleichzeitig, von ihrem Ort aus, je näher desto lauter. Still sind Fremdes, Kaputtes und alles, was gerade nicht läuft.
  - Vögel am Tag und Grillen in der Nacht je nach Jahreszeit, Wind nach Wetter, Sturm mit Regen und Donner, Meer und Fluss in der Nähe.
  - Selten eine Kirchglocke am Mittag (nur in der ersten Tempostufe, höchstens alle drei Minuten) und ein Schiffshorn am Hafen.
  - In der Pause werden Werke und Baustellen leise. Liegt das Fenster im Hintergrund, ist es still. Im Hauptmenü gibt es Umgebung und Klicks.
  - Effekte starten mit 70 %, Umgebung mit 50 %. Der Musikregler ist ausgeblendet.
  - Der Griff der Tonregler blieb nach dem Loslassen an der Maus hängen. Das ist behoben.

**Mitgeschnitten und gemessen** (`--write-movie`, echte Klänge, Regler auf Startwerten)

| Ablauf | Ergebnis |
|---|---|
| Übersteuern | nein, höchste Spitze −8,6 dB |
| Tempo 1, 2 und 3 am selben Ort, ohne Meldungen | −37 dB, −34 bis −35 dB, −36 bis −37 dB |
| Pause am selben Ort | 3 bis 4 dB leiser |
| Abbrüche oder Sprünge in Werken, Wasser und Wetter | keine |
| Fünf Meldungen im selben Moment, 0,5 Sekunden später noch einmal | ein Klang, der wichtigste |
| Kirchglocke am Mittag, Schiffshorn am Hafen | klingen am richtigen Ort (Horn von Hand ausgelöst) |
| Bilder je Sekunde bei 80 Orten, 1920 × 1080, ohne VSync | 82, von nah im Zeitraffer 141 |
| Rechenzeit für den Ton | 0,015 ms je Bild, dazu viermal je Sekunde 0,35 ms |

### Offen
- Leon hört sich an, ob Klang und Lautstärke passen. Ohne Meldungen liegt der Ton mit den Startwerten bei etwa −34 bis −44 dB und ist damit eher leise.

### Selbst entschieden
- Werke und Baustellen hängen am Regler Umgebung, nicht an Effekte. Wer Ruhe will, dreht einen Regler herunter und behält die Klicks.
- Im Zeitraffer folgen Tag und Nacht dem Mittelwert, sonst würden sie alle fünf Sekunden wechseln.
- Hinweise ohne Handlungsbedarf, etwa das Ende einer Gaskrise, kommen ohne Klang.
- Solar ist still. Speicher, Umspannwerke und Netzanschlüsse brummen leise. Stahlwerk klingt wie Fabrik, Kühlhaus wie Rechenzentrum, Öl und Gasfeld wie Gas, Geothermie wie Biomasse. Der Flughafen ist still, dafür gibt es keinen Klang.
- Die neuen Startwerte ersetzen beim ersten Start einmal die gespeicherten Werte für Effekte und Umgebung. Bisher gab es nichts zu hören.
- Ein Begrenzer auf der Summe hält alles unter −1 dB.

### Wünsche an andere
- **regeln (Menü):** `Optionen.standard()` auf Effekte 0.7 und Umgebung 0.5 setzen und den Musikregler weglassen. Bis dahin macht das `ton.gd` von außen.
- **regeln (Menü):** `OptionenPanel` ruft bei jeder Reglerbewegung `Optionen.wende_an` auf und stellt damit auch das Fenster neu. Dabei geht das Loslassen der Maus verloren. Die Tonregler sind von außen umgangen, die Regler für Größe der Oberfläche und Kameratempo dürften denselben Fehler haben (nicht getestet).
- Der Wunsch zum Firmennamen auf Nordland aus Runde 7 ist erledigt, danke.

### Nicht getestet
- Wie es klingt. Gemessen sind nur Pegel, Zeitpunkte und Verlauf.
- Stummschalten im Hintergrund ist nur mit der nachgestellten Nachricht des Systems geprüft, nicht durch echtes Wechseln des Fensters.
- Eine lange Partie mit Ton, also ob nach zwei Stunden etwas nervt.
- Hochalm fremd und im Winter aus der Nähe.

## Runde 7

**Bereit zum Einbauen:** ja, letzter Commit auf `agent/welt`. `agent/regeln` ist bis `5ef7ea0` (Balancing) enthalten, `agent/modelle` und `main` auch. Bilder in `docs/bilder/godot/r7/`.

Geprüft auf dem letzten Stand: Regeln 145 OK, 0 Fehler. Stil 77 Dateien, 0 Verstöße. Begleiter 15 Schritte und 54 Themen, 0 Fehler. Start ohne Fehlermeldung.

### Fertig
- **1. Aiden im richtigen Moment**
  - Neue `begleiter.json` unverändert übernommen: 15 Schritte Einführung, 54 Themen, die auf nichts warten.
  - Wer etwas selbst öffnet oder in die Hand nimmt, bekommt das Thema sofort, auch mitten in der Einführung und neben einer offenen Anfrage. Danach geht es bei derselben Seite weiter.
  - Durch das Spiel ausgelöste Themen kommen nach `prio`, mit mindestens 20 Sekunden Abstand. Was nicht mehr stimmt, verfällt.
  - Schritte, die jemand schon allein erledigt hat, fallen weg. Sobald Altdorf Strom hat, ist alles benutzbar.
  - Alle neuen Bedingungen, Ziele und Platzhalter aus der Anleitung. Ein neues Thema braucht nur einen Eintrag in der Datei, die Prüfung meldet Tippfehler.
  - Fenster etwas höher, immer gleich groß, mit 231 Zeichen geprüft. Es passt jetzt neben die Bauleiste und verdeckt in der Leitwarte die Reiter nicht mehr.
  - „Schon erklärt“ in der Leitwarte unter Aufträge, mit den Zahlen von damals.
  - Meldung zu einem Ziel nennt einen Entwicklungspunkt nur noch, wenn es wirklich einen gab.
- **2. Brennstoff und Lager** (mit den echten Regeln aus `d00d84a`)
  - Lager bauen: drei Größen, Reichweite als Kreis, Bögen zu den Kraftwerken, die es übernimmt, dazu wie viele es sind und wie lange der Vorrat reicht.
  - Lagerfenster: Vorrat der letzten und nächsten 12 Monate mit Strich „reicht bis“, Kraftwerke sortieren, entfernen und auf der Karte per Klick zuordnen, eigene Förderung und Verträge, Einkauf zum Tagespreis, Auffüllziel und Einkaufsmonate, Stein- oder Braunkohle, Ausbau.
  - Kraftwerksfenster: woher der Brennstoff kommt und wie lange er reicht. Ein Klick führt zum Lager.
  - Karten → Versorgung: Lager mit Füllstand, Kraftwerke mit Reichweite in Monaten, Förderung, Hafen, Bögen dicker nach Menge und farbig nach Brennstoff.
  - Leitwarte → Rohstoffe wie Seite Strom: Vorrat im Land und Tagespreis untereinander auf derselben Zeitachse, Tabelle der Lager, Lieferanten mit Verträgen.
  - Probleme links: Kraftwerke ohne Brennstoff vor dem fehlenden Strom, knappe Lager. Meldungen für knappen Vorrat, Lieferausfall, fehlenden Brennstoff und ausgelaufenen Vertrag.
  - Das Lagermodell zeigt den Füllstand. Tankwagen, Kohlelaster, kurzer Kohlezug und Gastanker fahren, sobald es passende Lager gibt.
- **3. Große Karte Nordland** (Teststand mit 101 Orten und 85 Leitungen in 11 Gebieten, 2560×1440)
  - Ganze Karte passt ins Bild, der Netzplan zeigt auch eigene Gebiete, in denen noch nichts steht.
  - Netzplan zeichnet nur noch die wandernden Punkte in jedem Bild neu. Land, Linien und Schilder stehen, bis sich etwas ändert.
  - Der Monatswechsel stockte über eine halbe Sekunde. Die langsamste Rechnung läuft jetzt nebenher.
  - „Reicht noch“ bei Lagern kommt aus dem Verlauf der nächsten zwölf Monate. Vorher stand bei jedem Lager, das monatlich nachkauft, „unter 1 Monat“. Meldungen zu knappem Vorrat wiederholen sich nicht mehr jeden Monat.
  - Leitwarte mit 11 Gebieten angesehen: Kraftwerke, Netz, Kunden, Strom, Rohstoffe.

| Messung auf Nordland | vorher | nachher |
|---|---|---|
| Karte, Bilder je Sekunde | 54 bis 60 | 60 |
| Netzplan, Bilder je Sekunde | 37 bis 39 | 60 bis 61 |
| Längstes Bild beim Monatswechsel | 452 bis 552 ms | 136 bis 185 ms |
- **4. Bisher ungeprüft, jetzt mit der Maus ausgeführt** (Mausklicks per Skript, Bilder angesehen)

| Was | Ergebnis | Behoben |
|---|---|---|
| Seewindpark aufziehen und bauen | geht | |
| Tagebau aufziehen und bauen | geht | |
| Park nur zum Teil bauen, später nachbauen | geht | |
| Park erweitern | geht | Abseits des Parks passierte wortlos nichts, jetzt steht „Fläche direkt neben dem Park aufziehen.“ da |
| Vorschlag zur Entlastung ausführen | geht, auch mit zwei Leitungen auf einen Klick | Schon Bestelltes wird nicht noch einmal angeboten, eine zweite Leitung im Bau steht im Fenster |
| Abriss am Ende eines Plans | geht, nach dem Bau ist die alte Leitung weg | Bis dahin steht im Fenster, dass sie abgerissen wird |
| Doppelleitung mit defektem Stromkreis | trägt weiter, Reparieren angeboten | Die Problemliste meldete „umgestürzt, 1 Ort ohne Strom“ |
| Aiden in den Optionen aus und wieder an | geht, er macht beim selben Schritt weiter | |

- **Neue Regeln eingebaut** (`0dc2188`): Einführung an oder aus aus dem Menü, Aiden-Zeilen kommen aus den Optionen der Regeln, Spielprotokoll mit Schritten, Themen, Dauer und Fehlern, `darf_abschaltvertrag`, `entlastung().leitungen`.
- **5. Texte:** `texte.json` nach `docs/TEXTE.md` überarbeitet. 197 doppelte Einträge entfernt, die überarbeitete Menü- und Entwicklungstexte der Regeln überdeckt hatten. Hauptmenü und Optionen danach angesehen, aber nicht jeden Reiter.
- **6. Als Fremder gespielt:** Nordland, Normal, vom Hauptmenü bis April Jahr 8, mit Mausklicks per Skript bei 2560 × 1440. Eine Pleite war dabei, danach ging es vom letzten Stand weiter. Die Partie lief vor dem Merge des Balancings. Danach habe ich ein neues Spiel bis Dezember Jahr 3 gespielt und den alten Stand von Jahr 8 bis 9.

**Was unklar war und jetzt behoben ist**

| Bereich | Vorher | Jetzt |
|---|---|---|
| Einführung | Blieb an einer Stelle hängen, Notizen gingen beim Monatswechsel verloren | Läuft in einem Zug durch |
| Einführung | Nicht zu sehen, wohin der Windpark soll | Sechs Felder sind weiß markiert, die Zahl der Windräder passt zum Bedarf |
| Einführung | Schilder lagen über Aidens Fenster | Sein Fenster bleibt frei |
| Aiden | Erklärte Export, Abregeln oder Flaute, wenn sie gerade nicht stattfanden | Kommt nur, während es geschieht, und vor anderen Themen |
| Aiden | „Bald beginnt der Winter“ im Januar | Nur von September bis November |
| Aiden | „Der Bautrupp ist schon auf dem Weg“, aber die Leitung lag acht Monate | Beim ersten Sturmschaden beauftragt das Spiel die Reparatur wirklich und meldet den Preis |
| Geld | Pleite ohne Vorwarnung | „Insolvenz in 5 Monaten“ in der Problemliste, das Spiel hält einmal an, danach geht es zurück zum letzten Stand |
| Geld | „Umlage 0 € im Monat“ | „Bleibt es so, zahlst du eine Umlage“ |
| Lieferverträge | Vorgeschlagene Menge lag über dem Bedarf, die Kosten standen nirgends | Nie mehr als der Bedarf, mit Kosten im Monat |
| Brennstoff | „Kraftwerk fehlt Brennstoff“ ohne Grund und Ausweg | Grund steht dabei, dazu „Lager bauen“ oder „Lager zeigen“ |
| Brennstoff | Leeres Lager kaufte erst im April wieder ein | „Sofort einkaufen“ stellt auf das ganze Jahr |
| Brennstoff | „Kein Brennstoff“ neben „reicht noch 6 Monate“ | Beides sagt dasselbe |
| Reserve | Nicht zu sehen, warum ein Gaskraftwerk nicht zählt | Der Hinweis nennt die MW, die wegen unsicherem Brennstoff fehlen |
| Kopfleiste | „Ausgeglichen“, obwohl Strom fehlte | „Zu wenig Strom“ |
| Tagestafel | „Genug“ bei negativer Reserve | „Vorrat fehlt“ |
| Notfall | Nannte Leitung oder Flaute, wenn Brennstoff fehlte oder ein Kraftwerk ausgefallen war | Nennt den wirklichen Grund |
| Leitungen | „Leitung voll“ blieb während der Verstärkung stehen und führte zum doppelten Bau | Zählt nicht mehr als Problem, Bestelltes wird nicht noch einmal angeboten |
| Teilnetze | Als Fließtext schwer zu lesen | Als Liste |
| Bauen | Flaches Aufziehen über zwei Felder wählte nur eines | Alle überfahrenen Felder zählen |
| Bauen | „Zurücknehmen“ ließ einen leeren Park mit Pacht stehen | Der Park verschwindet mit |
| Bauen | Batterie hieß in der Vorschau „Neues Kraftwerk“ | „Neuer Speicher“ |
| Aufträge | Anfrage nannte nicht den höchsten Verbrauch, Auftragskarte blieb offen | Höchster Verbrauch steht da, die Karte schließt sich |
| Gebiete | Kaufkarte erschien weit weg vom Klick | Direkt an der Stelle, Knopf „Gebiet kaufen“ |
| Karte | Zeitung und Begrüßung nannten auf Nordland „Buchtal“ | „Nordland-Anzeiger“ und „Nordland“ |

### Wann kam welches Thema?
Zwei Partien per Skript mit Mausklicks auf Buchtal. „Eigen“ hält sich nicht an die Einführung und öffnet jeden Monat etwas anderes, „folgt“ macht alles mit. Gelesen wurde ohne Pause, darum kommen Themen hier dichter als bei einem Menschen. Kein Thema kam später als einen Monat.

| Thema | eigen: ausgelöst / gezeigt | folgt: ausgelöst / gezeigt |
|---|---|---|
| Entwicklung | 1 / 1 (angeklickt) | 7 / 7 (erster Punkt) |
| Netzplan, Baustellen | 2 / 2 | nicht geöffnet |
| Geld, Umwelt, Netzseite | 3 / 3 | Geld 6 / 6 |
| Reserve | 4 / 4 | 8 / 9 |
| Fenster eines Kraftwerks | 4 / 4 | 5 / 5 |
| 110 kV, zweiter Stromkreis | 5 / 5 | 110 kV 20 / 20 (Leitung knapp) |
| Umspannwerk, Solarpark | 6 / 6 | nicht gewählt |
| Karten, Bodenschätze, Planung | 1, 7 / 1, 7 | nicht geöffnet |
| Vorsorge | 6 / 6 | 6 / 6 |
| Altes Kraftwerk | 8 / 8 | vorher eingeplant |
| Flaute | 22 / 22 | 8 / 8 |
| Export | 19 / 19 | 9 / 10 |
| Anfrage | 11 / 11 (erste Anfrage) | 11 / 11 (erste Anfrage) |
| Neues Gebiet, Gaskraftwerk | 12 / 12 | 12 / 12 |
| Ökostrom | 15 / 15 | 12 / 12 |
| Volle Leitung | 22 / 22 | 20 / 20 |
| Kälte, Abregeln | nicht eingetreten | 22 / 22, 26 / 26 |

### Offen
- In kleinen Diagrammen liegt „Eigener Strom, bei jedem Wetter“ über der Kurve.
- Beim Monatswechsel bleibt auf Nordland ein Ruckler von 136 bis 185 ms.

### Selbst entschieden
- „Einführung aus“ lässt nur die 15 Schritte weg. Die Themen kommen trotzdem, ganz aus geht in den Optionen.
- Fehler im Spiel landen im Protokoll, jeder einmal, mit Datei und Zeile.
- Der Bezug eines Lagers zeigt Förderung und Verträge nur mit ihrer Menge. Die Regeln verteilen beides selbst, ein Anteil je Quelle hätte keine Wirkung. Einstellbar ist der Einkauf zum Tagespreis in fünf Stufen.
- Der Preisverlauf zeigt auch die nächsten 12 Monate. So sieht man, wann Füllen günstig ist.
- Wartet ein Thema auf seine 20 Sekunden, läuft die Zeit höchstens in Stufe 1. In Stufe 3 dauert ein Monat nur 5 Sekunden, sonst käme es Monate zu spät.
- Das Kreuz schließt nur noch den aktuellen Text. Vorher schaltete es Aiden ganz ab, das geht weiter in den Optionen und in der Leitwarte unter Aufträge.
- Bitten verschwinden, solange die Leitwarte offen ist, und lassen sich wegklicken, sobald Altdorf Strom hat.
- Nach 18 Monaten endet die Einführung, auch wenn jemand sie nie zu Ende gemacht hat.
- Zwei Seiten entfallen, wenn ihr Satz nicht stimmt: „Diese Leitung ist schon stark ausgelastet“ ohne knappe Leitung und „Wir haben einen Entwicklungspunkt bekommen“ ohne Punkt.
- Flaute und Abregeln kommen nur mit eigenen Windrädern, die Gaskrise nur, wenn sie etwas kostet. Das alte Dorfkraftwerk ist erst ab Monat 8 ein Thema.
- Beim ersten Sturmschaden schickt das Spiel den Bautrupp von selbst, weil Aiden es so sagt. Ab dem zweiten entscheidet der Spieler.
- Bei drohender Insolvenz (3 Monate oder weniger) hält das Spiel einmal an.
- „Sofort einkaufen“ stellt den Einkauf dauerhaft auf das ganze Jahr. Im Lagerfenster lässt sich das zurückstellen.
- Der Importpreis in der Kopfleiste gilt für die aktuelle Stunde, die Kosten je MWh im Kraftwerksfenster sind über vier Tage gemittelt.
- Bei der ersten Gaskrise spricht nur Aiden, das eigene Fenster dazu kommt ab der zweiten.

### Wünsche an andere
- **regeln, wichtig:** Ein Lager füllt sich im Sommer nicht, wenn seine Kraftwerke viel verbrauchen. `max_monat_kauf = maxf(erw_abg_l, kap * 0.35)` in `rohstoffe.gd` deckt dann nur den Verbrauch. Gemessen mit kleinem Gaslager (16.000 MWh gesamt, Ziel 90 %) und 11.071 MWh Verbrauch: Der Vorrat stand von April bis Oktober unverändert bei 9.229 MWh und war im Januar leer. Vermutlich gehört der Aufbau dazu: `erw_abg_l + kap * 0.35`.
- **regeln, wichtig:** `vorrat_verlauf` rechnet noch mit dem alten Einkauf (`kl * 0.55`). Im selben Fall sagte es den Vorrat für Mai mit etwa 3.000 MWh und „leer im Oktober“ voraus. Tatsächlich blieb er bei 9.229 MWh. Darum stimmen „reicht bis“ und die gestrichelte Linie nicht.
- **regeln:** Zurücknehmen eines neuen Parks erstattet den Anschluss nicht (280 Tsd. €).
- **regeln:** „Abgeregelt“ zählt Windparks ohne fertige Leitung mit. Der Wunsch nach Ökostrom misst den Fortschritt schon beim Anlegen.
- **regeln:** Die Notfall-Ursache ist `engpass` bei fehlendem Brennstoff und Flaute bei einem ausgefallenen Kraftwerk. Die Oberfläche gleicht das aus, besser wäre ein eigener Wert.
- **regeln:** Ein 6-MW-Speicher senkte die Reserve von −2,6 auf −3,5 MW, weil er schon morgens entlädt.
- **regeln (Menü):** Der vorgeschlagene Firmenname ist auch auf Nordland „Buchtaler Stromwerke“.
- **Leon (Texte von Aiden):** Schritt `muehl` sagt „Das schafft unser Kraftwerk noch“, abends reicht es aber nicht (3,6 MW gegen 2,7 MW). Thema `alter` sagt „In ungefähr zwei Jahren“, im Spiel sind es oft nur Monate, ein Platzhalter `{monate}` würde helfen. Thema `punkt` nennt den Zweig „Erzeugung“, im Baum heißen sie „Erneuerbar“ und „Klassisch“.
- **regeln:** Die Welt rechnet `RegelnFinanzlage.monatsmix` nebenher und legt das Ergebnis in `_cache_mix_sig` und `_cache_mix_erg`. Bitte eine eigene Funktion dafür, damit niemand von außen in den Zwischenspeicher greift.
- **regeln:** `reicht_monate` teilt nur den Vorrat durch den Verbrauch, ohne Zugang. Die Oberfläche nimmt darum `vorrat_verlauf().leer_im`. `vorrat_knapp` kommt aus demselben Grund auch bei Lagern, die gut versorgt sind.
- **regeln:** `anteil` bei `foerderung` und `vertrag` wirkt nicht: Schritt c und d in `_berechne_lager_zugaenge` geben den Rest sofort demselben Lager, das erste nach Kennung bekommt alles. Wenn Leon Verträge auf Lager aufteilen soll, müsste der Rest erst nach allen Anteilen verteilt werden. Dann baue ich die Prozente ein.
- **regeln:** `hauptmenue.gd` setzt bei „Einführung aus“ auch `begleiter_aktiv` auf falsch. Die Themen sollen aber trotzdem kommen, so steht es auch im Menü. Im Spiel wirkt der Wert nicht, in den Optionen des Hauptmenüs steht er danach falsch.
- **regeln:** Der Mangel heißt auch dann `umgestuerzt`, wenn nur ein Stromkreis einer Doppelleitung ausgefallen ist. Die Oberfläche zeigt ihn als fehlende Leistung.
- **Leon:** Die Themen haben in der Datei keine Überschrift. Für „Schon erklärt“ stehen sie in `texte.json` unter `thema.ID`. Ein freiwilliges Feld `name` in `begleiter.json` geht vor, ohne beides steht dort der erste Satz.

### Nicht getestet
- Eine ganze Partie bis Jahr 8 mit dem neuen Balancing aus `5ef7ea0`.
- „Einführung aus“ nur mit einem vorbereiteten Spielstand, nicht über das Hauptmenü.
- Das Mitschreiben von Fehlern im Spielprotokoll. Schritte und Themen stehen nach einer Partie richtig darin.
- „Sofort einkaufen“ bei „fast leer“ und die Vorschau „Neuer Speicher“ laufen ohne Fehler, das Bild dazu habe ich nicht angesehen.
- Ob die Warnung vor der Insolvenz mit der neuen Grenze im richtigen Monat kommt. Das Insolvenzfenster zeigt die neue Grenze.
- Tankwagen, Kohlelaster und kurzer Kohlezug in Bewegung nicht aus der Nähe angesehen, der Gastanker schon.
- Lager mit eigener Förderung und mit Kohlehafen.
- Themen, die in den Partien nicht vorkamen, liefen nur durch die Prüfung.

## Runde 6

**Bereit zum Einbauen:** ja, letzter Commit auf `agent/welt`. Bilder in `docs/bilder/godot/r6/`.

### Fertig
- **1. Fehler** (Kirchen, Häuser am Hang und Straßen folgen mit Abschnitt 2)
  - Betriebe zeigen ihr eigenes Modell (`modell`): Welt, Vorschau, Fahnen, kleine Bilder.
  - „Bauplatz ansehen“ geht mit einem Klick, auch bei laufender Zeit und länger gedrückter Taste.
  - Netzplan: Namen, Prozentzahlen und Gebietsnamen haben je Zoomstufe einen festen Platz. Beim Schieben bewegt sich nichts. Städte zuerst, dann Umspannwerke, dann Kraftwerke.
  - Kopfleiste: rechts neben den Balken einmal „33,3 MW von 72,4 MW möglich“, unter der Reserve „an einem Winterabend ohne Wind“.
  - Übersicht der Leitwarte stürzt nicht mehr ab, wenn eine Zeile kein Ziel hat.

- **2. Größere Karte und Gelände**
  - Karte `buchtal2` übernommen: Kamera, Dunst, Straßen und Schilder darauf eingestellt.
  - Der Boden ist unter jedem Bauwerk und Dorfplatz eben und läuft weich aus. An steilen Stellen stehen die Stützmauern von Codex. Häuser rücken aus der Straße oder fallen weg.
  - Straßen reichen bis ans Tor oder an den Dorfplatz.
- **3. Flächen und Wasserkraft**
  - Wind-, Solar- und Seeparks und Tagebau: Fläche mit der Maus aufziehen oder einzelne Zellen anklicken. Die Karte zeigt die Güte, eine Tafel rechts Pacht, MW und Kosten je Anlage.
  - Jede Anlage steht einzeln im Gelände, Solarfelder folgen dem Hang. Umrandung nur beim Überfahren, Auswählen und Bauen.
  - Im Fenster des Parks: nachbauen mit Zähler, „Fläche erweitern“.
  - Staumauern stehen quer im Fluss mit Anschluss an beide Ufer und Stausee dahinter. Beim Bauen sind nur die freien Stellen markiert.
  - Tagebau: Grube je Zelle, der Bagger fährt zur Zelle mit dem kleinsten Vorrat.
- **4. Leitungen und Planungsmodus**
  - „Vereinfacht“ (Taste L oder Kartenmenü): in der Welt eine kräftige Linie je Leitung statt Masten, Farbe nach Last. Umgestürzte Leitungen fallen auch von weitem auf.
  - Leitungsart beim Bauen und beim Ziehen (Taste X): einfach, zwei Stromkreise, Erdkabel. Zweiter Stromkreis lässt sich nachrüsten.
  - Planen (Taste G oder Symbol in der Bauleiste): Leitungen, Umspannwerke, Kraftwerke und Abriss erst zeichnen, halb durchsichtig. Tafel rechts mit Kosten, Dauer und Reserve vorher und nachher, dann „Bauen“ oder „Verwerfen“.
  - Volle Leitungen nennen, was sie entlastet. Der Vorschlag ist in der Welt eingezeichnet.
- **5. Netzplan**
  - Leiste rechts, einklappbar: sieben Ansichten der Regeln, dazu Wind, Sonne und Rohstoffe, je ein Satz und eine Farbskala.
  - Klick in der Legende blendet aus, Doppelklick zeigt nur das, noch einer wieder alles. Ausgeblendetes ist auch nicht anklickbar.
  - Der Knopf in der Mitte heißt im Netzplan „Fertig“ und schließt ihn.
- **6. Einführung und Hinweise aus der Datei**
  - Ablauf, Texte, Name und Knöpfe kommen aus `spiel/ui/begleiter/begleiter.json`, gleich mit `docs/texte/begleiter.json`. `einfuehrung.gd` gibt es nicht mehr.
  - `begleiterlage.gd` prüft alle Bedingungen, `begleiterziele.gd` findet alle Ziele, `begleiterworte.gd` setzt die Zahlen ein. Eine neue Bedingung ist dort eine Funktion.
  - Gesperrt ist, was in der Datei noch nicht vorkam. Auch das ergibt sich aus der Reihenfolge.
  - Festes Fenster unten links. Kurven und Zahlen, die gerade nirgends offen sind, stehen in einer Tafel darüber.
  - Abschaltbar im Fenster, unter Aufträge in der Leitwarte und in den Optionen unter „Spiel“, dort auch wieder an und von vorn.
  - Prüfung: `godot --headless --path spiel -s res://ui/begleiter/pruefe_begleiter.gd`, 24 Schritte und 36 Hinweise, 0 Fehler.
  - Beweis: ein Schritt mit `tun` und ein Hinweis nur in der Datei ergänzt, beide erschienen, danach entfernt.

- **7. Leitwarte**
  - Gruppen in Übersicht, Kraftwerke, Netz, Kunden, Umwelt und Vergleich: nach Gebiet, nach Art oder eigene. Zugeklappt eine Zeile mit Summe. Mit 60 Orten angesehen.
  - Eigene Gruppe: „Neue Gruppe“, dann in der Liste ankreuzen oder auf der Karte anklicken. Der Stift hinter dem Namen ändert und löscht sie.
  - Strom, „Vergleichen“: Kraftwerke, Orte und ganze Gruppen ankreuzen. Oben steht, ob es reicht oder um wie viel Uhr wie viel fehlt, für alle sechs Tage.
  - Strom, „Vorsorge“: Grenze für Notstrom, Reihenfolge zum Ziehen, Abschaltverträge.
  - Liste links: Mangel mit Dauer und nächster Folge, alte Kraftwerke mit Restlaufzeit, Preis und Termin zum Einplanen.
  - Ökotarif zeigt neben dem Schalter, wie viel Ökostrom im Jahr noch frei ist.

- **8. Durchspielen**
  - Einführung mit allen 24 Schritten, in vier aneinander anschließenden Läufen. Danach dieselbe Partie bis Monat 86 (Jahr 8): Kraftwerke, Windparks, Leitungen, Bauplätze, Aufträge und Notfall mit der Maus. Reparaturen, Gebietskauf, Entwicklungspunkte und Bankkredit löste das Skript direkt aus. Am Ende kein Skriptfehler, kein hängendes Fenster.
  - Großes Netz: Partie mit 49 Orten aus dem Spieler-Skript (Jahr 12), dazu der ältere Stand mit 60 Orten.
  - Dabei gefunden und behoben:
    - Absturz bei der Bauplatzwahl für ein neues Dorf.
    - Falscher Rat: Hängt ein Ort nur an einem Kraftwerk, weil zwischen 20 und 110 kV ein Umspannwerk fehlt, hieß es „Kraftwerk bauen“. Jetzt steht da, was fehlt, mit Knopf dafür.
    - „Altes Dorfkraftwerk wird alt“ stand schon in der ersten Minute da. Kommt jetzt erst nach der Einführung.
    - Haken und Ziehen in Listen richteten sich nach der falschen Mausposition.
    - Das Sturmzeichen verdeckte im Netzplan Namen, es steht dort jetzt neben der Liste.
  - Prüfungen: Regeln 133 OK, Stil 76 Dateien ohne Verstoß, Begleiter 24 Schritte und 36 Hinweise ohne Fehler, kopfloser Start ohne Meldung.

### Offen
- Nichts aus dem Auftrag.

### Selbst entschieden
- Die möglichen MW kommen jetzt aus `strom_jetzt().moeglich`.
- Stützmauern stehen erst ab 1,45 Einheiten Höhenunterschied, sonst wirkt das Hochtal zugemauert.
- Parks haben keinen Projektkredit in den Regeln, die Umschaltung ist dort ausgeblendet.
- „Vereinfacht“ gilt für alle Spielstände, nicht je Spielstand.
- Parks, Abzweige, Nachrüsten und Verstärken gehen nicht über den Plan, die Regeln kennen das dort nicht.
- Auslastung und Stromfluss im Netzplan laufen mit der Uhr mit, statt einen festen Zeitpunkt zu zeigen.
- Wartet die Einführung vier Monate auf ein Ereignis, überspringt sie es. Ab Monat 6 sperrt sie nichts mehr.
- Legt man den Windpark während der Einführung wieder weg, kommt die Aufforderung davor noch einmal.
- Bei einem Spielstand ab Jahr 2 ohne Einführung ist der Begleiter zuerst aus.
- Nennt ein Hinweis kein Ziel, zeigt er trotzdem auf das Gemeinte: volle oder umgestürzte Leitung, Ort mit Mangel, altes Kraftwerk.
- Die Miene richtet sich nach dem Anlass. Mit `"bild": "besorgt"` an einer Seite oder einem Eintrag lässt sie sich in der Datei festlegen.

- Ab 18 Orten sind Gruppen anfangs zugeklappt. Jede Seite merkt sich ihre Einteilung. Ein Ort darf in mehreren eigenen Gruppen stehen.
- Das Netz bleibt nach Problem voreingestellt. Eine Leitung zählt zu jeder eigenen Gruppe, in der einer ihrer Orte steht.
- Ranglisten (Abregeln, Vorsorge, CO₂ nach Kraftwerk) und Geldposten sind nicht gruppiert, dort zählt die Reihenfolge.
- Mangel steht links erst, wenn er schon einen Monat dauert.

### Wünsche an andere
- **regeln:** Windräder dürfen bis zwischen die Häuser eines Dorfs. Ein Mindestabstand sähe besser aus.
- **regeln:** `netze()` zählt Orte zu einem Netz, auch wenn zwischen den Spannungen kein Umspannwerk steht. Die Rechnung trennt sie.
- **regeln:** eigene Auskunft `darf_abschaltvertrag`. Bis dahin frage ich an einer Kopie.
- **regeln:** `entlastung` mit mehreren Betrieben soll die einzelnen Leitungen als Liste nennen, `a` und `b` reichen nur für eine.
- **regeln (Menü):** Die beiden Zeilen für den Begleiter hängt die Oberfläche von außen in den Reiter „Spiel“. Schöner wäre ein fester Platz dort, dann gäbe es sie auch im Hauptmenü.
- **Leon:** `bild` als freiwilliges Feld in `docs/texte/LIESMICH.md` aufnehmen, falls gewünscht.

### Nicht getestet
- Einzelne Fenster mit den neuen Betriebsmodellen nur kompiliert, nicht im Bild angesehen.
- Tagebau, Solar- und Seepark nur in einem von Hand angelegten Spielstand angesehen, nicht über die Maus gebaut.
- Nachbauen und Erweitern: Knöpfe und Flächenanzeige angesehen, der Kauf darüber nicht ausgelöst.
- Entlastung: Vorschläge angesehen, aber keinen per Klick ausgeführt. Der Vorschlag „Ring auf 110 kV“ kam nicht vor.
- Doppelleitung mit nur einem ausgefallenen Stromkreis, und der Abriss am Ende eines Plans.
- Von den 36 Hinweisen sind 12 im Spiel aufgetaucht (feld, voll, oekotarif, sturm, abregeln, export, hitze, kaelte, alter, gas, krise, uw), die übrigen nur durch die Prüfung gelaufen.
- Begleiter in den Optionen aus- und einschalten und die Einführung dort neu starten: Schalter angesehen, nicht betätigt.
- Mangel wurde in einem von Hand veränderten Spielstand angesehen. Von den neuen Meldungen sind Notstrom und Modernisierung im Spiel erschienen, Kündigung, fehlende Reserve und knapper Ökostrom nur kompiliert.
- Eigene Gruppe löschen und umbenennen, Modernisierung wieder absagen: Knöpfe angesehen, nicht gedrückt.
- Das Umspannwerk aus dem neuen Rat nur bis zur Platzwahl, nicht fertig gebaut.
- Echtes Spielen von Hand: Alle Läufe steuerte ein Skript mit Mausklicks.

## Runde 5

**Bereit zum Einbauen:** ja, Commit `39ddaa8`.

### Fertig
- **1. Fehler**
  - Der Auftrag „Leitung verstärken“ nennt die gemeinten Leitungen mit Preis. Klick führt zur Leitung, dort wird verstärkt. Vorher sprang er zur nächstbilligsten.
  - Um 0 Uhr springt nichts mehr: Strom, Wind und Leitungen gehen über zwei Stunden davor und danach ineinander über.
- **2. Leiste oben** über die ganze Breite mit festen Feldern: Geld, Quellen und Abnehmer, Import oder Export, Reserve, Speicher, Datum mit Tempo. Warnungen haben ihren Platz darunter. Die Bautrupps stehen jetzt bei den Baustellen.
- **4. Erklärungen** mit Ring: nach 0,3 s offen, nach 1 s fest, Begriffe darin lassen sich weiter überfahren. Ein Baustein (`Tipp`), alle Begriffe in `ui/begriffe.gd`.
- **3. Ortsfenster** groß, gegenüber dem Ort ([Anschließen](../bilder/godot/r5/anschliessen.jpg), [Kraftwerk](../bilder/godot/r5/kraftwerk.jpg), [Windpark bauen](../bilder/godot/r5/windpark_bauen.jpg)): Tageskurve, sechs Tage und Reserve vorher und nachher. Vor jedem Anschluss und jedem Bau dieselbe Tafel. Abregeln je Kraftwerk einstellbar.
- **Netzanschluss** steht am Rand der Region, die Leitung führt in den Dunst ([Bild](../bilder/godot/r5/netzanschluss.jpg)).
- **5. Leitwarte**
  - [Übersicht](../bilder/godot/r5/uebersicht.jpg): Karte raus. Tagesverlauf mit den sechs Tagen, daneben jeder Ort als kleine Kurve, darunter, was ansteht. Klick auf einen der sechs Tage rechnet alle Kurven für diesen Tag. Ab 19 Orten in Gruppen zum Zuklappen.
  - [Strom](../bilder/godot/r5/strom.jpg): Import und Export über alle Jahre mit Mengen, Kosten und Erlös. Netzanschluss mit Ausbau und Verträgen. Reihenfolge beim Abregeln. Jahr und Tag im zweiten Reiter.
  - Aufträge: Erledigte sind eingeklappt. Kraftwerke ab 13 Stück gruppiert nach Art, Feld oder Zustand, ohne Einnahmen, mit Kosten je MWh.
  - Getrennte Stromnetze mit Kunden lassen sich oben umschalten, sonst steht dort nichts. Angesehen mit 60 Orten.
- **6. Entwicklung** auf einer Ansicht ([Bild](../bilder/godot/r5/entwicklung.jpg)), kein Ziehen, kein Zoom. Namen nur im Fenster beim Überfahren, das Symbol wird dabei größer.
- **7. Einführung** ([Import](../bilder/godot/r5/einfuehrung_import.jpg), [Vergleich](../bilder/godot/r5/einfuehrung_vergleich.jpg)): eine feste Kette in sechs Kapiteln, immer genau ein Schritt, überall derselbe. Die Zeit steht, solange es etwas zu lesen oder zu tun gibt. Was noch nicht dran ist, ist gesperrt. Alle Preise in € je MWh.
- **8. Notfall** ([Fenster](../bilder/godot/r5/notfall.jpg), [Orte wählen](../bilder/godot/r5/notfall_wahl.jpg), [Notstrom läuft](../bilder/godot/r5/notfall_notstrom.jpg)): Das Spiel hält an, nennt Ursache, fehlende MW und Zeitraum. Notstrom einschalten oder Orte auf der Karte abschalten, die dann dunkel werden. Der Grund bleibt links stehen, bis er behoben ist. [Sturm](../bilder/godot/r5/sturmschaden.jpg) und [Gaskrise](../bilder/godot/r5/gaskrise.jpg) zeigen Kosten, Dauer, Ursache und Möglichkeiten.
- **9. Worte**: alle Texte durchgesehen, rund 45 neu, etwa 30 unbenutzte entfernt. Beim Projektkredit stehen „Normales Jahr“ und „Schwaches Jahr“ nebeneinander.
- **10. Leben auf der Karte** ([Straßen](../bilder/godot/r5/strassen.jpg), [Schiffe](../bilder/godot/r5/schiffe.jpg), [Kohlezug](../bilder/godot/r5/kohlezug.jpg)): Straßen verbinden die Orte und meiden Wasser, Hänge und Bauwerke, Bäume machen Platz. Darauf höchstens neun Liefer- und Lastwagen. Ein Frachter und zwei Kutter auf dem Meer. Ein Kohlezug, sobald ein eigenes Kohlekraftwerk oder Bergwerk steht. Kraftwerke sehen mit schlechtem Zustand älter aus.
- **11. Durchgespielt**, ein Skript mit echten Mausklicks für Einführung, Fenster und Ortswahl (gebaut hat es sonst über die Regeln): neues Spiel bis zum ersten Winter, dann zweimal bis Januar in Jahr 4. Mehrere Stürme, Notfälle durch Sturm, Engpass und Flaute, ein Kunde kündigt nach drei Ausfällen. Die letzten Läufe ohne Fehlermeldung. Bilder neben der Vorlage verglichen: [Ort](../bilder/godot/r5/jahr4_dorf.jpg), [Kraftwerk](../bilder/godot/r5/jahr4_kraftwerk.jpg), [Reserve](../bilder/godot/r5/jahr4_reserve.jpg), [Übersicht](../bilder/godot/r5/jahr4_uebersicht.jpg). Dabei behoben:
  - Absturz, wenn man die Ortswahl im Notfall ein zweites Mal öffnet
  - Karte „Sturmschaden“ lag oben unter der Leiste
  - Ein Kraftwerk ohne Leitung stand nirgends, jetzt links unter Probleme
  - Erklärungen kommen erst ab 8 Uhr statt mitten in der Nacht
  - Ein Ort, der gekündigt hat, bekam bei stehender Leitung weiter ein Angebot
  - Hängt ein Ort an einem Netz ohne Kraftwerk, steht dort „Keine Verbindung zu einem Kraftwerk“ statt „Leitung steht“
- **Geprüft:** Regelprüfung 110 von 110, Stilprüfung 61 Dateien, Import und Start ohne Fenster ohne Fehler. Spielstand mit 60 Orten bei 2560 × 1440: 60 Bilder je Sekunde (Obergrenze der Einstellung), mit und ohne Verkehr.

### Selbst entschieden
- Alte Spielstände kennen beim Außenhandel nur das Geld. Dort steht bei den Mengen ein Strich.
- Bei Abregeln heißt die mittlere Stufe „Nach Kosten“.
- „Fehlt“ steht rot im Balken der Quellen, damit beide Balken gleich lang bleiben.
- Speicher zeigt den mittleren Füllstand aller Batterien und Lager, je Art ein Abschnitt im Balken.
- Straßen und Gleis sind eigene Bänder, die dem Gelände folgen, nicht die Rasterbausteine aus `modelle`. Das Raster passt nicht zu frei gesetzten Orten.
- Ein Notfall lässt sich nicht wegklicken, nur entscheiden.
- Bei stehender Zeit fahren die Fahrzeuge langsamer weiter.

### Nicht getestet
- Fernleitung mit fließendem Import im Bild, Folgezeile in Rad und Anfragefenster im Bild.
- Umschalten zwischen getrennten Netzen per Klick (nur die Anzeige des Umschalters angesehen).
- Gaskrise aus dem Zufall der Regeln: In beiden Läufen kam bis Jahr 4 keine, ich habe sie in Jahr 3 von Hand ausgelöst.
- Einführung: die Schritte `punkt` und `rohstoffe` kamen im Durchlauf nicht vor. Kein Mensch hat sie durchgespielt.
- Notfall durch Hitze, Lizenzverlust, die Spalten „Normales Jahr“ und „Schwaches Jahr“ beim Projektkredit im Bild.
- Die letzten beiden Korrekturen (gekündigter Ort, Netz ohne Kraftwerk) nur im Bild geprüft, danach keine ganze Partie mehr gespielt.

### Wünsche an andere
- **regeln:** Nach jedem Sturm kommt um Mitternacht ein zweiter Notfall mit Ursache „engpass“, obwohl dieselbe Leitung noch liegt und schon repariert wird. Besser: Ursache bleibt „sturm“, und die erste Entscheidung gilt weiter.
- **regeln:** Ursache „flaute“ steht manchmal da, wenn eine volle Leitung schuld ist.
- **regeln:** `warn_nah` kommt schon in Jahr 1, die Oberfläche blendet es dort aus.

## Runde 4

### Fertig
- **1. Fehler**
  - Der Wunsch eines Bürgermeisters steht oben auf der Karte seines Orts, mit Stand, Prämie und Frist.
  - Abreißen geht jederzeit: Bauwerke im Bau, beim Ausbau und mit Leitungen daran, Leitungen im Bau und umgestürzt. Karte und Rad zeigen dasselbe.
  - Hafen, Kohlehafen und Wasserkraftwerke drehen sich zum nächsten Wasser, auch in der Bauvorschau.
  - Entwicklung: Alle Äste laufen auf einer Schiene zusammen und in den gelben Knopf.
- **2. Leitungen entwirren** ([vorher](../bilder/godot/r4/leitungen_vorher.jpg), [nachher](../bilder/godot/r4/leitungen_nachher.jpg), [von weit weg](../bilder/godot/r4/leitungen_fern.jpg)), geprüft mit fünf Umspannwerken und 18 Leitungen
  - Jedes Bauwerk hat genau einen Anschlussmast, dort, wo es für alle Leitungen zusammen am kürzesten ist. Er zieht nur um, wenn es sich deutlich lohnt.
  - In Umspannwerken enden die Seile an Feldern im Werk, Oberspannung auf einer Seite, Unterspannung auf der anderen, nach Richtung sortiert. Das Werk dreht sich dafür in Achtelschritten.
  - Laufen zwei Leitungen gemeinsam, teilen sie sich Masten (zweimal gleiche Spannung oder 110 mit 20 kV) und trennen sich, wo sie auseinandergehen. Rechnerisch bleiben es zwei.
  - Masten weichen Kreuzungen, Häusern, Wasser und anderen Masten aus. Kreuzen sich gleiche Spannungen, steht die zweite höher.
  - Abzweigen: von einem Ort auf eine Leitung ziehen oder aus der Leitung heraus. Vorschau zeigt Mast, Weg, Länge, Dauer und Preis, rot mit Grund, wenn es nicht geht. Ein Abzweig lässt sich auf Karte und Rad umbauen.
  - Ort oder Leitung überfahren: Verbundene Leitungen leuchten weiß bis zum nächsten Bauwerk, der Rest tritt zurück. Ab 105 Abstand wird aus den Seilen eine kräftige Linie, dicker je Spannung.
- **3. Liste links und Seite Aufträge** ([Bild](../bilder/godot/r4/auftraege.jpg))
  - Links stehen der nächste Schritt, laufende Aufträge und Probleme, höchstens sechs Zeilen. Oben Mitte nur noch Warnungen mit Frist.
  - Neue Aufträge öffnen kein Fenster mehr. Sie stehen auf der Seite Aufträge, mit Bild, Prämie, Frist und Folge, dort sagt man zu oder ab.
- **4. Strom und Geld verstehen** ([Strom](../bilder/godot/r4/strom.jpg), [Geld](../bilder/godot/r4/geld.jpg))
  - Leiste oben: Kasse und normaler Monat, bei Abweichung der letzte Monat mit Grund. Erzeugung und Verbrauch als Balken mit sicherem und höchstem Wert, daneben der nächste Engpass.
  - Seite Strom: je Ort ein Balken von wenig bis viel, Klick fliegt hin. Dazu Wetter mit Folge für die Reserve.
  - Seite Geld: Gewinn und Verlust mit Vorjahr, aufklappbar, und das Vermögen als Waage. Das Flussdiagramm ist weg.
- **5. Einführung** in acht Kapiteln ([Bild](../bilder/godot/r4/einfuehrung.jpg))
  - Jeder Schritt steht an der echten Stelle auf der Karte, höchstens zwei Sätze, dazu die Zahlen aus dem eigenen Spiel. Später kommen Sturm, Ökostrom, Import, Projektkredit und Rohstoffe dazu, sobald sie dran sind.
  - Ausblenden mit dem Kreuz, fortsetzen über die Seite Aufträge.
- **6. Neue Regeln zeigen**
  - Ökotarif je Ort auf seiner Karte und auf der [Seite Umwelt](../bilder/godot/r4/umwelt.jpg): wie viel Ökostrom da ist, wer ihn bekommt, was übrig bleibt.
  - [Projektkredit](../bilder/godot/r4/projektkredit.jpg) beim Bauen: „Aus der Kasse“ oder „Als Projekt“ mit Eigenanteil, Rate und Ertrag für die Stelle unter der Maus. Auf der Karte des Kraftwerks stehen Restschuld und Rückstand.
  - [Baufirmen](../bilder/godot/r4/baufirmen.jpg) mit Wappen, Gebiet, Ruf, Stärken und Schwächen. Wer unter Vertrag ist, steht oben in der Leiste.
- **7. Feinschliff**
  - [Übersicht](../bilder/godot/r4/uebersicht.jpg): Luftbild der eigenen Region aus der echten Welt, mit Namen und Problemen an ihrem Platz. Klick fliegt hin. Daneben, was ansteht, und der Strom von heute.
  - Wolken sind kleiner, durchsichtiger und lösen sich über eigenen Orten auf ([Bild](../bilder/godot/r4/wolken.jpg)).
- **7. Vorgezogen, weil es dieselbe Stelle ist**
  - Entwicklung ist breiter als das Bild und lässt sich ziehen, oben rechts springt man zu einem Bereich. Kein Name überlappt mehr. Weit herausgezoomt sieht man den ganzen Baum.
  - Beim Überfahren steht zuerst in Gelb, was es bringt, darunter ein Satz, wie es wirkt.
  - Rohstoffe haben eine Lore als Symbol.

### Selbst entschieden (Runde 4)
- Sechs Punkte im Entwicklungsbaum (Erdwärme, Biogas, Pumpspeicher, Öl) stehen weiter außen, als die Regeln vorgeben, damit kein Ast durch einen fremden Punkt läuft.
- Masten, Anschlüsse und Portale der Unterspannung sind Übergangsmodelle in `welt/stuetzen.gd`. Liefert Codex `anschluss_*`, `mast_doppel_*`, `mast_misch`, `Modelle.felder` oder `Modelle.anschlussplaetze`, gelten die von selbst.
- Zieht man auf einer Leitung los, zweigt man ab. Die Karte schiebt man daneben.
- Wartende Kunden ohne Zusage stehen nur auf der Seite Aufträge und als „n neu“ in der Liste. „Finanzierung“ heißt „Kredite“.
- „Anschließen“ in einem Auftrag legt die günstigste Leitung.
- Die fette MW-Zahl oben ist das Tagesmittel. Der Grund für den letzten Monat erscheint erst ab 15 % Abweichung und nicht, wenn man selbst gebaut hat.
- Die Einführung ist in Spielständen ab Monat 12 aus. Was Strom kostet, erklärt sie erst, wenn welcher fließt.
- „Als Projekt“ bleibt gewählt, bis man umschaltet. Bei Bauarten ohne Projektkredit erscheint die Wahl nicht.
- Regelwerk 1 zeigt weder Gewinn und Verlust noch Ökotarif, Projektkredit und Baufirmen.
- Der Geldverlauf steht nur noch auf der Seite Geld, nicht mehr in der Übersicht.

### Offen (Runde 4)
- Fahrzeuge, Schiffe und Kohlezug von Codex sind im Projekt, fahren aber noch nicht. Das stand nicht in diesem Auftrag.

### Wünsche an andere (Runde 4)
- Regeln: `reisse_ab` lässt Modernisierung und Ausbau eines abgerissenen Bauwerks in `s.proj` stehen. Beim Abriss einer Leitung vergleicht es `int(p.id)` auch mit Bauwerken. `Spiel.reisse_ab` räumt das bis dahin selbst auf.
- Regeln: Zwei Kunden können gleich heißen (zweimal „Sägewerk Holzer“ im großen Teststand).

### Geprüft (Runde 4)
- **Durchgespielt:** neues Spiel auf Normal bis Anfang Jahr 4, von einem Programm mit echten Mausklicks. Die Einführung erreichte das letzte Kapitel. Zwei Gebiete, Aufträge zu- und abgesagt, Bauplätze vergeben, Sturmschäden repariert. Keine Skriptfehler. Am Ende stand die Kasse bei −121 Tsd. €. Das Programm wirtschaftet nicht besonders klug, über das Balancing sagt das wenig.
- Projektkredit per Klick gebaut: Eigenanteil abgebucht, Kredit läuft.
- Leitwarte bei 2560 × 1440 und 1366 × 768 angesehen, alte Spielstände mit Regelwerk 1 geladen.
- Import, Start ohne Fenster und Stilprüfung (58 Dateien) ohne Fehler.
- **Regelprüfung nicht ganz grün:** zuletzt 95 von 97. Beide Fehler sind Zeitmessungen: „Tempo: heute stand_77_m50“ (131 und 430 ms statt 60) und „R3 Anzeige“ (2,6 ms statt 1, im ersten Lauf bestanden). Der Rechner war dabei ausgelastet und `spiel/regeln/` ist unverändert, vermutlich liegt es daran. Auf freiem Rechner nicht nachgemessen.

### Nicht getestet (Runde 4)
- Masten und Leitungen: 380 kV auf gemeinsamen Masten, Umwandeln per Klick, Abzweigen im Netzplan, Abriss per Klick.
- Einführung: die späten Schritte Import, Ökostrom, Projektkredit und Rohstoffe im echten Spielverlauf, Ausblenden und Fortsetzen per Klick.
- Bank verwertet ein Kraftwerk nach nicht bezahltem Projektkredit (Meldung gebaut, nie ausgelöst).
- Menüwelt mit neuen Trassen, Linux und Export.

## Runde 3

### Fertig
- **1. Fehler bei Leitungen**
  - Umgestürzte Leitungen [sieht man](../bilder/godot/r3/umgestuerzt.jpg): gerissene Seile und Masten liegen am Boden, dazu Funken, Rauch und ein rotes Zeichen, das [von weit weg](../bilder/godot/r3/umgestuerzt-fern.jpg) gleich groß bleibt. Klick auf das Zeichen repariert, danach wird es gelb mit Hammer.
  - Reparieren geht sofort im Sturmmonat: Zeichen, Karte am Ort, Netzplan, Meldung, Leitwarte. Geht es nicht, steht der Grund daneben. Geprüft: im Sturm repariert, nach dem Monatswechsel steht die Leitung.
  - Wer neben einer umgestürzten Leitung neu zieht, [wird gefragt](../bilder/godot/r3/doppelte-leitung.jpg), ob er lieber reparieren will.
  - Portale stehen außerhalb der wirklichen Häuser und Gebäude und verteilen sich um den Ort, auch wenn er wächst. Leitungen gehen um fremde Gebäude herum ([dichtes Netz](../bilder/godot/r3/trassen-spaet.jpg)). `l.weg` aus den Regeln wird benutzt, sobald es da ist, bis dahin sucht `welt/trassen.gd` selbst einen Weg, nur fürs Bild. Ein neues Bauwerk kostet dabei 16 ms bei 200 Orten.
- **2. Bedienung**
  - Rechte Maustaste: auf freier Fläche [das Bau-Rad](../bilder/godot/r3/rad-rechts.jpg), auf einem Ort oder einer Leitung ein Rad mit Taten (Leitung ziehen, Ausbauen, Modernisieren, Reparieren, zweite Leitung, Verstärken, Ansehen, Abreißen mit Rückfrage). Ist etwas in der Hand oder offen, bricht sie ab. Links wählt nur noch aus, zieht und schiebt.
  - Karte [drehen](../bilder/godot/r3/gedreht.jpg): Mausrad halten und ziehen, `Q` und `E`. Oben rechts erscheint dann ein Kompass, Klick stellt zurück. Netzplan bleibt genordet. Spannung wechseln liegt jetzt auf `V`.
  - Klick neben Pausemenü, Leitwarte und Entwicklung schließt sie.
  - Meldungen sind alle 340 × 56, Klick klappt Einzelheiten und die Lösung auf.
- **3. Aussehen**
  - Neues Grau und ein einfacher Umriss auf der Kante, überall aus `Werte.FLAECHE` und `Doppelkasten`. Die zweite Linie innen ist weg.
  - [Stromanzeige](../bilder/godot/r3/strom-jetzt.jpg): Blitz für jetzt (grün oder rot), Schneeflocke oder Sonne für den schlimmsten Fall (weiß oder gelb, nie rot). Überfahren zeigt zwei Balken mit Quellen, Klick öffnet Strom oder Übersicht.
  - Bauen-Knopf mit Schaufel.
  - [Größenwahl mit Bildern](../bilder/godot/r3/groessen.jpg), darunter MW und Preis. Leitungen als Bild mit Masten und Seilen. Kommt `leitung_20/110/380` von Codex, gilt das.
  - [Mögliche Bauplätze](../bilder/godot/r3/bauplaetze.jpg) zeigen das Gebäude, das kommt, hell in einem ruhigen Ring. Ausgewählt wird er gelb. Rot gibt es dort nicht mehr.
- **4. Leitwarte**
  - Reiter unten mit Namen neben dem Symbol.
  - [Strom](../bilder/godot/r3/lw-strom.jpg): Rechts steht je Quelle eine Zeile, günstig zuerst, mit Leistung, Auslastung und Preis. Was im Tagesbild fehlt, ist eine gestreifte Fläche „Fehlt“. Dazu Import und Verkauf über die Grenzleitung.
  - [Netz](../bilder/godot/r3/lw-netz.jpg): oben Leitungen, voll, umgestürzt, ohne zweiten Weg (Klick zeigt die Gruppe). Gruppiert nach Problem, Feld oder Spannung, Gruppen klappen zu und zeigen eine Summe, dazu Suche und Sortierung. Kunden genauso, nach Art, Feld oder Versorgung.
  - [Geld](../bilder/godot/r3/lw-geld.jpg): Geldfluss als Bild, links Einnahmen, rechts Ausgaben, für den Monat oder die letzten zwölf.
  - [Finanzierung](../bilder/godot/r3/lw-finanzierung.jpg): Bewertung oben, vier Angebote nebeneinander mit gleichen Zeilen, der niedrigste Zins ist grün. Laufende Kredite mit Restschuld, Rate und Restlaufzeit.
  - [Rohstoffe](../bilder/godot/r3/lw-rohstoffe.jpg): Förderung, Einkauf, Verbrauch, Verkauf, Vorrat und Preise je Rohstoff, Verkaufsregel und Festpreis.
  - [Umwelt](../bilder/godot/r3/lw-umwelt.jpg): Erneuerbare, CO₂ je MWh, Luft, Ansehen, Abstand zum Grenzwert mit Strafe, Strommix, CO₂ je Kraftwerk und der Verlauf.
  - [Baustellen](../bilder/godot/r3/lw-bauvertraege.jpg): die vier Bauverträge nebeneinander, jede Zeile dasselbe Merkmal.
- **5. Texte:** alle 990 durchgegangen, 325 geändert. Ein Begriff je Sache: Bedarf, Spitzenbedarf (Kunde), Spitzenlast (Netz), Gesichert, Durchschnitt, Import, Export, Auslastung, Anschluss. Die 30 wichtigsten:

  | Vorher | Jetzt |
  |---|---|
  | Dir gehört eine winzige Stromfirma mit einem alten Kraftwerk. Altdorf sitzt noch im Dunkeln. | Du übernimmst ein kleines Stromnetz mit einem alten Kraftwerk. Altdorf hat noch keinen Strom. |
  | Das Geld ist weg | Insolvenz |
  | Mehr als 1,5 Mio. € Schulden trägt die Bank nicht mit. | Mehr als 1,5 Mio. € im Minus. |
  | Gas kostet jetzt {0} € je MWh und steigt weiter. Auch Kohle und Import ziehen an. Das dauert ein paar Monate. | Gas kostet {0} € je MWh und steigt weiter. Kohle und Import werden ebenfalls teurer. |
  | Das Gebaute ist weg, Geld gibt es keins zurück. | Keine Erstattung. |
  | Zieh mit der Maus vom alten Kraftwerk nach Altdorf. | Mit gedrückter Maustaste vom Kraftwerk nach Altdorf ziehen. |
  | Mehr Strom | Zweites Kraftwerk |
  | 20 kV reicht nur 20 km. Bau eins bei Altdorf und eins an der Küste. | 20 kV reicht nur 20 km. Je eins bei Altdorf und an der Küste bauen. |
  | Läuft, aber es kommt etwas auf dich zu. | Handlungsbedarf |
  | Etwas läuft schief. | Störungen |
  | Was ansteht | Anstehend |
  | {0} wartet auf Strom | {0} wartet auf Anschluss |
  | {0} wird alt | {0} veraltet |
  | Läuft gut. Lass es, wie es ist. | Keine Maßnahme nötig |
  | Schon zweimal modernisiert. Ein neues ist die bessere Wahl. | Schon zweimal modernisiert. Ersetzen empfohlen. |
  | Verdient gerade nichts, hilft aber, wenn Strom knapp wird. | Unrentabel, sichert aber die Winterreserve |
  | Der Strom ist wert | Stromwert |
  | {0} Stück mit zusammen {1}, sie bringen {2} im Monat. | {0} Kraftwerke, {1}, {2} im Monat |
  | Alle {0} Bautrupps haben zu tun. | Alle {0} Bautrupps im Einsatz |
  | Nach dem ersten Monat siehst du hier mehr. | Daten ab dem zweiten Monat |
  | Kauft im Ausland, sobald es billiger ist als deine Kraftwerke | Kauft, sobald Import günstiger ist als eigener Strom |
  | Sucht einen Platz und braucht {0}. | Sucht einen Standort. Bedarf {0}. |
  | Will hier einen Windpark mit {0} bauen. Du kaufst den Strom für {1} € je MWh. | Windpark mit {0}. Abnahmepreis {1} € je MWh. |
  | {0} hat aufgegeben | {0} abgesprungen |
  | Neues Jahr | Bedarf gestiegen |
  | im Schnitt {0}, bei Flaute nichts | Durchschnitt {0}, bei Flaute 0 |
  | 380 kV musst du erst freischalten | 380 kV nicht freigeschaltet |
  | Die Bank vertraut dir nicht genug | Bewertung zu niedrig |
  | Der Strom kam aus der Steckdose. Mehr gibt es nicht zu berichten. | Keine besonderen Vorkommnisse. |
  | Strom für den Abend aufheben | Batteriespeicher |

- **6. Mehr Spiel**
  - Baumenü mit sechs Kategorien: Leitungen, Umspannwerke, Erneuerbar, Klassisch, Speicher, [Rohstoffe](../bilder/godot/r3/rohstoffe-bauen.jpg). Nie mehr als sieben Bilder gleichzeitig.
  - [Neue Bauwerke](../bilder/godot/r3/neue-bauwerke.jpg) stehen als einfache Übergangsmodelle in `welt/uebergang.gd`. Sobald Codex ein eigenes liefert, gilt das von selbst (Biogas schon).
  - [Karten](../bilder/godot/r3/karte-gas.jpg) für Kohle, Gas, Öl und Erdwärme. Beim Bauen einer Förderanlage erscheint die passende Karte von selbst.
  - Grenzleitung: Am [gesperrten Gebiet](../bilder/godot/r3/gebiet.jpg), an der Leitung selbst und auf der Seite Strom steht „Import und Export“ und dass sie 110 kV braucht.
  - Geld: eigene Posten für Import, Export, Rohstoffverkauf, eigene Rohstoffe, Einkauf ins Lager, Transport, Strafe und Steuer. Die Summe stimmt mit der Zahl oben links überein.
  - [Entwicklungsbaum](../bilder/godot/r3/entwicklung.jpg) mit allen neuen Zweigen, ohne überlappende Namen. [Meilensteine](../bilder/godot/r3/meilensteine.jpg) mit Fortschritt und Belohnung.
  - Wetterbericht beim Überfahren des Wettersymbols, Lieferverträge an Kunden und auf der Seite Kunden, Bürgermeisterwünsche als Stern oben in der Mitte.
  - Umgefallene Masten und Leitungsbilder [von Codex](../bilder/godot/r3/umgestuerzt-nah.jpg) eingebaut, ebenso Montagekran und neues Menü.
- **7. Durchspielen** (2560 × 1440, simulierte Mausklicks)
  - Neues Spiel bis Jahr 4 mit Bauen, Leitungen, Freischalten, Gebiet kaufen, Anfragen, Zeitung und Stürmen. Der Testspieler geht zweimal in Jahr 4 pleite, siehe Wünsche.
  - [Dorf mit sechs Leitungen](../bilder/godot/r3/dorf-leitungen.jpg), [gedreht](../bilder/godot/r3/dorf-gedreht.jpg), [drei davon umgestürzt](../bilder/godot/r3/dorf-sturm.jpg) (für den Test von Hand ausgelöst). Drei Klicks starten die Reparatur im selben Monat, zum Monatswechsel stehen alle wieder.
- **Prüfungen:** `tests/pruefe.gd` 87 OK, `pruefe_stil.gd` 0 Verstöße, Import und Start ohne Fehler. Laufen mehrere Godot-Prozesse gleichzeitig, reißt in `pruefe.gd` die Zeitmessung „heute stand_77_m50 (< 60 ms)“ (66 bis 73 ms). Allein bestand sie dreimal hintereinander.

### Selbst entschieden (Runde 3)
- Übersteigt der Einkauf ins Lager die Ersparnis durch eigene Rohstoffe, steht er als eigene Ausgabe da, statt den Brennstoff teurer aussehen zu lassen.
- Im Entwicklungsbaum rückt jede enge Spalte eine halbe Reihe hoch, damit die Namen Platz haben.
- Ausgaben sind grau statt rot, denn Rot steht nur noch für Probleme. Rot sind Entschädigungen und ein Verlust. Brennstoffe haben ihre Quellenfarbe.
- Im Netzplan gibt es kein Bau-Rad auf freier Fläche, weil der Plan die Orte verschoben zeigt.
- Kurze Leitungen haben keinen Mast. Fallen sie um, liegt trotzdem einer da, sonst sieht man zu wenig.

### Offen, Wünsche und nicht getestet (Runde 3)
- Regeln, Balancing: Auf Normal verdient ein kleines Netz zu wenig. In Monat 31 sind 9,6 MW alle versorgt, trotzdem stehen −55 Tsd. € im Monat da. Der Testspieler (nur Gas, keine Kredite, keine Modernisierung) ist dadurch zweimal zwischen Monat 36 und 44 insolvent. Ein Mensch spielt besser, knapp wirkt es trotzdem.
- Modelle: Erdwärme, Pumpspeicher, Ölkraftwerk und die sieben Rohstoffbauwerke sind noch Übergangsmodelle.
- Die Meldungen zu Bauverzug, Nachforderung, CO₂-Strafe und erfülltem Wunsch sind nur mit von Hand ausgelösten Ereignissen geprüft, nicht im laufenden Spiel.
- Nicht getestet: „Ablösen“ und Haftungsauswahl in der Finanzierung, Linux und exportierter Build.
- Regeln: Bei alten Ständen ist das Monatsergebnis jetzt negativ (Stand Monat 64: vorher +2,71 Mio. €, mit den neuen Regeln −358 Tsd. €). Bitte prüfen, ob das so gewollt ist.
- Regeln: `lage_schlimmste` zählt Speicher nicht mit, `bilanz().sicher` schon (Stand Monat 64: 50,0 gegen 54,1 MW). Oben links steht jetzt der Wert ohne Speicher.

## Runde 2

### Fertig
- **Leiste nach Entwurf H.** Eine gezeichnete Form (`spiel/ui/leiste.gd`, Umriss in `ui/stil/form.gd`), aus der Kategorien, Bauwerke, Größenwahl, Karten und Baustellen wachsen. Alle Maße laufen mit derselben Trägheit. Taste `B` öffnet, Esc oder Rechtsklick geht eine Stufe zurück. Geprüft bei 2560 × 1440 [neben dem Entwurf](../bilder/godot/r2/leiste-neben-entwurf.jpg) und [in der Bewegung, alle 40 ms ein Bild](../bilder/godot/r2/leiste-bewegung.jpg). Bei 1920 × 1080 ist sie 0,8-mal so groß.
- **Design-System** in `spiel/ui/stil/`: `werte.gd` (alle Farben, Größen, Zeiten), `stil.gd` (ein Theme mit Varianten), `symbole.gd`, `bausteine/` (Fenster, Zeile, Tabelle, Kennzahl, Graph, Lasche für Meldungen, Fristsymbol, Zeigerkarte für Orte, Tipp, Wahlschiene, Eintrag und die Teile der Leiste). `schau.tscn` zeigt alles auf einer Seite ([Bild](../bilder/godot/r2/stil-schau.jpg)). `pruefe_stil.gd` findet Farbwerte, Schriftgrößen und Kästen außerhalb von `stil/`. Stand jetzt: 51 Dateien, 0 Verstöße.
- **Spielbildschirm mit festen Plätzen** (`ecken.gd`, `fristen.gd`, `sturmkarte.gd`, `meldungen.gd`, `ortskarte.gd`, `einfuehrung.gd`). Oben links Geld, Stromreserve, Trupps, oben rechts die Zeit, oben Mitte alles mit Frist (höchstens fünf, dann „+n“), unten rechts Meldungen (höchstens vier, Probleme zuerst, nach Ursache zusammengefasst und dort lösbar), am Ort eine kleine Karte mit Zeiger. Die Stromreserve ist eine Zahl statt „Habe ich/Brauche ich“. Beim Bauen steht die Folge am Mauszeiger, oben ändert sich nichts. Sturm: Klick auf das Symbol zeigt die gefährdeten Leitungen in der Welt, Verstärken und Trupps in Bereitschaft. Angesehen mit 0, 1, 5 und 15 Einträgen je Platz: [Tag](../bilder/godot/r2/spiel-tag.jpg), [Karte](../bilder/godot/r2/ortskarte.jpg), [Sturm](../bilder/godot/r2/sturm.jpg), [Anfrage](../bilder/godot/r2/anfrage.jpg), [15 Einträge](../bilder/godot/r2/voll-15.jpg).
- **Netzplan** (`netzplan.gd`, Anordnung in `planlage.gd`, `legende.gd`): Orte auf einem Raster, Leitungen suchen sich einen Weg um alle fremden Orte herum, nur gerade oder im 45-Grad-Winkel, Parallele liegen nebeneinander. Was einmal liegt, bleibt liegen, wenn man weiterbaut. Der Plan zeigt zuerst das ganze Netz, lässt sich frei zoomen, und beim Verlassen ist man wieder dort, wo man war. Ziehen, Auswahlrad und Ortskarte gehen auch hier. [Bild](../bilder/godot/r2/netzplan.jpg), Anordnung von 33 Leitungen dauert 5 ms.
- **Leitwarte** (`spiel/ui/leitwarte/`): acht Seiten, die Reiter liegen unten in der Leiste.
  - [Übersicht](../bilder/godot/r2/leitwarte.jpg): sechs Zahlen, Strom heute, Geld je Monat und „Was ansteht“ mit der Lösung als Knopf. Alles führt per Klick weiter.
  - [Strom](../bilder/godot/r2/leitwarte-strom.jpg): Monat im Jahr anklicken, Stunde am Tag anklicken, rechts steht, wer dann läuft. Darunter Speicher, Import, Brennstoffverträge.
  - [Kraftwerke](../bilder/godot/r2/leitwarte-kraftwerke.jpg), [Netz](../bilder/godot/r2/leitwarte-netz.jpg), [Kunden](../bilder/godot/r2/leitwarte-kunden.jpg), [Geld](../bilder/godot/r2/leitwarte-geld.jpg), [Finanzierung](../bilder/godot/r2/leitwarte-finanzierung.jpg), [Baustellen als Zeitachse](../bilder/godot/r2/leitwarte-baustellen.jpg).
- **Entwicklung** (`spiel/ui/entwicklung/`): [Baum](../bilder/godot/r2/entwicklung.jpg) aus dem gelben Knopf, mit Ziehen und Mausrad. Aufbau und Lage kommen aus `Regeln.firma()`, neue Einträge erscheinen von selbst. Beim Überfahren leuchtet der Weg dorthin, die Karte nennt [die Bedingung](../bilder/godot/r2/entwicklung-anfang.jpg). Beim Freischalten fließt der Strom hoch und der Punkt springt an.
- **Meilensteine** als [Abzeichen](../bilder/godot/r2/meilensteine.jpg), offene mit Fortschritt an der Kante.
- **Bauraster im Gelände** (`welt/shader/raster.gdshaderinc`): Boden und Wasser zeichnen es selbst aus einer Datentextur, die Platten sind weg. Am [Hang](../bilder/godot/r2/raster-hang.jpg) verzerrt nichts mehr, es liegt auch auf dem [Meer](../bilder/godot/r2/raster-see.jpg) und ist [nachts](../bilder/godot/r2/raster-hang-nacht.jpg) lesbar.
- **[Windkarte](../bilder/godot/r2/windkarte.jpg) und [Sonnenkarte](../bilder/godot/r2/sonnenkarte-nacht.jpg)** unter „Karten“, mit Linien gleicher Stärke, Legende und dem Wert unter der Maus.
- **[Kraftwerksgrößen und Baustellen](../bilder/godot/r2/groessen-und-baustellen.jpg)**: Mittlere und große Kraftwerke stehen mehrfach oder größer da (`welt/groessen.gd`, eine Tabelle). Baustellen haben drei Stufen, beim Ausbauen und Modernisieren steht die Baustelle neben dem Kraftwerk. Alte Kraftwerke werden matt, ausgefallene dunkel.
- **Hauptmenü**: Das Spiel startet dort, dahinter läuft [die echte Welt](../bilder/godot/r2/hauptmenue.jpg). Neues Spiel mit Firma und Schwierigkeit, Fortsetzen, [Spielstände](../bilder/godot/r2/spielstaende.jpg), Optionen, Pausemenü mit Esc, zurück ins Menü. Autosave nach dem eingestellten Abstand und beim Verlassen, F5 speichert schnell.
- Aus den Optionen wirken: Anzeigegröße, Animationen, Kameratempo, Schieben am Bildrand, Tasten, Qualität, Schatten, Kantenglättung, SSAO, Autosave und Pause bei Ausfällen.
- Schrift Barlow (OFL), Skalierung über `content_scale_factor`.

### Lange Partie
Gespielt über 202 Monate mit echten Mausklicks (Skript entscheidet, bedient wird nur per Maus): alle fünf Felder bis Monat 82 gekauft, Stürme mit umgestürzten Leitungen, Anfragen zugesagt und abgesagt, Wasserkraft, [Kernkraft](../bilder/godot/r2/kernkraft-baustelle.jpg), [380 kV](../bilder/godot/r2/380-kv-ziehen.jpg), [Wind auf See](../bilder/godot/r2/wind-auf-see.jpg). Getrennt davon eine [Pleite](../bilder/godot/r2/pleite.jpg) mit neuem Spiel danach.
Einmal habe ich nachgeholfen: In Monat 156 bekam der Stand 14 Entwicklungspunkte, weil das Skript seine Punkte für anderes ausgegeben hatte. 380 kV und Wind auf See sind also nicht aus eigener Kraft erreicht.

Dabei gefunden und behoben:
- Das Auswahlrad blieb offen, wenn man die Karte wegbewegte, und verschluckte den nächsten Klick. Jetzt schließt es sich.
- Umgestürzte Leitungen ließen sich nur dort anklicken, wo vorher die Seile hingen. Jetzt auch auf die liegenden Masten.
- Im Entwicklungsbaum stand beim nächsten Öffnen die Karte vom letzten Mal und verdeckte Nachbarn.
- Im Hauptmenü lag „Laden“ außerhalb der Liste, das Pausemenü saß in der Ecke.
- Bei 1280 × 720 schob sich die Legende des Netzplans unter die Leiste.
- Baustellen auf See zeigten einen Bagger, jetzt gleich den Kran.

Aufgefallen, nicht behoben:
- Einmal ließ sich im Hochtal eine Leitung nicht ziehen, weil ein Berg das Umspannwerk verdeckte. Näher heran oder der Netzplan hilft.
- Ab etwa Jahr 10 ist Geld egal (Monat 109: 30 Mio. €, Monat 202: 568 Mio. €). Das ist Sache des Balancings.

Jedes Fenster bei 1280 × 720 und 1920 × 1080 angesehen, die großen Bereiche auch mit dem späten Stand bei 2560 × 1440.

### 💡 Eigene Ideen
Drei Stück, jede mit eigenem Schalter in `spiel/daten/ideen.json` (`false` schaltet sie ganz aus, geprüft). Leon entscheidet, was bleibt.
- **Buchtaler Anzeiger** (`zeitung`): Einmal im Jahr liegt unten rechts eine Zeitung, sie öffnet sich nur auf Klick. Darin steht, was in dem Jahr wirklich war, mit einem Foto vom Ort und vier Zahlen. Grund: Der Jahreswechsel war bisher nur eine Zeile, jetzt blickt man kurz zurück. [Bild](../bilder/godot/r2/zeitung.jpg). Name und Schlagzeile sind größer als die drei Schriftgrößen aus `DESIGN.md`, sonst sieht es nicht nach Zeitung aus. Was seit dem letzten Laden passiert ist, steht nicht im Spielstand: Wer mitten im Jahr lädt, liest nur über die Zeit danach.
- **Licht geht an** (`licht_an`): Bekommt ein Ort zum ersten Mal Strom, gehen die Fenster Haus für Haus an, von der Leitung aus durchs Dorf. Grund: Das ist der schönste Moment im Spiel und ging vorher unter. Bei Tag sieht man nur die Häuser kurz hüpfen. [Bilder alle 0,6 Sekunden](../bilder/godot/r2/licht-geht-an.jpg), dafür von Hand ausgelöst.
- **Fotomodus** (`fotomodus`, Taste `P`): Oberfläche weg, Zeit steht, die Kamera dreht und kippt mit der rechten Maustaste, die Uhrzeit ist frei. Fotos landen in `user://fotos`. Grund: Die Welt sieht aus der Nähe gut aus, das bekam man sonst nie zu sehen. [Bild](../bilder/godot/r2/fotomodus.jpg)

### Schlussprüfung
- `pruefe.gd` 73 OK, 0 Fehler. `pruefe_stil.gd` 0 Verstöße. Import und Start ohne Bild ohne Fehlermeldung.
- Kredit aufnehmen, Kredit ablösen und Modernisieren mit echten Klicks: gehen. Alle acht Seiten der Leitwarte mit einem alten Stand (Regelwerk 1) angesehen.
- Behoben: Ein Kraftwerk im Umbau meldete „Noch kein Anschluss“, jetzt „Im Bau, noch 1 Monat“.
- 149 unbenutzte Texte entfernt.

### Für das Menü (`agent/regeln`)
- `Stil.thema()` liefert das Theme. Varianten für Text: `Titel`, `Zahl`, `Fett`, `Leise` oder `Beschriftung`, `Klein`, `KleinFett`. Knöpfe: `KnopfHaupt`, `KnopfLeise`, `KnopfFlach`, `KnopfWahl`. Kästen: `Fenster`, `Zeile`, `Ohne`. `LineEdit`, `OptionButton`, `CheckButton` und `HSlider` sehen von selbst richtig aus.
- Größe: bitte nicht `content_scale_factor` direkt setzen, sondern `Stil.groesse = 0.7 bis 1.5` und danach `Stil.passe_an(get_window())`. Das rechnet die Bildschirmgröße mit ein. Animationen aus: `Stil.bewegt = false`.

### Selbst entschieden
- Leitungen in der Leiste wählen die Spannung vor, gezogen wird wie bisher von Ort zu Ort. Ohne Wahl nimmt das Spiel wie bisher die passende.
- Neben den kleinen Flügeln (Karten, Baustellen) heißt der Knopf weiter „Bauen“, „Fertig“ steht nur beim Bauen und in den großen Bereichen.
- Gibt es von einem Bauwerk nur zwei Größen, heißen sie „Klein“ und „Groß“.
- Das Anfragefenster steht mittig über der Leiste statt genau in der Bildmitte, sonst verdeckt es die Plätze, um die es geht.
- **Aufteilung der Leitwarte:** Drei Fassungen standen zur Wahl: Kacheln wie in einer Büro-Software (Kästen in Kästen, unruhig), eine breite Spalte zum Rollen (man sieht nie das Ganze) und „links alles, rechts das Gewählte“. Die dritte ist es geworden, auf allen Seiten gleich: oben die Antwort in einem Satz, links die Liste oder das Bild, rechts Einzelheiten und Knöpfe.
- **Aufteilung der Entwicklung:** Zur Wahl standen Spalten je Bereich (wie bisher, wirkt wie eine Liste), ein Kreis mit dem Knopf in der Mitte (Namen stehen schräg im Weg) und ein Baum, der aus dem gelben Knopf nach oben wächst. Der Baum ist es geworden: Man sieht auf einen Blick, wo man steht, und er passt zur Leiste.
- Meilensteine, die auf der Karte unmöglich sind („12 Felder“ bei fünf Feldern), zeigt die Oberfläche nicht.
- „Großkraftwerke Kohle“ heißt jetzt „Große Kohlekraft“, sonst stoßen zwei Namen zusammen.
- Die Symbole aus `spiel/modelle/symbole/` benutze ich nicht: Sie sind gefüllt und kräftig, Entwurf H verlangt feine Linien. Beides gemischt sah unruhig aus.
- Die Welt direkt starten (ohne Menü): `godot --path spiel res://welt/start.tscn`, auch mit `--tu` und `--stand`.
- Im Jahresbild ist „immer sicher“ eine gerade Linie, damit es zur Zahl oben links passt (`Regeln.bilanz`). `Regeln.ausblick` rechnet Wasser je Jahreszeit und kommt auf andere Werte, siehe Wünsche.
- Neue Spiele starten mit Regelwerk 2, alte Stände behalten ihre Regeln.

---

# Runde 1

## Fertig
- Schritt 1 (Land und Kamera): Gelände als ein Mesh aus `hoehe`, Farben nach Feldart, Wasser mit Ufersaum, Fluss. Fremde Felder liegen blass im Dunst mit weichem Rand. Kamera mit WASD oder Pfeiltasten, Ziehen, Mausrad zum Mauszeiger.
- Schritt 2 (Orte, Häuser, Bäume, Leitungen): alle Modelle eingebaut, Dörfer und Städte aus Häusern, die mit dem Bedarf wachsen. Bäume weichen Bauten und Trassen. Leitungen mit durchhängenden Seilen und Lichtpunkten in Flussrichtung, orange ab 80 %, rot ab 97 %.
- Schritt 3 (Licht und Wetter): Tageslauf, vier Jahreszeiten, Fenster leuchten nur mit Strom, Rotoren nach Wind, Wolken, Schnee, Sturm mit Regen und umgestürzten Masten.
- Schritt 4 (Bauen): Leiste unten mit Bild und Preis aller Bauwerke, Vorschau am Raster (eine Fläche je Rasterpunkt, Farbe nach Wind oder Sonne), Leitungen von Ort zu Ort ziehen mit Kosten, Bauzeit und Grund, `Q` wechselt die Spannung. Auswahltafel links zum Verbinden, Reparieren, Abreißen, Freischalten. Geprüft: Zwei Klicks nach der Wahl eines Bauwerks ergeben genau ein Bauwerk, 0 doppelte Rasterflächen.
- Schritt 5 (Zeit und Spielstand): Pause mit Leertaste, Tempo 1 bis 3, Monatswechsel, Sturm um 16 Uhr mit Pause und Flug zur Leitung, automatisches Speichern in `user://spielstand.json`, Laden beim Start, neues Spiel im Menü. Tagesrechnung und Monatswechsel laufen in einem eigenen Thread. Gemessen mit `stand_77_m30` über den Monatswechsel: längstes Bild 21 ms.
- Schritt 6 (Bilanz): oben immer sichtbar, Vorschau beim Überfahren von Baumenü, Anfragen, Fahnen und wartenden Kunden.
- Schritt 7 (Nachrichten): Anfragen als Fenster mit Fahnen in der Welt, weggeklickt als Symbol mit Restzeit. Probleme rechts mit Grund und Reparieren-Knopf, Meldungen unten rechts.
- Schritt 8 (Auswahlrad): Klick auf freie Fläche oder Loslassen einer Leitung im Leeren. Zeigt nur, was dort geht, mit Gesamtpreis samt Leitung. Ist das Ziel zu weit oder hat es eine andere Spannung, schlägt das Rad eine Zwischenstation vor und baut beide Leitungen mit.
- Schritt 9 (Netzplan): `N` oder Knopf oben, Kamera hebt sich und kippt, Stelle und Zoom bleiben. Linien nach Spannung und Auslastung, Pfeile in Flussrichtung, Legende. Leitungen ziehen und das Auswahlrad gehen auch hier, mit Vorschau.
- Schritt 10 (Firma und Klemmbrett): Fähigkeiten mit Punkten, Meilensteine; Klemmbrett mit Geld, Kraftwerken samt Merit Order, Netz, Kunden, Baustellen.
- Schritt 11 (Einführung): neun Schritte links oben, beim Ziehen der ersten Leitungen zeigt eine Linie den Weg. Mit Mausklicks von Beginn bis August durchgespielt: Leitung, Zeit, Punkt, Mühlbach und Gaskraftwerk schalten jeweils zum nächsten Schritt weiter.
- Schritt 12 (Tempo): Messung unten.
- Echte Regeln (`agent/regeln`) und Modelle (`agent/modelle`) eingebaut, der Regeln-Ersatz ist gelöscht.

## Tempo
`stand_77_m50`, 1600 × 900, RTX 4070, Forward+, ohne Bildsynchronisierung.

| Ansicht | Bilder je Sekunde | längstes Bild | Zeichenaufrufe | Dreiecke |
|---|---|---|---|---|
| normal (Weite 130) | 396 | 5,0 ms | 462 | 480 000 |
| nah (60) | 437 | 4,4 ms | 374 | 598 000 |
| weit (260) | 397 | 7,4 ms | 462 | 466 000 |
| Tempo 3 über zwei Monatswechsel | 361 | 13,2 ms | 453 | 479 000 |
| Netzplan | 185 | 9,3 ms | 449 | 21 000 |

Behoben: Die Bäume wurden nach jedem Bau alle neu gesetzt, jetzt nur die betroffenen (Bauen vorher 17 ms, jetzt 4 ms). Die Wahl eines Bauwerks sortierte das ganze Raster langsam (vorher 74 ms, jetzt 2 ms). Im Netzplan wird die Welt darunter nicht mehr gezeichnet.

Am meisten kosten noch die Namensschilder (rund 1 ms je Bild) und das Zeichnen des Netzplans (rund 5 ms).

## Offen
- Ein paar unbenutzte Texte sind noch da, bei ihnen war ich nicht sicher.
- Steht ein großes Kraftwerk direkt an der Feldgrenze, läuft die weiße Grenzlinie sichtbar über seinen Sockel.

## Selbst entschieden
- Das Gelände wird einmal beim Start in mehreren Threads berechnet und als Gitter gehalten. Die Welt fragt die Höhe danach aus dem Gitter ab.
- `welt/probe.gd` bedient das Spiel über `--tu="kamera 0 0 80;warte 1;bild a.png;ende"`. So entstehen die Bilder und Bedienprüfungen.
- Das Fenster einer Anfrage sitzt in der unteren Bildhälfte, damit die Fahnen darüber zu sehen sind. Klick auf eine Fahne wählt den Platz.
- Gespeichert wird nach jeder Aktion, jedem Monat und beim Beenden. Es gibt einen Spielstand.
- Liegt der Klick fürs Auswahlrad knapp neben erlaubtem Boden, nimmt es den nächsten freien Rasterpunkt.
- Das Klemmbrett hat einen fünften Reiter „Baustellen“, damit sich Aufträge vorziehen lassen.
- Schrift: Figtree (OFL), Quelle in `spiel/ui/schrift/LIZENZEN.md`.

## Wünsche an andere
- **Menü (Regeln):** `MenueHintergrundWelt` zeigt eine weiße Hügelfläche, weil das Material keine Farbe hat. Übergangsweise tausche ich sie in `welt/spiel.gd` (`_neuer_knoten`) gegen `MenueWelt` aus. Bitte in `hauptmenue.gd` gleich `MenueWelt.new()` benutzen.
- **Menü (Regeln):** Die Liste der Spielstände war zu schmal, „Laden“ lag außerhalb. Übergangsweise mache ich sie von außen breiter. Bitte `custom_minimum_size` auf etwa 860 setzen und `expand_mode` am Vorschaubild.
- **Menü (Regeln):** Das Geld steht dort als „2400 Tsd. €“, `Texte.geld()` macht daraus „2,40 Mio. €“. Die Karte heißt „buchtal“ statt „Buchtal“. Voreinstellung „Fenster, 1920 × 1080“ wäre als „randlos“ schöner.
- **Modelle:** Eigene Modelle für mittlere und große Kraftwerke. Sobald `Modelle.ORTE` zum Beispiel `wind_m` kennt, wird es von selbst benutzt.
- **Regeln:** Meilensteine „7 Felder“ und „12 Felder“ sind auf Buchtal mit fünf Feldern unerreichbar.
- **Regeln (Runde 2):** `bilanz` und `ausblick` sollten denselben Wert für „gesichert“ liefern, am besten je Jahreszeit (Wasser: fest 0,72 gegen `WASSER_FAKTOR`). Im Spielstand 77 sind es 54 gegen 60 MW.
- **Regeln (Runde 2):** Kunden können denselben Namen bekommen („Sägewerk Holzer“, „Solarpark Investor AG“ je zweimal). Eine Nummer dahinter würde helfen.
- Modelle: In `SEILPUNKTE` die Werte bitte als `PackedVector3Array([...])` schreiben. Als einfache Klammern bleiben es je nach Ladeweg gewöhnliche Arrays, und typisierter Zugriff liest dann falschen Speicher. Die Welt liest sie vorerst Punkt für Punkt aus.

## Nicht getestet
- Eine lange Partie von einem Menschen.
- Licht im Ort bei einem echten ersten Anschluss (nur mit nachgestelltem Ereignis), Drehen im Fotomodus mit der echten Maus (Werte gesetzt).
- Zeitung: ruhiges Jahr, Kernkraftwerk als Schlagzeile, Laden mitten im Jahr.
- Schwächere Rechner. Die Messung sagt nichts darüber, wie es auf einem Laptop läuft.
- Andere Grafikkarten als die in diesem Rechner, Linux, Compatibility-Renderer

# Runde 5: Regeln (Antigravity)

Branch `agent/regeln`. Lies zuerst `docs/auftraege/runde5-absprache.md` und klick dich durch `docs/entwuerfe/K-strom/index.html`. Claude Code wartet auf Abschnitt 1 bis 3, melde sie einzeln als bereit. Regelwerk 1 und Prüfdaten bleiben unverändert, alte Spielstände laden weiter.

## 1. Import von Anfang an
Leon: „In echt würde immer Strom zugekauft. Es kann nicht sein, dass jemand ohne Strom da sitzt.“
- Jedes neue Spiel hat im Startfeld einen kleinen **Netzanschluss** am Kartenrand, mit dem alten Kraftwerk verbunden. Setz ihn im Code, `spiel/daten/karten/` bleibt unberührt. Alte Spielstände bekommen ihn beim Laden.
- Klein und teuer: Richtwert 4 MW Import, 5 MW Export. Import kostet mehr als jeder eigene Strom, Export bringt deutlich weniger als ein Kunde. Preise schwanken mit Jahreszeit, Tageszeit und Gaskrise.
- **Mehr Kapazität auf mehreren Wegen:** Netzanschluss ausbauen, Grenzleitung im Kesselrevier (bleibt das große Tor), Fähigkeiten im Zweig Handel, Importverträge (fester Preis und feste Menge für zwölf Monate).
- Export darf ein Geschäftsmodell sein, aber kein Selbstläufer. Kaufen und sofort verkaufen bringt nie Gewinn.
- Reihenfolge der Quellen: Wind und Sonne, dann das günstigste Kraftwerk, dann Speicher und Import nach Preis. Zu viel Strom: Speicher laden, exportieren, abregeln.
- **Abregeln steuerbar** je Kraftwerk: zuerst, normal, zuletzt. Die Bilanz geht in jeder Stunde auf.

## 2. Zahlen für die Anzeige
`strom_jetzt`, `typtage`, `reserve`, `anschlussvorschau`, `aussenhandel`, `ortsdaten` nach Absprache. Speicher zählen bei „bei jedem Wetter“ nur mit, was sie über den Abend wirklich halten. Engpässe im Netz berücksichtigen: Was nicht ankommt, zählt nicht als Reserve. Schnell genug mit 20 Feldern und 50 Orten. Getrennte Stromnetze ohne Verbindung einzeln rechnen, Funktionen nehmen dafür optional ein Netz entgegen.

**Doppelt gezählt:** `ertrag()` schreibt jede MWh beim Kunden und noch einmal beim Kraftwerk gut. In einem Teststand ergaben alle Gebäude zusammen rund 2 Mio. € im Monat, wirklich waren es 257 Tsd. €. Kunden haben Einnahmen, Kraftwerke Kosten. Neue Prüfung: Summe aller Orte plus Firmenkosten = Monatsergebnis.

## 3. Stromausfall ist ein Notfall
Leon hat meinen Vorschlag bestätigt. Er wird selten, aber ernst.
- Reichen eigene Kraftwerke, Speicher und Import nicht, hält das Spiel an. Wahl: **Notstrom** (sehr teuer, sofort, begrenzte Menge) oder **Kunden abschalten** (Spieler wählt, wen).
- Abschalten kostet Entschädigung, die deutlich über dem Strompreis liegt, und Vertrauen. Wer mehrmals im Dunkeln saß, kündigt. Auf Hart droht nach wiederholten Ausfällen der Verlust der Lizenz, mit klarer Vorwarnung.
- Einmal entscheiden je Notfall, nicht jede Stunde neu. Kurze Schwankungen unter 0,2 MW oder unter einer Stunde lösen nichts aus. Leon sah „fehlen“ im Sekundentakt zwischen 1 und 6 springen.

## 4. Der geskriptete Anfang
Leon: „Man soll einen Windpark bauen, versteht aber nicht, warum das alles zusammenspielt.“ Jeder Schritt löst ein Problem und schafft das nächste. Die Zahlen müssen das hergeben:
1. Altdorf anschließen. Das alte Kraftwerk reicht, der Preis liegt über den Kosten.
2. Mühlbach und Sägewerk anschließen. Der Strom reicht nicht mehr, Import springt ein und kostet spürbar.
3. Erster Windpark. Der Import sinkt sichtbar, das Ergebnis steigt.
4. Flaute. Import steigt wieder, Wahl zwischen Speicher und Gas.
5. Die Leitung ist voll, das erste Umspannwerk löst es. **Umspannwerke gehören früh ins Spiel.**
6. Erster Winter, danach die erste Anfrage.
- Während der Einführung **keine** Ausfälle, Stürme oder Defekte außer den geplanten. Bei Leon fiel das alte Kraftwerk gleich am Anfang aus.
- Ohne Einführung gilt derselbe Startzustand.

## 5. Weniger auf einmal
- Leon hatte nach dem zweiten Feld schon Molkerei, Kühlhaus, Sägewerk und Tischlerei. Im ersten Jahr genau **eine** Anfrage, danach höchstens eine offene Bauplatz-Anfrage zur Zeit und mindestens acht Monate Abstand.
- **Keine Kopien:** Statt „Sägewerk Holzer 2“ genug echte Namen je Art, mindestens zwölf, erfunden. Jede Vorlage mit eigenem `modell`.
- Nicht mehrere Schäden im selben Monat, außer bei schwerem Sturm.
- Leon hatte in Jahr 5 fast 10 Mio. € in der Kasse. Geld mit Import, Export und neuer Rechnung neu einstellen.

## 6. Ereignisse erklären
`ereignisinfo` für Gaskrise, Hitze, Kälte, Sturm und Flaute: was es diesen Spieler im Monat kostet, wie lange es dauert, was er tun kann.

## 7. Projektkredit und Wetter (Vorschlag von Claude, abschaltbar)
Banken rechnen bei Wind mit dem Ertrag, der mit 90 % Wahrscheinlichkeit erreicht wird (P90). Leon hat P90 selbst ins Spiel gebracht, für die Leiste ist es ihm zu komplex. Beim Projektkredit passt es: Betrag nach P90, Anzeige daneben „normales Jahr“ und „schwaches Jahr“.

## Abschluss
Beide automatischen Spieler mit Import, Abregelung und Notfällen, 20 Partien je Schwierigkeit. Prüfen: Die Einführung läuft wirklich in dieser Reihenfolge ab. Ehrlich nach `docs/status/balancing.md`.

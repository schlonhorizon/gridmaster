# Status: regeln

**Bereit zum Einbauen:** ja (Runde 1 komplett, `5eda9d0`) · **Regelwerk 2 bereit: ja** (B1–B9 komplett, 73 OK, 0 Fehler, Balancing 20×96 auf allen 3 Schwierigkeiten im Ziel, `spiel/regeln/REGELWERK2.md` & `TEXTSCHLUESSEL.md` vollständig) · **Menü bereit: ja** (Technik, Szenen, Spielstände, Optionen, Pausemenü & `MENUE.md` fertig; Übernahme von `origin/agent/welt` mit `Stil bereit: ja` folgt im nächsten Schritt)

## Fertig
- **Runde 1 (Schritte 1–10):** Alle Regeln 1:1 zum Web-Prototyp, 48 Prüfungen (0 Abweichungen), `heute` ~26 ms, `bilanz`/`vorschau` ~0,1 ms.
- **Runde 2 – Teil A (`21313a4`):** `pruefen.yml` (grün) und `windows.yml` (grün, Artefakt `Gridmaster-Windows`).
- **Runde 2 – B0–B7 (`84fa7d0` bis `a605220`):** Entwurf (`docs/status/entwurf-regelwerk2.md`), 14 Kraftwerksgrößen & Ausbauen, Inflation & CO₂-Preis, Alterung & Modernisieren, 44-Knoten-Skilltree + 27 R2-Meilensteine, 4 Finanzierungsarten + Bonität A–E + Sondertilgung, Preis-/Ertragsverlauf (`ertrag`), Sturmvorsorge (`sturm_vorlauf`, `gefaehrdet`, Verstärkung, Bereitschaft).
- **Runde 2 – Teil C (`a93b900`):** Komplettes `spiel/menue/` (`hauptmenue.tscn/gd`, `hintergrund_welt.gd`, `neues_spiel_panel.gd`, `spielstaende.gd/panel`, `optionen.gd/panel`, `pausemenue.tscn/gd`, `uebergabe.gd`, `MENUE.md`, `menue_texte.gd` + `menue_texte_standard.json`).
- **Runde 2 – B8 & B9 (Balancing & Dokumentation):**
  - 3 Schwierigkeiten kalibriert und je **20 Spiele × 96 Monate** auf `buchtal` geprüft (`docs/status/balancing.md`):
    - **Entspannt:** `0 / 20` Pleiten (Ziel ≤ 1/20), `20/20` Meerfeld, 19 Ausbauten, 92 Modernisierungen.
    - **Normal:** `1 / 20` Pleiten (Ziel ≤ 4/20), **Max. Median-Kasse 10.131 Tsd. €** (Ziel ≤ 15.000 Tsd. € in jedem Jahr; Jahr 8: 8.677 Tsd. €), `15/20` Meerfeld, 5 Ausbauten, 115 Modernisierungen, knapp bis Median Monat 59.
    - **Hart:** `8 / 20` Pleiten (Ziel 8–14/20), Max. Median-Kasse 4.217 Tsd. €, `10/20` Meerfeld, 12 Ausbauten, 111 Modernisierungen, knapp bis Median Monat 84.
  - Kraftwerks-Lebensdauer (`leben = 60..96` Monate) an die 8-Jahres-Spieldauer angepasst, damit Alterung und Modernisierung im laufenden Spiel (ab Jahr 4–5) wirklich greifen (100+ Modernisierungen je 20 Spiele statt nur des Start-Gaskraftwerks).
  - Progressive R2-Unternehmenssteuer ab 120 Tsd. € Monatsgewinn (`gewinnsteuer`, gleich für alle Schwierigkeiten, sichtbar in `hist[].ausgaben.steuer`) verhindert späte Geldexplosion großer Netze ohne versteckte Schwierigkeits-Boni.
  - Strategieprüfung (Gas, Kohle, Erneuerbare) ehrlich in `docs/status/balancing.md` ausgewertet.
  - Vollständige Schnittstellendokumentation in `spiel/regeln/REGELWERK2.md` und alle 45 `grund.*`-Schlüssel in `spiel/regeln/TEXTSCHLUESSEL.md` abgeglichen.

## Offen
- `origin/agent/welt` (`Stil bereit: ja`) mergen und `spiel/menue/` mit `Stil.groesse`/`Stil.passe_an`/`Stil.bewegt` + `pruefe_stil.gd` prüfen.
- Runde 2 – Teil D: Eigene Ideen (`spiel/daten/ideen.json`).

## Selbst entschieden
- Kraftwerks-Nennlebensdauer (`leben`) für Regelwerk 2 auf 60 Monate (Wind/Solar/Speicher/See), 72 Monate (Gas/Kohle/Braunkohle) und 96 Monate (Wasser/Kernkraft) gesetzt, damit Alterung innerhalb einer 8-Jahres-Partie echte Entscheidungen erzeugt.
- Einheitliche progressive Unternehmenssteuer in Regelwerk 2 (identisch auf allen Schwierigkeiten, ab 120 Tsd. €/Monat Gewinn: 30 % bis 600 Tsd. €, 65 % darüber), damit `Normal` in keinem Jahr über 15 Mio. € Median-Kasse wächst, ohne das frühe Wachstum abzuwürgen.
- Alle sichtbaren Menü-Texte liegen in `spiel/menue/menue_texte_standard.json` und werden vorrangig aus `spiel/daten/texte.json` überschrieben.
- `MenueUebergabe` arbeitet statisch ohne Pflicht-Autoload in `project.godot`.

## Wünsche an andere
- Bereich Welt (`spiel/daten/texte.json`): Die Schlüssel aus `spiel/regeln/TEXTSCHLUESSEL.md` und `spiel/menue/menue_texte_standard.json` übernehmen.
- Bereich Welt (`spiel/project.godot` & `spiel/welt/start.gd`): Startszene auf `res://menue/hauptmenue.tscn` umstellen und Übergabe laut `spiel/menue/MENUE.md` einbinden.

## Nicht getestet
- Grafisches Aussehen von `spiel/menue/` nach Merge von `origin/agent/welt` (folgt im nächsten Schritt).
- Schritt D (Eigene Ideen) noch in Arbeit.

# Status: regeln

**Bereit zum Einbauen:** **Runde 9 komplett bereit: ja** (alle Abschnitte 2, 4, 5, 6, 7, 10, 11, 12, Balancing & Doku; Commit siehe unten) · **Runde 7 komplett bereit: ja (`3ec2e4d`)** · **Runde 6 komplett bereit: ja** · **Runde 5 komplett bereit: ja**

## Runde 9 – Fertig
- **Schritt 0 (Merge `origin/main` + `origin/agent/welt`) & Schnittstellen-Vorab-Push (`9e4ede1`) — bereit für `agent/welt`:**
  - `Regeln.schaden(s, netz_id = -1) -> {mw, leitungen: [{id, a, b, fertig_im}], orte: [id], erzeugung_mw}`
  - `Regeln.krisenreserve(s, netz_id = -1) -> {reserve, fehlt_mwh, lager_reicht_monate}`
  - `Regeln.lager(s)` / `setze_lager`: neues Feld `fuellen.not` (Standard `0.25`) sowie `direkt_aufschlag_tsd`; `lager_vorschau` ergänzt `spart_jahr`
  - `Regeln.lieferanten(s, roh)`: ergänzt `laufzeiten: [{jahre, preis}]` sowie im Vertrag `ende_monat`, `jahre`, `verlaengern`
  - `Regeln.schliesse_liefervertrag(s, lieferant, roh, menge, jahre = 1, verlaengern = true)`
  - `Regeln.setze_vertrag(s, id, {verlaengern})`
  - `Regeln.vertrag_vorschau(s, lieferant, roh, menge, jahre = 1) -> {kosten_jahr, tagespreis_jahr, krise_jahr, gebuehr_monat, menge_rat}`
  - `Regeln.kuendigungskosten(s, id) -> float`
  - `Regeln.strom_jetzt(s, h, netz_id)`: ergänzt `kommt_nicht_an` sowie je Quelle `moeglich`, `abgeregelt`, `abregeln_grund`
  - `Regeln.kohlehafen_platz(x, z, radius = 16.0) -> {ok, x, z, winkel}`
- **Abschnitt 4 (Schaden vs. Erzeugungsmangel trennen) — bereit: ja:**
  - `spiel/regeln/stromdaten.gd`: `typtage()` und `reserve()` rechnen auf dem heilen Netz (vorübergehend ausgefallene Leitungen `st == "aus"` / `s.hit` lassen weder die Reserve fallen noch die sechs Typtag-Felder rot werden; dauerhaft zu kleine Leitungen, volle Trafos und nie angeschlossene Kunden zählen unverändert weiter).
  - `Regeln.schaden(s, netz_id)` liefert ausgefallene MW (inkl. physisch abgeschnittener Kunden auch bei gleichzeitigem Erzeugungsmangel), betroffene Leitungen samt Reparaturmonat `fertig_im`, betroffene Orte und abgeschnittene/gedrosselte `erzeugung_mw` (inkl. Doppelleitung `sys == 2`).
  - `Regeln.strom_jetzt(s, h, netz_id)` trennt `kommt_nicht_an` (Leitungsschaden) sauber von `fehlt` (Erzeugungsmangel), bei unveränderter Summen-Invariante `sum(quellen) + fehlt + kommt_nicht_an == sum(abnehmer)`. Geld, Strafen und Notfälle bleiben unverändert.
  - 7 neue Prüfungen `R9.4.1`–`R9.4.7` in `spiel/tests/pruefe.gd`: **155 OK, 0 Fehler** (`Verlauf 77` & `231` = `0.000000`).
- **Abschnitt 5 (Brennstoff — ein leeres Lager schadet nie) — bereit: ja:**
  - `spiel/regeln/rohstoffe.gd`, `stromdaten.gd`, `netz.gd`: `reserve_faktoren()` und die normalen `typtage()`/`reserve()`-Rechnungen zählen immer Lagerbestand plus normalen Direktkauf (für alle Kraftwerke mit und ohne Lager). Ein leeres Lager macht die Reserve nie schlechter als gar kein Lager; „Vorrat fehlt“ tritt bei normalem Direktkauf nicht mehr auf.
  - `Regeln.krisenreserve(s, netz_id)` getrennt mit Krisengrenzen, vorhandenem Lagerbestand (inkl. Notvorrat) und aktiven Lieferverträgen (`{reserve, fehlt_mwh, lager_reicht_monate}`).
  - Sommerfüllung (`_berechne_lager_zugaenge`): leeres Lager füllt sich bei genug Geld in einem Sommer zuverlässig auf `>= 85 %` (90 %) — auch bei großem Kraftwerk (`gas_g`) und wenn Tagespreis die einzige aktive Quelle ist (`anteil < 1.0` bremst nicht mehr).
  - Notvorrat `fuellen.not` (Standard `25 %`, bis `0 %` einstellbar): bleibt im normalen Winter geschützt (Kraftwerk kauft Rest direkt), wird in einer Gaskrise oder bei Lieferausfall freigegeben.
  - `lager().direkt_aufschlag_tsd` weist den tatsächlichen Direktkauf-Aufschlag der zugeordneten Kraftwerke aus; `lager_vorschau()` rechnet mit Winterbedarf, realistischer Jahresersparnis `spart_jahr` und `0.0` bei fehlenden Kraftwerken in Reichweite.
  - Alte Prüfung `R7.2 Reserve mit und ohne Vorrat` ersetzt + 5 neue Prüfungen `R9.5.1`–`R9.5.5`: **160 OK, 0 Fehler** (`Verlauf 77` & `231` = `0.000000`).
- **Abschnitt 6 (Lieferverträge) — bereit: ja:**
  - `spiel/regeln/rohstoffe.gd`: Laufzeiten 1 / 3 / 5 Jahre (Rabatt `3 %` / `5 %`), automatische Verlängerung (`verlaengern`, Standard `true`) zum dann gültigen Preis (`liefervertrag_verlaengert`), Hinweis `liefervertrag_bald` exakt 2 Monate vor Ablauf mit altem & neuem Preis.
  - Kündigung (`kuendige_liefervertrag`) bucht `kuendigungskosten` (= 3 Monatsgebühren) ab.
  - Vertrag ohne Lager beliefert Kraftwerke direkt (`gedeckt_aus_vertrag`), spart den Direktaufschlag und zählt voll in `krisenreserve()`, ohne je die normale `reserve()` zu verändern.
  - `lieferanten().vertrag` weist Überbestellung (`zu_viel_mwh`, `zu_viel_kosten`) aus; `vertrag_vorschau()` empfiehlt mit `menge_rat` den ruhigen Monat (25.-Perzentil der letzten 12 Monate aus `roh_verbrauch_hist`) und rechnet `{kosten_jahr, tagespreis_jahr, krise_jahr, gebuehr_monat, menge_rat}` über 12 Monate gegen die realen Kraftwerke & Lager durch (4 % Genauigkeit gegen echte 12-Monats-Partie).
  - 7 neue Prüfungen `R9.6.1`–`R9.6.7`: **167 OK, 0 Fehler** (`Verlauf 77` & `231` = `0.000000`).
- **Abschnitt 7 (Quellen verständlich & Batterie sinnvoll) — bereit: ja:**
  - `spiel/regeln/stromdaten.gd`: `strom_jetzt()` liefert je Quelle und Gruppe `mw` („Jetzt“), `moeglich` („Gerade möglich“, wetter- bzw. ladestandsabhängig), `hoechst` („Installiert“), `abgeregelt` (nur bei echter Wind-/Solar-Abregelung > 0,05 MW) sowie `abregeln_grund` (`"leitung"` bei voller Leitung/Trafo bzw. Netzengpass, `"ueberschuss"` bei reinem Überschuss).
  - `spiel/regeln/netz.gd` (nur R2; R1 `Verlauf 77/231` exakt `0,000000`): Batterien und Pumpspeicher laden nur aus Wind-/Sonnen-Überschuss (vor billigem Export oder Abregelung), **nie aus Gas**, und verteilen ihre Entladung proportional über die Stunden mit der höchsten Restlast (meist 17–21 Uhr) statt einer einzelnen 16-Uhr-Zacke.
  - 4 neue Prüfungen `R9.7.1`–`R9.7.4`: **171 OK, 0 Fehler** (`Verlauf 77` & `231` = `0.000000`).
- **Abschnitt 2 (Kohlehafen — strenge Küstenregel & Einrasten) — bereit: ja:**
  - `spiel/regeln/land.gd`: `_meer_hoehe()` trennt echtes Meer eindeutig von Flussufern; `kuesten_pruefung()` und `ist_kueste()` erlauben den Kohlehafen nur an Stellen, an denen die gesamte Kaikante (`+4,0` vor Mitte, Ecken `±3,0` und Liegeplatz `+6,5`) wirklich im Meer (`< -0,85`) liegt, das Land dahinter (`-3,5` / `-6,0`) trocken ist und `fluss_abstand >= 7,0` gilt (Buchtal-Flussufer strikt verboten).
  - `Regeln.kohlehafen_platz(x, z, radius = 16.0)` sucht idempotent die nächste gültige Küstenstelle samt meerwärts gerichteter Drehung `winkel` (`atan2(dx, dz)`); `RegelnBauen.baue()` übernimmt exakt Position und `winkel` ohne Raster-Drift (Vorschau == fertiges Bauwerk).
  - 3 neue Prüfungen `R9.2` (Buchtal 40 erlaubte Stellen, Nordland 54 erlaubte Stellen, jeweils 0 Kai-/Land-/Fluss-Fehler, `snap == true`, `bau_gleich == true`, Buchtal-Flussufer `0` erlaubt): **174 OK, 0 Fehler** (`Verlauf 77` & `231` = `0.000000`).
- **Abschnitt 10 (Protokoll-Duplikat, Demo 0.8 & Doku) — bereit: ja:**
  - `spiel/regeln/protokoll.gd`: `_bereinige_jahre()` und Ersetzen nach `jahr` in `notiere_monat()` stellen sicher, dass jedes Jahr (auch nach Laden oder Spielende im selben Jahr) nur einmal in `jahre` erscheint.
  - Versionsnummer auf **`Demo 0.8`** (`Hauptmenue.VERSION`, `spiel/menue/menue_texte_standard.json`, `protokoll.gd`/`regeln.gd`, `REGELWERK2.md`, `TEXTSCHLUESSEL.md`).
- **Abschnitt 11 (Nachtrag: Altes Kraftwerk abreißen & „Leitungen behalten“) — bereit: ja:**
  - `Regeln.reisse_ab(s, ort, behalten = false)`: bei `behalten = true` auf Kraftwerken mit mindestens 2 Leitungen derselben Spannung entsteht an derselben Stelle ein Schaltpunkt (`abzw`, Preis wie sonst) und übernimmt alle Leitungen dieser Spannung inkl. Doppelleitungen (`sys = 2`); laufende Modernisierungen werden sauber abgebrochen und erstattet.
  - `Regeln.abriss_vorschau(s, ort_id, behalten = false) -> {reserve_vor, reserve_nach, import_vor, import_nach, ohne_strom, kosten, kann_behalten}`.
  - Geprüft, dass kein Regelmodul `s["sites"]["akw"]` voraussetzt (`monat_weiter` läuft ohne `akw` fehlerfrei).
- **Abschnitt 12 (Nachtrag: Netzanschluss frei verbinden & Leitungen umhängen) — bereit: ja:**
  - `Regeln.plane_umhaengen(s, leitung_id, von_ort, zu_ort) -> {e, c, km, v, monate}` und `Regeln.haenge_um(s, leitung_id, von_ort, zu_ort) -> String`.
  - Baut die neue Leitung (mit gleicher Spannung, `sys`/`kabel`, auch für Grenzleitungen und bei Sturmschaden auf der alten Leitung); die alte Leitung bleibt während des Baus aktiv, verschwindet erst bei Fertigstellung (`p["ersetzt_leitung"]` in `ablauf.gd`) und bleibt bei Bauabbruch erhalten.
  - 6 neue Prüfungen `R9.10`, `R9.11.1`–`R9.11.3`, `R9.12.1`–`R9.12.2`: **180 OK, 0 Fehler** (`Verlauf 77` & `231` = `0.000000`).
- **Runde 9 Balancing (`docs/status/balancing.md`) — bereit: ja:**
  - Alle drei Spielstile (`standard`, `mensch`, `planlos`) auf beiden Karten (`buchtal2` 10 × 156 Mon., `nordland12` 5 × 240 Mon.) plus `buchtal2 Entspannt planlos`, `Nur Wind+Solar` und `--lager-test`:
    - **Lager-Vergleich (`--lager-test`, 5 Seeds × 24 Mon., 2× Gas):** **`+2.923 Tsd. €`** (`+1.462 Tsd. €/Jahr` netto mit `lager_g_m`), normale Eigen-Reserve unverändert `26,5 → 26,5 MW`.
    - **Buchtal (`buchtal2`, 13 J.):** `Normal standard` **0/10 Pleiten** (`J13 Med. 2.211`), `Normal mensch` **0/10** (`Meer 4/10`), `Normal planlos` **2/10** (Ziel ≤ 3/10), `Entspannt planlos` **0/10** (Ziel 0/10), `Nur Wind+Solar` **1/5**.
    - **Nordland (`nordland12`, 20 J., Normal):** `standard` **2/5 Pleiten** (`J8 5,20` Felder, Max 8, `J20 Med. 3.080`), `mensch` **1/5** (`J8 6,20`, Max 10, **4/5 Meer**), `planlos` **1/5** (`J8 6,40`, alle Überl. 7 Felder, `J20 Med. 4.596`), längste Ruhephase **3–6 Monate**.
- **Finaler Merge von `origin/agent/welt` (`4420019`, Runde 9 bereit) — vollständig spielbar:**
  - `origin/agent/welt` (`4420019`) konfliktfrei in `agent/regeln` gemergt und komplett geprüft:
    - `--import` & `--quit-after 5`: **OK (0 Fehler)**
    - `spiel/tests/pruefe.gd`: **180 OK, 0 Fehler** (`Verlauf 77` & `231` = `0.000000`)
    - `spiel/tests/pruefe_orte.gd`: **2200 OK, 0 Fehler** (`buchtal2`: 40 Arten / 182 Stellen, `nordland12`: 40 Arten / 179 Stellen)
    - `spiel/modelle/pruefe_modelle.gd`: **226 Modelle, 319 Varianten, 19 Seilsätze, 62 Symbole. 0 Fehler.**
    - `spiel/ui/stil/pruefe_stil.gd`: **77 Dateien geprüft, 0 Verstöße**
    - `spiel/ui/begleiter/pruefe_begleiter.gd`: **15 Schritte und 54 Themen geprüft, 0 Fehler**

## Runde 9 – Offen
- Nichts (alle Abschnitte 2, 4, 5, 6, 7, 10, 11, 12, Balancing, Doku, `origin/agent/welt`-Merge und CI sind vollständig fertig und grün).

## Runde 9 – Nicht getestet
- `buchtal2` auf `Entspannt standard` und `Hart`, sowie `nordland12` auf `Entspannt` und `Hart`.
- Interaktives Klicken im sichtbaren 3D-Fenster auf diesem Windows-Rechner (Headless-Start, alle 6 Prüfläufe, Windows-CI-Export samt `Gridmaster.exe`-Start sowie Claude Codes 3D-Prüfungen und Bilder sind grün).

## Wünsche an andere (Runde 9)
- **An `agent/welt` (Claude Code):**
  - `menue.version` in `spiel/daten/texte.json` bitte ebenfalls auf `"Demo 0.8"` aktualisieren (`Hauptmenue` zeigt `VERSION` bereits direkt als `"Demo 0.8"` an).
  - Neue Ereignisse in `spiel/regeln/TEXTSCHLUESSEL.md` dokumentiert: `ereignis.liefervertrag_bald`, `ereignis.liefervertrag_verlaengert`, `grund.unbekannte_leitung`, `grund.leitung_im_bau`.

## Runde 7 – Fertig
- **Schritt 0 (Branch-Angleichung) — bereit: ja (`fbf8aec`):** `origin/main` und `origin/agent/welt` sauber in `agent/regeln` gemergt, `--import`, `--quit-after 5`, `pruefe.gd` und `pruefe_stil.gd` grün und gepusht.
- **Abschnitt 1 (Karte `nordland12.json`, Vorkommen & Menüauswahl) — bereit: ja (`98ff050`):**
  - `spiel/daten/karten/nordland12.json`: 12 zusammenhängende Gebiete aus `nordland.json` (`alt, aue, marsch, west, huegel, hafen, see, kohle, stadt, becken, hoch, bucht`), `R = 50`, 4 `wasserstellen` im Hochgebirge, identischer Start (`alt`, `akw`, `muehl`, `saege`) für die Einführung; Preise und Bedingungen schrittweise so gestaffelt, dass ab Jahr 2 stets mindestens zwei nächste Gebiete offenstehen.
  - `spiel/regeln/vorkommen_nordland12.json`: Braun- und Steinkohle im Kohlerevier, Gas in Marschen und Hafenküste, Öl und Gas in der Nordbucht, Erdwärme im Hochgebirge.
  - `spiel/menue/neues_spiel_panel.gd` & `menue_texte_standard.json`: `Nordland` (`nordland12`) neben `Buchtal` (`buchtal2`) wählbar, lädt `res://modelle/menue/karte_nordland.png` mit automatischer Relief-Vorschau über alle Gebiete als Fallback.
- **Abschnitt 2 (Brennstoff und Lager) — bereit: ja (`d00d84a`):**
  - `spiel/regeln/daten.gd`: 9 Lager-Bauwerke `lager_k`, `lager_k_m`, `lager_k_g` (Stein- oder Braunkohle), `lager_g`, `lager_g_m`, `lager_g_g` (Gas) und `lager_o`, `lager_o_m`, `lager_o_g` (Öl). Kleine Lager sind von Anfang an ohne Fähigkeit baubar; `lager_sk` schaltet `_m` und `_g` frei.
  - `spiel/regeln/rohstoffe.gd` & `regeln.gd`: vollständiger Ersatz der alten Rohstofflogik (kein unbegrenztes Nachkaufen, keine landesweite Sofort-Förderung mehr). Reichweite `60 km`, Entfernung kostet Geld (`weg_eur` in Tsd. €/Monat), keine Strecken auf der Karte.
  - Exakte Schnittstelle & Feldnamen: `Regeln.lager(s)`, `Regeln.setze_lager(s, id, werte)` (inkl. Sortenwechsel `roh` für Kohlelager), `Regeln.lager_vorschau(s, k, x, z)`, `Regeln.versorgung(s, kraftwerk_id)`, `Regeln.vorrat_verlauf(s, roh, id = "")`, `Regeln.lieferanten(s, roh)`, `Regeln.schliesse_liefervertrag(s, lieferant, roh, menge)` (`-> String`), `Regeln.kuendige_liefervertrag(s, id)` (`-> String`).
  - Voreinstellungen beim Bau: übernimmt automatisch die nächsten passenden Kraftwerke in Reichweite, `tagespreis` (plus lokale Förderung im Umkreis) und Sommerfüllung (`fuellen = {ziel: 0.9, ab: 4, bis: 10}`). Saisonpreise (Gas im Sommer ~71 €/MWh, im Winter ~125 €/MWh); fiktive Lieferanten (2–3 je Brennstoff, Kohlehafen-Bonus); Ereignisse `vorrat_knapp`, `lieferausfall` und `kraftwerk_ohne_brennstoff`.
  - Kraftwerke ohne Brennstoff stehen still (`kraftwerk_faktoren` in `netz.gd`); `reserve()` zählt fossile Kraftwerke nur, soweit Vorrat für einen Wintermonat reicht oder sicherer Direktkauf möglich ist (Altdorf ganz ohne Lager bleibt voll versorgt und voll in der Reserve). Einstandspreis-Korrektur für faire Gewinnsteuer bei Sommerfüllung (`+1.798 Tsd. €` Jahresvorteil bei 2 Gaskraftwerken, Ertrags-Invariante `0,000`).
- **Abschnitt 3 (Offene Punkte aus Runde 6) — bereit: ja (`0ca789d`):**
  - `spiel/regeln/parks.gd`: Windräder (`windpark`) halten mindestens eine volle Zelle Abstand zu Wohnhäusern (`g == "Wohnen"`, `r_o + 3 * ZELLE_R`, Grund `grund.zu_nah_haus|<ort>`).
  - `spiel/regeln/stromdaten.gd`: `Regeln.netze(s)` und `_teilzustand_fuer_netz` trennen Orte ohne Umspannwerk (`tr`) zwischen verschiedenen Spannungsebenen analog zu `RegelnNetz.erreichbar(s)`.
  - `spiel/regeln/notfall.gd` & `regeln.gd`: `Regeln.darf_abschaltvertrag(s, ort_id) -> String` ergänzt; `spiel/regeln/netzwerk.gd`: `entlastung()` liefert bei `hochspannung_anbinden` zusätzlich alle Leitungen als Liste unter `leitungen: [{a, b, v, d}]`.
  - `spiel/regeln/daten.gd`: `tagebau`-Radius auf `6.5` (sowie `lager_k = 4.0`, `lager_g = 4.2`) an die Modelle angeglichen — `pruefe_modelle.gd` meldet **206 Modelle, 0 Fehler**.
  - `spiel/regeln/finanzlage.gd` & `ablauf.gd`: Monatsschnitt der Spitzenstunden-Auslastung je Leitung (`line_spitze_mix`); ab 80 % erscheint das Ereignis `leitung_knapp` (`{id, a, b, belegt, platz, auslastung}`).
- **Abschnitt 4 (Menü und Testfassung) — bereit: ja (`71c93bd`):**
  - `spiel/menue/neues_spiel_panel.gd` & `uebergabe.gd`: Neues Spiel mit Karte (`Buchtal` / `Nordland`), Schwierigkeit und **Einführung An / Aus** (Standard: An), übergeben als `auftrag["einfuehrung"]`.
  - `spiel/menue/optionen.gd` & `optionen_panel.gd`: Aiden-Zeilen („Aiden erklärt Neues“ + „Einführung neu starten“) fest im Reiter „Spiel“ der Optionen — sowohl im Hauptmenü als auch im Pausemenü (`spiel.begleiter_aktiv` in `user://optionen.cfg`).
  - `spiel/regeln/protokoll.gd` (`RegelnProtokoll`, Schalter `"spielprotokoll": true` in `spiel/daten/ideen.json`): schreibt lokal nach `user://spielstaende/protokoll_<zeit>.json` (Begleiter-Schritte/-Themen + Dauer, Jahreswerte Kasse/Ausfälle/Gebautes, Spieldauer, Fehler; nichts verschickt, kein Benutzer-/Rechnername). Knopf **„Protokoll öffnen“** im Hauptmenü, Pausemenü und in den Optionen.
  - `spiel/menue/hauptmenue.gd`: dezente Versionsnummer (`Demo 0.7`) rechts unten.
  - `spiel/export_presets.cfg` & `.github/workflows/windows.yml`: eigenständige `Gridmaster.exe` (`embed_pck=true`, `export_console_wrapper=0`, `include_filter="*.json"`), mit zusätzlichem `windows-latest`-Prüfjob in CI, der die exportierte `Gridmaster.exe --headless --quit-after 3` ohne Godot startet.
- **Abschnitt 5 (Texte nach `docs/TEXTE.md`) — bereit: ja (`0dc2188`):**
  - Alle 50 Entwicklungs-Beschreibungen (`d` und `wirkung`) in `spiel/regeln/entwicklung.gd`, alle Bauwerks-Beschreibungen in `spiel/regeln/daten.gd`, Schwierigkeiten in `r2.gd`, Kreditarten in `finanz.gd`, Baufirmen in `baufirmen.gd`, Importverträge in `handel.gd` sowie Karten- und Schwierigkeitsbeschreibungen in `spiel/menue/menue_texte_standard.json` auf vollständige, natürlich lesbare Sätze umgestellt.
  - Alle Gedankenstriche als Pausen (`—`), abgehackten Fragmente und Werbewörter (`Effizienz`, `ideal`, `Rückgrat` u. a.) entfernt; alle Zahlen und Wirkungen gegen den Code geprüft und berichtigt (u. a. `boerse` +14 Import / +7 Export / +2 MW, `hafenhandel` +6 Export / +2 MW, `wasser_m`/`wasser_g` schalten 24/48 MW frei, `geo_sk`/`psw_sk` gelten im Gebirge für Buchtal und Nordland, `vertrag` −8 % auf Lieferverträge).
- **Abschnitt 6 (Balancing auf Buchtal & Nordland, Doku & Abschluss) — bereit: ja:**
  - Vier echte Regel-Fehler im Balancing aufgedeckt und behoben: Sommerfüllungs-Überlauf & April-Cash-Schock in `rohstoffe.gd`, Einstandspreis-/Steuerfehler bei Lieferverträgen, Krisen-Rückfall leerer Lager mit Tagespreis sowie die Sturmreparatur-Sperre im Dispo (`bauen.gd`).
  - `RegelnR2.pleite_grenze(s)` (Anlagenwert-gebundener Dispo-Rahmen auf Entspannt/Normal, Hart unverändert −1.500 Tsd. €), gestaffelte Reserve-Umlage mit Baurabatt auch für Brennstofflager, sanfte Inflations-Abflachung ab Jahr 13 sowie angepasste Spätspiel-Gebietspreise in `nordland12.json`.
  - Alle 3 Spielstile (`standard`, `mensch`, `planlos`) auf beiden Karten gelaufen (`buchtal2` 13 Jahre, `nordland12` 20 Jahre), plus `Entspannt`/`Hart`, reine Wind-/Sonnenpartie und Lager-Vergleich — vollständig mit echten Zahlen in `docs/status/balancing.md`:
    - **Buchtal (`buchtal2`, 13 Jahre):** `Normal standard` **0 / 10 Pleiten**, `Normal mensch` **0 / 10 Pleiten**, `Normal planlos` **1 / 10 Pleiten** (Ziel ≤ 3 / 10; 8 / 10 J4–7 schwierig & gefangen), `Entspannt planlos` **0 / 10 Pleiten** (Ziel 0 / 10), reine Wind-/Sonnenpartie **0 / 5 Pleiten**.
    - **Nordland (`nordland12`, 20 Jahre, Normal):** `standard` **0 / 5 Pleiten**, **4,80 Gebiete** in Jahr 8 (bis 8 Gebiete in J20, `planlos` **6,00** in J8, `mensch` bis **8 Gebiete** inkl. Meer 3/5), längste Ruhephase **3 Monate** (`planlos` 6 Monate, Ziel < 24 Monate), **94,6 Aktionen** in Jahr 13–20.
    - **Lager-Vergleich (`--lager-test`, 5 Seeds × 24 Mon., 2× Gas):** **`+3.397 Tsd. €`** (**`+1.698 Tsd. €/Jahr`**) realer Nettovorteil mit `lager_g_m`, Eigen-Reserve **16,1 → 26,5 MW**.
  - `spiel/regeln/REGELWERK2.md` (Abschnitt 15) und `spiel/regeln/TEXTSCHLUESSEL.md` für Runde 7 aktualisiert.
- **Runde 7 Abschluss (`3ec2e4d`, nach Merge von `origin/agent/welt` `ce13d52`) — bereit: ja:**
  - `origin/agent/welt` (`ce13d52`, neue Oberfläche, neue Einführung, Modelle & `main`) sauber in `agent/regeln` gemergt.
  - **1. Protokoll nach Fortsetzen & Laden:** `RegelnProtokoll.fortsetzen_oder_starte(...)` setzt die im Spielstand (`paket["protokoll"]` & `s["protokoll"]`) gemerkte Protokolldatei nach „Fortsetzen“ (Hauptmenü) und nach „Laden“ (Haupt- & Pausemenü) fort; fehlt die Datei, wird sauber eine neue angelegt. Die Spieldauer (`spieldauer_sek`) zählt über alle Sitzungen weiter (`_basis_dauer_sek`).
  - **2. Monatliches Speichern des Protokolls:** `RegelnProtokoll.notiere_monat` (sowie `notiere_begleiter` und `Spielstaende.speichere`) schreiben die Protokolldatei jeden Monat sofort auf Platte, nicht erst am Jahresende oder beim Verlassen.
  - **3. Firmenname für Nordland:** `NeuesSpielPanel` schlägt beim Wechsel auf Nordland „Nordland Stromwerke“ (`menue.firma_nordland`) vor und wechselt zurück auf „Buchtaler Stromwerke“, solange niemand selbst etwas eingetippt hat.
  - **4. Lagerradien an Modelle angepasst:** `lager_k_m/g`, `lager_g_m/g` und `lager_o/_m/_g` in `spiel/regeln/daten.gd` auf die Modellradien (`4.0 / 5.0 / 6.0`) übernommen — `pruefe_modelle.gd` meldet **226 Modelle, 319 Varianten, 19 Seilsätze, 62 Symbole. 0 Fehler.**
  - **5. Windows-Bau & Prüfung in CI:** `.github/workflows/windows.yml` baut nun auch `agent/welt` und prüft in der exportierten `Gridmaster.exe` sowohl `nordland12` als auch `Schon erklärt` (neue Einführung) sowie den eigenständigen Start auf `windows-latest`.
  - **Windows-Datei (`Gridmaster-Windows` / `Gridmaster.exe`):** Gebaut und auf `windows-latest` erfolgreich gestartet aus Commit **`3ec2e4d`** (Workflow-Run `52301561636`, `windows` 44 s + `testen` 9 s; `pruefen.yml` Run `52301561882` grün).
  - Neue Prüfungen `R7.A1`, `R7.A2` und `R7.A3` in `spiel/tests/pruefe.gd`: **148 OK, 0 Fehler** (`Verlauf 77` & `231` = `0.000000`), `pruefe_stil.gd` **77 Dateien, 0 Verstöße**, `pruefe_begleiter.gd` **15 Schritte & 54 Themen, 0 Fehler**.

## Runde 7 – Offen
- Nichts (Runde 7 inkl. `origin/agent/welt`-Merge, Abschlussarbeiten, Prüfungen und Windows-Datei ist vollständig fertig und grün).

## Wünsche an andere (Runde 7)
- **An `agent/welt` (Claude Code):**
  - `OptionenPanel` bringt ab sofort die Aiden-Zeilen (`AidenSchalter` & `AidenNochmal`) selbst im Reiter „Spiel“ mit — der Übergang `_begleiter_in_optionen()` in `spiel/ui/oberflaeche.gd` kann entfallen (sonst erscheinen die Zeilen im Pausemenü doppelt).
  - `MenueUebergabe.hole_auftrag()` liefert bei neuem Spiel `einfuehrung: bool` — bitte beim Spielstart auf `Begleiter.schalte(auftrag.get("einfuehrung", true))` anwenden.
  - Für das Spielprotokoll stehen `Regeln.protokoll_begleiter(art, id, monat, dauer_offen_sek)` und `Regeln.protokoll_fehler(bereich, meldung, monat)` bereit.

## Runde 6 – Fertig
- **Abschnitt 1 (Größere Karte `buchtal2.json`, Wasserstellen, R2-Spannungen & Spielstand-Version 3) — bereit: ja (`d0defe5`):**
  - `spiel/daten/karten/buchtal2.json`: neue Standardkarte (im Spiel „Buchtal“), `R = 50` (Faktor `1,5625` auf Orte, Fluss und `spiel/regeln/vorkommen_buchtal2.json`), plus 5 markierte `wasserstellen` am Bergfluss im Hochtal (3× `wasser`, 1× `wasser_m`, 1× `wasser_g`, `winkel = atan2(dx, dz)` stromabwärts). Alte `buchtal.json` bleibt unverändert für Regelwerk 1.
  - `spiel/daten/karten/nordland.json` analog auf `R = 50` mit 4 `wasserstellen` im Hochgebirge angepasst.
  - `spiel/regeln/daten.gd` (`SPANNUNGEN_R2`, `LEITUNG_UNTERHALT_R2`, `Regeln.spannungen(s)`): Reichweiten in R2 auf 32 / 100 / 235 km, Baukosten, Verluste und Unterhalt je km durch `1,5625` geteilt; Bauzeit-Nenner mit `1,5625` skaliert.
  - `Regeln.wasserstellen(s)` liefert `{id, x, z, winkel, groesse, frei, hoechst_mw, kosten}`; `darf_bauen` trennt Wasserkraft-Baugründe klar (`grund.nur_wasserstelle`: „Nur an den markierten Stellen im Bergfluss“ statt erst „Nur am Fluss“), `baue` übernimmt automatisch Position und `groesse` der Wasserstelle.
  - `spiel/menue/`: neue Spiele starten auf `buchtal2` („Buchtal“); `Spielstaende.VERSION = 3`, ältere Spielstände zeigen „Aus einer älteren Version“, lassen sich nicht laden und nur löschen.
- **Abschnitt 2 (Flächenparks & Tagebau als Fläche) — bereit: ja (`aa2e449`):**
  - `spiel/regeln/parks.gd` (`RegelnParks`): Sechseck-Raster mit 2,5 km Radius für `windpark`, `solarpark`, `seepark` und `tagebau` (`{zellen: [{id, x, z, st, alter, guete}], anschluss: {x, z}}`, `st = frei | bau | ok | leer`). Ersetzen `wind`, `solar`, `off` und ihre `_m`/`_g`-Stufen in `Regeln.bauarten(s)`.
  - Exakte Schnittstelle: `Regeln.parkzellen(s, k, x, z, umkreis)`, `Regeln.park_vorschau(s, k, ids)`, `Regeln.lege_park_an(s, k, ids)`, `Regeln.erweitere_park(s, ort_id, ids)`, `Regeln.baue_anlagen(s, ort_id, anzahl)` (wählt automatisch die besten freien Zellen). Zusammenhangsprüfung; fremde Leitungen dürfen über Parkflächen laufen.
  - Entwicklungsstufen `_m`/`_g` erhöhen Anlagenleistung und maximale Zellenzahl (`windpark` 2,0/3,2/4,8 MW & 8/16/28 Zellen; `solarpark` 1,6/2,6/3,8 MW & 8/16/28 Zellen; `seepark` 6,0/9,0 MW & 12/24 Zellen).
  - Ein Park altert und wird als Ganzes modernisiert (inkl. Repowering auf aktuelle Anlagenleistung); Ertrags-Invariante `Summe(ertrag) + firmenkosten_netto == Monatsergebnis` mit `0,000` Abweichung geprüft.
  - Tagebau gräbt Zelle für Zelle weiter; leere Zellen bleiben als `"leer"` (Loch), der Bagger rückt automatisch auf die nächste freie Zelle vor.
- **Abschnitt 3 (Vorsorge, Mangel-Folgen, Abschaltvertrag & seltenere Stürme) — bereit: ja (`771deb4`):**
  - `s.vorsorge` (`{notstrom: true, grenze: 200, reihenfolge: []}`) & `Regeln.setze_vorsorge(s, werte)` (abschaltbar über `ideen.json` `vorsorge`): automatische Notfallbehandlung nach Vorsorge ohne Fenster; Notfallfenster öffnet nur beim ersten Mal, wenn die Grenze nicht reicht oder ein Kunde sonst kündigt, und für dieselbe Ursache höchstens einmal im Jahr.
  - `Regeln.abschaltvertrag(s, ort_id, an)` (`o.abschaltbar`, abschaltbar über `ideen.json` `abschaltvertrag`): Großbetriebe ≥ 4 MW zahlen 12 % weniger Strompreis und dürfen bis zu 4× im Jahr ohne Entschädigung und ohne Ausfallzähler abgeschaltet werden.
  - `Regeln.mangel(s) -> Array` (`{ort, seit, ursache, leitung, folge, naechste_folge, in_monaten}`) mit zentralen Schwellen je Schwierigkeit (`MANGEL_SCHWELLEN`): eskaliert von Preisrabatt (−15 % / −25 % / −35 %) über Anfragen-Stopp und Vorwarnung (`mangel_warnung`) bis zur Kündigung (`kunde_kuendigt`).
  - Stürme in R2 frühestens ab Jahr 3, im Schnitt alle 2–3 Jahre, höchstens 3 Leitungen (2 mit `sturm`), gewichten alte und chronisch überlastete Leitungen deutlich stärker; höchstens 1 großes Ereignis je Quartal.
- **Abschnitt 4 (Laufzeiten 15–30 Jahre & geplante Modernisierung) — bereit: ja (`e668cdb`):**
  - Realistische Laufzeiten in `spiel/regeln/daten.gd`: Speicher 15 Jahre (180 Mon.), Wind & Solar 20 Jahre (240 Mon.), Gas/Öl/Biogas/Kohle 25 Jahre (300 Mon.), Wasser/Erdwärme/Kernkraft 30 Jahre (360 Mon.); nur das alte Dorfkraftwerk (`alt`, 72 Mon.) bleibt kurzlebig.
  - `Regeln.altern(s) -> Array` (`{id, monate_rest, kosten, geplant}`) ab 24 Monate vor Laufzeitende samt Ereignis `alter_hinweis`; kein altersbedingter Ausfall mehr vor dieser Warnung und vor Ablauf der Laufzeit.
  - `Regeln.plane_modernisierung(s, ort_id, monat) -> String` plant Modernisierungen auf einen Wunschmonat (`-1` löscht den Termin) und startet sie in `monat_weiter` automatisch (`mod_gestartet` / `mod_verschoben`).
- **Abschnitt 5 (Doppel-Stromkreis, Erdkabel, Entlastung, 7 Ansichten, Planungsmodus & `strom_jetzt.moeglich`) — bereit: ja (`374486a`):**
  - `spiel/regeln/netzwerk.gd` (`RegelnNetzwerk`) + `bauen.gd` + `netz.gd` + `ablauf.gd`:
    - Doppel-Stromkreis (`l.sys = 2`, abschaltbar über `doppel_stromkreis`): 1,65× Baukosten, 1,55× Unterhalt, 2× Kapazität; `Regeln.zweites_system(s, l)` rüstet bestehende Trassen nach; bei einem Sturm fällt höchstens ein Stromkreis aus (der zweite trägt weiter).
    - Erdkabel (`l.kabel = 1`, abschaltbar über `erdkabel`): nur 20 kV, bis 15 km, 3× Baukosten, 0,70× Unterhalt, vollständig sturmsicher (`sturm_gewicht_leitung == 0`).
    - `Regeln.plane_leitung(s, a, b, wunsch, {sys, kabel})` und `baue_leitung` nehmen das Optionen-Dictionary entgegen; Ertrags-Invariante mit `sys = 2` und `kabel = 1` auf `0,000` geprüft.
    - `Regeln.entlastung(s, l) -> Array`: bis zu 3 wirklich durchgerechnete Vorschläge (`{art, text, kosten, nachher, a, b}`), inkl. Erkennung von 110-kV-fähigen Großbetrieben am überlasteten 20-kV-Ring neben 110 kV (Altdorf-Fall mit 3 Fabriken als Prüfung abgedeckt).
    - `Regeln.netzansicht(s, art) -> Dictionary` (`{linien, orte, felder}`) für alle 7 Ansichten `auslastung`, `winter`, `ausfall`, `fluss` (mit Vorzeichen), `bilanz`, `risiko` und `spannung`.
    - Planungsmodus (`s.plan`, `Regeln.plan_vorschau(s)`, `Regeln.plan_starte(s)`, `Regeln.plan_verwirf(s)`, abschaltbar über `planungsmodus`): baut mit vorhandenen Trupps, **alte Leitungen bleiben aktiv, bis alles Neue läuft**, und werden erst danach automatisch entfernt.
    - `Regeln.strom_jetzt(s, h, netz_id)` ergänzt `moeglich` (maximal mögliche MW aller angeschlossenen Quellen samt Import in Stunde `h`).
- **Abschnitt 6 (Ökostrom-Grenzen, gleichmäßige Entwicklungspunkte, Reserve-Gewinnbremse & Gruppen) — bereit: ja (`331fd13`):**
  - `spiel/regeln/oekostrom.gd`: `Regeln.gruenstrom(s)` liefert zusätzlich die Jahresbilanz (`erzeugt_jahr`, `vergeben_jahr`, `frei_jahr`, `frei`, `ueberbucht_jahr`). `Regeln.darf_tarif(s, ort_id, tarif)` / `setze_tarif` blocken Ökostrom-Zuteilung, sobald die jährliche freie Menge nicht reicht (`grund.oekostrom_nicht_genug`); nachträgliche Unterdeckung durch Wachstum/Alterung kostet deutlich Vertrauen (`st.ansehen −4..−6`) samt Ereignis `oekostrom_knapp`.
  - `spiel/regeln/ablauf.gd`: Entwicklungspunkte aus Meilensteinen werden in Regelwerk 2 über ein rollierendes 6-Monats-Fenster geglättet — **nie mehr als 3 Punkte in 6 Monaten**, ohne Punkte zu verlieren.
  - `spiel/regeln/r2.gd` + `finanzlage.gd`: dauerhaft negative Reserve (ab Monat 12, nach 2 Übergangsmonaten, Defizit > 2,5 MW) kostet eine steigende Regelenergie-Umlage (`reserve_abgabe`, `guv.reserve`, Ereignis `reserve_knapp`; halbiert während aktivem Neubau regelbarer Leistung/Speicher), sodass chronischer Reservemangel keine Rekordgewinne mehr erzielt; Ertrags-Invariante bleibt exakt `0,000`.
  - `spiel/regeln/stromdaten.gd`: `s.gruppen`, `Regeln.setze_gruppen(s, liste)` und `Regeln.gruppenbild(s, ids, tag)` liefern `{last, quellen, fehlt}` mit je 24 Stundenwerten analog zu `typtage`.
- **Abschnitt 7 (Balancing bis Jahr 13 inkl. `planlos`, Doku & CI) — bereit: ja:**
  - `spiel/tests/spieler.gd` auf alle Runde-6-Mechaniken umgestellt (Flächenparks, Wasserstellen, Vorsorge, Abschaltverträge, Doppel-Stromkreis, geplante Modernisierung) und um den dritten Stil `--stil=planlos` (wie Leon) sowie Messung von Notfallfenstern/Jahr, freier Fläche im Startgebiet (`alt`) in Jahr 8 und Max-Punkten in 6 Monaten erweitert.
  - 40 Partien × 156 Monate (13 Jahre) auf `buchtal2` gelaufen und ehrlich in `docs/status/balancing.md` dokumentiert:
    - **Normal `standard`:** 9/10 überstehen 13 Jahre, Notfallfenster **0,10/J (Max 1)**, freie Fläche Startgebiet J8 **43,2 %**, Max Pt/6M **3**.
    - **Normal `mensch`:** 6/10 überstehen 13 Jahre, Notfallfenster **0,13/J (Max 1)**, freie Fläche J8 **43,9 %**, Max Pt/6M **3**.
    - **Normal `planlos`:** 10/10 geraten in Jahr 4–7 sichtbar in Schwierigkeiten (bis 15,3 % Fehlstrom, 24 Kündigungen, 7.010 Tsd. € Reserve-Umlage), **3/10** fangen sich bis Jahr 13; Notfallfenster **0,25/J (Max 2)**, freie Fläche J8 **49,0 %**, Max Pt/6M **3**.
    - **Entspannt `standard`:** 5/5 überstehen 13 Jahre; **Hart `standard`:** 0/5 über 13 Jahre (sehr eng ab Jahr 9, ehrlich in `balancing.md` vermerkt).
  - `spiel/regeln/REGELWERK2.md` (Abschnitt 14) und `spiel/regeln/TEXTSCHLUESSEL.md` vollständig für Runde 6 aktualisiert.
  - Prüfungen lokal grün: `pruefe.gd` **133 OK, 0 Fehler** (R1 `Verlauf 77` & `231` = `0,000000` Abweichung), `pruefe_stil.gd` **61 Dateien, 0 Verstöße**, `--import` und `--quit-after 5` fehlerfrei.

## Runde 6 – Offen
- Nichts (alle Abschnitte 1–7 von Runde 6 sind fertig, geprüft und gepusht).

## Runde 5 – Fertig
- **Abschnitt 1 (Import von Anfang an, Netzanschluss, Importverträge & Abregelung) — bereit: ja (`8213dc8`):**
  - `spiel/regeln/handel.gd`:
    - Start-Netzanschluss `netz_start` (`k: "netz"`, 4 MW Import / 5 MW Export, 20 kV) wird in Regelwerk 2 beim Spielstart (`neues_spiel`) und bei der Migration alter R2-Spielstände (`Spielstaende.lade`) automatisch am Rand des Startfelds in 20-kV-Reichweite des Startkraftwerks platziert und angeschlossen (ohne Änderung an `spiel/daten/karten/`).
    - Ausbau-Reihe in `RegelnDaten.ARTEN`: `netz` (4/5 MW) → `netz_m` (8/10 MW, 20/110 kV) → `netz_g` (14/18 MW, 20/110 kV). `Regeln.netzanschluss(s)` liefert exakt `{import_max, export_max, wege: [{id, name, import, export}], ausbau: {moeglich, grund, kosten, import, export, ort_id, ziel}}`.
    - `Regeln.importvertraege(s)` & `Regeln.schliesse_importvertrag(s, id)`: 3 zwölfmonatige Importverträge (`verbund_klein` 3 MW @ 165 €/MWh, `landesnetz_mittel` 6 MW @ 155 €/MWh ab `boerse`, `winter_reserve` 10 MW @ 175 €/MWh ab `vertrag`) mit monatlicher Grundgebühr in `fixkosten` und Auslauf-Meldung (`importvertrag_ende`).
    - `Regeln.setze_abregelung(s, ort_id, rang)` (`"zuerst"` / `"normal"` / `"zuletzt"`, Feld `o.abregeln`): wirkt über nicht-negative Solver-Offsets im Min-Cost-Flow (geprüft: `zuerst` wird auf 0 MW abgeregelt, während `zuletzt` voll einspeist).
    - R2-Importpreis (~190–280 €/MWh, immer teurer als eigene Kraftwerke) und R2-Exportpreis (~38–70 €/MWh, strikt unter Importpreis, kein Arbitrage); R2-Reihenfolge: Wind/Solar → günstigstes eigenes Kraftwerk → Speicher → Import; Überschuss: Speicher laden → Export → Abregeln.
    - Neue Textschlüssel (`grund.kein_ausbau`, `grund.vertrag_aktiv`, `ereignis.importvertrag_ende`, `abregeln.*`) in `spiel/regeln/TEXTSCHLUESSEL.md` dokumentiert.
- **Abschnitt 2 (Zahlen für die Anzeige & Ertrags-Doppelzählung) — bereit: ja:**
  - `spiel/regeln/stromdaten.gd`:
    - `Regeln.netze(s)`: findet getrennte Stromnetze (Zusammenhangskomponenten fertiger Leitungen); `strom_jetzt`, `typtage`, `reserve`, `anschlussvorschau`, `aussenhandel` nehmen optional `netz_id: int = -1` entgegen.
    - `Regeln.strom_jetzt(s, h, netz_id = -1)`: `{quellen: [{art, mw, orte: [{id, mw, hoechst}]}], abnehmer: [{gruppe, mw, orte}], import, export, laden, fehlt, abgeregelt, preis_import, preis_export}` mit strenger Bilanz-Invariante `Summe(quellen) + fehlt == Summe(abnehmer)` zu jeder (auch gebrochenen) Stunde.
    - `Regeln.typtage(s, mit = {}, netz_id = -1)`: alle 6 Typ-Tage `soa..wic` (`{status, last, quellen, import, export, laden, abgeregelt, fehlt}`), simuliert `mit = {"ort": id}` und `mit = {"bau": k}` ohne Zustandsänderung.
    - `Regeln.reserve(s, mit = {}, netz_id = -1)`: `{eigen, import_max, export_max, verbrauch_max, reserve}` prüft echte Netzengpässe per Flussrechnung (was nicht ankommt, zählt nicht) und rechnet Speicher nur mit dem über den 5-stündigen Winterabend haltbaren Anteil ein.
    - `Regeln.anschlussvorschau(s, ort_id, netz_id = -1)`: `{reserve: [v, n], import_mwh: [v, n], ohne_strom: [stunden], ergebnis: [v, n], kosten}`.
    - `Regeln.aussenhandel(s, netz_id = -1)`: je Jahr `{jahr, import_mwh, export_mwh, kosten, erloes}`.
    - `Regeln.ortsdaten(s, ort_id, h = 12.0)`: einheitlich `{groesse, groesse_art, kurve, jetzt, spitze, spitze_stunde, mwh_monat}`, Kunden zusätzlich `{preis, zahlt}`, Kraftwerke `{hoechst, kosten_mwh: {brennstoff, co2, betrieb, summe}}` (keine Einnahmen bei Kraftwerken).
    - Hauptthread-Caches + Schnell-Raster bei großen Netzen: geprüft mit **20 Feldern & 59 Orten** (`typtage` kalt 228,8 ms, warm + `reserve` + `strom_jetzt` 0,70 ms).
  - **Doppelzählung in `ertrag()` behoben (`spiel/regeln/r2.gd` & `spiel/regeln/finanzlage.gd`):** Kraftwerke haben 0 € Einnahmen (`netto = -ausgaben`), Kunden tragen echte Einnahmen inkl. Ökostrom-Tarif und Zufriedenheit, Grenzpunkte teilen Handel sauber ohne Doppelzählung; geprüft: `Summe(ertrag aller Orte) + firmenkosten_netto == Monatsergebnis` mit **0,000 Tsd. € Abweichung**.
- **Abschnitt 3 (Stromausfall ist ein Notfall) — bereit: ja:**
  - `spiel/regeln/notfall.gd`:
    - `s["notfall"]` (`{ursache, fehlt_mw, von, bis, orte, ...}` oder `null`) löst in Regelwerk 2 erst ab **≥ 0,2 MW für ≥ 1 volle Stunde** aus (nie bei kurzen Schwankungen, nie während aktiver Einführung `tut > 0`), einmal je Notfall/Monat.
    - `Regeln.notfall_optionen(s)`: liefert `{aktiv, notfall, notstrom: {moeglich, grund, max_mw, kosten, preis_mwh}, abschalten: {benoetigt_mw, orte: [{id, name, mw, entschaedigung, ausfaelle_bisher, kuendigt_bei}]}}`.
    - `Regeln.notfall_entscheide(s, wahl, orte = [])`:
      - `"notstrom"`: sofort, sehr teuer (65 Tsd. € Grundgebühr + 480 €/MWh, Entspannt 0,75×), begrenzte Kapazität (`5–28 MW`, Hart `0,8×`), schützt Vertrauen und verhindert Kundenausfall.
      - `"abschalten"`: Spieler wählt betroffene Kunden (müssen `benoetigt_mw` decken), zahlt 2,5× Strompreis Entschädigung, verliert Ansehen (−8/Kunde). Wiederholte Ausfälle führen zur **Kundenkündigung** (`Entspannt: 4`, `Normal: 3`, `Hart: 2`; `kunde_kuendigt`, kein stilles Wiederanschließen; nach 12 ausfallfreien Monaten erholt sich `ausfaelle` um 1).
      - Auf **Hart**: Vorwarnung (`lizenz_warnung`) nach 3 Ausfall-Notfällen, **Lizenzverlust** (`over = 1`, `over_grund = "lizenz_verlust"`, `lizenz_verlust`) nach 5 Ausfall-Notfällen.
    - Neue Textschlüssel (`grund.kein_notfall`, `grund.notstrom_zu_klein`, `notfall.ursache.*`, `ereignis.notfall_*`, `ereignis.kunde_kuendigt`, `ereignis.lizenz_*`) in `spiel/regeln/TEXTSCHLUESSEL.md` dokumentiert.
- **Abschnitt 4 (Der geskriptete Anfang) — fertig & geprüft:**
  - Alle 6 kausalen Schritte im ersten Jahr laufen mit und ohne Tutorial auf demselben Startzustand sauber durch (`R5 Einfuehrung` in `pruefe.gd`, 107 OK):
    1. Altdorf anschließen: altes Kraftwerk reicht (`genug`), Preis (218 €/MWh) > Brennstoff+CO₂.
    2. Mühlbach & Sägewerk anschließen: Import springt spürbar ein (22,2 MWh/Tag).
    3. Erster Windpark: Import sinkt massiv (22,2 → 1,6 MWh/Tag), Monatsergebnis steigt.
    4. Geplante Einführungs-Flaute in Jahr 1 (Monat 8–10 sobald ein Windpark steht, einmalig): Import steigt wieder deutlich (23,1 MWh/Tag); kleiner Batteriespeicher (`bat`) ist in R2 ohne Skill sofort baubar, sodass echte Wahl zwischen Speicher und Gas besteht.
    5. Leitung voll (20 kV = 8 MW): frühes Umspannwerk (`uw`, ohne späte Fähigkeit) hebt den Engpass sofort auf.
    6. Erster Winter, danach genau **1 Anfrage** (`s.nq = 11` in R2); **keine zufälligen Defekte, Stürme oder Hitzewellen** im ersten Jahr oder während der Einführung.
- **Abschnitt 5 (Weniger auf einmal) — fertig & geprüft:**
  - Anfragen-Takt in R2 (`auftraege.gd`, `ablauf.gd`): im ersten Jahr genau 1 Bauplatz-Anfrage (`m=11`), danach höchstens **1 offene Bauplatz-Anfrage** gleichzeitig und mindestens **8 Monate Abstand** (`Entspannt: 9`, `Normal/Hart: 8`; geprüft: `monate=[11, 19, 28, 36]`, `ask_max=1`).
  - `ANFRAGEN_VORLAGEN_R2` in `spiel/regeln/daten.gd` (R1-Vorlagen unberührt): **12 eigene erfundene Namen je Art** ohne „Name 2“-Kopien, jede Vorlage trägt ein eigenes `modell`-Feld (inkl. `molkerei`, `baeckerei`, `tischlerei`, `papier`, `moebel`, `fahrrad`), das auf `ask`, `auftraege()` und den platzierten `site` übertragen wird.
  - Schadensbegrenzung (`ablauf.gd`): höchstens **1 Defekt je Monat** und keine altersbedingten Defekte im selben Monat wie ein Sturmschaden.
- **Abschnitt 6 (Ereignisse erklären — `ereignisinfo`) — bereit: ja:**
  - `Regeln.ereignisinfo(s, id)` (`spiel/regeln/notfall.gd`) für `krise`, `hitze`, `kaelte`, `sturm` und `flaute`: rechnet die echte monatliche Auswirkung (`wirkung_monat` in Tsd. €) auf dem aktuellen Netz dieses Spielers, Dauer (`dauer`) sowie konkrete `ursachen` und `massnahmen` (Schlüssel in `spiel/regeln/TEXTSCHLUESSEL.md` dokumentiert).
- **Abschnitt 7 (P90-Projektkredit, abschaltbar) — bereit: ja:**
  - In `spiel/regeln/finanz.gd` (`projektangebot`) und `spiel/daten/ideen.json` (`"projektkredit_p90": true`): Wind- und Solar-Projektkredite werden über den P90-Ertrag (`ertrag_schwach`) bemessen; das Angebot liefert zusätzlich `ertrag_normal` („normales Jahr“), `ertrag_schwach` („schwaches Jahr“) und `p90_aktiv`. Abschaltbar über `ideen.json` (getestet).
- **Abschluss (Balancing mit beiden Spielern, Wirtschaftskalibrierung, Doku & CI) — fertig & geprüft:**
  - `spiel/tests/spieler.gd` auf alle Runde-5-Mechaniken erweitert (`_behandle_notfall`, `_verwalte_handel_r5`, `_verwalte_abregelung_r5`, Flauten-Gewichtung, Brennstoffverträge, Ring-Redundanz, Erneuerbare als Grundlast statt Dauer-Import).
  - Zwei beim Balancing entdeckte echte Regelfehler in R2 behoben: (1) `finanz.gd`: Projektkredit-Tragfähigkeit nach der `ertrag()`-Bereinigung auf realen Stromwert der erzeugten MWh umgestellt (sonst wurden rentable Projektkredit-Kraftwerke nach 6 Monaten verwertet); (2) `netz.gd`: neu gebaute Speicher in R2 starten mit `soc = 0.0` statt `0.4`, damit ohne Wind/Solar keine Phantom-Energie entsteht; (3) `netz.gd`/`handel.gd`/`stromdaten.gd`: Netzanschluss bleibt während eines Ausbaus (`umbau`) weiter aktiv.
  - **6 × 20 Partien × 96 Monate** auf `buchtal` für alle 3 Schwierigkeiten und beide Spielstile ehrlich in `docs/status/balancing.md` dokumentiert:
    - **Entspannt:** `0/20` (`standard`) & `1/20` (`mensch`) Pleiten, Jahr-5-Median `4.189` / `2.578 Tsd. €`, `19/20` & `20/20` Meerfeld.
    - **Normal:** `2/20` (`standard`) & `0/20` (`mensch`) Pleiten, **Jahr-5-Median `2.564` / `2.610 Tsd. €`** (klar enger als die bisherigen ~10 Mio. €; Max.-Median `6.705` / `4.612 Tsd. €`), `17/20` & `19/20` Meerfeld, `Pt J2 = 6,0 / 7,0`, kein Zweig vor Jahr 6 fertig (`-1`), Jahr 1 auf Startfeld (`1,00` Feld, `0,00` Ausfälle).
    - **Hart:** `4/20` (`standard`) & `11/20` (`mensch`) Pleiten, `10` Kundenkündigungen und `1` echter Lizenzverlust.
    - **R5-Nutzung über 120 Partien:** 467 Importverträge, 118 Netzanschluss-Ausbauten, 397 Abregelungen, 747 Notstrom-Einsätze, 95 Abschaltungen, 11 Kündigungen, 1 Lizenzverlust.
    - **Rohstoffverkauf-Test:** +67,6 Tsd. €/Monat (klar unter Stromversorgung).
  - `spiel/regeln/REGELWERK2.md` und `spiel/regeln/TEXTSCHLUESSEL.md` vollständig für Runde 5 aktualisiert.
- **Nachbesserungen nach Merge von `origin/agent/welt` (inkl. Codex-Modelle) — fertig & geprüft:**
  - `spiel/regeln/notfall.gd`: Kausale Ursachenermittlung — `"sturm"` wird zuerst geprüft (inkl. umgestürzter Leitungen `l.st == "aus"`), danach Netzengpass (`"engpass"`), `"flaute"` nur noch bei echtem Windmangel ohne Sturm, wenn Windkraftwerke tatsächlich für die Lücke fehlen.
  - `spiel/regeln/notfall.gd` & `spiel/regeln/ablauf.gd`: Nach einem Sturm bleibt die Ursache `"sturm"` und die erste Entscheidung gilt über Mitternacht weiter (`sturm_notfall_fortsetzen`), solange dieselbe Leitung noch nicht wieder steht (kein zweiter Notfall mit `"engpass"`).
  - `spiel/regeln/ablauf.gd`: `warn_nah` (und `warn`) werden in Regelwerk 2 im ersten Jahr (`sm < 12`) nicht mehr ausgelöst, erst ab Jahr 2.
  - `spiel/regeln/daten.gd` & `spiel/regeln/handel.gd`: Spielradien `r` für `netz` (`2.5`), `netz_m` (`3.5`) und `netz_g` (`4.6`) aus den Modellen übernommen; Startplatz-Platzierung (`netz_start`) und `res://modelle/pruefe_modelle.gd` (**176 Modelle, 269 Varianten, 15 Seilsätze, 52 Symbole, 0 Fehler**) geprüft.
  - 3 neue Prüfungen in `spiel/tests/pruefe.gd` (**113 OK, 0 Fehler**), `pruefe_stil.gd` (**61 Dateien, 0 Verstöße**), Import & Start ohne Fenster fehlerfrei.

## Runde 5 – Offen
- Nichts (alle Abschnitte 1–7 und das Abschluss-Balancing von Runde 5 sind fertig, geprüft und gemeldet).

## Runde 4 – Fertig
- **Abschnitt 1 (Ruhige Monatsrechnung, `geld_lage`, `guv`, `vermoegen`):**
  - `spiel/regeln/finanzlage.gd`: Mehr-Tages-Mix (Flau / Normal / Windig + gezeigter Tag) und weicher saisonaler Jahresverlauf in Regelwerk 2 (`daten.gd`); Sturm-Ausfall zählt exakt 1 Tag (`1/30`) statt 30 Tage. Geprüft über kleines, mittleres und großes Netz (max. Abweichung vom 6-Monats-Umfeld: 19,3 % / 15,6 % / 11,3 %, alle ≤ 20 %).
  - `Regeln.geld_lage(s)` (`{erwartet, schnitt_12, letzter, gruende: [{schluessel, betrag}]}` — garantiert mindestens einen Grund bei jeder >10-%-Abweichung), `Regeln.guv(s, monate)` (`{einnahmen, ausgaben, ergebnis}` für 1 oder 12 Monate) und `Regeln.vermoegen(s)` (`{anlagen, kasse, schulden, eigenkapital}`) exakt nach `docs/auftraege/runde4-absprache.md`.
  - Neue Schlüssel (`geld.grund.*`, `guv.*`) in `spiel/regeln/TEXTSCHLUESSEL.md` dokumentiert.

- **Abschnitt 2 (Weniger Anfragen, mehr Zeit, `auftraege`):**
  - `spiel/regeln/auftraege.gd`: `Regeln.auftraege(s) -> Array[Dictionary]` (`{id, art, ort, k, name, status, fortschritt, ziel, bis, belohnung, folge}`), `Regeln.nimm_an(s, id)` und `Regeln.lehne_ab(s, id)` exakt nach `docs/auftraege/runde4-absprache.md`.
  - Ruhigeres Tempo in Regelwerk 2: höchstens eine neue Anfrage alle 6 Monate (Normal), nie mehr als 3 offene Aufträge; Bauplatz-Frist 12 Monate, Anschluss-Frist 24 Monate, Bürgermeister-Wünsche 3–5 Jahre (36–48 Monate) mit guten Belohnungen (600–850 Tsd. €) und erreichbaren Zielen; Kunden neu gekaufter Felder melden sich nacheinander im 4-Monats-Takt; Ablehnen ist kostenlos, Folgen entstehen erst nach Annahme.

- **Abschnitt 3 (Ökostrom zuteilen):**
  - `spiel/regeln/oekostrom.gd`: `Regeln.setze_tarif(s, ort_id, tarif)` (`"normal"` / `"gruen"`, Feld `o.tarif`) und `Regeln.gruenstrom(s)` (`{erzeugt, vergeben, uebrig, orte: {id: {anteil, bekommt, braucht, tarif}}}` in MWh/Monat) exakt nach `docs/auftraege/runde4-absprache.md`.
  - Herkunftsnachweise ohne Doppelzählung: erst `"gruen"`-Orte aus dem erneuerbaren Monatstopf, Rest anteilig an `"normal"`-Orte. +8 % Tarifaufschlag bei voller Deckung (≥ 95 %), bei Unterdeckung entfällt der Aufschlag, −5 % Zufriedenheitsabzug und −2 Ansehen/Monat. Rollierendes 12-Monats-Mittel je Ort (`o.gruen_hist`) steuert Bürgermeister-Wünsche „55 % Ökostrom“.

- **Abschnitt 4 (Leitungen aufräumen: Abzweigen, Umwandeln, kompakter Abstand, immer Abreißen):**
  - `spiel/regeln/abzweig.gd`: `Regeln.plane_abzweig(s, leitung_id, x, z, nach)`, `Regeln.baue_abzweig(s, leitung_id, x, z, nach)` (teilt bestehende Leitung sauber und setzt Bauwerksart `abzw`), `Regeln.darf_umwandeln(s, ort_id, ziel)` und `Regeln.wandle_um(s, ort_id, ziel)` (`abzw` → `sp`/`uw`/`uw3`, `sp` → `uw`/`uw3`, `uw` → `uw3`, alle Leitungen bleiben dran).
  - Kompakterer Abstand für Umspannwerke und Schaltpunkte in R2 (0,70× statt 0,94×), damit sie auch bei wenig Platz passen.
  - Abreißen (`reisse_ab`, `nimm_zurueck`) geht in R2 immer (auch im Bau/Umbau und mit Leitungen dran): im selben Monat 100 % Erstattung, danach anteilig nach verbleibender Bauzeit.

- **Abschnitt 5 (Ruhigerer Anfang):**
  - Erstes Jahr (`m < 12`) in Regelwerk 2 spielt auf dem Startfeld (`alt` mit Altdorf, Mühlbach, Sägewerk, eigenem Windpark und erster Anfrage); `Regeln.darf_feld` sperrt das zweite Feld sichtbar mit `grund.feld_erstes_jahr|<monate>`.
  - Nach jedem weiteren Feldkauf gilt ein Feldkauf-Abstand (`letzter_feldkauf`: 8 Mon. Entspannt, 10 Mon. Normal, 12 Mon. Hart), sichtbar über `grund.feld_abstand|<monate>`. Alte Spielstände ohne `letzter_feldkauf` und Regelwerk 1 bleiben unverändert.

- **Abschnitt 6 (Echter Projektkredit beim Bauen):**
  - `Regeln.projektangebot(s, k, x, z)` (`{moeglich, grund, eigenanteil, betrag, zins, laufzeit, rate, ertrag, deckung}`) und `Regeln.baue(s, k, x, z, {"bezahlen": "kasse" | "projekt"})` exakt nach `docs/auftraege/runde4-absprache.md`.
  - Eigenanteil 25–35 % zzgl. 2 % Abschlussgebühr, 60 Monate Laufzeit, Zins leicht über A-Bankkredit (9,5 % vs. 8,5 %), +1 Monat Bauzeit. Deckungsprüfung (DSCR ≥ 1,30): Wasser (75 % LTV) und Gas mit Liefervertrag (75 %) erhalten deutlich mehr als Gas ohne Vertrag (53 %) oder Wind ohne Vertrag (65 %); zu schwache Standorte werden mit `grund.deckung_zu_niedrig` abgelehnt.
  - Echte Non-Recourse-Haftung: Trägt sich das Kraftwerk 6 Monate lang nicht, verwertet die Bank das Kraftwerk (`projekt_verwertet`) ohne Belastung der Firmenkasse. Alte Projektkredite laufen nach alten Regeln weiter.

- **Abschnitt 7 (Baufirmen mit Charakter, Namen & Ruf):**
  - `spiel/regeln/baufirmen.gd`: `Regeln.baufirmen(s)` liefert alle R3-Felder sowie `firma`, `wappen`, `spezialgebiet`, `staerken`, `schwaechen`, `ruf`, `auftraege` und `rabatt` exakt nach `docs/auftraege/runde4-absprache.md`.
  - Vier erfundene, im Netz auf Kollisionsfreiheit geprüfte Firmennamen: `firma_1` **Kempfer & Söhne Netzbau** (früh ohne Skill verfügbar, pünktlich, −15 % bei Leitungen, 1 Baustelle gleichzeitig), `firma_2`/`rundum` **Hagenberg Kraftwerksbau** (12 Mon. Festpreis, ohne eigenen Trupp, −10 % bei Großkraftwerken), `firma_3`/`projekt` **Briesental Wind & Solar** (1 Mon. schneller bei Erneuerbaren, lehnt Gas/Kohle/Öl mit `grund.baufirma_kein_fossil` ab), `firma_4`/`billig` **Billig-Bau Zwickler** (−16 %, 30 % Risiko für Verzug/Nachforderung).
  - Ruf (`0–100`) steigt bei pünktlich abgeschlossenen Baustellen (+3) und fällt bei Verzug/Nachforderung (−8); Stammkunden-Rabatt (−5 % ab 3, −10 % ab 8 abgeschlossenen Aufträgen).

- **Abschnitt 8 (Spannweite, Fähigkeits-Sätze, Meilensteine/Kundennamen, Menü-Wünsche):**
  - `Regeln.spannweite(s)` (`spiel/regeln/bilanz.gd`): liefert `{erzeugung: {sicher, schnitt, hoechst}, verbrauch: {mindest, schnitt, hoechst}, orte: [{id, art, mindest, schnitt, hoechst}]}` exakt nach `docs/auftraege/runde4-absprache.md`; `erzeugung.sicher` schließt Speicher aus und stimmt damit sauber mit `lage_schlimmste().gesichert` überein.
  - Alle 58 Fähigkeiten in `spiel/regeln/entwicklung.gd` tragen einen zweiten, einfachen Erklärsatz (`wirkung`, u. a. `smartgrid` / Laststeuerung), zusätzlich vollständig unter `skill.<id>.wirkung` in `spiel/regeln/TEXTSCHLUESSEL.md` dokumentiert.
  - `Regeln.meilensteine(s)` / `ziele_pruefen` filtern kartenabhängig (`min_felder <= feld_anzahl`), sodass unerreichbare Meilensteine (`f7`, `f12`) auf der 5-Felder-Karte Buchtal nicht mehr erscheinen. `name_fuer` und `anfrage_erzeugen` schließen doppelte Orts- und Kundennamen auch nach Abriss aus.
  - Alle Menü-Wünsche aus `docs/status/welt.md` geprüft und erfüllt (`MenueWelt`, 860 px Spielständeliste + `expand_mode` + formatiertes Geld/Kartenname, Standard `"randlos"`, `Stil.thema()` / `Stil.groesse` / `Stil.passe_an()` / `Stil.bewegt`; `pruefe_stil.gd`: 54 Dateien, 0 Verstöße).

- **Abschluss (Balancing mit beiden Spielern, Alte Spielstände, Doku & CI):**
  - `spiel/tests/spieler.gd` erweitert: Beide Spielstile (`standard` und `mensch`) nutzen aktiv **Abzweige** (`baue_abzweig`), **Ökostrom** (`setze_tarif`), **Aufträge** (`auftraege`/`nimm_an`) und **Projektkredite** (`baue(..., {"bezahlen": "projekt"})`). Zudem Thread-sichere Hauptthread-Caches in `finanzlage.gd`/`bilanz.gd`, spannungsgebundener `abzw`-Knoten (`o.v`) und schneller AABB-Vorfilter in `trasse.gd`.
  - **6 × 20 Partien × 96 Monate** auf `buchtal` für alle 3 Schwierigkeiten und beide Spieler ehrlich in `docs/status/balancing.md` dokumentiert (`Hart` nachkalibriert für das ruhigere Tempo von Runde 4):
    - **Entspannt:** `0/20` (`standard` & `mensch`) Pleiten, `12/20` bzw. `20/20` Meerfeld, 37 / 36 Ausbauten, R4-Nutzung: 66/80 Abzweige, 683/699 Ökostrom, 423/511 Aufträge, 113/144 Projektkredite.
    - **Normal:** `1/20` (`standard`) & `0/20` (`mensch`) Pleiten, Max. Median-Kasse **6.519** bzw. **4.699 Tsd. €** (klar unter 15.000 Tsd. €), **Pt J2 = 6,0 / 6,0**, Gewinn J2 = 198 / 175 Tsd. €/M, kein Zweig vor Jahr 6 fertig (`-1`), Jahr 1 komplett auf Startfeld (`1,00` Feld).
    - **Hart:** `7/20` (`standard`) & `12/20` (`mensch`) Pleiten, Max. Median-Kasse 2.736 / 1.865 Tsd. €, fordernd aber gewinnbar.
    - **Rohstoffverkauf-Test:** +37,9 Tsd. €/Monat (klar unter Stromversorgung).
  - `spiel/regeln/REGELWERK2.md` und `spiel/regeln/TEXTSCHLUESSEL.md` vollständig für Runde 4 aktualisiert.

## Runde 4 – Offen
- Nichts (alle Abschnitte 1–8 und Abschluss-Balancing von Runde 4 sind fertig, geprüft und gemeldet).

## Runde 3 – Fertig
- **Abschnitt 1 (Fehler):**
  - `darf_reparieren` und `repariere` akzeptieren Leitungen in `s.hit.ids` sofort im Sturmmonat; Reparatur startet direkt und schließt zum nächsten Monatswechsel ab.
  - Leitungsführung in `spiel/regeln/trasse.gd`: `plane_leitung` / `baue_leitung` umgehen Gebäude mit bis zu 3 Knickpunkten (`l.weg`), Umweg zählt bei Länge/Kosten/Bauzeit mit; alte Leitungen ohne `weg` bleiben gerade. `darf_bauen` sperrt eigene Bauten und neue Anfragen auf/unter bestehenden Trassen (`grund.auf_leitung`).
  - `Regeln.darf_leitung` / `plane_leitung` liefern `grund.leitung_umgestuerzt` (samt `umgestuerzt_id`) bei doppelter Leitung neben umgestürzter.
- **Abschnitt 2 & 3 (Entwicklungstempo, Geld & menschlicher Testspieler):**
  - Meilenstein-Tempo gedrosselt (`licht` ohne Punkt, gestaffelte Ziele für ~5–6 Punkte nach Jahr 2 und ~3/Jahr danach).
  - Spätere Fähigkeiten teurer (2–4 Punkte) und mit echten Erfahrungsbedingungen (`wind_monate`, `solar_monate`, `gas_monate`, `bat_monate`, `monat`, `sturm_schaden >= 2` für `sturm` auf Ebene 2 mit 2 Punkten). Kein Zweig vor Jahr 6 fertig.
  - Ausbau am Standort deutlich attraktiver (`(c_neu - c_alt) * 1.04`, 1–2 Monate schneller als Neubau).
  - Zweiter Testspieler `--stil=mensch` in `spiel/tests/spieler.gd` (frühe Windparks mit Kredit, schnelle Feldkäufe, Pt- und Gewinn/KW-Auswertung).
- **Abschnitt 4 (Rohstoffe, Vorkommen, neue Bauwerke & Rohstoffhandel):**
  - Feste Vorkommen je Karte in `spiel/regeln/vorkommen_buchtal.json` (`braunkohle` im Kesselrevier, `steinkohle` in Kesselrevier/Hochtal, `gas` in Altdorf/Kesselrevier/Bucht, `oel` an Küste/Bucht, `waerme` im Hochtal), abfragbar über `RegelnLand.vorkommen(x, z)` / `Regeln.vorkommen(x, z)`.
  - Alle 11 neuen Bauwerke samt Größen in `RegelnDaten.ARTEN`: `bio`, `bio_m`, `geo`, `geo_g`, `oel`, `oel_g`, `psw`, `tagebau`, `bergwerk`, `gasfeld`, `bohrinsel`, `kohlehafen`, `lager_k`, `lager_g`, freigeschaltet über den erweiterten Skilltree (58 Knoten).
  - Rohstoff-Logik in `spiel/regeln/rohstoffe.gd`: Priorität eigene Förderung → Vorrat → Einkauf, automatische Lager-Bevorratung in günstigen Monaten als Schutz für Gaskrise/teure Monate, Transportkosten nach Entfernung zwischen Förderung/Hafen und Kraftwerk, Kohlehafen (-15 % Einkauf, 0,78× Export bis 18.000 MWh/Monat), Dorfunzufriedenheit (-5 % im 20-km-Umkreis um Förderung), Anti-Arbitrage-Garantie (`verkaufspreis < einkaufspreis` immer, geprüft).
- **Abschnitt 5 (Umwelt, Grenzwerte & Szenarien):**
  - `spiel/regeln/umwelt.gd` (`Regeln.umwelt(s)`): `{co2_monat, co2_je_mwh, anteil_erneuerbar, luft, grenzwert, ziel, strafe, ansehen}` samt Verlauf in `s.hist[].umwelt` und `ausgaben.umwelt`.
  - Grenzwerte nach Schwierigkeit: Entspannt `0.0` (kein Grenzwert), Normal `0.68 -> 0.36 t/MWh` über 8 Jahre, Hart `0.48 -> 0.22 t/MWh`. Überschreitung kostet monatliche Abgabe und senkt `st.ansehen` (wirkt auf Bonität & Anschlussprämien); Förderung & Ölkraftwerke drücken Luftqualität.
  - Szenario-Daten in `spiel/regeln/szenarien.json` (`nur_erneuerbar`, `klimaziel_200`, `energieautark`), abfragbar über `Regeln.szenarien()`.
- **Abschnitt 6 (Baufirmen):**
  - `spiel/regeln/baufirmen.gd`: `Regeln.baufirmen(s)`, `Regeln.schliesse_bauvertrag(s, id)`, `Regeln.kuendige_bauvertrag(s)` mit exakt den Feldern `id, name, preisfaktor, tempo, risiko, laufzeit, text` (+ `aktiv`, `rest_monate`, `freigeschaltet`).
  - 4 Vertragsarten (`eigen`, `rundum` 12 Mon. Festpreis ohne eigenen Trupp, `projekt` je Bauwerk schneller, `billig` günstiger mit 30 % Risiko auf Verzug oder Nachforderung), freigeschaltet über `baufirmen_sk` im Zweig Bau. Durchgängig „Baufirma“, nirgends „EPC“.
- **Abschnitt 7 (Anzeige-Daten):**
  - `Regeln.lage_jetzt(s, h)` (`{bedarf, geliefert, fehlt, quellen}`), `Regeln.lage_schlimmste(s)` (`{monat, stunde, gesichert, bedarf, uebrig, quellen}`), `Regeln.stromhandel(s)` (`{angeschlossen, grenze_mw, import_mwh, export_mwh, kosten, erloes}`), `Regeln.rohstoffe(s)` und `Regeln.setze_rohstoffhandel(s, rohstoff, regel)` exakt nach `docs/auftraege/runde3-absprache.md`. Zwischenspeicher in `bilanz.gd`: ~0,06 ms je Aufruf.

- **Abschnitt 8 (Menü-Überarbeitung):**
  - Aktuelles Design-System aus `origin/agent/welt` gemergt (kühleres Grau `#393E43`, einfacher 1,5-px-Umriss, `KnopfWahl`, `Werte.SCHATTEN_MENUE` / `Werte.SCHLEIER`).
  - `spiel/menue/hauptmenue.gd`: ruhiger Verlauf links über der 3D-Welt, klarer Schriftzug (lädt automatisch Codex-Logo unter `res://modelle/menue/schriftzug.*` sobald vorhanden), klare Hierarchie (`Fortsetzen` oder `Neues Spiel` als Hauptaktion), Esc schließt offene Panels.
  - `spiel/menue/neues_spiel_panel.gd`: „Regelwerk“-Auswahl komplett entfernt (startet immer aktuell), `KnopfWahl` für Karte & Schwierigkeit, farbige Relief-Karten-Vorschau aus `Werte.*` (lädt automatisch `res://modelle/menue/karte_buchtal.png` sobald von Codex vorhanden).
  - `spiel/menue/pausemenue.gd`: Schleier-Hintergrund (`Werte.SCHLEIER`), Klick außerhalb schließt das Menü.
  - `spiel/menue/menue_texte_standard.json`: alle Texte kurz und sachlich nach `docs/DESIGN.md`. `pruefe_stil.gd`: **0 Verstöße** (53 Dateien).

- **Abschnitt 9 (Abschluss-Balancing, Alte Spielstände, Doku & CI):**
  - 6 × 20 Partien × 96 Monate auf `buchtal` mit beiden Spielern (`standard` und `mensch`) über alle 3 Schwierigkeiten kalibriert und ehrlich in `docs/status/balancing.md` dokumentiert:
    - **Entspannt:** `0/20` Pleiten (`standard` & `mensch`), 20/20 bzw. 18/20 Meerfeld, 23 bzw. 5 Ausbauten.
    - **Normal:** `1/20` (`standard`) und `0/20` (`mensch`) Pleiten, Max. Median-Kasse **13.736** bzw. **10.356 Tsd. €** (beide unter 15.000 Tsd. €), **Pt J2 = 6,0 / 5,0**, Gewinn J2 = 270 / 176 Tsd. €/M (~7–12 Monatsgewinne je Kraftwerk), kein Zweig vor Jahr 6 fertig (`-1`), 13 Ausbauten.
    - **Hart:** `11/20` Pleiten (`standard`, Ziel 8–14) und `18/20` (`mensch`, aggressiver Kreditstart wird bestraft).
    - **Reiner Rohstoffverkauf:** +32,4 Tsd. €/Monat (klar unter Stromversorgung), 0 Arbitrage-Fälle.
  - Alte Spielstände ohne R3-Felder (`weg`, `vorrat`, `roh_regel`, `baufirma`, `px.oel`, `st.ansehen`, `st.wind_monate`) laufen fehlerfrei (`pruefe.gd`: 88 OK, 0 Fehler; R1 `Verlauf 77` & `231` = 0,000000 Abweichung).
  - `spiel/regeln/REGELWERK2.md` und `spiel/regeln/TEXTSCHLUESSEL.md` vollständig aktualisiert.

## Runde 3 – Offen
- Nichts (alle Abschnitte 1–9 von Runde 3 sind fertig, geprüft und gemeldet).

## Nicht getestet
- Visuelle Darstellung des Hauptmenüs mit späteren Codex-Grafiken (`res://modelle/menue/schriftzug.*` und `karte_buchtal.png`), da diese im Branch `agent/modelle` noch nicht vorliegen (automatischer Fallback mit Design-System-Schriftzug und Relief-Vorschau ist headless geprüft).

## Fertig (Runde 1 & 2)
- **Runde 1 (Schritte 1–10):** Alle Regeln 1:1 zum Web-Prototyp, 48 Prüfungen (0 Abweichungen), `heute` ~26 ms, `bilanz`/`vorschau` ~0,1 ms.
- **Runde 2 – Teil A (`21313a4`):** `pruefen.yml` (grün) und `windows.yml` (grün, Artefakt `Gridmaster-Windows`).
- **Runde 2 – B0–B7 (`84fa7d0` bis `a605220`):** Entwurf (`docs/status/entwurf-regelwerk2.md`), 14 Kraftwerksgrößen & Ausbauen, Inflation & CO₂-Preis, Alterung & Modernisieren, 44-Knoten-Skilltree + 27 R2-Meilensteine, 4 Finanzierungsarten + Bonität A–E + Sondertilgung, Preis-/Ertragsverlauf (`ertrag`), Sturmvorsorge (`sturm_vorlauf`, `gefaehrdet`, Verstärkung, Bereitschaft).
- **Runde 2 – Teil C (`a93b900`, Stil-Integration `9d0922c`):**
  - Komplettes `spiel/menue/` (`hauptmenue.tscn/gd`, `neues_spiel_panel.gd`, `spielstaende.gd/panel`, `optionen.gd/panel`, `pausemenue.tscn/gd`, `uebergabe.gd`, `MENUE.md`, `menue_texte.gd` + `menue_texte_standard.json`).
  - `origin/agent/welt` gemergt, `Stil` (`Stil.thema()`, `Stil.groesse`, `Stil.passe_an()`, `Stil.bewegt`), `MenueWelt`, breite Spielständeliste (860 px + `expand_mode` + formatiertes Geld/Kartenname), Standard-Modus `"randlos"` und eindeutige Kundennamen/jahreszeitliches Wasser in R2 eingebaut.
  - `pruefe_stil.gd`: **0 Verstöße** across `res://ui` und `res://menue`.
- **Runde 2 – B8 & B9 (`030b2b8`):**
  - 3 Schwierigkeiten kalibriert und je **20 Spiele × 96 Monate** auf `buchtal` geprüft (`docs/status/balancing.md`):
    - **Entspannt:** `0 / 20` Pleiten (Ziel ≤ 1/20), `20/20` Meerfeld, 19 Ausbauten, 92 Modernisierungen.
    - **Normal:** `1 / 20` Pleiten (Ziel ≤ 4/20), **Max. Median-Kasse 10.131 Tsd. €** (Ziel ≤ 15.000 Tsd. € in jedem Jahr; Jahr 8: 8.677 Tsd. €), `15/20` Meerfeld, 5 Ausbauten, 115 Modernisierungen, knapp bis Median Monat 59.
    - **Hart:** `8 / 20` Pleiten (Ziel 8–14/20), Max. Median-Kasse 4.217 Tsd. €, `10/20` Meerfeld, 12 Ausbauten, 111 Modernisierungen, knapp bis Median Monat 84.
  - Strategieprüfung (Gas, Kohle, Erneuerbare) ehrlich in `docs/status/balancing.md` dokumentiert.
  - Vollständige Dokumentation in `spiel/regeln/REGELWERK2.md` und `spiel/regeln/TEXTSCHLUESSEL.md`.
- **Runde 2 – Teil D (Eigene Ideen):** 3 einzeln abschaltbare Mechaniken in `spiel/regeln/ideen.gd` + `spiel/daten/ideen.json`, alle in `pruefe.gd` sowohl aktiviert als auch deaktiviert geprüft (76 OK, 0 Fehler).

## 💡 Eigene Ideen
Jede Idee ist einzeln über `spiel/daten/ideen.json` abschaltbar (`false` schaltet sie komplett aus, getestet) und greift nur in Regelwerk 2 ohne Veränderung des Zufallsstroms (`s["rs"]`). Leon entscheidet, was bleibt:
- **3-Monats-Wetterbericht** (`wetterbericht`, `Regeln.wetterbericht(s)`): Liefert eine 3-Monats-Vorschau (Wind-/Sonnentendenz, Hinweis auf Sturm/Flaute/Hitze, abnehmende Treffsicherheit 90 % / 72 % / 55 %), berechnet auf einer Kopie von `s["rs"]`. **Grund:** Spieler können Brennstoffverträge, Batteriespeicher und Sturmvorsorge vorausschauend planen, statt blind überrascht zu werden.
- **Großkunden-Lieferverträge** (`grosskunden_vertraege`, `Regeln.grosskunden_angebote(s)` / `schliesse_grosskunden_vertrag(s, id)`): Angeschlossene Großkunden ab 4 MW können optional einen 12-Monats-Vertrag abschließen (**+12 % Kundenpreis**, dafür **doppelte Ausfallstrafe** bei Unterversorgung). **Grund:** Belohnt echte Netz-Redundanz (Ringleitungen, verstärkte Masten, Reservekraftwerke) mit einer klaren Risiko-Ertrags-Abwägung.
- **Bürgermeister mit Wünschen** (`buergermeister_wuensche`, `Regeln.buergermeister_wunsch(s)`): Einmal im Jahr meldet eine angeschlossene Gemeinde einen konkreten Wunsch (6 Monate ohne Ausfall, 55 % Erneuerbare oder verstärkte Zuleitung) mit 450–600 Tsd. € Prämie bei Erfüllung und ohne Strafe bei Ignorieren. **Grund:** Bringt greifbare Nahziele zwischen den großen Meilensteinen ins Spiel und macht die Orte lebendiger.
- **P90-Projektkredit für Wind & Solar** (`projektkredit_p90`, in `Regeln.projektangebot(s, k, x, z)`): Banken bemessen die Kredithöhe bei Wind- und Solarparks nach dem P90-Ertrag („schwaches Jahr“, `ertrag_schwach`) statt nach dem Mittelwert (`ertrag_normal`). **Grund:** Macht Wetterrisiko im Finanzierungsangebot realistisch und spürbar, ohne die Hauptleiste zu überladen.
- **Runde-6-Schalter in `spiel/daten/ideen.json` (alle abschaltbar gemäß `runde6-absprache.md`):** `vorsorge` (automatische Notfall-Vorsorge), `abschaltvertrag` (große Betriebe −12 % Preis, bis 4×/Jahr straffrei abschaltbar), `doppel_stromkreis` (`l.sys = 2` auf denselben Masten), `erdkabel` (`l.kabel = 1`, 20 kV bis 15 km, sturmsicher), `entlastung` (durchgerechnete Entlastungsvorschläge für volle Leitungen) und `planungsmodus` (`s.plan` mit automatischem Rückbau erst nach Fertigstellung aller Neubauten).

## Offen
- Nichts (alle Abschnitte 1–6 von Runde 7 sind abgeschlossen, geprüft und gepusht).

## Selbst entschieden
- **Runde 7:**
  - `nordland12.json`: Späte Gebietspreise (`kohle 2400`, `hoch 3200`, `bucht 3500`, `stadt 3600` mit `ruhe: 3`, `becken 4600` mit `mw: 48`) an die progressive Gewinnsteuer und das 20-Jahres-Tempo angepasst, damit die zweite Kartenhälfte in Jahr 9–20 erschließbar bleibt.
  - Sommerfüllung in `rohstoffe.gd` streckt die fehlende Menge gleichmäßig über die Restmonate des Fensters (max. 35 % Kapazität/Monat) und pausiert spekulatives Vorfüllen unter `−400 Tsd. €` Kasse; nicht abgerufene Liefervertragsmengen kosten 15 % Bereitschaftsgebühr statt 100 % Totalverlust.
  - Insolvenzgrenze `RegelnR2.pleite_grenze(s)` skaliert auf Entspannt/Normal sanft mit dem Anlagenwert (`22 %` bzw. `14 %`), während `Hart` fest bei `−1.500 Tsd. €` bleibt; Sturmreparaturen (`darf_reparieren`) sind in R2 aus dem Dispo-Rahmen bezahlbar.
  - Reserve-Umlage auf Normal zweistufig gestaffelt (6–16 MW mild, > 16 MW steil, Deckel 340 Tsd. €/Mon.) und ab Jahr 13 sanfte Inflations-Abflachung (`× 0,45` Bau/Unterhalt, `× 0,50` CO₂), damit 20-Jahres-Partien auf Nordland spielbar bleiben.
  - Spielprotokoll (`spiel/regeln/protokoll.gd`) als einzeln abschaltbare Idee (`"spielprotokoll": true` in `spiel/daten/ideen.json`) umgesetzt.
- **Runde 6:**
  - `buchtal2.json`: 5 Wasserstellen entlang des Bergflusses im Hochtal (`ws1`–`ws5`: 3× `wasser`, 1× `wasser_m`, 1× `wasser_g`, `winkel = atan2(dx, dz)` stromabwärts passend zu `spiel/welt/land.gd`); `nordland.json` analog auf `R = 50` mit 4 Wasserstellen im Hochgebirge.
  - Flächenparks (`windpark`, `solarpark`, `seepark`, `tagebau`): Sechseck-Raster `2,5 km` mit axialer ID `"q,r"`, Pacht je Zelle/Monat (`2,2` / `1,4` / `4,5` / `3,0` Tsd. €), Anlagengröße & Zellengrenze steigen mit `_m`/`_g`-Entwicklungsstufen; Modernisierung führt automatisch Repowering auf aktuelle Anlagenleistung aus.
  - Vorsorge-Buchung (`RegelnNotfall.buche_automatisch`): automatische Vorsorge-Entscheidungen werden erst bei `monat_weiter` in `s["cash"]` gebucht, damit die Hintergrund-Thread-Prüfung aus `spiel/welt/spiel.gd` auf einer Kopie keine Doppelbuchung erzeugt.
  - Reserve-Gewinnbremse (`RegelnR2.reserve_abgabe`): greift ab Monat 12 nach 2 Übergangsmonaten bei > 2,5 MW Defizit (`7 / 11 / 16` Tsd. €/MW/Monat je Schwierigkeit, max. `1,8×` Dauerfaktor) und halbiert sich während aktivem Neubau regelbarer Kraftwerke oder Speicher, damit Spieler sich bei rechtzeitiger Reaktion fangen können.
  - Ökostrom-Jahresgrenze (`RegelnOekostrom`): `setze_tarif` erlaubt 5 % Toleranz gegenüber dem erwarteten Jahresbedarf (`frei_jahr >= bedarf_jahr * 0,95`); nachträgliche Unterdeckung durch Wachstum/Alterung kostet 4–6 Ansehenspunkte und 8 % Malus.
  - Spielstand-Version in `spiel/menue/spielstaende.gd` auf `VERSION = 3` erhöht; ältere Stände zeigen „Aus einer älteren Version“ und bieten nur noch „Löschen“.
- Kraftwerks-Nennlebensdauer (`leben`) für Regelwerk 2 in Runde 6 auf realistische 15 / 20 / 25 / 30 Jahre (180 / 240 / 300 / 360 Monate) angehoben; nur `alt` bleibt bei 72 Monaten.
- Einheitliche progressive Unternehmenssteuer in Regelwerk 2 (identisch auf allen Schwierigkeiten, ab 120 Tsd. €/Monat Gewinn: 35 % / 72 % / 88 %), damit `Normal` über 13 Jahre spannend bleibt, ohne frühes Wachstum abzuwürgen.
- Alle sichtbaren Menü-Texte liegen in `spiel/menue/menue_texte_standard.json` und werden vorrangig aus `spiel/daten/texte.json` überschrieben.
- `MenueUebergabe` arbeitet statisch ohne Pflicht-Autoload in `project.godot`.

## Wünsche an andere
- Bereich Welt (`spiel/daten/texte.json`): Die neuen Runde-6-Textschlüssel aus `spiel/regeln/TEXTSCHLUESSEL.md` (`grund.nur_wasserstelle`, `grund.wasserstelle_belegt`, `grund.park_*`, `grund.nicht_abschaltbar`, `grund.kabel_*`, `grund.schon_zwei_systeme`, `grund.umbau_laeuft`, `grund.plan_leer`, `grund.oekostrom_nicht_genug`, `entlastung.*`, `ereignis.alter_hinweis`, `ereignis.mod_*`, `ereignis.mangel_warnung`, `ereignis.plan_abriss`, `ereignis.oekostrom_knapp`, `ereignis.reserve_knapp`, `guv.reserve`, `geld.grund.reserve`) übernehmen.
- Bereich Welt (`spiel/welt/spiel.gd`): Nach Merge von `agent/regeln` können `Regeln.wasserstellen(s)`, `Regeln.parkzellen/park_vorschau/lege_park_an/erweitere_park/baue_anlagen`, `Regeln.setze_vorsorge/mangel/abschaltvertrag`, `Regeln.altern/plane_modernisierung`, `Regeln.zweites_system/entlastung/netzansicht/plan_*`, `Regeln.strom_jetzt(...).moeglich` und `Regeln.setze_gruppen/gruppenbild` direkt angebunden werden.

## Nicht getestet
- Grafische Darstellung und interaktive Bedienung von `spiel/menue/` (inkl. neuer Einführung-Wahl, Aiden-Optionen, Protokoll-Knopf, Nordland-Firmenname und -Kartenbild) sowie der 3D-Welt auf einem echten Bildschirm (geprüft wurden Headless `--import`, `--quit-after 5`, `pruefe.gd`, `pruefe_modelle.gd`, `pruefe_stil.gd`, `pruefe_begleiter.gd`, Windows-CI-Start `Gridmaster.exe --headless --quit-after 3` samt Prüfung auf `nordland12` & `Schon erklärt` und die 13-/20-Jahres-Balancing-Läufe mit `spieler.gd`).
- `nordland12` auf den Schwierigkeiten `Entspannt` und `Hart` (auf `nordland12` wurden alle drei Spielstile auf `Normal` über 20 Jahre geprüft).

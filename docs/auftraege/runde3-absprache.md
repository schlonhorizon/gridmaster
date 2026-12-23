# Runde 3: Gemeinsame Absprache

Damit alle drei gleichzeitig arbeiten können, sind Namen und Felder hier festgelegt. Wer etwas noch nicht hat, benutzt eine Übergangslösung und liest später nach. Alles gilt nur für Regelwerk 2. Alte Spielstände laden weiter, fehlende Felder bekommen Standardwerte.

## Neue Bauwerke
| Schlüssel | Name | Kategorie | Wo | Wozu |
|---|---|---|---|---|
| `bio` | Biogasanlage | Kraftwerke | überall, gern beim Dorf | klein, erneuerbar, liefert immer |
| `geo` | Geothermie | Kraftwerke | nur auf Vorkommen `waerme` | erneuerbar, liefert immer, teuer |
| `oel` | Ölkraftwerk | Kraftwerke | überall | billig gebaut, teuer im Betrieb, schmutzig, für Notfälle |
| `psw` | Pumpspeicher | Speicher | Hochtal | großer Speicher |
| `tagebau` | Tagebau | Rohstoffe | Vorkommen `braunkohle` | fördert Braunkohle |
| `bergwerk` | Bergwerk | Rohstoffe | Vorkommen `steinkohle` | fördert Steinkohle |
| `gasfeld` | Gasförderung | Rohstoffe | Vorkommen `gas` | fördert Erdgas |
| `bohrinsel` | Bohrinsel | Rohstoffe | Meer, Vorkommen `gas` oder `oel` | fördert Gas oder Öl |
| `kohlehafen` | Kohlehafen | Rohstoffe | Küste | Kohle günstiger einkaufen und ins Ausland verkaufen |
| `lager_k` | Kohlelager | Rohstoffe | überall | Vorrat für teure Monate |
| `lager_g` | Gasspeicher | Rohstoffe | überall | Vorrat, schützt in der Gaskrise |

Größen wie bisher mit `_m` und `_g`. Modellschlüssel gleich Bauwerkschlüssel.

## Neue Felder und Funktionen (Regeln liefern, Welt zeigt)
- `RegelnLand.vorkommen(x, z) -> Dictionary`: `{"braunkohle": 0..1, "steinkohle": 0..1, "gas": 0..1, "oel": 0..1, "waerme": 0..1}`, fest je Karte
- `l.weg`: Knickpunkte einer Leitung `[[x, z], …]`. Fehlt das Feld, verläuft sie gerade. `Regeln.plane_leitung` liefert dasselbe Feld für die Vorschau.
- `Regeln.lage_jetzt(s, h)`: `{bedarf, geliefert, fehlt, quellen}`
- `Regeln.lage_schlimmste(s)`: `{monat, stunde, gesichert, bedarf, uebrig, quellen}`
- `Regeln.umwelt(s)`: `{co2_monat, co2_je_mwh, anteil_erneuerbar, luft, grenzwert, ziel}` samt Verlauf in `s.hist`
- `Regeln.rohstoffe(s)`: je Rohstoff `{foerderung, verbrauch, vorrat, reicht_monate, preis, einkauf, verkauf, verkaufspreis, regel}`
- `Regeln.setze_rohstoffhandel(s, rohstoff, regel)` mit `regel` = `"nichts"`, `"ueberschuss"` oder `"alles"`
- `Regeln.stromhandel(s)`: `{angeschlossen, grenze_mw, import_mwh, export_mwh, kosten, erloes}` für den letzten Monat
- `Regeln.baufirmen(s)`: Angebote mit `id, name, preisfaktor, tempo, risiko, laufzeit, text`; dazu `schliesse_bauvertrag(s, id)`, `kuendige_bauvertrag(s)`
- `darf_reparieren` und `repariere` gelten auch für Leitungen in `s.hit`

## Modelle, die es noch braucht
Alle Größen (`wind_m` … `off_g`), alle neuen Bauwerke, `leitung_20`, `leitung_110`, `leitung_380` als kleine Musterstücke fürs Baumenü, `mast_liegt_mv`, `mast_liegt_hv`, `mast_liegt_ehv` und `seil_liegt`, `bauplatz` (Markierung für neue Anfragen).

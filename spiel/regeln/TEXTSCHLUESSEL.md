# Textschlüssel aus `Regeln`

Format: `schluessel` oder `schluessel|wert1|wert2|...` (Vor dem ersten `|` steht der Schlüssel für `spiel/daten/texte.json`, danach die Werte zum Einsetzen).

## Bauen (`darf_bauen`)

| Schlüssel | Parameter | Referenztext (Web-Prototyp) |
|---|---|---|
| `grund.feld_fremd` | – | Das Feld gehört dir noch nicht |
| `grund.nur_meer` | – | Nur im Meer |
| `grund.nur_fluss` | – | Nur direkt am Fluss |
| `grund.nur_fluss_berg` | – | Nur am Fluss in den Bergen oder im Kessel |
| `grund.nicht_wasser` | – | Nicht im Wasser |
| `grund.zu_nah_fluss` | – | Zu nah am Fluss |
| `grund.nur_kohle` | – | Nur im Kohlerevier |
| `grund.braucht_wasser` | – | Braucht Fluss oder Küste in der Nähe |
| `grund.zu_nah` | `name` | Zu nah an {0} |
| `grund.reserviert` | `name` | Reserviert für {0} |

## Leitungen (`plane_leitung`)

| Schlüssel | Parameter | Referenztext (Web-Prototyp) |
|---|---|---|
| `grund.anderer_ort` | – | Zieh auf einen anderen Ort |
| `grund.feld_fremd` | – | Das Feld gehört dir noch nicht |
| `grund.spannung_ungleich` | – | Unterschiedliche Spannung: Dazwischen gehört ein Umspannwerk |
| `grund.braucht_hv` | – | Dafür brauchst du „380 kV“ aus dem Firmenplan |
| `grund.zu_weit` | `spannung`, `max_km`, `dist_km` | Zu weit: {0} reicht {1} km, das sind {2} |
| `grund.max_leitungen` | – | Mehr als zwei Leitungen passen hier nicht |

## Zahlung & Reparatur (`darf_zahlen`, `darf_reparieren`)

| Schlüssel | Parameter | Referenztext (Web-Prototyp) |
|---|---|---|
| `grund.spiel_beendet` | – | Spiel beendet |
| `grund.kein_geld` | `betrag` | Dir fehlen {0} Tsd. € |
| `grund.reparatur_laeuft` | – | Reparatur läuft |

## Felder (`darf_feld`)

| Schlüssel | Parameter | Referenztext (Web-Prototyp) |
|---|---|---|
| `grund.feld_eigen` | – | Gehört dir |
| `grund.kein_nachbar` | – | Grenzt noch nicht an dein Gebiet |
| `grund.bedingung_offen` | – | Bedingung noch nicht erfüllt |
| `grund.feld_erstes_jahr` | `monate` | Zweites Feld erst ab Jahr 2 (noch {0} Mon.) |
| `grund.feld_abstand` | `monate` | Nächstes Feld erst in {0} Monaten verfügbar |

## Firma (`darf_lernen`)

| Schlüssel | Parameter | Referenztext (Web-Prototyp) |
|---|---|---|
| `grund.schon_gelernt` | – | Schon da |
| `grund.erst_faehigkeit` | `name` | Erst „{0}“ |
| `grund.punkte_noetig` | `anzahl` | {0} Punkt(e) nötig |

## Regelwerk 2: Ausbau, Modernisieren, Entwicklung & Finanzierung

| Schlüssel | Parameter | Bedeutung |
|---|---|---|
| `grund.nur_regelwerk2` | – | Nur im Regelwerk 2 verfügbar |
| `grund.ort_nicht_bereit` | – | Anlage ist im Bau, Umbau oder defekt |
| `grund.kein_ausbau` | – | Bereits maximale Größe oder nicht ausbaubar |
| `grund.braucht_faehigkeit` | `skill_id` | Benötigte Entwicklung noch nicht freigeschaltet |
| `grund.spannung_passt_nicht` | – | Bestehende Leitung passt nicht zur neuen Spannungsebene |
| `grund.nicht_modernisierbar` | – | Nur eigene Kraftwerke und Speicher lassen sich modernisieren |
| `grund.max_modernisiert` | – | Schon zweimal modernisiert – Neubau oder Ausbau nötig |
| `grund.noch_neu` | – | Anlage ist noch zu neu zum Modernisieren |
| `grund.unbekannte_faehigkeit` | – | Unbekannte Entwicklung |
| `grund.bedingung_skill` | `art`, optional `wert` | Erfahrungsbedingung noch nicht erfüllt (`sturm_erlebt`, `alter_ort`, `co2_hoch`, `mw`, `feld_typ`) |
| `grund.kredit_limit` | – | Maximale Anzahl laufender Kredite dieser Art erreicht |
| `grund.deckung_zu_niedrig` | – | Erwarteter Ertrag deckt die Kreditrate nicht (mind. 1,3× nötig) |
| `grund.ziel_fehlt` | – | Kein Kraftwerk für diesen Kredit gewählt |
| `grund.kein_kredit_ziel` | – | Nur eigene Kraftwerke oder Speicher können als Sicherheit dienen |
| `grund.bereits_verpfaendet` | – | Dieses Kraftwerk haftet bereits für einen Kredit |
| `grund.anleihe_zu_klein` | – | Firma braucht mindestens 20 MW Spitze für eine Anleihe |
| `grund.bonitaet_zu_schlecht` | – | Bonität muss mindestens C sein |
| `grund.nur_erneuerbar` | – | Förderkredite gelten nur für Erneuerbare und Speicher |
| `grund.unbekannte_finanzierung` | – | Unbekannte Finanzierungsart |
| `grund.kredit_ungueltig` | – | Kredit existiert nicht |
| `grund.leitung_nicht_bereit` | – | Leitung ist nicht betriebsbereit |
| `grund.schon_verstaerkt` | – | Leitung ist bereits sturmfest verstärkt |
| `grund.idee_aus` | – | Funktion in `spiel/daten/ideen.json` abgeschaltet |
| `grund.kein_grosskunde` | – | Kunde ist nicht am Netz oder kleiner als 4 MW |
| `grund.vertrag_laeuft` | – | Für diesen Großkunden läuft bereits ein Liefervertrag |
| `grund.auf_leitung` | – | Hier verläuft bereits eine Stromleitung |
| `grund.leitung_umgestuerzt` | – | Leitung umgestürzt – statt Neubau reparieren |
| `grund.nicht_umgestuerzt` | – | Leitung ist nicht beschädigt |
| `grund.nur_hochtal` | – | Nur im Hochtal möglich |
| `grund.nur_kueste` | – | Nur direkt an der Küste möglich |
| `grund.kein_vorkommen` | `rohstoff` | Hier liegt kein ausreichendes Vorkommen ({0}) |
| `grund.unbekannte_baufirma` | – | Unbekannter Bauvertrag |
| `grund.baufirma_kein_fossil` | – | Aktive Baufirma baut keine Gas-, Kohle- oder Ölkraftwerke |

## Runde 4: Geldlage & GuV (`geld_lage`, `guv`)

| Schlüssel | Parameter | Bedeutung |
|---|---|---|
| `geld.grund.sturm` | – | Sturmschaden |
| `geld.grund.krise` | – | Gaskrise |
| `geld.grund.flaute` | – | Dunkelflaute |
| `geld.grund.hitze` | – | Hitzewelle |
| `geld.grund.ausfall` | – | Versorgungsausfall |
| `geld.grund.brennstoff` | – | Brennstoff & CO₂ |
| `geld.grund.stromhandel` | – | Import & Export |
| `geld.grund.umwelt` | – | CO₂-Abgabe |
| `geld.grund.rohstoffe` | – | Rohstoffe & Transport |
| `geld.grund.ausbau` | – | Netz & Kraftwerke verändert |
| `geld.grund.zinsen` | – | Kreditkosten |
| `geld.grund.jahreszeit` | – | Jahreszeit |
| `geld.grund.steuer` | – | Unternehmenssteuer |
| `guv.strom` | – | Stromverkauf |
| `guv.export` | – | Stromexport |
| `guv.rohstoffe` | – | Rohstoffverkauf |
| `guv.brennstoff` | – | Brennstoff |
| `guv.co2` | – | CO₂-Abgabe |
| `guv.import` | – | Stromimport |
| `guv.ppa` | – | Fremdstrom |
| `guv.ausfall` | – | Entschädigung |
| `guv.verlust` | – | Netzverluste |
| `guv.transport` | – | Rohstofftransport |
| `guv.umwelt` | – | Umweltstrafe |
| `guv.unterhalt` | – | Unterhalt |
| `guv.zinsen` | – | Zinsen |
| `guv.tilgung` | – | Tilgung |
| `guv.steuer` | – | Steuer |

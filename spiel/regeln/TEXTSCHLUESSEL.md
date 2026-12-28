# Textschlüssel aus `Regeln`

Format: `schluessel` oder `schluessel|wert1|wert2|...` (Vor dem ersten `|` steht der Schlüssel für `spiel/daten/texte.json`, danach die Werte zum Einsetzen).

## Bauen (`darf_bauen`)

| Schlüssel | Parameter | Referenztext (Web-Prototyp) |
|---|---|---|
| `grund.feld_fremd` | – | Das Feld gehört dir noch nicht |
| `grund.nur_meer` | – | Nur im Meer |
| `grund.nur_fluss` | – | Nur direkt am Fluss |
| `grund.nur_fluss_berg` | – | Nur am Fluss in den Bergen oder im Kessel |
| `grund.nur_wasserstelle` | – | Nur an den markierten Stellen im Bergfluss |
| `grund.flaeche_nicht_zusammenhaengend` | – | Alle Zellen einer Fläche müssen zusammenhängen |
| `grund.park_zu_gross` | `max_zellen` | Höchstens {0} Zellen für diese Ausbaustufe |
| `grund.nicht_genug_zellen` | `frei` | Nur noch {0} freie Zellen im Park |
| `grund.kein_park` | – | Kein Flächenpark |
| `grund.keine_zellen` | – | Keine Zellen ausgewählt |
| `grund.ungueltige_zelle` | – | Ungültige Zelle |
| `grund.unbekannte_parkart` | – | Unbekannte Parkart |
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
| `grund.monat_vergangen` | – | Gewählter Monat liegt in der Vergangenheit |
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
| `grund.unbekannter_vertrag` | – | Unbekannter Importvertrag |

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

## Runde 4: Fähigkeits-Erklärungen (`skill.<id>.wirkung`, auch direkt im Feld `wirkung` von `Regeln.entwicklung()`)

| Schlüssel | Einfache Erklärung (2. Satz) |
|---|---|
| `skill.crew2.wirkung` | Du kannst ein Kraftwerk und eine Leitung parallel bauen, statt auf eins warten zu müssen. |
| `skill.fertig.wirkung` | Jedes neue Kraftwerk und jede lange Leitung geht einen Monat früher ans Netz. |
| `skill.bauplanung.wirkung` | Neue Kraftwerke, Umspannwerke und Leitungen kosten dich von nun an ein Zehntel weniger. |
| `skill.crew3.wirkung` | Drei Baustellen laufen parallel — wichtig, wenn du ein neues Gebiet schnell anschließen willst. |
| `skill.umbau.wirkung` | Bestehende Anlagen stehen kürzer still, wenn du sie vergrößerst oder überholst. |
| `skill.crew4.wirkung` | Vier Baustellen gleichzeitig halten auch ein großes Landesnetz ohne Stau am Laufen. |
| `skill.wartung.wirkung` | Deine Kraftwerke behalten länger ihre volle Leistung und müssen seltener modernisiert werden. |
| `skill.baufirmen_sk.wirkung` | Schaltet Großanlagenbauer, Erneuerbaren-Spezialisten und Billig-Bau für Engpässe frei. |
| `skill.trafo.wirkung` | Jedes 110-kV-Umspannwerk überträgt 37,5 MW statt 25 MW — du sparst dir zusätzliche Umspannwerke. |
| `skill.hv.wirkung` | Trägt bis zu 160 MW über weite Strecken mit kaum Verlusten — nötig für Großkraftwerke. |
| `skill.verlust.wirkung` | Weniger Strom geht auf langen Leitungen als Wärme verloren, du bezahlst jeden Monat weniger Verlustkosten. |
| `skill.sturm.wirkung` | Bei jedem Herbststurm fallen halb so viele Leitungen aus, und du kannst kritische Trassen einzeln verstärken. |
| `skill.leittechnik.wirkung` | Bestehende Hochspannungsleitungen transportieren sofort mehr Strom ohne Neubau. |
| `skill.verstaerkung.wirkung` | Leitungen, die du gegen Sturm verstärkst, schaffen zusätzlich 15 % mehr Megawatt. |
| `skill.auto.wirkung` | Nach einem Sturm richten Bereitschaftstrupps kaputte Leitungen automatisch auf, du zahlst nur die Reparatur. |
| `skill.smartgrid.wirkung` | Abends zwischen 17 und 21 Uhr verbrauchen Kunden 6 % weniger Spitzenstrom — du brauchst weniger Reservekraftwerke. |
| `skill.rotor1.wirkung` | Alle eigenen Windparks holen aus demselben Wind spürbar mehr Megawatt heraus. |
| `skill.solar_m.wirkung` | Du kannst kleine Solarparks vor Ort vergrößern oder größere Solarfelder an 110 kV bauen. |
| `skill.bat.wirkung` | Nimmt mittags überschüssigen Wind- und Solarstrom auf und gibt ihn abends wieder ins Netz ab. |
| `skill.wind_m.wirkung` | Nutzt gute Windplätze fast dreimal so stark aus und lässt bestehende Windparks vor Ort wachsen. |
| `skill.solar_g.wirkung` | Große 110-kV-Solarparks plus 12 % mehr Strom bei allen eigenen Solaranlagen. |
| `skill.wasser_m.wirkung` | Verlässliche, CO₂-freie Dauerleistung am Bergfluss ohne Brennstoffkosten. |
| `skill.bat_m.wirkung` | Speichert genug Strom, um eine ganze Stadt sicher durch die abendliche Spitze zu bringen. |
| `skill.rotor2.wirkung` | Steigert den Ertrag jedes eigenen Windparks noch einmal, ohne neuen Platz zu brauchen. |
| `skill.off.wirkung` | Auf dem Meer weht der Wind stetiger als an Land — ideal für große Erneuerbare-Anteile. |
| `skill.wasser_g.wirkung` | Sichert den Grundbedarf eines ganzen Gebiets sauber und dauerhaft ab. |
| `skill.bat_g.wirkung` | Großspeicher für 110/380 kV und weniger Ladeverlust bei jedem einzelnen deiner Speicher. |
| `skill.wind_g.wirkung` | Viel Windleistung auf einer einzigen Fläche zu deutlich geringeren Kosten je Megawatt. |
| `skill.rotor3.wirkung` | Schöpft den Höhenwind voll aus und macht bestehende Windparks deutlich stärker. |
| `skill.off_g.wirkung` | Versorgt ganze Industrieregionen mit grünem Strom vom Meer. |
| `skill.bio_sk.wirkung` | Läuft auch bei Flaute und Dunkelheit, zählt als Ökostrom und leistet nahe Dörfern mehr. |
| `skill.bio_m.wirkung` | Verlässliche erneuerbare Reserve ohne CO₂ für mittlere Orte und 110-kV-Netze. |
| `skill.geo_sk.wirkung` | Erzeugt Tag und Nacht sauberen Strom ohne Wind, Sonne oder Brennstoff — nur im Hochtal. |
| `skill.geo_g.wirkung` | Ersetzt ein ganzes Kohlekraftwerk mit 100 % Ökostrom rund um die Uhr. |
| `skill.psw_sk.wirkung` | Pumpt günstigen Überschussstrom den Berg hoch und liefert 6 Stunden lang starke Reserve. |
| `skill.gasturbine1.wirkung` | Jedes eigene Gaskraftwerk gibt mehr Strom ab und senkt deine Kosten je MWh. |
| `skill.gas_m.wirkung` | Schnelle Reserve für ganze Städte, auch direkt aus kleinen Gaskraftwerken ausbaubar. |
| `skill.gasturbine2.wirkung` | Spart jeden Monat bares Geld beim Gas-Einkauf und schützt vor steigenden CO₂-Abgaben. |
| `skill.kohle_g.wirkung` | Liefert riesige Dauerleistung bei wenig Platzbedarf, verursacht aber hohe CO₂-Werte. |
| `skill.atom.wirkung` | Teuer und lang im Bau, liefert danach aber 90 MW CO₂-freien Strom rund um die Uhr. |
| `skill.gas_g.wirkung` | Große, schnell regelbare Kraftwerke als Rückgrat für ein starkes Wind- und Solarnetz. |
| `skill.abscheidung.wirkung` | Hält Gas- und Kohlekraftwerke trotz strengerer Umwelt-Grenzwerte und hoher CO₂-Preise rentabel. |
| `skill.atom_g.wirkung` | Deckt den gesamten Grundbedarf großer Karten aus einem einzigen CO₂-freien Standort. |
| `skill.oel_sk.wirkung` | In einem Monat gebaut und billig in der Anschaffung — springt nur an, wenn sonst Strom fehlen würde. |
| `skill.oel_g.wirkung` | Große Notfallreserve für Flauten, solange sie nur wenige Stunden im Monat läuft. |
| `skill.lager_sk.wirkung` | Kauft automatisch ein, wenn Gas oder Kohle billig sind, und rettet dich durch eine Gaskrise. |
| `skill.gasfeld_sk.wirkung` | Macht deine Gaskraftwerke unabhängig vom Weltmarktpreis, senkt aber die Zufriedenheit naher Dörfer. |
| `skill.tagebau_sk.wirkung` | Versorgt Braunkohlekraftwerke direkt vor Ort, belastet aber Luftqualität und Nachbardörfer. |
| `skill.bergwerk_sk.wirkung` | Fördert eigene Steinkohle mit weniger Umweltbelastung als ein Tagebau. |
| `skill.bohrinsel_sk.wirkung` | Fördert große Mengen Gas oder Öl weit draußen im Meer, ohne Dörfer zu verärgern. |
| `skill.boerse.wirkung` | An der Grenzleitung zahlst du weniger für zugekauften Strom und bekommst mehr für Überschüsse. |
| `skill.bank.wirkung` | Verbessert deine Bewertung bei der Bank und verschafft dir schneller Liquidität für große Ausbauten. |
| `skill.vertrag.wirkung` | Schützt dich 12 Monate lang vor Preissprüngen und bringt höhere Projektkredite für Gaskraftwerke. |
| `skill.investoren.wirkung` | Fremde Betreiber bauen Parks auf eigene Kosten — du schließt sie an und kaufst ihren günstigen Strom. |
| `skill.anleihe_sk.wirkung` | Du bekommst 6 Mio. € sofort und zahlst 5 Jahre lang nur Zinsen — am Laufzeitende wird alles auf einmal fällig. |
| `skill.foerderung_sk.wirkung` | Wind, Solar, Wasser, Biogas, Geothermie und Speicher werden dauerhaft billiger und staatlich bezuschusst. |
| `skill.ruf.wirkung` | Jeder neu angeschlossene Ort und jede erfüllte Anfrage bringt dir doppelt so viel Startprämie in die Kasse. |
| `skill.hafenhandel.wirkung` | Senkt Steinkohle-Einkaufspreise um 15 % und erlaubt den Verkauf überschüssiger Kohle über See. |

## Runde 5 – Notfall bei Stromausfall & Ereignisse
| Schlüssel | Bedeutung / kurzer Vorschlag |
|---|---|
| `grund.kein_notfall` | Derzeit liegt kein Notfall vor. |
| `grund.notstrom_zu_klein` | Der fehlende Strom übersteigt die verfügbare Notstrom-Menge. |
| `notfall.ursache.sturm` | Leitung nach Sturm ausgefallen |
| `notfall.ursache.flaute` | Flaute ohne Wind |
| `notfall.ursache.hitze` | Hitzewelle mindert Kraftwerksleistung |
| `notfall.ursache.engpass` | Leitung oder Umspannwerk überlastet |
| `notfall.ursache.ueberlast` | Verbrauch übersteigt eigene Kraftwerke und Import |
| `ereignis.notfall_notstrom` | Notstrom eingesetzt ({mw} MW, {kosten} Tsd. €) |
| `ereignis.notfall_abgeschaltet` | Kunden abgeschaltet (Entschädigung {entschaedigung} Tsd. €) |
| `ereignis.kunde_kuendigt` | {n} kündigt den Anschluss nach wiederholten Ausfällen |
| `ereignis.lizenz_warnung` | Warnung: Bei weiteren Ausfällen droht der Verlust der Lizenz ({anzahl}/{grenze}) |
| `ereignis.lizenz_verlust` | Lizenz nach wiederholten Stromausfällen entzogen |
| `ereignis.ursache.gaspreis` | Gaspreis steigt stark auf dem Weltmarkt |
| `ereignis.ursache.importpreis` | Importstrom verteuert sich mit dem Gaspreis |
| `ereignis.ursache.wasser_niedrig` | Niedrigwasser drosselt Wasserkraftwerke |
| `ereignis.ursache.kuehlwasser` | Warmes Flusswasser bremst Kraftwerke mit Kühlwasser |
| `ereignis.ursache.heizbedarf` | Kälte treibt den Strombedarf der Haushalte hoch |
| `ereignis.ursache.importspitze` | Teurer Import springt für die Kältespitze ein |
| `ereignis.ursache.freileitungen` | Sturmböen gefährden ungeschützte Freileitungen |
| `ereignis.ursache.keine_redundanz` | Einzelne Leitungen ohne Ausweichweg bedrohen Kunden |
| `ereignis.ursache.wind_fehlt` | Windparks liefern bei Flaute kaum Strom |
| `ereignis.ursache.import_teuer` | Fehlender Windstrom muss teuer importiert werden |
| `ereignis.massnahme.brennstoffvertrag` | Gaspreis per 12-Monats-Vertrag festschreiben |
| `ereignis.massnahme.gasspeicher` | Gasspeicher bauen und günstig vorab füllen |
| `ereignis.massnahme.erneuerbare` | Anteil eigener Wind-, Solar- oder Wasserkraft erhöhen |
| `ereignis.massnahme.solar_speicher` | Solarparks und Batteriespeicher nutzen den Sonnenschein |
| `ereignis.massnahme.netzanschluss` | Netzanschluss ausbauen oder Importvertrag sichern |
| `ereignis.massnahme.reserve_ausbauen` | Regelbare Kraftwerke oder Speicher ausbauen |
| `ereignis.massnahme.importvertrag` | Importvertrag mit festem Preis abschließen |
| `ereignis.massnahme.bereitschaft` | Bautrupps vor dem Sturm in Bereitschaft stellen |
| `ereignis.massnahme.verstaerken` | Gefährdete Leitungen gegen Sturm verstärken |
| `ereignis.massnahme.ringnetz` | Zweite Ausweichleitung zu wichtigen Kunden legen |
| `ereignis.massnahme.speicher_gas` | Speicher oder Gaskraftwerk für windstille Tage bereithalten |

## Runde 6 – Karten, Parks, Vorsorge, Laufzeiten, Leitungen & Planung
| Schlüssel | Bedeutung / kurzer Vorschlag |
|---|---|
| `grund.nur_wasserstelle` | Nur an den markierten Stellen im Bergfluss. |
| `grund.wasserstelle_belegt` | An dieser Flussstelle steht bereits ein Kraftwerk. |
| `grund.park_leer` | Mindestens eine freie Zelle wählen. |
| `grund.park_getrennt` | Alle Zellen eines Parks müssen zusammenhängen. |
| `grund.park_zu_gross` | Fläche zu groß für die aktuelle Ausbaustufe. |
| `grund.park_keine_zelle` | Keine freie Zelle im Park mehr übrig. |
| `grund.nicht_abschaltbar` | Abschaltverträge gibt es nur für größere Betriebe ab 4 MW. |
| `grund.kabel_nur_20kv` | Erdkabel gibt es nur für 20 kV. |
| `grund.kabel_zu_weit` | Erdkabel sind nur bis {0} km möglich ({1} km). |
| `grund.kabel_ein_system` | Erdkabel können nur mit einem Stromkreis verlegt werden. |
| `grund.schon_zwei_systeme` | Diese Trasse hat bereits zwei Stromkreise. |
| `grund.umbau_laeuft` | Umbau läuft bereits. |
| `grund.plan_leer` | Der Plan enthält keine Maßnahmen. |
| `entlastung.zweites_system` | Zweiten Stromkreis auf denselben Masten nachrüsten (Auslastung {vorher} % → {nachher} %). |
| `entlastung.hochspannung_anbinden` | {anzahl} große Betriebe am 20-kV-Ring direkt an 110 kV ({ziel}) anschließen ({vorher} % → {nachher} %). |
| `entlastung.umspannwerk_bauen` | Zusätzliches Umspannwerk zur Entlastung von 20 kV setzen ({vorher} % → {nachher} %). |
| `entlastung.parallel_leitung` | Entlastungsleitung zwischen {a} und {b} legen ({vorher} % → {nachher} %). |
| `entlastung.speicher_vor_ort` | Speicher direkt vor Ort bauen, um Spitzenlast abzufangen ({vorher} % → {nachher} %). |
| `ereignis.alter_hinweis` | {n} erreicht bald das Ende seiner Laufzeit (noch {monate} Monate). |
| `ereignis.mod_gestartet` | Geplante Modernisierung von {n} gestartet. |
| `ereignis.mod_verschoben` | Geplante Modernisierung von {n} verschoben ({grund}). |
| `ereignis.mangel_warnung` | {n} droht wegen anhaltendem Strommangel mit Kündigung. |
| `ereignis.plan_abriss` | Geplanter Rückbau abgeschlossen ({anzahl} alte Leitungen entfernt). |
| `grund.oekostrom_nicht_genug` | Übers Jahr ist nicht genug freier Ökostrom für diesen Ort vorhanden. |
| `guv.reserve` | Reserve-Umlage |
| `geld.grund.reserve` | Regelenergie-Umlage wegen fehlender Reserve |
| `ereignis.oekostrom_knapp` | Ökostrom-Versprechen unterdeckt ({deck} % Deckung, Vertrauensverlust). |
| `ereignis.reserve_knapp` | Dauerhaft negative Reserve (−{defizit} MW): Regelenergie-Umlage ({abgabe} Tsd. €/Monat). |

## Runde 7 – Nordland, Brennstoff & Lager, R6-Restpunkte & Menü
| Schlüssel | Bedeutung / kurzer Vorschlag |
|---|---|
| `grund.zu_nah_haus` | Zu nah an Wohnhäusern. Windräder brauchen mindestens eine Zelle Abstand. |
| `grund.zu_weit_lager` | Das Kraftwerk liegt außerhalb der 60-km-Reichweite dieses Lagers. |
| `grund.kein_lager` | Dieser Ort ist kein Brennstofflager. |
| `grund.rohstoff_ungueltig` | Ungültiger Brennstoff für dieses Lager oder diesen Vertrag. |
| `grund.rohstoff_passt_nicht` | Der Brennstoff des Kraftwerks passt nicht zu diesem Lager. |
| `grund.braucht_kohlehafen` | Für diesen Seelieferanten brauchst du einen fertigen Kohlehafen. |
| `grund.lieferausfall` | Dieser Lieferant kann nach einem Ausfall vorübergehend keine neuen Verträge annehmen. |
| `grund.unbekannter_lieferant` | Unbekannter Brennstofflieferant. |
| `grund.unbekannter_vertrag` | Unbekannter Liefervertrag. |
| `grund.menge_ungueltig` | Die Vertragsmenge liegt außerhalb der erlaubten Grenzen. |
| `grund.kein_brennstoff` | Kein Brennstoff im Lager und kein Direktkauf mehr frei. |
| `grund.vorrat_knapp` | Der Vorrat im Lager wird knapp. |
| `grund.direktkauf_begrenzt` | Ohne Lager ist der monatliche Direktkauf begrenzt. |
| `grund.ort_nicht_angeschlossen` | Dieser Betrieb ist noch nicht ans Stromnetz angeschlossen. |
| `grund.zu_klein_abschaltvertrag` | Abschaltverträge gibt es erst ab 4 MW Anschlussleistung. |
| `ereignis.vorrat_knapp` | Der Vorrat in {n} reicht nur noch kurz ({monate} Monate). |
| `ereignis.lieferausfall` | Lieferausfall bei {lieferant}: {roh} bleibt für {dauer} Monate aus. |
| `ereignis.kraftwerk_ohne_brennstoff` | {n} steht ohne Brennstoff still. |
| `ereignis.liefervertrag_ende` | Der Liefervertrag mit {lieferant} ist ausgelaufen. |
| `ereignis.leitung_knapp` | Die Leitung {a}–{b} ist im Monatsschnitt zu {auslastung} % ausgelastet. |
| `menue.version` | Demo 0.8 |
| `menue.protokoll_oeffnen` | Protokoll öffnen |
| `menue.einfuehrung` | Einführung |
| `menue.an` | An |
| `menue.aus` | Aus |
| `menue.einfuehrung_an_d` | Aiden begleitet dich durch die ersten Schritte und erklärt neue Bereiche, sobald sie wichtig werden. |
| `menue.einfuehrung_aus_d` | Du startest direkt im freien Spiel ohne die Einführungsschritte. |
| `menue.karte_nordland12` | Nordland |
| `menue.firma_nordland` | Nordland Stromwerke |

## Runde 9 – Lieferverträge, Schaden, Abriss & Umhängen
| Schlüssel | Bedeutung / kurzer Vorschlag |
|---|---|
| `ereignis.liefervertrag_bald` | Liefervertrag mit {name} läuft im Monat {ende_monat} aus ({preis_alt} → {preis_neu} €/MWh). |
| `ereignis.liefervertrag_verlaengert` | Liefervertrag mit {name} wurde zum neuen Preis ({preis_neu} €/MWh) verlängert. |
| `grund.unbekannte_leitung` | Diese Leitung gibt es nicht mehr. |
| `grund.leitung_im_bau` | Eine Leitung im Bau lässt sich noch nicht umhängen. |
| `menue.karte_nordland12_d` | Auf dieser großen Karte wachsen zwölf Gebiete mit Hauptstadt, Industriebecken und Nordbucht zusammen. |
| `menue.firma_nordland` | Nordland Stromwerke |
| `opt.begleiter_an` | Aiden erklärt Neues |
| `opt.begleiter_nochmal` | Einführung neu starten |

# Texte des Begleiters erweitern

Alles, was der Begleiter sagt, steht in `begleiter.json`. Ein neuer Schritt oder ein neuer Hinweis ist **ein neuer Eintrag in dieser Datei, ohne Änderung am Code**. Sein Name steht nur einmal, oben unter `name`. In Texten heißt er `{begleiter}`.

## Zwei Teile
- `einfuehrung`: der feste Anfang, vom ersten Kabel bis zum ersten Windpark. Kurz halten.
- `themen`: alles andere. Jedes Thema steht für sich und wartet auf kein anderes.

## Neues Thema
In die Liste `themen`, Stelle egal:
```json
{"id": "wasserstoff", "prio": 2, "wenn": ["gewaehlt:wasserstoff"], "auch": ["offen:ort:wasserstoff"], "seiten": [
  {"t": "Erste Seite."},
  {"t": "Zweite Seite, zeigt auf die Reserve.", "zeige": "ui:reserve"}
]}
```

| Feld | Bedeutung |
|---|---|
| `id` | eindeutig, später nicht mehr ändern |
| `wenn` | alle Bedingungen müssen stimmen |
| `auch` | freiwillig: jede einzelne davon genügt ebenfalls. So kommt ein Thema entweder durch das Spiel oder weil jemand selbst darauf klickt |
| `erledigt` | freiwillig: stimmt eine davon schon, wird das Thema übersprungen |
| `prio` | 1 sofort, 2 normal, 3 wenn gerade nichts anderes ansteht |
| `seiten` | `t` Text, `zeige` hebt etwas hervor, `bild` legt die Miene fest (beides freiwillig) |
| `tun` | freiwillige Empfehlung, `ziel` zeigt hin. In Themen blockiert sie nichts |

Ein Schritt der `einfuehrung` hat zusätzlich `kapitel` und keine `prio`.

## Bedingungen
| Form | stimmt, sobald |
|---|---|
| `spielbeginn`, `schritt:ID` | ein neues Spiel startet, ein Schritt der Einführung geschafft ist |
| `gewaehlt:X` | X zum ersten Mal zum Bauen in der Hand ist, auch `leitung110`, `kabel`, `zweites_system` |
| `markiert:X`, `beauftragt:X`, `liefert:X` | Fläche markiert, Bau beauftragt, liefert Strom |
| `geplant:leitung`, `verbunden:ORT`, `versorgt:ORT` | Leitung beauftragt, Leitung da, Strom kommt an |
| `offen:X`, `zu:X` | Fenster offen oder wieder zu: `entwicklung`, `netzplan`, `planung`, `karten`, `karte:rohstoffe`, `baustellen`, `anfrage`, `tafel:reserve`, `leitwarte`, `leitwarte:SEITE`, `ort:ID`, `ort:kraftwerk`, `ort:lager`, `lieferanten`, `projektkredit`, `anleihe`, `baufirma` |
| `ereignis:X` | es passiert: `anfrage`, `flaute`, `hitze`, `kaelte`, `krise`, `sturmschaden`, `alter`, `umwelt`, `export`, `abregeln`, `leitung_knapp`, `leitung_voll`, `vorrat_knapp`, `lieferausfall` |
| `kaufbar:X`, `moeglich:X` | zum ersten Mal möglich |
| `monat>=8`, `uhr>=8`, `orte>=12`, `punkte>=1`, `mangel>=2` | Zahl erreicht |

`X|Y` heißt X oder Y.

## Worauf gezeigt werden kann
`ort:ID`, `leitung:A>B`, `ui:NAME`, `kurve:NAME`, `werte:NAME`, `karte:NAME`, `park:erster`. Fehlt ein Ziel, erscheint der Text trotzdem.

## So klingt er
Siehe `docs/TEXTE.md`. Höchstens etwa 230 Zeichen je Seite, lieber eine Seite mehr.

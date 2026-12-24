# Texte des Begleiters erweitern

Alles, was der Begleiter sagt, steht in `begleiter.json`. Ein neuer Schritt oder ein neuer Hinweis ist **ein neuer Eintrag in dieser Datei, ohne Änderung am Code**. Sein Name steht nur einmal, oben unter `name`. In Texten heißt er `{begleiter}`.

## Neuer Hinweis beim ersten Mal
In die Liste `erstmals`, Stelle egal:
```json
{"id": "wasserstoff", "wenn": ["gewaehlt:wasserstoff"], "seiten": [
  {"t": "Erste Seite."},
  {"t": "Zweite Seite, zeigt auf die Reserve.", "zeige": "ui:reserve"}
]}
```
## Neuer Schritt in der Einführung
In die Liste `einfuehrung`, genau dort, wo er drankommen soll. Reihenfolge und Zählung ergeben sich aus der Liste. Ein neues Kapitel bekommt seinen Namen unter `kapitel`.

| Feld | Bedeutung |
|---|---|
| `id` | eindeutig, später nicht mehr ändern, daran merkt sich das Spiel, was schon gezeigt wurde |
| `wenn` | alle Bedingungen müssen stimmen, leer heißt: direkt nach dem vorigen Schritt |
| `seiten` | beliebig viele, `t` Text, `zeige` hebt etwas hervor (freiwillig) |
| `tun` | freiwillige Aufforderung, bleibt stehen, bis sie erledigt ist, `ziel` zeigt hin |

## Bedingungen
| Form | stimmt, sobald |
|---|---|
| `spielbeginn` | ein neues Spiel startet |
| `gewaehlt:X` | X zum ersten Mal zum Bauen ausgewählt ist |
| `markiert:X`, `beauftragt:X`, `liefert:X` | Fläche markiert, Bau beauftragt, liefert Strom |
| `geplant:leitung` | eine Leitung beauftragt ist |
| `verbunden:ORT`, `versorgt:ORT` | Leitung geplant oder fertig, Strom kommt an |
| `offen:X`, `zu:X` | Fenster offen oder wieder geschlossen (`leitwarte`, `netzplan`, `planung`, `ort:alt` …) |
| `ereignis:X` | es passiert (`sturmschaden`, `flaute`, `hitze`, `anfrage` …) |
| `kaufbar:X`, `moeglich:X` | zum ersten Mal möglich |
| `monat>=8`, `uhr>=8`, `orte>=12`, `punkte>=1`, `mangel>=2` | Zahl erreicht |

`X|Y` heißt X oder Y. Jeder Schlüssel aus `Regeln.arten()` geht bei `gewaehlt`, `beauftragt` und `liefert` von selbst, auch künftige.

## Worauf gezeigt werden kann
`ort:ID`, `leitung:A>B`, `ui:NAME`, `kurve:NAME`, `werte:NAME`, `karte:NAME`, `park:erster`. Fehlt ein Ziel, erscheint der Text trotzdem.

## So klingt er
Persönlich, kurz, etwas trocken im Humor. Eine Seite, ein Gedanke, höchstens etwa 25 Wörter. Erst was los ist, dann warum es zählt. Keine Fachwörter ohne Erklärung, keine Werbesprache.

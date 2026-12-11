# Tastaturbefehle

Learn Anywhere lässt sich vollständig über die Tastatur bedienen. Dieses Kapitel ist
die vollständige Referenz; jeder Befehl wird außerdem in seinem eigenen Kapitel im
Zusammenhang erklärt.

## Überall

| Taste | Aktion |
|---|---|
| `F1` | Öffnet dieses Benutzerhandbuch als Dialog über dem, was Sie gerade tun. Funktioniert auf jedem Bildschirm, auch mitten in einer Sitzung oder Bearbeitung — die einzigen Ausnahmen sind ein geöffnetes Menü oder ein bereits geöffneter anderer Dialog |
| `Esc` | Kehrt auf jedem Bildschirm ohne eigene `Esc`-Behandlung (Statistik, Lexikon, Programminfo, Optionen, Mask Editor) zum Arbeitsbereich zurück |
| `Strg` und `.` | Eine Zoomstufe hinauf — die Form, die auf jeder Tastatur funktioniert |
| `Strg` und `+` | Eine Zoomstufe hinauf, sofern Ihre Tastatur eine eigene `+`-Taste hat. Auf einer Schweizer Tastatur, wo `+` auf der `1` liegt, ist das `Strg+Umschalt+1`; auf einem Ziffernblock dessen eigenes `+` |
| `Strg` und `-` | Eine Zoomstufe hinunter |
| `Strg+0` | Zurück auf 100 % |

Die Zoomtasten sind die einzigen `Strg`-Tastenkürzel im Programm — alles andere ist
eine Funktionstaste oder ein `Alt`-Tastenkürzel. Sie springen zwischen den sechs
angebotenen Stufen, statt stufenlos zu vergrößern; siehe
[Einstellungen](11-settings.md#zoomstufe).

`Strg` und `.` gibt es, weil das `+` nicht auf jeder Tastatur an derselben Stelle liegt und
auf mancher einen zweiten Finger auf `Umschalt` verlangt. Der Punkt ist fast überall eine
einfache, ungeschaltete Taste, und er liegt direkt neben dem `-`, das wieder
herauszoomt. Wenn Sie unsicher sind, welche Taste Ihre Tastatur möchte, nehmen Sie diese —
oder das Menü **Optionen ▸ Zoomstufe**, das gar nicht von der Tastatur abhängt.

## Menüleiste

`Alt+<Buchstabe>` öffnet ein Menü der obersten Ebene; der unterstrichene Buchstabe in
jedem Namen ist der wirksame. **Lexikon** ist eine direkte Aktion statt eines
Untermenüs — sein Tastenkürzel öffnet den Bildschirm sofort. **Statistik** ist ein
Untermenü: `Alt+S` und dann `A` öffnet den Bildschirm.

| Menü | Tastenkürzel |
|---|---|
| Datei | `Alt+D` |
| Edit | `Alt+E` |
| Lern | `Alt+L` |
| Statistik | `Alt+S` |
| Lexikon | `Alt+X` |
| Optionen | `Alt+O` |
| Hilfe | `Alt+H` |

Ist ein Menü geöffnet, hat jeder Eintrag darin seinen eigenen unterstrichenen
Buchstaben, eindeutig innerhalb dieses Menüs (aber nicht zwangsläufig über Menüs hinweg
— derselbe Buchstabe kann in verschiedenen Menüs Verschiedenes bedeuten). Ein Wechsel
bei **Optionen ▸ Sprache** ändert jeden dieser Buchstaben auf sein englisches
Gegenstück; siehe [Einstellungen](11-settings.md#darstellung-und-sprache).

## Lerneinheiten-Editor

| Taste | Aktion |
|---|---|
| `F2` | Vorherige Einheit |
| `F3` | Nächste Einheit |
| `F5` | Suche |
| `F6` | Zu Einheit springen |
| `F7` | Einheit löschen (mit Bestätigung) |
| `F8` | Einheit vor der aktuellen einfügen |
| `F12` | Einheit in Abfragerichtung 1 als schwierig kennzeichnen oder ihre Schwierigkeit dort aufheben |
| `Umschalt+F12` | Einheit in Abfragerichtung 2 als schwierig kennzeichnen oder ihre Schwierigkeit dort aufheben |
| `F10` | Fertig — Änderungen behalten |
| `Esc` | Abbruch — bei Änderungen mit Rückfrage |
| `Enter` / `Tab` | Nächstes Feld |
| `Rücktaste` (bei leerem Feld) | Vorheriges Feld |

Was jede dieser Tasten im Einzelnen bewirkt, steht in
[Lerneinheiten bearbeiten](04-unit-editor.md).

Anders als in einer Lernsitzung schreiben `F12` und `Umschalt+F12` hier nicht sofort
auf die Festplatte: Die Änderung ist Teil der vorgenommenen Bearbeitung und erreicht
die Datei erst beim Speichern. Siehe
[Eine Einheit als schwierig kennzeichnen](04-unit-editor.md#eine-einheit-als-schwierig-kennzeichnen).

## Lernsitzung

| Taste | Aktion |
|---|---|
| `F3` oder `Enter` | Antwort prüfen / Weiter; am Ende Sitzung erweitern; auf **Übung einrichten** Sitzung starten, oder Fortsetzen, solange eine Sitzung besteht |
| `F4` | Antwort erneut vorlesen (die Schaltfläche **Vorlesen**) |
| `F5` | Bewertungsschaltfläche 1 |
| `F6` | Bewertungsschaltfläche 2 |
| `F7` | Bewertungsschaltfläche 3 |
| `F9` | Antwortansicht durchschalten: Korrektur → Lösung → Ihre Antwort |
| `F10` | Anzeigen (beim Stufenlernen auf Stufe 3: Verdecken & tippen, vor dem Anzeigen) |
| `F12` | Einheit in der gefragten Abfragerichtung als schwierig kennzeichnen oder ihre Schwierigkeit dort aufheben — vor und nach dem Anzeigen der Antwort. Nach einer automatischen Kennzeichnung: keine, manuelle, automatische zurück |
| `Esc` | Zum Arbeitsbereich, ohne die Sitzung zu beenden; **Lern ▸ Fortsetzen** bringt dieselbe Karte zurück — siehe [Unterbrechen und weitermachen](06-learning-sessions.md#unterbrechen-und-weitermachen) |
| `Enter` / `Tab` | Nächste Lücke in einem mehrteiligen Feld |
| `Rücktaste` (bei leerer Lücke) | Vorherige Lücke |
| `Pfeiltaste nach unten` | Nächstes Antwortfeld |
| `Pfeiltaste nach oben` | Vorheriges Antwortfeld |

Was jede Bewertungsschaltfläche in einer gegebenen Situation bedeutet, steht in
[Lernsitzungen](06-learning-sessions.md), [Stufenlernen](07-level-learning.md) und
[Wie Antworten bewertet werden](08-answer-evaluation.md#den-versuch-bewerten).

`F4` gibt genau das aus, was das automatische Vorlesen ausgibt — die Antwortfelder, die
vorgelesen werden dürfen —, ob das automatische Vorlesen eingeschaltet ist oder nicht,
und sagt vor dem Aufdecken nichts. Siehe
[Die Antwort automatisch vorlesen](15-speech.md#die-antwort-automatisch-vorlesen).

`F12` schreibt die Änderung sofort in die Lern-Datei. Siehe
[Eine Einheit als schwierig kennzeichnen](06-learning-sessions.md#eine-einheit-als-schwierig-kennzeichnen).

## Optionen und Mask Editor

`Enter` aktiviert die Schließen-/OK-Schaltfläche des Bildschirms, genau wie ein Klick
darauf. `Esc` (global, oben) bricht ab.

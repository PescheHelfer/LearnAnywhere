# Lernsitzungen

Eine Sitzung besteht darin, dass Sie nacheinander Karten aus der geladenen Lern-Datei
gestellt bekommen. Alles darüber, wie eine Sitzung Karten auswählt und darstellt,
beginnt auf dem Bildschirm **Übung einrichten** (**Lern ▸ Übung einrichten**, `Alt+L`
dann `E`).

## Eine Sitzung einrichten

| Einstellung | Wirkung |
|---|---|
| **Abfragerichtung** | In welche der beiden Richtungen der Maske gefragt wird, oder **Beide**, um sie zu mischen |
| **Modus** | **Stufenlernen**, **Drill-Modus**, **Endlos-Modus** oder **Einmal durchgehen** — siehe unten |
| **Spiel** | Neben **Modus**: **Kein**, oder **Tauziehen** oder **Eroberung** für ein kleines Spiel, das auf Ihre Bewertungen reagiert und nichts entscheidet — siehe [Spiele](16-games.md) |
| **Einstiegsstufe** | Nur Stufenlernen — begrenzt, mit wie viel Unterstützung eine neu eingestufte Einheit starten darf; siehe [Stufenlernen](07-level-learning.md) |
| **Einheiten mischen** | In zufälliger statt in Dateireihenfolge fragen |
| **Nur schwierige Einheiten ({count})** | Nur die schwierigen Einheiten fragen, jede nur in der Abfragerichtung, in der sie schwierig ist, in jedem Modus; die Zahl zeigt, wie viele es sind — siehe [Nur schwierige Einheiten abfragen](#nur-schwierige-einheiten-abfragen) |
| **Beherrschungsschwelle (%)** | Nur Drill-Modus — eine Einheit gilt als gemeistert, sobald ihre Trefferquote diesen Wert erreicht |
| **Mit Eingabe der Antwort** | Ausgeschaltet warten Karten darauf, dass Sie sich selbst bewerten, statt zu tippen; beim Stufenlernen ausgeblendet, da dort immer getippt wird |
| **Erste Einheit** / **Letzte Einheit** | Begrenzt die Sitzung auf einen Bereich der Lern-Datei; ein geleertes Feld erweitert ihn bis zur ersten bzw. letzten Einheit. Die Schaltfläche **Alle Einheiten verwenden ({count})** darüber setzt beide mit einem Klick auf die ganze Lern-Datei. Der Bereich wird für jede Lern-Datei gemerkt — siehe unten |

**Sitzung starten** beginnt die Sitzung. Solange eine Sitzung besteht — laufend oder
[unterbrochen](#unterbrechen-und-weitermachen) —, bietet dieser Bildschirm an ihrer
Stelle zwei Schaltflächen. **Fortsetzen** (`F3`) führt zurück zur Karte, bei der Sie
waren, und die Sitzung geht mit den Einstellungen weiter, wie sie hier jetzt stehen,
zusammen mit ihrem Spiel und ihrer **Sitzungszeit**:

- Ein größerer Bereich, ausgeschaltetes **Nur schwierige Einheiten** oder eine höhere
  **Beherrschungsschwelle (%)** nimmt mehr Einheiten in die Sitzung auf. **Einmal
  durchgehen** fragt die ab, die es noch nicht gefragt hat, und fragt keine Einheit
  zweimal; ein kleinerer Umfang lässt weg, was er nicht mehr umfasst.
- Ein anderer **Modus** beginnt in diesem Modus neu zu ziehen, wie es **Sitzung
  erweitern** tut: Die Karte, bei der Sie waren, wird unbewertet beiseitegelegt. Ein
  Wechsel zu **Stufenlernen** über einer Statistik aus einem anderen Modus stellt
  dieselbe Frage wie dessen Start.
- Einstellungen, die nichts mehr abzufragen lassen, etwa **Nur schwierige Einheiten**
  ohne schwierige Einheit, machen **Fortsetzen** unverfügbar, wie sie es mit **Sitzung
  starten** tun.

**Neue Sitzung starten** beendet die Sitzung und startet eine neue mit den
Einstellungen, wie sie hier jetzt stehen; ihr Tooltip sagt das, und dass die Statistik
erhalten bleibt.

**Spiel** ist die Ausnahme: Eine Sitzung behält das Spiel, mit dem sie begonnen hat.
Wählen Sie hier ein anderes Spiel, ist **Fortsetzen** nicht verfügbar, ebenso wenig `F3`
und **Lern ▸ Fortsetzen**. Ein Hinweis unter den Schaltflächen sagt, warum. **Neue
Sitzung starten** startet das neue Spiel; stellen Sie **Spiel** auf das Spiel der Sitzung
zurück, ist **Fortsetzen** wieder da.

**Lern ▸ Mit letzten Einstellungen lernen** überspringt diesen Bildschirm und startet
sofort eine Sitzung mit den Einstellungen, die Sie hier zuletzt gewählt haben. Solange
eine Sitzung besteht, heißt der Eintrag **Lern ▸ Fortsetzen** und führt stattdessen
zurück zu ihrer Karte.

Jede Lern-Datei in der Liste **Zuletzt verwendete Lern-Dateien** merkt sich ihre eigene
**Erste Einheit** und **Letzte Einheit**, auch über das Schließen des Programms hinaus.
Öffnen Sie die Lern-Datei wieder — mit **Lerneinheiten laden...**, aus **Zuletzt
verwendete Lern-Dateien** oder beim Übernehmen einer neuen Version mit **Neue Version
der Lerneinheiten übernehmen...** —, ist ihr Bereich wieder da, auf diesem Bildschirm wie
für **Mit letzten Einstellungen lernen**. Hat die Lern-Datei inzwischen weniger
Einheiten, wird der Bereich passend gekürzt; gibt es nicht einmal mehr die erste
Einheit, öffnet sie mit allen Einheiten. **Lerneinheiten speichern unter...** nimmt den
Bereich in die neue Datei mit. **Lerneinheiten im Speicher löschen...** und **Neue
Masken-Datei laden...** beginnen immer mit dem ganzen Bereich. Fällt eine Lern-Datei aus
der Liste **Zuletzt verwendete Lern-Dateien**, vergisst sie ihren Bereich.

Steht **Letzte Einheit** auf der letzten Einheit der Lern-Datei, bleibt sie die letzte,
wenn die Lern-Datei wächst: Einheiten, die im Lerneinheiten-Editor (**Eingabe-Maske**),
mit **Lerneinheiten hinzuladen...** oder durch **Neue Version der Lerneinheiten
übernehmen...** dazukommen, gehören zum Bereich, auch nach einem Neustart. Das gilt, ob Sie die Zahl eingetippt
haben oder sie schon dastand. Eine **Letzte Einheit** vor der letzten Einheit bleibt,
wo Sie sie hingesetzt haben.

Ist jede Einheit im gemerkten Bereich schon gemeistert, führt **Mit letzten
Einstellungen lernen** direkt zum [Ende der Sitzung](#abschluss), wo **Sitzung
erweitern** Sie hierher zurückbringt, um den Bereich zu erweitern.

## Die vier Modi

- **Stufenlernen** führt jede Einheit eine Leiter aus abnehmender Unterstützung
  hinunter, bis Sie sie aus dem Nichts hervorbringen können. Dieser Modus hat ein
  eigenes Kapitel: [Stufenlernen](07-level-learning.md).
- **Drill-Modus** hält einen Pool aus jeder noch nicht **gemeisterten** Einheit —
  Trefferquote unterhalb der Beherrschungsschwelle oder, mit eingeschaltetem
  **Mindestzahl richtiger Antworten beachten**, noch zu wenige richtige Antworten — und
  fragt aus diesem Pool, bis er leer ist. Der Pool wird jedes Mal neu aus Ihrer
  Statistik berechnet; ein Anheben der Schwelle oder ein Erweitern des Einheitenbereichs
  bringt Einheiten also zurück, ohne bereits Verzeichnetes zu verlieren. Sie können
  mittendrin aufhören und später fortsetzen, auch nach einem Neustart des Programms.
- **Endlos-Modus** wählt zufällig aus dem gesamten Bereich, solange Sie weitermachen;
  nichts wird je aus dem Pool entfernt.
- **Einmal durchgehen** fragt jede Einheit im Bereich genau einmal und ist dann fertig.

Stammt die vorhandene Statistik aus einem anderen Modus — genauer: von der jeweils
anderen Seite der Grenze zwischen Stufenlernen und den übrigen Modi —, fragt der
Sitzungsstart zuerst: **Statistik behalten** und unverändert weitermachen,
**Für Stufen verwenden** (jede Einheit anhand ihrer bisherigen Trefferquote auf eine
Startstufe einordnen) oder **Neu beginnen** (löscht alles, einschließlich des
Fortschritts im Stufenlernen — das lässt sich nicht rückgängig machen).

## Während einer Sitzung

Die Kopfzeile zeigt **"Einheit {index}/{total}"**. Darunter:

- **Frage** — die Frage-Felder für diese Richtung.
- Ein Eingabefeld für **Ihre Antwort**, falls **Mit Eingabe der Antwort** eingeschaltet
  ist; andernfalls wartet die Karte darauf, dass Sie sich selbst bewerten.
- **Bemerkungen**, falls die Maske Felder mit dieser Rolle hat.

Mit `F3` oder `Enter` **prüfen**. Was dann passiert, hängt davon ab, ob Ihre Antwort
gestimmt hat — vollständig erklärt in
[Wie Antworten bewertet werden](08-answer-evaluation.md) — aber in jedem Fall geht es
danach entweder automatisch weiter, oder Sie wählen über eine Reihe von Schaltflächen
(`F5`/`F6`/`F7`), wie der Versuch bewertet werden soll. Diese Reihe steht direkt neben
**Weiter** und **Abbruch**, sodass beide Gruppen in Reichweite bleiben. Bei einem
schmalen Fenster rutschen die Bewertungsschaltflächen in eine eigene Zeile, statt
abgeschnitten zu werden.

Innerhalb jeder Gruppe stehen die Schaltflächen in der Reihenfolge ihrer Tasten, und
**Abbruch** steht zuletzt in seiner Gruppe: **Weiter** (`F3`), **Vorlesen** (`F4`), der
Umschalter der Antwortansicht (`F9`) und **Abbruch** (`Esc`); dann die
Bewertungsschaltflächen (`F5`/`F6`/`F7`); dann **Schwierig** (`F12`) für sich allein.
Vor dem Anzeigen der Antwort liest sich die Reihe genauso: **Weniger Hilfe** und **Mehr
Hilfe** beim [Stufenlernen](07-level-learning.md), **Vorlesen**, wo es etwas vorzulesen
gibt, **Prüfen**, **Anzeigen** oder **Verdecken & tippen** (`F10`) und **Abbruch** in einer
Gruppe, dann **Schwierig**. Eine Gruppe wird nie auf zwei Zeilen verteilt.

`F10` **zeigt** die Karte, ohne dass Sie antworten, falls Sie lieber nachsehen als raten
wollen. `F9` wechselt durch, was der Antwortbereich zeigt: **Korrektur** (Ihre Antwort
mit gegen die Lösung hervorgehobenen Unterschieden) → **Lösung** → **Ihre Antwort** →
**Korrektur**. Eine richtige Antwort, die genau so getippt ist, wie sie gespeichert ist,
öffnet stattdessen auf **Lösung**, und ihr Durchschalten lässt die **Korrektur** aus:
**Lösung** → **Ihre Antwort** → **Lösung**. Siehe
[Wie Antworten bewertet werden](08-answer-evaluation.md#die-drei-ergebnisse).

Ein kleines Lautsprecher-Symbol neben einem Feld liest dieses Feld vor. Es erscheint
überall dort, wo die Maske das Vorlesen des Feldes erlaubt und dessen Wert auf dem
Bildschirm steht — die Frage also sofort, die Antwort nach dem Prüfen. Siehe
[Sprachausgabe](15-speech.md#felder-vorlesen-lassen).

Ist das **automatische Vorlesen** eingeschaltet, liest sich die Antwort bei jedem
Aufdecken selbst vor, richtig oder falsch, und `F4` liest sie erneut vor, wann immer Sie
wollen — siehe
[Die Antwort automatisch vorlesen](15-speech.md#die-antwort-automatisch-vorlesen).
Die Schaltfläche **Vorlesen** tut dasselbe mit der Maus. Sie ist genau dann da, wenn
`F4` etwas vorlesen würde: sobald die Antwort auf dem Bildschirm steht, falls die Maske
das Vorlesen eines Antwortfeldes erlaubt und Ihr Computer überhaupt sprechen kann.

Eine Live-Anzeige verfolgt **Versuche**, **Beherrscht**, **Übrig**, **Korrekt**, **Einheit
korrekt** — die Zahl der aktuellen Einheit — sowie, falls in den
[Einstellungen](11-settings.md#lernoptionen) eingeschaltet, die **Einheitszeit**: wie lange
die aktuelle Einheit schon auf dem Bildschirm steht. Ist ein **Zeitlimit (Sekunden)**
gesetzt, ertönt ein Signal und die Anzeige wird hervorgehoben, sobald eine Einheit es
erreicht; die Sitzung geht weiter.

Die **Sitzungszeit**, ebenfalls in den [Einstellungen](11-settings.md#lernoptionen)
einzuschalten, zeigt, wie lange in dieser Sitzung gelernt wurde. Jede Einheit, die Sie
bewerten, zählt ihre Einheitszeit dazu — auch mit **Nicht zählen** bewertet, und auch eine
Karte, die Sie ohne Eingabe selbst bewerten —, eine Einheit aber höchstens fünf Minuten:
Darüber hinaus gelten Sie als abwesend, während die **Einheitszeit** weiter die
tatsächliche Zeit zeigt. Die Anzeige läuft sekündlich mit, solange eine Einheit auf dem
Bildschirm steht — auch wenn die **Einheitszeit** nicht angezeigt wird —, und springt
beim Bewerten nicht. Eine Einheit, die am Ende der Sitzung noch unbewertet ist, zählt
nicht, obwohl die Anzeige sie schon mitgezählt hat. Solange die Sitzung
[unterbrochen](#unterbrechen-und-weitermachen) ist, steht die Anzeige still; Zeit, in der
Sie weg sind, zählt also nie. **Sitzung erweitern** setzt dieselbe Sitzung fort; **Neue
Sitzung starten** sowie **Sitzung starten** oder **Lern ▸ Mit letzten Einstellungen
lernen** nach dem Ende einer Sitzung beginnen eine neue bei null, in jedem Modus.
Gespeichert wird die Sitzungszeit nie.

Die **Statistikzeit**, ebenfalls in den [Einstellungen](11-settings.md#lernoptionen)
einzuschalten, ist die Lernzeit der aktuellen Statistik: jede Sitzung seit dem letzten
Löschen, genau wie die **Sitzungszeit** gezählt — sie wächst um genau das, was die Sitzung
dazuzählt, läuft mit ihr mit, springt beim Bewerten nicht, und eine Einheit, die Sie
unbewertet lassen, zählt auch hier nicht. Anders als die Sitzungszeit bleibt sie erhalten.
Jede Antwort speichert sie zusammen mit der Statistik, sie ist also auch nach dem Schließen
und erneuten Öffnen des Programms noch da; das Laden einer Sitzungsdatei bringt die Zeit
zurück, die diese Datei enthält; und auf null zurück geht sie nur, wenn die aktuelle
Statistik gelöscht wird, wie es **Aktuelle Statistik löschen...** tut. Sie ist eine einzige Zahl für die ganze Lern-Datei, gleich in welcher
Richtung Sie gefragt werden. Der Bildschirm [Statistik](09-statistics.md#bersicht) zeigt
dieselbe Zahl nach **Korrekte Versuche**.

Die Anzeige **Allzeit**, die letzte dieser Optionen in den
[Einstellungen](11-settings.md#lernoptionen), ist die Lernzeit der
[Allzeit-Statistik](09-statistics.md#die-zwei-statistiken) der Lern-Datei: jede Sitzung,
seit diese Aufzeichnung Zeit erfasst, genau wie die **Sitzungszeit** gezählt und mit ihr
mitlaufend. Sie ist die einzige Zahl der Allzeit-Statistik, die während einer Sitzung zu
sehen ist. Jede Antwort speichert sie in die Allzeit-Datei der Lern-Datei, auch eine mit
**Nicht zählen** bewertete; das Löschen der aktuellen Statistik lässt sie unberührt, und
auf null zurück setzt sie nur **Allzeit-Statistik löschen...**. Allzeit-Dateien früherer
Programmversionen enthalten keine Zeit, die Anzeige **Allzeit** zählt also erst ab der
Version, die sie erfasst, und kann kleiner sein als Ihre tatsächliche Vorgeschichte mit
der Lern-Datei. Lässt sich die Allzeit-Datei nicht schreiben, fehlt ihr die Zeit genau
wie die Antworten, und die Sitzung geht weiter. Der Bildschirm
[Statistik](09-statistics.md#bersicht) zeigt sie im Bereich **Allzeit** nach **Korrekte
Versuche**.

**Versuche**, **Beherrscht**, **Übrig** und **Korrekt** beschreiben jeweils **die ganze
Lern-Datei in der Richtung, in der diese Sitzung fragt** — nicht die Sitzung und nicht den
Einheitenbereich. (Die folgenden Anzeigen sind bewusst enger: **Einheit korrekt** gilt
nur dieser einen Einheit, **Einheitszeit** misst diese eine Einheit und beginnt mit jeder
neu, und **Sitzungszeit** gilt nur dieser Sitzung. Allein **Statistikzeit** und
**Allzeit** reichen weiter: über die ganze Lern-Datei, beide Richtungen zusammen.) Ein eingeschränkter Bereich
verkleinert, was Sie gefragt werden, nie das,
was gezählt wird; die
vier nebeneinanderstehenden Zahlen beschreiben also immer dieselbe Menge: eine Sitzung über
die Einheiten 5–10 einer Datei mit 200 Einheiten weist **Beherrscht** und **Übrig**
weiterhin von allen 200 aus (**Übrig** zeigt dann eine zweite Zahl, siehe unten). Ist
unter **Abfragerichtung** eine der beiden Richtungen der Maske gewählt, zählen sie nur
diese; bei **Beide** jede Einheit in beiden Richtungen.

**Übrig** zeigt eine zweite Zahl, wenn die Sitzung weniger als die ganze Lern-Datei
abfragt — einen Einheitenbereich oder
[Nur schwierige Einheiten](#nur-schwierige-einheiten-abfragen): **Übrig: 120 (4)**
heißt, 120 Fragen der Lern-Datei sind noch nicht beherrscht, und 4 davon liegen in dem,
was diese Sitzung abfragt. Auf diese zweite Zahl kommt es an: Der Drill-Modus endet
genau dann mit „alles beherrscht“, wenn sie 0 erreicht. Ob sie erscheint, wird beim Start der
Sitzung entschieden; die Anzeige behält ihre Form also, bis die Sitzung endet.
Beide Zahlen zählen Fragen, bei **Beide** zählt eine Einheit also einmal je Richtung. Das
Stufenlernen hat kein **Übrig**.

Mit der Maus über einer dieser Anzeigen lesen Sie, was sie zählt.

**Versuche** und **Korrekt** werden aus der Statistik der Lern-Datei gelesen — es sind
keine Zähler für die aktuelle Sitzung. Sie beginnen mit dem, was bereits verzeichnet ist,
behalten ihren Wert, wenn Sie eine Sitzung verlassen und eine neue starten, und sind auch
nach dem Schließen und erneuten Öffnen des Programms noch da. Damit sind es dieselben
Zahlen, die der Bildschirm [Statistik](09-statistics.md) als **Abfrage-Versuche** und
**Korrekte Versuche** ausweist, sofern dessen Schalter **Richtung** zur Sitzung passt:
**Kombiniert** bei **Beide**, sonst **Abfragerichtung 1** bzw. **Abfragerichtung 2**. (Der
Bildschirm öffnet sich auf **Abfragerichtung 1**, zum Vergleichen also umschalten.) Es
gibt somit nur einen Satz Zahlen, dem Sie trauen müssen. Beim Laden einer anderen
Lern-Datei erscheinen deren eigene Gesamtwerte und nichts aus der vorherigen. Ein mit
**Nicht zählen** bewerteter Versuch verzeichnet nichts und bewegt sie deshalb ebenfalls
nicht.

## Unterbrechen und weitermachen

`Esc` führt Sie zum Arbeitsbereich, ohne die Sitzung zu beenden: Sie ist
**unterbrochen** und bleibt genau so, wie Sie sie verlassen haben — die Karte auf dem
Bildschirm, ob ihre Antwort schon gezeigt war, was Sie getippt hatten, die noch
ausstehenden Fragen in ihrer Reihenfolge und die **Sitzungszeit**. Dasselbe geschieht,
wenn Sie mitten in einer Sitzung zu einem anderen Bildschirm wechseln: zur
**Eingabe-Maske**, zur **Statistik**, zum **Lexikon**, zu den Optionen-Bildschirmen.
**Lern ▸ Fortsetzen** bringt Sie zurück zur Karte, bei der Sie waren, ebenso
**Fortsetzen** auf **Übung einrichten**. **Einmal durchgehen** macht mit der nächsten
Frage in seiner Reihenfolge weiter, nicht mit der ersten.

Ändern Sie die Lern-Datei, während Sie weg sind, etwa in der **Eingabe-Maske**, übernimmt
die Sitzung die Änderungen, wenn Sie zurückkommen:

- Die Karte, bei der Sie waren, behält ihren Platz, auch wenn davor Einheiten eingefügt
  oder gelöscht wurden. Haben Sie ihre Einheit geändert, beginnt sie mit dem neuen
  Inhalt wieder bei ihrer Frage, und für die begonnene Antwort wird nichts verzeichnet.
  Haben Sie sie gelöscht, geht die Sitzung mit der nächsten Frage weiter.
- **Einmal durchgehen** behält seine Reihenfolge. Fragen, deren Einheit Sie gelöscht
  haben, überspringt es, und neu hinzugefügte Einheiten warten auf Ihre nächste Sitzung.
- **Drill-Modus** und **Stufenlernen** fragen aus der Lern-Datei, wie sie jetzt ist;
  neue und geänderte Einheiten sind also dabei wie in einer neuen Sitzung. Ein
  Einheitenbereich, der bis zur letzten Einheit reichte, tut das weiterhin, sodass am
  Ende angefügte Einheiten dazugehören. **Endlos-Modus** nimmt neue Einheiten auf,
  sobald er seinen Bereich einmal durchlaufen hat.

Als Änderung zählt ein geändertes Feld oder eine andere Kategorie. Eine Einheit als
schwierig zu kennzeichnen oder die Kennzeichnung zu entfernen, zählt nicht.

Solange Sie weg sind, tun die Tasten der Sitzung nichts, nichts wird vorgelesen, und die
**Einheitszeit** steht still; wenn Sie zurückkommen, läuft sie dort weiter, wo sie
stehen geblieben ist. Sie steht auch still, solange ein Dialog über der Karte offen ist,
das **Benutzerhandbuch** (`F1`) eingeschlossen. Die **Sitzungszeit** zählt also nur Zeit,
in der Sie lernen.

Wirklich zu Ende ist eine Sitzung nur, wenn:

- nichts mehr zu fragen übrig ist (siehe [Abschluss](#abschluss));
- Sie auf **Übung einrichten** **Neue Sitzung starten** drücken;
- eine andere Lern-Datei die geöffnete ersetzt;
- Sie **Aktuelle Statistik löschen...** oder **Statistik laden...** bestätigen (siehe
  [Statistik](09-statistics.md)). **Allzeit-Statistik löschen...** beendet sie nicht;
- Sie das Programm schließen. Eine unterbrochene Sitzung übersteht das Schließen des
  Programms nicht.

Alles, was auf das Ende einer Sitzung wartet, wartet auf dieses wirkliche Ende, darunter
die [automatisch gefundenen schwierigen Einheiten](#automatisch-gefundene-schwierige-einheiten):
Unterbrechen fügt keine automatischen Kennzeichnungen hinzu. Im Drill-Modus geht selbst
bei einer beendeten Sitzung nichts verloren, denn der Pool wird beim nächsten Start aus
der Statistik neu aufgebaut.

## Eine Einheit als schwierig kennzeichnen

Macht Ihnen eine Einheit Mühe, halten Sie das in dem Moment fest, in dem Sie es merken:
Drücken Sie `F12` oder klicken Sie auf die Schaltfläche **Schwierig** neben den übrigen
Schaltflächen der Sitzung. Das geht beim Antworten ebenso wie nach dem Anzeigen der
Antwort, und es bewertet nichts, deckt nichts auf und geht nicht weiter — die Karte
bleibt genau, wo sie war.

Eine Einheit ist **in einer Abfragerichtung** schwierig: Ein Wort kann schwer
hervorzubringen und leicht zu erkennen sein. `F12` und die Schaltfläche wirken immer auf
die Richtung, in der Sie gerade gefragt werden, und lassen die andere Richtung genau, wie
sie war.

Ist die Einheit in der gefragten Richtung schwierig, zeigt ihre Kopfzeile ein Abzeichen.
Über die andere Richtung sagt es nichts. Es zeigt, wer sie gekennzeichnet hat — eine
Fahne für Ihre manuelle Kennzeichnung, ein Funkeln für die automatische oder beide —,
gefolgt von **Schwierig**. Mit der Maus darüber lesen Sie, welche es ist:

- **Manuelle Kennzeichnung** — Sie selbst.
- **Automatische Kennzeichnung** — das Programm, anhand der Allzeit-Statistik der
  Einheit (siehe
  [Automatisch gefundene schwierige Einheiten](#automatisch-gefundene-schwierige-einheiten)).
- **Manuelle und automatische Kennzeichnung** — beide.

Die Schaltfläche **Schwierig** ist gefüllt, solange die Einheit in der gefragten
Richtung schwierig ist. `F12` (oder die Schaltfläche) hebt ihre Schwierigkeit dann in
dieser Richtung ganz auf — die automatische Kennzeichnung ebenso wie Ihre eigene —, denn
„nicht schwierig“ heißt nicht schwierig. Ist die Einheit in dieser Richtung nicht
schwierig, setzt es dort Ihre manuelle Kennzeichnung.

Trug die Einheit in dieser Richtung eine automatische Kennzeichnung, lässt sich ein
versehentlicher Tastendruck rückgängig machen: `F12` durchläuft dann drei Zustände. Der
erste Druck lässt keine Kennzeichnung übrig, der zweite setzt Ihre manuelle
Kennzeichnung, und der dritte bringt die Kennzeichnungen zurück, die der erste entfernt
hat, genau wie sie waren — die automatische, oder Ihre manuelle und die automatische,
wenn es beide hatte. Ein vierter Druck beginnt von vorn. Die eigene Kennzeichnung des
Programms zurückzubringen gilt nicht als manuelles Setzen. Der Durchlauf gilt, solange
die Karte auf dem Bildschirm ist; wird die Einheit später wieder gefragt, beginnt er mit
den Kennzeichnungen, die die Lern-Datei dann enthält. Eine Richtung ohne automatische
Kennzeichnung wechselt einfach zwischen keiner Kennzeichnung und Ihrer manuellen.

Die Kennzeichnung gehört zur Einheit und steht in der Lern-Datei; das Löschen einer der
beiden Statistiken entfernt sie also nicht. Sie wird **sofort** in die Datei
geschrieben, nicht erst beim nächsten Speichern, damit ein vergessenes Speichern oder
ein Absturz Ihr Urteil nicht verliert. Daraus folgt zweierlei:

- Eine Kennzeichnung ist keine Bearbeitung: das Datum **Zuletzt bearbeitet** im
  Arbeitsbereich ändert sich nicht.
- Geschrieben wird die ganze Lern-Datei. Haben Sie in derselben Sitzung in der
  **Eingabe-Maske** etwas geändert, wird diese Änderung mit der Kennzeichnung
  gespeichert — und sie verschiebt **Zuletzt bearbeitet** sehr wohl.

Lässt sich die Datei nicht schreiben — sie ist schreibgeschützt, oder ihr Ordner ist
verschwunden —, nennt eine Meldung die Datei, und die Sitzung geht weiter. Die
Kennzeichnung ist dann nur im Speicher: Wählen Sie **Datei ▸ Lerneinheiten speichern**,
sobald die Datei wieder beschreibbar ist, sonst geht die Änderung beim Schließen des
Programms verloren.

Ältere Versionen von Learn Anywhere öffnen eine Lern-Datei mit Kennzeichnungen, verwerfen
aber alle Kennzeichnungen, wenn sie sie speichern. Aktualisieren Sie jeden Computer, auf
dem Sie Ihre Lern-Dateien bearbeiten.

## Automatisch gefundene schwierige Einheiten

Immer wenn eine Lernsitzung wirklich endet — nichts mehr zu fragen, Sie drücken **Neue
Sitzung starten**, eine andere Lern-Datei ersetzt sie, oder Sie schließen das Programm
(siehe [Unterbrechen und weitermachen](#unterbrechen-und-weitermachen)) —, sucht Learn
Anywhere in der Lern-Datei nach Einheiten, die Sie immer
wieder falsch beantworten, und gibt ihnen die automatische Kennzeichnung. Die Regel
lautet: Eine Einheit ist schwierig, wenn Sie sie **mindestens zweimal** und **in
mindestens einem Drittel der Fälle** falsch beantwortet haben, und — falls Sie sie noch
nie richtig beantwortet haben — erst nach **mindestens sechs Versuchen**. Das sind die
Standardwerte: Alle drei Zahlen lassen sich ändern und die Prüfung lässt sich ausschalten,
unter [Schwierige Einheiten](11-settings.md#schwierige-einheiten).

- Beurteilt wird jede Einheit allein nach ihrer eigenen **Allzeit-Statistik**, nie danach,
  wie es im Rest der Lern-Datei läuft. Das Löschen der aktuellen Statistik macht die
  Suche also nicht blind, und eine Lern-Datei, die Sie nie geübt haben, erhält keine
  Kennzeichnungen.
- Jede Abfragerichtung wird nach ihrer eigenen Statistik beurteilt, und die
  automatische Kennzeichnung wird nur in der Richtung gesetzt, die die Regel erfüllt;
  eine Einheit, die in beiden Richtungen schwierig ist, erhält sie in beiden.
- Antworten im Stufenlernen zählen nur, wenn sie auf Stufe 0 gegeben wurden, ganz ohne
  Hilfe; Antworten mit Unterstützung auf den anderen Stufen zählen nicht.
- Es kommen nur Kennzeichnungen hinzu. Eine Einheit, die Sie inzwischen können, behält
  ihre automatische Kennzeichnung, bis Sie sie entfernen — mit `F12`, mit
  **Kennzeichnung entfernen** in der
  [Einheitenliste](09-statistics.md#einheitenliste--wonach-erneut-gebt-werden-sollte)
  oder für die ganze Lern-Datei mit
  [Automatische Kennzeichnungen neu berechnen...](09-statistics.md#kennzeichnungen-neu-berechnen-und-entfernen).
- Die Lern-Datei wird nur geschrieben, wenn eine Kennzeichnung hinzukam, und wie das
  Kennzeichnen ist das keine Bearbeitung: **Zuletzt bearbeitet** ändert sich nicht. Lässt
  sich die Datei nicht schreiben, nennt eine Meldung sie; Ihre Statistik ist davon nicht
  betroffen.

## Nur schwierige Einheiten abfragen

Schalten Sie auf dem Einrichtungsbildschirm **Nur schwierige Einheiten** ein, um nur die
schwierigen Einheiten gefragt zu werden — jene mit einer der beiden Kennzeichnungen,
Ihrer eigenen oder der des Programms. Jede Einheit wird nur in der Abfragerichtung
gefragt, in der sie schwierig ist: Bei **Beide** wird eine Einheit, die nur in einer
Richtung schwierig ist, nie in der leichten Richtung gefragt. Das wirkt in jedem Modus:
Es schränkt ein, was der Modus fragen würde, innerhalb des Einheitenbereichs. Die
Kennzeichnungen überdauern die Statistik; Sie können also die Statistik für einen
frischen Durchgang löschen und dann in derselben Lern-Datei nur die Wörter üben, die
Ihnen Mühe gemacht haben.

- Eine gemeisterte Einheit scheidet wie gewohnt aus der Sitzung aus, behält aber ihre
  Kennzeichnung. Wenn Sie sicher sind, dass Sie sie können, entfernen Sie sie mit `F12`.
- Eine Einheit, deren Kennzeichnung Sie während der Sitzung mit `F12` entfernen, wird
  nicht mehr gefragt, und entfernen Sie die letzte, endet die Sitzung mit „Keine
  schwierigen Einheiten mehr abzufragen.“, statt zu behaupten, Sie beherrschten alle.
- **Versuche**, **Beherrscht** und **Korrekt** beschreiben weiterhin die ganze Lern-Datei,
  genau wie bei einem eingeschränkten Einheitenbereich; **Übrig** zeigt die Zahl der
  Lern-Datei und dahinter, was dieser Sitzung noch bleibt, etwa **Übrig: 120 (4)**.
- Ist keine Einheit im Bereich in der gewählten Abfragerichtung schwierig, sagt die
  Einrichtung das, und **Sitzung starten** bleibt gesperrt, bis Sie die Option
  ausschalten, den Bereich erweitern, eine andere Richtung wählen oder eine Einheit
  kennzeichnen. Solange Sie in **Erste Einheit** oder **Letzte Einheit** noch tippen,
  wartet sie damit, bis Sie das Feld verlassen oder `Enter` drücken; so wird die 5 auf
  dem Weg zur 50 nicht für sich allein beurteilt.
- Die Option zeigt, wie groß die Abfrage wird, in Einheiten: **(3)**, wenn der Bereich
  jede in der gewählten Abfragerichtung schwierige Einheit enthält (mit **Alle
  Einheiten verwenden ({count})** immer), **(1/3)**, wenn er einige auslässt — eine von den drei
  schwierigen Einheiten der Lern-Datei. Bei **Beide** zählt eine Einheit, die in einer der beiden Richtungen
  schwierig ist, einmal. Die Zahl folgt **Erste Einheit**, **Letzte Einheit** und der
  Abfragerichtung, während Sie sie ändern, und ihr Tooltip erklärt sie.
- Die Option wird wie die übrigen Einstellungen der Einrichtung gespeichert.

## Abschluss

Sowohl Einmal durchgehen als auch der Drill-Modus enden, wenn nichts mehr zu fragen
übrig ist — der Drill-Modus, wenn alles gemeistert ist, Einmal durchgehen nach der
letzten Einheit. Eine Sitzung mit
[Nur schwierige Einheiten](#nur-schwierige-einheiten-abfragen), der die Einheiten
ausgehen, weil Sie der letzten schwierigen die Kennzeichnung entfernt haben, meldet
stattdessen „Keine schwierigen Einheiten mehr abzufragen.“ In beiden Fällen können Sie
**Sitzung erweitern** (oder `Enter`) drücken, um über das
Ende hinaus weiterzumachen, statt dort aufzuhören.

Das Ende der Sitzung behält die Zeile mit den Zahlen, die Sie über der Karte verfolgt
haben, mit denselben Feldern und denselben Zeitfeldern, so wie sie nach Ihrer letzten
Antwort standen. Darunter folgen die Meldung, **Sitzung erweitern** und **Schließen**
(`Esc`), das Sie zum Arbeitsbereich zurückbringt.

Mit [Tauziehen](16-games.md#tauziehen) folgt ein eigener Kasten, der den Namen des
Spiels trägt, **Spiel: Tauziehen**. Er zeigt **Gewonnene Runden**, **Verlorene Runden**
und **Unentschiedene Runden**. Wurde die letzte Runde begonnen, aber nicht beendet, fügt
der Kasten eine Zeile nach der Seite hinzu, auf der das Seil steht: **Unbeendete Runde:
Sie liegen vorn**, **Unbeendete Runde: Sie liegen hinten** oder **Unbeendete Runde:
ausgeglichen**. Diese Zeile zeigt nur, wo Sie aufgehört haben: **Sitzung erweitern**
setzt dieselbe Runde von dort aus fort. Wählen Sie vor dem erneuten Start ein anderes
**Spiel**, ist es stattdessen eine neue Sitzung: mit dem neuen Spiel oder keinem, und die
**Sitzungszeit** beginnt bei null. Eine Runde ohne eine einzige Bewertung ist noch
keine Runde und bekommt keine Zeile.

Mit [Eroberung](16-games.md#eroberung) trägt der Kasten den Titel **Spiel: Eroberung**.
Er zeigt die Reihe der Gebiete, wie die Sitzung sie hinterlassen hat, ohne Bewegung, in
der **Bildgröße** **Mittel**, gleich welche die Leiste benutzte, daneben die Übersicht
ihrer Fragen und darunter die Zeile, die sie zählt, zum Beispiel **Erobert 3 · Im
Vormarsch 2 · Umkämpft 1 · Neutral 4**. Zeigen Sie auf ein Gebiet, erscheint wie in der
Leiste sein Tooltip. In einem Fenster, das für die Übersicht neben der Reihe zu schmal
ist, lässt der Kasten die Übersicht weg; ist es für die Reihe selbst zu schmal, zeigt der
Kasten stattdessen die Gebiete im Kleinformat neben den Zahlen, wie die kompakte Leiste.

Das Ergebnis des Spiels zählt nie zu Ihrer Statistik, und steht **Spiel** auf **Kein**,
gibt es keinen Kasten.

Mit dem Ende ist die Sitzung beendet; verlassen Sie diesen Bildschirm, gibt es also nichts,
wohin Sie zurückkehren könnten: **Lern ▸ Mit letzten Einstellungen lernen** startet dann
eine neue.

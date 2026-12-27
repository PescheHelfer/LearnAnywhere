# Spiele

Zu einer Lernsitzung kann ein kleines Spiel gehören, das darauf reagiert, wie Sie
antworten. Das Spiel schaut nur zu: Es ändert nie, welche Frage gestellt wird, wie Ihre
Antwort beurteilt wird, was in der Statistik festgehalten wird oder wann die Sitzung
endet. Gewinnen oder Verlieren entscheidet nichts über Ihr Lernen.

## Ein Spiel wählen

Auf **Übung einrichten** bietet das Feld **Spiel** neben **Modus** die Wahl zwischen
**Kein**, der Voreinstellung, **Tauziehen** und **Eroberung**. Mit **Kein** sieht der
Sitzungsbildschirm genau so aus, als gäbe es keine Spiele.

Die Wahl wird gemerkt wie die anderen Einstellungen der Übung: **Lern ▸ Mit letzten
Einstellungen lernen** verwendet sie, und ebenso der nächste Programmstart. Eine Sitzung
behält das Spiel, mit dem sie begonnen hat. Ändern Sie das Feld auf **Übung einrichten**,
während eine Sitzung besteht, ist **Fortsetzen** nicht verfügbar, bis Sie entweder **Neue
Sitzung starten** drücken, was das neue Spiel spielt, oder das Feld zurückstellen; siehe
[Eine Sitzung einrichten](06-learning-sessions.md#eine-sitzung-einrichten). Die anderen
Felder berühren das Spiel nicht: Auf **Übung einrichten** geändert, übernimmt sie
**Fortsetzen**, und das Spiel und seine Runde gehen weiter. **Sitzung erweitern** mit
einem anderen Spiel ist ebenfalls eine neue Sitzung. Beide Spiele funktionieren in jedem
Modus, in jedem nach denselben Regeln.

## Tauziehen

Sie und ein Gegner ziehen an einem Seil. Jede Karte, die Sie bewerten, bewegt es:

- **Richtig** zieht es einen Schritt zu Ihnen, **Falsch** einen Schritt zum Gegner.
- **Nicht zählen** bewegt nichts und zählt nicht für die Runde.
- Es zählt, wie Sie eine Karte bewerten, nicht das Urteil des Programms: Ein
  Beinahe-Treffer, den Sie mit **Nah genug** annehmen, zählt als richtig, und eine
  richtige Antwort, die Sie mit **Eigentlich falsch** bewerten, als falsch. Eine falsche
  Antwort zählt auch dann als falsch, wenn **Falsch-Antworten begrenzen** sie aus der
  Statistik heraushält.
- Beim Stufenlernen zählt jede Stufe gleich.

Eine **Runde** endet, sobald das Seil vier Schritte weit gezogen ist: auf Ihrer Seite
gewinnen Sie sie, auf der Seite des Gegners verlieren Sie sie. Eine Runde, die zehn
Bewertungen erreicht, ohne so weit zu kommen, entscheidet die Seite, auf der das Seil
steht; steht es in der Mitte, ist sie unentschieden. Die nächste Runde beginnt sofort,
mit dem Seil wieder in der Mitte.

Das Seil bewegt sich, wenn Sie **Weiter** drücken, nicht schon, wenn Sie mit `F5`–`F7`
eine Bewertung wählen: Bis Sie weitergehen, können Sie es sich noch anders überlegen.

## Eroberung

Die Fragen der Sitzung sind Boden, den es zu gewinnen gilt. Beim Start der Sitzung werden
die Fragen, die sie stellen kann, so gleichmäßig wie möglich auf eine Reihe von höchstens
zehn sechseckigen Gebieten verteilt: zehn Gebiete bei zehn Fragen oder mehr, darunter
eines pro Frage. Im Drill-Modus und beim Stufenlernen gehört eine Frage, die Sie schon
beherrschen, nicht dazu.

- Eine Frage nimmt ihren Platz im ersten Gebiet mit freiem Platz ein, wenn Sie sie zum
  ersten Mal bewerten, und behält ihn für den Rest der Sitzung. So füllen sich die Gebiete
  von links nach rechts, in der Reihenfolge, in der Ihnen die Fragen begegnen.
- Jede Frage ist nach Ihrer letzten Bewertung **richtig** oder **falsch**, oder **offen**,
  solange keine richtige oder falsche Bewertung über sie entschieden hat. **Nicht
  zählen** lässt sie, wie sie war: Eine Frage, die Sie beim ersten Mal mit **Nicht
  zählen** bewerten, nimmt ihren Platz ein, bleibt aber offen.
- Im **Drill-Modus** und beim **Stufenlernen**, die enden, sobald jede Frage beherrscht
  ist, ist eine richtige Frage noch nicht **beherrscht**: Beherrscht wird sie, wenn die
  Statistik sie als beherrscht zählt, nach derselben Regel, die sie aus den Fragen
  nimmt, die der Modus noch stellt (beim Stufenlernen beim freien Abruf). Bis dahin ist
  sie richtig. Eine falsche Antwort macht auch eine beherrschte Frage wieder falsch;
  beherrscht zu sein, macht nie eine falsche oder offene Frage grün. Bei **Einmal
  durchgehen** und im **Endlos-Modus**, die beherrschte Fragen weiter stellen, kennt die
  Reihe kein „beherrscht“: Weiter als richtig kommt eine Frage dort nicht.
- Eine Frage, der Sie wieder begegnen, ändert ihren eigenen Anteil und nimmt nie einen
  zweiten Platz ein: Beantworten Sie eine falsche richtig, gewinnt das Gebiet sie zurück.
- Wie beim Tauziehen zählt, wie Sie eine Karte bewerten; eine falsche Antwort, die
  **Falsch-Antworten begrenzen** aus der Statistik heraushält, zählt trotzdem als falsch;
  beim Stufenlernen zählt jede Stufe gleich; und nichts bewegt sich, bevor Sie
  **Weiter** drücken.

Die Reihe folgt den Fragen, die die Sitzung stellen kann, wenn sie sich ändern:
**Sitzung erweitern** mit einem größeren Bereich, **Fortsetzen** unter **Übung
einrichten** nach geänderten Einstellungen oder einem anderen Modus, eine Einheit, die
Sie als schwierig kennzeichnen oder deren Kennzeichnung Sie entfernen, während **Nur
schwierige Einheiten** eingeschaltet ist, und Einheiten, die Sie in einer Pause
hinzufügen, bearbeiten oder löschen. Was schon einen Platz hat, bewegt sich nicht:

- Eine neue Frage fügt einen Platz hinzu: ein neues Gebiet am Ende, solange es weniger
  als zehn sind, sonst einen Platz mehr im Gebiet mit den wenigsten Plätzen.
- Eine Frage, die wegfällt, bevor Sie sie bewertet haben, gibt ihren Platz zurück. Eine
  bewertete behält Platz und Zustand, so wie eine Frage, die Sie im Drill-Modus
  beherrschen. Eine richtige Frage, die wegfällt, bevor sie beherrscht war, etwa weil
  Sie den Bereich verkleinert haben, bleibt für den Rest der Sitzung richtig.
- Die Fragen einer bearbeiteten Einheit behalten Platz und Zustand. Die Fragen einer
  gelöschten Einheit verlassen die Reihe, und ein Gebiet ohne Plätze verschwindet.

Jedes Gebiet füllt sich von oben mit seinen richtigen Fragen und von unten rot mit
seinen falschen, dazwischen grau mit den offenen. Im Drill-Modus und beim Stufenlernen
ist oben grün für die beherrschten Fragen, darunter blau für die richtigen, die noch
nicht beherrscht sind; bei Einmal durchgehen und im Endlos-Modus sind richtige Fragen
grün. Unter der Reihe zählt eine Zeile die Gebiete nach ihrem Zustand, zum Beispiel
**Erobert 3 · Im Vormarsch 2 · Umkämpft 1 · Neutral 4**:

- **Erobert**: Jede Frage des Gebiets hat das Höchste erreicht, das sie erreichen kann:
  beherrscht im Drill-Modus und beim Stufenlernen, richtig bei Einmal durchgehen und im
  Endlos-Modus. Im Drill-Modus und beim Stufenlernen wird die Reihe also erst ganz grün,
  wenn die Sitzung fertig ist.
- **Im Vormarsch**: Einige sind richtig oder beherrscht, keine ist falsch, und noch
  nicht alle haben das Höchste erreicht. Ein Gebiet, dessen Fragen alle richtig, aber
  nicht alle beherrscht sind, ist noch im Vormarsch.
- **Umkämpft**: Mindestens eine ist falsch. Eine falsche Antwort ist nie endgültig,
  darum ist selbst ein Gebiet, dessen Fragen alle falsch sind, umkämpft und nicht
  verloren.
- **Neutral**: Alle sind offen.

Die Zeile zählt Gebiete, nie Fragen oder Versuche; sie ist also keine Statistik. Endet
eine Sitzung früh, bleiben die Gebiete, die Sie nie erreicht haben, grau.

## Die Spielleiste

Während der Sitzung zeigt eine Leiste über der Karte das Spiel. Sie bleibt stehen,
während die Karte darunter rollt; auf **Übung einrichten** und nach dem Ende der Sitzung
wird sie nicht angezeigt. Sie liegt auf dem Hintergrund der Sitzung und hält sich an die
Ränder der Karte, sodass das Bild über der Karte steht, ob **Optionen ▸ Zentrierter
Inhaltsrahmen** eingeschaltet ist oder nicht.

Die Leiste zeigt ein Bild der beiden Mannschaften. Ihre Mannschaft, in Grün, zieht von
rechts, die gegnerische von links, jede hinter ihrer eigenen Linie und Fahne, und die
kleine Fahne am Seil zeigt, wo es gegenüber der gestrichelten Markierung in der Mitte
steht.

Mit **Eroberung** zeigt die Leiste stattdessen die Reihe der Gebiete, beginnend am linken
Rand der Karte, darunter die Zeile, die sie zählt. Beide ändern sich, wenn Sie **Weiter**
drücken. Jedes Gebiet ist ein Sechseck mit einem Umriss in der Textfarbe, und dünne Linien
in derselben Farbe trennen sein Grün, Blau, Grau und Rot, sodass die Bereiche auch ohne
Farbe auseinanderzuhalten sind. Die Fläche jedes Bereichs entspricht seinem Anteil an den Fragen
des Gebiets, und ein Bereich mit auch nur einer Frage bleibt immer sichtbar. Zeigen Sie
auf ein Gebiet oder halten Sie es gedrückt, so zählt ein Tooltip auf, was es enthält, von
oben nach unten wie im Bild, zum Beispiel **Gebiet 4**, **8 Fragen**, **2 beherrscht**,
**1 richtig**, **3 offen** und **2 falsch**; die Zeile „beherrscht“ erscheint nur im
Drill-Modus und beim Stufenlernen. Jede seiner Bereichszeilen beginnt mit einem kleinen
Gebiet in der Farbe dieses Bereichs. Solange der Zeiger auf einem Gebiet ruht, wird
dessen Umriss kräftiger, und ein Bildschirmleser liest jedes Gebiet ebenso vor. Gebiete erhalten nie den Tastaturfokus, sodass die Eingabe Ihrer
Antwort und die Bewertungstasten funktionieren, wo auch immer der Zeiger ruht. Wo die
Zählzeile nicht Platz hat, verkürzt sie sich auf vier farbige Sechsecke, jedes mit seiner
Zahl: grün gefüllt für erobert, grün umrandet für im Vormarsch, rot für umkämpft und grau
für neutral. Ein Bildschirmleser liest jedes davon in Worten vor.

Rechts neben der Reihe zählt eine Übersicht die Fragen aller Gebiete nach Bereichen,
jede Zahl mit einem kleinen Gebiet in der Farbe ihres Bereichs: im Drill-Modus und beim
Stufenlernen **beherrscht**, **richtig**, **offen** und **falsch**, zum Beispiel 11
**beherrscht**, 11 **richtig**, 9 **offen** und 9 **falsch**; bei Einmal durchgehen und
im Endlos-Modus **richtig** in Grün, **offen** und **falsch**. **Offen** zählt auch die
Fragen, die noch nicht gestellt wurden, sodass die Zahlen immer die Fragen aller Gebiete
ergeben. Die Übersicht ändert sich wie die Zählzeile, wenn Sie **Weiter** drücken. Wo
zwei Zeilen ihres Textes neben dem Bild Platz haben, etwa bei **Mittel** und **Groß**,
steht sie in zwei Reihen, sonst in einer Zeile. Sie ist nur eine Legende und weicht: Wo
die Reihe nicht mehr daneben Platz hätte, verschwindet die Übersicht, und sie macht das
Bild nie kleiner. Die kompakte Leiste hat keine Übersicht. Ein Bildschirmleser liest sie
als ein Element vor, zum Beispiel **Fragen: 11 beherrscht, 11 richtig, 9 offen, 9
falsch**.

Drücken Sie **Weiter**, gleitet das Seil an seinen neuen Platz. Endet eine Runde, gleitet
es weiter bis zur Linie, die Sieger springen vor Freude (nach einem Unentschieden pulsiert
die Markierung in der Mitte), und danach kehrt es in die Mitte zurück. Nichts davon hält
Sie je auf: Die Zeile darunter zeigt den neuen Stand sofort, und gehen Sie weiter, bevor
das Bild nachgekommen ist, steuert es direkt die neueste Stellung an.

Bei der Eroberung füllt sich das Gebiet, das Sie eben verändert haben, mit **Weiter**
gleitend neu, während sein Umriss kurz aufleuchtet: grün bei einer richtigen Antwort,
rot bei einer falschen. Die richtige Antwort, mit der eine Frage beherrscht wird, füllt
ihr Gebiet direkt grün, mit demselben grünen Leuchten. Eine Frage, die wieder gleich
bewertet wird, ändert keine Füllung; der Umriss ihres Gebiets pulsiert dann nur schwach,
und **Nicht zählen** zeigt gar nichts. Gebiete, die hinzukommen oder wegfallen, weil sich
die Fragen geändert haben, die die Sitzung stellen kann, stehen sofort an ihrem Platz,
ebenso eine Frage, die ohne eigene Antwort beherrscht wird oder es nicht mehr ist, etwa
nachdem Sie unter **Übung einrichten** die **Beherrschungsschwelle (%)** geändert haben. Auch das hält Sie nie
auf: Die Zählzeile ändert sich sofort, und die nächste Karte wartet nicht auf die Reihe.

Unter dem Bild liest eine Zeile das Spiel in drei Teilen vor: links die Runde, zum
Beispiel **Runde 3**; in der Mitte für jede der zehn Bewertungen der Runde ein Zeichen;
rechts die bisher gewonnenen, verlorenen und unentschiedenen Runden, zum Beispiel
**Gewonnen 2 · Verloren 1 · Unentschieden 0**. Die Zeichen sind ein Kreis in der Farbe
Ihrer Mannschaft für jede richtige, ein Quadrat in der Farbe der Gegner für jede falsche
und ein leerer Ring für jede, die noch aussteht. Zeigen Sie auf sie, so zählt ein Tooltip
sie auf. Wo die Wörter nicht Platz haben, verkürzt sich die Runde auf **R3** und der
Spielstand auf einen Pokal, ein Kreuz und ein Gleichheitszeichen mit den gewonnenen,
verlorenen und unentschiedenen Runden. Ein Bildschirmleser liest die ganze Zeile in
Worten vor.

Das Bild ist so hoch, wie **Bildgröße** es festlegt, und behält diese Höhe, wenn Sie
zoomen; der Text darunter folgt dem Zoom. In einem Fenster, das für die gewählte Größe zu
niedrig ist, nimmt die Leiste die nächstkleinere Größe, die Platz hat. In einem
schmaleren Fenster wird zuerst das Bild schmaler, bevor etwas anderes weicht. Die Sechsecke
der Eroberung behalten dagegen ihre Größe: In einem schmaleren Fenster rücken sie zuerst
enger zusammen, dann nimmt die Reihe die nächstkleinere Größe, und unterhalb von **Klein**
wird die Leiste kompakt.

In einem Fenster, das selbst für **Klein** zu niedrig oder schmaler als 280 Pixel ist
(bei größerem Zoom liegt die Grenze höher), wird die Leiste von selbst **kompakt**: Bild
und Zeichen weichen, und eine Zeile bleibt. Sie beginnt mit einer kleinen Anzeige, einer
Reihe von Punkten von der Linie der Gegner bis zu Ihrer, auf der die Stelle des Seils in
der Farbe der Seilfahne leuchtet, gefolgt vom Spielstand, zum Beispiel **Runde 3 · 5/10
· Gewonnen 2 · Verloren 1 · Unentschieden 0**, mit den Bewertungen, die die Runde von
ihren zehn verbraucht hat. In einem schmalen Fenster verkürzt sich der Text auf **R3 ·
5/10**, gefolgt von Pokal, Kreuz und Gleichheitszeichen. Mit Eroberung zeigt die kompakte
Leiste die Gebiete im Kleinformat, gefolgt von der Zeile, die sie zählt, verkürzt auf die
farbigen Sechsecke, wo die Wörter nicht Platz haben.

Das Spiel dauert so lange wie seine Sitzung. Es übersteht das
[Unterbrechen](06-learning-sessions.md#unterbrechen-und-weitermachen), kehrt mit der
Karte zurück, und **Sitzung erweitern** setzt dasselbe Spiel fort, mit derselben Runde
oder denselben Gebieten. Es endet mit der Sitzung, und nichts davon wird gespeichert.
Erreicht die Sitzung ihr Ende, steht das Ergebnis des Spiels in einem eigenen Kasten
unter **Sitzung erweitern**: die Runden des Tauziehens oder die letzte Reihe der Eroberung
mit ihren Zahlen; siehe
[Abschluss](06-learning-sessions.md#abschluss). Eine Sitzung, die anders endet, etwa mit
**Neue Sitzung starten**, zeigt kein Ergebnis.

## Weniger Bewegung, weniger Bild

**Optionen ▸ Spiele...** hat zwei Schalter und eine Auswahl für die Leiste, beschrieben
unter [Einstellungen](11-settings.md#spiele). Sie gelten für Tauziehen und Eroberung
gleichermaßen:

- Schalten Sie **Spiele animieren** aus, springt das Bild zu jeder neuen Stellung, ohne
  Gleiten und ohne Feier. Dasselbe tut es, wenn Ihr Betriebssystem so eingestellt ist,
  dass es Animationen abschaltet. Die Reihe der Eroberung übernimmt dann jede neue
  Füllung sofort, und kein Umriss leuchtet auf.
- Schalten Sie **Kompakte Spielleiste** ein, zeigt die Leiste immer nur ihre Textzeile,
  so wie sie es in einem kleinen Fenster von selbst tut.
- Stellen Sie **Bildgröße** auf **Klein**, die Voreinstellung, **Mittel** oder **Groß**
  für ein niedrigeres oder höheres Bild. Ein Fenster, das dafür zu niedrig ist, zeigt die
  nächstkleinere Größe, die Platz hat.

Keine davon ändert das Spiel selbst: Der Spielstand ist so oder so derselbe.

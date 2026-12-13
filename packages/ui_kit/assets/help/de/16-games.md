# Spiele

Zu einer Lernsitzung kann ein kleines Spiel gehören, das darauf reagiert, wie Sie
antworten. Das Spiel schaut nur zu: Es ändert nie, welche Frage gestellt wird, wie Ihre
Antwort beurteilt wird, was in der Statistik festgehalten wird oder wann die Sitzung
endet. Gewinnen oder Verlieren entscheidet nichts über Ihr Lernen.

## Ein Spiel wählen

Auf **Übung einrichten** bietet das Feld **Spiel** neben **Modus** die Wahl zwischen
**Kein**, der Voreinstellung, und **Tauziehen**. Mit **Kein** sieht der
Sitzungsbildschirm genau so aus, als gäbe es keine Spiele.

Die Wahl wird gemerkt wie die anderen Einstellungen der Übung: **Lern ▸ Mit letzten
Einstellungen lernen** verwendet sie, und ebenso der nächste Programmstart. Eine Sitzung
behält das Spiel, mit dem sie begonnen hat. Ändern Sie das Feld auf **Übung einrichten**,
während eine Sitzung besteht, ist **Fortsetzen** nicht verfügbar, bis Sie entweder **Neue
Sitzung starten** drücken, was das neue Spiel spielt, oder das Feld zurückstellen; siehe
[Eine Sitzung einrichten](06-learning-sessions.md#eine-sitzung-einrichten). Die anderen
Felder berühren das Spiel nicht: Auf **Übung einrichten** geändert, übernimmt sie
**Fortsetzen**, und das Spiel und seine Runde gehen weiter. **Sitzung erweitern** mit
einem anderen Spiel ist ebenfalls eine neue Sitzung. Tauziehen funktioniert in jedem
Modus.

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

Drücken Sie **Weiter**, gleitet das Seil an seinen neuen Platz. Endet eine Runde, gleitet
es weiter bis zur Linie, die Sieger springen vor Freude (nach einem Unentschieden pulsiert
die Markierung in der Mitte), und danach kehrt es in die Mitte zurück. Nichts davon hält
Sie je auf: Die Zeile darunter zeigt den neuen Stand sofort, und gehen Sie weiter, bevor
das Bild nachgekommen ist, steuert es direkt die neueste Stellung an.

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
schmaleren Fenster wird zuerst das Bild schmaler, bevor etwas anderes weicht.

In einem Fenster, das selbst für **Klein** zu niedrig oder schmaler als 280 Pixel ist
(bei größerem Zoom liegt die Grenze höher), wird die Leiste von selbst **kompakt**: Bild
und Zeichen weichen, und eine Zeile bleibt. Sie beginnt mit einer kleinen Anzeige, einer
Reihe von Punkten von der Linie der Gegner bis zu Ihrer, auf der die Stelle des Seils in
der Farbe der Seilfahne leuchtet, gefolgt vom Spielstand, zum Beispiel **Runde 3 · 5/10
· Gewonnen 2 · Verloren 1 · Unentschieden 0**, mit den Bewertungen, die die Runde von
ihren zehn verbraucht hat. In einem schmalen Fenster verkürzt sich der Text auf **R3 ·
5/10**, gefolgt von Pokal, Kreuz und Gleichheitszeichen.

Das Spiel dauert so lange wie seine Sitzung. Es übersteht das
[Unterbrechen](06-learning-sessions.md#unterbrechen-und-weitermachen), kehrt mit der
Karte zurück, und **Sitzung erweitern** setzt dasselbe Spiel und dieselbe Runde fort. Es
endet mit der Sitzung, und nichts davon wird gespeichert. Erreicht die Sitzung ihr Ende,
steht das Ergebnis des Spiels in einem eigenen Kasten unter **Sitzung erweitern**; siehe
[Abschluss](06-learning-sessions.md#abschluss). Eine Sitzung, die anders endet, etwa mit
**Neue Sitzung starten**, zeigt kein Ergebnis.

## Weniger Bewegung, weniger Bild

**Optionen ▸ Spiele...** hat zwei Schalter und eine Auswahl für die Leiste, beschrieben
unter [Einstellungen](11-settings.md#spiele):

- Schalten Sie **Spiele animieren** aus, springt das Bild zu jeder neuen Stellung, ohne
  Gleiten und ohne Feier. Dasselbe tut es, wenn Ihr Betriebssystem so eingestellt ist,
  dass es Animationen abschaltet.
- Schalten Sie **Kompakte Spielleiste** ein, zeigt die Leiste immer nur ihre Textzeile,
  so wie sie es in einem kleinen Fenster von selbst tut.
- Stellen Sie **Bildgröße** auf **Klein**, die Voreinstellung, **Mittel** oder **Groß**
  für ein niedrigeres oder höheres Bild. Ein Fenster, das dafür zu niedrig ist, zeigt die
  nächstkleinere Größe, die Platz hat.

Keine davon ändert das Spiel selbst: Der Spielstand ist so oder so derselbe.

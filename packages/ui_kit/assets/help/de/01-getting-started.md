# Erste Schritte

Dieses Kapitel führt von der frischen Installation bis zur ersten abgeschlossenen
Übungssitzung. Es setzt voraus, dass Sie eine Lern-Datei zur Hand haben; falls nicht,
zeigen [Der Mask Editor](05-mask-editor.md) und
[Lerneinheiten bearbeiten](04-unit-editor.md), wie Sie eine von Grund auf anlegen.

## Installation

**Windows, aus dem Microsoft Store.** Der einfachste Weg: Öffnen Sie die App **Microsoft
Store**, suchen Sie nach **Learn Anywhere** und installieren Sie es. Danach startet es wie
jede andere App aus dem Startmenü, Windows hält es aktuell, und keine der Warnungen weiter
unten betrifft Sie. Eine Deinstallation unter **Einstellungen ▸ Apps** entfernt das
Programm samt seinen Einstellungen; Ihre Lern-Dateien, Masken und Statistiken bleiben, wo
Sie sie gespeichert haben.

**Windows, als ZIP.** Für einen Computer ohne Store oder um das Programm auf einem
USB-Stick mitzunehmen, laden Sie die neueste **Desktop**-Version, deren Tag mit
`desktop-v` beginnt, von der
[Releases-Seite](https://github.com/PescheHelfer/LearnAnywhere/releases) herunter.
Entpacken Sie den heruntergeladenen Ordner an einen beliebigen Ort — die Dateien darin
gehören zusammen — und starten Sie `LearnAnywhere.exe` aus diesem Ordner heraus. Das
Programm braucht keine Installation und schreibt nichts außerhalb Ihres eigenen
Benutzerprofils.

Die ZIP-Version ist nicht mit einem kostenpflichtigen Zertifikat signiert, daher kann
Windows sich beim ersten Start melden. Das blaue Fenster **Der Computer wurde durch
Windows geschützt** ist harmlos: Wählen Sie **Weitere Informationen** und dann
**Trotzdem ausführen**.

**Smart App Control.** Auf manchen Computern mit Windows 11 blockiert eine strengere
Funktion die ZIP-Version ganz und bietet kein **Trotzdem ausführen** an. Die Version aus
dem Microsoft Store ist davon nicht betroffen; sie zu installieren ist also der einfache
Ausweg. Smart App Control (auch **Intelligente App-Steuerung** genannt) stoppt jedes
Programm, das weder signiert noch Microsoft schon bekannt ist; die Meldung bedeutet also
nicht, dass ein Virus gefunden wurde. Ausnahmen für einzelne Programme gibt es nicht: Die
ZIP-Version läuft nur, wenn Sie die Funktion für den ganzen Computer ausschalten, und zwar unter **Windows-Sicherheit ▸
App- & Browsersteuerung** in den Einstellungen für Smart App Control. Der Computer bleibt
geschützt, denn Microsoft Defender und die blaue Warnung arbeiten weiter. Es fällt nur die
zusätzliche Prüfung weg, die unbekannte Programme vor dem Start stoppt, und zwar für alle
Programme auf diesem Computer. Gehört er nicht Ihnen, fragen Sie also zuerst die Person,
der er gehört. Windows warnt vielleicht, dass sich die Funktion nur durch Zurücksetzen
oder Neuinstallieren von Windows wieder einschalten lässt; dann gilt die Entscheidung auf
Dauer. Neuere Versionen von Windows 11 haben diese Einschränkung nicht mehr, aber sobald
die Funktion wieder an ist, blockiert sie die ZIP-Version erneut.

**Linux.** Learn Anywhere wird als AppImage ausgeliefert. Machen Sie es ausführbar und
starten Sie es:

```
chmod +x Learn_Anywhere-*.AppImage
./Learn_Anywhere-*.AppImage
```

Die Android-Begleit-App wird von derselben Releases-Seite installiert; siehe
[Die Android-Begleit-App](14-android-companion.md). Wie jede Installationsart zu einer
neuen Version kommt, steht unter [Updates](17-updates.md).

## Der erste Start

Beim allerersten Start öffnet Learn Anywhere **Willkommen bei Learn Anywhere** und schlägt
einen Ort für Ihre Lern-Dateien vor: einen Ordner `LearnAnywhere` in Ihrem Ordner
**Dokumente**. **OK** legt ihn an und macht ihn zu Ihrem
[Startordner](11-settings.md#startordner), sodass sich jeder Dateidialog dort öffnet;
**Ändern...** wählt stattdessen einen anderen Ordner. Ist **Beispiel-Lern-Datei kopieren
und öffnen** angehakt, kopiert das Programm außerdem eine fertige Englisch-Lern-Datei
samt Maske nach `Examples\English` in diesem Ordner und öffnet sie, sodass Sie gleich
eine Sitzung ausprobieren können. Schließen Sie das Fenster ohne Antwort, erscheint es
beim nächsten Start wieder; **Nicht mehr fragen** beendet das endgültig. Wurde auf diesem
Computer schon eine frühere Version von Learn Anywhere benutzt, entfällt die Begrüßung.

Die Beispiele lassen sich jederzeit mit **Hilfe ▸ Beispiele kopieren...** kopieren. Der
Befehl schlägt `Examples\English` in Ihrem Startordner vor — oder in `LearnAnywhere` in
Dokumente, wenn kein Startordner gesetzt ist —, lässt Sie den Ordner mit **Ändern...**
wechseln und öffnet die Lern-Datei, sobald sie kopiert ist. Liegen die Beispiele schon
dort, fragt er zuerst: **Vorhandene öffnen** behält Ihre Kopie, auch die schwierigen
Einheiten, die Sie darin gekennzeichnet haben, während **Ersetzen** das Original
zurückholt.

Ohne die Beispiele öffnet das Programm den Bildschirm **Arbeitsbereich**, in dem noch
nichts geladen ist; entsprechend meldet er **Keine Datei geladen**. Alles Weitere erreichen Sie über die
Menüleiste am oberen Rand:

**Datei · Edit · Lern · Statistik · Lexikon · Optionen · Hilfe**

**Lexikon** ist ein einzelner Befehl und kein Menü — ein Klick öffnet den Bildschirm
direkt. Jedes Menü lässt sich auch mit `Alt` und dem
unterstrichenen Buchstaben öffnen, zum Beispiel `Alt+D` für **Datei**. Die vollständige
Liste steht in [Tastaturbefehle](12-keyboard-shortcuts.md).

Sobald etwas geladen ist, wird der Arbeitsbereich zur Übersicht: Pfad der Lern-Datei,
Name der verwendeten Maske, Anzahl der Lerneinheiten und wie viel davon Sie bereits
geübt haben. Mit `Esc` kommen Sie von jedem anderen Bildschirm hierher zurück.

## Die drei Dateiarten

Learn Anywhere hält Ihr Material in drei getrennten Dateien. Alle drei sind reiner
UTF-8-JSON-Text — es gibt keine Datenbank, und Sie können sie mit jedem Editor lesen
oder sichern.

| Endung | Inhalt |
|---|---|
| `.vok` | Eine **Lern-Datei**: Ihre Lerneinheiten und eine schreibgeschützte Kopie der Maske, die sie formt |
| `.inf` | Eine **Maske**: die bearbeitbare Definition dessen, wie eine Karte aussieht |
| `.sta` | **Statistik**: wie oft jede Lerneinheit abgefragt und wie oft sie richtig beantwortet wurde |

Eine Lern-Datei ist in sich vollständig — sie trägt ihre eigene Kopie der Maske und
öffnet daher auch dann korrekt, wenn die `.inf`-Datei fehlt. Die `.inf`-Datei ist die
Kopie, die Sie *bearbeiten*; Änderungen daran lassen sich anschließend in die
Lern-Dateien übernehmen, die diese Maske verwenden. [Grundbegriffe](02-concepts.md)
erklärt den Zusammenhang vollständig.

Die Statistik liegt in einem Ordner namens `statistics` neben der Lern-Datei statt in
ihr. So können Sie dieselbe Lern-Datei unter mehreren Namen üben, einen misslungenen
Durchgang löschen oder eine Sitzung archivieren, ohne Ihr Material anzufassen. Das
Programm legt diesen Ordner an, sobald es zum ersten Mal eine Statistik der Lern-Datei
dorthin schreibt.

## Eine Lern-Datei öffnen

Wählen Sie **Datei ▸ Lerneinheiten laden...** und wählen Sie eine `.vok`-Datei aus. Sie
landen auf dem Bildschirm **Dateioperationen**: Er nennt die Lern-Datei und ihre
Statistikdatei, zählt die Lerneinheiten und meldet **Lern-Datei geladen.** Haben Sie
schon andere Lern-Dateien geöffnet, stehen sie unter dieser Meldung in der Liste
**Zuletzt verwendete Lern-Dateien** — eine versehentlich geöffnete Datei ist so nur
einen Klick von der gemeinten entfernt.

Der Arbeitsbereich merkt sich die drei zuletzt geöffneten Lern-Dateien unter **Zuletzt
verwendete Lern-Dateien**, die neueste zuoberst, und der Bildschirm Dateioperationen
zeigt dieselbe Liste nach jedem Dateibefehl — Laden, Hinzuladen, Speichern, Löschen der
Lerneinheiten im Speicher, eine Maske geladen oder gespeichert, oder ein Fehler. Jeder
Eintrag ist eine anklickbare
Zeile; ein Klick öffnet die Datei, ohne Umweg über den Dateidialog. Die Liste steht
beim nächsten Programmstart bereit — und auch dann, wenn bereits eine Lern-Datei
geladen ist, denn genau dann ist der Wechsel zu einer anderen Sprache am nützlichsten.
Die gerade geöffnete Datei wird ausgelassen; die Liste bietet also immer nur ein
anderes Ziel an.

Jeder Eintrag nennt neben der Datei auch den Ordner, in dem sie liegt, zum Beispiel
`...\Franz\LCI2_LC1.vok`: Ein Dateiname allein verrät selten, zu welcher Sprache er
gehört, der Ordner darüber meist schon. Die `...` stehen für den übrigen Pfad, und das
⧉ am Ende kennzeichnet die Zeile als Link. Wenn Sie mit der Maus über einen Eintrag
fahren, wird der vollständige Pfad angezeigt.

Unter jedem Eintrag stehen zwei Daten. So erkennen Sie, welche Lern-Datei Sie eben erst
überarbeitet und welche Sie länger nicht mehr angefasst haben:

- **Zuletzt bearbeitet** — wann Sie die Lerneinheiten der Datei zuletzt geändert und
  gespeichert haben: ein Feld überschrieben, eine Lerneinheit hinzugefügt oder
  gelöscht. Das Üben zählt nicht, ebenso
  wenig eine Änderung an der Maske der Datei. Eine Lern-Datei, die zuletzt von einer
  älteren Version von Learn Anywhere gespeichert wurde, kennt dieses Datum nicht. Sie
  erhält es, sobald diese Version sie zum ersten Mal speichert, und zwar aus dem
  Änderungsdatum der Datei selbst, damit es nicht verloren geht. Ausgenommen ist eine
  Datei, die ein Entwicklungs-Build schon mit Schwierig-Markierungen versehen hat: Ihr
  Dateidatum stammt von dieser Markierung, nicht von einer Bearbeitung, daher zeigt sie
  **nicht erfasst**, bis Sie sie das nächste Mal bearbeiten und speichern.
- **Zuletzt gelernt** — wann Sie die Datei zuletzt geübt haben, abgelesen an den
  Statistik-Dateien im Ordner `statistics` daneben. Eine Datei, die Sie noch nie geübt
  haben, zeigt **noch nicht gelernt**.

Verschieben oder löschen Sie eine Lern-Datei, bleibt sie in der Liste stehen — grau
dargestellt, statt stillschweigend zu verschwinden. So sehen Sie einen ganzen
verschobenen Ordner, statt ihn unbemerkt zu verlieren. Ein solcher Eintrag öffnet
nichts mehr; ein Klick darauf meldet **Datei nicht gefunden** samt dem gesuchten Pfad.

Wenn Sie zu der Datei eine Statistik führen, bietet **Optionen ▸ Statistiken ▸
Statistiken automatisch laden**, von Anfang an eingeschaltet, beim Öffnen die passende
`.sta`-Datei aus dem Ordner `statistics` der Lern-Datei zum Laden an. Siehe
[Arbeiten mit Dateien](03-managing-files.md).

## Die erste Sitzung

Wählen Sie **Lern ▸ Übung einrichten**. Der Einrichtungsbildschirm fragt vier Dinge ab:

- **Abfragerichtung** — in welche Richtung gefragt wird. Eine Maske definiert zwei
  Richtungen, zum Beispiel Deutsch → Französisch und Französisch → Deutsch.
- **Modus** — **Stufenlernen**, **Drill-Modus**, **Endlos-Modus** oder
  **Einmal durchgehen**. Wenn Sie unsicher sind, beginnen Sie mit **Stufenlernen**: es
  zeigt zunächst fast die ganze Lösung und nimmt die Hilfe weg, sobald Sie besser
  werden.
- **Einheiten mischen** — in zufälliger Reihenfolge abfragen statt in Dateireihenfolge.
- **Erste Einheit** und **Letzte Einheit** — die Übung auf einen Abschnitt begrenzen,
  etwa auf die Lektion dieser Woche. Unverändert lassen heißt: alles üben.

Drücken Sie **Sitzung starten**. Zu jeder Karte zeigt das Programm die Frage-Felder und
ein leeres Feld für die Antwort. Tippen Sie Ihre Antwort und drücken Sie `Enter` (oder
`F3`), um sie prüfen zu lassen. Das Programm zeigt dann, ob sie richtig war, und mit
einem weiteren `Enter` geht es zur nächsten Karte.

Wenn Sie lieber nicht tippen möchten, schalten Sie die getippte Antwort ab: das Programm
zeigt dann die Karte, wartet auf **Aufdecken** (`F10`) und lässt Sie selbst bewerten.

Mit `Esc` verlassen Sie die Sitzung jederzeit. Dabei geht nichts verloren: der
[Drill-Modus](06-learning-sessions.md) baut seine Liste der noch nicht beherrschten
Karten jedes Mal neu aus Ihrer Statistik auf. Sie können also mittendrin aufhören und
Tage später weitermachen — auch nach einem Neustart des Programms.

## Was Sie als Nächstes lesen sollten

- [Grundbegriffe](02-concepts.md) — die Begriffe, die im weiteren Handbuch verwendet
  werden.
- [Lernsitzungen](06-learning-sessions.md) — was die einzelnen Modi tatsächlich tun.
- [Statistik](09-statistics.md) — Ergebnisse lesen und aus den Karten, die Sie immer
  wieder falsch haben, eine eigene Lern-Datei bauen.

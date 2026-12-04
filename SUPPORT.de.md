# Unterstützung für Learn Anywhere

Learn Anywhere ist ein kostenloser, quelloffener Vokabeltrainer. Hier erfährst du, wo du Hilfe findest und wie du ein Problem melden kannst.

## Erste Schritte

Unter Windows installierst du Learn Anywhere am einfachsten kostenlos aus dem [Microsoft Store](https://apps.microsoft.com/detail/9pljljzxzhk6?hl=de-DE&gl=DE).

Wenn du Learn Anywhere zum ersten Mal verwendest, beginne mit der Schritt-für-Schritt-Anleitung:

- [Schnellstart für Windows (Deutsch)](QUICKSTART.de.md)
- [Quick start for Windows (English)](QUICKSTART.md)

Das Programm enthält auch ein Benutzerhandbuch. Du kannst es mit **F1** öffnen. Die Anleitungen sind ausserdem auf GitHub verfügbar: [Deutsch](packages/ui_kit/assets/help/de/00-index.md) und [Englisch](packages/ui_kit/assets/help/en/00-index.md).

Beim ersten Start kann Learn Anywhere einen Lernordner unter «Dokumente» anlegen und eine englische Beispiel-Vokabelliste dorthin kopieren. Falls du diesen Schritt übersprungen hast, kannst du die Beispiele später über das Menü **Hilfe** kopieren.

## Häufige Fragen

### Wo werden meine Vokabellisten und Lernstatistiken gespeichert?

Deine Lern-Dateien (`.vok`) und Masken (`.inf`) liegen in den Ordnern, die du selbst auswählst. Die Statistiken (`.sta`) werden in einem Unterordner namens `statistics` neben der jeweiligen Lern-Datei gespeichert. Die Programmeinstellungen liegen separat in deinem Windows-Benutzerprofil oder, bei einer Installation über den Microsoft Store, im privaten Einstellungsordner der App.

Weitere Informationen findest du in der [Datenschutzerklärung](PRIVACY.de.md).

### Kann ich Learn Anywhere ohne Internetverbindung verwenden?

Ja. Lernen, Bearbeiten von Vokabellisten, Statistiken und das integrierte Benutzerhandbuch funktionieren offline. Die Sprachausgabe verwendet die Stimmen des Betriebssystems. Bei zusätzlich installierten Sprachausgabe-Systemen hängt das Verhalten vom jeweiligen System ab.

### Wie erstelle ich eigene Vokabellisten?

Der [Schnellstart für Windows](QUICKSTART.de.md) erklärt, wie du die Beispielmaske für eigene Vokabeln verwenden kannst. Im integrierten Benutzerhandbuch erfährst du auch, wie du unterschiedliche Lernkartentypen erstellst.

### Was kann ich tun, wenn Windows die heruntergeladene ZIP-Version blockiert?

Das betrifft nur die ZIP-Version. Sie ist nicht digital signiert. Deshalb zeigt Windows vielleicht **Der Computer wurde durch Windows geschützt** (klick auf **Weitere Informationen** und dann auf **Trotzdem ausführen**), und auf manchen Computern mit Windows 11 blockiert Smart App Control sie ganz.

Die [Version aus dem Microsoft Store](https://apps.microsoft.com/detail/9pljljzxzhk6?hl=de-DE&gl=DE) ist von Microsoft signiert. Sie startet ohne diese Warnungen, und du musst dafür weder Smart App Control noch eine andere Sicherheitsfunktion ausschalten. Deshalb ist sie der empfohlene Weg, Learn Anywhere unter Windows zu installieren.

Wenn du die ZIP-Version verwendest und Smart App Control sie blockiert, läuft sie nur, wenn du Smart App Control für den ganzen Computer ausschaltest. Schritt 5 im [Schnellstart](QUICKSTART.de.md#5-learn-anywhere-starten) erklärt, wie das geht und was es für deinen Computer bedeutet.

### Kann ich meine Vokabeldateien auf einen anderen Computer übertragen?

Ja. Kopiere die Lern-Datei und gegebenenfalls die zugehörige Maskendatei. Wenn du deinen Lernfortschritt behalten möchtest, kopiere auch den Unterordner `statistics` der Lern-Datei. Erstelle vor dem Verschieben oder Ersetzen von Dateien am besten eine Sicherungskopie.

## Fehler melden oder Verbesserung vorschlagen

Über [GitHub Issues](https://github.com/PescheHelfer/LearnAnywhere/issues) kannst du Fehler melden, Fragen stellen oder Verbesserungen vorschlagen. Zum Erstellen eines Eintrags benötigst du ein kostenloses GitHub-Konto.

Schau bitte zuerst nach, ob das Problem bereits gemeldet wurde. Bei einer Fehlermeldung helfen folgende Angaben:

1. Dein Betriebssystem und seine Version, zum Beispiel Windows 11, Ubuntu oder Android.
2. Die Version von Learn Anywhere. Du findest sie im Menü **Hilfe** unter den Informationen zum Programm.
3. Was du machen wolltest, was passiert ist und was du stattdessen erwartet hast.
4. Die Schritte, mit denen sich der Fehler wiederholen lässt, falls du sie kennst.
5. Eine Fehlermeldung oder einen Screenshot, falls das hilfreich ist.

Bitte veröffentliche **keine persönlichen Angaben und keine privaten Vokabel- oder Statistikdateien**. Falls der Fehler von einer bestimmten Lern-Datei abhängt, versuche ihn mit der mitgelieferten Beispiel-Vokabelliste oder einer kleinen anonymisierten Datei nachzustellen.

Auch bei Fragen zum Datenschutz kannst du einen GitHub-Eintrag erstellen. In der [Datenschutzerklärung](PRIVACY.de.md) steht, welche Daten Learn Anywhere speichert und ob Daten übertragen werden.

## Updates und Downloads

Unter Windows wird die [Version aus dem Microsoft Store](https://apps.microsoft.com/detail/9pljljzxzhk6?hl=de-DE&gl=DE) automatisch aktualisiert.

Die portable ZIP-Version für Windows, das AppImage für Linux und die APK für Android findest du unter [GitHub Releases](https://github.com/PescheHelfer/LearnAnywhere/releases). Die Desktop-Version und die Android-Begleit-App haben eigene Versionsnummern. Nicht jede Veröffentlichung enthält eine neue Version für alle Plattformen.

## Über die Unterstützung

Learn Anywhere wird als kostenloses Open-Source-Projekt gepflegt. Fehlermeldungen und Vorschläge sind willkommen, aber feste Antwortzeiten oder die Behebung eines Fehlers können nicht garantiert werden.

Quellcode und Projektinformationen: [Learn Anywhere auf GitHub](https://github.com/PescheHelfer/LearnAnywhere).

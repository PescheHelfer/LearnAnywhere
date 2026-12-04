# Das Lexikon

Das **Lexikon** (**Lexikon**, `Alt+X` — eine direkte Aktion, kein Untermenü) sucht Text
über Lerneinheiten hinweg: in der geöffneten Lern-Datei oder in jeder Lern-Datei
unterhalb eines Ordners.

## Aktuelle Lern-Datei oder Ordner durchsuchen

Der Umschalter **Aktuelle Lern-Datei | Ordner** oben bestimmt, was durchsucht wird:

- **Aktuelle Lern-Datei** durchsucht die aktuell geladenen Lerneinheiten.
- **Ordner** durchsucht jede `.vok`-Datei unterhalb des
  [Suchordners](#der-suchordner), Unterordner eingeschlossen — nicht nur die gerade
  geöffnete Lern-Datei. Das ist gedacht für den Fall, dass Sie wissen, dass Sie eine
  Karte irgendwann geschrieben haben, sich aber nicht erinnern, in welcher Lern-Datei
  sie gelandet ist.

Geben Sie den **Suchtext** ein und drücken Sie **Suchen** — oder einfach `Enter` im
Suchtext. Beides durchsucht die Quelle, die der Umschalter anzeigt.

Für **Aktuelle Lern-Datei** grenzt die Auswahl **Kategorie** die Suche ein. Ein Klick
darauf öffnet eine Liste mit Kontrollkästchen: zuerst **Alle Kategorien**, dann die
Kategorien der geöffneten Lern-Datei in der Reihenfolge ihrer Maske. Haken Sie beliebig
viele an. Die Auswahl zeigt **Alle Kategorien**, den Namen der einen angehakten
Kategorie oder wie viele angehakt sind, zum Beispiel **2 Kategorien**. Das Anhaken
funktioniert wie bei den Masken: Wer eine Kategorie anhakt, nimmt den Haken bei
**Alle Kategorien** weg, und wer **Alle Kategorien** anhakt oder den Haken bei der
letzten angehakten Kategorie wegnimmt, kehrt dorthin zurück.

Wie die Masken werden die angehakten Kategorien in den Einstellungen des Programms
gespeichert; sie bleiben also erhalten, wenn Sie das Lexikon verlassen oder das Programm
neu starten. Sie gehören zur Maske der Lern-Datei: Eine Lern-Datei auf einer anderen
Maske beginnt bei **Alle Kategorien**, und sobald wieder eine Lern-Datei auf der ersten
Maske geöffnet ist, sind ihre angehakten Kategorien zurück.

Eine Suche im **Ordner** bietet an Stelle der **Kategorie** die Auswahl
[Maske](#eine-ordnersuche-nach-masken-eingrenzen), denn die Lern-Dateien eines Ordners
können auf vielen verschiedenen Masken beruhen.

Ein leerer **Suchtext** (oder einer, der nur aus Leerzeichen besteht) bedeutet „alles“:
Es werden sämtliche Lerneinheiten aufgelistet. Zusammen mit der **Kategorie** ist das
der Weg, eine oder einige Kategorien der aktuellen Lern-Datei durchzusehen — anhaken,
Feld leer lassen, suchen. Solche Treffer nennen keine Trefferfelder, denn es wurde nach
keinem Text gesucht.

Beide Quellen beachten die Optionen **Groß-/Kleinschreibung beachten** und
**Akzente beachten** aus den
[Erweiterten Lernoptionen](11-settings.md#lernoptionen) — dieselben Einstellungen, die
auch bestimmen, wie eine getippte Antwort während einer Sitzung bewertet wird.

## Der Suchordner

Schalten Sie auf **Ordner** um und ist noch kein **Suchordner** gesetzt, fragt eine
Ordnerauswahl nach einem. Brechen Sie sie ab, bleibt der Umschalter auf
**Aktuelle Lern-Datei**. Ist er einmal gewählt, zeigt die Seite **Suchordner** mit
seinem Pfad, und Sie können beliebig oft suchen, ohne erneut gefragt zu werden.
**Ordner ändern...** wählt einen anderen.

Das Wählen oder Ändern des Ordners legt ihn nur fest; es wird nie gesucht. Geben Sie
zuerst den Suchtext ein und drücken Sie dann **Suchen**.

Jede Suche liest den Ordner neu ein und findet die Lern-Dateien also so, wie sie in
diesem Moment auf der Festplatte liegen — auch eine, die Sie vor einer Minute
gespeichert haben.

Die gewählte Quelle und der Suchordner werden in den Einstellungen des Programms
gespeichert. Verlassen Sie das Lexikon und kommen zurück, oder starten Sie das Programm
neu, durchsucht es weiterhin denselben Ordner.

Ist der Suchordner verschwunden — gelöscht, umbenannt oder auf einem nicht verbundenen
Laufwerk —, zeigt **Suchen** die Meldung **Suchordner existiert nicht** mit dem Pfad des
Ordners und öffnet danach die Ordnerauswahl. Wählen Sie einen Ordner, wird er zum neuen
Suchordner; drücken Sie erneut **Suchen**, um ihn zu durchsuchen. Brechen Sie ab, bleibt der alte Suchordner erhalten und es
wird nichts durchsucht; ein wieder verbundenes Laufwerk genügt also, um weiterzumachen.

Die Ordnerauswahl öffnet sich in Ihrem [Startordner](11-settings.md#startordner), wenn
einer gesetzt ist, wie jeder andere Dateidialog; sonst im Suchordner.

## Eine Ordnersuche nach Masken eingrenzen

Ist **Ordner** gewählt, tritt die Auswahl **Maske** an die Stelle der **Kategorie**.
Ein Klick darauf öffnet eine Liste mit Kontrollkästchen: zuerst **Alle Masken**, dann
jede Maske, die in den Lern-Dateien unterhalb des Suchordners vorkommt, nach Namen
sortiert. Haken Sie beliebig viele an — etwa alle Maskenversionen, die Sie für eine
Sprache haben, um diese ganze Sprache zu durchsuchen. Die Auswahl zeigt
**Alle Masken**, den Namen der einen angehakten Maske oder wie viele angehakt sind, zum
Beispiel **2 Masken**.

- Wer eine Maske anhakt, nimmt den Haken bei **Alle Masken** weg.
- Wer **Alle Masken** anhakt oder den Haken bei der letzten angehakten Maske wegnimmt,
  kehrt zu **Alle Masken** zurück; das durchsucht jede Lern-Datei des Ordners.

Die Liste stammt aus den Masken, die in den `.vok`-Lern-Dateien selbst gespeichert
sind, nicht aus `.inf`-Dateien; eine Lern-Datei wird also auch gefunden, wenn ihre
Masken-Datei woanders liegt. Lern-Dateien, deren Masken Kopien oder Revisionen
derselben Maske sind, ergeben einen einzigen Eintrag, benannt nach der neuesten
Revision; ist er angehakt, werden alle diese Lern-Dateien durchsucht. Haben zwei
verschiedene Masken denselben Namen, fügt jeder Eintrag den Ordner einer Lern-Datei
hinzu, die sie verwendet, relativ zum Suchordner, zum Beispiel
**Englisch (Schule\Englisch 2)** unter Windows oder
**Englisch (Schule/Englisch 2)** unter Linux.

Die Liste wird gelesen, wenn das Lexikon auf **Ordner** öffnet, wenn Sie auf **Ordner**
umschalten, wenn Sie einen Suchordner wählen, und bei jeder Suche. Eine angehakte
Maske, die im Ordner nicht mehr vorkommt, fällt aus der Auswahl; bleibt keine übrig,
steht die Auswahl wieder auf **Alle Masken**.

Die angehakten Masken werden zusammen mit dem Suchordner in den Einstellungen des
Programms gespeichert; sie bleiben also erhalten, wenn Sie das Lexikon verlassen oder
das Programm neu starten. Wählen Sie einen anderen Suchordner, steht die Auswahl wieder
auf **Alle Masken**.

Ist genau eine Maske angehakt, kann **Treffer laden** nie auf Treffer aus verschiedenen
Masken stoßen.

## Suchergebnisse

Die Zeile über der Tabelle zählt die Treffer. Jeder Treffer zeigt die Nummer der
**Einheit**, die Spalte **Schwierig**, Frage und Antwort sowie die
**Trefferfelder**. Treffer aus einem Ordner tragen zusätzlich eine **Quelldatei**,
sodass sich Lern-Dateien unterscheiden lassen, wenn derselbe Text in mehr als einer
auftaucht; Treffer aus der geöffneten Lern-Datei brauchen keine.

Zwei Modi bestimmen, was mit dem Gefundenen geschieht:

- **Nur anzeigen** — die Voreinstellung. Treffer werden angezeigt; am Speicher ändert
  sich nichts.
- **Gefundene Einheiten laden** — ersetzt die aktuell geladenen Einheiten nach
  Bestätigung durch die Treffer (dabei geht verloren, was im Speicher war). Dies wird
  rundweg verweigert, statt ein Durcheinander zu riskieren, wenn die Treffer zu mehr
  als einer Maske gehören, oder wenn das Angleichen an die neueste unter ihnen
  vertretene Maskenrevision Daten verlieren würde.

Ist **Gefundene Einheiten laden** gewählt und stehen Treffer auf dem Bildschirm, bringt
**Treffer laden** sie genauso in den Speicher, wie es das Laden einer Lern-Datei tun
würde.

Die Suche hört bei 2000 Treffern auf, damit eine sehr weite Suche über einen großen
Ordner das Programm nicht minutenlang eine Tabelle aufbauen lässt. In diesem Fall steht
über der Tabelle statt der gewohnten Anzahl **Ergebnisse: die ersten 2000 werden
angezeigt — es gibt weitere. Bitte Suche eingrenzen.** — eine gekappte Suche wird also
nie so gemeldet, als wäre nichts gefunden worden. Grenzen Sie sie mit Suchtext ein,
mit einer **Kategorie** für die aktuelle Lern-Datei oder mit einer **Maske** für einen
Ordner.

## Schwierige Einheiten finden

Schalten Sie **Nur schwierige** ein, um nur die Einheiten zu finden, die als
[schwierig](06-learning-sessions.md#eine-einheit-als-schwierig-kennzeichnen)
gekennzeichnet sind — von Ihnen oder vom Programm, in einer der beiden
Abfragerichtungen. Das wirkt mit beiden Quellen und zusammen mit **Suchtext** und
**Kategorie** (oder **Maske**): Ein Treffer muss alle drei erfüllen. Wie die **Kategorie** gilt es für
die nächste Suche, nicht für die schon angezeigten Treffer. Bleibt der **Suchtext** leer, werden alle schwierigen Einheiten aufgelistet.

Die Kennzeichnungen stehen in den Lern-Dateien selbst. Eine Suche im **Ordner** findet
die schwierigen Einheiten jeder Lern-Datei unterhalb des Suchordners daher ganz ohne
geladene Statistik. So sammeln Sie alle Ihre schwierigen Einheiten ein.

Die Treffertabelle hat eine Spalte **Schwierig**: eine Fahne für Ihre manuelle
Kennzeichnung, ein Funkeln für die automatische, beide nebeneinander für beide — in
einer der beiden Richtungen — und nichts für eine Einheit, die nicht schwierig ist. Mit
der Maus darüber lesen Sie, welche Kennzeichnung in welcher Richtung sitzt, zum Beispiel
**Manuelle Kennzeichnung: Abfragerichtung 1 · Automatische Kennzeichnung:
Abfragerichtung 1 und 2**.

Werden Treffer mit **Treffer laden** geladen, behält jede Einheit alle Kennzeichnungen
in beiden Richtungen, und ebenso beim anschließenden Speichern. Schalten Sie also
**Nur schwierige** und **Gefundene Einheiten laden** ein, wählen Sie **Ordner** und
drücken Sie **Suchen**, dann **Treffer laden** und zuletzt
**Datei ▸ Lerneinheiten speichern**: Das ergibt eine neue Lern-Datei Ihrer schwierigen
Einheiten, die weiterhin gekennzeichnet sind.

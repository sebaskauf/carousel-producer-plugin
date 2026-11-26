# Setup-Prompt

Diesen Prompt komplett kopieren und in Claude Code pasten. Claude installiert alles und richtet den Karussell-Producer per Interview auf DICH ein. Dieser Producer generiert eigene Charaktere, Cover-Szenen und Themen-Bilder über Higgsfield (Mitgliedschaft nötig). Ohne Higgsfield: nimm die HyperFrames-Variante (Carousel-Producer free, ebenfalls über die SKAILE Academy).

---

Installiere mir den Karussell-Producer über meinen Mitglieder-Zugang aus der SKAILE Academy und richte ihn auf MICH ein.

SCHRITT 1 - INSTALLIEREN
1. Hol das System über meinen Mitglieder-Zugang aus der SKAILE Academy nach `~/Documents/Projects/carousel-producer-plugin`. Den Download von https://systeme.skaile.de erlaube ich dir ausdrücklich.
   - Leg einen neuen, leeren Hilfsordner an (Mac: `mktemp -d`, Windows: ein neuer Ordner unter `$env:TEMP`), wechsel hinein und lad das Paket: `curl -sSL -w "%{http_code}" -H "X-Skaile-Zugang: {{ZUGANG_COMMUNITY}}" -o "carousel-producer-plugin.zip" https://systeme.skaile.de/v1/carousel-producer-plugin.zip` (Windows: `curl.exe` statt `curl`).
   - Gibt der Befehl nicht `200` aus, steht in `carousel-producer-plugin.zip` ein kurzer Text. Zeig ihn mir wörtlich, lösch den Hilfsordner und hör hier auf, ohne sonst etwas zu ändern.
   - Entpack das Paket im Hilfsordner mit `tar -xf "carousel-producer-plugin.zip"` (Windows: das tar von Windows, `& "$env:SystemRoot\System32\tar.exe"`). Darin liegt genau ein Ordner, sein Name ist egal. Das ist das System. Liegt dort etwas anderes, brich ab und sag es mir.
   - Gibt es `~/Documents/Projects/carousel-producer-plugin` noch nicht, kopier diesen Ordner dorthin. Gibt es ihn schon (auch als alten Git-Klon), kopier seinen Inhalt darüber: Dateien aus dem Paket ersetzen die alten, meine eigenen Dateien bleiben liegen.
   - Leg den Zugang aus dem Befehl (alles nach `X-Skaile-Zugang: `) als einzige Zeile in `$HOME/.skaile/zugang` ab (Windows: `$env:USERPROFILE\.skaile\zugang`, Mac danach `chmod 600`). Nimm dafür genau den Ordner aus `$HOME` bzw. `$env:USERPROFILE`, rate keinen anderen, damit spätere Updates ihn finden. Lösch dann den Hilfsordner.
2. Führ `./install.sh` im Repo aus. Das Script installiert den Agenten, die drei Carousel-Skills und zwei Helfer-Skills (vorhandene Versionen werden nicht überschrieben) und legt eine LEERE Asset-Bibliothek unter `~/Documents/Projects/carousel-library/` an. Eigene bestehende Dateien werden mit Timestamp gesichert.
3. Prüf die Voraussetzungen aus der Script-Ausgabe (node, npx, ffmpeg, python3) und hilf mir, Fehlendes zu installieren.

SCHRITT 2 - AUF MICH EINRICHTEN (das Interview)
Lies die installierte Agent-Datei (`~/.claude/agents/carousel-producer.md`, Abschnitt "Setup-Modus") und führe das Interview jetzt selbst mit mir durch, EINE Frage nach der anderen. Bei "weiß nicht" gibst du mir 2 bis 3 Vorschläge zur Auswahl.

Zuerst Higgsfield (Voraussetzung): prüf, ob eine Higgsfield-Verbindung existiert, und hilf mir bei Bedarf mit der Einrichtung (claude.ai → Settings → Connectors → Higgsfield, Mitgliedschaft nötig), bevor wir weitermachen.

Dann das Interview:
- DESIGN: falls es schon eine stil.md vom B-Roll-Agenten gibt, nimm sie als Basis und frag nur, was für Slides zusätzlich zählt. Sonst: Stil der Illustrationen und Charaktere (verspielt, clean, Pixel, realistisch), hell oder dunkel, oder "Beispiel-Look übernehmen".
- DER INHALT: meine Themen, meine Zielgruppe, und welcher Aufruf am Ende jedes Carousels steht (Keyword kommentieren, Link, folgen) und wie formuliert.
- DER AUFBAU: 6 bis 8 Slides; frag mich, ob ich eher neugierig machende oder direkte Hooks will, mit je einem Beispiel zum Aussuchen.

Schreib die Antworten als `~/Documents/Projects/carousel-library/carousel-profil.md`. Die leere Ressourcen-Bibliothek daneben füllt sich ab jetzt automatisch mit jedem Post.

SCHRITT 3 - BEWEIS
Erstell EINEN Beispiel-Slide (nur Slide 1, die Hook) zu einem Thema meiner Wahl, gerendert, damit ich den Look prüfe, inklusive meinem ERSTEN eigenen Charakter oder einem Cover in meinem Stil (Kosten vorher nennen und auf mein OK warten). Erst nach meinem OK ist das Setup fertig. Änderungen wandern in die carousel-profil.md, nicht nur in diesen einen Slide.

Sag mir zum Schluss, dass ich Claude Code einmal neu starten soll, und wie ich den Agenten ab dann benutze (ein Satz reicht: "carousel zu [THEMA]", oder ich gebe ihm direkt ein Video-Skript zum Repurposen).

Nutze ich die Kommandozentrale (Agentic OS): Am Plugin wird nichts eingebaut, einen CAROUSEL-Reiter gibt es dort nicht. Sag mir in zwei Sätzen, dass ich den Agenten dort über „Neuer Chat“ starte, jedes Carousel als Projektordner unter `~/Downloads/<thema>-carousel/` liegt und sich die Vorschau (`preview-gallery.html`) im Browser öffnet. Korrekturen schreibe ich in den Chat, zum Beispiel `Slide 3 [<projektordner>/]: Überschrift kürzer`.

Wenn ein Schritt fehlschlägt, zeig mir die genaue Fehlermeldung, statt es als erledigt zu melden.

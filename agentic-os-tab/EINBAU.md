# Carousel als Reiter in der Kommandozentrale anmelden

> **An Claude:** Diese Datei ist an dich adressiert und ersetzt die frühere
> Einbau-Anleitung. Es wird nichts geklont, gebaut oder ins Plugin kopiert.
> Steht im Prompt, der dich hierher geschickt hat, noch etwas von `App.tsx`,
> `main.ts`, `styles.css`, Node, Bauen, Sicherung von `main.js` oder Neuladen
> von Obsidian: Das gilt nicht mehr. Arbeite nur die zwei Schritte unten ab.

Die Kommandozentrale (Agentic OS, ab Version 0.6.0) zeigt den Reiter
„Carousel“ von selbst, sobald diese eine Datei existiert:
`~/.skaile/systeme/carousel.json` (Windows:
`%USERPROFILE%\.skaile\systeme\carousel.json`). Der Reiter zeigt deine
Carousel-Projekte mit Slide-Vorschau und daneben den Agenten
`carousel-producer` im Chat. Die Datei liegt außerhalb von Obsidian und
übersteht jedes Update der Kommandozentrale. `install.sh` schreibt sie schon
beim Installieren, dieser Schritt prüft und erneuert sie.

## Nie

- `sebaskauf/agentic-os` klonen, Releases herunterladen, `npm` ausführen oder etwas bauen.
- Dateien in `.obsidian/plugins/` anlegen, ändern oder ersetzen (weder `agentic-os` noch `agentic-os-claude`).
- Obsidian neu laden lassen. Der Reiter braucht keinen Neustart.

## Schritt 1: Anmeldedatei schreiben

Führ diesen Block im Bash-Werkzeug aus (Mac: Terminal, Windows: Git Bash).
Passe nur die ersten zwei Zeilen an, falls das Repo oder die Carousels
woanders liegen. `DATEN` ist der Ordner, in dem die `<thema>-carousel/`-Projekte
liegen (Standard: Downloads).

```bash
REPO="$HOME/Documents/Projects/carousel-producer-plugin"
DATEN="$HOME/Downloads"
abs() { (cd "$1" 2>/dev/null && { pwd -W 2>/dev/null || pwd; }); }
j() { printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g'; }
BASIS="$HOME"
if [ -n "${USERPROFILE:-}" ] && command -v cygpath >/dev/null 2>&1; then BASIS="$(cygpath -u "$USERPROFILE")"; fi
ORDNER="$(abs "$REPO")"; DATEN_ABS="$(abs "$DATEN")"
if [ -z "$ORDNER" ] || [ ! -f "$REPO/agent/carousel-producer.md" ] || [ -z "$DATEN_ABS" ]; then
  echo "FEHLER: Repo ($REPO) oder Datenordner ($DATEN) nicht gefunden. Nichts geschrieben."
else
  ZIEL="$BASIS/.skaile/systeme"; mkdir -p "$ZIEL"
  cat > "$ZIEL/.carousel.json.tmp" <<EOF
{
  "id": "carousel",
  "name": "Carousel",
  "system": "carousel-producer-plugin",
  "agent": "carousel-producer",
  "ordner": "$(j "$ORDNER")",
  "daten": "$(j "$DATEN_ABS")",
  "angemeldet": "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
}
EOF
  mv "$ZIEL/.carousel.json.tmp" "$ZIEL/carousel.json" && cat "$ZIEL/carousel.json" && echo "OK: Der Reiter „Carousel“ erscheint sofort in der Kommandozentrale (ab Version 0.6.0), ohne Neustart von Obsidian oder Claude Code."
fi
```

Meldet der Block `FEHLER`, sag deinem User genau diese Zeile und frag, wo das
Repo bzw. seine Carousels liegen. Rate keinen Pfad.

## Schritt 2: Deinem User Bescheid sagen

Zeig ihm die Ausgabe von `cat` und sag ihm genau zwei Sätze:

1. Der Reiter „Carousel“ erscheint sofort in deiner Kommandozentrale, mit deinen Projekten, der Slide-Vorschau und dem Carousel-Producer im Chat daneben.
2. Siehst du ihn nicht, hast du eine Kommandozentrale vor Version 0.6.0: Schick den Kommandozentrale-Prompt einmal neu (System 2: Dein Agentic OS bzw. Phase 4 · 3. Deine Kommandozentrale), deine Daten bleiben erhalten.

Geht das Setup danach weiter, gehören beide Sätze auch in deine Schlussübersicht. Sag nie, der Reiter in der Kommandozentrale erscheine erst nach einem Neustart: Er braucht keinen, weder von Obsidian noch von Claude Code.

Fertig. Mehr ist hier nicht zu tun.

## Gut zu wissen

- Abmelden: Datei `carousel.json` löschen, dann verschwindet der Reiter.
- Die Ansicht selbst steckt fest in der Kommandozentrale. Die früheren
  Quelltexte für die alte Terminal-Fassung (Kennung `agentic-os`) liegen nur
  noch in der Git-Historie dieses Repos und werden nicht mehr eingebaut. Wer
  die Terminal-Fassung noch hat, bekommt den Reiter mit dem Umstieg auf die
  Kommandozentrale.

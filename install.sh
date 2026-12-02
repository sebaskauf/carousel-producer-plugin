#!/usr/bin/env bash
# Installiert den Carousel-Producer für Claude Code.
# Nicht-destruktiv: ein vom Nutzer angepasster Agent und angepasste Dateien der Kern-Skills bleiben stehen
# (die neue Fassung liegt daneben), fremde vorhandene Skills (higgsfield-generate, tiefe-recherche) werden NICHT überschrieben.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
AGENT_FILE="$HOME/.claude/agents/carousel-producer.md"
SKILLS_DIR="$HOME/.claude/skills"
LIB_DIR="${CAROUSEL_LIBRARY:-$HOME/Documents/Projects/carousel-library}"
TS="$(date +%Y%m%d-%H%M%S)"

backup() {
  if [ -e "$1" ]; then
    mv "$1" "$1.bak-$TS"
    echo "  Backup: $1.bak-$TS"
  fi
}

echo "==> Carousel-Producer installieren"

# 1. Agent. Ein Update überschreibt nie, was die Person geändert hat.
#    Unsere Fassungen kennen wir: alle bisher ausgelieferten (agent/fassungen.sha256) und die zuletzt hier eingerichtete
#    (Stempel neben dem Agenten). Ist die liegende Datei keine davon, hat die Person sie angepasst. Dann bleibt sie stehen und
#    die neue Fassung liegt daneben als carousel-producer.md.neu (Claude Code lädt nur .md, die Datei stört also nicht).
#    Zeilenenden zählen nicht (Windows), deshalb ohne \r gerechnet.
hash_of() {
  if command -v sha256sum >/dev/null 2>&1; then tr -d '\r' < "$1" | sha256sum | cut -d' ' -f1
  else tr -d '\r' < "$1" | shasum -a 256 | cut -d' ' -f1; fi
}
AGENT_NEU="$REPO_DIR/agent/carousel-producer.md"
AGENT_STEMPEL="$AGENT_FILE.installiert"
FASSUNGEN="$REPO_DIR/agent/fassungen.sha256"
mkdir -p "$(dirname "$AGENT_FILE")"
NEU_HASH="$(hash_of "$AGENT_NEU")"
unsere_fassung() {
  [ -f "$AGENT_STEMPEL" ] && [ "$(tr -d '\r\n ' < "$AGENT_STEMPEL")" = "$1" ] && return 0
  [ -f "$FASSUNGEN" ] && cut -d' ' -f1 "$FASSUNGEN" | tr -d '\r' | grep -qx "$1" && return 0
  return 1
}
if [ ! -e "$AGENT_FILE" ]; then
  cp "$AGENT_NEU" "$AGENT_FILE"
  echo "✓ Agent: $AGENT_FILE"
else
  HAT_HASH="$(hash_of "$AGENT_FILE")"
  if [ "$HAT_HASH" = "$NEU_HASH" ]; then
    echo "✓ Agent schon aktuell: $AGENT_FILE"
  elif unsere_fassung "$HAT_HASH"; then
    backup "$AGENT_FILE"
    cp "$AGENT_NEU" "$AGENT_FILE"
    echo "✓ Agent aktualisiert: $AGENT_FILE"
  else
    cp "$AGENT_NEU" "$AGENT_FILE.neu"
    echo "· Agent: Du hast ihn angepasst, deine Fassung bleibt stehen ($AGENT_FILE)."
    echo "  Die neue Fassung liegt daneben: $AGENT_FILE.neu"
    echo "  Zum Übernehmen sag Claude: „Vergleich meinen carousel-producer mit der .neu-Datei und übernimm das Neue, meine Änderungen bleiben.“"
  fi
fi
# Stempel nur, wenn jetzt unsere Fassung liegt. So erkennt das nächste Update sie wieder.
if [ "$(hash_of "$AGENT_FILE")" = "$NEU_HASH" ]; then printf '%s\n' "$NEU_HASH" > "$AGENT_STEMPEL"; fi

# 2. Kern-Skills. Gleiche Regel wie beim Agenten, je Datei des Skills: Fehlt sie, wird sie kopiert. Ist sie eine unserer
#    Fassungen (skills/fassungen.sha256 oder Stempel .installiert im Skill-Ordner), wird sie ersetzt. Sonst hat die Person
#    sie geändert: Sie bleibt stehen, die neue Fassung liegt daneben als <datei>.neu (Claude Code lädt nur SKILL.md).
#    Eigene Dateien der Person im Skill-Ordner bleiben unberührt, gelöscht wird nichts.
SKILL_FASSUNGEN="$REPO_DIR/skills/fassungen.sha256"
# steht_drin <liste> <hash> <ab-feld> <pfad>: Gibt es in der Liste eine Zeile "<hash> … <pfad>", Pfad ab Feld <ab-feld>?
steht_drin() {
  [ -f "$1" ] && grep "^$2 " "$1" | tr -d '\r' | cut -d' ' -f"$3"- | grep -xF -- "$4" >/dev/null
}
mkdir -p "$SKILLS_DIR"
for s in carousel-konzept carousel-build carousel-assets; do
  ZIEL="$SKILLS_DIR/$s"; STEMPEL="$ZIEL/.installiert"; STEMPEL_NEU=""; KOPIERT=0; BEHALTEN=""
  while IFS= read -r rel; do
    neu="$REPO_DIR/skills/$s/$rel"; ziel="$ZIEL/$rel"; h_neu="$(hash_of "$neu")"
    if [ ! -e "$ziel" ]; then
      mkdir -p "$(dirname "$ziel")"; cp "$neu" "$ziel"; KOPIERT=1
    else
      h_hat="$(hash_of "$ziel")"
      if [ "$h_hat" = "$h_neu" ]; then :
      elif steht_drin "$STEMPEL" "$h_hat" 2 "$rel" || steht_drin "$SKILL_FASSUNGEN" "$h_hat" 3 "$s/$rel"; then
        cp "$neu" "$ziel"; KOPIERT=1
      else
        cp "$neu" "$ziel.neu"; BEHALTEN="$BEHALTEN    $ziel"$'\n'
      fi
    fi
    # Stempel nur für Dateien, auf denen jetzt unsere Fassung liegt. So erkennt das nächste Update sie wieder.
    if [ "$(hash_of "$ziel")" = "$h_neu" ]; then STEMPEL_NEU="$STEMPEL_NEU$h_neu $rel"$'\n'; fi
  done < <(cd "$REPO_DIR/skills/$s" && find . -type f ! -name .DS_Store | sed 's|^\./||' | sort)
  printf '%s' "$STEMPEL_NEU" > "$STEMPEL"
  if [ "$KOPIERT" = 1 ]; then echo "✓ Skill: $s"
  elif [ -z "$BEHALTEN" ]; then echo "✓ Skill schon aktuell: $s"; fi
  if [ -n "$BEHALTEN" ]; then
    echo "· Skill $s: Du hast Dateien angepasst, deine Fassung bleibt stehen:"
    printf '%s' "$BEHALTEN"
    echo "  Die neue Fassung liegt jeweils daneben als <datei>.neu"
    echo "  Zum Übernehmen sag Claude: „Vergleich meinen Skill $s mit den .neu-Dateien und übernimm das Neue, meine Änderungen bleiben.“"
  fi
done

# 3. Helfer-Skills (nur wenn noch nicht vorhanden — deine Versionen bleiben unangetastet)
for s in higgsfield-generate tiefe-recherche; do
  if [ -e "$SKILLS_DIR/$s" ]; then
    echo "· Skill $s existiert schon — übersprungen"
  else
    cp -R "$REPO_DIR/skills/$s" "$SKILLS_DIR/$s"
    echo "✓ Skill: $s"
  fi
done

# 4. Asset-Bibliothek (nur anlegen, wenn keine existiert — nie eine gefüllte überschreiben)
if [ -e "$LIB_DIR" ]; then
  echo "· Bibliothek existiert schon: $LIB_DIR — unangetastet"
else
  mkdir -p "$(dirname "$LIB_DIR")"
  cp -R "$REPO_DIR/library" "$LIB_DIR"
  echo "✓ Bibliothek (leer): $LIB_DIR"
fi

# 5. Anmeldung für die Kommandozentrale (Agentic OS ab 0.6.0): eine Datei außerhalb
#    von Obsidian, die Kommandozentrale zeigt dann den Reiter "Carousel".
#    Am Plugin wird nichts geändert. Details: agentic-os-tab/EINBAU.md
abs_pfad() { (cd "$1" 2>/dev/null && { pwd -W 2>/dev/null || pwd; }); }
json_esc() { printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g'; }
BASIS="$HOME"
if [ -n "${USERPROFILE:-}" ] && command -v cygpath >/dev/null 2>&1; then BASIS="$(cygpath -u "$USERPROFILE")"; fi
DATEN_ABS="$(abs_pfad "${CAROUSEL_DATEN:-$HOME/Downloads}" || true)"
if [ -n "$DATEN_ABS" ]; then
  SYS_DIR="$BASIS/.skaile/systeme"
  if mkdir -p "$SYS_DIR" 2>/dev/null && cat > "$SYS_DIR/.carousel.json.tmp" <<EOF
{
  "id": "carousel",
  "name": "Carousel",
  "system": "carousel-producer-plugin",
  "agent": "carousel-producer",
  "ordner": "$(json_esc "$(abs_pfad "$REPO_DIR")")",
  "daten": "$(json_esc "$DATEN_ABS")",
  "angemeldet": "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
}
EOF
  then
    mv "$SYS_DIR/.carousel.json.tmp" "$SYS_DIR/carousel.json"
    echo "✓ Reiter angemeldet: $SYS_DIR/carousel.json"
  else
    echo "· Anmeldung für die Kommandozentrale nicht geschrieben (siehe agentic-os-tab/EINBAU.md)"
  fi
else
  echo "· Downloads-Ordner nicht gefunden, Reiter nicht angemeldet (siehe agentic-os-tab/EINBAU.md)"
fi

# 6. Voraussetzungen prüfen
echo ""
echo "==> Voraussetzungen:"
for cmd in node npx ffmpeg python3; do
  if command -v "$cmd" >/dev/null 2>&1; then echo "  ✓ $cmd"; else echo "  ✗ FEHLT: $cmd"; fi
done

echo ""
echo "==> Fertig. Nächste Schritte:"
echo "  1. Das Setup-Interview läuft direkt in dieser Claude-Session weiter (siehe SETUP-PROMPT.md)"
echo "  2. Danach Claude Code neu starten, damit Agent + Skills geladen werden"
echo "  3. Ab dann reicht: 'carousel zu <THEMA>'"

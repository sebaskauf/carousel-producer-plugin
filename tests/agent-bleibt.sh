#!/usr/bin/env bash
# Prüft install.sh, Schritt 1: Ein vom Nutzer angepasster Agent bleibt beim Update stehen, die neue Fassung liegt daneben.
# Läuft in einem eigenen HOME unter /tmp (nichts am echten ~/.claude). Aufruf: bash tests/agent-bleibt.sh
set -euo pipefail
REPO="$(cd "$(dirname "$0")/.." && pwd)"
FEHLER=0
pruef() { if eval "$2"; then echo "  ok   $1"; else echo "  FEHL $1"; FEHLER=1; fi; }
hash_of() { tr -d '\r' < "$1" | { command -v sha256sum >/dev/null 2>&1 && sha256sum || shasum -a 256; } | cut -d' ' -f1; }
lauf() { env -u USERPROFILE HOME="$1" CAROUSEL_DATEN="$1/nicht-da" bash "$REPO/install.sh" > "$1/ausgabe.txt" 2>&1; }
neu_home() { local h; h="$(mktemp -d "${TMPDIR:-/tmp}/carousel-agent-XXXXXX")"; echo "$h"; }
AGENT_REL=".claude/agents/carousel-producer.md"
NEU_HASH="$(hash_of "$REPO/agent/carousel-producer.md")"

echo "1) Frisch"
H="$(neu_home)"; lauf "$H"
pruef "Agent liegt da und ist die neue Fassung" '[ "$(hash_of "$H/$AGENT_REL")" = "$NEU_HASH" ]'
pruef "Stempel geschrieben" '[ "$(cat "$H/$AGENT_REL.installiert")" = "$NEU_HASH" ]'
pruef "keine .neu-Datei" '[ ! -e "$H/$AGENT_REL.neu" ]'

echo "2) Alte, unveränderte Fassung (d4cdcda, ohne Stempel, wie bei Mitgliedern bis heute)"
H="$(neu_home)"; mkdir -p "$H/.claude/agents"
git -C "$REPO" show d4cdcda:agent/carousel-producer.md > "$H/$AGENT_REL"
lauf "$H"
pruef "durch die neue ersetzt" '[ "$(hash_of "$H/$AGENT_REL")" = "$NEU_HASH" ]'
pruef "Sicherung der alten da" 'ls "$H/.claude/agents/" | grep -q "carousel-producer.md.bak-"'
pruef "keine .neu-Datei" '[ ! -e "$H/$AGENT_REL.neu" ]'

echo "3) Alte Fassung mit Windows-Zeilenenden (CRLF)"
H="$(neu_home)"; mkdir -p "$H/.claude/agents"
git -C "$REPO" show d4cdcda:agent/carousel-producer.md | sed 's/$/\r/' > "$H/$AGENT_REL"
lauf "$H"
pruef "als unsere Fassung erkannt und ersetzt" '[ "$(hash_of "$H/$AGENT_REL")" = "$NEU_HASH" ] && [ ! -e "$H/$AGENT_REL.neu" ]'

echo "4) Vom Nutzer angepasst"
H="$(neu_home)"; lauf "$H"
printf '\nMeine Regel: Ich schreibe immer per Sie.\n' >> "$H/$AGENT_REL"
EIGEN_HASH="$(hash_of "$H/$AGENT_REL")"
lauf "$H"
pruef "eigene Fassung bleibt Zeichen für Zeichen" '[ "$(hash_of "$H/$AGENT_REL")" = "$EIGEN_HASH" ]'
pruef "neue Fassung liegt daneben als .neu" '[ "$(hash_of "$H/$AGENT_REL.neu")" = "$NEU_HASH" ]'
pruef "keine Sicherung verschoben" '! ls "$H/.claude/agents/" | grep -q "carousel-producer.md.bak-"'
pruef "Hinweis in der Ausgabe" 'grep -q "deine Fassung bleibt stehen" "$H/ausgabe.txt"'
pruef ".neu wird nicht als Agent geladen (keine .md-Endung)" '[ "$(ls "$H/.claude/agents/" | grep -c "\.md$")" = "1" ]'
lauf "$H"
pruef "zweites Update: weiter unverändert" '[ "$(hash_of "$H/$AGENT_REL")" = "$EIGEN_HASH" ]'

echo "5) Liste der Fassungen enthält die aktuelle (sonst erkennt das nächste Update sie ohne Stempel nicht)"
pruef "aktuelle Fassung in agent/fassungen.sha256" 'cut -d" " -f1 "$REPO/agent/fassungen.sha256" | grep -qx "$NEU_HASH"'

exit $FEHLER

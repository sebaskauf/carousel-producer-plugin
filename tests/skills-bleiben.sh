#!/usr/bin/env bash
# Prüft install.sh, Schritt 2: Von der Person geänderte Dateien der Kern-Skills bleiben beim Update stehen, die neue
# Fassung liegt daneben als <datei>.neu. Eigene Dateien im Skill-Ordner bleiben, nichts wird gelöscht oder weggeschoben.
# Läuft in eigenen HOMEs unter mktemp, mit Leerzeichen im Pfad (nichts am echten ~/.claude). Aufruf: bash tests/skills-bleiben.sh
set -euo pipefail
REPO="$(cd "$(dirname "$0")/.." && pwd)"
FEHLER=0
pruef() { if eval "$2"; then echo "  ok   $1"; else echo "  FEHL $1"; FEHLER=1; fi; }
hash_of() { tr -d '\r' < "$1" | { command -v sha256sum >/dev/null 2>&1 && sha256sum || shasum -a 256; } | cut -d' ' -f1; }
TMP="$(mktemp -d "${TMPDIR:-/tmp}/carousel skills-XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
KERN="carousel-konzept carousel-build carousel-assets"
SK=".claude/skills"
KONZEPT="$SK/carousel-konzept/SKILL.md"

neu_home() { mktemp -d "$TMP/home XXXXXX"; }
# lauf <home> [<repo>]: install.sh aus <repo> (Standard: dieses Repo) in <home> ausführen
lauf() {
  if ! env -u USERPROFILE HOME="$1" CAROUSEL_DATEN="$1/nicht-da" bash "${2:-$REPO}/install.sh" > "$1/ausgabe.txt" 2>&1; then
    echo "  FEHL install.sh brach ab:"; sed 's/^/       /' "$1/ausgabe.txt"; FEHLER=1
  fi
}
# dateien <ordner>: alle Dateien darunter, relativ, sortiert
dateien() { (cd "$1" && find . -type f | sed 's|^\./||' | sort); }
# alt_installieren <home> <commit>: Kern-Skills so hinlegen, wie das alte install.sh sie aus <commit> kopiert hat (ohne Stempel)
alt_installieren() {
  local f
  git -C "$REPO" -c core.quotePath=false ls-tree -r --name-only "$2" -- skills/carousel-konzept skills/carousel-build skills/carousel-assets |
    while IFS= read -r f; do mkdir -p "$1/.claude/$(dirname "$f")"; git -C "$REPO" cat-file blob "$2:$f" > "$1/.claude/$f"; done
}
# alle_wie <home> <repo>: jede Datei der Kern-Skills in <repo> liegt inhaltsgleich im HOME
alle_wie() {
  local s rel
  for s in $KERN; do
    while IFS= read -r rel; do
      [ -f "$1/$SK/$s/$rel" ] && [ "$(hash_of "$1/$SK/$s/$rel")" = "$(hash_of "$2/skills/$s/$rel")" ] || return 1
    done < <(dateien "$2/skills/$s")
  done
}
keine_neu() { [ -z "$(find "$1/$SK" -name '*.neu')" ]; }
kein_bak() { [ -z "$(find "$1/$SK" -name '*.bak-*')" ]; }
# stempel_voll <home>: je Kern-Skill ein Stempel mit einer Zeile je Datei
stempel_voll() {
  local s
  for s in $KERN; do
    [ -f "$1/$SK/$s/.installiert" ] && [ "$(wc -l < "$1/$SK/$s/.installiert")" -eq "$(dateien "$REPO/skills/$s" | wc -l)" ] || return 1
  done
}
# stand <home>: Prüfsumme und Pfad jeder Datei unter ~/.claude/skills (für "nichts hat sich geändert")
stand() { dateien "$1/$SK" | while IFS= read -r f; do printf '%s %s\n' "$(hash_of "$1/$SK/$f")" "$f"; done; }

# Nächste Fassung simulieren: Kopie der Auslieferung, SKILL.md von carousel-konzept geändert, eine neue Datei mit
# Leerzeichen im Namen in carousel-build, die neue Fassung in der Liste nachgetragen (wie tools/fassungen.sh es tut).
R2="$TMP/naechste fassung"; mkdir -p "$R2"
cp -R "$REPO/install.sh" "$REPO/agent" "$REPO/skills" "$REPO/library" "$R2/"
printf '\nNeu in der nächsten Fassung: Cover immer zuerst.\n' >> "$R2/skills/carousel-konzept/SKILL.md"
printf 'Neue Referenz.\n' > "$R2/skills/carousel-build/references/neue referenz.md"
printf '%s naechste %s\n' "$(hash_of "$R2/skills/carousel-konzept/SKILL.md")" "carousel-konzept/SKILL.md" >> "$R2/skills/fassungen.sha256"
printf '%s naechste %s\n' "$(hash_of "$R2/skills/carousel-build/references/neue referenz.md")" "carousel-build/references/neue referenz.md" >> "$R2/skills/fassungen.sha256"
R2_HASH="$(hash_of "$R2/skills/carousel-konzept/SKILL.md")"

echo "1) Frisch"
H="$(neu_home)"; lauf "$H"
pruef "alle Dateien der Kern-Skills liegen da, neue Fassung" 'alle_wie "$H" "$REPO"'
pruef "Stempel je Skill mit einer Zeile je Datei" 'stempel_voll "$H"'
pruef "Stempel kennt SKILL.md" 'grep -qxF "$(hash_of "$REPO/skills/carousel-konzept/SKILL.md") SKILL.md" "$H/$SK/carousel-konzept/.installiert"'
pruef "keine .neu-Datei" 'keine_neu "$H"'
VORHER="$(stand "$H")"; lauf "$H"
pruef "zweiter Lauf ändert nichts" '[ "$(stand "$H")" = "$VORHER" ] && grep -q "Skill schon aktuell: carousel-konzept" "$H/ausgabe.txt"'

echo "2) Alte Installation ohne Stempel (d9bf928, wie bei Mitgliedern bis heute), gleiche Fassung"
H="$(neu_home)"; alt_installieren "$H" d9bf928; lauf "$H"
pruef "alles aktuell, keine .neu-Datei" 'alle_wie "$H" "$REPO" && keine_neu "$H"'
pruef "nichts weggeschoben (kein .bak-Ordner)" 'kein_bak "$H"'
pruef "Stempel nachgetragen" '[ -s "$H/$SK/carousel-konzept/.installiert" ]'

echo "3) Update auf die nächste Fassung: alte, unveränderte Fassung ohne Stempel aus der Git-Historie wird ersetzt"
H="$(neu_home)"; alt_installieren "$H" d9bf928; lauf "$H" "$R2"
pruef "SKILL.md durch die neue Fassung ersetzt" '[ "$(hash_of "$H/$KONZEPT")" = "$R2_HASH" ]'
pruef "neue Datei mit Leerzeichen im Namen kopiert" '[ -f "$H/$SK/carousel-build/references/neue referenz.md" ]'
pruef "alles wie die nächste Fassung, keine .neu-Datei, kein .bak" 'alle_wie "$H" "$R2" && keine_neu "$H" && kein_bak "$H"'

echo "4) Alte Fassung mit Windows-Zeilenenden (CRLF)"
H="$(neu_home)"; alt_installieren "$H" d9bf928
find "$H/$SK" -type f | while IFS= read -r f; do awk '{ printf "%s\r\n", $0 }' "$f" > "$f.tmp" && mv "$f.tmp" "$f"; done
pruef "Vorbedingung: Datei hat wirklich CRLF" 'grep -q "$(printf "\r")" "$H/$KONZEPT"'
lauf "$H" "$R2"
pruef "als unsere Fassung erkannt und ersetzt" '[ "$(hash_of "$H/$KONZEPT")" = "$R2_HASH" ] && keine_neu "$H"'

echo "5) Stempel allein reicht (Liste kennt die alte Fassung nicht)"
R3="$TMP/ohne liste"; mkdir -p "$R3"; cp -R "$R2/." "$R3/"; : > "$R3/skills/fassungen.sha256"
H="$(neu_home)"; lauf "$H"; lauf "$H" "$R3"
pruef "über den Stempel erkannt und ersetzt" '[ "$(hash_of "$H/$KONZEPT")" = "$R2_HASH" ] && keine_neu "$H"'

echo "6) Von der Person geändert, plus eigene Dateien im Skill-Ordner"
H="$(neu_home)"; lauf "$H"
printf '\nMeine Regel: Ich schreibe immer per Sie.\r\n' >> "$H/$KONZEPT"
cp "$H/$KONZEPT" "$TMP/eigen-skill.md"
mkdir -p "$H/$SK/carousel-build/eigene vorlagen"
printf 'Meine Notizen\n' > "$H/$SK/carousel-build/references/meine notizen.md"
printf 'Vorlage\n' > "$H/$SK/carousel-build/eigene vorlagen/cover.html"
lauf "$H" "$R2"
pruef "eigene SKILL.md bleibt Zeichen für Zeichen" 'cmp -s "$H/$KONZEPT" "$TMP/eigen-skill.md"'
pruef "neue Fassung liegt daneben als SKILL.md.neu" '[ "$(hash_of "$H/$KONZEPT.neu")" = "$R2_HASH" ]'
pruef "eigene Dateien bleiben" '[ "$(cat "$H/$SK/carousel-build/references/meine notizen.md")" = "Meine Notizen" ] && [ "$(cat "$H/$SK/carousel-build/eigene vorlagen/cover.html")" = "Vorlage" ]'
pruef "übrige Dateien aktualisiert" '[ -f "$H/$SK/carousel-build/references/neue referenz.md" ] && [ "$(hash_of "$H/$SK/carousel-build/SKILL.md")" = "$(hash_of "$R2/skills/carousel-build/SKILL.md")" ]'
pruef "nichts weggeschoben (kein .bak)" 'kein_bak "$H"'
pruef "Hinweis in der Ausgabe" 'grep -q "carousel-konzept: Du hast Dateien angepasst, deine Fassung bleibt stehen" "$H/ausgabe.txt" && grep -qF "$H/$KONZEPT" "$H/ausgabe.txt" && grep -q "Vergleich meinen Skill carousel-konzept mit den .neu-Dateien" "$H/ausgabe.txt"'
pruef "Stempel nennt die geänderte SKILL.md nicht als unsere" '[ -f "$H/$SK/carousel-konzept/.installiert" ] && ! grep -q " SKILL.md$" "$H/$SK/carousel-konzept/.installiert"'
pruef ".neu wird nicht als Skill geladen (genau eine SKILL.md im Skill-Ordner)" '[ "$(find "$H/$SK/carousel-konzept" -name SKILL.md | wc -l | tr -d " ")" = "1" ]'

echo "7) Zweites Update bleibt stabil"
VORHER="$(stand "$H")"; lauf "$H" "$R2"
pruef "kein Byte im Skill-Ordner geändert, keine neue Datei" '[ "$(stand "$H")" = "$VORHER" ]'
pruef "eigene SKILL.md weiter Zeichen für Zeichen" 'cmp -s "$H/$KONZEPT" "$TMP/eigen-skill.md"'
pruef "Hinweis wieder in der Ausgabe" 'grep -q "deine Fassung bleibt stehen" "$H/ausgabe.txt"'

echo "8) Liste der Fassungen enthält die aktuelle (sonst erkennt das nächste Update sie ohne Stempel nicht)"
in_liste() {
  local s rel
  for s in $KERN; do
    while IFS= read -r rel; do
      grep "^$(hash_of "$REPO/skills/$s/$rel") " "$REPO/skills/fassungen.sha256" | cut -d' ' -f3- | grep -xF -- "$s/$rel" >/dev/null || { echo "       fehlt: $s/$rel"; return 1; }
    done < <(dateien "$REPO/skills/$s")
  done
}
pruef "jede aktuelle Datei in skills/fassungen.sha256" 'in_liste'

exit $FEHLER

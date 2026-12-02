#!/usr/bin/env bash
# Schreibt die Listen aller je ausgelieferten Fassungen aus der Git-Historie neu. install.sh erkennt daran eine
# unveränderte alte Fassung bei Mitgliedern ohne Stempel und ersetzt sie. Alles andere gilt als von der Person geändert.
#   agent/fassungen.sha256   <sha256> <commit>
#   skills/fassungen.sha256  <sha256> <commit> <skill>/<datei>   (nur die Kern-Skills aus install.sh, Schritt 2)
# Prüfsumme ohne \r (wie hash_of in install.sh), je Fassung der erste Commit, in dem sie auftaucht.
# Für Betreuer: nach jedem Commit, der den Agenten oder einen Kern-Skill ändert, ausführen und die Listen mitcommitten:
#   bash tools/fassungen.sh && git add agent/fassungen.sha256 skills/fassungen.sha256
# Die Tests (tests/agent-bleibt.sh, tests/skills-bleiben.sh) schlagen fehl, wenn die aktuelle Fassung fehlt.
set -euo pipefail
cd "$(dirname "$0")/.."
KERN_SKILLS="skills/carousel-konzept skills/carousel-build skills/carousel-assets"

sha() {
  if command -v sha256sum >/dev/null 2>&1; then tr -d '\r' | sha256sum | cut -d' ' -f1
  else tr -d '\r' | shasum -a 256 | cut -d' ' -f1; fi
}

# fassungen <pfad>...: "<sha256> <commit> <datei>" je neuer Fassung, älteste zuerst
fassungen() {
  git rev-list --reverse HEAD -- "$@" | while IFS= read -r c; do
    kurz="$(git rev-parse --short "$c")"
    git -c core.quotePath=false ls-tree -r --name-only "$c" -- "$@" | while IFS= read -r f; do
      printf '%s %s %s\n' "$(git cat-file blob "$c:$f" | sha)" "$kurz" "$f"
    done
  done | awk '{ p = $0; sub(/^[^ ]+ [^ ]+ /, "", p); if (!(($1 " " p) in da)) { da[$1 " " p] = 1; print } }'
}

# shellcheck disable=SC2086 # KERN_SKILLS sind feste Pfade ohne Leerzeichen
fassungen agent/carousel-producer.md | cut -d' ' -f1,2 > agent/fassungen.sha256
fassungen $KERN_SKILLS | sed 's|^\([^ ]* [^ ]*\) skills/|\1 |' > skills/fassungen.sha256
echo "✓ agent/fassungen.sha256: $(wc -l < agent/fassungen.sha256 | tr -d ' ') Fassungen"
echo "✓ skills/fassungen.sha256: $(wc -l < skills/fassungen.sha256 | tr -d ' ') Fassungen"

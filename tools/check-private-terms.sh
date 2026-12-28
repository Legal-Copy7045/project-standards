#!/usr/bin/env bash
# Shows how often each private term (your PRIVACY_DENYLIST list) matches in every repository, so you can make an
# over-broad term exact before uploading the list with apply-repo-settings.sh. Run it on your own computer; it prints
# only term numbers, folders and counts, never the matched text or the terms.
#
#   bash check-private-terms.sh ~/private-terms.txt            # all repositories, current files
#   bash check-private-terms.sh ~/private-terms.txt HOA-Portal # just these
#
# Terms are numbered like the privacy guard numbers them: real entries only (blank lines and lines starting with #
# don't count), matched case-insensitively as Perl-style regular expressions. Only each repository's current files are
# searched (not its history). Windows: run it with "C:\Program Files\Git\bin\bash.exe".
set -uo pipefail
OWNER="suspicious-goose"
REPOS=(gravity-controller Magic-bHAnds home-inventory MMM-KiaAccess HOA-Portal open-pitmaster watchgrapher project-standards)
TERMS="${1:?usage: check-private-terms.sh <terms file> [repo ...]}"; shift
[ -s "$TERMS" ] || { echo "$TERMS is missing or empty."; exit 1; }
[ $# -gt 0 ] && REPOS=("$@")
work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
mapfile -t terms < <(grep -v -E '^[[:space:]]*(#|$)' "$TERMS" | sed -E 's/^[[:space:]]+|[[:space:]]+$//g')
echo "${#terms[@]} terms. Folders shown two levels deep; counts are matching lines."
for repo in "${REPOS[@]}"; do
  git clone -q --depth 1 "https://github.com/$OWNER/$repo" "$work/$repo" 2>/dev/null || { echo "== $repo: can't clone"; continue; }
  echo "== $repo"
  hits=0
  for i in "${!terms[@]}"; do
    out="$(git -C "$work/$repo" grep -I -i -c -P -e "${terms[$i]}" 2>/dev/null)" || continue
    [ -n "$out" ] || continue
    hits=1
    total=$(awk -F: '{s+=$NF} END {print s}' <<<"$out")
    where=$(awk -F: '{n=split($1,p,"/"); d=(n>2)? p[1]"/"p[2] : (n==2? p[1] : "(top)"); c[d]+=$NF} END {for (k in c) printf "%s %d, ", k, c[k]}' <<<"$out")
    echo "  term #$((i + 1)): $total line(s) in ${where%, }"
  done
  [ $hits = 1 ] || echo "  no matches"
done

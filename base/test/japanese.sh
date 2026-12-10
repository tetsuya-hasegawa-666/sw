#!/usr/bin/env bash
# japanese.sh -- the test of ../lib/japanese.awk. Each case runs japanese.awk on a sample library and a sample YAML
# of a temporary folder.
# Output: "ok N - CASE" or "not ok N - CASE" for each case, then "# japanese.sh, not ok: none" or the number.
# Exit status: 0 all ok / 1 a case is not ok
set -uo pipefail
. "${0%/*}/../lib/place.sh"
lib=$(place lib)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
n=0
bad=0
t=$'\t'
# A text in UTF-8 from the U+ form, so that this file stays ASCII.
u() { printf '%s\n' "$1" | LC_ALL=C awk -v BINMODE=3 -f "$lib/uplus-decode.awk"; }
printf '%s\n' "# A comment line of the library" "The first item.${t}$(u '(U+6700)(U+521D)')" "alpha${t}$(u '(U+30A2)')" \
    "A view.${t}$(u '(U+898B)(U+308B)')" "it's here${t}x'y" "Old text${t}$(u '(U+53E4)')" >"$tmp/library"
printf '%s\n' "# A view." "items:" "- id: def.v0.01" "  name: alpha" "  meaning: The first item." "  why: 'it''s here'" \
    "  factor:" "  - def.v0.02" "  state: proposed" "  tags: [a b, c]" "  capability: No row for this." >"$tmp/a.yaml"
# The output of japanese.awk in the mode given.
run() { LC_ALL=C awk -v MODE="$1" -v NAME=a.yaml -f "$lib/japanese.awk" "$tmp/library" "$tmp/a.yaml"; }
check() {
    n=$((n + 1))
    if [ "$2" = 0 ]; then echo "ok $n - $1"; else echo "not ok $n - $1"; bad=$((bad + 1)); fi
}
# The output is the lines given.
is() { [ "$out" = "$(printf '%s\n' "$@")" ]; }

out=$(run text)
check "the texts of the library are given in Japanese between single quotes, a ' doubled; the keys and the other lines stay" "$(is "# $(u '(U+898B)(U+308B)')" "items:" "- id: def.v0.01" "  name: '$(u '(U+30A2)')'" "  meaning: '$(u '(U+6700)(U+521D)')'" "  why: 'x''y'" "  factor:" "  - def.v0.02" "  state: proposed" "  tags: [a b, c]" "  capability: No row for this."; echo $?)"
out=$(run missing)
check "missing prints each text without Japanese that needs it, with its line: not a word without a space, nor a [ ] list" "$(is "a.yaml:11${t}No row for this."; echo $?)"
out=$(run used)
check "used prints each text of the library that the YAML holds, once; a line of the library without a tab is no row" "$(is "A view." "alpha" "The first item." "it's here"; echo $?)"

echo "# japanese.sh, not ok: ${bad/#0/none}"
[ "$bad" = 0 ]

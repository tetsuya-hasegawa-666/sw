#!/usr/bin/env bash
# place.sh -- the test of ../lib/place.sh. Each case reads a copy of place.sh in a temporary folder, beside a sample
# table of the places at the place that the table has in base/, so that nothing of base/ is read but place.sh.
# Output: "ok N - CASE" or "not ok N - CASE" for each case, then "# place.sh, not ok: none" or the number.
# Exit status: 0 all ok / 1 a case is not ok
set -uo pipefail
. "${0%/*}/../lib/place.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
n=0
bad=0
t=$'\t'
base=$(place base)
copy=$tmp/b/$(realpath -ms --relative-to="$base" "$(place lib)")/place.sh
table=$tmp/b/$(realpath -ms --relative-to="$base" "$PLACES")
mkdir -p "${copy%/*}" "${table%/*}"
cp "$(place lib)/place.sh" "$copy"
printf '%s\n' "$(head -n 1 "$PLACES")" "# columns: name, place" "a${t}x.tsv" "up${t}../" "d${t}sub/d/" >"$table"
run() { (. "$copy" && place "$1") >"$tmp/out" 2>"$tmp/err"; echo $? >"$tmp/exit"; }
check() {
    n=$((n + 1))
    if [ "$2" = 0 ]; then echo "ok $n - $1"; else echo "not ok $n - $1"; bad=$((bad + 1)); fi
}
code() { [ "$(cat "$tmp/exit")" = "$1" ]; }

run a
check "a name gives its place, absolute, seen from the folder of the table" "$(code 0 && [ "$(cat "$tmp/out")" = "${table%/*}/x.tsv" ] && [ ! -s "$tmp/err" ]; echo $?)"
run up
check "a folder is given without / at its end, and .. goes up" "$(code 0 && [ "$(cat "$tmp/out")" = "${table%/*/*}" ]; echo $?)"
run d
check "a folder under the folder of the table" "$(code 0 && [ "$(cat "$tmp/out")" = "${table%/*}/sub/d" ]; echo $?)"
run z
check "a name that the table does not have fails" "$(code 1 && [ "$(cat "$tmp/err")" = "FAIL ${table##*/}: no place for the name: z" ] && [ ! -s "$tmp/out" ]; echo $?)"
run "# columns: name, place"
check "a comment line is no row" "$(code 1; echo $?)"
check "PLACES is the place of the table, beside the folder of place.sh" "$([ "$(. "$copy" && echo "$PLACES")" = "$table" ]; echo $?)"

echo "# place.sh, not ok: ${bad/#0/none}"
[ "$bad" = 0 ]

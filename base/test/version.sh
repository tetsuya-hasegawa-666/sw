#!/usr/bin/env bash
# version.sh -- the test of ../bin/version.sh. Each case runs the command in a box (lib/box.sh) with the table of the
# forms and the forms of base/, against a copy of that box as the copy of before, so that nothing of base/ is
# changed. The form that the cases change is the one of the second row of the table.
# Output: "ok N - CASE" or "not ok N - CASE" for each case, then "# version.sh, not ok: none" or the number.
# Exit status: 0 all ok / 1 a case is not ok
set -uo pipefail
. "${0%/*}/../lib/place.sh"
. "$(place lib)/box.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
BOX_TOP=$tmp
n=0
bad=0
t=$'\t'

# A box with the forms of base/, and its copy of before.
fresh() {
    box_new
    box_forms
    table=$(box_place forms)
    command=$(box_place bin)/version.sh
    row=$(grep -v '^#' "$table" | sed -n 2p)
    format=${row%%"$t"*}
    form=${table%/*}/${row#*"$t"}
    shown=$(realpath -ms --relative-to="$BOX" -- "$form")
    rm -rf "$tmp/old"
    mkdir -p "$tmp/old"
    cp -r -- "$BOX" "$tmp/old/"
    old=$tmp/old/${BOX##*/}
}
cmd() { "$command" "$@" >"$tmp/out" 2>"$tmp/err"; echo $? >"$tmp/exit"; }
check() {
    n=$((n + 1))
    if [ "$2" = 0 ]; then echo "ok $n - $1"; else echo "not ok $n - $1"; bad=$((bad + 1)); fi
}
code() { [ "$(cat "$tmp/exit")" = "$1" ]; }
rows() { grep -v '^#' "$table" | wc -l; }

fresh
cmd "$old"
check "forms that are those of before pass, 1 line for each form of the table" "$(code 0 && [ "$(grep -c '^PASS ' "$tmp/out")" = "$(rows)" ] && [ ! -s "$tmp/err" ] && grep -qx "PASS $shown" "$tmp/out"; echo $?)"

fresh
line=$(grep "${t}description${t}" "$form" | head -n 1)
sed -i "s|^${line%%"$t"*}${t}description${t}.*|${line%%"$t"*}${t}description${t}Another description.|" "$form"
cmd "$old"
check "a change of a description, a line that does not judge, leaves the name of the format" "$(code 0 && ! cmp -s "$form" "$old/$shown" && grep -qx "PASS $shown" "$tmp/out"; echo $?)"

fresh
printf '%s\n' "zz${t}pattern${t}x" >>"$form"
cmd "$old"
check "a change of a rule without a new name of the format fails" "$(code 1 && grep -qx "FAIL $shown: a rule of the form changed, and the name of its format is still $format" "$tmp/err" && ! grep -qx "PASS $shown" "$tmp/out"; echo $?)"

sed -i "s|^$format$t|$format.next$t|" "$table"
cmd "$old"
check "a change of a rule with another name of the format passes" "$(code 0 && grep -qx "PASS $shown" "$tmp/out"; echo $?)"

fresh
sed -i "/^$format$t/d" "$old/$(realpath -ms --relative-to="$BOX" -- "$table")"
printf '%s\n' "zz${t}pattern${t}x" >>"$form"
cmd "$old"
check "a form that the copy of before does not hold passes" "$(code 0 && grep -qx "PASS $shown" "$tmp/out"; echo $?)"

fresh
cmd
check "without the copy of before it is wrong usage" "$(code 2 && grep -q '^Usage: ' "$tmp/err"; echo $?)"
cmd "$tmp/none"
check "a copy of before that is not a folder is told" "$(code 2 && grep -q '^FAIL .*: the copy of before is not a folder$' "$tmp/err"; echo $?)"
mkdir -p "$tmp/empty"
cmd "$tmp/empty"
check "a copy of before without the table of the forms is told" "$(code 2 && grep -q '^FAIL .*: the copy of before does not hold the table of the forms$' "$tmp/err"; echo $?)"

if [ "$bad" = 0 ]; then echo "# version.sh, not ok: none"; else echo "# version.sh, not ok: $bad"; fi
[ "$bad" = 0 ]

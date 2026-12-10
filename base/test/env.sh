#!/usr/bin/env bash
# env.sh -- the test of ../bin/env.sh. Each case runs the command in a box (lib/box.sh) with a sample file of the
# things outside sw, at the place env of the box, so that nothing of base/ is changed and no thing of the PC is
# asked for but bash.
# Output: "ok N - CASE" or "not ok N - CASE" for each case, then "# env.sh, not ok: none" or the number.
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
format=$(sed -n '1s/^# format: //p' "$(place env)")

# A box with the sample file of the lines given as arguments.
fresh() {
    box_new
    file=$(box_place env)
    command=$(box_place bin)/env.sh
    mkdir -p "${file%/*}"
    printf '%s\n' "# format: $format" "# A note." "$@" >"$file"
}
cmd() { "$command" "$@" >"$tmp/out" 2>"$tmp/err"; echo $? >"$tmp/exit"; }
check() {
    n=$((n + 1))
    if [ "$2" = 0 ]; then echo "ok $n - $1"; else echo "not ok $n - $1"; bad=$((bad + 1)); fi
}
code() { [ "$(cat "$tmp/exit")" = "$1" ]; }
out() { [ "$(cat "$tmp/out")" = "$(printf '%s\n' "$@")" ]; }
err() { [ "$(cat "$tmp/err")" = "$(printf '%s\n' "$@")" ]; }

fresh "a${t}meaning${t}A thing." "a${t}probe${t}true" "a${t}probe${t}echo x | grep -q x" "a${t}state${t}required" \
    "b${t}probe${t}[ -n \"\$HOME\" ]" "b${t}state${t}required"
cmd
check "entries whose probes all end with 0 pass, 1 line for each, and the output of a probe is not shown" "$(code 0 && out "PASS a" "PASS b" && [ ! -s "$tmp/err" ]; echo $?)"

fresh "a${t}probe${t}true" "a${t}probe${t}exit 3" "a${t}probe${t}false" "a${t}state${t}required" "b${t}probe${t}true" "b${t}state${t}required"
cmd
check "each probe that does not end with 0 is named, and the entry does not pass" "$(code 1 && out "PASS b" && err "FAIL a: the probe fails: exit 3" "FAIL a: the probe fails: false"; echo $?)"

fresh "a${t}probe${t}false" "a${t}state${t}not-required" "b${t}probe${t}true" "b${t}state${t}required"
cmd
check "an entry of a state that is not required is not judged" "$(code 0 && out "PASS b" && [ ! -s "$tmp/err" ]; echo $?)"

fresh "a${t}state${t}required" "b${t}probe${t}" "b${t}state${t}required"
cmd
check "an entry of the state required without a probe fails" "$(code 1 && [ ! -s "$tmp/out" ] && err "FAIL a: no probe" "FAIL b: no probe"; echo $?)"

fresh "a${t}probe${t}read x" "a${t}state${t}required"
cmd </dev/null
check "a probe has no standard input: one that reads it does not wait, and fails" "$(code 1 && err "FAIL a: the probe fails: read x"; echo $?)"

fresh "a${t}probe${t}true" "a${t}state${t}required"
cmd x
check "an argument is wrong usage" "$(code 2 && grep -qxF 'Usage: env.sh' "$tmp/err"; echo $?)"
rm -f "$file"
cmd
check "without the file it is told" "$(code 2 && grep -q ': the file is not there$' "$tmp/err"; echo $?)"

echo "# env.sh, not ok: ${bad/#0/none}"
[ "$bad" = 0 ]

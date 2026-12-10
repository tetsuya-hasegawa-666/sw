#!/usr/bin/env bash
# judge.sh -- the test of ../bin/judge.sh. Each case runs the command in a box (lib/box.sh) with the forms of base/,
# a sample definition of 9 items, named as the keys of the form of the definition, a sample file of the things
# outside sw, and 2 sample tests in the folder test of the box: ok.sh, which ends with 0 and counts its runs, and
# no.sh, which ends with 1. The copy of before is a copy of the box. Nothing of base/ is changed.
# Output: "ok N - CASE" or "not ok N - CASE" for each case, then "# judge.sh, not ok: none" or the number.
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
format=$(sed -n '1s/^# format: //p' "$(place definition)")
envformat=$(sed -n '1s/^# format: //p' "$(place env)")
names=(id name meaning why capability factor checked-by state replaced-by)
ok=../test/ok.sh
no=../test/no.sh

# The sample definition: the item I, def.v0.0I, has the name names[I-1], the factors fa[I] and the tests cb[I], each
# a list with spaces between its values.
write() {
    local i id v
    {
        echo "# format: $format"
        for i in 1 2 3 4 5 6 7 8 9; do
            id=def.v0.0$i
            printf '%s\n' "$id${t}name${t}${names[i - 1]}" "$id${t}meaning${t}The item $i." "$id${t}why${t}A why of $i." "$id${t}capability${t}A capability of $i."
            for v in ${fa[i]}; do echo "$id${t}factor${t}$v"; done
            for v in ${cb[i]}; do echo "$id${t}checked-by${t}$v"; done
            echo "$id${t}state${t}proposed"
        done
    } >"$file"
}
# A box with the places that the command uses, the forms, the sample tests and the sample files: the item 1 has the
# items 2 and 3 as its factors, and each other item names the test ok.sh. Then the copy of before.
fresh() {
    box_new
    LC_ALL=C awk -F '\t' '/^#/ || $1 == "base" || $1 == "bin" || $1 == "lib" || $1 == "forms" || $1 == "definition" || $1 == "env"' "$PLACES" >"$(box_of "$PLACES")"
    box_forms
    file=$(box_place definition)
    env=$(box_place env)
    command=$(box_place bin)/judge.sh
    mkdir -p "${file%/*}" "${env%/*}" "$BOX/test"
    printf '%s\n' '#!/usr/bin/env bash' 'echo x >>"${0%/*}/count"' >"$BOX/test/ok.sh"
    printf '%s\n' '#!/usr/bin/env bash' 'exit 1' >"$BOX/test/no.sh"
    printf '%s\n' "# format: $envformat" "a${t}meaning${t}A thing." "a${t}why${t}A why." "a${t}source${t}A source." \
        "a${t}within${t}As it is." "a${t}used-by${t}../bin/" "a${t}content${t}A content." "a${t}probe${t}${1:-true}" \
        "a${t}not-required-when${t}Never." "a${t}steps${t}A step." "a${t}state${t}required" >"$env"
    fa=("" "def.v0.02 def.v0.03" "" "" "" "" "" "" "" "")
    cb=("" "" "$ok" "$ok" "$ok" "$ok" "$ok" "$ok" "$ok" "$ok")
    write
    copy
}
copy() {
    rm -rf "$tmp/old"
    mkdir -p "$tmp/old"
    cp -r -- "$BOX" "$tmp/old/"
    old=$tmp/old/${BOX##*/}
}
cmd() { rm -f "$BOX/test/count"; "$command" "$@" >"$tmp/out" 2>"$tmp/err"; echo $? >"$tmp/exit"; }
check() {
    n=$((n + 1))
    if [ "$2" = 0 ]; then echo "ok $n - $1"; else echo "not ok $n - $1"; bad=$((bad + 1)); fi
}
code() { [ "$(cat "$tmp/exit")" = "$1" ]; }
err() { grep -qxF -e "$1" "$tmp/err"; }
out() { grep -qxF -e "$1" "$tmp/out"; }
passes() { [ "$(grep -c '^PASS ' "$tmp/out")" = "$1" ] && [ "$(grep -c '^FAIL def' "$tmp/err")" = $((9 - $1)) ]; }

fresh
cmd "$old"
check "each item passes: an item of the start point by its test, another item by its factors" "$(code 0 && passes 9 && [ ! -s "$tmp/err" ] && [ "$(head -n 1 "$tmp/out")" = "PASS def.v0.01 id" ] && out "PASS def.v0.09 replaced-by"; echo $?)"
check "a test that 8 items name is run once" "$([ "$(wc -l <"$BOX/test/count")" = 1 ]; echo $?)"

fresh
cb[3]=$no
write; copy
cmd "$old"
check "an item whose test does not end with 0 fails, and so does the item that has it as a factor" "$(code 1 && passes 7 && err "FAIL def.v0.03 meaning: its test fails: $no" && err "FAIL def.v0.01 id: its factor does not pass: def.v0.03"; echo $?)"

fresh
cb[4]=""
write; copy
cmd "$old"
check "an item without a factor and without a checked-by fails: nothing checks it" "$(code 1 && passes 8 && err "FAIL def.v0.04 why: nothing checks the item: it has no factor and no checked-by"; echo $?)"

fresh
cb[1]="$ok $no"
write; copy
cmd "$old"
check "an item with factors and tests needs them all" "$(code 1 && passes 8 && err "FAIL def.v0.01 id: its test fails: $no"; echo $?)"

fresh
cb[5]=../test/none.sh
write; copy
cmd "$old"
check "a test that is not there fails the check of the files, which fails each item that names a test" "$(code 1 && passes 0 && grep -q "^FAIL .*: the place of checked-by is not there: ../test/none.sh$" "$tmp/err" && grep -qF "FAIL def.v0.05 capability: its test fails: ../test/none.sh; the files of base/ do not pass: check.sh, " "$tmp/err" && grep -qF "FAIL def.v0.02 name: the files of base/ do not pass: check.sh, " "$tmp/err"; echo $?)"

fresh
names[8]=other
write; copy
names[8]=replaced-by
cmd "$old"
check "a key of the form of the definition that is not the name of an item fails the items that name a test" "$(code 1 && passes 0 && err "FAIL def.v0.09 other: the files of base/ do not pass: the key replaced-by of the form of the definition is not the name of an item"; echo $?)"

fresh
oldfile=$old/$(realpath -ms --relative-to="$BOX" -- "$file")
printf '%s\n' "def.v0.10${t}name${t}gone" "def.v0.10${t}meaning${t}An item." "def.v0.10${t}why${t}A why." "def.v0.10${t}capability${t}A capability." "def.v0.10${t}checked-by${t}$ok" "def.v0.10${t}state${t}proposed" >>"$oldfile"
cmd "$old"
check "an id of the copy of before that the file does not hold fails the check of the files" "$(code 1 && passes 0 && grep -q ": the entry def.v0.10 of the file before, line [0-9]*, is not in the file$" "$tmp/err" && grep -q "^FAIL def.v0.02 name: the files of base/ do not pass: check.sh --before of .*definition.tsv$" "$tmp/err"; echo $?)"

fresh
table=$(box_place forms)
row=$(grep -v '^#' "$table" | sed -n 2p)
printf '%s\n' "zz${t}pattern${t}x" >>"$old/$(realpath -ms --relative-to="$BOX" -- "${table%/*}/${row#*"$t"}")"
cmd "$old"
check "a form whose rules are not those of the copy of before, with the same name of its format, fails the check of the files" "$(code 1 && passes 0 && err "FAIL def.v0.02 name: the files of base/ do not pass: version.sh"; echo $?)"

fresh false
cmd "$old"
check "a thing outside sw that is not at hand fails the check of the files" "$(code 1 && passes 0 && err "FAIL a: the probe fails: false" && err "FAIL def.v0.02 name: the files of base/ do not pass: env.sh"; echo $?)"

fresh
cmd
check "without the copy of before it is wrong usage" "$(code 2 && grep -q '^Usage: judge.sh OLD$' "$tmp/err"; echo $?)"
cmd "$tmp/none"
check "a copy of before that is not a folder is told" "$(code 2 && grep -q '^FAIL .*: the copy of before is not a folder$' "$tmp/err"; echo $?)"

echo "# judge.sh, not ok: ${bad/#0/none}"
[ "$bad" = 0 ]

#!/usr/bin/env bash
# entry-set.sh -- the test of ../bin/entry-set.sh. Each case runs the command in a box (lib/box.sh) with the forms of
# base/ and a sample file of the format of the definition, at the place of the definition in the box, so that
# nothing of base/ is changed.
# Output: "ok N - CASE" or "not ok N - CASE" for each case, then "# entry-set.sh, not ok: none" or the number.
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

# A box with the forms of base/ and the sample file: 2 items, the first with the second as its factor.
fresh() {
    box_new
    box_forms
    file=$(box_place definition)
    command=$(box_place bin)/entry-set.sh
    mkdir -p "${file%/*}"
    printf '%s\n' "# format: $format" "# A note." \
        "def.v0.01${t}name${t}alpha" "def.v0.01${t}meaning${t}The first item." "def.v0.01${t}why${t}A why of alpha." \
        "def.v0.01${t}capability${t}A capability of alpha." "def.v0.01${t}factor${t}def.v0.02" "def.v0.01${t}state${t}proposed" \
        "def.v0.02${t}name${t}beta" "def.v0.02${t}meaning${t}The second item." "def.v0.02${t}why${t}A why of beta." \
        "def.v0.02${t}capability${t}A capability of beta." "def.v0.02${t}state${t}proposed" >"$file"
    cp "$file" "$tmp/before"
}
cmd() { "$command" "$@" >"$tmp/out" 2>"$tmp/err"; echo $? >"$tmp/exit"; }
check() {
    n=$((n + 1))
    if [ "$2" = 0 ]; then echo "ok $n - $1"; else echo "not ok $n - $1"; bad=$((bad + 1)); fi
}
code() { [ "$(cat "$tmp/exit")" = "$1" ]; }
# The file is the file before with the changes of the sed program given.
is() { sed "$1" "$tmp/before" | cmp -s - "$file"; }
# The command wrote nothing: the file is as before, nothing stands beside it, and standard output is empty.
same() { cmp -s "$tmp/before" "$file" && [ "$(ls "${file%/*}" | grep -c "^${file##*/}")" = 1 ] && [ ! -s "$tmp/out" ]; }
third() { grep -e "^$1$t$2$t" "$file" | cut -f3 | tr '\n' ,; }

fresh
cmd "$file" def.v0.02 "meaning=The second item, changed."
check "a key of an entry gets its value, and the comments and the other lines stay as they are" "$(code 0 && is "s/^def.v0.02${t}meaning${t}.*/def.v0.02${t}meaning${t}The second item, changed./" && [ ! -s "$tmp/out" ] && [ ! -s "$tmp/err" ]; echo $?)"

fresh
cmd "$file" def.v0.02 state=retired replaced-by=def.v0.01
check "a key that is new comes at its place by the order of the keys in the form: an item is retired" "$(code 0 && is "s/^def.v0.02${t}state${t}.*/def.v0.02${t}state${t}retired\ndef.v0.02${t}replaced-by${t}def.v0.01/"; echo $?)"
cmd "$file" def.v0.02 factor=def.v0.01
check "a result that breaks a rule of the form, a loop of factor, is not written, and the lines of the check tell it" "$(code 1 && grep -q "^FAIL $file:[0-9]*: " "$tmp/err"; echo $?)"

fresh
cmd "$file" def.v0.03 state=proposed "capability=A capability of gamma." name=gamma "meaning=The third item." "why=A why of gamma."
check "an entry that is not there is added at the end, its keys in the order of the form" "$(code 0 && head -n "$(wc -l <"$tmp/before")" "$file" | cmp -s - "$tmp/before" && [ "$(tail -n 5 "$file" | cut -f1,2 | tr '\t\n' ' ,')" = "def.v0.03 name,def.v0.03 meaning,def.v0.03 why,def.v0.03 capability,def.v0.03 state," ]; echo $?)"
cmd "$file" def.v0.01 factor=def.v0.03 factor=def.v0.02
check "the values of a list take the place of those that were there, where they were, in the order given" "$(code 0 && [ "$(third def.v0.01 factor)" = "def.v0.03,def.v0.02," ] && [ "$(grep -n "^def.v0.01${t}factor" "$file" | head -n 1 | cut -d: -f1)" = 7 ]; echo $?)"
cmd "$file" def.v0.02 factor+=def.v0.03
check "KEY+= gives a list that is not there its first value" "$(code 0 && [ "$(third def.v0.02 factor)" = "def.v0.03," ]; echo $?)"
cmd "$file" def.v0.01 factor+=def.v0.01
check "a value more that breaks a rule is not written" "$(code 1 && [ "$(third def.v0.01 factor)" = "def.v0.03,def.v0.02," ]; echo $?)"

fresh
cmd "$file" def.v0.01 factor+=def.v0.01
cmd "$file" def.v0.03 name=gamma "meaning=The third item." "why=A why." "capability=A capability." state=proposed
cmd "$file" def.v0.01 factor+=def.v0.03
check "KEY+= gives a list 1 value more, after the values that are there" "$(code 0 && [ "$(third def.v0.01 factor)" = "def.v0.02,def.v0.03," ]; echo $?)"
cmd "$file" def.v0.01 -factor
check "-KEY takes the key out, with all its lines" "$(code 0 && [ "$(third def.v0.01 factor)" = "" ] && grep -q "^def.v0.01${t}state${t}proposed$" "$file"; echo $?)"

fresh
cmd "$file" def.v0.01 -replaced-by
check "-KEY of a key that the entry does not hold fails" "$(code 1 && grep -qxF "FAIL $file: def.v0.01 has no key replaced-by" "$tmp/err" && same; echo $?)"
cmd "$file" def.v0.01 -name
check "taking out a key that is needed is not written" "$(code 1 && grep -q "^FAIL $file:" "$tmp/err" && same; echo $?)"
cmd "$file" def.v0.02 state=bad
check "a value that breaks a rule is not written: the file stays, and nothing stands beside it" "$(code 1 && grep -q "^FAIL $file:[0-9]*: the value of state is not 1 of its values" "$tmp/err" && same; echo $?)"
cmd "$file" Bad-id name=gamma "meaning=The third item." "why=A why." "capability=A capability." state=proposed
check "an entry whose name breaks the form is not added" "$(code 1 && same; echo $?)"
cmd "$file" def.v0.02 other=x
check "a key that the form does not give fails" "$(code 1 && grep -qxF "FAIL $file: the form of $format gives no key of an entry other" "$tmp/err" && same; echo $?)"
cmd "$file" def.v0.02 name+=x
check "KEY+= of a key that is not a list fails" "$(code 1 && grep -qxF "FAIL $file: the key name is not a list" "$tmp/err" && same; echo $?)"
cmd "$file" def.v0.02 name=x -name
check "a key that is given and taken out in 1 run fails" "$(code 1 && grep -qxF "FAIL $file: the key name is given and taken out" "$tmp/err" && same; echo $?)"

cmd "$(box_place forms)" x "format=y"
check "a file of rows is not written" "$(code 1 && grep -q ": the file is not a file of entries$" "$tmp/err"; echo $?)"
cmd "$tmp/none.tsv" x name=y
check "a file that is not there fails" "$(code 1 && grep -qxF "FAIL $tmp/none.tsv: the file is not there" "$tmp/err"; echo $?)"
cmd "$file" def.v0.02
check "without a change it is wrong usage" "$(code 2 && grep -q '^Usage: entry-set.sh FILE ENTRY CHANGE...$' "$tmp/err" && same; echo $?)"
cmd "$file" def.v0.02 "name=a${t}b"
check "a value with a tab is wrong usage" "$(code 2 && same; echo $?)"
cmd "$file" def.v0.02 name
check "a change that is not KEY=VALUE, KEY+=VALUE or -KEY is wrong usage" "$(code 2 && same; echo $?)"

echo "# entry-set.sh, not ok: ${bad/#0/none}"
[ "$bad" = 0 ]

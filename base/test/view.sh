#!/usr/bin/env bash
# view.sh -- the test of ../bin/view.sh. Each case runs the command in a box (lib/box.sh) with the forms of base/, a
# sample definition of 2 items and its own library of the Japanese, so that nothing of base/ and of the view is
# changed.
# Output: "ok N - CASE" or "not ok N - CASE" for each case, then "# view.sh, not ok: none" or the number.
# Exit status: 0 all ok / 1 a case is not ok
set -uo pipefail
. "${0%/*}/../lib/place.sh"
. "$(place lib)/box.sh"
lib=$(place lib)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
BOX_TOP=$tmp
n=0
bad=0
t=$'\t'
# A text in UTF-8 from the U+ form, so that this file stays ASCII.
u() { printf '%s\n' "$1" | LC_ALL=C awk -v BINMODE=3 -f "$lib/uplus-decode.awk"; }

# The rows of the library of the sample: every text of its YAML, in the U+ form.
library=(
    "alpha${t}(U+30A2)"
    "The first item: a test.${t}(U+6700)(U+521D)(U+306E)(U+9805)(U+76EE)(U+FF1A)(U+8A66)(U+3057)"
    "A why of alpha.${t}(U+7406)(U+7531)(U+3042)"
    "A capability of alpha.${t}(U+80FD)(U+529B)(U+3042)"
    "proposed${t}(U+63D0)(U+6848)"
    "The second item.${t}(U+6B21)(U+306E)(U+9805)(U+76EE)"
    "A why of beta.${t}x'y"
    "A capability of beta.${t}(U+80FD)(U+529B)(U+3044)"
)
# The first lines of the library: its comment lines, as the library of base/ holds them.
mapfile -t head < <(LC_ALL=C awk '!/^#/ { exit } { print }' "$(place japanese)")
# The first line of the definition of base/, which gives its format.
first=$(head -1 "$(place definition)")
format=${first#"# format: "}
# A box with the forms, the sample, and the first lines and the rows of the library given as arguments.
fresh() {
    box_new
    box_forms
    file=$(box_place definition)
    folder=$(box_place view)
    name=${file##*/}
    name=${name%.tsv}.yaml
    view=$folder/$name
    command=$(box_place bin)/view.sh
    mkdir -p "${file%/*}"
    printf '%s\n' "$first" \
        "def.v0.01${t}name${t}alpha" "def.v0.01${t}meaning${t}The first item: a test." "def.v0.01${t}why${t}A why of alpha." \
        "def.v0.01${t}capability${t}A capability of alpha." "def.v0.01${t}factor${t}def.v0.02" "def.v0.01${t}state${t}proposed" \
        "def.v0.02${t}name${t}beta" "def.v0.02${t}meaning${t}The second item." "def.v0.02${t}why${t}A why of beta." \
        "def.v0.02${t}capability${t}A capability of beta." "def.v0.02${t}state${t}adopted" >"$file"
    library_file=$(box_place japanese)
    mkdir -p "${library_file%/*}"
    printf '%s\n' "${head[@]}" "$@" >"$library_file"
}
cmd() { "$command" "$@" >"$tmp/out" 2>"$tmp/err"; echo $? >"$tmp/exit"; }
check() {
    n=$((n + 1))
    if [ "$2" = 0 ]; then echo "ok $n - $1"; else echo "not ok $n - $1"; bad=$((bad + 1)); fi
}
code() { [ "$(cat "$tmp/exit")" = "$1" ]; }

fresh "${library[@]}"
cmd --english
printf '%s\n' "format: $format" "items:" "- id: def.v0.01" "  name: alpha" "  meaning: 'The first item: a test.'" \
    "  why: A why of alpha." "  capability: A capability of alpha." "  factor:" "  - def.v0.02" "  state: proposed" \
    "- id: def.v0.02" "  name: beta" "  meaning: The second item." "  why: A why of beta." \
    "  capability: A capability of beta." "  state: adopted" >"$tmp/expect"
check "--english prints the YAML in English, the keys of each item in the order of the file" "$(code 0 && cmp -s "$tmp/expect" "$tmp/out"; echo $?)"
check "--english writes nothing" "$([ ! -e "$folder" ]; echo $?)"

fresh "${library[@]}"
cmd
check "the view is written, in the folder view of the table of the places, which is made" "$(code 0 && grep -qxF "PASS ${folder##*/}/$name: written" "$tmp/out" && [ -f "$view" ]; echo $?)"
check "the values are in Japanese between single quotes, and the keys stay English" "$(grep -qx "  name: '$(u '(U+30A2)')'" "$view" && grep -qx "  meaning: '$(u '(U+6700)(U+521D)(U+306E)(U+9805)(U+76EE)(U+FF1A)(U+8A66)(U+3057)')'" "$view" && grep -qx "  state: '$(u '(U+63D0)(U+6848)')'" "$view"; echo $?)"
check "a value without a row stays as it is: an id, and a word without a space" "$(grep -qx -e '  - def.v0.02' "$view" && grep -qx -e '- id: def.v0.01' "$view" && grep -qx '  name: beta' "$view" && grep -qx '  state: adopted' "$view"; echo $?)"
check "a single quote of the Japanese is doubled" "$(grep -qx "  why: 'x''y'" "$view"; echo $?)"

fresh "${library[@]:1}"
cmd --missing
check "--missing prints nothing for a word without a space that has no row" "$(code 0 && [ ! -s "$tmp/out" ]; echo $?)"

fresh "${library[@]:0:1}" "${library[@]:2}"
cmd
check "a text without Japanese is named, and the view is not written" "$(code 1 && grep -qxF "FAIL $name:5: no Japanese for the text: The first item: a test." "$tmp/err" && [ ! -e "$view" ]; echo $?)"
cmd --missing
check "--missing prints the text without Japanese and its line" "$(code 0 && [ "$(cat "$tmp/out")" = "$name:5${t}The first item: a test." ]; echo $?)"

fresh "${library[@]}" "Old text${t}(U+53E4)"
cmd --unused
check "--unused prints the texts of the library that the YAML does not hold, and no first line" "$(code 0 && [ "$(cat "$tmp/out")" = "Old text" ]; echo $?)"

fresh "${library[@]}"
printf '%s\n' "def.v0.03${t}name${t}gamma" >>"$file"
cmd
check "a file that breaks its form is named with its line, and nothing is written" "$(code 1 && grep -q "^FAIL .*${file##*/}:[0-9][0-9]*: " "$tmp/err" && [ ! -e "$view" ]; echo $?)"

fresh "${library[@]}"
cmd --english --missing
check "2 options are wrong usage" "$(code 2 && grep -qxF 'Usage: view.sh [--english | --missing | --unused]' "$tmp/err"; echo $?)"
cmd --other
check "an option that is not known is wrong usage" "$(code 2; echo $?)"

echo "# view.sh, not ok: ${bad/#0/none}"
[ "$bad" = 0 ]

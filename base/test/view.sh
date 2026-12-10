#!/usr/bin/env bash
# view.sh -- the test of ../bin/view.sh. Each case runs the command in a box (lib/box.sh) with the forms of base/, a
# sample definition of 2 items, and the library of the Japanese of base/, which holds the Japanese of the forms, with
# the rows of the sample in place of its rows of the same texts; so nothing of base/ and of the view is changed.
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
u() { printf '%s\n' "$1" | LC_ALL=C awk -v BINMODE=3 -f "$lib/uplus-decode.awk" --source '{ print uplus_decode($0) }'; }

# The rows of the library of the sample: every text of its view that needs Japanese, in the U+ form.
library=(
    "The first item: a test.${t}(U+6700)(U+521D)(U+306E)(U+9805)(U+76EE)(U+FF1A)(U+8A66)(U+3057)"
    "A note of the sample, in 2 lines.${t}(U+6CE8)(U+8A18)"
    "alpha${t}(U+30A2)"
    "A why of alpha.${t}(U+7406)(U+7531)(U+3042)"
    "A capability of alpha.${t}(U+80FD)(U+529B)(U+3042)"
    "proposed${t}(U+63D0)(U+6848)"
    "beta${t}(U+30D9)"
    "The second item.${t}(U+6B21)(U+306E)(U+9805)(U+76EE)"
    "A why of beta.${t}x'y"
    "A capability of beta.${t}(U+80FD)(U+529B)(U+3044)"
    "adopted${t}(U+63A1)(U+7528)"
)
# The first line of the definition of base/, which gives its format.
first=$(head -n 1 "$(place definition)")
format=${first#"# format: "}
# A box with the forms, the sample, and the library of base/ without its rows of the texts of the rows given as
# arguments, and with those rows at its end.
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
    printf '%s\n' "$first" "# A note of the sample," "# in 2 lines." \
        "def.v0.01${t}name${t}alpha" "def.v0.01${t}meaning${t}The first item: a test." "def.v0.01${t}why${t}A why of alpha." \
        "def.v0.01${t}capability${t}A capability of alpha." "def.v0.01${t}factor${t}def.v0.02" "def.v0.01${t}state${t}proposed" \
        "def.v0.02${t}name${t}beta" "def.v0.02${t}meaning${t}The second item." "def.v0.02${t}why${t}A why of beta." \
        "def.v0.02${t}capability${t}A capability of beta." "def.v0.02${t}state${t}adopted" >"$file"
    library_file=$(box_place japanese)
    mkdir -p "${library_file%/*}"
    { printf '%s\n' "${library[@]}" | LC_ALL=C awk -F '\t' 'NR == FNR { s[$1]; next } /^#/ || !($1 in s)' - "$(place japanese)"
        printf '%s\n' "$@"; } >"$library_file"
}
# The views and an other file in the folder of the views, before the command: each holds the line old.
old() { mkdir -p "$folder"; for f in "$name" old.yaml note.txt; do echo old >"$folder/$f"; done; }
cmd() { "$command" "$@" >"$tmp/out" 2>"$tmp/err"; echo $? >"$tmp/exit"; }
check() {
    n=$((n + 1))
    if [ "$2" = 0 ]; then echo "ok $n - $1"; else echo "not ok $n - $1"; bad=$((bad + 1)); fi
}
code() { [ "$(cat "$tmp/exit")" = "$1" ]; }
# Nothing is written, and nothing is taken out: the files of old() hold old, and no other view is there.
kept() { for f in "$name" old.yaml note.txt; do [ "$(cat "$folder/$f")" = old ] || return 1; done; [ "$(ls "$folder" | wc -l)" = 3 ]; }

fresh "${library[@]}"
cmd --english "$file"
printf '%s\n' "# A note of the sample, in 2 lines." "format: $format" "items:" "- id: def.v0.01" "  name: alpha" \
    "  meaning: 'The first item: a test.'" "  why: A why of alpha." "  capability: A capability of alpha." "  factor:" \
    "  - def.v0.02" "  state: proposed" "- id: def.v0.02" "  name: beta" "  meaning: The second item." \
    "  why: A why of beta." "  capability: A capability of beta." "  state: adopted" >"$tmp/expect"
check "--english prints the YAML in English: the comment lines of the file as 1, and the keys in the order of the file" "$(code 0 && cmp -s "$tmp/expect" "$tmp/out"; echo $?)"
check "--english writes nothing" "$([ ! -e "$folder" ]; echo $?)"

fresh "${library[@]}"
cmd
(cd "$BOX" && find . -type f -name '*.tsv' -printf '%P\n') | LC_ALL=C sort |
    while IFS= read -r f; do f=${f##*/}; echo "PASS ${folder##*/}/${f%.tsv}.yaml: written"; done >"$tmp/expect"
check "without FILE, the view of each *.tsv of base/ is written, in the folder view of the places, which is made" "$(code 0 && cmp -s "$tmp/expect" "$tmp/out" && [ "$(ls "$folder" | wc -l)" = "$(wc -l <"$tmp/expect")" ] && [ -f "$view" ]; echo $?)"
check "the comment line and the values of the keys of view japanese are in Japanese between single quotes; the keys stay" "$([ "$(head -n 1 "$view")" = "# $(u '(U+6CE8)(U+8A18)')" ] && grep -qx "  name: '$(u '(U+30A2)')'" "$view" && grep -qx "  meaning: '$(u '(U+6700)(U+521D)(U+306E)(U+9805)(U+76EE)(U+FF1A)(U+8A66)(U+3057)')'" "$view" && grep -qx "  state: '$(u '(U+63A1)(U+7528)')'" "$view"; echo $?)"
check "a value of a key without view stays as it is: the format, an id, a factor" "$(grep -qx "format: $format" "$view" && grep -qx -e '- id: def.v0.01' "$view" && grep -qx -e '  - def.v0.02' "$view"; echo $?)"
check "a single quote of the Japanese is doubled" "$(grep -qx "  why: 'x''y'" "$view"; echo $?)"
check "a value of a key of view characters is shown as its characters: the Japanese of the library" "$([ "$(grep -A1 -xF -e '- english: alpha' "$folder/japanese.yaml" | tail -n 1)" = "  japanese: '$(u '(U+30A2)')'" ]; echo $?)"
check "the comment lines of a file of rows, but # columns:, are 1 comment line" "$([ "$(grep -c '^#' "$folder/japanese.yaml")" = 1 ] && head -n 1 "$folder/japanese.yaml" | grep -q '^# ' && ! head -n 1 "$folder/japanese.yaml" | grep -q 'columns:'; echo $?)"

fresh "${library[@]}"
old
cmd
check "an old view is written over, each other *.yaml of the folder is taken out, and a file of another name stays" "$(code 0 && [ "$(head -n 1 "$view")" = "# $(u '(U+6CE8)(U+8A18)')" ] && [ ! -e "$folder/old.yaml" ] && [ "$(tail -n 1 "$tmp/out")" = "PASS ${folder##*/}/old.yaml: taken out" ] && [ "$(cat "$folder/note.txt")" = old ]; echo $?)"

fresh "${library[@]}"
old
cmd "$file"
check "with FILE, the view of FILE alone is written, and nothing is taken out" "$(code 0 && [ "$(cat "$tmp/out")" = "PASS ${folder##*/}/$name: written" ] && [ "$(cat "$folder/old.yaml")" = old ] && [ "$(ls "$folder" | wc -l)" = 3 ]; echo $?)"

fresh "${library[@]:1}"
old
cmd
check "a text without Japanese is named with its line, and nothing is written or taken out" "$(code 1 && [ "$(cat "$tmp/err")" = "FAIL $name:6: no Japanese for the text: The first item: a test." ] && [ ! -s "$tmp/out" ] && kept; echo $?)"
cmd --missing
check "--missing prints the text without Japanese and its line, and nothing else" "$(code 0 && [ "$(cat "$tmp/out")" = "$name:6${t}The first item: a test." ]; echo $?)"

fresh "${library[@]}" "Old text${t}(U+53E4)"
cmd --unused
check "--unused prints a text of the library that no view gives in Japanese, not a text that a view gives, nor a comment" "$(code 0 && grep -qxF 'Old text' "$tmp/out" && ! grep -qxF alpha "$tmp/out" && ! grep -q '^#' "$tmp/out"; echo $?)"

fresh "${library[@]}"
old
printf '%s\n' "def.v0.03${t}name${t}gamma" >>"$file"
cmd
check "a file that breaks its form is named with its line, and nothing is written or taken out" "$(code 1 && grep -q "^FAIL .*${file##*/}:[0-9][0-9]*: " "$tmp/err" && kept; echo $?)"

fresh "${library[@]}"
old
mkdir -p "$BOX/var"
cp "$file" "$BOX/var/${file##*/}"
cmd
check "2 files of the same name are named, and nothing is written or taken out" "$(code 1 && grep -qxF "FAIL ${folder##*/}/$name: 2 files have the name: $file, $BOX/var/${file##*/}" "$tmp/err" && kept; echo $?)"

fresh "${library[@]}"
cmd "${file%.tsv}.txt"
check "a FILE whose name does not end with .tsv is named" "$(code 1 && grep -qxF "FAIL ${file%.tsv}.txt: the name of the file does not end with .tsv" "$tmp/err"; echo $?)"

cmd --english
check "--english without FILE is wrong usage" "$(code 2 && [ "$(head -n 1 "$tmp/err")" = "Usage: view.sh [FILE...]" ]; echo $?)"
cmd --english --missing
check "2 options are wrong usage" "$(code 2; echo $?)"
cmd --missing "$file"
check "--missing with FILE is wrong usage" "$(code 2; echo $?)"
cmd --other
check "an option that is not known is wrong usage" "$(code 2; echo $?)"

echo "# view.sh, not ok: ${bad/#0/none}"
[ "$bad" = 0 ]

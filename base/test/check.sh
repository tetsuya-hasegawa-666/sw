#!/usr/bin/env bash
# check.sh -- the test of ../bin/check.sh. Each case runs the command in a box (lib/box.sh) with the master form and
# the forms of the 2 tables of base/, a sample table of the forms, a sample form x.v0.01 and a file x.tsv of it, so
# that nothing of base/ is changed.
# Output: "ok N - CASE" or "not ok N - CASE" for each case, then "# check.sh, not ok: none" or the number.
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
x=$tmp/x.tsv
# The table of the forms of base/, the form of a format in it, and the format that the first line of a file gives.
forms=$(place forms)
form_of() { LC_ALL=C awk -F '\t' -v f="$1" '!/^#/ && $1 == f { print $2 }' "$forms"; }
format_of() { sed -n '1s/^# format: //p' "$1"; }
# The formats of the table of the forms, of the table of the places, and of the master form; the pattern of the name
# of a format, by the form of the table of the forms.
ft=$(format_of "$forms")
fp=$(format_of "$PLACES")
fm=$(format_of "${forms%/*}/$(form_of "$ft")")
pattern=$(LC_ALL=C awk -F '\t' '$1 == "format" && $2 == "pattern" { print $3 }' "${forms%/*}/$(form_of "$ft")")

# The lines of a key of the sample form: K NAME KIND [LINE VALUE]...
form=()
K() {
    local k=$1 kind=$2
    shift 2
    form+=("$k${t}of${t}entry" "$k${t}kind${t}$kind" "$k${t}description${t}A key.")
    while [ $# -ge 2 ]; do form+=("$k${t}$1${t}$2"); shift 2; done
}
# A box with the places that the command uses (base, bin, lib and forms), the master form, the forms of the 2 tables,
# a sample table of their forms and of the sample form x.v0.01 beside the master form, and the sample form with the
# lines given as arguments after those of its entry -. The names of the forms and of the table, as the command shows
# them: mshown, xshown and tshown.
fresh() {
    local f
    box_new
    LC_ALL=C awk -F '\t' '/^#/ || $1 == "base" || $1 == "bin" || $1 == "lib" || $1 == "forms"' "$PLACES" >"$(box_of "$PLACES")"
    table=$(box_place forms)
    for f in "$fm" "$ft" "$fp"; do box_copy "${forms%/*}/$(form_of "$f")"; done
    fof=$(box_of "${forms%/*}/$(form_of "$fm")")
    fx=${fof%/*}/x.form.tsv
    tx=$(realpath -ms --relative-to="${table%/*}" "$fx")
    mshown=$(realpath -ms --relative-to="$BOX" "$fof")
    xshown=$(realpath -ms --relative-to="$BOX" "$fx")
    tshown=$(realpath -ms --relative-to="$BOX" "$table")
    { sed -n '/^#/p' "$forms"; printf '%s\n' "$fm${t}$(form_of "$fm")" "$ft${t}$(form_of "$ft")" "$fp${t}$(form_of "$fp")" "x.v0.01${t}$tx"; } >"$table"
    printf '%s\n' "# format: $fm" "-${t}list${t}items" "-${t}name${t}id" "$@" >"$fx"
    command=$(box_place bin)/check.sh
}
# The file x.tsv of the format x.v0.01 with the lines given as arguments.
data() { printf '%s\n' "# format: x.v0.01" "$@" >"$x"; }
# The number of the line LINE of the file FILE.
at() { grep -nxF -e "$2" "$1" | head -n 1 | cut -d: -f1; }
cmd() { "$command" "$@" >"$tmp/out" 2>"$tmp/err"; echo $? >"$tmp/exit"; }
check() {
    n=$((n + 1))
    if [ "$2" = 0 ]; then echo "ok $n - $1"; else echo "not ok $n - $1"; bad=$((bad + 1)); fi
}
code() { [ "$(cat "$tmp/exit")" = "$1" ]; }
err() { grep -qxF -e "$1" "$tmp/err"; }
out() { grep -qxF -e "$1" "$tmp/out"; }
# x.tsv fails with exactly the lines given.
fails() { code 1 && [ "$(cat "$tmp/err")" = "$(printf '%s\n' "$@")" ]; }
size=("size${t}of${t}entry" "size${t}kind${t}one" "size${t}needed${t}yes" "size${t}description${t}A size."
    "size${t}values${t}small" "size${t}values${t}big")

# The forms.
fresh "${size[@]}"
printf '%s\n' "# format: x.v0.01" "a${t}size${t}small" >"${table%/*}/x.tsv"
cmd
expect=$(find "$BOX" -type f -name '*.tsv' -printf '%P\n' | LC_ALL=C sort | grep -vxF "$mshown" | sed 's/^/PASS /')
check "with no FILE, each file under base/ passes once in the order of their places, a form before the files of its format, the master form by itself first" "$(code 0 && [ "$(cat "$tmp/out")" = "PASS $mshown"$'\n'"$expect" ] && [ ! -s "$tmp/err" ]; echo $?)"

fresh "${size[@]}"
printf '%s\n' "x.v1${t}$tx" "z.v0.01${t}${tx%/*}/none.form.tsv" >>"$table"
cmd
check "a format of the table that is not NAME.vN.MM fails" "$(code 1 && err "FAIL $tshown:$(at "$table" "x.v1${t}$tx"): the value of format does not match its pattern $pattern: x.v1"; echo $?)"
check "a form of the table that is not there fails" "$(err "FAIL $tshown:$(at "$table" "z.v0.01${t}${tx%/*}/none.form.tsv"): the place of form is not there: ${tx%/*}/none.form.tsv"; echo $?)"

fresh "${size[@]}"
no=$(at "$fof" "kind${t}needed${t}yes")
sed -i "s/^kind${t}needed${t}yes\$/kind${t}neede${t}yes/" "$fof"
cmd
check "a break of the master form is found by itself" "$(code 1 && err "FAIL $mshown:$no: neede is not a key of an entry in the form"; echo $?)"
check "a form whose form fails is not judged" "$(err "FAIL $xshown: the form of its format $fm fails: $mshown"; echo $?)"

fresh "${size[@]}" "size${t}neede${t}yes"
cmd
check "a key that the master form does not give fails, with its line" "$(code 1 && err "FAIL $xshown:$(at "$fx" "size${t}neede${t}yes"): neede is not a key of an entry in the form"; echo $?)"
check "a file that fails does not stop the others" "$(out "PASS $mshown"; echo $?)"

fresh "${size[@]:0:3}"
cmd
check "a key of a form without the needed key description fails" "$(code 1 && err "FAIL $xshown:4: size has no key description"; echo $?)"

fresh "${size[@]:0:2}" "size${t}kind${t}list" "${size[@]:3}"
cmd
check "a key of kind one that is given twice fails" "$(code 1 && err "FAIL $xshown:6: kind holds 1 value, and is given again"; echo $?)"

fresh "${size[@]}" "size${t}unique${t}maybe"
data "a${t}size${t}small"
cmd "$x"
check "a line of a form whose value is not 1 of its values fails, and the files of its format are not judged" "$(code 1 && err "FAIL $xshown:$(at "$fx" "size${t}unique${t}maybe"): the value of unique is not 1 of its values (yes, entry): maybe" && err "FAIL $x: the form of its format x.v0.01 fails: $xshown"; echo $?)"

fresh "${size[@]}" "size${t}min${t}many"
cmd
check "a line min of a form that is not a number fails" "$(code 1 && err "FAIL $xshown:$(at "$fx" "size${t}min${t}many"): the value of min is not of the type number: many"; echo $?)"

fresh "${size[@]}" "size${t}values${t}small"
cmd
check "a value given twice in the lines values of a key fails" "$(code 1 && err "FAIL $xshown:$(grep -nxF "size${t}values${t}small" "$fx" | tail -n 1 | cut -d: -f1): the value of values is in the line $(at "$fx" "size${t}values${t}small") too, and it is unique in the entry: small"; echo $?)"

fresh "-${t}form${t}row" "${size[@]}"
cmd
check "a form that is not entries or rows fails" "$(code 1 && err "FAIL $xshown:4: the value of form is not 1 of its values (entries, rows): row"; echo $?)"

# The files, and the lines of their keys.
fresh "${size[@]}"
data "a${t}size${t}small"
cmd "$x"
check "a FILE is checked after the master form and its form, each once, and named as it is given" "$(code 0 && [ "$(cat "$tmp/out")" = "PASS $mshown"$'\n'"PASS $xshown"$'\n'"PASS $x" ]; echo $?)"
data "a${t}size${t}huge"
cmd "$x"
check "a value that is not 1 of the values of its key fails" "$(fails "FAIL $x:2: the value of size is not 1 of its values (small, big): huge"; echo $?)"

fresh "${size[@]}"
data "a${t}size${t}sm"$'\303\251'"ll" "b${t}size${t}small"
cmd "$x"
check "a line with a character that is not printable ASCII or a tab fails, and the values are still judged" "$(fails "FAIL $x:2: the line holds a character that is not printable ASCII or a tab" "FAIL $x:2: the value of size is not 1 of its values (small, big): sm"$'\303\251'"ll"; echo $?)"

form=(); K count one type number; K flag one type yes-no; K tag one type name; K place one type path
fresh "${form[@]}"
data "a${t}count${t}-2.5" "a${t}flag${t}no" "a${t}tag${t}a/b.c_d-e" "a${t}place${t}lib/x.awk"
cmd "$x"
check "values of the types number, yes-no, name and path pass" "$(code 0; echo $?)"
data "a${t}count${t}1e3" "a${t}flag${t}y" "a${t}tag${t}/a" "a${t}place${t}lib//x.awk"
cmd "$x"
check "values that are not of the types number, yes-no, name and path fail" "$(fails "FAIL $x:2: the value of count is not of the type number: 1e3" "FAIL $x:3: the value of flag is not of the type yes-no: y" "FAIL $x:4: the value of tag is not of the type name: /a" "FAIL $x:5: the value of place is not of the type path: lib//x.awk"; echo $?)"

form=(); K word one pattern '[a-z]+(-[a-z]+)*'
fresh "${form[@]}"
data "a${t}word${t}one-two" "b${t}word${t}One"
cmd "$x"
check "a value that does not match the whole pattern fails" "$(fails "FAIL $x:3: the value of word does not match its pattern [a-z]+(-[a-z]+)*: One"; echo $?)"

form=(); K text one min 2 max 3; K count one type number min 1 max 10
fresh "${form[@]}"
data "a${t}text${t}ab" "a${t}count${t}10" "b${t}text${t}a" "b${t}count${t}0.5" "c${t}text${t}abcd" "c${t}count${t}11"
cmd "$x"
check "min and max judge the characters of a text and the value of a number" "$(fails "FAIL $x:4: the value of text has fewer characters than its min 2: a" "FAIL $x:5: the value of count is less than its min 1: 0.5" "FAIL $x:6: the value of text has more characters than its max 3: abcd" "FAIL $x:7: the value of count is more than its max 10: 11"; echo $?)"

form=(); K code one unique yes; K tags list unique entry
fresh "${form[@]}"
data "a${t}code${t}1" "a${t}tags${t}p" "a${t}tags${t}q" "b${t}code${t}2" "b${t}tags${t}p"
cmd "$x"
check "unique entry lets 2 entries hold the same value" "$(code 0; echo $?)"
data "a${t}code${t}1" "a${t}tags${t}p" "a${t}tags${t}p" "b${t}code${t}1"
cmd "$x"
check "unique yes is judged in the file, and unique entry in the entry" "$(fails "FAIL $x:4: the value of tags is in the line 3 too, and it is unique in the entry: p" "FAIL $x:5: the value of code is in the line 2 too, and it is unique in the file: 1"; echo $?)"

form=(); K next list refers file
fresh "${form[@]}"
data "a${t}next${t}b" "b${t}next${t}c"
cmd "$x"
check "a value of refers file that is not the name of an entry fails" "$(fails "FAIL $x:3: the value of next is not the name of an entry of the file: c"; echo $?)"

form=(); K place one exists file
fresh "${form[@]}"
mkdir -p "$tmp/lib"
: >"$tmp/lib/x.awk"
data "a${t}place${t}lib/x.awk" "b${t}place${t}lib/" "c${t}place${t}lib/none.awk" "d${t}place${t}none/"
cmd "$x"
check "a place of exists file, seen from the folder of the file, that is not there fails: a file, or a folder with /" "$(fails "FAIL $x:4: the place of place is not there: lib/none.awk" "FAIL $x:5: the place of place is not there: none/"; echo $?)"

form=(); K reads list min-count 2
fresh "${form[@]}"
data "a${t}reads${t}p" "a${t}reads${t}q" "b${t}reads${t}p" "c${t}reads${t}"
cmd "$x"
check "a list with fewer values than its min-count fails, the empty list too" "$(fails "FAIL $x:4: the list reads of b holds 1 values, fewer than its min-count 2" "FAIL $x:5: the list reads of c holds 0 values, fewer than its min-count 2"; echo $?)"

form=(); K next list refers file loop no
fresh "${form[@]}"
data "a${t}next${t}b" "b${t}next${t}c" "c${t}next${t}d" "d${t}next${t}"
cmd "$x"
check "values of loop no that never come back pass" "$(code 0; echo $?)"
data "a${t}next${t}b" "b${t}next${t}c" "c${t}next${t}a" "d${t}next${t}d"
cmd "$x"
check "a loop of loop no fails with its way, and a value that names its own entry too" "$(fails "FAIL $x:4: following next comes back to a: a -> b -> c -> a" "FAIL $x:5: following next comes back to d: d -> d"; echo $?)"

form=("id${t}of${t}name" "id${t}kind${t}one" "id${t}description${t}The name." "id${t}pattern${t}x\.[0-9]+"); K size one
fresh "${form[@]}"
data "x.1${t}size${t}a" "y.2${t}size${t}b"
cmd "$x"
check "a key of name judges the names of the entries" "$(fails "FAIL $x:3: the value of id does not match its pattern x\.[0-9]+: y.2"; echo $?)"
data "x.1${t}id${t}x.1"
cmd "$x"
check "a key of name is not a key of an entry" "$(code 1 && err "FAIL $x:2: id is not a key of an entry in the form"; echo $?)"

form=("id${t}of${t}name" "id${t}kind${t}one" "id${t}description${t}The name." "id${t}kept${t}yes"); K tags list kept yes
fresh "${form[@]}"
data "a${t}tags${t}p" "a${t}tags${t}q" "b${t}tags${t}r"
cp "$x" "$tmp/old.tsv"
cmd --before "$tmp/old.tsv" "$x"
check "--before passes a file that keeps the names and the values of the file before" "$(code 0 && out "PASS $x"; echo $?)"
data "a${t}tags${t}q" "c${t}tags${t}r"
cmd --before "$tmp/old.tsv" "$x"
check "--before names an entry and a value of kept of the file before that are not in the file" "$(fails "FAIL $x: the entry b of the file before, line 4, is not in the file" "FAIL $x: the value p of tags of the file before, line 2, is not in the file"; echo $?)"
cmd "$x"
check "without --before, kept is not judged" "$(code 0; echo $?)"

fresh "-${t}form${t}rows" "-${t}list${t}results" "-${t}columns${t}at" "-${t}columns${t}result" \
    "at${t}of${t}column" "at${t}kind${t}one" "at${t}description${t}When." "at${t}type${t}number" \
    "result${t}of${t}column" "result${t}kind${t}one" "result${t}description${t}The result." "result${t}values${t}ok"
sed -i "/^-${t}list${t}items\$/d; /^-${t}name${t}id\$/d" "$fx"
printf '%s\n' "# format: x.v0.01" "# columns: at, result" "1.5${t}ok" "x${t}no" >"$x"
cmd "$x"
check "the columns of a form of rows are judged by their lines" "$(fails "FAIL $x:4: the value of at is not of the type number: x" "FAIL $x:4: the value of result is not 1 of its values (ok): no"; echo $?)"

# The names of the files of base/.
fresh "${size[@]}"
printf '%s\n' "# format: x.v0.01" "a${t}size${t}small" >"${table%/*}/y.tsv"
cp "${table%/*}/y.tsv" "$tmp/y.tsv"
printf '%s\n' "w.v0.01${t}${tx%/*}/v.form.tsv" >>"$table"
printf '%s\n' "# format: $fm" "-${t}list${t}items" "-${t}name${t}id" "${size[@]}" >"${fx%/*}/v.form.tsv"
cmd "${table%/*}/y.tsv" "${fx%/*}/v.form.tsv" "$tmp/y.tsv"
check "a file of base/ that is not named by its format, and a form that is not named by the format whose form it is, fail" "$(fails "FAIL ${table%/*}/y.tsv: the name of the file is not x.tsv, by its format x.v0.01" "FAIL ${fx%/*}/v.form.tsv: the name of the file is not w.form.tsv, by the format whose form it is in $tshown"; echo $?)"
check "a file outside base/ is not judged by its name" "$(out "PASS $tmp/y.tsv"; echo $?)"

# The places and the usage.
fresh "${size[@]}"
printf '%s\n' "# format: y.v0.01" >"$tmp/y.tsv"
cmd "$tmp/y.tsv" "$tmp/none.tsv"
check "a file of a format without a form fails" "$(code 1 && err "FAIL $tmp/y.tsv:1: the format y.v0.01 has no form in the table of the forms"; echo $?)"
check "a file that is not there fails" "$(err "FAIL $tmp/none.tsv: the file cannot be read"; echo $?)"

form=(); K word one pattern '[a-'
fresh "${form[@]}"
data "a${t}word${t}b"
cmd "$x"
check "a pattern that awk cannot read is exit 2" "$(code 2; echo $?)"

cmd -x
check "an option is wrong usage" "$(code 2 && grep -qxF 'Usage: check.sh [FILE...]' "$tmp/err"; echo $?)"
cmd --before "$tmp/old.tsv"
check "--before without 1 FILE is wrong usage" "$(code 2; echo $?)"

# A candidate: a text that is to take the place of a file.
form=("id${t}of${t}name" "id${t}kind${t}one" "id${t}description${t}The name." "id${t}kept${t}yes"); K at one type path exists file
fresh "${form[@]}"
y=${table%/*}/x.tsv
printf '%s
' "# format: x.v0.01" "a${t}at${t}${tx}" >"$y"
printf '%s
' "# format: x.v0.01" "a${t}at${t}${tx}" "b${t}at${t}${tx}" >"$tmp/new.txt"
cmd --candidate "$tmp/new.txt" "$y"
check "--candidate judges the text as the file at the place of FILE: its name, and a place seen from the folder of FILE" "$(code 0 && out "PASS $y"; echo $?)"
printf '%s
' "# format: x.v0.01" "b${t}at${t}none.tsv" >"$tmp/new.txt"
cmd --candidate "$tmp/new.txt" "$y"
check "--candidate names the breaks by FILE, with FILE as the file before" "$(fails "FAIL $y:2: the place of at is not there: none.tsv" "FAIL $y: the entry a of the file before, line 2, is not in the file"; echo $?)"
cmd --candidate "$tmp/new.txt"
check "--candidate without 1 FILE is wrong usage" "$(code 2; echo $?)"

echo "# check.sh, not ok: ${bad/#0/none}"
[ "$bad" = 0 ]

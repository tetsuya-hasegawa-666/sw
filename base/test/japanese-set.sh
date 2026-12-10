#!/usr/bin/env bash
# japanese-set.sh -- the test of ../bin/japanese-set.sh. Each case runs the command in a copy of base/ in a temporary
# folder, with its own var/japanese.tsv, so that nothing of base/ is changed.
# Output: "ok N - CASE" or "not ok N - CASE" for each case, then "# japanese-set.sh, not ok: none" or the number.
# Exit status: 0 all ok / 1 a case is not ok
set -uo pipefail
here=$(cd "${0%/*}/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
n=0
bad=0
t=$'\t'
# A text in UTF-8 from the U+ form, so that this file stays ASCII.
u() { printf '%s\n' "$1" | LC_ALL=C awk -v BINMODE=3 -f "$here/lib/uplus-decode.awk"; }

# The first lines of the library, of the format japanese.v0.01.
head=("# format: japanese.v0.01"
    "# The library of the Japanese of the texts of the views: the English text, and its Japanese in the U+ form."
    "# columns: english, japanese")
# A copy of base/ with the first lines and the rows of japanese.tsv given as arguments.
fresh() {
    rm -rf "$tmp/sw"
    mkdir -p "$tmp/sw/base/var"
    cp -r "$here/bin" "$here/lib" "$tmp/sw/base/"
    printf '%s\n' "${head[@]}" >"$tmp/sw/base/var/japanese.tsv"
    local r
    for r; do printf '%s\n' "$r" >>"$tmp/sw/base/var/japanese.tsv"; done
}
cmd() { "$tmp/sw/base/bin/japanese-set.sh" "$@" >"$tmp/out" 2>"$tmp/err"; echo $? >"$tmp/exit"; }
check() {
    n=$((n + 1))
    if [ "$2" = 0 ]; then echo "ok $n - $1"; else echo "not ok $n - $1"; bad=$((bad + 1)); fi
}
rows() { printf '%s\n' "${head[@]}" "$@" | cmp -s - "$tmp/sw/base/var/japanese.tsv"; echo $?; }

fresh
cmd "Hello" "$(u '(U+3053)(U+3093)(U+306B)(U+3061)(U+306F)')"
check "a row is added in the U+ form" "$([ "$(cat "$tmp/exit")" = 0 ] && [ "$(rows "Hello${t}(U+3053)(U+3093)(U+306B)(U+3061)(U+306F)")" = 0 ]; echo $?)"

fresh "A${t}(U+3042)" "B${t}(U+3044)" "C${t}(U+3046)"
cmd "B" "$(u '(U+3079)')"
check "the row of the text is changed where it is, and the other rows stay" "$([ "$(rows "A${t}(U+3042)" "B${t}(U+3079)" "C${t}(U+3046)")" = 0 ]; echo $?)"

fresh "A${t}(U+3042)"
cmd "Ok: a (U+ sign)" "$(u '(U+8A18)(U+53F7) (U+0028)U+ (U+3068) a: b)')"
check "ASCII stays, and ( before U+ is written so that it comes back" "$([ "$(rows "A${t}(U+3042)" "Ok: a (U+ sign)${t}(U+8A18)(U+53F7) (U+0028)U+ (U+3068) a: b)")" = 0 ]; echo $?)"
back=$(cut -f2 "$tmp/sw/base/var/japanese.tsv" | tail -1 | LC_ALL=C awk -v BINMODE=3 -f "$here/lib/uplus-decode.awk")
check "the Japanese comes back by uplus-decode.awk" "$([ "$back" = "$(u '(U+8A18)(U+53F7) (U+0028)U+ (U+3068) a: b)')" ]; echo $?)"

fresh "A${t}(U+3042)" "B${t}(U+3044)" "C${t}(U+3046)"
cmd --drop "A" "C"
check "--drop takes out the rows" "$([ "$(cat "$tmp/exit")" = 0 ] && [ "$(rows "B${t}(U+3044)")" = 0 ]; echo $?)"

fresh "A${t}(U+3042)"
cmd --drop "A" "Z"
check "--drop of a text without a row is not written" "$([ "$(cat "$tmp/exit")" = 1 ] && grep -qx 'FAIL japanese.tsv: no row for the text: Z' "$tmp/err" && [ "$(rows "A${t}(U+3042)")" = 0 ]; echo $?)"

fresh "A${t}(U+3042)"
cmd "$(u '(U+FF21)')" "$(u '(U+3042)')"
check "an English text that is not ASCII is not written" "$([ "$(cat "$tmp/exit")" = 1 ] && grep -q '^FAIL japanese.tsv: the English text is not ASCII' "$tmp/err" && [ "$(rows "A${t}(U+3042)")" = 0 ]; echo $?)"

fresh "A${t}(U+3042)"
cmd "B${t}x" "$(u '(U+3044)')"
check "a value with a tab is not written" "$([ "$(cat "$tmp/exit")" = 1 ] && grep -qx 'FAIL japanese.tsv: a value is 1 line without a tab' "$tmp/err" && [ "$(rows "A${t}(U+3042)")" = 0 ]; echo $?)"

fresh "A${t}(U+3042)"
cmd "B" ""
check "an empty value is not written" "$([ "$(cat "$tmp/exit")" = 1 ] && grep -qx 'FAIL japanese.tsv: a value is empty' "$tmp/err" && [ "$(rows "A${t}(U+3042)")" = 0 ]; echo $?)"

fresh
rm "$tmp/sw/base/var/japanese.tsv"
cmd "A" "$(u '(U+3042)')"
check "the file is made with its first lines when it is not there" "$([ "$(cat "$tmp/exit")" = 0 ] && [ "$(rows "A${t}(U+3042)")" = 0 ]; echo $?)"

fresh "A${t}(U+3042)"
cmd --drop "# format: japanese.v0.01"
check "--drop does not take out a first line" "$([ "$(cat "$tmp/exit")" = 1 ] && grep -qx 'FAIL japanese.tsv: no row for the text: # format: japanese.v0.01' "$tmp/err" && [ "$(rows "A${t}(U+3042)")" = 0 ]; echo $?)"
cmd "# B" "$(u '(U+3044)')"
check "an English text that starts with # is not written" "$([ "$(cat "$tmp/exit")" = 1 ] && grep -qx 'FAIL japanese.tsv: the English text starts with #: # B' "$tmp/err" && [ "$(rows "A${t}(U+3042)")" = 0 ]; echo $?)"

fresh
cmd "A"
check "1 value is wrong usage" "$([ "$(cat "$tmp/exit")" = 2 ] && grep -q '^Usage: japanese-set.sh' "$tmp/err"; echo $?)"
cmd --drop
check "--drop without a text is wrong usage" "$([ "$(cat "$tmp/exit")" = 2 ]; echo $?)"

echo "# japanese-set.sh, not ok: ${bad/#0/none}"
[ "$bad" = 0 ]

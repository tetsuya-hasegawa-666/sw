#!/usr/bin/env bash
# japanese.sh -- the test of ../lib/japanese.awk. Each case runs a program with uplus-decode.awk and japanese.awk of
# lib/ on a sample library and a sample YAML of a temporary folder.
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
u() { printf '%s\n' "$1" | LC_ALL=C awk -v BINMODE=3 -f "$lib/uplus-decode.awk" --source '{ print uplus_decode($0) }'; }
printf '%s\n' "# A comment line of the library" "The first item.${t}(U+6700)(U+521D)" "alpha${t}(U+30A2)" \
    "A view.${t}(U+898B)(U+308B)" "it's here${t}x'y" "Old text${t}(U+53E4)" "A line without a tab" >"$tmp/library"
printf '%s\n' "# A view." "# ---" "items:" "- id: def.v0.01" "  name: alpha" "  meaning: The first item." \
    "  why: 'it''s here'" "  factor:" "  - The first item." "  - No row in a list." "  state: proposed" \
    "  - The first item." "  tag: alpha" "  capability: No row for this." "  note: ''" \
    "  japanese: (U+898B)(U+308B)" "  english: (U+898B) stays" "  japanese: plain" "- name: alpha" >"$tmp/a.yaml"
# The lines of the YAML FILE (a.yaml when not given) as japanese_line gives them, with the library LIBRARY, the keys
# of Japanese "name meaning why factor capability note" and the keys of characters "japanese"; the texts that need
# Japanese, as "LINE: TEXT", in the file need, and the texts used, sorted, in the file used.
run() {
    LIBRARY=$1 LC_ALL=C awk -v BINMODE=3 -v NEED="$tmp/need" -v USED="$tmp/used.all" -f "$lib/uplus-decode.awk" \
        -f "$lib/japanese.awk" --source '
BEGIN {
    printf "" > NEED; printf "" > USED
    if (!japanese_read(ENVIRON["LIBRARY"])) print "the library is not read"
    japanese_keys("name meaning why factor capability note", "japanese")
}
{
    print japanese_line($0)
    if (JAPANESE_NEED != "") print FNR ": " JAPANESE_NEED > NEED
}
END { for (x in JAPANESE_USED) print x > USED }' "${2:-$tmp/a.yaml}"
    LC_ALL=C sort "$tmp/used.all" >"$tmp/used"
}
check() {
    n=$((n + 1))
    if [ "$2" = 0 ]; then echo "ok $n - $1"; else echo "not ok $n - $1"; bad=$((bad + 1)); fi
}
# The file is the lines given.
is() { [ "$(cat "$1")" = "$(shift; printf '%s\n' "$@")" ]; }

run "$tmp/library" >"$tmp/out"
mapfile -t out <"$tmp/out"
check "a comment line is given in Japanese, without quotes; a comment line without a letter stays" "$([ "${out[0]}" = "# $(u '(U+898B)(U+308B)')" ] && [ "${out[1]}" = "# ---" ]; echo $?)"
check "a value of a key of Japanese is given in Japanese between single quotes; the key and a line without a value stay" "$([ "${out[2]}" = "items:" ] && [ "${out[4]}" = "  name: '$(u '(U+30A2)')'" ] && [ "${out[5]}" = "  meaning: '$(u '(U+6700)(U+521D)')'" ]; echo $?)"
check "a value between single quotes is read without them, '' as ', and a ' of the Japanese is doubled" "$([ "${out[6]}" = "  why: 'x''y'" ]; echo $?)"
check "a value of a list under a line KEY: of a key of Japanese is given in Japanese" "$([ "${out[7]}" = "  factor:" ] && [ "${out[8]}" = "  - '$(u '(U+6700)(U+521D)')'" ]; echo $?)"
check "the list ends at a key of the same place: a - line after it stays" "$([ "${out[11]}" = "  - The first item." ]; echo $?)"
check "a value of a key of neither kind stays, though the library has its text: an id, a word, a key" "$([ "${out[3]}" = "- id: def.v0.01" ] && [ "${out[10]}" = "  state: proposed" ] && [ "${out[12]}" = "  tag: alpha" ]; echo $?)"
check "a value without a row stays as it is, and an empty value needs nothing" "$([ "${out[9]}" = "  - No row in a list." ] && [ "${out[13]}" = "  capability: No row for this." ] && [ "${out[14]}" = "  note: ''" ]; echo $?)"
check "a value of a key of characters is given as its characters; a value without the U+ form, and other keys, stay" "$([ "${out[15]}" = "  japanese: '$(u '(U+898B)(U+308B)')'" ] && [ "${out[16]}" = "  english: (U+898B) stays" ] && [ "${out[17]}" = "  japanese: plain" ]; echo $?)"
check "a value of - KEY: VALUE is given in Japanese, and no line is added or lost" "$([ "${out[18]}" = "- name: '$(u '(U+30A2)')'" ] && [ "${#out[@]}" = 19 ]; echo $?)"
check "JAPANESE_NEED is each text that needs Japanese and has no row, on its line: not a comment without a letter, nor an empty value" "$(is "$tmp/need" "10: No row in a list." "14: No row for this."; echo $?)"
check "JAPANESE_USED is each text of the library that is given in Japanese, once; a line without a tab or with # is no row" "$(is "$tmp/used" "A view." "The first item." "alpha" "it's here"; echo $?)"

printf '%s\n' "# A comment line without a row." "  name: The first item." >"$tmp/b.yaml"
run "$tmp/library" "$tmp/b.yaml" >"$tmp/out"
check "a comment line that holds a letter and has no row needs Japanese, and stays" "$(is "$tmp/out" "# A comment line without a row." "  name: '$(u '(U+6700)(U+521D)')'" && is "$tmp/need" "1: A comment line without a row."; echo $?)"

run "$tmp/no-library" >"$tmp/out"
check "japanese_read gives 0 when the library cannot be read, and no text is given in Japanese" "$([ "$(head -n 1 "$tmp/out")" = "the library is not read" ] && [ "$(sed -n 6p "$tmp/out")" = "  name: alpha" ]; echo $?)"

echo "# japanese.sh, not ok: ${bad/#0/none}"
[ "$bad" = 0 ]

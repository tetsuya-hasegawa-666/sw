#!/usr/bin/env bash
# ascii.sh -- the test of ../lib/ascii.awk. Each case runs a program with ascii.awk on sample texts and files of a
# temporary folder.
# Output: "ok N - CASE" or "not ok N - CASE" for each case, then "# ascii.sh, not ok: none" or the number.
# Exit status: 0 all ok / 1 a case is not ok
set -uo pipefail
. "${0%/*}/../lib/place.sh"
lib=$(place lib)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
n=0
bad=0
t=$'\t'
# A CR: it is written outside $( ), as the bash of Git for Windows loses a CR that is written inside $( ).
cr=$'\r'
# ascii_text of each text given, 1 line each.
text() { printf '%s\n' "$@" >"$tmp/texts"; LC_ALL=C awk -v BINMODE=3 -f "$lib/ascii.awk" --source 'BEGIN { while ((getline s < ARGV[1]) > 0) print ascii_text(s); exit }' "$tmp/texts"; }
# ascii_file of the file given, and the numbers of its lines, in 1 line.
lines() { LC_ALL=C awk -v BINMODE=3 -f "$lib/ascii.awk" --source 'BEGIN { n = ascii_file(ARGV[1]); s = n; for (i = 1; i <= n; i++) s = s " " ASCII_AT[i]; print s; exit }' "$1"; }
check() {
    n=$((n + 1))
    if [ "$2" = 0 ]; then echo "ok $n - $1"; else echo "not ok $n - $1"; bad=$((bad + 1)); fi
}

check "a text of printable ASCII characters and tabs is ASCII, from the space to ~" "$([ "$(text "a b${t}~ !" "x")" = "$(printf '1\n1')" ]; echo $?)"
check "UTF-8, a control character, DEL and a CR are not" "$([ "$(text "caf"$'\303\251' "a"$'\001' "a"$'\177' "a$cr")" = "$(printf '0\n0\n0\n0')" ]; echo $?)"
printf '%s\n' "# format: x.v0.01" "a${t}b"$'\303\251' "ok" "c"$'\r' >"$tmp/a.tsv"
check "ascii_file gives the number of the lines that are not ASCII, and their numbers" "$([ "$(lines "$tmp/a.tsv")" = "2 2 4" ]; echo $?)"
printf '%s\n' "# format: x.v0.01" "a${t}b" >"$tmp/b.tsv"
check "a file of ASCII gives 0" "$([ "$(lines "$tmp/b.tsv")" = "0" ]; echo $?)"
check "a file that cannot be read gives -1" "$([ "$(lines "$tmp/none.tsv")" = "-1" ]; echo $?)"

echo "# ascii.sh, not ok: ${bad/#0/none}"
[ "$bad" = 0 ]

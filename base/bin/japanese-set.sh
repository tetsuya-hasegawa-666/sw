#!/usr/bin/env bash
# japanese-set.sh -- writes a row of var/japanese.tsv, the library of the Japanese of the texts of the view (bin/view.sh).
# A row is the English text, a tab, and the Japanese text in the U+ form (lib/uplus-encode.awk), so that the file
# stays ASCII; lib/uplus-decode.awk gives the Japanese back. The rows stay in their order. The file is of the format
# japanese.v0.01 (share/japanese.v0.01.form.tsv): its first lines, the format, a comment and the columns, stay as they
# are, and are written when the file is made.
# Usage: japanese-set.sh ENGLISH JAPANESE    the row of the text ENGLISH gets JAPANESE (UTF-8); a row that is not
#                                            there is added at the end
#        japanese-set.sh --drop ENGLISH...   takes out the rows of the texts ENGLISH
# Each value is 1 line, without a tab, and not empty; ENGLISH is ASCII, and does not start with #.
# Output: nothing. A change that cannot be made gives the line "FAIL japanese.tsv: WHY" on standard error, and the
# file stays as it was.
# Exit status: 0 written / 1 not written: a value breaks a rule, or a row to take out is not there / 2 wrong usage
# The test: ../test/japanese-set.sh.
set -euo pipefail
base=$(cd "${0%/*}/.." && pwd)
file=$base/var/japanese.tsv

usage() {
    echo "Usage: japanese-set.sh ENGLISH JAPANESE" >&2
    echo "       japanese-set.sh --drop ENGLISH..." >&2
    exit 2
}
fail() { echo "FAIL japanese.tsv: $1" >&2; exit 1; }

drop=0
if [ "${1:-}" = --drop ]; then drop=1; shift; [ $# -ge 1 ] || usage
else [ $# -eq 2 ] || usage; fi
for v; do
    [ -n "$v" ] || fail "a value is empty"
    case $v in *$'\t'* | *$'\n'*) fail "a value is 1 line without a tab" ;; esac
done
if [ "$drop" = 0 ] && LC_ALL=C grep -q '[^ -~]' <<<"$1"; then fail "the English text is not ASCII: $1"; fi
if [ "$drop" = 0 ]; then case $1 in '#'*) fail "the English text starts with #: $1" ;; esac; fi
[ -f "$file" ] || printf '%s\n' "# format: japanese.v0.01" \
    "# The library of the Japanese of the texts of the views: the English text, and its Japanese in the U+ form." \
    "# columns: english, japanese" >"$file"

new=$file.new
trap 'rm -f "$new"' EXIT
if [ "$drop" = 1 ]; then
    JA_DROP=$(printf '%s\n' "$@") LC_ALL=C awk -v BINMODE=3 '
        BEGIN { n = split(ENVIRON["JA_DROP"], d, "\n"); for (i = 1; i <= n; i++) out[d[i]] = 1 }
        /^#/ { print; next }
        { t = index($0, "\t"); e = t ? substr($0, 1, t - 1) : $0; if (e in out) { seen[e] = 1; next } print }
        END { for (e in out) if (!(e in seen)) { print "FAIL japanese.tsv: no row for the text: " e > "/dev/stderr"; bad = 1 } exit bad }
    ' "$file" >"$new" || exit 1
else
    ja=$(printf '%s\n' "$2" | LC_ALL=C awk -v BINMODE=3 -v JS=0 -f "$base/lib/uplus-encode.awk")
    JA_EN=$1 JA_JA=$ja LC_ALL=C awk -v BINMODE=3 '
        BEGIN { en = ENVIRON["JA_EN"]; ja = ENVIRON["JA_JA"] }
        /^#/ { print; next }
        { t = index($0, "\t"); e = t ? substr($0, 1, t - 1) : $0; if (e == en) { print en "\t" ja; done = 1; next } print }
        END { if (!done) print en "\t" ja }
    ' "$file" >"$new"
fi
mv "$new" "$file"

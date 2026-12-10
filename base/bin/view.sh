#!/usr/bin/env bash
# view.sh -- the view of share/definition.tsv for a person: the file as YAML, with its texts in Japanese, written to
# view/definition.yaml of sw/ (the folder view/ beside base/, where the files for the admin and for people are).
# The work is done by the libraries of lib/, which were copied without a change from the sw of before (2026-12-10):
# tree.awk, yaml.awk and form.awk make the YAML by the form of the format (share/forms.tsv), with the program of its
# command tsv-yaml.sh; uplus-decode.awk and japanese.awk give the texts in Japanese from var/japanese.tsv, in the steps
# of its command to-japanese.sh. japanese.awk gives the values and the comments in Japanese; the keys stay English,
# and a value in Japanese stands between single quotes.
# Usage: view.sh             writes view/definition.yaml, and prints "PASS view/definition.yaml: written"
#        view.sh --english   prints the YAML in English on standard output, and writes nothing
#        view.sh --missing   prints each text of the YAML that needs Japanese and has no row in var/japanese.tsv,
#                            as "definition.yaml:LINE<TAB>text"
#        view.sh --unused    prints each English text of var/japanese.tsv that the YAML does not hold
# Output: a file that breaks a rule of its form gives the line "FAIL FILE:LINE: WHY" on standard error, and no YAML.
# A text without Japanese gives the line "FAIL definition.yaml:LINE: no Japanese for the text: TEXT" on standard
# error, and the view is not written.
# Exit status: 0 ok (--missing and --unused also when they print texts) / 1 a rule is broken, or a text has no
# Japanese / 2 wrong usage
# The test: ../test/view.sh.
set -euo pipefail
base=$(cd "${0%/*}/.." && pwd)
lib=$base/lib
view=$(dirname "$base")/view

usage() { echo "Usage: view.sh [--english | --missing | --unused]" >&2; exit 2; }
mode=write
case $# in
    0) ;;
    1) case $1 in --english) mode=english ;; --missing) mode=missing ;; --unused) mode=unused ;; *) usage ;; esac ;;
    *) usage ;;
esac

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# The YAML: the program of tsv-yaml.sh.
prog='
BEGIN {
    file = ENVIRON["CONVERT_FILE"]
    id = form_read(ENVIRON["CONVERT_TABLE"], file)
    if (!id) { print "FAIL " file (FORM_ERR ~ /^[0-9]+: / ? ":" : ": ") FORM_ERR > "/dev/stderr"; exit 1 }
    n = split(FORM_NOTES, note, "\n")
    for (i = 1; i < n; i++) if (note[i] !~ /^# columns: /) print note[i]
    printf "%s", yaml_write(id)
}'
CONVERT_FILE=$base/share/definition.tsv CONVERT_TABLE=$base/share/forms.tsv LC_ALL=C awk -v BINMODE=3 \
    -f "$lib/tree.awk" -f "$lib/yaml.awk" -f "$lib/form.awk" --source "$prog" >"$tmp/definition.yaml" || exit 1
if [ "$mode" = english ]; then cat "$tmp/definition.yaml"; exit 0; fi

# The library, decoded: a row without Japanese is no row here, as in to-japanese.sh.
: >"$tmp/decoded"
if [ -f "$base/var/japanese.tsv" ]; then LC_ALL=C awk -v BINMODE=3 -f "$lib/uplus-decode.awk" <"$base/var/japanese.tsv" >"$tmp/decoded"; fi
LC_ALL=C awk '!/\t$/' "$tmp/decoded" >"$tmp/library"

japanese() { LC_ALL=C awk -v KIND=yaml -v MODE="$1" -v NAME=definition.yaml -f "$lib/japanese.awk" "$tmp/library" "$tmp/definition.yaml"; }
case $mode in
    missing) japanese missing; exit 0 ;;
    unused)
        japanese used | LC_ALL=C sort -u >"$tmp/used"
        LC_ALL=C awk '!/^#/ { t = index($0, "\t"); print t ? substr($0, 1, t - 1) : $0 }' "$tmp/decoded" | LC_ALL=C sort -u >"$tmp/rows"
        LC_ALL=C comm -23 "$tmp/rows" "$tmp/used"
        exit 0 ;;
esac

japanese text >"$tmp/japanese.yaml"
japanese missing >"$tmp/missing"
if [ -s "$tmp/missing" ]; then
    LC_ALL=C awk '{ t = index($0, "\t"); print "FAIL " substr($0, 1, t - 1) ": no Japanese for the text: " substr($0, t + 1) }' "$tmp/missing" >&2
    exit 1
fi
mkdir -p "$view"
cp "$tmp/japanese.yaml" "$view/definition.yaml.new"
mv "$view/definition.yaml.new" "$view/definition.yaml"
echo "PASS view/definition.yaml: written"

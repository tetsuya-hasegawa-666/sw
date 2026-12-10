#!/usr/bin/env bash
# view.sh -- the view of the definition (the place definition of the table of the places, lib/place.sh) for a person:
# the file as YAML, with its texts in Japanese, written to the folder view of the table under the name of the file,
# with .yaml in place of .tsv. tree.awk, form.awk and yaml.awk of lib/ make the YAML by the form of the format of the
# file; uplus-decode.awk and japanese.awk give its texts in Japanese from the library of the Japanese (the place
# japanese). The keys stay English, and a value in Japanese stands between single quotes.
# Usage: view.sh             writes the view, and prints "PASS view/NAME.yaml: written"
#        view.sh --english   prints the YAML in English on standard output, and writes nothing
#        view.sh --missing   prints each text of the YAML that needs Japanese and has no row in the library, as
#                            "NAME.yaml:LINE<TAB>text"
#        view.sh --unused    prints each English text of the library that the YAML does not hold
# Output: a file that breaks a rule of its form gives the line "FAIL FILE:LINE: WHY" on standard error, and no YAML.
# A text without Japanese gives the line "FAIL NAME.yaml:LINE: no Japanese for the text: TEXT" on standard error,
# and the view is not written.
# Exit status: 0 ok (--missing and --unused also when they print texts) / 1 a rule is broken, or a text has no
# Japanese / 2 wrong usage
# The test: ../test/view.sh.
set -euo pipefail
. "${0%/*}/../lib/place.sh"
lib=$(place lib)
file=$(place definition)
table=$(place forms)
library=$(place japanese)
view=$(place view)
name=${file##*/}
name=${name%.tsv}.yaml

usage() { echo "Usage: view.sh [--english | --missing | --unused]" >&2; exit 2; }
mode=write
case $# in
    0) ;;
    1) case $1 in --english) mode=english ;; --missing) mode=missing ;; --unused) mode=unused ;; *) usage ;; esac ;;
    *) usage ;;
esac

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# The YAML of the file by its form: its comment lines but the line # columns:, then its values.
prog='
BEGIN {
    file = ENVIRON["VIEW_FILE"]
    id = form_read(ENVIRON["VIEW_TABLE"], file)
    if (!id) { print "FAIL " file (FORM_ERR ~ /^[0-9]+: / ? ":" : ": ") FORM_ERR > "/dev/stderr"; exit 1 }
    n = split(FORM_NOTES, note, "\n")
    for (i = 1; i < n; i++) if (note[i] !~ /^# columns: /) print note[i]
    printf "%s", yaml_write(id)
}'
VIEW_FILE=$file VIEW_TABLE=$table LC_ALL=C awk -v BINMODE=3 \
    -f "$lib/tree.awk" -f "$lib/yaml.awk" -f "$lib/form.awk" --source "$prog" >"$tmp/english.yaml" || exit 1
if [ "$mode" = english ]; then cat "$tmp/english.yaml"; exit 0; fi

# The library, decoded; a row without Japanese is left out.
: >"$tmp/decoded"
if [ -f "$library" ]; then LC_ALL=C awk -v BINMODE=3 -f "$lib/uplus-decode.awk" <"$library" >"$tmp/decoded"; fi
LC_ALL=C awk '!/\t$/' "$tmp/decoded" >"$tmp/library"

japanese() { LC_ALL=C awk -v KIND=yaml -v MODE="$1" -v NAME="$name" -f "$lib/japanese.awk" "$tmp/library" "$tmp/english.yaml"; }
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
cp "$tmp/japanese.yaml" "$view/$name.new"
mv "$view/$name.new" "$view/$name"
echo "PASS ${view##*/}/$name: written"

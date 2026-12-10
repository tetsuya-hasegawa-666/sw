#!/usr/bin/env bash
# view.sh -- the views of the flat text files of base/ for a person: each file as YAML, with its texts in Japanese,
# written to the folder view of the table of the places (lib/place.sh) under the name of the file with .yaml in place
# of .tsv. tree.awk, form.awk and yaml.awk of lib/ make the YAML by the form of the format of the file, with the
# comment lines of the file, but # columns:, as 1 comment line. japanese.awk and uplus-decode.awk of lib/ give in
# Japanese, by the library of the Japanese (the place japanese), the comment line and the values of the keys of the
# line view japanese of the form, and give the values of the keys of view characters as the characters of their U+
# form. The keys, and the values of the other keys, such as codes and ids, stay as they are.
# Usage: view.sh                  writes the view of each file *.tsv under base/, and takes out each other *.yaml of
#                                 the folder view
#        view.sh FILE...          writes the view of each FILE
#        view.sh --english FILE   prints the YAML of FILE in English on standard output, and writes nothing
#        view.sh --missing        prints each text of the views that needs Japanese and has no row in the library,
#                                 as "NAME.yaml:LINE<TAB>text"
#        view.sh --unused         prints each English text of the library that no view gives in Japanese
# Output: "PASS view/NAME.yaml: written" for each view, and "PASS view/NAME.yaml: taken out" for each other yaml. A
# file that breaks a rule of its form gives "FAIL FILE:LINE: WHY", a text without Japanese "FAIL NAME.yaml:LINE: no
# Japanese for the text: TEXT", and 2 files of the same name "FAIL view/NAME.yaml: 2 files have the name: FILE, FILE",
# on standard error; then no view is written, and nothing is taken out.
# Exit status: 0 ok (--missing and --unused also when they print texts) / 1 a rule is broken, a text has no
# Japanese, or 2 files have the same name / 2 wrong usage
# The test: ../test/view.sh.
set -euo pipefail
. "${0%/*}/../lib/place.sh"
lib=$(place lib)
base=$(place base)
table=$(place forms)
library=$(place japanese)
view=$(place view)

usage() {
    echo "Usage: view.sh [FILE...]" >&2
    echo "       view.sh --english FILE" >&2
    echo "       view.sh --missing | --unused" >&2
    exit 2
}
mode=all
case ${1:-} in
    --english) [ $# -eq 2 ] || usage; mode=english; shift ;;
    --missing | --unused) [ $# -eq 1 ] || usage; mode=${1#--}; shift ;;
    -*) usage ;;
    ?*) mode=files ;;
esac
for a; do case $a in -*) usage ;; esac; done
files=()
if [ $# -eq 0 ]; then
    while IFS= read -r f; do files+=("$base/$f"); done < <(find "$base" -type f -name '*.tsv' -printf '%P\n' | LC_ALL=C sort)
else
    files=("$@")
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# The YAML of the file by its form, and in the file keys, the keys of the lines view japanese and view characters of
# the form, 1 line each.
prog='
function keys(f, k) {
    if (FORM_PROP[f, k, "view"] == "japanese") ja = ja " " k
    else if (FORM_PROP[f, k, "view"] == "characters") ch = ch " " k
}
BEGIN {
    file = ENVIRON["VIEW_FILE"]
    id = form_read(ENVIRON["VIEW_TABLE"], file)
    if (!id) { print "FAIL " file (FORM_ERR ~ /^[0-9]+: / ? ":" : ": ") FORM_ERR > "/dev/stderr"; exit 1 }
    f = FORM_FORMAT
    for (i = 1; i <= FORM_NKEYS[f]; i++) keys(f, FORM_KEY[f, i])
    for (i = 1; i <= FORM_COLS[f]; i++) keys(f, FORM_COL[f, i])
    print ja > ENVIRON["VIEW_KEYS"]
    print ch > ENVIRON["VIEW_KEYS"]
    n = split(FORM_NOTES, note, "\n")
    c = ""
    for (i = 1; i < n; i++) if (note[i] !~ /^# columns: /) { sub(/^# ?/, "", note[i]); c = c (c == "" ? "" : " ") note[i] }
    if (c != "") print "# " c
    printf "%s", yaml_write(id)
}'
english() {
    VIEW_FILE=$1 VIEW_TABLE=$table VIEW_KEYS=$2 LC_ALL=C awk -v BINMODE=3 \
        -f "$lib/tree.awk" -f "$lib/yaml.awk" -f "$lib/form.awk" --source "$prog"
}
if [ "$mode" = english ]; then english "$1" "$tmp/keys"; exit 0; fi

# The view in Japanese of the YAML, with the texts without Japanese in the file missing and the texts of the library
# that it gives in Japanese in the file used.
jprog='
BEGIN {
    japanese_read(ENVIRON["VIEW_LIBRARY"])
    getline ja < ENVIRON["VIEW_KEYS"]
    getline ch < ENVIRON["VIEW_KEYS"]
    japanese_keys(ja, ch)
}
{
    line = japanese_line($0)
    if (JAPANESE_NEED != "") print NAME ":" FNR "\t" JAPANESE_NEED >> ENVIRON["VIEW_MISSING"]
    print line
}
END { for (u in JAPANESE_USED) print u >> ENVIRON["VIEW_USED"] }'

: >"$tmp/missing"
: >"$tmp/used"
bad=0
names=()
for i in "${!files[@]}"; do
    f=${files[$i]}
    name=${f##*/}
    if [ "${name%.tsv}" = "$name" ]; then echo "FAIL $f: the name of the file does not end with .tsv" >&2; bad=1; continue; fi
    name=${name%.tsv}.yaml
    for j in "${!names[@]}"; do
        if [ "${names[$j]}" = "$name" ]; then
            echo "FAIL ${view##*/}/$name: 2 files have the name: ${files[$j]}, $f" >&2
            bad=1
        fi
    done
    names[$i]=$name
    english "$f" "$tmp/$i.keys" >"$tmp/$i.english" || { bad=1; continue; }
    VIEW_LIBRARY=$library VIEW_KEYS=$tmp/$i.keys VIEW_MISSING=$tmp/missing VIEW_USED=$tmp/used LC_ALL=C awk -v BINMODE=3 \
        -v NAME="$name" -f "$lib/uplus-decode.awk" -f "$lib/japanese.awk" --source "$jprog" "$tmp/$i.english" >"$tmp/$i.view"
done
case $mode in
    missing) cat "$tmp/missing"; exit "$bad" ;;
    unused)
        LC_ALL=C sort -u "$tmp/used" >"$tmp/used.sorted"
        LC_ALL=C awk '!/^#/ && index($0, "\t") { print substr($0, 1, index($0, "\t") - 1) }' "$library" | LC_ALL=C sort -u |
            LC_ALL=C comm -23 - "$tmp/used.sorted"
        exit "$bad" ;;
esac
if [ -s "$tmp/missing" ]; then
    LC_ALL=C awk '{ t = index($0, "\t"); print "FAIL " substr($0, 1, t - 1) ": no Japanese for the text: " substr($0, t + 1) }' "$tmp/missing" >&2
    bad=1
fi
[ "$bad" = 0 ] || exit 1

mkdir -p "$view"
for i in "${!files[@]}"; do
    cp "$tmp/$i.view" "$view/${names[$i]}"
    echo "PASS ${view##*/}/${names[$i]}: written"
done
if [ "$mode" = all ]; then
    for y in "$view"/*.yaml; do
        [ -e "$y" ] || continue
        keep=0
        for n in "${names[@]}"; do [ "${y##*/}" = "$n" ] && keep=1; done
        if [ "$keep" = 0 ]; then rm -f -- "$y"; echo "PASS ${view##*/}/${y##*/}: taken out"; fi
    done
fi

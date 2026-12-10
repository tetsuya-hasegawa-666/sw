#!/usr/bin/env bash
# version.sh -- judges the rule of the versions of the formats (def.v0.25 of the definition): a format gets a new
# name when a rule of its form changes. It compares each form of the table of the forms (forms of the table of the
# places, lib/place.sh) with the form at the same place in OLD, a copy of base/ as it was before the changes.
# The rules of a form are its lines whose key judges: every line but those of a key that the form of the forms, the
# form that the first line of the form names, marks with the line judges no. The lines of the form before are told
# by the same marks, those of the form of the forms of now.
# Usage: version.sh OLD    OLD: a folder, the copy of base/ before the changes
# Output: "PASS FORM" on standard output for each form of the table whose rules are those of the form before, whose
# format has another name than before, or that OLD does not hold; else the line "FAIL FORM: WHY" on standard error.
# A form is named by its place under base/.
# Exit status: 0 all pass / 1 a form fails / 2 wrong usage, or OLD does not hold the table of the forms
# The test: ../test/version.sh.
set -euo pipefail
. "${0%/*}/../lib/place.sh"
base=$(place base)
table=$(place forms)

usage() {
    echo "Usage: version.sh OLD" >&2
    exit 2
}
[ $# -eq 1 ] || usage
case $1 in -*) usage ;; esac
[ -d "$1" ] || { echo "FAIL $1: the copy of before is not a folder" >&2; exit 2; }
old=$(realpath -ms -- "$1")
oldtable=$old/$(realpath -ms --relative-to="$base" -- "$table")
[ -f "$oldtable" ] || { echo "FAIL $1: the copy of before does not hold the table of the forms" >&2; exit 2; }

prog='
BEGIN {
    TABLE = ENVIRON["VERSION_TABLE"]; OLDTABLE = ENVIRON["VERSION_OLDTABLE"]; BASE = ENVIRON["VERSION_BASE"]
    dir = TABLE; sub(/\/[^\/]*$/, "", dir)
    olddir = OLDTABLE; sub(/\/[^\/]*$/, "", olddir)
    while ((getline line < TABLE) > 0) if (line !~ /^#/ && split(line, c, "\t") == 2) { format[++n] = c[1]; form[n] = c[2]; PLACE[c[1]] = dir "/" c[2] }
    close(TABLE)
    while ((getline line < OLDTABLE) > 0) if (line !~ /^#/ && split(line, c, "\t") == 2) BEFORE[c[2]] = c[1]
    close(OLDTABLE)
    for (i = 1; i <= n; i++) {
        p = dir "/" form[i]
        shown = index(p, BASE "/") == 1 ? substr(p, length(BASE) + 2) : p
        if (form[i] in BEFORE) {
            m = master(p)
            if (rules(p, m) != rules(olddir "/" form[i], m) && BEFORE[form[i]] == format[i]) {
                print "FAIL " shown ": a rule of the form changed, and the name of its format is still " format[i] > "/dev/stderr"
                bad = 1
                continue
            }
        }
        print "PASS " shown
    }
    exit bad
}

# The format that the first line of the form at p names, the format of the form of the forms, with its keys that do
# not judge in NO.
function master(p,    line, m, c) {
    if ((getline line < p) > 0 && line ~ /^# format: /) m = substr(line, 11)
    close(p)
    if (m == "" || (m in READ) || !(m in PLACE)) return m
    READ[m] = 1
    while ((getline line < PLACE[m]) > 0) if (line !~ /^#/ && split(line, c, "\t") == 3 && c[2] == "judges" && c[3] == "no") NO[m, c[1]] = 1
    close(PLACE[m])
    return m
}

# The rules of the form at p: its lines of the keys that judge, by the marks of the format m.
function rules(p, m,    line, c, s) {
    while ((getline line < p) > 0) if (line !~ /^#/ && split(line, c, "\t") == 3 && !((m, c[2]) in NO)) s = s line "\n"
    close(p)
    return s
}
'
VERSION_TABLE=$table VERSION_OLDTABLE=$oldtable VERSION_BASE=$base LC_ALL=C awk -v BINMODE=3 "$prog"

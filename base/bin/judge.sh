#!/usr/bin/env bash
# judge.sh -- judges each item of the definition (definition of the table of the places, lib/place.sh) by the
# programs of this system alone (def.v0.04 of the definition): PASS or FAIL, with nothing left to a person.
# First the files of base/ are judged, against OLD, a copy of base/ as it was before the changes:
#   bin/check.sh                    each file *.tsv of base/ keeps its form
#   bin/check.sh --before OLD FILE  each file *.tsv that OLD holds too keeps its keys of kept
#   bin/version.sh OLD              a form whose rules changed has a new name of its format
#   bin/env.sh                      each thing outside sw is at hand on this PC
#   each key of the form of the definition is the name of an item
# Then each test that an item names with checked-by is run once, as bash TEST, from its place seen from the folder
# of the definition. An item passes when all of these hold:
#   it has a factor or a checked-by: something checks it
#   each test of its checked-by ends with the exit status 0, and the files of base/ pass the checks above
#   each item of its factor passes
# Usage: judge.sh OLD    OLD: a folder, the copy of base/ before the changes
# Output: "PASS ID NAME" on standard output for each item that passes, else "FAIL ID NAME: WHY; WHY..." on standard
# error, in the order of the file; before them, on standard error, the lines of a check of the files that fails.
# Exit status: 0 all items pass / 1 an item fails / 2 wrong usage
# The test: ../test/judge.sh.
set -uo pipefail
. "${0%/*}/../lib/place.sh"
base=$(place base)
bin=$(place bin)
lib=$(place lib)
table=$(place forms)
def=$(place definition)

usage() {
    echo "Usage: judge.sh OLD" >&2
    exit 2
}
[ $# -eq 1 ] || usage
case $1 in -*) usage ;; esac
[ -d "$1" ] || { echo "FAIL $1: the copy of before is not a folder" >&2; exit 2; }
old=$(realpath -ms -- "$1")
tab=$'\t'

# The checks of the files of base/: the names of those that fail, in files.
files=""
run() {
    local name=$1
    shift
    "$@" >/dev/null || files+="${files:+, }$name"
}
run "check.sh" "$bin/check.sh"
while IFS= read -r f; do
    if [ -f "$old/$f" ]; then run "check.sh --before of $f" "$bin/check.sh" --before "$old/$f" "$base/$f"; fi
done < <(find "$base" -type f -name '*.tsv' -printf '%P\n' | LC_ALL=C sort)
run "version.sh" "$bin/version.sh" "$old"
run "env.sh" "$bin/env.sh"

# The tests of checked-by, each once: its place as the item gives it, a tab, and 0 when it ends with 0, else 1.
tests=""
while IFS= read -r t; do
    s=1
    if [ -f "${def%/*}/$t" ] && bash "${def%/*}/$t" >/dev/null 2>&1 </dev/null; then s=0; fi
    tests+="$t$tab$s"$'\n'
done < <(LC_ALL=C awk -F '\t' '!/^#/ && $2 == "checked-by" && $3 != "" && !seen[$3]++ { print $3 }' "$def")

prog='
BEGIN {
    DEF = ENVIRON["JUDGE_DEF"]; FILES = ENVIRON["JUDGE_FILES"]
    n = split(ENVIRON["JUDGE_TESTS"], c, "\n")
    for (i = 1; i < n; i++) { split(c[i], p, "\t"); TEST[p[1]] = p[2] }
    while ((getline line < DEF) > 0) {
        if (no++ == 0 && line ~ /^# format: /) F = substr(line, 11)
        if (line ~ /^#/ || split(line, v, "\t") != 3) continue
        if (!(v[1] in SEEN)) { SEEN[v[1]] = 1; ORDER[++ni] = v[1] }
        if (v[2] == "name") { NAME[v[1]] = v[3]; ISNAME[v[3]] = 1 }
        else if (v[2] == "factor" && v[3] != "") FACTOR[v[1], ++NF_[v[1]]] = v[3]
        else if (v[2] == "checked-by" && v[3] != "") CHECK[v[1], ++NC[v[1]]] = v[3]
    }
    close(DEF)
    if (!form_load(ENVIRON["JUDGE_TABLE"], F)) add_files("the form of the definition: " FORM_ERR)
    else for (i = 1; i <= FORM_NKEYS[F]; i++) if (!(FORM_KEY[F, i] in ISNAME)) add_files("the key " FORM_KEY[F, i] " of the form of the definition is not the name of an item")
    for (i = 1; i <= ni; i++) {
        id = ORDER[i]
        if (judge(id)) print "PASS " id " " NAME[id]
        else { print "FAIL " id " " NAME[id] ": " WHY[id] > "/dev/stderr"; bad = 1 }
    }
    exit bad
}

function add_files(why) { FILES = FILES (FILES == "" ? "" : ", ") why }

function why(id, s) { WHY[id] = (WHY[id] == "" ? "" : WHY[id] "; ") s }

# 1 when the item id passes; else 0, with the reasons in WHY[id]. An item that is being judged, on a loop of factor,
# does not pass.
function judge(id,    i, f) {
    if (id in DONE) return DONE[id]
    DONE[id] = 0
    if (!NF_[id] && !NC[id]) why(id, "nothing checks the item: it has no factor and no checked-by")
    for (i = 1; i <= NC[id]; i++) if (TEST[CHECK[id, i]] != 0 || TEST[CHECK[id, i]] == "") why(id, "its test fails: " CHECK[id, i])
    if (NC[id] && FILES != "") why(id, "the files of base/ do not pass: " FILES)
    for (i = 1; i <= NF_[id]; i++) {
        f = FACTOR[id, i]
        if (!(f in SEEN)) why(id, "its factor is not an item: " f)
        else if (!judge(f)) why(id, "its factor does not pass: " f)
    }
    return DONE[id] = (WHY[id] == "")
}
'
JUDGE_DEF=$def JUDGE_FILES=$files JUDGE_TESTS=$tests JUDGE_TABLE=$table \
    LC_ALL=C awk -v BINMODE=3 -f "$lib/tree.awk" -f "$lib/form.awk" --source "$prog"

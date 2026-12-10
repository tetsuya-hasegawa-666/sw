#!/usr/bin/env bash
# form.sh -- the test of ../lib/form.awk. Each case runs a sample program with tree.awk and form.awk in a temporary
# folder that holds a table of sample forms, t.tsv: x.v0.01 of entries, with list files, name name and format-key
# format, the keys kind (of file, needed, values sample and other, pattern ^[a-z]+$), note (of file, list),
# capability (of entry, needed) and reads (of entry, list); r.v0.01 of rows, with list rows, the columns at and
# result, and the lines result values ok, result values no and result description The result.; and t.v0.01, the format of
# the table itself, of rows, with list forms and the columns format and form. The program runs 1 function for each
# of its arguments: "load FORMAT" prints the form (the other lines of a key or a column in the order type, pattern,
# values, min, max, unique, refers, exists, description, with | between the values), "read FILE" the places and the
# values of the value, "PLACE<TAB>VALUE" ("PLACE/<TAB>" for an empty list), and then the comment lines; a function
# that fails prints "error FORM_ERR".
# Output: "ok N - CASE" or "not ok N - CASE" for each case, then "# form.sh, not ok: none" or the number.
# Exit status: 0 all ok / 1 a case is not ok
set -uo pipefail
. "${0%/*}/../lib/place.sh"
lib=$(place lib)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
n=0
bad=0
t=$'\t'
prog='
function show(id, path,    i) {
    if (TREE_T[id] == "a") {
        if (!TREE_N[id]) print path "/\t"
        for (i = 1; i <= TREE_N[id]; i++) show(TREE_C[id, i], path "/" (i - 1))
        return
    }
    if (TREE_T[id] == "o") { for (i = 1; i <= TREE_N[id]; i++) show(TREE_C[id, i], (path == "" ? "" : path "/") TREE_K[id, i]); return }
    print path "\t" TREE_V[id]
}
function props(f, k,    i, p, n, v) {
    n = split("type pattern values min max unique refers exists description", p, " ")
    for (i = 1; i <= n; i++) if ((f, k, p[i]) in FORM_PROP) { v = FORM_PROP[f, k, p[i]]; gsub(/\n/, "|", v); print "prop=" k "/" p[i] "=" v }
}
BEGIN {
    for (a = 1; a < ARGC; a++) {
        split(ARGV[a], w, " ")
        f = w[2]
        if (w[1] == "load") {
            if (!form_load("t.tsv", f)) { print "error " FORM_ERR; continue }
            c = ""
            for (i = 1; i <= FORM_COLS[f]; i++) c = c (i > 1 ? "," : "") FORM_COL[f, i]
            print "kind=" FORM_KIND[f] " list=" FORM_LIST[f] " name=" FORM_NAME[f] " format-key=" FORM_FKEY[f] " columns=" c
            for (i = 1; i <= FORM_NKEYS[f]; i++) {
                k = FORM_KEY[f, i]
                print "key=" k " of=" FORM_OF[f, k] " many=" (FORM_MANY[f, k] + 0) " needed=" (FORM_NEEDED[f, k] + 0)
                props(f, k)
            }
            for (i = 1; i <= FORM_COLS[f]; i++) props(f, FORM_COL[f, i])
            continue
        }
        id = form_read("t.tsv", f)
        if (!id) { print "error " FORM_ERR; continue }
        show(id, "")
        printf "%s", FORM_NOTES
    }
    exit
}'
# The file NAME of the temporary folder with the lines given.
file() { local name=$1; shift; printf '%s\n' "$@" >"$tmp/$name"; }
file t.tsv "# format: t.v0.01" "# columns: format, form" "x.v0.01${t}x.form.tsv" "r.v0.01${t}r.form.tsv" "t.v0.01${t}t.form.tsv"
file x.form.tsv "-${t}list${t}files" "-${t}name${t}name" "-${t}format-key${t}format" \
    "kind${t}of${t}file" "kind${t}kind${t}one" "kind${t}needed${t}yes" "kind${t}description${t}The kind." \
    "kind${t}values${t}sample" "kind${t}values${t}other" "kind${t}pattern${t}^[a-z]+\$" \
    "note${t}of${t}file" "note${t}kind${t}list" "note${t}description${t}A note." \
    "capability${t}of${t}entry" "capability${t}kind${t}one" "capability${t}needed${t}yes" "capability${t}description${t}What it does." \
    "reads${t}of${t}entry" "reads${t}kind${t}list" "reads${t}description${t}What it reads."
file r.form.tsv "-${t}form${t}rows" "-${t}list${t}rows" "-${t}columns${t}at" "-${t}columns${t}result" \
    "result${t}values${t}ok" "result${t}values${t}no" "result${t}description${t}The result."
file t.form.tsv "-${t}form${t}rows" "-${t}list${t}forms" "-${t}columns${t}format" "-${t}columns${t}form"
# The output of the program for the arguments given, standard input from the file stdin.
: >"$tmp/stdin"
run() { (cd "$tmp" && LC_ALL=C awk -v BINMODE=3 -f "$lib/tree.awk" -f "$lib/form.awk" --source "$prog" "$@" <stdin); }
check() {
    n=$((n + 1))
    if [ "$2" = 0 ]; then echo "ok $n - $1"; else echo "not ok $n - $1"; bad=$((bad + 1)); fi
}
# The output is the lines given.
is() { [ "$out" = "$(printf '%s\n' "$@")" ]; }

out=$(run "load x.v0.01" "load r.v0.01" "load none.v0.01")
check "the form of a format is read from the table of the forms, with the other lines of its keys and columns" "$(is "kind=entries list=files name=name format-key=format columns=" "key=kind of=file many=0 needed=1" "prop=kind/pattern=^[a-z]+\$" "prop=kind/values=sample|other" "key=note of=file many=1 needed=0" "key=capability of=entry many=0 needed=1" "key=reads of=entry many=1 needed=0" "kind=rows list=rows name= format-key= columns=at,result" "prop=result/values=ok|no" "prop=result/description=The result." "error the format none.v0.01 has no form in the table of the forms"; echo $?)"

file a.tsv "# format: x.v0.01" "# A note." "-${t}kind${t}sample" "-${t}note${t}" "b.sh${t}capability${t}Does b." "b.sh${t}reads${t}c.awk" "b.sh${t}reads${t}d.awk" "c.awk${t}capability${t}Does c." "c.awk${t}reads${t}"
out=$(run "read a.tsv")
check "a file of entries is read into a map with a list of maps" "$(is "format${t}x.v0.01" "kind${t}sample" "note/${t}" "files/0/name${t}b.sh" "files/0/capability${t}Does b." "files/0/reads/0${t}c.awk" "files/0/reads/1${t}d.awk" "files/1/name${t}c.awk" "files/1/capability${t}Does c." "files/1/reads/${t}" "# A note."; echo $?)"

file stdin "# format: r.v0.01" "# columns: at, result" "T1${t}ok" "T2${t}"
out=$(run "read -")
check "a file of rows is read into a list of maps with a key for each column; standard input is read for -" "$(is "rows/0/at${t}T1" "rows/0/result${t}ok" "rows/1/at${t}T2" "rows/1/result${t}" "# columns: at, result"; echo $?)"
: >"$tmp/stdin"

file a.tsv "# format: x.v0.01" "-${t}kind${t}sample"
out=$(run "read a.tsv")
check "a file without entries or rows gives no list" "$(is "format${t}x.v0.01" "kind${t}sample"; echo $?)"

out=$(run "read t.tsv")
check "the table of the forms is read as a file of its own format, though the form is read from it while it is read" "$(is "forms/0/format${t}x.v0.01" "forms/0/form${t}x.form.tsv" "forms/1/format${t}r.v0.01" "forms/1/form${t}r.form.tsv" "forms/2/format${t}t.v0.01" "forms/2/form${t}t.form.tsv" "# columns: format, form"; echo $?)"

x="# format: x.v0.01"
k="-${t}kind${t}sample"
file b1.tsv "$k"
printf '%s\n' "$x" "$k"$'\r' >"$tmp/b2.tsv"
file b3.tsv "$x" "$k" "# A late note."
file b4.tsv "$x" "-${t}kind"
file b5.tsv "$x" "$k" "b.sh${t}capability${t}Does b." "c.awk${t}capability${t}Does c." "b.sh${t}reads${t}c.awk"
file b6.tsv "$x" "$k" "b.sh${t}size${t}3"
file b7.tsv "$x" "$k" "-${t}kind${t}other"
file b8.tsv "$x" "$k" "b.sh${t}reads${t}c.awk" "c.awk${t}capability${t}Does c."
file b9.tsv "$x" "$k" "b.sh${t}capability${t}Does b." "b.sh${t}reads${t}" "b.sh${t}reads${t}c.awk"
file b10.tsv "$x" "b.sh${t}capability${t}Does b." "$k"
file b11.tsv "# format: r.v0.01" "# columns: at, result" "T1"
file b12.tsv "# format: r.v0.01" "T1${t}ok"
file b13.tsv "# format: r.v0.01" "# columns: result, at"
file b14.tsv "$x" ""
file b15.tsv "$x" "b.sh${t}capability${t}Does b."
file b16.tsv "$x" "$k" "b.sh${t}capability${t}Does b.${t}x"
file b17.tsv "$x" "# columns: a, b" "$k"
file b18.tsv "$x" "$k" "b.sh${t}reads${t}c.awk" "b.sh${t}capability${t}Does b." "b.sh${t}reads${t}d.awk"
out=$(run "read b1.tsv" "read b2.tsv" "read b3.tsv" "read b4.tsv" "read b5.tsv" "read b6.tsv" "read b7.tsv" "read b8.tsv" "read b9.tsv" "read b10.tsv" "read b11.tsv" "read b12.tsv" "read b13.tsv" "read b14.tsv" "read b15.tsv" "read b16.tsv" "read b17.tsv" "read b18.tsv" "read none.tsv")
check "a file that breaks a rule gives its first break, with the number of its line" "$(is "error 1: the first line does not give the format: # format: NAME" "error 2: the line ends with CR" "error 3: a line that starts with # stands after the first line that does not" "error 2: the line holds 2 of the 3 values ENTRY, KEY, VALUE: a tab is missing" "error 5: the lines of b.sh stand apart, from line 3" "error 3: size is not a key of an entry in the form" "error 3: kind holds 1 value, and is given again" "error 3: b.sh has no key capability" "error 4: the empty value of the list reads of b.sh stands with other values" "error 3: the lines of the entry - stand after an entry" "error 3: the row holds 1 values, and the form gives 2 columns" "error 1: the file has no line # columns:" "error 2: column 1 is result, and in the form at" "error 2: the line is empty" "error 1: - has no key kind" "error 3: the line holds more than 3 values: a value holds a tab" "error 2: a line # columns: stands in a file of the form entries" "error 5: the lines of the key reads of b.sh stand apart, from line 3" "error the file none.tsv cannot be read"; echo $?)"

echo "# form.sh, not ok: ${bad/#0/none}"
[ "$bad" = 0 ]

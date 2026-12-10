#!/usr/bin/env bash
# check.sh -- checks the flat text files of base/ by the forms of their formats, with tree.awk and form.awk of lib/,
# and judges each value by the lines of its key in the form. The first line of a file gives its format; the table of
# the forms (forms of the table of the places, lib/place.sh) gives the form of the format. A form is itself a file,
# of the format of the master form, which tells how a form is written and is read by itself. Before a file, the form
# of its format is checked, and before a form, the master form: each file once in a run. The values of a file whose
# form fails are not judged. Apart from the form, ascii.awk of lib/ checks that each line holds printable ASCII
# characters and tabs only, so that the values of a file are judged though a line fails.
# form.awk judges where each key stands (of), how many values it holds (kind), the keys that are needed (needed),
# the keys that the form does not give, and the rules of flat text. Then each value is judged by these lines:
#   type       text (when not given); number, an integer or a decimal number such as -2 or 0.5; yes-no, yes or no;
#              name, letters, digits, ., _, - and /, not starting with /; path, a place seen from a folder, with the
#              separator /, without \ or //, not starting with / or with a drive
#   pattern    the whole value matches the extended regular expression of awk
#   values     the value is 1 of the values
#   min, max   of the type number, the value is not less than min and not more than max; else the number of its
#              characters is so
#   unique     yes, the file holds the value once only for the key; entry, each entry holds it once only
#   refers     file, the value is the name of an entry of the same file
#   exists     file, the place, seen from the folder of the file, is there: a folder when it ends with /, else a file
#   min-count  a key of kind list holds so many values at least, in each entry that holds it
#   loop       no, following the values of the key from an entry to the entries that they name never comes back to
#              an entry already passed
#   kept       yes, each value of the key in the file before (--before) is in the file, as a value of the same key
# A key of name (of name) judges the names of the entries by its lines.
# The name of a file of base/ tells its format (def.v0.26 of the definition): a file of the format NAME.vN.MM is
# NAME.tsv, and a form, of a format NAME.vN.MM in the table of the forms, is NAME.form.tsv.
# Usage: check.sh                      checks each file *.tsv under base/, in the order of their places
#        check.sh FILE...              checks each FILE
#        check.sh --before OLD FILE    checks FILE, and judges its keys of kept by the file before, OLD
#        check.sh --candidate NEW FILE checks NEW, a text that is to take the place of FILE: as the file at the place
#                                      of FILE, named FILE, with FILE as the file before
# Output: "PASS FILE" on standard output for each file that keeps its form and all its values, else a line
# "FAIL FILE:LINE: WHY" or "FAIL FILE: WHY" on standard error for each break. A file of base/ is named by its place
# under base/, as share/NAME.tsv; a FILE as it is given. A file that breaks a rule of form.awk gives its first break
# only, and its values are not judged; each line that is not ASCII is named.
# Exit status: 0 all pass / 1 a file fails / 2 wrong usage, or awk cannot read a pattern of a form
# The test: ../test/check.sh.
set -euo pipefail
. "${0%/*}/../lib/place.sh"
base=$(place base)
lib=$(place lib)
table=$(place forms)

usage() {
    echo "Usage: check.sh [FILE...]" >&2
    echo "       check.sh --before OLD FILE" >&2
    echo "       check.sh --candidate NEW FILE" >&2
    exit 2
}
before="" as=""
if [ "${1:-}" = --before ]; then
    [ $# -eq 3 ] || usage
    before=$2
    shift 2
elif [ "${1:-}" = --candidate ]; then
    [ $# -eq 3 ] || usage
    before=$3
    as=$3
    set -- "$2"
fi
for a; do case $a in -*) usage ;; esac; done

abs() { case $1 in /*) printf '%s\n' "$1" ;; *) printf '%s\n' "$PWD/$1" ;; esac; }
names=() places=()
if [ $# -eq 0 ]; then
    while IFS= read -r f; do names+=("$f"); places+=("$base/$f"); done \
        < <(find "$base" -type f -name '*.tsv' -printf '%P\n' | LC_ALL=C sort)
else
    for a; do names+=("$a"); places+=("$(abs "$a")"); done
fi
[ -z "$before" ] || before=$(abs "$before")
if [ -n "$as" ]; then names=("$as"); as=$(abs "$as"); fi

prog='
BEGIN {
    TABLE = ENVIRON["CHECK_TABLE"]
    BASE = ENVIRON["CHECK_BASE"]
    BEFORE = ENVIRON["CHECK_BEFORE"]
    AS = ENVIRON["CHECK_AS"]
    NUMBER = "^-?[0-9]+([.][0-9]+)?$"
    PROCINFO["sorted_in"] = "@ind_str_asc"
    n = split(ENVIRON["CHECK_NAMES"], name, "\n")
    split(ENVIRON["CHECK_PLACES"], place, "\n")
    dir = TABLE
    sub(/\/[^\/]*$/, "", dir)
    while ((getline line < TABLE) > 0) if (line !~ /^#/ && split(line, c, "\t") == 2 && !(norm(dir "/" c[2]) in GIVES)) GIVES[norm(dir "/" c[2])] = c[1]
    close(TABLE)
    if (BEFORE != "") TARGET = norm(place[1])
    if (AS != "") AS = norm(AS)
    for (i = 1; i <= n; i++) {
        p = norm(place[i])
        if (!(p in DONE)) check_file(name[i], p)
        if (!DONE[p]) bad = 1
    }
    exit bad
}

# The place p without "." and "..".
function norm(p,    n, s, i, o, m, top) {
    top = (p ~ /^\//) ? "/" : ""
    n = split(p, s, "/")
    for (i = 1; i <= n; i++) {
        if (s[i] == "" || s[i] == ".") continue
        if (s[i] == ".." && m > 0 && o[m] != "..") { m--; continue }
        o[++m] = s[i]
    }
    p = o[1]
    for (i = 2; i <= m; i++) p = p "/" o[i]
    return top p
}

# The place where the file at p stands: for a candidate (--candidate), the place of the file whose place it takes.
function stands(p) { return (AS != "" && p == TARGET) ? AS : p }

# The name of a form in the lines: its place under base/, else its place.
function shown_of(p) { return index(p, BASE "/") == 1 ? substr(p, length(BASE) + 2) : p }

function fail(why, shown, no) { print "FAIL " shown (no == "" ? ": " : ":" no ": ") why > "/dev/stderr"; FAILS++ }

# The text s between single quotes for the shell.
function quote(s) { gsub(/\047/, "\047\\\047\047", s); return "\047" s "\047" }

# Check the file at place, named shown: its form first. 1 when it passes.
function check_file(shown, place,    f, fp, why, p, ok, nb, i) {
    DONE[place] = 1
    nb = ascii_file(place)
    for (i = 1; i <= nb; i++) fail("the line holds a character that is not printable ASCII or a tab", shown, ASCII_AT[i])
    if (!form_read(TABLE, place)) {
        why = FORM_ERR
        p = "the file " place " "
        if (index(why, p) == 1) why = "the file " substr(why, length(p) + 1)
        if (why ~ /^[0-9]+: /) { p = index(why, ":"); fail(substr(why, p + 2), shown, substr(why, 1, p - 1)) }
        else fail(why, shown, "")
        return DONE[place] = 0
    }
    f = FORM_FORMAT
    fp = norm(FORM_PLACE[f])
    if (!(fp in DONE)) check_file(shown_of(fp), fp)
    if (!DONE[fp]) { fail("the form of its format " f " fails: " shown_of(fp), shown, ""); return DONE[place] = 0 }
    tree_reset()
    ok = check_values(f, shown, place) && nb <= 0
    if (!check_name(f, shown, stands(place))) ok = 0
    if (!ok) return DONE[place] = 0
    print "PASS " shown
    return 1
}

# The name of the file at place of the format f, named shown, when it is a file of base/: for a form of the table of
# the forms, the name of the format whose form it is, without .vN.MM, then .form.tsv; for another file, the name of
# its format without .vN.MM, then .tsv. 1 when it is so.
function check_name(f, shown, place,    n, form, want) {
    if (index(place, BASE "/") != 1) return 1
    n = place
    sub(/.*\//, "", n)
    form = place in GIVES
    want = form ? GIVES[place] : f
    sub(/\.v[0-9]+\.[0-9]+$/, "", want)
    want = want (form ? ".form.tsv" : ".tsv")
    if (n == want) return 1
    fail("the name of the file is not " want ", by " (form ? "the format whose form it is in " shown_of(TABLE) : "its format " f), shown, "")
    return 0
}

# The keys of the form of f with the line prop, in the order of the form, in list; their number.
function keys_with(f, prop, list,    i, k, n) {
    for (i = 1; i <= FORM_NKEYS[f]; i++) { k = FORM_KEY[f, i]; if ((f, k, prop) in FORM_PROP) list[++n] = k }
    if (FORM_KIND[f] == "rows") for (i = 1; i <= FORM_COLS[f]; i++) { k = FORM_COL[f, i]; if ((f, k, prop) in FORM_PROP) list[++n] = k }
    return n + 0
}

# Judge the value v of the key or column k of the format f, in the line no of the file shown, of the entry e.
function check_value(f, k, v, shown, no, e,    t, p, n, vals, i, ok, m) {
    t = ((f, k, "type") in FORM_PROP) ? FORM_PROP[f, k, "type"] : "text"
    if (t == "number" && v !~ NUMBER || t == "yes-no" && v != "yes" && v != "no" ||
        t == "name" && (v !~ /^[A-Za-z0-9._\/-]+$/ || v ~ /^\//) ||
        t == "path" && (v == "" || v ~ /\\/ || v ~ /\/\// || v ~ /^\// || v ~ /^[A-Za-z]:/))
        fail("the value of " k " is not of the type " t ": " v, shown, no)
    if ((f, k, "pattern") in FORM_PROP) {
        p = FORM_PROP[f, k, "pattern"]
        if (v !~ ("^(" p ")$")) fail("the value of " k " does not match its pattern " p ": " v, shown, no)
    }
    if ((f, k, "values") in FORM_PROP) {
        n = split(FORM_PROP[f, k, "values"], vals, "\n")
        ok = 0
        for (i = 1; i <= n; i++) if (vals[i] == v) ok = 1
        if (!ok) {
            p = vals[1]
            for (i = 2; i <= n; i++) p = p ", " vals[i]
            fail("the value of " k " is not 1 of its values (" p "): " v, shown, no)
        }
    }
    if ((f, k, "min") in FORM_PROP) {
        m = FORM_PROP[f, k, "min"]
        if (t == "number") { if (v ~ NUMBER && v + 0 < m + 0) fail("the value of " k " is less than its min " m ": " v, shown, no) }
        else if (length(v) < m + 0) fail("the value of " k " has fewer characters than its min " m ": " v, shown, no)
    }
    if ((f, k, "max") in FORM_PROP) {
        m = FORM_PROP[f, k, "max"]
        if (t == "number") { if (v ~ NUMBER && v + 0 > m + 0) fail("the value of " k " is more than its max " m ": " v, shown, no) }
        else if (length(v) > m + 0) fail("the value of " k " has more characters than its max " m ": " v, shown, no)
    }
    if ((f, k, "unique") in FORM_PROP) {
        p = FORM_PROP[f, k, "unique"] == "entry" ? e : ""
        if ((p, k, v) in SEEN) {
            if (p == "") fail("the value of " k " is in the line " SEEN[p, k, v] " too, and it is unique in the file: " v, shown, no)
            else fail("the value of " k " is in the line " SEEN[p, k, v] " too, and it is unique in the entry: " v, shown, no)
        } else SEEN[p, k, v] = no
    }
    if ((f, k, "refers") in FORM_PROP) REF[++NREF] = no SUBSEP k SUBSEP v
    if ((f, k, "exists") in FORM_PROP) EX[++NEX] = no SUBSEP k SUBSEP v
}

# Judge the values of the file at place of the format f, named shown. 1 when nothing breaks.
function check_values(f, shown, place,    line, no, dir, a, b, c, e, k, v, i, n, s, m, at, namekey, nl, loops, kl, keeps, kn, x) {
    FAILS = 0; NREF = 0; NEX = 0; NENT = 0
    delete SEEN; delete ENTRY; delete ORDER; delete COUNT; delete KEYLINE; delete OUT; delete NOUT; delete EDGELINE; delete VAL
    namekey = ""
    for (i = 1; i <= FORM_NKEYS[f]; i++) if (FORM_OF[f, FORM_KEY[f, i]] == "name") { namekey = FORM_KEY[f, i]; break }
    nl = keys_with(f, "loop", loops)
    kn = keys_with(f, "kept", keeps)
    dir = stands(place)
    if (!sub(/\/[^\/]*$/, "", dir)) dir = "."
    no = 0
    while ((getline line < place) > 0) {
        no++
        if (line ~ /^#/) continue
        if (FORM_KIND[f] == "rows") {
            n = split(line, c, "\t")
            for (i = 1; i <= n; i++) {
                k = FORM_COL[f, i]
                check_value(f, k, c[i], shown, no, "")
                VAL[k, c[i]] = 1
            }
            continue
        }
        a = index(line, "\t")
        b = index(substr(line, a + 1), "\t")
        e = substr(line, 1, a - 1)
        k = substr(line, a + 1, b - 1)
        v = substr(line, a + b + 1)
        if (e != "-" && !(e in ENTRY)) {
            ENTRY[e] = no
            ORDER[++NENT] = e
            if (namekey != "") check_value(f, namekey, e, shown, no, "")
        }
        if (!((e, k) in KEYLINE)) { KEYLINE[e, k] = no; COUNT[e, k] = 0 }
        if (FORM_MANY[f, k] && v == "") continue
        COUNT[e, k]++
        VAL[k, v] = 1
        check_value(f, k, v, shown, no, e)
        for (i = 1; i <= nl; i++) if (loops[i] == k) { OUT[k, e, ++NOUT[k, e]] = v; EDGELINE[k, e, v] = no }
    }
    close(place)
    for (x in KEYLINE) {
        split(x, s, SUBSEP)
        if (!((f, s[2], "min-count") in FORM_PROP)) continue
        m = FORM_PROP[f, s[2], "min-count"]
        if (COUNT[x] < m + 0) fail("the list " s[2] " of " s[1] " holds " COUNT[x] " values, fewer than its min-count " m, shown, KEYLINE[x])
    }
    for (i = 1; i <= NREF; i++) {
        split(REF[i], s, SUBSEP)
        if (!(s[3] in ENTRY)) fail("the value of " s[2] " is not the name of an entry of the file: " s[3], shown, s[1])
    }
    for (i = 1; i <= NEX; i++) {
        split(EX[i], s, SUBSEP)
        at = (s[3] ~ /^\// || s[3] ~ /^[A-Za-z]:\//) ? s[3] : dir "/" s[3]
        if (system("test " (at ~ /\/$/ ? "-d " : "-f ") quote(at)) != 0) fail("the place of " s[2] " is not there: " s[3], shown, s[1])
    }
    for (i = 1; i <= nl; i++) {
        delete COLOR
        for (a = 1; a <= NENT; a++) if (!(ORDER[a] in COLOR)) walk(loops[i], ORDER[a], shown)
    }
    if (BEFORE != "" && place == TARGET && kn > 0) check_kept(f, shown, namekey, keeps, kn)
    return FAILS == 0
}

# Follow the values of the key k from the entry u; a value that comes back to an entry on the way is a loop.
function walk(k, u, shown,    i, v, j, path) {
    COLOR[u] = 1
    STACK[++SP] = u
    for (i = 1; i <= NOUT[k, u]; i++) {
        v = OUT[k, u, i]
        if (!(v in ENTRY)) continue
        if (!(v in COLOR)) walk(k, v, shown)
        else if (COLOR[v] == 1) {
            for (j = SP; j > 0 && STACK[j] != v; j--) ;
            path = v
            for (j++; j <= SP; j++) path = path " -> " STACK[j]
            fail("following " k " comes back to " v ": " path " -> " v, shown, EDGELINE[k, u, v])
        }
    }
    COLOR[u] = 2
    SP--
}

# Each value of a key of kept in the file before is in the file: the names of the entries for the key of name.
function check_kept(f, shown, namekey, keeps, kn,    line, no, a, b, e, k, v, i, c, n, col, old, r) {
    for (i = 1; i <= FORM_COLS[f]; i++) col[i] = FORM_COL[f, i]
    no = 0
    while ((r = (getline line < BEFORE)) > 0) {
        no++
        if (line ~ /^#/) continue
        if (FORM_KIND[f] == "rows") {
            n = split(line, c, "\t")
            for (i = 1; i <= n; i++) old[col[i], c[i]] = no
            continue
        }
        a = index(line, "\t")
        b = index(substr(line, a + 1), "\t")
        e = substr(line, 1, a - 1)
        k = substr(line, a + 1, b - 1)
        v = substr(line, a + b + 1)
        if (e != "-" && namekey != "" && !((namekey, e) in old)) old[namekey, e] = no
        if (v != "" && !((k, v) in old)) old[k, v] = no
    }
    close(BEFORE)
    if (r < 0) { fail("the file before cannot be read: " BEFORE, shown, ""); return }
    for (i = 1; i <= kn; i++) {
        k = keeps[i]
        for (a in old) {
            split(a, c, SUBSEP)
            if (c[1] != k) continue
            if (k == namekey) { if (!(c[2] in ENTRY)) fail("the entry " c[2] " of the file before, line " old[a] ", is not in the file", shown, "") }
            else if (!((k, c[2]) in VAL)) fail("the value " c[2] " of " k " of the file before, line " old[a] ", is not in the file", shown, "")
        }
    }
}
'
CHECK_TABLE=$table CHECK_BASE=$base CHECK_BEFORE=$before CHECK_AS=$as CHECK_NAMES=$(printf '%s\n' "${names[@]}") \
    CHECK_PLACES=$(printf '%s\n' "${places[@]}") \
    LC_ALL=C awk -v BINMODE=3 -f "$lib/ascii.awk" -f "$lib/tree.awk" -f "$lib/form.awk" --source "$prog"

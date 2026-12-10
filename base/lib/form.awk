# form.awk -- the reader of a flat text file by the form of its format: the reader of the forms, and the reader of a
# file into the values of tree.awk. It holds functions only: read it with -f after tree.awk and before the program
# that uses it. Run with LC_ALL=C and, on Windows, BINMODE=3, so that a CR at a line end is seen (the entry gawk of
# var/env.tsv).
# A flat text file is printable ASCII text and tabs, with LF line ends; form.awk does not judge its characters (the
# library ascii.awk does). Its first line is "# format: NAME", the name of its format, and its comment lines, which
# start with #, stand after it, before the other lines; no line is empty.
# A file of the form entries holds lines ENTRY<TAB>KEY<TAB>VALUE: the entry - holds the keys of the whole file and
# stands first, and the lines of each entry, and of each of its keys, stand together; a key of kind list holds 1 line
# for each value, or 1 line with an empty value for the empty list. A file of the form rows holds the comment line
# "# columns: A, B" of the columns of the form, and for each row 1 line of the values of the columns, separated by
# tabs.
# The value of a file is 1 map:
#   - the name of the format, under the key format-key of the form, when the form gives one;
#   - each key of the entry -: a text, or a list of texts for a key of kind list;
#   - the entries, under the key list of the form: a list of maps, each with its name under the key name of the form
#     and its keys as above; or the rows, a list of maps, each with a key for each column.
# The list of the entries or of the rows is there when the file holds 1 of them at least.
#   form_load(TABLE, FORMAT)   1 when the form of FORMAT is read from the table of the forms TABLE, a file of rows of
#                              a format and the place of its form, seen from the folder of the table; else 0. A form
#                              is read once in a run
#   form_read(TABLE, FILE)     the value of the flat text file FILE (- for standard input), its form found in TABLE;
#                              or 0 when it breaks a rule. It sets FORM_FORMAT, the format of the file, and
#                              FORM_NOTES, its comment lines after the first, each with its line end
#   FORM_ERR                   empty when all is well; else why not: for form_read "LINE: WHY", the first break of
#                              the file
#   FORM_PLACE[F]              the place of the form of the format F
#   FORM_KIND[F] FORM_LIST[F] FORM_NAME[F] FORM_FKEY[F]   the form of F: entries or rows, and the keys list, name and
#                              format-key of its entry - ("" when it does not give them)
#   FORM_COLS[F] FORM_COL[F, I]   the columns of a form rows, I from 1
#   FORM_NKEYS[F] FORM_KEY[F, I]  the keys of the form, in its order, I from 1
#   FORM_OF[F, KEY] FORM_MANY[F, KEY] FORM_NEEDED[F, KEY]   where the key stands (file, entry or name); 1 for kind
#                              list; 1 when it is needed
#   FORM_PROP[F, NAME, PROP]   the other lines of the key NAME of the form (all but of, kind, needed and description),
#                              and every line of a column NAME of a form rows: the value of the line NAME PROP VALUE,
#                              the values of 2 lines or more joined by a line end. A column is not a key: it is not
#                              in FORM_KEY. form.awk keeps them only; bin/check.sh judges the values by them
# The test: ../test/form.sh.

function form_load(table, f,    line, r, v, place, dir, e, k) {
    FORM_ERR = ""
    if (f in FORM_PLACE) return 1
    place = ""
    while ((r = (getline line < table)) > 0) {
        if (line ~ /^#/) continue
        split(line, v, "\t")
        if (v[1] == f) { place = v[2]; break }
    }
    close(table)
    if (r < 0) { FORM_ERR = "the table of the forms " table " cannot be read"; return 0 }
    if (place == "") { FORM_ERR = "the format " f " has no form in the table of the forms"; return 0 }
    dir = table
    if (sub(/\/[^\/]*$/, "", dir)) place = dir "/" place
    FORM_KIND[f] = "entries"; FORM_LIST[f] = ""; FORM_NAME[f] = ""; FORM_FKEY[f] = ""; FORM_COLS[f] = 0; FORM_NKEYS[f] = 0
    while ((r = (getline line < place)) > 0) {
        if (line ~ /^#/ || split(line, v, "\t") != 3) continue
        e = v[1]
        k = v[2]
        if (e == "-") {
            if (k == "form") FORM_KIND[f] = v[3]
            else if (k == "list") FORM_LIST[f] = v[3]
            else if (k == "name") FORM_NAME[f] = v[3]
            else if (k == "format-key") FORM_FKEY[f] = v[3]
            else if (k == "columns") { FORM_COL[f, ++FORM_COLS[f]] = v[3]; FORM_ISCOL[f, v[3]] = 1 }
            continue
        }
        if (FORM_KIND[f] == "rows" && ((f, e) in FORM_ISCOL)) { form_prop(f, e, k, v[3]); continue }
        if (!((f, e) in FORM_HAS)) { FORM_HAS[f, e] = 1; FORM_KEY[f, ++FORM_NKEYS[f]] = e }
        if (k == "of") FORM_OF[f, e] = v[3]
        else if (k == "kind") FORM_MANY[f, e] = (v[3] == "list")
        else if (k == "needed") FORM_NEEDED[f, e] = (v[3] == "yes")
        else if (k != "description") form_prop(f, e, k, v[3])
    }
    close(place)
    if (r < 0) { FORM_ERR = "the form " place " cannot be read"; return 0 }
    FORM_PLACE[f] = place
    return 1
}

# A line NAME PROP VALUE of the form f that form.awk keeps only.
function form_prop(f, e, k, v) { FORM_PROP[f, e, k] = ((f, e, k) in FORM_PROP) ? FORM_PROP[f, e, k] "\n" v : v }

# The first break wins: the later ones keep it.
function form_fail(no, why) { if (FORM_ERR == "") FORM_ERR = no ": " why; return 0 }

# The line # columns: at the line no, of the format f.
function form_columns(f, line, no, seen,    n, c, i) {
    if (FORM_KIND[f] != "rows") return form_fail(no, "a line # columns: stands in a file of the form entries")
    if (seen) return form_fail(no, "a 2nd line # columns:")
    n = split(substr(line, 12), c, ", ")
    if (n != FORM_COLS[f]) return form_fail(no, "the line # columns: gives " n " columns, and the form " FORM_COLS[f])
    for (i = 1; i <= n; i++) if (c[i] != FORM_COL[f, i]) return form_fail(no, "column " i " is " c[i] ", and in the form " FORM_COL[f, i])
    return 1
}

# The keys that the entry e needs, when its lines end; has and first are those of form_read.
function form_end(f, e, has, first,    i, k, of) {
    of = e == "-" ? "file" : "entry"
    for (i = 1; i <= FORM_NKEYS[f]; i++) {
        k = FORM_KEY[f, i]
        if (FORM_NEEDED[f, k] && FORM_OF[f, k] == of && !((e, k) in has)) return form_fail(first[e], e " has no key " k)
    }
    return 1
}

function form_read(table, file,    line, r, no, top, f, root, list, node, many, cur, curkey, ents, ncols, v, n, e, k, x, i, first, keyline, count, empty, has) {
    FORM_ERR = ""; FORM_FORMAT = ""; FORM_NOTES = ""
    no = 0; top = 1; root = 0; list = 0; cur = ""; ents = 0; ncols = 0
    while ((r = (getline line < file)) > 0) {
        no++
        if (sub(/\r$/, "", line)) { form_fail(no, "the line ends with CR"); break }
        if (no == 1) {
            if (line !~ /^# format: [a-z0-9][a-z0-9.-]*$/) { form_fail(1, "the first line does not give the format: # format: NAME"); break }
            f = substr(line, 11)
            FORM_FORMAT = f
            # awk reads 1 file name by 1 stream, and the table or the form may be this very file (the table of the
            # forms, or the master form): the file is closed while the form is read, and opened again after its first
            # line.
            if (!(f in FORM_PLACE) && file != "-") {
                close(file)
                if (!form_load(table, f)) { FORM_ERR = "1: " FORM_ERR; break }
                getline line < file
            }
            if (!form_load(table, f)) { FORM_ERR = "1: " FORM_ERR; break }
            root = tree_new("o")
            if (FORM_FKEY[f] != "") tree_put(root, FORM_FKEY[f], tree_new("s", f))
            continue
        }
        if (top && line ~ /^#/) {
            FORM_NOTES = FORM_NOTES line "\n"
            if (line ~ /^# columns: / && !form_columns(f, line, no, ncols++)) break
            continue
        }
        top = 0
        if (line == "") { form_fail(no, "the line is empty"); break }
        if (line ~ /^#/) { form_fail(no, "a line that starts with # stands after the first line that does not"); break }
        n = split(line, v, "\t")
        if (FORM_KIND[f] == "rows") {
            if (n != FORM_COLS[f]) { form_fail(no, "the row holds " n " values, and the form gives " FORM_COLS[f] " columns"); break }
            if (!list) list = tree_put(root, FORM_LIST[f], tree_new("a"))
            node = tree_put(list, "", tree_new("o"))
            for (i = 1; i <= n; i++) tree_put(node, FORM_COL[f, i], tree_new("s", v[i]))
            continue
        }
        if (n < 3) { form_fail(no, "the line holds " n " of the 3 values ENTRY, KEY, VALUE: a tab is missing"); break }
        if (n > 3) { form_fail(no, "the line holds more than 3 values: a value holds a tab"); break }
        e = v[1]
        k = v[2]
        if (e == "" || k == "") { form_fail(no, "the entry or the key is empty"); break }
        if (e != cur) {
            if (cur != "" && !form_end(f, cur, has, first)) break
            if (e in first) { form_fail(no, "the lines of " e " stand apart, from line " first[e]); break }
            first[e] = no
            if (e == "-" && ents > 0) { form_fail(no, "the lines of the entry - stand after an entry"); break }
            cur = e
            curkey = ""
            node = root
            if (e != "-" && FORM_LIST[f] != "") {
                ents++
                if (!list) list = tree_put(root, FORM_LIST[f], tree_new("a"))
                node = tree_put(list, "", tree_new("o"))
                tree_put(node, FORM_NAME[f], tree_new("s", e))
            }
        }
        if (e == "-" && FORM_OF[f, k] != "file") { form_fail(no, k " is not a key of the entry - in the form"); break }
        if (e != "-" && FORM_LIST[f] == "") { form_fail(no, "the form gives no entries, only keys of the entry -"); break }
        if (e != "-" && FORM_OF[f, k] != "entry") { form_fail(no, k " is not a key of an entry in the form"); break }
        count[e, k]++
        if (!FORM_MANY[f, k] && count[e, k] == 2) { form_fail(no, k " holds 1 value, and is given again"); break }
        if (k != curkey) {
            if ((e, k) in keyline) { form_fail(no, "the lines of the key " k " of " e " stand apart, from line " keyline[e, k]); break }
            keyline[e, k] = no
            curkey = k
            if (FORM_MANY[f, k]) many = tree_put(node, k, tree_new("a"))
        }
        has[e, k] = 1
        if (!FORM_MANY[f, k]) { tree_put(node, k, tree_new("s", v[3])); continue }
        if (v[3] == "" && count[e, k] == 1) { empty[e, k] = no; continue }
        if (v[3] == "" || ((e, k) in empty)) {
            x = (v[3] == "") ? no : empty[e, k]
            form_fail(x, "the empty value of the list " k " of " e " stands with other values")
            break
        }
        tree_put(many, "", tree_new("s", v[3]))
    }
    close(file)
    if (r < 0) FORM_ERR = "the file " file " cannot be read"
    if (no == 0) form_fail(1, "the first line does not give the format: # format: NAME")
    if (FORM_ERR == "" && cur != "") form_end(f, cur, has, first)
    if (FORM_ERR == "" && FORM_KIND[f] == "rows" && !ncols) form_fail(1, "the file has no line # columns:")
    if (FORM_ERR == "" && !("-" in first)) { first["-"] = 1; form_end(f, "-", has, first) }
    return FORM_ERR == "" ? root : 0
}

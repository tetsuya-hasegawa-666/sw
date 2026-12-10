# form.awk -- flat text by the form of its format (divi/peekhold-v2/src/flat/README.md, sections 2 and 3): the
# reader of the forms, the reader of a flat text file into the values of tree.awk, and the writer of values as the
# lines of a flat text file. It holds functions only: read it with -f after tree.awk and before the program that uses
# it (../../README.md, section 7). Run with LC_ALL=C and, on Windows, BINMODE=3, so that a CR at a line end is seen.
# The value of a file is 1 map, with the places of the records of divi/peekhold-v2/src/flat/bin/flat-records.sh:
#   - the name of the format, under the key format-key of the form, when the form gives one;
#   - each key of the entry -: a text, or a list of texts for a key of kind list (the empty list of 1 line with an
#     empty value);
#   - the entries, under the key list of the form: a list of maps, each with its name under the key name of the form
#     and its keys as above; or the rows, a list of maps, each with a key for each column.
# The list of the entries or of the rows is there when the file holds 1 of them at least.
#   form_load(TABLE, FORMAT)       1 when the form of FORMAT is read from the table of the forms TABLE (a file of the
#                                  format flat-forms-v1, in which the place of a form is seen from the folder of the
#                                  table); else 0. A form is read once in a run
#   form_read(TABLE, FILE)         the value of the flat text file FILE (- for standard input), its form found in
#                                  TABLE; or 0 when it breaks a rule. It sets FORM_FORMAT, the format of the file, and
#                                  FORM_NOTES, its comment lines after the first, each with its line end
#   form_write(ID, FORMAT, NOTES)  the lines of a flat text file of FORMAT for the value ID, each with its line end:
#                                  the line of the format, the comment lines NOTES (as FORM_NOTES), the line
#                                  # columns: of a form rows when NOTES has none, then the lines of the keys, the
#                                  entries and the rows in the order of the value (the keys of the entry - first).
#                                  Read the form with form_load first. Empty when the value cannot be such a file
#   FORM_ERR                       empty when all is well; else why not: for form_read "LINE: WHY" in the words of
#                                  divi/peekhold-v2/src/flat/bin/flat-check.sh, the first break of the file; for
#                                  form_write WHY, or "N: WHY" for the comment line N of NOTES
#   FORM_KIND[F] FORM_LIST[F] FORM_NAME[F] FORM_FKEY[F]   the form of the format F: entries or rows, and the keys
#                                  list, name and format-key ("" when it does not give them)
#   FORM_COLS[F] FORM_COL[F, I]    the columns of a form rows, I from 1
#   FORM_NKEYS[F] FORM_KEY[F, I]   the keys of the form, in its order, I from 1
#   FORM_OF[F, KEY] FORM_MANY[F, KEY] FORM_NEEDED[F, KEY]   file or entry; 1 for kind list; 1 when it is needed
#   FORM_PROP[F, NAME, PROP]       the other lines of the key NAME of the form (all but of, kind, needed and meaning),
#                                  and every line of a column NAME of a form rows: the value of the line NAME PROP
#                                  VALUE, the values of 2 lines or more joined by a line end. A column is not a key:
#                                  it is not in FORM_KEY. form.awk keeps them only; it judges no value by them
# It does not check that the text is ASCII and in English (the check of the words does).
#
# The cases (lib/form-vrf.sh runs them in a folder with a table of sample forms, forms.tsv: x-v1 of entries, with
# list files, name name and format-key format, the keys kind (of file, needed), note (of file, list), capability (of
# entry, needed) and reads (of entry, list), and the lines kind values sample, kind values other and kind pattern
# ^[a-z]+$; r-v1 of rows, with list rows, the columns at and result, and the lines result values ok, result values
# no and result meaning The result; and flat-forms-v1, the format of the table itself, of rows, with list forms and
# the columns format and form. A sample program runs 1 function for each of its arguments: "load FORMAT" prints the
# form (the other lines of a key or a column in the order type, pattern, values, min, max, unique, refers, exists,
# meaning, with | between the values), "read FILE" the places and the values of the value (as the records) and then
# the comments, "back FILE" the lines that form_write makes from the value of the file, "json FORMAT TEXT" the lines
# that form_write makes from a JSON text (json.awk), "notes FORMAT TEXT" the lines that form_write makes from the
# value {"kind": "sample"} with the comment line TEXT; a function that fails gives the line "error FORM_ERR"):
# case: the form of a format is read from the table of the forms, with the other lines of its keys and columns
#   arg: load x-v1
#   arg: load r-v1
#   arg: load none-v1
#   exit: 0
#   stdout: kind=entries list=files name=name format-key=format columns=
#   stdout: key=kind of=file many=0 needed=1
#   stdout: prop=kind/pattern=^[a-z]+$
#   stdout: prop=kind/values=sample|other
#   stdout: key=note of=file many=1 needed=0
#   stdout: key=capability of=entry many=0 needed=1
#   stdout: key=reads of=entry many=1 needed=0
#   stdout: kind=rows list=rows name= format-key= columns=at,result
#   stdout: prop=result/values=ok|no
#   stdout: prop=result/meaning=The result.
#   stdout: error the format none-v1 has no form in the table of the forms
#   no-stdout: prop=kind/meaning=The kind.
#   no-stdout: key=result of= many=0 needed=0
# case: a file of entries is read into a map with a list of maps, as the records
#   file: a.tsv # format: x-v1
#   file: a.tsv # A note.
#   file: a.tsv -\tkind\tsample
#   file: a.tsv -\tnote\t
#   file: a.tsv b.sh\tcapability\tDoes b.
#   file: a.tsv b.sh\treads\tc.awk
#   file: a.tsv b.sh\treads\td.awk
#   file: a.tsv c.awk\tcapability\tDoes c.
#   file: a.tsv c.awk\treads\t
#   arg: read a.tsv
#   exit: 0
#   stdout: format\tx-v1
#   stdout: kind\tsample
#   stdout: note/\t
#   stdout: files/0/name\tb.sh
#   stdout: files/0/capability\tDoes b.
#   stdout: files/0/reads/0\tc.awk
#   stdout: files/0/reads/1\td.awk
#   stdout: files/1/name\tc.awk
#   stdout: files/1/capability\tDoes c.
#   stdout: files/1/reads/\t
#   stdout: # A note.
# case: a file of rows is read into a list of maps with a key for each column; standard input is read for -
#   stdin: # format: r-v1
#   stdin: # columns: at, result
#   stdin: T1\tok
#   stdin: T2\t
#   arg: read -
#   exit: 0
#   stdout: rows/0/at\tT1
#   stdout: rows/0/result\tok
#   stdout: rows/1/at\tT2
#   stdout: rows/1/result\t
#   stdout: # columns: at, result
#   no-stdout: format\tr-v1
# case: a file without entries or rows gives no list; the lines made from the value of a file are the lines of the file
#   file: a.tsv # format: x-v1
#   file: a.tsv -\tkind\tsample
#   file: b.tsv # format: x-v1
#   file: b.tsv # A note.
#   file: b.tsv -\tkind\tsample
#   file: b.tsv c.awk\treads\t
#   file: b.tsv c.awk\tcapability\tDoes c.
#   file: b.tsv b.sh\tcapability\tDoes b.
#   file: r.tsv # format: r-v1
#   file: r.tsv # The results.
#   file: r.tsv # columns: at, result
#   file: r.tsv # After the columns.
#   file: r.tsv T1\tok
#   arg: read a.tsv
#   arg: back b.tsv
#   arg: back r.tsv
#   exit: 0
#   stdout: format\tx-v1
#   stdout: kind\tsample
#   no-stdout: files/\t
#   stdout: # format: x-v1
#   stdout: # A note.
#   stdout: -\tkind\tsample
#   stdout: c.awk\treads\t
#   stdout: c.awk\tcapability\tDoes c.
#   stdout: b.sh\tcapability\tDoes b.
#   stdout: # format: r-v1
#   stdout: # The results.
#   stdout: # columns: at, result
#   stdout: # After the columns.
#   stdout: T1\tok
# case: the table of the forms is read as a file of its own format, though the form is read from it while it is read
#   arg: read forms.tsv
#   exit: 0
#   stdout: forms/0/format\tx-v1
#   stdout: forms/0/form\tx.form.tsv
#   stdout: forms/2/format\tflat-forms-v1
#   stdout: # columns: format, form
#   no-stdout: # format: flat-forms-v1
# case: a file that breaks a rule gives its first break, with the number of its line
#   file: b1.tsv -\tkind\tsample
#   file: b2.tsv # format: x-v1
#   file: b2.tsv -\tkind\tsample\r
#   file: b3.tsv # format: x-v1
#   file: b3.tsv -\tkind\tsample
#   file: b3.tsv # A late note.
#   file: b4.tsv # format: x-v1
#   file: b4.tsv -\tkind
#   file: b5.tsv # format: x-v1
#   file: b5.tsv -\tkind\tsample
#   file: b5.tsv b.sh\tcapability\tDoes b.
#   file: b5.tsv c.awk\tcapability\tDoes c.
#   file: b5.tsv b.sh\treads\tc.awk
#   file: b6.tsv # format: x-v1
#   file: b6.tsv -\tkind\tsample
#   file: b6.tsv b.sh\tsize\t3
#   file: b7.tsv # format: x-v1
#   file: b7.tsv -\tkind\tsample
#   file: b7.tsv -\tkind\tother
#   file: b8.tsv # format: x-v1
#   file: b8.tsv -\tkind\tsample
#   file: b8.tsv b.sh\treads\tc.awk
#   file: b8.tsv c.awk\tcapability\tDoes c.
#   file: b9.tsv # format: x-v1
#   file: b9.tsv -\tkind\tsample
#   file: b9.tsv b.sh\tcapability\tDoes b.
#   file: b9.tsv b.sh\treads\t
#   file: b9.tsv b.sh\treads\tc.awk
#   file: b10.tsv # format: x-v1
#   file: b10.tsv b.sh\tcapability\tDoes b.
#   file: b10.tsv -\tkind\tsample
#   file: b11.tsv # format: r-v1
#   file: b11.tsv # columns: at, result
#   file: b11.tsv T1
#   file: b12.tsv # format: r-v1
#   file: b12.tsv T1\tok
#   file: b13.tsv # format: r-v1
#   file: b13.tsv # columns: result, at
#   file: b14.tsv # format: x-v1
#   file: b14.tsv
#   file: b15.tsv # format: x-v1
#   file: b15.tsv b.sh\tcapability\tDoes b.
#   arg: read b1.tsv
#   arg: read b2.tsv
#   arg: read b3.tsv
#   arg: read b4.tsv
#   arg: read b5.tsv
#   arg: read b6.tsv
#   arg: read b7.tsv
#   arg: read b8.tsv
#   arg: read b9.tsv
#   arg: read b10.tsv
#   arg: read b11.tsv
#   arg: read b12.tsv
#   arg: read b13.tsv
#   arg: read b14.tsv
#   arg: read b15.tsv
#   arg: read none.tsv
#   exit: 0
#   stdout: error 1: the first line does not give the format: # format: NAME
#   stdout: error 2: the line ends with CR
#   stdout: error 3: a line that starts with # stands after the first line that does not
#   stdout: error 2: the line holds 2 of the 3 values ENTRY, KEY, VALUE: a tab is missing
#   stdout: error 5: the lines of b.sh stand apart, from line 3
#   stdout: error 3: size is not a key of an entry in the form
#   stdout: error 3: kind holds 1 value, and is given again
#   stdout: error 3: b.sh has no key capability
#   stdout: error 4: the empty value of the list reads of b.sh stands with other values
#   stdout: error 3: the lines of the entry - stand after an entry
#   stdout: error 3: the row holds 1 values, and the form gives 2 columns
#   stdout: error 1: the file has no line # columns:
#   stdout: error 2: column 1 is result, and in the form at
#   stdout: error 2: the line is empty
#   stdout: error 1: - has no key kind
#   stdout: error the file none.tsv cannot be read
# case: a value becomes the lines of a file: the keys of the entry - first, an empty list as 1 line, the columns of a row in their order
#   arg: json x-v1 {"files": [{"name": "b.sh", "capability": "Does b.", "reads": ["c.awk", "d.awk"]}, {"name": "c.awk", "capability": "Does c.", "reads": []}], "format": "x-v1", "kind": "sample", "note": "1 value"}
#   arg: json r-v1 {"rows": [{"result": "ok", "at": "T1"}, {"at": "T2"}]}
#   arg: json x-v1 {"kind": 12}
#   exit: 0
#   stdout: # format: x-v1
#   stdout: -\tkind\tsample
#   stdout: -\tnote\t1 value
#   stdout: b.sh\tcapability\tDoes b.
#   stdout: b.sh\treads\tc.awk
#   stdout: b.sh\treads\td.awk
#   stdout: c.awk\tcapability\tDoes c.
#   stdout: c.awk\treads\t
#   stdout: # format: r-v1
#   stdout: # columns: at, result
#   stdout: T1\tok
#   stdout: T2\t
#   stdout: -\tkind\t12
# case: a value that cannot be a file of the form gives why
#   arg: json x-v1 [1]
#   arg: json x-v1 {"kind": "sample", "size": "3"}
#   arg: json x-v1 {"kind": ["a", "b"]}
#   arg: json x-v1 {"kind": "a\\tb"}
#   arg: json x-v1 {"kind": null}
#   arg: json x-v1 {"kind": "sample", "format": "y-v1"}
#   arg: json x-v1 {"note": "a"}
#   arg: json x-v1 {"kind": "sample", "files": [{"capability": "Does b."}]}
#   arg: json x-v1 {"kind": "sample", "files": [{"name": "b.sh", "capability": "Does b."}, {"name": "b.sh", "capability": "Does c."}]}
#   arg: json x-v1 {"kind": "sample", "files": [{"name": "b.sh", "reads": ["c.awk"]}]}
#   arg: json x-v1 {"kind": "sample", "files": [{"name": "b.sh"}]}
#   arg: json x-v1 {"kind": "sample", "note": ["a", ""]}
#   arg: json r-v1 {"rows": [{"at": "T1", "size": "3"}]}
#   arg: json y-v1 {}
#   exit: 0
#   stdout: error the value is no map
#   stdout: error size is not a key of the entry - in the form
#   stdout: error kind of - holds 1 value, and is given a list
#   stdout: error the value of kind of - holds a tab or a line end
#   stdout: error the value of kind of - is no text
#   stdout: error the value of format is not x-v1
#   stdout: error - has no key kind
#   stdout: error the entry 0 of files has no name
#   stdout: error the name b.sh is given to 2 entries
#   stdout: error b.sh has no key capability
#   stdout: error the entry b.sh has no key but its name
#   stdout: error the list note of - holds an empty value
#   stdout: error the row 0 holds size, which is no column
#   stdout: error the form of y-v1 is not read
# case: comment lines that a flat text file cannot hold give why
#   arg: notes x-v1 # A note.\r
#   arg: notes x-v1 A note.
#   exit: 0
#   stdout: error the comment line 1 ends with CR
#   stdout: error the comment line 1 does not start with #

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
        else if (k != "meaning") form_prop(f, e, k, v[3])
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
            # awk reads 1 file name by 1 stream, and the table or the form may be this very file (forms.tsv, the
            # form of the forms): the file is closed while the form is read, and opened again after its 1st line.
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

function form_bad(why) { FORM_ERR = why; return "" }

# The text of the value c of the key k of the entry e, for 1 line.
function form_text(c, e, k) {
    if (TREE_T[c] != "s" && TREE_T[c] != "n") return form_bad("the value of " k " of " e " is no text")
    if (TREE_V[c] ~ /[\t\n\r]/) return form_bad("the value of " k " of " e " holds a tab or a line end")
    return TREE_V[c]
}

# The lines of the key k of the entry e, whose value is c.
function form_lines(f, e, k, c,    out, i, v) {
    if (TREE_T[c] == "a") {
        if (!FORM_MANY[f, k]) return form_bad(k " of " e " holds 1 value, and is given a list")
        if (TREE_N[c] == 0) return e "\t" k "\t\n"
        out = ""
        for (i = 1; i <= TREE_N[c]; i++) {
            v = form_text(TREE_C[c, i], e, k)
            if (FORM_ERR != "") return ""
            if (v == "") return form_bad("the list " k " of " e " holds an empty value")
            out = out e "\t" k "\t" v "\n"
        }
        return out
    }
    v = form_text(c, e, k)
    return FORM_ERR == "" ? e "\t" k "\t" v "\n" : ""
}

function form_write(id, f, notes,    out, n, line, i, j, k, c, list, m, e, row, names, nk) {
    FORM_ERR = ""
    if (!(f in FORM_PLACE)) return form_bad("the form of " f " is not read")
    if (TREE_T[id] != "o") return form_bad("the value is no map")
    if (notes != "" && substr(notes, length(notes)) != "\n") notes = notes "\n"
    n = split(notes, line, "\n")
    for (i = 1; i < n; i++) {
        if (line[i] !~ /^#/) return form_bad("the comment line " i " does not start with #")
        if (line[i] ~ /\r$/) return form_bad("the comment line " i " ends with CR")
        if (line[i] ~ /^# columns: / && !form_columns(f, line[i], i, 0)) return ""
    }
    out = "# format: " f "\n" notes
    if (FORM_KIND[f] == "rows" && notes !~ /(^|\n)# columns: /) {
        out = out "# columns: "
        for (i = 1; i <= FORM_COLS[f]; i++) out = out (i > 1 ? ", " : "") FORM_COL[f, i]
        out = out "\n"
    }
    list = 0
    for (i = 1; i <= TREE_N[id]; i++) {
        k = TREE_K[id, i]
        c = TREE_C[id, i]
        if (k == FORM_FKEY[f] && k != "") {
            if (TREE_T[c] != "s" || TREE_V[c] != f) return form_bad("the value of " k " is not " f)
            continue
        }
        if (k == FORM_LIST[f] && k != "") { list = c; continue }
        if (FORM_OF[f, k] != "file") return form_bad(k " is not a key of the entry - in the form")
        out = out form_lines(f, "-", k, c)
        if (FORM_ERR != "") return ""
    }
    for (j = 1; j <= FORM_NKEYS[f]; j++) {
        k = FORM_KEY[f, j]
        if (FORM_NEEDED[f, k] && FORM_OF[f, k] == "file" && !tree_has(id, k)) return form_bad("- has no key " k)
    }
    if (!list) return out
    if (TREE_T[list] != "a") return form_bad("the value of " FORM_LIST[f] " is no list")
    for (i = 1; i <= TREE_N[list]; i++) {
        m = TREE_C[list, i]
        if (TREE_T[m] != "o") return form_bad("the value " (i - 1) " of " FORM_LIST[f] " is no map")
        if (FORM_KIND[f] == "rows") {
            for (j = 1; j <= TREE_N[m]; j++)
                if (!((f, TREE_K[m, j]) in FORM_ISCOL)) return form_bad("the row " (i - 1) " holds " TREE_K[m, j] ", which is no column")
            row = ""
            for (j = 1; j <= FORM_COLS[f]; j++) {
                c = tree_get(m, FORM_COL[f, j])
                row = row (j > 1 ? "\t" : "") (c ? form_text(c, "the row " (i - 1), FORM_COL[f, j]) : "")
                if (FORM_ERR != "") return ""
            }
            out = out row "\n"
            continue
        }
        c = tree_get(m, FORM_NAME[f])
        e = c ? form_text(c, "the entry " (i - 1), FORM_NAME[f]) : ""
        if (FORM_ERR != "") return ""
        if (e == "" || e == "-") return form_bad("the entry " (i - 1) " of " FORM_LIST[f] " has no name")
        if (e in names) return form_bad("the name " e " is given to 2 entries")
        names[e] = 1
        nk = 0
        for (j = 1; j <= TREE_N[m]; j++) {
            k = TREE_K[m, j]
            if (k == FORM_NAME[f]) continue
            if (FORM_OF[f, k] != "entry") return form_bad(k " is not a key of an entry in the form")
            out = out form_lines(f, e, k, TREE_C[m, j])
            if (FORM_ERR != "") return ""
            nk++
        }
        if (!nk) return form_bad("the entry " e " has no key but its name")
        for (j = 1; j <= FORM_NKEYS[f]; j++) {
            k = FORM_KEY[f, j]
            if (FORM_NEEDED[f, k] && FORM_OF[f, k] == "entry" && !tree_has(m, k)) return form_bad(e " has no key " k)
        }
    }
    return out
}

# japanese.awk -- give a document in Japanese, with the texts of a library. Run with LC_ALL=C.
# Variables: KIND  md or yaml: the kind of the document; texts: the input is the texts of programs, rows
#                  "PLACE<TAB>text" (lib/program-texts.awk finds them), and each needs Japanese (MODE missing or used)
#            MODE  text: print the document with its texts in Japanese
#                  missing: print "NAME:LINE<TAB>text" (KIND texts: "PLACE<TAB>text") for each text that needs
#                           Japanese and has none in the library
#                  used: print each text of the library that the document holds, once
#            NAME  the name of the document as it is printed (MODE missing)
# Input: the first file is the library, decoded: rows "English text<TAB>Japanese text" (a line that starts with #
#        and holds no tab is a comment); the second is the document.
# A text is the part of a line that is given in Japanese as a whole. What stands before it stays as it is.
#   md:   a line; without its indent and its mark (#, -, *, 1.). In a table row each cell is a text.
#         A line between ``` lines, and a cell of dashes, is not a text.
#   yaml: the words of a comment line; the value of a key (without its quotes).
# A text needs Japanese when: md, comment: it holds a letter outside `code`; value: it holds a space and is no [ ] list.
# A text that needs none is still given in Japanese when the library has it.

function unit(u, need) {
    if (u in ja) {
        if (MODE == "used" && !(u in seen)) { seen[u] = 1; print u }
        return ja[u]
    }
    if (need && MODE == "missing" && !(u in seen)) { seen[u] = 1; print AT "\t" u }
    return u
}

function prose(u,    t) {
    t = u
    gsub(/`[^`]*`/, "", t)
    return t ~ /[A-Za-z]/
}

function out(s) { if (MODE == "text") print s }

function md(line,    p, n, i, c, cell, res, lead, trail, core, ch) {
    if (line ~ /^[ \t]*```/) { fence = !fence; out(line); return }
    if (fence || line ~ /^[ \t]*$/) { out(line); return }
    if (line ~ /^[ \t]*\|/) {
        # the cells: split at each | that has no \ before it
        n = 0; cell = ""
        for (i = 1; i <= length(line); i++) {
            ch = substr(line, i, 1)
            if (ch == "\\" && substr(line, i + 1, 1) == "|") { cell = cell "\\|"; i++; continue }
            if (ch == "|") { c[++n] = cell; cell = ""; continue }
            cell = cell ch
        }
        c[++n] = cell
        res = ""
        for (i = 1; i <= n; i++) {
            core = c[i]; lead = ""; trail = ""
            if (match(core, /^[ \t]+/)) { lead = substr(core, 1, RLENGTH); core = substr(core, RLENGTH + 1) }
            if (match(core, /[ \t]+$/)) { trail = substr(core, RSTART); core = substr(core, 1, RSTART - 1) }
            if (core != "" && core !~ /^:?-+:?$/) core = unit(core, prose(core))
            res = res (i > 1 ? "|" : "") lead core trail
        }
        out(res)
        return
    }
    p = ""
    if (match(line, /^[ \t]*(#+ |[-*] |[0-9]+[.] )/) || match(line, /^[ \t]+/)) {
        p = substr(line, 1, RLENGTH)
        line = substr(line, RLENGTH + 1)
    }
    out(p unit(line, prose(line)))
}

# The text of a value between double quotes: \" is " and \\ is \.
function unquote(s,    r, i, ch) {
    r = ""
    for (i = 1; i <= length(s); i++) {
        ch = substr(s, i, 1)
        if (ch == "\\" && i < length(s)) { i++; ch = substr(s, i, 1) }
        r = r ch
    }
    return r
}

function yaml(line,    p, v, inner, t) {
    if (match(line, /^[ \t]*#[ ]?/)) {
        p = substr(line, 1, RLENGTH)
        v = substr(line, RLENGTH + 1)
        out(p unit(v, v ~ /[A-Za-z]/))
        return
    }
    if (!match(line, /^[ \t]*(- )?[A-Za-z][A-Za-z0-9-]*: /)) { out(line); return }
    p = substr(line, 1, RLENGTH)
    v = substr(line, RLENGTH + 1)
    inner = v
    if (v ~ /^'.*'$/) { inner = substr(v, 2, length(v) - 2); gsub(/''/, "'", inner) }
    else if (v ~ /^".*"$/) inner = unquote(substr(v, 2, length(v) - 2))
    t = unit(inner, inner ~ / / && v !~ /^\[/)
    if (t == inner) { out(line); return }
    # the Japanese is always put between single quotes, so that the line stays YAML
    gsub(/'/, "''", t)
    out(p "'" t "'")
}

FILENAME == ARGV[1] {
    sub(/\r$/, "")
    t = index($0, "\t")
    if (t) ja[substr($0, 1, t - 1)] = substr($0, t + 1)
    next
}

{
    sub(/\r$/, "")
    AT = NAME ":" FNR
    if (KIND == "md") md($0)
    else if (KIND == "yaml") yaml($0)
    else { t = index($0, "\t"); AT = substr($0, 1, t - 1); unit(substr($0, t + 1), 1) }
}

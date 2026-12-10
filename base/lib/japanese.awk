# japanese.awk -- gives a YAML text, the view of bin/view.sh, in Japanese, with the texts of a library. Run with
# LC_ALL=C.
# Variables: MODE  text: print the YAML with its texts in Japanese
#                  missing: print "NAME:LINE<TAB>text" for each text that needs Japanese and has none in the library
#                  used: print each text of the library that the YAML holds, once
#            NAME  the name of the YAML as it is printed (MODE missing)
# Input: the first file is the library, decoded: lines "English text<TAB>Japanese text" (a line without a tab, such
#        as a comment line, is no row); the second is the YAML.
# A text is the words of a comment line, or the value of a key, without its single quotes ('' is '); what stands
# before it stays as it is. A text needs Japanese when it is in a comment line and holds a letter, or when it is a
# value that holds a space and is no [ ] list. A text that needs none is still given in Japanese when the library has
# it. A value in Japanese stands between single quotes, so that the line stays YAML.
# The test: ../test/japanese.sh.

function unit(u, need) {
    if (u in ja) {
        if (MODE == "used" && !(u in seen)) { seen[u] = 1; print u }
        return ja[u]
    }
    if (need && MODE == "missing" && !(u in seen)) { seen[u] = 1; print AT "\t" u }
    return u
}

function out(s) { if (MODE == "text") print s }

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
    t = unit(inner, inner ~ / / && v !~ /^\[/)
    if (t == inner) { out(line); return }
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
    yaml($0)
}

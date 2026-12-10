# japanese.awk -- gives the lines of the YAML of a view in Japanese, by the library of the Japanese. It holds functions
# only: read it with -f after uplus-decode.awk and before the program that uses it. Run with LC_ALL=C.
#   japanese_read(FILE)    reads the library FILE: each row "English text<TAB>Japanese text in the U+ form"; a line
#                          without a tab, or that starts with #, is no row. 0 when FILE cannot be read
#   japanese_keys(JA, CH)  the keys of the YAML, each list of names separated by spaces: the values of the keys JA are
#                          given in Japanese, and those of the keys CH, in the U+ form, as their characters
#   japanese_line(LINE)    LINE as the view shows it: a comment line with its words in Japanese, when they hold a
#                          letter; a value of a key of JA in Japanese; a value of a key of CH as its characters; any
#                          other line as it is. A value is that of "KEY: VALUE" or "- KEY: VALUE", or of "- VALUE"
#                          of a list under a line "KEY:", without its single quotes ('' is '); a value that changes
#                          stands between single quotes ('' for '), so that the line stays YAML. JAPANESE_NEED is the
#                          text that needs Japanese and has none in the library, else empty; JAPANESE_USED[TEXT] is 1
#                          for each text of the library that is given in Japanese
# The test: ../test/japanese.sh.

function japanese_read(file,    line, r, t) {
    while ((r = (getline line < file)) > 0) {
        sub(/\r$/, "", line)
        t = index(line, "\t")
        if (t > 1 && t < length(line) && line !~ /^#/) JAPANESE[substr(line, 1, t - 1)] = uplus_decode(substr(line, t + 1))
    }
    close(file)
    return r == 0
}

function japanese_keys(ja, ch,    n, k, i) {
    n = split(ja, k, " ")
    for (i = 1; i <= n; i++) JAPANESE_JA[k[i]] = 1
    n = split(ch, k, " ")
    for (i = 1; i <= n; i++) JAPANESE_CH[k[i]] = 1
}

# The text u in Japanese, or u when the library has none; need: u needs Japanese.
function japanese_text(u, need) {
    if (u in JAPANESE) { JAPANESE_USED[u] = 1; return JAPANESE[u] }
    if (need) JAPANESE_NEED = u
    return u
}

function japanese_line(line,    p, v, k, at, inner, t) {
    JAPANESE_NEED = ""
    if (match(line, /^[ \t]*#[ ]?/)) {
        p = substr(line, 1, RLENGTH)
        v = substr(line, RLENGTH + 1)
        return p japanese_text(v, v ~ /[A-Za-z]/)
    }
    if (match(line, /^ *(- )?[A-Za-z][A-Za-z0-9-]*:( |$)/)) {
        p = substr(line, 1, RLENGTH)
        k = p
        sub(/^ *(- )?/, "", k)
        sub(/:( |)$/, "", k)
        at = RLENGTH - length(k) - (p ~ / $/ ? 2 : 1)
        if (p !~ / $/) { JAPANESE_LIST = k; JAPANESE_AT = at; return line }
        if (at <= JAPANESE_AT) JAPANESE_LIST = ""
        v = substr(line, RLENGTH + 1)
    } else if (JAPANESE_LIST != "" && match(line, /^ *- /) && RLENGTH - 2 == JAPANESE_AT) {
        p = substr(line, 1, RLENGTH)
        k = JAPANESE_LIST
        v = substr(line, RLENGTH + 1)
    } else return line
    inner = v
    if (v ~ /^'.*'$/) { inner = substr(v, 2, length(v) - 2); gsub(/''/, "'", inner) }
    if (k in JAPANESE_JA) t = japanese_text(inner, inner != "")
    else if (k in JAPANESE_CH) t = uplus_decode(inner)
    else return line
    if (t == inner) return line
    gsub(/'/, "''", t)
    return p "'" t "'"
}

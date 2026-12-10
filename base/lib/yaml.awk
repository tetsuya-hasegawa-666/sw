# yaml.awk -- YAML in and out, in the part of YAML of the registries of divi (divi/peekhold-v2/src/registry/
# README.md, section 2): the reader of a YAML text into the values of tree.awk, and the writer of values as YAML text.
# It holds functions only: read it with -f after tree.awk and before the program that uses it (../../README.md,
# section 7). Run with LC_ALL=C.
#   yaml_parse(TEXT)   the value of the YAML text TEXT (its lines, each with its line end), a map; or 0 when TEXT is
#                      written outside the part: YAML_ERR is then "LINE: WHY", in the words of
#                      divi/peekhold-v2/src/registry/lib/records.awk. Every value is a text (kind s); [] is an
#                      empty list. It sets YAML_NOTES, the lines that start with # at the top of TEXT, before its
#                      first other line, each with its line end, as they are
#   yaml_write(ID)     the value ID as YAML text, each line with its line end: the text that
#                      divi/peekhold-v2/src/flat/lib/records-yaml.awk makes from the records of the value, so that
#                      yaml_parse gives the value back. A text is plain when YAML reads it as plain text, else it
#                      stands between ' with '' for a '
#   YAML_ERR           empty when all is well
# The part of YAML: a key and a value on 1 line; a map under a key, indented by spaces; a list of elements that start
# with "- ", at the indent of the key or deeper; a list [a, b] of plain or quoted values; a plain value of 1 line; a
# value between ' (a ' inside is '') or " (\" and \\ inside); comment lines. Not in it: a value of more than 1 line,
# { } maps, & and * references, ! tags, --- and ..., a plain value that YAML reads as no text (12, true, no, a date,
# ~, empty), a key without a value, the same key twice in 1 map, a tab in the indent or in a value.
#
# The cases (lib/yaml-vrf.sh runs them with a sample program that runs 1 function for each of its arguments:
# "read FILE" prints the places and the values of the value of the YAML text of FILE (as records, "PLACE<TAB>VALUE",
# "PLACE/<TAB>" for an empty list), then its comments; "back FILE" the YAML text that yaml_write makes from it;
# "json TEXT" the YAML text that yaml_write makes from a JSON text (json.awk); a text that cannot be read gives the
# line "error YAML_ERR"):
# case: keys, a map under a key, lists of maps and of values, [ ] lists and quoted values are read
#   file: a.yaml # The registry.
#   file: a.yaml format: x-v1
#   file: a.yaml files:
#   file: a.yaml - name: b.sh
#   file: a.yaml   capability: 'Does b: a test.'
#   file: a.yaml   # a comment inside
#   file: a.yaml   reads:
#   file: a.yaml   - c.awk
#   file: a.yaml   - "d \\"e\\".awk"
#   file: a.yaml - name: c.awk
#   file: a.yaml   reads: []
#   file: a.yaml   calls: [x.sh, 'y, z.sh']
#   file: a.yaml name:
#   file: a.yaml   en: it's
#   file: a.yaml   ja: '20'
#   arg: read a.yaml
#   exit: 0
#   stdout: format\tx-v1
#   stdout: files/0/name\tb.sh
#   stdout: files/0/capability\tDoes b: a test.
#   stdout: files/0/reads/0\tc.awk
#   stdout: files/0/reads/1\td "e".awk
#   stdout: files/1/name\tc.awk
#   stdout: files/1/reads/\t
#   stdout: files/1/calls/0\tx.sh
#   stdout: files/1/calls/1\ty, z.sh
#   stdout: name/en\tit's
#   stdout: name/ja\t20
#   stdout: # The registry.
#   no-stdout: # a comment inside
# case: the YAML text made from the value is the text of records-yaml.awk, and is read back as the same value
#   file: a.yaml # The registry.
#   file: a.yaml format: x-v1
#   file: a.yaml files:
#   file: a.yaml   - name: b.sh
#   file: a.yaml     capability: "Does b: a test."
#   file: a.yaml     reads: [c.awk, d.awk]
#   file: a.yaml   - name: c.awk
#   file: a.yaml     reads: []
#   arg: back a.yaml
#   exit: 0
#   stdout: format: x-v1
#   stdout: files:
#   stdout: - name: b.sh
#   stdout:   capability: 'Does b: a test.'
#   stdout:   reads:
#   stdout:   - c.awk
#   stdout:   - d.awk
#   stdout: - name: c.awk
#   stdout:   reads: []
#   no-stdout: # The registry.
# case: a text that YAML would not read as text stands between '
#   arg: json {"a": "20", "b": "yes", "c": "%Y%m%d", "d": "it's", "e": "", "f": "note # not a comment", "g": "(U+6C7A) plain", "h": "a:", "i": ".5"}
#   arg: json {"name": {"en": "price", "ja": "x"}, "items": [{"name": {"en": "p"}, "kind": "q"}]}
#   exit: 0
#   stdout: a: '20'
#   stdout: b: 'yes'
#   stdout: c: '%Y%m%d'
#   stdout: d: it's
#   stdout: e: ''
#   stdout: f: 'note # not a comment'
#   stdout: g: (U+6C7A) plain
#   stdout: h: 'a:'
#   stdout: i: '.5'
#   stdout: name:
#   stdout:   en: price
#   stdout:   ja: x
#   stdout: items:
#   stdout: - name:
#   stdout:     en: p
#   stdout:   kind: q
# case: a text written outside the part gives its line and why
#   file: e1.yaml a: 12
#   file: e2.yaml a: x
#   file: e2.yaml a: y
#   file: e3.yaml a:
#   file: e3.yaml b: x
#   file: e4.yaml a: 'x
#   file: e5.yaml a: {b: c}
#   file: e6.yaml a: [x, [y]]
#   file: e7.yaml a: x # y
#   file: e8.yaml a: x
#   file: e8.yaml   b: y
#   file: e9.yaml a: "x\\ty"
#   file: e10.yaml ---
#   file: e11.yaml a:
#   file: e11.yaml - - x
#   file: e12.yaml a: x\ty
#   arg: read e1.yaml
#   arg: read e2.yaml
#   arg: read e3.yaml
#   arg: read e4.yaml
#   arg: read e5.yaml
#   arg: read e6.yaml
#   arg: read e7.yaml
#   arg: read e8.yaml
#   arg: read e9.yaml
#   arg: read e10.yaml
#   arg: read e11.yaml
#   arg: read e12.yaml
#   exit: 0
#   stdout: error 1: YAML reads "12" as a value that is not text (number, boolean, date, null, mark); quote the value
#   stdout: error 2: key a is written twice
#   stdout: error 2: key a has no value
#   stdout: error 1: the quote is not closed (a value cannot span lines)
#   stdout: error 1: a { } map cannot be written
#   stdout: error 1: [ ] and { } cannot be written inside [ ]
#   stdout: error 1: value holds a space followed by # (quote the value)
#   stdout: error 2: the indent does not match, or a value spans lines (a value cannot span lines)
#   stdout: error 1: inside double quotes, only \\" and \\\\ can follow a backslash
#   stdout: error 1: document marks (--- and ...) cannot be written
#   stdout: error 2: a list cannot be written directly as a list element
#   stdout: error 1: value holds a tab

# The marks of YAML stand in variables, so that the lines of YAML are no texts for a person.
function yaml_marks() {
    YAML_SEP = ": "
    YAML_DASH = "- "
    YAML_ENTRY = "^[A-Za-z][A-Za-z0-9-]*:( |$)"
    YAML_MARKED = 1
}

function yaml_fail(why) { if (YAML_ERR == "") YAML_ERR = YAML_NR ": " why; return 0 }

function yaml_join(p, k) { return p == "" ? k : p "/" k }

function yaml_q(s,    i, n, c, r) {
    if (s !~ /[\\"]/) return "\"" s "\""
    r = ""
    n = length(s)
    for (i = 1; i <= n; i++) {
        c = substr(s, i, 1)
        r = r ((c == "\\" || c == "\"") ? "\\" c : c)
    }
    return "\"" r "\""
}

# A frame of the reader: the indent, map or seq, the place, the value that it fills.
function yaml_push(n, t, p, id) {
    YAML_D++
    YAML_IND[YAML_D] = n; YAML_TYP[YAML_D] = t; YAML_PTH[YAML_D] = p; YAML_ID[YAML_D] = id
    YAML_CNT[YAML_D] = 0; YAML_PEND[YAML_D] = ""; YAML_PKEY[YAML_D] = ""
}

function yaml_pop() {
    if (YAML_TYP[YAML_D] == "map" && YAML_PEND[YAML_D] != "") return yaml_fail("key " YAML_PEND[YAML_D] " has no value")
    YAML_D--
    return 1
}

function yaml_tail_ok(t) { return t ~ /^ *$/ || t ~ /^ +#/ }

function yaml_text(node, key, v) {
    if (index(v, "\t")) return yaml_fail("value holds a tab")
    tree_put(node, key, tree_new("s", v))
    return 1
}

# The value between quotes that starts at the character i of s, in YAML_QV; gives the place after its last quote.
function yaml_quoted(s, i,    quote, v, ch, nx, len) {
    quote = substr(s, i, 1)
    i++
    v = ""
    len = length(s)
    while (i <= len) {
        ch = substr(s, i, 1)
        if (quote == "'" && ch == "'") {
            if (substr(s, i + 1, 1) == "'") { v = v "'"; i += 2; continue }
            YAML_QV = v
            return i + 1
        }
        if (quote == "\"" && ch == "\\") {
            nx = substr(s, i + 1, 1)
            if (nx != "\"" && nx != "\\") return yaml_fail("inside double quotes, only \\\" and \\\\ can follow a backslash")
            v = v nx
            i += 2
            continue
        }
        if (quote == "\"" && ch == "\"") { YAML_QV = v; return i + 1 }
        v = v ch
        i++
    }
    return yaml_fail("the quote is not closed (a value cannot span lines)")
}

# A value without quotes, checked; YAML_ERR is set when YAML would read it as no text.
function yaml_plain(s, inflow) {
    sub(/ +$/, "", s)
    if (s == "") return yaml_fail("value is empty")
    if (s ~ /^[#,\]}%@&*!|>`{]/) return yaml_fail("a value that starts with " substr(s, 1, 1) " must be quoted")
    if (s ~ /^[-?:]( |$)/) return yaml_fail("a value that starts with " substr(s, 1, 1) " must be quoted")
    if (index(s, ": ") || s ~ /:$/) return yaml_fail("value holds a colon followed by a space, or ends with a colon (quote the value)")
    if (index(s, " #")) return yaml_fail("value holds a space followed by # (quote the value)")
    if (inflow && s ~ /[\[{}]/) return yaml_fail("a value inside [ ] or { } holds [, { or } (quote the value)")
    if (s ~ /^(=|<<)$/ ||
        s ~ /^(~|null|Null|NULL|true|True|TRUE|false|False|FALSE|yes|Yes|YES|no|No|NO|on|On|ON|off|Off|OFF)$/ ||
        s ~ /^[-+]?[0-9][0-9_:.]*([eE][-+]?[0-9]+)?$/ ||
        s ~ /^[-+]?0[xXbBoO][0-9a-fA-F_]+$/ ||
        s ~ /^[-+]?\.[0-9]/ ||
        s ~ /^[-+]?\.(inf|Inf|INF)$/ || s ~ /^\.(nan|NaN|NAN)$/ ||
        s ~ /^[0-9][0-9][0-9][0-9]-[0-9][0-9]?-[0-9][0-9]?/)
        return yaml_fail("YAML reads " yaml_q(s) " as a value that is not text (number, boolean, date, null, mark); quote the value")
    return s
}

function yaml_skip() { while (substr(YAML_S, YAML_POS, 1) == " ") YAML_POS++ }

# 1 element of a [ ] list at YAML_POS of YAML_S, added to the list.
function yaml_flow_item(list,    ch, j, len, v) {
    yaml_skip()
    ch = substr(YAML_S, YAML_POS, 1)
    len = length(YAML_S)
    if (ch == "") return yaml_fail("[ or { is not closed (a value cannot span lines)")
    if (ch == "[" || ch == "{") return yaml_fail("[ ] and { } cannot be written inside [ ]")
    if (ch == "'" || ch == "\"") {
        YAML_POS = yaml_quoted(YAML_S, YAML_POS)
        return YAML_ERR == "" && yaml_text(list, "", YAML_QV)
    }
    j = YAML_POS
    while (j <= len && index(",]}", substr(YAML_S, j, 1)) == 0) j++
    v = yaml_plain(substr(YAML_S, YAML_POS, j - YAML_POS), 1)
    if (YAML_ERR != "") return 0
    YAML_POS = j
    return yaml_text(list, "", v)
}

# The [ ] list at YAML_POS of YAML_S: the new list, or 0.
function yaml_flow(    ch, n, list) {
    list = tree_new("a")
    YAML_POS++
    n = 0
    while (1) {
        yaml_skip()
        ch = substr(YAML_S, YAML_POS, 1)
        if (ch == "") return yaml_fail("[ or { is not closed (a value cannot span lines)")
        if (ch == "]") {
            if (n > 0) return yaml_fail("an empty element inside [ ] or { }")
            break
        }
        if (!yaml_flow_item(list)) return 0
        n++
        yaml_skip()
        ch = substr(YAML_S, YAML_POS, 1)
        if (ch == "") return yaml_fail("[ or { is not closed (a value cannot span lines)")
        if (ch == ",") { YAML_POS++; continue }
        if (ch == "]") break
        return yaml_fail("inside [ ] or { }, no comma or closing bracket after an element")
    }
    YAML_POS++
    return list
}

# The value s of the key key of the map node, or of a new element of the list node (key is empty then).
function yaml_value(node, key, s,    ch, i, v) {
    ch = substr(s, 1, 1)
    if (ch == "[") {
        YAML_S = s
        YAML_POS = 1
        v = yaml_flow()
        if (!v) return 0
        if (!yaml_tail_ok(substr(YAML_S, YAML_POS))) return yaml_fail("characters after ] or }")
        tree_put(node, key, v)
        return 1
    }
    if (ch == "'" || ch == "\"") {
        i = yaml_quoted(s, 1)
        if (YAML_ERR != "") return 0
        if (!yaml_tail_ok(substr(s, i))) return yaml_fail("characters after the closing quote")
        return yaml_text(node, key, YAML_QV)
    }
    if (ch == "{") return yaml_fail("a { } map cannot be written")
    if (ch == "|" || ch == ">") return yaml_fail("a multi-line value (| and >) cannot be written")
    v = yaml_plain(s, 0)
    if (YAML_ERR != "") return 0
    return yaml_text(node, key, v)
}

# 1 line "key: value" in the map of the frame.
function yaml_entry(c,    key, rest, kp) {
    if (c !~ YAML_ENTRY) return yaml_fail("not in the form key: value (a key starts with a letter and holds letters, digits and -; a value cannot span lines)")
    if (YAML_PEND[YAML_D] != "") return yaml_fail("key " YAML_PEND[YAML_D] " has no value")
    key = substr(c, 1, index(c, ":") - 1)
    rest = substr(c, length(key) + 2)
    sub(/^ +/, "", rest)
    sub(/ +$/, "", rest)
    kp = yaml_join(YAML_PTH[YAML_D], key)
    if (kp in YAML_SEEN) return yaml_fail("key " key " is written twice")
    YAML_SEEN[kp] = 1
    if (rest == "" || rest ~ /^#/) { YAML_PEND[YAML_D] = kp; YAML_PKEY[YAML_D] = key; return 1 }
    return yaml_value(YAML_ID[YAML_D], key, rest)
}

# 1 line c whose text starts after n spaces.
function yaml_line(n, c,    p, rest, off, id) {
    while (YAML_D > 1 && YAML_IND[YAML_D] > n) if (!yaml_pop()) return 0
    if (c == "-" || c ~ /^- /) {
        if (YAML_TYP[YAML_D] == "seq" && YAML_IND[YAML_D] == n) {
            # the next element of the same list
        } else if (YAML_TYP[YAML_D] == "map" && YAML_PEND[YAML_D] != "") {
            p = YAML_PEND[YAML_D]
            id = tree_put(YAML_ID[YAML_D], YAML_PKEY[YAML_D], tree_new("a"))
            YAML_PEND[YAML_D] = ""
            yaml_push(n, "seq", p, id)
        } else return yaml_fail("a list element (a line that starts with - ) cannot be written here")
        p = yaml_join(YAML_PTH[YAML_D], YAML_CNT[YAML_D]++)
        if (c == "-") return yaml_fail("a line that holds only - cannot be written (write the value of the element on the same line)")
        match(substr(c, 2), /[^ ]/)
        off = RSTART
        rest = substr(c, 1 + off)
        if (rest == "-" || rest ~ /^- /) return yaml_fail("a list cannot be written directly as a list element")
        if (rest ~ YAML_ENTRY) {
            yaml_push(n + off, "map", p, tree_put(YAML_ID[YAML_D], "", tree_new("o")))
            return yaml_entry(rest)
        }
        return yaml_value(YAML_ID[YAML_D], "", rest)
    }
    if (YAML_TYP[YAML_D] == "seq" && YAML_IND[YAML_D] == n && !yaml_pop()) return 0
    if (YAML_TYP[YAML_D] == "map" && YAML_IND[YAML_D] == n) return yaml_entry(c)
    if (YAML_TYP[YAML_D] == "map" && YAML_IND[YAML_D] < n && YAML_PEND[YAML_D] != "") {
        p = YAML_PEND[YAML_D]
        id = tree_put(YAML_ID[YAML_D], YAML_PKEY[YAML_D], tree_new("o"))
        YAML_PEND[YAML_D] = ""
        yaml_push(n, "map", p, id)
        return yaml_entry(c)
    }
    return yaml_fail("the indent does not match, or a value spans lines (a value cannot span lines)")
}

function yaml_parse(text,    n, line, i, top, root, c) {
    if (!YAML_MARKED) yaml_marks()
    YAML_ERR = ""
    YAML_NOTES = ""
    YAML_NR = 0
    YAML_D = 0
    split("", YAML_SEEN)
    root = tree_new("o")
    yaml_push(0, "map", "", root)
    n = split(text, line, "\n")
    if (n > 0 && line[n] == "") n--
    top = 1
    for (i = 1; i <= n; i++) {
        YAML_NR = i
        if (top && line[i] ~ /^#/) { YAML_NOTES = YAML_NOTES line[i] "\n"; continue }
        top = 0
        sub(/\r$/, "", line[i])
        if (line[i] ~ /^ *$/ || line[i] ~ /^ *#/) continue
        if (line[i] ~ /^ *\t/) return yaml_fail("a tab in the indent (use spaces)")
        match(line[i], /[^ ]/)
        c = substr(line[i], RSTART)
        if (c ~ /^(---|\.\.\.)( |$)/) return yaml_fail("document marks (--- and ...) cannot be written")
        if (!yaml_line(RSTART - 1, c)) return 0
    }
    while (YAML_D >= 1) if (!yaml_pop()) return 0
    return root
}

# The records of the value id, in YAML_RP and YAML_RV from YAML_N + 1: the form of records.awk.
function yaml_records(id, path,    i) {
    if (TREE_T[id] == "a") {
        if (!TREE_N[id]) { YAML_RP[++YAML_N] = path "/"; YAML_RV[YAML_N] = ""; return }
        for (i = 1; i <= TREE_N[id]; i++) yaml_records(TREE_C[id, i], path "/" (i - 1))
        return
    }
    if (TREE_T[id] == "o") {
        for (i = 1; i <= TREE_N[id]; i++) yaml_records(TREE_C[id, i], yaml_join(path, TREE_K[id, i]))
        return
    }
    YAML_RP[++YAML_N] = path
    YAML_RV[YAML_N] = tree_value(id)
}

function yaml_scalar(v,    w) {
    w = tolower(v)
    if (v ~ /^[A-Za-z_(\/.]/ && v !~ /^\.[0-9]/ && !index(v, ": ") && !index(v, " #") && v !~ /[: ]$/ &&
        w !~ /^(true|false|yes|no|on|off|null|y|n)$/) return v
    gsub(/'/, "''", v)
    return "'" v "'"
}

# The start of the line of a key at the level j: its indent, or "- " for the first key of an element of a list.
function yaml_lead(j, ind, dash) {
    if (dash[j]) { dash[j] = 0; return sprintf("%" (ind[j] - 2) "s", "") YAML_DASH }
    return sprintf("%" ind[j] "s", "")
}

function yaml_write(id,    out, r, p, v, m, s, ps, pm, d, j, empty, ind, dash) {
    if (!YAML_MARKED) yaml_marks()
    YAML_N = 0
    yaml_records(id, "")
    out = ""
    pm = 0
    for (r = 1; r <= YAML_N; r++) {
        p = YAML_RP[r]
        v = YAML_RV[r]
        m = split(p, s, "/")
        empty = 0
        if (s[m] == "") { empty = 1; m-- }
        for (d = 1; d <= m && d <= pm && s[d] == ps[d]; d++) ;
        ind[1] = 0
        for (j = d; j <= m; j++) {
            if (s[j] ~ /^[0-9]+$/) {
                if (j == m) out = out sprintf("%" ind[j] "s", "") YAML_DASH yaml_scalar(v) "\n"
                else { dash[j + 1] = 1; ind[j + 1] = ind[j] + 2 }
                continue
            }
            if (j == m) { out = out yaml_lead(j, ind, dash) s[j] YAML_SEP (empty ? "[]" : yaml_scalar(v)) "\n"; continue }
            out = out yaml_lead(j, ind, dash) s[j] ":\n"
            ind[j + 1] = (s[j + 1] ~ /^[0-9]+$/) ? ind[j] : ind[j] + 2
        }
        for (j = 1; j <= m; j++) ps[j] = s[j]
        pm = m
    }
    return out
}

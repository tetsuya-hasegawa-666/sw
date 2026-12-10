# yaml.awk -- the writer of the values of tree.awk as YAML text, for the views of a person. It holds functions only:
# read it with -f after tree.awk and before the program that uses it. Run with LC_ALL=C.
#   yaml_write(ID)   the value ID, a map, as YAML text, each line with its line end: a key and its text on 1 line; a map
#                    under its key, with an indent of 2 spaces more; a list under its key, at the indent of the key,
#                    each value after "- "; an empty list as []. A text is plain when YAML reads it as plain text, else
#                    it stands between ' with '' for a '
# The test: ../test/yaml.sh.

# The places and the texts of the value id, in YAML_P and YAML_V from YAML_N + 1: a place is the keys of the maps and
# the numbers (from 0) of the lists on the way to a text, separated by /; an empty list is its place and / with an
# empty text.
function yaml_paths(id, path,    i) {
    if (TREE_T[id] == "a") {
        if (!TREE_N[id]) { YAML_P[++YAML_N] = path "/"; YAML_V[YAML_N] = ""; return }
        for (i = 1; i <= TREE_N[id]; i++) yaml_paths(TREE_C[id, i], path "/" (i - 1))
        return
    }
    if (TREE_T[id] == "o") {
        for (i = 1; i <= TREE_N[id]; i++) yaml_paths(TREE_C[id, i], yaml_join(path, TREE_K[id, i]))
        return
    }
    YAML_P[++YAML_N] = path
    YAML_V[YAML_N] = tree_value(id)
}

function yaml_join(p, k) { return p == "" ? k : p "/" k }

function yaml_scalar(v,    w) {
    w = tolower(v)
    if (v ~ /^[A-Za-z_(\/.]/ && v !~ /^\.[0-9]/ && !index(v, ": ") && !index(v, " #") && v !~ /[: ]$/ &&
        w !~ /^(true|false|yes|no|on|off|null|y|n)$/) return v
    gsub(/'/, "''", v)
    return "'" v "'"
}

# The start of the line of a key at the level j: its indent, or "- " for the first key of an element of a list.
function yaml_lead(j, ind, dash) {
    if (dash[j]) { dash[j] = 0; return sprintf("%" (ind[j] - 2) "s", "") "- " }
    return sprintf("%" ind[j] "s", "")
}

function yaml_write(id,    out, r, p, v, m, s, ps, pm, d, j, empty, ind, dash) {
    YAML_N = 0
    yaml_paths(id, "")
    out = ""
    pm = 0
    for (r = 1; r <= YAML_N; r++) {
        p = YAML_P[r]
        v = YAML_V[r]
        m = split(p, s, "/")
        empty = 0
        if (s[m] == "") { empty = 1; m-- }
        for (d = 1; d <= m && d <= pm && s[d] == ps[d]; d++) ;
        ind[1] = 0
        for (j = d; j <= m; j++) {
            if (s[j] ~ /^[0-9]+$/) {
                if (j == m) out = out sprintf("%" ind[j] "s", "") "- " yaml_scalar(v) "\n"
                else { dash[j + 1] = 1; ind[j + 1] = ind[j] + 2 }
                continue
            }
            if (j == m) { out = out yaml_lead(j, ind, dash) s[j] ": " (empty ? "[]" : yaml_scalar(v)) "\n"; continue }
            out = out yaml_lead(j, ind, dash) s[j] ":\n"
            ind[j + 1] = (s[j + 1] ~ /^[0-9]+$/) ? ind[j] : ind[j] + 2
        }
        for (j = 1; j <= m; j++) ps[j] = s[j]
        pm = m
    }
    return out
}

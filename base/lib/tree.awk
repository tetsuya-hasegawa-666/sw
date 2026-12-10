# tree.awk -- the store of values: a value of any kind, of which a list and a map hold other values. It holds
# functions only: read it with -f before the libraries and the program that use it (../../README.md, section 7).
# Run with LC_ALL=C: 1 byte is 1 character, and a text keeps its bytes as they are.
# A value is a number, its id; 0 is "no value". Its kind is a letter, kept as it is given: a (a list) and o (a map)
# hold other values; the libraries use s (a text), n (a number), b (true or false), z (none), and the definitions
# of divi also i, f and d.
#   TREE_T[ID]        the kind
#   TREE_V[ID]        the text of the value (for a and o, empty)
#   TREE_N[ID]        the count of the values that a list or a map holds
#   TREE_C[ID, I]     the value number I (from 1) of a list or a map
#   TREE_K[ID, I]     the key of the value number I of a map
#   TREE_NN           the count of the values made since the last tree_reset
#   tree_new(KIND, TEXT)        a new value
#   tree_put(P, KEY, C)         add the value C at the end of the list P (KEY is not used), or set the key KEY of the
#                               map P to C (a key that is there keeps its place); gives C
#   tree_has(P, KEY)            1 when the map P has the key KEY
#   tree_get(P, KEY)            the value of the key KEY of the map P, or 0
#   tree_at(ID, PATH)           the value at PATH under ID, or 0: the parts of PATH are separated by /, a part is a
#                               key of a map or the number of a value of a list, from 0 ("files/0/name")
#   tree_text_of(ID)            the text of a text; empty for a value of another kind
#   tree_value(ID)              the text of a value that holds no other value (a number gives its digits)
#   tree_same(A, B)             1 when the 2 values are the same: the same kind, text and values; numbers (i, f, n)
#                               by their value; the keys of a map in any order, the values of a list in their order
#   tree_empty(ID)              1 for none, no value, an empty text, an empty list and an empty map
#   tree_reset()                forget every value
#
# The cases (lib/tree-vrf.sh runs them with a sample program that runs 1 function for each line of standard input:
# the name of the function and its arguments, separated by a tab; dump ID prints the value in 1 line, as
# KIND:TEXT, KIND[...] for a list and KIND{KEY=...} for a map):
# case: a map keeps the order of its keys, and a key that is set again keeps its place
#   stdin: new\to\t
#   stdin: new\ts\tx
#   stdin: new\ts\ty
#   stdin: new\ts\tz
#   stdin: put\t1\ta\t2
#   stdin: put\t1\tb\t3
#   stdin: put\t1\ta\t4
#   stdin: dump\t1
#   stdin: get\t1\ta
#   stdin: has\t1\tc
#   exit: 0
#   stdout: o{a=s:z,b=s:y}
#   stdout: get 4
#   stdout: has 0
# case: a list keeps its values in the order they are added, and has no key
#   stdin: new\ta\t
#   stdin: new\ts\tone
#   stdin: new\ts\ttwo
#   stdin: put\t1\t\t2
#   stdin: put\t1\t\t3
#   stdin: dump\t1
#   stdin: get\t1\t1
#   stdin: has\t1\t1
#   exit: 0
#   stdout: a[s:one,s:two]
#   stdout: get 0
#   stdout: has 0
# case: the kind is kept as it is given, and the text of a value is given by its kind
#   stdin: new\ti\t12
#   stdin: new\td\t2026-12-08
#   stdin: new\ts\tabc \343\201\202
#   stdin: text\t1
#   stdin: value\t1
#   stdin: value\t2
#   stdin: text\t3
#   stdin: dump\t2
#   exit: 0
#   stdout: text
#   stdout: value 12
#   stdout: value 2026-12-08
#   stdout: text abc \343\201\202
#   stdout: d:2026-12-08
# case: a value is found by its path
#   stdin: new\to\t
#   stdin: new\ta\t
#   stdin: new\to\t
#   stdin: new\ts\tx
#   stdin: put\t1\tfiles\t2
#   stdin: put\t2\t\t3
#   stdin: put\t3\tname\t4
#   stdin: at\t1\tfiles/0/name
#   stdin: at\t1\tfiles/1/name
#   stdin: at\t1\tfiles/x
#   stdin: at\t1\t
#   exit: 0
#   stdout: at 4
#   stdout: at 0
#   stdout: at 0
#   stdout: at 1
# case: the same values
#   stdin: new\ti\t12
#   stdin: new\tf\t12.0
#   stdin: new\ts\t12
#   stdin: new\to\t
#   stdin: new\to\t
#   stdin: put\t4\ta\t1
#   stdin: put\t4\tb\t3
#   stdin: put\t5\tb\t3
#   stdin: put\t5\ta\t2
#   stdin: new\ta\t
#   stdin: new\ta\t
#   stdin: put\t6\t\t1
#   stdin: put\t6\t\t3
#   stdin: put\t7\t\t3
#   stdin: put\t7\t\t1
#   stdin: same\t1\t2
#   stdin: same\t1\t3
#   stdin: same\t4\t5
#   stdin: same\t6\t7
#   exit: 0
#   stdout: same 1
#   stdout: same 0
#   stdout: same 1
#   stdout: same 0
# case: the empty values
#   stdin: new\tz\t
#   stdin: new\ts\t
#   stdin: new\ta\t
#   stdin: new\to\t
#   stdin: new\ts\tx
#   stdin: empty\t1
#   stdin: empty\t2
#   stdin: empty\t3
#   stdin: empty\t4
#   stdin: empty\t5
#   stdin: empty\t0
#   exit: 0
#   stdout: empty 1
#   stdout: empty 1
#   stdout: empty 1
#   stdout: empty 1
#   stdout: empty 0
#   stdout: empty 1
# case: after a reset, no value is left and the ids start again
#   stdin: new\to\t
#   stdin: new\ts\tx
#   stdin: put\t1\tk\t2
#   stdin: reset
#   stdin: get\t1\tk
#   stdin: new\ts\ty
#   stdin: dump\t1
#   exit: 0
#   stdout: get 0
#   stdout: new 1
#   stdout: s:y

function tree_new(t, v) { TREE_NN++; TREE_T[TREE_NN] = t; TREE_V[TREE_NN] = v; TREE_N[TREE_NN] = 0; return TREE_NN }

function tree_put(p, k, c,    i) {
    if (TREE_T[p] == "o") {
        if ((p, k) in TREE_X) { i = TREE_XI[p, k]; TREE_C[p, i] = c; TREE_X[p, k] = c; return c }
        i = ++TREE_N[p]; TREE_C[p, i] = c; TREE_K[p, i] = k; TREE_X[p, k] = c; TREE_XI[p, k] = i
        return c
    }
    i = ++TREE_N[p]; TREE_C[p, i] = c
    return c
}

function tree_has(p, k) { return TREE_T[p] == "o" && ((p, k) in TREE_X) }

function tree_get(p, k) { return (TREE_T[p] == "o" && ((p, k) in TREE_X)) ? TREE_X[p, k] : 0 }

function tree_at(id, path,    n, part, i) {
    if (path == "") return id
    n = split(path, part, "/")
    for (i = 1; i <= n && id; i++) {
        if (TREE_T[id] == "o") id = tree_get(id, part[i])
        else if (TREE_T[id] == "a" && part[i] ~ /^[0-9]+$/ && part[i] + 1 <= TREE_N[id]) id = TREE_C[id, part[i] + 1]
        else id = 0
    }
    return id
}

function tree_text_of(id) { return TREE_T[id] == "s" ? TREE_V[id] : "" }

function tree_value(id) { return (TREE_T[id] == "a" || TREE_T[id] == "o") ? "" : TREE_V[id] }

function tree_same(a, b,    i, k) {
    if (TREE_T[a] ~ /^[ifn]$/) return TREE_T[b] ~ /^[ifn]$/ && TREE_V[a] + 0 == TREE_V[b] + 0
    if (TREE_T[a] != TREE_T[b]) return 0
    if (TREE_T[a] == "a") {
        if (TREE_N[a] != TREE_N[b]) return 0
        for (i = 1; i <= TREE_N[a]; i++) if (!tree_same(TREE_C[a, i], TREE_C[b, i])) return 0
        return 1
    }
    if (TREE_T[a] == "o") {
        if (TREE_N[a] != TREE_N[b]) return 0
        for (i = 1; i <= TREE_N[a]; i++) {
            k = TREE_K[a, i]
            if (!tree_has(b, k) || !tree_same(TREE_C[a, i], tree_get(b, k))) return 0
        }
        return 1
    }
    return TREE_V[a] == TREE_V[b]
}

function tree_empty(id) {
    return id == 0 || TREE_T[id] == "z" || TREE_T[id] == "" || (TREE_T[id] == "s" && TREE_V[id] == "") ||
        ((TREE_T[id] == "a" || TREE_T[id] == "o") && TREE_N[id] == 0)
}

function tree_reset() {
    split("", TREE_T); split("", TREE_V); split("", TREE_N); split("", TREE_C); split("", TREE_K)
    split("", TREE_X); split("", TREE_XI)
    TREE_NN = 0
}
